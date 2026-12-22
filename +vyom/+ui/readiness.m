function [lines,ok]=readiness(root)
% Check resolution only; no setup, model execution or path mutation.
exe=fullfile(getenv('LOCALAPPDATA'),'JSBSim','JSBSim.exe');
lines={'LOCAL PREFLIGHT',root,['MATLAB  ' version],exe};ok=strcmp(version('-release'),'2024b');
keys={'JSBSim','Production driver','Sensor Fusion EKF','Sensor Fusion UKF','Statistics','Block 9','Block 10','Block 11','Block 12'};
found=[isfile(exe),isfile(fullfile(root,'production','GenerateProductionRun.m')),~isempty(which('trackingEKF')),~isempty(which('trackingUKF')),~isempty(which('chi2inv'))];
for f={'preprocessing.PreprocessRun','estimation.RunStateReconstruction','resilience.RunExperiment','simulation.GetSimulationExport'}
    found(end+1)=startsWith(which(f{1}),[root filesep],'IgnoreCase',true); %#ok<AGROW>
end
for k=1:numel(keys)
    tag='CHECK';if found(k),tag='FOUND';end
    lines{end+1}=sprintf('%s   /   %s',tag,keys{k}); %#ok<AGROW>
end
ok=ok&&all(found);lines{end+1}='Target R2024b • presence only, not a license or model test.';
end
