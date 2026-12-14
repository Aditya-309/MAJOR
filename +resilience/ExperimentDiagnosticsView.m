function Data = ExperimentDiagnosticsView(Parent, ExperimentDir)
%EXPERIMENTDIAGNOSTICSVIEW Static diagnostics for one saved experiment.
%
%   Data = EXPERIMENTDIAGNOSTICSVIEW(Parent, ExperimentDir) (re)builds
%   the diagnostics view inside the given uigridlayout Parent from the
%   SAVED experiment artifacts (ExperimentManifest.json and
%   Analyses_<BranchID>.json). Branch and estimator selectors re-render
%   the same static report; nothing is rerun and no estimation or
%   evaluation algorithm is duplicated - only persisted diagnostic
%   series are read.
%
%   Report sections: navigation mode timeline, GNSS availability and
%   measurement acceptance, sensor health, outage timing and duration,
%   reacquisition timing, operational and accuracy recovery, rejected
%   measurement counts, position covariance and uncertainty, NEES and
%   NIS, and the recorded evidence-based explanations. Values that were
%   never computed are shown as 'NotAssessed' or 'NotExecuted' -
%   never invented.
%
%   Data fields: ExperimentID, BranchIDs, Estimators, ReportText,
%   CurrentBranch, CurrentEstimator.
%
%   See also: ExperimentResultsView, LoadExperiment, ResilienceGUI.

    if ~(ischar(ExperimentDir) || (isstring(ExperimentDir) ...
            && isscalar(ExperimentDir)))

        error( ...
            'Resilience:ExperimentDiagnosticsView:InvalidInput', ...
            'ExperimentDir must be a text scalar.');

    end

    ExperimentDir = char(ExperimentDir);

    delete(Parent.Children);

    Grid = uigridlayout(Parent, [2, 1]);
    Grid.RowHeight = {30, '1x'};
    Grid.Padding = [4, 4, 4, 4];

    SelGrid = uigridlayout(Grid, [1, 4]);
    SelGrid.Layout.Row = 1;
    SelGrid.RowHeight = {26};
    SelGrid.ColumnWidth = {110, 200, 110, 200};

    LblB = uilabel(SelGrid, 'Text', 'Branch:', ...
        'HorizontalAlignment', 'right');
    LblB.Layout.Row = 1; LblB.Layout.Column = 1;
    DropBranch = uidropdown(SelGrid, 'Items', {'(none)'}, ...
        'Value', '(none)');
    DropBranch.Layout.Row = 1; DropBranch.Layout.Column = 2;

    LblE = uilabel(SelGrid, 'Text', 'Estimator:', ...
        'HorizontalAlignment', 'right');
    LblE.Layout.Row = 1; LblE.Layout.Column = 3;
    DropEst = uidropdown(SelGrid, 'Items', {'(none)'}, ...
        'Value', '(none)');
    DropEst.Layout.Row = 1; DropEst.Layout.Column = 4;

    TxtReport = uitextarea(Grid, 'Editable', 'off', ...
        'Value', {'No experiment loaded.'}, 'FontName', 'Consolas');
    TxtReport.Layout.Row = 2;

    Data = struct();
    Data.ExperimentID = '';
    Data.BranchIDs = {};
    Data.Estimators = {};
    Data.ReportText = {'No experiment loaded.'};
    Data.CurrentBranch = '';
    Data.CurrentEstimator = '';

    if ~isfolder(ExperimentDir) ...
            || ~isfile(fullfile(ExperimentDir, 'ExperimentManifest.json'))

        TxtReport.Value = {['No saved experiment at ' ExperimentDir]};
        return

    end

    M = resilience.LoadExperiment(ExperimentDir);
    Data.ExperimentID = char(M.ExperimentID);

    Br = M.Branches;

    if ~isstruct(Br)

        Br = struct([]);

    end

    IDs = {};

    for k = 1:numel(Br)

        IDs{end + 1} = char(Br(k).BranchID); %#ok<AGROW>

    end

    if isempty(IDs)

        IDs = {'(none)'};

    end

    Data.BranchIDs = IDs;
    DropBranch.Items = IDs;
    DropBranch.Value = IDs{1};

    % Estimator selection from the first branch with analyses.
    Executed = {'EKF', 'UKF'};
    FirstA = [];

    for k = 1:numel(Br)

        AFile = fullfile(ExperimentDir, ...
            ['Analyses_' char(Br(k).BranchID) '.json']);

        if isfile(AFile)

            FirstA = jsondecode(fileread(AFile));
            break

        end

    end

    if isstruct(FirstA) && isfield(FirstA, 'Analyses')

        Keep = {};

        for e = 1:numel(Executed)

            if isfield(FirstA.Analyses, Executed{e}) ...
                    && isstruct(FirstA.Analyses.(Executed{e}))

                Keep{end + 1} = Executed{e}; %#ok<AGROW>

            end

        end

        if ~isempty(Keep)

            Executed = Keep;

        end

    end

    Data.Estimators = Executed;
    DropEst.Items = Executed;
    DropEst.Value = Executed{1};

    DropBranch.ValueChangedFcn = @(~, ~) refreshReport();
    DropEst.ValueChangedFcn = @(~, ~) refreshReport();
    refreshReport();

    function refreshReport()

        BID = char(DropBranch.Value);
        Est = char(DropEst.Value);
        Data.CurrentBranch = BID;
        Data.CurrentEstimator = Est;
        TxtReport.Value = buildReport(ExperimentDir, M, Br, BID, Est);
        Data.ReportText = TxtReport.Value;

    end

