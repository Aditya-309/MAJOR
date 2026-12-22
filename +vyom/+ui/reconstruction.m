function D = reconstruction(root,S,choice)
%RECONSTRUCTION Compare saved estimates without running a filter or smoother.
if nargin==0,results();D=[];return;end
blocks = {'position','velocity','attitude','accelerometer bias','gyro bias'};
units = {'m','m/s','deg','m/s^2','rad/s'};
variance = {'m^2','(m/s)^2','rad^2','(m/s^2)^2','(rad/s)^2'};
axes = {{'N','E','D'},{'N','E','D'},{'Roll','Pitch','Yaw'},{'X','Y','Z'},{'X','Y','Z'}};
meaning = {'Local north/east/down relative to the estimator anchor.', ...
    'North/east/down speed; positive down means descent.', ...
    'Bank, pitch and heading. Roll and yaw wrap at +/-180 deg; a wrap is not a sudden turn.', ...
    'Estimated accelerometer offset, not measured acceleration.', ...
    'Estimated gyroscope offset, not the aircraft turn rate.'};
% Keep the first 37 choices stable, including all grouped and bias views.
menu = cell(37,3);
start = 0;
for phase = {'Forward','Smoothed'}
    stage = phase{1};
    limit = 'Forward uses information available up to each step.';
    if strcmp(stage,'Smoothed'), limit = 'Offline only; uses later samples and may be overconfident.'; end
    for k = 1:5
        menu(start+k,:) = {[stage ' ' blocks{k}],units{k},[meaning{k} ' Units: ' units{k} '. ' limit]};
    end
    for k = 1:5
        menu(start+5+k,:) = {[stage ' covariance: ' blocks{k}],variance{k}, ...
            ['Each diagonal covariance entry is a predicted variance in ' variance{k} '. Its square root gives one standard deviation, not the actual error. ' limit]};
    end
    for k = 1:3
        menu(start+10+k,:) = {[stage ' RMSE: ' blocks{k}],units{k}, ...
            ['Running root mean square error against truth (' units{k} '). Uses valid steps, not elapsed-time weights. ' limit]};
    end
    menu(start+14,:) = {[stage ' NEES'],'unitless', ...
        ['NEES (normalized estimation error squared) compares error against truth to predicted uncertainty. 9 DoF (position, velocity, attitude; no biases), expected mean 9. Persistently high suggests overconfidence; low suggests overestimated uncertainty. Not a cutoff; times are correlated. ' limit]};
    start = start+14;
end
sources = {'GNSS position','GNSS velocity','Magnetometer'};
resUnits = {'m','m/s','uT'};
for k = 1:3
    menu(start+3*k-2,:) = {['NIS: ' sources{k}],'unitless', ...
        'NIS (normalized innovation squared) weights the three-axis residual by inverse innovation covariance before gating. 3 DoF, expected mean 3. Persistently high suggests underestimated uncertainty; low suggests overestimated uncertainty. Samples can be correlated; not a fault threshold.'};
    menu(start+3*k-1,:) = {['Innovations: ' sources{k}],resUnits{k}, ...
        ['Measurement minus prediction in ' resUnits{k} '. Includes evaluated updates even if not applied.']};
    menu(start+3*k,:) = {['Measurement acceptance: ' sources{k}],'applied (0/1)', ...
        'One means applied to the filter. Zero includes gating, initialization, unavailable and diagnostic-only events, not just rejection.'};
