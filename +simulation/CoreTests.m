function tests=CoreTests
%CORETESTS Run with runtests(which('simulation.CoreTests')). No frozen writes.
tests=functiontests(localfunctions);
end
function setupOnce(tc)
a=simulation.CreateExperiment('Run_001_20261213_205518',30);
tc.assertTrue(a.Eligible,jsonencode(a.Validation));tc.TestData.A=a;
fprintf('B12 ROOT %s replay %d rows max %.9g engine %.3f s\n',a.ID,a.Validation.Rows,max(a.Validation.MaxAbs),a.Engine.Seconds);
end
function testSource(tc)
a=tc.TestData.A;tc.verifyTrue(a.Config.Registered);tc.verifyEqual(a.Validation.Rows,numel(a.Track.Time_s));
tc.verifyError(@()simulation.CreateExperiment('Run_000_19990101_000000'),'Simulation:Source:Unknown');
end
function testReplay(tc)
a=tc.TestData.A;u=simulation.RunBranch(a.ID,[]);
tc.verifyEqual(u.Summary.Maximum_m,0);tc.verifyEqual(u.Track.U,a.Track.U);
fprintf('B12 NOOP %s max %.12g\n',u.ID,u.Summary.Maximum_m);
end
function testBranches(tc)
a=tc.TestData.A;e=simulation.Event('Aileron',20,.005,'window',2);b=simulation.RunBranch(a.ID,e);
d=simulation.RunBranch(b.ID,simulation.Event('WindE',24,1,'ramp',1));
w=simulation.RunBranch(a.ID,simulation.Event('WindE',20,1,'window',2));
tc.verifyEqual(b.Events,e);tc.verifyEqual(d.Events(1),e);tc.verifyEqual(d.Root,a.ID);tc.verifyEqual(d.Parent,b.ID);
tc.verifyEqual(d.Validation.MaxAbs,zeros(1,9));tc.verifyEqual(b.Validation.MaxAbs,zeros(1,9));
tc.verifyLessThanOrEqual(abs(b.Realized-20),.01000001);
for item={b,d,w}
    x=item{1};tc.verifyGreaterThan(x.Summary.Maximum_m,.01);
    fprintf('B12 %s %s max %.7g final %.7g realized %.8f wall %.3f\n',x.Type,x.ID,x.Summary.Maximum_m,x.Summary.Final_m,x.Realized(end),x.Seconds);
end
for x={b,w}
    u=x{1};k=find(u.Track.Time_s>=20,1);i=[k-1 k];
    % At a 10 ms step in this cruise case: <100 m/s, <20 m/s^2, <1 rad/s.
    step=[norm(diff(u.Track.P(i,:))),norm(diff(u.Track.V(i,:))),norm(diff(u.Track.Euler(i,:)))];
    tc.verifyLessThan(step,[1 .2 .01]);fprintf('B12 continuity m m/s rad %.7g %.7g %.7g\n',step);
end
q=simulation.RunBranch(a.ID,e);tc.verifyEqual(q.ID,b.ID);q=simulation.LoadExperiment(d.ID);tc.verifyEqual(q.Track,d.Track);
y=simulation.GetSimulationExport(d.ID);tc.verifyEqual(y.Schema,'MAJOR.Simulation/1.0');tc.verifyEqual(y.Baseline.P,a.Track.P);tc.verifyEqual(y.Selected.P,d.Track.P);
end
function testCoordinates(tc)
a=tc.TestData.A.Track;z=a;z.P=a.P+[3 4 -12];z.Q=-a.Q;a.V(1,1:2)=0;
d=simulation.CompareTrajectories(a,z);
tc.verifyEqual(d.Final,13,'AbsTol',1e-10);tc.verifyEqual(d.Horizontal(1),5);tc.verifyEqual(d.Altitude(1),12);
tc.verifyEqual(max(d.Attitude_rad),0);tc.verifyTrue(isnan(d.Along(1)) && isnan(d.Cross(1)));
tc.verifyEqual(a.P(1,:),[0 0 0],'AbsTol',1e-9);
tc.verifyEqual(vecnorm(tc.TestData.A.Track.V,2,2),vecnorm(tc.TestData.A.G.VelocityBody_mps,2,2),'AbsTol',1e-9);
end
function testSensitivity(tc)
c=tc.TestData.A.Config;c.End=25;e=simulation.Event('Aileron',20,.005,'window',2);
[~,u]=simulation.Flight(c,[]);[~,a]=simulation.Flight(c,e);c.Dt=.005;
[~,v]=simulation.Flight(c,[]);[~,b]=simulation.Flight(c,e);d=simulation.CompareTrajectories(a,b);
err=norm(a.P(end,:)-u.P(end,:)-b.P(end,:)+v.P(end,:));
fprintf('B12 grid aligned %d end %.8f max %.6g effect error %.6g\n',numel(d.Time_s),d.EndTime,d.Maximum,err);
% One metre = < one fiftieth second of cruise. Require 2 cm for differential response.
tc.verifyEqual(numel(d.Time_s),numel(a.Time_s));tc.verifyLessThan(err,.02);
% Keep original all-span criterion as an explicit limitation, not a waiver.
fprintf('B12 native trim all-span <1m: %d; peak t=%.6f\n',d.Maximum<1,d.PeakTime);
tc.verifyLessThan(d.Maximum,1,'Native full-span sensitivity includes the strict trim transition.');
tc.verifyLessThan(max(d.Separation(d.Time_s>=3)),1);
% Isolate numerical integration from different discrete trim switching instants.
c.Registered=false;c.MeshTest=true;c.Dt=.01;[~,a]=simulation.Flight(c,e);
c.Dt=.005;[~,b]=simulation.Flight(c,e);sync=simulation.CompareTrajectories(a,b);
fprintf('B12 matched trim all-span max %.6g\n',sync.Maximum);tc.verifyLessThan(sync.Maximum,1);
end
function testPreview(tc)
a=tc.TestData.A;m=simulation.LocalResponse(a.ID,'Aileron',20,5);
for v=[-.00075 .00075]
    tic;p=simulation.Preview(m,v);elapsed=toc;
    [~,z]=simulation.Flight(a.Config,simulation.Event('Aileron',20,v));y=interp1(z.Time_s,z.P,m.Time_s);
    err=max(vecnorm(y-p,2,2));r=max(vecnorm(y-m.Nominal,2,2));
    fprintf('B12 LTV %.5g change %.6g error %.6g response %.6g preview %.6g s\n',v,m.RelativeChange,err,r,elapsed);
    tc.verifyLessThan(err,.1*r); % local illustration: less than 10 percent of peak response
