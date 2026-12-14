function App = ResilienceGUI(Options, Value)
%RESILIENCEGUI Block 11 dedicated MATLAB graphical laboratory.
%
%   App = RESILIENCEGUI() opens the navigation-resilience laboratory.
%   App = RESILIENCEGUI('Visible', 'off') creates it invisibly (smoke
%   and geometry testing).
%
%   Layout (nested uigridlayout containers with explicit row/column
%   assignments):
%       Configuration tab
%           1. Flight and source configuration
%           2. Estimator and execution selection
%           3. Sensor degradation event configuration (table with
%              event-type and preset selectors, Add/Remove controls)
%           4. Monitoring and recovery criteria
%           5. Execution and saved-experiment controls
%       Results tab     - static summary text + result figure
%       Diagnostics tab - validation/run diagnostics log
%
%   The GUI and the programmatic entry point share the SAME
%   configuration validator (resilience.ValidateExperimentConfig) and
%   the SAME experiment controller (resilience.RunExperiment): GUI
%   callbacks contain NO experiment logic.
%
%   NOT implemented (Block 12/13 scope): timeline playback, pause, seek,
%   playback speed, timestamp modification, interactive what-if
%   branching, the unified dashboard.
%
%   See also: RunNavigationResilience, ResilienceConfig,
%   ValidateExperimentConfig, RunExperiment.

    if nargin < 1

        Options = struct();

    elseif ischar(Options) || isstring(Options)

        if nargin < 2

            error( ...
                'Resilience:ResilienceGUI:MissingValue', ...
                'Name-value usage requires a value.');

        end

        Options = struct(char(Options), Value);

    end

    Visible = 'on';

    if isfield(Options, 'Visible') && strcmpi(char(Options.Visible), ...
            'off')

        Visible = 'off';

    end

    %% Vocabulary (event types and presets from the shared config)

    EventTypes = {'GNSSCompleteLoss', 'GNSSIntermittent', ...
        'GNSSPartialLoss', 'GNSSCorruption', 'IMUDegradation', ...
        'MagnetometerDegradation'};

    Cfg0 = resilience.ResilienceConfig();
    PresetNames = {'(custom)'};

    for k = 1:numel(Cfg0.Presets)

        PresetNames{end + 1} = char(Cfg0.Presets(k).Name); %#ok<AGROW>

    end

    %% Figure and top-level tab group

    Fig = uifigure('Name', ...
        'MAJOR Block 11 - Navigation Resilience Laboratory', ...
        'Position', [60, 60, 1240, 860], 'Visible', Visible);

    MainGrid = uigridlayout(Fig, [1, 1]);
    MainGrid.Padding = [8, 8, 8, 8];
    Tabs = uitabgroup(MainGrid);
    TabConfig = uitab(Tabs, 'Title', 'Configuration');
    TabResults = uitab(Tabs, 'Title', 'Results');
    TabDiag = uitab(Tabs, 'Title', 'Diagnostics');

    %% ============ Configuration tab ============

    ConfigGrid = uigridlayout(TabConfig, [5, 1]);
    ConfigGrid.RowHeight = {110, 74, '2x', 74, 56};
    ConfigGrid.Padding = [4, 4, 4, 4];
    ConfigGrid.RowSpacing = 8;

    % --- 1. Flight and source configuration ---
    PanSource = uipanel(ConfigGrid, 'Title', ...
        '1. Flight and source configuration');
    PanSource.Layout.Row = 1;
    SrcGrid = uigridlayout(PanSource, [2, 6]);
    SrcGrid.RowHeight = {24, 24};
    SrcGrid.ColumnWidth = {150, 190, 150, 230, 150, '1x'};

    LblSourceMode = uilabel(SrcGrid, 'Text', 'Source mode:', ...
        'HorizontalAlignment', 'right');
    LblSourceMode.Layout.Row = 1; LblSourceMode.Layout.Column = 1;
    DropSource = uidropdown(SrcGrid, ...
        'Items', {'Registered', 'Generate'}, 'Value', 'Registered');
    DropSource.Layout.Row = 1; DropSource.Layout.Column = 2;

    LblRunID = uilabel(SrcGrid, 'Text', 'Registered RunID:', ...
        'HorizontalAlignment', 'right');
    LblRunID.Layout.Row = 1; LblRunID.Layout.Column = 3;
    EditRunID = uieditfield(SrcGrid, 'text', 'Value', '');
    EditRunID.Layout.Row = 1; EditRunID.Layout.Column = 4;

    LblLoad = uilabel(SrcGrid, 'Text', 'Experiment ID (load):', ...
        'HorizontalAlignment', 'right');
    LblLoad.Layout.Row = 1; LblLoad.Layout.Column = 5;
    EditLoadID = uieditfield(SrcGrid, 'text', 'Value', '');
    EditLoadID.Layout.Row = 1; EditLoadID.Layout.Column = 6;

    LblScenario = uilabel(SrcGrid, 'Text', 'Scenario (new flight):', ...
        'HorizontalAlignment', 'right');
    LblScenario.Layout.Row = 2; LblScenario.Layout.Column = 1;
    DropScenario = uidropdown(SrcGrid, 'Items', { ...
        '1 StraightAndLevelCruise', '2 ControlledClimb', ...
        '3 CoordinatedTurn', '4 CombinedManeuver', ...
        '5 WindDisturbance', '6 GPSOutageReference', ...
        '7 SimulatedControlFailure'}, 'Value', ...
        '1 StraightAndLevelCruise');
    DropScenario.Layout.Row = 2; DropScenario.Layout.Column = 2;

    LblSeed = uilabel(SrcGrid, 'Text', 'Noise seed (integer):', ...
        'HorizontalAlignment', 'right');
    LblSeed.Layout.Row = 2; LblSeed.Layout.Column = 3;
    EditSeed = uieditfield(SrcGrid, 'numeric', 'Value', 20261210, ...
        'Limits', [0, Inf], 'ValueDisplayFormat', '%d', ...
        'RoundFractionalValues', 'on');
    EditSeed.Layout.Row = 2; EditSeed.Layout.Column = 4;

    % --- 2. Estimator and execution selection ---
    PanEst = uipanel(ConfigGrid, 'Title', ...
        '2. Estimator and execution selection');
    PanEst.Layout.Row = 2;
    EstGrid = uigridlayout(PanEst, [1, 7]);
    EstGrid.RowHeight = {24};
    EstGrid.ColumnWidth = {150, 90, 90, 150, 190, 150, '1x'};

    LblEst = uilabel(EstGrid, 'Text', 'Estimators:', ...
        'HorizontalAlignment', 'right');
    LblEst.Layout.Row = 1; LblEst.Layout.Column = 1;
    CheckEKF = uicheckbox(EstGrid, 'Text', 'EKF', 'Value', true);
    CheckEKF.Layout.Row = 1; CheckEKF.Layout.Column = 2;
    CheckUKF = uicheckbox(EstGrid, 'Text', 'UKF', 'Value', true);
    CheckUKF.Layout.Row = 1; CheckUKF.Layout.Column = 3;

    LblExec = uilabel(EstGrid, 'Text', 'Execution:', ...
        'HorizontalAlignment', 'right');
    LblExec.Layout.Row = 1; LblExec.Layout.Column = 4;
    DropExec = uidropdown(EstGrid, ...
        'Items', {'Single run', 'Monte Carlo'}, 'Value', 'Single run');
    DropExec.Layout.Row = 1; DropExec.Layout.Column = 5;

    LblSeeds = uilabel(EstGrid, 'Text', 'MC seeds (integers):', ...
        'HorizontalAlignment', 'right');
    LblSeeds.Layout.Row = 1; LblSeeds.Layout.Column = 6;
    EditSeeds = uieditfield(EstGrid, 'text', 'Value', '');
    EditSeeds.Layout.Row = 1; EditSeeds.Layout.Column = 7;

    % --- 3. Sensor degradation event configuration ---
    PanEvents = uipanel(ConfigGrid, 'Title', ...
        '3. Sensor degradation event configuration');
    PanEvents.Layout.Row = 3;
    EvGrid = uigridlayout(PanEvents, [4, 1]);
    EvGrid.RowHeight = {22, '1x', 26, 30};
    EvGrid.Padding = [6, 6, 6, 6];

    LblEvents = uilabel(EvGrid, ...
        'Text', [ ...
        'Edit cells directly. Type and Preset columns are selectors; ', ...
        'Params is JSON (see hints below the table).']);
    LblEvents.Layout.Row = 1; LblEvents.Layout.Column = 1;

    EventNames = {'Label', 'Type', 'Start_s', 'End_s', 'Preset', ...
        'Params'};
    EventData = { ...
        'Outage1', 'GNSSCompleteLoss', 60, 240, '(custom)', '{}'};

    TblEvents = uitable(EvGrid, 'Data', EventData, ...
        'ColumnName', EventNames, ...
        'ColumnFormat', {'char', {EventTypes{:}}, 'numeric', ...
        'numeric', {PresetNames{:}}, 'char'}, ...
        'ColumnEditable', [true, true, true, true, true, true], ...
        'ColumnWidth', {105, 185, 75, 75, 135, 340}, ...
        'RowName', {});
    TblEvents.Layout.Row = 2; TblEvents.Layout.Column = 1;

    EvBtnGrid = uigridlayout(EvGrid, [1, 3]);
    EvBtnGrid.Layout.Row = 3; EvBtnGrid.Layout.Column = 1;
    EvBtnGrid.RowHeight = {26};
    EvBtnGrid.ColumnWidth = {130, 140, '1x'};
    BtnAddEvent = uibutton(EvBtnGrid, 'push', 'Text', 'Add Event');
    BtnAddEvent.Layout.Row = 1; BtnAddEvent.Layout.Column = 1;
    BtnRemoveEvent = uibutton(EvBtnGrid, 'push', ...
        'Text', 'Remove Event');
    BtnRemoveEvent.Layout.Row = 1; BtnRemoveEvent.Layout.Column = 2;
    LblParamsHint = uilabel(EvBtnGrid, 'Text', [ ...
        'Params JSON examples: {"Kind":"Noise","Magnitude":[x y z]} | ', ...
        '{"DeniedChannels":"Position" or "Velocity"} | ', ...
        '{"Mode":"Periodic","OnDuration_s":5,"OffDuration_s":10} | ', ...
        '{"Mode":"SeededDropout","DropProbability":0.3}'], ...
        'WordWrap', 'on', 'FontSize', 9);
    LblParamsHint.Layout.Row = 1; LblParamsHint.Layout.Column = 3;

    % Row parameter editor (full JSON visible and editable).
    ParamGrid = uigridlayout(EvGrid, [1, 3]);
    ParamGrid.Layout.Row = 4; ParamGrid.Layout.Column = 1;
    ParamGrid.RowHeight = {26};
    ParamGrid.ColumnWidth = {260, '1x', 150};
    LblParamEdit = uilabel(ParamGrid, ...
        'Text', 'Params JSON for selected table row:', ...
        'HorizontalAlignment', 'right');
    LblParamEdit.Layout.Row = 1; LblParamEdit.Layout.Column = 1;
    EditParamsJSON = uieditfield(ParamGrid, 'text', 'Value', '{}');
    EditParamsJSON.Layout.Row = 1; EditParamsJSON.Layout.Column = 2;
    BtnApplyParams = uibutton(ParamGrid, 'push', ...
        'Text', 'Apply to selected row');
    BtnApplyParams.Layout.Row = 1; BtnApplyParams.Layout.Column = 3;

    % --- 4. Monitoring and recovery criteria ---
    PanRec = uipanel(ConfigGrid, 'Title', ...
        '4. Monitoring and recovery criteria');
    PanRec.Layout.Row = 4;
    RecGrid = uigridlayout(PanRec, [1, 8]);
    RecGrid.RowHeight = {24};
    RecGrid.ColumnWidth = {215, 80, 150, 80, 215, 80, 245, '1x'};

    LblMon = uilabel(RecGrid, ...
        'Text', 'Monitor interval (GNSS samples):', ...
        'HorizontalAlignment', 'right');
    LblMon.Layout.Row = 1; LblMon.Layout.Column = 1;
    EditMonitor = uieditfield(RecGrid, 'numeric', 'Value', 3, ...
        'Limits', [1, Inf], 'ValueDisplayFormat', '%d', ...
        'RoundFractionalValues', 'on');
    EditMonitor.Layout.Row = 1; EditMonitor.Layout.Column = 2;

    LblDwell = uilabel(RecGrid, 'Text', 'Recovery dwell (s):', ...
        'HorizontalAlignment', 'right');
    LblDwell.Layout.Row = 1; LblDwell.Layout.Column = 3;
    EditRecDwell = uieditfield(RecGrid, 'numeric', 'Value', 0, ...
        'Limits', [0, Inf]);
    EditRecDwell.Layout.Row = 1; EditRecDwell.Layout.Column = 4;

    LblCount = uilabel(RecGrid, ...
        'Text', 'Recovery min accepted updates:', ...
        'HorizontalAlignment', 'right');
    LblCount.Layout.Row = 1; LblCount.Layout.Column = 5;
    EditRecCount = uieditfield(RecGrid, 'numeric', 'Value', 0, ...
        'Limits', [0, Inf], 'ValueDisplayFormat', '%d', ...
        'RoundFractionalValues', 'on');
    EditRecCount.Layout.Row = 1; EditRecCount.Layout.Column = 6;

    LblAcc = uilabel(RecGrid, ...
        'Text', 'Accuracy bound 3D (m, 0 = none):', ...
        'HorizontalAlignment', 'right');
    LblAcc.Layout.Row = 1; LblAcc.Layout.Column = 7;
    EditAccBound = uieditfield(RecGrid, 'numeric', 'Value', 0, ...
        'Limits', [0, Inf]);
    EditAccBound.Layout.Row = 1; EditAccBound.Layout.Column = 8;

    % --- 5. Execution and saved-experiment controls ---
    PanRun = uipanel(ConfigGrid, 'Title', ...
        '5. Execution and saved-experiment controls');
    PanRun.Layout.Row = 5;
    RunGrid = uigridlayout(PanRun, [1, 5]);
    RunGrid.RowHeight = {28};
    RunGrid.ColumnWidth = {170, 200, 300, 220, '1x'};

    BtnValidate = uibutton(RunGrid, 'push', 'Text', 'Validate config');
    BtnValidate.Layout.Row = 1; BtnValidate.Layout.Column = 1;
    BtnRun = uibutton(RunGrid, 'push', ...
        'Text', 'Run experiment', 'FontWeight', 'bold');
    BtnRun.Layout.Row = 1; BtnRun.Layout.Column = 2;
    BtnLoad = uibutton(RunGrid, 'push', ...
        'Text', 'Load saved experiment (ID at top)');
    BtnLoad.Layout.Row = 1; BtnLoad.Layout.Column = 3;
    LblStatus = uilabel(RunGrid, 'Text', 'Status: idle', ...
        'WordWrap', 'on');
    LblStatus.Layout.Row = 1; LblStatus.Layout.Column = [4, 5];

    %% ============ Results / Diagnostics tabs ============

    ResultsGrid = uigridlayout(TabResults, [2, 1]);
    ResultsGrid.RowHeight = {'1x', 96};
    ResultsHost = uigridlayout(ResultsGrid, [1, 1]);
    ResultsHost.Layout.Row = 1;
    TxtResults = uitextarea(ResultsGrid, 'Editable', 'off', ...
        'Value', {'Results of the last executed or loaded experiment ', ...
        'appear here.'});
    TxtResults.Layout.Row = 2;

    DiagGrid = uigridlayout(TabDiag, [2, 1]);
    DiagGrid.RowHeight = {'1x', 120};
    DiagHost = uigridlayout(DiagGrid, [1, 1]);
    DiagHost.Layout.Row = 1;
    TxtDiag = uitextarea(DiagGrid, 'Editable', 'off', ...
        'Value', {'Validation and run log.'});
    TxtDiag.Layout.Row = 2;

    %% Enable / disable rules

    function updateEnableState()
        Registered = strcmp(char(DropSource.Value), 'Registered');
        EditRunID.Enable = onOff(Registered);
        DropScenario.Enable = onOff(~Registered);
        EditSeed.Enable = onOff(~Registered);
        MC = strcmp(char(DropExec.Value), 'Monte Carlo');
        EditSeeds.Enable = onOff(MC);
    end

    DropSource.ValueChangedFcn = @(~, ~) updateEnableState();
    DropExec.ValueChangedFcn = @(~, ~) updateEnableState();
    updateEnableState();

    %% Event table Add / Remove

    function addEventCallback()
        D = TblEvents.Data;
        Row = {'NewEvent', 'GNSSCompleteLoss', 0, 10, '(custom)', '{}'};
        TblEvents.Data = [D; Row];
    end

    function removeEventCallback()
        D = TblEvents.Data;

        if isempty(D)
            return
        end

        Row = SelectedRow;
        if Row < 1 || Row > size(D, 1)
            Row = size(D, 1);
        end

        D(Row, :) = [];
        TblEvents.Data = D;
        SelectedRow = min(Row, size(D, 1));

        if isempty(D)
            EditParamsJSON.Value = '{}';
        else
            EditParamsJSON.Value = char(D{SelectedRow, 6});
        end
    end

    SelectedRow = 1;

    function editCellCallback(~, Event)
        % Keep the selection and parameter editor in sync with
        % committed table edits (edits commit before validation).
        if isfield(Event, 'Indices') && ~isempty(Event.Indices)

            Row = Event.Indices(1, 1);
            D = TblEvents.Data;

            if Row >= 1 && Row <= size(D, 1)

                SelectedRow = Row;
                EditParamsJSON.Value = char(D{Row, 6});

            end

        end
    end

    function selectRowCallback(~, Event)

        if isempty(Event.Indices)
            return
        end

        Row = Event.Indices(1, 1);
        D = TblEvents.Data;

        if Row >= 1 && Row <= size(D, 1)

            SelectedRow = Row;
            EditParamsJSON.Value = char(D{Row, 6});

        end

    end

    function applyParamsCallback()

        Row = SelectedRow;
        D = TblEvents.Data;

        if Row >= 1 && Row <= size(D, 1)

            D{Row, 6} = char(EditParamsJSON.Value);
            TblEvents.Data = D;

        end

    end

    BtnAddEvent.ButtonPushedFcn = @(~, ~) addEventCallback();
    BtnRemoveEvent.ButtonPushedFcn = @(~, ~) removeEventCallback();
    TblEvents.CellSelectionCallback = @selectRowCallback;
    TblEvents.CellEditCallback = @editCellCallback;
    BtnApplyParams.ButtonPushedFcn = @(~, ~) applyParamsCallback();

    %% Shared config collection (GUI -> same validator/controller)

    function Cfg = collectConfig()

        Cfg = resilience.ResilienceConfig();
        Cfg.Source.Mode = char(DropSource.Value);
        if strcmpi(Cfg.Source.Mode, 'Generate')

            % Generate mode creates a new source flight: a stale
            % registered RunID must never misrepresent the selected
            % source (it is cleared, not merely ignored).
            Cfg.Source.RunID = '';

        else

            Cfg.Source.RunID = char(EditRunID.Value);

        end
        Cfg.Source.ScenarioSelector = ...
            sscanf(char(DropScenario.Value), '%d', 1);
        Cfg.Source.NoiseSeed = round(EditSeed.Value);

        Est = {};

        if CheckEKF.Value
            Est{end + 1} = 'EKF';
        end

        if CheckUKF.Value
            Est{end + 1} = 'UKF';
        end

        if isempty(Est)
            Est = {'EKF'};
        end

        Cfg.Estimators = Est;
        Cfg.ModeMonitoring.MonitoringInterval_samples = ...
            round(EditMonitor.Value);

        if EditRecDwell.Value > 0 || EditRecCount.Value > 0

            Cfg.Recovery.Operational.Enabled = true;
            Cfg.Recovery.Operational.Dwell_s = EditRecDwell.Value;
            Cfg.Recovery.Operational.MinAcceptedUpdates = ...
                round(EditRecCount.Value);

        end

        if EditAccBound.Value > 0

            Cfg.Recovery.Accuracy.Enabled = true;
            Cfg.Recovery.Accuracy.PositionBound_m = EditAccBound.Value;

        end

        Cfg.Events = parseEvents(TblEvents.Data, EventTypes, ...
            PresetNames);

        if strcmp(char(DropExec.Value), 'Monte Carlo')

            Cfg.MC.Enabled = true;
            Seeds = str2double(strsplit(char(EditSeeds.Value), ','));
            Cfg.MC.Seeds = round(Seeds(isfinite(Seeds)));

        end

    end

    %% Callbacks (shared validator + shared controller only)

    function validateCallback()

        drawnow();
        Cfg = collectConfig();
        Bounds = resilience.ResolveSourceBounds(Cfg);

        if isempty(Bounds)

            Check = resilience.ValidateExperimentConfig(Cfg);

        else

            Check = resilience.ValidateExperimentConfig(Cfg, Bounds);

        end

        if Check.Passed

            Msg = 'Configuration: VALID';
            LblStatus.Text = 'Status: configuration valid';
            LblStatus.FontColor = [0, 0.45, 0];

        else

            Msg = ['Configuration INVALID: ' strjoin(Check.Issues, ...
                ' | ')];
            LblStatus.Text = 'Status: configuration invalid';
            LblStatus.FontColor = [0.8, 0, 0];

            try

                uialert(Fig, sprintf('Configuration invalid:\n%s', ...
                    strjoin(Check.Issues, sprintf('\n'))), ...
                    'Invalid configuration');

            catch

                % Headless smoke runs have no dialog surface.

            end

        end

        TxtDiag.Value = [{Msg}; Check.Issues(:); Check.Warnings(:)];

    end

    function runCallback()

        drawnow();
        Cfg = collectConfig();
        setBusy(true);
        LblStatus.Text = 'Status: running...';
        LblStatus.FontColor = [0.8, 0.5, 0];

        try

            if Cfg.MC.Enabled

                R = resilience.RunResilienceMonteCarlo(Cfg);

            else

                R = resilience.RunExperiment(Cfg);

            end

            RunStatus = 'completed';

            if isfield(R, 'Status') && strcmp(char(R.Status), 'PARTIAL')

                RunStatus = 'partial';

            elseif isfield(R, 'Status') && strcmp(char(R.Status), 'FAILED')

                RunStatus = 'failed';

            end

            TxtResults.Value = summarizeResult(R);

            if isfield(R, 'ExperimentDirectory')

                resilience.ExperimentResultsView(ResultsHost, ...
                    R.ExperimentDirectory);
                resilience.ExperimentDiagnosticsView(DiagHost, ...
                    R.ExperimentDirectory);

            end

            LblStatus.Text = ['Status: ' RunStatus ' (experiment ' ...
                char(R.Status) ')'];

            if strcmp(RunStatus, 'completed')

                LblStatus.FontColor = [0, 0.45, 0];

            else

                LblStatus.FontColor = [0.8, 0, 0];

            end

            TxtDiag.Value = {'Run finished.'; ...
                ['Status: ' char(R.Status)]};

        catch ME

            LblStatus.Text = 'Status: failed (controlled stop, see Diagnostics)';
            LblStatus.FontColor = [0.8, 0, 0];
            TxtDiag.Value = { ...
                'NOT A VALID DIRECTION FOR THIS EXPERIMENT'; ...
                ME.identifier; ME.message; ...
                'This is a controlled stop, not a crash.'};

        end

        setBusy(false);

    end

    function loadCallback()

        ID = char(EditLoadID.Value);

        try

            M = resilience.LoadExperiment(ID);
            LoadStatus = 'completed';

            if strcmp(char(M.Status), 'PARTIAL')

                LoadStatus = 'partial';

            elseif ~strcmp(char(M.Status), 'COMPLETED')

                LoadStatus = 'failed';

            end

            ExperimentDir = fileparts(char(M.LoadedFrom));

            % Same results/diagnostics interface, without rerunning.
            resilience.ExperimentResultsView(ResultsHost, ExperimentDir);
            resilience.ExperimentDiagnosticsView(DiagHost, ExperimentDir);

            TxtResults.Value = {sprintf( ...
                'Loaded experiment %s (status %s)', ...
                char(M.ExperimentID), char(M.Status))};
            TxtDiag.Value = {['Manifest: ' M.LoadedFrom]};
            LblStatus.Text = ['Status: experiment loaded (' ...
                LoadStatus ')'];

            if strcmp(LoadStatus, 'completed')

                LblStatus.FontColor = [0, 0.45, 0];

            else

                LblStatus.FontColor = [0.8, 0, 0];

            end

        catch ME

            TxtDiag.Value = {'Load failed (controlled stop):'; ...
                ME.message};
            LblStatus.Text = 'Status: load failed';
            LblStatus.FontColor = [0.8, 0, 0];

        end

    end

    function setBusy(Busy)

        if Busy

            State = 'off';

        else

            State = 'on';

        end

        BtnRun.Enable = State;
        BtnValidate.Enable = State;
        BtnLoad.Enable = State;
        BtnAddEvent.Enable = State;
        BtnRemoveEvent.Enable = State;

    end

    BtnValidate.ButtonPushedFcn = @(~, ~) validateCallback();
    BtnRun.ButtonPushedFcn = @(~, ~) runCallback();
    BtnLoad.ButtonPushedFcn = @(~, ~) loadCallback();

    %% App handle bundle (programmatic smoke/geometry-test surface)

    App = struct();
    App.Figure = Fig;
    App.ConfigControls = struct( ...
        'SourceMode', DropSource, 'RunID', EditRunID, ...
        'LoadExperimentID', EditLoadID, ...
        'Scenario', DropScenario, 'EKF', CheckEKF, 'UKF', CheckUKF, ...
        'NoiseSeed', EditSeed, 'MonitorInterval', EditMonitor, ...
        'Execution', DropExec, 'Seeds', EditSeeds, ...
        'RecoveryDwell', EditRecDwell, 'RecoveryCount', EditRecCount, ...
        'AccuracyBound', EditAccBound, 'EventTable', TblEvents, ...
        'AddEventButton', BtnAddEvent, ...
        'RemoveEventButton', BtnRemoveEvent, ...
        'ParamsEditor', EditParamsJSON, ...
        'ApplyParamsButton', BtnApplyParams);
    App.ResultsControls = struct('Text', TxtResults, ...
        'Host', ResultsHost);
    App.DiagnosticsControls = struct('Text', TxtDiag, ...
        'StatusLabel', LblStatus, 'Host', DiagHost);
    App.Callbacks = struct( ...
        'Validate', @validateCallback, ...
        'Run', @runCallback, ...
        'Load', @loadCallback, ...
        'CollectConfig', @collectConfig);

