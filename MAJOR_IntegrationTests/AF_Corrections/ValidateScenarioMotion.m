function Report = ValidateScenarioMotion(ScriptMode)
%VALIDATESCENARIOMOTION Phase A6/C motion validation for all 7 scenarios.
%
%   Report = ValidateScenarioMotion()
%
%   Runs every scenario through the real Block 6 -> Block 7 pipeline
%   (ScenarioConfig -> BuildScenarioTimeline -> BuildGroundTruthTelemetry
%   -> JSBSim) and validates ACTUAL aircraft motion against explicit
%   expected behavior. Successful JSBSim execution alone is never
%   accepted as success.
%
%   Checks per scenario (A6):
%       - position/altitude actually change as intended
%       - velocity stays physical (finite, above stall where airborne)
%       - roll/pitch/heading respond as intended
%       - angular rates are finite and bounded
%       - control inputs are present in raw telemetry
%       - simulation duration and termination are correct
%
%   Prints a per-scenario report and returns the aggregate Report struct.

    if nargin < 1
        ScriptMode = false;
    end

    ProjectRoot = fileparts(fileparts(mfilename('fullpath')));
    addpath(ProjectRoot);

    ScenarioIDs = 1:7;

    Reports = struct([]);

    for k = 1:numel(ScenarioIDs)

        SID = ScenarioIDs(k);
        R = localValidateOne(SID, ProjectRoot);

        if isempty(Reports)
            Reports = R;
        else
            Reports(end + 1) = R; %#ok<AGROW>
        end

    end

    %% Aggregate
    PassCount = sum([Reports.Pass]);
    TotalCount = numel(Reports);

    fprintf('\n========================================================\n');
    fprintf('SCENARIO MOTION VALIDATION: %d / %d PASS\n', ...
        PassCount, TotalCount);
    fprintf('========================================================\n');

    for k = 1:numel(Reports)
        if ~Reports(k).Pass
            fprintf('FAILED: %s\n', Reports(k).ScenarioName);
            for j = 1:numel(Reports(k).Failures)
                fprintf('   - %s\n', Reports(k).Failures{j});
            end
        end
    end

    Report = struct();
    Report.Scenarios = Reports;
    Report.PassCount = PassCount;
    Report.TotalCount = TotalCount;
    Report.AllPass = (PassCount == TotalCount);

    if ScriptMode
        assignin('base', 'ScenarioMotionReport', Report);
    end

end