end
% Component errors are signed. Keep the quaternion distance distinct from
% Euler differences, which depend on the attitude convention.
components = {{'North','East','Down'},{'North','East','Down'},axes{3}};
extra = cell(42,3); spec = zeros(42,4); % phase, error flag, block, component (0 = magnitude)
p = 0;
phases = {'Forward','Smoothed'};
for h = 1:2
    stage = phases{h};
    for errorView = 0:1
        for k = 1:3
            for c = 1:3
                label = components{k}{c};
                title = [stage ' ' blocks{k} ': ' label];
                prefix = '';
                if errorView
                    title = [stage ' error: ' blocks{k} ' ' label];
                    prefix = 'Estimate minus time-aligned truth. ';
                    if k==3, prefix = 'Estimate minus time-aligned truth (Euler difference, not total rotation). '; end
                end
                p = p+1; extra(p,:) = {title,units{k},[prefix menu{(h-1)*14+k,3}]}; spec(p,:) = [h errorView k c];
            end
        end
    end
    for k = 1:3
        label = ['3D ' blocks{k}];
        help = ['Length of the instantaneous N/E/D error vector in ' units{k} ', not a running average.'];
        if k==3
            label = 'angular attitude';
            help = 'Shortest rotation from truth to estimate in degrees, from the saved quaternion comparison. Not a sum of Euler errors.';
        end
        p = p+1; extra(p,:) = {[stage ' error: ' label],units{k},help}; spec(p,:) = [h 1 k 0];
    end
end
originalCount = size(menu,1);
menu = [menu;extra];
if isempty(choice)
    D.Options = menu(:,1).'; D.Help = menu(:,3).'; return
end
D = struct('Title',choice,'Unit','','Note','Unknown reconstruction metric.','Series',[]);
i = find(strcmp(choice,menu(:,1)),1);
if isempty(i), return; end
D.Unit = menu{i,2}; D.Note = menu{i,3};
try
    E = results(root,S);
    stage = 'Forward';
    if i>14 && i<=28, stage = 'Smoothed'; end
    if i>originalCount
        descriptor = spec(i-originalCount,:);
        stage = phases{descriptor(1)};
    end
    for label = {'EKF','UKF'}
        name = label{1};
        if ~isfield(E.Forward,name) || skipped(E.Forward.(name))
            D.Note = [D.Note ' ' name ': not executed.']; continue
        end
        if i>28 && i<=originalCount
            if isfield(E.Diagnostics.Innovations,name)
                D = updates(D,E.Diagnostics.Innovations.(name),name,i-28,sources);
            end
            continue
        end
        if ~isfield(E.(stage),name), continue; end
        F = E.(stage).(name);
        if strcmp(stage,'Smoothed') && (~strcmp(F.Status,'Smoothed') || skipped(F))
            D.Note = [D.Note ' ' name ': ' F.Status '.']; continue
        end
        t = F.Time_s(:); valid = F.Valid(:)==1;
        j = mod(i-1,14)+1;
        if i>originalCount
            k = descriptor(3); c = descriptor(4);
            if descriptor(2)==0
                y = stateValues(F,k);
                y = y(:,c);
            else
                m = evaluated(E,S,[stage name]);
                if isempty(m)
                    D.Note = [D.Note ' ' name ': no truth evaluation.']; continue
                end
                valid = evaluationMask(valid,m);
                if k==3 && c~=0
                    y = eulerDifference(root,S,t,F.State(:,6+c),c);
                else
                    err = savedError(m,k);
                    if c==0, y = vecnorm(err,2,2); else, y = err(:,c); end
                end
            end
            y(~valid) = NaN;
            D = linesFor(D,t,y,{name});
        elseif j<=10
            k = mod(j-1,5)+1; cols = (k-1)*3+(1:3);
            if j<=5
                y = stateValues(F,k);
            else
                y = F.CovDiag(:,cols);
            end
            y(~valid,:) = NaN;
            D = linesFor(D,t,y,strcat([name '-'],axes{k}));
            D.Note = sprintf('%s %s: %d/%d valid steps.',D.Note,name,nnz(valid),numel(t));
        else
            m = evaluated(E,S,[stage name]);
            if isempty(m)
                D.Note = [D.Note ' ' name ': no truth evaluation.']; continue
            end
            if j==14
                y = m.NEES(:); y(~valid) = NaN;
                assert(m.NEESDoF==9 && m.NEESExpectedMean==9,'Unexpected navigation NEES definition.');
                D.ExpectedMean = m.NEESExpectedMean;
                D.Note = sprintf('%s %s (%s): %s.',D.Note,name,m.NEESMethod,observed(y));
            else
                valid = evaluationMask(valid,m);
                err = savedError(m,j-10);
                valid = valid & all(isfinite(err),2);
                err(~valid,:) = 0;
                y = sqrt(cumsum(sum(err.^2,2))./max(1,cumsum(valid)));
                y(~valid) = NaN;
                if any(valid)
                    metric = '3D'; if j==13, metric = 'angular'; end
                    D.Note = sprintf('%s %s %s RMSE: %.5g %s (%d steps).', ...
                        D.Note,name,metric,y(find(valid,1,'last')),D.Unit,nnz(valid));
                end
            end
            D = linesFor(D,t,y,{name});
        end
    end
    if isempty(D.Series), D.Note = ['No executed data for this view. ' D.Note]; end