end

function TF = onOff(On)
%ONOFF Enable-state helper.

    if On
        TF = 'on';
    else
        TF = 'off';
    end

end

function Events = parseEvents(Data, EventTypes, PresetNames)
%PARSEEVENTS Build the event struct array from GUI table data.

    Events = struct( ...
        'Label', {}, 'Type', {}, 'Start_s', {}, 'End_s', {}, ...
        'Preset', {}, 'Params', {});

    for r = 1:size(Data, 1)

        Row = Data(r, :);
        Type = char(Row{2});

        if ~any(strcmp(Type, EventTypes))

            error( ...
                'Resilience:ResilienceGUI:UnknownEventType', ...
                'Row %d: event type "%s" is not supported.', r, Type);

        end

        Params = struct();

        try

            Decoded = jsondecode(char(Row{6}));

            if isstruct(Decoded)

                Params = Decoded;

            end

        catch

            Params = struct();

        end

        StartValue = Row{3};
        EndValue = Row{4};

        if ischar(StartValue) || isstring(StartValue)
            StartValue = str2double(StartValue);
        end

        if ischar(EndValue) || isstring(EndValue)
            EndValue = str2double(EndValue);
        end

        PresetName = char(Row{5});

        if strcmp(PresetName, '(custom)')

            PresetName = '';

        elseif ~any(strcmp(PresetName, PresetNames))

            error( ...
                'Resilience:ResilienceGUI:UnknownPreset', ...
                'Row %d: preset "%s" is not in the catalog.', ...
                r, PresetName);

        end

        E = struct( ...
            'Label', char(Row{1}), ...
            'Type', Type, ...
            'Start_s', StartValue, ...
            'End_s', EndValue, ...
            'Preset', PresetName, ...
            'Params', Params);

        if isempty(Events)

            Events = E;

        else

            Events(end + 1) = E; %#ok<AGROW>

        end

    end

end

function Txt = summarizeResult(R)
%SUMMARIZERESULT Compact plain-language result summary for the GUI.

    Txt = {'Navigation resilience experiment finished.'};

    if isfield(R, 'ExperimentID')
        Txt{end + 1} = ['Experiment: ' R.ExperimentID];
    end

    if isfield(R, 'Status')
        Txt{end + 1} = ['Status: ' R.Status];
    end

    if isfield(R, 'BranchSummaries')

        for k = 1:numel(R.BranchSummaries)

            B = R.BranchSummaries(k);
            Txt{end + 1} = sprintf('Branch %s (%s): %s', ...
                B.BranchID, B.Role, B.Status); %#ok<AGROW>

            if strcmp(B.Status, 'FAILED')
                Txt{end + 1} = ['   reason: ' B.ErrorMessage]; %#ok<AGROW>
            end

        end

    end

    if isfield(R, 'ExperimentDirectory')
        Txt{end + 1} = ['Outputs: ' R.ExperimentDirectory];
    end

end
