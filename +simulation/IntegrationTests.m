function ids=IntegrationTests()
%INTEGRATIONTESTS Reopen combined results and verify the GUI-facing contract.
a=simulation.CreateExperiment('Run_001_20261213_205518',12);
assert(a.Eligible,jsonencode(a.Validation));
loss=simulation.Event('GNSSLoss',6,1,'window',1);
s=simulation.RunBranch(a.ID,loss,'EKF');
assert(isequal(s.Track,a.Track) && strcmp(s.Navigation.UKF.Status,'NotExecuted'));
fprintf('B12 sensor %s realized %.9g peak %.9g m EKF %d rows\n',s.ID,s.Realized,s.Summary.Maximum_m,numel(s.Navigation.EKF.Time_s));
turn=simulation.Event('Aileron',7.5,.005,'window',1);
opt=struct('Origin',8,'Horizon',2,'Filter','EKF','Count',100);
b=simulation.RunBranch(s.ID,turn,'Both',opt);
x=simulation.GetSimulationExport(b.ID);
assert(strcmp(x.Manifest.Type,'Combined') && x.Empirical.ValidCount==100);
assert(isequal(x.Selected.P,b.Track.P) && ~isempty(x.Navigation.Recovery.EKF));
assert(strcmp(x.Navigation.UKF.Status,'Executed') && x.Comparison.Maximum>.01);
assert(numel(fieldnames(x.Navigation.Measurements))==4 && ~isempty(x.Navigation.Measurements.IMU));
% An intervention after the forecast origin must not affect its initialization.
q=simulation.RunPrediction(s.Navigation.EKF,7,2);
r=simulation.RunPrediction(b.Navigation.EKF,7,2);
assert(isequal(q.P,r.P) && isequal(q.Cov,r.Cov),'Future control changed the causal prefix.');
f=x.CausalPrediction;m=x.Empirical;
assert(isfinite(f.EndpointError_m) && all(f.MinimumEigenvalue>=-1e-10));
independent=simulation.RunPrediction(b.Navigation.EKF,8,2);
assert(isequal(f.P,independent.P));
fprintf('B12 combined %s final %.6g m EKF/UKF %d/%d elapsed %.4g s\n',b.ID,b.Summary.Final_m,numel(b.Navigation.EKF.Time_s),numel(b.Navigation.UKF.Time_s),b.Seconds);
fprintf('B12 forecast %.6g m minEig %.6g UT %.6g relativeCov %.6g valid %d failed %d\n',f.EndpointError_m,f.MinimumEigenvalue(1),f.MinimumEigenvalue(2),f.EmpiricalRelativeCovError,m.ValidCount,m.FailedCount);
fprintf('B12 mean east %.7g CI [%.7g %.7g] m\n',m.Effect.Mean(end,2),m.Effect.MeanCILower(end,2),m.Effect.MeanCIUpper(end,2));
p=simulation.RunBranch(a.ID,turn,'None',struct('Count',20,'WindHalfWidth',.2,'GainHalfWidth',.02));
assert(p.MC.Valid==20 && all(isfinite(p.MC.MeanEffect)));
fprintf('B12 physicalMC %s valid %d mean east %.7g CI [%.7g %.7g] m elapsed %.4g s\n',p.ID,p.MC.Valid,p.MC.MeanEffect(2),p.MC.MeanCI(1,2),p.MC.MeanCI(2,2),p.Seconds);
u=simulation.RunSimulationGUI('off');cleanup=onCleanup(@()delete(u.Figure));u.Select(b.ID);z=u.Current();assert(~isempty(z) && strcmp(z.ID,b.ID),u.Status.Text);
for name={'EKF','UKF','Forecast'}
    assert(~isempty(findobj(u.Axes,'DisplayName',name{1})),'Missing trajectory %s',name{1});
end
ax=uiaxes(u.Figure,'Visible','off');
for name={'Separation','Altitude','Speed','Attitude','Estimation error','Navigation modes','Forecast error','Covariance','Monte Carlo','Sensitivity'}
    simulation.PlotAnalysis(ax,b,a,name{1});assert(~isempty(ax.Children),'No plot: %s',name{1});
end
ids={a.ID,s.ID,b.ID,p.ID};fprintf('B12 integration PASS: export, navigation, statistical views, overlays\n');
end
