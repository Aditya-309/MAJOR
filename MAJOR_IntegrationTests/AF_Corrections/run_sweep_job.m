%RUN_SWEEP_JOB Final-cycle severity sweep (Phase D). Job script.
%   Runs RunSeveritySweep for severities 0/2/5/10 with one fixed noise
%   seed and two estimator configurations (18-state before, 21-state
%   after). Console output is redirected by the launching shell.

R = 'C:/Users/lalit/OneDrive/Documents/Aditya Docs/ENGINEERING/MAJOR';
addpath(R);
addpath(fullfile(R, 'production'));
addpath(fullfile(R, 'MAJOR_IntegrationTests', 'AF_Corrections'));

Options.Severities = [0 2 5 10];
Options.NoiseSeed = 20261210;
Options.ScenarioSelector = 1;
Options.DoSmoothing = false;

EC = cell(1, 2);
EC{1} = struct('Name', 'S18', ...
    'EnableGNSSBiasStates', true, ...
    'EnableGNSSVelocityBiasStates', false);
EC{2} = struct('Name', 'S21', ...
    'EnableGNSSBiasStates', true, ...
    'EnableGNSSVelocityBiasStates', true);
Options.EstimationConfigs = EC;

M = RunSeveritySweep(Options);
fprintf('SWEEP DONE: %d runs\n', numel(M.Runs));