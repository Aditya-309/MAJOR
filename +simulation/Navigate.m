function N = Navigate(G,selector,RunID,seed,Events,selection,work,corruption)
%NAVIGATE Regenerate from initial history; no edits to any registered run.
% Truth is used only for sensor synthesis and Block 10 post-run evaluation.
% Output contains only forward navigation plus separate offline analyses.
% Optional corruption: effective Block 8 SensorSimulationConfig severity
% percentages for the regenerated measurements. Physical truth is never
% modified by measurement corruption.
if nargin<8,corruption=[];end
validateattributes(selector,{'numeric'},{'real','scalar','integer','>=',1,'<=',7});
validateattributes(seed,{'numeric'},{'real','scalar','integer','positive','<',2^32});
assert(ischar(RunID) && isrow(RunID) && ~isempty(regexp(RunID, ...
    '^Run_[0-9]+_[0-9]{8}_[0-9]{6}$','once')), ...
    'Simulation:Navigate:RunID','Invalid run identifier.');
assert(ischar(selection) && isrow(selection) && any(strcmp(selection,{'EKF','UKF','Both'})), ...
    'Simulation:Navigate:Selection','Choose EKF, UKF or Both.');
work = simulation.NavWorkspace(work);
groundtruthtelemetry.ValidateGroundTruthTelemetry(G);
seed = double(seed);
C = simulation.NavEvents(Events,G.Time_s,double(selector),seed,selection,corruption);
paths = stageLayout(work);
run = fullfile(paths.RunsRoot,RunID);
schedule = stageSensors(G,C,work,run,RunID,corruption);
pp = preprocess(run,RunID,paths);
% No truth in the staging input to Block 9. The evaluation reader in
% Block 10 requires this path after forward estimation has completed.
truthDir = fullfile(run,'GroundTruth');
assert(java.io.File(truthDir).mkdir(),'Simulation:Navigate:Truth','Cannot stage evaluation.');
GroundTruth = G;
save(fullfile(truthDir,'GroundTruthTelemetry.mat'),'GroundTruth','-v7');
config = estimation.EstimationConfig();
config.Output.WriteReviewCsv = false;
if any(strcmp({C.Events.Type},'GNSSPartialLoss'))
    % Same per-measurement eligibility policy as Block 11 RunExperiment.
    config.MeasurementPolicy.RequiredFlagsTrue = {'Available','RowValid'};
end
D = estimation.LoadPreprocessedRun(RunID,pp,paths);
timeline = estimation.BuildMeasurementTimeline(D,config);
gps = D.NativeRate.GNSS;
avail = struct('Time_s',gps.Time_s(:),'Available',logical(gps.Available(:)));
% Both means two serial public single-chain calls sharing exactly one
% preparation. The frozen combined call can create a nested worker pool.
for k = 1:numel(C.Estimators)
    name = C.Estimators{k};
    opts = struct('ProjectRootOverride',work,'OutputRoot',paths.EstimationRoot, ...
        'EstimatorSelection',name,'EnableExport',true);
    out = estimation.RunStateReconstruction(RunID,pp,config,opts);
    [part,result] = simulation.NavRead(out.EstimationID,paths.EstimationRoot);
    assert(strcmp(part.EstimatorSelection,name) && strcmp(part.PreprocessID,pp), ...
        'Simulation:Navigate:Selection','Unexpected estimator or preprocessing ID.');
    if k == 1
        N = part;
    else
        assert(isequaln(N.Anchor,part.Anchor) && isequal(N.EKF.Time_s,part.UKF.Time_s), ...
            'Simulation:Navigate:Mismatch','Estimator anchors or timelines differ.');
        N.(name) = part.(name);
    end
    analysis = resilience.AnalyzeBranch(result,schedule,name,C.ModeMonitoring, ...
        C.Recovery,avail,G.Time_s(end),timeline);
    N.Modes.(name) = analysis.Modes;
    N.Recovery.(name) = analysis.Recovery;
    N.Analyses.(name) = analysis;
    clear result out part
end
N.EstimatorSelection = selection;
N.Schedule = schedule;
N.Source = 'Regenerated';
N.Seed = seed;
N.ScenarioSelector = double(selector);
N.MeasurementPolicy = config.MeasurementPolicy;
if isempty(corruption)
    N.Corruption = struct('Recorded',false,'GNSS',0,'IMU',0,'Airspeed',0,'Magnetometer',0, ...
        'Definition','Block 8 SensorSimulationConfig severity percent (0-100)');
else
    corruption.Recorded = true;
    N.Corruption = corruption;
end
end

function paths = stageLayout(work)
% ProjectRootOverride requires a package directory layout. Only its data
% paths are redirected; never add this tree to the path or link live code.
assert(java.io.File(fullfile(work,'production')).mkdir(), ...
    'Simulation:Navigate:Workspace','Workspace already claimed.');
