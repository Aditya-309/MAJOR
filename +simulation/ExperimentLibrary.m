function app = ExperimentLibrary(mainApp)
%EXPERIMENTLIBRARY Native browser for saved Block 12 experiments.
% Single responsive layout: filters, experiment list, details with expandable
% technical identifiers, and a permanently visible footer. Loading is wired to
% the main application's returned app structure (Select/Current), confirms the
% immutable ID after loading and preserves the previous state on failure.
% Archived experiments load read-only (playback and analysis only).
% Sorting is driven by the Sort control (never by interactive column sorting),
% so the visible row order always matches the experiment behind it.
if nargin < 1, mainApp = []; end
ink = [18 18 18]/255; panel = [28 31 36]/255; card = [48 51 59]/255; accent = [249 115 22]/255;
white = [245 245 245]/255; mute = [201 208 218]/255; font = 'Segoe UI';
scr = get(0, 'ScreenSize');
fig = uifigure('Name', 'Experiment Library — MAJOR Block 12', 'Color', ink, ...
    'Position', [24 48 min(1366,scr(3)-48) min(800,scr(4)-96)]);
outer = uigridlayout(fig, [3 1]); outer.RowHeight = {64, '1x', 58};
outer.Padding = [12 12 12 12]; outer.RowSpacing = 10; outer.BackgroundColor = ink;

filters = uigridlayout(outer, [2 7]);
filters.BackgroundColor = panel; filters.RowSpacing = 2; filters.Padding = [10 7 10 7];
filters.RowHeight = {18, 30}; filters.ColumnWidth = {150, '1x', 94, 124, 106, 216, 142};
lbl(filters, 'Scope'); lbl(filters, 'Search (name, ID, event…)'); lbl(filters, 'Scenario'); lbl(filters, 'Type');
lbl(filters, 'Estimator'); lbl(filters, 'Source run'); lbl(filters, 'Sort');
u.Scope = uidropdown(filters, 'Items', {'Active library', 'Read-only archive', 'Both'}, ...
    'BackgroundColor', card, 'FontColor', white, 'FontName', font);
u.Search = uieditFieldFix(filters, card, white, font);
u.Scenario = uidropdown(filters, 'Items', {'All'}, 'BackgroundColor', card, 'FontColor', white, 'FontName', font);
u.Type = uidropdown(filters, 'Items', {'All', 'Baseline', 'Replay', 'Physical', 'Navigation', 'Combined'}, ...
    'BackgroundColor', card, 'FontColor', white, 'FontName', font);
u.Est = uidropdown(filters, 'Items', {'All', 'None', 'EKF', 'UKF', 'Both'}, ...
    'BackgroundColor', card, 'FontColor', white, 'FontName', font);
u.Source = uidropdown(filters, 'Items', {'All'}, 'BackgroundColor', card, 'FontColor', white, 'FontName', font);
u.Sort = uidropdown(filters, 'Items', {'Newest first', 'Oldest first', 'Name'}, ...
    'BackgroundColor', card, 'FontColor', white, 'FontName', font);

mid = uigridlayout(outer, [1 2]); mid.ColumnWidth = {'2x', '1x'}; mid.RowHeight = {'1x'};
mid.Padding = 0; mid.BackgroundColor = ink;
% Native R2024b headers inherit the body style. Use aligned grid labels instead.
widths = {'1x', 88, 68, 74, 86, 94, 96};
list = uigridlayout(mid,[3 1],'RowHeight',{30,'1x',0},'Padding',0,'RowSpacing',0,'BackgroundColor',panel);
head = uigridlayout(list,[1 7],'ColumnWidth',widths,'ColumnSpacing',0, ...
    'Padding',[0 0 17 0],'BackgroundColor',card);
for title = {'Experiment', 'Type', 'Span (s)', 'Estimator', 'Forecast', 'Date (UTC)', 'Status'}
    uilabel(head,'Text',[' ' title{1}],'FontName',font,'FontWeight','bold','FontColor',white);
