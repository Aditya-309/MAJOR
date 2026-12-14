function Recovery = AnalyzeRecovery(Modes, Updates, Schedule, ...
    RecoveryConfig, Availability, EvalError, FlightEnd_s)
%ANALYZERECOVERY Outage recovery events and outcomes (Block 11).
%
%   Recovery = ANALYZERECOVERY(Modes, Updates, Schedule,
%   RecoveryConfig, Availability, EvalError, FlightEnd_s) records, per
%   scheduled degradation window, the recovery timeline required by the
%   design document:
%
%       scheduled outage start (evaluation-side label only)
%       actual measurement loss
%       last accepted GNSS correction before loss
%       scheduled outage end (or flight end for until-flight-end)
%       measurement availability restoration
%       measurement eligibility restoration
%       first accepted GNSS correction after restoration
%       sustained operational recovery (onset + confirmation)
%       sustained accuracy recovery (truth-based, evaluator only)
%       interrupted / unsuccessful / unobserved recovery outcomes
%
%   Inputs:
%       Modes      - from MonitorNavigationModes (causal)
%       Updates    - per-update records (Time_s, Type, Outcome)
%       Schedule   - event schedule (BuildEventSchedule); requested and
%                    realized windows are used ONLY here, in evaluation
%       RecoveryConfig - Config.Recovery (Operational/Accuracy criteria)
%       Availability   - struct('Time_s', Nx1, 'Available', Nx1) for the
%                    GNSS stream (preprocessed source availability), or
%                    [] when availability-level data is unavailable
%       EvalError  - struct('Time_s', Nx1, 'PositionError3D_m', Nx1) from
%                    the independent evaluator, or [] when truth-based
%                    assessment is not requested
%       FlightEnd_s - source flight end (s)
%
%   Recovery outcomes (Recovery(k).Outcome):
%       'SustainedOperationalRecovery' - criterion met and held
%       'InterruptedRecovery'          - recovery broke down again
%       'NeverAcceptedBeforeFlightEnd' - censored by flight end
%       'NotObservableFlightEnd'       - until-flight-end outage
%       'NoObservedLoss'               - window produced no observed loss
%       'NotAssessed'                  - no criterion supplied
%
%   Accuracy recovery uses TRUTH only inside this evaluator; it is never
%   an operational input. When the accuracy criterion is not supplied the
%   assessment is 'NotAssessed' - no default threshold is invented.
%
%   See also: MonitorNavigationModes, BuildEventSchedule, AnalyzeBranch.

    if nargin < 5

        Availability = [];

    end

    if nargin < 6

        EvalError = [];

    end

    Recovery = struct( ...
        'Label', {}, 'Type', {}, 'RequestedWindow_s', {}, ...
        'RealizedWindow_s', {}, 'ScheduledStart_s', {}, ...
        'ScheduledEnd_s', {}, 'ActualMeasurementLoss_s', {}, ...
        'LastAcceptedGNSSCorrection_s', {}, ...
        'AvailabilityRestoration_s', {}, ...
        'EligibilityRestoration_s', {}, ...
        'FirstAcceptedGNSSCorrection_s', {}, ...
        'OperationalRecoveryOnset_s', {}, ...
        'OperationalRecoveryConfirmed_s', {}, ...
        'OperationalOutcome', {}, ...
        'AccuracyRecoveryOnset_s', {}, ...
        'AccuracyRecoveryConfirmed_s', {}, ...
        'AccuracyOutcome', {}, 'Notes', {});

    if isfield(Updates, 'Time_s')

        UTime = Updates.Time_s(:);
        UType = Updates.Type(:);
        UOutcome = Updates.Outcome(:);

    else

        UTime = zeros(0, 1);
        UType = zeros(0, 1);
        UOutcome = cell(0, 1);

    end

    Accepted = strcmp(UOutcome, 'Applied') & ...
        ((UType == 2) | (UType == 3));

    MTime = Modes.Time_s(:);
    MUsable = Modes.Evidence.UsableGNSS(:);
    MMode = Modes.Mode(:);

    for k = 1:numel(Schedule.Events)

        Ev = Schedule.Events(k);
        Start = Ev.RequestedWindow_s(1);
        End = Ev.RequestedWindow_s(2);
        UntilEnd = isinf(End);

        if UntilEnd

            EndEff = FlightEnd_s;

        else

            EndEff = End;

        end

        R = emptyRecord();
        R.Label = Ev.Label;
        R.Type = Ev.Type;
        R.RequestedWindow_s = Ev.RequestedWindow_s;
        R.RealizedWindow_s = Ev.RealizedWindow_s;
        R.ScheduledStart_s = Start;
        R.ScheduledEnd_s = EndEff;

        %% Actual measurement loss (causal evidence inside the window)

        LossIdx = find(MTime >= Start - 1e-12 & ...
            MTime < EndEff + 1e-12 & ~MUsable, 1, 'first');

        if isempty(LossIdx)

            R.ActualMeasurementLoss_s = NaN;
            R.OperationalOutcome = 'NoObservedLoss';
            R.AccuracyOutcome = 'NoObservedLoss';
            R.Notes{end + 1} = [ ...
                'No causal evidence of measurement loss inside the ', ...
                'scheduled window (e.g. a corruption event leaves ', ...
                'measurements available).'];

        else

            R.ActualMeasurementLoss_s = MTime(LossIdx);

        end

        %% Last accepted GNSS correction before loss

        if isfinite(R.ActualMeasurementLoss_s)

            Before = Accepted & (UTime <= R.ActualMeasurementLoss_s + 1e-12);

            if any(Before)

                R.LastAcceptedGNSSCorrection_s = ...
                    UTime(find(Before, 1, 'last'));

            end

        else

            Before = Accepted & (UTime <= EndEff + 1e-12);

            if any(Before)

                R.LastAcceptedGNSSCorrection_s = ...
                    UTime(find(Before, 1, 'last'));

            end

        end

        %% Restorations after the scheduled end

        if UntilEnd

            R.OperationalOutcome = 'NotObservableFlightEnd';
            R.AccuracyOutcome = accuracyOutcomeDefault(RecoveryConfig);
            R.Notes{end + 1} = [ ...
                'Outage continues until flight end: recovery is not ', ...
                'observable in this flight and is not assigned a ', ...
                'recovery time.'];

        else

            if ~isempty(Availability) && isfield(Availability, 'Time_s')

                AvailMask = Availability.Available(:) & ...
                    (Availability.Time_s(:) > EndEff - 1e-12);

                if any(AvailMask)

                    R.AvailabilityRestoration_s = ...
                        Availability.Time_s(find(AvailMask, 1, 'first'));

                end

            else

                R.Notes{end + 1} = [ ...
                    'Availability-level series not supplied: ', ...
                    'availability restoration not assessed.'];

            end

            EligIdx = find(MTime > EndEff - 1e-12 & ...
                Modes.Evidence.EligibleGNSSPosition(:) > 0 ...
                | (MTime > EndEff - 1e-12 & ...
                Modes.Evidence.EligibleGNSSVelocity(:) > 0), 1, 'first');

            if ~isempty(EligIdx)

                R.EligibilityRestoration_s = MTime(EligIdx);

            end

            After = Accepted & (UTime > EndEff - 1e-12);

            if any(After)

                R.FirstAcceptedGNSSCorrection_s = ...
                    UTime(find(After, 1, 'first'));

            end

            %% Sustained operational recovery

            [Onset, Confirmed, Outcome, Note] = sustainedOperational( ...
                RecoveryConfig, MTime, MMode, MUsable, UTime, Accepted, ...
                EndEff, FlightEnd_s, UntilEnd);

            R.OperationalRecoveryOnset_s = Onset;
            R.OperationalRecoveryConfirmed_s = Confirmed;
            R.OperationalOutcome = Outcome;

            if ~isempty(Note)

                R.Notes{end + 1} = Note;

            end

            if ~strncmpi(char(Ev.Type), 'GNSS', 4)

                % GNSS outage windows and other sensor-degradation
                % windows remain distinguishable: recovery times for a
                % non-GNSS sensor window are assessed against the
                % GNSS-based navigation service (the configured
                % operational criterion uses accepted GNSS updates).
                R.Notes{end + 1} = [ ...
                    'Non-GNSS sensor window: the recorded recovery ', ...
                    'times and outcomes describe GNSS-based ', ...
                    'navigation-service recovery after this window.'];

            end

        end

        %% Sustained accuracy recovery (truth-based; evaluator only)

        [AOnset, AConfirmed, AOutcome] = sustainedAccuracy( ...
            RecoveryConfig, EvalError, EndEff, FlightEnd_s, UntilEnd);

        R.AccuracyRecoveryOnset_s = AOnset;
        R.AccuracyRecoveryConfirmed_s = AConfirmed;
        R.AccuracyOutcome = AOutcome;

        if isempty(Recovery)

            Recovery = R;

        else

            Recovery(end + 1) = R; %#ok<AGROW>

        end

    end

