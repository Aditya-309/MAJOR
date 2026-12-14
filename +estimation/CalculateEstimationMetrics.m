function Metrics = CalculateEstimationMetrics(Estimate, Truth, Config, Label)
%CALCULATEESTIMATIONMETRICS Error metrics of one estimate against truth.
%
%   Metrics = CALCULATEESTIMATIONMETRICS(Estimate, Truth, Config, Label)
%   computes the documented comparison metrics for one estimate series
%   against ground truth. This function is part of the POST-ESTIMATION
%   evaluation stage: it is only ever called after the forward and
%   smoothed reconstructions have completed (task document 13).
%
%   Inputs:
%       Estimate - struct with fields Time_s (Sx1), State (Sx15),
%                  CovDiag (Sx15)
%       Truth    - struct with fields Time_s (Sx1), PositionNED_m (Sx3),
%                  VelocityNED_mps (Sx3), Euler_rad (Sx3 [roll pitch
%                  yaw]), Quaternion (Sx4 [w x y z])
%       Label    - text label for the metric set (e.g. 'ForwardEKF')
%
%   Metrics computed:
%       - NED position error per axis and RMSE, 3D error statistics
%       - NED velocity error per axis and RMSE
%       - attitude angular error via quaternion geometry
%         (angle of q_est * conj(q_true); never naive Euler
%         subtraction across wrap boundaries)
%       - NEES of the 9 navigation states (position, velocity, attitude)
%         where the state-to-truth mapping is direct and the covariance
%         block is valid; bias states are excluded because ground truth
%         carries no bias channels
%       - confidence coverage: fraction of truth inside k*sigma for the
%         configured CoverageSigmas, per block
%       - execution timing fields are passed through when present in
%       Estimate (set by the orchestrator)
%
%   INTERNAL function. Not part of the public Block 10 API.
%
%   See also: EvaluateAgainstGroundTruth, CompareEstimators.

    Definition = estimation.StateDefinition( ...
        size(Estimate.State, 2) > 15, size(Estimate.State, 2) > 18);
    Idx = Definition.Index;

    Steps = numel(Estimate.Time_s);

    PosErr = Estimate.State(:, Idx.pN:Idx.pD) - Truth.PositionNED_m;
    VelErr = Estimate.State(:, Idx.vN:Idx.vD) - Truth.VelocityNED_mps;

    % Explicit validity accounting: rows whose truth alignment produced
    % non-finite entries are excluded from the aggregated scalars and
    % COUNTED, never silently dropped. Full per-row series are still
    % recorded below for traceability.
    ValidRow = all(isfinite(PosErr), 2) & all(isfinite(VelErr), 2);
    InvalidEstimateRows = 0;

    % Reviewer finding F5: the ESTIMATOR validity mask also excludes rows
    % (hard stop, IMU hold-invalid, pitch singularity) - never silently.
    if isfield(Estimate, 'Valid') && ~isempty(Estimate.Valid)
        EstimateValid = logical(Estimate.Valid(:));
        InvalidEstimateRows = sum(~EstimateValid);
        ValidRow = ValidRow & EstimateValid;
    end

    % Unfiltered copies for per-row diagnostics (NEES) that must stay
    % aligned with the estimate rows.
    PosErrFull = PosErr;
    VelErrFull = VelErr;
    PosErrV = PosErr(ValidRow, :);
    VelErrV = VelErr(ValidRow, :);

    % Authorized guard (F03 estimator selection, 2026-12-13): a zero-step
    % estimate series means the estimator chain was NOT EXECUTED (never
    % an empty real measurement set). It is recorded explicitly as
    % Status 'NotExecuted' with NaN summary metrics and empty detail
    % arrays, and is counted as excluded rows. Valid inputs are processed
    % exactly as before - this branch is unreachable for them.
    if Steps == 0

        Metrics = notExecutedMetrics(Label, Definition);
        return

    end

    Metrics = struct();
    Metrics.Label = Label;
    Metrics.StepCount = Steps;
    Metrics.EvaluatedRows = sum(ValidRow);
    Metrics.ExcludedRows = sum(~ValidRow);
    Metrics.InvalidEstimateRows = InvalidEstimateRows;
    Metrics.TimeRange_s = [Estimate.Time_s(1), Estimate.Time_s(end)];

    Metrics.PositionError_m = PosErr;
    Metrics.PositionRMSE_m = sqrt(mean(PosErrV .^ 2, 1));
    Metrics.PositionMaxAbs_m = max(abs(PosErrV), [], 1);
    Pos3D = sqrt(sum(PosErrV .^ 2, 2));
    Metrics.Position3DRMSE_m = sqrt(mean(Pos3D .^ 2));
    Metrics.Position3DMax_m = max(Pos3D);

    Metrics.VelocityError_mps = VelErr;
    Metrics.VelocityRMSE_mps = sqrt(mean(VelErrV .^ 2, 1));
    Metrics.VelocityMaxAbs_mps = max(abs(VelErrV), [], 1);

    % Attitude angular error via quaternion geometry.
    AngErr = zeros(Steps, 1);

    for k = 1:Steps

        qEst = coordinates.Euler2Quaternion( ...
            Estimate.State(k, Idx.roll), ...
            Estimate.State(k, Idx.pitch), ...
            Estimate.State(k, Idx.yaw));
        qTrue = Truth.Quaternion(k, :);

        qErr = quatMultiply(qEst, quatConjugate(qTrue));
        qErr = qErr / max(norm(qErr), realmin);
        AngErr(k) = 2 * acos(min(1, abs(qErr(1))));

    end

    Metrics.AttitudeAngularError_rad = AngErr;
    AngErrV = AngErr(ValidRow & isfinite(AngErr));
    Metrics.AttitudeAngularRMSE_rad = sqrt(mean(AngErrV .^ 2));
    Metrics.AttitudeAngularMax_rad = max(AngErrV);

    % NEES of the 9 navigation states (reviewer finding F4).
    % Method: FULL 9x9 covariance block when the estimate carries CovFull
    % (the intended metric). The diagonal-only form is kept as an
    % explicitly labelled SECONDARY series (NEESDiag) because it is only
    % an approximation. Numerical safeguards: the block is symmetrized;
    % rows whose block is not positive definite (chol failure) are
    % excluded from the full NEES and COUNTED in NEESPsdRejectedRows.
    NavSpan = [Idx.pN:Idx.pD, Idx.vN:Idx.vD, Idx.roll:Idx.yaw];
    NEES = nan(Steps, 1);
    NEESDiag = nan(Steps, 1);
    NEESBlock = nan(Steps, 3);
    PsdRejected = 0;
    HasFullCov = isfield(Estimate, 'CovFull') && ...
        ~isempty(Estimate.CovFull);

    for k = 1:Steps

        % A1.3: the estimator validity and truth validity masks apply to
        % the NEES exactly as to every other metric - excluded rows are
        % skipped and already counted in ExcludedRows.
        if ~ValidRow(k)
            continue
        end

        ErrorNav = [PosErrFull(k, :), VelErrFull(k, :), ...
            navAttitudeError(Estimate.State(k, Idx.roll:Idx.yaw), ...
            Truth.Euler_rad(k, :))]';

        if all(isfinite(ErrorNav))

            Pdiag = diag(Estimate.CovDiag(k, NavSpan));

            if all(diag(Pdiag) > 0)
                NEESDiag(k) = ErrorNav' * (Pdiag \ ErrorNav);
            end

            if HasFullCov
                Pfull = reshape(Estimate.CovFull(k, :), ...
                    Definition.Count, Definition.Count);
                Pnav = Pfull(NavSpan, NavSpan);
                Pnav = (Pnav + Pnav') / 2;
                [~, CholFlag] = chol(Pnav);

                if CholFlag == 0
                    NEES(k) = ErrorNav' * (Pnav \ ErrorNav);

                    % A4: per-block NEES decomposition (position,
                    % velocity, attitude 3x3 diagonal blocks of the same
                    % nav covariance) so inconsistency is attributed to
                    % the block that causes it. Expected mean 3 per block.
                    for b = 1:3
                        SpanB = (3 * (b - 1) + 1):(3 * b);
                        Pb = Pnav(SpanB, SpanB);
                        [~, FlagB] = chol(Pb);

                        if FlagB == 0
                            NEESBlock(k, b) = ErrorNav(SpanB)' * ...
                                (Pb \ ErrorNav(SpanB));
                        end

                    end

                else
                    PsdRejected = PsdRejected + 1;
                end

            end

        end

    end

    if HasFullCov
        Metrics.NEESMethod = 'FullCovariance9DoF';
    else
        Metrics.NEESMethod = 'DiagonalApproximationOnly';
    end

    % A1.2: the DoF is derived from the ACTUAL evaluated states (the
    % navigation error vector), never from the estimator dimension.
    Metrics.NEES = NEES;
    Metrics.NEESMean = mean(NEES, 'omitnan');
    Metrics.NEESDiag = NEESDiag;
    Metrics.NEESDiagMean = mean(NEESDiag, 'omitnan');
    Metrics.NEESPsdRejectedRows = PsdRejected;
    Metrics.NEESDoF = numel(NavSpan);
    Metrics.NEESExpectedMean = numel(NavSpan);
    Metrics.NEESBlockLabels = {'Position', 'Velocity', 'Attitude'};
    Metrics.NEESBlock = NEESBlock;
    Metrics.NEESBlockMean = mean(NEESBlock, 1, 'omitnan');
    Metrics.NEESBlockExpectedMean = [3, 3, 3];
    Metrics.NEESBlockSumNote = [ ...
        'The sum of the marginal block NEES values is NOT the joint ', ...
        'NEES when cross-covariances exist; use NEES (full 9x9 block) ', ...
        'as the joint statistic. Marginal blocks are for attribution.'];
    Metrics.StateDimension = Definition.Count;

    % A3: protected-uncertainty NEES, computed and reported SEPARATELY
    % from the native-covariance NEES (never presented as native
    % calibration).
    Metrics.NEESProtected = nan(Steps, 1);
    Metrics.NEESProtectedMean = NaN;

    if isfield(Estimate, 'CovFullProtected') && ...
            ~isempty(Estimate.CovFullProtected)

        for k = 1:Steps

            if ~ValidRow(k)
                continue
            end

            ErrorNav = [PosErrFull(k, :), VelErrFull(k, :), ...
                navAttitudeError(Estimate.State(k, Idx.roll:Idx.yaw), ...
                Truth.Euler_rad(k, :))]';

            if all(isfinite(ErrorNav))
                Pp = reshape(Estimate.CovFullProtected(k, :), ...
                    Definition.Count, Definition.Count);
                PpNav = Pp(NavSpan, NavSpan);
                PpNav = (PpNav + PpNav') / 2;
                [~, FlagP] = chol(PpNav);

                if FlagP == 0
                    Metrics.NEESProtected(k) = ...
                        ErrorNav' * (PpNav \ ErrorNav);
                end

            end

        end

        Metrics.NEESProtectedMean = mean(Metrics.NEESProtected, ...
            'omitnan');
        Metrics.NEESProtectedNote = [ ...
            'NEES under the S8a null-space-protected (floored) ', ...
            'covariance. Secondary diagnostic only: the protected ', ...
            'covariance is not native filter calibration.'];

    end

    % A1.5: unavailable statistics are explicit when no valid samples.
    Metrics.UnavailableReason = '';

    if ~any(ValidRow)
        Metrics.UnavailableReason = [ ...
            'No valid rows: all steps excluded by the validity masks ', ...
            'or non-finite truth/estimate alignment; aggregate ', ...
            'statistics returned as NaN.'];
    end

    % Confidence coverage per block.
    Coverage = struct();
    Sigmas = Config.Evaluation.CoverageSigmas;

    Blocks = {'Position', 'Velocity', 'Attitude'};
    BlockSpans = {Idx.pN:Idx.pD, Idx.vN:Idx.vD, Idx.roll:Idx.yaw};

    for b = 1:numel(Blocks)

        BlockName = Blocks{b};
        Span = BlockSpans{b};
        SigmaBlock = sqrt(Estimate.CovDiag(:, Span));

        switch BlockName
            case 'Position'
                ErrBlock = PosErr;
            case 'Velocity'
                ErrBlock = VelErr;
            otherwise
                ErrBlock = [ ...
                    wrapToPiLocal(Estimate.State(:, Idx.roll) - ...
                        Truth.Euler_rad(:, 1)), ...
                    Estimate.State(:, Idx.pitch) - Truth.Euler_rad(:, 2), ...
                    wrapToPiLocal(Estimate.State(:, Idx.yaw) - ...
                        Truth.Euler_rad(:, 3))];
        end

        % Statistical audit finding S5: apply the SAME valid-row selection
        % to state errors, covariance values, numerators and denominators.
        RowMask = ValidRow & all(isfinite(ErrBlock), 2) & ...
            all(isfinite(SigmaBlock), 2);
        ErrBlock = ErrBlock(RowMask, :);
        SigmaBlock = SigmaBlock(RowMask, :);
        ValidRows = size(ErrBlock, 1);
        Denominator = ValidRows * size(ErrBlock, 2);

        Fractions = zeros(1, numel(Sigmas));
        Counts = zeros(1, numel(Sigmas));
        PerAxisFraction = zeros(numel(Sigmas), size(ErrBlock, 2));

        for s = 1:numel(Sigmas)

            Inside = abs(ErrBlock) <= Sigmas(s) * SigmaBlock;
            Counts(s) = sum(Inside(:));
            Fractions(s) = Counts(s) / max(Denominator, 1);

            for a = 1:size(ErrBlock, 2)
                PerAxisFraction(s, a) = mean(Inside(:, a));
            end

        end

        % A1.9: joint confidence-REGION coverage (3-dof block region
        % from the full covariance) is computed and labelled SEPARATELY
        % from the marginal per-axis coverage above - the two answer
        % different questions and are never conflated. RowIdx maps the
        % row-filtered ErrBlock back to the full step index.
        JointFraction = NaN;
        JointCount = 0;
        JointDenominator = 0;
        RowIdx = find(RowMask);

        if HasFullCov
            ChiJoint = estimation.ChiSquareQuantile(0.95, 3);

            for j = 1:size(ErrBlock, 1)
                k = RowIdx(j);
                PfullK = reshape(Estimate.CovFull(k, :), ...
                    Definition.Count, Definition.Count);
                Pb = PfullK(Span, Span);
                Pb = (Pb + Pb') / 2;
                [~, FlagB] = chol(Pb);

                if FlagB == 0
                    JointDenominator = JointDenominator + 1;
                    e = ErrBlock(j, :)';

                    if e' * (Pb \ e) <= ChiJoint
                        JointCount = JointCount + 1;
                    end

                end

            end

            if JointDenominator > 0
                JointFraction = JointCount / JointDenominator;
            end

        end

        Coverage.(BlockName) = struct( ...
            'Sigmas', Sigmas, ...
            'CoverageKind', [ ...
            'MarginalAxisCoverage: per-axis |error| <= k*sigma. ', ...
            'JointRegionCoverage: 3-dof confidence region from the ', ...
            'full block covariance (95% chi2 bound) - a different ', ...
            'question, reported separately.'], ...
            'CoveredFraction', Fractions, ...
            'PerAxisFraction', PerAxisFraction, ...
            'PerAxisLabels', {{'axis1', 'axis2', 'axis3'}}, ...
            'CoveredCount', Counts, ...
            'Denominator', Denominator, ...
            'ValidRows', ValidRows, ...
            'JointRegionCoverage', struct( ...
            'ConfidenceLevel', 0.95, ...
            'CoveredFraction', JointFraction, ...
            'CoveredCount', JointCount, ...
            'Denominator', JointDenominator));

    end

    Metrics.Coverage = Coverage;

    if isfield(Estimate, 'ExecutionTime_s')
        Metrics.ExecutionTime_s = Estimate.ExecutionTime_s;
    end

    if isfield(Estimate, 'MemoryUsed_MB')
        Metrics.MemoryUsed_MB = Estimate.MemoryUsed_MB;
    end

end

function q = quatMultiply(a, b)
    q = [ ...
        a(1) * b(1) - a(2) * b(2) - a(3) * b(3) - a(4) * b(4), ...
        a(1) * b(2) + a(2) * b(1) + a(3) * b(4) - a(4) * b(3), ...
        a(1) * b(3) - a(2) * b(4) + a(3) * b(1) + a(4) * b(2), ...
        a(1) * b(4) + a(2) * b(3) - a(3) * b(2) + a(4) * b(1)];
end

function q = quatConjugate(a)
    q = [a(1), -a(2), -a(3), -a(4)];
end

function Ang = wrapToPiLocal(Ang)
    Ang = mod(Ang + pi, 2 * pi) - pi;
end

function Err = navAttitudeError(EtaEst, EtaTrue)
    Err = [ ...
        wrapToPiLocal(EtaEst(1) - EtaTrue(1)), ...
        EtaEst(2) - EtaTrue(2), ...
        wrapToPiLocal(EtaEst(3) - EtaTrue(3))];
end

function Metrics = notExecutedMetrics(Label, Definition)
%NOTEXECUTEDMETRICS Explicit record for a not-executed estimator chain.
%
%   Authorized guard (F03, 2026-12-13). Carries the SAME field names as a
%   normal metrics record so every downstream reader works unchanged;
%   all summaries are NaN and all detail arrays are empty. Nothing here
%   is a computed estimate.

    Metrics = struct();
    Metrics.Label = Label;
    Metrics.StepCount = 0;
    Metrics.EvaluatedRows = 0;
    Metrics.ExcludedRows = 0;
    Metrics.InvalidEstimateRows = 0;
    Metrics.TimeRange_s = [NaN, NaN];
    Metrics.PositionError_m = zeros(0, 3);
    Metrics.PositionRMSE_m = nan(1, 3);
    Metrics.PositionMaxAbs_m = nan(1, 3);
    Metrics.Position3DRMSE_m = NaN;
    Metrics.Position3DMax_m = NaN;
    Metrics.VelocityError_mps = zeros(0, 3);
    Metrics.VelocityRMSE_mps = nan(1, 3);
    Metrics.VelocityMaxAbs_mps = nan(1, 3);
    Metrics.AttitudeAngularError_rad = zeros(0, 1);
    Metrics.AttitudeAngularRMSE_rad = NaN;
    Metrics.AttitudeAngularMax_rad = NaN;
    Metrics.NEESMethod = 'NotExecuted';
    Metrics.NEES = zeros(0, 1);
    Metrics.NEESMean = NaN;
    Metrics.NEESDiag = zeros(0, 1);
    Metrics.NEESDiagMean = NaN;
    Metrics.NEESPsdRejectedRows = 0;
    Metrics.NEESDoF = NaN;
    Metrics.NEESExpectedMean = NaN;
    Metrics.NEESBlockLabels = {'Position', 'Velocity', 'Attitude'};
    Metrics.NEESBlock = zeros(0, 3);
    Metrics.NEESBlockMean = nan(1, 3);
    Metrics.NEESBlockExpectedMean = [3, 3, 3];
    Metrics.NEESBlockSumNote = 'NotExecuted: no estimate rows exist.';
    Metrics.StateDimension = Definition.Count;
    Metrics.NEESProtected = zeros(0, 1);
    Metrics.NEESProtectedMean = NaN;
    Metrics.NEESProtectedNote = 'NotExecuted: no estimate rows exist.';
    Metrics.UnavailableReason = ...
        'Estimator chain not executed (estimator selection).';
    Metrics.Coverage = struct('Status', 'NotExecuted');
    Metrics.Status = 'NotExecuted';

end
