function entries = catalog(root,scope)
%CATALOG Read saved identities and JSON metadata only. No index generation.
% Optional scope limits I/O for one library page. Store identifies the archive
% block, not an override for MAJOR_SIM_STORE. Resolve playback by Sim alone.
if nargin < 2, scope = 'All'; end
entries = repmat(record('','',false),0,1);
if ~strcmp(scope,'Archives')
    prod = fullfile(root,'production');
    entries = production(prod,false);
    entries = [entries; experiments(fullfile(prod,'Resilience'),false,metadata(fullfile(prod,'RunRegistry.json'))); ...
        simulations(fullfile(prod,'Simulation'),false)];
end
if ~strcmp(scope,'Active')
    arc = fullfile(fileparts(root),'MAJOR_ARCHIVE');
    hist = production(fullfile(arc,'Historical_Runtime_Outputs','production'),true);
    source = metadata(fullfile(root,'production','RunRegistry.json'));
    entries = [entries; hist; experiments(fullfile(arc,'Resilience'),true,source)];
    tests = fullfile(arc,'TestArtifacts','Block11_20261213');
    for part = {'f03_resilience','Task3_Performance'}
        entries = [entries; experiments(fullfile(tests,part{1}),true,source)]; %#ok<AGROW>
    end
    blocks = dir(fullfile(arc,'Simulation','*'));
    for k = 1:numel(blocks)
        b = blocks(k);
        if ~b.isdir || startsWith(b.name,'.') || endsWith(b.name,'_RetiredActive'), continue; end
        group = simulations(fullfile(b.folder,b.name),true);
        % Historical copies may repeat an immutable ID. Keep the first store,
        % matching the resolver's archive order rather than listing mirrors.
        group = group(~ismember({group.Sim},{entries([entries.Archive]).Sim}));
        entries = [entries; group(:)]; %#ok<AGROW>
    end
end
end

function e = record(kind,id,archive)
e = struct('Kind',kind,'ID',id,'Run','','PP','','ES','','ResDir','','Sim','', ...
    'Archive',archive,'Store','','Status','','Summary','','Detail','');
end

function rows = production(base,archive)
rows = repmat(record('','',archive),0,1);
registry = metadata(fullfile(base,'RunRegistry.json'));
runs = getv(registry,'Runs');
for i = 1:numel(runs)
    r = runs(i); run = textof(r,'RunID');
    if isempty(regexp(run,'^Run_[0-9]+_[0-9]{8}_[0-9]{6}$','once')) || ...
            ~strcmpi(textof(r,'Status'),'REGISTERED'), continue; end
    e = record('Run',run,archive); e.Run = run; e.Status = r.Status;
    folder = fullfile(base,'Runs',run);
    m = metadata(fullfile(folder,'RunMetadata.json'));
    if ~strcmp(textof(m,'Run.RunID'),run), m = struct; e.Status = 'Unavailable'; end
    scenario = displayOf(r,'ScenarioName');
    g = getv(m,'GenerationConfig');
    span = textof(g,'Scenario.TimelineEnd_s');
    e.Summary = scenario;
    if ~isempty(span), e.Summary = [scenario '  /  ' span ' s']; end
    context = {['Scenario: ' scenario]; ['Noise seed: ' seedText(g,'RNG.NoiseSeed')]; ...
        ['Corruption: ' severity(getv(g,'Corruption'))]; ...
        ['Scenario events: ' declared(getv(g,'Scenario.DeclaredEvents'))]};
    truth = isfile(fullfile(folder,'GroundTruth','GroundTruthTelemetry.mat'));
    sensors = isfile(fullfile(folder,'RealisticSensorTelemetry','RealisticSensorTelemetry.mat'));
    available = {'Run metadata'};
    if truth, available{end+1} = 'truth'; end %#ok<AGROW>
    if sensors, available{end+1} = 'sensor data'; end %#ok<AGROW>
    e.Detail = detail(e,context,strjoin(available,', '), ...
        {['Registered: ' displayOf(r,'RegisteredAt')]; ['Source: ' folder]});
    rows(end+1,1) = e; %#ok<AGROW>
    for kind = {'Preprocessing','Estimation'}
        pp = strcmp(kind{1},'Preprocessing');
        if pp
            tree = 'Preprocessed'; code = 'PP'; artifact = 'PreprocessedData.mat';
        else
            tree = 'Estimation'; code = 'ES'; artifact = 'EstimationResults.mat';
        end
        files = dir(fullfile(base,tree,run,'*',[kind{1} 'Report.json']));
        for j = 1:numel(files)
            path = files(j).folder; [~,id] = fileparts(path);
            if ~revision(id,run,code), continue; end
            report = metadata(fullfile(path,files(j).name));
            info = getv(report,'RunInfo');
            v = record(kind{1},id,archive); v.Run = run;
            v.PP = textof(info,'PreprocessID'); v.Status = textof(info,'Status');
            valid = strcmp(textof(info,'RunID'),run) && revision(v.PP,run,'PP');
            if pp
                valid = valid && strcmp(id,v.PP);
                analysis = ['Quality report  /  Alignment: ' displayOf(report,'Alignment.Status')];
                v.Summary = scenario;
            else
                v.ES = textof(info,'EstimationID');
                valid = valid && strcmp(id,v.ES) && any(strcmp({rows.PP},v.PP) & strcmp({rows.Kind},'Preprocessing'));
                chains = {};
                for f = {'EKF','UKF'}
                    steps = getv(report,['Forward.' f{1} '.Steps']);
                    if isnumeric(steps) && isscalar(steps) && steps > 0, chains{end+1} = f{1}; end %#ok<AGROW>
                end
                v.Summary = strjoin([{scenario} chains], '  /  ');
                analysis = ['Estimation report  /  Forward: ' strjoin(chains,' + ')];
            end
            if ~valid, continue; end % never choose another PP by date or proximity
            if isfile(fullfile(path,artifact))
                presence = 'saved data';
            else
                presence = 'report only';
            end
            v.Detail = detail(v,context,[analysis '  /  ' presence],{['Source: ' path]});
            rows(end+1,1) = v; %#ok<AGROW>
        end
    end
