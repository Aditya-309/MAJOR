function Result = RunFullPipeline(Options)
%RUNFULLPIPELINE Unified user-facing entry point for the MAJOR simulator.
%
%   RUNFULLPIPELINE() with no arguments opens an interactive Command-Window
%   menu that consolidates every user-facing workflow (generation,
%   preprocessing, estimation, resilience, saved flights and the Block 12 laboratory).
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
%                   'LaunchResilienceGUI'   open the Block 11 resilience GUI
%                   'BrowseResilienceExperiments' list saved EXP_* experiments
%                   'LoadResilienceExperiment' load a saved experiment (read-only)
%                   'RunResilienceMonteCarlo' Block 11 multi-seed Monte Carlo
%                   'RunResilienceExperiment' run Options.Config (Block 11)
%                   'LaunchSimulationGUI'    open the Block 12 flight laboratory (App)
%                   'BrowseSimulationExperiments' open its linked Library (App, Library)
%                   'LoadSimulationExperiment' read a saved flight by immutable ID (Experiment)
%                   'ProjectInfo'           project and storage information
%                   'OpenExperimentArchive' list MAJOR_ARCHIVE\Resilience
%
%   Operation-specific fields (all optional):
%       .ScenarioSelector  1-7 (default 1 = StraightAndLevelCruise)  [generation]
%       .NoiseSeed         nonnegative integer (default 20261210)    [generation]
%       .Corruption        struct GNSS/IMU/Airspeed/Magnetometer %   [generation]
%       .ExperimentLabel   free-text provenance label               [generation]
%       .ShowPlots        logical (default false for batch; true in menu)
%       .SkipEstimation    logical (default false) - generation only [FullPipeline]
%       .RunID             existing run id                          [existing ops]
%       .PreprocessID      existing preprocessing revision          [estimate/view]
%       .EstimationID      existing estimation revision             [view]
%       .EstimatorSelection '' (default) or 'Both' = combined EKF+UKF (existing
%                          behavior); 'EKF' or 'UKF' = that chain alone. The
%                          unselected chain is recorded as NotExecuted - never
%                          plotted, never validated as OK, never fabricated.
%       .Config            resilience.ResilienceConfig() struct  [resilience ops]
%       .ExperimentID      saved experiment id or directory  [LoadResilienceExperiment]
%                          immutable B12_... ID only          [LoadSimulationExperiment]
%       .ExperimentDir     saved experiment directory         [LoadResilienceExperiment]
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
            case 'LaunchResilienceGUI'
                Result = opLaunchResilienceGUI(Options);
            case 'LaunchSimulationGUI'
                App = simulation.RunSimulationGUI();
                Result = struct('Operation', Options.Operation, 'Status', 'Completed', 'App', App);
            case 'BrowseSimulationExperiments'
                App = simulation.RunSimulationGUI();
                try
                    Library = simulation.ExperimentLibrary(App);
                catch ME
                    close(App.Figure);
                    rethrow(ME);
                end
                Result = struct('Operation', Options.Operation, 'Status', 'Completed', ...
                    'App', App, 'Library', Library);
            case 'LoadSimulationExperiment'
                Experiment = simulation.LoadExperiment(Options.ExperimentID);
                Result = struct('Operation', Options.Operation, 'Status', 'Completed', ...
                    'ExperimentID', Experiment.ID, 'Experiment', Experiment);
            case 'BrowseResilienceExperiments'
                Result = opBrowseResilienceExperiments(Options);
            case 'LoadResilienceExperiment'
                Result = opLoadResilienceExperiment(Options);
            case 'RunResilienceMonteCarlo'
                Result = opRunResilienceMonteCarlo(Options);
            case 'RunResilienceExperiment'
                Result = opRunResilienceExperiment(Options);
            case 'ProjectInfo'
                Result = opProjectInfo(Options);
            case 'OpenExperimentArchive'
                Result = opOpenExperimentArchive(Options);
            otherwise
                error('Pipeline:RunFullPipeline:UnknownOperation', ...
                    'Unknown Operation "%s".', Options.Operation);
        end
        if Options.ShowPlots && any(strcmp(Options.Operation, ...
                {'FullPipeline', 'EstimateExisting', 'PreprocessAndEstimate'}))
            Result = showCompletedPlots(Result);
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
        'ShowPlots', false, ...
        'Interactive', false, ...
        'RunID', '', ...
        'PreprocessID', '', ...
        'EstimationID', '', ...
        'EstimatorSelection', '', ...
        'Config', [], ...
        'ExperimentID', '', ...
        'ExperimentDir', '');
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
        printProjectStatus();
        fprintf('------------------------------------------------------------\n');
        fprintf(' Flight Simulation and State Reconstruction\n');
        fprintf('  1 = Generate a new flight and run the FULL pipeline\n');
        fprintf('  2 = Generate flight and realistic sensor data only\n');
        fprintf('  3 = Preprocess an existing registered run\n');
        fprintf('  4 = Run EKF + UKF on existing preprocessed data\n');
        fprintf('  5 = Preprocess and estimate an existing registered run\n');
        fprintf(' Results and Registered Flights\n');
        fprintf('  6 = View existing estimation results and plots\n');
        fprintf('  7 = Browse available registered flight runs\n');
        fprintf(' Navigation Resilience - Block 11\n');
        fprintf('  8 = Launch Navigation Resilience GUI\n');
        fprintf('  9 = Browse saved resilience experiments\n');
        fprintf(' 10 = Load saved resilience experiment\n');
        fprintf(' 11 = Run resilience Monte Carlo\n');
        fprintf(' Project and Data Management\n');
        fprintf(' 12 = View project and storage information\n');
        fprintf(' 13 = Open experiment archive\n');
        fprintf(' Interactive Flight Simulation Laboratory - Block 12\n');
        fprintf(' 14 = Open flight laboratory (What-If and Future Prediction)\n');
        fprintf(' 15 = Browse and load saved flights in the Experiment Library\n');
        fprintf('  0 = Exit\n');
        fprintf('------------------------------------------------------------\n');
        choice = askInt('Select option [0-15]: ', 0, 15);

        try
        switch choice
            case 1
                O = askGenerationConfig('FullPipeline');
                if ~isfield(O, 'Cancelled'), O.EstimatorSelection = askEstimatorSelection(); end
                O.ShowPlots = true; O.Interactive = true; Result = RunFullPipeline(O);
            case 2
                O = askGenerationConfig('GenerateOnly');
                O.ShowPlots = true; O.Interactive = true; Result = RunFullPipeline(O);
            case 3
                O = selectExistingRun('PreprocessExisting');
                if ~isempty(O), O.ShowPlots = true; O.Interactive = true; Result = RunFullPipeline(O); else, Result = lastStatus('Cancelled'); end
            case 4
                O = selectExistingRun('EstimateExisting');
                if ~isempty(O), O.ShowPlots = true; O.Interactive = true; Result = RunFullPipeline(O); else, Result = lastStatus('Cancelled'); end
            case 5
                O = selectExistingRun('PreprocessAndEstimate');
                if ~isempty(O), O.ShowPlots = true; O.Interactive = true; Result = RunFullPipeline(O); else, Result = lastStatus('Cancelled'); end
            case 6
                O = selectExistingRun('ViewResults');
                if ~isempty(O), O.ShowPlots = true; O.Interactive = true; Result = RunFullPipeline(O); else, Result = lastStatus('Cancelled'); end
            case 7
                Result = opBrowseRuns(struct('Operation', 'BrowseRuns'));
            case 8
                Result = RunFullPipeline(struct('Operation', 'LaunchResilienceGUI'));
            case 9
                Result = browseAndSelectExperiment();
            case 10
                O = selectSavedExperiment();
                if ~isempty(O), O.Interactive = true; Result = RunFullPipeline(O); else, Result = lastStatus('Cancelled'); end
            case 11
                Cfg = askResilienceMCConfig();
                if ~isempty(Cfg)
                    Result = RunFullPipeline(struct('Operation', 'RunResilienceMonteCarlo', ...
                        'Config', Cfg, 'Interactive', true));
                else
                    Result = lastStatus('Cancelled');
                end
            case 12
                Result = RunFullPipeline(struct('Operation', 'ProjectInfo'));
            case 13
                Result = RunFullPipeline(struct('Operation', 'OpenExperimentArchive'));
            case 14
                Result = RunFullPipeline(struct('Operation', 'LaunchSimulationGUI'));
            case 15
                Result = RunFullPipeline(struct('Operation', 'BrowseSimulationExperiments'));
            case 0
                fprintf('\nExiting MAJOR launcher.\n');
                Result = struct('Operation', 'Menu', 'Status', 'Exited');
                return;
        end

        catch ME
            fprintf(2, 'Operation failed: %s\n', ME.message);
            Result = struct('Operation','Menu','Status','Failed', ...
                'ErrorIdentifier',ME.identifier,'ErrorMessage',ME.message);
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
function V = askInt(prompt, lo, hi, default)
    while true
        raw = strtrim(input(prompt, 's'));
        if isempty(raw) && nargin >= 4, V = default; else, V = str2double(raw); end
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

