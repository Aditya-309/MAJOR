function Result = PrepareBranchSource(SourceRunDir, DestRunDir, Schedule)
%PREPAREBRANCHSOURCE Build one degraded branch source copy of a run.
%
%   Result = PREPAREBRANCHSOURCE(SourceRunDir, DestRunDir, Schedule)
%   copies the run folder SourceRunDir to DestRunDir and realizes the
%   scheduled degradation events on the COPY's realistic sensor CSV
%   files. The SOURCE folder and every file in it stay byte-identical
%   (immutable source measurements and flight truth).
%
%   DestRunDir must be a directory whose BASENAME equals the source
%   RunID (the existing preprocessing entry point resolves run folders by
%   RunID). A per-branch destination such as
%       <workspace>/Branches/<BranchID>/Source/<RunID>
%   satisfies this rule.
%
%   Realization conventions (frozen):
%       - the realistic CSV files are the measurement source used by
%         existing preprocessing (Config.Source =
%         'RealisticSensorTelemetry'); only files affected by events are
%         rewritten, all other files are byte-identical copies;
%       - the copy's RealisticSensorTelemetry.mat is REMOVED so that a
%         malformed rewritten CSV can never silently fall back to the
%         pristine measurement set (fail loud instead);
%       - unavailability is realized with the existing Available flag;
%       - partial GNSS loss sets the denied channel group to NaN
%         (recorded as not-measured; per-type eligibility preserves the
%         surviving group - NEVER zero-filled);
%       - corruption and sensor degradation modify values additively
%         (or multiplicatively for scale factors) with explicit SI units;
%         injected values are recorded as requested vs realized and are
%         never given to the estimator as labels;
%       - ground truth files are copied unchanged and are only ever
%         consumed by the independent evaluation stage.
%
%   Result fields: Status, RunID, SourceRunDir, DestRunDir,
%   ModifiedFiles, RemovedFiles, RealizedEvents (with RowsAffected and
%   RealizedWindow_s), SourceFileHashes, Warnings.
%
%   Errors: Resilience:PrepareBranchSource:<Reason>
%
%   See also: BuildEventSchedule, RunExperiment.

    if ~(ischar(SourceRunDir) || (isstring(SourceRunDir) ...
            && isscalar(SourceRunDir))) || ...
            ~(ischar(DestRunDir) || (isstring(DestRunDir) ...
            && isscalar(DestRunDir)))

        error( ...
            'Resilience:PrepareBranchSource:InvalidPath', ...
            'SourceRunDir and DestRunDir must be text scalars.');

    end

    SourceRunDir = char(SourceRunDir);
    DestRunDir = char(DestRunDir);

    if ~isfolder(SourceRunDir)

        error( ...
            'Resilience:PrepareBranchSource:SourceMissing', ...
            'Source run directory not found: "%s".', SourceRunDir);

    end

    RunID = regexp(stripTrailingSep(SourceRunDir), ...
        'Run_[0-9]+_[0-9]{8}_[0-9]{6}$', 'match', 'once');

    if isempty(RunID)

        error( ...
            'Resilience:PrepareBranchSource:RunIDNotFound', ...
            ['Source run directory "%s" does not end in a RunID ', ...
             'token.'], SourceRunDir);

    end

    [~, DestName] = fileparts(stripTrailingSep(DestRunDir));

    if ~strcmp(DestName, RunID)

        error( ...
            'Resilience:PrepareBranchSource:RunIDMismatch', ...
            ['Destination basename "%s" must equal the RunID "%s" ', ...
             '(existing preprocessing safety rule).'], DestName, RunID);

    end

    if ~isstruct(Schedule) || ~isfield(Schedule, 'Events')

        error( ...
            'Resilience:PrepareBranchSource:InvalidSchedule', ...
            'Schedule must be produced by BuildEventSchedule.');

    end

    %% Copy the run folder (source preserved)

    if isfolder(DestRunDir)

        error( ...
            'Resilience:PrepareBranchSource:DestinationExists', ...
            'Destination "%s" already exists (never overwritten).', ...
            DestRunDir);

    end

    % Byte-level tree copy (NOT copyfile): on Windows/OneDrive,
    % copyfile can leave ghost directory entries (listed but
    % unstat-able/unopenable) for cloud placeholder files. Copying
    % every file through fopen/fread/fwrite forces content hydration
    % and writes real bytes - deterministic and placeholder-safe.
    copyTreeBytes(SourceRunDir, DestRunDir);

    Result = struct();
    Result.Status = 'SUCCESS';
    Result.RunID = RunID;
    Result.SourceRunDir = SourceRunDir;
    Result.DestRunDir = DestRunDir;
    Result.ModifiedFiles = {};
    Result.RemovedFiles = {};
    Result.Warnings = {};
    Result.SourceFileHashes = hashSensorFiles(SourceRunDir);
    Result.RealizedEvents = Schedule.Events;

    % Copy integrity: verify every copied MAT is actually readable.
    % On Windows/OneDrive, copyfile can leave a broken cloud placeholder
    % (the file lists but cannot be opened); repair by hydrating the
    % source file and re-copying it, retried up to 3 times.
    Result.Warnings = [Result.Warnings, ...
        verifyAndRepairMatCopies(SourceRunDir, DestRunDir)];

    %% Locate the realistic sensor CSVs of the copy

    SensorDir = fullfile(DestRunDir, 'RealisticSensorTelemetry');

    if ~isfolder(SensorDir)

        error( ...
            'Resilience:PrepareBranchSource:SensorFolderMissing', ...
            ['Copy has no RealisticSensorTelemetry folder: "%s".'], ...
            DestRunDir);

    end

    Streams = struct();
    Streams.GNSS = readCsv(fullfile(SensorDir, 'GNSS.csv'));
    Streams.IMU = readCsv(fullfile(SensorDir, 'IMU.csv'));
    Streams.Magnetometer = readCsv( ...
        fullfile(SensorDir, 'Magnetometer.csv'));

    %% Apply each scheduled event

    for k = 1:numel(Schedule.Events)

        Ev = Schedule.Events(k);
        StreamName = char(Ev.StreamName);

        if Ev.RowsAffected == 0

            Result.Warnings{end + 1} = sprintf( ...
                'Event "%s" (%s): no source samples in window.', ...
                char(Ev.Label), char(Ev.Type));

            continue

        end

        Idx = Ev.SampleIdx(:);
        P = Ev.Params;

        switch char(Ev.Type)

            case 'GNSSCompleteLoss'

                Streams.GNSS = setAvailable(Streams.GNSS, Idx, false);

            case 'GNSSIntermittent'

                Streams.GNSS = setAvailable(Streams.GNSS, Idx, false);

            case 'GNSSPartialLoss'

                Streams.GNSS = setChannelsNaN(Streams.GNSS, Idx, ...
                    char(P.DeniedChannels));

            case 'GNSSCorruption'

                Streams.GNSS = corruptGNSS(Streams.GNSS, Idx, P, ...
                    Ev.FaultSeed);

            case 'IMUDegradation'

                Streams.IMU = degradeIMU(Streams.IMU, Idx, P, ...
                    Ev.FaultSeed);

            case 'MagnetometerDegradation'

                Streams.Magnetometer = degradeMag( ...
                    Streams.Magnetometer, Idx, P, Ev.FaultSeed);

            otherwise

                error( ...
                    'Resilience:PrepareBranchSource:UnknownEventType', ...
                    'Unknown event type "%s".', char(Ev.Type));

        end

    end

    %% Write back only the modified CSVs; remove the MAT fallback

    Changed = changedStreams(Schedule);

    if Changed.GNSS

        writeCsv(fullfile(SensorDir, 'GNSS.csv'), Streams.GNSS);
        Result.ModifiedFiles{end + 1} = ...
            'RealisticSensorTelemetry/GNSS.csv';

    end

    if Changed.IMU

        writeCsv(fullfile(SensorDir, 'IMU.csv'), Streams.IMU);
        Result.ModifiedFiles{end + 1} = ...
            'RealisticSensorTelemetry/IMU.csv';

    end

    if Changed.Magnetometer

        writeCsv(fullfile(SensorDir, 'Magnetometer.csv'), ...
            Streams.Magnetometer);
        Result.ModifiedFiles{end + 1} = ...
            'RealisticSensorTelemetry/Magnetometer.csv';

    end

    MatFile = fullfile(SensorDir, 'RealisticSensorTelemetry.mat');

    if isfile(MatFile)

        delete(MatFile);
        Result.RemovedFiles{end + 1} = ...
            'RealisticSensorTelemetry/RealisticSensorTelemetry.mat';
        Result.Warnings{end + 1} = [ ...
            'RealisticSensorTelemetry.mat removed from the copy so a ', ...
            'malformed rewritten CSV cannot silently fall back to ', ...
            'pristine measurements.'];

    end

    %% Realized windows from the actual written data

    for k = 1:numel(Result.RealizedEvents)

        Ev = Result.RealizedEvents(k);

        if Ev.RowsAffected > 0 && ~isempty(Ev.SampleIdx)

            Times = Streams.(char(Ev.StreamName)).Data(:, 1);
            Idx = Ev.SampleIdx(:);
            Result.RealizedEvents(k).RealizedWindow_s = ...
                [Times(Idx(1)), Times(Idx(end))];

        end

    end

