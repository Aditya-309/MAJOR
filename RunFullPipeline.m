function Result = RunFullPipeline(Options)
%RUNFULLPIPELINE Unified user-facing entry point for the MAJOR simulator.
%
%   RUNFULLPIPELINE() with no arguments opens an interactive Command-Window
%   menu that consolidates every user-facing workflow (generation,
%   preprocessing, estimation, result viewing, run browsing).
%
%   Result = RUNFULLPIPELINE(Options) runs programmatically (batch/tests),
%   dispatching on Options.Operation. Supported operations:
%
%       .Operation  'FullPipeline'          generate+preprocess+estimate (default)
%                   'GenerateOnly'          flight + realistic sensors, stop
%                   'PreprocessExisting'    preprocess an existing registered run
%                   'EstimateExisting'      EKF+UKF an existing preprocessed revision
%                   'PreprocessAndEstimate' both, on an existing registered run
%                   'ViewResults'           load + plot existing estimation results
%                   'BrowseRuns'            list registered runs and relationships
%
%   Operation-specific fields (all optional):
%       .ScenarioSelector  1-7 (default 1 = StraightAndLevelCruise)  [generation]
%       .NoiseSeed         nonnegative integer (default 20261210)    [generation]
%       .Corruption        struct GNSS/IMU/Airspeed/Magnetometer %   [generation]
%       .ExperimentLabel   free-text provenance label               [generation]
%       .SkipEstimation    logical (default false) - generation only [FullPipeline]
%       .RunID             existing run id                          [existing ops]
%       .PreprocessID      existing preprocessing revision          [estimate/view]
%       .EstimationID      existing estimation revision             [view]
%
%   The production estimator is the approved 15-state EKF/UKF with
%   non-estimated consider parameters. Unsupported augmented models
%   (e.g. historical 18/21-state) are rejected clearly and are not exposed.
%
%   Result fields (where applicable): Operation, Status, RunID, PreprocessID,
%   EstimationID, RunDirectory, EstimationDirectory, GenerationConfig,
%   Validation, EventReport. A failed operation returns Status='Failed' with
%   ErrorIdentifier/ErrorMessage and is never reported as success.

    %% Self-location and path (root-path independent)
    ProjectRoot = fileparts(mfilename('fullpath'));
    addpath(ProjectRoot);
    addpath(fullfile(ProjectRoot, 'production'));

    % Fail-loud capability guard: the estimator package must resolve HERE.
    Resolved = which('estimation.StateDefinition');
    if ~contains(Resolved, ProjectRoot)
        error('Pipeline:RunFullPipeline:WrongEstimator', ...
            'estimation package resolved outside the project: %s', Resolved);
    end

    %% Dispatch: interactive menu when called with no arguments
    if nargin < 1
        Result = runMenu(ProjectRoot);
        return;
    end

    %% Programmatic path
    if ~isstruct(Options)
        error('Pipeline:RunFullPipeline:InvalidOptions', ...
            'Options must be a struct.');
    end

    Defaults = defaultOptions();
    Names = fieldnames(Defaults);
    for k = 1:numel(Names)
        if ~isfield(Options, Names{k})
            Options.(Names{k}) = Defaults.(Names{k});
        end
    end

    try
        switch Options.Operation
            case 'FullPipeline'
                Result = opFullPipeline(Options);
            case 'GenerateOnly'
                Result = opGenerate(Options);
            case 'PreprocessExisting'
                Result = opPreprocess(Options);
            case 'EstimateExisting'
                Result = opEstimate(Options);
            case 'PreprocessAndEstimate'
                Result = opPreprocessAndEstimate(Options);
            case 'ViewResults'
                Result = opViewResults(Options);
            case 'BrowseRuns'
                Result = opBrowseRuns(Options);
            otherwise
                error('Pipeline:RunFullPipeline:UnknownOperation', ...
                    'Unknown Operation "%s".', Options.Operation);
        end
    catch ME
        fprintf('\n============================================================\n');
        fprintf(' CLEAN DIAGNOSIS\n');
        fprintf('============================================================\n');
        fprintf(' Reason : %s\n', ME.message);
        fprintf(' ID     : %s\n', ME.identifier);
        fprintf(' This is a controlled stop, not a crash: no partial\n');
        fprintf(' result is presented as success.\n');
        fprintf('============================================================\n');
        Result = struct('Operation', Options.Operation, 'Status', 'Failed', ...
            'ErrorIdentifier', ME.identifier, 'ErrorMessage', ME.message);
    end