end
end

function ok = revision(id,run,kind)
ok = ~isempty(regexp(id,['^' run '__' kind '_[0-9]{8}_[0-9]{6}_[0-9]{2}$'],'once'));
end

function rows = experiments(base,archive,source)
rows = repmat(record('','',archive),0,1);
files = dir(fullfile(base,'*','ExperimentManifest.json'));
for k = 1:numel(files)
    path = files(k).folder; [~,folder] = fileparts(path);
    m = metadata(fullfile(path,files(k).name));
    id = textof(m,'ExperimentID'); mc = isempty(id);
    if mc, id = textof(m,'MCID'); end
    if ~strcmp(folder,id) || isempty(regexp(id,'^(EXP|MC)_[A-Za-z0-9_-]+$','once')), continue; end
    e = record('Resilience',id,archive); e.ResDir = path; e.Status = textof(m,'Status');
    e.Run = textof(m,'Source.RunID');
    notes = {['Source: ' path]; ['Manifest version: ' displayOf(m,'SchemaVersion')]};
    if mc
        e.Summary = 'Navigation resilience  /  Monte Carlo';
        context = {['Seeds: ' seedText(m,'Seeds')]; ['Valid trials: ' displayOf(m,'ValidTrials')]; ...
            ['Failed trials: ' displayOf(m,'FailedTrials')]};
        available = 'Trial summary';
    else
        scenario = textof(m,'Source.ScenarioName');
        if isempty(scenario)
            runs = getv(source,'Runs');
            if isstruct(runs) && isfield(runs,'RunID')
                match = find(strcmp({runs.RunID},e.Run),1);
                if ~isempty(match), scenario = textof(runs(match),'ScenarioName'); end
            end
        end
        if isempty(scenario), scenario = 'Scenario not recorded'; end
        events = eventText(getv(m,'RequestedEvents'));
        e.Summary = [scenario '  /  ' events];
        context = {['Scenario: ' scenario]; ['Events requested: ' events]; ...
            ['Estimators: ' displayOf(m,'EstimatorSelection')]; ...
            ['Source noise seed: ' seedText(m,'SeedProvenance.SourceNoiseSeed')]; ...
            ['Configured corruption: ' severity(getv(m,'Configuration.Source.Corruption'))]};
        branches = getv(m,'Branches'); labels = cell(1,numel(branches));
        for j = 1:numel(branches)
            b = branches(j); labels{j} = [textof(b,'BranchID') ' ' textof(b,'Status')];
            notes{end+1,1} = [labels{j} '  /  ' textof(b,'PreprocessID') '  /  ' textof(b,'EstimationID')]; %#ok<AGROW>
        end
        available = 'Manifest';
        if ~isempty(labels), available = ['Branches: ' strjoin(labels,', ')]; end
        if ~isempty(dir(fullfile(path,'Analyses_*.json'))), available = [available '  /  saved analyses']; end %#ok<AGROW>
        if ~isempty(textof(m,'ErrorIdentifier')), notes{end+1,1} = textof(m,'ErrorIdentifier'); end %#ok<AGROW>
    end
    if ~strcmp(textof(m,'SchemaVersion'),'1.0'), e.Status = 'Incompatible'; end
    e.Detail = detail(e,context,available,notes);
    rows(end+1,1) = e; %#ok<AGROW>
