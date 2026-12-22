function out = resiliencePanel(parent,root,S,tab,api)
%RESILIENCEPANEL In-shell Block 11 experiment editor and saved-result viewer.
out = [];
ui = struct('grid',@layout,'label',@label,'button',@button,'select',@select, ...
    'edit',@edit,'check',@check,'table',@dataTable,'note',@note);
if strcmp(tab,'Results')
    vyom.ui.faultResults(parent,S.ResDir,api,ui);
else
    configure(parent,root,S,strcmp(tab,'Monte Carlo'),api,ui);
end
    function g = layout(p,rows,cols)
        g = uigridlayout(p,[numel(rows),numel(cols)],'RowHeight',rows, ...
            'ColumnWidth',cols,'Padding',[0 0 0 0],'RowSpacing',6, ...
            'ColumnSpacing',8,'BackgroundColor',[.07 .08 .10]);
    end
    function h = label(g,text,heading)
        h = uilabel(g,'Text',text,'FontColor',[.91 .93 .96],'WordWrap','on');
        if nargin == 3 && heading
            h.FontWeight = 'bold'; h.FontColor = [1 .63 .28]; h.FontSize = 14;
        end
    end
    function h = button(g,text,tip,cb)
        h = uibutton(g,'Text',text,'FontColor','white','BackgroundColor',[.19 .22 .27], ...
            'ButtonPushedFcn',cb);
        api.help(h,tip,{});
    end
    function h = select(g,items,tip,tips)
        h = uidropdown(g,'Items',items,'FontColor','white','BackgroundColor',[.17 .20 .25]);
        api.help(h,tip,reshape(tips,1,[]));
    end
    function h = edit(g,value,tip)
        h = uieditfield(g,'text','Value',value,'FontColor','white','BackgroundColor',[.13 .15 .19]);
        api.help(h,tip,{});
    end
    function h = check(g,text,value,tip)
        h = uicheckbox(g,'Text',text,'Value',value,'FontColor','white');
        api.help(h,tip,{});
    end
    function h = dataTable(g,columns,widths,tip)
        % R2024b also applies ForegroundColor to its light column headers.
        h = uitable(g,'ColumnName',columns,'ColumnWidth',widths,'RowName',{}, ...
            'BackgroundColor',[.95 .96 .98;.86 .89 .94],'ForegroundColor',[.07 .08 .10]);
        addStyle(h,uistyle('BackgroundColor',[.12 .14 .17],'FontColor',[.95 .96 .98]));
        api.help(h,tip,{});
    end
    function h = note(g,tip)
        h = uitextarea(g,'Editable','off','FontColor','white','BackgroundColor',[.10 .12 .15]);
        api.help(h,tip,{});
    end
end

function configure(parent,root,S,mc,api,ui)
base = resilience.ResilienceConfig();
catalog = vyom.ui.faultCatalog(base.Presets);
fig = ancestor(parent,'figure');
key = 'VyomResilienceDraft';
rows = {1,'60','240','',''};
idx = 1;
main = ui.grid(parent,{'1x',58},{'1x'});
main.Padding = [10 8 10 8];
body = ui.grid(main,{'1x'},{'1.15x','1x'}); body.ColumnSpacing = 20;
left = ui.grid(body,{30,126,24,30,30,30,30,60},{'1x'});
left.Scrollable = 'on';
head = ui.grid(left,{30},{'1x',82,80});
ui.label(head,'01   Fault windows',true);
ui.button(head,'Add','Append a new window. Type its start and end in flight seconds.',@append);
remove = ui.button(head,'Remove','Delete the selected window; at least one must remain.',@drop);
t = ui.table(left,{'#','Fault or preset','Start (s)','End (s)'},{34,'auto',76,76}, ...
    'Click a row to edit it below. Times use the flight clock, not elapsed time since the last fault.');
