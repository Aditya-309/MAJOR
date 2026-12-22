function faultResults(parent,folder,api,ui)
%FAULTRESULTS Read saved JSON in place. Historical workspace paths are not inputs.
if isempty(folder) || ~isfolder(folder)
    emptyView(parent,'Select a saved experiment in the library, or run a new experiment from Configure.',api,ui);
    return
end
try
    m = resilience.LoadExperiment(folder);
    if isfield(m,'MCID')
        ensemble(parent,folder,m,api,ui);
    else
        experiment(parent,folder,m,api,ui);
    end
catch ex
    delete(parent.Children);
    emptyView(parent,['Cannot show this result: ' ex.message],api,ui);
end
end

function emptyView(parent,msg,api,ui)
g = ui.grid(parent,{32,90,32,'1x'},{'1x'}); g.Padding = [24 20 24 20];
ui.label(g,'Navigation resilience',true);
ui.label(g,msg);
ui.button(g,'Configure an experiment','Return to fault selection without publishing anything.', ...
    @(~,~)api.go('Resilience','Configure'));
end

function experiment(parent,folder,m,api,ui)
[records,branches] = readBranches(folder,m);
title = sprintf('%s   /   %s   /   %s',m.ExperimentID,m.Status,m.Source.RunID);
if isempty(records)
    g = ui.grid(parent,{32,'1x'},{'1x'}); g.Padding = [10 8 10 8];
    ui.label(g,title,true);
    info = ui.note(g,'Saved branch status and any failure details. No data are regenerated.');
    info.Value = [{'No saved branch analyses available.'};branches(:)]; return
end
g = ui.grid(parent,{30,'1x',136},{'1x'}); g.Padding = [8 6 8 6];
bar = ui.grid(g,{30},{'1x',218,172,170});
ui.label(bar,title,true);
names = {records.Name};
filter = ui.select(bar,[{'All chains'},names],'Compare branches and filters. IMU means inertial sensors; magnetic aid comes from the magnetometer.', ...
    [{'Compare the saved forward estimates.'},{records.Help}]);
titles = {'3D position error','Horizontal error','Navigation mode','GNSS usability','GNSS eligibility','Accepted updates','NEES'};
notes = {'Distance from truth. Requested times are scheduled; realized times are the first and last affected samples, not necessarily continuous loss.', ...
    'North-east distance from truth; vertical error excluded.', ...
    '0 normal, 1 degraded, 2 denied, 3 recovering. Observed from aiding, not scheduled faults.', ...
    '1 = at least one eligible position or velocity fix in the trailing interval; not raw availability.', ...
    'Eligible position and velocity counts in the trailing interval, not accepted corrections.', ...
    'Applied GNSS position and velocity corrections in the trailing interval.', ...
    'NEES measures navigation error relative to predicted uncertainty. 9 DoF (position, velocity, attitude), expected mean 9. Persistent high/low values suggest over/underconfidence. Not a cutoff; times are correlated.'};
metric = ui.select(bar,titles,'Choose what to plot against flight time in seconds.',notes);
views = {'Comparison','Actual windows','Error growth','GNSS return','Recovery','Mode changes','Branch status'};
details = ui.select(bar,views,'Choose the evidence below the plot. Missing or unassessed values are shown as a dash.', ...
    {'Whole-flight root mean square errors. 3D totals combine north, east and down.', ...
    'First and last affected samples, not continuous denial. An intermittent window can include gaps.', ...
    '3D error over the scheduled interval. Growth is last minus entry; rate uses elapsed sample time.', ...
    'Flight times of observed loss, availability restoration, eligibility and the first accepted correction.', ...
    'Operational recovery concerns GNSS service. Accuracy convergence means position error stayed within the configured bound for its dwell time, not filter convergence. Times in flight seconds.', ...
    'Observed transitions and their diagnostic causes. No schedule or truth used.', ...
    'All branches, including failed or missing analyses, and experiment policy notes.'});
