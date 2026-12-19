function F = RunPrediction(S,t,h,opt)
%RUNPREDICTION Conditional short-horizon NED position forecast in metres.
% Supply a trusted single forward series (not a smoothed reconstruction).
% Uniform track rotation, constant vertical velocity; independent zero-mean
% residual acceleration from t, fixed over the path. Defaults are hypotheses,
% not inferred controls, calibrated noise levels or aerodynamic predictions.
% A prior fix up to 1 s old is carried to t by the same unperturbed turn.
% The caller bounds the horizon by its source scenario, not by future rows.
arguments
    S (1,1) struct
    t (1,1) double {mustBeReal,mustBeFinite}
    h (1,1) double {mustBeReal,mustBePositive,mustBeFinite,mustBeLessThanOrEqual(h,30)}
    opt.Rate_radps (1,1) double {mustBeReal,mustBeFinite} = 0
    opt.RateSigma_radps (1,1) double {mustBeReal,mustBeFinite,mustBeNonnegative} = pi/180
    opt.AccelSigma_mps2 (1,3) double {mustBeReal,mustBeFinite,mustBeNonnegative} = [0 0 0]
    opt.DeltaRate_radps (1,1) double {mustBeReal,mustBeFinite} = pi/180
end
[k,age] = origin(S,t);
[L,source,repair] = initialRoot(S,k);
% The first six navigation coordinates form a marginal, not a conditional
% distribution given perfect attitude/bias. Extra uncertainties persist:
% no independent per-step forcing is added (Q=0).
x = [S.State(k,1:6)';opt.Rate_radps;zeros(3,1)];
L = blkdiag(L,opt.RateSigma_radps,diag(opt.AccelSigma_mps2));
dt = linspace(0,h,ceil(10*h)+1)';
F.Time_s = t+dt;
if any(diff(F.Time_s)<=0) || any(~isfinite(F.Time_s))
    error('Simulation:RunPrediction:Time','Unrepresentable time grid.');
end
F.Model = 'Reduced-order coordinated ground turn; not JSBSim or an intervention solver';
F.Frame = 'Estimator-local NED, m';
F.Scope = ['Gaussian initial marginal and independent persistent rate and residual acceleration. ' ...
    'No future observations, aircraft physics or new sensor noise. Conditional, not calibrated.'];
F.Origin_s = t; F.Horizon_s = h; F.SourceTime_s = S.Time_s(k);
F.Degraded = isfield(S,'Degraded') && S.Degraded(k);
F.CovarianceSource = source; F.RoundoffAdjustment = repair;
F.Assumptions = opt;
F.Input = struct('Mean',x,'Root',L,'Age_s',age,'Offset_s',dt,'DeltaRate_radps',opt.DeltaRate_radps);
[F.P,J] = simulation.PredMotion(x,dt,age);
[~,F.AlternativeP] = simulation.PredMotion(x,dt,age,opt.DeltaRate_radps);
% Direct variable-duration transition from the source, rather than
% repeatedly injecting the uncertainty of one persistent parameter.
D = pagemtimes(J,L);
F.Cov = pagemtimes(D,'none',D,'transpose');
F.UT = unscented(F.Input,F.P);
if ~all(isfinite([F.P F.AlternativeP F.UT.Mean]),'all')
    error('Simulation:RunPrediction:Nonfinite','Nonfinite predicted position.');
end
F.MinimumEigenvalue = [checkPSD(F.Cov) checkPSD(F.UT.Cov)];
F.RateSpread_rad = opt.RateSigma_radps*(age+h);
F.Approximation = 'First order and UT are local approximations; use MC for substantial turn spread.';
end

function [k,age] = origin(S,t)
% RunFilter supplies PredictCount but no Status for an executed series.
if isfield(S,'Status')
    ok = (ischar(S.Status) || isStringScalar(S.Status)) && ...
        any(strcmpi(S.Status,{'Executed','Success','Completed','OK','Valid','Forward'}));
else
    ok = isfield(S,'PredictCount');
end
if ~ok || isfield(S,'Revision') || isfield(S,'HistorySteps')
    error('Simulation:RunPrediction:Forward','An executed forward estimate is required.');
end
n = numel(S.Time_s);
validateattributes(S.Time_s,{'double'},{'column','nonempty','real'});
validateattributes(S.State,{'double'},{'size',[n 15]});
validateattributes(S.CovDiag,{'double'},{'size',[n 15]});
if ~isempty(S.CovFull)
    validateattributes(S.CovFull,{'double'},{'size',[n 225]});
end
% Stop at first later timestamp. Do not validate or index future estimates.
k = 0;
while k<n && S.Time_s(k+1)<=t
    k = k+1;
    if ~isfinite(S.Time_s(k)) || (k>1 && S.Time_s(k)<=S.Time_s(k-1))
        error('Simulation:RunPrediction:Time','Invalid timestamp in forward prefix.');
    end
    if S.Time_s(k)==t
        break
    end
end
if k==0 || t-S.Time_s(k)>1 || (isfield(S,'Valid') && ~isequal(S.Valid(k),true))
    error('Simulation:RunPrediction:Origin','Missing, stale or invalid forward estimate.');
end
age = t-S.Time_s(k);
validateattributes(S.State(k,1:6),{'double'},{'real','finite'});
end

function [L,source,repair] = initialRoot(S,k)
d = S.CovDiag(k,:)';
validateattributes(d,{'double'},{'finite','nonnegative','real'});
if isempty(S.CovFull)
    source = 'Diagonal approximation only; correlations unavailable, exploratory statistics only';
    L = diag(sqrt(d(1:6))); repair = 0;
    return
end
source = 'Full native CovFull; position/velocity marginal';
C = reshape(S.CovFull(k,:),15,15);
validateattributes(C,{'double'},{'finite','real'});
tol = 128*eps(max(abs(C),[],'all'));
if any(abs(C-C')>tol,'all') || any(abs(diag(C)-d)>tol)
    error('Simulation:RunPrediction:Covariance','Asymmetric or inconsistent covariance.');
end
C = (C+C')/2;
checkPSD(C);
C = C(1:6,1:6);
[L,p] = chol(C,'lower');
repair = 0;
if p~=0
    checkPSD(C);
    [V,e] = eig(C,'vector');
    repair = max(0,-min(e));
    L = V*diag(sqrt(max(e,0)));
end
end

function m = checkPSD(C)
m = Inf;
for i=1:size(C,3)
    B = C(:,:,i);
    tol = 128*eps(max(abs(B),[],'all'));
    if ~all(isfinite(B),'all') || any(abs(B-B')>tol,'all')
        error('Simulation:RunPrediction:Covariance','Nonfinite or asymmetric covariance.');
    end
    a = min(eig((B+B')/2));
    if a < -tol
        error('Simulation:RunPrediction:Covariance','Indefinite covariance: minimum eigenvalue %.9g.',a);
    end
    m = min(m,a);
end
end

function U = unscented(I,P)
% Scaled UT: alpha=1, beta=2 (Gaussian), kappa=0. Work relative to
% nominal to avoid accumulation of the local coordinate offset.
n = numel(I.Mean);
U.Alpha = 1; U.Beta = 2; U.Kappa = 0;
U.MeanWeights = [0 repmat(1/(2*n),1,2*n)];
U.CovWeights = U.MeanWeights; U.CovWeights(1) = 2;
X = I.Mean+sqrt(n)*[zeros(n,1) I.Root -I.Root];
Y = zeros(size(P,1),3,size(X,2));
for i=2:size(X,2)
    Y(:,:,i) = simulation.PredMotion(X(:,i),I.Offset_s,I.Age_s)-P;
end
m = sum(Y.*reshape(U.MeanWeights,1,1,[]),3);
U.Mean = P+m;
Z = permute((Y-m).*reshape(sqrt(U.CovWeights),1,1,[]),[2 3 1]);
U.Cov = pagemtimes(Z,'none',Z,'transpose');
end