function Sel = askEstimatorSelection()
%ASKESTIMATORSELECTION Interactive estimator-chain selection (1/2/3, 3 = default).
    fprintf('  Estimator chains:\n');
    fprintf('    1 = EKF only\n');
    fprintf('    2 = UKF only\n');
    fprintf('    3 = Both (default)\n');
    c = askInt('  Select estimators [1-3]: ', 1, 3, 3);
    switch c
        case 1
            Sel = 'EKF';
        case 2
            Sel = 'UKF';
        otherwise
            Sel = 'Both';
    end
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

    D = defaultOptions();
    O.NoiseSeed = askInt(sprintf('Noise seed [Enter = %d]: ', D.NoiseSeed), ...
        0, double(intmax('int32')), D.NoiseSeed);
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
        P = str2double(strtrim(input(prompt, 's')));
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
    if any(strcmp(Operation, {'EstimateExisting', 'ViewResults'}))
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

    % Estimation flows select estimator chains (1 EKF / 2 UKF / 3 Both = default).
    if any(strcmp(Operation, {'EstimateExisting', 'PreprocessAndEstimate'}))
        O.EstimatorSelection = askEstimatorSelection();
    end

    % View also needs an estimation revision.
    if strcmp(Operation, 'ViewResults')
        ESs = listEstimationRevisions(RunID);
        if isfield(O,'PreprocessID')
            keep = false(size(ESs));
            for k = 1:numel(ESs)
                try
                    R = jsondecode(fileread(fullfile(projectPaths().EstimationRoot,RunID,ESs{k},'EstimationReport.json')));
                    keep(k) = strcmp(R.RunInfo.PreprocessID,O.PreprocessID);
                catch
                    % Unreadable reports are not eligible for this selection.
                end
            end
            ESs = ESs(keep);
        end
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
    Root = fileparts(mfilename('fullpath'));
    P.ProjectRoot = Root;
    P.RunRoot = fullfile(Root, 'production', 'Runs');
    P.PreprocessedRoot = fullfile(Root, 'production', 'Preprocessed');
    P.EstimationRoot = fullfile(Root, 'production', 'Estimation');
    P.ResilienceRoot = fullfile(Root, 'production', 'Resilience');
    P.FailedRunsRoot = fullfile(Root, 'production', 'FailedRuns');
    P.WorkingRunsRoot = fullfile(Root, 'production', 'WorkingRuns');
    P.RunRegistryFile = fullfile(Root, 'production', 'RunRegistry.json');
    P.ArchiveRoot = fullfile(fileparts(Root), 'MAJOR_ARCHIVE');
    P.SimulationRoot = fullfile(Root, 'production', 'Simulation');
    P.SimulationImports = fullfile(Root, 'imports', 'Block11');
    P.SimulationWork = fullfile(Root, 'temp', 'Block12Work');
    P.SimulationArchive = fullfile(P.ArchiveRoot, 'Simulation');
    P.ArchiveResilienceRoot = fullfile(P.ArchiveRoot, 'Resilience');
    P.TempWorkspaceRoot = fullfile(getenv('TEMP'), 'MAJOR_ResilienceWorkspaces');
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
    if Options.Interactive && ~askYesNo('Create a NEW preprocessing revision? [y/N]: ')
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
    fprintf('\n--- %s on existing preprocessed data ---\n', estimatorChainLabel(Options));
    fprintf('  RunID        : %s\n', RunID);
    fprintf('  PreprocessID : %s\n', PPID);
    fprintf('  (no JSBSim truth / sensor noise / preprocessing regenerated)\n');
    [EstimationID, EstimationDirectory] = estimateStage(RunID, PPID, Options);
    Result = struct('Operation', 'EstimateExisting', 'RunID', RunID, ...
        'PreprocessID', PPID, 'EstimationID', EstimationID, ...
        'EstimationDirectory', EstimationDirectory, 'Status', 'Completed', ...
        'EstimatorSelection', estimatorSelectionValue(Options));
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
    Sel = estimatorSelectionValue(Options);
    if isempty(Sel) || strcmpi(Sel, 'Both')
        fprintf('[est] estimation (Block 10: EKF + UKF + evaluation)\n');
    else
        fprintf('[est] estimation (Block 10: %s only + evaluation)\n', upper(Sel));
    end
    Config = buildEstimationConfig(Options);
    % F03 seam: Options.EstimatorSelection restricts execution to the
    % selected chain(s); '' or 'Both' keeps the historical combined run.
    EstResult = estimation.RunStateReconstruction(RunID, PreprocessID, Config, ...
        struct('EstimatorSelection', Sel));
    EstimationID = EstResult.EstimationID;
    EstimationDirectory = EstResult.OutputDirectory;
    fprintf('      estimation %s\n', EstimationID);
end

function Sel = estimatorSelectionValue(Options)
%ESTIMATORSELECTIONVALUE Normalize Options.EstimatorSelection to a text scalar.
%   Value validation is owned by estimation.RunStateReconstruction's
%   resolveEstimatorSelection seam (single source of truth); this launcher
%   only passes the selection through.
    Sel = '';
    if isfield(Options, 'EstimatorSelection') && ~isempty(Options.EstimatorSelection)
        Sel = strtrim(char(Options.EstimatorSelection));
    end
