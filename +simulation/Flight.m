function [G,T,meta]=Flight(c,events)
%FLIGHT Rebuild the frozen scenario in an isolated JSBSim process. Never invoke
% BuildJSBSimRun or RunJSBSim: their output paths are shared/protected.
w=simulation.Workspace(); j=simulation.SafePath('model');
s=flightscenario.ScenarioConfig(c.Selector); tl=flightscenario.BuildScenarioTimeline(s);
validateattributes(c.End,{'double'},{'scalar','finite','>',0,'<=',min(300,tl.Time_s(end))});
probe=isfield(c,'Refinement');
if probe
    assert(~c.Registered && c.Selector==1 && c.End==25 && ...
        ismember(c.Refinement,{'native','controlled'}) && ismember(c.Dt,[.01 .005 .0025]), ...
        'Simulation:Flight:Probe','Synthetic 25 s cruise diagnostic only.');
else
    assert(ismember(c.Dt,[0.005 0.01]),'Simulation:Flight:Step','Unsupported integration step.');
end
env=simulation.SafePath('model','JSBSim.exe');
assert(isfile(env),'Simulation:Flight:Executable','JSBSim executable missing.');
for sub={'aircraft/c172p','engine','systems'}
    parts=strsplit(sub{1},'/');
    from=simulation.SafePath('model',parts{:}); to=fullfile(w,sub{1});
    a=dir(fullfile(from,'**','*'));
    for i=1:numel(a)
        f=fullfile(a(i).folder,a(i).name);
        if ~ismember(a(i).name,{'.','..'})
            attr=System.IO.File.GetAttributes(f);
            assert(~attr.HasFlag(System.IO.FileAttributes.ReparsePoint),'Simulation:Flight:Link','Unsafe model link.');
        end
    end
    assert(copyfile(from,to),'Simulation:Flight:Model','Cannot stage aircraft.');
end
q=struct('Aircraft','c172p','Duration_s',c.End,'SampleTime_s',0.005, ...
    'InitFile',fullfile(w,'Init.xml'),'ScriptFile',fullfile(w,'Template.xml'), ...
    'OutputFile',fullfile(w,'Definition.xml'),'TelemetryFile',fullfile(w,'Telemetry.csv'));
tl.SampleTime_s=c.Dt;
if probe,q.SampleTime_s=c.Dt;end % capture every integrator tick, including 400 Hz
groundtruthtelemetry.BuildJSBSimInitialization(q,s);
groundtruthtelemetry.BuildJSBSimScript(q,s,tl);
groundtruthtelemetry.BuildJSBSimOutput(q);
x=fileread(q.ScriptFile); y=fileread(q.OutputFile);
% Paired mesh-refinement experiment ONLY. A strict >2 predicate switches
% on different ticks when accumulated binary times straddle 2 s.
if isfield(c,'MeshTest') && c.MeshTest
    assert(~c.Registered && c.Selector==1 && contains(x,'simulation/sim-time-sec gt 2 </condition>'), ...
        'Simulation:Flight:Mesh','Matched trim is restricted to synthetic S1 tests.');
    x=strrep(x,'simulation/sim-time-sec gt 2 </condition>', ...
        'simulation/sim-time-sec ge 1.9975 </condition>');