catch problem
    D.Series = []; D.Note = ['Reconstruction unavailable: ' problem.message];
end
end

function y = stateValues(F,k)
y = F.State(:,(k-1)*3+(1:3));
if k==3
    y(:,[1 3]) = atan2(sin(y(:,[1 3])),cos(y(:,[1 3])));
    y = rad2deg(y);
end
end

function m = evaluated(E,S,key)
m = [];
if ~isfield(E,'Evaluation') || ~isfield(E.Evaluation,key) || ...
        ~strcmp(E.Evaluation.(key).Status,'Evaluated'), return; end
V = E.Evaluation;
assert(strcmp(V.RunID,S.Run) && strcmp(V.PreprocessID,S.PP),'Evaluation source mismatch.');
m = V.(key);
end

function valid = evaluationMask(valid,m)
valid = valid & all(isfinite(m.PositionError_m),2) & all(isfinite(m.VelocityError_mps),2);
end

function y = savedError(m,k)
switch k
    case 1, y = m.PositionError_m;
    case 2, y = m.VelocityError_mps;
    case 3, y = rad2deg(m.AttitudeAngularError_rad(:));
end
end

function y = eulerDifference(root,S,t,estimate,c)
% Match EvaluateAgainstGroundTruth: unwrap roll/yaw before interpolation,
% snap only round-off at endpoints, never extrapolate or subtract wrapped headings.
truth = vyom.ui.telemetry(root,S,'Attitude');
assert(numel(truth.Series)==3,'Registered truth attitude unavailable.');
u = truth.Series(c).X; a = deg2rad(truth.Series(c).Y);
if c~=2, a = unwrap(a); end
t(t<u(1) & u(1)-t<=1e-9) = u(1);
t(t>u(end) & t-u(end)<=1e-9) = u(end);
y = estimate-interp1(u,a,t,'linear',NaN);
if c~=2, y = atan2(sin(y),cos(y)); end
y = rad2deg(y);
end

function text = observed(y)
y = y(isfinite(y)); text = 'no finite values';
if ~isempty(y), text = sprintf('observed mean %.6g (n=%d)',mean(y),numel(y)); end
end

function tf = skipped(F)
tf = isempty(F.Time_s) || (isfield(F,'Status') && strcmp(F.Status,'NotExecuted'));
end

function D = updates(D,U,name,j,sources)
k = ceil(j/3); rows = U.Type(:)==k+1;
if ~any(rows), return; end
t = U.Time_s(rows); nis = U.NIS(rows); tested = isfinite(nis);
applied = strcmp(U.Outcome(rows),'Applied');
D.Note = sprintf('%s %s %s: %d/%d applied.',D.Note,name,sources{k},nnz(applied),numel(t));
switch mod(j-1,3)
    case 0
        assert(size(U.Innovation,2)==3,'Unexpected innovation dimension.');
        D.ExpectedMean = 3;
        D.Note = sprintf('%s Pre-gate %s.',D.Note,observed(nis));
        D = linesFor(D,t,nis(:),{name});
    case 1
        % Non-candidates have zero-filled innovation slots, not true zeros.
        y = U.Innovation(rows,:); y(~tested,:) = NaN; labels = {'N','E','D'};
        if k==3, y = y*1e6; labels = {'X','Y','Z'}; end
        D = linesFor(D,t,y,strcat([name '-'],labels));
    case 2
        D = linesFor(D,t,applied(:),{name});
end
end

function E = results(root,S)
persistent previous saved
if nargin==0,previous=[];saved=[];return;end
registered(root,S.Run);
revision(root,S);
assert(~isempty(regexp(S.ES,['^' S.Run '__ES_\d{8}_\d{6}_\d{2}$'],'once')), ...
    'Select an estimation revision belonging to this run.');
