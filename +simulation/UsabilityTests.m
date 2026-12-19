function report = UsabilityTests()
%USABILITYTESTS Focused checks for the usability, storage and visualization
% correction. Read-only against the active library and archive; no experiment
% is created, renamed or modified here.
report = struct();
% 1. Verified initialization boundary from stored facts (demo reset at 2 s).
x = simulation.GetSimulationExport('B12_261ac1db-19f5-4358-b67e-9e788ec0eba4');
info = simulation.TrimInfo(x.Baseline);
assert(info.Verified && abs(info.Time_s - 2) < 1e-9 && info.Jump_m > 100 && info.AltitudeJump_m > 5);
fprintf('C12 UT trim boundary %.6g s jump %.6g m altitude %.6g m\n', info.Time_s, info.Jump_m, info.AltitudeJump_m);
% 2. Human-readable naming derived from stored facts.
m = struct('Config', x.Manifest.Config, 'Events', x.Manifest.Events, 'Selection', x.Manifest.Selection, ...
    'Analysis', x.Manifest.Analysis, 'Type', x.Manifest.Type, 'Parent', x.Manifest.Parent, 'Root', x.Manifest.Root);
nm = simulation.ExperimentName(m);
assert(contains(nm, 'S1_') && endsWith(nm, '30s') && isempty(regexp(nm, '[^A-Za-z0-9_]', 'once')));
fprintf('C12 UT derived name %s\n', nm);
% 3. Active library: unique readable names, no fixed experiment count.
% Acceptance never assumes an exact number of active experiments: ordinary
% user experiments may be present. Reference values are located by content.
d = simulation.DiscoverExperiments();
assert(~isempty(d), 'The active library must not be empty.');
names = {d.Name};
assert(numel(unique(names)) == numel(names), 'Experiment names must be unique.');
assert(all(cellfun(@(n) isempty(regexp(n, '[^A-Za-z0-9_]', 'once')), names)), ...
    'Names must be readable, file-system safe identifiers.');
report.Names = names;
for i = 1:numel(names), fprintf('C12 UT active %s | %s | %s\n', d(i).Name, d(i).RelPath, d(i).Type); end
% 4. Traceability fields, both fingerprint conventions, sidecars, export.
w = simulation.Registry('where', d(1).ID);
m2 = jsondecode(fileread(fullfile(w.Path, 'Manifest.json')));
if isfield(m2, 'ResultFileSHA256') && ~isempty(m2.ResultFileSHA256)
    assert(strcmp(m2.ResultFileSHA256, simulation.FileSHA256(fullfile(w.Path, 'Result.mat'))));
end
assert(strcmp(m2.SHA256, simulation.Digest('Result', {fullfile(w.Path, 'Result.mat')})));
assert(m2.Sequence >= 1 && strcmp(m2.HumanName, d(1).Name));
assert(isfield(d, 'Provenance') && strcmp(m2.Provenance, d(1).Provenance), 'Provenance must be self-consistent.');
assert(isfile(fullfile(w.Path, 'SUMMARY.md')) && isfile(fullfile(w.Path, 'events.csv')) && isfile(fullfile(w.Path, 'metrics.csv')));
x2 = simulation.GetSimulationExport(d(1).ID);
assert(strcmp(x2.Schema, 'MAJOR.Simulation/1.0') && strcmp(x2.Manifest.ID, d(1).ID));
fprintf('C12 UT traceability and export PASS %s\n', d(1).Name);
% 5. Reference numerical values (historical invariants).
by = containers.Map('KeyType', 'char', 'ValueType', 'char');
for i = 1:numel(d), by(d(i).Type) = d(i).ID; end
ref2 = []; ref3 = [];
for i = 1:numel(d)
    s = simulation.LoadExperiment(d(i).ID);
    if isfield(s.Summary, 'Final_m') && abs(s.Summary.Final_m - 3.898627) < 2e-4, ref2 = s; end
    if isfield(s.Summary, 'Final_m') && abs(s.Summary.Final_m - 0.819069) < 2e-4, ref3 = s; end
end
assert(~isempty(ref2) && ~isempty(ref3));
root3 = simulation.LoadExperiment(ref3.Root);
cmp = simulation.CompareTrajectories(root3.Track, ref3.Track);
assert(abs(cmp.Final - 4.671748) < 2e-4);
fprintf('C12 UT reference values parent %.7g root %.7g\n', ref3.Summary.Final_m, cmp.Final);
% 6. Read-only archive: discoverable, loadable, absent from active list.
ar = simulation.DiscoverExperiments('archive');
assert(numel(ar) >= 100);
ids = {d.ID};
assert(~any(ismember(ids, {ar.ID})), 'Archive experiment leaked into the active list.');
wa = simulation.Registry('where', 'B12_4b7825ac-18f0-45d7-9932-b266a622e813');
assert(strcmp(wa.Scope, 'archive'));
ba = simulation.LoadExperiment('B12_4b7825ac-18f0-45d7-9932-b266a622e813');
assert(strcmp(ba.Type, 'Navigation') && numel(ba.Track.Time_s) == 1201);
fprintf('C12 UT archive %d entries, load %s from %s\n', numel(ar), ba.ID, wa.Scope);
% 7. Detailed comparison views render from stored data only.
b = simulation.LoadExperiment('B12_5219b2bf-86a2-47c9-bdb6-e192e5382acf');
a = simulation.LoadExperiment(b.Root);
f = figure('Visible', 'off'); ax = axes(f); clean = onCleanup(@() close(f));
modes = {'Relative NED', 'Horizontal separation', '3D separation', 'Along-track deviation', ...
    'Cross-track deviation', 'Signed altitude difference', 'Intervention magnification'};
for k = 1:numel(modes)
    cla(ax); [note, onClock] = simulation.PlotAnalysis(ax, b, a, modes{k}); %#ok<ASGLU>
    assert(~isempty(ax.Children), 'Empty plot: %s', modes{k});
end
fprintf('C12 UT detailed comparison views render (%d)\n', numel(modes));
% 8. Catalog artifacts are self-contained and derived.
o = simulation.ExperimentCatalog('active');
assert(o.Count == numel(d) && isfile(o.CSV) && isfile(o.JSON) && isfile(o.HTML), ...
    'The catalog must match the discovered active library.');
html = fileread(o.HTML);
assert(contains(html, 'MAJOR Block 12 experiment index') && contains(html, d(1).Name) ...
    && contains(html, 'Immutable ID') && ~contains(html, '<script'));
fprintf('C12 UT catalog %d rows, HTML %d bytes, no external scripts\n', o.Count, numel(html));
end
