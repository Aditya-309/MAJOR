function model=LocalResponse(id,kind,origin,horizon)
%LOCALRESPONSE Reduced LTV step-response map, not an aircraft state restart.
% Off-line identification about a known simulated input history. See BLOCK_12.
b=simulation.LoadExperiment(id);c=b.Config;
assert(b.Eligible && c.Selector==1 && c.Dt==.01 && isempty(b.Events) && origin>=5 && horizon>0 && ...
    horizon<=5 && origin+horizon<=c.End,'Simulation:Preview:Range','Use a clean cruise root and <=5 s.');
names=simulation.Channels();k=find(strcmp(kind,names));
assert(strcmp(kind,'Aileron') && origin==20 && horizon==5,'Simulation:Preview:Input','Validated cruise step only: aileron at 20 s for a 5 s preview.');
scale=[0.002 0 0 0 0 0.2 0]; h=scale(k); c.End=origin+horizon;
i=b.Track.Time_s>=origin & b.Track.Time_s<=c.End+1e-8;
model.Time_s=b.Track.Time_s(i);model.Nominal=b.Track.P(i,:);
assert(numel(model.Time_s)>1,'Simulation:Preview:Clock','Too few forecast samples.');
for j=1:2
    step=h/j;
    [~,p]=simulation.Flight(c,simulation.Event(kind,origin,step));
    [~,m]=simulation.Flight(c,simulation.Event(kind,origin,-step));
    q=p.Time_s>=origin;
    assert(isequal(model.Time_s,p.Time_s(q),m.Time_s(q)),'Simulation:Preview:Alignment','Grid mismatch.');
    D=(p.P(q,:)-m.P(q,:))/(2*step);
    if j==1,coarse=D;end
end
model.RelativeChange=norm(D-coarse,'fro')/max(norm(D,'fro'),eps);
model.Gain=norm(D,'fro');
assert(model.RelativeChange<=0.03 && model.Gain>1e-6,'Simulation:Preview:Condition','Step derivative not resolved.');
% delta p(k+1)=delta p(k)+B(k)*delta command, for one persistent step.
model.B=diff([zeros(1,3);D]);model.MaxDelta=h/2;model.Kind=kind;
model.Reference=id;model.Label='Approximate local physical step response, not causal';
end
