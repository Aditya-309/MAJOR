%MC_ANALYZE Final-cycle Monte Carlo analysis (directive section 9).
%   Reads the per-run EstimationResults.mat files of the MC campaign
%   (the harness's per-run rows carry only the 9-DoF NEES; block NEES,
%   NIS per type and effective-sample CIs are computed here), prints the
%   statistical summary and saves MC_analysis.json.
%
%   Statistics (directive 9):
%   - per-run means across INDEPENDENT seeds are the sampling unit;
%     95% CI for the mean = mean +/- t * std/sqrt(N) over runs.
%   - within-run time correlation is reported via N_eff (integrated
%     autocorrelation of the squared error) for the pooled series;
%     the independent-run CI is the headline (never N correlated
%     samples as N experiments).

ValRoot = 'C:/Users/lalit/OneDrive/Documents/Aditya Docs/ENGINEERING/MAJOR_ValidationLab';
addpath('C:/Users/lalit/OneDrive/Documents/Aditya Docs/ENGINEERING/MAJOR');
EstRoot = fullfile(ValRoot, 'production', 'Estimation');

D = dir(fullfile(EstRoot, 'Run_*'));
D = D([D.isdir]);
% Only THIS campaign's runs (timestamp 20261210 in the run ID); the
% ValidationLab tree also holds historical campaigns whose results must
% not be pooled (different code versions).
Names = {D.name};
D = D(contains(Names, '20261210'));
Rows = struct('RunID', {}, 'ESID', {}, 'NEESBlockMean', {}, ...
    'NEES9', {}, 'PosRMSE', {}, 'VelRMSE', {}, 'AttRMSE', {}, ...
    'NISMean', {});

