function R = PredTests()
%PREDTESTS Synthetic, in-memory acceptance checks for the causal fallback.
T = matlab.unittest.TestCase.forInteractiveUse;
S.Time_s = [0; 1; 2; 3];
S.State = repmat([4 5 -6 8 0 -1 zeros(1,9)],4,1);
S.State(1,4) = -1;
C = diag([1 2 3 .16 .25 .36 ones(1,9)]);
C(1,4) = .2; C(4,1) = .2;
S.CovFull = repmat(C(:)',4,1);
S.CovDiag = repmat(diag(C)',4,1);
S.Status = 'Executed';
F = simulation.RunPrediction(S,1,3.05,RateSigma_radps=0);
T.assertEqual(F.Time_s([1 end]),[1;4.05]);
dt = F.Time_s-1;
T.assertEqual(F.P,[4+8*dt 5+0*dt -6-dt],'AbsTol',1e-12);
A = zeros(3,3,numel(dt));
for i=1:numel(dt)
    H = [eye(3),dt(i)*eye(3)];
    A(:,:,i) = H*C(1:6,1:6)*H';
end
T.assertEqual(F.Cov,A,'AbsTol',1e-12);
T.assertEqual(F.UT.Cov,A,'AbsTol',1e-12);
T.assertEqual(F.UT.Mean,F.P,'AbsTol',1e-12);
fprintf('PASS T12-12/13 straight motion, cross-covariance and affine UT\n');
% Changing or deleting future data and unrelated offline records must not
% change even the metadata. The off-grid origin must not interpolate.
G = simulation.RunPrediction(S,1.25,4);
Z = S; Z.State(3:end,:) = NaN; Z.CovFull(3:end,:) = Inf;
Z.CovDiag(3:end,:) = -1; Z.Time_s(3:end) = [9;12];
Z.Truth = Inf; Z.Smoothed = -1; Z.Measurements = NaN;
assert(isequal(G,simulation.RunPrediction(Z,1.25,4)));
for field = {'State','Time_s','CovDiag','CovFull'}
    S.(field{1}) = S.(field{1})(1:2,:);
end
assert(isequal(G,simulation.RunPrediction(S,1.25,4)));
assert(isequal(G.P(1,:),[6 5 -6.25]) && isequal(G.P(1,:),G.AlternativeP(1,:)));
% A hypothetical turn must start at the requested origin, not the fix.
w = G.Assumptions.DeltaRate_radps;
T.assertEqual(G.AlternativeP(end,:),G.P(1,:)+[8*sin(4*w)/w 8*(1-cos(4*w))/w -4],'AbsTol',1e-12);
Z = rmfield(S,'Status'); Z.PredictCount = 2; Z.Valid = true(2,1);
assert(isequal(G,simulation.RunPrediction(Z,1.25,4)));
Z.CovFull = [];
D = simulation.RunPrediction(Z,1,2,RateSigma_radps=0);
assert(contains(D.CovarianceSource,'Diagonal') && abs(D.Cov(1,1,end)-1.64)<1e-12);
for s = {'Smoothed','NotExecuted','Failed'}
    Z.Status = s{1};
    T.assertError(@()simulation.RunPrediction(Z,1,1),'Simulation:RunPrediction:Forward');
end
T.assertError(@()simulation.RunPrediction(S,2.01,1),'Simulation:RunPrediction:Origin');
Z = S; Z.CovFull(:) = 0; Z.CovDiag(:) = 0;
D = simulation.RunPrediction(Z,1,2,RateSigma_radps=0);
assert(~any(D.Cov,'all') && ~any(D.UT.Cov,'all'));
Z = S; Z.CovFull(2,[2 16]) = 3;
T.assertError(@()simulation.RunPrediction(Z,1,1),'Simulation:RunPrediction:Covariance');
fprintf('PASS T12-16 prefix equality, stale, status and invalid covariance guards\n');
% Independent closed-form circles and central-difference flow Jacobians.
% 1e-10 m for sub-kilometre exact geometry; 1e-7 relative FD includes
% second-order truncation in a 1e-5 rad perturbation and round-off.
err = 0; jac = 0;
for h = [.05 1 5 10 30]
    for w = [-.2 0 1e-12 .2]
        B = simulation.RunPrediction(S,1,h,Rate_radps=w,AccelSigma_mps2=[.1 .2 .3]);
        if abs(w)>.01
            ref = [4+8*sin(w*h)/w 5+8*(1-cos(w*h))/w -6-h];
            err = max(err,norm(B.P(end,:)-ref));
        end
        I = B.Input;
        [~,J] = simulation.PredMotion(I.Mean,h,0);
        Q = zeros(3,10);
        for j=1:10
            step = 1e-5/max(1,h); e = zeros(10,1); e(j) = step;
            plusP = simulation.PredMotion(I.Mean+e,h,0);
            minusP = simulation.PredMotion(I.Mean-e,h,0);
            Q(:,j) = (plusP-minusP)'/(2*step);
        end
        jac = max(jac,norm(Q-J,'fro')/norm(J,'fro'));
        assert(all(isfinite(Q),'all') && all(B.MinimumEigenvalue>=-1e-10));
        assert(abs(B.Cov(3,3,end)-(3+.36*h^2+.09*h^4/4))<1e-9);
    end
end
assert(err<1e-10 && jac<1e-7);
fprintf('PASS T12-11/12 circle max %.3g m; Jacobian rel %.3g, persistent acceleration\n',err,jac);
R = struct('Passed',true,'ArcError_m',err,'RelativeJacobianError',jac);
R = ensembles(R,S,G,T);
end

function R = ensembles(R,S,G,T)
mc = @simulation.RunSimulationMonteCarlo;
before = rng;
M = mc(G,'Quick',123,false);
assert(isequal(size(M.Paths),[numel(G.Time_s),3,20]) && M.ValidCount==20);
assert(isequaln(M,mc(G,20,123,false)) && isequal(before,rng));
Y = mc(G,'Standard',123,false,Precision_m=100);
assert(Y.Count==20 && Y.Precision.PilotCount==20 && Y.Precision.TargetMet);
assert(isequal(M.Paths,Y.Paths));
Y = mc(G,'Detailed',123,false);
assert(Y.ValidCount==500 && isequal(Y.Paths(:,:,1:20),M.Paths));
Y = mc(G,20,124,false);
assert(~isequal(M.InputSamples,Y.InputSamples));
Z = simulation.RunPrediction(S,1,2,DeltaRate_radps=0);
Y = mc(Z,20,123,false,Threshold_m=0);
assert(isequal(Y.Paths,Y.AlternativePaths) && ~any(Y.Effect.MeanCIUpper,'all'));
assert(Y.Outcome.Hits==0 && abs(Y.Outcome.ExactBinomialCI95(2)-(1-.025^(1/20)))<1e-12);
% Complete-pair accounting: alter only the synthetic root to overflow a
% subset of position trajectories (no hidden redraw or replacement).
Z.Input.Root(7,7) = realmax/2;
Y = mc(Z,100,321,false);
assert(Y.FailedCount>0 && Y.ValidCount>=2 && Y.ValidCount+Y.FailedCount==100);
assert(all(strlength(Y.FailureReason(~Y.Valid))>0) && Y.Outcome.Trials==Y.ValidCount);
assert(all(isnan(Y.Paths(:,:,~Y.Valid)),'all') && all(isfinite(Y.Mean),'all'));
fprintf('PASS T12-14/15 replay, precision, common draws, failed pairs %d/100 accounted\n',Y.FailedCount);
% Reference summaries independent of the page-wise implementation.
P = reshape(M.Paths(end,:,:),3,[])';
D = reshape(M.AlternativePaths(end,:,:),3,[])'-P;
T.assertEqual(M.Cov(:,:,end),cov(P),'AbsTol',1e-12);
T.assertEqual(M.Mean(end,:),sum(P,1)/20,'AbsTol',1e-12);
B = sort(P,1);
T.assertEqual(M.Median(end,:),(B(10,:)+B(11,:))/2,'AbsTol',1e-12);
T.assertEqual(M.Lower(end,:),B(1,:),'AbsTol',1e-12);
T.assertEqual(M.Upper(end,:),B(end,:),'AbsTol',1e-12);
[~,~,ci] = ttest(D(:,1:2));
T.assertEqual([M.Effect.MeanCILower(end,1:2);M.Effect.MeanCIUpper(end,1:2)],ci,'AbsTol',1e-12);
T.assertEqual(M.Convergence.EffectSE(end,:),std(D)/sqrt(20),'AbsTol',1e-12);
T.assertEqual(M.Convergence.MeanEffect(1,:),mean(D(1:2,:),1),'AbsTol',1e-12);
assert(M.Outcome.Hits==nnz(vecnorm(D,2,2)>1));
assert(isequal(M.Substream,(1:20)') && isequal(M.Nominal,G.P));
% Independent substreams: fixed-time ensemble, not trajectory rows. Use a
% five-standard-error sampling allowance for nearly Gaussian moments and
% for correlations of uncorrelated components, not a coverage claim.
N = 6000;
F = simulation.RunPrediction(S,1,4,Rate_radps=.06,RateSigma_radps=.012);
Y = mc(F,N,789,false);
assert(Y.ValidCount==N && Y.FailedCount==0);
X = Y.InputSamples(:,1:7);
assert(size(unique(X,'rows'),1)==N);
r = corr(X);
r(1,4)=0; r(4,1)=0;
R.CrossCorrelation = max(abs(r-eye(7)),[],'all');
lag = corr(X(1:end-1,:),X(2:end,:));
R.LagCorrelation = max(abs(lag),[],'all');
assert(max(R.CrossCorrelation,R.LagCorrelation)<5/sqrt(N));
R.UTMeanSE = max(abs(Y.Mean(end,:)-F.UT.Mean(end,:))./(Y.Std(end,:)/sqrt(N)));
R.UTRelativeCov = norm(Y.Cov(:,:,end)-F.UT.Cov(:,:,end),'fro')/norm(F.UT.Cov(:,:,end),'fro');
assert(R.UTMeanSE<5 && R.UTRelativeCov<5*sqrt(2/(N-1)));
% The vertical component is exactly affine Gaussian. Validate against
% fresh independent normal draws from a different generator.
s = RandStream('mt19937ar','Seed',1843);
q = F.P(end,3)+sqrt(F.Cov(3,3,end))*randn(s,N,1);
R.HeldOutCoverage = mean(q>=Y.Lower(end,3) & q<=Y.Upper(end,3));
assert(abs(R.HeldOutCoverage-.95)<5*sqrt(2*.95*.05/N));
fprintf(['PASS T12-13/15 n=%d UT max %.3g SE, cov rel %.3g; corr %.3g lag %.3g; ' ...
    'held-out vertical coverage %.4f\n'],N,R.UTMeanSE,R.UTRelativeCov,R.CrossCorrelation,R.LagCorrelation,R.HeldOutCoverage);
R = schedules(R,G,mc);
end

function R = schedules(R,G,mc)
A = mc(G,100,331,false);
B = mc(G,100,331,true);
assert(B.ParallelUsed && B.Workers>=2,B.FallbackReason);
R.Workers = B.Workers;
R.PathDifference = max(abs(B.Paths-A.Paths),[],'all');
assert(isequaln(A.InputSamples,B.InputSamples) && isequaln(A.Paths,B.Paths));
assert(isequaln(A.AlternativePaths,B.AlternativePaths) && isequaln(A.Effect,B.Effect));
job = parfeval(gcp('nocreate'),mc,1,G,100,331,true);
C = fetchOutputs(job);
assert(~C.ParallelUsed && ~isempty(C.FallbackReason) && isequal(A.Paths,C.Paths));
fprintf('PASS T12-23 %d workers: max path diff %.3g m, serial nested fallback\n',B.Workers,R.PathDifference);
end