folder = fullfile(root,'production','Estimation',S.Run,S.ES);
assert(~isfile(fullfile(folder,'EstimationFailed.txt')),'Estimation failed.');
r = jsondecode(fileread(checked(fullfile(folder,'EstimationReport.json'))));
verifyPP(r.RunInfo,S);
assert(strcmp(r.RunInfo.EstimationID,S.ES),'Estimation report ID mismatch.');
f = checked(fullfile(folder,'EstimationResults.mat')); file = java.io.File(f);
key = {f,file.length(),file.lastModified(),S.PP};
if ~isequal(previous,key)
    a = load(f,'EstimationResults'); E = a.EstimationResults;
    assert(isequal(key,{f,file.length(),file.lastModified(),S.PP}),'Estimation source changed while loading.');
    verifyPP(E.RunInfo,S);
    assert(strcmp(E.RunInfo.EstimationID,S.ES),'Estimation MAT ID mismatch.');
    % Keep one selected result, excluding full covariance histories.
    for phase = {'Forward','Smoothed'}
        for field = fieldnames(E.(phase{1})).'
            chain = E.(phase{1}).(field{1});
            E.(phase{1}).(field{1}) = rmfield(chain,intersect(fieldnames(chain),{'CovFull','CovFullProtected'}));
        end
    end
    E.Diagnostics = struct('Innovations',E.Diagnostics.Innovations);
    for field = fieldnames(E.Diagnostics.Innovations).'
        U = E.Diagnostics.Innovations.(field{1});
        unused = setdiff(fieldnames(U),{'Type','Time_s','Outcome','NIS','Innovation'});
        E.Diagnostics.Innovations.(field{1}) = rmfield(U,unused);
    end
    saved = E; previous = key;
else
    E = saved;
end
end

function folder = revision(root,S)
assert(~isempty(regexp(S.PP,['^' S.Run '__PP_\d{8}_\d{6}_\d{2}$'],'once')), ...
    'Select a preprocessing revision belonging to this run.');
folder = fullfile(root,'production','Preprocessed',S.Run,S.PP);
assert(~isfile(fullfile(folder,'ProcessingFailed.txt')),'Preprocessing failed.');
report = jsondecode(fileread(checked(fullfile(folder,'PreprocessingReport.json'))));
verifyPP(report.RunInfo,S);
end

function verifyPP(info,S)
assert(strcmp(info.RunID,S.Run) && strcmp(info.PreprocessID,S.PP) && ...
    strcmp(info.Status,'SUCCESS'),'Source run or preprocessing revision mismatch.');
end

function [folder,M] = registered(root,id)
assert(~isempty(regexp(id,'^Run_[0-9]+_[0-9]{8}_[0-9]{6}$','once')), ...
    'Select a registered run.');
p = fullfile(root,'production');
R = jsondecode(fileread(checked(fullfile(p,'RunRegistry.json'))));
row = R.Runs(strcmp({R.Runs.RunID},id));
assert(isscalar(row) && strcmp(row.Status,'REGISTERED'),'Run is not uniquely registered.');
folder = fullfile(p,'Runs',id);
M = jsondecode(fileread(checked(fullfile(folder,'RunMetadata.json'))));
assert(strcmp(M.Run.RunID,id) && strcmp(M.Validation.Status,'PASSED') && ...
    isequal(row.ScenarioID,M.Scenario.ID),'Run metadata or validation mismatch.');
end

function path = checked(path)
% Never follow a historical absolute path in a saved record.
assert(isfile(path) && strcmpi(char(java.io.File(path).getCanonicalPath()),path), ...
    'Saved source is missing or outside its expected location.');
end

function D = linesFor(D,t,y,names)
t = double(t(:));
assert(size(y,1)==numel(t) && size(y,2)==numel(names),'Inconsistent sample dimensions.');
for k = 1:numel(names)
    v = double(y(:,k));
    if any(isfinite(t) & isfinite(v))
        D.Series = [D.Series struct('Name',names{k},'X',t,'Y',v,'Z',[])];
    end
end
end
