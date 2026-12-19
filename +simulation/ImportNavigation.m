function N = ImportNavigation(id,branch)
%IMPORTNAVIGATION Read an existing successful estimate or Block 11 handoff.
% Block 11 default: IMUMAG if available, otherwise REF or a sole branch.
% Never run an estimator, generate a source, or write into source folders.
if nargin < 2, branch = ''; end
if isstring(id) && isscalar(id), id = char(id); end
assert(ischar(id) && isrow(id) && ~isempty(regexp(id,'^[A-Za-z0-9_]+$','once')), ...
    'Simulation:ImportNavigation:ID','Expected an identifier, not a path.');
if startsWith(id,'EXP_')
    [entry,manifest,root] = handoff(id,branch);
    estID = entry.EstimationID;
else
    assert(isempty(branch),'Simulation:ImportNavigation:Branch','Branches require a Block 11 ID.');
    root = simulation.SafePath('read','Estimation');
    estID = id;
end
token = regexp(estID,'^(Run_[0-9]+_[0-9]{8}_[0-9]{6})__ES_[0-9]{8}_[0-9]{6}_[0-9]{2}$','tokens','once');
assert(~isempty(token),'Simulation:ImportNavigation:ID','Invalid estimation ID.');
run = token{1};
registry = jsondecode(fileread(simulation.SafePath('read','RunRegistry.json')));
source = registry.Runs(strcmp({registry.Runs.RunID},run) & strcmp({registry.Runs.Status},'REGISTERED'));
expected = simulation.SafePath('read','Runs',run);
assert(isscalar(source) && strcmpi(char(java.io.File(source.FinalRunDirectory).getCanonicalPath()),expected) ...
    && isfile(simulation.SafePath('read','Runs',run,'GroundTruth','GroundTruthTelemetry.mat')), ...
    'Simulation:ImportNavigation:Run','Missing or mismatched registered source.');
if ~exist('entry','var')
    simulation.SafePath('read','Estimation',run,estID,'EstimationResults.mat');
    simulation.SafePath('read','Estimation',run,estID,'EstimationReport.json');
end
[N,R] = simulation.NavRead(estID,root);
N.ScenarioSelector = source.ScenarioSelector;
if ~exist('entry','var')
    % Block 10 alone has no degradation schedule or recovery assessment.
    return
end
assert(strcmp(N.RunID,entry.RunID) && strcmp(N.PreprocessID,entry.PreprocessID) && ...
    strcmp(N.EstimatorSelection,entry.EstimatorSelection), ...
    'Simulation:ImportNavigation:Identity','Handoff and estimator disagree.');
N.Source = 'Resilience';
N.ExperimentID = id;
N.BranchID = entry.BranchID;
if ~isempty(entry.EventSchedule), N.Schedule.Events = entry.EventSchedule; end
% The published Block 11 handoff exposes just the FIRST chain's modes.
% Recompute per chain from the saved innovations and same native timeline;
% never present one estimator's recovery assessment as another's.
paths = struct('PreprocessedRoot',fullfile(fileparts(root),'Preprocessed'));
assert(~isempty(regexp(N.PreprocessID,'^Run_[0-9_]+__PP_[0-9_]+$','once')), ...
    'Simulation:ImportNavigation:Identity','Invalid preprocessing ID.');
pp = fullfile(paths.PreprocessedRoot,run,N.PreprocessID);
verifiedImport(fullfile(pp,'PreprocessedData.mat'));
verifiedImport(fullfile(pp,'PreprocessingReport.json'));
D = estimation.LoadPreprocessedRun(run,N.PreprocessID,paths);
timeline = estimation.BuildMeasurementTimeline(D,R.Configuration.Config);
gps = D.NativeRate.GNSS;
avail = struct('Time_s',gps.Time_s(:),'Available',logical(gps.Available(:)));
C = manifest.Configuration;
for item = {'EKF','UKF'}
    name = item{1};
    if strcmp(N.(name).Status,'NotExecuted'), continue; end
    analysis = resilience.AnalyzeBranch(R,N.Schedule,name,C.ModeMonitoring,C.Recovery, ...
        avail,manifest.Source.EndTime_s,timeline);
    N.Analyses.(name) = analysis;
    N.Modes.(name) = analysis.Modes;
    N.Recovery.(name) = analysis.Recovery;
