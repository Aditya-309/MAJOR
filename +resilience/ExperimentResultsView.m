function Data = ExperimentResultsView(Parent, ExperimentDir)
%EXPERIMENTRESULTSVIEW Static numerical results for one saved experiment.
%
%   Data = EXPERIMENTRESULTSVIEW(Parent, ExperimentDir) (re)builds the
%   results view inside the given uigridlayout Parent from SAVED
%   experiment artifacts (ExperimentManifest.json and the persisted
%   per-branch Analyses_<BranchID>.json). Nothing is rerun; no estimator
%   or evaluation code is duplicated here - the view only reads the
%   already-persisted analysis outputs.
%
%   Shows: experiment identification, per-branch status (prominently
%   marking PARTIAL/FAILED), the executed estimator selection, a figure
%   selector over the saved Figures/*.png, a numerical comparison table
%   for the reference, IMU+mag and IMU-only branches (position, velocity
%   and attitude RMSE; pre-outage, during-outage, post-outage metrics;
%   peak denial error, last pre-return error, first post-correction error
%   and final error), and an output-folder button.
%
%   Missing values are shown as 'NotExecuted' or 'NotAssessed' - never
%   fabricated.
%
%   Data fields: ExperimentID, Status, IsPartial, BranchStatuses,
%   Estimators, Figures, MetricRows, ColumnNames.
%
%   See also: ExperimentDiagnosticsView, LoadExperiment, ResilienceGUI.

    if ~(ischar(ExperimentDir) || (isstring(ExperimentDir) ...
            && isscalar(ExperimentDir)))

        error( ...
            'Resilience:ExperimentResultsView:InvalidInput', ...
            'ExperimentDir must be a text scalar.');

    end

    ExperimentDir = char(ExperimentDir);

    delete(Parent.Children);

    ColumnNames = {'Branch', 'Estimator', ...
        'PosRMSE H (m)', 'PosRMSE V (m)', 'PosRMSE 3D (m)', ...
        'VelRMSE N (m/s)', 'VelRMSE E (m/s)', 'VelRMSE D (m/s)', ...
        'VelRMSE 3D (m/s)', 'AttRMSE (rad)', ...
        'Pre 3D (m)', 'During 3D (m)', 'Post 3D (m)', ...
        'Peak denial (m)', 'Last pre-return (m)', ...
        'First post (m)', 'Final (m)'};

    Grid = uigridlayout(Parent, [4, 1]);
    Grid.RowHeight = {44, 30, '1x', '2x'};
    Grid.Padding = [4, 4, 4, 4];

    % --- identification and branch status banner ---
    LblBanner = uilabel(Grid, 'Text', ...
        'No experiment loaded.', 'WordWrap', 'on', ...
        'FontWeight', 'bold');
    LblBanner.Layout.Row = 1;

    % --- estimator selection, figure selection, output folder ---
    CtrlGrid = uigridlayout(Grid, [1, 5]);
    CtrlGrid.Layout.Row = 2;
    CtrlGrid.RowHeight = {26};
    CtrlGrid.ColumnWidth = {220, 110, 260, 170, '1x'};

    LblEstSel = uilabel(CtrlGrid, 'Text', 'Estimators: (none)', ...
        'HorizontalAlignment', 'right');
    LblEstSel.Layout.Row = 1; LblEstSel.Layout.Column = 1;

    LblFig = uilabel(CtrlGrid, 'Text', 'Saved figure:', ...
        'HorizontalAlignment', 'right');
    LblFig.Layout.Row = 1; LblFig.Layout.Column = 2;

    DropFig = uidropdown(CtrlGrid, 'Items', {'(none)'}, ...
        'Value', '(none)');
    DropFig.Layout.Row = 1; DropFig.Layout.Column = 3;

    BtnFolder = uibutton(CtrlGrid, 'push', ...
        'Text', 'Open output folder');
    BtnFolder.Layout.Row = 1; BtnFolder.Layout.Column = 4;

    LblFigWarn = uilabel(CtrlGrid, ...
        'Text', '', 'WordWrap', 'on', 'FontSize', 9);
    LblFigWarn.Layout.Row = 1; LblFigWarn.Layout.Column = 5;

    % --- numerical comparison table ---
    TblMetrics = uitable(Grid, 'ColumnName', ColumnNames, ...
        'Data', cell(0, numel(ColumnNames)), 'RowName', {}, ...
        'ColumnEditable', false);
    TblMetrics.Layout.Row = 3;

    % --- static result figure ---
    ImgResult = uiimage(Grid, 'ScaleMethod', 'fit');
    ImgResult.Layout.Row = 4;

    %% Populate from saved artifacts

    Data = struct();
    Data.ExperimentID = '';
    Data.Status = '';
    Data.IsPartial = false;
    Data.BranchStatuses = {};
    Data.Estimators = {};
    Data.Figures = {};
    Data.ColumnNames = ColumnNames;
    Data.MetricRows = cell(0, numel(ColumnNames));

    if ~isfolder(ExperimentDir)

        LblBanner.Text = ['Experiment directory not found: ' ...
            ExperimentDir];
        LblBanner.FontColor = [0.8, 0, 0];
        return

    end

    M = resilience.LoadExperiment(ExperimentDir);

    Data.ExperimentID = char(M.ExperimentID);
    Data.Status = char(M.Status);

    Br = M.Branches;

    if ~isstruct(Br)

        Br = struct([]);

    end

    BranchRows = {};

    for k = 1:numel(Br)

        BranchRows{end + 1} = sprintf('%s: %s', ...
            char(Br(k).BranchID), char(Br(k).Status)); %#ok<AGROW>

        if ~strcmp(char(Br(k).Status), 'SUCCESS')

            Data.IsPartial = true;

        end

    end

    Data.BranchStatuses = BranchRows;

    if ~strcmp(char(M.Status), 'COMPLETED')

        Data.IsPartial = true;

    end

    % --- banner ---
    LblBanner.Text = sprintf('Experiment %s | Status: %s | Branches: %s', ...
        Data.ExperimentID, Data.Status, strjoin(BranchRows, ', '));

    if Data.IsPartial

        LblBanner.FontColor = [0.8, 0, 0];
        LblFigWarn.Text = [ ...
            'PARTIAL/FAILED EXPERIMENT: figures may show only the ', ...
            'healthy branches and must not be read as a complete ', ...
            'degraded-navigation comparison.'];

    else

        LblBanner.FontColor = [0, 0.45, 0];
        LblFigWarn.Text = '';

    end

    % --- metrics rows from persisted analyses ---
    Executed = {};
    Rows = {};

    for k = 1:numel(Br)

        AFile = fullfile(ExperimentDir, ...
            ['Analyses_' char(Br(k).BranchID) '.json']);

        if ~isfile(AFile)

            Rows = [Rows; placeholderRow(char(Br(k).BranchID), ...
                char(Br(k).Status))];
            continue

        end

        Aj = jsondecode(fileread(AFile));

        if ~isstruct(Aj) || ~isfield(Aj, 'Analyses')

            Rows = [Rows; placeholderRow(char(Br(k).BranchID), ...
                char(Br(k).Status))];
            continue

        end

        for e = 1:2

            EstNames = {'EKF', 'UKF'};
            Est = EstNames{e};

            if ~isfield(Aj.Analyses, Est) ...
                    || ~isstruct(Aj.Analyses.(Est))

                continue

            end

            if ~any(strcmp(Est, Executed))

                Executed{end + 1} = Est; %#ok<AGROW>

            end

            Rows = [Rows; metricRow(char(Br(k).BranchID), Est, ...
                Aj.Analyses.(Est))];

        end

    end

    if isempty(Executed)

        Executed = {'(none executed)'};

    end

    Data.Estimators = Executed;
    LblEstSel.Text = ['Estimators: ' strjoin(Executed, ', ')];
    Data.MetricRows = Rows;

    if ~isempty(Rows)

        TblMetrics.Data = Rows;

    end

    % --- figures ---
    Figs = dir(fullfile(ExperimentDir, 'Figures', '*.png'));
    Names = cell(1, numel(Figs));

    for k = 1:numel(Figs)

        Names{k} = Figs(k).name;

    end

    Data.Figures = Names;

    if ~isempty(Names)

        DropFig.Items = Names;
        DropFig.Value = Names{1};
        ImgResult.ImageSource = fullfile(Figs(1).folder, Figs(1).name);
        DropFig.ValueChangedFcn = @(~, ~) setFigure();

    end

    function setFigure()

        Sel = char(DropFig.Value);

        for j = 1:numel(Figs)

            if strcmp(Figs(j).name, Sel)

                ImgResult.ImageSource = fullfile( ...
                    Figs(j).folder, Figs(j).name);

            end

        end

    end

    BtnFolder.ButtonPushedFcn = @(~, ~) openFolder(ExperimentDir);

end

function Row = metricRow(BranchID, Est, A)
%METRICROW One branch x estimator row from a persisted analysis.

    O = A.Overall;
    P = O.PositionRMSE_m(:);
    V = O.VelocityRMSE_mps(:);

    Pre = 'NotAssessed';
    Dur = 'NotAssessed';
    Post = 'NotAssessed';
    Peak = 'NotAssessed';
    Last = 'NotAssessed';
    FirstPost = 'NotAssessed';
    Final = 'NotAssessed';

    W = [];

    if isfield(A, 'Windows') && isstruct(A.Windows) ...
            && ~isempty(A.Windows)

        W = A.Windows(1);

    end

    if ~isempty(W)

        Pre = numOr(W.Pre.RMSE3D_m, 'NotAssessed');
        Dur = numOr(W.During.RMSE3D_m, 'NotAssessed');
        Post = numOr(W.Post.RMSE3D_m, 'NotAssessed');
        Peak = numOr(W.During.PeakError3D_m, 'NotAssessed');
        Last = numOr(W.During.LastError3D_m, 'NotAssessed');
        FirstPost = numOr(W.Post.EntryError3D_m, 'NotAssessed');
        Final = numOr(W.Post.LastError3D_m, 'NotAssessed');

    end

    % Stored PositionRMSE_m is the N/E/D component vector. Reporting
    % convention (2026-12-14 acceptance): Horizontal = hypot(N, E),
    % Vertical = |D|, 3D = norm of the components (Position3DRMSE_m).
    Row = {BranchID, Est, ...
        numOr(hypot(P(1), P(2)), 'NaN'), numOr(abs(P(3)), 'NaN'), ...
        numOr(O.Position3DRMSE_m, 'NaN'), ...
        numOr(V(1), 'NaN'), numOr(V(2), 'NaN'), numOr(V(3), 'NaN'), ...
        numOr(norm(V), 'NaN'), ...
        numOr(O.AttitudeAngularRMSE_rad, 'NaN'), ...
        Pre, Dur, Post, Peak, Last, FirstPost, Final};

end

function Row = placeholderRow(BranchID, Status)
%PLACEHOLDERROW Row for a branch without persisted analysis.

    Row = [{BranchID, 'NotExecuted'}, ...
        repmat({['(' Status ')']}, 1, 15)];

end

function S = numOr(V, Fallback)
%NUMOR Format a finite scalar, else the fallback text.

    if isnumeric(V) && isscalar(V) && isfinite(V)

        S = sprintf('%.4g', V);

    else

        S = Fallback;

    end

end

function openFolder(ExperimentDir)
%OPENFOLDER Open the experiment output folder in the OS file browser.

    if ispc

        system(['explorer "' ExperimentDir '"']);

    end

end