plotBox = uipanel(g,'BorderType','none','BackgroundColor',[.07 .08 .10]);
t = ui.table(g,{'Chain'},{'auto'},'Read-only evidence for the selected view. Times are flight seconds. Scroll for additional rows and columns.');
filter.ValueChangedFcn = @redraw; metric.ValueChangedFcn = @redraw; details.ValueChangedFcn = @updateTable;
redraw();
    function selected = subset()
        selected = records;
        if ~strcmp(filter.Value,'All chains'), selected = records(strcmp(names,filter.Value)); end
    end
    function redraw(~,~)
        delete(plotBox.Children);
        k = find(strcmp(titles,metric.Value),1);
        d = chartData(subset(),k,titles{k},notes{k});
        if isempty(d.Series)
            msg = ui.grid(plotBox,{'1x'},{'1x'}); ui.label(msg,'This diagnostic was not recorded for the selected chains.');
        else
            api.chart(plotBox,d);
        end
        updateTable();
    end
    function updateTable(~,~)
        [heads,data,widths] = evidence(subset(),details.Value,branches);
        t.Data = {}; t.ColumnName = heads; t.ColumnWidth = widths; t.Data = data;
    end
end

function [records,lines] = readBranches(folder,m)
records = struct('Name',{},'Help',{},'A',{}); lines = {};
for i = 1:numel(m.Branches)
    br = m.Branches(i);
    id = char(br.BranchID);
    lines{end+1} = strtrim([id '   /   ' char(br.Status) '   ' char(br.ErrorMessage)]); %#ok<AGROW>
    if isfield(br,'Notes') && ~isempty(br.Notes)
        lines{end+1} = strjoin(cellstr(string(br.Notes)),' '); %#ok<AGROW>
    end
    if ~strcmp(br.Status,'SUCCESS'), continue; end
    try
        assert(~isempty(regexp(id,'^[A-Za-z0-9_]+$','once')),'Invalid branch identifier.');
        payload = jsondecode(fileread(fullfile(folder,['Analyses_' id '.json'])));
        assert(strcmp(payload.BranchID,id) && strcmp(payload.RunID,br.RunID) && ...
            strcmp(payload.EstimationID,br.EstimationID),'Analysis identity mismatch.');
        for est = reshape(fieldnames(payload.Analyses),1,[])
            x = payload.Analyses.(est{1});
            if ~isfield(x,'Series'), continue; end
            [label,tip] = branchName(id,x);
            records(end+1) = struct('Name',[label ' / ' est{1}], ...
                'Help',[id ' / ' est{1} ': ' tip],'A',x); %#ok<AGROW>
        end
    catch ex
        lines{end+1} = [id ': ' ex.message]; %#ok<AGROW>
    end
end
end

function [label,tip] = branchName(id,x)
switch id
    case 'REF'
        label = 'GNSS reference';
        tip = 'No added satellite-navigation fault. Other faults may remain; this is not necessarily an all-healthy flight.';
    case 'IMUMAG'
        label = 'IMU + magnetic aid';
        tip = 'Inertial sensors with magnetic aiding retained by policy. Separate sensor faults may still apply.';
    case 'IMUONLY'
        if isstruct(x.Windows) && any(strcmp({x.Windows.Type},'GNSSCompleteLoss'))
            label = 'IMU only at loss';
            tip = 'Only inertial sensors during complete satellite loss. The test removes magnetic aid during that window, not for the whole flight.';
        else
            label = 'No full denial';
            tip = 'No complete satellite loss was scheduled. The IMU-only policy does not remove magnetic aiding in this case.';
        end
    case 'ALLHEALTHY'
        label = 'No added faults'; tip = 'Comparison without added faults.';
    otherwise
        label = id; tip = 'Saved branch. See Branch status for its policy.';
end
end