end

function R = emptyRecord()
%EMPTYRECORD One recovery record with NaN scalars.

    R = struct( ...
        'Label', '', 'Type', '', 'RequestedWindow_s', [NaN, NaN], ...
        'RealizedWindow_s', [NaN, NaN], 'ScheduledStart_s', NaN, ...
        'ScheduledEnd_s', NaN, 'ActualMeasurementLoss_s', NaN, ...
        'LastAcceptedGNSSCorrection_s', NaN, ...
        'AvailabilityRestoration_s', NaN, ...
        'EligibilityRestoration_s', NaN, ...
        'FirstAcceptedGNSSCorrection_s', NaN, ...
        'OperationalRecoveryOnset_s', NaN, ...
        'OperationalRecoveryConfirmed_s', NaN, ...
        'OperationalOutcome', 'NotAssessed', ...
        'AccuracyRecoveryOnset_s', NaN, ...
        'AccuracyRecoveryConfirmed_s', NaN, ...
        'AccuracyOutcome', 'NotAssessed', 'Notes', {{}});

end

function Outcome = accuracyOutcomeDefault(RecoveryConfig)
%ACCURACYOUTCOMEDEFAULT Outcome label when recovery is unobservable.

    Outcome = 'NotObservableFlightEnd';

    if ~accuracyEnabled(RecoveryConfig)

        Outcome = 'NotAssessed';

    end