end

%% ======================================================================
%  Default options
%  ======================================================================
function D = defaultOptions()
    D = struct( ...
        'Operation', 'FullPipeline', ...
        'ScenarioSelector', 1, ...
        'NoiseSeed', 20261210, ...
        'Corruption', struct('GNSS', 0, 'IMU', 0, 'Airspeed', 0, 'Magnetometer', 0), ...
        'ExperimentLabel', 'RunFullPipeline', ...
        'SkipEstimation', false, ...
        'RunID', '', ...
        'PreprocessID', '', ...
        'EstimationID', '');
end

%% ======================================================================
%  INTERACTIVE MENU
%  ======================================================================
function Result = runMenu(ProjectRoot)
    Result = struct('Operation', 'Menu', 'Status', 'Exited');
    while true
        fprintf('\n============================================================\n');
        fprintf(' MAJOR - UNIFIED SIMULATOR LAUNCHER\n');
        fprintf('============================================================\n');
        fprintf('  1 = Generate a new flight and run the FULL pipeline\n');
        fprintf('  2 = Generate flight and realistic sensor data only\n');
        fprintf('  3 = Preprocess an existing registered run\n');
        fprintf('  4 = Run EKF + UKF on existing preprocessed data\n');
        fprintf('  5 = Preprocess and estimate an existing registered run\n');
        fprintf('  6 = View existing estimation results and plots\n');
        fprintf('  7 = Browse available registered flight runs\n');
        fprintf('  0 = Exit\n');
        fprintf('------------------------------------------------------------\n');
        choice = askInt('Select option [0-7]: ', 0, 7);

        switch choice
            case 1
                O = askGenerationConfig('FullPipeline');
                Result = opFullPipeline(O);
            case 2
                O = askGenerationConfig('GenerateOnly');
                Result = opGenerate(O);
            case 3
                O = selectExistingRun('PreprocessExisting');
                if ~isempty(O), Result = opPreprocess(O); else, Result = lastStatus('Cancelled'); end
            case 4
                O = selectExistingRun('EstimateExisting');
                if ~isempty(O), Result = opEstimate(O); else, Result = lastStatus('Cancelled'); end
            case 5
                O = selectExistingRun('PreprocessAndEstimate');
                if ~isempty(O), Result = opPreprocessAndEstimate(O); else, Result = lastStatus('Cancelled'); end
            case 6
                O = selectExistingRun('ViewResults');
                if ~isempty(O), Result = opViewResults(O); else, Result = lastStatus('Cancelled'); end
            case 7
                Result = opBrowseRuns(struct('Operation', 'BrowseRuns'));
            case 0
                fprintf('\nExiting MAJOR launcher.\n');
                Result = struct('Operation', 'Menu', 'Status', 'Exited');
                return;
        end

        fprintf('\n--- Operation finished (Status: %s). Returning to menu. ---\n', ...
            getStatus(Result));
    end
end

function S = getStatus(R)
    if isstruct(R) && isfield(R, 'Status'), S = R.Status; else, S = 'Unknown'; end
end

function R = lastStatus(S)
    R = struct('Operation', 'Menu', 'Status', S);
end

%% ---- interactive input helpers ---------------------------------------
function V = askInt(prompt, lo, hi)
    while true
        V = input(prompt);
        if isnumeric(V) && isscalar(V) && isfinite(V) && V == floor(V) && V >= lo && V <= hi
            return;
        end
        fprintf(2, '  Please enter an integer between %d and %d.\n', lo, hi);
    end
end

function V = askString(prompt, default)
    V = input(prompt, 's');
    if isempty(V), V = default; end
end

function OK = askYesNo(prompt)
    R = lower(strtrim(input(prompt, 's')));
    OK = any(strcmp(R, {'y', 'yes'}));
end

