function run_fix_verification()
%RUN_FIX_VERIFICATION Targeted-correction verification on fresh seeds.
%
%   Directive: at most one targeted correction cycle with NEW validation
%   seeds. The correction = yaw P0 tilt-to-yaw leakage term. Runs the
%   candidate (consider channel ON) on seeds 525001-525008 for both
%   conditions and prints the attitude diagnostics.

    HarnessRoot = fileparts(mfilename('fullpath'));
    ProjectRoot = fileparts(fileparts(HarnessRoot));
    addpath(ProjectRoot);
    addpath(fullfile(ProjectRoot, 'production'));
    addpath(HarnessRoot);
    addpath(fullfile(ProjectRoot, 'ValidationLab'));

    ValRoot = ['C:\Users\lalit\OneDrive\Documents\Aditya Docs\', ...
        'ENGINEERING\MAJOR_ValidationLab'];

    for C = {'StaticHold', 'BankedTurn'}
        S = RunMonteCarlo(C{1}, 8, 525000, 60, ValRoot, false, false, true);
        fprintf('\n== %s (candidate+fix, fresh seeds): NEES %.2f blocks %s\n', ...
            C{1}, S.NEESMean, sprintf('%.2f ', S.NEESBlockMean));
        fprintf('   coverage 2sig %.3f per-axis %s | NIS %.3f | RMSE %.3f\n', ...
            S.Coverage95PosMean, sprintf('%.3f ', S.Coverage95PosPerAxisMean), ...
            S.NISMean, S.RMSEMean);
    end

    fprintf('\nFIX VERIFICATION DONE\n');
end