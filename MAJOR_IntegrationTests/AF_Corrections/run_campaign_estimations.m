%RUN_CAMPAIGN_ESTIMATIONS Campaign phase 3 only (estimation, no generation).
%   Continuation after run_scenario_campaign_job.m: the 3 missing
%   scenarios were already generated + preprocessed at 23:22-23:23
%   (Run_001_20261209_232224 CoordinatedTurn,
%    Run_001_20261209_232244 CombinedManeuver,
%    Run_001_20261209_232303 GPSOutageReference). This script estimates
%   ALL SEVEN scenarios with the corrected 21-state model and updates
%   05_campaign/CampaignManifest.json.

ProjectRoot = 'C:/Users/lalit/OneDrive/Documents/Aditya Docs/ENGINEERING/MAJOR';
addpath(ProjectRoot);
addpath(fullfile(ProjectRoot, 'production'));
addpath(fullfile(ProjectRoot, 'MAJOR_IntegrationTests', 'AF_Corrections'));

EvDir = fullfile(ProjectRoot, 'MAJOR_IntegrationTests', 'Evidence', ...
    'FINAL_CYCLE_2026-12-10', '05_campaign');
ManifestPath = fullfile(EvDir, 'CampaignManifest.json');

Campaign = struct();
Campaign.GeneratedAt = char(datetime('now', ...
    'Format', 'yyyy-MM-dd''T''HH:mm:ss'));
Campaign.Entries = struct('Selector', {}, 'Scenario', {}, ...
    'RunID', {}, 'PreprocessID', {}, 'EstimationID', {}, 'Status', {});

Scenarios = { ...
    1, 'StraightAndLevelCruise',  'Run_001_20261202_145350'; ...
    2, 'ControlledClimb',         'Run_001_20261202_145503'; ...
    3, 'CoordinatedTurn',         'Run_001_20261209_232224'; ...
    4, 'CombinedManeuver',        'Run_001_20261209_232244'; ...
    5, 'WindDisturbance',         'Run_001_20261202_145549'; ...
    6, 'GPSOutageReference',      'Run_001_20261209_232303'; ...
    7, 'SimulatedControlFailure', 'Run_001_20261202_145131'};

Config = estimation.EstimationConfig();
Config.State.EnableGNSSBiasStates = true;
Config.State.EnableGNSSVelocityBiasStates = true;
Config.Smoothing.FullFlight = true;

for k = 1:size(Scenarios, 1)
    Selector = Scenarios{k, 1};
    Name = Scenarios{k, 2};
    RunID = Scenarios{k, 3};
    fprintf('== estimate %d %s (%s) ==\n', Selector, Name, RunID);

    PP = findPreprocessID(RunID);

    if isempty(PP)
        fprintf('   NO PREPROCESSED DATA - skipping\n');
        Row = struct('Selector', Selector, 'Scenario', Name, ...
            'RunID', RunID, 'PreprocessID', '', 'EstimationID', '', ...
            'Status', 'no-preprocessed-data');
        Campaign.Entries(end + 1) = Row;
        writeManifest(ManifestPath, Campaign);
        continue
    end

    try
        EstResult = estimation.RunStateReconstruction( ...
            RunID, PP, Config, struct());
        Row = struct('Selector', Selector, 'Scenario', Name, ...
            'RunID', RunID, 'PreprocessID', PP, ...
            'EstimationID', EstResult.EstimationID, ...
            'Status', 'estimated');
        fprintf('   -> %s\n', EstResult.EstimationID);
    catch ME
        Row = struct('Selector', Selector, 'Scenario', Name, ...
            'RunID', RunID, 'PreprocessID', PP, ...
            'EstimationID', '', ...
            'Status', ['FAILED: ' ME.identifier]);
        fprintf('   -> FAILED %s\n', ME.identifier);
    end

    Campaign.Entries(end + 1) = Row;
    writeManifest(ManifestPath, Campaign);
end

fprintf('CAMPAIGN ESTIMATIONS DONE: %d entries\n', numel(Campaign.Entries));

function PP = findPreprocessID(RunID)
    Root = ['C:\Users\lalit\OneDrive\Documents\Aditya Docs\', ...
        'ENGINEERING\MAJOR\production\Preprocessed'];
    PP = '';

    Nested = dir(fullfile(Root, RunID, [RunID, '__PP_*']));
    Nested = Nested([Nested.isdir]);

    if ~isempty(Nested)
        Names = sort({Nested.name});
        PP = Names{end};
        return
    end

    Flat = dir(fullfile(Root, [RunID, '__PP_*']));
    Flat = Flat([Flat.isdir]);

    if ~isempty(Flat)
        Names = sort({Flat.name});
        PP = Names{end};
    end

end

function writeManifest(Path, Manifest)
    Folder = fileparts(Path);

    if ~isfolder(Folder)
        mkdir(Folder);
    end

    FileID = fopen(Path, 'w');
    fwrite(FileID, jsonencode(Manifest, 'PrettyPrint', true), 'char');
    fclose(FileID);
end