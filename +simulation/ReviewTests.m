function ReviewTests(physical,forecast)
%REVIEWTESTS C12-13/14/20. Independent checks from immutable saved branches.
% Pass the physical ensemble and combined IDs from the integration rerun.
root=fileparts(fileparts(mfilename('fullpath')));
doc=fileread(fullfile(root,'docs','knowledge','BLOCK12_ACCEPTANCE.md'));
ids=unique(regexp(doc,'\|B12_[a-f0-9-]{36}\|','match'),'stable');
assert(numel(ids)==10);
for j=1:numel(ids)
    id=ids{j}(2:end-1);x=simulation.GetSimulationExport(id);
    assert(strcmp(x.Schema,'MAJOR.Simulation/1.0') && strcmp(x.Manifest.ID,id));
    assert(all(isfinite(x.Selected.P),'all') && isequal(x.Baseline.Anchor,x.Selected.Anchor));
    fprintf('C12 verified %s %s rows=%d\n',id,x.Manifest.Type,numel(x.Selected.Time_s));
end
status=regexp(doc,'\|T12-\d\d\|(PASS|FAIL|BLOCKED|NOT APPLICABLE)\|','tokens');
assert(numel(status)==26);tags=[status{:}];
fprintf('C12 historical PASS=%d FAIL=%d BLOCKED=%d NA=%d\n',sum(strcmp(tags,'PASS')),sum(strcmp(tags,'FAIL')),sum(strcmp(tags,'BLOCKED')),sum(strcmp(tags,'NOT APPLICABLE')));
x=simulation.GetSimulationExport(physical);m=x.Empirical;N=m.Attempted;
assert(N==20 && N==m.Valid && all(m.Failures==""));
assert(isequal(m.Effects,reshape(m.Paths(end,:,:)-m.Reference(end,:,:),3,N)'));
assert(size(unique(m.Draws,'rows'),1)==N);
for j=1:N
    stream=RandStream('Threefry','Seed',m.Seed);stream.Substream=j;
    assert(isequal(m.Draws(j,:),(2*rand(stream,1,2)-1).*[.2 .02]));
end
z=m.Effects(:,2);[~,~,ci]=ttest(z);sd=std(z);
assert(max(abs(ci-m.MeanCI(:,2)))<1e-12 && abs(var(z)-m.EffectCov(2,2))<1e-12);
assert(abs(m.RunningMean(end,2)-mean(z))<1e-12);
[~,bin]=binofit(nnz(z>0),N);assert(max(abs(bin(:)-m.ProbabilityCI(:)))<1e-12);
fprintf('C12 physical N=%d mean=%.9g sd=%.9g SE=%.9g t95=%s corrWindGain=%s bin95=%s\n',N,mean(z),sd,sd/sqrt(N),mat2str(ci,9),mat2str(corr(m.Draws,z),5),mat2str(bin,6));
x=simulation.GetSimulationExport(forecast);m=x.Empirical;f=x.CausalPrediction;
assert(m.ValidCount==100 && m.FailedCount==0 && numel(unique(m.Substream))==100);
Y=reshape(m.Paths(end,:,:),3,[])';assert(norm(cov(Y)-m.Cov(:,:,end),'fro')<1e-10);
[~,~,ci]=ttest(m.Effect.Endpoint(:,2));assert(max(abs(ci-[m.Effect.MeanCILower(end,2);m.Effect.MeanCIUpper(end,2)]))<1e-12);
s=x.Navigation.EKF;later=s.Time_s>f.Origin_s;assert(any(later));
s.State(later,:)=nan;s.CovDiag(later,:)=nan;if ~isempty(s.CovFull),s.CovFull(later,:)=nan;end
watch=tic;g=simulation.RunPrediction(s,f.Origin_s,f.Horizon_s);elapsed=toc(watch);
assert(isequal(g.P,f.P) && isequal(g.Cov,f.Cov) && isequal(g.UT.Cov,f.UT.Cov));
assert(abs(f.EndpointError_m-.809502)<1e-5 && f.EmpiricalRelativeCovError<.1);
assert(all(f.MinimumEigenvalue>=-1e-10));
fprintf('C12 %s forecast=%.8g seconds=%.6g PSD=%s discrepancy=%.7g pairedCI=%s future masked=%d\n',x.Schema,f.EndpointError_m,elapsed,mat2str(f.MinimumEigenvalue,7),f.EmpiricalRelativeCovError,mat2str(ci,8),nnz(later));
a=simulation.CreateExperiment('Run_001_20261213_205518',30);
rejected=false;
try
    simulation.LocalResponse(a.ID,'WindE',20,5);
catch ex
    rejected=strcmp(ex.identifier,'Simulation:Preview:Input');
end
assert(rejected);model=simulation.LocalResponse(a.ID,'Aileron',20,5);
for v=[-model.MaxDelta model.MaxDelta]
    p=simulation.Preview(model,v);[~,q]=simulation.Flight(a.Config,simulation.Event('Aileron',20,v));
    y=interp1(q.Time_s,q.P,model.Time_s);err=max(vecnorm(y-p,2,2));peak=max(vecnorm(y-model.Nominal,2,2));
    fprintf('C12 preview bound %+.6g peak=%.7g err=%.7g\n',v,peak,err);assert(err<.1*peak);
end
rejected=false;
try
    simulation.Preview(model,1.1*model.MaxDelta);
catch ex
    rejected=startsWith(ex.identifier,'MATLAB:');
end
assert(rejected);fprintf('C12 13/14/20 PASS old=%d rerun=2\n',numel(ids));
end