function d = chartData(records,k,title,note)
units = {'m','m','code','0 / 1','fixes','updates','1'};
d = struct('Title',title,'Unit',units{k},'Note',note,'Series',struct('Name',{},'X',{},'Y',{},'Z',[]));
if k==7, d.ExpectedMean = 9; end
events = []; labels = {};
for rec = records
    x = rec.A; s = x.Series; modes = x.Modes;
    for j = 1:numel(x.Windows)
        w = x.Windows(j);
        kind = regexprep(w.Type,'(?<=[a-z])(?=[A-Z])|(?<=[A-Z])(?=[A-Z][a-z])',' ');
        % Window_s can end just beyond flight end for an open-ended request.
        request = w.Window_s;
        if j<=numel(x.Recovery) && strcmp(x.Recovery(j).Label,w.Label)
            request = x.Recovery(j).RequestedWindow_s;
        end
        mark(request(1),[kind ' requested start']);
        mark(request(2),[kind ' requested end']);
        if isfield(w,'RealizedWindow_s') && numel(w.RealizedWindow_s)==2
            mark(w.RealizedWindow_s(1),[kind ' realized first']);
            mark(w.RealizedWindow_s(2),[kind ' realized last']);
        end
    end
    for j = 1:numel(x.Recovery)
        r = x.Recovery(j); prefix = [rec.Name ': '];
        mark(r.FirstAcceptedGNSSCorrection_s,[prefix 'first GNSS correction']);
        if strcmp(r.OperationalOutcome,'SustainedOperationalRecovery')
            mark(r.OperationalRecoveryOnset_s,[prefix 'service recovery onset']);
            mark(r.OperationalRecoveryConfirmed_s,[prefix 'service recovery confirmed']);
        elseif strcmp(r.OperationalOutcome,'InterruptedRecovery')
            mark(r.OperationalRecoveryOnset_s,[prefix 'recovery attempt (interrupted)']);
        end
        if strcmp(r.AccuracyOutcome,'SustainedAccuracyRecovery')
            mark(r.AccuracyRecoveryOnset_s,[prefix 'accuracy convergence onset']);
            mark(r.AccuracyRecoveryConfirmed_s,[prefix 'accuracy convergence confirmed']);
        end
    end
    if k>=3 && k<=6 && ~isstruct(modes), continue; end
    switch k
        case 1, add(rec.Name,s.Time_s,s.PositionError3D_m);
        case 2, add(rec.Name,s.Time_s,s.PositionErrorHorizontal_m);
        case 3
            [known,v] = ismember(string(modes.Mode),["NORMAL","DEGRADED","DENIED","RECOVERING"]);
            v = v-1; v(~known) = NaN; add(rec.Name,modes.Time_s,v);
        case 4, add(rec.Name,modes.Time_s,modes.Evidence.UsableGNSS);
        case 5
            add([rec.Name ' pos'],modes.Time_s,modes.Evidence.EligibleGNSSPosition);
            add([rec.Name ' vel'],modes.Time_s,modes.Evidence.EligibleGNSSVelocity);
        case 6, add(rec.Name,modes.Time_s,modes.Evidence.AcceptedGNSSTypes23);
        case 7
            y = s.NEES9DoF; add(rec.Name,s.Time_s,y);
            if any(isfinite(y)), d.Note = sprintf('%s %s mean %.6g.',d.Note,rec.Name,mean(y(isfinite(y)))); end
    end
end
% Coincident edges share one marker without losing distinct meanings.
[d.Events,~,groups] = unique(events);
d.Labels = cell(size(d.Events));
for j = 1:numel(d.Events)
    d.Labels{j} = strjoin(unique(labels(groups==j),'stable'),'; ');
end
if ~isempty(d.Events)
    d.Note = [d.Note ' Service recovery uses GNSS. Accuracy convergence is a sustained position-error check against truth, not filter convergence.'];
end
    function mark(time,label)
        if ~isscalar(time) || ~isfinite(time), return; end
        events(end+1) = time; labels{end+1} = label;
    end
    function add(name,time,y)
        if isempty(y) || numel(time)~=numel(y) || ~any(isfinite(y(:))), return; end
        d.Series(end+1) = struct('Name',name,'X',time(:),'Y',double(y(:)),'Z',[]);
    end
end

