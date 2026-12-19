function m=PhysicalEnsemble(c,events,a)
%PHYSICALENSEMBLE Matched nonlinear JSBSim responses. User specifies uniform
% half-widths for a persistent wind step and fractional command gain error.
validateattributes(a.Count,{'double'},{'scalar','integer','>=',2,'finite'});
validateattributes(a.WindHalfWidth,{'double'},{'scalar','positive','finite','<=',5});
validateattributes(a.GainHalfWidth,{'double'},{'scalar','positive','finite','<',1});
assert(c.Selector==1 && numel(events)==1 && ismember(events.Kind,{'Aileron','Elevator','Rudder','Throttle'}), ...
    'Simulation:Ensemble:Scope','Matched physical ensemble requires one manual cruise control event.');
N=a.Count;draws=zeros(N,2);reasons=strings(N,1);t=(0:.1:c.End)';
if t(end)<c.End-1e-8,t(end+1)=c.End;end
paths=nan(numel(t),3,N);base=paths;
for k=1:N
    stream=RandStream('Threefry','Seed',c.Seed);stream.Substream=k;
    draws(k,:)=(2*rand(stream,1,2)-1).*[a.WindHalfWidth a.GainHalfWidth];
    wind=simulation.Event('WindE',events.Start,draws(k,1));alt=events;alt.Value=alt.Value*(1+draws(k,2));
    try
        [~,r]=simulation.Flight(c,wind);[~,s]=simulation.Flight(c,[wind alt]);
        simulation.CheckReplay(r,s,events.Start);
        assert(isequal(r.Time_s,s.Time_s) && max(abs(r.U(:,6)-s.U(:,6)))<1e-8,'Simulation:Ensemble:Pair','Wind mismatch.');
        [ok,ix]=ismember(round(t,8),round(r.Time_s,8));assert(all(ok),'Simulation:Ensemble:Time','Missing trial times.');
        base(:,:,k)=r.P(ix,:);paths(:,:,k)=s.P(ix,:);
    catch ex
        reasons(k)=string(ex.identifier)+": "+string(ex.message);
    end
end
m.Time_s=t;m.Seed=c.Seed;m.Draws=draws;m.Failures=reasons;m.Attempted=N;m.Valid=nnz(reasons=="");
m.Paths=paths;m.Reference=base;m.Label='Conditional simulation only; uniform wind (m/s) and fractional gain; no sensor variation';
if m.Valid~=N
    m.Inference='Withheld: incomplete pairs';return
end
m.Mean=mean(paths,3);m.Median=median(paths,3);m.Std=std(paths,0,3);
m.Lower=prctile(paths,2.5,3);m.Upper=prctile(paths,97.5,3);
m.Effects=reshape(paths(end,:,:)-base(end,:,:),3,N)';m.EffectCov=cov(m.Effects);
m.MeanEffect=mean(m.Effects,1);margin=tinv(.975,N-1)*std(m.Effects,0,1)/sqrt(N);
m.MeanCI=[m.MeanEffect-margin;m.MeanEffect+margin];m.RunningMean=cumsum(m.Effects,1)./(1:N)';
[m.ProbEastPositive,m.ProbabilityCI]=binofit(nnz(m.Effects(:,2)>0),N);
m.Sensitivity=corr(draws,m.Effects);m.Inference='Per-axis approximate t intervals; exact binomial interval; prediction bands pointwise';
end