for p = {'+config','+coordinates','+dynamics','+flightscenario', ...
        '+groundtruthtelemetry','+noisemodels','+preprocessing', ...
        '+sensormodels','+sensorsimulation'}
    assert(java.io.File(fullfile(work,p{1})).mkdir(), ...
        'Simulation:Navigate:Workspace','Cannot create isolated data layout.');
end
paths = estimation.ProjectPaths(work);
end

function schedule = stageSensors(G,C,work,run,id,corruption)
scenario = flightscenario.ScenarioConfig(C.Source.ScenarioSelector);
model = sensormodels.SensorConfig();
ideal = sensormodels.BuildIdealSensorTelemetry(G,model,scenario);
names = {'IMU','GNSS','Magnetometer','AirData'};
for k = 1:numel(names)
    s = names{k};
    clock.(s) = sensormodels.BuildSensorTimeline(G,model.(s).SampleRate_Hz);
end
nc = noisemodels.SensorNoiseConfig();
nc.RandomSeed = C.Source.NoiseSeed;
noise = noisemodels.GenerateSensorNoise(clock,nc);
noisy = noisemodels.ApplySensorNoise(ideal,noise);
scfg = sensorsimulation.SensorSimulationConfig(); % Block 8 default: 0 % severity
if ~isempty(corruption)
    scfg = sensorsimulation.SensorSimulationConfig('GNSSCorruption',corruption.GNSS, ...
        'IMUCorruption',corruption.IMU,'AirspeedCorruption',corruption.Airspeed, ...
        'MagnetometerCorruption',corruption.Magnetometer);
end
realistic = sensorsimulation.BuildSensorSimulation(noisy,scfg);
raw = fullfile(work,'Raw');
sensorsimulation.WriteSensorTelemetry(realistic,raw);
% The Block 11 copy engine removes a MAT fallback if present. Supply CSV
% only, retaining the original MAT untouched outside the copy operation.
source = fullfile(work,'Input',id);
folder = fullfile(source,'RealisticSensorTelemetry');
assert(java.io.File(folder).mkdirs(),'Simulation:Navigate:Stage','Cannot stage measurements.');
for k = 1:numel(names)
    s = names{k};
    file = [s '.csv'];
    assert(copyfile(fullfile(raw,file),fullfile(folder,file)), ...
        'Simulation:Navigate:Stage','Cannot stage %s.',file);
    times.(s) = realistic.(s).Time_s(:);
end
schedule = resilience.BuildEventSchedule(C.Events,times,nc.RandomSeed);
prep = resilience.PrepareBranchSource(source,run,schedule);
schedule.Events = prep.RealizedEvents;
schedule.Warnings = prep.Warnings;
schedule.ModifiedFiles = prep.ModifiedFiles;
schedule.SourceFileHashes = prep.SourceFileHashes;
end

function pp = preprocess(run,id,paths)
% PreprocessRun hardwires the protected output root. Use the identical
% public processing stages with an explicit workspace-local exporter.
cfg = preprocessing.PreprocessingConfig();
D = preprocessing.LoadSensorData(run,cfg,'Csv');
assert(isempty(D.MissingSensors) && isempty(D.Issues), ...
    'Simulation:Navigate:Input','Missing or invalid generated stream.');
contracts = preprocessing.SensorDataContracts();
for i = 1:numel(contracts.Streams)
    s = contracts.Streams{i};
    assert(strcmp(D.Streams.(s).Status,'Loaded'),'Simulation:Navigate:Input','Cannot load %s.',s);
    stream = preprocessing.ProcessSensorTimestamps(cfg,D.Streams.(s),s);
    stream = preprocessing.InspectSensorQuality(cfg,stream,s);
    streams.(s) = preprocessing.DetectSensorOutliers(cfg,stream,s);
end
aligned = preprocessing.BuildAlignedSensorData(cfg,streams);
assert(~cfg.Alignment.Enabled || strcmp(aligned.Status,'Generated'), ...
    'Simulation:Navigate:Alignment','Incomplete preprocessing.');
pp = [id '__PP_' char(datetime('now','Format','yyyyMMdd_HHmmss')) '_01'];
parent = fullfile(paths.PreprocessedRoot,id);
assert(java.io.File(parent).mkdirs(),'Simulation:Navigate:Stage','Cannot prepare output.');
target = fullfile(parent,pp);
info = struct('RunID',id,'PreprocessID',pp,'RunDirectory',run, ...
    'OutputDirectory',target,'Eligibility','ReviewRequired','Category','Unregistered', ...
    'Status','SUCCESS','Warnings',{D.Warnings},'Errors',{{}},'ApprovalUsed',true);
report = preprocessing.BuildPreprocessingReport(cfg,D,streams,aligned,info);
preprocessing.ExportPreprocessedData(cfg,D,streams,aligned,report,target);
end
