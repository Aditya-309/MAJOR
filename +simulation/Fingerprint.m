function key=Fingerprint(c)
%FINGERPRINT Scientific reproducibility fingerprint.
% Binds a computation to the model, the frozen packages, the numerical
% +simulation chain and the registered source artifacts. Purely presentational,
% persistence-layer and test files are excluded, so GUI or catalog changes never
% invalidate scientifically compatible experiments. Legacy manifests recorded a
% full-code fingerprint; those stored values are preserved as opaque provenance
% and classified by simulation.VerifyExperiment.
j=simulation.SafePath('model'); files={fullfile(j,'JSBSim.exe')};
for sub={'aircraft/c172p','engine','systems'}
    a=dir(fullfile(j,sub{1},'**','*'));
    for k=find(~[a.isdir])
        files{end+1}=fullfile(a(k).folder,a(k).name);
    end
end
root=fileparts(fileparts(mfilename('fullpath')));
a=dir(fullfile(root,'+*','*.m'));
app={'RunSimulationGUI','LabScene','LabLayout','LabLight','LabTheme','PlotAnalysis','FlightView', ...
    'ExperimentLibrary','ExperimentCatalog','ExperimentName','Registry','DiscoverExperiments', ...
    'DisplayNavigation','TrimInfo','FileSHA256','SafePath','GetSimulationExport','VerifyExperiment', ...
    'UsabilityTests','CorrectionTests','CoreTests','VerifiedEquivalent'};
keep=true(1,numel(a));
for k=1:numel(a)
    [~,n]=fileparts(a(k).name);
    if endsWith(a(k).name,'Tests.m') || ismember(n,app), keep(k)=false; end
end
a=a(keep);
for k=1:numel(a),files{end+1}=fullfile(a(k).folder,a(k).name);end
if c.Registered
    files=[files,{simulation.SafePath('read','Runs',c.RunID,'RunMetadata.json'), ...
        simulation.SafePath('read','Runs',c.RunID,'GroundTruth','GroundTruthTelemetry.mat')}];
    for f={'Script.xml','Init.xml','Output.xml'}
        files{end+1}=simulation.SafePath('read','Runs',c.RunID,'Block7',f{1});
    end
end
key=simulation.Digest(jsonencode({version,c,files}),files);
end
