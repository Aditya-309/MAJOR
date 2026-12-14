function Schedule = BuildEventSchedule(Events, StreamTimes, TrialSeed)
%BUILDEVENTSCHEDULE Realize a degradation event list on sample grids.
%
%   Schedule = BUILDEVENTSCHEDULE(Events, StreamTimes) computes the
%   realized sample-level schedule of the validated event list against the
%   ACTUAL measurement time vectors of the source.
%
%   Schedule = BUILDEVENTSCHEDULE(Events, StreamTimes, TrialSeed) uses
%   TrialSeed (nonnegative integer, default 0) to derive deterministic
%   per-event fault random streams for stochastic realizations (seeded
%   dropout, injected noise). Seed derivation is recorded in the output.
%
%   StreamTimes - struct with fields GNSS, IMU, Magnetometer (Nx1 time
%   vectors in seconds, as recorded in the source telemetry).
%   Events      - struct array from resilience.ResilienceConfig.
%
%   Output Schedule.Events(k) fields:
%       .Label, .Type, .Params           - copied from the request
%       .RequestedWindow_s               - [Start End] as configured
%                                          (End may be Inf)
%       .RealizedWindow_s                - [first last] affected SAMPLE
%       .StreamName                      - 'GNSS' | 'IMU' | 'Magnetometer'
%       .SampleIdx                       - affected sample indices
%       .RowsAffected                    - numel(SampleIdx)
%       .RowsTotal                       - stream sample count
%       .RealizationNotes                - cellstr of semantics applied
%       .FaultSeed                       - derived seed used (NaN if none)
%
%   Event boundary semantics (frozen):
%       - ordinary windows are half-open [start, end);
%       - End_s = Inf realizes "until flight end" and INCLUDES the final
%         eligible sample;
%       - sample masks use the ACTUAL recorded sample timestamps.
%
%   This function computes PLANS ONLY: it never modifies data.
%
%   See also: ResilienceConfig, ValidateExperimentConfig,
%   PrepareBranchSource.

    if nargin < 3 || isempty(TrialSeed)

        TrialSeed = 0;

    end

    if ~(isnumeric(TrialSeed) && isscalar(TrialSeed) ...
            && isfinite(TrialSeed) && TrialSeed >= 0 ...
            && TrialSeed == fix(TrialSeed))

        error( ...
            'Resilience:BuildEventSchedule:InvalidTrialSeed', ...
            'TrialSeed must be a nonnegative integer scalar.');

    end

    if ~isstruct(Events) || ~isstruct(StreamTimes)

        error( ...
            'Resilience:BuildEventSchedule:InvalidInput', ...
            'Events and StreamTimes must be structures.');

    end

    Schedule = struct();
    Schedule.TrialSeed = TrialSeed;
    Schedule.SeedDerivation = [ ...
        'FaultSeed(k) = mod(TrialSeed*1009 + k*7919, 2^31-1) in ', ...
        'double arithmetic; each fault stream is an independent ', ...
        'RandStream(''mt19937ar'', FaultSeed(k)).'];
    Schedule.Events = struct( ...
        'Label', {}, 'Type', {}, 'Params', {}, ...
        'RequestedWindow_s', {}, 'RealizedWindow_s', {}, ...
        'StreamName', {}, 'SampleIdx', {}, 'RowsAffected', {}, ...
        'RowsTotal', {}, 'RealizationNotes', {}, 'FaultSeed', {});

    for k = 1:numel(Events)

        E = Events(k);
        Type = char(E.Type);
        Notes = {};
        FaultSeed = NaN;

        switch Type

            case {'GNSSCompleteLoss', 'GNSSIntermittent', ...
                    'GNSSPartialLoss', 'GNSSCorruption'}

                StreamName = 'GNSS';
                Times = StreamTimes.GNSS(:);

            case 'IMUDegradation'

                StreamName = 'IMU';
                Times = StreamTimes.IMU(:);

            case 'MagnetometerDegradation'

                StreamName = 'Magnetometer';
                Times = StreamTimes.Magnetometer(:);

            otherwise

                error( ...
                    'Resilience:BuildEventSchedule:UnknownEventType', ...
                    'Unknown event type "%s".', Type);

        end

        [Idx, Notes] = windowMask(Times, E.Start_s, E.End_s, Notes);
        Notes{end + 1} = sprintf( ...
            'Window semantics: %s.', windowSemanticsText(E.End_s));

        switch Type

            case 'GNSSCompleteLoss'

                Notes{end + 1} = [ ...
                    'Realization: GNSS.Available = false on affected ', ...
                    'samples (measurement unavailability).'];

            case 'GNSSIntermittent'

                P = E.Params;

                if strcmp(char(P.Mode), 'Periodic')

                    Idx = periodicMask(Times, Idx, P.OnDuration_s, ...
                        P.OffDuration_s);
                    Notes{end + 1} = sprintf( ...
                        ['Realization: deterministic periodic on/off ', ...
                         '(off first): unavailable for %.3f s, ', ...
                         'available for %.3f s, repeating inside the ', ...
                         'window; GNSS.Available = false on off ', ...
                         'samples.'], P.OffDuration_s, P.OnDuration_s);

                else

                    FaultSeed = deriveSeed(TrialSeed, k);
                    Stream = RandStream('mt19937ar', 'Seed', FaultSeed);
                    Drop = rand(Stream, numel(Idx), 1) ...
                        < P.DropProbability;
                    Idx = Idx(Drop);
                    Notes{end + 1} = sprintf( ...
                        ['Realization: seeded per-sample dropout ', ...
                         '(probability %.4f) from fault stream seed ', ...
                         '%d; GNSS.Available = false on dropped ', ...
                         'samples.'], P.DropProbability, FaultSeed);

                end

            case 'GNSSPartialLoss'

                Notes{end + 1} = sprintf( ...
                    ['Realization: %s measurement channels set to ', ...
                     'NaN on affected samples (recorded as ', ...
                     'not-measured). Position and velocity eligibility ', ...
                     'is preserved per type: the unaffected channel ', ...
                     'group stays eligible. Requires the branch ', ...
                     'per-type eligibility measurement policy ', ...
                     '(RequiredFlagsTrue without ''MeasurementValid'').'], ...
                    char(E.Params.DeniedChannels));

            case 'GNSSCorruption'

                Notes{end + 1} = corruptionNote(E.Params);

                if strcmp(char(E.Params.Kind), 'NoiseIncrease')

                    FaultSeed = deriveSeed(TrialSeed, k);

                end

            case 'IMUDegradation'

                Notes{end + 1} = sprintf( ...
                    ['Realization: %s %s applied additively on the ', ...
                     'realistic IMU telemetry inside the window ', ...
                     '(explicit SI units; source values preserved in ', ...
                     'the immutable source copy).'], ...
                    char(E.Params.Target), char(E.Params.Kind));

                if strcmp(char(E.Params.Kind), 'Noise')

                    FaultSeed = deriveSeed(TrialSeed, k);

                end

            case 'MagnetometerDegradation'

                Notes{end + 1} = sprintf( ...
                    'Realization: magnetometer %s inside the window.', ...
                    char(E.Params.Kind));

                if strcmp(char(E.Params.Kind), 'Noise')

                    FaultSeed = deriveSeed(TrialSeed, k);

                end

        end

        Row = struct();
        Row.Label = E.Label;
        Row.Type = Type;
        Row.Params = E.Params;
        Row.RequestedWindow_s = [E.Start_s, E.End_s];
        Row.StreamName = StreamName;
        Row.SampleIdx = Idx(:);
        Row.RowsAffected = numel(Idx);
        Row.RowsTotal = numel(Times);
        Row.RealizationNotes = Notes;
        Row.FaultSeed = FaultSeed;

        if isempty(Idx)

            Row.RealizedWindow_s = [NaN, NaN];

        else

            Row.RealizedWindow_s = [Times(Idx(1)), Times(Idx(end))];

        end

        if isempty(Schedule.Events)

            Schedule.Events = Row;

        else

            Schedule.Events(end + 1) = Row;

        end

    end

