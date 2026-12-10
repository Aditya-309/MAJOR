function run_paired_pilot()
%RUN_PAIRED_PILOT Baseline vs consider-channel candidate (paired).
%
%   Directive step 5: paired 8-seed pilots on identical sensor
%   realizations (same Seed0), nominal (StaticHold) and manoeuvring
%   (BankedTurn) conditions. Prints coverage (aggregate + per-axis),
%   NEES blocks, NIS, RMSE for both estimators.

    HarnessRoot = fileparts(mfilename('fullpath'));
    ProjectRoot = fileparts(fileparts(HarnessRoot));
    addpath(ProjectRoot);
    addpath(fullfile(ProjectRoot, 'production'));
    addpath(HarnessRoot);
    addpath(fullfile(ProjectRoot, 'ValidationLab'));

    ValRoot = ['C:\Users\lalit\OneDrive\Documents\Aditya Docs\', ...
        'ENGINEERING\MAJOR_ValidationLab'];
    Seed0 = 515000;
    N = 8;

    Conditions = {'StaticHold', 'BankedTurn'};

    for cond = 1:numel(Conditions)
        C = Conditions{cond};

        fprintf('\n===== CONDITION %s (paired, %d seeds, seed base %d) =====\n', ...
            C, N, Seed0);

        SBase = RunMonteCarlo(C, N, Seed0, 60, ValRoot, false, false, false);
        SCand = RunMonteCarlo(C, N, Seed0, 60, ValRoot, false, false, true);

        fprintf('\n--- %s: BASELINE vs CANDIDATE ---\n', C);
        fprintf('%-28s %12s %12s\n', 'metric', 'baseline', 'candidate');
        printRow('position 2sig coverage', ...
            SBase.Coverage95PosMean, SCand.Coverage95PosMean);
        printRow('coverage axis N/E/D', ...
            SBase.Coverage95PosPerAxisMean, SCand.Coverage95PosPerAxisMean);
        printRow('nav NEES (expect 9)', SBase.NEESMean, SCand.NEESMean);
        printRow('block NEES pos/vel/att', ...
            SBase.NEESBlockMean, SCand.NEESBlockMean);
        printRow('NIS mean (expect 3)', SBase.NISMean, SCand.NISMean);
        printRow('position RMSE m', SBase.RMSEMean, SCand.RMSEMean);
        printRow('whiteness |lag1|', ...
            SBase.WhitenessLag1MaxMean, SCand.WhitenessLag1MaxMean);

        fprintf('ensemble ANEES consistent ckpts: baseline %d/6 candidate %d/6\n', ...
            sum(SBase.FixedTimeEnsemble.ConsistentAtCheckpoint), ...
            sum(SCand.FixedTimeEnsemble.ConsistentAtCheckpoint));
        fprintf('trials: baseline %d/%d candidate %d/%d\n', ...
            SBase.Trials, SBase.Attempted, SCand.Trials, SCand.Attempted);
    end

    fprintf('\nPILOT DONE\n');
end

function printRow(name, a, b)
    if numel(a) > 1
        sa = sprintf('%.3f ', a);
        sb = sprintf('%.3f ', b);
    else
        sa = sprintf('%.4f', a);
        sb = sprintf('%.4f', b);
    end
    fprintf('%-28s %12s %12s\n', name, sa, sb);
end