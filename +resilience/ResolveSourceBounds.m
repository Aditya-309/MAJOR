function Bounds = ResolveSourceBounds(Config)
%RESOLVESOURCEBOUNDS Read-only timeline bounds for pre-flight validation.
%
%   Bounds = RESOLVESOURCEBOUNDS(Config) resolves the source timeline
%   bounds used by ValidateExperimentConfig WITHOUT generating or
%   running anything. For a registered replay the bounds come from the
%   actual GNSS stream of the registered run (same lookup RunExperiment
%   performs internally); for 'Generate' mode the timeline is not yet
%   known and Bounds is empty (the validator then falls back to its
%   documented assumptions).
%
%   Bounds fields: StartTime_s, EndTime_s, ScenarioName,
%   LegacyGPSOutage_s (as produced for the validator).
%
%   Read-only convenience for the GUI validator; never modifies the
%   registry or any run.
%
%   See also: ValidateExperimentConfig, RunExperiment, ResilienceGUI.

    Bounds = [];

    if ~isstruct(Config) || ~isfield(Config, 'Source') ...
            || ~isfield(Config.Source, 'Mode') ...
            || ~strcmpi(char(Config.Source.Mode), 'Registered')

        return

    end

    RunID = '';

    if isfield(Config.Source, 'RunID')

        RunID = char(Config.Source.RunID);

    end

    if isempty(RunID)

        return

    end

    try

        Inspection = preprocessing.InspectRun(RunID);

    catch

        return

    end

    if ~isfield(Inspection, 'RunDirectory') ...
            || isempty(Inspection.RunDirectory) ...
            || ~isfolder(Inspection.RunDirectory)

        return

    end

    GnssFile = fullfile(Inspection.RunDirectory, ...
        'RealisticSensorTelemetry', 'GNSS.csv');

    if ~isfile(GnssFile)

        return

    end

    Data = readmatrix(GnssFile, 'NumHeaderLines', 1);

    if isempty(Data) || size(Data, 2) < 1

        return

    end

    Times = Data(:, 1);
    Bounds = struct();
    Bounds.StartTime_s = min(Times);
    Bounds.EndTime_s = max(Times);
    Bounds.ScenarioName = '';
    Bounds.LegacyGPSOutage_s = [];

end