end

function T = estimatorChainLabel(Options)
%ESTIMATORCHAINLABEL Human-readable chain label for result/plot labels.
    switch lower(strtrim(estimatorSelectionValue(Options)))
        case {'', 'both'}
            T = 'EKF + UKF';
        case 'ekf'
            T = 'EKF';
        case 'ukf'
            T = 'UKF';
        otherwise
            T = estimatorSelectionValue(Options);
    end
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
    Result.EstimatorSelection = estimatorSelectionValue(Options);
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
    fprintf(' Estimator         : Default15 (approved 15-state EKF/UKF), chains: %s\n', ...
        estimatorChainLabel(Options));
    fprintf('------------------------------------------------------------\n');
end

%% ======================================================================
%  RESULT VIEWER (ordinary MATLAB figures; the UNIFIED dashboard is
%  Block 13 - Block 12 is the resilience export handoff, not a dashboard)
%  ======================================================================
function Result = showCompletedPlots(Result)
    if ~strcmp(Result.Status, 'Completed') || ~isfield(Result, 'EstimationID') || ...
            isempty(Result.EstimationID), return; end
    try
        M = load(fullfile(Result.EstimationDirectory, 'EstimationResults.mat'), 'EstimationResults');
        ER = M.EstimationResults;
        if ~(chainExecuted(ER.Forward.EKF) || chainExecuted(ER.Forward.UKF))
            Result.PlotStatus = 'Skipped';
            Result.PlotNote = 'No executed estimator chains (estimator selection).';
            fprintf('  Plotting skipped: no executed estimator chains.\n');
            return;
        end
        plotResults(ER, Result.RunID, Result.EstimationID);
        Result.PlotStatus = 'Completed';
    catch ME
        Result.PlotStatus = 'Failed';
        Result.PlotError = ME.message;
        fprintf(2, 'Estimation saved successfully; plotting failed: %s\n', ME.message);
    end
end

function TF = isNotExecutedChain(F)
%ISNOTEXECUTEDCHAIN True for estimator placeholders written by selection.
    TF = isstruct(F) && isfield(F, 'Status') && ...
        strcmpi(strtrim(char(string(F.Status))), 'NotExecuted');
end

function TF = chainExecuted(F)
%CHAINEXECUTED True when a forward chain holds real (non-placeholder) data.
    TF = isstruct(F) && ~isNotExecutedChain(F) && ...
        isfield(F, 'Time_s') && ~isempty(F.Time_s) && ...
        isfield(F, 'State') && ~isempty(F.State);
end

function T = executedChainLabel(hasE, hasU)
    if hasE && hasU, T = 'EKF and UKF'; elseif hasE, T = 'EKF'; else, T = 'UKF'; end
end

