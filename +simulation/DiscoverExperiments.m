function m = DiscoverExperiments(scope)
%DISCOVEREXPERIMENTS List committed manifests. Full validation occurs on load.
% scope: 'active' (default: current library and legacy store), 'archive', 'all'.
% Archived experiments never appear in the default active listing.
if nargin < 1, scope = 'active'; end
assert(ismember(scope, {'active', 'archive', 'all'}), 'Simulation:Discover:Scope', 'Unknown scope.');
paths = {};
if ismember(scope, {'active', 'all'})
    s = simulation.SafePath('store');
    paths = [paths; collect(fullfile(s, '*', 'Manifest.json')); collect(fullfile(s, '*', '*', 'Manifest.json'))];
end
if ismember(scope, {'archive', 'all'})
    a = simulation.Registry('archive');
    for i = 1:numel(a), paths{end+1,1} = fullfile(a(i).Path, 'Manifest.json'); end %#ok<AGROW>
end
m = struct([]);
for i = 1:numel(paths)
    f = paths{i}; d = fileparts(f);
    try
        if isfile(fullfile(d, 'Failed.json')), continue; end
        s = jsondecode(fileread(f));
    catch, continue; end
    if ~isfield(s, 'ID') || ~isfield(s, 'Status') || isempty(regexp(s.ID, '^B12_[a-f0-9-]{36}$', 'once')), continue; end
    if ~strcmp(s.Status, 'Completed'), continue; end
    [~, folder] = fileparts(d);
    if startsWith(folder, 'B12_') && ~strcmp(folder, s.ID), continue; end
    name = s.ID;
    if isfield(s, 'HumanName') && ~isempty(s.HumanName), name = s.HumanName; end
    s.Name = name;
    s.RelPath = strrep(erase(d, [simulation.SafePath('store') filesep]), '\', '/');
    if isempty(s.RelPath), s.RelPath = folder; end
    s.Scope = 'active';
    if ~contains(d, simulation.SafePath('store')), s.Scope = 'archive'; end
    if isempty(m), m = s; else, m = alignAppend(m, s); end
end
end
function p = collect(pattern)
d = dir(pattern); p = {};
for i = 1:numel(d)
    if ~d(i).isdir, p{end+1,1} = fullfile(d(i).folder, d(i).name); end %#ok<AGROW>
end
end
function m = alignAppend(m, s)
f = fieldnames(m); g = fieldnames(s);
for k = 1:numel(g)
    if ~ismember(g{k}, f), [m.(g{k})] = deal([]); f = fieldnames(m); end
end
for k = 1:numel(f)
    if ~ismember(f{k}, g), s.(f{k}) = []; end
end
m(end+1) = orderfields(s, m(1));
end
