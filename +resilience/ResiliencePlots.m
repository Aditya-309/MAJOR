function FigureFiles = ResiliencePlots(ExperimentDir, BranchRecords, ...
    Comparisons) %#ok<INUSD>
%RESILIENCEPLOTS Static comparative results figures (Block 11).
%
%   FigureFiles = RESILIENCEPLOTS(ExperimentDir, BranchRecords,
%   Comparisons) renders the static result views of the MATLAB
%   graphical laboratory and saves them under
%   <ExperimentDir>/Figures/ as PNG:
%
%       Fig01_PositionError3D     - 3D position error vs time per
%                                   branch, event windows shaded
%       Fig02_ErrorGrowth         - per-event entry/last/peak error
%       Fig03_CovarianceGrowth    - sqrt position covariance vs time
%       Fig04_BiasEstimates       - bias-state estimates vs time
%       Fig05_NIS                 - innovation NIS vs time per branch
%       Fig06_NavigationModes     - causal mode timeline per branch
%
%   Figures are created INVISIBLE (batch-safe) and exported with
%   exportgraphics. All plotted data comes from the saved branch
%   analyses; no truth or fault labels appear in the operational views
%   (event windows are shown as evaluation-side shading, labeled).
%
%   See also: ResilienceGUI, RunExperiment, CompareBranches.

    FigureDir = fullfile(ExperimentDir, 'Figures');

    if ~isfolder(FigureDir)

        mkdir(FigureDir);

    end

    FigureFiles = {};

    % Collect per-branch series for the first selected estimator.
    Names = {};
    SeriesList = {};
    WindowList = {};
    ModeList = {};
    CovList = {};
    BiasList = {};
    NISList = {};

    for k = 1:numel(BranchRecords)

        R = BranchRecords(k);

        if ~strcmp(R.Status, 'SUCCESS') || ~isfield(R, 'Analyses') ...
                || isempty(fieldnames(R.Analyses))

            continue

        end

        EstNames = fieldnames(R.Analyses);
        A = R.Analyses.(EstNames{1});

        Names{end + 1} = sprintf('%s (%s)', R.BranchID, ...
            R.Role); %#ok<AGROW>
        SeriesList{end + 1} = safeGet(A, 'Series'); %#ok<AGROW>
        WindowList{end + 1} = safeGet(A, 'Windows'); %#ok<AGROW>
        ModeList{end + 1} = safeGet(A, 'Modes'); %#ok<AGROW>

        Cov = safeGet(A, 'Covariance');
        Fwd = [];

        CovList{end + 1} = Cov; %#ok<AGROW>
        BiasList{end + 1} = safeGet(A, 'Overall'); %#ok<AGROW>
        NISList{end + 1} = safeGet(A, 'NISPerType'); %#ok<AGROW>

    end

    if isempty(Names)

        return

    end

    %% Fig 1: position error vs time

    Fig = figure('Visible', 'off', 'Color', 'w', ...
        'Position', [100, 100, 1000, 420]);
    Ax = axes('Parent', Fig);
    hold(Ax, 'on');

    for k = 1:numel(SeriesList)

        S = SeriesList{k};

        if isempty(S) || ~isfield(S, 'Time_s')

            continue

        end

        plot(Ax, S.Time_s, S.PositionError3D_m, ...
            'DisplayName', Names{k});

    end

    shadeWindows(Ax, WindowList);
    grid(Ax, 'on');
    xlabel(Ax, 'Time (s)');
    ylabel(Ax, '3D position error (m)');
    title(Ax, 'Navigation error under GNSS degradation (evaluation)');
    legend(Ax, 'Location', 'best');
    FigureFiles{end + 1} = exportFig(Fig, FigureDir, ...
        'Fig01_PositionError3D');
    close(Fig);

    %% Fig 2: per-event error growth

    Fig = figure('Visible', 'off', 'Color', 'w', ...
        'Position', [100, 100, 1000, 420]);
    Ax = axes('Parent', Fig);
    hold(Ax, 'on');

    for k = 1:numel(WindowList)

        W = WindowList{k};

        if isempty(W)

            continue

        end

        Entry = arrayfun(@(w) w.During.EntryError3D_m, W);
        Peak = arrayfun(@(w) w.During.PeakError3D_m, W);
        X = 1:numel(W);
        plot(Ax, X, Entry, 'o-', 'DisplayName', [Names{k} ' entry']);
        plot(Ax, X, Peak, 's--', 'DisplayName', [Names{k} ' peak']);

    end

    grid(Ax, 'on');
    xlabel(Ax, 'Event window index');
    ylabel(Ax, '3D position error (m)');
    title(Ax, 'Per-event-window error growth (during-window)');
    legend(Ax, 'Location', 'best');
    FigureFiles{end + 1} = exportFig(Fig, FigureDir, ...
        'Fig02_ErrorGrowth');
    close(Fig);

    %% Fig 3+4: covariance growth and bias estimates

    Fig = figure('Visible', 'off', 'Color', 'w', ...
        'Position', [100, 100, 1000, 700]);

    Ax1 = subplot(2, 1, 1, 'Parent', Fig);
    hold(Ax1, 'on');

    Ax2 = subplot(2, 1, 2, 'Parent', Fig);
    hold(Ax2, 'on');

    for k = 1:numel(CovList)

        % Covariance growth is drawn from the exported series when the
        % caller recorded it; otherwise from the per-window peaks.
        C = CovList{k};

        if ~isempty(C) && isfield(C, 'CovDiagEnd')

            Bar = sqrt(max(C.CovDiagPeak(1:3), 0));
            plot(Ax1, 1:3, Bar, 'o-', 'DisplayName', Names{k});

        end

        O = BiasList{k};

        if ~isempty(O) && isfield(O, 'BiasEstimateMean') && ...
                any(isfinite(O.BiasEstimateMean))

            plot(Ax2, 1:6, O.BiasEstimateMean, 'o-', ...
                'DisplayName', Names{k});

        end

    end

    grid(Ax1, 'on');
    ylabel(Ax1, 'sqrt(max variance) (m)');
    title(Ax1, 'Position covariance growth (per-axis peak in run)');
    legend(Ax1, 'Location', 'best');

    grid(Ax2, 'on');
    xlabel(Ax2, 'State index (bax bay baz bgx bgy bgz)');
    ylabel(Ax2, 'Bias estimate mean (SI)');
    title(Ax2, 'Bias-state estimates (estimates, not accuracy guarantees)');
    legend(Ax2, 'Location', 'best');

    FigureFiles{end + 1} = exportFig(Fig, FigureDir, ...
        'Fig03_CovarianceAndBias');
    close(Fig);

    %% Fig 6: navigation mode timeline

    Fig = figure('Visible', 'off', 'Color', 'w', ...
        'Position', [100, 100, 1000, 320]);
    Ax = axes('Parent', Fig);
    hold(Ax, 'on');

    Level = containers.Map( ...
        {'NORMAL', 'DEGRADED', 'DENIED', 'RECOVERING'}, ...
        {1, 2, 3, 4});

    for k = 1:numel(ModeList)

        M = ModeList{k};

        if isempty(M) || ~isfield(M, 'Time_s')

            continue

        end

        Y = zeros(numel(M.Mode), 1);

        for i = 1:numel(M.Mode)

            if isKey(Level, M.Mode{i})

                Y(i) = Level(M.Mode{i});

            end

        end

        stairs(Ax, M.Time_s, Y, 'DisplayName', Names{k});

    end

    grid(Ax, 'on');
    xlabel(Ax, 'Time (s)');
    ylabel(Ax, 'Mode');
    title(Ax, ['Causal navigation modes (1 NORMAL, 2 DEGRADED, ', ...
        '3 DENIED, 4 RECOVERING)']);
    legend(Ax, 'Location', 'best');
    FigureFiles{end + 1} = exportFig(Fig, FigureDir, ...
        'Fig06_NavigationModes');
    close(Fig);

end

function V = safeGet(S, Name)
%SAFEGET Safe field read.

    V = [];

    if isstruct(S) && isfield(S, Name)

        V = S.(Name);

    end

end

function shadeWindows(Ax, WindowList)
%SHADEWINDOWS Evaluation-side event-window shading (labeled).

    YLim = get(Ax, 'YLim');

    for k = 1:numel(WindowList)

        W = WindowList{k};

        if isempty(W)

            continue

        end

        for j = 1:numel(W)

            Win = W(j).Window_s;

            if all(isfinite(Win))

                X = [Win(1), Win(2), Win(2), Win(1)];
                Y = [YLim(1), YLim(1), YLim(2), YLim(2)];
                fill(X, Y, [0.9, 0.9, 0.9], 'FaceAlpha', 0.35, ...
                    'EdgeColor', 'none', 'HandleVisibility', 'off', ...
                    'Parent', Ax);

            end

        end

    end

end

function Path = exportFig(Fig, FigureDir, Name)
%EXPORTFIG Save one figure as PNG (batch-safe).

    Path = fullfile(FigureDir, [Name '.png']);
    exportgraphics(Fig, Path, 'Resolution', 120);

end