function plotResults(ER, RunID, EstimationID)
    E = ER.Forward.EKF; U = ER.Forward.UKF;
    hasE = chainExecuted(E); hasU = chainExecuted(U);
    if ~hasE && ~hasU
        fprintf('  No executed estimator chains to plot (all recorded as NotExecuted).\n');
        return;
    end
    Te = []; Tu = []; Xe = []; Xu = []; Ce = []; Cu = [];
    if hasE
        Te = E.Time_s(:); Xe = E.State; Ce = E.CovDiag;
        if isfield(E,'Valid'), Xe(~logical(E.Valid(:)),:) = NaN; end
    end
    if hasU
        Tu = U.Time_s(:); Xu = U.State; Cu = U.CovDiag;
        if isfield(U,'Valid'), Xu(~logical(U.Valid(:)),:) = NaN; end
    end
    Tag = sprintf('%s | %s', RunID, EstimationID);
    % Evaluation stores estimate-minus-truth errors on each filter time grid.
    Ge = []; Gu = [];
    if isfield(ER,'Evaluation')
        if hasE, Ge = truthPosition(ER.Evaluation,'ForwardEKF',Xe); end
        if hasU, Gu = truthPosition(ER.Evaluation,'ForwardUKF',Xu); end
    end
    labels = {{'pN (m)','pE (m)','pD (m)'}, ...
        {'vN (m/s)','vE (m/s)','vD (m/s)'}, {'Roll (deg)','Pitch (deg)','Yaw (deg)'}};
    % Separate trajectory figures per executed chain; the combined EKF vs UKF
    % comparison figure appears only when BOTH chains were executed.
    if hasE
        figure('Name','3D trajectory (NED) - EKF','Color','w'); hold on;
        if ~isempty(Ge), plot3(Ge(:,1),Ge(:,2),-Ge(:,3),'k-','LineWidth',1.5,'DisplayName','Ground truth'); end
        plot3(Xe(:,1),Xe(:,2),-Xe(:,3),'b-','LineWidth',1.2,'DisplayName','EKF');
        grid on; view(3); axis normal; axis auto;
        xlabel('North (m)'); ylabel('East (m)'); zlabel('Up relative to NED origin (m)');
        legend('Location','best'); title(sprintf('%s - %s','EKF 3D trajectory',RunID),'Interpreter','none');
    end
    if hasU
        figure('Name','3D trajectory (NED) - UKF','Color','w'); hold on;
        if ~isempty(Gu), plot3(Gu(:,1),Gu(:,2),-Gu(:,3),'k-','LineWidth',1.5,'DisplayName','Ground truth'); end
        plot3(Xu(:,1),Xu(:,2),-Xu(:,3),'r--','LineWidth',1.2,'DisplayName','UKF');
        grid on; view(3); axis normal; axis auto;
        xlabel('North (m)'); ylabel('East (m)'); zlabel('Up relative to NED origin (m)');
        legend('Location','best'); title(sprintf('%s - %s','UKF 3D trajectory',RunID),'Interpreter','none');
    end
    if hasE && hasU
        figure('Name','3D trajectory (NED) - EKF vs UKF','Color','w'); hold on;
        G = Ge; if isempty(G), G = Gu; end
        if ~isempty(G), plot3(G(:,1),G(:,2),-G(:,3),'k-','LineWidth',1.5,'DisplayName','Ground truth'); end
        plot3(Xe(:,1),Xe(:,2),-Xe(:,3),'b-','LineWidth',1.2,'DisplayName','EKF');
        plot3(Xu(:,1),Xu(:,2),-Xu(:,3),'r--','LineWidth',1.2,'DisplayName','UKF');
        grid on; view(3); axis normal; axis auto;
        xlabel('North (m)'); ylabel('East (m)'); zlabel('Up relative to NED origin (m)');
        legend('Location','best'); title(sprintf('%s - %s','Combined 3D trajectory',RunID),'Interpreter','none');
    end
    % State-group time series: combined labels only when both chains executed.
    if hasE && hasU
        groups = {'EKF vs UKF position','Velocity','Attitude'};
        groupTitles = {'Position: EKF vs UKF','Velocity: EKF vs UKF','Attitude (ZYX): EKF vs UKF'};
    else
        groups = {[executedChainLabel(hasE, hasU) ' position'],'Velocity','Attitude'};
        groupTitles = {['Position: ' executedChainLabel(hasE, hasU)], ...
            ['Velocity: ' executedChainLabel(hasE, hasU)], ...
            ['Attitude (ZYX): ' executedChainLabel(hasE, hasU)]};
    end
    for g = 1:3
        figure('Name',groups{g},'Color','w');
        for a = 1:3
            c = (g-1)*3+a;
            subplot(3,1,a); hold on;
            if hasE
                ye = Xe(:,c); if g == 3, ye = rad2deg(ye); end
                plot(Te,ye,'b-','DisplayName','EKF');
            end
            if hasU
                yu = Xu(:,c); if g == 3, yu = rad2deg(yu); end
                plot(Tu,yu,'r--','DisplayName','UKF');
            end
            grid on; ylabel(labels{g}{a}); legend('Location','best');
        end
        xlabel('Time (s)'); sgtitle(groupTitles{g});
    end
    figure('Name','Estimated position uncertainty','Color','w');
    for a = 1:3
        subplot(3,1,a); hold on;
        if hasE
            se = sqrt(max(Ce(:,a),0));
            plot(Te,Xe(:,a),'b-', 'DisplayName','EKF');
            plot(Te,Xe(:,a)+se,'b:', 'DisplayName','EKF +/-1 sigma');
            plot(Te,Xe(:,a)-se,'b:', 'HandleVisibility','off');
        end
        if hasU
            su = sqrt(max(Cu(:,a),0));
            plot(Tu,Xu(:,a),'r--', 'DisplayName','UKF');
            plot(Tu,Xu(:,a)+su,'r:', 'DisplayName','UKF +/-1 sigma');
            plot(Tu,Xu(:,a)-su,'r:', 'HandleVisibility','off');
        end
        grid on; ylabel(labels{1}{a}); legend('Location','best');
    end
    xlabel('Time (s)');
    if hasE && hasU
        sgtitle('EKF and UKF position uncertainty (±1 sigma)');
    else
        sgtitle([executedChainLabel(hasE, hasU) ' position uncertainty (±1 sigma)']);
    end
    if (hasE && ~isempty(Ge)) || (hasU && ~isempty(Gu))
        figure('Name','3D position error','Color','w'); hold on;
        if hasE && ~isempty(Ge)
            plot(Te,vecnorm(Xe(:,1:3)-Ge,2,2),'b-','DisplayName','EKF');
        end
        if hasU && ~isempty(Gu)
            plot(Tu,vecnorm(Xu(:,1:3)-Gu,2,2),'r--','DisplayName','UKF');
        end
        grid on; xlabel('Time (s)'); ylabel('3D position error (m)'); legend('Location','best');
        title({'Position error against truth',Tag},'Interpreter','none');
    end
    if isfield(ER,'Diagnostics') && isfield(ER.Diagnostics,'Innovations')
        I = ER.Diagnostics.Innovations;
        hasIE = hasE && isfield(I,'EKF') && all(isfield(I.EKF,{'Time_s','NIS'})) && ~isempty(I.EKF.Time_s);
        hasIU = hasU && isfield(I,'UKF') && all(isfield(I.UKF,{'Time_s','NIS'})) && ~isempty(I.UKF.Time_s);
        if hasIE || hasIU
            figure('Name','NIS diagnostics','Color','w'); hold on;
            if hasIE, plot(I.EKF.Time_s(:),I.EKF.NIS(:),'b.','DisplayName','EKF'); end
            if hasIU, plot(I.UKF.Time_s(:),I.UKF.NIS(:),'r.','DisplayName','UKF'); end
            grid on; xlabel('Time (s)'); ylabel('NIS'); legend('Location','best');
            title({'NIS (all update types; no common threshold assumed)',Tag},'Interpreter','none');
        end
    end
    if isfield(ER,'Evaluation') && all(isfield(ER.Evaluation,{'ForwardEKF','ForwardUKF'}))
        A = ER.Evaluation.ForwardEKF; B = ER.Evaluation.ForwardUKF;
        hasNE = hasE && isfield(A,'NEES') && numel(A.NEES)==numel(Te);
        hasNU = hasU && isfield(B,'NEES') && numel(B.NEES)==numel(Tu);
        if hasNE || hasNU
            figure('Name','NEES diagnostics','Color','w'); hold on;
            if hasNE, plot(Te,A.NEES(:),'b-','DisplayName','EKF'); end
            if hasNU, plot(Tu,B.NEES(:),'r--','DisplayName','UKF'); end
            grid on; xlabel('Time (s)'); ylabel('NEES'); legend('Location','best');
            title({'Truth-based NEES',Tag},'Interpreter','none');
        end
    end
    drawnow;
    fprintf('  Result figures displayed.\n');
    if (hasE && isempty(Ge)) || (hasU && isempty(Gu))
        fprintf('  Ground truth unavailable for one or both filters; omitted where unavailable.\n');
    end
end

function G = truthPosition(Evaluation, Field, X)
%TRUTHPOSITION Reconstruct truth positions from evaluation errors.
%   Returns [] for a not-executed chain or an empty state series - truth is
%   never fabricated for a chain that was not run.
    G = [];
    if isempty(X), return; end
    if ~isfield(Evaluation,Field), return; end
    M = Evaluation.(Field);
    if isNotExecutedChain(M), return; end
    if isfield(M,'PositionError_m') && isequal(size(M.PositionError_m),size(X(:,1:3)))
        G = X(:,1:3)-M.PositionError_m;
    end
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
                if isNotExecutedChain(Fwd)
                    % Unselected chain: reported as NotExecuted - never
                    % 'Failed', never validated OK, never fabricated.
                    Checks{end+1} = [FilterName{1} ' state series'];
                    Verdicts{end+1} = 'NotExecuted (estimator selection)';
                    Checks{end+1} = [FilterName{1} ' covariance'];
                    Verdicts{end+1} = 'NotExecuted (estimator selection)';
                    Checks{end+1} = [FilterName{1} ' timestamps'];
                    Verdicts{end+1} = 'NotExecuted (estimator selection)';
                    continue;
                end
                % Executed chain: exactly 15 state columns; empty series can
                % never pass any check vacuously.
                RowsOK = ~isempty(Fwd.State) && size(Fwd.State, 1) > 0 && ~isempty(Fwd.Time_s);
                DimOK = size(Fwd.State, 2) == 15;
                FiniteOK = RowsOK && all(isfinite(Fwd.State(:)));
                CovOK = RowsOK && all(isfinite(Fwd.CovDiag(:))) && all(Fwd.CovDiag(:) >= 0);
                TimeOK = RowsOK && all(diff(Fwd.Time_s) > 0);
                Checks{end+1} = [FilterName{1} ' state series'];
                if DimOK && FiniteOK
                    Verdicts{end+1} = sprintf('OK (%d states x %d steps, finite)', size(Fwd.State,2), size(Fwd.State,1));
                elseif ~RowsOK
                    Verdicts{end+1} = 'EMPTY STATE SERIES';
                else
                    Verdicts{end+1} = 'NON-FINITE OR WRONG DIMENSION';
                end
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