end

function P = stripTrailingSep(P)
%STRIPTRAILINGSEP Remove a trailing file separator.

    while ~isempty(P) && (P(end) == '/' || P(end) == '\')

        P = P(1:end - 1);

    end

end

function Hashes = hashSensorFiles(RunDir)
%HASHSENSORFILES SHA-256 of the run's realistic + truth files (provenance).

    Hashes = struct();
    Targets = { ...
        fullfile('RealisticSensorTelemetry', 'GNSS.csv'), ...
        fullfile('RealisticSensorTelemetry', 'IMU.csv'), ...
        fullfile('RealisticSensorTelemetry', 'Magnetometer.csv'), ...
        fullfile('RealisticSensorTelemetry', 'AirData.csv'), ...
        fullfile('RealisticSensorTelemetry', ...
            'RealisticSensorTelemetry.mat'), ...
        fullfile('GroundTruth', 'GroundTruthTelemetry.mat')};

    for k = 1:numel(Targets)

        F = fullfile(RunDir, Targets{k});
        Name = strrep(Targets{k}, '\', '/');

        if isfile(F)

            Hashes.(matlab.lang.makeValidName(Name)) = ...
                fileHash(F);

        else

            Hashes.(matlab.lang.makeValidName(Name)) = '';

        end

    end

end

function H = fileHash(F)
%FILEHASH SHA-256 of one file via Java (no toolbox dependency).

    H = '';

    try

        MD = java.security.MessageDigest.getInstance('SHA-256');
        FID = fopen(F, 'rb');

        if FID < 0

            return

        end

        Cleaner = onCleanup(@() fclose(FID));

        while true

            [Chunk, Count] = fread(FID, 1024 * 1024, '*uint8');

            if Count == 0

                break

            end

            MD.update(Chunk);

        end

        Digest = typecast(MD.digest(), 'uint8');
        H = lower(reshape(dec2hex(Digest, 2).', 1, []));

    catch

        H = '';

    end

end

function Changed = changedStreams(Schedule)
%CHANGEDSTREAMS Which stream CSVs an event list touches.

    Changed = struct('GNSS', false, 'IMU', false, ...
        'Magnetometer', false);

    for k = 1:numel(Schedule.Events)

        if Schedule.Events(k).RowsAffected > 0

            Changed.(char(Schedule.Events(k).StreamName)) = true;

        end

    end

end

function Stream = readCsv(Path)
%READCSV Read one numeric CSV keeping its exact header names.

    if ~isfile(Path)

        error( ...
            'Resilience:PrepareBranchSource:SensorFileMissing', ...
            'Sensor CSV not found: "%s".', Path);

    end

    FID = fopen(Path, 'r');

    if FID < 0

        error( ...
            'Resilience:PrepareBranchSource:SensorFileOpenFailure', ...
            'Cannot open sensor CSV: "%s".', Path);

    end

    HeaderLine = fgetl(FID);
    fclose(FID);

    HeaderLine = strrep(HeaderLine, sprintf('\r'), '');
    Names = strsplit(HeaderLine, ',');

    Stream = struct();
    Stream.Path = Path;
    Stream.Names = Names;
    Stream.Data = readmatrix(Path, 'NumHeaderLines', 1);

    if isempty(Stream.Data) || size(Stream.Data, 2) ~= numel(Names)

        error( ...
            'Resilience:PrepareBranchSource:SensorFileMalformed', ...
            ['Sensor CSV "%s" has %d header names but %d data ', ...
             'columns.'], Path, numel(Names), size(Stream.Data, 2));

    end

end

function writeCsv(Path, Stream)
%WRITECSV Write one numeric CSV back with its original header.

    FID = fopen(Path, 'w');

    if FID < 0

        error( ...
            'Resilience:PrepareBranchSource:SensorFileOpenFailure', ...
            'Cannot write sensor CSV: "%s".', Path);

    end

    fprintf(FID, '%s\n', strjoin(Stream.Names, ','));

    for r = 1:size(Stream.Data, 1)

        for c = 1:size(Stream.Data, 2)

            if c > 1

                fprintf(FID, ',');

            end

            fprintf(FID, '%.17g', Stream.Data(r, c));

        end

        fprintf(FID, '\n');

    end

    fclose(FID);

end

function C = col(Stream, Name)
%COL Column index of a named CSV channel (never positional).

    Idx = find(strcmp(Stream.Names, Name));

    if isempty(Idx)

        error( ...
            'Resilience:PrepareBranchSource:UnknownSensorColumn', ...
            'Sensor CSV "%s" has no column "%s".', Stream.Path, Name);

    end

    C = Idx(1);

end

function Stream = setAvailable(Stream, Idx, Value)
%SETAVAILABLE Set the Available flag on given rows.

    C = col(Stream, 'Available');
    Stream.Data(Idx, C) = double(Value);

end

function Stream = setChannelsNaN(Stream, Idx, DeniedChannels)
%SETCHANNELSNAN Mark a channel group not-measured (NaN, never zero).

    switch DeniedChannels

        case 'Position'

            Names = {'Latitude_rad', 'Longitude_rad', 'Altitude_m'};

        case 'Velocity'

            Names = {'VelocityNorth_mps', 'VelocityEast_mps', ...
                'VelocityDown_mps'};

        otherwise

            error( ...
                'Resilience:PrepareBranchSource:UnknownChannelGroup', ...
                'Unknown denied channel group "%s".', DeniedChannels);

    end

    for k = 1:numel(Names)

        C = col(Stream, Names{k});
        Stream.Data(Idx, C) = NaN;

    end

end

function Stream = corruptGNSS(Stream, Idx, P, FaultSeed)
%CORRUPTGNSS Realize GNSS corruption on position and/or velocity.

    Kind = char(P.Kind);
    Magnitude = P.Magnitude(:);

    if numel(Magnitude) == 1

        Magnitude = repmat(Magnitude, 3, 1);

    end

    Channels = 'Both';

    if isfield(P, 'Channels') && ~isempty(P.Channels)

        Channels = char(P.Channels);

    end

    if any(strcmp(Channels, {'Position', 'Both'}))

        Stream = corruptGNSSPosition(Stream, Idx, Kind, Magnitude, ...
            P, FaultSeed);

    end

    if any(strcmp(Channels, {'Velocity', 'Both'}))

        Cols = [col(Stream, 'VelocityNorth_mps'), ...
            col(Stream, 'VelocityEast_mps'), ...
            col(Stream, 'VelocityDown_mps')];
        Delta = faultDelta(Kind, Magnitude, numel(Idx), P, ...
            FaultSeed, Stream.Data(Idx, 1));

        for a = 1:3

            Stream.Data(Idx, Cols(a)) = ...
                Stream.Data(Idx, Cols(a)) + Delta(:, a);

        end

    end

end

function Stream = corruptGNSSPosition(Stream, Idx, Kind, Magnitude, ...
    P, FaultSeed)
%CORRUPTGNSSPOSITION NED-meter corruption mapped to lat/lon/alt.

    Lat = Stream.Data(Idx, col(Stream, 'Latitude_rad'));
    Delta = faultDelta(Kind, Magnitude, numel(Idx), P, FaultSeed, ...
        Stream.Data(Idx, 1));

    % WGS-84 local radii at the sample latitude.
    A = 6378137.0;
    F = 1 / 298.257223563;
    E2 = F * (2 - F);
    W = sqrt(1 - E2 * sin(Lat) .^ 2);
    Rm = A * (1 - E2) ./ W .^ 3;
    Rn = A ./ W;

    dLat = Delta(:, 1) ./ Rm;
    dLon = Delta(:, 2) ./ (Rn .* cos(Lat));
    dAlt = -Delta(:, 3);

    Stream.Data(Idx, col(Stream, 'Latitude_rad')) = ...
        Stream.Data(Idx, col(Stream, 'Latitude_rad')) + dLat;
    Stream.Data(Idx, col(Stream, 'Longitude_rad')) = ...
        Stream.Data(Idx, col(Stream, 'Longitude_rad')) + dLon;
    Stream.Data(Idx, col(Stream, 'Altitude_m')) = ...
        Stream.Data(Idx, col(Stream, 'Altitude_m')) + dAlt;

end

function Delta = faultDelta(Kind, Magnitude, N, P, FaultSeed, Times)
%FAULTDELTA Additive fault increment per sample (Nx3).

    Delta = zeros(N, 3);

    switch Kind

        case 'ConstantBias'

            Delta = repmat(Magnitude', N, 1);

        case 'Ramp'

            if N > 1

                Frac = linspace(0, 1, N)';

            else

                Frac = 1;

            end

            Delta = repmat(Magnitude', N, 1) .* Frac;

        case 'NoiseIncrease'

            Stream = RandStream('mt19937ar', 'Seed', FaultSeed);
            Delta = randn(Stream, N, 3) .* repmat(Magnitude', N, 1);

        case 'Outlier'

            Period = P.OutlierPeriod_s;
            T = Times(:);
            On = (abs(mod(T - T(1), Period)) < 1e-9) | ...
                ((T - T(1)) < 1e-12);
            Delta = repmat(Magnitude', N, 1) .* On;

        otherwise

            error( ...
                'Resilience:PrepareBranchSource:UnknownCorruptionKind', ...
                'Unknown corruption kind "%s".', Kind);

    end

end

function Stream = degradeIMU(Stream, Idx, P, FaultSeed)
%DEGRADEIMU IMU noise / offset / drift / scale factor on target groups.

    Target = char(P.Target);
    Kind = char(P.Kind);
    Magnitude = P.Magnitude(:);

    if numel(Magnitude) == 1

        Magnitude = repmat(Magnitude, 3, 1);

    end

    Axes = [true, true, true];

    if isfield(P, 'Axes') && ~isempty(P.Axes)

        Axes = logical(P.Axes(:))';

        if numel(Axes) == 1

            Axes = repmat(Axes, 1, 3);

        end

    end

    Groups = {};

    if any(strcmp(Target, {'Accelerometer', 'Both'}))

        Groups{end + 1} = {'AccelerometerX_mps2', ...
            'AccelerometerY_mps2', 'AccelerometerZ_mps2'};

    end

    if any(strcmp(Target, {'Gyroscope', 'Both'}))

        Groups{end + 1} = {'GyroscopeX_radps', ...
            'GyroscopeY_radps', 'GyroscopeZ_radps'};

    end

    Times = Stream.Data(Idx, 1);

    for g = 1:numel(Groups)

        Names = Groups{g};
        DeltaKind = resilience.normalizeSensorFaultKind(Kind);

        Delta = faultDelta(DeltaKind, Magnitude, numel(Idx), P, ...
            FaultSeed, Times);

        for a = 1:3

            if ~Axes(a)

                continue

            end

            C = col(Stream, Names{a});
            Values = Stream.Data(Idx, C);

            if strcmp(Kind, 'ScaleFactor')

                Stream.Data(Idx, C) = Values .* (1 + Delta(:, a));

            else

                Stream.Data(Idx, C) = Values + Delta(:, a);

            end

        end

    end

end

function Stream = degradeMag(Stream, Idx, P, FaultSeed)
%DEGRADEMAG Magnetometer noise / bias / transient / availability loss.

    Kind = char(P.Kind);

    if strcmp(Kind, 'AvailabilityLoss')

        Stream = setAvailable(Stream, Idx, false);
        return

    end

    Magnitude = P.Magnitude(:);

    if numel(Magnitude) == 1

        Magnitude = repmat(Magnitude, 3, 1);

    end

    % CSV stores microtesla; canonical magnitudes are tesla.
    Magnitude_uT = Magnitude * 1e6;

    Axes = [true, true, true];

    if isfield(P, 'Axes') && ~isempty(P.Axes)

        Axes = logical(P.Axes(:))';

        if numel(Axes) == 1

            Axes = repmat(Axes, 1, 3);

        end

    end

    Times = Stream.Data(Idx, 1);

    switch Kind

        case {'Noise', 'Bias'}

            DeltaKind = resilience.normalizeSensorFaultKind(Kind);

            Delta = faultDelta(DeltaKind, Magnitude_uT, numel(Idx), ...
                P, FaultSeed, Times);

        case 'TransientDisturbance'

            T0 = Times(1);
            InTransient = (Times - T0) < P.TransientDuration_s;
            Delta = repmat(Magnitude_uT', numel(Idx), 1) ...
                .* InTransient;

        otherwise

            error( ...
                'Resilience:PrepareBranchSource:UnknownMagKind', ...
                'Unknown magnetometer degradation kind "%s".', Kind);

    end

    Names = {'MagneticFieldX_uT', 'MagneticFieldY_uT', ...
        'MagneticFieldZ_uT'};

    for a = 1:3

        if ~Axes(a)

            continue

        end

        C = col(Stream, Names{a});
        Stream.Data(Idx, C) = Stream.Data(Idx, C) + Delta(:, a);

    end

    if strcmp(Kind, 'Noise')

        % Noise is recorded; no availability change.

    end

end

function Warnings = verifyAndRepairMatCopies(SourceRunDir, DestRunDir)
%VERIFYANDREPAIRMATCOPIES Pin and verify copied MAT files.
%
%   On Windows/OneDrive a freshly copied file can transiently appear
%   as an invalid/unopenable placeholder while the sync engine
%   processes it (observed as MATLAB:whos:notValidMatFile during the
%   branch run, recovering minutes later). Two defenses:
%     1. pin the tree ("Always keep on this device", attrib +P) so the
%        content is never converted to a cloud placeholder;
%     2. settle-verify every .mat with the SAME whos access pattern the
%        protected telemetry reader uses, retrying with pauses and
%        re-copying on failure.

    Warnings = {};

    try

        system(sprintf('attrib +P /S /D "%s"', DestRunDir));

    catch

    end

    Mats = dir(fullfile(DestRunDir, '**', '*.mat'));

    for k = 1:numel(Mats)

        DstFile = fullfile(Mats(k).folder, Mats(k).name);
        Rel = strrep(DstFile, DestRunDir, '');
        SrcFile = fullfile(SourceRunDir, Rel);
        Settled = false;

        for Attempt = 1:5

            if matFileWhosReadable(DstFile)

                Settled = true;

                if Attempt > 1

                    Warnings{end + 1} = sprintf( ...
                        ['MAT copy settled after %d retries ', ...
                        '(OneDrive placeholder window): %s'], ...
                        Attempt - 1, Rel); %#ok<AGROW>

                end

                break

            end

            pause(2);

            try

                hydrateFile(SrcFile);

            catch

            end

            try

                if isfile(DstFile)
                    delete(DstFile);
                end

            catch

            end

            try

                copyOneFileBytes(SrcFile, DstFile);

            catch

            end

        end

        if ~Settled

            error( ...
                'Resilience:PrepareBranchSource:UnreadableMatCopy', ...
                ['Copied MAT file "%s" did not settle to a readable ', ...
                'state within the retry budget (never used as data).'], ...
                Rel);

        end

    end

end

function Ok = matFileWhosReadable(File)
%MATFILEWHOSREADABLE Readability via whos (same as the telemetry reader).

    Ok = false;

    try

        Info = whos('-file', File);

        Ok = ~isempty(Info);

    catch

        Ok = false;

    end

end

function Ok = matFileReadable(File)
%MATFILEREADABLE Quick readability check via the MAT header.

    Ok = false;

    try

        Fid = fopen(File, 'r');

        if Fid < 0
            return
        end

        Head = fread(Fid, 8, '*char')';
        fclose(Fid);
        Ok = strncmp(Head, 'MATLAB', 6);

    catch

        Ok = false;

    end

end

function hydrateFile(File)
%HYDRATEFILE Force on-demand content download by reading the file.

    Fid = fopen(File, 'r');

    if Fid < 0
        error('Resilience:PrepareBranchSource:HydrateFailed', ...
            'Cannot open "%s".', File);
    end

    Cleaner = onCleanup(@() fclose(Fid));

    fread(Fid, inf, '*uint8');

end

function copyTreeBytes(SrcDir, DstDir)
%COPYTREEBYTES Byte-level recursive file copy with MAT header checks.

    if ~isfolder(DstDir)

        [Ok, Msg] = mkdir(DstDir);

        if ~Ok

            error( ...
                'Resilience:PrepareBranchSource:CopyFailed', ...
                'Cannot create "%s": %s', DstDir, Msg);

        end

    end

    Entries = dir(SrcDir);

    for k = 1:numel(Entries)

        Name = Entries(k).name;

        if strcmp(Name, '.') || strcmp(Name, '..')

            continue

        end

        Src = fullfile(SrcDir, Name);
        Dst = fullfile(DstDir, Name);

        if Entries(k).isdir

            copyTreeBytes(Src, Dst);

        else

            copyOneFileBytes(Src, Dst);

        end

    end

end

function copyOneFileBytes(Src, Dst)
%COPYONEFILEBYTES Copy one file through explicit byte I/O.

    Fin = fopen(Src, 'r');

    if Fin < 0

        error( ...
            'Resilience:PrepareBranchSource:CopyFailed', ...
            'Cannot open source file "%s" for reading.', Src);

    end

    CleanerIn = onCleanup(@() fclose(Fin));
    Bytes = fread(Fin, inf, '*uint8');

    Fout = fopen(Dst, 'w');

    if Fout < 0

        error( ...
            'Resilience:PrepareBranchSource:CopyFailed', ...
            'Cannot open destination file "%s" for writing.', Dst);

    end

    CleanerOut = onCleanup(@() fclose(Fout));
    fwrite(Fout, Bytes, 'uint8');
    clear CleanerOut;
    clear CleanerIn;

    [~, ~, Ext] = fileparts(Dst);

    if strcmpi(Ext, '.mat') && ~matFileReadable(Dst)

        error( ...
            'Resilience:PrepareBranchSource:UnreadableMatCopy', ...
            ['Copied MAT file "%s" is unreadable after byte copy ', ...
            '(never used as data).'], Dst);

    end

end
