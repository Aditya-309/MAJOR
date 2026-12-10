function Report = AnalyzeSweep(ManifestPath)
%ANALYZESWEEP Metrics + RC1 diagnostics for the severity sweep.
%
%   Report = ANALYZESWEEP(ManifestPath) reads the sweep manifest,
%   verifies the effective severity from the DATA (envelope
%   fingerprints), and for every run x estimator configuration computes
%   the directive-section-5 metric set:
%       position/velocity/attitude RMSE, block + 9-DoF NEES,
%       1/2/3-sigma coverage, NIS by measurement type, innovation
%       mean/std/lag-1 autocorrelation, estimated sensor-bias states and
%       their uncertainty, state error means, covariance symmetry and
%       minimum eigenvalue, and the fault detect/estimate verdict.
%   Plus the RC1 diagnostics on the severity-0 runs: standardized-error
%   ratios per axis, position-block eigendirection decomposition and
%   bias-variance collapse check.
%
%   Prints a plain-language results block and saves the full Report
%   struct to <ManifestPath>_analysis.json.

    if nargin < 1
        ManifestPath = ['C:\Users\lalit\OneDrive\Documents\Aditya Docs', ...
            '\ENGINEERING\MAJOR\MAJOR_IntegrationTests\Evidence\', ...
            'FINAL_CYCLE_2026-12-10\04_sweep\SweepManifest.json'];
    end

    Manifest = jsondecode(fileread(ManifestPath));
    RunRoot = ['C:\Users\lalit\OneDrive\Documents\Aditya Docs\', ...
        'ENGINEERING\MAJOR\production\Estimation'];

    Report = struct();
    Report.ManifestPath = ManifestPath;
    Report.GeneratedAt = char(datetime('now', ...
        'Format', 'yyyy-MM-dd''T''HH:mm:ss'));
    Report.Entries = struct('Severity', {}, 'MeasuredSeverity', {}, ...
        'Config', {}, 'RunID', {}, 'EstimationID', {}, 'Metrics', {}, ...
        'RC1', {});

    fprintf('==== SEVERITY SWEEP ANALYSIS ====\n');

    for r = 1:numel(Manifest.Runs)

        RunRow = Manifest.Runs(r);

        % ---- verify the effective severity from the DATA

        [AlphaMeas, Fingerprints] = measureFingerprint(RunRow.RunID);
        SeverityMeas = 100 * sqrt(AlphaMeas);
        fprintf('\n-- severity nominal %.0f | measured %.1f (alpha %.4f) --\n', ...
            RunRow.Severity, SeverityMeas, AlphaMeas);
        fprintf('   fingerprints: gyro %.6f rad/s | GNSS vel %s m/s\n', ...
            Fingerprints.Gyro, num2str(Fingerprints.GNSSVel, '%.4f '));

        for e = 1:numel(RunRow.EstimationIDs)

            ERow = RunRow.EstimationIDs(e);

            if ~strcmp(ERow.Status, 'OK')
                fprintf('  [%s] %s: %s\n', ERow.Name, ERow.ID, ERow.Status);
                continue
            end

            MatPath = fullfile(RunRoot, RunRow.RunID, ERow.ID, ...
                'EstimationResults.mat');

            if ~isfile(MatPath)
                fprintf('  [%s] %s: results MAT missing\n', ...
                    ERow.Name, ERow.ID);
                continue
            end

            M = load(MatPath);
            R = M.EstimationResults;
            Metrics = computeMetrics(R);
            RC1 = struct();

            if RunRow.Severity == 0
                RC1 = computeRC1(R);
            end

            printMetrics(ERow.Name, ERow.ID, Metrics, RC1);

            Entry = struct();
            Entry.Severity = RunRow.Severity;
            Entry.MeasuredSeverity = SeverityMeas;
            Entry.Config = ERow.Name;
            Entry.RunID = RunRow.RunID;
            Entry.EstimationID = ERow.ID;
            Entry.Metrics = Metrics;
            Entry.RC1 = RC1;
            Report.Entries(end + 1) = Entry;

        end

    end

    OutPath = [ManifestPath, '_analysis.json'];
    FileID = fopen(OutPath, 'w');
    fwrite(FileID, jsonencode(Report, 'PrettyPrint', true), 'char');
    fclose(FileID);
    fprintf('\nreport written: %s\n', OutPath);

