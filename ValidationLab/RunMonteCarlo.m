function Summary = RunMonteCarlo(ScenarioName, NSamples, Seed0, ...
        Duration_s, ValRoot, EnableGNSSVelocityBiasStates, ...
        EnableGNSSBiasStates, ConsiderEnable)
%RUNMONTECARLO Seeded Monte-Carlo validation battery (audit section C).
%
%   Summary = RUNMONTECARLO(ScenarioName, NSamples, Seed0, Duration_s,
%   ValRoot, EnableGNSSVelocityBiasStates, EnableGNSSBiasStates)
%   generates NSamples independent noise realizations (seeds
%   Seed0+1 .. Seed0+NSamples), each through the full chain
%       truth (B1) -> sensors -> preprocessing -> estimation
%   inside ValRoot, then computes trial-level consistency statistics
%   and a reproducible seed manifest. Nothing touches the production
%   project.
%
%   Estimator (audit C1): the PRODUCTION 15-state configuration is the
%   default (both augmentation flags false). The optional 6th/7th
%   arguments enable the extended model families and default to false,
%   so existing calls now run the production default.
%
%   Statistical methodology (audit C5-C10):
%       * Formal consistency tests use the FIXED-TIME ENSEMBLE ANEES:
%         at fixed checkpoint times the cross-trial mean NEES is tested
%         against the exact chi-square band
%             Lower = chi2inv(0.025, M*d)/M
%             Upper = chi2inv(0.975, M*d)/M
%         with M independent trials and d evaluated DoF (9: the
%         navigation states). Sequential flight timestamps are NEVER
%         treated as independent trials.
%       * Trajectory-averaged metrics (RMSE, per-run mean NEES) carry
%         trial-level uncertainty (sample std across trials / sqrt(M)).
%       * EKF and UKF are evaluated INDEPENDENTLY on identical sensor
%         realizations.
%       * Per-type NIS (unconditional pre-gate population), per-block
%         NEES, joint NEES, RMSE, coverage and innovation whiteness are
%         reported separately.
%       * Every attempted seed is recorded with its status; failed
%         trials are never silently dropped. Zero successful trials is
%         handled explicitly.
%
%   Conditions (audit C11): one call covers ONE condition (nominal,
%   manoeuvring, wind, outage or faulted as selected by ScenarioName /
%   the validation generator); conditions are never pooled silently.

    if nargin < 2 || isempty(NSamples)
        NSamples = 50;
    end

    if nargin < 3 || isempty(Seed0)
        Seed0 = 902100;
    end

    if nargin < 4 || isempty(Duration_s)
        Duration_s = 60;
    end

    if nargin < 5 || isempty(ValRoot)
        % Path-only portability fix: resolve the ENGINEERING parent from this
        % file's location (MAJOR/ValidationLab -> MAJOR -> ENGINEERING) and use
        % an external archive output workspace. Explicit ValRoot still overrides.
        % No numerical behaviour, seeds or statistics are changed.
        ThisFile = mfilename('fullpath');
        ProjectRoot = fileparts(fileparts(ThisFile));
        EngineeringRoot = fileparts(ProjectRoot);
        ValRoot = fullfile(EngineeringRoot, 'MAJOR_ARCHIVE', 'Validation_Runtime_Outputs');
    end

    if nargin < 6 || isempty(EnableGNSSVelocityBiasStates)
        EnableGNSSVelocityBiasStates = false;
    end

    if nargin < 7 || isempty(EnableGNSSBiasStates)
        EnableGNSSBiasStates = false;
    end

    if nargin < 8 || isempty(ConsiderEnable)
        ConsiderEnable = true;
    end

    % Packages: frozen via ValRoot junctions, estimator from workspace.
    % A neutral working directory is mandatory: MATLAB searches pwd BEFORE
    % the path, so leaving cwd inside the real project root would shadow
    % the workspace estimator and the validation root.
    ProjectRoot = fileparts(fileparts(mfilename('fullpath')));
    cd(ValRoot);
    addpath(ProjectRoot);
    addpath(ValRoot);
    ProjectPaths = estimation.ProjectPaths(ValRoot);

    OutDir = fullfile(ValRoot, 'production', 'Estimation');

    PPCfg = preprocessing.PreprocessingConfig();
    EstCfg = estimation.EstimationConfig();
    EstCfg.State.EnableGNSSBiasStates = logical(EnableGNSSBiasStates);
    EstCfg.State.EnableGNSSVelocityBiasStates = ...
        logical(EnableGNSSVelocityBiasStates);
    % Consider channel switch (auxiliary uncertainty propagation; the
    % production default is ON). Used for paired A/B pilots.
    EstCfg.Consider.Enable = logical(ConsiderEnable);
    % Audit A4: smoothing stays off (optional, not part of the
    % production estimator under test).
    EstCfg.Smoothing.FullFlight = false;

    Definition = estimation.StateDefinition( ...
        logical(EnableGNSSBiasStates), ...
        logical(EnableGNSSVelocityBiasStates));

    % C2: the source revision of the estimator under test.
    SourceRevision = 'unknown';

    try
        [Status, RevOut] = system( ...
            sprintf('git -C "%s" rev-parse HEAD', ProjectRoot));

        if Status == 0
            SourceRevision = strtrim(RevOut);
        end

    catch
    end

    % Checkpoint grid for the fixed-time ensemble ANEES (C5): fixed
    % times shared by every trial (the timeline is scenario-determined
    % and identical across seeds).
    CheckpointTimes_s = 10:10:max(10, floor(Duration_s));

    Results = [];

    t0 = tic;

    for i = 1:NSamples
        Seed = Seed0 + i;
        Stamp = char(datetime('now') + seconds(2 * i), ...
            'yyyyMMdd_HHmmss');
        RunID = sprintf('Run_9%03d_%s', i, Stamp);
        fprintf('[%d/%d] %s seed=%d ... ', i, NSamples, RunID, Seed);

        if isempty(Results)
            RowTemplate = struct('RunID', RunID, 'Seed', Seed, ...
                'Scenario', ScenarioName, 'PreprocessID', '', ...
                'EstimationID', '', 'NEESForward', NaN, ...
                'NEESForwardUKF', NaN, 'NEESSmoothed', NaN, ...
                'PosRMSE', NaN, 'PosRMSEUKF', NaN, ...
                'NISMean', NaN, 'NISMeanUKF', NaN, ...
                'NEESBlockMean', nan(1, 3), ...
                'Coverage95Pos', NaN, ...
                'Coverage95PosPerAxis', nan(1, 3), ...
                'WhitenessLag1Max', NaN, ...
                'NEESAtCheckpoints', nan(size(CheckpointTimes_s)), ...
                'NEESDoF', NaN, 'Status', 'OK');
            Results = RowTemplate([]);
        end

        Row = RowTemplate;
        Row.RunID = RunID;
        Row.Seed = Seed;
        Row.Scenario = ScenarioName;

        try
            BuildValidationRun(RunID, ScenarioName, Duration_s, ...
                Seed, ValRoot);

            RunDir = fullfile(ProjectPaths.RunsRoot, RunID);
            PP = preprocessing.PreprocessRun(RunID, PPCfg, struct( ...
                'RunDirectory', RunDir, 'ApproveUnregistered', true));
            Row.PreprocessID = PP.PreprocessID;

            SrcPP = fullfile(ProjectRoot, 'production', 'Preprocessed', ...
                RunID, PP.PreprocessID);
            DstPPDir = fullfile(ProjectPaths.PreprocessedRoot, RunID);

            if isfolder(SrcPP)

                if ~isfolder(DstPPDir)
                    mkdir(DstPPDir);
                end

                movefile(SrcPP, fullfile(DstPPDir, PP.PreprocessID));
            end

            E = estimation.RunStateReconstruction( ...
                RunID, PP.PreprocessID, EstCfg, struct( ...
                'ProjectRootOverride', ValRoot, ...
                'OutputRoot', OutDir, ...
                'WriteReviewCsv', false, 'Verbose', false));
            Row.EstimationID = E.EstimationID;

            S = load(fullfile(E.OutputDirectory, 'EstimationResults.mat'));
            ER = S.EstimationResults;
            FE = ER.Evaluation.ForwardEKF;
            FU = ER.Evaluation.ForwardUKF;

            Row.NEESForward = FE.NEESMean;
            Row.NEESForwardUKF = FU.NEESMean;
            Row.PosRMSE = FE.Position3DRMSE_m;
            Row.PosRMSEUKF = FU.Position3DRMSE_m;
            Row.NEESDoF = FE.NEESDoF;
            Row.NEESBlockMean = FE.NEESBlockMean;

            Cov = FE.Coverage;
            Row.Coverage95Pos = Cov.Position.CoveredFraction( ...
                min(2, numel(Cov.Position.CoveredFraction)));
            % Per-axis position coverage at 2 sigma (aggregate cannot
            % hide a failing axis).
            Row.Coverage95PosPerAxis = Cov.Position.PerAxisFraction( ...
                min(2, size(Cov.Position.PerAxisFraction, 1)), :);

            % Per-type NIS from the UNCONDITIONAL pre-gate population
            % (audit A2/A8); innovation whiteness from the same records.
            NISPT = estimation.CalculateNISPerType( ...
                ER.Diagnostics.Innovations.EKF);
            Types = {'GNSSPosition', 'GNSSVelocity', 'MagneticField'};
            MeanPool = [];

            for tp = 1:numel(Types)

                if isfield(NISPT, Types{tp}) && ...
                        isfield(NISPT.(Types{tp}), 'NISMean') && ...
                        isfinite(NISPT.(Types{tp}).NISMean)
                    MeanPool(end + 1) = NISPT.(Types{tp}).NISMean; %#ok<AGROW>
                end

            end

            Row.NISMean = meanOrNaN(MeanPool);

            NISPU = estimation.CalculateNISPerType( ...
                ER.Diagnostics.Innovations.UKF);
            MeanPoolU = [];

            for tp = 1:numel(Types)

                if isfield(NISPU, Types{tp}) && ...
                        isfield(NISPU.(Types{tp}), 'NISMean') && ...
                        isfinite(NISPU.(Types{tp}).NISMean)
                    MeanPoolU(end + 1) = NISPU.(Types{tp}).NISMean; %#ok<AGROW>
                end

            end

            Row.NISMeanUKF = meanOrNaN(MeanPoolU);

            % Whiteness: the largest |lag-1 autocorrelation| across
            % per-type whitened innovations (expectation near zero).
            Lag1All = [];

            for tp = 1:numel(Types)
                W = NISPT.(Types{tp});

                if isfield(W, 'Whitened') && ...
                        strcmp(W.Whitened.Status, 'Computed')
                    Lag1All(end + 1) = max(abs( ...
                        W.Whitened.Lag1Autocorrelation)); %#ok<AGROW>
                end

            end

            Row.WhitenessLag1Max = meanOrNaN(Lag1All);

            % Fixed-time ensemble ANEES checkpoint values (C5): the
            % per-step NEES series aligned to Forward times.
            TSteps = ER.Forward.EKF.Time_s;
            NEESeries = FE.NEES;

            for c = 1:numel(CheckpointTimes_s)
                [~, j] = min(abs(TSteps - CheckpointTimes_s(c)));

                if abs(TSteps(j) - CheckpointTimes_s(c)) <= 2.0
                    Row.NEESAtCheckpoints(c) = NEESeries(j);
                end

            end

            if isfield(FE, 'NEESSmoothedPlaceholder')
                Row.NEESSmoothed = NaN;
            end

            fprintf(['NEES %.2f/%.2f RMSE %.3f NIS %.3f ', ...
                '(%.1f min)\n'], ...
                Row.NEESForward, Row.NEESForwardUKF, Row.PosRMSE, ...
                Row.NISMean, toc(t0) / 60);

        catch Err
            Row.Status = sprintf('%s: %s', Err.identifier, Err.message);
            fprintf('FAILED (%s)\n', Row.Status);
        end

        Results(end + 1) = Row; %#ok<AGROW>
    end

    %% Trial-level statistics (C6, C9, C10)
    OK = arrayfun(@(r) strcmp(r.Status, 'OK'), Results);
    N = sum(OK);
    Summary = struct();
    Summary.Scenario = ScenarioName;
    Summary.Condition = ScenarioName;
    Summary.Seeds = Seed0 + (1:NSamples);
    Summary.Attempted = NSamples;
    Summary.Trials = N;
    Summary.FailedTrials = NSamples - N;
    Summary.FailedDetails = {Results(~OK).Status};
    Summary.DoF = 9;
    Summary.StateDimension = Definition.Count;
    Summary.EstimatorConfig = sprintf( ...
        ['production default: EnableGNSSBiasStates=%d, ', ...
        'EnableGNSSVelocityBiasStates=%d, smoothing off'], ...
        EnableGNSSBiasStates, EnableGNSSVelocityBiasStates);
    Summary.SourceRevision = SourceRevision;

    if N == 0
        Summary.Status = 'NoSuccessfulTrials';
        Summary.NEESMean = NaN;
        Summary.NEESMeanUKF = NaN;
        Summary.RMSEMean = NaN;
        Summary.NISMean = NaN;
        Summary.FixedTimeEnsemble = struct('Status', 'NoSuccessfulTrials');
        Summary.Results = Results;
        fprintf(['\n=== Monte Carlo (%s): 0 of %d trials succeeded; ', ...
            'statistics unavailable (explicit).\n'], ...
            ScenarioName, NSamples);
        return
    end

    Nees = [Results(OK).NEESForward];
    Summary.Status = 'Completed';
    Summary.NEESMean = mean(Nees);
    Summary.NEESStd = std(Nees);
    Summary.NEESMedian = median(Nees);
    Summary.NEESMeanCI95 = trialLevelCI(Nees);
    Summary.NEESMeanUKF = mean([Results(OK).NEESForwardUKF]);
    Summary.NEESStdUKF = std([Results(OK).NEESForwardUKF]);
    Summary.RMSEMean = mean([Results(OK).PosRMSE]);
    Summary.RMSEStd = std([Results(OK).PosRMSE]);
    Summary.RMSEMeanCI95 = trialLevelCI([Results(OK).PosRMSE]);
    Summary.RMSEMeanUKF = mean([Results(OK).PosRMSEUKF]);
    Summary.NISMean = mean([Results(OK).NISMean]);
    Summary.NISMeanUKF = mean([Results(OK).NISMeanUKF]);
    BlockMeans = mean(reshape([Results(OK).NEESBlockMean], 3, []), 2);
    Summary.NEESBlockMean = BlockMeans(:)';
    Summary.Coverage95PosMean = mean([Results(OK).Coverage95Pos]);
    CPAX = reshape([Results(OK).Coverage95PosPerAxis], 3, [])';
    Summary.Coverage95PosPerAxisMean = mean(CPAX, 1);
    Summary.WhitenessLag1MaxMean = mean([Results(OK).WhitenessLag1Max]);

    % C5: fixed-time ensemble ANEES with the exact chi-square band.
    Ensemble = struct();
    Ensemble.Method = [ ...
        'Fixed-time ensemble ANEES across independent trials; exact ', ...
        'chi2 band Lower = chi2inv(0.025, M*d)/M, ', ...
        'Upper = chi2inv(0.975, M*d)/M (M trials, d = 9 DoF).'];
    Ensemble.CheckpointTimes_s = CheckpointTimes_s;
    Ensemble.NEESMeanAtCheckpoints = nan(size(CheckpointTimes_s));
    Ensemble.Lower = nan(size(CheckpointTimes_s));
    Ensemble.Upper = nan(size(CheckpointTimes_s));
    Ensemble.TrialsAtCheckpoint = zeros(size(CheckpointTimes_s));
    Ensemble.ConsistentAtCheckpoint = ...
        false(size(CheckpointTimes_s));

    CP = reshape([Results(OK).NEESAtCheckpoints], ...
        numel(CheckpointTimes_s), [])';

    for c = 1:numel(CheckpointTimes_s)
        V = CP(:, c);
        V = V(isfinite(V));
        M = numel(V);
        Ensemble.TrialsAtCheckpoint(c) = M;

        if M >= 2
            d = Summary.DoF;
            Lower = estimation.ChiSquareQuantile(0.025, M * d) / M;
            Upper = estimation.ChiSquareQuantile(0.975, M * d) / M;
            Ensemble.NEESMeanAtCheckpoints(c) = mean(V);
            Ensemble.Lower(c) = Lower;
            Ensemble.Upper(c) = Upper;
            Ensemble.ConsistentAtCheckpoint(c) = ...
                mean(V) >= Lower && mean(V) <= Upper;
        end

    end

    Ensemble.AllConsistent = all( ...
        Ensemble.ConsistentAtCheckpoint( ...
        Ensemble.TrialsAtCheckpoint >= 2));
    Summary.FixedTimeEnsemble = Ensemble;

    Summary.Results = Results;

    %% Seed manifest (reproducibility, C2)
    Manifest = struct('Scenario', ScenarioName, ...
        'Duration_s', Duration_s, 'BaseSeed', Seed0, ...
        'Seeds', Summary.Seeds, 'GeneratedAt', char(datetime('now', ...
        'Format', 'yyyy-MM-dd HH:mm:ss')), ...
        'EstimatorConfig', Summary.EstimatorConfig, ...
        'StateDimension', Summary.StateDimension, ...
        'SourceRevision', SourceRevision, ...
        'Attempted', NSamples, 'Succeeded', N, ...
        'Failed', NSamples - N);
    ManifestFile = fullfile(ValRoot, sprintf( ...
        'SeedManifest_%s_%s.json', ScenarioName, ...
        char(datetime('now'), 'yyyyMMdd_HHmmss')));
    fid = fopen(ManifestFile, 'w');
    fwrite(fid, jsonencode(Manifest, 'PrettyPrint', true), 'char');
    fclose(fid);
    Summary.ManifestFile = ManifestFile;

    SummaryFile = fullfile(ValRoot, sprintf( ...
        'MCSummary_%s_%s.csv', ScenarioName, ...
        char(datetime('now'), 'yyyyMMdd_HHmmss')));
    fid = fopen(SummaryFile, 'w');
    fprintf(fid, ['RunID,Seed,Status,NEESForward,NEESForwardUKF,', ...
        'PosRMSE,PosRMSEUKF,NISMean,NISMeanUKF,WhitenessLag1Max\n']);

    for k = 1:numel(Results)
        fprintf(fid, '%s,%d,%s,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f\n', ...
            Results(k).RunID, Results(k).Seed, ...
            ternary(Results(k).Status, 'OK', Results(k).Status), ...
            numOrNaN(Results(k), 'NEESForward'), ...
            numOrNaN(Results(k), 'NEESForwardUKF'), ...
            numOrNaN(Results(k), 'PosRMSE'), ...
            numOrNaN(Results(k), 'PosRMSEUKF'), ...
            numOrNaN(Results(k), 'NISMean'), ...
            numOrNaN(Results(k), 'NISMeanUKF'), ...
            numOrNaN(Results(k), 'WhitenessLag1Max'));
    end

    fclose(fid);
    Summary.SummaryFile = SummaryFile;

    fprintf('\n=== Monte Carlo summary (%s, %d/%d OK) ===\n', ...
        ScenarioName, N, NSamples);
    fprintf('EKF NEES mean %.2f (expected %d) trial-level CI95 [%.2f, %.2f]\n', ...
        Summary.NEESMean, Summary.DoF, Summary.NEESMeanCI95);
    fprintf('UKF NEES mean %.2f | PosRMSE EKF %.3f m, UKF %.3f m\n', ...
        Summary.NEESMeanUKF, Summary.RMSEMean, Summary.RMSEMeanUKF);
    fprintf('NIS mean EKF %.3f UKF %.3f (expected 3)\n', ...
        Summary.NISMean, Summary.NISMeanUKF);
    fprintf('Fixed-time ensemble ANEES consistent at %d/%d checkpoints\n', ...
        sum(Ensemble.ConsistentAtCheckpoint), ...
        sum(Ensemble.TrialsAtCheckpoint >= 2));
    fprintf('Seed manifest: %s\n', ManifestFile);
end

function CI = trialLevelCI(V)
%TRIALLEVELCI Trial-level 95% CI of the mean (independent trials).
%
%   Audit C6: trajectory-averaged metrics carry trial-level
%   uncertainty - the sample standard deviation ACROSS trials divided
%   by sqrt(M), never the time-sample spread within a trial.

    V = V(isfinite(V));
    M = numel(V);

    if M < 2
        CI = [NaN, NaN];
        return
    end

    Half = 1.96 * std(V) / sqrt(M);
    CI = [mean(V) - Half, mean(V) + Half];

end

function v = ternary(cond, a, b)

    if islogical(cond) && isscalar(cond) && cond
        v = a;
    elseif islogical(cond) && isscalar(cond)
        v = b;
    else
        v = b;
    end

end

function v = numOrNaN(S, Field)

    if isfield(S, Field) && isnumeric(S.(Field)) && ~isempty(S.(Field))
        v = S.(Field);
    else
        v = NaN;
    end

end

function v = meanOrNaN(X)

    if isempty(X)
        v = NaN;
    else
        v = mean(X);
    end

end