function Summary = run_mc_final_improvement()
%RUN_MC_FINAL_IMPROVEMENT Held-out final MC for the improvement cycle.
%
%   100 trials, FRESH held-out seeds 625001-625100 (never used in
%   development, pilots or calibration), production configuration
%   (15-state, consider channel ON, smoothing off), BankedTurn (the
%   manoeuvring worst case for the attitude block).

    HarnessRoot = fileparts(mfilename('fullpath'));
    ProjectRoot = fileparts(fileparts(HarnessRoot));
    addpath(ProjectRoot);
    addpath(fullfile(ProjectRoot, 'production'));
    addpath(HarnessRoot);
    addpath(fullfile(ProjectRoot, 'ValidationLab'));

    EvidenceDir = fullfile(ProjectRoot, 'MAJOR_IntegrationTests', ...
        'Evidence', 'STAT_ACCEPT_2026-12-10');

    fprintf('=== FINAL HELD-OUT MC: 100 trials, BankedTurn, seeds 625001-625100, production (consider ON) ===\n');

    Summary = RunMonteCarlo('BankedTurn', 100, 625000, 60, ...
        ['C:\Users\lalit\OneDrive\Documents\Aditya Docs\', ...
        'ENGINEERING\MAJOR_ValidationLab']);

    SaveFile = fullfile(EvidenceDir, 'MC_Final_Improvement.mat');
    save(SaveFile, 'Summary');
    fprintf('MC summary saved: %s\n', SaveFile);
end