function [heads,data,widths] = evidence(records,view,branches)
data = {};
switch view
    case 'Comparison'
        heads = {'Chain','3D RMS (m)','Horiz (m)','Vert (m)','3D vel (m/s)','Att (deg)','Peak (m)','Final (m)','Mean NEES'};
    case 'Actual windows'
        heads = {'Chain','Event','Requested (s)','First hit (s)','Last hit (s)','Label'};
    case 'Error growth'
        heads = {'Chain','Window (s)','Entry (m)','Peak (m)','Last (m)','Growth (m)','Rate (m/s)','Next (m)'};
    case 'GNSS return'
        heads = {'Chain','Window (s)','Loss (s)','Last fix (s)','Available (s)','Eligible (s)','First fix (s)'};
    case 'Recovery'
        heads = {'Chain','Window (s)','Operational','Onset (s)','Confirm (s)','Accuracy','Onset (s)','Confirm (s)'};
    case 'Mode changes'
        heads = {'Chain','Time (s)','From','To','Reason'};
    otherwise
        heads = {'Branch status and policy'}; data = branches(:); widths = {1350}; return
end
for rec = records
    x = rec.A; name = rec.Name;
    switch view
        case 'Comparison'
            o = x.Overall; p = o.PositionRMSE_m; z = x.Series.PositionError3D_m;
            horizontal = NaN; vertical = NaN;
            if numel(p)==3, horizontal = hypot(p(1),p(2)); vertical = abs(p(3)); end
            final = NaN; if ~isempty(z), final = z(end); end
            data(end+1,:) = {name,num(o.Position3DRMSE_m),num(horizontal),num(vertical), ...
                num(norm(o.VelocityRMSE_mps)),num(rad2deg(o.AttitudeAngularRMSE_rad)), ...
                num(max(z,[],'omitnan')),num(final),num(o.NEESMean)}; %#ok<AGROW>
        case {'Actual windows','Error growth'}
            for j = 1:numel(x.Windows)
                w = x.Windows(j); span = window(w.Window_s);
                if strcmp(view,'Actual windows')
                    hit = [NaN NaN]; if isfield(w,'RealizedWindow_s'), hit = w.RealizedWindow_s; end
                    data(end+1,:) = {name,w.Type,span,num(hit(1)),num(hit(2)),w.Label}; %#ok<AGROW>
                else
                    data(end+1,:) = {name,span,num(w.During.EntryError3D_m),num(w.During.PeakError3D_m), ...
                        num(w.During.LastError3D_m),num(w.NetGrowth_m),num(w.GrowthRate_mps),num(w.Post.EntryError3D_m)}; %#ok<AGROW>
                end
            end
        case {'GNSS return','Recovery'}
            for j = 1:numel(x.Recovery)
                r = x.Recovery(j); span = window(r.RequestedWindow_s);
                if strcmp(view,'GNSS return')
                    data(end+1,:) = {name,span,num(r.ActualMeasurementLoss_s),num(r.LastAcceptedGNSSCorrection_s), ...
                        num(r.AvailabilityRestoration_s),num(r.EligibilityRestoration_s),num(r.FirstAcceptedGNSSCorrection_s)}; %#ok<AGROW>
                else
                    data(end+1,:) = {name,span,outcome(r.OperationalOutcome),num(r.OperationalRecoveryOnset_s), ...
                        num(r.OperationalRecoveryConfirmed_s),outcome(r.AccuracyOutcome),num(r.AccuracyRecoveryOnset_s), ...
                        num(r.AccuracyRecoveryConfirmed_s)}; %#ok<AGROW>
                end
            end
        case 'Mode changes'
            if ~isstruct(x.Modes), continue; end
            for j = 1:numel(x.Modes.Transitions)
                r = x.Modes.Transitions(j);
                data(end+1,:) = {name,num(r.Time_s),r.From,r.To,r.Reason}; %#ok<AGROW>
            end
    end
end
widths = repmat({94},1,numel(heads)); widths{1} = 202;
if strcmp(view,'Actual windows'), widths = {202,190,126,102,102,275}; end
if strcmp(view,'Mode changes'), widths = {202,90,120,120,630}; end
if strcmp(view,'Recovery'), widths([3 6]) = {'auto','auto'}; end
if isempty(data)
    heads = {'No matching records for this selection'}; widths = {'auto'};