%% ======================================================================
%  NAVIGATION RESILIENCE - BLOCK 11 AND PROJECT/DATA MANAGEMENT OPS
%  ======================================================================
function Result = opLaunchResilienceGUI(~)
    fprintf('\n--- Launching Navigation Resilience GUI (Block 11) ---\n');
    App = resilience.RunNavigationResilience('gui');
    Result = struct('Operation', 'LaunchResilienceGUI', 'Status', 'Completed', 'App', App);
    fprintf('  GUI launched (resilience.ResilienceGUI).\n');
end

function Result = opBrowseResilienceExperiments(~)
    fprintf('\n--- Saved resilience experiments (Block 11) ---\n');
    P = projectPaths();
    Active = listExperimentEntries(P.ResilienceRoot, 'Active');
    Archive = listExperimentEntries(P.ArchiveResilienceRoot, 'Archive');
    for k = 1:numel(Active), Active(k).Index = k; end
    for k = 1:numel(Archive), Archive(k).Index = numel(Active) + k; end

    fprintf('\n  Active production experiments (%s):\n', P.ResilienceRoot);
    if isempty(Active)
        fprintf('    (none)\n');
    else
        printExperimentTable(Active, 0);
    end

    fprintf('\n  Archived experiments (%s):\n', P.ArchiveResilienceRoot);
    if ~isfolder(P.ArchiveResilienceRoot)
        fprintf('    (archive not present - skipped)\n');
    elseif isempty(Archive)
        fprintf('    (none)\n');
    else
        printExperimentTable(Archive, numel(Active));
    end

    All = [Active(:); Archive(:)];
    fprintf('\n  %d saved experiment(s) total. Manifests are read-only.\n', numel(All));
    Result = struct('Operation', 'BrowseResilienceExperiments', 'Status', 'Completed');
    Result.ActiveCount = numel(Active);
    Result.ArchiveCount = numel(Archive);
    Result.Experiments = All;
end

function Result = opLoadResilienceExperiment(Options)
    [ExpDir, ExpID] = resolveExperimentTarget(Options);
    fprintf('\n--- Loading saved resilience experiment (read-only; NO estimation rerun) ---\n');
    Manifest = resilience.LoadExperiment(ExpDir);
    if isfield(Manifest, 'ExperimentID') && ~isempty(Manifest.ExperimentID)
        ExpID = char(string(Manifest.ExperimentID));
    end
    printExperimentSummary(Manifest, ExpDir);
    ViewMode = 'TextualSummary';
    if desktopAvailable()
        try
            Fig = buildExperimentViews(ExpDir, ExpID);
            ViewMode = 'GUI';
            fprintf('  Results + Diagnostics views opened in uifigure "%s".\n', Fig.Name);
        catch ME
            fprintf(2, '  GUI views unavailable (%s); textual summary retained.\n', ME.message);
        end
    else
        fprintf('  No MATLAB desktop available: textual summary from the manifest only.\n');
    end
    Result = struct('Operation', 'LoadResilienceExperiment', 'Status', 'Completed', ...
        'ExperimentID', ExpID, 'ExperimentDirectory', ExpDir, 'ViewMode', ViewMode);
    Result.Manifest = Manifest;
end

function Result = opRunResilienceMonteCarlo(Options)
    if ~isfield(Options, 'Config') || isempty(Options.Config)
        error('Pipeline:RunFullPipeline:MissingResilienceConfig', ...
            ['Operation ''RunResilienceMonteCarlo'' requires Options.Config ', ...
             '(resilience.ResilienceConfig() with Config.MC.Seeds set).']);
    end
    fprintf('\n--- Resilience Monte Carlo (Block 11) ---\n');
    MCResult = resilience.RunResilienceMonteCarlo(Options.Config);
    Status = 'Completed';
    if isfield(MCResult, 'Status')
        Status = normalizeStatus(char(string(MCResult.Status)));
    end
    Result = struct('Operation', 'RunResilienceMonteCarlo', 'Status', Status);
    if isfield(MCResult, 'MCID'), Result.MCID = char(string(MCResult.MCID)); end
    if isfield(MCResult, 'OutputDirectory')
        Result.OutputDirectory = char(string(MCResult.OutputDirectory));
        fprintf('  Monte Carlo output: %s (Status: %s)\n', Result.OutputDirectory, Status);
    else
        fprintf('  Monte Carlo finished (Status: %s).\n', Status);
    end
    Result.MCResult = MCResult;
end

function Result = opRunResilienceExperiment(Options)
    if ~isfield(Options, 'Config') || isempty(Options.Config)
        error('Pipeline:RunFullPipeline:MissingResilienceConfig', ...
            ['Operation ''RunResilienceExperiment'' requires Options.Config ', ...
             '(a resilience.ResilienceConfig() struct).']);
    end
    fprintf('\n--- Resilience experiment (Block 11) ---\n');
    ExpResult = resilience.RunExperiment(Options.Config);
    Status = 'Completed';
    if isfield(ExpResult, 'Status')
        Status = normalizeStatus(char(string(ExpResult.Status)));
    end
    Result = struct('Operation', 'RunResilienceExperiment', 'Status', Status);
    if isfield(ExpResult, 'ExperimentID')
        Result.ExperimentID = char(string(ExpResult.ExperimentID));
    end
    if isfield(ExpResult, 'ExperimentDirectory')
        Result.ExperimentDirectory = char(string(ExpResult.ExperimentDirectory));
    end
    Result.ExperimentResult = ExpResult;
    fprintf('  Experiment finished (Status: %s).\n', Status);
end

function Result = opProjectInfo(~)
    P = projectPaths();
    fprintf('\n============================================================\n');
    fprintf(' PROJECT AND STORAGE INFORMATION\n');
    fprintf('============================================================\n');
    fprintf('  Project root           : %s\n', P.ProjectRoot);
    fprintf('  production/Runs        : %s\n', P.RunRoot);
    fprintf('  production/Preprocessed: %s\n', P.PreprocessedRoot);
    fprintf('  production/Estimation  : %s\n', P.EstimationRoot);
    fprintf('  production/Resilience  : %s\n', P.ResilienceRoot);
    fprintf('  production/Simulation  : %s\n', P.SimulationRoot);
    fprintf('  Block 12 imports       : %s\n', P.SimulationImports);
    fprintf('  Scratch (on demand)    : %s\n', P.SimulationWork);
    fprintf('  Read-only flights      : %s\n', P.SimulationArchive);
    fprintf('  Blocks 1-12 complete. Laboratory: 14 | Saved flights: 15\n');
    fprintf('  Research limits: native timing test T12-10 failed (117.67455 m).\n');
    fprintf('  production/FailedRuns  : %s\n', P.FailedRunsRoot);
    fprintf('  production/WorkingRuns : %s\n', P.WorkingRunsRoot);
    fprintf('  RunRegistry.json       : %s%s\n', P.RunRegistryFile, existsNote(P.RunRegistryFile));
    fprintf('  Temp workspace root    : %%TEMP%%\\MAJOR_ResilienceWorkspaces\n');
    fprintf('                         : %s%s\n', P.TempWorkspaceRoot, existsNote(P.TempWorkspaceRoot));
    fprintf('                         (temporary Block 11 branch workspaces; prunable when idle)\n');
    fprintf('  MAJOR_ARCHIVE          : %s%s\n', P.ArchiveRoot, existsNote(P.ArchiveRoot));
    fprintf('============================================================\n');
    Result = struct('Operation', 'ProjectInfo', 'Status', 'Completed', ...
        'ProjectRoot', P.ProjectRoot, 'RunRoot', P.RunRoot, ...
        'PreprocessedRoot', P.PreprocessedRoot, 'EstimationRoot', P.EstimationRoot, ...
        'ResilienceRoot', P.ResilienceRoot, 'FailedRunsRoot', P.FailedRunsRoot, ...
        'WorkingRunsRoot', P.WorkingRunsRoot, 'RunRegistryFile', P.RunRegistryFile, ...
        'SimulationRoot', P.SimulationRoot, 'SimulationImports', P.SimulationImports, ...
        'SimulationWork', P.SimulationWork, 'SimulationArchive', P.SimulationArchive, ...
        'TempWorkspaceRoot', P.TempWorkspaceRoot, 'ArchiveRoot', P.ArchiveRoot);