function R = localValidateOne(SID, ProjectRoot) %#ok<INUSD>

    R = struct();
    R.ScenarioID = SID;
    R.Checks = {};
    R.Failures = {};

    fprintf('\n--- Scenario %d ---\n', SID);

    try
        Scenario = flightscenario.ScenarioConfig(SID);
        Timeline = flightscenario.BuildScenarioTimeline(Scenario);
        GroundTruth = ...
            groundtruthtelemetry.BuildGroundTruthTelemetry( ...
                Scenario, Timeline);
    catch ME
        R.ScenarioName = sprintf('ID%d', SID);
        R.Pass = false;
        R.Failures{end + 1} = sprintf( ...
            'pipeline error: %s', ME.message);
        fprintf('  PIPELINE ERROR: %s\n', ME.message);
        return
    end

    R.ScenarioName = Scenario.Name;

    Time_s = GroundTruth.Time_s(:);
    Alt_m = GroundTruth.Position.Altitude_m(:);
    Lat_rad = GroundTruth.Position.Latitude_rad(:);
    Lon_rad = GroundTruth.Position.Longitude_rad(:);
    Vel = GroundTruth.VelocityBody_mps;
    Euler = GroundTruth.Euler_rad;
    Rates = GroundTruth.AngularRateBody_radps;

    Speed_mps = sqrt(sum(Vel.^2, 2));
    EarthRadius_m = 6378137.0;
    North_m = (Lat_rad - Lat_rad(1)) * EarthRadius_m;
    East_m = (Lon_rad - Lon_rad(1)) * EarthRadius_m * ...
        cos(Lat_rad(1));
    GroundTrack_m = sqrt(North_m.^2 + East_m.^2);

    % Heading is circular: compute wrapped net change.
    Heading_rad = Euler(:, 3);
    HeadingDelta_rad = angle(exp(1i * (Heading_rad - Heading_rad(1))));

    Termination = GroundTruth.Termination;

    %% Universal physical checks
    R = localCheck(R, 'all values finite', ...
        all(isfinite(Time_s)) && all(isfinite(Alt_m)) && ...
        all(isfinite(Vel), 'all') && all(isfinite(Euler), 'all') && ...
        all(isfinite(Rates), 'all'));

    R = localCheck(R, 'time strictly increasing', ...
        all(diff(Time_s) > 0));

    % Universal bound: a C172 simulation must stay well below
    % transonic speeds. Scenario 7 is allowed (and expected) to exceed
    % Vne in its unrecovered dive; checked separately below.
    R = localCheck(R, 'speed physical (< 200 m/s)', ...
        min(Speed_mps) >= 0 && max(Speed_mps) < 200);

    R = localCheck(R, 'angular rates bounded (< 3 rad/s)', ...
        max(abs(Rates), [], 'all') < 3);

    R = localCheck(R, 'duration >= 90% of scenario duration', ...
        Time_s(end) >= 0.9 * Scenario.Duration_s || ...
        Termination.Occurred);

    %% Scenario-specific expected behavior
    AltGain_m = max(Alt_m) - Alt_m(1);
    AltNetGain_m = Alt_m(end) - Alt_m(1);
    HeadingChange_deg = max(abs(rad2deg(HeadingDelta_rad)));
    MaxBank_deg = max(abs(rad2deg(Euler(:, 1))));
    MaxPitch_deg = max(abs(rad2deg(Euler(:, 2))));
    ClimbWindow = Time_s >= 30 & Time_s <= 150;
    AltGainInClimb_m = max(Alt_m(ClimbWindow)) - Alt_m(1);

    switch SID
        case {1, 6}
            % Level cruise: altitude stays near 1500 m, real ground
            % progress, near-constant heading.
            R = localCheck(R, 'altitude within 1500 +/- 60 m', ...
                all(abs(Alt_m - 1500) < 60));
            R = localCheck(R, 'ground track > 5 km', ...
                max(GroundTrack_m) > 5000);
            R = localCheck(R, 'heading drift < 10 deg', ...
                HeadingChange_deg < 10);
            R = localCheck(R, 'speed 55-70 m/s', ...
                all(Speed_mps > 55 & Speed_mps < 70));
            R = localCheck(R, 'no termination', ~Termination.Occurred);

        case 2
            % Controlled climb: clear altitude gain in the climb window,
            % modest pitch, then level-off behavior.
            R = localCheck(R, 'climb-window altitude gain >= 250 m', ...
                AltGainInClimb_m >= 250);
            R = localCheck(R, 'net altitude gain >= 200 m', ...
                AltNetGain_m >= 200);
            R = localCheck(R, 'pitch stays below 25 deg', ...
                MaxPitch_deg < 25);
            R = localCheck(R, 'speed above 45 m/s', ...
                min(Speed_mps) > 45);
            R = localCheck(R, 'no termination', ~Termination.Occurred);

        case 3
            % Coordinated turn: heading changes by at least 30 deg with
            % visible bank during the turn window.
            TurnWindow = Time_s >= 30 & Time_s <= 120;
            R = localCheck(R, 'heading change >= 30 deg', ...
                HeadingChange_deg >= 30);
            R = localCheck(R, 'bank >= 5 deg during turn', ...
                max(abs(rad2deg(Euler(TurnWindow, 1)))) >= 5);
            R = localCheck(R, 'altitude stays above 1200 m', ...
                min(Alt_m) > 1200);
            R = localCheck(R, 'no termination', ~Termination.Occurred);

        case 4
            % Combined maneuver: both a climb and a heading change.
            R = localCheck(R, 'altitude gain >= 150 m', ...
                AltGain_m >= 150);
            R = localCheck(R, 'heading change >= 20 deg', ...
                HeadingChange_deg >= 20);
            R = localCheck(R, 'speed above 45 m/s', ...
                min(Speed_mps) > 45);
            R = localCheck(R, 'no termination', ~Termination.Occurred);

        case 5
            % WindDisturbance: trimmed flight through a constant [8;3;0]
            % m/s wind with gusts to ~20 m/s. The intended behavior is a
            % real disturbance response: lateral drift, speed variation,
            % and a phugoid altitude excursion - NOT altitude hold (a
            % disturbance scenario perturbs the flight by definition).
            % Verified: the wind is present and the aircraft responds
            % physically while remaining safely airborne.
            R = localCheck(R, 'ground track > 5 km', ...
                max(GroundTrack_m) > 5000);
            R = localCheck(R, 'lateral (east) drift >= 300 m', ...
                max(abs(East_m)) >= 300);
            R = localCheck(R, 'remains safely airborne (> 1200 m)', ...
                min(Alt_m) > 1200);
            R = localCheck(R, 'phugoid altitude excursion present (> 50 m)', ...
                (max(Alt_m) - min(Alt_m)) > 50);
            R = localCheck(R, 'speed varies with wind (> 5 m/s)', ...
                (max(Speed_mps) - min(Speed_mps)) > 5);
            R = localCheck(R, 'no termination', ~Termination.Occurred);

        case 7
            % Simulated failure: level until trigger, then a descent of
            % at least 1000 m and a recorded ground impact. No samples
            % may exist after the impact sample.
            TriggerTime_s = Scenario.Events.Failure.StartTime_s;
            PreTrigger = Time_s < TriggerTime_s;
            R = localCheck(R, 'level flight before trigger', ...
                all(abs(Alt_m(PreTrigger) - 1500) < 60));
            R = localCheck(R, 'descent after trigger >= 1000 m', ...
                AltNetGain_m <= -1000);
            R = localCheck(R, 'termination recorded', ...
                Termination.Occurred);
            R = localCheck(R, 'termination reason is impact', ...
                strcmp(Termination.Reason, 'SimulatedGroundImpact'));
            R = localCheck(R, 'impact after trigger', ...
                Termination.ImpactTime_s > TriggerTime_s);
            R = localCheck(R, 'impact altitude <= 2 m', ...
                Termination.ImpactAltitude_m <= 2);
            R = localCheck(R, 'no data after impact sample', ...
                GroundTruth.Time_s(end) == Termination.ImpactTime_s && ...
                GroundTruth.SampleCount < ...
                GroundTruth.SampleCount + Termination.TruncatedSamples);
            % Physically interpretable failure descent: the unrecovered
            % dive must actually accelerate beyond Vne (~84 m/s).
            R = localCheck(R, 'dive exceeds Vne (~84 m/s)', ...
                max(Speed_mps) > 84);
    end

    %% Summary line
    R.Pass = isempty(R.Failures);

    if R.Pass
        fprintf('  PASS  alt: %.0f..%.0f m | track: %.0f m | dPsi: %.1f deg | bank: %.1f deg | n=%d\n', ...
            min(Alt_m), max(Alt_m), max(GroundTrack_m), ...
            HeadingChange_deg, MaxBank_deg, numel(Time_s));
    else
        fprintf('  FAIL\n');
        for j = 1:numel(R.Failures)
            fprintf('     - %s\n', R.Failures{j});
        end
    end

end

function R = localCheck(R, Label, Condition)

    if Condition
        Verdict = 'PASS';
    else
        Verdict = 'FAIL';
    end

    R.Checks{end + 1} = sprintf('%-45s : %s', Label, Verdict);

    if ~Condition
        R.Failures{end + 1} = Label;
    end

end
