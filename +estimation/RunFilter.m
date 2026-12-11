function [Forward, RunLog] = RunFilter(Filter, FilterLabel, Timeline, Config, NoiseModels, InitInfo)
%RUNFILTER Causal forward state estimation over the event timeline.
%
%   [Forward, RunLog] = RUNFILTER(Filter, FilterLabel, Timeline, Config,
%   NoiseModels, InitInfo) drives one filter (created by CreateEKF or
%   CreateUKF) through the chronological event timeline and records the
%   forward estimates, measurement innovations and diagnostics.
%
%   Processing rules (task document 11.1):
%       1. Events are processed strictly in timeline order.
%       2. Between consecutive event times the state is propagated with
%          the held IMU input (piecewise-constant ZOH: the most recent
%          ELIGIBLE IMU sample at or before the interval start) over the
%          ACTUAL dt. ProcessNoise is refreshed to Q(x, dt) before every
%          predict.
%       3. Eligible measurements are applied at their own timestamps via
%          the toolbox correct operation with the documented per-type R;
%          innovation, innovation covariance and NIS are recorded from
%          the toolbox residual operation BEFORE the correction.
%       4. No future measurement can influence an earlier estimate:
%          nothing is read outside the current event.
%       5. Magnetometer measurements are applied as attitude updates when
%         Config.Magnetometer.EnableUpdates is true; otherwise they are
%         recorded diagnostic-only. AirData is always diagnostic-only
%         (true airspeed is never fused as ground velocity).
%
%   Validity policy: an update is applied only when the timeline marked
%   the event eligible (Block 9 validity flags plus the configured flag
%   policy), the optional chi-square innovation gate accepts it (if
%   enabled), and the current estimate is valid. Every skipped update is
%   recorded with its reason - never silently dropped.
%
%   Euler pitch singularity policy: after every propagation the pitch is
%   checked against Config.State thresholds. A warning event is recorded
%   at the warning threshold; at the hard-stop threshold valid
%   propagation stops and all subsequent estimates are marked invalid
%   (the state is carried forward unchanged and flagged).
%
%   Forward fields (columnar):
%       .Time_s (Sx1), .State (Sx15), .CovDiag (Sx15), .CovFull (Sx225),
%       .Valid (Sx1), .Degraded (Sx1), .PredictCount, .FirstTime_s,
%       .LastTime_s
%   CovFull is the row-major 15x15 covariance of each step (consumed by
%   the evaluation's full-covariance NEES; not exported to CSV). Valid is
%   false for hard-stopped or hold-invalid estimates; Degraded marks
%   estimates produced on a held IMU input beyond the degraded age limit.
%   RunLog fields:
%       .Updates   - per update-type event record (applied/gated/skipped,
%                    innovation, S diagonal, NIS, z, z-predicted,
%                    correction norm, covariance trace change, stream,
%                    source row, timestamp)
%       .AirData   - air-data consistency diagnostics
%       .Events    - estimator events (warnings, hard stop, holds)
%       .HoldRecords - intervals where the IMU input was held
%       .Summary   - counts
%
%   INTERNAL function. Not part of the public Block 10 API.
%
%   See also: CreateEKF, CreateUKF, RunSmoothing, BuildMeasurementTimeline.

    Definition = estimation.StateDefinition( ...
        isfield(Config.State, 'EnableGNSSBiasStates') && ...
        Config.State.EnableGNSSBiasStates, ...
        isfield(Config.State, 'EnableGNSSVelocityBiasStates') && ...
        Config.State.EnableGNSSVelocityBiasStates);
    Events = Timeline.Events;
    Codes = Timeline.EventCodes;

    t_init = InitInfo.t_init_s;

    MagParams = struct( ...
        'Anchor', InitInfo.Anchor, ...
        'ModelYear', Config.Magnetometer.ModelYear);

    % State-only measurement bindings (swapped per update type).
    Bindings = struct();
    Bindings.GNSSPosition = struct( ...
        'Meas', @(x) estimation.MeasurementModel(x, 'GNSSPosition', []), ...
        'Jacobian', @(x) estimation.MeasurementJacobian( ...
            x, 'GNSSPosition', []), ...
        'R', NoiseModels.R.GNSSPosition, ...
        'RField', 'GNSSPosition');
    Bindings.GNSSVelocity = struct( ...
        'Meas', @(x) estimation.MeasurementModel(x, 'GNSSVelocity', []), ...
        'Jacobian', @(x) estimation.MeasurementJacobian( ...
            x, 'GNSSVelocity', []), ...
        'R', NoiseModels.R.GNSSVelocity, ...
        'RField', 'GNSSVelocity');
    Bindings.MagneticField = struct( ...
        'Meas', @(x) estimation.MeasurementModel( ...
            x, 'MagneticField', MagParams), ...
        'Jacobian', @(x) estimation.MeasurementJacobian( ...
            x, 'MagneticField', MagParams), ...
        'R', NoiseModels.R.MagneticField, ...
        'RField', 'MagneticField', ...
        'MeasBuilder', @(state) fixedFieldMeas(state, MagParams, ...
            InitInfo.Anchor, Definition.Index));

    GateEnabled = Config.MeasurementPolicy.Gate.Enabled;

    if GateEnabled
        GateThreshold = estimation.ChiSquareQuantile( ...
            Config.MeasurementPolicy.Gate.Probability, 3);
    else
        GateThreshold = Inf;
    end

    % B2 (audit): measurements consumed by the initialization are part
    % of the PRIOR and must never be applied again as independent
    % updates (reusing them double-counts the evidence). Their rows are
    % excluded from the update path and recorded explicitly.
    InitRowsUsed = [];

    if isfield(InitInfo, 'PositionSourceRowIdx') && ...
            ~isempty(InitInfo.PositionSourceRowIdx)
        InitRowsUsed(end + 1) = InitInfo.PositionSourceRowIdx;
    end

    if isfield(InitInfo, 'GNSSVelocitySourceRowIdx') && ...
            ~isempty(InitInfo.GNSSVelocitySourceRowIdx)
        InitRowsUsed(end + 1) = ...
            InitInfo.GNSSVelocitySourceRowIdx;
    end

    if isfield(InitInfo, 'Attitude') && ...
            isfield(InitInfo.Attitude, 'SourceRowsMag') && ...
            isnumeric(InitInfo.Attitude.SourceRowsMag)
        InitRowsUsed = [InitRowsUsed, ...
            InitInfo.Attitude.SourceRowsMag(:)'];
    end

    %% Optional vertical-channel trace (default OFF; read-only diagnostics)
    %
    %   Config.Debug.TraceFile (opt-in) enables a per-event CSV trace of
    %   the state/covariance around every predict and correct so the
    %   position increment identity can be verified step by step:
    %       position change = prediction contribution
    %                       + measurement-update contribution
    %   The trace ONLY READS state and covariance; it never modifies the
    %   recursion. When the field is absent the code path is untouched.
    %   Each filter writes its own file (the label is inserted before the
    %   extension) so EKF and UKF traces never interleave.
    TraceFid = -1;

    if isfield(Config, 'Debug') && isfield(Config.Debug, 'TraceFile') && ...
            ~isempty(Config.Debug.TraceFile)

        [TraceDir, TraceStem, TraceExt] = fileparts( ...
            char(Config.Debug.TraceFile));
        TracePath = fullfile(TraceDir, ...
            [TraceStem '_' FilterLabel TraceExt]);
        TraceFid = fopen(TracePath, 'w');

        if TraceFid < 0

            error( ...
                'Estimation:RunFilter:TraceFileOpenFailed', ...
                'Could not open trace file "%s" for writing.', TracePath);

        end

        fprintf(TraceFid, ['Time_s,Type,Phase,dt_s,' ...
            'pN_m,pE_m,pD_m,vN_mps,vE_mps,vD_mps,' ...
            'P_pD,P_vD,P_pDvD,' ...
            'z1,z2,z3,innov1,innov2,innov3,S1,S2,S3,' ...
            'K_pD_z1,K_pD_z2,K_pD_z3,K_vD_z1,K_vD_z2,K_vD_z3,' ...
            'Outcome\n']);

    end

    %% Preallocate recording (upper bounds)

    TotalEvents = numel(Events.Time_s);
    MaxUpdates = sum(Events.Type == Codes.GNSSPosition | ...
        Events.Type == Codes.GNSSVelocity | ...
        Events.Type == Codes.MagneticField);
    MaxAirData = sum(Events.Type == Codes.AirDataDiagnostic);

    Time_s = zeros(TotalEvents + 1, 1);
    State = zeros(TotalEvents + 1, Definition.Count);
    CovDiag = zeros(TotalEvents + 1, Definition.Count);
    % Full covariance recording (reviewer finding F4): the evaluation's
    % NEES uses the complete covariance, not only its diagonal.
    CovFull = zeros(TotalEvents + 1, Definition.Count ^ 2);
    % A3: the null-space-protected covariance is recorded SEPARATELY as a
    % labelled secondary series (never as native filter calibration).
    CovDiagProtected = zeros(TotalEvents + 1, Definition.Count);
    CovFullProtected = zeros(TotalEvents + 1, Definition.Count ^ 2);
    Valid = false(TotalEvents + 1, 1);
    Degraded = false(TotalEvents + 1, 1);
    StepCount = 0;

    % S8a: null-space variance protection. The confounded turn-on-bias
    % directions carry no information and must keep their no-information
    % variance; sequential updates leak it numerically (measured). P0 is
    % kept as the floor reference for the dynamic projection.
    ProtectionP0 = Filter.StateCovariance;

    % P1/P2 consider channel: auxiliary uncertainty propagation for the
    % non-estimated consider parameters (GNSS GM position bias, IMU
    % scale factors). No state is added; P and the cross covariance stay
    % honest about the errors these parameters induce.
    Consider = estimation.InitializeConsider(Definition, Config);

    % A2 (robustness cycle): seed the initialization cross covariance
    % between the initial position error and the GNSS GM bias b_gm. The
    % initial position is the GNSS measurement at PositionSourceTime_s,
    % so dx_p is correlated with -b_gm (GM timing correlation included;
    % see ConsiderInitCrossCovariance). The marginal P0 position block
    % gains the bias variance once (double-counting guarded).
    if Consider.Enabled && Consider.UseGNSSBias && ...
            isfield(InitInfo, 'PositionSourceTime_s') && ...
            ~isempty(InitInfo.PositionSourceTime_s)
        [Consider, Filter.StateCovariance] = ...
            estimation.ConsiderInitCrossCovariance( ...
            Consider, Filter.StateCovariance, Config, ...
            InitInfo.t_init_s, InitInfo.PositionSourceTime_s);
    end

    % Robustness cycle C: truth-independent sensor health monitoring.
    % The monitor consumes only pre-gate NIS values (recorded above);
    % it never modifies innovations, S, NIS or covariances.
    HealthMonitor = estimation.SensorHealthMonitor(Config);

    U = struct();
    U.Time_s = zeros(MaxUpdates, 1);
    U.Type = zeros(MaxUpdates, 1);
    U.Stream = cell(MaxUpdates, 1);
    U.SourceRowIdx = zeros(MaxUpdates, 1);
    U.SegmentID = zeros(MaxUpdates, 1);
    U.Outcome = cell(MaxUpdates, 1);
    U.Z = zeros(MaxUpdates, 3);
    U.ZPredicted = zeros(MaxUpdates, 3);
    U.Innovation = zeros(MaxUpdates, 3);
    U.SDiag = zeros(MaxUpdates, 3);
    % A2: full innovation covariance per update (row-major 3x3) so the
    % downstream statistics can whiten innovations and check conditioning.
    U.SFull = zeros(MaxUpdates, 9);
    U.SRCond = nan(MaxUpdates, 1);
    U.NIS = nan(MaxUpdates, 1);
    U.NISNegativeFlag = false(MaxUpdates, 1);
    U.CorrectionNorm = nan(MaxUpdates, 1);
    U.TraceChange = nan(MaxUpdates, 1);
    U.StateBefore = zeros(MaxUpdates, Definition.Count);
    UpdateCount = 0;

    A = struct();
    A.Time_s = zeros(MaxAirData, 1);
    A.SourceRowIdx = zeros(MaxAirData, 1);
    A.TAS_mps = zeros(MaxAirData, 1);
    A.Qbar_Pa = zeros(MaxAirData, 1);
    A.GroundSpeedEst_mps = zeros(MaxAirData, 1);
    A.QbarFromTAS_Pa = zeros(MaxAirData, 1);
    A.Outcome = cell(MaxAirData, 1);
    AirDataCount = 0;

    RunEvents = struct('Time_s', {}, 'Kind', {}, 'Message', {}, ...
        'SourceRowIdx', {});
    HoldRecords = struct('Start_s', {}, 'End_s', {}, 'Reason', {});

    %% Loop over events

    t_prev = t_init;
    haveIMU = false;
    AccelHeld = zeros(3, 1);
    GyroHeld = zeros(3, 1);
    HeldSince = NaN;
    StateValid = true;

    % Reviewer finding F3: seed the held propagation input from the
    % initialization provenance (the most recent eligible IMU sample at
    % or before t_init), so the first propagation interval follows the
    % documented ZOH rule instead of being lost.
    HeldIMUTime_s = NaN;
    HeldIMUSegment = NaN;
    DegradedNow = false;
    DegradedEventRecorded = false;

    if isfield(InitInfo, 'InitialIMU') && ...
            ~isempty(InitInfo.InitialIMU.Accel_mps2)
        AccelHeld = InitInfo.InitialIMU.Accel_mps2(:);
        GyroHeld = InitInfo.InitialIMU.Gyro_radps(:);
        haveIMU = true;
        HeldIMUTime_s = InitInfo.InitialIMU.Time_s;
        HeldIMUSegment = InitInfo.InitialIMU.SegmentID;
    end

    % Reviewer findings F1/F2: held-input age policy and segment
    % continuity policy.
    HoldCfg = Config.MeasurementPolicy.IMUHold;
    WarnedPitch = false;
    HardStopped = false;
    PredictCount = 0;

    for k = 1:TotalEvents

        t_e = Events.Time_s(k);

        if t_e < t_init
            continue
        end

        if HardStopped
            % Carried, flagged invalid: nothing is processed anymore.
            break
        end

        dt = t_e - t_prev;

        % Reviewer finding F2: segment continuity. A held input belongs to
        % its source segment; a discontinuous segment (Block 9 breaks the
        % stream at data gaps) must not be bridged by stale input. The
        % input is dropped at the boundary and re-established by the first
        % eligible IMU sample of the new segment.
        if haveIMU && Events.SegmentID(k) ~= HeldIMUSegment
            haveIMU = false;
            HeldSince = NaN;
            DegradedNow = false;
            DegradedEventRecorded = false;
            RunEvents(end + 1) = struct( ...
                'Time_s', t_e, 'Kind', 'SegmentTransition', ...
                'Message', sprintf( [ ...
                    'Input segment changed from %d to %d at this event; ', ...
                    'the held IMU input was dropped at the discontinuity ', ...
                    'and propagation is unavailable until an eligible ', ...
                    'IMU sample of the new segment arrives.'], ...
                    HeldIMUSegment, Events.SegmentID(k)), ...
                'SourceRowIdx', Events.SourceRowIdx(k)); %#ok<AGROW>
        end

        if dt > 0

            if ~haveIMU

                RunEvents(end + 1) = struct( ...
                    'Time_s', t_e, 'Kind', 'PropagationUnavailable', ...
                    'Message', [ ...
                        'No eligible IMU input is available before this ', ...
                        'time; propagation skipped and the event is ', ...
                        'recorded without a state update.'], ...
                    'SourceRowIdx', Events.SourceRowIdx(k)); %#ok<AGROW>

            else

                % Reviewer finding F1: bounded held-input age. The age is
                % measured at the interval END (conservative: the ZOH
                % input ages across the interval).
                HoldAge_s = t_e - HeldIMUTime_s;

                if HoldAge_s > HoldCfg.MaxInvalid_s
                    % Stale input beyond the invalid limit: valid
                    % propagation stops (same policy as the pitch hard
                    % stop); the state is carried unchanged and flagged.
                    StateValid = false;
                    DegradedNow = true;
                    RunEvents(end + 1) = struct( ...
                        'Time_s', t_e, 'Kind', 'IMUHoldInvalid', ...
                        'Message', sprintf( [ ...
                            'The held IMU input is %.3f s old, beyond ', ...
                            'the invalid limit %.3f s; propagation ', ...
                            'stopped, the state is carried unchanged ', ...
                            'and affected estimates are marked invalid.'], ...
                            HoldAge_s, HoldCfg.MaxInvalid_s), ...
                        'SourceRowIdx', Events.SourceRowIdx(k)); %#ok<AGROW>

                else

                    if HoldAge_s > HoldCfg.MaxDegraded_s
                        DegradedNow = true;

                        if ~DegradedEventRecorded
                            DegradedEventRecorded = true;
                            RunEvents(end + 1) = struct( ...
                                'Time_s', t_e, 'Kind', 'IMUHoldDegraded', ...
                                'Message', sprintf( [ ...
                                    'The held IMU input is %.3f s old, ', ...
                                    'beyond the degraded limit %.3f s; ', ...
                                    'propagation continues on the held ', ...
                                    'input and estimates are flagged ', ...
                                    'Degraded until fresh IMU data ', ...
                                    'arrives.'], ...
                                    HoldAge_s, HoldCfg.MaxDegraded_s), ...
                                'SourceRowIdx', Events.SourceRowIdx(k)); %#ok<AGROW>
                        end

                    else
                        DegradedNow = false;
                        DegradedEventRecorded = false;
                    end

                    writeTraceRow(TraceFid, t_e, Events.Type(k), ...
                        'PrePredict', dt, Filter.State, ...
                        Filter.StateCovariance, [], [], [], [], '');
                    ConsiderF = [];
                    ConsiderX = [];

                    if Consider.Enabled
                        ConsiderF = estimation.StateTransitionJacobian( ...
                            Filter.State, dt, AccelHeld, GyroHeld, ...
                            Config.Noise.GNSS.BiasCorrelationTime_s, ...
                            Config.Noise.IMU.InRunBiasCorrelationTime_s);
                        ConsiderX = Filter.State;
                    end

                    Filter.ProcessNoise = ...
                        NoiseModels.QHandle(Filter.State, dt);
                    predict(Filter, dt, AccelHeld, GyroHeld);
                    PredictCount = PredictCount + 1;

                    if Consider.Enabled
                        [PExtra, Consider] = estimation.ConsiderPredict( ...
                            Consider, ConsiderF, ConsiderX, AccelHeld, ...
                            GyroHeld, dt);
                        Filter.StateCovariance = ...
                            Filter.StateCovariance + PExtra;
                    end
                    writeTraceRow(TraceFid, t_e, Events.Type(k), ...
                        'PostPredict', dt, Filter.State, ...
                        Filter.StateCovariance, [], [], [], [], '');

                % Pitch-singularity policy on the propagated attitude.
                pitch_deg = rad2deg(Filter.State(Definition.Index.pitch));

                if abs(pitch_deg) >= Config.State.PitchHardStop_deg

                    StateValid = false;
                    HardStopped = true;
                    RunEvents(end + 1) = struct( ...
                        'Time_s', t_e, 'Kind', 'PitchHardStop', ...
                        'Message', sprintf( [ ...
                            'Pitch magnitude %.2f deg reached the hard-', ...
                            'stop threshold %.2f deg; valid propagation ', ...
                            'stopped and subsequent estimates are ', ...
                            'marked invalid.'], ...
                            abs(pitch_deg), ...
                            Config.State.PitchHardStop_deg), ...
                        'SourceRowIdx', Events.SourceRowIdx(k)); %#ok<AGROW>

                elseif abs(pitch_deg) >= Config.State.PitchWarning_deg && ...
                        ~WarnedPitch

                    WarnedPitch = true;
                    RunEvents(end + 1) = struct( ...
                        'Time_s', t_e, 'Kind', 'PitchWarning', ...
                        'Message', sprintf( [ ...
                            'Pitch magnitude %.2f deg reached the ', ...
                            'warning threshold %.2f deg.'], ...
                            abs(pitch_deg), ...
                            Config.State.PitchWarning_deg), ...
                        'SourceRowIdx', Events.SourceRowIdx(k)); %#ok<AGROW>

                end

                end

            end

        end

        t_prev = t_e;

        %% Event handling

        switch Events.Type(k)

            case Codes.IMUPropagation

                if Events.Eligible(k)

                    AccelHeld = Events.Z(k, 1:3)';
                    GyroHeld = Events.Z(k, 4:6)';
                    HeldIMUTime_s = t_e;
                    HeldIMUSegment = Events.SegmentID(k);
                    DegradedNow = false;
                    DegradedEventRecorded = false;

                    if ~haveIMU
                        haveIMU = true;
                        RunEvents(end + 1) = struct( ...
                            'Time_s', t_e, 'Kind', 'InputReestablished', ...
                            'Message', [ ...
                                'An eligible IMU sample re-established ', ...
                                'the propagation input (source row and ', ...
                                'timestamp recorded in the event).'], ...
                            'SourceRowIdx', Events.SourceRowIdx(k)); %#ok<AGROW>
                    elseif ~isnan(HeldSince)
                        HoldRecords(end + 1) = struct( ...
                            'Start_s', HeldSince, 'End_s', t_e, ...
                            'Reason', ...
                            'PreviousEligibleIMUInputHeld'); %#ok<AGROW>
                        HeldSince = NaN;
                    end

                else

                    if isnan(HeldSince)
                        HeldSince = t_prev;
                    end

                end

            case {Codes.GNSSPosition, Codes.GNSSVelocity, ...
                    Codes.MagneticField}

                UpdateCount = UpdateCount + 1;
                U.Time_s(UpdateCount) = t_e;
                U.Type(UpdateCount) = Events.Type(k);
                U.Stream{UpdateCount} = Events.Stream{k};
                U.SourceRowIdx(UpdateCount) = Events.SourceRowIdx(k);
                U.SegmentID(UpdateCount) = Events.SegmentID(k);

                [BindingName, Outcome] = resolveBinding(Events.Type(k), ...
                    Codes);

                if ismember(U.SourceRowIdx(UpdateCount), InitRowsUsed)
                    Outcome = 'UsedInInitialization';
                elseif ~Events.Eligible(k)
                    Outcome = ['Ineligible_' Events.ExclusionReason{k}];
                elseif ~StateValid
                    Outcome = 'InvalidState';
                end

                if strcmp(Outcome, 'Candidate')

                    Binding = Bindings.(BindingName);

                    % Measurement vector in model space.
                    switch BindingName

                        case 'GNSSPosition'
                            [n, e, d] = estimation.ConvertLLA2NED( ...
                                Events.Z(k, 1), Events.Z(k, 2), ...
                                Events.Z(k, 3), InitInfo.Anchor);
                            z = [n; e; d];

                        otherwise
                            z = Events.Z(k, 1:3)';

                    end

                    if isfield(Binding, 'MeasBuilder')
                        % SPEED addendum 4C: the geomagnetic reference is
                        % computed once per update at the predicted mean
                        % and held constant across the sigma points.
                        Filter.MeasurementFcn = Binding.MeasBuilder( ...
                            Filter.State);
                    else
                        Filter.MeasurementFcn = Binding.Meas;
                    end

                    if isprop(Filter, 'MeasurementJacobianFcn')
                        Filter.MeasurementJacobianFcn = Binding.Jacobian;
                    end
                    % Per-type R: the correct(filter, z, zcov) overload is
                    % not used because in R2024b the third positional
                    % argument is dispatched as measurement parameters.
                    % Setting the documented MeasurementNoise property is
                    % the supported equivalent and is identical for both
                    % filters.
                    Filter.MeasurementNoise = Binding.R;

                    zPredicted = Binding.Meas(Filter.State);
                    [Innovation, S] = residual(Filter, z);

                    % P1: for GNSS position the measurement error
                    % contains the GM bias; the honest innovation
                    % covariance carries the consider terms (cross
                    % covariance included).
                    ConsiderActive = Consider.UseGNSSBias && ...
                        strcmp(BindingName, 'GNSSPosition');
                    H = [];

                    if ConsiderActive
                        % A6 (robustness cycle): the base innovation
                        % moments S and the innovation are the TOOLBOX
                        % filter's own (sigma-point moments for the
                        % UKF). Only the consider coupling terms are
                        % added analytically; for GNSS position h is
                        % linear in the states, so H*P*H' equals the
                        % toolbox state term exactly and the full
                        % expression is exact for both filters. For any
                        % nonlinear h this would be a documented
                        % first-order coupling (not used here).
                        H = Binding.Jacobian(Filter.State);
                        Hc3 = [eye(3), zeros(3, 6)];
                        Pxc = Consider.Pxc;
                        Pc = Consider.Pc;
                        S = S + H * Pxc * Hc3' + Hc3 * Pxc' * H' + ...
                            Hc3 * Pc * Hc3';
                        S = (S + S') / 2;
                    end

                    NIS = Innovation' * (S \ Innovation);

                    % A2.8: verify innovation covariance conditioning and
                    % NIS nonnegativity; flag numerical violations rather
                    % than hiding them.
                    NISNegative = NIS < 0;

                    if NISNegative
                        NIS = 0;
                    end

                    U.Z(UpdateCount, :) = z';
                    U.ZPredicted(UpdateCount, :) = zPredicted';
                    U.Innovation(UpdateCount, :) = Innovation';
                    U.SDiag(UpdateCount, :) = diag(S)';
                    U.SFull(UpdateCount, :) = reshape(S, 1, []);
                    U.SRCond(UpdateCount) = rcond((S + S') / 2);
                    U.NIS(UpdateCount) = NIS;
                    U.NISNegativeFlag(UpdateCount) = NISNegative;

                    % Robustness cycle C: sensor health decision from
                    % the pre-gate NIS just recorded (GNSS position,
                    % GNSS velocity, magnetometer codes only).
                    HealthAction = 'Apply';

                    if HealthMonitor.Enable && any(Events.Type(k) == [2, 3, 4])
                        [HealthMonitor, ~, HealthAction] = ...
                            estimation.MonitorUpdate( ...
                            HealthMonitor, Events.Type(k), NIS, t_e);
                    end

                    IsDiagnosticOnly = ...
                        strcmp(BindingName, 'MagneticField') && ...
                        ~Config.Magnetometer.EnableUpdates;

                    if strcmp(HealthAction, 'Isolate')

                        Outcome = 'Unavailable';

                    elseif IsDiagnosticOnly

                        Outcome = 'DiagnosticOnly';

                    elseif NIS > GateThreshold

                        Outcome = 'Gated';

                    else

                        if TraceFid > 0
                            TraceH = Binding.Jacobian(Filter.State);
                            TraceP = Filter.StateCovariance;
                            TraceK = TraceP * TraceH' / ...
                                (TraceH * TraceP * TraceH' + ...
                                Filter.MeasurementNoise);
                            writeTraceRow(TraceFid, t_e, Events.Type(k), ...
                                'PreCorrect', dt, Filter.State, TraceP, ...
                                z, Innovation, diag(S), TraceK, Outcome);
                        end

                        StateBefore = Filter.State;
                        PBefore = Filter.StateCovariance;
                        TraceBefore = trace(PBefore);

                        if ConsiderActive
                            [NewState, NewP, Consider] = ...
                                estimation.ConsiderMeasurementUpdate( ...
                                StateBefore, PBefore, Consider, z, ...
                                zPredicted, H, Binding.R, S);
                            Filter.State = NewState;
                            Filter.StateCovariance = NewP;
                        else
                            correct(Filter, z);

                            if Consider.Enabled
                                Hpost = Binding.Jacobian(StateBefore);
                                Consider = estimation.ConsiderPostUpdate( ...
                                    Consider, PBefore, Hpost, S);
                            end

                        end
                        Delta = Filter.State - StateBefore;

                        U.StateBefore(UpdateCount, :) = StateBefore';
                        U.CorrectionNorm(UpdateCount) = norm(Delta);
                        U.TraceChange(UpdateCount) = ...
                            TraceBefore - trace(Filter.StateCovariance);
                        Outcome = 'Applied';

                        if TraceFid > 0
                            writeTraceRow(TraceFid, t_e, Events.Type(k), ...
                                'PostCorrect', dt, Filter.State, ...
                                Filter.StateCovariance, ...
                                z, Innovation, diag(S), TraceK, Outcome);
                        end

                    end

                end

                U.Outcome{UpdateCount} = Outcome;

            case Codes.AirDataDiagnostic

                AirDataCount = AirDataCount + 1;
                A.Time_s(AirDataCount) = t_e;
                A.SourceRowIdx(AirDataCount) = Events.SourceRowIdx(k);

                if Events.Eligible(k) && StateValid

                    TAS = Events.Z(k, 1);
                    Qbar = Events.Z(k, 2);
                    v = Filter.State(Definition.Index.vN:Definition.Index.vD);
                    GroundSpeed = norm(v);

                    % Internal AirData consistency (same-stream channels):
                    % qbar vs the standard-atmosphere dynamic pressure of
                    % the measured TAS. Diagnostic only; no wind or
                    % aerodynamic attribution is made.
                    rho = config.AircraftConfig.SeaLevelDensity;
                    A.TAS_mps(AirDataCount) = TAS;
                    A.Qbar_Pa(AirDataCount) = Qbar;
                    A.GroundSpeedEst_mps(AirDataCount) = GroundSpeed;
                    A.QbarFromTAS_Pa(AirDataCount) = 0.5 * rho * TAS ^ 2;
                    A.Outcome{AirDataCount} = 'Diagnostic';

                else

                    A.Outcome{AirDataCount} = 'Skipped';

                end

        end

        %% End of a timestamp group: record the state snapshot

        if k == TotalEvents || Events.Time_s(k + 1) > t_e

            % S8c FINAL: the no-information floors are applied to the
            % RECORDED covariance only. Feeding them back into the
            % recursion was measured to degrade navigation (position
            % RMSE 0.22 m -> 18.04 m on Run_001_20260923_182027: the
            % inflated covariance diluted the gains until the filter
            % stopped tracking clean GNSS) while the statistics looked
            % consistent. Accuracy is never traded for statistics: the
            % recursion is bit-identical to the working baseline.
            PNative = (Filter.StateCovariance + ...
                Filter.StateCovariance') / 2;
            PRec = estimation.ProtectNullSpaceCovariance( ...
                Filter.StateCovariance, ProtectionP0, Definition, ...
                t_e - t_init);

            % EXTERNAL experimental (default-OFF): vertical-only consider
            % parameter feedback. When EstimationConfig.Experimental.VerticalConsider
            % is true, the vertical (pD,baz) split variance is held at its
            % no-information prior and fed back through StateCovariance so the
            % vertical Kalman gain stays honest (fixes the vertical drift to
            % clean GNSS). The production default (false) is bit-identical to
            % the working baseline; only the vertical block is touched, never
            % horizontal. See ProtectVerticalConsiderCovariance.
            if isfield(Config, 'Experimental') && ...
                    isfield(Config.Experimental, 'VerticalConsider') && ...
                    Config.Experimental.VerticalConsider
                Filter.StateCovariance = ...
                    estimation.ProtectVerticalConsiderCovariance( ...
                        Filter.StateCovariance, ProtectionP0, Definition, ...
                        t_e - t_init);
            end

            StepCount = StepCount + 1;
            Time_s(StepCount) = t_e;
            State(StepCount, :) = Filter.State';
            CovDiag(StepCount, :) = diag(PNative)';
            CovFull(StepCount, :) = PNative(:)';
            CovDiagProtected(StepCount, :) = diag(PRec)';
            CovFullProtected(StepCount, :) = PRec(:)';
            Valid(StepCount) = StateValid;
            Degraded(StepCount) = DegradedNow;

        end

    end

    %% Final snapshot (if the loop ended on a carried invalid state)

    if StepCount == 0 || Time_s(StepCount) < t_prev

        PNative = (Filter.StateCovariance + ...
            Filter.StateCovariance') / 2;
        PRec = estimation.ProtectNullSpaceCovariance( ...
            Filter.StateCovariance, ProtectionP0, Definition, ...
            t_prev - t_init);
        StepCount = StepCount + 1;
        Time_s(StepCount) = t_prev;
        State(StepCount, :) = Filter.State';
        CovDiag(StepCount, :) = diag(PNative)';
        CovFull(StepCount, :) = PNative(:)';
        CovDiagProtected(StepCount, :) = diag(PRec)';
        CovFullProtected(StepCount, :) = PRec(:)';
        Valid(StepCount) = StateValid;
        Degraded(StepCount) = DegradedNow;

    end

    %% Trim and assemble

    Forward = struct();
    Forward.Time_s = Time_s(1:StepCount);
    Forward.State = State(1:StepCount, :);
    Forward.CovDiag = CovDiag(1:StepCount, :);
    Forward.CovFull = CovFull(1:StepCount, :);
    Forward.CovDiagProtected = CovDiagProtected(1:StepCount, :);
    Forward.CovFullProtected = CovFullProtected(1:StepCount, :);
    Forward.CovarianceNote = [ ...
        'CovDiag/CovFull are the NATIVE filter covariance (authoritative ', ...
        'calibration). CovDiagProtected/CovFullProtected carry the S8a ', ...
        'null-space variance floors (recorded-only, labelled secondary ', ...
        'series; never fed back into the recursion and never presented ', ...
        'as native filter calibration).'];
    Forward.Valid = Valid(1:StepCount);
    Forward.Degraded = Degraded(1:StepCount);
    Forward.PredictCount = PredictCount;
    Forward.FirstTime_s = t_init;
    Forward.LastTime_s = Time_s(StepCount);
    Forward.Label = FilterLabel;

    RunLog = struct();
    RunLog.Updates = trimStruct(U, UpdateCount);
    RunLog.AirData = trimStruct(A, AirDataCount);
    RunLog.Events = RunEvents;
    RunLog.HoldRecords = HoldRecords;

    % Robustness cycle C: sensor health summary (truth-independent).
    HealthSummary = struct('ImuStatus', HealthMonitor.ImuStatus, ...
        'ImuBasis', HealthMonitor.ImuBasis, 'Type', {{}});
    for hh = 1:numel(HealthMonitor.Type)
        HealthSummary.Type{hh} = struct( ...
            'Code', hh, ...
            'Status', HealthMonitor.Type(hh).Status, ...
            'Updates', HealthMonitor.Type(hh).Updates, ...
            'Detections', HealthMonitor.Type(hh).Detections, ...
            'Isolations', HealthMonitor.Type(hh).Isolations, ...
            'Events', {HealthMonitor.Type(hh).Events});
    end
    RunLog.SensorHealth = HealthSummary;

    % A2.2: explicit separation of every measurement category - applied,
    % gated, diagnostic-only, unavailable (ineligible by flags) and
    % invalid (invalid state) - never folded into one skip count.
    OutcomeAll = U.Outcome(1:UpdateCount);
    RunLog.Summary = struct( ...
        'FilterLabel', FilterLabel, ...
        'StepCount', StepCount, ...
        'PredictCount', PredictCount, ...
        'UpdateEvents', UpdateCount, ...
        'UpdatesApplied', sum(strcmp(OutcomeAll, 'Applied')), ...
        'UpdatesGated', sum(strcmp(OutcomeAll, 'Gated')), ...
        'UpdatesDiagnosticOnly', sum(strcmp( ...
            OutcomeAll, 'DiagnosticOnly')), ...
        'UpdatesInvalidState', sum(strcmp( ...
            OutcomeAll, 'InvalidState')), ...
        'UpdatesUsedInInitialization', sum(strcmp( ...
            OutcomeAll, 'UsedInInitialization')), ...
        'UpdatesUnavailable', sum(startsWith(OutcomeAll, 'Ineligible_')), ...
        'UpdatesSkipped', UpdateCount - ...
            sum(ismember(OutcomeAll, ...
            {'Applied', 'Gated', 'DiagnosticOnly'})), ...
        'GateEnabled', GateEnabled, ...
        'GateThreshold', GateThreshold, ...
        'NISNegativeFlagged', sum(U.NISNegativeFlag(1:UpdateCount)), ...
        'PreInitializationEvents', sum(Events.Time_s < t_init), ...
        'HardStopped', HardStopped, ...
        'WarningsPitch', WarnedPitch);

    if TraceFid > 0
        fclose(TraceFid);
    end

end

%% Local helpers

function [BindingName, Outcome] = resolveBinding(TypeCode, Codes)
    if TypeCode == Codes.GNSSPosition
        BindingName = 'GNSSPosition';
    elseif TypeCode == Codes.GNSSVelocity
        BindingName = 'GNSSVelocity';
    else
        BindingName = 'MagneticField';
    end

    Outcome = 'Candidate';
end

function S = trimStruct(S, Count)
    Fields = fieldnames(S);

    for Index = 1:numel(Fields)

        Value = S.(Fields{Index});

        if iscell(Value)
            S.(Fields{Index}) = Value(1:Count);
        elseif isnumeric(Value) || islogical(Value)
            S.(Fields{Index}) = Value(1:Count, :);
        end

    end
end

function Meas = fixedFieldMeas(State, MagParams, Anchor, Idx)
%FIXEDFIELDMEAS Magnetic model with the WMM reference held at the mean.
%
%   SPEED addendum 4C (user-approved): evaluates the geomagnetic
%   reference ONCE at the predicted mean position and returns a
%   measurement lambda that only rotates it per sigma point.

    [Lat, Lon, Alt] = estimation.ConvertNED2LLA( ...
        State(Idx.pN), State(Idx.pE), State(Idx.pD), Anchor);

    MP = MagParams;
    MP.B_NED_fixed = estimation.MagneticReferenceNED( ...
        Lat, Lon, Alt, MagParams.ModelYear);

    Meas = @(x) estimation.MeasurementModel(x, 'MagneticField', MP);
end

function writeTraceRow(Fid, Time_s, TypeCode, Phase, dt, State, P, ...
        z, Innovation, SDiag, K, Outcome)
%WRITETRACEROW Append one row to the optional vertical-channel trace CSV.
%
%   Read-only instrumentation: the row is formatted from values the
%   recursion already holds; the estimation state is never modified.
%   Columns: Time_s, Type, Phase, dt_s, pN, pE, pD, vN, vE, vD,
%   P_pD, P_vD, P_pDvD, z1..3, innov1..3, S1..3, K_pD_z1..3,
%   K_vD_z1..3, Outcome. Empty arguments are written as NaN.

    if Fid < 0
        return
    end

    Blank = nan(1, 3);

    if isempty(z)
        z = Blank;
    else
        z = z(:)';
    end

    if isempty(Innovation)
        Innovation = Blank;
    else
        Innovation = Innovation(:)';
    end

    if isempty(SDiag)
        SDiag = Blank;
    else
        SDiag = SDiag(:)';
    end

    if isempty(K)
        K = nan(6, 3);
    end

    fprintf(Fid, ['%.6f,%d,%s,%.9g,', ...
        '%.9g,%.9g,%.9g,%.9g,%.9g,%.9g,', ...
        '%.9g,%.9g,%.9g,', ...
        '%.9g,%.9g,%.9g,%.9g,%.9g,%.9g,%.9g,%.9g,%.9g,', ...
        '%.9g,%.9g,%.9g,%.9g,%.9g,%.9g,%s\n'], ...
        Time_s, TypeCode, Phase, dt, ...
        State(1), State(2), State(3), State(4), State(5), State(6), ...
        P(3, 3), P(6, 6), P(3, 6), ...
        z(1), z(2), z(3), ...
        Innovation(1), Innovation(2), Innovation(3), ...
        SDiag(1), SDiag(2), SDiag(3), ...
        K(3, 1), K(3, 2), K(3, 3), K(6, 1), K(6, 2), K(6, 3), Outcome);
end