%% ---- generation configuration (from testrunscripts workflow) --------
function O = askGenerationConfig(Operation)
    fprintf('\n--- New flight configuration ---\n');
    fprintf('Scenarios:\n  1 StraightAndLevelCruise  2 ControlledClimb  3 CoordinatedTurn\n');
    fprintf('  4 CombinedManeuver       5 WindDisturbance  6 GPSOutageReference\n');
    fprintf('  7 SimulatedControlFailure\n');
    O = struct('Operation', Operation);
    O.ScenarioSelector = askInt('Select scenario [1-7]: ', 1, 7);

    if askYesNo('Manual sensor corruption? [y/N]: ')
        O.Corruption = struct( ...
            'GNSS', askPercent('GNSS corruption %: '), ...
            'IMU', askPercent('IMU corruption %: '), ...
            'Airspeed', askPercent('Airspeed corruption %: '), ...
            'Magnetometer', askPercent('Magnetometer corruption %: '));
    else
        O.Corruption = struct('GNSS', 0, 'IMU', 0, 'Airspeed', 0, 'Magnetometer', 0);
    end

    O.NoiseSeed = askInt('Noise seed (nonnegative integer): ', 0, intmax('int32'));
    O.ExperimentLabel = askString('Experiment label: ', 'RunFullPipeline');

    fprintf('\n--- Configuration summary ---\n');
    fprintf('  Scenario        : %d\n', O.ScenarioSelector);
    fprintf('  Corruption %%     : GNSS %.0f  IMU %.0f  Air %.0f  Mag %.0f\n', ...
        O.Corruption.GNSS, O.Corruption.IMU, O.Corruption.Airspeed, O.Corruption.Magnetometer);
    fprintf('  Noise seed      : %d\n', O.NoiseSeed);
    fprintf('  Label           : %s\n', O.ExperimentLabel);
    if ~askYesNo('Proceed? [y/N]: ')
        O = struct('Operation', Operation, 'Cancelled', true);
    end
end

function P = askPercent(prompt)
    while true
        P = input(prompt);
        if isnumeric(P) && isscalar(P) && isfinite(P) && P >= 0 && P <= 100, return; end
        fprintf(2, '  Enter a percentage between 0 and 100.\n');
    end
end

%% ---- existing-run selection (no manual RunID typing) ----------------
function O = selectExistingRun(Operation)
%SELECTEXISTINGRUN Discover + select run (and revision) by number. [] = cancelled.
    O = [];
    fprintf('\n--- Discovering registered runs ---\n');
    try
        RunList = preprocessing.DiscoverRuns(preprocessing.PreprocessingConfig());
        Registered = RunList.Registered;
    catch ME
        fprintf(2, '  Discovery failed: %s\n', ME.message);
        return;
    end

    if isempty(Registered)
        fprintf('  No registered runs available.\n');
        return;
    end

    EligMask = strcmp({Registered.Eligibility}, 'Eligible');
    Candidates = Registered(EligMask);
    if isempty(Candidates)
        fprintf('  Registered runs exist but none are eligible.\n');
        for k = 1:numel(Registered)
            fprintf('   %2d  %s  [%s]\n', k, Registered(k).RunID, Registered(k).Eligibility);
        end
        return;
    end

    fprintf('\n  #  RunID                            Scenario\n');
    for k = 1:numel(Candidates)
        Sc = '';
        if isfield(Candidates, 'ScenarioName'), Sc = Candidates(k).ScenarioName; end
        fprintf('  %2d  %s  %s\n', k, Candidates(k).RunID, Sc);
    end
    idx = askInt(sprintf('Select run [1-%d] (0 to cancel): ', numel(Candidates)), 0, numel(Candidates));
    if idx == 0, return; end
    RunID = Candidates(idx).RunID;

    O = struct('Operation', Operation, 'RunID', RunID, ...
        'ScenarioSelector', 1, 'NoiseSeed', 20261210, 'ExperimentLabel', 'RunFullPipeline', ...
        'Corruption', struct('GNSS', 0, 'IMU', 0, 'Airspeed', 0, 'Magnetometer', 0));

    % Estimation/View need a preprocessing revision.
    if any(strcmp(Operation, {'EstimateExisting', 'PreprocessAndEstimate', 'ViewResults'}))
        PPs = listPreprocessRevisions(RunID);
        if isempty(PPs) && strcmp(Operation, 'EstimateExisting')
            fprintf(2, '  No preprocessing revisions for %s (use op 3 or 5 first).\n', RunID);
            O = []; return;
        end
        if ~isempty(PPs)
            fprintf('\n  Preprocessing revisions:\n');
            for k = 1:numel(PPs), fprintf('   %2d  %s\n', k, PPs{k}); end
            j = askInt(sprintf('Select preprocessing revision [1-%d] (0 cancel): ', numel(PPs)), 0, numel(PPs));
            if j == 0, O = []; return; end
            O.PreprocessID = PPs{j};
        end
    end

    % View also needs an estimation revision.
    if strcmp(Operation, 'ViewResults')
        ESs = listEstimationRevisions(RunID);
        if isempty(ESs)
            fprintf(2, '  No estimation revisions for %s (run estimation first).\n', RunID);
            O = []; return;
        end
        fprintf('\n  Estimation revisions:\n');
        for k = 1:numel(ESs), fprintf('   %2d  %s\n', k, ESs{k}); end
        j = askInt(sprintf('Select estimation revision [1-%d] (0 cancel): ', numel(ESs)), 0, numel(ESs));
        if j == 0, O = []; return; end
        O.EstimationID = ESs{j};
    end
