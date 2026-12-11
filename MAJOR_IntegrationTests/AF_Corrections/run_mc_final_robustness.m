function Summary = run_mc_final_robustness()
%RUN_MC_FINAL_ROBUSTNESS Fresh held-out MC for the robustness cycle.
%
%   100 trials, FRESH held-out seeds 725001-725100 (never used in any
%   development, pilot or prior campaign), BankedTurn (the manoeuvring
%   worst case), production configuration (15-state, consider channel,
%   sensor-health monitoring, smoothing off).

    HarnessRoot = fileparts(mfilename('fullpath'));
    ProjectRoot = fileparts(fileparts(HarnessRoot));
    addpath(ProjectRoot);
    addpath(fullfile(ProjectRoot, 'production'));
    addpath(HarnessRoot);
    addpath(fullfile(ProjectRoot, 'ValidationLab'));

    EvidenceDir = fullfile(ProjectRoot, 'MAJOR_IntegrationTests', ...
        'Evidence', 'STAT_ACCEPT_2026-12-10');

    fprintf(['=== FINAL ROBUSTNESS MC: 100 trials, BankedTurn, ', ...
        'seeds 725001-725100, production ===\n']);

    Summary = RunMonteCarlo('BankedTurn', 100, 725000, 60, ...
        ['C:\Users\lalit\OneDrive\Documents\Aditya Docs\', ...
        'ENGINEERING\MAJOR_ValidationLab']);

    SaveFile = fullfile(EvidenceDir, 'MC_Final_Robustness.mat');
    save(SaveFile, 'Summary');
    fprintf('MC summary saved: %s\n', SaveFile);
end