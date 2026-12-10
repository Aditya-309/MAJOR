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
%   Per type the record carries:
%       .TypeName, .TypeCode         - identification
%       .UpdateCount                 - all recorded updates (N_raw)
%       .AppliedCount                - updates actually applied
%       .NISMean/.NISMedian/.NISStd  - NIS distribution (applied)
%       .InnovationMean/.InnovationStd - per-axis innovation statistics
%       .DoF                         - 3 (each update is 3-dimensional)
%       .ExpectedNIS                 - DoF
%       .EffectiveSamples            - N_eff from the integrated
%                                      autocorrelation of the NIS series
%       .CIRawN                      - [lo hi] 95% band on the mean using
%                                      the raw count N_raw
%       .CIEffectiveN                - [lo hi] 95% band on the mean using
%                                      N_eff (time-correlated updates)
%       .Verdict                     - 'Consistent' (inside the N_eff
%                                      band), 'Marginal' (inside the raw-N
%                                      band but outside the N_eff band),
%                                      'Inconsistent' (outside both)
%
%   Statistics basis: for a 3-dimensional innovation the NIS has a
%   chi-square(3) distribution with mean 3 and variance 2*3 = 6, so the
%   mean of N independent samples has standard deviation
%   sqrt(6/N) = sqrt(2*DoF/N). The raw-N band is
%   DoF +/- 2*sqrt(2*DoF/N_raw). The SAME formula with N_eff replaces N
%   because sequential filter updates are time-correlated: N_eff is the
%   integrated-autocorrelation effective sample size of the NIS series
%   (Geyer initial-positive-sequence truncation). Both bands are
%   reported; the verdict is never based on the raw-N band alone.
%
%   INTERNAL function. Not part of the public Block 10 API.
%
%   See also: RunFilter, CalculateSensorContribution, ChiSquareQuantile.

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

    TypeAll = Innovations.Type(:);
    NISAll = Innovations.NIS(:);
    OutcomeAll = Innovations.Outcome(:);
    InnovationAll = Innovations.Innovation;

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

        if isempty(Rows)
            Entry.AppliedCount = 0;
            NISPerType.(TypeNames{Index}) = Entry;
            continue
        end

        Applied = Rows(strcmp(OutcomeAll(Rows), 'Applied'));
        Entry.AppliedCount = numel(Applied);

        % Applied-only statistics: gated/skipped updates never moved the
        % state and are excluded from the consistency statistics (their
        % counts remain visible in UpdateCount).
        NIS = NISAll(Applied);
        Finite = isfinite(NIS);
        NIS = NIS(Finite);

        if isempty(NIS)
            Entry.AppliedCount = 0;
            NISPerType.(TypeNames{Index}) = Entry;
            continue
        end

        Entry.NISMean = mean(NIS);
        Entry.NISMedian = median(NIS);
        Entry.NISStd = std(NIS);

        Innov = InnovationAll(Applied, :);
        Innov = Innov(Finite, :);
        Entry.InnovationMean = mean(Innov, 1);
        Entry.InnovationStd = std(Innov, 0, 1);

        NRaw = numel(NIS);
        NEff = effectiveSampleSize(NIS);
        Entry.EffectiveSamples = NEff;

        HalfWidthRaw = 2 * sqrt(2 * DoF / NRaw);
        HalfWidthEff = 2 * sqrt(2 * DoF / NEff);
        Entry.CIRawN = [DoF - HalfWidthRaw, DoF + HalfWidthRaw];
        Entry.CIEffectiveN = [DoF - HalfWidthEff, DoF + HalfWidthEff];

        InEff = Entry.NISMean >= Entry.CIEffectiveN(1) && ...
            Entry.NISMean <= Entry.CIEffectiveN(2);
        InRaw = Entry.NISMean >= Entry.CIRawN(1) && ...
            Entry.NISMean <= Entry.CIRawN(2);

        if InEff
            Entry.Verdict = 'Consistent';
        elseif InRaw
            Entry.Verdict = 'Marginal';
        else
            Entry.Verdict = 'Inconsistent';
        end

        NISPerType.(TypeNames{Index}) = Entry;

    end

    NISPerType.StatisticsBasis = [ ...
        'NIS ~ chi-square(DoF=3): mean 3, std of the mean ', ...
        'sqrt(2*DoF/N). Raw-N and effective-N (integrated ', ...
        'autocorrelation) bands both reported; verdict uses the ', ...
        'effective-N band first. Applied updates only.'];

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