end

function PPs = listPreprocessRevisions(RunID)
    PPs = {};
    Root = projectPaths().PreprocessedRoot;
    D = dir(fullfile(Root, RunID));
    for k = 1:numel(D)
        if D(k).isdir && startsWith(D(k).name, [RunID '__PP_'])
            PPs{end+1} = D(k).name; %#ok<AGROW>
        end
    end
    PPs = sort(PPs);
end

function ESs = listEstimationRevisions(RunID)
    ESs = {};
    Root = projectPaths().EstimationRoot;
    D = dir(fullfile(Root, RunID));
    for k = 1:numel(D)
        if D(k).isdir && contains(D(k).name, '__ES_')
            ESs{end+1} = D(k).name; %#ok<AGROW>
        end
    end
    ESs = sort(ESs);
end

function P = projectPaths()
    P = struct();
    P.RunRoot = fullfile(pwd, 'production', 'Runs');
    P.PreprocessedRoot = fullfile(pwd, 'production', 'Preprocessed');
    P.EstimationRoot = fullfile(pwd, 'production', 'Estimation');
end

%% ======================================================================
%  OPERATIONS
%  ======================================================================
function Result = opFullPipeline(Options)
    if isfield(Options, 'Cancelled'), Result = lastStatus('Cancelled'); return; end
    preflightCard(Options);
    RunInfo = generateStage(Options);
    PPResult = preprocessStage(RunInfo.RunID);
    [EstimationID, EstimationDirectory] = estimateStage(RunInfo.RunID, PPResult.PreprocessID, Options);
    Result = finalizeResult(Options.Operation, RunInfo, PPResult, EstimationID, EstimationDirectory, Options);
end

function Result = opGenerate(Options)
    if isfield(Options, 'Cancelled'), Result = lastStatus('Cancelled'); return; end
    preflightCard(Options);
    fprintf('[1/1] generation (scenario -> JSBSim -> sensors -> noise) - STOP after sensors\n');
    RunInfo = generateStage(Options);
    fprintf('      generation complete. No preprocessing or estimation performed.\n');
    Result = struct('Operation', 'GenerateOnly', 'RunID', RunInfo.RunID, ...
        'RunDirectory', RunInfo.FinalRunDirectory, 'GenerationConfig', RunInfo.GenerationConfig, ...
        'Status', 'Completed');
    Result.PreprocessID = ''; Result.EstimationID = ''; Result.EstimationDirectory = '';
end

function Result = opPreprocess(Options)
    RunID = Options.RunID;
    fprintf('\n--- Preprocessing existing run %s ---\n', RunID);
    % Full InspectRun eligibility check first (never overwrite source/revision).
    Inspection = preprocessing.InspectRun(RunID, preprocessing.PreprocessingConfig());
    fprintf('  InspectRun eligibility: %s\n', char(string(Inspection.Eligibility)));
    if ~askYesNo('Create a NEW preprocessing revision? [y/N]: ')
        Result = lastStatus('Cancelled'); return;
    end
    PPResult = preprocessStage(RunID);
    Result = struct('Operation', 'PreprocessExisting', 'RunID', RunID, ...
        'PreprocessID', PPResult.PreprocessID, 'EstimationID', '', ...
        'EstimationDirectory', '', 'Status', 'Completed');
    fprintf('  preprocessed %s (source run unchanged).\n', PPResult.PreprocessID);
