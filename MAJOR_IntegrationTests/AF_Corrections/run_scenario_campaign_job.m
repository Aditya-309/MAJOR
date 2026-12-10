%RUN_SCENARIO_CAMPAIGN_JOB Final-cycle scenario campaign (directive 8).
%
%   Corpus audit (2026-12-10) found 19/26 registered runs carry
%   static-rest ground truth (pre-2026-12-02 generation defect) under
%   scenario labels that were never flown. Only 7 runs are real flights.
%   Three scenarios (CoordinatedTurn, CombinedManeuver,
%   GPSOutageReference) have NO real data at all.
%
%   This job:
%     1. generates CLEAN real runs for the 3 missing scenarios
%        (selectors 3, 4, 6; noise seed 20261210; corruption 0),
%     2. preprocesses them,
%     3. estimates ALL SEVEN scenarios with the corrected 21-state
%        fault-handling model (fresh EstimationIDs; existing real runs
%        are reused, never regenerated):
%          1 StraightAndLevelCruise  Run_001_20261202_145350
%          2 ControlledClimb         Run_001_20261202_145503
%          3 CoordinatedTurn         (generated here)
%          4 CombinedManeuver        (generated here)
%          5 WindDisturbance         Run_001_20261202_145549
%          6 GPSOutageReference      (generated here)
%          7 SimulatedControlFailure Run_001_20261202_145131
%                                    (impact case - out-of-envelope)
%
%   Console output redirected by the launching shell; a manifest is
%   written incrementally.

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

Existing = { ...
    1, 'StraightAndLevelCruise',   'Run_001_20261202_145350'; ...
    2, 'ControlledClimb',          'Run_001_20261202_145503'; ...
    5, 'WindDisturbance',          'Run_001_20261202_145549'; ...
    7, 'SimulatedControlFailure',  'Run_001_20261202_145131'};
ToGenerate = {3, 'CoordinatedTurn'; 4, 'CombinedManeuver'; ...
    6, 'GPSOutageReference'};

%% 1-2. generate + preprocess the missing scenarios

for k = 1:size(ToGenerate, 1)
    Selector = ToGenerate{k, 1};
    Name = ToGenerate{k, 2};
    fprintf('== generate %d %s ==\n', Selector, Name);

    GenOptions = struct();
    GenOptions.ScenarioSelector = Selector;
    GenOptions.NoiseSeed = 20261210;
    GenOptions.Corruption = struct('GNSS', 0, 'IMU', 0, ...
        'Airspeed', 0, 'Magnetometer', 0);
    GenOptions.ExperimentLabel = sprintf( ...
        'CAMPAIGN %s (final cycle, clean)', Name);

    RunInfo = GenerateProductionRun(GenOptions);
    PPConfig = preprocessing.PreprocessingConfig();
    PPResult = preprocessing.PreprocessRun(RunInfo.RunID, PPConfig);

    Row = struct();
    Row.Selector = Selector;
    Row.Scenario = Name;
    Row.RunID = RunInfo.RunID;
    Row.PreprocessID = PPResult.PreprocessID;
    Row.EstimationID = '';
    Row.Status = 'generated';
    Campaign.Entries(end + 1) = Row;

    writeManifest(ManifestPath, Campaign);
    fprintf('   %s / %s\n', RunInfo.RunID, PPResult.PreprocessID);
end

%% 3. estimate all seven with the 21-state candidate

RunFor = containers.Map(Existing(:, 2), Existing(:, 3));

for k = 1:size(ToGenerate, 1)
    Name = ToGenerate{k, 2};
    Row = Campaign.Entries(strcmp({Campaign.Entries.Scenario}, Name));
    RunFor(Name) = Row(1).RunID;
end

Config = estimation.EstimationConfig();
Config.State.EnableGNSSBiasStates = true;
Config.State.EnableGNSSVelocityBiasStates = true;
Config.Smoothing.FullFlight = true;

for k = 1:size(Existing, 1)
    Selector = Existing{k, 1};
    Name = Existing{k, 2};
    RunID = RunFor(Name);
    fprintf('== estimate %d %s (%s) ==\n', Selector, Name, RunID);

    PP = findPreprocessID(RunID);

    if isempty(PP)
        fprintf('   NO PREPROCESSED DATA - skipping\n');
        Row = struct('Selector', Selector, 'Scenario', Name, ...
            'RunID', RunID, 'PreprocessID', '', 'EstimationID', '', ...
            'Status', 'no-preprocessed-data');
        Campaign.Entries(end + 1) = Row;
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

fprintf('CAMPAIGN DONE: %d entries\n', numel(Campaign.Entries));

function PP = findPreprocessID(RunID)
    Root = ['C:\Users\lalit\OneDrive\Documents\Aditya Docs\', ...
        'ENGINEERING\MAJOR\production\Preprocessed'];
    PP = '';

    % Layout: production/Preprocessed/<RunID>/<PreprocessID>/ (nested).
    Nested = dir(fullfile(Root, RunID, [RunID, '__PP_*']));
    Nested = Nested([Nested.isdir]);

    if ~isempty(Nested)
        Names = sort({Nested.name});
        PP = Names{end};
        return
    end

    % Legacy flat variant, kept defensively.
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