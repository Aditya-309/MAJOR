function x=GetSimulationExport(id)
%GETSIMULATIONEXPORT Read-only v1 contract. No simulator or estimator execution.
b=simulation.LoadExperiment(id);a=simulation.LoadExperiment(b.Root);
x.Schema='MAJOR.Simulation/1.0'; x.Units='Time s; position NED m; velocity NED m/s; Euler roll pitch yaw rad; TAS m/s';
x.Baseline=a.Track;x.Selected=b.Track;x.Navigation=b.Navigation;x.CausalPrediction=b.Forecast;x.Empirical=b.MC;
x.Manifest=jsondecode(fileread(fullfile(simulation.Registry('resolve',id),'Manifest.json')));
x.Comparison=simulation.CompareTrajectories(a.Track,b.Track);
x.Role={'Baseline: simulated truth','Selected: simulated branch or recorded playback', ...
    'Navigation: reconstructed forward only, separate Anchor','CausalPrediction: reduced model with analytical uncertainty', ...
    'Empirical: Monte Carlo, pointwise only'};
x.Branches=simulation.DiscoverExperiments();x.Branches=x.Branches(strcmp({x.Branches.Root},b.Root));
end
