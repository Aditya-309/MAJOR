function NISPerType = CalculateNISPerType(Innovations)
%CALCULATENISPERTYPE Per-measurement-type NIS consistency statistics.
%
%   NISPerType = CALCULATENISPERTYPE(Innovations) aggregates the
%   per-update innovation records (the Diagnostics.Innovations.<filter>
%   struct written by RunFilter) into one consistency record per
%   measurement TYPE (not per stream):
%
%       Type 2 = GNSSPosition   (3-axis position fix)
%       Type 3 = GNSSVelocity   (3-axis velocity)
%       Type 4 = MagneticField  (3-axis body field)
%
%   Statistical basis (audit A2):
%       * Every recorded NIS is a PRE-GATE value (computed before the
%         gate decision), so the unconditional chi-square reference
%         applies to ALL eligible measurements with a recorded residual.
%       * The primary statistics (Entry.NISMean, Entry.Verdict) use the
%         UNCONDITIONAL pre-gate population (Applied + Gated +
%         DiagnosticOnly). The Applied-only population is gate-truncated
%         and is reported SEPARATELY as Entry.AppliedConditional, never
%         compared against an unconditional chi-square distribution.
%       * Confidence intervals for the mean use the EXACT chi-square
%         interval of the sum: for N independent samples the sum of the
%         NIS values is chi2(DoF*N), so the 95% interval of the mean is
%         [chi2inv(0.025, DoF*N), chi2inv(0.975, DoF*N)] / N. N_eff
%         (integrated autocorrelation, Geyer truncation) is an
%         explicitly labelled approximation used because sequential
%         filter updates are time-correlated; the raw-N interval
%         (independence assumption) is reported alongside for reference.
%       * The verdict is a reachable three-level ladder on the two-sided
%         exact p-value of the observed sum (catches BOTH excessively
%         high and excessively low NIS):
%             'Consistent'          p >= 0.05
%             'Marginal'            0.001 <= p < 0.05
%             'Inconsistent'        p < 0.001
%             'InsufficientSamples' fewer than 5 recorded values
%       * Whitened innovations w = S^(-1/2) v are reported per type
%         (mean, covariance, lag-1 autocorrelation) when the full
%         innovation covariance S is available in the records.
%       * Innovation covariance conditioning (min rcond) and NIS
%         nonnegativity flags are surfaced, never hidden.
%
%   INTERNAL function. Not part of the public Block 10 API.
%
%   See also: RunFilter, CalculateEstimationMetrics, ChiSquareQuantile.

    if ~(isstruct(Innovations) && isscalar(Innovations) && ...
            isfield(Innovations, 'Type') && isfield(Innovations, 'NIS') && ...
            isfield(Innovations, 'Outcome') && ...
            isfield(Innovations, 'Innovation'))

        error( ...
            'Estimation:CalculateNISPerType:InvalidInnovations', ...
            ['Innovations must be a scalar RunLog.Innovations-style ', ...
            'struct with Type, NIS, Outcome and Innovation fields.']);

    end

    DoF = 3;
    TypeCodes = [2, 3, 4];
    TypeNames = {'GNSSPosition', 'GNSSVelocity', 'MagneticField'};
    MinSamples = 5;

    TypeAll = Innovations.Type(:);
    NISAll = Innovations.NIS(:);
    OutcomeAll = Innovations.Outcome(:);
    InnovationAll = Innovations.Innovation;

    HasSFull = isfield(Innovations, 'SFull') && ...
        size(Innovations.SFull, 1) == numel(TypeAll);
    HasRCond = isfield(Innovations, 'SRCond');
    HasNegFlag = isfield(Innovations, 'NISNegativeFlag');

    if HasSFull
        SFullAll = Innovations.SFull;
    else
        SFullAll = [];
    end

    NISPerType = struct();

    for Index = 1:numel(TypeCodes)
        Code = TypeCodes(Index);
        Entry = struct();
        Entry.TypeName = TypeNames{Index};
        Entry.TypeCode = Code;
        Entry.DoF = DoF;
        Entry.ExpectedNIS = DoF;

        Rows = find(TypeAll == Code);
        Entry.UpdateCount = numel(Rows);

        % A2.2: explicit per-category counts (never one folded count).
        Counts = struct( ...
            'Applied', sum(strcmp(OutcomeAll(Rows), 'Applied')), ...
            'Gated', sum(strcmp(OutcomeAll(Rows), 'Gated')), ...
            'DiagnosticOnly', sum(strcmp( ...
            OutcomeAll(Rows), 'DiagnosticOnly')), ...
            'InvalidState', sum(strcmp( ...
            OutcomeAll(Rows), 'InvalidState')), ...
            'Unavailable', sum(startsWith( ...
            OutcomeAll(Rows), 'Ineligible_')));
        Entry.Counts = Counts;
        Entry.AppliedCount = Counts.Applied;

        if HasRCond && ~isempty(Rows)
            Cond = Innovations.SRCond(Rows);
            Entry.SRCondMin = min(Cond, [], 'omitnan');
        end

        if HasNegFlag && ~isempty(Rows)
            Entry.NISNegativeCount = sum( ...
                Innovations.NISNegativeFlag(Rows));
        end

        % Unconditional (pre-gate) population: every eligible
        % measurement with a recorded residual.
        Eligible = Rows(strcmp(OutcomeAll(Rows), 'Applied') | ...
            strcmp(OutcomeAll(Rows), 'Gated') | ...
            strcmp(OutcomeAll(Rows), 'DiagnosticOnly'));
        NISPre = NISAll(Eligible);
        FinitePre = isfinite(NISPre);
        Eligible = Eligible(FinitePre);
        NISPre = NISPre(FinitePre);
        Entry.PreGateCount = numel(NISPre);

        % Gate-conditioned (Applied-only) population, kept separate
        % (A2.3: never compared against an unconditional chi-square).
        AppliedRows = Rows(strcmp(OutcomeAll(Rows), 'Applied'));
        NISApp = NISAll(AppliedRows);
        NISApp = NISApp(isfinite(NISApp));
        Entry.AppliedConditional = struct( ...
            'Label', ['Gate-conditioned (Applied-only) sample: ', ...
            'truncated by the innovation gate; NOT comparable to an ', ...
            'unconditional chi-square distribution.'], ...
            'Count', numel(NISApp), ...
            'NISMean', meanOrNaN(NISApp), ...
            'NISMedian', medianOrNaN(NISApp));

        if isempty(NISPre)
            Entry.PreGate = struct('Status', 'NoRecordedResiduals');
            Entry.NISMean = NaN;
            Entry.NISMedian = NaN;
            Entry.NISStd = NaN;
            Entry.Verdict = 'NoRecordedResiduals';
            Entry.EffectiveSamples = 0;
            Entry.CIRawN = [NaN, NaN];
            Entry.CIEffectiveN = [NaN, NaN];
            Entry.Whitened = struct('Status', 'NotAvailable');
            NISPerType.(TypeNames{Index}) = Entry;
            continue
        end

        % Primary unconditional statistics (A2.3).
        Entry.NISMean = mean(NISPre);
        Entry.NISMedian = median(NISPre);
        Entry.NISStd = std(NISPre);

        Innov = InnovationAll(Eligible, :);
        Entry.InnovationMean = mean(Innov, 1);
        Entry.InnovationStd = std(Innov, 0, 1);

        NRaw = numel(NISPre);
        NEff = effectiveSampleSize(NISPre);
        Entry.EffectiveSamples = NEff;

        % Exact chi-square intervals for the mean (A2.6). Raw-N assumes
        % independence; effective-N is the labelled time-series
        % approximation. Both two-sided 95%.
        Entry.CIRawN = exactMeanCI(DoF, NRaw);
        Entry.CIEffectiveN = exactMeanCI(DoF, NEff);

        % Reachable verdict ladder on the two-sided exact p-value
        % (A2.5; A5.3: both tails count as inconsistency). The effective
        % sample size is rounded to a positive integer for the chi-square
        % DoF (labelled approximation).
        SumObs = Entry.NISMean * NEff;
        pValue = twoSidedChi2P(SumObs, DoF * max(1, round(NEff)));
        Entry.PValueTwoSided = pValue;

        if NRaw < MinSamples
            Entry.Verdict = 'InsufficientSamples';
        elseif pValue >= 0.05
            Entry.Verdict = 'Consistent';
        elseif pValue >= 0.001
            Entry.Verdict = 'Marginal';
        else
            Entry.Verdict = 'Inconsistent';
        end

        % A2.9: whitened innovation statistics (expectation: zero mean,
        % identity covariance, no lag-1 autocorrelation).
        Entry.Whitened = struct('Status', 'NotAvailable');

        if HasSFull
            W = zeros(size(Innov));

            for r = 1:size(Innov, 1)
                S = reshape(SFullAll(Eligible(r), :), 3, 3);
                S = (S + S') / 2;
                [L, Flag] = chol(S, 'lower');

                if Flag == 0
                    W(r, :) = (L \ Innov(r, :)')';
                else
                    W(r, :) = [NaN, NaN, NaN];
                end

            end

            W = W(all(isfinite(W), 2), :);

            if size(W, 1) >= MinSamples
                WC = W - mean(W, 1);
                Lag1 = zeros(1, 3);

                for a = 1:3

                    if size(W, 1) > 1
                        Lag1(a) = mean(WC(1:end - 1, a) .* ...
                            WC(2:end, a)) / max(mean(WC(:, a) .^ 2), ...
                            realmin);
                    end

                end

                Entry.Whitened = struct( ...
                    'Status', 'Computed', ...
                    'Count', size(W, 1), ...
                    'Mean', mean(W, 1), ...
                    'Covariance', cov(W, 1), ...
                    'Lag1Autocorrelation', Lag1);
            end

        end

        NISPerType.(TypeNames{Index}) = Entry;

    end

    NISPerType.StatisticsBasis = [ ...
        'Primary statistics use the UNCONDITIONAL pre-gate NIS ', ...
        'population (all eligible measurements with recorded ', ...
        'residuals; NIS is computed before the gate). Applied-only ', ...
        'statistics are gate-truncated and reported separately as ', ...
        'AppliedConditional. CIs are exact chi2 intervals of the sum ', ...
        'at raw-N (independence) and effective-N (integrated ', ...
        'autocorrelation; labelled approximation). Verdict: reachable ', ...
        'three-level ladder on the two-sided exact p-value - both ', ...
        'excessively high and excessively low NIS are inconsistency.'];

end

function CI = exactMeanCI(DoF, N)
%EXACTMEANCI Exact two-sided 95% chi-square interval for the mean.
%
%   For N independent samples the sum is chi2(DoF*N); dividing the
%   quantiles by N gives the exact interval of the sample mean. The
%   effective sample size is rounded to a positive integer for the
%   chi-square DoF (labelled approximation).

    if N < 1
        CI = [NaN, NaN];
        return
    end

    NInt = max(1, round(N));
    Alpha = 0.05;
    CI = [ ...
        estimation.ChiSquareQuantile(Alpha / 2, DoF * NInt) / NInt, ...
        estimation.ChiSquareQuantile(1 - Alpha / 2, DoF * NInt) / NInt];

end

function p = twoSidedChi2P(SumObs, DoFTotal)
%TWOSIDEDCHI2P Two-sided exact p-value of SumObs under chi2(DoFTotal).
%
%   Uses the core MATLAB incomplete gamma function (chi2cdf(x,k) is
%   gammainc(x/2, k/2)) - exact, no toolbox dependency.

    if ~(isfinite(SumObs) && isfinite(DoFTotal) && DoFTotal > 0)
        p = NaN;
        return
    end

    Cdf = gammainc(max(SumObs, 0) / 2, DoFTotal / 2);
    p = 2 * min(Cdf, 1 - Cdf);
    p = min(1, max(0, p));

end

function NEff = effectiveSampleSize(Series)
%EFFECTIVESAMPLESIZE Integrated-autocorrelation effective sample size.
%
%   Geyer initial-positive-sequence truncation: the lag sum stops at the
%   first non-positive pairwise sum of autocorrelations (or the first
%   non-positive lag), then N_eff = N / (1 + 2*sum(rho_k)). Falls back
%   to N when the series is too short to estimate correlations.

    Series = Series(:);
    N = numel(Series);

    if N < 5
        NEff = N;
        return
    end

    Centered = Series - mean(Series);
    Variance = mean(Centered .^ 2);

    if Variance <= 0
        NEff = N;
        return
    end

    MaxLag = min(N - 1, max(10, floor(N / 4)));
    Rho = zeros(MaxLag, 1);

    for Lag = 1:MaxLag
        Rho(Lag) = mean(Centered(1:N-Lag) .* Centered(1+Lag:N)) ...
            / Variance;
    end

    SumRho = 0;

    for Lag = 1:2:MaxLag

        if Lag + 1 <= MaxLag
            PairSum = Rho(Lag) + Rho(Lag + 1);
        else
            PairSum = Rho(Lag);
        end

        if PairSum <= 0
            break
        end

        SumRho = SumRho + PairSum;

    end

    NEff = N / (1 + 2 * SumRho);
    NEff = max(1, min(N, NEff));

end

function v = meanOrNaN(X)
    if isempty(X)
        v = NaN;
    else
        v = mean(X);
    end
end

function v = medianOrNaN(X)
    if isempty(X)
        v = NaN;
    else
        v = median(X);
    end
end