end
end

function text = outcome(code)
% The column header identifies which recovery criterion was tested.
if ismember(code,{'SustainedOperationalRecovery','SustainedAccuracyRecovery'})
    text = 'Sustained';
else
    text = regexprep(code,'(?<=[a-z])(?=[A-Z])',' ');
end
end

function text = window(v)
last = num(v(2)); if ~isfinite(v(2)), last = 'end'; end
text = [num(v(1)) ' - ' last];
end
function text = num(v)
text = '-'; if isscalar(v) && isfinite(v), text = sprintf('%.6g',v); end
end

function ensemble(parent,folder,m,api,ui)
g = ui.grid(parent,{30,48,'1x',82},{'1x'}); g.Padding = [10 8 10 8];
bar = ui.grid(g,{30},{'1x',146});
ui.label(bar,sprintf('%s   /   %s   /   %d valid (incl. partial)   /   %d failed', ...
    m.MCID,m.Status,m.ValidTrials,m.FailedTrials),true);
open = ui.button(bar,'Open trial','Select a row and inspect its saved experiment here. No trial is rerun.',@openTrial);
open.Enable = 'off'; selected = '';
mode = 'Serial';
if m.ParallelExecuted, mode = 'Parallel'; elseif m.ParallelRequested, mode = 'Serial fallback'; end
ui.label(g,[mode '   /   ' m.SourceNote]);
t = ui.table(g,{'Seed','Experiment','Status','Error'},{92,260,130,'auto'}, ...
    'Each seed is a separate trial. Click a row to enable Open trial if the saved experiment is available.');
rows = cell(numel(m.Trials),4);
for i = 1:numel(m.Trials)
    r = m.Trials(i); rows(i,:) = {sprintf('%d',r.Seed),r.ExperimentID,r.Status,r.ErrorMessage};
end
t.Data = rows; t.CellSelectionCallback = @chooseTrial;
summary = ui.note(g,'Reference EKF statistics use distinct trials. ANEES is mean normalized estimation error squared divided by degrees of freedom.');
cache = getappdata(ancestor(parent,'figure'),'VyomMCStats');
if isstruct(cache) && strcmp(cache.Folder,folder)
    p = cache.Summary.ReferenceBranch.Position3DRMSE_m;
    e = cache.Summary.FixedTimeEnsemble;
    summary.Value = {sprintf('Reference EKF: %d trials with 3D RMS. Mean %s m, median %s m, standard deviation %s m.', ...
        p.N,num(p.Mean),num(p.Median),num(p.Std)),['Fixed-time ANEES: ' e.Status]};
    if strcmp(e.Status,'Assessed')
        summary.Value{end+1} = sprintf('%d trials | ANEES range %.4g to %.4g | 95%% band %.4g to %.4g', ...
            e.ValidTrialCount,min(e.ANEES),max(e.ANEES),e.Band95Lower,e.Band95Upper);
    end
else
    summary.Value = {'The saved manifest contains trial outcomes, not ensemble statistics. Select a trial to inspect its branch results.'};
end
    function chooseTrial(~,event)
        open.Enable = 'off'; selected = '';
        if isempty(event.Indices), return; end
        id = rows{event.Indices(1),2};
        if isempty(regexp(id,'^[A-Za-z0-9_-]+$','once')), return; end
        selected = fullfile(fileparts(folder),id);
        open.Enable = isfile(fullfile(selected,'ExperimentManifest.json'));
    end
    function openTrial(~,~)
        delete(g);
        sub = ui.grid(parent,{28,'1x'},{'1x'});
        ui.button(sub,'Back to Monte Carlo trials','Return to the trial list for this ensemble.',@back);
        box = uipanel(sub,'BorderType','none','BackgroundColor',[.07 .08 .10]);
        vyom.ui.faultResults(box,selected,api,ui);
    end
    function back(~,~)
        delete(parent.Children); vyom.ui.faultResults(parent,folder,api,ui);
    end
end