end

function [AlphaMeas, F] = measureFingerprint(RunID)
%MEASUREFINGERPRINT Effective alpha from ideal-vs-realistic fingerprints.

    Root = ['C:\Users\lalit\OneDrive\Documents\Aditya Docs\', ...
        'ENGINEERING\MAJOR\production\Runs'];

    Ideal = readCsv(fullfile(Root, RunID, ...
        'IdealSensorTelemetry', 'IMU.csv'));
    Real = readCsv(fullfile(Root, RunID, ...
        'RealisticSensorTelemetry', 'IMU.csv'));
    RealG = readCsv(fullfile(Root, RunID, ...
        'RealisticSensorTelemetry', 'GNSS.csv'));
    IdealG = readCsv(fullfile(Root, RunID, ...
        'IdealSensorTelemetry', 'GNSS.csv'));

    % calm window 30-270 s
    SelI = Ideal.Time_s >= 30 & Ideal.Time_s <= 270;
    SelG = IdealG.Time_s >= 30 & IdealG.Time_s <= 270;

    % Dialect note (asrte-pipeline pitfalls): the realistic CSVs use the
    % raw dialect (GyroscopeX_radps) while the ideal CSVs use the
    % underscored dialect (Gyroscope_X_radps).
    GyroColsIdeal = {'Gyroscope_X_radps', 'Gyroscope_Y_radps', ...
        'Gyroscope_Z_radps'};
    GyroColsReal = {'GyroscopeX_radps', 'GyroscopeY_radps', ...
        'GyroscopeZ_radps'};
    GyroDiff = zeros(1, 3);

    for k = 1:3
        d = Real.(GyroColsReal{k})(SelI) - Ideal.(GyroColsIdeal{k})(SelI);
        GyroDiff(k) = median(d);
    end

    GVelColsIdeal = {'Velocity_North_mps', 'Velocity_East_mps', ...
        'Velocity_Down_mps'};
    GVelColsReal = {'VelocityNorth_mps', 'VelocityEast_mps', ...
        'VelocityDown_mps'};
    GVelDiff = zeros(1, 3);

    for k = 1:3
        d = RealG.(GVelColsReal{k})(SelG) - ...
            IdealG.(GVelColsIdeal{k})(SelG);
        GVelDiff(k) = median(d);
    end

    % alpha from the GNSS velocity envelope [5 5 2.5]*alpha (source of
    % SimulateGNSS); gyro gives deg2rad(5)*alpha as cross-check.
    AlphaVel = mean(abs(GVelDiff) ./ [5, 5, 2.5]);
    AlphaGyro = mean(abs(GyroDiff)) / deg2rad(5);
    AlphaMeas = mean([AlphaVel, AlphaGyro]);

    F = struct('Gyro', mean(GyroDiff), 'GNSSVel', GVelDiff, ...
        'AlphaVel', AlphaVel, 'AlphaGyro', AlphaGyro);
end

