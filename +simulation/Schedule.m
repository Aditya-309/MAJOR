function [xml,idx]=Schedule(events,t,script)
%SCHEDULE Compile one-shot JSBSim deltas, retaining the source events.
[names,properties,scale]=simulation.Channels();
xml=''; idx=zeros(size(events)); last=-inf(1,numel(names));
% The supported clocks are exact decimal grids. Accumulated timestamps can
% otherwise reject a four-tick duration as shorter than 4*median(diff(t)).
dt=round(median(diff(t)),8);
latest=round(t(end)-3*dt,8);
for i=1:numel(events)
    e=events(i);
    for v={e.Start,e.Value,e.Duration}
        validateattributes(v{1},{'double'},{'scalar','real','finite'});
    end
    assert(e.Start>=0 && e.Duration>=0 && e.Start+e.Duration<t(end) && ...
        (i==1 || e.Start>=events(i-1).Start),'Simulation:Event:Time','Events must be ordered inside the flight.');
    k=find(strcmp(e.Kind,names));
    if isempty(k)
        assert(ismember(e.Kind,{'GNSSLoss','GNSSIntermittent','IMU','Magnetometer', ...
            'GNSSPositionLoss','GNSSVelocityLoss','GNSSCorruption'}) && ...
            strcmp(e.Shape,'window') && e.Duration>0,'Simulation:Event:Unsupported','Unsupported event or sensor window.');
        continue
    end
    idx(i)=k;
    assert(e.Start>=3 && e.Start>=last(k)+4*dt && e.Start+e.Duration<=latest+eps(latest) && ismember(e.Shape,{'step','ramp','window'}) && ...
        ((strcmp(e.Shape,'step') && e.Duration==0) || (~strcmp(e.Shape,'step') && e.Duration>=4*dt)) ...
        && abs(e.Value)>0 && abs(e.Value)<=[0.1 0.1 0.1 0.25 5 5 5]*double((1:7)==k)', ...
        'Simulation:Event:Range','Check trim (>=3 s), delta, duration or overlapping event.');
    last(k)=e.Start+e.Duration;
    % A persistent scenario writer would mask a one-shot delta. Fail closed.
    blocks=regexp(script,'<event [^>]*continuous="true"[^>]*>.*?</event>','match');
    assert(~any(contains(blocks,properties{k})),'Simulation:Event:Conflict','Channel already driven by a continuous scenario event.');
    action='';
    if strcmp(e.Shape,'ramp'), action=sprintf(' action="FG_RAMP" tc="%.17g"',e.Duration); end
    xml=[xml emit(i,'on',properties{k},e.Start,e.Value/scale(k),action)];
    if strcmp(e.Shape,'window')
        xml=[xml emit(i,'off',properties{k},last(k),-e.Value/scale(k),'')];
    end
end
end
function x=emit(i,name,p,t,v,action)
x=sprintf(['<event name="B12_%d_%s"><condition> simulation/sim-time-sec ge %.17g </condition>' ...
    '<set name="%s" type="FG_DELTA" value="%.17g"%s/></event>\n'],i,name,t,p,v,action);
end
