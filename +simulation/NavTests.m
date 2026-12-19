function result = NavTests(base)
%NAVTESTS Exercise the frozen chain on a short registered flight prefix.
% Supply an existing dedicated local test root. No deletes or test reuse.
if nargin == 0
    base = simulation.Workspace();
end
assert(isfolder(base),'Simulation:NavTests:Root','Provide an existing local test root.');
id = 'Run_001_20261212_104548';
source = preprocessing.InspectRun(id);
assert(source.InRegistry && strcmp(source.Eligibility,'Eligible'));
file = fullfile(source.RunDirectory,'GroundTruth','GroundTruthTelemetry.mat');
vars = whos('-file',file,'GroundTruth');
assert(isscalar(vars) && strcmp(vars.class,'struct'));
raw = load(file,'GroundTruth');
G = raw.GroundTruth;
n = find(G.Time_s<=7.5,1,'last');
G.SampleCount = n;
for s = {'Time_s','VelocityBody_mps','Euler_rad','AngularRateBody_radps','AirDensity_kgpm3'}
    G.(s{1}) = G.(s{1})(1:n,:);
end
for s = fieldnames(G.Position)'
    G.Position.(s{1}) = G.Position.(s{1})(1:n,:);
end
saved = G;
e = @(kind,t,x,d) struct('Kind',kind,'Start',t,'Value',x,'Shape','window','Duration',d);
events = [e('GNSSLoss',4.2,1,.7),e('IMU',4.4,.1,.4),e('Magnetometer',4.6,1e-6,.4), ...
    e('GNSSIntermittent',5,.5,.8),e('GNSSPositionLoss',5.9,1,.4), ...
    e('GNSSVelocityLoss',6.4,1,.4),e('GNSSCorruption',6.9,2,.4)];
run = @(sel,ev,w) simulation.Navigate(G,7,id,42,ev,sel,w);
work = reserve(base);
reject(@() run('Both',e('GNSSLoss',0,1,1),work),'Simulation:Navigate:Events');
reject(@() run('Both',e('GNSSIntermittent',2,1.1,1),work),'Simulation:Navigate:Events');
reject(@() run('Both',e('Unknown',2,1,1),work),'Simulation:Navigate:Kind');
reject(@() run('Both',[events(1),events(1)],work),'Simulation:Navigate:Events');
reject(@() run('Other',events,work),'Simulation:Navigate:Selection');
B = run('Both',events,work);
assert(strcmp(B.EstimatorSelection,'Both') && isequaln(G,saved));
assert(numel(B.Schedule.Events)==numel(events) && all([B.Schedule.Events.RowsAffected]>0));
assert(~isempty(B.Recovery.EKF) && ~isempty(B.Recovery.UKF));
assert(~isempty(B.Modes.EKF.Time_s) && ~isempty(B.Modes.UKF.Time_s));
assert(B.EKF.Time_s(1)<events(1).Start && B.EKF.Time_s(end)>events(end).Start);
reject(@() run('EKF',events,work),'Simulation:Navigate:Workspace');
for name = {'EKF','UKF'}
    s = name{1};
    if strcmp(s,'EKF'), other = 'UKF'; else, other = 'EKF'; end
    A = run(s,events,reserve(base));
    assert(strcmp(A.(other).Status,'NotExecuted') && isempty(A.(other).State));
    assert(isequaln(A.(s).State,B.(s).State) && isequaln(A.(s).CovFull,B.(s).CovFull));
    assert(isequaln(A.Modes.(s),B.Modes.(s)) && isequaln(A.Schedule.Events,B.Schedule.Events));
    % Verify actual updates, not just planned sensor availability changes.
    [~,R] = simulation.NavRead(B.(s).EstimationID,fullfile(work,'production','Estimation'));
    u = R.Diagnostics.Innovations.(s);
    accepted = strcmp(u.Outcome(:),'Applied') & ismember(u.Type(:),[2,3]);
    t = u.Time_s(:);
    window = t>=events(1).Start-1e-12 & t<events(1).Start+events(1).Duration-1e-12;
    assert(any(accepted & t<events(1).Start) && ~any(accepted & window));
    assert(any(accepted & t>=events(1).Start+events(1).Duration-1e-12));
end
clean = run('EKF',struct([]),reserve(base));
assert(isequaln(B.Schedule.SourceFileHashes,clean.Schedule.SourceFileHashes));
pre = B.EKF.Time_s<events(1).Start-1e-12;
assert(any(pre) && isequaln(B.EKF.State(pre,:),clean.EKF.State(pre,:)) && ...
    isequaln(B.EKF.CovFull(pre,:),clean.EKF.CovFull(pre,:)));
assert(~isequaln(B.EKF.State,clean.EKF.State));
reject(@() simulation.ImportNavigation('../outside'),'Simulation:ImportNavigation:ID');
reject(@() simulation.ImportNavigation('EXP_20261214_072536'),'Simulation:ImportNavigation:Incomplete');
est = simulation.ImportNavigation('Run_001_20261212_104548__ES_20261212_104900_01');
assert(strcmp(est.RunID,id) && strcmp(est.EstimatorSelection,'Both'));
res = simulation.ImportNavigation('EXP_20261214_080714');
assert(strcmp(res.BranchID,'IMUMAG') && strcmp(res.RunID,'Run_001_20261213_205518') && ...
    ~isempty(res.Recovery.EKF) && ~isempty(res.Recovery.UKF));
fprintf('PASS imports: Block 10 %d rows, Block 11 %d rows; partial and path rejected.\n', ...
    numel(est.EKF.Time_s),numel(res.EKF.Time_s));
result = struct('Passed',true,'Rows',numel(B.EKF.Time_s),'Events',numel(events), ...
    'RecoveryRecords',numel(B.Recovery.EKF),'Workspace',work);
fprintf('PASS navigation: %d rows, %d events, %d recovery records; both single chains exact.\n', ...
    result.Rows,result.Events,result.RecoveryRecords);
end

function folder = reserve(base)
parent = java.io.File(base);
root = fileparts(fileparts(mfilename('fullpath')));
local = [char(java.io.File(fullfile(root,'temp','Block12Work')).getCanonicalPath()) filesep];
path = char(parent.getPath());
assert(strcmpi(char(parent.getCanonicalPath()),path) && startsWith(path,local,'IgnoreCase',true));
relative = strrep(path(numel(local)+1:end),filesep,'/');
assert(~isempty(regexp(relative,'^[A-Za-z0-9_+][A-Za-z0-9_.-]*$','once')));
while ~isempty(parent)
    if parent.exists()
        attr = System.IO.File.GetAttributes(char(parent.getPath()));
        assert(~attr.HasFlag(System.IO.FileAttributes.ReparsePoint) || ...
            (contains(char(parent.getPath()),'OneDrive') && strcmpi(char(parent.toPath().toRealPath(javaArray('java.nio.file.LinkOption',0)).toString()),char(parent.getPath()))));
    end
    parent = parent.getParentFile();
end
folder = fullfile(base,char(java.util.UUID.randomUUID()));
assert(java.io.File(folder).mkdir());
end

function reject(call,expected)
try
    call();
catch err
    if strcmp(err.identifier,expected), return; end
    rethrow(err);
end
error('Simulation:NavTests:MissingError','Expected %s.',expected);
end