end

function Txt = buildReport(ExperimentDir, M, Br, BID, Est)
%BUILDREPORT Compose the static diagnostics report text.

    Txt = {};
    Txt{end + 1} = sprintf('Experiment %s | Status: %s', ...
        char(M.ExperimentID), char(M.Status));
    Txt{end + 1} = sprintf('Branch %s | Estimator %s', BID, Est);
    Txt{end + 1} = '';

    BranchStatus = 'unknown';
    ErrorMessage = '';

    for k = 1:numel(Br)

        if strcmp(char(Br(k).BranchID), BID)

            BranchStatus = char(Br(k).Status);

            if isfield(Br(k), 'ErrorMessage') ...
                    && ~isempty(Br(k).ErrorMessage)

                ErrorMessage = char(Br(k).ErrorMessage);

            end

        end

    end

    Txt{end + 1} = ['Branch status: ' BranchStatus];

    AFile = fullfile(ExperimentDir, ['Analyses_' BID '.json']);

    if ~isfile(AFile)

        Txt{end + 1} = 'Analyses: NotExecuted (no persisted analysis).';

        if ~isempty(ErrorMessage)

            Txt{end + 1} = ['Failure: ' ErrorMessage];

        end

        return

    end

    Aj = jsondecode(fileread(AFile));

    if ~isstruct(Aj) || ~isfield(Aj, 'Analyses') ...
            || ~isfield(Aj.Analyses, Est) ...
            || ~isstruct(Aj.Analyses.(Est))

        Txt{end + 1} = ['Analysis for ' Est ': NotExecuted'];

        return

    end

    A = Aj.Analyses.(Est);

    % --- navigation mode timeline ---
    Txt{end + 1} = '';
    Txt{end + 1} = '--- Navigation mode timeline (causal diagnostic) ---';

    if isfield(A, 'Modes') && isstruct(A.Modes) ...
            && isfield(A.Modes, 'Time_s') && ~isempty(A.Modes.Time_s)

        T = A.Modes.Time_s(:);
        Md = A.Modes.Mode;

        if ischar(Md)

            Md = cellstr(Md);

        end

        Seg = 1;

        for i = 2:numel(T)

            if ~strcmp(Md{i}, Md{Seg(1)})

                Seg(end + 1) = i; %#ok<AGROW>

            end

        end

        Seg(end + 1) = numel(T) + 1;

        for i = 1:numel(Seg) - 1

            Txt{end + 1} = sprintf('  %8.2f - %8.2f s : %s', ...
                T(Seg(i)), T(Seg(i + 1) - 1), Md{Seg(i)}); %#ok<AGROW>

        end

    else

        Txt{end + 1} = '  NotAssessed (no mode series).';

    end

    % --- outage timing / windows ---
    Txt{end + 1} = '';
    Txt{end + 1} = '--- Outage windows (requested vs realized) ---';

    if isfield(A, 'Windows') && isstruct(A.Windows)

        for k = 1:numel(A.Windows)

            W = A.Windows(k);
            Txt{end + 1} = sprintf( ...
                '  %s (%s): scheduled %s s, realized %s s, growth %s m', ...
                char(W.Label), char(W.Type), ...
                mat2str(round(W.Window_s * 10) / 10), ...
                mat2str(round(W.RealizedWindow_s * 10) / 10), ...
                numOr(W.NetGrowth_m)); %#ok<AGROW>

        end

    else

        Txt{end + 1} = '  None (no scheduled degradation events).';

    end

    % --- recovery / reacquisition ---
    Txt{end + 1} = '';
    Txt{end + 1} = ['--- Reacquisition and recovery ', ...
        '(criterion values not supplied = NotAssessed) ---'];

    if isfield(A, 'Recovery') && isstruct(A.Recovery)

        for k = 1:numel(A.Recovery)

            R = A.Recovery(k);
            Txt{end + 1} = sprintf( ...
                '  %s: last accepted GNSS %s s | first accepted %s s', ...
                char(R.Label), ...
                numOr(R.LastAcceptedGNSSCorrection_s), ...
                numOr(R.FirstAcceptedGNSSCorrection_s)); %#ok<AGROW>
            Txt{end + 1} = sprintf( ...
                '    operational: %s | accuracy: %s', ...
                char(R.OperationalOutcome), ...
                char(R.AccuracyOutcome)); %#ok<AGROW>

        end

    else

        Txt{end + 1} = '  NotAssessed (no scheduled events).';

    end

    % --- GNSS availability / acceptance / rejected counts (NIS) ---
    Txt{end + 1} = '';
    Txt{end + 1} = ['--- GNSS availability and measurement acceptance ', ...
        '(NIS per type) ---'];

    if isfield(A, 'NISPerType') && isstruct(A.NISPerType)

        Fn = fieldnames(A.NISPerType);

        for k = 1:numel(Fn)

            S = A.NISPerType.(Fn{k});

            if isstruct(S)

                Txt{end + 1} = sprintf( ...
                    '  %s: NIS mean %s (expected %s), applied %s, verdict %s', ...
                    Fn{k}, numOr(getFieldOr(S, 'NISMean', NaN)), ...
                    numOr(getFieldOr(S, 'ExpectedNIS', NaN)), ...
                    numOr(getFieldOr(S, 'AppliedCount', NaN)), ...
                    char(getFieldOr(S, 'Verdict', 'NotAssessed'))); %#ok<AGROW>

                if isfield(S, 'Counts') && isstruct(S.Counts)

                    Cn = fieldnames(S.Counts);
                    Parts = {};

                    for j = 1:numel(Cn)

                        Parts{end + 1} = sprintf('%s=%s', Cn{j}, ...
                            numOr(S.Counts.(Cn{j}))); %#ok<AGROW>

                    end

                    Txt{end + 1} = ['    counts: ' ...
                        strjoin(Parts, ', ')]; %#ok<AGROW>

                end

            end

        end

    else

        Txt{end + 1} = '  NotAssessed';

    end

    % --- sensor health ---
    Txt{end + 1} = '';
    Txt{end + 1} = '--- Sensor health ---';

    if isfield(A, 'SensorHealth') && isstruct(A.SensorHealth) ...
            && ~isempty(A.SensorHealth)

        SH = A.SensorHealth;
        Fn = fieldnames(SH);

        for k = 1:numel(Fn)

            Txt{end + 1} = sprintf('  %s: %s', Fn{k}, ...
                summarizeValue(SH.(Fn{k}))); %#ok<AGROW>

        end

    else

        Txt{end + 1} = '  No health degradation recorded.';

    end

    % --- covariance and uncertainty ---
    Txt{end + 1} = '';
    Txt{end + 1} = '--- Position covariance / uncertainty (15-state) ---';

    if isfield(A, 'Covariance') && isstruct(A.Covariance) ...
            && isfield(A.Covariance, 'CovDiagEnd')

        Cd = A.Covariance.CovDiagEnd(:);
        Cp = A.Covariance.CovDiagPeak(:);
        Txt{end + 1} = sprintf( ...
            '  sigmaPos3D end = %.3f m | peak = %.3f m', ...
            sqrt(sum(Cd(1:3))), sqrt(sum(Cp(1:3))));
        Txt{end + 1} = ['  CovDiagEnd: ' mat2str(Cd', 4)];

    else

        Txt{end + 1} = '  NotExecuted (no persisted covariance).';

    end

    % --- NEES ---
    Txt{end + 1} = '';
    Txt{end + 1} = '--- NEES (9-DoF position/velocity/attitude) ---';

    if isfield(A, 'Overall') && isstruct(A.Overall)

        O = A.Overall;
        Txt{end + 1} = sprintf( ...
            '  NEES mean %s (expected %s, DoF %s), method %s', ...
            numOr(getFieldOr(O, 'NEESMean', NaN)), ...
            numOr(getFieldOr(O, 'NEESDoF', NaN)), ...
            numOr(getFieldOr(O, 'NEESDoF', NaN)), ...
            char(getFieldOr(O, 'NEESMethod', 'NotAssessed')));
        Txt{end + 1} = [ ...
            '  NOTE: NEES/NIS samples are temporally correlated ', ...
            '(descriptive only).'];

    else

        Txt{end + 1} = '  NotExecuted';

    end

    % --- recorded explanations ---
    Txt{end + 1} = '';
    Txt{end + 1} = '--- Recorded evidence and explanations ---';

    if isfield(A, 'Notes') && ~isempty(A.Notes)

        Nt = A.Notes;

        if ischar(Nt)

            Nt = cellstr(Nt);

        end

        for k = 1:numel(Nt)

            Txt{end + 1} = ['  - ' char(Nt{k})]; %#ok<AGROW>

        end

    else

        Txt{end + 1} = '  None recorded.';

    end

    if ~isempty(ErrorMessage)

        Txt{end + 1} = ['  FAILURE: ' ErrorMessage];

    end

    if ~isempty(getFieldOr(M, 'Warnings', []))

        Wn = M.Warnings;

        if ischar(Wn)

            Wn = cellstr(Wn);

        end

        for k = 1:numel(Wn)

            Txt{end + 1} = ['  WARNING: ' char(Wn{k})]; %#ok<AGROW>

        end

    end

end

function V = getFieldOr(S, Name, Default)

    if isstruct(S) && isfield(S, Name)

        V = S.(Name);

    else

        V = Default;

    end

end

function S = numOr(V)
%NUMOR Format a finite scalar, else 'NotAssessed'.

    if isnumeric(V) && isscalar(V) && isfinite(V)

        S = sprintf('%.4g', V);

    else

        S = 'NotAssessed';

    end

end

function S = summarizeValue(V)
%SUMMARIZEVALUE Compact text for an arbitrary diagnostic value.

    if ischar(V) || isstring(V)

        S = char(V);

    elseif isnumeric(V) && isscalar(V)

        S = numOr(V);

    elseif isnumeric(V) && numel(V) <= 6

        S = mat2str(V', 4);

    elseif isstruct(V) && isscalar(V)

        S = ['struct{' strjoin(fieldnames(V), ',') '}'];

    elseif iscell(V)

        S = sprintf('cell (%d entries)', numel(V));

    else

        S = 'NotAssessed';

    end

end
