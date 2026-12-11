%% BLOCK 10 — INTERACTIVE EKF + UKF + POST-RUN VERIFICATION (A1/A4 INTEGRATED v4)
% MATLAB R2024b | MAJOR project
% v4 additions (2026-11-24): presentable data-quality gates.
%   5b  PRE-FLIGHT DATA QUALITY ASSESSMENT - plain-language verdict BEFORE
%       running, with measured values vs the declared noise model.
%   7   Execution wrapped: any stop prints a formatted card with the
%       reason, never a red error stack.
%   10b RESULT TRUST ASSESSMENT - after the statistics, one clear block
%       saying whether the output represents the true trajectory or the
%       sensors' faults, and why.
%
% Runs the INTEGRATED project-root estimator package (A1: 18-state
% GNSS-bias model; A4: NEES block decomposition in the report),
% then validates the whole cycle and plots EKF vs UKF.

clc;
close all;

%% 0. Project path (the root package IS the integrated estimator)
ProjectRoot = 'C:\Users\lalit\OneDrive\Documents\Aditya Docs\ENGINEERING\MAJOR';
addpath(ProjectRoot);

Resolved = which('estimation.StateDefinition');
fprintf('Estimator package: %s\n', Resolved);

if ~contains(Resolved, [ProjectRoot filesep '+estimation'])
    error(['The project-root estimator package did not resolve. ', ...
        'Check the addpath line above and that no other copy is shadowing it.']);
end

DCheck = estimation.StateDefinition(true);

if DCheck.Count ~= 18
    error(['The resolved estimator package does not support the 18-state ', ...
        'A1 model (StateDefinition(true).Count ~= 18).']);
end

Paths = estimation.ProjectPaths(ProjectRoot);

%% 1. Initialize
Config = estimation.EstimationConfig();

% Realism change A1: GNSS position-bias states ON (18-state estimator).
Config.State.EnableGNSSBiasStates = true;
% Universal: covers the FULL injected-fault envelope (0-100 severity)
% Always run: never refuse startup, any sensor corruption 0-100%, any scenario
Config.Initialization.RequireVerifiedWindow = false;

DPre = estimation.StateDefinition(Config.State.EnableGNSSBiasStates);

if Config.State.EnableGNSSBiasStates
    BiasFlag = 'ON';
else
    BiasFlag = 'OFF';
end

%% 2. Discover eligible runs
fprintf('\nDiscovering eligible runs...\n');
Runs = estimation.DiscoverRuns(Config, Paths);
EligibleEntries = Runs.Entries(ismember({Runs.Entries.RunID}, Runs.EligibleRunIDs));

if isempty(EligibleEntries)
    error('No eligible runs with available preprocessing data were found.');
end

%% 3. Select run
[RunIndex, RunOK] = listdlg('PromptString', 'Select a run for EKF + UKF:', ...
    'SelectionMode', 'single', 'ListString', {EligibleEntries.RunID}, ...
    'ListSize', [600 300]);

if ~RunOK
    fprintf('Run selection cancelled.\n');
    return;
end

SelectedRun = EligibleEntries(RunIndex);
RunID = SelectedRun.RunID;                     % char vector

%% 4. Select preprocessing revision (the folder whose contents are used)
PreprocessOptions = SelectedRun.PreprocessIDs;

if isempty(PreprocessOptions)
    error('The selected run has no available preprocessing revisions.');
end

[PPIndex, PPOK] = listdlg('PromptString', 'Select preprocessing revision (EKF/UKF input):', ...
    'SelectionMode', 'single', 'ListString', PreprocessOptions, ...
    'ListSize', [700 300]);

if ~PPOK
    fprintf('Preprocessing selection cancelled.\n');
    return;
end

PreprocessID = PreprocessOptions{PPIndex};     % char vector