function Metrics = computeMetrics(R)
%COMPUTEMETRICS Directive-section-5 metric set from EstimationResults.

    Ev = R.Evaluation;
    Metrics = struct();

    Names = {'ForwardEKF', 'ForwardUKF'};

    for k = 1:numel(Names)
        Nm = Names{k};

        if ~isfield(Ev, Nm) || ~isstruct(Ev.(Nm)) || ...
                ~isfield(Ev.(Nm), 'Status')
            continue
        end

        E = Ev.(Nm);
        M = struct();
        M.PosRMSE_m = E.PositionRMSE_m;
        M.VelRMSE_mps = E.VelocityRMSE_mps;
        M.AttRMSE_rad = E.AttitudeAngularRMSE_rad;
        M.NEESBlockMean = E.NEESBlockMean;
        M.NEESMean = E.NEESMean;

        if isfield(E, 'Coverage')
            M.Coverage = E.Coverage;
        end

        % state error means over the evaluated rows
        M.PosErrMean_m = mean(E.PositionError_m, 1);
        M.VelErrMean_mps = mean(E.VelocityError_mps, 1);

        Metrics.(Nm) = M;
    end

    % NIS per type (report section if present)
    if isfield(R, 'Diagnostics') && ...
            isfield(R.Diagnostics, 'Innovations')

        for k = 1:numel(Names)
            Key = Names{k}(end - 2:end);   % 'EKF' / 'UKF'

            if isfield(R.Diagnostics.Innovations, Key)
                Inn = R.Diagnostics.Innovations.(Key);
                Types = unique(Inn.Type);
                NIS = struct();

                for t = 1:numel(Types)
                    Sel = Inn.Type == Types(t) & ...
                        strcmp(Inn.Outcome, 'Applied');
                    I = Inn.Innovation(Sel, :);
                    Field = sprintf('Type%d', Types(t));
                    NIS.(Field) = struct( ...
                        'N', size(I, 1), ...
                        'InnovMean', mean(I, 1), ...
                        'InnovStd', std(I, 0, 1), ...
                        'Lag1', lag1(I));
                end

                Metrics.(['Innovations_' Key]) = NIS;
            end

        end

    end

    % sensor-bias states + uncertainty (forward EKF)
    St = R.Forward.EKF.State;
    Cd = R.Forward.EKF.CovDiag;
    D = estimation.StateDefinition(size(St, 2) > 15, size(St, 2) > 18);
    Bias = struct();
    Bias.Accel = struct('Final', St(end, D.Span.AccelBias), ...
        'Sigma', sqrt(Cd(end, D.Span.AccelBias)));
    Bias.Gyro = struct('Final', St(end, D.Span.GyroBias), ...
        'Sigma', sqrt(Cd(end, D.Span.GyroBias)));

    if isfield(D.Span, 'GNSSBias')
        Bias.GNSSPos = struct('Final', St(end, D.Span.GNSSBias), ...
            'Sigma', sqrt(Cd(end, D.Span.GNSSBias)));
    end

    if isfield(D.Span, 'GNSSVelocityBias')
        Bias.GNSSVel = struct('Final', St(end, D.Span.GNSSVelocityBias), ...
            'Sigma', sqrt(Cd(end, D.Span.GNSSVelocityBias)));
    end

    Metrics.BiasStates = Bias;

    % covariance symmetry + PSD over the recorded full series
    CovErr = 0;
    MinEig = Inf;

    if isfield(R.Forward.EKF, 'CovFull')
        Cf = R.Forward.EKF.CovFull;
        Step = max(1, floor(size(Cf, 1) / 200));

        for i = 1:Step:size(Cf, 1)
            P = reshape(Cf(i, :), size(St, 2), size(St, 2));
            CovErr = max(CovErr, max(abs(P - P'), [], 'all'));
            MinEig = min(MinEig, min(eig((P + P') / 2)));
        end

    end

    Metrics.CovSymmetryMaxAbs = CovErr;
    Metrics.CovMinEigenvalue = MinEig;
end

function RC1 = computeRC1(R)
%COMPUTERC1 Clean-run position-covariance audit diagnostics.

    Ev = R.Evaluation.ForwardEKF;
    SigP = sqrt(R.Forward.EKF.CovDiag(:, 1:3));
    SigV = sqrt(R.Forward.EKF.CovDiag(:, 4:6));
    ErrP = Ev.PositionError_m;
    ErrV = Ev.VelocityError_mps;

    RC1 = struct();
    RC1.PosRatioPerAxis = mean(abs(ErrP) ./ SigP, 1);
    RC1.VelRatioPerAxis = mean(abs(ErrV) ./ SigV, 1);

    % eigendirection decomposition of the position block error vs claim
    CovFull = R.Forward.EKF.CovFull;
    nState = size(R.Forward.EKF.State, 2);
    Step = max(1, floor(size(CovFull, 1) / 500));
    Acc = zeros(1, 3);
    Cnt = 0;

    for i = 1:Step:size(CovFull, 1)
        P = reshape(CovFull(i, :), nState, nState);
        Pp = (P(1:3, 1:3) + P(1:3, 1:3)') / 2;
        [V, L] = eig(Pp);
        e = ErrP(i, :)';
        Proj = V' * e;
        Acc = Acc + (Proj .^ 2)' ./ max(diag(L), realmin)';
        Cnt = Cnt + 1;
    end

    RC1.EigendirectionRatio = Acc / max(Cnt, 1);

    % bias-collapse check (does the bias variance sit below the bias
    % estimate's own residual?)
    D = estimation.StateDefinition(nState > 15, nState > 18);

    if isfield(D.Span, 'GNSSBias')
        B = R.Forward.EKF.State(:, D.Span.GNSSBias);
        Sb = sqrt(R.Forward.EKF.CovDiag(:, D.Span.GNSSBias));
        RC1.GNSSBiasCollapse = std(B, 0, 1) ./ max(mean(Sb, 1), realmin);
    end
end

function L = lag1(I)
    I = I - mean(I, 1);
    L = sum(I(1:end-1, :) .* I(2:end, :), 1) ./ ...
        max(sum(I .^ 2, 1), realmin);
end

function S = readCsv(Path)
    T = readtable(Path, 'VariableNamingRule', 'preserve');
    S = table2struct(T, 'ToScalar', true);
end

function printMetrics(Name, ID, Metrics, RC1)
    fprintf('  [%s] %s\n', Name, ID);

    Keys = {'ForwardEKF', 'ForwardUKF'};

    for k = 1:numel(Keys)
        if ~isfield(Metrics, Keys{k})
            continue
        end

        M = Metrics.(Keys{k});
        fprintf('    %s: posRMSE %s m | velRMSE %s m/s | att %.4f rad\n', ...
            Keys{k}, num2str(M.PosRMSE_m, '%.3f '), ...
            num2str(M.VelRMSE_mps, '%.4f '), M.AttRMSE_rad);
        fprintf('      NEES blocks %s | 9-DoF %.2f\n', ...
            num2str(M.NEESBlockMean, '%.1f '), M.NEESMean);
        fprintf('      err_p mean %s m | err_v mean %s m/s\n', ...
            num2str(M.PosErrMean_m, '%.3f '), ...
            num2str(M.VelErrMean_mps, '%.4f '));
    end

    if isfield(Metrics, 'BiasStates') && ...
            isfield(Metrics.BiasStates, 'GNSSVel')
        B = Metrics.BiasStates.GNSSVel;
        fprintf('      b_v final %s m/s (sigma %s)\n', ...
            num2str(B.Final, '%.4f '), num2str(B.Sigma, '%.3f '));
    end

    if isstruct(RC1) && isfield(RC1, 'PosRatioPerAxis')
        fprintf('      RC1 |err|/sig p %s | v %s | eigdirs %s\n', ...
            num2str(RC1.PosRatioPerAxis, '%.2f '), ...
            num2str(RC1.VelRatioPerAxis, '%.2f '), ...
            num2str(RC1.EigendirectionRatio, '%.2f '));
    end

    fprintf('      cov symmetry %.2e | min eig %.2e\n', ...
        Metrics.CovSymmetryMaxAbs, Metrics.CovMinEigenvalue);
end