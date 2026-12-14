function Modes = MonitorNavigationModes(Timeline, Updates, ModeConfig)
%MONITORNAVIGATIONMODES Causal navigation-mode diagnostics (no truth).
%
%   Modes = MONITORNAVIGATIONMODES(Timeline, Updates, ModeConfig)
%   computes the descriptive navigation-mode series
%       NORMAL | DEGRADED | DENIED | RECOVERING
%   from CAUSAL operational records only: measurement eligibility
%   (availability and quality flags), accepted measurement updates and
%   sensor-health outcomes. NO fault schedule and NO ground truth enter
%   this function.
%
%   Inputs:
%       Timeline    - from estimation.BuildMeasurementTimeline (or a
%                     saved equivalent) with .Events and .Streams
%       Updates     - per-update records (Results.Diagnostics.Innovations
%                     .EKF or .UKF): Time_s, Type, Outcome
%       ModeConfig  - struct:
%           .MonitoringInterval_samples (>=1, default 3) - cadence-aware
%               loss detection window, in EXPECTED GNSS samples (never
%               IMU ticks)
%           .GNSSCadence_Hz ([] = derived from the timeline)
%           .OperationalCriterion - [] or struct('Dwell_s', ..,
%               'MinAcceptedUpdates', ..) used only to END the
%               RECOVERING mode; when empty, RECOVERING persists until
%               the next degradation or flight end and the recovery
%               assessment is reported 'NotAssessed' by AnalyzeRecovery
%
%   Modes fields:
%       .Time_s, .Mode (cellstr), .Status ('OK'|'Initializing'|'NoData')
%       .Transitions - struct array (Time_s, From, To, Reason)
%       .Evidence    - per evaluation point: expected/eligible/usable
%                      GNSS sample counts, accepted-update counts and
%                      the health-degradation flag
%       .Conventions - recorded interpretation rules
%
%   Modes are DIAGNOSTICS, not filter switches: nothing computed here
%   feeds back into estimation.
%
%   See also: AnalyzeRecovery, BuildEventSchedule, RunExperiment.

    if nargin < 3 || isempty(ModeConfig)

        ModeConfig = struct();

    end

    Interval = 3;

    if isfield(ModeConfig, 'MonitoringInterval_samples') && ...
            ~isempty(ModeConfig.MonitoringInterval_samples)

        Interval = ModeConfig.MonitoringInterval_samples;

    end

    Criterion = [];

    if isfield(ModeConfig, 'OperationalCriterion') && ...
            ~isempty(ModeConfig.OperationalCriterion)

        Criterion = ModeConfig.OperationalCriterion;

    end

    %% GNSS evaluation grid = actual GNSS sample times (pos events)

    Ev = Timeline.Events;
    IsGNSSPos = Ev.Type == 2;
    Times = unique(Ev.Time_s(IsGNSSPos));

    if isempty(Times)

        IsAnyGNSS = (Ev.Type == 2) | (Ev.Type == 3);
        Times = unique(Ev.Time_s(IsAnyGNSS));

    end

    %% Cadence from the actual timeline

    Cadence = NaN;

    if isfield(ModeConfig, 'GNSSCadence_Hz') && ...
            ~isempty(ModeConfig.GNSSCadence_Hz)

        Cadence = ModeConfig.GNSSCadence_Hz;

    elseif isfield(Timeline, 'Streams') && ...
            isfield(Timeline.Streams, 'GNSS') && ...
            isfield(Timeline.Streams.GNSS, 'SampleRate_Hz')

        Cadence = Timeline.Streams.GNSS.SampleRate_Hz;

    end

    if ~isfinite(Cadence) || Cadence <= 0

        if numel(Times) > 2

            Cadence = 1 / median(diff(Times));

        else

            Cadence = 10;

        end

    end

    Window_s = Interval / Cadence;

    %% Accepted-update history (causal)

    if isfield(Updates, 'Time_s')

        UTime = Updates.Time_s(:);
        UType = Updates.Type(:);
        UOutcome = Updates.Outcome(:);

    else

        UTime = zeros(0, 1);
        UType = zeros(0, 1);
        UOutcome = cell(0, 1);

    end

    IsGNSSType = (UType == 2) | (UType == 3);
    Accepted = strcmp(UOutcome, 'Applied') & IsGNSSType;
    HealthDegraded = strcmp(UOutcome, 'Unavailable') & IsGNSSType;

    %% Evaluate the mode at each GNSS sample time

    N = numel(Times);
    Mode = repmat({'NORMAL'}, N, 1);
    Status = repmat({'OK'}, N, 1);

    ExpCount = zeros(N, 1);
    EligPosCount = zeros(N, 1);
    EligVelCount = zeros(N, 1);
    Usable = false(N, 1);
    AcceptedCount = zeros(N, 1);
    HealthFlag = false(N, 1);

    PosTimes = Ev.Time_s(Ev.Type == 2);
    PosElig = Ev.Eligible(Ev.Type == 2);
    VelTimes = Ev.Time_s(Ev.Type == 3);
    VelElig = Ev.Eligible(Ev.Type == 3);

    for i = 1:N

        t = Times(i);
        InWindow = (Times > t - Window_s - 1e-12) & (Times <= t + 1e-12);
        ExpCount(i) = max(1, sum(InWindow));

        WPos = (PosTimes > t - Window_s - 1e-12) & (PosTimes <= t + 1e-12);
        WVel = (VelTimes > t - Window_s - 1e-12) & (VelTimes <= t + 1e-12);

        EligPosCount(i) = sum(PosElig(WPos));
        EligVelCount(i) = sum(VelElig(WVel));
        Usable(i) = (EligPosCount(i) + EligVelCount(i)) > 0;

        WUpd = (UTime > t - Window_s - 1e-12) & (UTime <= t + 1e-12);
        AcceptedCount(i) = sum(Accepted & WUpd);
        HealthFlag(i) = any(HealthDegraded & WUpd);

    end

    %% Mode machine (precedence: DENIED > DEGRADED > RECOVERING > NORMAL)

    PrevState = '';
    RecoveryOnset = NaN;
    Mode(1) = {'NORMAL'};

    for i = 1:N

        if ~Usable(i)

            Mode{i} = 'DENIED';

        elseif partialAiding(i, EligPosCount, EligVelCount, ExpCount)

            Mode{i} = 'DEGRADED';

        elseif HealthFlag(i)

            Mode{i} = 'DEGRADED';

        elseif strcmp(PrevState, 'DEGRADED') || ...
                strcmp(PrevState, 'DENIED') || ...
                strcmp(PrevState, 'RECOVERING')

            Mode{i} = 'RECOVERING';

        else

            Mode{i} = 'NORMAL';

        end

        if strcmp(Mode{i}, 'RECOVERING') && ...
                ~strcmp(PrevState, 'RECOVERING')

            RecoveryOnset = Times(i);

        end

        if strcmp(Mode{i}, 'RECOVERING') && ~isempty(Criterion)

            Met = criterionMet(Criterion, UTime, Accepted, ...
                RecoveryOnset, Times(i));

            if Met

                Mode{i} = 'NORMAL';

            end

        end

        PrevState = Mode{i};

    end

    %% Initialization status flag (not a mode)

    FirstAccepted = NaN;

    if any(Accepted)

        FirstAccepted = UTime(find(Accepted, 1, 'first'));

    end

    for i = 1:N

        if ~isfinite(FirstAccepted) || Times(i) < FirstAccepted

            Status{i} = 'Initializing';

        end

    end

    if isempty(Times)

        Status = {'NoData'};

    end

    %% Transitions with reasons

    Transitions = struct( ...
        'Time_s', {}, 'From', {}, 'To', {}, 'Reason', {});

    if N > 0

        Prev = Mode{1};

        for i = 2:N

            if ~strcmp(Mode{i}, Prev)

                Tr = struct();
                Tr.Time_s = Times(i);
                Tr.From = Prev;
                Tr.To = Mode{i};
                Tr.Reason = transitionReason(Prev, Mode{i}, ...
                    Usable(i), EligPosCount(i), EligVelCount(i), ...
                    ExpCount(i), HealthFlag(i), AcceptedCount(i));

                if isempty(Transitions)

                    Transitions = Tr;

                else

                    Transitions(end + 1) = Tr; %#ok<AGROW>

                end

                Prev = Mode{i};

            end

        end

    end

    Modes = struct();
    Modes.Time_s = Times;
    Modes.Mode = Mode;
    Modes.Status = Status;
    Modes.Transitions = Transitions;
    Modes.Evidence = struct( ...
        'ExpectedGNSSSamples', ExpCount, ...
        'EligibleGNSSPosition', EligPosCount, ...
        'EligibleGNSSVelocity', EligVelCount, ...
        'UsableGNSS', Usable, ...
        'AcceptedGNSSTypes23', AcceptedCount, ...
        'HealthDegradationFlag', HealthFlag);
    Modes.MonitoringWindow_s = Window_s;
    Modes.GNSSCadence_Hz = Cadence;
    Modes.OperationalCriterionUsed = ~isempty(Criterion);
    Modes.Conventions = [ ...
        'Modes are causal descriptive diagnostics computed from ', ...
        'measurement eligibility, accepted updates and health ', ...
        'outcomes only; no fault schedule and no ground truth are ', ...
        'consumed. DENIED = no usable GNSS in the cadence-aware ', ...
        'monitoring interval; DEGRADED = partial aiding or detected ', ...
        'degradation; RECOVERING = aiding resumed after ', ...
        'degraded/denied until the sustained operational criterion ', ...
        'is met (or, without a criterion, until the next ', ...
        'degradation or flight end, assessment NotAssessed).'];

