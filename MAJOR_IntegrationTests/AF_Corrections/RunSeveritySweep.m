function Manifest = RunSeveritySweep(Options)
%RUNSEVERITYSWEEP Controlled corruption-severity experiment.
%
%   Manifest = RUNSEVERITYSWEEP(Options) generates one production run per
%   corruption severity on ONE truth trajectory and ONE noise realization
%   (same scenario selector + same NoiseSeed for every severity, so only
%   the deterministic fault envelope differs), preprocesses each run,
%   and estimates each with every requested estimator configuration.
%
%   Options fields:
%       .Severities        vector of 0-100 severities (default [0 2 5 10])
%       .NoiseSeed         Block 5 RandomSeed (default 20261210)
%       .ScenarioSelector  1-7 (default 1 = StraightAndLevelCruise)
%       .ManifestPath      JSON manifest path (updated after every step)
%       .DoSmoothing       logical (default false; forward metrics only)
%
%   The manifest records, per severity: RunID, PreprocessID, per-config
%   EstimationIDs, and the generation provenance pointer. The step log is
%   appended to <ManifestPath>_log.txt.
%
%   Directive section 5. Severity values are VERIFIED from the generated
%   data by AnalyzeSweep (envelope fingerprints), never taken on faith.

    if nargin < 1
        Options = struct();
    end

    Defaults = struct( ...
        'Severities', [0, 2, 5, 10], ...
        'NoiseSeed', 20261210, ...
        'ScenarioSelector', 1, ...
        'ManifestPath', '', ...
        'DoSmoothing', false);

    Names = fieldnames(Defaults);

    for k = 1:numel(Names)
        if ~isfield(Options, Names{k})
            Options.(Names{k}) = Defaults.(Names{k});
        end
    end

    if isempty(Options.ManifestPath)
        Options.ManifestPath = fullfile( ...
            'C:\Users\lalit\OneDrive\Documents\Aditya Docs\ENGINEERING\', ...
            'MAJOR\MAJOR_IntegrationTests\Evidence\FINAL_CYCLE_2026-12-10\', ...
            '04_sweep\SweepManifest.json');
    end

    LogPath = [Options.ManifestPath, '_log.txt'];
    Manifest = struct();
    Manifest.Options = Options;
    Manifest.GeneratedAt = char(datetime('now', ...
        'Format', 'yyyy-MM-dd''T''HH:mm:ss'));
    Manifest.Runs = struct('Severity', {}, 'RunID', {}, ...
        'PreprocessID', {}, 'EstimationIDs', {}, 'GenerationConfig', {});

    for s = 1:numel(Options.Severities)

        Severity = Options.Severities(s);
        logLine(LogPath, sprintf('== severity %.0f ==', Severity));

        % ---- generate (same seed, same scenario; envelope varies)

        GenOptions = struct();
        GenOptions.ScenarioSelector = Options.ScenarioSelector;
        GenOptions.NoiseSeed = Options.NoiseSeed;
        GenOptions.Corruption = struct( ...
            'GNSS', Severity, 'IMU', Severity, ...
            'Airspeed', Severity, 'Magnetometer', Severity);
        GenOptions.ExperimentLabel = sprintf( ...
            'SWEEP severity %.0f seed %d', Severity, Options.NoiseSeed);

        RunInfo = GenerateProductionRun(GenOptions);
        logLine(LogPath, sprintf('   generated %s', RunInfo.RunID));

        % ---- preprocess (Block 9)

        PPConfig = preprocessing.PreprocessingConfig();
        PPResult = preprocessing.PreprocessRun(RunInfo.RunID, PPConfig);
        logLine(LogPath, sprintf('   preprocessed %s', PPResult.PreprocessID));

        % ---- estimate with every configuration

        if ~isfield(Options, 'EstimationConfigs') || ...
                isempty(Options.EstimationConfigs)
            error( ...
                'Sweep:RunSeveritySweep:MissingEstimationConfigs', ...
                'Options.EstimationConfigs is required.');
        end

        EstimationIDs = struct('Name', {}, 'ID', {}, 'Status', {});

        for c = 1:numel(Options.EstimationConfigs)

            EC = Options.EstimationConfigs{c};
            Config = estimation.EstimationConfig();
            Config.State.EnableGNSSBiasStates = ...
                EC.EnableGNSSBiasStates;
            Config.State.EnableGNSSVelocityBiasStates = ...
                EC.EnableGNSSVelocityBiasStates;
            Config.Smoothing.FullFlight = Options.DoSmoothing;

            EstOptions = struct();

            try
                EstResult = estimation.RunStateReconstruction( ...
                    RunInfo.RunID, PPResult.PreprocessID, ...
                    Config, EstOptions);
                Row = struct('Name', EC.Name, ...
                    'ID', EstResult.EstimationID, ...
                    'Status', 'OK');
                logLine(LogPath, sprintf('   estimated %-10s %s', ...
                    EC.Name, Row.ID));
            catch ME
                Row = struct('Name', EC.Name, ...
                    'ID', '', 'Status', ['FAILED: ' ME.identifier]);
                logLine(LogPath, sprintf('   estimated %-10s FAILED %s', ...
                    EC.Name, ME.identifier));
            end

            EstimationIDs(end + 1) = Row; %#ok<AGROW>

        end

        RunRow = struct();
        RunRow.Severity = Severity;
        RunRow.RunID = RunInfo.RunID;
        RunRow.PreprocessID = PPResult.PreprocessID;
        RunRow.EstimationIDs = EstimationIDs;
        RunRow.GenerationConfig = RunInfo.GenerationConfig;
        Manifest.Runs(end + 1) = RunRow;

        writeManifest(Options.ManifestPath, Manifest);
        logLine(LogPath, sprintf('   manifest updated (%d runs)', ...
            numel(Manifest.Runs)));

    end

    logLine(LogPath, '== sweep complete ==');

end

function writeManifest(Path, Manifest)
    Text = jsonencode(Manifest, 'PrettyPrint', true);
    Folder = fileparts(Path);

    if ~isfolder(Folder)
        mkdir(Folder);
    end

    FileID = fopen(Path, 'w');

    if FileID == -1
        error('Sweep:RunSeveritySweep:ManifestOpen', ...
            'Cannot open manifest %s.', Path);
    end

    fwrite(FileID, Text, 'char');
    fclose(FileID);
end

function logLine(Path, Text)
    FileID = fopen(Path, 'a');

    if FileID ~= -1
        fprintf(FileID, '%s %s\n', ...
            char(datetime('now', 'Format', 'HH:mm:ss')), Text);
        fclose(FileID);
    end

    fprintf('%s\n', Text);
end