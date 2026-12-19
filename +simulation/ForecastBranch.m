function b=ForecastBranch(b)
%FORECASTBRANCH Pass only the prefix to prediction. Score against truth afterwards.
a=b.Analysis;
assert(a.Origin>=0 && a.Origin+a.Horizon<=b.Track.Time_s(end)+1e-8, ...
    'Simulation:Prediction:Span','Forecast must fit within the computed flight.');
validateattributes(a.Count,{'double'},{'scalar','finite','integer','nonnegative'});
assert(ismember(a.Filter,{'EKF','UKF'}) && ~isempty(b.Navigation),'Simulation:Prediction:Source','Select a forward estimator.');
s=b.Navigation.(a.Filter);i=find(s.Time_s<=a.Origin,1,'last');
assert(~isempty(i) && ~strcmp(s.Status,'NotExecuted'),'Simulation:Prediction:Origin','No causal estimate.');
x=struct('Time_s',s.Time_s(1:i),'State',s.State(1:i,:), ...
    'CovDiag',s.CovDiag(1:i,:),'CovFull',[],'Status',s.Status);
if ~isempty(s.CovFull),x.CovFull=s.CovFull(1:i,:);end
% Propagate the authoritative validity and degradation flags the estimator
% recorded, so RunPrediction sees them. When per-sample flags are absent, the
% recorded navigation-mode timeline is authoritative. With neither source the
% degradation status is declared unknown - never automatically healthy.
for fld={'Degraded','Valid','PredictCount'}
    if isfield(s,fld{1}) && ~isempty(s.(fld{1}))
        v=s.(fld{1});
        if isnumeric(v) && size(v,1)==numel(s.Time_s) && size(v,1)>1
            x.(fld{1})=v(1:i,:);
        else
            x.(fld{1})=v;
        end
    end
end
if isfield(x,'Degraded')
    x.DegradationStatus='recorded';
elseif isfield(b.Navigation,'Modes') && isstruct(b.Navigation.Modes) && ...
        isfield(b.Navigation.Modes,a.Filter) && ~isempty(b.Navigation.Modes.(a.Filter))
    mo=b.Navigation.Modes.(a.Filter);
    denied=ismember(upper(string(mo.Mode)),["DEGRADED","DENIED"]);
    md=interp1(mo.Time_s,double(denied),s.Time_s(1:i),'previous',NaN);
    x.Degraded=logical(md==1);x.DegradationStatus='derived-from-recorded-modes';
else
    x.DegradationStatus='unknown';
end
f=simulation.RunPrediction(x,a.Origin,a.Horizon);
f.DegradationStatus=x.DegradationStatus;f.DegradationKnown=~strcmp(x.DegradationStatus,'unknown');
if a.Count>0
    b.MC=simulation.RunSimulationMonteCarlo(f,a.Count,b.Config.Seed,false);
    b.Validation.ValidTrials=b.MC.ValidCount;
    b.Validation.Attempted=b.MC.Count;
    if b.MC.FailedCount>0
        error('Simulation:Prediction:Trials','%d of %d failed: %s',b.MC.FailedCount,b.MC.Count,strjoin(unique(string(b.MC.FailureReason)), '; '));
    end
    f.EmpiricalRelativeCovError=norm(f.Cov(:,:,end)-b.MC.Cov(:,:,end),'fro')/max(eps,norm(b.MC.Cov(:,:,end),'fro'));
end
truth=simulation.Track(b.G,b.Navigation.Anchor);
query=f.Time_s;
query(abs(query-truth.Time_s(end))<1e-8)=truth.Time_s(end);
f.Error_m=vecnorm(f.P-interp1(truth.Time_s,truth.P,query,'linear',nan),2,2);
assert(all(isfinite(f.Error_m)),'Simulation:Prediction:Score','Missing reference samples in forecast span.');
f.EndpointError_m=f.Error_m(end); b.Forecast=f;
end