end

function TF = partialAiding(i, EligPosCount, EligVelCount, ExpCount)
%PARTIALAIDING True when GNSS aiding is present but incomplete.

    TF = false;

    HasPos = EligPosCount(i) > 0;
    HasVel = EligVelCount(i) > 0;

    if HasPos ~= HasVel

        % Position-only or velocity-only aiding.
        TF = true;
        return

    end

    if HasPos && EligPosCount(i) < ExpCount(i)

        % Fewer eligible samples than the cadence expects.
        TF = true;
        return

    end

end

function Met = criterionMet(Criterion, UTime, Accepted, Onset, Now)
%CRITERIONMET Sustained operational recovery criterion evaluation.

    Met = false;

    if ~isfinite(Onset)

        return

    end

    DwellOK = true;

    if isfield(Criterion, 'Dwell_s') && ~isempty(Criterion.Dwell_s)

        DwellOK = (Now - Onset) >= Criterion.Dwell_s;

    end

    CountOK = true;

    if isfield(Criterion, 'MinAcceptedUpdates') && ...
            ~isempty(Criterion.MinAcceptedUpdates)

        InDwell = Accepted & (UTime >= Onset - 1e-12) ...
            & (UTime <= Now + 1e-12);
        CountOK = sum(InDwell) >= Criterion.MinAcceptedUpdates;

    end

    Met = DwellOK && CountOK;

end

function Reason = transitionReason(~, To, Usable, NPos, NVel, ...
    Expected, HealthDegraded, AcceptedCount)
%TRANSITIONREASON Evidence-based transition explanation.

    Reason = sprintf( ...
        ['usableGNSS=%d eligiblePos=%d eligibleVel=%d expected=%d ', ...
         'healthDegraded=%d acceptedInWindow=%d'], ...
        Usable, NPos, NVel, Expected, HealthDegraded, AcceptedCount);

    if strcmp(To, 'DENIED')

        Reason = ['No usable GNSS measurement in the cadence-aware ', ...
            'monitoring interval. ', Reason];

    elseif strcmp(To, 'DEGRADED')

        Reason = ['Partial aiding or detected sensor-health ', ...
            'degradation. ', Reason];

    elseif strcmp(To, 'RECOVERING')

        Reason = ['GNSS aiding resumed after a degraded/denied ', ...
            'interval; sustained recovery not yet confirmed. ', ...
            Reason];

    elseif strcmp(To, 'NORMAL')

        Reason = ['Required aiding available under existing health ', ...
            'logic. ', Reason];

    end

end