end
u.Table = uitable(list, 'BackgroundColor', [panel; card], 'ForegroundColor', white, 'FontName', font, ...
    'FontSize', 14, 'ColumnSortable', false, 'Multiselect', 'off', 'RowName', [], ...
    'ColumnName', [], 'ColumnWidth', widths);
side = uigridlayout(mid, [4 1]); side.RowHeight = {28, '2x', 0, 30}; side.RowSpacing = 6;
side.BackgroundColor = panel;
u.Head = uilabel(side, 'Text', 'Experiment details', 'FontColor', accent, 'FontWeight', 'bold', ...
    'FontSize', 14, 'FontName', font);
u.Details = uitextarea(side, 'Editable', 'off', 'BackgroundColor', card, 'FontColor', white, ...
    'FontName', font, 'FontSize', 13, 'Value', {'Select a row to inspect an experiment before loading.'});
u.Tech = uitextarea(side, 'Editable', 'off', 'BackgroundColor', ink, 'FontColor', mute, ...
    'FontName', 'Consolas', 'FontSize', 12, 'Value', {'Technical identifiers appear here.'}, 'Visible', 'off');
u.TechToggle = uibutton(side, 'Text', 'Show technical details (IDs, hashes)', ...
    'BackgroundColor', card, 'FontColor', mute, 'FontName', font);

footer = uigridlayout(outer, [1 5]); footer.RowHeight = {40}; footer.BackgroundColor = panel; footer.Padding = [10 9 10 9];
footer.ColumnWidth = {'1x', 300, 110, 110, 110};
u.Status = uilabel(footer, 'Text', 'Select an experiment, then use Load selected.', ...
    'FontColor', white, 'FontName', font, 'FontSize', 12, 'WordWrap', 'on');
u.Load = uibutton(footer, 'Text', 'Load selected experiment', 'BackgroundColor', accent, ...
    'FontColor', ink, 'FontWeight', 'bold', 'FontSize', 14, 'FontName', font);
u.Catalog = uibutton(footer, 'Text', 'Catalog', 'BackgroundColor', card, 'FontColor', white, 'FontName', font);
u.Refresh = uibutton(footer, 'Text', 'Refresh', 'BackgroundColor', card, 'FontColor', white, 'FontName', font);
u.Recent = uibutton(footer, 'Text', 'Recent 10', 'BackgroundColor', card, 'FontColor', white, 'FontName', font);

for f = {'ValueChangedFcn'}
    u.Scope.(f{1}) = @(~,~) refresh(); u.Scenario.(f{1}) = @(~,~) apply();
    u.Type.(f{1}) = @(~,~) apply(); u.Est.(f{1}) = @(~,~) apply();
    u.Source.(f{1}) = @(~,~) apply(); u.Sort.(f{1}) = @(~,~) apply();
end
u.Search.ValueChangedFcn = @(~,~) apply();
u.Refresh.ButtonPushedFcn = @(~,~) refresh();
u.Catalog.ButtonPushedFcn = @(~,~) catalog();
u.Recent.ButtonPushedFcn = @(~,~) recent();
u.Load.ButtonPushedFcn = @(~,~) loadSelected();
u.Table.SelectionChangedFcn = @(~,~) details();
u.TechToggle.ButtonPushedFcn = @(~,~) toggleTech();
fig.WindowButtonDownFcn = @(~,~) doubleClick();