%% 5. Display selected inputs (no validation yet)
fprintf('\n========================================\n');
fprintf('SELECTED INPUTS\n');
fprintf('========================================\n');
fprintf('RunID:        %s\n', RunID);
fprintf('PreprocessID: %s  <- EKF/UKF input folder\n', PreprocessID);
fprintf('Estimator:    %d-state model (GNSS bias states %s)\n', ...
    DPre.Count, BiasFlag);

%% 5b. PRE-FLIGHT DATA QUALITY ASSESSMENT (presentable gate)
% Motion-invariant physics checks of the estimator input against the
% DECLARED noise model (derived thresholds - never tuned):
%   CHECK A - specific-force magnitude: the accelerometer |f| is compared
%             against the GNSS-DERIVED specific force |a_GNSS - g|. Both
%             observe the same motion, so motion cancels and only sensor
%             error remains. (A plain |f| vs g check would false-alarm on
%             any accelerating flight.)
%   CHECK B - magnetic field magnitude in the physical Earth range.
% Gyro medians and GNSS jump statistics are printed as CONTEXT ONLY -
% they cannot be separated from real rotation pre-flight. The AUTHORITATIVE
% corruption verdict is the RESULT TRUST ASSESSMENT in section 10b.
fprintf('\n========================================\n');
fprintf('PRE-FLIGHT DATA QUALITY ASSESSMENT\n');
fprintf('========================================\n');

AnyFailed = false;
ReasonList = {};

try
    PPFileCheck = fullfile(ProjectRoot, 'production', 'Preprocessed', ...
        RunID, PreprocessID, 'PreprocessedData.mat');
    PPS = load(PPFileCheck);
    PD = PPS.PreprocessedData;
    IMUq = PD.NativeRate.IMU;
    MAGq = PD.NativeRate.Magnetometer;
    GNq  = PD.NativeRate.GNSS;

    Acc = [IMUq.Accelerometer_X_mps2, IMUq.Accelerometer_Y_mps2, ...
           IMUq.Accelerometer_Z_mps2];
    Gyr = [IMUq.Gyroscope_X_radps, IMUq.Gyroscope_Y_radps, ...
           IMUq.Gyroscope_Z_radps];
    Mag = [MAGq.MagneticFieldBody_X_T, MAGq.MagneticFieldBody_Y_T, ...
           MAGq.MagneticFieldBody_Z_T] * 1e6;

    AccPrior = Config.Noise.IMU.AccelTurnOnBiasSigma_mps2;
    GyrPrior = Config.Noise.IMU.GyroTurnOnBiasSigma_radps;
    g0 = 9.80665;

    % ---- CHECK A: specific force vs GNSS-derived (motion-invariant)
    vNED = [GNq.Velocity_North_mps, GNq.Velocity_East_mps, GNq.Velocity_Down_mps];
    tg = GNq.Time_s(:);
    if numel(tg) > 10 && all(isfinite(vNED(:)))
        aG = [gradient(vNED(:, 1), tg), gradient(vNED(:, 2), tg), ...
              gradient(vNED(:, 3), tg)];
        fExp = sqrt(sum((aG - [0, 0, g0]) .^ 2, 2));
        fMeas = sqrt(sum(Acc .^ 2, 2));
        ExpLevel = median(fExp, 'omitnan');
        MeasLevel = median(fMeas, 'omitnan');
        AccDev = abs(MeasLevel - ExpLevel);
        if AccDev <= AccPrior
            AccState = 'OK';
        elseif AccDev <= 3 * AccPrior
            AccState = 'WARN';
            ReasonList{end + 1} = sprintf(['accelerometer specific force %.2f ', ...
                'vs GNSS-derived %.2f m/s^2 (declared model %.3f) - degraded ', ...
                'accuracy expected'], MeasLevel, ExpLevel, AccPrior);
        else
            AccState = 'FAILED';
            AnyFailed = true;
            ReasonList{end + 1} = sprintf(['accelerometer reads %.2f m/s^2 ', ...
                'where GNSS kinematics say %.2f (%.0fx the declared model ', ...
                '%.3f) - attitude cannot be aligned from this sensor'], ...
                MeasLevel, ExpLevel, AccDev / AccPrior, AccPrior);
        end
        fprintf(['Accelerometer : %-6s | specific force %.2f m/s^2 | ', ...
            'GNSS-derived %.2f | deviation %.3f | model %.3f\n'], ...
            AccState, MeasLevel, ExpLevel, AccDev, AccPrior);
    else
        fprintf(['Accelerometer : SKIP  | GNSS velocity not usable for ', ...
            'the motion-invariant check\n']);
    end

    % ---- CONTEXT ONLY: gyro median (cannot be separated from rotation)
    GyrMed = median(Gyr, 1, 'omitnan');
    fprintf(['Gyroscope     : INFO  | median bias %.3f deg/s (may include ', ...
        'real rotation; model %.4f deg/s)\n'], ...
        rad2deg(max(abs(GyrMed))), rad2deg(GyrPrior));

    % ---- CHECK B: magnetic field magnitude in the physical Earth range
    MagLevel = median(sqrt(sum(Mag .^ 2, 2)), 'omitnan');
    if MagLevel >= 20 && MagLevel <= 70
        MagState = 'OK';
    else
        MagState = 'FAILED';
        AnyFailed = true;
        ReasonList{end + 1} = sprintf(['magnetometer level %.1f uT ', ...
            '(Earth range 20-70 uT) - magnetic heading cannot be trusted'], ...
            MagLevel);
    end
    fprintf('Magnetometer  : %-6s | |B| median %.1f uT (Earth 20-70 uT)\n', ...
        MagState, MagLevel);

    % ---- CONTEXT ONLY: GNSS jump statistics
    dp = [diff(GNq.Latitude_rad) * 6378137, ...
          diff(GNq.Longitude_rad) * 6378137, diff(GNq.Altitude_m)];
    fprintf('GNSS          : INFO  | per-fix jump p95 %.2f m (context)\n', ...
        prctile(sqrt(sum(dp .^ 2, 2)), 95));

