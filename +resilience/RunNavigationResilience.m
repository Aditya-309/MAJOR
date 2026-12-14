function Result = RunNavigationResilience(Options)
%RUNNAVIGATIONRESILIENCE Block 11 public launcher.
%
%   RUNNAVIGATIONRESILIENCE() or RUNNAVIGATIONRESILIENCE('gui') opens
%   the dedicated MATLAB graphical laboratory
%   (resilience.ResilienceGUI).
%
%   Result = RUNNAVIGATIONRESILIENCE(Config) runs programmatically with
%   the experiment configuration from resilience.ResilienceConfig:
%       Config.MC.Enabled = false  -> resilience.RunExperiment
%       Config.MC.Enabled = true   -> resilience.RunResilienceMonteCarlo
%
%   Result = RUNNAVIGATIONRESILIENCE('load', ExperimentID) loads a saved
%   experiment (read-only).
%
%   The graphical interface and the programmatic workflow share the SAME
%   configuration validator (resilience.ValidateExperimentConfig) and
%   the SAME experiment controller (resilience.RunExperiment): no
%   experiment logic is duplicated in GUI callbacks.
%
%   Examples:
%       % programmatic multi-outage experiment on a registered flight
%       Cfg = resilience.ResilienceConfig();
%       Cfg.Source.Mode = 'Registered';
%       Cfg.Source.RunID  = 'Run_001_20261212_104548';
%       Cfg.Estimators    = {'EKF', 'UKF'};
%       Cfg.Events = [ ...
%           struct('Label', 'Outage1', 'Type', 'GNSSCompleteLoss', ...
%               'Start_s', 30, 'End_s', 60, 'Preset', '', ...
%               'Params', struct()), ...
%           struct('Label', 'Outage2', 'Type', 'GNSSIntermittent', ...
%               'Start_s', 120, 'End_s', 180, 'Preset', '', ...
%               'Params', struct('Mode', 'Periodic', ...
%               'OnDuration_s', 5, 'OffDuration_s', 10))];
%       Result = resilience.RunNavigationResilience(Cfg);
%
%   See also: ResilienceConfig, ResilienceGUI, RunExperiment,
%   RunResilienceMonteCarlo, LoadExperiment.

    if nargin < 1 || isempty(Options)

        Result = resilience.ResilienceGUI();
        return

    end

    if ischar(Options) || isstring(Options)

        switch lower(char(Options))

            case 'gui'

                Result = resilience.ResilienceGUI();

            case 'help'

                help resilience.RunNavigationResilience;
                Result = struct('Status', 'Help');

            case 'load'

                error( ...
                    ['Resilience:RunNavigationResilience:' ...
                     'MissingExperimentID'], ...
                    ['Usage: RunNavigationResilience(''load'', ', ...
                     'ExperimentID).']);

            otherwise

                error( ...
                    ['Resilience:RunNavigationResilience:' ...
                     'UnknownCommand'], ...
                    'Unknown command "%s".', char(Options));

        end

        return

    end

    if iscell(Options) && numel(Options) == 2 ...
            && strcmpi(char(Options{1}), 'load')

        Result = resilience.LoadExperiment(Options{2});
        return

    end

    if ~isstruct(Options)

        error( ...
            'Resilience:RunNavigationResilience:InvalidInput', ...
            ['Input must be a configuration structure, ''gui'', ', ...
             'or {''load'', ExperimentID}.']);

    end

    if isfield(Options, 'MC') && isfield(Options.MC, 'Enabled') ...
            && Options.MC.Enabled

        Result = resilience.RunResilienceMonteCarlo(Options);

    else

        Result = resilience.RunExperiment(Options);

    end

end