end
end

function rows = simulations(store,archive)
rows = repmat(record('','',archive),0,1);
reg = metadata(fullfile(store,'ExperimentRegistry.json'));
slots = getv(reg,'Experiments');
slotIDs = {};
if isstruct(slots) && isfield(slots,'ID'), slotIDs = {slots.ID}; end
% Read the failure marker first. Registry paths and historical workspace
% strings are never traversed. Legacy archives use one level, current two.
files = [dir(fullfile(store,'*','Failed.json')); dir(fullfile(store,'*','*','Failed.json')); ...
    dir(fullfile(store,'*','Manifest.json')); dir(fullfile(store,'*','*','Manifest.json'))];
for i = 1:numel(files)+numel(slots)
    missing = i > numel(files);
    if missing
        m = slots(i-numel(files));
    else
        m = metadata(fullfile(files(i).folder,files(i).name));
    end
    id = textof(m,'ID');
    if isempty(regexp(id,'^B12_[a-f0-9-]{36}$','once')) || any(strcmp({rows.Sim},id)), continue; end
    % Match by immutable ID in this store, never by directory order.
    slot = find(strcmp(slotIDs,id),1);
    name = textof(m,'HumanName');
    if ~isempty(slot)
        registered = textof(slots(slot),'Name');
        if ~isempty(registered), name = registered; end
    end
    e = record('Simulation',id,archive); e.Sim = id;
    if archive, e.Store = store; end
    e.Status = textof(m,'Status');
    if missing
        e.Status = 'Incomplete';
    elseif strcmp(files(i).name,'Failed.json')
        e.Status = 'Failed';
    elseif ~strcmp(textof(m,'Version'),'12.1') || ~strcmp(textof(m,'Result'),'Result.mat')
        e.Status = 'Incompatible';
    elseif ~isfile(fullfile(files(i).folder,'Result.mat'))
        e.Status = 'Incomplete';
    end
    c = getv(m,'Config');
    if isequal(getv(c,'Registered'),true), e.Run = textof(c,'RunID'); end
    events = eventText(getv(m,'Events'));
    e.Summary = vyom.ui.simName(id,name);
    if strcmp(e.Summary,id)
        e.Summary = [id '  /  ' displayOf(m,'Type') '  /  ' displayOf(c,'Scenario')];
    end
    available = 'Metadata only';
    if strcmp(e.Status,'Completed')
        available = 'Playback';
        if ~isempty(textof(m,'Parent')), available = [available ', root comparison']; end %#ok<AGROW>
        if ~isempty(getv(m,'Summary.NavigationSource')), available = [available ', navigation']; end %#ok<AGROW>
        if ~isempty(getv(m,'Summary.ForecastModel')), available = [available ', forecast']; end %#ok<AGROW>
        count = getv(m,'Analysis.Count');
        if isnumeric(count) && isscalar(count) && count > 0
            available = [available ', ensemble requested: ' textof(m,'Analysis.Count')]; %#ok<AGROW>
        end
    end
    parent = textof(m,'Parent');
    if isempty(parent) && strcmp(textof(m,'Root'),id), parent = 'None (root)'; end
    scenario = regexprep(displayOf(c,'Scenario'),'([a-z])([A-Z])','$1 $2');
    context = {['Type: ' displayOf(m,'Type')]; ['Scenario: ' scenario '  /  end ' displayOf(c,'End') ' s']; ...
        ['Events: ' strrep(events,'GNSSLoss','GNSS loss')]; ['Estimator: ' displayOf(m,'Selection')]; ...
        ['Seed: ' seedText(c,'Seed')]; ['Corruption: ' severity(getv(c,'Corruption'))]};
    if ~isempty(textof(m,'Analysis.Origin')) && ~isempty(textof(m,'Analysis.Horizon'))
        context{7,1} = ['Forecast: origin ' textof(m,'Analysis.Origin') ' s  /  horizon ' textof(m,'Analysis.Horizon') ' s'];
    end
    notes = {['Saved name: ' name]; ['Parent: ' parent]; ['Root: ' textof(m,'Root')]; ...
        ['Scenario key: ' displayOf(c,'Scenario')]; ...
        ['Seed source: ' displayOf(c,'SeedSource')]; ['Created: ' textof(m,'Created')]; ['Source reference: ' textof(c,'RunID')]; ...
        ['Registered source: ' displayOf(c,'Registered')]; ['Step (s): ' displayOf(c,'Dt')]; ...
        ['Manifest: ' textof(m,'Version') '  /  ' displayOf(m,'FingerprintKind')]; ...
        ['Provenance: ' textof(m,'Provenance')]; ['Store: ' store]};
    for field = {'Reason','Events','Analysis','Summary.EstimationIDs','Fingerprint','ResultFileSHA256'}
        value = textof(m,field{1});
        if ~isempty(value), notes{end+1,1} = [field{1} ': ' value]; end %#ok<AGROW>
    end
    e.Detail = detail(e,context,available,notes);
    rows(end+1,1) = e; %#ok<AGROW>
