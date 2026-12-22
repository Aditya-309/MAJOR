function out = library(parent,root,S,tab,api)
%LIBRARY Preview saved records without changing the shell's loaded selection.
out = [];
archive = strcmp(tab,'Archives');
rows = vyom.ui.catalog(root,tab);
bg = [.07 .08 .10]; surface = [.115 .13 .16]; ink = [.96 .97 .99];
accent = [1 .59 .23]; muted = [.78 .82 .87];
style = {'BackgroundColor',surface,'FontColor',ink,'FontSize',13};
outer = uigridlayout(parent,[3 1],'RowHeight',{58,'1x',36}, ...
    'BackgroundColor',bg,'Padding',[12 8 12 10],'RowSpacing',10);
bar = grid(outer,{18,32},{'1x',158,155,156,78});
label(bar,'Search','Search saved identifiers and metadata, including events, seed and source revisions.',muted);
label(bar,'Record type','Choose which pipeline stage to browse.',muted);
label(bar,'Availability','Filter by saved outcome or loading policy.',muted);
label(bar,'Sort by','Change the order without changing the loaded record.',muted);
label(bar,'Filters','Reset the search and filters together.',muted);
search = uieditfield(bar,'text',style{:},'Placeholder','SIM number, ID, scenario, event, seed...', ...
    'Tag','LibrarySearch','ValueChangedFcn',@redraw);
api.help(search,'Enter a SIM number, exact ID or part of a saved field. Full simulation IDs select only that record, not its descendants.',{});
kind = selector({'All types','Run','Preprocessing','Estimation','Resilience','Simulation'}, ...
    'Restrict results to one kind of saved record.', ...
    {'Include every stage.','Registered flights and their recorded sensor configuration.', ...
    'Sensor alignment and quality revisions.','State reconstruction with its exact preprocessing input.', ...
    'Navigation faults, trial outcomes and recovery analyses.', ...
    'Physical and navigation branches, forecasts and retained failures.'},'LibraryKind');
status = selector({'All outcomes','Can load','Preview only','Failed','Partial'}, ...
    'Availability is based on saved metadata. Loading checks the selected artifact.', ...
    {'Keep all saved statuses.','Show candidates for loading or read-only playback.', ...
    'Show historical reports, missing artifacts and incompatible or failed records.', ...
    'List failure evidence without treating it as a completed flight.', ...
    'Show partially completed experiments; inspect each branch separately.'},'LibraryStatus');
order = selector({'Type, then name','Type, then ID','ID ascending','ID descending','Summary A-Z'}, ...
    'Order by a saved field. IDs are sorted as text, not as timestamps.', ...
    {'Group by stage, then SIM number or record ID.','Group by pipeline stage, then by ID.','Sort immutable identifiers A to Z.', ...
    'Reverse the identifier order.','Group matching scenario or analysis summaries.'},'LibraryOrder');
reset = uibutton(bar,'Text','Reset',style{:},'ButtonPushedFcn',@clearFilters,'Tag','LibraryReset');
api.help(reset,'Clear the search, show all records and restore stage order. This does not unload anything.',{});
body = grid(outer,{'1x'},{'11x','10x'});
left = grid(body,{28,'1x'},{'1x'});
count = label(left,'Records','Matching records and total in this library. Select a row to preview, not load.',accent);
items = [];
right = grid(body,{28,'1x'},{'1x'});
head = grid(right,{'1x'},{'1x',154});
title = label(head,'Preview','Only the highlighted record is previewed here. The loaded state is unchanged.',accent);
expand = uicheckbox(head,'Text','Technical details','FontColor',ink,'FontSize',13, ...
    'Tag','LibraryDetails','ValueChangedFcn',@preview);
api.help(expand,'Expand the copyable preview with exact identifiers, provenance, saved paths and available technical fields.',{});
info = uitextarea(right,style{:},'Editable','off','WordWrap','on','Tag','LibraryPreview');
api.help(info,'Copy the selected source, settings and analysis availability. Unrecorded settings are not inferred.',{});
foot = grid(outer,{'1x'},{'1x',194});
hint = label(foot,'Choose a record to preview.','A preview is not confirmation that the shell loaded the record.',muted);
loadButton = uibutton(foot,'Text','Load selected','FontWeight','bold','FontSize',14, ...
    'BackgroundColor',accent,'FontColor',bg,'Enable','off','ButtonPushedFcn',@loadSelected,'Tag','LibraryLoad');