end

function Result = opEstimate(Options)
    RunID = Options.RunID; PPID = Options.PreprocessID;
    fprintf('\n--- EKF + UKF on existing preprocessed data ---\n');
    fprintf('  RunID        : %s\n', RunID);
    fprintf('  PreprocessID : %s\n', PPID);
    fprintf('  (no JSBSim truth / sensor noise / preprocessing regenerated)\n');
    [EstimationID, EstimationDirectory] = estimateStage(RunID, PPID, Options);
    Result = struct('Operation', 'EstimateExisting', 'RunID', RunID, ...
        'PreprocessID', PPID, 'EstimationID', EstimationID, ...
        'EstimationDirectory', EstimationDirectory, 'Status', 'Completed');
end

function Result = opPreprocessAndEstimate(Options)
    if ~isfield(Options, 'PreprocessID') || isempty(Options.PreprocessID)
        R1 = opPreprocess(Options);
        if ~strcmp(R1.Status, 'Completed'), Result = R1; return; end
        Options.PreprocessID = R1.PreprocessID;
    end
    Result = opEstimate(Options);
    Result.Operation = 'PreprocessAndEstimate';
end

function Result = opViewResults(Options)
    fprintf('\n--- Viewing existing estimation results (no filter rerun) ---\n');
    EstDir = fullfile(projectPaths().EstimationRoot, Options.RunID, Options.EstimationID);
    MatFile = fullfile(EstDir, 'EstimationResults.mat');
    if ~isfile(MatFile)
        error('Pipeline:RunFullPipeline:ResultsMissing', ...
            'No EstimationResults.mat under %s', EstDir);
    end
    M = load(MatFile);
    ER = M.EstimationResults;
    fprintf('  loaded %s\n', MatFile);
    plotResults(ER, Options.RunID, Options.EstimationID);
    Result = struct('Operation', 'ViewResults', 'RunID', Options.RunID, ...
        'PreprocessID', Options.PreprocessID, 'EstimationID', Options.EstimationID, ...
        'EstimationDirectory', EstDir, 'Status', 'Completed');
end

function Result = opBrowseRuns(~)
    fprintf('\n--- Registered flight runs (active registry) ---\n');
    RunList = preprocessing.DiscoverRuns(preprocessing.PreprocessingConfig());
    Registered = RunList.Registered;
    if isempty(Registered)
        fprintf('  (none)\n');
    else
        fprintf('  RunID                            Eligibility   Preproc  Estim\n');
        for k = 1:numel(Registered)
            RunID = Registered(k).RunID;
            nPP = numel(listPreprocessRevisions(RunID));
            nES = numel(listEstimationRevisions(RunID));
            fprintf('  %-32s %-12s %5d %6d\n', RunID, Registered(k).Eligibility, nPP, nES);
        end
    end
    fprintf('\n  Relationship: RunID (source) -> <RunID>__PP_... (Block 9) -> <RunID>__ES_... (Block 10)\n');
    Result = struct('Operation', 'BrowseRuns', 'Status', 'Completed');
end

%% ---- stage helpers (shared with FullPipeline) -----------------------
function RunInfo = generateStage(Options)
    fprintf('[gen] generation (scenario -> JSBSim -> sensors -> noise)\n');
    GenOptions = struct('ScenarioSelector', Options.ScenarioSelector, ...
        'NoiseSeed', Options.NoiseSeed, 'Corruption', Options.Corruption, ...
        'ExperimentLabel', Options.ExperimentLabel);
    RunInfo = GenerateProductionRun(GenOptions);
    fprintf('      run %s\n', RunInfo.RunID);
    if isfield(RunInfo.GenerationConfig, 'Scenario') && ...
            isfield(RunInfo.GenerationConfig.Scenario, 'AppliedSensorEvents')
        E = RunInfo.GenerationConfig.Scenario.AppliedSensorEvents;
        if isfield(E, 'GPSOutage') && E.GPSOutage.Applied
            fprintf('      GPS outage REALIZED: %.0f-%.0f s, %d of %d GNSS samples interrupted\n', ...
                E.GPSOutage.Window_s(1), E.GPSOutage.Window_s(2), ...
                E.GPSOutage.RowsAffected, E.GPSOutage.RowsTotal);
        end
    end
