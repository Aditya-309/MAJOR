function out = ExperimentCatalog(scope)
%EXPERIMENTCATALOG Regenerate ExperimentIndex.csv/.json/.html in the active store.
% The catalog is derived metadata only: manifests and Result.mat remain
% authoritative and are never rewritten. Self-contained HTML, no web access.
if nargin < 1, scope = 'active'; end
m = simulation.DiscoverExperiments(scope);
names = containers.Map('KeyType', 'char', 'ValueType', 'char');
for i = 1:numel(m), names(m(i).ID) = m(i).Name; end
a = simulation.Registry('archive');
for i = 1:numel(a)
    if ~isKey(names, a(i).ID), names(a(i).ID) = a(i).Name; end
end
rows = struct([]);
for i = 1:numel(m)
    s = m(i); c = s.Config;
    r = struct('Sequence', 0, 'Name', s.Name, 'ShortID', s.ID(5:12), 'ID', s.ID, ...
        'Type', s.Type, 'Category', head(s.RelPath), 'Scenario', sprintf('S%d %s', c.Selector, c.Scenario), ...
        'Source', c.RunID, 'Span_s', c.End, 'Dt_s', c.Dt, 'Events', eventText(s.Events), ...
        'Selection', s.Selection, 'Forecast', forecastText(s.Analysis), 'Created', s.Created, ...
        'Provenance', '', 'Status', s.Status, 'Parent', s.Parent, 'ParentName', lookup(names, s.Parent), ...
        'Root', s.Root, 'RootName', lookup(names, s.Root), 'Scope', s.Scope, 'RelPath', s.RelPath, ...
        'Maximum_m', NaN, 'Final_m', NaN, 'EndpointError_m', NaN, 'ResultFileSHA256', '', ...
        'DigestSHA256', s.SHA256);
    if isfield(s, 'Sequence') && ~isempty(s.Sequence), r.Sequence = s.Sequence; end
    if isfield(s, 'Provenance') && ~isempty(s.Provenance), r.Provenance = s.Provenance; end
    if isfield(s, 'Summary') && isstruct(s.Summary)
        r = metric(r, s.Summary, 'Maximum_m'); r = metric(r, s.Summary, 'Final_m');
        if isfield(s.Summary, 'EndpointError_m'), r.EndpointError_m = s.Summary.EndpointError_m; end
    end
    if isfield(s, 'ResultFileSHA256') && ~isempty(s.ResultFileSHA256), r.ResultFileSHA256 = s.ResultFileSHA256; end
    if isempty(rows), rows = r; else, rows(end+1) = r; end %#ok<AGROW>