end
end

function [e,m,root] = handoff(id,branch)
folder = simulation.SafePath('read','Resilience',id);
simulation.SafePath('read','Resilience',id,'ExperimentManifest.json');
m = resilience.LoadExperiment(folder);
assert(strcmp(m.ExperimentID,id) && strcmp(m.Status,'COMPLETED'), ...
    'Simulation:ImportNavigation:Incomplete','Experiment is not a matching completed run.');
[~,stamp] = fileparts(m.Block12HandoffDirectory);
path = simulation.SafePath('read','Resilience',id,'Block12Export',stamp,'HandoffManifest.json');
assert(strcmpi(fileparts(path),m.Block12HandoffDirectory), ...
    'Simulation:ImportNavigation:Identity','Handoff is outside this experiment.');
h = jsondecode(fileread(path));
assert(strcmp(h.SchemaVersion,'1.0') && isequal(h.ReadOnly,true), ...
    'Simulation:ImportNavigation:Schema','Unsupported Block 11 handoff.');
ids = {h.Entries.BranchID};
if isempty(branch)
    if any(strcmp(ids,'IMUMAG')), branch = 'IMUMAG';
    elseif any(strcmp(ids,'REF')), branch = 'REF';
    elseif isscalar(ids), branch = ids{1};
    end
end
assert(any(strcmp(branch,{'IMUMAG','REF','IMUONLY','ALLHEALTHY'})), ...
    'Simulation:ImportNavigation:Branch','Specify a supported Block 11 branch.');
e = h.Entries(strcmp(ids,branch));
b = m.Branches(strcmp({m.Branches.BranchID},branch));
assert(isscalar(e) && isscalar(b) && strcmp(e.Status,'SUCCESS') && strcmp(b.Status,'SUCCESS') ...
    && strcmp(e.RunID,m.Source.RunID) && strcmp(e.RunID,b.RunID) ...
    && strcmp(e.EstimationID,b.EstimationID) && strcmp(e.PreprocessID,b.PreprocessID), ...
    'Simulation:ImportNavigation:Identity','Missing, failed or mismatched branch.');
root = simulation.SafePath('imports','Block11',id,e.BranchID,'production','Estimation');
assert(~isempty(regexp(e.RunID,'^Run_[0-9_]+$','once')) && ...
    ~isempty(regexp(e.EstimationID,'^Run_[0-9_]+__ES_[0-9_]+$','once')) && ...
    endsWith(lower(char(java.io.File(e.EstimationDirectory).getCanonicalPath())), ...
        lower(fullfile(e.RunID,e.EstimationID))), ...
    'Simulation:ImportNavigation:Layout','Expected the local Block 11 workspace layout.');
verifiedImport(fullfile(root,e.RunID,e.EstimationID,'EstimationResults.mat'));
verifiedImport(fullfile(root,e.RunID,e.EstimationID,'EstimationReport.json'));
end

function verifiedImport(file)
% Relocated Block 11 runtime data: canonical location plus hash verification
% against the relocation manifest written when the data entered the project.
localFile(file);
base = simulation.SafePath('imports');
rel = strrep(file(numel(base)+2:end),filesep,'/');
m = jsondecode(fileread(simulation.SafePath('imports','Block11','MANIFEST.json')));
records = m.Records;
k = find(strcmp({records.Path},rel),1);
assert(~isempty(k) && strcmpi(records(k).SHA256,simulation.FileSHA256(file)), ...
    'Simulation:ImportNavigation:Unverified','Relocated copy failed hash verification.');
end

function localFile(file)
j = java.io.File(file);
assert(j.isAbsolute() && isfile(file) && strcmpi(file,char(j.getCanonicalPath())), ...
    'Simulation:ImportNavigation:Missing','Missing or noncanonical branch artifact.');
while ~isempty(j)
    attr = System.IO.File.GetAttributes(char(j.getPath()));
    assert(~attr.HasFlag(System.IO.FileAttributes.ReparsePoint), ...
        'Simulation:ImportNavigation:Link','Linked branch artifacts cannot be imported.');
    j = j.getParentFile();
end
end