end

function PPResult = preprocessStage(RunID)
    fprintf('[pre] preprocessing (Block 9)\n');
    PPConfig = preprocessing.PreprocessingConfig();
    PPResult = preprocessing.PreprocessRun(RunID, PPConfig);
    fprintf('      preprocessed %s\n', PPResult.PreprocessID);
end

function [EstimationID, EstimationDirectory] = estimateStage(RunID, PreprocessID, Options)
    EstimationID = ''; EstimationDirectory = '';
    if isfield(Options, 'SkipEstimation') && Options.SkipEstimation
        fprintf('[est] estimation SKIPPED by request\n');
        return;
    end
    fprintf('[est] estimation (Block 10: EKF + UKF + evaluation)\n');
    Config = buildEstimationConfig(Options);
    EstResult = estimation.RunStateReconstruction(RunID, PreprocessID, Config, struct());
    EstimationID = EstResult.EstimationID;
    EstimationDirectory = EstResult.OutputDirectory;
    fprintf('      estimation %s\n', EstimationID);
end

function Config = buildEstimationConfig(Options)
    Config = estimation.EstimationConfig();
    % Production estimator is the approved 15-state baseline only. Historical
    % augmented models (18/21-state) are NOT exposed and are rejected clearly.
    if isfield(Options, 'EstimatorModel') && ~strcmp(Options.EstimatorModel, 'Default15')
        error('Pipeline:RunFullPipeline:UnsupportedEstimatorModel', ...
            ['EstimatorModel "%s" is not supported. The production estimator ', ...
             'is the 15-state EKF/UKF (EstimatorModel ''Default15'').'], ...
            Options.EstimatorModel);
    end
end

function Result = finalizeResult(Operation, RunInfo, PPResult, EstimationID, EstimationDirectory, Options)
    fprintf('[val] validation\n');
    Validation = validateOutputs(RunInfo, PPResult, EstimationID, EstimationDirectory);
    Result = struct('Operation', Operation, 'RunID', RunInfo.RunID, ...
        'PreprocessID', PPResult.PreprocessID, 'EstimationID', EstimationID, ...
        'RunDirectory', RunInfo.FinalRunDirectory, ...
        'EstimationDirectory', EstimationDirectory, ...
        'GenerationConfig', RunInfo.GenerationConfig, 'Validation', Validation);
    AllOK = all(startsWith(Validation.Verdicts, 'OK'));
    if AllOK, Result.Status = 'Completed'; else, Result.Status = 'CompletedWithValidationFailures'; end
    if isfield(RunInfo.GenerationConfig.Scenario, 'AppliedSensorEvents')
        Result.EventReport = RunInfo.GenerationConfig.Scenario.AppliedSensorEvents;
    else
        Result.EventReport = struct();
    end
    fprintf('\n============================================================\n');
    fprintf(' TRUST ASSESSMENT\n');
    fprintf('============================================================\n');
    fprintf(' Run               : %s\n', Result.RunID);
    fprintf(' Preprocessed      : %s\n', Result.PreprocessID);
    if isempty(EstimationID), fprintf(' Estimation        : not run\n'); else, fprintf(' Estimation        : %s\n', EstimationID); end
    for k = 1:numel(Validation.Checks)
        fprintf(' %-17s : %s\n', Validation.Checks{k}, Validation.Verdicts{k});
    end
    fprintf('============================================================\n');
end

function preflightCard(Options)
    fprintf('\n============================================================\n');
    fprintf(' PRE-FLIGHT\n');
    fprintf('============================================================\n');
    fprintf(' Scenario selector : %d\n', Options.ScenarioSelector);
    fprintf(' Noise seed        : %d (deterministic)\n', Options.NoiseSeed);
    fprintf(' Corruption %%      : GNSS %.0f  IMU %.0f  Air %.0f  Mag %.0f\n', ...
        Options.Corruption.GNSS, Options.Corruption.IMU, Options.Corruption.Airspeed, Options.Corruption.Magnetometer);
    fprintf(' Estimator         : Default15 (approved 15-state EKF/UKF)\n');
    fprintf('------------------------------------------------------------\n');
