function Analysis = AnalyzeBranch(Results, Schedule, EstimatorName, ...
    ModeConfig, RecoveryConfig, Availability, FlightEnd_s, Timeline)
%ANALYZEBRANCH Windowed resilience analysis of one branch (Block 11).
%
%   Analysis = ANALYZEBRANCH(Results, Schedule, EstimatorName,
%   ModeConfig, RecoveryConfig, Availability, FlightEnd_s, Timeline)
%   produces the
%   full error / drift / uncertainty / health / recovery analysis of one
%   matched experiment branch, reusing the EXISTING estimation outputs:
%
%       - per-row error, NEES and covariance series exported by the
%         existing evaluation stage (estimation.CalculateEstimationMetrics
%         conventions; ground truth is consumed only by that evaluator,
%         never here);
%       - per-update innovation/acceptance records
%         (Results.Diagnostics.Innovations.<Filter>);
%       - Timeline: the measurement timeline rebuilt by the caller via
%         estimation.BuildMeasurementTimeline (pure derivation from the
%         preprocessed input; pass [] to skip mode monitoring).
%
%   Event-window metrics follow the design document: per event and per
%   region (pre / during / post) the entry error, last in-window error,
%   peak, RMSE, net error growth and growth rate over ACTUAL elapsed
%   time (growth rate is undefined for zero duration). Bias states are
%   reported as ESTIMATES, never as individual accuracy guarantees.
%   Sequential NEES/NIS samples are correlated and are never treated as
%   independent trials.
%
%   Analysis fields:
%       .Estimator, .Overall (full-flight metrics), .Windows (per event),
%       .Modes (causal), .Recovery, .SensorHealth, .NISPerType,
%       .AirDataDiagnostics, .Notes
%
%   See also: MonitorNavigationModes, AnalyzeRecovery, CompareBranches.

    if nargin < 4, ModeConfig = struct(); end
    if nargin < 5, RecoveryConfig = struct(); end
    if nargin < 6, Availability = []; end
    if nargin < 7, FlightEnd_s = NaN; end
    if nargin < 8, Timeline = []; end

    Est = char(EstimatorName);

    Analysis = struct();
    Analysis.Estimator = Est;
    Analysis.Notes = {};

    %% Locate the exported series for the selected chain

    Fwd = getSub(getSub(Results, 'Forward'), Est);

    if isempty(Fwd)

        error( ...
            'Resilience:AnalyzeBranch:SeriesMissing', ...
            'Results.Forward.%s is missing.', Est);

    end

    Time = Fwd.Time_s(:);
    State = Fwd.State;
    CovDiag = Fwd.CovDiag;
    Valid = getSub(Fwd, 'Valid');

    if isempty(Valid)

        Valid = true(size(Time));

    else

        Valid = logical(Valid(:));

    end

    if ~isfinite(FlightEnd_s) && ~isempty(Time)

        FlightEnd_s = Time(end);

    end

    %% Truth-based per-row series from the sanctioned evaluator

    EvalName = ['Forward' Est];
    Ev = getSub(getSub(Results, 'Evaluation'), EvalName);

    PosErr = getSub(Ev, 'PositionError_m');
    VelErr = getSub(Ev, 'VelocityError_mps');
    AttErr = getSub(Ev, 'AttitudeAngularError_rad');
    NEES = getSub(Ev, 'NEES');

    if isempty(PosErr)

        Analysis.Notes{end + 1} = [ ...
            'Ground-truth evaluation series not present: ', ...
            'truth-based window metrics are not assessed for this ', ...
            'branch (evaluation disabled or failed).'];

    end

    %% Per-row position error norm (3D and horizontal)

    Pos3D = sqrt(sum(PosErr .^ 2, 2));
    PosH = sqrt(PosErr(:, 1) .^ 2 + PosErr(:, 2) .^ 2);

    Row = struct();
    Row.Time_s = Time;
    Row.PositionError3D_m = Pos3D;
    Row.PositionErrorHorizontal_m = PosH;
    Row.NEES9DoF = NEES;
    Analysis.Series = Row;

    %% Overall metrics (reused evaluator values where available)

    Overall = struct();
    Overall.Label = getSub(Ev, 'Label');
    Overall.EvaluatedRows = getSub(Ev, 'EvaluatedRows');
    Overall.ExcludedRows = getSub(Ev, 'ExcludedRows');
    Overall.Position3DRMSE_m = getSub(Ev, 'Position3DRMSE_m');
    Overall.PositionRMSE_m = getSub(Ev, 'PositionRMSE_m');
    Overall.PositionMaxAbs_m = getSub(Ev, 'PositionMaxAbs_m');
    Overall.VelocityRMSE_mps = getSub(Ev, 'VelocityRMSE_mps');
    Overall.AttitudeAngularRMSE_rad = ...
        getSub(Ev, 'AttitudeAngularRMSE_rad');
    Overall.NEESMean = getSub(Ev, 'NEESMean');
    Overall.NEESMethod = getSub(Ev, 'NEESMethod');
    Overall.NEESDoF = getSub(Ev, 'NEESDoF');
    Overall.Coverage = getSub(Ev, 'Coverage');
    Overall.BiasEstimateMean = stateBlockMeans(State, Time, ...
        -Inf, Inf);
    Analysis.Overall = Overall;

    %% Event windows (pre / during / post)

    Windows = struct( ...
        'Label', {}, 'Type', {}, 'Window_s', {}, ...
        'Pre', {}, 'During', {}, 'Post', {}, ...
        'NetGrowth_m', {}, 'GrowthRate_mps', {}, 'Notes', {});

    for k = 1:numel(Schedule.Events)

        E = Schedule.Events(k);
        W0 = E.RequestedWindow_s(1);
        W1 = E.RequestedWindow_s(2);

        if isinf(W1)

            W1 = FlightEnd_s + 1e-9;

        end

        PreMask = (Time < W0 - 1e-12) & Valid;
        DurMask = (Time >= W0 - 1e-12) & (Time < W1 - 1e-12) & Valid;
        PostMask = (Time >= W1 - 1e-12) & Valid;

        W = struct();
        W.Label = E.Label;
        W.Type = E.Type;
        W.Window_s = [W0, W1];
        W.RealizedWindow_s = E.RealizedWindow_s;
        W.Pre = windowMetrics(Time, Pos3D, PosH, PosErr, VelErr, ...
            AttErr, NEES, CovDiag, State, PreMask);
        W.During = windowMetrics(Time, Pos3D, PosH, PosErr, VelErr, ...
            AttErr, NEES, CovDiag, State, DurMask);
        W.Post = windowMetrics(Time, Pos3D, PosH, PosErr, VelErr, ...
            AttErr, NEES, CovDiag, State, PostMask);

        if isfinite(W.During.EntryError3D_m) && ...
                isfinite(W.During.LastError3D_m)

            W.NetGrowth_m = W.During.LastError3D_m ...
                - W.During.EntryError3D_m;

            Duration = W.During.LastTime_s - W.During.FirstTime_s;

            if Duration > 0

                W.GrowthRate_mps = W.NetGrowth_m / Duration;

            else

                W.GrowthRate_mps = NaN;
                W.Notes = [ ...
                    'Zero-duration window: growth rate undefined.'];

            end

        else

            W.NetGrowth_m = NaN;
            W.GrowthRate_mps = NaN;

        end

        if isempty(Windows)

            Windows = W;

        else

            Windows(end + 1) = W; %#ok<AGROW>

        end

    end

    Analysis.Windows = Windows;

    %% Causal mode monitoring and recovery assessment

    Updates = getSub(getSub(getSub(Results, 'Diagnostics'), ...
        'Innovations'), Est);

    Modes = [];

    if ~isempty(Updates) && ~isempty(getSub(Updates, 'Time_s')) ...
            && ~isempty(Timeline)

        Modes = resilience.MonitorNavigationModes( ...
            Timeline, Updates, ModeConfig);

    elseif isempty(Timeline)

        Analysis.Notes{end + 1} = [ ...
            'Measurement timeline unavailable: navigation-mode ', ...
            'monitoring not assessed for this branch.'];

    else

        Analysis.Notes{end + 1} = [ ...
            'Innovation records missing: navigation-mode monitoring ', ...
            'not assessed for this branch.'];

    end

    Analysis.Modes = Modes;

    if ~isempty(Modes) && ~isempty(Schedule)

        Analysis.Recovery = resilience.AnalyzeRecovery( ...
            Modes, Updates, Schedule, RecoveryConfig, Availability, ...
            struct('Time_s', Time, ...
            'PositionError3D_m', Pos3D), FlightEnd_s);

    else

        Analysis.Recovery = [];

    end

    %% NIS per type and sensor health (existing diagnostics)

    Analysis.NISPerType = [];

    try

        Analysis.NISPerType = estimation.CalculateNISPerType(Updates);

    catch

        Analysis.Notes{end + 1} = ...
            'CalculateNISPerType failed: NIS per type not assessed.';

    end

    Analysis.SensorHealth = getSub(getSub(Results, 'Diagnostics'), ...
        'SensorHealth');
    Analysis.AirDataDiagnostics = getSub(getSub( ...
        getSub(Results, 'Diagnostics'), 'AirData'), Est);

    Analysis.Covariance = struct( ...
        'CovDiagEnd', lastFiniteRow(CovDiag), ...
        'CovDiagPeak', maxFiniteRows(CovDiag));

