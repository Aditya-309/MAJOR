function out=pipeline(root,q,progress)
% The only adapter for generation, preprocessing and reconstruction.
prod=fullfile(root,'production');previous=path;restore=onCleanup(@()path(previous));
addpath(prod,'-begin');
assert(strcmpi(which('GenerateProductionRun'),fullfile(prod,'GenerateProductionRun.m')),'Production driver is shadowed.');
assert(startsWith(which('estimation.RunStateReconstruction'),[root filesep],'IgnoreCase',true),'Wrong estimator source tree.');
out=struct('Run',q.Run,'PP',q.PP,'ES','');
if strcmp(q.Stage,'Laboratory')
    c=q.Config;progress('JSBSim baseline');x=simulation.CreateExperiment(c.ScenarioSelector,q.Span,c.NoiseSeed,c.ExperimentLabel,c.Corruption);out.Sim=x.ID;return
end
if ismember(q.Stage,{'Full pipeline','Generate only'})
    progress('Generate truth and simulated measurements');r=GenerateProductionRun(q.Config);out.Run=r.RunID;
    reg=jsondecode(fileread(fullfile(prod,'RunRegistry.json')));
    assert(nnz(strcmp({reg.Runs.RunID},out.Run)&strcmp({reg.Runs.Status},'REGISTERED'))==1,'Run did not commit uniquely.');
end
meta=jsondecode(fileread(fullfile(prod,'Runs',out.Run,'RunMetadata.json')));assert(strcmp(meta.Run.RunID,out.Run),'Source identity mismatch.');
if ismember(q.Stage,{'Full pipeline','Combined','Preprocess'})
    progress(['Align and check   /   ' out.Run]);p=preprocessing.PreprocessRun(out.Run,preprocessing.PreprocessingConfig());out.PP=p.PreprocessID;
end
if ~isempty(out.PP)
    f=fullfile(prod,'Preprocessed',out.Run,out.PP);assert(startsWith(out.PP,[out.Run '__PP_'])&&isfile(fullfile(f,'PreprocessingReport.json'))&&isfile(fullfile(f,'PreprocessedData.mat')),'No committed matching preprocessing revision.');
    pp=preprocessing.GetPreprocessingReport(out.PP);info=pp.Report.RunInfo;
    assert(strcmp(info.RunID,out.Run)&&strcmp(info.PreprocessID,out.PP)&&strcmpi(info.Status,'SUCCESS'),'Preprocessing did not commit against the selected source.');
end
if ismember(q.Stage,{'Full pipeline','Combined','Estimate'})
    progress([q.Selection ' reconstruction   /   ' out.PP]);
    cfg=estimation.EstimationConfig('FullFlightSmoothing',isfield(q,'Smooth') && q.Smooth);
    e=estimation.RunStateReconstruction(out.Run,out.PP,cfg,struct('EstimatorSelection',q.Selection));out.ES=e.EstimationID;
    assert(strcmp(e.RunID,out.Run)&&strcmp(e.PreprocessID,out.PP)&&isfile(fullfile(prod,'Estimation',out.Run,out.ES,'EstimationReport.json')),'Estimation commit or ancestry mismatch.');
    es=estimation.GetEstimationReport(out.ES);info=es.Report.RunInfo;
    assert(strcmp(info.RunID,out.Run)&&strcmp(info.PreprocessID,out.PP)&&strcmp(info.EstimationID,out.ES)&&strcmpi(info.Status,'SUCCESS'),'Saved estimator ancestry or status differs.');
end
out.Message=['Saved   /   ' strjoin({out.Run,out.PP,out.ES},'  ') '   •   not validation'];
end