end

%% ======================================================================
%  RESULT VIEWER (ordinary MATLAB figures; Block 12 dashboard NOT implemented)
%  ======================================================================
function plotResults(ER, RunID, EstimationID)
    if ~isfield(ER, 'Forward'), fprintf('  No Forward results to plot.\n'); return; end
    T = ER.Forward.EKF.Time_s(:);
    Xe = ER.Forward.EKF.State;
    Xu = ER.Forward.UKF.State;
    Ce = ER.Forward.EKF.CovDiag;
    % Ground truth (position/velocity/attitude) if evaluated.
    hasGT = isfield(ER, 'Evaluation') && isfield(ER.Evaluation, 'ForwardEKF');
    % State layout: [pN pE pD vN vE vD roll pitch yaw bax bay baz bgx bgy bgz]
    figure('Name', '3D trajectory (NED)', 'Color', 'w');
    plot3(Xe(:,1), Xe(:,2), -Xe(:,3), 'b-', 'LineWidth', 1.2); grid on;
    xlabel('North (m)'); ylabel('East (m)'); zlabel('Altitude (m)');
    title(sprintf('EKF 3D trajectory - %s', RunID), 'Interpreter', 'none');

    figure('Name', 'EKF vs UKF position', 'Color', 'w');
    nm = {'pN (m)', 'pE (m)', 'pD (m)'};
    for a = 1:3
        subplot(3,1,a); plot(T, Xe(:,a), 'b-', T, Xu(:,a), 'r--'); grid on;
        ylabel(nm{a}); legend('EKF','UKF');
    end
    xlabel('Time (s)'); sgtitle('Position: EKF vs UKF');

    figure('Name', 'Velocity', 'Color', 'w');
    vn = {'vN (m/s)', 'vE (m/s)', 'vD (m/s)'};
    for a = 1:3
        subplot(3,1,a); plot(T, Xe(:,3+a), 'b-', T, Xu(:,3+a), 'r--'); grid on;
        ylabel(vn{a}); legend('EKF','UKF');
    end
    xlabel('Time (s)'); sgtitle('Velocity: EKF vs UKF');

    figure('Name', 'Attitude', 'Color', 'w');
    an = {'roll (deg)', 'pitch (deg)', 'yaw (deg)'};
    for a = 1:3
        subplot(3,1,a); plot(T, rad2deg(Xe(:,6+a)), 'b-', T, rad2deg(Xu(:,6+a)), 'r--'); grid on;
        ylabel(an{a}); legend('EKF','UKF');
    end
    xlabel('Time (s)'); sgtitle('Attitude (ZYX): EKF vs UKF');

    % Estimated uncertainty (position 1-sigma bounds) from CovDiag.
    figure('Name', 'Estimated position uncertainty', 'Color', 'w');
    for a = 1:3
        subplot(3,1,a);
        s = sqrt(max(Ce(:,a), 0));
        plot(T, Xe(:,a), 'b-', T, Xe(:,a)+s, 'b:', T, Xe(:,a)-s, 'b:'); grid on;
        ylabel(nm{a});
    end
    xlabel('Time (s)'); sgtitle('EKF position \pm1\sigma (estimated uncertainty)');

    % NIS / NEES diagnostics if present.
    if isfield(ER, 'Diagnostics') && isfield(ER.Diagnostics, 'Innovations') && ...
            isfield(ER.Diagnostics.Innovations, 'EKF')
        Inn = ER.Diagnostics.Innovations.EKF;
        if isfield(Inn, 'NIS') && isfield(Inn, 'Time_s')
            figure('Name', 'NIS diagnostics', 'Color', 'w');
            plot(Inn.Time_s(:), Inn.NIS(:), 'k.'); grid on;
            xlabel('Time (s)'); ylabel('NIS'); title('EKF NIS (all update types)');
        end
    end
    fprintf('  Plotted trajectory, position/velocity/attitude (EKF vs UKF), uncertainty bounds');
    if hasGT, fprintf(', evaluation available'); end
    fprintf('.\n');
    fprintf('  (Smoothing plots are only drawn when smoothing results exist and are enabled.)\n');
end

