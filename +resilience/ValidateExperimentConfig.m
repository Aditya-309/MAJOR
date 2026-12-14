function Result = ValidateExperimentConfig(Config, SourceBounds)
%VALIDATEEXPERIMENTCONFIG Shared Block 11 experiment-config validator.
%
%   Result = VALIDATEEXPERIMENTCONFIG(Config) validates the experiment
%   configuration structure produced by resilience.ResilienceConfig.
%   Result = VALIDATEEXPERIMENTCONFIG(Config, SourceBounds) additionally
%   validates the event windows against the ACTUAL source timeline, with
%       SourceBounds.StartTime_s, SourceBounds.EndTime_s, and optionally
%       SourceBounds.ScenarioName, SourceBounds.LegacyGPSOutage_s
%           ([Start End] of a pre-existing generation-time outage).
%
%   Result fields:
%       .Passed        - logical
%       .Issues        - cellstr of blocking problems (empty when Passed)
%       .Warnings      - cellstr of non-blocking notes
%       .CheckedBounds - whether source-bounds rules were applied
%
%   Validation rules (design document, sections 5-6 and 10):
%       - event windows are in-range and non-negative in duration;
%         End_s = Inf realizes "until flight end" (final eligible sample
%         included); ordinary windows are half-open [start, end);
%       - overlapping events on the SAME channel group are rejected,
%         adjacent windows are allowed, simultaneous different-sensor
%         faults compose deterministically;
%       - partial GNSS loss addresses exactly 'Position' or 'Velocity';
%       - intermittent and outlier parameters are validated numerically;
%       - a GNSS-denying window may not cover the initialization window
%         (no supported causal initialization without a first GNSS fix);
%       - recovery criteria: enabled criteria must supply their numeric
%         values; disabled or incomplete criteria are reported as
%         'NotAssessed' downstream and are NOT invented here.
%
%   Both the GUI and the programmatic entry point call THIS validator.
%
%   See also: ResilienceConfig, BuildEventSchedule, RunExperiment.

    Result = struct('Passed', true, 'Issues', {{}}, 'Warnings', {{}}, ...
        'CheckedBounds', false);

    if nargin < 2

        SourceBounds = [];

    end

    if ~isstruct(Config)

        Result = fail(Result, 'Config must be a structure.');
        return

    end

    RequiredTop = {'SchemaVersion', 'Source', 'Estimators', ...
        'Branches', 'Events', 'MC', 'Recovery', 'ModeMonitoring', ...
        'Initialization', 'Output'};

    for i = 1:numel(RequiredTop)

        if ~isfield(Config, RequiredTop{i})

            Result = fail(Result, sprintf( ...
                'Config is missing required field "%s".', RequiredTop{i}));

        end

    end

    if ~isempty(Result.Issues)

        return

    end

    if ~strcmp(char(Config.SchemaVersion), '1.0')

        Result = fail(Result, sprintf( ...
            ['Unsupported schema version "%s" (supported: 1.0).'], ...
            char(Config.SchemaVersion)));

    end

    %% Source

    if ~isfield(Config.Source, 'Mode') || ...
            ~any(strcmpi(char(Config.Source.Mode), ...
            {'Registered', 'Generate'}))

        Result = fail(Result, ...
            'Source.Mode must be ''Registered'' or ''Generate''.');

    elseif strcmpi(char(Config.Source.Mode), 'Registered')

        if ~isfield(Config.Source, 'RunID') || ...
                isempty(regexp(char(Config.Source.RunID), ...
                '^Run_[0-9]+_[0-9]{8}_[0-9]{6}$', 'once'))

            Result = fail(Result, ...
                ['Source.RunID must match the RunID grammar for ', ...
                 'registered replay.']);

        end

    else

        Sel = Config.Source.ScenarioSelector;

        if ~(isnumeric(Sel) && isscalar(Sel) && isfinite(Sel) ...
                && Sel == fix(Sel) && Sel >= 1 && Sel <= 7)

            Result = fail(Result, ...
                'Source.ScenarioSelector must be an integer in 1..7.');

        end

        Seed = Config.Source.NoiseSeed;

        if ~(isnumeric(Seed) && isscalar(Seed) && isfinite(Seed) ...
                && Seed >= 0 && Seed == fix(Seed))

            Result = fail(Result, ...
                'Source.NoiseSeed must be a nonnegative integer.');

        end

    end

    %% Estimators

    Est = Config.Estimators;

    if ischar(Est) || isstring(Est)

        Est = cellstr(Est);

    end

    if ~(iscellstr(Est) && ~isempty(Est)) || ...
            ~all(ismember(Est, {'EKF', 'UKF'}))

        Result = fail(Result, ...
            ['Estimators must be a non-empty subset of {''EKF'', ', ...
             '''UKF''}.']);

    elseif numel(unique(Est)) ~= numel(Est)

        Result = fail(Result, 'Estimators must not repeat entries.');

    end

    %% Recovery criteria

    Rec = Config.Recovery;

    if ~isfield(Rec, 'Operational') || ~isfield(Rec, 'Accuracy')

        Result = fail(Result, ...
            'Recovery must define Operational and Accuracy criteria.');

    else

        if isfield(Rec.Operational, 'Enabled') && Rec.Operational.Enabled

            HasDwell = isfield(Rec.Operational, 'Dwell_s') && ...
                ~isempty(Rec.Operational.Dwell_s) && ...
                isfinite(Rec.Operational.Dwell_s) && ...
                Rec.Operational.Dwell_s > 0;
            HasCount = isfield(Rec.Operational, ...
                'MinAcceptedUpdates') && ...
                ~isempty(Rec.Operational.MinAcceptedUpdates) && ...
                isfinite(Rec.Operational.MinAcceptedUpdates) && ...
                Rec.Operational.MinAcceptedUpdates >= 1;

            if ~(HasDwell || HasCount)

                Result = fail(Result, ...
                    ['Recovery.Operational.Enabled requires ', ...
                     'Dwell_s > 0 and/or MinAcceptedUpdates >= 1.']);

            end

        end

        if isfield(Rec.Accuracy, 'Enabled') && Rec.Accuracy.Enabled

            HasPos = isfield(Rec.Accuracy, 'PositionBound_m') && ...
                ~isempty(Rec.Accuracy.PositionBound_m) && ...
                all(isfinite(Rec.Accuracy.PositionBound_m(:))) && ...
                all(Rec.Accuracy.PositionBound_m(:) > 0);

            if ~HasPos

                Result = fail(Result, ...
                    ['Recovery.Accuracy.Enabled requires ', ...
                     'PositionBound_m > 0.']);

            end

        end

    end

    %% Mode monitoring / initialization

    if ~(isfield(Config.ModeMonitoring, ...
            'MonitoringInterval_samples') && ...
            isnumeric(Config.ModeMonitoring.MonitoringInterval_samples) ...
            && isscalar(Config.ModeMonitoring.MonitoringInterval_samples) ...
            && isfinite(Config.ModeMonitoring.MonitoringInterval_samples) ...
            && Config.ModeMonitoring.MonitoringInterval_samples >= 1)

        Result = fail(Result, ...
            ['ModeMonitoring.MonitoringInterval_samples must be a ', ...
             'finite scalar >= 1.']);

    end

    if ~(isfield(Config.Initialization, 'InitWindow_s') && ...
            isnumeric(Config.Initialization.InitWindow_s) && ...
            isscalar(Config.Initialization.InitWindow_s) && ...
            isfinite(Config.Initialization.InitWindow_s) && ...
            Config.Initialization.InitWindow_s > 0)

        Result = fail(Result, ...
            'Initialization.InitWindow_s must be a finite scalar > 0.');

    end

    %% Monte Carlo

    if isfield(Config.MC, 'Enabled') && Config.MC.Enabled

        Seeds = Config.MC.Seeds;

        if ~(isnumeric(Seeds) && isvector(Seeds) && ~isempty(Seeds) ...
                && all(isfinite(Seeds)) && all(Seeds >= 0) ...
                && all(Seeds == fix(Seeds)) && numel(unique(Seeds)) ...
                == numel(Seeds))

            Result = fail(Result, ...
                ['MC.Seeds must be a vector of unique nonnegative ', ...
                 'integers.']);

        end

    end

    %% Events (structure-level rules)

    Events = Config.Events;

    if ~isstruct(Events)

        Result = fail(Result, 'Events must be a struct array.');

        return

    end

    RequiredEv = {'Type', 'Start_s', 'End_s', 'Params'};

    IssueCountBefore = numel(Result.Issues);

    for k = 1:numel(Events)

        for f = 1:numel(RequiredEv)

            if ~isfield(Events, RequiredEv{f})

                Result = fail(Result, sprintf( ...
                    'Events(%d) is missing field "%s".', k, ...
                    RequiredEv{f}));

            end

        end

        if numel(Result.Issues) > IssueCountBefore

            return

        end

        Type = char(Events(k).Type);
        ValidTypes = {'GNSSCompleteLoss', 'GNSSIntermittent', ...
            'GNSSPartialLoss', 'GNSSCorruption', 'IMUDegradation', ...
            'MagnetometerDegradation'};

        if ~any(strcmp(Type, ValidTypes))

            Result = fail(Result, sprintf( ...
                'Events(%d).Type "%s" is not supported.', k, Type));

            continue

        end

        Start = Events(k).Start_s;
        End = Events(k).End_s;

        if ~(isnumeric(Start) && isscalar(Start) && isfinite(Start) ...
                && Start >= 0)

            Result = fail(Result, sprintf( ...
                'Events(%d).Start_s must be a finite scalar >= 0.', k));

        end

        if ~(isnumeric(End) && isscalar(End) ...
                && (isinf(End) && End > 0 || isfinite(End)))

            Result = fail(Result, sprintf( ...
                ['Events(%d).End_s must be a finite scalar or +Inf ', ...
                 '(until flight end).'], k));

        elseif isfinite(End) && End <= Start

            Result = fail(Result, sprintf( ...
                ['Events(%d) has nonpositive duration ', ...
                 '(End_s must exceed Start_s).'], k));

        end

        Result = validateEventParams(Result, k, Type, Events(k).Params);

    Result = validateEventPreset(Result, k, Events(k));

    end

    %% Cross-event overlap on the same channel group

    Groups = cell(numel(Events), 1);

    for k = 1:numel(Events)

        Groups{k} = channelGroup(Events(k));

    end

    for k = 1:numel(Events)

        for j = k + 1:numel(Events)

            if ~strcmp(Groups{k}, Groups{j})

                continue

            end

            Overlap = eventsOverlap(Events(k), Events(j));

            if Overlap

                Result = fail(Result, sprintf( ...
                    ['Events(%d) and Events(%d) overlap on the same ', ...
                     'channel group "%s"; conflicting same-channel ', ...
                     'events are rejected. Adjacent windows are ', ...
                     'allowed.'], k, j, Groups{k}));

            end

        end

    end

    %% Source-bounds dependent rules

    if isempty(SourceBounds)

        Result.Warnings{end + 1} = [ ...
            'Source bounds not supplied: timeline-range and ', ...
            'initialization rules were not checked.'];

        return

    end

    Result.CheckedBounds = true;

    T0 = SourceBounds.StartTime_s;
    T1 = SourceBounds.EndTime_s;

    if isfield(SourceBounds, 'LegacyGPSOutage_s') && ...
            ~isempty(SourceBounds.LegacyGPSOutage_s)

        Legacy = SourceBounds.LegacyGPSOutage_s;

        for k = 1:numel(Events)

            if eventsOverlapWindow(Events(k), Legacy(1), Legacy(2))

                Result.Warnings{end + 1} = sprintf( ...
                    ['Events(%d) overlaps the pre-existing legacy ', ...
                     'GPS outage window [%.3f, %.3f] s of this source ', ...
                     '(legacy semantics preserved; combined effect ', ...
                     'recorded).'], k, Legacy(1), Legacy(2));

            end

        end

    end

    InitWindow = Config.Initialization.InitWindow_s;

    for k = 1:numel(Events)

        E = Events(k);

        if isfinite(E.End_s) && E.End_s > T1 + 1e-9

            Result = fail(Result, sprintf( ...
                ['Events(%d) ends at %.3f s beyond the source end ', ...
                 '(%.3f s). Outages must lie within the existing ', ...
                 'flight timeline.'], k, E.End_s, T1));

        end

        if E.Start_s > T1 + 1e-9

            Result = fail(Result, sprintf( ...
                'Events(%d) starts beyond the source end (%.3f s).', ...
                k, T1));

        end

        if isGNSSDenyingForInit(E) && ...
                eventsOverlapWindow(E, T0, T0 + InitWindow)

            Result = fail(Result, sprintf( ...
                ['Events(%d) denies GNSS during the initialization ', ...
                 'window [%.3f, %.3f] s. Initialization at flight ', ...
                 'start without GNSS is not supported by the existing ', ...
                 'causal initialization; move the window start later ', ...
                 'or extend the flight.'], k, T0, T0 + InitWindow));

        end

    end

end

function Result = fail(Result, Message)
%FAIL Record one blocking issue.

    Result.Passed = false;
    Result.Issues{end + 1} = Message;

end

function Result = validateEventPreset(Result, k, Event)
%VALIDATEEVENTPRESET Preset names must exist in the catalog when set.

    if ~isfield(Event, 'Preset') || isempty(Event.Preset)

        return

    end

    Name = char(Event.Preset);

    if any(strcmp(Name, {'', '(custom)'}))

        return

    end

    Catalog = resilience.ResilienceConfig();
    Names = {Catalog.Presets.Name};

    if ~any(strcmp(Name, Names))

        Result = fail(Result, sprintf( ...
            ['Events(%d).Preset "%s" is not in the preset catalog ', ...
             '(use ''(custom)'' for custom parameters).'], k, Name));

        return

    end

    % When Params carry a delta-producing Kind it must be executable for
    % the degradation engine (shared vocabulary via
    % normalizeSensorFaultKind). Application kinds handled directly by
    % the engine (TransientDisturbance, AvailabilityLoss) are exempt.
    if isstruct(Event.Params) && isfield(Event.Params, 'Kind')

        Kind = char(Event.Params.Kind);
        NeedsDelta = ~any(strcmp(Kind, ...
            {'TransientDisturbance', 'AvailabilityLoss'}));

        if NeedsDelta

            try

                resilience.normalizeSensorFaultKind(Kind);

            catch

                Result = fail(Result, sprintf( ...
                    ['Events(%d).Params.Kind "%s" is not executable ', ...
                     'for the degradation engine.'], k, Kind));

            end

        end

    end

end

function Result = validateEventParams(Result, k, Type, Params)
%VALIDATEEVENTPARAMS Type-specific numeric parameter checks.

    if ~isstruct(Params)

        Result = fail(Result, sprintf( ...
            'Events(%d).Params must be a structure.', k));

        return

    end

    switch Type

        case 'GNSSCompleteLoss'

            % No parameters.

        case 'GNSSIntermittent'

            Mode = '';

            if isfield(Params, 'Mode')

                Mode = char(Params.Mode);

            end

            if ~any(strcmp(Mode, {'Periodic', 'SeededDropout'}))

                Result = fail(Result, sprintf( ...
                    ['Events(%d): Params.Mode must be ''Periodic'' ', ...
                     'or ''SeededDropout''.'], k));

                return

            end

            if strcmp(Mode, 'Periodic')

                Ok = checkPositive(Params, 'OnDuration_s') && ...
                    checkPositive(Params, 'OffDuration_s');

                if ~Ok

                    Result = fail(Result, sprintf( ...
                        ['Events(%d): periodic intermittent needs ', ...
                         'OnDuration_s > 0 and OffDuration_s > 0.'], k));

                end

            else

                if ~(isfield(Params, 'DropProbability') && ...
                        isnumeric(Params.DropProbability) && ...
                        isscalar(Params.DropProbability) && ...
                        isfinite(Params.DropProbability) && ...
                        Params.DropProbability >= 0 && ...
                        Params.DropProbability <= 1)

                    Result = fail(Result, sprintf( ...
                        ['Events(%d): seeded dropout needs ', ...
                         'DropProbability in [0, 1].'], k));

                end

            end

        case 'GNSSPartialLoss'

            if ~(isfield(Params, 'DeniedChannels') && ...
                    any(strcmp(char(Params.DeniedChannels), ...
                    {'Position', 'Velocity'})))

                Result = fail(Result, sprintf( ...
                    ['Events(%d): Params.DeniedChannels must be ', ...
                     '''Position'' or ''Velocity''.'], k));

            end

        case 'GNSSCorruption'

            Kind = '';

            if isfield(Params, 'Kind')

                Kind = char(Params.Kind);

            end

            if ~any(strcmp(Kind, ...
                    {'ConstantBias', 'Ramp', 'NoiseIncrease', ...
                     'Outlier'}))

                Result = fail(Result, sprintf( ...
                    ['Events(%d): Params.Kind must be ConstantBias, ', ...
                     'Ramp, NoiseIncrease or Outlier.'], k));

                return

            end

            if checkMagnitude(Params)

                if strcmp(Kind, 'Outlier') && ...
                        ~checkPositive(Params, 'OutlierPeriod_s')

                    Result = fail(Result, sprintf( ...
                        ['Events(%d): Outlier corruption needs ', ...
                         'OutlierPeriod_s > 0.'], k));

                end

            else

                Result = fail(Result, sprintf( ...
                    ['Events(%d): Params.Magnitude must be finite ', ...
                     '(scalar or 3-vector in NED: N, E, D).'], k));

            end

        case 'IMUDegradation'

            if ~(isfield(Params, 'Target') && ...
                    any(strcmp(char(Params.Target), ...
                    {'Accelerometer', 'Gyroscope', 'Both'})))

                Result = fail(Result, sprintf( ...
                    ['Events(%d): Params.Target must be ', ...
                     '''Accelerometer'', ''Gyroscope'' or ''Both''.'], k));

            end

            Kind = '';

            if isfield(Params, 'Kind')

                Kind = char(Params.Kind);

            end

            if ~any(strcmp(Kind, ...
                    {'Noise', 'Offset', 'Drift', 'ScaleFactor'}))

                Result = fail(Result, sprintf( ...
                    ['Events(%d): Params.Kind must be Noise, Offset, ', ...
                     'Drift or ScaleFactor.'], k));

            elseif checkMagnitude(Params)

                if strcmp(Kind, 'Noise') && ...
                        ~optionalSeedOk(Params)

                    Result = fail(Result, sprintf( ...
                        ['Events(%d): optional Params.Seed must be a ', ...
                         'nonnegative integer (omitted seeds are ', ...
                         'derived deterministically from the trial ', ...
                         'seed and event index).'], k));

                end

            else

                Result = fail(Result, sprintf( ...
                    ['Events(%d): Params.Magnitude must be finite ', ...
                     '(scalar or 3-vector).'], k));

            end

        case 'MagnetometerDegradation'

            Kind = '';

            if isfield(Params, 'Kind')

                Kind = char(Params.Kind);

            end

            if ~any(strcmp(Kind, {'Noise', 'Bias', ...
                    'TransientDisturbance', 'AvailabilityLoss'}))

                Result = fail(Result, sprintf( ...
                    ['Events(%d): Params.Kind must be Noise, Bias, ', ...
                     'TransientDisturbance or AvailabilityLoss.'], k));

                return

            end

            if strcmp(Kind, 'AvailabilityLoss')

                % Availability flags only; no magnitude.

            elseif ~checkMagnitude(Params)

                Result = fail(Result, sprintf( ...
                    ['Events(%d): Params.Magnitude must be finite ', ...
                     '(scalar or 3-vector, tesla).'], k));

            elseif strcmp(Kind, 'Noise') && ~optionalSeedOk(Params)

                Result = fail(Result, sprintf( ...
                    ['Events(%d): optional Params.Seed must be a ', ...
                     'nonnegative integer (omitted seeds are derived ', ...
                     'deterministically from the trial seed and event ', ...
                     'index).'], k));

            elseif strcmp(Kind, 'TransientDisturbance') && ...
                    ~checkPositive(Params, 'TransientDuration_s')

                Result = fail(Result, sprintf( ...
                    ['Events(%d): TransientDisturbance needs ', ...
                     'TransientDuration_s > 0.'], k));

            end

    end

end

function Ok = checkPositive(Params, FieldName)
%CHECKPOSITIVE True when Params.(FieldName) is finite and > 0.

    Ok = isfield(Params, FieldName) && ...
        isnumeric(Params.(FieldName)) && ...
        isscalar(Params.(FieldName)) && ...
        isfinite(Params.(FieldName)) && Params.(FieldName) > 0;

end

function Ok = checkMagnitude(Params)
%CHECKMAGNITUDE True when Params.Magnitude is a finite scalar or 3-vector.

    Ok = isfield(Params, 'Magnitude') && ...
        isnumeric(Params.Magnitude) && ...
        isvector(Params.Magnitude) && ...
        any(numel(Params.Magnitude) == [1, 3]) && ...
        all(isfinite(Params.Magnitude(:)));

end

function Ok = optionalSeedOk(Params)
%OPTIONALSEEDOK True when Params.Seed is absent or a nonnegative integer.

    if ~isfield(Params, 'Seed') || isempty(Params.Seed)

        Ok = true;
        return

    end

    Ok = isnumeric(Params.Seed) && ...
        isscalar(Params.Seed) && isfinite(Params.Seed) && ...
        Params.Seed >= 0 && Params.Seed == fix(Params.Seed);

end

function Group = channelGroup(Event)
%CHANNELGROUP Independent channel group of one event (overlap key).

    Type = char(Event.Type);

    switch Type

        case 'GNSSCompleteLoss'

            Group = 'GNSS.All';

        case 'GNSSIntermittent'

            Group = 'GNSS.All';

        case 'GNSSPartialLoss'

            if isfield(Event.Params, 'DeniedChannels')

                Group = ['GNSS.' char(Event.Params.DeniedChannels)];

            else

                Group = 'GNSS.(unspecified)';

            end

        case 'GNSSCorruption'

            Group = 'GNSS.All';

        case 'IMUDegradation'

            if isfield(Event.Params, 'Target')

                Group = ['IMU.' char(Event.Params.Target)];

            else

                % Missing Target is rejected by validateEventParams with
                % a clear message; never crash the overlap check here.
                Group = 'IMU.(unspecified)';

            end

        case 'MagnetometerDegradation'

            Group = 'Magnetometer';

        otherwise

            Group = ['Unknown.' Type];

    end

end

function TF = isGNSSDenyingForInit(Event)
%ISGNSSDENYINGFORINIT True when the event removes GNSS position fixes
%   that the existing causal initialization ('FirstEligibleGNSSFix')
%   requires at flight start.

    Type = char(Event.Type);

    switch Type

        case {'GNSSCompleteLoss', 'GNSSIntermittent'}

            TF = true;

        case 'GNSSPartialLoss'

            TF = strcmp(char(Event.Params.DeniedChannels), 'Position');

        otherwise

            TF = false;

    end

end

function TF = eventsOverlap(A, B)
%EVENTSOVERLAP Half-open window overlap (Inf ends included).

    TF = eventsOverlapWindow(A, B.Start_s, B.End_s);

end

function TF = eventsOverlapWindow(A, WStart, WEnd)
%EVENTSOVERLAPWINDOW Overlap of event A with window [WStart, WEnd].

    AStart = A.Start_s;
    AEnd = A.End_s;

    if isinf(AEnd)

        AEnd = Inf;

    end

    if isinf(WEnd)

        WEnd = Inf;

    end

    % Half-open [start, end) with Inf ends inclusive: overlapping when
    % each window starts strictly before the other ends.
    TF = (AStart < WEnd) && (WStart < AEnd);

    % Touching boundaries (adjacent windows) do not overlap.
    if isfinite(AEnd) && isfinite(WEnd) && AStart == WEnd

        TF = false;

    end

    if isfinite(AEnd) && isfinite(WEnd) && WStart == AEnd

        TF = false;

    end

end
