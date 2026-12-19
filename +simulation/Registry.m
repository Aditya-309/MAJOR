function out = Registry(action, arg)
%REGISTRY Human-readable names and paths for immutable experiment identities.
% production/Simulation/ExperimentRegistry.json is derived metadata: the B12
% UUID in each manifest stays authoritative. Legacy UUID directories resolve
% unchanged. Archived copies resolve read-only and never enter the default
% active list. Actions: reserve(b), resolve(id), where(id), entries(), archive().
if nargin < 2, arg = []; end
switch action
    case 'reserve', out = reserve(arg);
    case 'resolve', out = resolve(char(arg));
    case 'where', out = where(char(arg));
    case 'entries', out = readStore().Experiments;
    case 'archive', out = archiveList();
    otherwise, error('Simulation:Registry:Action', 'Unknown registry action.');
end
end

function e = blank() %#ok<STOUT>
e = struct('ID', '', 'Sequence', 0, 'Name', '', 'RelPath', '', 'Category', '', ...
    'Provenance', '', 'Created', '', 'Type', '', 'Parent', '', 'Root', '', 'ShortID', '');
end

function file = regFile()
file = simulation.SafePath('store', 'ExperimentRegistry.json');
end

function r = readStore()
file = regFile();
if isfile(file)
    try
        r = jsondecode(fileread(file));
    catch
        r = [];
    end
    if isempty(r) && isfile([file '.bak'])
        try, r = jsondecode(fileread([file '.bak'])); catch, r = []; end
    end
    if isempty(r), error('Simulation:Registry:Read', 'Registry is unreadable.'); end
else
    r = struct('Version', '12.2', 'NextSequence', 1);
end
if ~isfield(r, 'Experiments') || isempty(r.Experiments), r.Experiments = blank(); r.Experiments([]) = []; end
% Drop bootstrap blank rows on read (derived registry; no user data touched).
if ~isempty(r.Experiments)
    keepRow = ~cellfun(@isempty, {r.Experiments.ID});
    r.Experiments = r.Experiments(keepRow);
end
base = blank(); want = fieldnames(base);
for i = 1:numel(r.Experiments)
    for k = 1:numel(want)
        if ~isfield(r.Experiments, want{k}), [r.Experiments.(want{k})] = deal(base.(want{k})); end
    end
end
r.Experiments = orderfields(r.Experiments, base);
if ~isfield(r, 'NextSequence') || isempty(r.NextSequence), r.NextSequence = numel(r.Experiments) + 1; end
end

function writeStore(r)
file = regFile();
java.io.File(fileparts(file)).mkdirs();
tmp = sprintf('%s.%s.part', file, char(java.util.UUID.randomUUID()));
fid = fopen(tmp, 'wb'); assert(fid >= 0, 'Simulation:Registry:Write', 'Cannot write registry.');
cl = onCleanup(@() fclose(fid));
s = unicode2native(jsonencode(r), 'UTF-8'); assert(fwrite(fid, s) == numel(s));
clear cl
check = jsondecode(fileread(tmp)); assert(check.NextSequence == r.NextSequence);
if isfile(file)
    copyfile(file, [file '.bak']); % last-good copy for crash recovery
end
[ok, msg] = movefile(tmp, file, 'f'); % single-step replace; never delete first
assert(ok, 'Simulation:Registry:Write', 'Cannot commit registry: %s', msg);
end

function e = reserve(b)
release = acquire();
un = onCleanup(release);
r = readStore();
id = b.ID; k = find(strcmp({r.Experiments.ID}, id), 1);
if ~isempty(k), e = r.Experiments(k); return; end
e = blank();
e.ID = id; e.Sequence = r.NextSequence; r.NextSequence = r.NextSequence + 1;
e.Name = sprintf('SIM%03d_%s', e.Sequence, simulation.ExperimentName(b));
e.Category = categoryOf(b);
taken = unique([{r.Experiments.Name} {r.Experiments.RelPath}]);
n = 0; base = e.Name;
while any(strcmp(taken, e.Name)) || any(strcmp(taken, [e.Category '/' e.Name]))
    n = n + 1; e.Name = sprintf('%s_%s%d', base, lower(id(5:6)), n);
end
e.RelPath = [e.Category '/' e.Name];
e.ShortID = id(5:12);
if isfield(b, 'Provenance') && ~isempty(b.Provenance), e.Provenance = char(b.Provenance); else, e.Provenance = 'user'; end
e.Created = char(datetime('now', 'TimeZone', 'UTC', 'Format', "yyyy-MM-dd'T'HH:mm:ss.SSS'Z'"));
e.Type = b.Type; e.Parent = b.Parent;
if isfield(b, 'Root'), e.Root = b.Root; end
r.Experiments(end+1) = e;
writeStore(r);
clear un
end