%% ======================================================================
%  POST-RUN VALIDATION (unchanged logic)
%  ======================================================================
function Validation = validateOutputs(RunInfo, PPResult, EstimationID, EstimationDirectory)
    Checks = {}; Verdicts = {};
    GtCsv = fullfile(RunInfo.FinalRunDirectory, 'GroundTruth', 'GroundTruthTelemetry.csv');
    ImuCsv = fullfile(RunInfo.FinalRunDirectory, 'RealisticSensorTelemetry', 'IMU.csv');
    GnssCsv = fullfile(RunInfo.FinalRunDirectory, 'RealisticSensorTelemetry', 'GNSS.csv');
    MetaJson = fullfile(RunInfo.FinalRunDirectory, 'RunMetadata.json');
    if isfile(GtCsv) && isfile(ImuCsv) && isfile(GnssCsv) && isfile(MetaJson)
        Checks{end+1} = 'run artifacts'; Verdicts{end+1} = 'OK (ground truth, sensors, metadata)';
    else
        Checks{end+1} = 'run artifacts'; Verdicts{end+1} = 'MISSING FILES';
    end
    Meta = jsondecode(fileread(MetaJson));
    Checks{end+1} = 'provenance';
    if isfield(Meta, 'GenerationConfig'), Verdicts{end+1} = 'OK (GenerationConfig recorded)';
    else, Verdicts{end+1} = 'GenerationConfig MISSING'; end
    if ~isempty(EstimationID)
        ReportFile = fullfile(EstimationDirectory, 'EstimationReport.json');
        ResultsMat = fullfile(EstimationDirectory, 'EstimationResults.mat');
        if isfile(ReportFile) && isfile(ResultsMat)
            R = jsondecode(fileread(ReportFile));
            Ok = strcmp(R.RunInfo.RunID, RunInfo.RunID) && strcmp(R.RunInfo.EstimationID, EstimationID) && strcmp(R.RunInfo.PreprocessID, PPResult.PreprocessID);
            Checks{end+1} = 'export identity';
            if Ok, Verdicts{end+1} = 'OK (report/MAT identity matches run)'; else, Verdicts{end+1} = 'IDENTITY MISMATCH'; end
            M = load(ResultsMat); ER = M.EstimationResults;
            for FilterName = {'EKF', 'UKF'}
                Fwd = ER.Forward.(FilterName{1});
                DimOK = size(Fwd.State, 2) >= 15; FiniteOK = all(isfinite(Fwd.State(:)));
                CovOK = all(isfinite(Fwd.CovDiag(:))) && all(Fwd.CovDiag(:) >= 0);
                TimeOK = all(diff(Fwd.Time_s) > 0);
                Checks{end+1} = [FilterName{1} ' state series'];
                if DimOK && FiniteOK, Verdicts{end+1} = sprintf('OK (%d states x %d steps, finite)', size(Fwd.State,2), size(Fwd.State,1));
                else, Verdicts{end+1} = 'NON-FINITE OR WRONG DIMENSION'; end
                Checks{end+1} = [FilterName{1} ' covariance'];
                if CovOK, Verdicts{end+1} = 'OK (finite, nonnegative diagonal)'; else, Verdicts{end+1} = 'INVALID COVARIANCE'; end
                Checks{end+1} = [FilterName{1} ' timestamps'];
                if TimeOK, Verdicts{end+1} = sprintf('OK (monotonic, %.2f-%.2f s)', Fwd.Time_s(1), Fwd.Time_s(end));
                else, Verdicts{end+1} = 'NON-MONOTONIC'; end
            end
            CsvList = [dir(fullfile(EstimationDirectory, '*.csv')); dir(fullfile(EstimationDirectory, 'Review', '*.csv'))];
            Checks{end+1} = 'CSV exports';
            if ~isempty(CsvList) && all([CsvList.bytes] > 0)
                Verdicts{end+1} = sprintf('OK (%d non-empty CSV files incl. Review/)', numel(CsvList));
            else
                Verdicts{end+1} = 'MISSING OR EMPTY CSV EXPORTS';
            end
        else
            Checks{end+1} = 'estimation exports'; Verdicts{end+1} = 'MISSING FILES';
        end
    end
    Validation = struct('Checks', {Checks}, 'Verdicts', {Verdicts});
end
