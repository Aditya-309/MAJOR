function [N,R] = NavRead(id,root)
%NAVREAD Read the forward section only into N; R is for offline analysis.
% Use the Block 10 failure-marker and report gate before opening results.
envelope = estimation.GetEstimationReport(id,root);
report = envelope.Report.RunInfo;
file = fullfile(envelope.OutputDirectory,'EstimationResults.mat');
meta = whos('-file',file,'EstimationResults');
assert(isscalar(meta) && strcmp(meta.class,'struct') && isequal(meta.size,[1 1]), ...
    'Simulation:NavRead:Schema','Missing scalar EstimationResults.');
saved = load(file,'EstimationResults');
R = saved.EstimationResults;
info = R.RunInfo;
assert(strcmp(report.Status,'SUCCESS') && strcmp(info.Status,'SUCCESS') && ...
    strcmp(info.RunID,envelope.RunID) && strcmp(info.RunID,report.RunID) && ...
    strcmp(info.EstimationID,id) && strcmp(info.PreprocessID,report.PreprocessID), ...
    'Simulation:NavRead:Identity','Estimation result disagrees with the report.');
N.RunID = info.RunID;
N.PreprocessID = info.PreprocessID;
N.Source = 'Estimation';
N.Anchor = R.Configuration.Anchor;
for field = {'Latitude_rad','Longitude_rad','Altitude_m'}
    validateattributes(N.Anchor.(field{1}),{'double'},{'scalar','real','finite'});
end
N.MeasurementPolicy = R.Configuration.Config.MeasurementPolicy;
N.Schedule = struct('Events',struct([]));
N.Seed = [];
N.ScenarioSelector = [];
N.BranchID = '';
N.ExperimentID = '';
names = {'EKF','UKF'};
active = false(1,2);
for k = 1:2
    name = names{k};
    f = R.Forward.(name);
    active(k) = ~(isfield(f,'Status') && strcmp(f.Status,'NotExecuted'));
    record = struct('Time_s',f.Time_s(:),'State',f.State,'CovDiag',f.CovDiag, ...
        'CovFull',[],'Status','NotExecuted','EstimationID','');
    if active(k)
        n = numel(record.Time_s);
        validateattributes(record.Time_s,{'double'},{'nonempty','real','finite','increasing'});
        validateattributes(f.State,{'double'},{'size',[n 15],'real','finite'});
        validateattributes(f.CovDiag,{'double'},{'size',[n 15],'real','finite','nonnegative'});
        if isfield(f,'CovFull') && ~isempty(f.CovFull)
            validateattributes(f.CovFull,{'double'},{'size',[n 225],'real','finite'});
            record.CovFull = f.CovFull;
        end
        record.Status = 'Executed';
        record.EstimationID = id;
    else
        assert(isempty(f.Time_s) && isempty(f.State) && isempty(f.CovDiag), ...
            'Simulation:NavRead:Inactive','Inactive estimator has output.');
        record.State = zeros(0,15);
        record.CovDiag = zeros(0,15);
    end
    N.(name) = record;
    N.Modes.(name) = [];
    N.Recovery.(name) = [];
    N.Analyses.(name) = [];
end
assert(any(active),'Simulation:NavRead:Empty','No estimator executed.');
if all(active)
    assert(isequal(N.EKF.Time_s,N.UKF.Time_s), ...
        'Simulation:NavRead:Timeline','Different forward timelines.');
    N.EstimatorSelection = 'Both';
else
    N.EstimatorSelection = names{active};
end
end
