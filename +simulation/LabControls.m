function [events,est,analysis]=LabControls(u,b,cursor)
%LABCONTROLS Build and check the entire schedule before reserving a branch.
mode=u.Mode.Value;phys=ismember(mode,{'Physical What-If','Combined Experiment'});
nav=ismember(mode,{'Navigation What-If','Combined Experiment'});
est=u.Estimator.Value;events=b.Events([]);analysis=struct();
t=b.Track.Time_s;
% Keep the recorded row for playback. Use its nominal tick for requests so
% an accumulated 7.999999999999874 s cannot exclude an 8.000 s fix.
% Never change recorded data or relax the estimator's <= origin predicate.
[offset,sample]=min(abs(t-cursor));assert(offset<=1e-8,'Choose a recorded sample.');
nominal=round(t(1)+(sample-1)*b.Config.Dt,8);
assert(abs(nominal-t(sample))<=1e-8,'Unexpected recording clock.');
cursor=nominal;bounds=simulation.LabTiming(u,b,sample);
assert(b.Eligible,'Playback only. Load a reproducible source to branch.');
assert(cursor>=3,'Initialization: choose 3 seconds or later.');
assert(bounds.Room,'Not enough flight remains for this mode. Move the timeline back.');
if ~isempty(bounds.Field)
    value=u.(bounds.Field).Value;
    assert(value>=bounds.Minimum && value<=bounds.Maximum, ...
        'Use a %s between %.4g and %.4g s at this time.',lower(bounds.Field),bounds.Minimum,bounds.Maximum);
end
if phys
    duration=u.Duration.Value;if strcmp(u.Shape.Value,'step'),duration=0;end
    events=simulation.Event(u.Kind.Value,cursor,u.Delta.Value,u.Shape.Value,duration);
    k=find(strcmp(simulation.Channels(),u.Kind.Value));
    if k<=4
        v=b.Track.U(sample,k)+u.Delta.Value;
        assert(v<=1 && v>=-(k<4),'The resulting command would be outside the normalized range.');
    end
end
if nav
    duration=u.Duration.Value;
    kind=u.Sensor.Value;value=u.Bias.Value;
    if endsWith(kind,'Loss'),value=1;end
    events(end+1)=simulation.Event(kind,cursor,value,'window',duration);
end
all=[reshape(b.Events,1,[]) reshape(events,1,[])];
if ~isempty(b.Events) && ~isempty(events)
    assert(cursor>=b.Events(end).Start,'Select the parent or move after the last inherited intervention.');
end
[~,ix]=simulation.Schedule(all,t,'');
if any(ix==0)
    assert(~strcmp(est,'None'),'Inherited sensor changes require EKF or UKF reconstruction.');
    simulation.NavEvents(all(ix==0),t,b.Config.Selector,b.Config.Seed,est);
end
if ~phys && ~nav
    h=u.Horizon.Value;
    assert(ismember(est,{'EKF','UKF'}),'Select a forward filter.');

    assert(isempty(b.Events) || cursor>=b.Events(end).Start,'Choose an origin after the inherited changes.');
    analysis=struct('Origin',cursor,'Horizon',h,'Filter',est,'Count',str2double(u.Trials.Value));
end
end