api.help(loadButton,'Load only the selected record. Archive viewing is read-only; no records are generated.',{});
loadButton.BackgroundColor = accent; loadButton.FontColor = bg;
canLoad = arrayfun(@loadable,rows);
labels = arrayfun(@rowName,rows,'UniformOutput',false);
index = arrayfun(@(r) lower(strjoin({r.Kind,r.ID,r.Status,r.Summary,r.Detail},' ')),rows,'UniformOutput',false);
index = strcat(index,{' '},lower(labels));
redraw();

    function g = grid(p,h,w)
        g = uigridlayout(p,[numel(h) numel(w)],'RowHeight',h,'ColumnWidth',w, ...
            'BackgroundColor',bg,'Padding',[0 0 0 0],'RowSpacing',6,'ColumnSpacing',10);
    end

    function h = label(p,name,tip,color)
        h = uilabel(p,'Text',name,'FontSize',13,'FontColor',color,'FontWeight','bold');
        api.help(h,tip,{});
        h.FontColor = color; h.BackgroundColor = bg;
    end

    function h = selector(names,tip,tips,tag)
        h = uidropdown(bar,'Items',names,style{:},'Tag',tag,'ValueChangedFcn',@redraw);
        api.help(h,tip,tips);
    end

    function clearFilters(~,~)
        search.Value = ''; kind.Value = kind.Items{1}; status.Value = status.Items{1};
        order.Value = order.Items{1}; redraw();
    end

    function redraw(varargin)
        keep = true(size(rows));
        if ~strcmp(kind.Value,'All types'), keep = strcmp({rows.Kind}',kind.Value); end
        phrase = lower(strtrim(search.Value));
        if ~isempty(regexp(phrase,'^b12_[a-f0-9-]{36}$','once'))
            keep = keep & strcmpi({rows.ID}',phrase);
        elseif ~isempty(phrase)
            keep = keep & contains(index,phrase);
        end
        switch status.Value
            case 'Can load', keep = keep & canLoad;
            case 'Preview only', keep = keep & ~canLoad;
            case {'Failed','Partial'}, keep = keep & strcmpi({rows.Status}',status.Value);
        end
        ids = find(keep); subset = rows(ids);
        switch order.Value
            case 'ID ascending', [~,ix] = sort(lower(string({subset.ID})));
            case 'ID descending', [~,ix] = sort(lower(string({subset.ID})),'descend');
            case 'Summary A-Z', [~,ix] = sort(lower(string({subset.Summary})));
            otherwise
                [~,stage] = ismember({subset.Kind},kind.Items);
                keys = string({subset.ID});
                if strcmp(order.Value,'Type, then name')
                    sims = strcmp({subset.Kind},'Simulation');
                    named = sims & startsWith({subset.Summary},'SIM');
                    keys(named) = string({subset(named).Summary});
                    keys(sims & ~named) = "unnamed " + keys(sims & ~named);
                end
                [~,ix] = sort(string(stage) + lower(keys));
        end
        ids = reshape(ids(ix),1,[]);
        count.Text = sprintf('%s    /    %d of %d records',tab,numel(ids),numel(rows));
        names = cell(1,1+numel(ids)); tips = names;
        names{1} = 'Select a record for preview'; tips{1} = 'Clear the pending selection without unloading data.';
        if isempty(ids), names{1} = 'No matches'; tips{1} = 'Reset filters to show all saved records.'; end
        for i = 1:numel(ids)
            r = rows(ids(i));
            names{i+1} = labels{ids(i)};
            % The preview wraps the complete title. Keep the identifying
            % prefix and last intervention visible on the compact rail.
            if numel(names{i+1})>53
                parts = strsplit(names{i+1},' — ');
                if startsWith(names{i+1},'SIM') && numel(parts)>=4
                    last = numel(parts);
                    if ismember(parts{last},{'EKF','UKF','Both'})
                        last = last-1;
                    end
                    names{i+1} = strjoin([parts(1:2) parts(last:end)],' — ');
                else
                    names{i+1} = [strtrim(names{i+1}(1:48)) '…'];
                end
            end
            tips{i+1} = [r.Kind ' ' r.ID '  /  ' r.Status '  /  ' r.Summary];
        end
        % Shell help is append-only. Retire the old selector so the guide
        % never pairs newly sorted rows with obsolete option explanations.
        if ~isempty(items), delete(items); end
        items = uilistbox(left,style{:},'Items',names,'ItemsData',[0 ids], ...
            'Value',0,'Tag','LibraryRecords','ValueChangedFcn',@preview);
        api.help(items,'Select a saved record to inspect it. Changing filters clears the pending selection.',tips);
        preview();
    end

    function preview(varargin)
        n = items.Value; loadButton.Enable = 'off'; expand.Enable = 'off';
        loadButton.Text = 'Load selected';
        if isempty(n) || n == 0
            title.Text = 'Preview'; hint.Text = 'Select a record. Nothing loads until you confirm below.';
            content = {'Select a record to see its source, settings and available analyses.';''; ...
                'Search by an exact revision or immutable ID, or enter part of a scenario or event name.'};
            if archive
                content = {'Read-only archive';'';'Play completed simulations or inspect saved resilience branches. Historical pipeline reports and legacy trial summaries are preview only.'};
            end
            if isscalar(items.Items)
                content = {'No matching records.';'Reset the filters or try another search phrase.'};
                if isempty(rows), content = {'No saved records found in this store.'}; end
            end
            info.Value = content;
            info.Tooltip = 'Select a record for a copyable preview. No data is generated.';
            loadButton.Tooltip = 'Select an available record before loading. Previewing never changes the active record.';
            return
        end
        r = rows(n); title.Text = [r.Kind '  /  ' r.Status]; expand.Enable = 'on';
        description = r.Detail;
        if ~expand.Value, description = extractBefore(description,[newline newline 'Technical details']); end
        if canLoad(n) && current(r,S) && isfield(S,'Compatibility') && ~isempty(S.Compatibility)
            verified = strtrim(char(S.Compatibility));
            if ~isempty(verified)
                description = ['Compatibility: ' verified newline extractAfter(description,newline)];
            end
        end
        if strcmp(r.Kind,'Simulation') && startsWith(r.Summary,'SIM')
            identity = [r.Summary newline 'ID: ' r.ID];
        else
            identity = ['ID: ' r.ID];
        end
        info.Value = splitlines(string([identity newline newline description]));
        info.Tooltip = [r.Summary '. Copy the saved fields here. Unrecorded settings are not inferred.'];
        if canLoad(n)
            loadButton.Enable = 'on'; hint.Text = 'Preview only. Load to use this saved record.';
            if archive
                loadButton.Text = 'Load for playback'; hint.Text = 'Archive playback is read-only. No regeneration or branching.';
                if strcmp(r.Kind,'Resilience'), loadButton.Text = 'Inspect branches'; hint.Text = 'Read-only branch reports. No experiments will run.'; end
            elseif current(r,S)
                hint.Text = 'This identity matches the current selection. Load to revalidate it.';
            end
            tip = ['Validate and load ' r.Kind ' ' r.ID ' without regeneration.'];

        else
            hint.Text = 'Preview only. This record cannot be loaded.';
            if archive && ~strcmp(r.Kind,'Simulation'), hint.Text = 'Historical report only. No active data will be substituted.'; end
            tip = [r.ID ': ' hint.Text];
        end
        loadButton.Tooltip = tip;
    end

    function loadSelected(~,~)
        n = items.Value;
        if isempty(n) || n == 0 || ~canLoad(n) || ~ismember(n,items.ItemsData), return; end
        api.load(rows(n));
    end
end

function yes = loadable(r)
if r.Archive && ~strcmp(r.Kind,'Simulation') && ...
        ~(strcmp(r.Kind,'Resilience') && ~isempty(regexp(r.ID,'^EXP_|_T[0-9]+$','once')))
    yes = false; return
end
switch r.Kind
    case 'Run', yes = strcmpi(r.Status,'REGISTERED');
    case {'Preprocessing','Estimation'}, yes = strcmpi(r.Status,'SUCCESS');
    case 'Resilience', yes = any(strcmpi(r.Status,{'COMPLETED','PARTIAL'}));
    case 'Simulation', yes = strcmpi(r.Status,'Completed') && ~isempty(r.Sim);
    otherwise, yes = false;
end
end

function yes = current(r,S)
% An ancestor run/PP is not the loaded simulation, experiment or estimate.
yes = false;
if r.Archive ~= (isfield(S,'Archive') && S.Archive), return; end
for field = {'Sim','ResDir','ES','PP','Run'}
    key = field{1};
    if isfield(S,key) && ~isempty(S.(key))
        yes = strcmp(S.(key),r.(key)) && (strcmp(key,'ResDir') || strcmp(r.ID,S.(key)));
        return
    end
end
end

function name = rowName(r)
% Compact labels are presentation only; ItemsData binds to the exact entry.
flag = '';
if ~any(strcmpi(r.Status,{'REGISTERED','SUCCESS','COMPLETED'})), flag = [r.Status '  ·  ']; end
if strcmp(r.Kind,'Simulation') && startsWith(r.Summary,'SIM')
    name = [flag r.Summary];
    return
end
id = r.ID;
if ismember(r.Kind,{'Preprocessing','Estimation'}), id = extractAfter(id,'__'); end
if strcmp(r.Kind,'Simulation')
    id = r.ID(1:12); % Legacy UUID, not an inferred SIM number.
    r.Summary = extractAfter(r.Summary,'  /  ');
end
summary = regexprep(r.Summary,'([a-z])([A-Z])','$1 $2');
name = [flag id '  —  ' strrep(summary,'  /  ','  ·  ')];
end