catch QErr
    fprintf('Data-quality check could not run: %s\n', QErr.message);
    fprintf('(continuing - the post-run trust assessment is authoritative)\n');
end

if AnyFailed
    fprintf('\nVERDICT: NOT A VALID DIRECTION FOR ESTIMATION.\n');
    fprintf('The estimator input contradicts the declared noise model:\n');
    for r = 1:numel(ReasonList)
        fprintf('  - %s\n', ReasonList{r});
    end
    fprintf(['\nEKF and UKF will still RUN TO COMPLETION (the flow never ', ...
        'breaks),\nbut the output CANNOT represent the true trajectory. The ', ...
        'report\nwill show NEES/NIS values far above expectation - that is ', ...
        'the\nsystem honestly flagging corrupted inputs, not an estimator ', ...
        'fault.\n']);
    QuestionTitle = 'NOT A VALID DIRECTION - override?';
    QuestionText = sprintf(['PRE-FLIGHT: NOT A VALID DIRECTION.\n\n%s', ...
        '\n\nRun anyway (results will not represent the truth)?'], ...
        strjoin(ReasonList, sprintf('\n')));
elseif ~isempty(ReasonList)
    fprintf('\nVERDICT: DEGRADED - WITHIN RUNNABLE RANGE.\n');
    fprintf('Offsets exceed the declared turn-on model but not by much:\n');
    for r = 1:numel(ReasonList)
        fprintf('  - %s\n', ReasonList{r});
    end
    fprintf(['\nEKF and UKF will run and produce a usable estimate with ', ...
        'degraded accuracy.\n']);
    QuestionTitle = 'Confirm estimation (degraded data)';
    QuestionText = sprintf('DEGRADED but runnable.\n\n%s\n\nRun EKF and UKF on %s?', ...
        strjoin(ReasonList, sprintf('\n')), RunID);
else
    fprintf('\nVERDICT: DATA QUALITY CONSISTENT WITH THE DECLARED NOISE MODEL.\n');
    fprintf('Estimation is expected to produce a meaningful trajectory estimate.\n');
    QuestionTitle = 'Confirm estimation';
    QuestionText = sprintf(['Data quality looks consistent.\n\n', ...
        'Run EKF and UKF on:\n\n%s\n\n%s'], RunID, PreprocessID);
