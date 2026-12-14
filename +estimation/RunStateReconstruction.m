function Result = RunStateReconstruction(RunID, PreprocessID, Config, Options)
%RUNSTATERECONSTRUCTION Complete Block 10 state reconstruction workflow.
%
%   Result = RUNSTATERECONSTRUCTION(RunID, PreprocessID, Config) runs the
%   complete estimation workflow for one EXPLICIT preprocessing revision:
%
%       1. configuration validation
%       2. input loading and contract validation (read-only)
%       3. input provenance and native-rate event timeline
%       4. defensible initialization (alignment-search policy)
%       5. EKF and UKF forward estimation (identical assumptions)
%       6. full-flight backward smoothing for both filters
%       7. diagnostics: confidence, sensor contribution, integrity,
%          model mismatch, evidence-linked investigation events
%       8. POST-ESTIMATION ground-truth evaluation and fair comparison
%          (only when enabled; strictly after step 5-6 complete)
%       9. report generation and transactional export
%
%   Result = RUNSTATERECONSTRUCTION(RunID, PreprocessID, Config, Options)
%   accepts options:
%       .ProjectRootOverride - explicit project root (isolated
%                              development tests only)
%       .OutputRoot          - explicit output root (tests use the
%                              external workspace; empty means
%                              Config.Output.EstimationRoot or
%                              production/Estimation)
%       .EnableExport        - default true
%       .EstimatorSelection  - estimator execution selection (F03,
%                              authorized backward-compatible extension):
%                              '' (default) or 'Both' run BOTH chains -
%                              the historical behavior, unchanged;
%                              'EKF' or 'UKF' runs ONLY the selected
%                              chain (actual single-chain execution).
%                              The unselected chain is never computed and
%                              is recorded explicitly as Status
%                              'NotExecuted' in Results.Forward,
%                              Results.Smoothed and its diagnostics,
%                              evaluation and report slots. No estimator
%                              mathematics, state architecture,
%                              initialization, tuning, process or
%                              measurement models, gating, health
%                              monitoring or covariance handling is
%                              changed by this selection.
%
%   Output: Result struct with EstimationID, OutputDirectory, export and
%   validation records, the summary metrics and the diagnostics event
%   count. The full EstimationResults hierarchy is exported to
%   <OutputRoot>/<RunID>/<EstimationID>/ per the documented layout.
%
%   Public Block 10 API entry point.
%
%   See also: EstimationConfig, DiscoverRuns, InspectRun,
%   GetEstimationReport.

    if nargin < 3 || isempty(Config)
        Config = estimation.EstimationConfig();
    end

    Config = estimation.ValidateEstimationConfig(Config);

    if nargin < 4
        Options = struct();
    end

    Options = applyOptionDefaults(Options);

    %% Paths

    if ~isempty(Options.ProjectRootOverride)
        Paths = estimation.ProjectPaths(Options.ProjectRootOverride);
    else
        Paths = estimation.ProjectPaths();
    end

    if ~isempty(Options.OutputRoot)
        OutputRoot = char(Options.OutputRoot);
    elseif ~isempty(Config.Output.EstimationRoot)
        OutputRoot = char(Config.Output.EstimationRoot);
    else
        OutputRoot = Paths.EstimationRoot;
    end

    %% 2-3. Input, provenance, timeline

    [Data, InputInfo] = estimation.LoadPreprocessedRun( ...
        RunID, PreprocessID, Paths);
    Validation = estimation.ValidatePreprocessedRun(Data, Config);

    if ~Validation.Passed

        error( ...
            'Estimation:RunStateReconstruction:InputContractFailed', ...
            'Input contract validation failed: %s', ...
            strjoin(Validation.Issues, ' | '));

    end

    SourceProvenance = estimation.BuildInputProvenance(Data, InputInfo);
    Timeline = estimation.BuildMeasurementTimeline(Data, Config);

    %% 4. Initialization

    [x0, P0, InitInfo] = estimation.InitializeState( ...
        Data, Timeline, Config);

    %% Noise models and smoothing preflight

    NoiseModels = estimation.BuildNoiseModels(Config);

    MaxSmoothingSteps = Timeline.TotalEvents;
    MemoryEstimate_MB = MaxSmoothingSteps * 17e-3;
    EffectiveConfig = Config;
    SmoothingLimitation = '';

    if Config.Smoothing.FullFlight && ...
            MemoryEstimate_MB > Config.Smoothing.MemoryLimit_MB

        EffectiveConfig.Smoothing.FullFlight = false;
        SmoothingLimitation = sprintf( [ ...
            'Resource preflight estimated %.0f MB of smoothing history ', ...
            'for %d steps, exceeding the configured limit of %.0f MB. ', ...
            'Full-flight smoothing was not run and no shorter window ', ...
            'was substituted.'], ...
            MemoryEstimate_MB, MaxSmoothingSteps, ...
            Config.Smoothing.MemoryLimit_MB);

    end

    %% 5-6. Forward estimation + smoothing (EKF and UKF chains)
    %
    %   SPEED (2026-11-25): the EKF and UKF chains (forward + smoothing)
    %   are independent. When the Parallel Computing Toolbox and a pool
    %   are available, the two chains run on two workers. The per-filter
    %   math is untouched - only the scheduling differs - so the outputs
    %   are identical to the sequential path. ANY parallel failure falls
    %   back to the original sequential execution below, so the flow can
    %   never break.

    %   F03 (authorized extension): Options.EstimatorSelection may
    %   restrict actual execution to one chain. Selection never changes
    %   any math - only which chains are computed.

    [RunEKF, RunUKF] = resolveEstimatorSelection( ...
        Options.EstimatorSelection);

    MemBefore_MB = memoryInUseMB();
    tStart = tic;

    FilterEKF = [];
    FilterUKF = [];

    if RunEKF
        FilterEKF = estimation.CreateEKF(x0, P0, EffectiveConfig, ...
            NoiseModels, MaxSmoothingSteps);
    end

    if RunUKF
        FilterUKF = estimation.CreateUKF(x0, P0, EffectiveConfig, ...
            NoiseModels, MaxSmoothingSteps);
    end

    Chains = {};

    if RunEKF && RunUKF
        Chains = runFilterChainsParallel(FilterEKF, FilterUKF, ...
            Timeline, EffectiveConfig, NoiseModels, InitInfo, P0);
    end

    if RunEKF && RunUKF && isempty(Chains)

        % Original sequential path (kept bit-for-bit as the fallback).

        [ForwardEKF, RunLogEKF] = estimation.RunFilter(FilterEKF, 'EKF', ...
            Timeline, EffectiveConfig, NoiseModels, InitInfo);

        [ForwardUKF, RunLogUKF] = estimation.RunFilter(FilterUKF, 'UKF', ...
            Timeline, EffectiveConfig, NoiseModels, InitInfo);

        ForwardTime_s = toc(tStart);

        %% 6. Smoothing

        tStart = tic;
        SmoothingEKF = estimation.RunSmoothing(FilterEKF, 'EKF', ...
            EffectiveConfig, ForwardEKF, P0);
        SmoothingUKF = estimation.RunSmoothing(FilterUKF, 'UKF', ...
            EffectiveConfig, ForwardUKF, P0);
        SmoothingTime_s = toc(tStart);

    elseif RunEKF && RunUKF

        [ForwardEKF, RunLogEKF, SmoothingEKF, Tf1, Ts1, ...
            ForwardUKF, RunLogUKF, SmoothingUKF, Tf2, Ts2] = Chains{:};

        % Phase-equivalent wall times: the chains run concurrently, so
        % each phase costs the slower of the two chains.
        ForwardTime_s = max(Tf1, Tf2);
        SmoothingTime_s = max(Ts1, Ts2);

    else

        % Single-chain execution (F03): only the selected estimator is
        % computed. The unselected chain is not executed and is recorded
        % as an explicit 'NotExecuted' placeholder throughout.
        tStart = tic;

        if RunEKF

            [ForwardEKF, RunLogEKF] = estimation.RunFilter(FilterEKF, ...
                'EKF', Timeline, EffectiveConfig, NoiseModels, InitInfo);
            ForwardTime_s = toc(tStart);

            tStart = tic;
            SmoothingEKF = estimation.RunSmoothing(FilterEKF, 'EKF', ...
                EffectiveConfig, ForwardEKF, P0);
            SmoothingTime_s = toc(tStart);

        else

            [ForwardUKF, RunLogUKF] = estimation.RunFilter(FilterUKF, ...
                'UKF', Timeline, EffectiveConfig, NoiseModels, InitInfo);
            ForwardTime_s = toc(tStart);

            tStart = tic;
            SmoothingUKF = estimation.RunSmoothing(FilterUKF, 'UKF', ...
                EffectiveConfig, ForwardUKF, P0);
            SmoothingTime_s = toc(tStart);

        end

    end

    % Explicit placeholders for a not-executed chain (never fabricated
    % estimates: zero-row series with Status 'NotExecuted', built from
    % the executed chain's exact field schema so every downstream reader
    % and struct-array concatenation sees matching field sets).
    if ~RunEKF
        ForwardEKF = notExecutedSeriesLike(ForwardUKF);
        RunLogEKF = emptyRunLogLike(RunLogUKF);
        SmoothingEKF = notExecutedSmoothingLike(SmoothingUKF);
    end

    if ~RunUKF
        ForwardUKF = notExecutedSeriesLike(ForwardEKF);
        RunLogUKF = emptyRunLogLike(RunLogEKF);
        SmoothingUKF = notExecutedSmoothingLike(SmoothingEKF);
    end

    MemAfter_MB = memoryInUseMB();

    if ~isempty(SmoothingLimitation)
        if RunEKF
            SmoothingEKF.Limitation = SmoothingLimitation;
            SmoothingEKF.Status = 'ResourceLimited';
        end
        if RunUKF
            SmoothingUKF.Limitation = SmoothingLimitation;
            SmoothingUKF.Status = 'ResourceLimited';
        end
    end

    %% 7. Diagnostics

    Diagnostics = estimation.BuildDiagnostics( ...
        ForwardEKF, ForwardUKF, SmoothingEKF, SmoothingUKF, ...
        RunLogEKF, RunLogUKF, Timeline, InitInfo, EffectiveConfig);

    %% 8. Post-estimation ground-truth evaluation

    Evaluation = struct('Status', 'Disabled', ...
        'Note', 'Ground-truth evaluation disabled in configuration.');
    Comparison = struct('Status', 'NotAvailable');

    if Config.Evaluation.EnableGroundTruthEvaluation

        Evaluation = estimation.EvaluateAgainstGroundTruth( ...
            RunID, InputInfo, InitInfo, ForwardEKF, ForwardUKF, ...
            SmoothingEKF, SmoothingUKF, Config, Paths);

        FairnessEvidence = struct( ...
            'RunID', RunID, ...
            'PreprocessID', PreprocessID, ...
            'SharedInitialState', true, ...
            'SharedInitialCovariance', true, ...
            'SharedProcessModel', ...
                'estimation.StateTransitionModel (single implementation)', ...
            'SharedMeasurementModels', ...
                'estimation.MeasurementModel (single implementation)', ...
            'SharedInputs', true, ...
            'SharedTimestamps', true, ...
            'SharedNoiseAssumptions', true, ...
            'SharedPolicies', ...
                'same eligibility, gating and validity code path', ...
            'ConfigVersion', Config.Version);

        Comparison = estimation.CompareEstimators( ...
            Evaluation, FairnessEvidence);

    end

    %% Processing information

    ProcessingInfo = struct();
    ProcessingInfo.Environment = struct( ...
        'MATLABVersion', version, ...
        'MATLABRelease', version('-release'), ...
        'FilterImplementation', ...
            'Sensor Fusion and Tracking Toolbox trackingEKF/trackingUKF', ...
        'ImplementationVersion', Config.ImplementationVersion, ...
        'Timestamp', char(datetime('now', ...
            'Format', 'yyyy-MM-dd''T''HH:mm:ss')));
    ProcessingInfo.Timing = struct( ...
        'ForwardEstimation_s', ForwardTime_s, ...
        'Smoothing_s', SmoothingTime_s);
    ProcessingInfo.Memory = struct( ...
        'Before_MB', MemBefore_MB, ...
        'After_MB', MemAfter_MB, ...
        'SmoothingPreflightEstimate_MB', MemoryEstimate_MB, ...
        'SmoothingStepCap', MaxSmoothingSteps);
    ProcessingInfo.SmoothingLimitation = SmoothingLimitation;
    ProcessingInfo.InputValidation = Validation;

    %% Assemble results

    Results = struct();
    Results.RunInfo = struct( ...
        'RunID', RunID, ...
        'PreprocessID', PreprocessID, ...
        'Status', 'SUCCESS');
    Results.SourceProvenance = SourceProvenance;
    Results.Configuration = struct( ...
        'Config', EffectiveConfig, ...
        'RequestedConfig', Config, ...
        'Anchor', InitInfo.Anchor);
    Results.Forward = struct('EKF', ForwardEKF, 'UKF', ForwardUKF);
    Results.Smoothed = struct('EKF', SmoothingEKF, 'UKF', SmoothingUKF);
    Results.Diagnostics = Diagnostics;
    Results.Investigation = Diagnostics.Investigation;
    Results.Evaluation = Evaluation;
    Results.ProcessingInfo = ProcessingInfo;

    %% 9. Export

    EstimationID = '';
    Export = struct('Status', 'NotRequested');

    if Options.EnableExport

        EstimationID = allocateEstimationID(RunID, OutputRoot);
        Results.RunInfo.EstimationID = EstimationID;

        Report = estimation.BuildEstimationReport( ...
            RunID, PreprocessID, EstimationID, Config, InputInfo, ...
            InitInfo, Timeline, NoiseModels, ForwardEKF, ForwardUKF, ...
            SmoothingEKF, SmoothingUKF, Diagnostics, Evaluation, ...
            Comparison, ProcessingInfo);

        Export = estimation.ExportEstimationResults( ...
            RunID, EstimationID, Results, Report, Config, OutputRoot);

    end

    %% Result summary

    Result = struct();
    Result.RunID = RunID;
    Result.PreprocessID = PreprocessID;
    Result.EstimationID = EstimationID;

    % F03: EnableExport=false has no target directory; guard the access
    % (previously this option crashed on the missing field).
    if isfield(Export, 'TargetDirectory')
        Result.OutputDirectory = Export.TargetDirectory;
    else
        Result.OutputDirectory = '';
    end

    Result.Export = Export;
    Result.InitInfo = InitInfo;

    % F03 (authorized extension): the computed chain series are returned
    % directly so downstream analysis can consume single-chain results
    % without export. Additive fields - existing consumers unchanged.
    Result.EstimatorSelection = Options.EstimatorSelection;
    Result.Forward = Results.Forward;
    Result.Smoothed = Results.Smoothed;
    Result.Evaluation = Evaluation;

    Result.Summary = struct( ...
        'ForwardEKFSteps', numel(ForwardEKF.Time_s), ...
        'ForwardUKFSteps', numel(ForwardUKF.Time_s), ...
        'SmoothingEKFStatus', SmoothingEKF.Status, ...
        'SmoothingUKFStatus', SmoothingUKF.Status, ...
        'InvestigationEventCount', Diagnostics.Investigation.EventCount, ...
        'EvaluationStatus', getStatusOr(Evaluation, 'Completed'), ...
        'ForwardTime_s', ForwardTime_s, ...
        'SmoothingTime_s', SmoothingTime_s);