end

function V = getSub(S, Name)
%GETSUB Safe field access (returns [] when absent).

    V = [];

    if isstruct(S) && isfield(S, Name)

        V = S.(Name);

    end

end

function W = windowMetrics(Time, Pos3D, PosH, PosErr, VelErr, AttErr, ...
    NEES, CovDiag, State, Mask)
%WINDOWMETRICS Error/uncertainty metrics of one time region.

    W = struct();
    W.SampleCount = sum(Mask);
    W.FirstTime_s = NaN;
    W.LastTime_s = NaN;
    W.EntryError3D_m = NaN;
    W.LastError3D_m = NaN;
    W.PeakError3D_m = NaN;
    W.PeakErrorHorizontal_m = NaN;
    W.RMSE3D_m = NaN;
    W.RMSEHorizontal_m = NaN;
    W.VelocityRMSE_mps = NaN;
    W.AttitudeRMSE_rad = NaN;
    W.NEESMean = NaN;
    W.NEESDoF = NaN;
    W.Coverage2SigmaPerAxis = nan(1, 3);
    W.BiasEstimateMean = nan(1, 6);

    if W.SampleCount == 0

        return

    end

    Idx = find(Mask);
    W.FirstTime_s = Time(Idx(1));
    W.LastTime_s = Time(Idx(end));
    W.EntryError3D_m = Pos3D(Idx(1));
    W.LastError3D_m = Pos3D(Idx(end));
    W.PeakError3D_m = max(Pos3D(Idx), [], 'omitnan');
    W.PeakErrorHorizontal_m = max(PosH(Idx), [], 'omitnan');
    W.RMSE3D_m = sqrt(mean(Pos3D(Idx) .^ 2, 'omitnan'));
    W.RMSEHorizontal_m = sqrt(mean(PosH(Idx) .^ 2, 'omitnan'));

    if ~isempty(VelErr)

        V3 = sqrt(sum(VelErr(Idx, :) .^ 2, 2));
        W.VelocityRMSE_mps = sqrt(mean(V3 .^ 2, 'omitnan'));

    end

    if ~isempty(AttErr)

        W.AttitudeRMSE_rad = ...
            sqrt(mean(AttErr(Idx) .^ 2, 'omitnan'));

    end

    if ~isempty(NEES)

        W.NEESMean = mean(NEES(Idx), 'omitnan');

        if ~isempty(State) && size(State, 2) >= 9

            W.NEESDoF = 9;

        end

    end

    if ~isempty(CovDiag) && size(CovDiag, 2) >= 3 && ~isempty(PosErr)

        Sigma = sqrt(CovDiag(Idx, 1:3));
        Covered = abs(PosErr(Idx, :)) <= 2 .* Sigma;
        W.Coverage2SigmaPerAxis = mean(Covered, 1, 'omitnan');

    end

    W.BiasEstimateMean = stateBlockMeans(State, Time, ...
        W.FirstTime_s, W.LastTime_s);

end

function Means = stateBlockMeans(State, Time, T0, T1)
%STATEBLOCKMEANS Mean bias-state estimates (b_a, b_g) in a window.

    Means = nan(1, 6);

    if isempty(State) || size(State, 2) < 15

        return

    end

    Mask = (Time >= T0 - 1e-12) & (Time <= T1 + 1e-12);

    if ~any(Mask)

        return

    end

    Block = State(Mask, 10:15);
    Means = mean(Block, 1, 'omitnan');

end

function Row = lastFiniteRow(M)
%LASTFINITEROW Last row of M that is entirely finite.

    Row = nan(1, size(M, 2));

    if isempty(M)

        return

    end

    for r = size(M, 1):-1:1

        if all(isfinite(M(r, :)))

            Row = M(r, :);
            return

        end

    end

end

function Row = maxFiniteRows(M)
%MAXFINITEROWS Per-column finite maximum of M.

    Row = nan(1, size(M, 2));

    if isempty(M)

        return

    end

    for c = 1:size(M, 2)

        Col = M(:, c);
        Col = Col(isfinite(Col));

        if ~isempty(Col)

            Row(c) = max(Col);

        end

    end

end