function release = acquire()
% Advisory lock so concurrent writers cannot interleave read-modify-write.
lock = [regFile() '.lock'];
java.io.File(fileparts(lock)).mkdirs();
for i = 1:120
    if java.io.File(lock).createNewFile(), release = @() safeDelete(lock); return; end
    d = dir(lock);
    if ~isempty(d) && (now - d(1).datenum) * 86400 > 60
        safeDelete(lock); continue
    end
    pause(0.25);
end
error('Simulation:Registry:Lock', 'Experiment registry is busy. Try again.');
end

function safeDelete(f)
try, java.io.File(f).delete(); catch, end
end

function c = categoryOf(b)
if (isfield(b, 'Analysis') && isstruct(b.Analysis) && isfield(b.Analysis, 'Origin')) || ...
        (isfield(b, 'Forecast') && ~isempty(b.Forecast))
    c = '05_Prediction';
elseif isfield(b, 'Analysis') && isstruct(b.Analysis) && isfield(b.Analysis, 'WindHalfWidth')
    c = '06_MonteCarlo';
else
    switch b.Type
        case {'Baseline', 'Replay'}, c = '01_Baseline';
        case 'Physical', c = '02_Physical';
        case 'Navigation', c = '03_Navigation';
        case 'Combined', c = '04_Combined';
        otherwise, c = '01_Baseline';
    end
end
end

function w = where(id)
assert(~isempty(regexp(id, '^B12_[a-f0-9-]{36}$', 'once')), 'Simulation:Registry:ID', 'Invalid experiment ID.');
r = readStore();
k = find(strcmp({r.Experiments.ID}, id), 1);
if ~isempty(k)
    p = applyPath(r.Experiments(k).RelPath);
    if isfile(fullfile(p, 'Manifest.json'))
        w = struct('Scope', 'active', 'Path', p, 'RelPath', r.Experiments(k).RelPath, 'Name', r.Experiments(k).Name);
        return
    end
end
p = simulation.SafePath('store', id);
if isfile(fullfile(p, 'Manifest.json'))
    w = struct('Scope', 'legacy', 'Path', p, 'RelPath', id, 'Name', id);
    return
end
persistent arch archAt
if isempty(arch) || isempty(archAt) || seconds(datetime('now') - archAt) > 30
    arch = archiveList(); archAt = datetime('now'); % bounded cache, never stale
end
k = find(strcmp({arch.ID}, id), 1);
if ~isempty(k)
    w = struct('Scope', 'archive', 'Path', arch(k).Path, 'RelPath', arch(k).RelPath, 'Name', arch(k).Name);
    return
end
error('Simulation:Registry:Unknown', 'Experiment %s is not in the active library, legacy store or archive.', id);
end

function p = resolve(id)
w = where(id); p = w.Path;
end

function list = archiveList()
root = simulation.SafePath('archive');
list = struct('ID', {}, 'Name', {}, 'Path', {}, 'RelPath', {}, 'Block', {});
if ~isfolder(root), return; end
blocks = dir(root); blocks = blocks([blocks.isdir] & ~startsWith({blocks.name}, '.'));
for i = 1:numel(blocks)
    here = fullfile(root, blocks(i).name);
    mfs = [dir(fullfile(here, '*', 'Manifest.json')); dir(fullfile(here, '*', '*', 'Manifest.json'))];
    for k = 1:numel(mfs)
        try
            s = jsondecode(fileread(fullfile(mfs(k).folder, mfs(k).name)));
        catch, continue; end
        if isfield(s, 'ID') && ~isempty(regexp(s.ID, '^B12_[a-f0-9-]{36}$', 'once')) && strcmp(s.Status, 'Completed') ...
                && isfield(s, 'Result') && strcmp(s.Result, 'Result.mat') && ~any(strcmp({list.ID}, s.ID))
            p = mfs(k).folder;
            base = [root filesep];
            if startsWith(p, base), rest = p(numel(base) + 1 : end); else, rest = p; end
            rel = strrep(rest, '\', '/'); % relative to the archive root: block/folder
            name = s.ID; if isfield(s, 'HumanName') && ~isempty(s.HumanName), name = s.HumanName; end
            list(end+1) = struct('ID', s.ID, 'Name', name, 'Path', p, 'RelPath', rel, 'Block', blocks(i).name); %#ok<AGROW>
        end
    end
end
end

function p = applyPath(rel)
parts = strsplit(rel, '/');
p = simulation.SafePath('store', parts{:});
end