end

%% Local helpers

function Options = applyOptionDefaults(Options)
    if ~isstruct(Options) || ~isscalar(Options)

        error( ...
            'Estimation:RunStateReconstruction:InvalidOptions', ...
            'Options must be a scalar structure.');

    end

    Defaults = struct( ...
        'ProjectRootOverride', '', ...
        'OutputRoot', '', ...
        'EnableExport', true, ...
        'EstimatorSelection', '');
    Names = fieldnames(Defaults);

    for Index = 1:numel(Names)

        if ~isfield(Options, Names{Index})
            Options.(Names{Index}) = Defaults.(Names{Index});
        end

    end
end

function EstimationID = allocateEstimationID(RunID, OutputRoot)
    % Unique ID: <RunID>__ES_<yyyymmdd_HHMMSS>_<nn>. The sequential
    % suffix handles same-second collisions; the export itself re-verifies
    % that the target directory is empty (never overwriting).
    Stamp = char(datetime('now', 'Format', 'yyyyMMdd_HHmmss'));

    for Suffix = 1:99

        EstimationID = sprintf('%s__ES_%s_%02d', RunID, Stamp, Suffix);
        Candidate = fullfile(OutputRoot, RunID, EstimationID);

        if ~exist(Candidate, 'dir')
            return
        end

    end

    error( ...
        'Estimation:RunStateReconstruction:EstimationIDExhausted', ...
        'Could not allocate a unique EstimationID for this second.');