t.CellSelectionCallback = @choose;
caption = ui.label(left,'',true);
fault = ui.select(left,{catalog.Name},'Choose a loss, a sensor-model preset or a custom fault. Changing type resets its parameters.',{catalog.Tip});
fault.ValueChangedFcn = @changeType;
clock = ui.grid(left,{30},{78,'1x',74,'1x'});
ui.label(clock,'Start (s)');
start = ui.edit(clock,'','First eligible sample at or after this flight time. Keep GNSS available during initialization.');
ui.label(clock,'End (s)');
stop = ui.edit(clock,'','End is excluded. Enter Inf to include the final sample of the flight.');
params = ui.grid(left,{30},{146,'1x'});
first = ui.label(params,'');
a = ui.edit(params,'','Use the displayed units. For vectors enter one number for all axes or three space-separated numbers. Zero skips an axis.');
extra = ui.grid(left,{30},{146,'1x'});
second = ui.label(extra,'');
b = ui.edit(extra,'','Positive time in seconds: on-time after each off phase, spike interval, or transient length.');
hint = ui.label(left,'');
right = ui.grid(body,{30,30,30,30,30,30,24,30,30,30,30,48,30,32,32,32,32,32,32},{'1x'});
right.Scrollable = 'on';
ui.label(right,'02   Matched branches',true);
sourceRow = ui.grid(right,{30},{78,'1x'});
ui.label(sourceRow,'Source');
source = ui.select(sourceRow,{['Active: ' S.Run],'New: level cruise','New: climb','New: coordinated turn', ...
    'New: combined maneuver','New: wind disturbance','New: GPS outage reference','New: control failure'}, ...
    'New flights are generated and registered. Monte Carlo regenerates even an active scenario.', ...
    {'Replay the active registered run, or regenerate its scenario for independent trials.', ...
    'Generate straight and level cruise.','Generate a controlled climb.','Generate a coordinated turn.', ...
    'Generate a sequence of maneuvers.','Generate the wind-disturbance scenario.', ...
    'Generate the legacy scenario with its own GPS outage.','Generate simulated control failure.'});
if isempty(S.Run), source.Value = source.Items{2}; end
estRow = ui.grid(right,{30},{78,'1x',94,'1x'});
ui.label(estRow,'Estimator');
est = ui.select(estRow,{'Both','EKF','UKF'},'Use the same estimator selection in every branch.', ...
    {'Compare both filters on identical measurements.','Extended Kalman filter: linearized updates.', ...
    'Unscented Kalman filter: propagate sigma points.'});
ui.label(estRow,'Watch (fixes)');
watch = ui.edit(estRow,'3','Number of expected GNSS samples in the trailing mode monitor. A longer interval delays detection.');
branches = ui.grid(right,{30,30},{'1x','1x'}); branches.Layout.Row = [4 5];
ref = ui.check(branches,'GNSS reference',true,'Remove added GNSS faults but retain IMU and magnetic faults for a matched control.');
mag = ui.check(branches,'IMU + magnetometer',true,'Apply all requested faults; retain magnetic aiding unless explicitly affected.');
imu = ui.check(branches,'IMU only',true,'During complete GNSS denial also remove magnetic aiding. Without complete loss this is not a pure IMU comparison.');
healthy = ui.check(branches,'All healthy',true,'Adds a no-injected-fault control only when a non-GNSS fault is present.');
seedRow = ui.grid(right,{30},{78,'1x'});
if mc
    ui.label(seedRow,'MC seeds');
    seed = ui.edit(seedRow,'101 102','Distinct nonnegative integer seeds separated by spaces or commas. Each generates and registers an independent flight.');
    action = 'Run Monte Carlo';
else
    ui.label(seedRow,'Seed');
    seed = ui.edit(seedRow,num2str(base.Source.NoiseSeed,'%d'),'Integer used for stochastic faults and new-flight noise. Registered source noise is not replaced.');
    action = 'Run experiment';
end
ui.label(right,'03   Recovery criteria',true);
oper = ui.grid(right,{30},{116,70,'1x',58,'1x'});
op = ui.check(oper,'Operational',false,'Require sustained accepted satellite corrections. Leave one criterion blank to use only the other.');
ui.label(oper,'Dwell (s)');
od = ui.edit(oper,'','Minimum positive seconds of sustained service after the first correction.');
ui.label(oper,'Updates');
count = ui.edit(oper,'','Minimum number of accepted GNSS position or velocity updates, not elapsed samples.');
acc = ui.grid(right,{30},{116,70,'1x',58,'1x'});
accuracy = ui.check(acc,'Accuracy',false,'Use truth only after filtering to test the 3D position error against a user-defined threshold.');
ui.label(acc,'Bound (m)');
bound = ui.edit(acc,'','Positive maximum three-dimensional position error, in metres.');
ui.label(acc,'Hold (s)');
ad = ui.edit(acc,'','Optional positive time within the position bound. Blank means first entry.');
if mc
    parallel = ui.check(right,'Serial trials only',true,'Shared generation files require serialized trials. No worker pool will be launched.');
    parallel.Enable='off';
    ui.label(right,'Each seed creates a new registered flight. Valid trial counts can include partial results.');
