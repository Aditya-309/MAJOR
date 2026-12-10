function Summary = run_mc_final_acceptance()
%RUN_MC_FINAL_ACCEPTANCE Final production Monte-Carlo campaign.
%
%   Final independent-seed MC campaign on the PRODUCTION 15-state
%   configuration (audit E7/C1): 100 trials of the fully-observable
%   manoeuvring analytic condition 'BankedTurn', held-out seeds
%   424201..424300 (never used during development or calibration).
%
%   Analytic-truth validation (separate from the JSBSim physical
%   scenario battery, audit C4). The fixed-time ensemble ANEES and
%   trial-level uncertainties come from RunMonteCarlo's statistics
%   block. Every attempted seed and failure is recorded.

    HarnessRoot = fileparts(mfilename('fullpath'));
    ProjectRoot = fileparts(fileparts(HarnessRoot));
    addpath(ProjectRoot);
    addpath(fullfile(ProjectRoot, 'production'));
    addpath(HarnessRoot);
    addpath(fullfile(ProjectRoot, 'ValidationLab'));

    EvidenceDir = fullfile(ProjectRoot, 'MAJOR_IntegrationTests', ...
        'Evidence', 'STAT_ACCEPT_2026-12-10');

    if ~isfolder(EvidenceDir)
        mkdir(EvidenceDir);
    end

    fprintf('=== FINAL MC CAMPAIGN: 100 trials, BankedTurn, held-out seeds 424201-424300, production 15-state ===\n');

    Summary = RunMonteCarlo('BankedTurn', 100, 424200, 60, ...
        'C:\Users\lalit\OneDrive\Documents\Aditya Docs\ENGINEERING\MAJOR_ValidationLab');

    SaveFile = fullfile(EvidenceDir, 'MC_Final_Acceptance.mat');
    save(SaveFile, 'Summary');
    fprintf('MC summary saved: %s\n', SaveFile);
end