end

function Status = getStatusOr(S, Default)
    if isstruct(S) && isfield(S, 'Status')
        Status = S.Status;
    else
        Status = Default;
    end
end

function MB = memoryInUseMB()
    try
        Info = memory;
        MB = Info.MemUsedMATLAB / 2^20;
    catch
        MB = NaN;
    end
end

function Chains = runFilterChainsParallel(FilterEKF, FilterUKF, ...
        Timeline, Config, NoiseModels, InitInfo, P0)
%RUNFILTERCHAINSPARALLEL Two independent filter chains on two workers.
%
%   Returns {} whenever parallel execution is unavailable or fails; the
%   caller then runs the original sequential path unchanged. The per-
%   filter math is identical either way - only scheduling differs.
%
%   Authorized fix (2026-12-13): P0 is now passed explicitly. It was
%   previously referenced here but never received, so the parallel path
%   silently fell back to sequential on every call (outputs were
%   identical either way - only the scheduling speedup was lost).

    Chains = {};

    try

        if ~license('test', 'Distrib_Computing_Toolbox')
            return
        end

        Pool = gcp('nocreate');

        if isempty(Pool)
            Pool = parpool('local', 2);
        end

        if Pool.NumWorkers < 2
            return
        end

        ProjectRoot = fileparts(fileparts(mfilename('fullpath')));

        % Prime the workers' path (addpath is a builtin, resolvable even
        % before the project root is on the worker path).
        PathJob = parfeval(Pool, @addpath, 0, ProjectRoot);
        wait(PathJob);

        Jobs(1) = parfeval(Pool, @runOneChain, 5, FilterEKF, 'EKF', ...
            Timeline, Config, NoiseModels, InitInfo, P0);
        Jobs(2) = parfeval(Pool, @runOneChain, 5, FilterUKF, 'UKF', ...
            Timeline, Config, NoiseModels, InitInfo, P0);

        wait(Jobs);

        [FwdE, LogE, SmE, Tf1, Ts1] = fetchOutputs(Jobs(1));
        [FwdU, LogU, SmU, Tf2, Ts2] = fetchOutputs(Jobs(2));

        Chains = {FwdE, LogE, SmE, Tf1, Ts1, FwdU, LogU, SmU, Tf2, Ts2};

    catch
        % Parallel execution failed: fall back to the sequential path.
        Chains = {};
    end