end
[extra,idx]=simulation.Schedule(events,(0:c.Dt:c.End)',x);
x=strrep(x,'</run>',[extra '</run>']);
if probe
    % Record script evaluation time, independently of the telemetry clock.
    if strcmp(c.Refinement,'controlled')
        % Midpoint between target and preceding tick of the finest grid.
        % Every coarser mesh must fire on that same physical tick.
        x=strrep(x,'sim-time-sec gt 2 ','sim-time-sec ge 1.99875 ');
        x=strrep(x,'sim-time-sec ge 0.01 ','sim-time-sec ge 0.00875 ');
        x=strrep(x,'sim-time-sec ge 20 ','sim-time-sec ge 19.99875 ');
        x=strrep(x,'sim-time-sec ge 22 ','sim-time-sec ge 21.99875 ');
    end
    x=strrep(x,'</event>','<notify><property>simulation/sim-time-sec</property></notify></event>');
end
write(fullfile(w,'Script.xml'),x);
[~,props,scale]=simulation.Channels(); props{end+1}='velocities/vtrue-fps';
for k=1:numel(props)
    tag=['<property>' props{k} '</property>'];
    if ~contains(y,tag), y=strrep(y,'</output>',[tag '</output>']); end
end
write(fullfile(w,'Output.xml'),y);
root=strrep(w,'\','/');
args={fullfile(j,'JSBSim.exe'),['--root=' root],['--script=' root '/Script.xml'], ...
    ['--logdirectivefile=' root '/Output.xml'],'--outputlogfile=Telemetry.csv'};
pb=java.lang.ProcessBuilder(java.util.ArrayList(java.util.Arrays.asList(stringArray(args))));
pb.directory(java.io.File(w)); pb.redirectErrorStream(true); pb.redirectOutput(java.io.File(fullfile(w,'engine.txt')));
clock=tic; proc=pb.start();
if ~proc.waitFor(120,java.util.concurrent.TimeUnit.SECONDS)
    proc.destroyForcibly();error('Simulation:Flight:Timeout','JSBSim timeout in %s',w);
end
meta.Seconds=toc(clock);meta.Work=w;
assert(proc.exitValue()==0 && isfile(q.TelemetryFile),'Simulation:Flight:Engine','JSBSim failed; see %s',w);
[G,X]=groundtruthtelemetry.ConvertGroundTruthState(q.TelemetryFile);
[G,term]=groundtruthtelemetry.DetectTermination(G,X,s); G.Termination=term;
assert(G.Time_s(end)>=c.End-c.Dt || isfinite(term.ImpactTime_s),'Simulation:Flight:Partial','Unexpected early stop.');
% JSBSim can emit one step past the requested end. Keep actual in-span rows only.
n=find(G.Time_s<=c.End+1e-8,1,'last'); G.SampleCount=n;
for f={'Time_s','VelocityBody_mps','Euler_rad','AngularRateBody_radps','AirDensity_kgpm3'}
    G.(f{1})=G.(f{1})(1:n,:);
end
for f=fieldnames(G.Position)', G.Position.(f{1})=G.Position.(f{1})(1:n,:); end
groundtruthtelemetry.ValidateGroundTruthTelemetry(G);
assert(all(abs(diff(G.Time_s)-c.Dt)<1e-8),'Simulation:Flight:Clock','Unexpected sampling interval.');
T=simulation.Track(G);
f=fopen(q.TelemetryFile); clean=onCleanup(@() fclose(f));
h=erase(strtrim(split(string(fgetl(f)),',')),["/fdm/jsbsim/",string('"')]);
[ok,ix]=ismember(string(props),h); assert(all(ok),'Simulation:Flight:Property','Missing JSBSim output.');
a=readmatrix(q.TelemetryFile,'NumHeaderLines',1); u=a(1:n,ix).*[scale 0.3048];
assert(all(isfinite(u),'all'),'Simulation:Flight:Finite','Nonfinite simulator output.');
T.U=u(:,1:7);T.Airspeed=u(:,8);meta.Physical=idx;
if any(idx)
    m=T.Time_s>=3;
    assert(all(abs(T.U(m,1:4))<=1+1e-9,'all') && all(T.U(m,4)>=-1e-9), ...
        'Simulation:Flight:Limits','Normalized control outside aircraft limits.');
    assert(all(X.AltitudeAGL_m(1:n-1)>1.5),'Simulation:Flight:Ground','Unscheduled ground contact.');
end
end
function write(p,x)
f=fopen(p,'wb'); assert(f>=0);c=onCleanup(@() fclose(f));b=unicode2native(x,'UTF-8');assert(fwrite(f,b)==numel(b));
end
function a=stringArray(args)
a=javaArray('java.lang.String',numel(args));
for k=1:numel(args), a(k)=java.lang.String(args{k}); end
end