end

function TF = accuracyEnabled(RecoveryConfig)
%ACCURACYENABLED True when an accuracy criterion is configured.

    TF = isstruct(RecoveryConfig) && ...
        isfield(RecoveryConfig, 'Accuracy') && ...
        isfield(RecoveryConfig.Accuracy, 'Enabled') && ...
        RecoveryConfig.Accuracy.Enabled && ...
        isfield(RecoveryConfig.Accuracy, 'PositionBound_m') && ...
        ~isempty(RecoveryConfig.Accuracy.PositionBound_m);

end

function TF = operationalEnabled(RecoveryConfig)
%OPERATIONALENABLED True when an operational criterion is configured.

    TF = isstruct(RecoveryConfig) && ...
        isfield(RecoveryConfig, 'Operational') && ...
        isfield(RecoveryConfig.Operational, 'Enabled') && ...
        RecoveryConfig.Operational.Enabled;

end

function [Onset, Confirmed, Outcome, Note] = sustainedOperational( ...
    RecoveryConfig, MTime, MMode, MUsable, UTime, Accepted, EndEff, ...
    FlightEnd_s, UntilEnd) %#ok<INUSL>
%SUSTAINEDOPERATIONAL Operational recovery (accepted updates + dwell).

    Onset = NaN;
    Confirmed = NaN;
    Outcome = 'NotAssessed';
    Note = '';

    if UntilEnd

        Outcome = 'NotObservableFlightEnd';
        return

    end

    if ~operationalEnabled(RecoveryConfig)

        Note = [ ...
            'No operational recovery criterion supplied: sustained ', ...
            'operational recovery is not assessed (no default ', ...
            'criterion invented).'];

        % Evidence-only onset: first accepted correction after end.
        After = Accepted & (UTime > EndEff - 1e-12);

        if any(After)

            Onset = UTime(find(After, 1, 'first'));

        end

        return

    end

    Crit = RecoveryConfig.Operational;
    After = find(Accepted & (UTime > EndEff - 1e-12));

    if isempty(After)

        Outcome = 'NeverAcceptedBeforeFlightEnd';
        return

    end

    Onset = UTime(After(1));

    Dwell = [];

    if isfield(Crit, 'Dwell_s') && ~isempty(Crit.Dwell_s)

        Dwell = Crit.Dwell_s;

    end

    MinCount = 1;

    if isfield(Crit, 'MinAcceptedUpdates') && ...
            ~isempty(Crit.MinAcceptedUpdates)

        MinCount = Crit.MinAcceptedUpdates;

    end

    % Confirmation: MinCount accepted updates within the dwell window
    % after onset; a renewed degradation BEFORE confirmation records an
    % interrupted recovery (design: renewed degradation interrupts
    % recovery). After confirmation a later denial/degradation also
    % records interruption.
    % Interruption candidates: only renewed GNSS-service loss interrupts
    % GNSS recovery (mode DENIED, or DEGRADED with no usable GNSS), and
    % only strictly after the mode has entered RECOVERING - the onset
    % transition itself (DENIED -> DEGRADED -> RECOVERING as GNSS
    % returns) is not a renewed degradation. Sensor-health degradation
    % of other sensors (e.g. a magnetometer window) must not falsely
    % interrupt GNSS recovery.
    RecStart = Onset;
    iRec = find(strcmp(MMode, 'RECOVERING') & (MTime > Onset - 1e-12), ...
        1, 'first');
    if ~isempty(iRec)
        RecStart = MTime(iRec);
    end
    InterruptTime = NaN;

    for i = 1:numel(MTime)

        if MTime(i) > RecStart + 1e-12 && ...
                isGNSSServiceLoss(MMode{i}, MUsable(i))

            InterruptTime = MTime(i);
            break

        end

    end

    for j = 1:numel(After)

        Tj = UTime(After(j));

        if isfinite(InterruptTime) && Tj > InterruptTime + 1e-12

            break

        end

        WindowMask = Accepted & (UTime >= Onset - 1e-12) ...
            & (UTime <= Tj + 1e-12);

        DwellOK = true;

        if ~isempty(Dwell)

            DwellOK = (Tj - Onset) >= Dwell;

        end

        if DwellOK && sum(WindowMask) >= MinCount

            Confirmed = Tj;
            break

        end

    end

    if ~isfinite(Confirmed)

        if isfinite(InterruptTime)

            Outcome = 'InterruptedRecovery';
            Note = [ ...
                'Recovery began but a renewed degradation interrupted ', ...
                'it before the sustained criterion was confirmed.'];

        else

            Outcome = 'NeverAcceptedBeforeFlightEnd';
            Note = [ ...
                'Recovery started but the sustained criterion was not ', ...
                'confirmed before flight end (censored observation).'];

        end

        return

    end

    % Interruption after confirmation invalidates sustained recovery.
    Interrupted = false;

    for i = 1:numel(MTime)

        if MTime(i) > Confirmed + 1e-12 && ...
                isGNSSServiceLoss(MMode{i}, MUsable(i))

            Interrupted = true;
            break

        end

    end

    if Interrupted

        Outcome = 'InterruptedRecovery';

    else

        Outcome = 'SustainedOperationalRecovery';

    end

