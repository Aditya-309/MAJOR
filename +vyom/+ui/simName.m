function title = simName(id,raw)
%SIMNAME Display the recorded simulation name, never a computed sequence.
% Catalog callers already have the human name. Other views need only the ID.
id = char(id);
if nargin > 1
    title = formatName(id,char(raw));
    return
end
title = id;
if isempty(regexp(id,'^B12_[a-f0-9-]{36}$','once')), return; end
persistent active archive blocks stamp
if isempty(active)
    root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
    active = registry(fullfile(root,'production','Simulation'));
    archive = java.io.File(fullfile(fileparts(root),'MAJOR_ARCHIVE','Simulation'));
end
[active,found,title] = lookup(active,id);
if found, return; end
% Only active misses need to check for new/removed archive blocks.
modified = archive.lastModified();
if ~isequal(stamp,modified)
    blocks = {};
    if modified ~= 0 && localPath(archive)
        list = dir(char(archive.getPath()));
        for k = 1:numel(list)
            b = list(k);
            if b.isdir && ~startsWith(b.name,'.') && ~endsWith(b.name,'_RetiredActive')
                blocks{end+1} = registry(fullfile(b.folder,b.name)); %#ok<AGROW>
            end
        end
    end
    stamp = modified;
end
for k = 1:numel(blocks)
    [blocks{k},found,title] = lookup(blocks{k},id);
    if found, return; end
end
end

function store = registry(folder)
store = struct('file',java.io.File(fullfile(folder,'ExperimentRegistry.json')), ...
    'stamp',[],'ids',{{}},'titles',{{}});
end

function [store,found,title] = lookup(store,id)
% Recheck cheap file metadata, not manifests or result files. A replaced,
% missing or unreadable registry must not keep supplying stale names.
f = store.file;
stamp = [f.lastModified() f.length()];
if ~isequal(stamp,store.stamp)
    store.ids = {}; store.titles = {}; store.stamp = [];
    if stamp(1) == 0
        store.stamp = stamp;
    elseif localPath(f)
        try
            data = jsondecode(fileread(char(f.getPath())));
            rows = data.Experiments;
            if isstruct(rows) && all(isfield(rows,{'ID','Name'}))
                valid = arrayfun(@(r) ischar(r.ID) && ischar(r.Name),rows);
                rows = rows(valid);
                store.ids = {rows.ID};
                store.titles = cellfun(@formatName,store.ids,{rows.Name},'UniformOutput',false);
            end
            store.stamp = stamp;
        catch
            % A concurrent registry replacement may be transient. Retry next call.
            store.ids = {}; store.titles = {};
        end
    end
end
match = find(strcmp(store.ids,id));
found = ~isempty(match);
title = id;
if isscalar(match), title = store.titles{match}; end
end

function ok = localPath(f)
ok = false;
try
    actual = f.toPath().toRealPath(javaArray('java.nio.file.LinkOption',0));
    ok = strcmpi(char(actual.toString()),char(f.getPath()));
catch
    % No display alias when the registry or archive cannot be resolved safely.
end
end

function title = formatName(id,raw)
title = id;
if isempty(regexp(raw,'^SIM\d+(_[A-Za-z0-9]+)*$','once')), return; end
parts = strsplit(raw,'_');
title = parts{1};
if numel(parts) < 4 || isempty(regexp(parts{2},'^S\d+$','once')) || ...
        isempty(regexp(parts{end},'^\d+(p\d+)?s$','once')), return; end
span = strrep(parts{end}(1:end-1),'p','.');
title = [title ' — ' parts{2} ' ' parts{3} ' — ' span ' s'];
% These are requests encoded in the registered name, not realized times.
for k=4:numel(parts)-1
    token=parts{k};time=regexp(token,'^([TDH])(\d+(?:p\d+)?)s$','tokens','once');
    if isempty(time)
        title=[title ' — ' strrep(token,'GNSSLoss','GNSS loss')]; %#ok<AGROW>
    else
        words={' at ',' for ',' horizon '};
        title=[title words{'TDH'==time{1}} strrep(time{2},'p','.') ' s']; %#ok<AGROW>
    end
end
end