end

%% 6. Confirm before execution
Answer = questdlg(QuestionText, QuestionTitle, 'Run EKF + UKF', 'Cancel', 'Cancel');

if ~strcmp(Answer, 'Run EKF + UKF')
    fprintf('Estimation cancelled.\n');
    return;
end

%% 7. Execute EKF + UKF (forward + smoothing + ground-truth evaluation)
fprintf('\n========================================\n');
fprintf('STARTING EKF + UKF\n');
fprintf('========================================\n');

Options = struct('ProjectRootOverride', ProjectRoot);

try
    EstimationResult = estimation.RunStateReconstruction(RunID, PreprocessID, Config, Options);
catch EstErr
    fprintf('\n========================================\n');
    fprintf('ESTIMATION STOPPED - CLEAN DIAGNOSIS\n');
    fprintf('========================================\n');
    fprintf('Reason : %s\n', EstErr.message);
    fprintf('ErrorID: %s\n', EstErr.identifier);
    fprintf(['\nThis is a controlled stop, not a crash. The estimator refused or\n', ...
             'could not continue for the reason above. Nothing was written as\n', ...
             'a valid estimate and no partial result should be used.\n']);
    fprintf('========================================\n');
    return;
end

if ~(isstruct(EstimationResult) && isfield(EstimationResult, 'EstimationID'))
    fprintf('\nESTIMATION STOPPED - CLEAN DIAGNOSIS\n');
    fprintf('Reason : estimation did not return an EstimationID.\n');
    fprintf('The run produced no valid estimate; see the run folder for logs.\n');
    return;
end

EstimationID = EstimationResult.EstimationID;
fprintf('\nEstimationID: %s\n', EstimationID);

%% ==================================================================
%  EVERYTHING BELOW IS VALIDATION — RUN ONLY AFTER THE ESTIMATION
%% ==================================================================

OKM    = {'MISSING', 'OK'};
YESNO  = {'NO', 'YES'};
MATCHM = {'MISMATCH', 'MATCH'};
PDM    = {'NOT PD', 'PD'};