end

function [Forward, RunLog, Smoothing, TForward_s, TSmooth_s] = ...
        runOneChain(Filter, Label, Timeline, Config, NoiseModels, ...
        InitInfo, P0)
%RUNONECHAIN One filter's full chain: forward pass then smoothing.

    t0 = tic;
    [Forward, RunLog] = estimation.RunFilter(Filter, Label, ...
        Timeline, Config, NoiseModels, InitInfo);
    TForward_s = toc(t0);

    t0 = tic;
    Smoothing = estimation.RunSmoothing(Filter, Label, Config, Forward, P0);
    TSmooth_s = toc(t0);

end

function [RunEKF, RunUKF] = resolveEstimatorSelection(Selection)
%RESOLVEESTIMATORSELECTION Map Options.EstimatorSelection to chain flags.
%
%   Authorized F03 extension (2026-12-13). '' or 'Both' selects BOTH
%   chains - the historical behavior. Anything else must name exactly
%   one estimator. Selection never touches estimator mathematics.

    if isempty(Selection)
        RunEKF = true;
        RunUKF = true;
        return
    end

    if ~(ischar(Selection) || (isstring(Selection) && isscalar(Selection)))
        error( ...
            'Estimation:RunStateReconstruction:InvalidEstimatorSelection', ...
            'EstimatorSelection must be a text scalar.');
    end

    switch lower(strtrim(char(Selection)))
        case {'', 'both', 'ekf+ukf', 'all'}
            RunEKF = true;
            RunUKF = true;
        case 'ekf'
            RunEKF = true;
            RunUKF = false;
        case 'ukf'
            RunEKF = false;
            RunUKF = true;
        otherwise
            error( ...
                ['Estimation:RunStateReconstruction:' ...
                 'UnknownEstimatorSelection'], ...
                ['EstimatorSelection "%s" is not supported (use ', ...
                 '''EKF'', ''UKF'' or ''Both'').'], char(Selection));
    end

end

function S = notExecutedSeriesLike(Like)
%NOTEXECUTEDSERIESLIKE Zero-row forward series on the executed schema.

    S = zeroRowStruct(Like);
    S.Status = 'NotExecuted';
    S.Note = 'Estimator chain not executed (estimator selection).';

end

function S = notExecutedSmoothingLike(Like)
%NOTEXECUTEDSMOOTHINGLIKE Zero-row smoothing record on the executed schema.

    S = zeroRowStruct(Like);
    S.Status = 'NotExecuted';
    S.Limitation = '';
    S.Note = 'Estimator chain not executed (estimator selection).';

end

function Log = emptyRunLogLike(Like)
%EMPTYRUNLOGLIKE Zero-row run log on the executed schema.

    Log = zeroRowStruct(Like);

end

function S = zeroRowStruct(Like)
%ZEROROWSTRUCT Recursively zero-row a data struct; keep its field set.
%
%   Used only for NOT-EXECUTED estimator-chain placeholders. Every
%   numeric/logical/cell array becomes zero-row; struct arrays become
%   empty struct arrays with the same fields; scalar structs recurse.
%   Nothing here is a computed estimate.

    S = Like;
    Names = fieldnames(Like);

    for Index = 1:numel(Names)
        V = Like.(Names{Index});

        if isstruct(V)
            if isscalar(V) && ~isempty(fieldnames(V))
                S.(Names{Index}) = zeroRowStruct(V);
            else
                S.(Names{Index}) = V([]);
            end
        elseif isnumeric(V) || islogical(V)
            S.(Names{Index}) = zeros(0, size(V, 2), 'like', V);
        elseif ischar(V)
            S.(Names{Index}) = '';
        elseif iscell(V)
            S.(Names{Index}) = cell(0, size(V, 2));
        else
            S.(Names{Index}) = V([]);
        end
    end

end