end

function [Idx, Notes] = windowMask(Times, Start, End, Notes)
%WINDOWMASK Sample indices inside the event window.

    if isinf(End)

        % Until flight end: includes the final eligible sample.
        Mask = Times >= Start - 1e-12;

    else

        % Half-open [start, end).
        Mask = (Times >= Start - 1e-12) & (Times < End - 1e-12);

    end

    Idx = find(Mask);

    if isempty(Idx)

        Notes{end + 1} = [ ...
            'Warning: the requested window contains no source ', ...
            'samples (no rows affected).'];

    end

end

function Text = windowSemanticsText(End)
%WINDOWSEMANTICSTEXT Human-readable boundary semantics.

    if isinf(End)

        Text = [ ...
            'until flight end (final eligible sample included)'];

    else

        Text = 'half-open [start, end)';

    end

end

function Idx = periodicMask(Times, Idx, OnDuration, OffDuration)
%PERIODICMASK Deterministic periodic unavailability (off first).
%
%   Affected samples are the UNAVAILABLE (off) samples:
%   phase in [0, OffDuration) after the window start is the off phase.

    if isempty(Idx)

        return

    end

    T0 = Times(Idx(1));
    Cycle = OnDuration + OffDuration;
    Phase = mod(Times(Idx) - T0, Cycle);
    Keep = Phase < OffDuration;
    Idx = Idx(Keep);

end

function Note = corruptionNote(P)
%CORRUPTIONNOTE Recorded corruption semantics.

    Note = sprintf( ...
        ['Realization: %s GNSS corruption (%s) on channels %s; ', ...
         'magnitude %s; values remain subject to the existing ', ...
         'preprocessing quality checks and innovation gating.'], ...
        char(P.Kind), semanticsText(P), channelText(P), ...
        mat2str(P.Magnitude));

end

function Text = semanticsText(P)
%SEMANTICSTEXT Additive or multiplicative semantics of a parameter set.

    if isfield(P, 'Semantics')

        Text = char(P.Semantics);

    elseif isfield(P, 'Kind') && strcmp(char(P.Kind), 'ScaleFactor')

        Text = 'multiplicative (1 + k)';

    else

        Text = 'additive on realized sensor values';

    end

end

function Text = channelText(P)
%CHANNELTEXT Affected channel group of a corruption parameter set.

    if isfield(P, 'Channels')

        Text = char(P.Channels);

    else

        Text = 'Both (position and velocity)';

    end

end

function Seed = deriveSeed(TrialSeed, EventIndex)
%DERIVESEED Deterministic fault-stream seed (double arithmetic).

    Seed = mod(TrialSeed * 1009 + EventIndex * 7919, 2^31 - 1);

end