end
end
function testScenarios(tc)
for k=1:7
    s=flightscenario.ScenarioConfig(k);tl=flightscenario.BuildScenarioTimeline(s);
    [g,t,m]=simulation.Flight(struct('Selector',k,'End',min(300,tl.Time_s(end)),'Dt',tl.SampleTime_s),[]);
    tc.verifyTrue(all(isfinite([t.P t.V t.Euler t.Airspeed]),'all'));tc.verifyGreaterThan(g.SampleCount,1);
    fprintf('B12 S%d n%d dt %.5g end %.5g maxTAS %.6g engine %.4g\n',k,g.SampleCount,g.SampleTime_s,t.Time_s(end),max(t.Airspeed),m.Seconds);
end
end
function testFailures(tc)
a=tc.TestData.A;tc.verifyError(@()simulation.SafePath('store','..'),'Simulation:Path:Unsafe');
tc.verifyError(@()simulation.LoadExperiment('B12_00000000-0000-0000-0000-000000000000'),'Simulation:Load:Incomplete');
tc.verifyError(@()simulation.RunBranch(a.ID,simulation.Event('Autopilot',5,1)),'Simulation:Event:Unsupported');
tc.verifyError(@()simulation.RunBranch(a.ID,simulation.Event('Throttle',5,2)),'Simulation:Event:Range');
e=[simulation.Event('Aileron',20,.002,'window',2) simulation.Event('Aileron',21,.002)];
tc.verifyError(@()simulation.RunBranch(a.ID,e),'Simulation:Event:Range');
tc.verifyError(@()simulation.RunBranch(a.ID,fliplr(e)),'Simulation:Event:Time');
% Force a post-reservation scheduling error, not a synthetic success artifact.
failed=failedDirs();
tc.verifyError(@()simulation.RunBranch(a.ID,[], ...
    'None',struct('Origin',31,'Filter','EKF','Horizon',1,'Count',0)),'Simulation:Prediction:Span');
after=failedDirs();
new=setdiff(after,failed);tc.assertEqual(numel(new),1);
m=jsondecode(fileread(fullfile(new{1},'Failed.json')));
tc.verifyError(@()simulation.LoadExperiment(m.ID),'Simulation:Load:Incomplete');
z=a.Track;z.P(2,1)=10;tc.verifyError(@()simulation.CheckReplay(a.Track,z,10),'Simulation:Replay:Mismatch');
end
function testGUI(tc)
u=simulation.RunSimulationGUI('off');clean=onCleanup(@()delete(u.Figure));
u.Source.Value=tc.TestData.A.Config.RunID;u.Load();u.Seek(19);u.Play();pause(.6);u.Pause();v=u.Current();
tc.assertGreaterThan(v.Cursor,19);u.Seek(20);u.Compute();w=u.Current();tc.assertEqual(w.Parent,v.ID,u.Status.Text);
tc.verifyGreaterThanOrEqual(numel(findobj(u.Axes,'Type','line')),2);tc.verifyNotEmpty(u.Tree.Children(1).Children);
drawnow;timer=tic;u.Play();pause(3);u.Pause();elapsed=toc(timer);z=u.Current();tc.verifyGreaterThan(z.Cursor,20);
fprintf('B12 playback %.2f timer updates/s (offscreen)\n',(z.PlaybackFrames-w.PlaybackFrames)/elapsed);
u.Select(v.ID);q=u.Current();tc.verifyEqual(q.ID,v.ID);
fprintf('B12 GUI paused %.5g resumed %.5g child %s\n',v.Cursor,z.Cursor,w.ID);
end
function testLauncher(tc)
z=RunFullPipeline(struct('Operation','LaunchSimulationGUI'));tc.assertEqual(z.Status,'Completed');delete(z.App.Figure);
end
function p=failedDirs()
% Failed reservations in either storage layout: legacy UUID or named folder.
root=simulation.SafePath('store');p={};
d=[dir(fullfile(root,'B12_*'));dir(fullfile(root,'*'));dir(fullfile(root,'*','*'))];
for i=find([d.isdir])
    name=d(i).name;
    if startsWith(name,'.'),continue;end
    if isfile(fullfile(d(i).folder,name,'Failed.json'))
        p{end+1}=fullfile(d(i).folder,name); %#ok<AGROW>
    end
end
p=unique(p(:))';
end
