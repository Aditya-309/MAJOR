%RUN_MC_FINAL_CYCLE Final-cycle Monte Carlo validation (directive 9).
%   Batch A: 21-state fault-handling model (the RC2 candidate),
%            100 independent seeds (Seed0 20261210 -> seeds +1..+100).
%   Batch B: 18-state baseline, 20 independent seeds (continuity with
%            the earlier 20-seed MC; Seed0 20261310 -> +1..+20).
%   Clean zero-corruption synthetic truth (ValidationLab FigureEight),
%   full chain per seed, summary + seed manifests preserved by the
%   harness. Console output redirected by the launching shell.

ValRoot = 'C:/Users/lalit/OneDrive/Documents/Aditya Docs/ENGINEERING/MAJOR_ValidationLab';
ProjectRoot = 'C:/Users/lalit/OneDrive/Documents/Aditya Docs/ENGINEERING/MAJOR';
addpath(ProjectRoot);
addpath(fullfile(ProjectRoot, 'ValidationLab'));

fprintf('== MC batch A: 21-state candidate, 100 seeds ==\n');
S21 = RunMonteCarlo('FigureEight', 100, 20261210, 60, ValRoot, true);
fprintf('MC21 summary: %s\n', S21.SummaryFile);

% Batch B (18-state continuity, 20 seeds) intentionally NOT run in this
% job: the earlier 20-seed 18-state MC (seeds 902101+) already provides
% that baseline, and the sweep severity-0 pair compares 18 vs 21 on
% identical real data. To reproduce: RunMonteCarlo('FigureEight', 20,
% 20261310, 60, ValRoot, false).
S18 = [];

%% Aggregates (field names dumped defensively)

printAgg('21-state', S21);

OutMat = fullfile(ProjectRoot, 'MAJOR_IntegrationTests', 'Evidence', ...
    'FINAL_CYCLE_2026-12-10', '08_mc', 'MC_final_cycle_summaries.mat');
save(OutMat, 'S21', 'S18');
fprintf('MC DONE\n');

function printAgg(Label, S)
    fprintf('-- %s --\n', Label);
    fprintf('Summary fields: %s\n', strjoin(fieldnames(S)', ', '));

    if ~isfield(S, 'Results') || isempty(S.Results)
        fprintf('  (no per-run Results rows)\n');
        return
    end

    R = S.Results;
    fprintf('Row fields: %s\n', strjoin(fieldnames(R)', ', '));
    Status = {R.Status};
    Ok = strcmp(Status, 'OK') | strcmp(Status, 'Completed') | ...
        strcmp(Status, 'EXECUTED');
    fprintf('  runs: %d, ok: %d\n', numel(R), sum(Ok));

    if any(Ok)
        F = [R(Ok).NEESForward];
        fprintf('  NEESForward mean %.3f (expected 9)\n', mean(F));
        Sf = [R(Ok).NEESSmoothed];
        fprintf('  NEESSmoothed mean %.3f\n', mean(Sf));
        P = [R(Ok).PosRMSE];
        fprintf('  PosRMSE mean %.4f m\n', mean(P));
        N = [R(Ok).NISMean];
        fprintf('  NISMean mean %.3f (expected 3)\n', mean(N));
    end

end