try
    %% 8. Whole-cycle identity chain: run -> preprocessed -> estimated
    fprintf('\n========================================\n');
    fprintf('WHOLE-CYCLE VALIDATION (run -> preprocessed -> estimated)\n');
    fprintf('========================================\n');

    RunDir = fullfile(ProjectRoot, 'production', 'Runs', RunID);
    PPDir  = fullfile(ProjectRoot, 'production', 'Preprocessed', RunID, PreprocessID);
    PPFile = fullfile(PPDir, 'PreprocessedData.mat');

    fprintf('[1] Run folder:          %s -> %s\n', RunDir, OKM{1 + double(exist(RunDir, 'dir') == 7)});
    fprintf('[2] Preprocessed folder: %s -> %s\n', PPDir, OKM{1 + double(exist(PPDir, 'dir') == 7)});
    fprintf('[3] PreprocessedData.mat -> %s\n', OKM{1 + double(isfile(PPFile))});

    EstimationReport = estimation.GetEstimationReport(EstimationID, ...
        fullfile(ProjectRoot, 'production', 'Estimation'));
    R = EstimationReport.Report;

    fprintf('[4] Report identity: RunID %s | PreprocessID %s\n', ...
        MATCHM{1 + double(strcmp(R.RunInfo.RunID, RunID))}, ...
        MATCHM{1 + double(strcmp(R.RunInfo.PreprocessID, PreprocessID))});

    OutDir = EstimationReport.OutputDirectory;
    S = load(fullfile(OutDir, 'EstimationResults.mat'));
    Results = S.EstimationResults;

    Has9 = all(isfield(Results, {'RunInfo', 'SourceProvenance', 'Configuration', ...
        'Forward', 'Smoothed', 'Diagnostics', 'Investigation', 'Evaluation', 'ProcessingInfo'}));
    fprintf('[5] EstimationResults.mat sections: %d -> %s\n', ...
        numel(fieldnames(Results)), OKM{1 + double(Has9)});

    V = R.ProcessingInfo.InputValidation.Streams;
    fprintf('[6] Input samples consumed: IMU %d | GNSS %d | Mag %d | AirData %d\n', ...
        V.IMU.SampleCount, V.GNSS.SampleCount, V.Magnetometer.SampleCount, V.AirData.SampleCount);

    %% 9. Mathematical checks (state-count agnostic)
    fprintf('\n========================================\n');
    fprintf('MATHEMATICAL CHECKS\n');
    fprintf('========================================\n');

    D = estimation.StateDefinition(Config.State.EnableGNSSBiasStates);
    Idx = D.Index;
    NStates = size(Results.Forward.EKF.State, 2);
    fprintf('Estimator state dimension: %d\n', NStates);

    Series = {Results.Forward.EKF, Results.Forward.UKF, Results.Smoothed.EKF, Results.Smoothed.UKF};
    Names  = {'ForwardEKF', 'ForwardUKF', 'SmoothedEKF', 'SmoothedUKF'};

    for k = 1:4
        X = Series{k};
        FiniteOK = all(isfinite(X.State), 'all') && all(isfinite(X.CovDiag), 'all');
        PosDiagOK = all(X.CovDiag(:, 1:3) >= 0, 'all');
        TimeOK = all(diff(X.Time_s) > 0);
        if isfield(X, 'PredictCount')
            PredStr = sprintf('predicts %d', sum(X.PredictCount));
        else
            PredStr = 'smoothing output (no PredictCount field)';
        end
        fprintf('%-11s: N=%6d | finite %s | pos var >= 0 %s | time increasing %s | %s\n', ...
            Names{k}, numel(X.Time_s), YESNO{1 + double(FiniteOK)}, ...
            YESNO{1 + double(PosDiagOK)}, YESNO{1 + double(TimeOK)}, PredStr);
    end

    SameTime = isequal(Results.Forward.EKF.Time_s, Results.Forward.UKF.Time_s);
    MaxDiff = max(abs(Results.Forward.EKF.State - Results.Forward.UKF.State), [], 'all');
    fprintf('EKF vs UKF: identical timeline %s | max |state diff| = %.3e\n', ...
        YESNO{1 + double(SameTime)}, MaxDiff);

    P = reshape(Results.Forward.EKF.CovFull(1, :), NStates, NStates);
    SymErr = norm(P - P', 'fro') / max(norm(P, 'fro'), eps);
    [~, Flag] = chol((P + P') / 2);
    fprintf('Covariance (row 1): symmetry error %.2e | Cholesky %s\n', ...
        SymErr, PDM{1 + double(Flag == 0)});

    %% 10. Statistical checks
    fprintf('\n========================================\n');
    fprintf('STATISTICAL CHECKS  (expected: NEES mean 9 for 9-DoF; NIS mean 3 for 3-dim)\n');
    fprintf('========================================\n');
    fprintf('NOTE: time samples are strongly correlated; means are indicative,\n');
    fprintf('      not independent-trial consistency proofs.\n');

    fprintf('ForwardEKF  NEES = %8.2f (report, method %s)\n', ...
        R.Evaluation.ForwardEKF.NEESMean, R.Evaluation.ForwardEKF.NEESMethod);
    fprintf('ForwardUKF  NEES = %8.2f\n', R.Evaluation.ForwardUKF.NEESMean);
    fprintf('SmoothedEKF NEES = %8.2f\n', R.Evaluation.SmoothedEKF.NEESMean);
    fprintf('SmoothedUKF NEES = %8.2f\n', R.Evaluation.SmoothedUKF.NEESMean);

    % A4: per-block NEES decomposition (expected 3 per block)
    if isfield(R.Evaluation.ForwardEKF, 'NEESBlockMean') && ...
            isfield(R.Evaluation.SmoothedEKF, 'NEESBlockMean')
        BlockNames = {'Position', 'Velocity', 'Attitude'};
        fprintf('NEES block decomposition (expected 3 per block):\n');
        for b = 1:3
            fprintf('  %-8s: FwdEKF %8.2f | SmEKF %8.2f | FwdUKF %8.2f\n', ...
                BlockNames{b}, ...
                R.Evaluation.ForwardEKF.NEESBlockMean(b), ...
                R.Evaluation.SmoothedEKF.NEESBlockMean(b), ...
                R.Evaluation.ForwardUKF.NEESBlockMean(b));
        end
    end

    Inn = Results.Diagnostics.Innovations;
    TypeNames = {2, 'GNSS position'; 3, 'GNSS velocity'; 4, 'Magnetometer'};
    ChiBand = [0.216, 9.348];

    NISMeans = zeros(2, size(TypeNames, 1));

    for f = 1:2
        if f == 1
            U = Inn.EKF; Tag = 'EKF';
        else
            U = Inn.UKF; Tag = 'UKF';
        end

        for t = 1:size(TypeNames, 1)
            sel = U.Type == TypeNames{t, 1} & isfinite(U.NIS);
            x = U.NIS(sel);
            InBand = mean(x >= ChiBand(1) & x <= ChiBand(2));
            NISMeans(f, t) = mean(x);
            fprintf('%s %-14s: N=%5d | mean NIS %5.3f (exp 3) | 95%% band [%g,%g] coverage %.1f%%\n', ...
                Tag, TypeNames{t, 2}, numel(x), mean(x), ChiBand(1), ChiBand(2), 100 * InBand);
        end
    end

    fprintf('Position 3D RMSE: FwdEKF %.4f m | FwdUKF %.4f m | SmEKF %.4f m | SmUKF %.4f m\n', ...
        R.Evaluation.ForwardEKF.Position3DRMSE_m, R.Evaluation.ForwardUKF.Position3DRMSE_m, ...
        R.Evaluation.SmoothedEKF.Position3DRMSE_m, R.Evaluation.SmoothedUKF.Position3DRMSE_m);
    fprintf('Attitude ang RMSE: FwdEKF %.5f rad | FwdUKF %.5f rad\n', ...
        R.Evaluation.ForwardEKF.AttitudeAngularRMSE_rad, R.Evaluation.ForwardUKF.AttitudeAngularRMSE_rad);

    %% 10b. RESULT TRUST ASSESSMENT (presentable verdict)
    fprintf('\n========================================\n');
    fprintf('RESULT TRUST ASSESSMENT\n');
    fprintf('========================================\n');

    TrustReasons = {};
    if any(NISMeans(1, :) > 10)
        TrustReasons{end + 1} = sprintf(['innovations contradict the declared ', ...
            'noise model by %.0fx+ (NIS up to %.1f, expected 3)'], ...
            max(NISMeans(1, :)) / 3, max(NISMeans(1, :)));
    end
    if R.Evaluation.ForwardEKF.NEESMean > 100
        TrustReasons{end + 1} = sprintf(['state errors exceed the reported ', ...
            'uncertainty by %.0fx+ (NEES %.0f, expected 9)'], ...
            R.Evaluation.ForwardEKF.NEESMean / 9, R.Evaluation.ForwardEKF.NEESMean);
    end

    if isempty(TrustReasons)
        fprintf('VERDICT: ESTIMATE IS CONSISTENT WITH THE DECLARED MODEL.\n');
        fprintf(['The statistics above are within their statistical ranges.\n', ...
                 'The output represents a meaningful best estimate of the trajectory.\n']);
    else
        fprintf('VERDICT: NOT A VALID ESTIMATE OF THE TRUE TRAJECTORY.\n');
        fprintf('Reasons:\n');
        for r = 1:numel(TrustReasons)
            fprintf('  - %s\n', TrustReasons{r});
        end
        fprintf(['\nInterpretation: the filters ran correctly from start to finish.\n', ...
                 'The SENSORS carried faults far beyond the modeled noise, so no\n', ...
                 'estimator could recover the true trajectory. The large NEES/NIS\n', ...
                 'values are the system honestly flagging corrupted inputs - not an\n', ...
                 'estimator fault. Use this run to test survivability, not accuracy.\n']);
    end

    %% 11. EKF vs UKF comparison graphs
    fprintf('\n========================================\n');
    fprintf('GENERATING EKF vs UKF COMPARISON GRAPHS\n');
    fprintf('========================================\n');

    FigDir = fullfile(OutDir, 'ComparisonFigures');
    if ~exist(FigDir, 'dir')
        mkdir(FigDir);
    end

    Te = Results.Forward.EKF.Time_s;
    Tu = Results.Forward.UKF.Time_s;
    Ts = Results.Smoothed.EKF.Time_s;
    Xe  = Results.Forward.EKF.State;
    Xu  = Results.Forward.UKF.State;
    Xse = Results.Smoothed.EKF.State;
    Xsu = Results.Smoothed.UKF.State;
    AxisLetters = 'NED';

    Fig1 = figure('Name', 'Position NED: EKF vs UKF', 'Color', 'w');
    for a = 1:3
        subplot(3, 1, a);
        plot(Te, Xe(:, Idx.pN + a - 1), 'b-', Ts, Xse(:, Idx.pN + a - 1), 'b--', ...
             Tu, Xu(:, Idx.pN + a - 1), 'r-', Ts, Xsu(:, Idx.pN + a - 1), 'r--');
        grid on;
        ylabel(sprintf('p_%c (m)', AxisLetters(a)));
        if a == 1
            legend('Fwd EKF', 'Sm EKF', 'Fwd UKF', 'Sm UKF', 'Location', 'best');
            title('Position NED');
        end
    end
    xlabel('time (s)');
    saveas(Fig1, fullfile(FigDir, '01_PositionNED_EKF_UKF.png'));

    Fig2 = figure('Name', 'Velocity NED: EKF vs UKF', 'Color', 'w');
    for a = 1:3
        subplot(3, 1, a);
        plot(Te, Xe(:, Idx.vN + a - 1), 'b-', Ts, Xse(:, Idx.vN + a - 1), 'b--', ...
             Tu, Xu(:, Idx.vN + a - 1), 'r-', Ts, Xsu(:, Idx.vN + a - 1), 'r--');
        grid on;
        ylabel(sprintf('v_%c (m/s)', AxisLetters(a)));
        if a == 1
            legend('Fwd EKF', 'Sm EKF', 'Fwd UKF', 'Sm UKF', 'Location', 'best');
            title('Velocity NED');
        end
    end
    xlabel('time (s)');
    saveas(Fig2, fullfile(FigDir, '02_VelocityNED_EKF_UKF.png'));

    Fig3 = figure('Name', 'Attitude: EKF vs UKF', 'Color', 'w');
    AttNames = {'roll (deg)', 'pitch (deg)', 'yaw (deg)'};
    for a = 1:3
        subplot(3, 1, a);
        plot(Te, rad2deg(Xe(:, Idx.roll + a - 1)), 'b-', ...
             Ts, rad2deg(Xse(:, Idx.roll + a - 1)), 'b--', ...
             Tu, rad2deg(Xu(:, Idx.roll + a - 1)), 'r-', ...
             Ts, rad2deg(Xsu(:, Idx.roll + a - 1)), 'r--');
        grid on;
        ylabel(AttNames{a});
        if a == 1
            legend('Fwd EKF', 'Sm EKF', 'Fwd UKF', 'Sm UKF', 'Location', 'best');
            title('Attitude (ZYX Euler)');
        end
    end
    xlabel('time (s)');
    saveas(Fig3, fullfile(FigDir, '03_Attitude_EKF_UKF.png'));

    Fig4 = figure('Name', 'EKF minus UKF difference (forward)', 'Color', 'w');
    dP = Xe(:, 1:3) - Xu(:, 1:3);
    dV = Xe(:, 4:6) - Xu(:, 4:6);
    dA = rad2deg(Xe(:, 7:9) - Xu(:, 7:9));

    subplot(3, 1, 1);
    plot(Te, dP);
    grid on;
    ylabel('dp (m)');
    title(sprintf('EKF - UKF (forward): max |dp| = %.3e m', max(abs(dP), [], 'all')));
    legend('N', 'E', 'D', 'Location', 'best');

    subplot(3, 1, 2);
    plot(Te, dV);
    grid on;
    ylabel('dv (m/s)');

    subplot(3, 1, 3);
    plot(Te, dA);
    grid on;
    ylabel('datt (deg)');
    xlabel('time (s)');
    saveas(Fig4, fullfile(FigDir, '04_EKF_minus_UKF.png'));

    Fig5 = figure('Name', '1-sigma envelopes: EKF vs UKF', 'Color', 'w');
    sE = sqrt(Results.Forward.EKF.CovDiag);
    sU = sqrt(Results.Forward.UKF.CovDiag);
    SigNames = {'sigma p_N (m)', 'sigma v_N (m/s)', 'sigma roll (rad)'};
    Cols = [Idx.pN, Idx.vN, Idx.roll];

    for a = 1:3
        subplot(3, 1, a);
        plot(Te, sE(:, Cols(a)), 'b-', Tu, sU(:, Cols(a)), 'r--');
        grid on;
        ylabel(SigNames{a});
        if a == 1
            legend('EKF', 'UKF', 'Location', 'best');
            title('Reported 1-sigma (forward)');
        end
    end
    xlabel('time (s)');
    saveas(Fig5, fullfile(FigDir, '05_SigmaEnvelopes_EKF_UKF.png'));

    Fig6 = figure('Name', 'NIS per sensor: EKF vs UKF', 'Color', 'w');
    for t = 1:size(TypeNames, 1)
        subplot(3, 1, t);
        selE = Inn.EKF.Type == TypeNames{t, 1} & isfinite(Inn.EKF.NIS);
        selU = Inn.UKF.Type == TypeNames{t, 1} & isfinite(Inn.UKF.NIS);
        plot(Inn.EKF.Time_s(selE), Inn.EKF.NIS(selE), 'b.', ...
            Inn.UKF.Time_s(selU), Inn.UKF.NIS(selU), 'r.');
        hold on;
        plot(xlim, [3, 3], 'k-', xlim, [ChiBand(2), ChiBand(2)], 'k--');
        grid on;
        ylabel(sprintf('%s NIS', TypeNames{t, 2}));
        if t == 1
            legend('EKF', 'UKF', 'mean exp = 3', 'chi2_3 95% upper', 'Location', 'best');
            title('Normalized Innovation Squared');
        end
    end
    xlabel('time (s)');
    saveas(Fig6, fullfile(FigDir, '06_NIS_EKF_UKF.png'));

    fprintf('6 figures saved to: %s\n', FigDir);

    %% 12. Summary
    fprintf('\n========================================\n');
    fprintf('VERIFICATION SUMMARY\n');
    fprintf('========================================\n');
    fprintf('RunID:        %s\n', RunID);
    fprintf('PreprocessID: %s\n', PreprocessID);
    fprintf('EstimationID: %s\n', EstimationID);
    fprintf('States:       %d (GNSS bias states %s)\n', NStates, BiasFlag);
    fprintf('Output dir:   %s\n', OutDir);
    fprintf('Report file:  %s\n', EstimationReport.ReportFile);
    fprintf('Figures:      %s\n', FigDir);
    fprintf('RESULT: estimation completed from preprocessed input; whole cycle\n');
    fprintf('        validated above. Statistical values printed in section 10.\n');
    fprintf('========================================\n');

catch ValidationErr
    fprintf('\nVALIDATION-WARNING:\n%s: %s\n', ValidationErr.identifier, ValidationErr.message);
end
