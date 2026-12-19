function name = ExperimentName(b)
%EXPERIMENTNAME Human-readable, Windows-safe label derived from stored facts.
% Pattern: S<selector>_<scenario short>_<event tokens>_<estimator>_<forecast>_<span>s
% Decimal points in times are written as 'p' (for example T7p5s). This is a
% display/catalog label only; the immutable B12 UUID remains authoritative.
c = b.Config;
tok = {sprintf('S%d', c.Selector), scenarioShort(c.Scenario)};
for e = reshape(b.Events, 1, [])
    s = sprintf('%s_T%ss', e.Kind, num(e.Start));
    if e.Duration > 0, s = sprintf('%s_D%ss', s, num(e.Duration)); end
    tok{end+1} = s; %#ok<AGROW>
end
if isfield(b, 'Selection') && ~strcmp(b.Selection, 'None') && ~isempty(b.Selection), tok{end+1} = b.Selection; end
if isfield(b, 'Analysis') && isstruct(b.Analysis) && isfield(b.Analysis, 'Origin')
    a = b.Analysis;
    s = sprintf('Forecast_T%ss_H%ss', num(a.Origin), num(a.Horizon));
    if a.Count > 0, s = sprintf('%s_MC%d', s, round(a.Count)); end
    tok{end+1} = s;
elseif isfield(b, 'Analysis') && isstruct(b.Analysis) && isfield(b.Analysis, 'WindHalfWidth')
    n = 20;
    if isfield(b.Analysis, 'Count'), n = b.Analysis.Count; end
    tok{end+1} = sprintf('MC%d', round(n));
end
tok{end+1} = sprintf('%ss', num(c.End));
name = strjoin(tok, '_');
name = regexprep(name, '[^A-Za-z0-9_]', '');
name = regexprep(name, '_+', '_');
end
function s = num(v)
s = sprintf('%.8g', v);
s = strrep(s, '.', 'p');
end
function s = scenarioShort(name)
w = regexp(char(name), '[A-Z][a-z0-9]*|[a-z0-9]+', 'match');
if isempty(w), s = 'Scn'; else, s = w{end}; end
end