else
    parallel = [];
    ui.label(right,'Unchecked criteria are not assessed.');
    ui.label(right,'GNSS supplies satellite fixes. The IMU tracks motion between fixes; the magnetometer helps estimate orientation.');
end
footer = ui.grid(main,{58},{'1x',108,156});
status = ui.note(footer,'Read validation messages here. No experiment starts until you confirm the run.');
ui.button(footer,'Validate','Check all windows, bounds where available and recovery settings without publishing.',@(~,~)submit(false));
go = ui.button(footer,action,'Review settings and confirm publication of the experiment and its branch results.',@(~,~)submit(true));
go.BackgroundColor = [1 .55 .18]; go.FontColor = [.07 .08 .1]; go.FontWeight = 'bold';
ui.label(right,'04   New flights only • extra corruption',true);
channel={'GNSS','IMU','Airspeed','Magnetometer'};extraFields=cell(1,4);
for channelIndex=1:4
    pair=ui.grid(right,{30},{144,'1x'});ui.label(pair,[channel{channelIndex} ' (%)']);
    extraFields{channelIndex}=ui.edit(pair,'0',[channel{channelIndex} ' extra corruption severity (0–100%). At zero nominal sensor noise still applies.']);
end
pair=ui.grid(right,{30},{144,'1x'});ui.label(pair,'Experiment label');
expLabel=ui.edit(pair,'VYOMAYAN','Provenance label for new registrations, not a run identifier.');
ui.button(right,'Use Defaults','Restore source, seed, nominal corruption and both filters. Preserve the fault windows.',@defaults);
shared = [{source,est,watch,ref,mag,imu,healthy,op,od,count,accuracy,bound,ad,expLabel} extraFields];
draft = struct('Root',root,'Run',S.Run,'Single',num2str(base.Source.NoiseSeed,'%d'),'Multi','101 102','Parallel',false);
old = getappdata(fig,key);
if isstruct(old) && isfield(old,'Root') && strcmp(old.Root,root) && strcmp(old.Run,S.Run)
    draft = old; rows = draft.Rows; idx = draft.Index;
    for k = 1:numel(shared), shared{k}.Value = draft.Values{k}; end
    if mc, seed.Value = draft.Multi; parallel.Value = true; else, seed.Value = draft.Single; end
end
controls = [shared,{start,stop,a,b,seed,parallel}];
for k = 1:numel(controls)
    if ~isempty(controls{k}), controls{k}.ValueChangedFcn = @commit; end
