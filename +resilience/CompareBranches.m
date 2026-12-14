function Comparison = CompareBranches(BranchRecords, Schedule)
%COMPAREBRANCHES Matched comparative resilience evaluation (Block 11).
%
%   Comparison = COMPAREBRANCHES(BranchRecords, Schedule) compares the
%   matched experiment branches of ONE trial for ONE estimator and
%   produces the comparative resilience metrics plus evidence-linked
%   explanation records.
%
%   BranchRecords(i) fields:
%       .BranchID, .Role ('Reference' | 'IMUMag' | 'IMUOnly' |
%           'AllHealthy'), .Estimator, .Status, .Analysis
%       (.Analysis = output of AnalyzeBranch for successful branches)
%
%   Comparison fields:
%       .Pairs        - one record per (degraded branch vs matched
%                       reference): per-event-window paired differences
%                       (RMSE, peak, drift rate, NEES, coverage) with
%                       explicit comparison labeling
%       .Explanations - evidence-linked explanation records (observed
%                       behavior, evidence pointers, possible
%                       contributors, limitations). A unique root cause
%                       is NEVER asserted from correlation.
%       .FailedBranches - failed branch ids kept visible
%
%   Matching semantics (design document section 5):
%       - the Reference is the GNSS-aided branch with the same truth,
%         underlying noise realization and non-target settings;
%       - with non-GNSS faults configured, the Reference IS the GNSS-only
%         matched control and the AllHealthy branch is labeled separately;
%       - the IMUOnly branch removes magnetometer availability during
%         complete denial (experiment policy, not FDIR isolation).
%
%   See also: AnalyzeBranch, RunExperiment, ResiliencePlots.

    Comparison = struct();
    Comparison.Pairs = struct( ...
        'BranchID', {}, 'Role', {}, 'ReferenceID', {}, ...
        'ComparisonLabel', {}, 'Windows', {}, 'Overall', {});
    Comparison.Explanations = struct( ...
        'BranchID', {}, 'WindowLabel', {}, 'ObservedBehavior', {}, ...
        'EvidencePointers', {}, 'PossibleContributors', {}, ...
        'Limitations', {});
    Comparison.FailedBranches = {};
    Comparison.Notes = {};

    Refs = {};

    for i = 1:numel(BranchRecords)

        if strcmp(BranchRecords(i).Role, 'Reference') && ...
                strcmp(BranchRecords(i).Status, 'SUCCESS')

            Refs{end + 1} = i;

        elseif ~strcmp(BranchRecords(i).Status, 'SUCCESS')

            Comparison.FailedBranches{end + 1} = ...
                BranchRecords(i).BranchID;

        end

    end

    if isempty(Refs)

        Comparison.Notes{end + 1} = [ ...
            'No successful matched reference: comparative results are ', ...
            'unavailable and are not claimed.'];

        return

    end

    HasAllHealthy = any(arrayfun(@(r) strcmp(r.Role, 'AllHealthy') ...
        && strcmp(r.Status, 'SUCCESS'), BranchRecords));

    for i = 1:numel(BranchRecords)

        Rec = BranchRecords(i);

        if ~strcmp(Rec.Status, 'SUCCESS') || ...
                strcmp(Rec.Role, 'Reference')

            continue

        end

        RefIdx = Refs{1};
        Ref = BranchRecords(RefIdx);

        Pair = struct();
        Pair.BranchID = Rec.BranchID;
        Pair.Role = Rec.Role;
        Pair.ReferenceID = Ref.BranchID;

        if HasAllHealthy && strcmp(Rec.Role, 'AllHealthy')

            Pair.ComparisonLabel = [ ...
                'All-healthy comparison (separately labeled; no ', ...
                'faults applied)'];

        elseif strcmp(Rec.Role, 'IMUOnly')

            Pair.ComparisonLabel = [ ...
                'Matched GNSS-denial comparison: GNSS denied and ', ...
                'magnetometer availability removed during complete ', ...
                'denial (experiment policy); reference is GNSS-aided ', ...
                'with identical truth and noise realization'];

        else

            Pair.ComparisonLabel = [ ...
                'Matched GNSS-degradation comparison (magnetometer ', ...
                'retained); reference is GNSS-aided with identical ', ...
                'truth and noise realization'];

        end

        %% Per-window paired differences

        Windows = struct( ...
            'Label', {}, 'Type', {}, ...
            'RMSE3D_Branch_m', {}, 'RMSE3D_Reference_m', {}, ...
            'DeltaRMSE3D_m', {}, ...
            'Peak3D_Branch_m', {}, 'Peak3D_Reference_m', {}, ...
            'DeltaPeak3D_m', {}, ...
            'GrowthRate_Branch_mps', {}, ...
            'GrowthRate_Reference_mps', {}, ...
            'DeltaGrowthRate_mps', {}, ...
            'NEESMean_Branch', {}, 'NEESMean_Reference', {}, ...
            'DeltaNEESMean', {}, ...
            'Coverage2Sigma_Branch', {}, ...
            'Coverage2Sigma_Reference', {});

        for k = 1:numel(Rec.Analysis.Windows)

            B = Rec.Analysis.Windows(k);
            R = matchWindow(Ref.Analysis.Windows, B.Label);

            W = struct();
            W.Label = B.Label;
            W.Type = B.Type;
            W.RMSE3D_Branch_m = B.During.RMSE3D_m;
            W.Peak3D_Branch_m = B.During.PeakError3D_m;
            W.GrowthRate_Branch_mps = B.GrowthRate_mps;
            W.NEESMean_Branch = B.During.NEESMean;
            W.Coverage2Sigma_Branch = B.During.Coverage2SigmaPerAxis;

            if isempty(R)

                W.RMSE3D_Reference_m = NaN;
                W.Peak3D_Reference_m = NaN;
                W.GrowthRate_Reference_mps = NaN;
                W.NEESMean_Reference = NaN;
                W.Coverage2Sigma_Reference = nan(1, 3);

            else

                W.RMSE3D_Reference_m = R.During.RMSE3D_m;
                W.Peak3D_Reference_m = R.During.PeakError3D_m;
                W.GrowthRate_Reference_mps = R.GrowthRate_mps;
                W.NEESMean_Reference = R.During.NEESMean;
                W.Coverage2Sigma_Reference = ...
                    R.During.Coverage2SigmaPerAxis;

            end

            W.DeltaRMSE3D_m = W.RMSE3D_Branch_m - W.RMSE3D_Reference_m;
            W.DeltaPeak3D_m = W.Peak3D_Branch_m - W.Peak3D_Reference_m;
            W.DeltaGrowthRate_mps = ...
                W.GrowthRate_Branch_mps - W.GrowthRate_Reference_mps;
            W.DeltaNEESMean = ...
                W.NEESMean_Branch - W.NEESMean_Reference;

            if isempty(Windows)

                Windows = W;

            else

                Windows(end + 1) = W;

            end

            %% Evidence-linked explanation for this window

            X = explainWindow(Rec, Ref, B, R, W, Schedule);
            X.BranchID = Rec.BranchID;

            if isempty(Comparison.Explanations)

                Comparison.Explanations = X;

            else

                Comparison.Explanations(end + 1) = X;

            end

        end

        Pair.Windows = Windows;
        Pair.Overall = struct( ...
            'Position3DRMSE_Branch_m', ...
            overallField(Rec.Analysis, 'Position3DRMSE_m'), ...
            'Position3DRMSE_Reference_m', ...
            overallField(Ref.Analysis, 'Position3DRMSE_m'), ...
            'NEESMean_Branch', overallField(Rec.Analysis, 'NEESMean'), ...
            'NEESMean_Reference', overallField(Ref.Analysis, ...
            'NEESMean'));

        if isempty(Comparison.Pairs)

            Comparison.Pairs = Pair;

        else

            Comparison.Pairs(end + 1) = Pair;

        end

    end