end

function Result = opOpenExperimentArchive(~)
    P = projectPaths();
    Arch = P.ArchiveResilienceRoot;
    fprintf('\n--- Experiment archive (MAJOR_ARCHIVE\\Resilience) ---\n');
    Entries = struct('Name', {}, 'IsDir', {}, 'Bytes', {}, 'Modified', {});
    if ~isfolder(Arch)
        fprintf('  Archive folder not present: %s\n', Arch);
        fprintf('  (no archived resilience experiments to list - handled gracefully)\n');
        Result = struct('Operation', 'OpenExperimentArchive', 'Status', 'Completed', ...
            'ArchivePath', Arch, 'Available', false);
        Result.Entries = Entries;
        return;
    end
    D = dir(Arch);
    for k = 1:numel(D)
        if any(strcmp(D(k).name, {'.', '..'})), continue; end
        Entries(end+1) = struct('Name', D(k).name, 'IsDir', D(k).isdir, ...
            'Bytes', D(k).bytes, 'Modified', D(k).date); %#ok<AGROW>
    end
    if isempty(Entries)
        fprintf('  (archive folder is empty)\n');
    else
        fprintf('  %-44s %-6s %12s  %s\n', 'Name', 'Type', 'Bytes', 'Modified');
        for k = 1:numel(Entries)
            if Entries(k).IsDir, T = 'dir'; else, T = 'file'; end
            fprintf('  %-44s %-6s %12d  %s\n', Entries(k).Name, T, ...
                Entries(k).Bytes, Entries(k).Modified);
        end
    end
    fprintf('  Archived experiments can be loaded with option 10 by ID or full path.\n');
    Result = struct('Operation', 'OpenExperimentArchive', 'Status', 'Completed', ...
        'ArchivePath', Arch, 'Available', true);
    Result.Entries = Entries;
end

%% ---- resilience experiment discovery (read-only) ---------------------
function Entries = listExperimentEntries(Root, Origin)
%LISTEXPERIMENTENTRIES EXP_* experiment dirs with manifest summary fields.
    Entries = struct('Index', {}, 'ID', {}, 'Origin', {}, 'Directory', {}, ...
        'Status', {}, 'Scenario', {}, 'Estimators', {}, 'Branches', {}, 'HasManifest', {});
    if ~isfolder(Root), return; end
    D = dir(fullfile(Root, 'EXP_*'));
    Names = {};
    for k = 1:numel(D)
        if D(k).isdir, Names{end+1} = D(k).name; end %#ok<AGROW>
    end
    Names = sort(Names);
    for k = 1:numel(Names)
        DirNow = fullfile(Root, Names{k});
        [M, OK] = readExperimentManifest(DirNow);
        if OK
            E = struct('Index', 0, 'ID', Names{k}, 'Origin', Origin, 'Directory', DirNow, ...
                'Status', char(string(manifestField(M, 'Status', 'unknown'))), ...
                'Scenario', scenarioText(M), ...
                'Estimators', estimatorText(M), ...
                'Branches', branchSummary(M), ...
                'HasManifest', true);
        else
            E = struct('Index', 0, 'ID', Names{k}, 'Origin', Origin, 'Directory', DirNow, ...
                'Status', '(no manifest)', 'Scenario', '-', 'Estimators', '-', ...
                'Branches', '-', 'HasManifest', false);
        end
        Entries(end+1) = E; %#ok<AGROW>
    end
end

function printExperimentTable(Entries, Offset)
    fprintf('    %3s  %-24s %-18s %-36s %-12s %s\n', ...
        '#', 'Experiment ID', 'Status', 'Scenario', 'Estimators', 'Branches');
    for k = 1:numel(Entries)
        fprintf('    %3d  %-24s %-18s %-36s %-12s %s\n', Offset + k, ...
            Entries(k).ID, Entries(k).Status, Entries(k).Scenario, ...
            Entries(k).Estimators, Entries(k).Branches);
    end
end

function [M, OK] = readExperimentManifest(DirPath)
    M = []; OK = false;
    F = fullfile(DirPath, 'ExperimentManifest.json');
    if ~isfile(F), return; end
    try
        M = jsondecode(fileread(F));
        OK = isstruct(M);
    catch
        M = []; OK = false;
    end
end

function V = manifestField(S, Name, Default)
    if isstruct(S) && isscalar(S) && isfield(S, Name) && ~isempty(S.(Name))
        V = S.(Name);
    else
        V = Default;
    end
end

