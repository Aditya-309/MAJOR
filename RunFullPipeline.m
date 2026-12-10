function Result = RunFullPipeline(Options)
%RUNFULLPIPELINE One entry point for the complete simulator.
%
%   Result = RUNFULLPIPELINE(Options) executes the full operational
%   pipeline for one scenario:
%
%       aircraft configuration and dynamics
%       -> flight scenario + JSBSim ground truth
%       -> ideal sensor generation
%       -> noise and sensor corruption (incl. genuine scenario sensor
%          events such as the GPS outage)
%       -> preprocessing (Block 9)
%       -> EKF and UKF estimation (Block 10)
%       -> validation and performance evaluation
%       -> MAT / CSV / JSON exports
%
%   Options (all optional):
%       .ScenarioSelector  1-7 (default 1 = StraightAndLevelCruise)
%       .NoiseSeed         nonnegative integer (default 20261210)
%       .Corruption        struct GNSS/IMU/Airspeed/Magnetometer percent
%                          (default all 0)
%       .EstimatorModel    'Default15' (default, approved baseline),
%                          'GNSSBias18' or 'FaultHandling21' (optional
%                          models; see estimation.StateDefinition)
%       .ExperimentLabel   free-text label for provenance
%       .SkipEstimation    logical (default false) - generation only
%
%   Result fields: RunID, PreprocessID, EstimationID, paths
%   (RunDirectory, EstimationDirectory), EventReport, Validation
%   (checks with per-check verdicts), Status.
%
%   Every stage prints progress; failures print a CLEAN DIAGNOSIS card
%   (controlled stop, not a crash). Deterministic: identical
%   ScenarioSelector + NoiseSeed reproduce identical data.
%
%   Reproduction: see MAJOR_IntegrationTests/Evidence/*/REPRODUCE.md.

    %% Self-location and path (root-path independent)

    ProjectRoot = fileparts(mfilename('fullpath'));
    HarnessRoot = fullfile(ProjectRoot, 'MAJOR_IntegrationTests', ...
        'AF_Corrections');

    addpath(ProjectRoot);
    addpath(fullfile(ProjectRoot, 'production'));
    addpath(HarnessRoot);

    % Fail-loud capability guard: the estimator package must resolve to
    % THIS project root.
    Resolved = which('estimation.StateDefinition');

    if ~contains(Resolved, ProjectRoot)
        error( ...
            'Pipeline:RunFullPipeline:WrongEstimator', ...
            'estimation package resolved outside the project: %s', ...
            Resolved);
    end

    %% Options with defaults

    if nargin < 1
        Options = struct();
    end

    Defaults = struct( ...
        'ScenarioSelector', 1, ...
        'NoiseSeed', 20261210, ...
        'Corruption', struct('GNSS', 0, 'IMU', 0, ...
        'Airspeed', 0, 'Magnetometer', 0), ...
        'EstimatorModel', 'Default15', ...
        'ExperimentLabel', 'RunFullPipeline', ...
        'SkipEstimation', false);

    Names = fieldnames(Defaults);

    for k = 1:numel(Names)
        if ~isfield(Options, Names{k})
            Options.(Names{k}) = Defaults.(Names{k});
        end

    end

    %% PRE-FLIGHT card

    fprintf('\n============================================================\n');
    fprintf(' PRE-FLIGHT - full pipeline\n');
    fprintf('============================================================\n');
    fprintf(' Scenario selector : %d\n', Options.ScenarioSelector);
    fprintf(' Noise seed        : %d (deterministic)\n', Options.NoiseSeed);
    fprintf(' Corruption %%      : GNSS %.0f  IMU %.0f  Air %.0f  Mag %.0f\n', ...
        Options.Corruption.GNSS, Options.Corruption.IMU, ...
        Options.Corruption.Airspeed, Options.Corruption.Magnetometer);
    fprintf(' Estimator model   : %s\n', Options.EstimatorModel);
    fprintf(' Estimation        : %s\n', ...
        ternaryText(Options.SkipEstimation, 'SKIPPED (generation only)', ...
        'enabled (EKF + UKF)'));

    AnyCorruption = Options.Corruption.GNSS > 0 || ...
        Options.Corruption.IMU > 0 || ...
        Options.Corruption.Airspeed > 0 || ...
        Options.Corruption.Magnetometer > 0;

    if AnyCorruption
        fprintf([' Quality verdict   : CORRUPTION ACTIVE - accuracy and\n', ...
                 '   consistency metrics are corruption alarms, not\n', ...
                 '   estimator failures (see the operating notes).\n']);
    else
        fprintf(' Quality verdict   : clean inputs - accuracy metrics are\n');
        fprintf('   directly meaningful.\n');
    end

    fprintf('------------------------------------------------------------\n');

    try

        %% Stage 1/2 - configuration, scenario, JSBSim, sensors, noise

        fprintf('[1/4] generation (scenario -> JSBSim -> sensors -> noise)\n');
        GenOptions = struct();
        GenOptions.ScenarioSelector = Options.ScenarioSelector;
        GenOptions.NoiseSeed = Options.NoiseSeed;
        GenOptions.Corruption = Options.Corruption;
        GenOptions.ExperimentLabel = Options.ExperimentLabel;
        RunInfo = GenerateProductionRun(GenOptions);
        fprintf('      run %s\n', RunInfo.RunID);

        if isfield(RunInfo.GenerationConfig, 'Scenario') && ...
                isfield(RunInfo.GenerationConfig.Scenario, ...
                'AppliedSensorEvents')
            E = RunInfo.GenerationConfig.Scenario.AppliedSensorEvents;

            if isfield(E, 'GPSOutage') && E.GPSOutage.Applied
                fprintf(['      GPS outage REALIZED: %.0f-%.0f s, ', ...
                    '%d of %d GNSS samples interrupted\n'], ...
                    E.GPSOutage.Window_s(1), E.GPSOutage.Window_s(2), ...
                    E.GPSOutage.RowsAffected, E.GPSOutage.RowsTotal);
            end

        end

        %% Stage 3 - preprocessing (Block 9)

        fprintf('[2/4] preprocessing (Block 9)\n');
        PPConfig = preprocessing.PreprocessingConfig();
        PPResult = preprocessing.PreprocessRun(RunInfo.RunID, PPConfig);
        fprintf('      preprocessed %s\n', PPResult.PreprocessID);

        %% Stage 4 - estimation (Block 10, EKF + UKF)

        EstimationID = '';
        EstimationDirectory = '';

        if ~Options.SkipEstimation
            fprintf('[3/4] estimation (Block 10: EKF + UKF + evaluation)\n');
            Config = estimation.EstimationConfig();

            switch Options.EstimatorModel
                case 'Default15'
                    % approved baseline, no augmentation
                case 'GNSSBias18'
                    Config.State.EnableGNSSBiasStates = true;
                case 'FaultHandling21'
                    Config.State.EnableGNSSBiasStates = true;
                    Config.State.EnableGNSSVelocityBiasStates = true;
                otherwise
                    error( ...
                        'Pipeline:RunFullPipeline:UnknownEstimatorModel', ...
                        'Unknown EstimatorModel "%s".', ...
                        Options.EstimatorModel);
            end

            EstResult = estimation.RunStateReconstruction( ...
                RunInfo.RunID, PPResult.PreprocessID, Config, struct());
            EstimationID = EstResult.EstimationID;
            EstimationDirectory = EstResult.OutputDirectory;
            fprintf('      estimation %s\n', EstimationID);
        else
            fprintf('[3/4] estimation SKIPPED by request\n');
        end

        %% Stage 5 - validation and trust assessment

        fprintf('[4/4] validation\n');
        Validation = validateOutputs(RunInfo, PPResult, ...
            EstimationID, EstimationDirectory);

        Result = struct();
        Result.RunID = RunInfo.RunID;
        Result.PreprocessID = PPResult.PreprocessID;
        Result.EstimationID = EstimationID;
        Result.RunDirectory = RunInfo.FinalRunDirectory;
        Result.EstimationDirectory = EstimationDirectory;
        Result.GenerationConfig = RunInfo.GenerationConfig;
        Result.Validation = Validation;

        % Audit D1: the completion status DEPENDS on the actual
        % validation results - never a blanket 'Completed'.
        AllOK = all(startsWith(Validation.Verdicts, 'OK'));

        if AllOK
            Result.Status = 'Completed';
        else
            Result.Status = 'CompletedWithValidationFailures';
        end

        if isfield(RunInfo.GenerationConfig.Scenario, ...
                'AppliedSensorEvents')
            Result.EventReport = ...
                RunInfo.GenerationConfig.Scenario.AppliedSensorEvents;
        else
            Result.EventReport = struct();
        end

        %% POST-RUN TRUST ASSESSMENT card

        fprintf('\n============================================================\n');
        fprintf(' TRUST ASSESSMENT\n');
        fprintf('============================================================\n');
        fprintf(' Run               : %s\n', Result.RunID);
        fprintf(' Preprocessed      : %s\n', Result.PreprocessID);

        if isempty(EstimationID)
            fprintf(' Estimation        : not run\n');
        else
            fprintf(' Estimation        : %s\n', EstimationID);
        end

        for k = 1:numel(Validation.Checks)
            fprintf(' %-17s : %s\n', Validation.Checks{k}, ...
                Validation.Verdicts{k});
        end

        if AnyCorruption
            fprintf(['\n The sensors carry injected faults: output errors\n', ...
                     ' represent sensor destruction, NOT estimator\n', ...
                     ' failure. See the run provenance for the exact\n', ...
                     ' fault envelope and severity.\n']);
        end

        if Result.EventReport.GPSOutage.Applied
            fprintf(['\n GNSS was genuinely interrupted %.0f-%.0f s: the\n', ...
                     ' output is a DEGRADED-NAVIGATION result over that\n', ...
                     ' window. Sensors actually available during the\n', ...
                     ' outage: IMU (accelerometer + gyroscope, propagation\n', ...
                     ' only), magnetometer (attitude updates if enabled),\n', ...
                     ' air data (diagnostic-only). GNSS position AND\n', ...
                     ' velocity measurements were unavailable.\n'], ...
                Result.EventReport.GPSOutage.Window_s(1), ...
                Result.EventReport.GPSOutage.Window_s(2));
        end

        fprintf('============================================================\n');

    catch ME

        fprintf('\n============================================================\n');
        fprintf(' CLEAN DIAGNOSIS\n');
        fprintf('============================================================\n');
        fprintf(' Reason : %s\n', ME.message);
        fprintf(' ID     : %s\n', ME.identifier);
        fprintf([' This is a controlled stop, not a crash: no partial\n', ...
                 ' result is presented as success.\n']);
        fprintf('============================================================\n');

        Result = struct('Status', 'Failed', 'ErrorIdentifier', ...
            ME.identifier, 'ErrorMessage', ME.message);

    end

end

function T = ternaryText(C, A, B)
    if C
        T = A;
    else
        T = B;
    end
end

function Validation = validateOutputs(RunInfo, PPResult, ...
    EstimationID, EstimationDirectory)
%VALIDATEOUTPUTS Post-run consistency checks (dimensions, identity).

    Checks = {};
    Verdicts = {};

    % 1. registered run artifacts present
    GtCsv = fullfile(RunInfo.FinalRunDirectory, 'GroundTruth', ...
        'GroundTruthTelemetry.csv');
    ImuCsv = fullfile(RunInfo.FinalRunDirectory, ...
        'RealisticSensorTelemetry', 'IMU.csv');
    GnssCsv = fullfile(RunInfo.FinalRunDirectory, ...
        'RealisticSensorTelemetry', 'GNSS.csv');
    MetaJson = fullfile(RunInfo.FinalRunDirectory, 'RunMetadata.json');

    if isfile(GtCsv) && isfile(ImuCsv) && isfile(GnssCsv) && ...
            isfile(MetaJson)
        Checks{end + 1} = 'run artifacts';
        Verdicts{end + 1} = 'OK (ground truth, sensors, metadata)';
    else
        Checks{end + 1} = 'run artifacts';
        Verdicts{end + 1} = 'MISSING FILES';
    end

    % 2. provenance completeness
    Meta = jsondecode(fileread(MetaJson));
    HasGC = isfield(Meta, 'GenerationConfig');

    Checks{end + 1} = 'provenance';

    if HasGC
        Verdicts{end + 1} = 'OK (GenerationConfig recorded)';
    else
        Verdicts{end + 1} = 'GenerationConfig MISSING';
    end

    % 3. estimation exports match the run identity (D3)
    if ~isempty(EstimationID)
        ReportFile = fullfile(EstimationDirectory, ...
            'EstimationReport.json');
        ResultsMat = fullfile(EstimationDirectory, ...
            'EstimationResults.mat');

        if isfile(ReportFile) && isfile(ResultsMat)
            R = jsondecode(fileread(ReportFile));
            Ok = strcmp(R.RunInfo.RunID, RunInfo.RunID) && ...
                strcmp(R.RunInfo.EstimationID, EstimationID) && ...
                strcmp(R.RunInfo.PreprocessID, PPResult.PreprocessID);

            Checks{end + 1} = 'export identity';

            if Ok
                Verdicts{end + 1} = 'OK (report/MAT identity matches run)';
            else
                Verdicts{end + 1} = 'IDENTITY MISMATCH';
            end

            % 4/5/6. EKF AND UKF: dimensions, finiteness, timestamps,
            % covariance (D2: both forward estimators are mandatory).
            M = load(ResultsMat);
            ER = M.EstimationResults;

            for FilterName = {'EKF', 'UKF'}
                Fwd = ER.Forward.(FilterName{1});
                State = Fwd.State;
                CovD = Fwd.CovDiag;
                T = Fwd.Time_s;

                DimOK = size(State, 2) >= 15;
                FiniteOK = all(isfinite(State(:)));
                CovOK = all(isfinite(CovD(:))) && all(CovD(:) >= 0);
                TimeOK = all(diff(T) > 0);

                Checks{end + 1} = [FilterName{1} ' state series'];

                if DimOK && FiniteOK
                    Verdicts{end + 1} = sprintf( ...
                        'OK (%d states x %d steps, finite)', ...
                        size(State, 2), size(State, 1));
                else
                    Verdicts{end + 1} = ...
                        'NON-FINITE OR WRONG DIMENSION';
                end

                Checks{end + 1} = [FilterName{1} ' covariance'];

                if CovOK
                    Verdicts{end + 1} = ...
                        'OK (finite, nonnegative diagonal)';
                else
                    Verdicts{end + 1} = 'INVALID COVARIANCE';
                end

                Checks{end + 1} = [FilterName{1} ' timestamps'];

                if TimeOK
                    Verdicts{end + 1} = sprintf( ...
                        'OK (monotonic, %.2f-%.2f s)', T(1), T(end));
                else
                    Verdicts{end + 1} = 'NON-MONOTONIC';
                end

            end

            % 7. CSV export identity (D3): the exported CSV set exists
            % and is non-empty (Review/ holds the exported CSVs; the
            % smoothed set is absent when smoothing is disabled, which
            % is the documented production default).
            CsvList = [dir(fullfile(EstimationDirectory, '*.csv')); ...
                dir(fullfile(EstimationDirectory, 'Review', '*.csv'))];
            Checks{end + 1} = 'CSV exports';

            if ~isempty(CsvList) && all([CsvList.bytes] > 0)
                Verdicts{end + 1} = sprintf( ...
                    'OK (%d non-empty CSV files incl. Review/)', ...
                    numel(CsvList));
            else
                Verdicts{end + 1} = 'MISSING OR EMPTY CSV EXPORTS';
            end

        else
            Checks{end + 1} = 'estimation exports';
            Verdicts{end + 1} = 'MISSING FILES';
        end

    end

    Validation = struct('Checks', {Checks}, 'Verdicts', {Verdicts});

end