end
end

function result = detail(e,context,available,notes)
compatibility = 'Pending verification on load.';
lines = {['Available: ' available]};
if e.Archive
    if strcmp(e.Kind,'Simulation') && strcmpi(e.Status,'Completed')
        access = 'Read-only archive · playback only. No branching or publishing.';
    elseif strcmp(e.Kind,'Resilience') && ~isempty(regexp(e.ID,'^EXP_|_T[0-9]+$','once'))
        access = 'Read-only archive · inspect saved branch reports only.';
    else
        access = 'Read-only archive · preview only.';
        compatibility = 'Not checked (preview only).';
    end
    lines{end+1,1} = access;
end
if ~any(strcmpi(e.Status,{'Registered','Success','Completed','Partial'}))
    compatibility = 'Unavailable for loading. Record retained as evidence.';
end
for key = {'Run','PP','ES'}
    v = e.(key{1});
    if ~isempty(v) && ~strcmp(v,e.ID), lines{end+1,1} = [key{1} ': ' v]; end %#ok<AGROW>
end
result = strjoin([{['Compatibility: ' compatibility]};lines;{''};context; ...
    {'';'Technical details';[e.Kind ': ' e.ID];['Status: ' e.Status]};notes],newline);
end

function s = eventText(events)
s = 'No events listed';
if ~isstruct(events) || isempty(events), return; end
parts = cell(1,numel(events));
for k = 1:numel(events)
    e = events(k);
    if isfield(e,'Kind')
        parts{k} = [textof(e,'Kind') ' at ' textof(e,'Start') ' s for ' textof(e,'Duration') ' s'];
    else
        parts{k} = [textof(e,'Type') ' ' textof(e,'Start_s') '-' textof(e,'End_s') ' s'];
    end
end
s = strjoin(parts,'; ');
end

function s = declared(events)
s = 'Not recorded';
if ~isstruct(events), return; end
names = fieldnames(events); parts = {};
for k = 1:numel(names)
    e = events.(names{k});
    if isequal(getv(e,'Enabled'),true)
        parts{end+1} = [names{k} ' ' textof(e,'Type') ' ' textof(e,'StartTime_s') '-' textof(e,'EndTime_s') ' s']; %#ok<AGROW>
    end
end
s = strjoin(parts,'; ');
if isempty(s), s = 'None enabled'; end
end

function s = severity(c)
parts = {};
for n = {'GNSS','IMU','Airspeed','Magnetometer'}
    v = textof(c,n{1});
    if isempty(v), v = textof(c,[n{1} '_percent']); end
    if ~isempty(v), parts{end+1} = [n{1} ' ' v '%']; end %#ok<AGROW>
end
s = strjoin(parts,', ');
if isempty(s), s = 'Not recorded'; end
end

function m = metadata(path)
m = struct;
if ~isfile(path), return; end
try
    % Reject links outside the named project/archival tree, including junctions.
    resolved = java.io.File(path).toPath().toRealPath(javaArray('java.nio.file.LinkOption',0));
    if ~strcmpi(char(resolved.toString()),path), return; end
    value = jsondecode(fileread(path));
    if isstruct(value) && isscalar(value), m = value; end
catch err
    warning('Vyom:Metadata','Cannot read metadata %s (%s).',path,err.identifier);
end
end

function v = getv(v,path)
for name = strsplit(path,'.')
    if ~isstruct(v) || ~isscalar(v) || ~isfield(v,name{1}), v = []; return; end
    v = v.(name{1});
end
end

function s = textof(m,path)
v = getv(m,path);
if isempty(v), s = '';
elseif ischar(v), s = v;
elseif isstring(v) || iscellstr(v), s = char(strjoin(v,', '));
elseif isnumeric(v) && isscalar(v) && ~isfinite(v), s = '';
else, s = jsonencode(v);
end
end

function s = displayOf(m,path)
s = textof(m,path);
if isempty(s), s = 'Not recorded'; end
end

function s = seedText(m,path)
v = getv(m,path);
if isnumeric(v) && isvector(v) && ~isempty(v) && all(isfinite(v) & v == fix(v))
    s = strjoin(compose('%.0f',v),', ');
else
    s = displayOf(m,path); % Never round a non-integer into a different seed.
end
end