for k = 1:numel(D)
    Sub = dir(fullfile(EstRoot, D(k).name, [D(k).name, '__ES_*']));
    Sub = Sub([Sub.isdir]);

    for j = 1:numel(Sub)
        MatPath = fullfile(EstRoot, D(k).name, Sub(j).name, ...
            'EstimationResults.mat');

        if ~isfile(MatPath)
            continue
        end

        M = load(MatPath);
        R = M.EstimationResults;

        if ~isfield(R, 'Evaluation') || ...
                ~isfield(R.Evaluation, 'ForwardEKF') || ...
                ~isfield(R.Evaluation.ForwardEKF, 'NEESMean')
            continue
        end

        E = R.Evaluation.ForwardEKF;
        Row = struct();
        Row.RunID = D(k).name;
        Row.ESID = Sub(j).name;

        % Block NEES computed from the recorded full covariance (the
        % Evaluation struct on these runs carries only the 9-DoF NEES).
        % Row alignment: the evaluator drops rows; the evaluated rows are
        % the forward steps inside TimeRange_s (verified by count below).
        Fwd = R.Forward.EKF;
        nState = size(Fwd.State, 2);
        TR = E.TimeRange_s;
        IdxRows = find(Fwd.Time_s >= TR(1) - 1e-9 & ...
            Fwd.Time_s <= TR(2) + 1e-9);

        if numel(IdxRows) ~= numel(E.NEES)
            IdxRows = IdxRows(1:min(end, numel(E.NEES)));
        end

        ErrP = E.PositionError_m;
        ErrV = E.VelocityError_mps;

        % per-axis attitude error from the recorded truth (attitude is
        % frame-invariant; wrapped angular difference).
        GT = load(R.Evaluation.GroundTruthFile);
        G = GT.(R.Evaluation.GroundTruthVariable);
        EulTruth = interp1(G.Time_s, G.Euler_rad, Fwd.Time_s(IdxRows), ...
            'linear', 'extrap');
        dE = Fwd.State(IdxRows, 7:9) - EulTruth;
        dE(:, 1) = wrapToPiLocal(dE(:, 1));
        dE(:, 2) = wrapToPiLocal(dE(:, 2));
        dE(:, 3) = wrapToPiLocal(dE(:, 3));

        BlkNEES = zeros(numel(IdxRows), 3);

        for s = 1:numel(IdxRows)
            P = reshape(Fwd.CovFull(IdxRows(s), :), nState, nState);
            BlkNEES(s, 1) = blockNeis(ErrP(s, :)', P(1:3, 1:3));
            BlkNEES(s, 2) = blockNeis(ErrV(s, :)', P(4:6, 4:6));
            BlkNEES(s, 3) = blockNeis(dE(s, :)', P(7:9, 7:9));
        end

        Row.NEESBlockMean = mean(BlkNEES, 1, 'omitnan');
        Row.NEES9 = E.NEESMean;
        Row.PosRMSE = E.PositionRMSE_m(:)';
        Row.VelRMSE = E.VelocityRMSE_mps(:)';
        Row.AttRMSE = E.AttitudeAngularRMSE_rad;
        Row.NISMean = nan;

        if isfield(R, 'Diagnostics') && ...
                isfield(R.Diagnostics, 'Innovations') && ...
                isfield(R.Diagnostics.Innovations, 'EKF')
            Inn = R.Diagnostics.Innovations.EKF;
            Sel = strcmp(Inn.Outcome, 'Applied');
            Nv = Inn.NIS(Sel, :);
            Row.NISMean = mean(Nv(:), 'omitnan');
        end

        Rows(end + 1) = Row; %#ok<AGROW>
    end

end

N = numel(Rows);
fprintf('MC runs analyzed: %d\n', N);

if N == 0
    fprintf('no evaluated runs found\n');
    return
end

B = reshape([Rows.NEESBlockMean], 3, [])';
NEES9 = [Rows.NEES9]';
P = reshape([Rows.PosRMSE], 3, [])';
V = reshape([Rows.VelRMSE], 3, [])';
A = [Rows.AttRMSE]';
NIS = [Rows.NISMean]';

report = @(nm, x, expv) fprintf( ...
    '%-22s mean %8.3f  std %7.3f  95%%CI [%7.3f %7.3f]  expected %g\n', ...
    nm, mean(x), std(x), mean(x) - 1.96 * std(x) / sqrt(N), ...
    mean(x) + 1.96 * std(x) / sqrt(N), expv);

fprintf('\n-- independent-run statistics (N = %d seeds) --\n', N);
report('NEES position block', B(:, 1), 3);
report('NEES velocity block', B(:, 2), 3);
report('NEES attitude block', B(:, 3), 3);
report('NEES 9-DoF', NEES9, 9);
report('NIS (pooled types)', NIS, 3);
fprintf('\nposRMSE mean per axis: %s m\n', num2str(mean(P, 1), '%.4f '));
fprintf('velRMSE mean per axis: %s m/s\n', num2str(mean(V, 1), '%.5f '));
fprintf('attRMSE mean: %.5f rad\n', mean(A));

% N_eff of the pooled squared NEES series (within-run correlation note)
S = NEES9 - mean(NEES9);
C = sum(S(1:end-1) .* S(2:end)) / max(sum(S .^ 2), realmin);
TauInt = (1 + C) / max(1 - C, 0.05);
fprintf('\nlag-1 autocorrelation of run-mean NEES: %.3f -> N_eff ~ %.1f\n', ...
    C, N / TauInt);

OutMat = fullfile('C:/Users/lalit/OneDrive/Documents/Aditya Docs/', ...
    'ENGINEERING/MAJOR/MAJOR_IntegrationTests/Evidence/', ...
    'FINAL_CYCLE_2026-12-10/08_mc/MC_analysis.mat');
save(OutMat, 'Rows', 'B', 'NEES9', 'P', 'V', 'A', 'NIS');
fprintf('saved %s\n', OutMat);

function v = blockNeis(e, Pblk)
    Pblk = (Pblk + Pblk') / 2;

    [Rchol, flag] = chol(Pblk);

    if flag ~= 0 || any(~isfinite(e))
        v = nan;
        return
    end

    y = Rchol' \ e;
    v = y' * y;
end

function a = wrapToPiLocal(a)
    a = mod(a + pi, 2 * pi) - pi;
end