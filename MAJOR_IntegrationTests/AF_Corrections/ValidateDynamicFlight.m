function Report = ValidateDynamicFlight()
%VALIDATEDYNAMICFLIGHT Phase C dynamic-flight validation (all 7 scenarios).
%
%   Report = ValidateDynamicFlight()
%
%   For each scenario, runs the corrected end-to-end chain
%       ground truth (JSBSim) -> ideal sensors -> sensor noise ->
%       realistic sensor simulation
%   and validates:
%       C1 : intended maneuver / failure sequence is produced
%       C2 : physical consistency of position, velocity, attitude, rates
%       C3 : telemetry timestamps, continuity and units (SI)
%       C4 : ground-truth schema compatibility with ideal sensor
%            generation and downstream (Block 4->5->8) processing
%       C6 : concise per-scenario validation summary
%
%   (C5 - ground truth not used as estimator measurement/initialization -
%   is a structural audit recorded separately; see the Phase C report.)

    ProjectRoot = fileparts(fileparts(mfilename('fullpath')));
    addpath(ProjectRoot);

    ScenarioIDs = 1:7;
    Reports = struct([]);

    for k = 1:numel(ScenarioIDs)
        SID = ScenarioIDs(k);
        R = localValidateOne(SID);
        if isempty(Reports)
            Reports = R;
        else
            Reports(end + 1) = R; %#ok<AGROW>
        end
    end

    PassCount = sum([Reports.Pass]);
    TotalCount = numel(Reports);

    fprintf('\n========================================================\n');
    fprintf('PHASE C DYNAMIC FLIGHT VALIDATION: %d / %d PASS\n', ...
        PassCount, TotalCount);
    fprintf('========================================================\n');

    for k = 1:numel(Reports)
        fprintf('\n--- S%d %s : %s ---\n', Reports(k).ScenarioID, ...
            Reports(k).ScenarioName, localTF(Reports(k).Pass));
        for j = 1:numel(Reports(k).Checks)
            fprintf('   %s\n', Reports(k).Checks{j});
        end
    end

    Report = struct();
    Report.Scenarios = Reports;
    Report.PassCount = PassCount;
    Report.TotalCount = TotalCount;
    Report.AllPass = (PassCount == TotalCount);

end