data = struct([]); rows = []; lastClick = 0; lastRow = 0;
tableHeight=0;
fig.AutoResizeChildren = 'off';fig.SizeChangedFcn = @(~,~) fitTable();
refresh();
app = struct('Figure', fig, 'Table', u.Table, 'Status', u.Status, 'Details', u.Details, ...
    'Tech', u.Tech, 'Controls', u, 'Refresh', @refresh, 'LoadSelected', @loadSelected, ...
    'Close', @() close(fig));

    function refresh()
        switch u.Scope.Value
            case 'Active library', scope = 'active';
            case 'Read-only archive', scope = 'archive';
            otherwise, scope = 'all';
        end
        data = simulation.DiscoverExperiments(scope);
        opts = {'All'};
        for i = 1:numel(data)
            s = sprintf('S%d', data(i).Config.Selector);
            if ~ismember(s, opts), opts{end+1} = s; end %#ok<AGROW>
        end
        u.Scenario.Items = opts;
        opts = {'All'};
        for i = 1:numel(data)
            r = data(i).Config.RunID;
            if ~ismember(r, opts), opts{end+1} = r; end %#ok<AGROW>
        end
        u.Source.Items = opts;
        apply();
    end

    function fitTable()
        % Keep the native empty white canvas out of shorter filtered lists.
        room = fig.InnerPosition(4)-sum(outer.Padding([2 4]))-2*outer.RowSpacing- ...
            outer.RowHeight{1}-outer.RowHeight{3}-list.RowHeight{1};
        list.RowHeight{3} = max(0,room-25*numel(rows)-2);
        u.Table.Visible = ~isempty(rows);
        % R2024b virtualizes the original viewport: expanding the window can
        % leave newly exposed rows blank. Rebind only on growth, retaining ID order.
        height = room-list.RowHeight{3};
        grew = height>tableHeight && tableHeight>0; tableHeight=height;
        if grew && ~isempty(rows)
            cells=u.Table.Data; selection=u.Table.Selection;
            u.Table.Data=cell(0,7);u.Table.Data=cells;u.Table.Selection=selection;
        end
    end

    function apply()
        % Filters and sorting always rebuild rows together with the table data,
        % so the visible order can never point at a different experiment.
        keep = true(1, numel(data));
        q = lower(strtrim(u.Search.Value));
        for i = 1:numel(data)
            s = data(i);
            keep(i) = keep(i) && (strcmp(u.Scenario.Value, 'All') || strcmp(sprintf('S%d', s.Config.Selector), u.Scenario.Value));
            keep(i) = keep(i) && (strcmp(u.Type.Value, 'All') || strcmp(s.Type, u.Type.Value));
            keep(i) = keep(i) && (strcmp(u.Est.Value, 'All') || strcmp(s.Selection, u.Est.Value));
            keep(i) = keep(i) && (strcmp(u.Source.Value, 'All') || strcmp(s.Config.RunID, u.Source.Value));
            if ~isempty(q)
                hay = lower(strjoin({displayName(s), s.Name, s.ID, eventText(s.Events, s.Realized)}, ' '));
                keep(i) = keep(i) && contains(hay, q);
            end
        end
        rows = data(keep);
        if isempty(rows)
            removeStyle(u.Table);u.Table.Data = cell(0, 7); u.Table.Selection = []; fitTable();
            u.Details.Value = {'No experiment matches the filters.'};
            u.Tech.Value = {'(empty result stays empty)'};
            u.Head.Text = sprintf('No matches (%d in scope)', numel(data));
            return
        end
        switch u.Sort.Value
            case 'Newest first', [~, k] = sort(string({rows.Created}), 'descend');
            case 'Oldest first', [~, k] = sort(string({rows.Created}), 'ascend');
            otherwise, [~, k] = sort(string({rows.Name}));
        end
        rows = rows(k);
        showRows();
    end

    function details()
        if isempty(rows) || isempty(u.Table.Selection), return; end
        s = rows(u.Table.Selection(1));
        compat = compatibilityOf(s);
        v = {sprintf('%s   ·   %s   ·   %s',s.Type,s.Scope,s.Status), ...
            sprintf('%s   ·   %.6g s   ·   step %.6g s',s.Config.Aircraft,s.Config.End,s.Config.Dt), ...
            ['Created: ' s.Created], ['Estimator: ' estimatorText(s)], '', ...
            'BLOCK 8 CORRUPTION', corruptionOf(s.Config), ...
            '0% adds no Block 8 corruption. Measurements may still contain noise.', ...
            sprintf('Noise seed: %g (%s)',s.Config.Seed,s.Config.SeedSource), '', ...
            'SAVED INTERVENTIONS', eventText(s.Events,s.Realized,true), ['Forecast: ' forecastText(s.Analysis)], '', ...
            'COMPARISON', ['Parent: ' refOf(s.Parent)], ['Root: ' refOf(s.Root)], ...
            ['Outputs: ' outputsOf(s)], ['Metrics: ' metricsOf(s)], '', ...
            'PROVENANCE',provenanceOf(s),compat, ...
            'Aircraft symbols and transforms are display aids. Estimate minus truth is retrospective. Display rounding does not change stored precision.'};
        u.Details.Value = v;
        removeStyle(u.Table);
        addStyle(u.Table,uistyle('BackgroundColor',accent,'FontColor',ink,'FontWeight','bold'), ...
            'row',u.Table.Selection(1));
        u.Status.Text = [displayName(s) ' selected. Use Load selected experiment to open it.'];
        u.Tech.Value = {['Name: ' s.Name],['Source: ' s.Config.RunID],['Scenario: ' s.Config.Scenario], ...
            ['Parent ID: ' s.Parent],['Root ID: ' s.Root],sprintf('folder %s', s.RelPath), sprintf('immutable ID %s', s.ID), ...
            sprintf('short ID %s', s.ID(5:12)), sprintf('cache key %s', s.Key), ...
            sprintf('fingerprint kind %s', kindOf(s)), sprintf('scientific fingerprint %s', s.Fingerprint), ...
            ['content digest (' conventionOf(s) ')'], sprintf('%s', s.SHA256), ...
            sprintf('raw file SHA-256 %s', rawOf(s)), sprintf('manifest version %s   status %s', s.Version, s.Status)};
        u.Head.Text = displayName(s);
    end

    function loadSelected()
        if isempty(rows) || isempty(u.Table.Selection)
            u.Status.Text = 'Select an experiment first — nothing was loaded.'; return
        end
        s = rows(u.Table.Selection(1));
        if isempty(mainApp)
            u.Status.Text = [displayName(s) ' selected — open the main application to load it.'];
            return
        end
        prevID = '';
        try
            st = mainApp.Current();
            if isstruct(st) && isfield(st, 'ID'), prevID = st.ID; end
        catch, end
        try
            mainApp.Select(s.ID);
        catch ex
            u.Status.Text = sprintf('Not loaded: %s', ex.message); return
        end
        ok = false;
        try
            st = mainApp.Current();
            ok = isstruct(st) && isfield(st, 'ID') && strcmp(st.ID, s.ID);
        catch, end
        if ok
            u.Status.Text = ['Loaded ' displayName(s) ' — ID confirmed.'];
            if strcmp(s.Scope, 'archive') || ~scientificallyVerified(s)
                u.Status.Text = [u.Status.Text ' Playback and analysis only: ' compatibilityOf(s)];
            end
        else
            reason = '';
            try, reason = mainApp.Status.Text; catch, end
            if ~isempty(prevID)
                try, mainApp.Select(prevID); catch, end
            end
            if isempty(reason), reason = sprintf('the application did not confirm ID %s', s.ID(5:12)); end
            u.Status.Text = sprintf('Not loaded: %s Previous selection preserved.', reason);
        end
    end

    function doubleClick()
        % Double-click loads the selected row (timing-based; used where the
        % platform delivers reliable click events).
        if isempty(rows) || isempty(u.Table.Selection), return; end
        pos = getpixelposition(u.Table, true);
        cp = fig.CurrentPoint;
        inside = cp(1) >= pos(1) && cp(1) <= pos(1)+pos(3) && cp(2) >= pos(2) && cp(2) <= pos(2)+pos(4);
        if ~inside, return; end
        r = u.Table.Selection(1);
        t = tic;
        if r == lastRow && (t - lastClick) < 0.45
            lastClick = 0; lastRow = 0;
            loadSelected();
        else
            lastClick = t; lastRow = r;
        end
    end

    function toggleTech()
        if strcmp(u.Tech.Visible, 'on')
            u.Tech.Visible = 'off'; side.RowHeight = {28, '2x', 0, 30};
            u.TechToggle.Text = 'Show technical details (IDs, hashes)';
        else
            u.Tech.Visible = 'on'; side.RowHeight = {28, '2x', '1x', 30};
            u.TechToggle.Text = 'Hide technical details';
        end
    end

    function catalog()
        o = simulation.ExperimentCatalog('active');
        u.Status.Text = sprintf('Catalog refreshed: %d experiments.', o.Count);
    end

    function recent()
        if isempty(data), return; end
        [~, k] = sort(string({data.Created}), 'descend');
        rows = data(k(1:min(10, numel(k))));
        showRows();
        u.Head.Text = sprintf('Most recent %d', numel(rows));
    end

    function name = displayName(x)
        code = regexp(x.Name,'^SIM\d+','match','once');
        if isempty(code), code = [x.Type ' ' x.Created(1:min(10,end))]; end
        scenario = strrep(regexprep(x.Config.Scenario,'([a-z])([A-Z])','$1 $2'),' And ',' and ');
        name = sprintf('%s — S%d %s',code,x.Config.Selector,scenario);
    end

    function showRows()
        c = cell(numel(rows), 7);
        for j = 1:numel(rows)
            x = rows(j); forecast = '—';
            if isstruct(x.Analysis) && isfield(x.Analysis,'Origin')
                forecast = sprintf('%g + %g s',x.Analysis.Origin,x.Analysis.Horizon);
            end
            c(j,:) = {displayName(x),x.Type,x.Config.End,x.Selection,forecast,x.Created(1:min(10,end)),x.Status};
        end
        removeStyle(u.Table);u.Table.Selection = []; u.Table.Data = c;fitTable();
        u.Status.Text = 'Select an experiment, then use Load selected.';
        u.Head.Text = sprintf('%d experiment(s)', numel(rows));
        u.Details.Value = {'Select a row to inspect an experiment before loading.'};
        u.Tech.Value = {'(select a row)'};
    end

    function lbl(parent, text)
        % Readable filter headings (the faint-grey version failed contrast).
        uilabel(parent, 'Text', text, 'FontColor', white, 'FontSize', 12, 'FontName', font);
    end
    function e = uieditFieldFix(parent, bg, fg, fn)
        e = uieditfield(parent, 'text', 'BackgroundColor', bg, 'FontColor', fg, ...
            'FontName', fn, 'Placeholder', 'name, ID, event...');
    end
    function s = kindOf(x)
        s = 'legacy (pre-provenance-separation)';
        if isfield(x, 'FingerprintKind') && ~isempty(x.FingerprintKind), s = x.FingerprintKind; end
    end
    function s = conventionOf(x)
        s = 'SHA256(UTF8("Result") || raw_SHA256_bytes(Result.mat))';
        if isfield(x, 'SHA256Convention') && ~isempty(x.SHA256Convention), s = x.SHA256Convention; end
    end
    function ok = scientificallyVerified(x)
        ok = false;
        if strcmp(x.Scope, 'archive') || ~isfield(x, 'FingerprintKind') || ~strcmp(x.FingerprintKind, 'scientific-1')
            return
        end
        try
            ok = strcmp(x.Fingerprint, simulation.Fingerprint(x.Config));
        catch, end
    end
    function s = compatibilityOf(x)
        if strcmp(x.Scope, 'archive')
            s = ['Read-only archive copy: playback and analysis are supported; new computation is not. ' ...
                'Archived experiments are never modified.'];
        elseif scientificallyVerified(x)
            s = 'Scientifically verified against the current numerical chain; further computation is supported.';
        elseif isfield(x, 'FingerprintKind') && ~strcmp(x.FingerprintKind, 'legacy')
            s = 'Created under a different numerical code state: playback and analysis only.';
        else
            s = ['Created before provenance separation: recorded data are intact and can be played back ' ...
                'and analysed; new computation from it would be scientifically unverified.'];
        end
    end
    function s = eventText(events, realized, readable)
        if nargin < 2, realized = []; end
        if isempty(events), s = 'none'; return; end
        p = cell(1, numel(events));
        for i = 1:numel(events)
            e = events(i);
            r = NaN;
            if numel(realized) >= i, r = realized(i); end
            if nargin>2 && readable
                kind=replace(e.Kind,{'WindE','WindN','WindD','GNSSLoss'},{'East wind','North wind','Down wind','GNSS loss'});
                if ~endsWith(e.Kind,'Loss'),kind=sprintf('%s %+.6g',kind,e.Value);end
                p{i}=sprintf('%s at %g s · %s',kind,e.Start,e.Shape);
                if ~strcmp(e.Shape,'step'),p{i}=[p{i} sprintf(' for %g s',e.Duration)];end
                if isfinite(r),p{i}=[p{i} sprintf(' (realized %g s)',r)];end
            else
                p{i} = sprintf('%s T%.6g s V%.6g %s D%.6g s (realized %.6g s)', e.Kind, e.Start, e.Value, e.Shape, e.Duration, r);
            end
        end
        s = strjoin(p, '; ');
    end
    function s = forecastText(a)
        s = 'none';
        if isstruct(a) && isfield(a, 'Origin')
            s = sprintf('at %g s · %g s horizon · %s · %d MC pairs', a.Origin, a.Horizon, a.Filter, round(a.Count));
        elseif isstruct(a) && isfield(a, 'WindHalfWidth')
            n = 20; if isfield(a, 'Count'), n = a.Count; end
            s = sprintf('physical ensemble MC%d', round(n));
        end
    end
    function s = refOf(id)
        if isempty(id), s = '(none)'; return; end
        s = id;
        for i = 1:numel(data)
            if strcmp(data(i).ID, id), s = displayName(data(i)); return; end
        end
    end
    function s = provenanceOf(x)
        s = 'not recorded (historical)';
        if isfield(x, 'Provenance') && ~isempty(x.Provenance), s = x.Provenance; end
    end
    function s = corruptionOf(c)
        % Unknown historical metadata is never presented as zero corruption.
        s = 'not recorded (historical)';
        if isfield(c, 'Corruption') && isstruct(c.Corruption)
            q = c.Corruption;
            if q.GNSS == 0 && q.IMU == 0 && q.Airspeed == 0 && q.Magnetometer == 0
                s = '0% extra on all sensors';
            else
                s = sprintf('%s: GNSS %g%% · IMU %g%% · Air %g%% · Mag %g%%', ...
                    q.Preset, q.GNSS, q.IMU, q.Airspeed, q.Magnetometer);
            end
        end
    end
    function s = estimatorText(x)
        s = 'none';
        if isfield(x, 'Selection') && ~isempty(x.Selection) && ~strcmp(x.Selection, 'None')
            s = [x.Selection ' (recorded request)'];
        end
        if isfield(x, 'Summary') && isstruct(x.Summary) && isfield(x.Summary, 'NavigationSource')
            s = [s ' — reconstruction present'];
        end
    end
    function s = rawOf(x)
        s = 'not recorded (historical)';
        if isfield(x, 'ResultFileSHA256') && ~isempty(x.ResultFileSHA256), s = x.ResultFileSHA256; end
    end
    function s = outputsOf(x)
        parts = {};
        if isfield(x, 'Summary') && isstruct(x.Summary)
            if isfield(x.Summary, 'NavigationSource'), parts{end+1} = 'navigation (EKF/UKF)'; end
            if isfield(x.Summary, 'ForecastModel'), parts{end+1} = 'causal forecast'; end
            if isfield(x.Summary, 'EndpointError_m'), parts{end+1} = 'forecast error'; end
        end
        if isfield(x, 'Validation') && isstruct(x.Validation) && isfield(x.Validation, 'ValidTrials')
            parts{end+1} = sprintf('Monte Carlo %d pairs', x.Validation.ValidTrials);
        end
        parts{end+1} = 'track + comparison';
        if isempty(parts), s = 'none'; else, s = strjoin(parts, ', '); end
    end
    function s = metricsOf(x)
        s = 'none recorded';
        if ~isfield(x, 'Summary') || ~isstruct(x.Summary), return; end
        p = {};
        for n = {'Maximum_m', 'Final_m', 'EndpointError_m'}
            if isfield(x.Summary, n{1}), p{end+1} = sprintf('%s %.6g', n{1}, x.Summary.(n{1})); end %#ok<AGROW>
        end
        if ~isempty(p), s = strjoin(p, '  '); end
    end
end