end
root = simulation.SafePath('store');
csvPath = fullfile(root, 'ExperimentIndex.csv');
fid = fopen(csvPath, 'wb'); assert(fid >= 0, 'Simulation:Catalog:Write', 'Cannot write catalog.');
cl = onCleanup(@() fclose(fid));
cols = fieldnames(rows)';
fprintf(fid, '%s\n', strjoin(cols, ','));
for i = 1:numel(rows)
    for k = 1:numel(cols)
        v = rows(i).(cols{k});
        if ischar(v) || isstring(v), s = char(v); else, s = sprintf('%.10g', v); end
        if any(s == ','), s = ['"' strrep(s, '"', '''') '"']; end
        if k < numel(cols), fprintf(fid, '%s,', s); else, fprintf(fid, '%s\n', s); end
    end
end
clear cl
jsonPath = fullfile(root, 'ExperimentIndex.json');
fid = fopen(jsonPath, 'wb'); assert(fid >= 0); cl = onCleanup(@() fclose(fid));
txt = jsonencode(struct('Version', '12.1', 'Scope', scope, 'Generated', char(datetime('now', 'TimeZone', 'UTC', ...
    'Format', "yyyy-MM-dd'T'HH:mm:ss.SSS'Z'")), 'Count', numel(rows), 'Experiments', rows));
bytes = unicode2native(txt, 'UTF-8'); assert(fwrite(fid, bytes) == numel(bytes)); clear cl
htmlPath = fullfile(root, 'ExperimentIndex.html');
fid = fopen(htmlPath, 'wb'); assert(fid >= 0); cl = onCleanup(@() fclose(fid));
w(fid, '<!DOCTYPE html><html><head><meta charset="utf-8"><title>MAJOR Block 12 experiment index</title>');
w(fid, '<style>body{background:#121212;color:#FFFFFF;font:14px/1.5 "Segoe UI",Arial;margin:24px}');
w(fid, 'h1,h2{color:#F97316}table{border-collapse:collapse;width:100%;margin:12px 0}');
w(fid, 'th{background:#30343B;color:#F97316;text-align:left;padding:6px 8px}');
w(fid, 'td{border-bottom:1px solid #30343B;padding:5px 8px;vertical-align:top}');
w(fid, 'code{color:#F97316}.m{color:#C9D0DA}tr:hover td{background:#1B1D21}</style></head><body>');
w(fid, '<h1>MAJOR Block 12 experiment index</h1>');
w(fid, '<p class="m">Derived catalog, generated %s. Manifests and Result.mat are authoritative; regenerate with simulation.ExperimentCatalog().</p>', txt(9:31));
cats = unique({rows.Category}, 'stable');
w(fid, '<p class="m">');
for k = 1:numel(cats), w(fid, '<a href="#%s" style="color:#F97316">%s</a>  ', cats{k}, cats{k}); end
w(fid, '</p>');
for k = 1:numel(cats)
    w(fid, '<h2 id="%s">%s</h2><table><tr><th>Name</th><th>Type</th><th>Scenario</th><th>Source</th><th>Span s</th><th>Events</th><th>Selection</th><th>Forecast</th><th>Created</th><th>Provenance</th><th>Metrics m</th><th>Short ID</th><th>Immutable ID</th><th>Folder</th></tr>', cats{k}, cats{k});
    for i = 1:numel(rows)
        if ~strcmp(rows(i).Category, cats{k}), continue; end
        w(fid, '<tr><td><b>%s</b></td><td>%s</td><td>%s</td><td>%s</td><td>%.8g</td><td>%s</td><td>%s</td><td>%s</td><td>%s</td><td>%s</td><td>max %.6g / final %.6g / fc %.6g</td><td><code>%s</code></td><td><code>%s</code></td><td><code>%s</code></td></tr>', ...
            rows(i).Name, rows(i).Type, rows(i).Scenario, rows(i).Source, rows(i).Span_s, ...
            rows(i).Events, rows(i).Selection, rows(i).Forecast, rows(i).Created, rows(i).Provenance, ...
            rows(i).Maximum_m, rows(i).Final_m, rows(i).EndpointError_m, rows(i).ShortID, rows(i).ID, rows(i).RelPath);
    end
    w(fid, '</table>');
end
w(fid, '</body></html>');
clear cl
out = struct('Count', numel(rows), 'CSV', csvPath, 'JSON', jsonPath, 'HTML', htmlPath);
fprintf('C12 catalog %d experiments -> %s\n', out.Count, out.HTML);
end
function w(fid, varargin)
fprintf(fid, [varargin{1} '\n'], varargin{2:end});
end
function s = head(rel)
s = rel;
if contains(rel, '/'), s = extractBefore(rel, '/'); end
end
function s = lookup(map, id)
s = '';
if isempty(id), return; end
if isKey(map, id), s = map(id); end
end
function r = metric(r, sumry, name)
if isfield(sumry, name) && ~isempty(sumry.(name)), r.(name) = sumry.(name); end
end
function s = eventText(events)
if isempty(events), s = 'none'; return; end
parts = cell(1, numel(events));
for i = 1:numel(events)
    e = events(i);
    parts{i} = sprintf('%s T%.6g s V%.6g %s D%.6g s', e.Kind, e.Start, e.Value, e.Shape, e.Duration);
end
s = strjoin(parts, '; ');
end
function s = forecastText(a)
s = 'none';
if isstruct(a) && isfield(a, 'Origin')
    s = sprintf('T%.6g s H%.6g s %s MC%d', a.Origin, a.Horizon, a.Filter, round(a.Count));
elseif isstruct(a) && isfield(a, 'WindHalfWidth')
    n = 20; if isfield(a, 'Count'), n = a.Count; end
    s = sprintf('physical ensemble MC%d', round(n));
end
end