function R = localValidateOne(SID)

    R = struct();
    R.ScenarioID = SID;
    R.Checks = {};
    R.Failures = {};

    try
        Scenario = flightscenario.ScenarioConfig(SID);
        Timeline = flightscenario.BuildScenarioTimeline(Scenario);
        GroundTruth = groundtruthtelemetry.BuildGroundTruthTelemetry( ...
            Scenario, Timeline);
    catch ME
        R.ScenarioName = sprintf('ID%d', SID);
        R.Pass = false;
        R.Checks = {sprintf('ground-truth pipeline ERROR: %s', ME.message)};
        R.Failures{end+1} = 'gt-error';
        return
    end

    R.ScenarioName = Scenario.Name;

    %% C3: timestamps, continuity, units (SI)
    T = GroundTruth.Time_s(:);
    R = localCheck(R, 'C3 timestamps strictly increasing', all(diff(T) > 0));
    dT = diff(T);
    R = localCheck(R, 'C3 uniform sample time (no gaps)', ...
        (max(dT) - min(dT)) < 1e-9);
    R = localCheck(R, 'C3 sample time is SI-plausible (0.001-1 s)', ...
        median(dT) >= 1e-3 && median(dT) <= 1);

    %% C2: physical consistency (SI units)
    Alt = GroundTruth.Position.Altitude_m(:);
    Lat = GroundTruth.Position.Latitude_rad(:);
    Lon = GroundTruth.Position.Longitude_rad(:);
    Vel = GroundTruth.VelocityBody_mps;
    Eu = GroundTruth.Euler_rad;
    Rates = GroundTruth.AngularRateBody_radps;
    Spd = sqrt(sum(Vel.^2, 2));

    R = localCheck(R, 'C2 all state finite', ...
        all(isfinite(T)) && all(isfinite(Alt)) && all(isfinite(Lat)) && ...
        all(isfinite(Lon)) && all(isfinite(Vel),'all') && ...
        all(isfinite(Eu),'all') && all(isfinite(Rates),'all'));
    R = localCheck(R, 'C2 altitude in SI range (-500..20000 m)', ...
        all(Alt > -500 & Alt < 20000));
    R = localCheck(R, 'C2 latitude valid (-pi/2..pi/2)', ...
        all(abs(Lat) <= pi/2 + 1e-6));
    R = localCheck(R, 'C2 longitude valid (-pi..pi)', ...
        all(abs(Lon) <= pi + 1e-6));
    R = localCheck(R, 'C2 speed physical (< 200 m/s)', max(Spd) < 200);
    R = localCheck(R, 'C2 pitch within +-90 deg', ...
        all(abs(Eu(:,2)) <= pi/2 + 1e-6));
    R = localCheck(R, 'C2 angular rates bounded (< 3 rad/s)', ...
        max(abs(Rates),[],'all') < 3);

    %% C1: intended maneuver / failure sequence
    AltGain = max(Alt) - min(Alt);
    dPsi = rad2deg(angle(exp(1i*(Eu(:,3) - Eu(1,3)))));
    HeadChange = max(abs(dPsi));
    Termination = GroundTruth.Termination;

    switch SID
        case {1, 6}
            R = localCheck(R, 'C1 level cruise (altitude holds 1500 m)', ...
                all(abs(Alt - 1500) < 60));
            R = localCheck(R, 'C1 heading near constant', HeadChange < 10);
        case 2
            R = localCheck(R, 'C1 controlled climb (gain > 250 m)', ...
                AltGain > 250 && Alt(end) > Alt(1));
        case 3
            R = localCheck(R, 'C1 coordinated turn (heading change > 30 deg)', ...
                HeadChange > 30);
        case 4
            R = localCheck(R, 'C1 combined (climb + turn)', ...
                AltGain > 150 && HeadChange > 20);
        case 5
            R = localCheck(R, 'C1 wind disturbance response present', ...
                AltGain > 50);
        case 7
            R = localCheck(R, 'C1 failure termination recorded', ...
                Termination.Occurred && ...
                strcmp(Termination.Reason, 'SimulatedGroundImpact'));
            R = localCheck(R, 'C1 no data after impact', ...
                T(end) == Termination.ImpactTime_s);
    end

    %% C4: schema compatibility through the Block 4->5->8 chain
    try
        SensorConfig = sensormodels.SensorConfig();
        IdealSensorTelemetry = sensormodels.BuildIdealSensorTelemetry( ...
            GroundTruth, SensorConfig, Scenario);

        SensorTimeline = struct();
        SensorTimeline.GNSS.Time_s = IdealSensorTelemetry.GNSS.Time_s;
        SensorTimeline.IMU.Time_s = IdealSensorTelemetry.IMU.Time_s;
        SensorTimeline.AirData.Time_s = IdealSensorTelemetry.AirData.Time_s;
        SensorTimeline.Magnetometer.Time_s = IdealSensorTelemetry.Magnetometer.Time_s;

        NoiseConfig = noisemodels.SensorNoiseConfig();
        Noise = noisemodels.GenerateSensorNoise(SensorTimeline, NoiseConfig);
        NoisySensorTelemetry = noisemodels.ApplySensorNoise( ...
            IdealSensorTelemetry, Noise);
        SimulationConfig = sensorsimulation.SensorSimulationConfig();
        RealisticSensorTelemetry = sensorsimulation.BuildSensorSimulation( ...
            NoisySensorTelemetry, SimulationConfig);

        IdealOK = localHasBranches(IdealSensorTelemetry);
        RealOK = localHasBranches(RealisticSensorTelemetry);
        R = localCheck(R, 'C4 ideal sensor generation (schema ok)', IdealOK);
        R = localCheck(R, 'C4 noise apply + realistic sensors (schema ok)', RealOK);
    catch ME
        R = localCheck(R, sprintf('C4 downstream schema ERROR: %s', ME.message), false);
    end

    R.Pass = isempty(R.Failures);

end

function ok = localHasBranches(S)
    ok = all(isfield(S, {'GNSS','IMU','AirData','Magnetometer'}));
    if ok
        B = {'GNSS','IMU','AirData','Magnetometer'};
        for i = 1:numel(B)
            ok = ok && isfield(S.(B{i}), 'Time_s') && ...
                ~isempty(S.(B{i}).Time_s);
        end
    end
end

function R = localCheck(R, Label, Condition)
    if Condition, V = 'PASS'; else, V = 'FAIL'; end
    R.Checks{end+1} = sprintf('%-52s : %s', Label, V);
    if ~Condition
        R.Failures{end+1} = Label;
    end
end

function s = localTF(flag)
    if flag, s = 'PASS'; else, s = 'FAIL'; end
end