end

function [Onset, Confirmed, Outcome] = sustainedAccuracy( ...
    RecoveryConfig, EvalError, EndEff, FlightEnd_s, UntilEnd)
%SUSTAINEDACCURACY Truth-based accuracy recovery (evaluator only).

    Onset = NaN;
    Confirmed = NaN;
    Outcome = 'NotAssessed';

    if ~accuracyEnabled(RecoveryConfig)

        return

    end

    if UntilEnd

        Outcome = 'NotObservableFlightEnd';
        return

    end

    if isempty(EvalError) || ~isfield(EvalError, 'Time_s')

        Outcome = 'NotAssessed';
        return

    end

    Bound = RecoveryConfig.Accuracy.PositionBound_m;

    if numel(Bound) > 1

        Bound = Bound(1);

    end

    Dwell = Inf;

    if isfield(RecoveryConfig.Accuracy, 'Dwell_s') && ...
            ~isempty(RecoveryConfig.Accuracy.Dwell_s)

        Dwell = RecoveryConfig.Accuracy.Dwell_s;

    end

    T = EvalError.Time_s(:);
    E = EvalError.PositionError3D_m(:);
    Ok = isfinite(E) & (E <= Bound) & (T > EndEff - 1e-12);

    if ~any(Ok)

        Outcome = 'NeverAcceptedBeforeFlightEnd';
        return

    end

    Onset = T(find(Ok, 1, 'first'));

    % Confirmation: error stays within bound for Dwell seconds after
    % onset (first sustained interval).
    Beyond = find(T > Onset - 1e-12);

    for j = 1:numel(Beyond)

        Idx = Beyond(j);

        if ~Ok(Idx)

            break

        end

        if (T(Idx) - Onset) >= Dwell

            Confirmed = T(Idx);
            break

        end

    end

    if isfinite(Confirmed)

        Outcome = 'SustainedAccuracyRecovery';

    elseif FlightEnd_s > Onset

        Outcome = 'NeverAcceptedBeforeFlightEnd';

    else

        Outcome = 'NeverAcceptedBeforeFlightEnd';

    end

end


function TF = isGNSSServiceLoss(Mode, Usable)
%ISGNSSSERVICELOSS True when GNSS service is lost at this mode sample.
%   GNSS recovery is interrupted only by a renewed GNSS-service loss:
%   mode DENIED, or DEGRADED with no usable GNSS. A DEGRADED sample with
%   usable GNSS (partial aiding, or health degradation of other sensors
%   such as a magnetometer window) does not interrupt GNSS recovery.

    TF = strcmp(Mode, 'DENIED') || ...
        (strcmp(Mode, 'DEGRADED') && ~Usable);

end
