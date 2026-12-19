function M = RunSimulationMonteCarlo(F,count,seed,useParallel,opt)
%RUNSIMULATIONMONTECARLO Paired conditional forecasts; no source file access.
% Pass an unmodified RunPrediction result and a count >=2 or Quick, Standard,
% Detailed. One local mrg32k3a substream per pair, independent of scheduling.
% Baseline and hypothetical changed track rate share the exact same draw.
% Precision_m>0 uses an independent 20-pair pilot (additional, excluded),
% then ONE fixed analysis sample of at most count pairs. Target: largest
% endpoint mean-effect marginal 95% t half-width. Precision not guaranteed.
arguments
    F (1,1) struct
    count
    seed
    useParallel = false
    opt.Precision_m (1,1) double {mustBeReal,mustBeNonnegative,mustBeFinite} = 0
    opt.Threshold_m (1,1) double {mustBeReal,mustBeNonnegative,mustBeFinite} = 1
end
if ischar(count) || isStringScalar(count)
    presets = [20 100 500];
    count = presets(strcmpi(count,{'Quick','Standard','Detailed'}));
end
validateattributes(count,{'numeric'},{'scalar','real','finite','integer','>=',2});
validateattributes(seed,{'numeric'},{'scalar','real','finite','integer','>=',0,'<=',2^32-1});
validateattributes(useParallel,{'logical','numeric'},{'binary','scalar'});
seed = double(seed); count = double(count);
I = F.Input;
validateattributes(I.Mean,{'double'},{'size',[10 1],'finite','real'});
validateattributes(I.Root,{'double'},{'size',[10 10],'finite','real'});
validateattributes(I.Offset_s,{'double'},{'column','nonempty','real','finite','increasing','nonnegative'});
validateattributes(I.DeltaRate_radps,{'double'},{'scalar','finite','real'});
validateattributes(I.Age_s,{'double'},{'scalar','finite','real','nonnegative'});
if ~isequal(F.Time_s,F.Origin_s+I.Offset_s) || I.Offset_s(1)~=0 || ...
        ~isequal(size(F.P),[numel(I.Offset_s),3]) || ...
        ~isequal(F.P,simulation.PredMotion(I.Mean,I.Offset_s,I.Age_s))
    error('Simulation:RunSimulationMonteCarlo:Input','Inconsistent forecast input.');
end
if numel(F.Time_s)*count>4e6 || count>1e5
    error('Simulation:RunSimulationMonteCarlo:Memory','Reduce count or horizon for in-memory paths.');
end
M.Time_s = F.Time_s; M.Nominal = F.P;
M.Model = F.Model; M.CovarianceSource = F.CovarianceSource;
M.Scope = [F.Scope ' Statistics conditional on valid pairs only. Not real-world probabilities.'];
M.Seed = seed; M.Generator = 'mrg32k3a / Inversion; substream = pair index';
M.RequestedCount = count;
M.Precision = struct('Target_m',opt.Precision_m,'PilotCount',0,'PlannedCount',count);
if opt.Precision_m>0
    % Pilot never reuses an analysis substream, even if count changes.
    pilot = batch(I,seed,100000+(1:20));
    if any(~pilot.Valid)
        error('Simulation:RunSimulationMonteCarlo:Pilot','%d/20 invalid pilot pairs: %s', ...
            nnz(~pilot.Valid),strjoin(unique(pilot.Reason(~pilot.Valid)),', '));
    end
    e = reshape(pilot.Alternative(end,:,:)-pilot.Paths(end,:,:),3,[]);
    worst = max(std(e,0,2));
    % Conservative planning multiplier for n>=20. Small caps still bind.
    count = min(count,max(20,ceil((tinv(.975,19)*worst/opt.Precision_m)^2)));
    M.Precision.PilotCount = 20;
    M.Precision.PilotMaxSD_m = worst;
    M.Precision.PlannedCount = count;
end
M.ParallelRequested = logical(useParallel);
M.ParallelUsed = false; M.FallbackReason = ''; M.Workers = 0;
if useParallel
    try
        % getCurrentTask rejects thread workers; process workers return a
        % task. Both cases take the same serial path without a nested pool.
        if ~isempty(getCurrentTask())
            error('Simulation:RunSimulationMonteCarlo:Nested','Already on a worker.');
        end
        pool = gcp('nocreate');
        if isempty(pool)
            pool = parpool('Threads',2);
        end
        [B,M.Workers] = scheduled(pool,I,seed,count);
        M.ParallelUsed = true;
    catch ex
        M.FallbackReason = [ex.identifier ': ' ex.message];
    end
end
if ~M.ParallelUsed
    B = batch(I,seed,1:count);
end
M.Count = count; M.Substream = (1:count)';
M.Paths = B.Paths; M.AlternativePaths = B.Alternative; M.InputSamples = B.Samples;
M.Valid = B.Valid; M.ValidCount = nnz(B.Valid); M.FailedCount = nnz(~B.Valid);
M.FailureReason = B.Reason; M.CensoredCount = 0; M.Status = 'Completed';
if M.FailedCount>0
    M.Status = 'Partial: complete pairs only; selection bias possible';
end
if M.ValidCount<2
    M.Status = 'Insufficient valid pairs: no statistical estimates';
    M.Mean = nan(size(F.P)); M.Upper = M.Mean; M.Lower = M.Mean;
    M.Sensitivity = nan(10,3);
    return
end
M = simulation.PredStatistics(M,opt.Threshold_m);
end

function [B,n] = scheduled(pool,I,seed,count)
n = min(pool.NumWorkers,count);
if n<2
    error('Simulation:RunSimulationMonteCarlo:Pool','Fewer than two workers.');
end
% Dispatch contiguous ranges and assemble in submission, not finish, order.
edges = floor((0:n)*count/n);
jobs = cell(1,n);
for i=1:n
    jobs{i} = parfeval(pool,@batch,1,I,seed,edges(i)+1:edges(i+1));
end
C = cell(1,n);
for i=1:n
    C{i} = fetchOutputs(jobs{i});
end
C = [C{:}];
B.Paths = cat(3,C.Paths); B.Alternative = cat(3,C.Alternative);
B.Samples = vertcat(C.Samples); B.Valid = vertcat(C.Valid); B.Reason = vertcat(C.Reason);
end

function B = batch(I,seed,idx)
n = numel(idx);
s = RandStream('mrg32k3a','Seed',seed,'NormalTransform','Inversion');
B.Paths = nan(numel(I.Offset_s),3,n); B.Alternative = B.Paths;
B.Samples = nan(n,10); B.Valid = false(n,1); B.Reason = strings(n,1);
for j=1:n
    s.Substream = idx(j);
    x = I.Mean+I.Root*randn(s,10,1);
    B.Samples(j,:) = x';
    [p,a] = simulation.PredMotion(x,I.Offset_s,I.Age_s,I.DeltaRate_radps);
    if ~all(isfinite([p a a-p]),'all')
        B.Reason(j) = "Nonfinite path or paired difference";
        continue
    end
    B.Paths(:,:,j) = p; B.Alternative(:,:,j) = a; B.Valid(j) = true;
end
end