end

function R = matchWindow(Windows, Label)
%MATCHWINDOW Find the same event window in the reference analysis.

    R = [];

    for k = 1:numel(Windows)

        if strcmp(Windows(k).Label, Label)

            R = Windows(k);
            return

        end

    end

end

function V = overallField(Analysis, Name)
%OVERALLFIELD Safe read of an overall metric.

    V = NaN;

    if isstruct(Analysis) && isfield(Analysis, 'Overall') && ...
            isfield(Analysis.Overall, Name)

        V = Analysis.Overall.(Name);

    end

end

function V = realizedWindow(B, Index)
%REALIZEDWINDOW Safe read of a realized window boundary.

    V = NaN;

    if isstruct(B) && isfield(B, 'RealizedWindow_s') && ...
            numel(B.RealizedWindow_s) >= Index

        V = B.RealizedWindow_s(Index);

    end

end

function X = explainWindow(Rec, Ref, B, R, W, Schedule) %#ok<INUSL>
%EXPLAINWINDOW One evidence-linked explanation record.

    X = struct();
    X.WindowLabel = B.Label;
    X.ObservedBehavior = '';
    X.EvidencePointers = {};
    X.PossibleContributors = {};
    X.Limitations = {};

    % Observed behavior: measured values only.
    X.ObservedBehavior = sprintf( ...
        ['Branch %s (role %s): during "%s" the 3D position error ', ...
         'entered at %.3f m, ended at %.3f m (peak %.3f m), RMSE ', ...
         '%.3f m, growth %.3f m over the window. Matched reference: ', ...
         'RMSE %.3f m, growth rate %.3f m/s. NEES mean (9-DoF) ', ...
         'branch %.3f vs reference %.3f.'], ...
        Rec.BranchID, Rec.Role, char(B.Label), ...
        B.During.EntryError3D_m, B.During.LastError3D_m, ...
        B.During.PeakError3D_m, B.During.RMSE3D_m, ...
        W.DeltaRMSE3D_m, W.RMSE3D_Reference_m, ...
        W.GrowthRate_Reference_mps, ...
        W.NEESMean_Branch, W.NEESMean_Reference);

    X.EvidencePointers = { ...
        sprintf('Analysis.Windows(%s).During', char(B.Label)), ...
        'Series.PositionError3D_m / Series.NEES9DoF', ...
        'Diagnostics.Innovations.<Filter> (acceptance outcomes)', ...
        sprintf('Schedule event "%s" realized window [%.3f, %.3f] s', ...
        char(B.Label), realizedWindow(B, 1), realizedWindow(B, 2))};

    % Possible contributors - explicitly NOT established causes.
    X.PossibleContributors{end + 1} = [ ...
        'Injected truth-side event (scheduled measurement ', ...
        'degradation) is present in the measurement record; the ', ...
        'estimator receives no fault label.'];

    if isfinite(B.During.NEESMean) && B.During.NEESMean > 25

        X.PossibleContributors{end + 1} = [ ...
            'NEES well above the 9-DoF expectation indicates the ', ...
            'estimate diverged from truth faster than its own ', ...
            'covariance declared - consistent with unmodeled drift ', ...
            'during reduced aiding; not a computed root cause.'];

    end

    if strcmp(Rec.Role, 'IMUOnly')

        X.PossibleContributors{end + 1} = [ ...
            'Magnetometer availability was removed during complete ', ...
            'denial by experiment policy, leaving inertial-only ', ...
            'attitude propagation - the documented magnetometer ', ...
            'observability null direction applies.'];

    end

    X.PossibleContributors{end + 1} = [ ...
        'Weak observability of accelerometer/gyro bias states ', ...
        'during reduced aiding (documented limitation L-03).'];

    X.Limitations = { ...
        'Flat-Earth process model envelope (documented <=300 s, ', ...
        'low dynamic pressure flights) bounds absolute claims.', ...
        'Sequential NEES/NIS samples are temporally correlated: ', ...
        'means are descriptive, not independent-trial statistics.', ...
        'No real-aircraft validation; simulated navigation only.', ...
        'Correlation between injected faults and errors does not ', ...
        'establish a unique root cause.'};

end