end
refresh();
    function refresh()
        caption.Text = sprintf('Editing window %d of %d',idx,size(rows,1));
        spec = catalog(rows{idx,1});
        fault.Value = spec.Name;
        start.Value = rows{idx,2}; stop.Value = rows{idx,3};
        a.Value = rows{idx,4}; b.Value = rows{idx,5};
        first.Text = spec.First; second.Text = spec.Second;
        if ~isempty(spec.First),api.help(a,[spec.First ': ' spec.Tip ' Use the units shown.'],{});end
        if ~isempty(spec.Second),api.help(b,[spec.Second ': ' spec.Tip ' Positive time in seconds.'],{});end
        a.Enable = ~isempty(spec.First); b.Enable = ~isempty(spec.Second);
        a.Visible = a.Enable; b.Visible = b.Enable;
        remove.Enable = size(rows,1)>1;
        hint.Text = spec.Tip;
        if startsWith(spec.First,{'N E D','X Y Z'})
            hint.Text = [hint.Text ' Enter one value or three separated by spaces; 0 skips an axis. Both uses the same numbers for both groups.'];
        end
        commit();
    end
    function commit(~,~)
        rows(idx,2:5) = {start.Value,stop.Value,a.Value,b.Value};
        data = [num2cell((1:size(rows,1))'),reshape({catalog([rows{:,1}]).Name},[],1),rows(:,2:3)];
        if ~isequal(data,t.Data), t.Data = data; end
        od.Enable = op.Value; count.Enable = op.Value;
        bound.Enable = accuracy.Value; ad.Enable = accuracy.Value;
        for j=1:numel(extraFields),extraFields{j}.Enable=mc||~strcmp(source.Value,source.Items{1});end
        expLabel.Enable=extraFields{1}.Enable;
        draft.Rows = rows; draft.Index = idx;
        draft.Values = cellfun(@(h)h.Value,shared,'UniformOutput',false);
        if mc, draft.Multi = seed.Value; draft.Parallel = parallel.Value; else, draft.Single = seed.Value; end
        setappdata(fig,key,draft);
        status.Value = {'Select a row to edit it. Edits apply immediately. End is excluded; Inf includes flight end. Validate before running.'};
    end
    function defaults(~,~)
        source.Value=source.Items{1+isempty(S.Run)};est.Value='Both';expLabel.Value='VYOMAYAN';
        if mc,seed.Value='101 102';else,seed.Value=num2str(base.Source.NoiseSeed,'%d');end
        for j=1:4,extraFields{j}.Value='0';end
        commit();
    end
    function choose(~,event)
        if isempty(event.Indices), return; end
        idx = event.Indices(1,1); refresh();
    end
    function changeType(~,~)
        n = find(strcmp(fault.Items,fault.Value),1);
        rows(idx,[1 4 5]) = {n,catalog(n).Default,''}; refresh();
    end
    function append(~,~)
        rows(end+1,:) = {1,'','','',''}; idx = size(rows,1); refresh();
    end
    function drop(~,~)
        if size(rows,1)>1, rows(idx,:) = []; idx = min(idx,size(rows,1)); refresh(); end
    end
    function submit(runNow)
        commit();
        try
            c = base; c.Output.Root = fullfile(root,'production','Resilience');
            scenario = find(strcmp(source.Items,source.Value),1)-1;
            if scenario == 0
                assert(~isempty(S.Run),'Select a registered run or a new scenario.');
                c.Source.RunID = S.Run;
            else
                c.Source.Mode = 'Generate'; c.Source.ScenarioSelector = scenario;
            end
            if mc || scenario>0
                c.Source.ExperimentLabel=strtrim(expLabel.Value);c.ExperimentLabel=c.Source.ExperimentLabel;
                assert(~isempty(c.ExperimentLabel),'Provide an experiment label for generated flights.');
                for j=1:4
                    severity=scalar(extraFields{j}.Value,channel{j});
                    assert(severity>=0&&severity<=100,'Extra corruption must be between 0 and 100 percent.');
                    c.Source.Corruption.(channel{j})=severity;
                end
            end
            if mc
                c.MC.Enabled = true; c.MC.Seeds = numbers(seed.Value,'Seeds');
                c.MC.Parallel = false;
                seeds = c.MC.Seeds;
            else
                c.Source.NoiseSeed = scalar(seed.Value,'Seed'); seeds = c.Source.NoiseSeed;
            end
            assert(all(seeds>=0 & seeds<=2^32-1 & seeds==fix(seeds)),'Use integer seeds in 0 to 4294967295.');
            if strcmp(est.Value,'Both'), c.Estimators = {'EKF','UKF'}; else, c.Estimators = {est.Value}; end
            c.Branches = struct('Reference',ref.Value,'IMUMag',mag.Value,'IMUOnly',imu.Value,'AllHealthy',healthy.Value);
            assert(mag.Value || imu.Value,'Choose IMU + magnetometer or IMU only to apply the requested faults.');
            c.ModeMonitoring.MonitoringInterval_samples = positive(watch.Value,'Watch interval',true);
            if op.Value
                c.Recovery.Operational = struct('Enabled',true,'Dwell_s',optional(od.Value,'Dwell',false), ...
                    'MinAcceptedUpdates',optional(count.Value,'Updates',true));
                c.ModeMonitoring.OperationalCriterion = c.Recovery.Operational;
            end
            if accuracy.Value
                c.Recovery.Accuracy.Enabled = true;
                c.Recovery.Accuracy.PositionBound_m = positive(bound.Value,'Position bound',false);
                c.Recovery.Accuracy.Dwell_s = optional(ad.Value,'Hold',false);
            end
            for j = 1:size(rows,1)
                c.Events(j) = makeEvent(catalog(rows{j,1}),rows(j,:),j);
            end
            limits = resilience.ResolveSourceBounds(c);
            if scenario == 0 && isempty(limits), error('Cannot read the active run timeline. Check the selected run.'); end
            check = resilience.ValidateExperimentConfig(c,limits);
            if ~check.Passed, error('%s',strjoin(check.Issues,' | ')); end
            msg = sprintf('%s | %s | %d window(s) | Seed(s): %s',source.Value,est.Value,numel(c.Events),seed.Value);
            if ~isempty(limits), msg = [msg sprintf(' | Flight %.3g to %.6g s',limits.StartTime_s,limits.EndTime_s)]; end
            for j=1:numel(c.Events)
                msg=[msg sprintf('\n%s: %.9g to %.9g s   %s',c.Events(j).Label,c.Events(j).Start_s,c.Events(j).End_s,vyom.ui.describeFields(c.Events(j).Params))]; %#ok<AGROW>
            end
            msg=[msg newline 'Branches: ' vyom.ui.describeFields(c.Branches) newline 'Recovery: ' vyom.ui.describeFields(c.Recovery)];
            if mc || scenario>0
                msg=[msg newline c.Source.ExperimentLabel ' • extra corruption (%): ' vyom.ui.describeFields(c.Source.Corruption)];
                msg = [msg sprintf('\nCreates %d NEW registered flight(s). Generated timelines are checked during execution.',numel(seeds))];
            end
            if mc, msg = [msg ' Fault randomization uses the first seed across trials.']; end
            status.Value = {['Valid settings. ' msg],strjoin(check.Warnings,' ')};
        catch ex
            status.Value = {['Invalid settings: ' ex.message]}; return
        end
        if runNow, api.run(action,msg,@()publish(c,fig)); end
    end
end

function result = publish(c,fig)
% Block 11 adds branch workspace paths. Never leave them in the shell.
original = path; restore = onCleanup(@()path(original));
if c.MC.Enabled
    r = resilience.RunResilienceMonteCarlo(c);
    folder = r.OutputDirectory;
    if isgraphics(fig), setappdata(fig,'VyomMCStats',struct('Folder',folder,'Summary',r.Summary)); end
else
    r = resilience.RunExperiment(c); folder = r.ExperimentDirectory;
end
m = resilience.LoadExperiment(folder);
assert(strcmp(m.Status,r.Status),'Saved experiment status does not match the completed request.');
assert(ismember(m.Status,{'COMPLETED','PARTIAL'}),'The result is incomplete. Inspect the saved identifier in Library.');
if c.MC.Enabled,identity=m.MCID;else,identity=m.ExperimentID;end
[~,saved]=fileparts(folder);assert(strcmp(identity,saved),'Saved experiment folder and manifest disagree.');
result = struct('ResDir',folder,'Message',['Block 11: ' r.Status]);
if ~c.MC.Enabled && strcmpi(c.Source.Mode,'Registered'),result.Run=m.Source.RunID;end
end

function e = makeEvent(spec,row,n)
name = sprintf('Window %d: ',n);
s = scalar(row{2},[name 'start']);
if strcmpi(strtrim(row{3}),'Inf'), f = Inf; else, f = scalar(row{3},[name 'end']); end
p = spec.Params;
if ~isempty(spec.Preset)
    p.Magnitude = p.Magnitude .* positive(row{4},[name 'factor'],false);
elseif strcmp(spec.Type,'GNSSIntermittent')
    if strcmp(p.Mode,'Periodic')
        p.OffDuration_s = positive(row{4},[name 'off duration'],false);
        p.OnDuration_s = positive(row{5},[name 'on duration'],false);
    else
        p.DropProbability = scalar(row{4},[name 'drop probability']);
    end
elseif ~isempty(spec.First)
    v = numbers(row{4},[name 'magnitude']);
    assert(ismember(numel(v),[1 3]),'%senter one or three magnitudes.',name);
    if startsWith(p.Kind,'Noise'), assert(all(v>=0),'%snoise cannot be negative.',name); end
    p.Magnitude = v;
    if strcmp(p.Kind,'Outlier'), p.OutlierPeriod_s = positive(row{5},[name 'period'],false); end
    if strcmp(p.Kind,'TransientDisturbance'), p.TransientDuration_s = positive(row{5},[name 'duration'],false); end
end
e = struct('Label',[name spec.Name],'Type',spec.Type,'Start_s',s,'End_s',f,'Preset',spec.Preset,'Params',p);
end

function v = numbers(text,name)
v = str2double(regexp(strtrim(text),'\s*,\s*|\s+','split'));
assert(~isempty(v) && isreal(v) && all(isfinite(v)),'%s requires finite real numbers.',name);
end
function v = scalar(text,name)
v = numbers(text,name); assert(isscalar(v),'%s requires one number.',name);
end
function v = positive(text,name,integer)
v = scalar(text,name); assert(v>0,'%s must be positive.',name);
if integer, assert(v==fix(v),'%s must be a whole number.',name); end
end
function v = optional(text,name,integer)
if isempty(strtrim(text)), v = []; else, v = positive(text,name,integer); end
end
