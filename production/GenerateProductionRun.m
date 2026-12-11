function RunInfo = GenerateProductionRun(Options)
%GENERATEPRODUCTIONRUN Non-interactive production run generation.
%
%   RunInfo = GENERATEPRODUCTIONRUN(Options) executes the exact
%   ProductionRunLauncher flow (P1-P9: configuration, run creation,
%   Block 6 scenario timeline, Block 7 ground truth, Block 4 ideal
%   sensors, Block 5 timelines + noise, Block 8 sensor simulation,
%   validation, persistence, finalization, registration) WITHOUT the
%   interactive prompts, and additionally records the full
%   GenerationConfig provenance into RunMetadata.json (final-cycle
%   directive section 6; WriteRunMetadata optional 5th input).
%
%   Options fields (all required unless noted):
%       .ScenarioSelector    1-7 (see flightscenario.ScenarioConfig)
%       .NoiseSeed           nonnegative integer (Block 5 RandomSeed)
%       .Corruption          struct with fields GNSS, IMU, Airspeed,
%                            Magnetometer (each 0-100 percent)
%       .ExperimentLabel     free-text label (recorded in provenance)
%
%   RunInfo fields: RunID, FinalRunDirectory, MetadataPath,
%   GenerationConfig, SampleCounts.
%
%   The noise realization is identical for identical NoiseSeed (Block 5
%   streams derive deterministically from RandomSeed); the fault
%   envelope is deterministic given the corruption severities. Same
%   scenario selector + same seed -> identical truth and identical noise.
%
%   Test-harness function (MAJOR_ARCHIVE/MAJOR_IntegrationTests/AF_Corrections). No
%   frozen block is modified; every frozen entry point is called with
%   the launcher's own call shapes.

    Arguments = {'ScenarioSelector', 'NoiseSeed', 'Corruption', ...
        'ExperimentLabel'};

    for k = 1:numel(Arguments)
        if ~isfield(Options, Arguments{k})
            error( ...
                'Sweep:GenerateProductionRun:MissingOption', ...
                'Options.%s is required.', Arguments{k});
        end
    end

    ScenarioSelector = Options.ScenarioSelector;
    NoiseSeed = Options.NoiseSeed;
    Corruption = Options.Corruption;
    ExperimentLabel = Options.ExperimentLabel;

    CorruptionFields = {'GNSS', 'IMU', 'Airspeed', 'Magnetometer'};

    for k = 1:numel(CorruptionFields)
        if ~isfield(Corruption, CorruptionFields{k})
            error( ...
                'Sweep:GenerateProductionRun:MissingCorruption', ...
                'Options.Corruption.%s is required.', ...
                CorruptionFields{k});
        end
    end

    %% P1 - configuration

    ProductionConfig = ProductionRunConfig(ScenarioSelector);

    %% P2 - create run

    RunContext = CreateProductionRun(ProductionConfig);

    %% Block 6 - scenario + timeline

    Scenario = flightscenario.ScenarioConfig( ...
        ProductionConfig.ScenarioSelector);

    if ~isequaln(Scenario.ID, ProductionConfig.ScenarioID) || ...
            ~strcmp(Scenario.Name, ProductionConfig.ScenarioName)
        error( ...
            'Sweep:GenerateProductionRun:ScenarioMismatch', ...
            'Scenario identity does not match ProductionConfig.');
    end

    Timeline = flightscenario.BuildScenarioTimeline(Scenario);

    %% Block 7 - ground truth (JSBSim, live)

    GroundTruth = ...
        groundtruthtelemetry.BuildGroundTruthTelemetry( ...
            Scenario, Timeline);

    if ~isfield(GroundTruth, 'SourceFile') || ...
            ~isfile(GroundTruth.SourceFile)
        error( ...
            'Sweep:GenerateProductionRun:GroundTruthSource', ...
            'GroundTruth.SourceFile is missing or invalid.');
    end

    Block7SourceDirectory = fileparts(GroundTruth.SourceFile);
    Block7CapturedDirectory = RunContext.Block7Directory;
    RequiredBlock7Files = {'Init.xml', 'Script.xml', ...
        'Output.xml', 'Telemetry.csv'};

    for k = 1:numel(RequiredBlock7Files)
        SourceFile = fullfile(Block7SourceDirectory, ...
            RequiredBlock7Files{k});
        DestinationFile = fullfile(Block7CapturedDirectory, ...
            RequiredBlock7Files{k});

        if ~isfile(SourceFile)
            error( ...
                'Sweep:GenerateProductionRun:MissingBlock7Artifact', ...
                'Required Block 7 artifact missing: %s', SourceFile);
        end

        [ok, msg] = copyfile(SourceFile, DestinationFile);

        if ~ok
            error( ...
                'Sweep:GenerateProductionRun:Block7CaptureFailed', ...
                'Failed to capture Block 7 artifact: %s', msg);
        end

    end

    %% Block 4 - ideal sensor telemetry

    SensorConfig = sensormodels.SensorConfig();
    IdealSensorTelemetry = ...
        sensormodels.BuildIdealSensorTelemetry( ...
            GroundTruth, SensorConfig, Scenario);

    %% Block 5 - sensor timelines

    SensorTimeline.GNSS = sensormodels.BuildSensorTimeline( ...
        GroundTruth, SensorConfig.GNSS.SampleRate_Hz);
    SensorTimeline.IMU = sensormodels.BuildSensorTimeline( ...
        GroundTruth, SensorConfig.IMU.SampleRate_Hz);
    SensorTimeline.AirData = sensormodels.BuildSensorTimeline( ...
        GroundTruth, SensorConfig.AirData.SampleRate_Hz);
    SensorTimeline.Magnetometer = sensormodels.BuildSensorTimeline( ...
        GroundTruth, SensorConfig.Magnetometer.SampleRate_Hz);

    %% Block 5 - noise (identical realization for identical seed)

    NoiseConfig = noisemodels.SensorNoiseConfig();
    NoiseConfig.RandomSeed = NoiseSeed;
    Noise = noisemodels.GenerateSensorNoise(SensorTimeline, NoiseConfig);
    NoisySensorTelemetry = noisemodels.ApplySensorNoise( ...
        IdealSensorTelemetry, Noise);

    %% Block 8 - sensor simulation (fault envelope)

    SimulationConfig = sensorsimulation.SensorSimulationConfig();
    SimulationConfig.Corruption.GNSS = Corruption.GNSS;
    SimulationConfig.Corruption.IMU = Corruption.IMU;
    SimulationConfig.Corruption.Airspeed = Corruption.Airspeed;
    SimulationConfig.Corruption.Magnetometer = Corruption.Magnetometer;

    RealisticSensorTelemetry = ...
        sensorsimulation.BuildSensorSimulation( ...
            NoisySensorTelemetry, SimulationConfig);

    % Realize declared scenario SENSOR events in the streams (a genuine
    % GPS outage must interrupt measurements - event metadata alone is
    % never presented as a simulated event).
    [RealisticSensorTelemetry, EventReport] = ...
        ApplyScenarioSensorEvents(RealisticSensorTelemetry, Scenario);

    %% P3-compatible run result

    RunResult.RunID = RunContext.RunID;
    RunResult.Status = 'EXECUTED';
    RunResult.RunContext = RunContext;
    RunResult.Scenario = Scenario;
    RunResult.Timeline = Timeline;
    RunResult.GroundTruth = GroundTruth;
    RunResult.SensorConfig = SensorConfig;
    RunResult.IdealSensorTelemetry = IdealSensorTelemetry;
    RunResult.SensorTimeline = SensorTimeline;
    RunResult.NoiseConfig = NoiseConfig;
    RunResult.Noise = Noise;
    RunResult.NoisySensorTelemetry = NoisySensorTelemetry;
    RunResult.SimulationConfig = SimulationConfig;
    RunResult.RealisticSensorTelemetry = RealisticSensorTelemetry;
    RunResult.Block7SourceDirectory = Block7SourceDirectory;
    RunResult.Block7TelemetrySource = GroundTruth.SourceFile;
    RunResult.Block7CapturedDirectory = Block7CapturedDirectory;
    RunResult.OutputPaths = ...
        sensorsimulation.WriteSensorTelemetry( ...
            RealisticSensorTelemetry, ...
            RunContext.RealisticSensorDirectory);

    %% P4 - validate

    ValidationResult = ValidateProductionRun( ...
        ProductionConfig, RunResult);

    %% P5/P6 - persist ground truth and ideal telemetry

    WriteGroundTruthTelemetry( ...
        GroundTruth, RunContext.GroundTruthDirectory);
    WriteIdealSensorTelemetry( ...
        IdealSensorTelemetry, RunContext.IdealSensorDirectory);

    %% P7 - run metadata WITH full generation provenance

    GenerationConfig = BuildGenerationConfig(ProductionConfig, ...
        Scenario, Timeline, SensorConfig, NoiseConfig, ...
        SimulationConfig, Corruption, NoiseSeed, ExperimentLabel);
    GenerationConfig.Scenario.AppliedSensorEvents = EventReport;

    MetadataPath = WriteRunMetadata( ...
        ProductionConfig, RunContext, RunResult, ValidationResult, ...
        GenerationConfig);

    %% P8/P9 - finalize + register

    FinalizedRun = FinalizeProductionRun( ...
        ProductionConfig, RunContext, RunResult, ValidationResult);
    RegisterProductionRun(ProductionConfig, FinalizedRun);

    %% Result

    RunInfo = struct();
    RunInfo.RunID = FinalizedRun.RunID;
    RunInfo.FinalRunDirectory = FinalizedRun.FinalRunDirectory;
    RunInfo.MetadataPath = MetadataPath;
    RunInfo.GenerationConfig = GenerationConfig;
    RunInfo.SampleCounts = struct( ...
        'GroundTruth', GroundTruth.SampleCount, ...
        'GNSS', RealisticSensorTelemetry.GNSS.SampleCount, ...
        'IMU', RealisticSensorTelemetry.IMU.SampleCount, ...
        'AirData', RealisticSensorTelemetry.AirData.SampleCount, ...
        'Magnetometer', ...
        RealisticSensorTelemetry.Magnetometer.SampleCount);

end
