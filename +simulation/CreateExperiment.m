function b=CreateExperiment(source,span,seed,provenance,corruption)
%CREATEEXPERIMENT Registered RunID or fresh numeric scenario. Optional duration in s.
% Optional corruption: effective Block 8 measurement-corruption record
% (SensorSimulationConfig severity percent). Absent = not recorded.
if nargin<2,span=[];end
if nargin<3,seed=[];end
if nargin<4,provenance='user';end
if nargin<5,corruption=[];end
registered=~isnumeric(source); recorded=[]; seedSource='Explicit synthetic sensor seed';
if registered
    id=char(source); r=jsondecode(fileread(simulation.SafePath('read','RunRegistry.json')));
    k=find(strcmp({r.Runs.RunID},id) & strcmp({r.Runs.Status},'REGISTERED'));
    assert(isscalar(k),'Simulation:Source:Unknown','Not a unique registered run.');
    entry=r.Runs(k); selector=entry.ScenarioSelector;
    assert(strcmpi(char(java.io.File(entry.FinalRunDirectory).getCanonicalPath()),simulation.SafePath('read','Runs',id)), ...
        'Simulation:Source:Path','Run directory disagrees with registry.');
    m=jsondecode(fileread(simulation.SafePath('read','Runs',id,'RunMetadata.json')));
    assert(strcmp(m.Run.RunID,id) && m.Scenario.Selector==selector,'Simulation:Source:Identity','Source metadata mismatch.');
    if isempty(seed) && isfield(m,'GenerationConfig') && isfield(m.GenerationConfig,'RNG')
        seed=m.GenerationConfig.RNG.NoiseSeed; seedSource='GenerationConfig.RNG.NoiseSeed; sensors regenerated';
    end
    f=simulation.SafePath('read','Runs',id,'GroundTruth','GroundTruthTelemetry.mat');
    info=whos('-file',f,'GroundTruth');assert(isscalar(info) && strcmp(info.class,'struct'),'Simulation:Source:Schema','Invalid ground truth.');
    z=load(f,'GroundTruth');recorded=z.GroundTruth;groundtruthtelemetry.ValidateGroundTruthTelemetry(recorded);
else
    selector=source;validateattributes(selector,{'double'},{'scalar','integer','>=',1,'<=',7});
    id=sprintf('Run_%03d_20000101_000000',selector);
end
s=flightscenario.ScenarioConfig(selector);tl=flightscenario.BuildScenarioTimeline(s);
cap=min(tl.Time_s(end),300); dt=tl.SampleTime_s;
if registered
    cap=min(cap,recorded.Time_s(end));
    xml=fileread(simulation.SafePath('read','Runs',id,'Block7','Script.xml'));
    token=regexp(xml,'<run\s[^>]*dt="([0-9.eE+-]+)"','tokens','once');
    if isempty(token),dt=nan;else,dt=str2double(token{1});end
    if abs(dt-recorded.SampleTime_s)>1e-8,dt=nan;end
end
if isempty(span),span=cap;end
validateattributes(span,{'double'},{'scalar','finite','>=',5,'<=',cap});
if isempty(seed),seed=22;end
validateattributes(seed,{'numeric'},{'scalar','integer','positive','<=',2^32-1});
c=struct('Selector',selector,'Scenario',s.Name,'Registered',registered,'RunID',id,'End',span, ...
    'Dt',dt,'Seed',seed,'SeedSource',seedSource,'Aircraft','c172p','Engine','JSBSim 1.3.1');
if ~isempty(corruption)
    c.Corruption=corruption;
end
b.Config=c;b.Parent='';b.Type='Baseline'; b.Fingerprint=simulation.Fingerprint(c);
b.Key=simulation.Digest(['root:' b.Fingerprint]);b.Events=struct('Kind',{},'Start',{},'Value',{},'Shape',{},'Duration',{});
b.Added=b.Events;b.Selection='None';b.Analysis=struct();b.Navigation=[];b.Forecast=[];b.MC=[];
b.Assumptions='Open loop; synthetic sensors regenerated; navigation <10 m/s, low latitude, <=300 s only; no exact restart.';
a=simulation.DiscoverExperiments();
if ~isempty(a)
    q=find(strcmp({a.Key},b.Key) & [a.Eligible],1);
    if ~isempty(q),b=simulation.LoadExperiment(a(q).ID);return;end
end
b.Provenance=provenance;
b=simulation.Publish(b,@(x) baseline(x,recorded));
end
function b=baseline(b,g)
b.Realized=[];b.Summary=struct();b.Eligible=true;
try
    [b.G,b.Track,b.Engine]=simulation.Flight(b.Config,[]);
    if isempty(g)
        b.Validation=struct('Generated',true);
    else
        a=simulation.Track(g); b.Validation=simulation.CheckReplay(a,b.Track,b.Config.End+1e-8);
        b.Validation.ExcludedAfterEnd=nnz(a.Time_s>b.Config.End+1e-8);
    end
catch ex
    if isempty(g),rethrow(ex);end
    b.Eligible=false;b.G=g;b.Track=simulation.Track(g);
    % Consistent track for the requested span: every row-oriented field
    % (positions, velocities, attitudes, controls) is masked together, and the
    % full recorded source history is kept explicit in Validation.
    t=b.Track.Time_s;keep=t<=b.Config.End+1e-8;
    fns=fieldnames(b.Track);
    for i=1:numel(fns)
        v=b.Track.(fns{i});
        if isnumeric(v) && ~isscalar(v) && size(v,1)==numel(t),b.Track.(fns{i})=v(keep,:);end
    end
    b.Validation=struct('PlaybackOnly',ex.message,'SourceHistoryEnd_s',t(end), ...
        'RequestedSpan_s',b.Config.End,'TrackEnd_s',b.Track.Time_s(end));
end
end
