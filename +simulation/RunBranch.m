function b=RunBranch(parent,added,selection,analysis,provenance)
%RUNBRANCH Immutable child. Empty added means a fresh no-op replay.
if nargin<3,selection='None';end
if nargin<4,analysis=struct();end
if nargin<5,provenance='user';end
a=simulation.LoadExperiment(parent);
w=simulation.Registry('where',parent);
assert(~strcmp(w.Scope,'archive'),'Simulation:Branch:Archive', ...
    ['This experiment lives in the read-only archive. Archived experiments can be played back and ' ...
    'analysed, but never used for new computation. Load the source flight as a fresh experiment instead.']);
assert(a.Eligible,'Simulation:Branch:Playback','Playback only; generate a new baseline.');
assert(ismember(selection,{'None','EKF','UKF','Both'}),'Simulation:Branch:Estimator','Choose None, EKF, UKF or Both.');
b=a;b.Parent=a.ID;b.Selection=char(selection);b.Analysis=analysis;b.Provenance=provenance;
if isempty(added),added=a.Events([]);end
b.Added=reshape(added,1,[]); b.Events=[reshape(a.Events,1,[]) b.Added];
[~,ix]=simulation.Schedule(b.Events,a.Track.Time_s,'');
if any(ix==0),assert(~strcmp(selection,'None'),'Simulation:Branch:Navigation','Sensor interventions require estimation.');end
b.Type='Replay';
if any(ix),b.Type='Physical';end
if any(ix==0),b.Type='Navigation';if any(ix),b.Type='Combined';end;end
key=simulation.Fingerprint(b.Config);
if ~strcmp(key,a.Fingerprint)
    if isfield(a,'FingerprintKind') && strcmp(a.FingerprintKind,'scientific-1')
        % Strict check first; only an explicit, evidence-backed equivalence
        % entry (bound to this exact current key) permits computation.
        eq=simulation.VerifiedEquivalent();
        ok=false;
        for i=1:numel(eq)
            ok=ok || (strcmp(a.Fingerprint,eq(i).OldKey) && strcmp(key,eq(i).NewKey));
        end
        if ~ok
            error('Simulation:Branch:Stale','Source or software changed. Reload the source as a new experiment.');
        end
        % Verified equivalent predecessor code state: allowed. The parent's
        % manifest keeps its original fingerprint and results untouched.
        b.FingerprintNote=['Computed under the current code state from a verified-equivalent ' ...
            'predecessor fingerprint; parent fingerprint preserved in provenance.'];
    else
        error('Simulation:Branch:PlaybackOnly',['This experiment predates scientific provenance separation. ' ...
            'Its recorded flight can be played back and analysed, but a branch computed from it would be ' ...
            'scientifically unverified. Load the source flight as a fresh experiment to compute a new alternative.']);
    end
end
b.ParentFingerprint=a.Fingerprint;b.Fingerprint=key;
b.Key=simulation.Digest(jsonencode({key,parent,added,selection,analysis}));
all=simulation.DiscoverExperiments();k=find(strcmp({all.Key},b.Key),1);
if ~isempty(k),b=simulation.LoadExperiment(all(k).ID);return;end
b=simulation.Publish(b,@(x) compute(x,a,ix));
end
function b=compute(b,a,ix)
c=b.Config;phys=b.Events(ix>0);sensor=b.Events(ix==0);
[b.G,b.Track,b.Engine]=simulation.Flight(c,phys);
t=b.Track.Time_s; limit=inf;new=ix(numel(a.Events)+1:end);
if any(new),limit=min([b.Added(new>0).Start]);end
b.Validation=simulation.CheckReplay(a.Track,b.Track,limit);
b.Realized=a.Realized;
for i=1:numel(new)
    e=b.Added(i); k=new(i);
    if k==0, b.Realized(end+1)=nan;continue;end
    [times,ia,ib]=intersect(a.Track.Time_s,t);
    delta=b.Track.U(ib,k)-a.Track.U(ia,k);
    prev=delta(find(times<e.Start,1,'last'));
    first=find(times>=e.Start & abs(delta-prev)>1e-10,1);
    assert(~isempty(first) && times(first)-e.Start<=3*c.Dt+1e-8, ...
        'Simulation:Branch:Missed','Command was not observed on time.');
    b.Realized(end+1)=times(first);
    target=e.Start+strcmp(e.Shape,'ramp')*e.Duration;
    q=find(times>=target-1e-9 & times<=target+3*c.Dt+1e-9);
    assert(any(abs(delta(q)-prev-e.Value)<1e-7),'Simulation:Branch:Amplitude','Command magnitude not realized.');
    if strcmp(e.Shape,'window')
        q=find(times>=e.Start+e.Duration-1e-9 & times<=e.Start+e.Duration+3*c.Dt+1e-9);
        assert(any(abs(delta(q)-prev)<1e-7),'Simulation:Branch:Window','Window did not restore command.');
    end
end
m=simulation.CompareTrajectories(a.Track,b.Track);
b.Summary=struct('Maximum_m',m.Maximum,'Peak_s',m.PeakTime,'Final_m',m.Final,'End_s',m.EndTime, ...
    'FinalHorizontal_m',m.Horizontal(end),'FinalAltitude_m',m.Altitude(end));
b.Navigation=[];b.Forecast=[];b.MC=[];
if ~strcmp(b.Selection,'None')
    work=simulation.Workspace();
    cor=[];if isfield(c,'Corruption'),cor=c.Corruption;end
    b.Navigation=simulation.Navigate(b.G,c.Selector,c.RunID,c.Seed,sensor,b.Selection,work,cor);
    b.Navigation.MeasurementWorkspace=work;
    % Keep the actual degraded input streams with the durable branch. The
    % local workspace path is diagnostic only; it is not a load dependency.
    streams=fullfile(work,'production','Runs',c.RunID,'RealisticSensorTelemetry');
    for name={'GNSS','IMU','Magnetometer','AirData'}
        file=fullfile(streams,[name{1} '.csv']);
        meta=dir(file);
        f=fopen(file,'rb');
        assert(f>=0 && isscalar(meta) && meta.bytes>0,'Simulation:Branch:Measurements','Missing generated sensor stream.');
        closer=onCleanup(@() fclose(f));
        [bytes,n]=fread(f,meta.bytes,'*uint8');
        assert(n==meta.bytes && isempty(ferror(f)),'Simulation:Branch:Read','Incomplete %s stream.',name{1});
        b.Navigation.Measurements.(name{1})=bytes;
        clear closer
    end
    indices=find(ix==0);
    for j=1:numel(indices)
        row=b.Navigation.Schedule.Events(j);
        assert(row.RowsAffected>0 && isfinite(row.RealizedWindow_s(1)), ...
            'Simulation:Branch:SensorClock','No measurement samples in the requested window.');
        b.Realized(indices(j))=row.RealizedWindow_s(1);
    end
end
if isfield(b.Analysis,'Origin')
    b=simulation.ForecastBranch(b);
elseif isfield(b.Analysis,'WindHalfWidth')
    assert(isempty(sensor),'Simulation:Ensemble:Scope','Use a physical branch without sensor events.');
    b.MC=simulation.PhysicalEnsemble(c,phys,b.Analysis);
    b.Validation.ValidTrials=b.MC.Valid;b.Validation.Attempted=b.MC.Attempted;
    assert(b.MC.Valid==b.MC.Attempted,'Simulation:Ensemble:Failed','Incomplete paired trials: %s',strjoin(unique(b.MC.Failures),'; '));
end
end
