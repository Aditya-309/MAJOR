function Schedule = BuildControlSchedule(Scenario, Timeline)
%BUILDCONTROLSCHEDULE Map scenario phase intent to JSBSim control commands.
%
%   Schedule = flightscenario.BuildControlSchedule(Scenario, Timeline)
%
%   Produces the deterministic control schedule that the Block 7 JSBSim
%   script builder executes for one scenario. The c172p model installed
%   with JSBSim has no autopilot (no ap/* properties), so each maneuver is
%   expressed as a bounded, time-boxed command pulse relative to the
%   trimmed initial condition established at TrimTime_s.
%
%   All command magnitudes are empirical constants calibrated against the
%   installed JSBSim c172p model (see Corrections_AF/Evidence for the
%   calibration probes). They are not free tuning parameters.
%
%   INPUT
%       Scenario : scenario definition from flightscenario.ScenarioConfig
%       Timeline : timeline from flightscenario.BuildScenarioTimeline
%
%   OUTPUT
%       Schedule : scalar struct with fields
%
%           TrimTime_s
%               Time of the initial full-trim event [s].
%
%           RampTimeConstant_s
%               Default FG_RAMP time constant used for command pulses [s].
%
%           Steps
%               1xK struct array of one-shot command steps. Each step
%               applies its channel deltas ONCE at Time_s (relative to the
%               trimmed baseline) and holds them; a later step can undo a
%               delta to return a channel toward its trim value. This
%               piecewise command model matches the empirically calibrated
%               JSBSim behaviour (a single FG_RAMP delta per step):
%                   Name                  : step label
%                   Time_s                : command application time [s]
%                   ElevatorDelta_norm    : elevator command delta
%                   AileronDelta_norm     : aileron command delta
%                   RudderDelta_norm      : rudder command delta
%                   ThrottleDelta_norm    : throttle command delta
%
%           Failure
%               Failure-trigger description (always present):
%                   Enabled               : logical scalar
%                   Type                  : char description
%                   TriggerTime_s         : trigger time [s]
%                   ElevatorCommand_norm  : absolute jammed elevator cmd
%                   ThrottleCommand_norm  : absolute throttle cmd after
%                                           trigger
%                   CutMagneto            : logical; true cuts ignition
%
%           Wind
%               Wind schedule in JSBSim native units (ft/s), or empty
%               when the scenario wind is calm:
%                   Time_s    : Mx1 knot times [s]
%                   North_fps : Mx1 north component [ft/s]
%                   East_fps  : Mx1 east component [ft/s]
%                   Down_fps  : Mx1 down component [ft/s]
%
%           Notes
%               Cell array of design notes for reporting.
%
%   The schedule is deterministic: no randomness and no hidden state.
%
%   MATLAB Version
%       MATLAB R2024b compatible.

    %% Input Validation

    if nargin ~= 2
        error( ...
            'BuildControlSchedule:InvalidInputCount', ...
            'BuildControlSchedule requires Scenario and Timeline.');
    end

    if ~isstruct(Scenario) || ~isscalar(Scenario)
        error( ...
            'BuildControlSchedule:InvalidScenario', ...
            'Scenario must be a scalar structure.');
    end

    if ~isstruct(Timeline) || ~isscalar(Timeline)
        error( ...
            'BuildControlSchedule:InvalidTimeline', ...
            'Timeline must be a scalar structure.');
    end

    RequiredScenarioFields = {'ID', 'Name', 'Controls', 'Events', 'Wind'};
    for k = 1:numel(RequiredScenarioFields)
        if ~isfield(Scenario, RequiredScenarioFields{k})
            error( ...
                'BuildControlSchedule:MissingScenarioField', ...
                'Scenario is missing required field "%s".', ...
                RequiredScenarioFields{k});
        end
    end

    if ~isfield(Timeline, 'Wind') || ~isstruct(Timeline.Wind) || ...
            ~isfield(Timeline.Wind, 'NED_mps')
        error( ...
            'BuildControlSchedule:MissingTimelineWind', ...
            'Timeline.Wind.NED_mps is required.');
    end

    %% Global schedule constants (empirically calibrated, see header)

    Schedule = struct();
    Schedule.TrimTime_s = 2.0;
    Schedule.RampTimeConstant_s = 2.0;

    % Command magnitudes calibrated against the installed JSBSim c172p
    % by executed probe sweeps (rule 10 - never invented):
    %   climb:  nose-up elevator (negative) + throttle -> clean climb with
    %           small bank/heading drift (elev -0.020, thr +0.100).
    %   turn:   one-shot aileron/rudder steps (calib su_a20_c-12): roll-in
    %           +0.020 -> bank; a -0.012 step holds a modest bank (~0.008
    %           net, ~17 deg) opposing open-loop spiral divergence; a
    %           -0.008 step rolls out wings-level (net 0). Larger aileron
    %           (>0.05) drives the c172p into a spiral dive - measured.
    %   failure: absolute jammed elevator command (nose-down) + throttle
    %           cut + engine cut.
    ClimbElevatorDelta   = -0.020;
    ClimbThrottleDelta   =  0.100;
    RollInAileronDelta   =  0.020;
    RollInRudderDelta    =  0.004;
    SustainAileronDelta  = -0.012;
    RollOutAileronDelta  = -0.008;
    RollOutRudderDelta   = -0.004;
    ComboClimbElevator   = -0.018;
    ComboClimbThrottle   =  0.090;
    ComboRollInAileron   =  0.018;
    ComboRollInRudder    =  0.0036;
    ComboSustainAileron  = -0.011;
    ComboRollOutAileron  = -0.007;
    ComboRollOutRudder   = -0.0036;
    FailureElevatorJam   =  0.300;
    FailureThrottleCut   =  0.000;

    Notes = { ...
        'c172p model has no autopilot; maneuvers are open-loop command pulses.'; ...
        'Initial full trim at TrimTime_s establishes the trimmed reference state.'; ...
        ['Command magnitudes calibrated against installed JSBSim c172p ' ...
         'probe sweeps (climb and coordinated-turn response).']; ...
        ['SustainedTurn uses a small counter-aileron trim to oppose ' ...
         'open-loop spiral-mode divergence and hold a modest bank.']};

    %% Scenario-specific schedule (one-shot command steps)

    EmptyStep = struct( ...
        'Name', '', ...
        'Time_s', NaN, ...
        'ElevatorDelta_norm', 0, ...
        'AileronDelta_norm', 0, ...
        'RudderDelta_norm', 0, ...
        'ThrottleDelta_norm', 0);

    Steps = EmptyStep([]);
    Failure = localDisabledFailure();

    switch Scenario.ID
        case 1
            % StraightAndLevelCruise: trimmed flight only.

        case 2
            % ControlledClimb: nose-up elevator + throttle step at the
            % Climb start, opposite step at the Climb end to return to
            % level flight.
            W = Scenario.Controls.Climb;
            Steps(end + 1) = localStep(EmptyStep, 'ClimbIn', ...
                W.StartTime_s, ...
                ClimbElevatorDelta, 0, 0, ClimbThrottleDelta);
            Steps(end + 1) = localStep(EmptyStep, 'ClimbOut', ...
                W.EndTime_s, ...
                -ClimbElevatorDelta, 0, 0, -ClimbThrottleDelta);

        case 3
            % CoordinatedTurn: roll-in step establishes bank, a hold step
            % at SustainedTurn start nets a modest aileron (~0.008) that
            % opposes open-loop spiral divergence and holds a ~17 deg
            % bank, then a roll-out step returns aileron to zero.
            W = Scenario.Controls.RollIn;
            S = Scenario.Controls.SustainedTurn;
            O = Scenario.Controls.RollOut;
            Steps(end + 1) = localStep(EmptyStep, 'TurnRollIn', ...
                W.StartTime_s, ...
                0, RollInAileronDelta, RollInRudderDelta, 0);
            Steps(end + 1) = localStep(EmptyStep, 'TurnSustain', ...
                S.StartTime_s, ...
                0, SustainAileronDelta, 0, 0);
            Steps(end + 1) = localStep(EmptyStep, 'TurnRollOut', ...
                O.StartTime_s, ...
                0, RollOutAileronDelta, RollOutRudderDelta, 0);

        case 4
            % CombinedManeuver: climb step, then roll-in -> hold bank
            % through CoordinatedTurn -> roll-out recovery.
            W = Scenario.Controls.Climb;
            Steps(end + 1) = localStep(EmptyStep, 'ComboClimbIn', ...
                W.StartTime_s, ...
                ComboClimbElevator, 0, 0, ComboClimbThrottle);
            Steps(end + 1) = localStep(EmptyStep, 'ComboClimbOut', ...
                W.EndTime_s, ...
                -ComboClimbElevator, 0, 0, -ComboClimbThrottle);
            W = Scenario.Controls.RollIn;
            S = Scenario.Controls.CoordinatedTurn;
            O = Scenario.Controls.RollOutAndRecovery;
            Steps(end + 1) = localStep(EmptyStep, 'ComboRollIn', ...
                W.StartTime_s, ...
                0, ComboRollInAileron, ComboRollInRudder, 0);
            Steps(end + 1) = localStep(EmptyStep, 'ComboSustain', ...
                S.StartTime_s, ...
                0, ComboSustainAileron, 0, 0);
            Steps(end + 1) = localStep(EmptyStep, 'ComboRollOut', ...
                O.StartTime_s, ...
                0, ComboRollOutAileron, ComboRollOutRudder, 0);

        case 5
            % WindDisturbance: trimmed flight; wind carried in Schedule.Wind.

        case 6
            % GPSOutageReference: trimmed flight; outage is a sensor-layer
            % event only and does not affect the flight schedule.

        case 7
            % SimulatedControlFailure: trimmed flight until the failure
            % trigger, then a jammed nose-down elevator and engine cut.
            if isfield(Scenario.Events, 'Failure') && ...
                    Scenario.Events.Failure.Enabled
                Failure.Enabled = true;
                Failure.Type = char(Scenario.Events.Failure.Type);
                Failure.TriggerTime_s = ...
                    Scenario.Events.Failure.StartTime_s;
                Failure.ElevatorCommand_norm = FailureElevatorJam;
                Failure.ThrottleCommand_norm = FailureThrottleCut;
                Failure.CutMagneto = true;
            end

        otherwise
            error( ...
                'BuildControlSchedule:UnsupportedScenarioID', ...
                'Scenario ID %d has no control schedule definition.', ...
                Scenario.ID);
    end

    Schedule.Steps = Steps;
    Schedule.Pulses = Steps;   % backward-compatible alias
    Schedule.Failure = Failure;

    %% Wind schedule (JSBSim native frame-rate units)

    Schedule.Wind = localBuildWindSchedule(Scenario, Timeline);

    Schedule.Notes = Notes;

end

function Step = localStep(EmptyStep, Name, Time_s, ...
    ElevatorDelta, AileronDelta, RudderDelta, ThrottleDelta)
%LOCALSTEP Build one one-shot command step.

    Step = EmptyStep;
    Step.Name = Name;
    Step.Time_s = double(Time_s);
    Step.ElevatorDelta_norm = double(ElevatorDelta);
    Step.AileronDelta_norm = double(AileronDelta);
    Step.RudderDelta_norm = double(RudderDelta);
    Step.ThrottleDelta_norm = double(ThrottleDelta);

    if ~isfinite(Step.Time_s)
        error( ...
            'BuildControlSchedule:InvalidStepTime', ...
            'Step "%s" must have a finite Time_s.', ...
            Name);
    end

end

function Failure = localDisabledFailure()
%LOCALDISABLEDFAILURE Build an inert failure description.

    Failure = struct( ...
        'Enabled', false, ...
        'Type', 'None', ...
        'TriggerTime_s', NaN, ...
        'ElevatorCommand_norm', NaN, ...
        'ThrottleCommand_norm', NaN, ...
        'CutMagneto', false);

end

function Wind = localBuildWindSchedule(Scenario, Timeline)
%LOCALBUILDWINDSCHEDULE Build the JSBSim wind table (ft/s).
%
%   The wind table is a linear interpolation of the authoritative Block 6
%   Timeline.Wind.NED_mps profile (m/s) converted to ft/s on a coarse knot
%   grid. The gust window of scenario 5 is sampled at 5 s resolution so the
%   quintic smoothstep envelope is preserved to better than 0.2 m/s.

    MetrePerSecondToFootPerSecond = 3.280839895013123;

    WindNED_mps = Timeline.Wind.NED_mps;

    if ~isnumeric(WindNED_mps) || size(WindNED_mps, 2) ~= 3 || ...
            any(~isfinite(WindNED_mps), 'all')
        error( ...
            'BuildControlSchedule:InvalidWindProfile', ...
            'Timeline.Wind.NED_mps must be a finite Nx3 array.');
    end

    if ~isfield(Timeline, 'Time_s') || isempty(Timeline.Time_s)
        error( ...
            'BuildControlSchedule:MissingTimelineTime', ...
            'Timeline.Time_s is required for the wind schedule.');
    end

    Time_s = Timeline.Time_s(:);

    if max(abs(WindNED_mps), [], 'all') == 0
        % Calm wind: no JSBSim wind directives are emitted.
        Wind = [];
        return
    end

    % Knot grid: 5 s base grid plus exact event-window boundaries so the
    % gust onset/offset is not smeared by interpolation.
    KnotTimes = (0:5:Time_s(end)).';
    EventNames = fieldnames(Scenario.Events);
    for k = 1:numel(EventNames)
        Event = Scenario.Events.(EventNames{k});
        if isstruct(Event) && isfield(Event, 'StartTime_s') && ...
                isfield(Event, 'EndTime_s') && ...
                isnumeric(Event.StartTime_s) && ...
                isfinite(Event.StartTime_s)
            KnotTimes(end + 1, 1) = Event.StartTime_s; %#ok<AGROW>
            KnotTimes(end + 1, 1) = Event.EndTime_s;   %#ok<AGROW>
        end
    end
    KnotTimes = unique(min(max(KnotTimes, Time_s(1)), Time_s(end)));

    WindKnots_mps = interp1(Time_s, WindNED_mps, KnotTimes, 'linear');

    Wind = struct();
    Wind.Time_s = KnotTimes;
    Wind.North_fps = WindKnots_mps(:, 1) .* MetrePerSecondToFootPerSecond;
    Wind.East_fps = WindKnots_mps(:, 2) .* MetrePerSecondToFootPerSecond;
    Wind.Down_fps = WindKnots_mps(:, 3) .* MetrePerSecondToFootPerSecond;

end
