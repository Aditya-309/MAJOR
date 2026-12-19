function M = PredStatistics(M,threshold)
%PREDSTATISTICS Internal statistics over independent complete pairs only.
% Samples along each trajectory are not additional independent trials.
P = M.Paths(:,:,M.Valid);
n = M.ValidCount;
M.Mean = mean(P,3);
M.Std = std(P,0,3);
M.QuantileLevels = [.025 .25 .5 .75 .975];
M.Quantiles = quantile(P,M.QuantileLevels,3);
M.Lower = M.Quantiles(:,:,1); M.Upper = M.Quantiles(:,:,5);
M.Median = M.Quantiles(:,:,3);
M.IntervalLabel = 'Empirical central 95% prediction intervals, per time and axis; not simultaneous';
Z = permute(P-M.Mean,[2 3 1]);
M.Cov = pagemtimes(Z,'none',Z,'transpose')/(n-1);
% Coordinates of a Gaussian reference surface. Rank deficient samples
% do not define a 3-D ellipsoid; explicitly withhold those axes.
nt = size(P,1);
M.Ellipsoid.Label = 'Pointwise Gaussian reference only; not calibrated 95% coverage';
M.Ellipsoid.Center = M.Mean;
M.Ellipsoid.Axes_m = nan(3,3,nt);
scale = chi2inv(.95,3);
for i=1:nt
    C = M.Cov(:,:,i);
    [V,d] = eig((C+C')/2,'vector');
    if min(d)>128*eps(max(d))
        M.Ellipsoid.Axes_m(:,:,i) = V*diag(sqrt(scale*d));
    end
end
E = M.AlternativePaths(:,:,M.Valid)-P;
M.Effect.Definition = 'Alternative minus baseline, paired NED metres; endpoint rows in valid-pair order';
M.Effect.Endpoint = reshape(E(end,:,:),3,n)';
M.Effect.Mean = mean(E,3); M.Effect.Std = std(E,0,3);
M.Effect.Quantiles = quantile(E,M.QuantileLevels,3);
width = tinv(.975,n-1)*M.Effect.Std/sqrt(n);
M.Effect.MeanCILower = M.Effect.Mean-width;
M.Effect.MeanCIUpper = M.Effect.Mean+width;
M.Effect.IntervalLabel = 'Pointwise 95% t CI for paired mean; approximate for nonnormal effects';
M.Precision.AchievedHalfWidth_m = max(width(end,:));
M.Precision.TargetMet = M.Precision.Target_m>0 && M.Precision.AchievedHalfWidth_m<=M.Precision.Target_m;
r = vecnorm(M.Effect.Endpoint,2,2);
M.Outcome.Event = 'Endpoint displacement magnitude strictly above Threshold_m';
M.Outcome.Threshold_m = threshold;
M.Outcome.Hits = nnz(r>threshold); M.Outcome.Trials = n;
[M.Outcome.Probability,M.Outcome.ExactBinomialCI95] = binofit(M.Outcome.Hits,n,.05);
M.SensitivityInputs = {'pN','pE','pD','vN','vE','vD','rate','aN','aE','aD'};
M.SensitivityLabel = 'Marginal Pearson correlations vs endpoint NED; not causal, NaN if constant';
X = M.InputSamples(M.Valid,:);
Y = reshape(P(end,:,:),3,n)';
M.Sensitivity = associations(X,Y);
M.Effect.Sensitivity = associations(X,M.Effect.Endpoint);
% Retrospective running summaries; not repeated hypothesis tests.
k = unique([2.^(1:floor(log2(n))) n])';
M.Convergence.ValidPairs = k;
M.Convergence.EndpointMean = zeros(numel(k),3);
M.Convergence.MeanEffect = zeros(numel(k),3);
M.Convergence.EffectSE = zeros(numel(k),3);
for i=1:numel(k)
    j = 1:k(i);
    M.Convergence.EndpointMean(i,:) = mean(Y(j,:),1);
    M.Convergence.MeanEffect(i,:) = mean(M.Effect.Endpoint(j,:),1);
    M.Convergence.EffectSE(i,:) = std(M.Effect.Endpoint(j,:),0,1)/sqrt(k(i));
end
if ~all(isfinite([M.Mean M.Std M.Effect.Mean width]),'all') || ~all(isfinite(M.Cov),'all')
    error('Simulation:PredStatistics:Overflow','Nonfinite ensemble moments, no valid summary.');
end
end

function A = associations(X,Y)
A = nan(size(X,2),3);
a = max(X,[],1)>min(X,[],1); b = max(Y,[],1)>min(Y,[],1);
if any(a) && any(b)
    A(a,b) = corr(X(:,a),Y(:,b));
end
end