function T = textListValue(V)
    T = '';
    if isempty(V), return; end
    if ischar(V), T = V; return; end
    if isstring(V), T = strjoin(cellstr(V(:))', '/'); return; end
    if iscell(V)
        Parts = cell(1, numel(V));
        for k = 1:numel(V), Parts{k} = char(string(V{k})); end
        T = strjoin(Parts, '/');
        return;
    end
    T = char(string(V));
end

function T = scenarioText(M)
    CfgSrc = manifestField(manifestField(M, 'Configuration', struct()), 'Source', struct());
    Src = manifestField(M, 'Source', struct());
    Mode = char(string(manifestField(CfgSrc, 'Mode', manifestField(Src, 'Mode', ''))));
    Sel = manifestField(CfgSrc, 'ScenarioSelector', []);
    RunID = char(string(manifestField(Src, 'RunID', '')));
    if strcmpi(Mode, 'Registered')
        if isempty(RunID)
            T = 'registered run (id unknown)';
        else
            T = ['registered ' RunID];
        end
    elseif ~isempty(Sel) && isnumeric(Sel) && isscalar(Sel)
        T = sprintf('scenario %d (%s), run %s', Sel, scenarioName(Sel), RunID);
    elseif ~isempty(RunID)
        T = ['run ' RunID];
    else
        T = '-';
    end
end

function N = scenarioName(Sel)
    Names = {'StraightAndLevelCruise', 'ControlledClimb', 'CoordinatedTurn', ...
        'CombinedManeuver', 'WindDisturbance', 'GPSOutageReference', ...
        'SimulatedControlFailure'};
    if isnumeric(Sel) && isscalar(Sel) && Sel >= 1 && Sel <= numel(Names)
        N = Names{Sel};
    else
        N = 'unknown';
    end
end

function T = estimatorText(M)
    T = textListValue(manifestField(M, 'EstimatorSelection', []));
    if isempty(T)
        T = textListValue(manifestField(manifestField(M, 'Configuration', struct()), ...
            'Estimators', []));
    end
    if isempty(T), T = '-'; end
end

function T = branchSummary(M)
    B = manifestField(M, 'Branches', []);
    if ~isstruct(B) || isempty(B), T = '-'; return; end
    nOK = 0;
    for k = 1:numel(B)
        if strcmpi(char(string(manifestField(B(k), 'Status', ''))), 'SUCCESS')
            nOK = nOK + 1;
        end
    end
    T = sprintf('%d/%d SUCCESS', nOK, numel(B));
end

function printExperimentDetails(E)
    fprintf('\n--- Experiment %s (%s) ---\n', E.ID, E.Origin);
    fprintf('  Directory     : %s\n', E.Directory);
    if ~E.HasManifest
        fprintf('  No ExperimentManifest.json found; nothing further to report.\n');
        return;
    end
    [M, OK] = readExperimentManifest(E.Directory);
    if ~OK
        fprintf('  ExperimentManifest.json could not be read.\n');
        return;
    end
    printExperimentSummary(M, E.Directory);
end

function printExperimentSummary(M, ExpDir)
    fprintf('  Experiment ID : %s\n', char(string(manifestField(M, 'ExperimentID', '-'))));
    fprintf('  Directory     : %s\n', ExpDir);
    fprintf('  Status        : %s\n', char(string(manifestField(M, 'Status', 'unknown'))));
    fprintf('  Created       : %s\n', char(string(manifestField(M, 'CreatedAt', '-'))));
    fprintf('  Updated       : %s\n', char(string(manifestField(M, 'UpdatedAt', '-'))));
    fprintf('  Completed     : %s\n', char(string(manifestField(M, 'CompletedAt', '-'))));
    fprintf('  Source        : %s\n', scenarioText(M));
    fprintf('  Estimators    : %s\n', estimatorText(M));
    Ev = manifestField(M, 'RequestedEvents', []);
    if isstruct(Ev) && ~isempty(Ev)
        fprintf('  Events        :\n');
        for k = 1:numel(Ev)
            fprintf('    %-24s %-20s %g-%g s\n', ...
                char(string(manifestField(Ev(k), 'Label', '-'))), ...
                char(string(manifestField(Ev(k), 'Type', '-'))), ...
                manifestField(Ev(k), 'Start_s', NaN), ...
                manifestField(Ev(k), 'End_s', NaN));
        end
    else
        fprintf('  Events        : (none recorded)\n');
    end
    B = manifestField(M, 'Branches', []);
    fprintf('  Branches      : %s\n', branchSummary(M));
    if isstruct(B) && ~isempty(B)
        for k = 1:numel(B)
            fprintf('    %-6s %-12s %-10s %s\n', ...
                char(string(manifestField(B(k), 'BranchID', '-'))), ...
                char(string(manifestField(B(k), 'Role', '-'))), ...
                char(string(manifestField(B(k), 'Status', '-'))), ...
                char(string(manifestField(B(k), 'EstimationID', '-'))));
        end
    end
    C = manifestField(M, 'Comparisons', []);
    if isstruct(C) && ~isempty(C)
        Names = fieldnames(C);
        for k = 1:numel(Names)
            V = C.(Names{k});
            nFail = 0;
            F = manifestField(V, 'FailedBranches', []);
            if ~isempty(F), nFail = numel(F); end
            fprintf('  Comparison %-4s: %d pair(s), %d failed branch(es)\n', ...
                Names{k}, manifestField(V, 'PairCount', 0), nFail);
        end
    end
end

%% ---- resilience experiment loading helpers ---------------------------
function [ExpDir, ExpID] = resolveExperimentTarget(Options)
    P = projectPaths();
    Cand = '';
    if isfield(Options, 'ExperimentDir') && ~isempty(Options.ExperimentDir)
        Cand = char(Options.ExperimentDir);
    end
    if isempty(Cand) && isfield(Options, 'ExperimentID') && ~isempty(Options.ExperimentID)
        Cand = char(Options.ExperimentID);
    end
    if isempty(Cand)
        error('Pipeline:RunFullPipeline:MissingExperimentID', ...
            ['Operation ''LoadResilienceExperiment'' requires Options.ExperimentID ', ...
             'or Options.ExperimentDir.']);
    end
    if isfolder(Cand)
        ExpDir = Cand;
    else
        ExpDir = fullfile(P.ResilienceRoot, Cand);
        if ~isfolder(ExpDir)
            ExpDir = fullfile(P.ArchiveResilienceRoot, Cand);
        end
        if ~isfolder(ExpDir)
            error('Pipeline:RunFullPipeline:ExperimentNotFound', ...
                'No saved experiment "%s" under %s or %s.', ...
                Cand, P.ResilienceRoot, P.ArchiveResilienceRoot);
        end
    end
    while ~isempty(ExpDir) && (ExpDir(end) == '\' || ExpDir(end) == '/')
        ExpDir = ExpDir(1:end-1);
    end
    [~, ExpID] = fileparts(ExpDir);
    if isempty(ExpID), ExpID = Cand; end
end

function Fig = buildExperimentViews(ExperimentDir, ExpID)
%BUILDEXPERIMENTVIEWS Results + Diagnostics tabs from SAVED artifacts only.
    Fig = uifigure('Name', sprintf('Resilience experiment %s', ExpID));
    Outer = uigridlayout(Fig, [1 1]);
    Tabs = uitabgroup(Outer);
    T1 = uitab(Tabs, 'Title', 'Results');
    G1 = uigridlayout(T1, [1 1]);
    resilience.ExperimentResultsView(G1, ExperimentDir);
    T2 = uitab(Tabs, 'Title', 'Diagnostics');
    G2 = uigridlayout(T2, [1 1]);
    resilience.ExperimentDiagnosticsView(G2, ExperimentDir);
end

function TF = desktopAvailable()
    try
        TF = usejava('desktop');
    catch
        TF = false;
    end
    if TF
        try
            TF = ~batchStartupOptionUsed;
        catch
            % batchStartupOptionUsed unavailable: keep the usejava result.
        end
    end
end

function S = normalizeStatus(S)
    if any(strcmpi(S, {'Completed', 'Complete', 'Success', 'Succeeded', 'OK'}))
        S = 'Completed';
    end
end

%% ---- menu status helpers --------------------------------------------
function printProjectStatus()
%PRINTPROJECTSTATUS Compact project status through Block 12 (menu header).
    P = projectPaths();
    nRuns = countDirs(P.RunRoot, 'Run_*');
    nExp = countDirs(P.ResilienceRoot, 'EXP_*');
    nMC = countDirs(P.ResilienceRoot, 'MC_*');
    fprintf(' PROJECT STATUS (through Block 12)\n');
    fprintf('   Blocks 1-8 simulation + 9 preprocessing + 10 estimation (15-state EKF/UKF): ACTIVE\n');
    fprintf('   Block 11 Navigation Resilience: ACTIVE\n');
    fprintf('   Block 12 Interactive Flight Simulation Laboratory: COMPLETE\n');
    fprintf('   Saved flights: %d completed | %d failed records retained\n', ...
        numel(dir(fullfile(P.SimulationRoot, '*', 'SIM*', 'Manifest.json'))), ...
        numel(dir(fullfile(P.SimulationRoot, '*', 'SIM*', 'Failed.json'))));
    fprintf('   Registered flights: %d | Resilience experiments: %d | Monte Carlo runs: %d\n', ...
        nRuns, nExp, nMC);
end

function N = countDirs(Root, Pattern)
    N = 0;
    D = dir(fullfile(Root, Pattern));
    for k = 1:numel(D)
        if D(k).isdir, N = N + 1; end
    end
end

function T = existsNote(Path)
    if isfile(Path) || isfolder(Path), T = ' [present]'; else, T = ' [not found]'; end
end

%% ---- interactive resilience helpers ---------------------------------
function Result = browseAndSelectExperiment()
    Result = opBrowseResilienceExperiments(struct('Operation', 'BrowseResilienceExperiments'));
    Entries = [];
    if isfield(Result, 'Experiments'), Entries = Result.Experiments; end
    if isempty(Entries), return; end
    idx = askInt(sprintf('Select experiment [1-%d] (0 to cancel): ', numel(Entries)), ...
        0, numel(Entries));
    if idx == 0
        Result = lastStatus('Cancelled');
        return;
    end
    printExperimentDetails(Entries(idx));
    Result.SelectedExperiment = Entries(idx);
end

function O = selectSavedExperiment()
    O = [];
    fprintf('\n--- Saved resilience experiments ---\n');
    R = opBrowseResilienceExperiments(struct('Operation', 'BrowseResilienceExperiments'));
    Entries = [];
    if isfield(R, 'Experiments'), Entries = R.Experiments; end
    if isempty(Entries)
        fprintf(2, '  No saved resilience experiments to load.\n');
        return;
    end
    raw = strtrim(input(sprintf( ...
        'Select experiment by number [1-%d], ID or path (0 to cancel): ', ...
        numel(Entries)), 's'));
    if isempty(raw), return; end
    n = str2double(raw);
    if isfinite(n) && n == floor(n)
        if n == 0, return; end
        if n < 1 || n > numel(Entries)
            fprintf(2, '  Invalid selection.\n');
            return;
        end
        O = struct('Operation', 'LoadResilienceExperiment', ...
            'ExperimentID', Entries(n).ID, 'ExperimentDir', Entries(n).Directory);
    else
        O = struct('Operation', 'LoadResilienceExperiment', ...
            'ExperimentID', raw, 'ExperimentDir', '');
    end
end

function Cfg = askResilienceMCConfig()
%ASKRESILIENCESMCCONFIG Interactive Block 11 Monte Carlo configuration.
    fprintf('\n--- Resilience Monte Carlo configuration (Block 11) ---\n');
    fprintf('  Trial source:\n');
    fprintf('    1 = Generate a fresh flight per trial (default)\n');
    fprintf('    2 = Use a registered run (regenerated per trial with fresh noise)\n');
    src = askInt('  Select source [1-2]: ', 1, 2, 1);
    Cfg = resilience.ResilienceConfig();
    Cfg.MC.Enabled = true;
    if src == 2
        RunID = pickRegisteredRun();
        if isempty(RunID), Cfg = []; return; end
        Cfg.Source.Mode = 'Registered';
        Cfg.Source.RunID = RunID;
    else
        Cfg.Source.Mode = 'Generate';
        fprintf('  Scenarios:\n    1 StraightAndLevelCruise  2 ControlledClimb  3 CoordinatedTurn\n');
        fprintf('    4 CombinedManeuver  5 WindDisturbance  6 GPSOutageReference  7 SimulatedControlFailure\n');
        Cfg.Source.ScenarioSelector = askInt('  Select scenario [1-7]: ', 1, 7, 1);
    end
    fprintf('  Estimators:\n    1 = EKF (default)\n    2 = UKF\n    3 = Both\n');
    e = askInt('  Select estimators [1-3]: ', 1, 3, 1);
    switch e
        case 1
            Cfg.Estimators = {'EKF'};
        case 2
            Cfg.Estimators = {'UKF'};
        otherwise
            Cfg.Estimators = {'EKF', 'UKF'};
    end
    t0 = askInt('  GNSS outage start [60] s: ', 0, 1000000, 60);
    t1 = askInt('  GNSS outage end [180] s: ', t0 + 1, 10000000, 180);
    Cfg.Events = struct('Label', sprintf('GPS_Denial_%ds', round(t1 - t0)), ...
        'Type', 'GNSSCompleteLoss', 'Start_s', t0, 'End_s', t1, ...
        'Preset', '', 'Params', struct());
    Cfg.Source.NoiseSeed = askInt(sprintf('  Source noise seed [%d]: ', Cfg.Source.NoiseSeed), ...
        0, double(intmax('int32')), Cfg.Source.NoiseSeed);
    Cfg.MC.Seeds = askSeedList(Cfg.Source.NoiseSeed:(Cfg.Source.NoiseSeed + 2));
    fprintf('\n--- Monte Carlo summary ---\n');
    fprintf('  Source     : %s (scenario %d)\n', Cfg.Source.Mode, Cfg.Source.ScenarioSelector);
    fprintf('  Estimators : %s\n', strjoin(Cfg.Estimators, ' + '));
    fprintf('  Event      : %s %s %g-%g s\n', Cfg.Events.Label, Cfg.Events.Type, t0, t1);
    fprintf('  Seeds      : %s\n', mat2str(Cfg.MC.Seeds));
    if ~askYesNo('  Proceed? [y/N]: ')
        Cfg = [];
    end
end

function RunID = pickRegisteredRun()
    RunID = '';
    try
        RunList = preprocessing.DiscoverRuns(preprocessing.PreprocessingConfig());
        Registered = RunList.Registered;
    catch ME
        fprintf(2, '  Run discovery failed: %s\n', ME.message);
        return;
    end
    if isempty(Registered)
        fprintf('  No registered runs available.\n');
        return;
    end
    fprintf('\n  #  RunID                            Scenario\n');
    for k = 1:numel(Registered)
        Sc = '';
        if isfield(Registered, 'ScenarioName'), Sc = Registered(k).ScenarioName; end
        fprintf('  %2d  %s  %s\n', k, Registered(k).RunID, Sc);
    end
    idx = askInt(sprintf('  Select run [1-%d] (0 to cancel): ', numel(Registered)), ...
        0, numel(Registered));
    if idx == 0, return; end
    RunID = Registered(idx).RunID;
end

function Seeds = askSeedList(Default)
    DefText = strjoin(arrayfun(@num2str, Default(:)', 'UniformOutput', false), ', ');
    raw = strtrim(input(sprintf('  Trial seeds, comma-separated [%s]: ', DefText), 's'));
    if isempty(raw)
        Seeds = Default;
        return;
    end
    Parts = strsplit(raw, ',');
    Seeds = [];
    for k = 1:numel(Parts)
        v = str2double(strtrim(Parts{k}));
        if isfinite(v) && v >= 0 && v == floor(v)
            Seeds(end+1) = v; %#ok<AGROW>
        end
    end
    if isempty(Seeds)
        Seeds = Default;
    end
end
