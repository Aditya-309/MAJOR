function Export = GetResilienceExport(ExperimentDirOrID, BranchID, ...
    EstimatorName, OutputRoot)
%GETRESILIENCEEXPORT Read-only Block 12 timestamped data interface.
%
%   Export = GETRESILIENCEEXPORT(ExperimentDir, BranchID, EstimatorName)
%   loads the documented timestamped series of one saved experiment
%   branch for future Block 12 playback:
%
%       .Time_s                  - forward-estimate timestamps (s)
%       .Truth                   - timestamped truth (evaluation only!)
%       .ForwardState            - N x 15 forward states
%       .ForwardCovDiag          - N x 15 covariance diagonal
%       .ForwardCovFull          - N x 15 x 15 covariance (optional)
%       .MeasurementsOriginal    - source measurement reference
%       .MeasurementsModified    - degraded branch measurement reference
%       .EventSchedule           - realized degradation events
%       .Modes                   - causal navigation-mode series
%       .Acceptance              - per-update acceptance records
%       .Recovery                - recovery events/outcomes
%       .Units, .Conventions
%
%   Export = GETRESILIENCEEXPORT(ExperimentID, BranchID, EstimatorName,
%   OutputRoot) resolves the experiment by ID under OutputRoot (default
%   production/Resilience).
%
%   STRICTLY READ-ONLY: nothing is written or modified. Truth is
%   provided for EVALUATION/PLAYBACK only and must never enter
%   operational estimation (Block 12 must preserve that separation).
%
%   See also: ExportBlock12Handoff, LoadExperiment.

    if nargin < 3 || isempty(EstimatorName)

        EstimatorName = 'EKF';

    end

    if nargin < 4

        OutputRoot = [];

    end

    EstimatorName = char(EstimatorName);

    Manifest = resilience.LoadExperiment(ExperimentDirOrID, ...
        fallback(OutputRoot));

    ExperimentDir = fileparts(Manifest.LoadedFrom);
    HandoffDir = Manifest.Block12HandoffDirectory;

    if isempty(HandoffDir) || ~isfolder(HandoffDir)

        error( ...
            'Resilience:GetResilienceExport:HandoffMissing', ...
            'No Block 12 handoff export for this experiment.');

    end

    Handoff = jsondecode(fileread(fullfile( ...
        HandoffDir, 'HandoffManifest.json')));

    Entry = [];

    Entries = Handoff.Entries;

    if isstruct(Entries)

        for k = 1:numel(Entries)

            if strcmp(char(Entries(k).BranchID), BranchID)

                Entry = Entries(k);
                break

            end

        end

    end

    if isempty(Entry)

        error( ...
            'Resilience:GetResilienceExport:BranchNotFound', ...
            'Branch "%s" not found in the handoff manifest.', BranchID);

    end

    Export = struct();
    Export.ExperimentDir = ExperimentDir;
    Export.BranchID = BranchID;
    Export.Estimator = EstimatorName;
    Export.Units = 'SI units; magnetic field in tesla; time in s';
    Export.Conventions = [ ...
        'State order [pN pE pD vN vE vD roll pitch yaw bax bay baz ', ...
        'bgx bgy bgz]; local NED at the run origin; ZYX Euler; ', ...
        'truth is evaluation-only.'];
    Export.EventSchedule = Entry.EventSchedule;
    Export.Modes = Entry.Modes;
    Export.Recovery = Entry.Recovery;
    Export.MeasurementsOriginal = Entry.RunDirectory;
    Export.MeasurementsModified = Entry.BranchSourceDirectory;

    ResultsFile = fullfile(Entry.EstimationDirectory, ...
        'EstimationResults.mat');

    Export.Time_s = [];
    Export.ForwardState = [];
    Export.ForwardCovDiag = [];
    Export.ForwardCovFull = [];
    Export.Acceptance = [];

    if isfile(ResultsFile)

        Loaded = load(ResultsFile);
        Names = fieldnames(Loaded);
        Results = Loaded.(Names{1});

        Fwd = Results.Forward.(EstimatorName);
        Export.Time_s = Fwd.Time_s(:);
        Export.ForwardState = Fwd.State;
        Export.ForwardCovDiag = Fwd.CovDiag;

        if isfield(Fwd, 'CovFull') && ~isempty(Fwd.CovFull)

            N = numel(Export.Time_s);
            Export.ForwardCovFull = reshape(Fwd.CovFull, ...
                [N, 15, 15]);

        end

        Export.Acceptance = ...
            Results.Diagnostics.Innovations.(EstimatorName);

    end

    Export.Truth = loadTruth(Entry.GroundTruthFile);

end

function Root = fallback(OutputRoot)
%FALLBACK Default experiment root.

    if nargin >= 1 && ~isempty(OutputRoot)

        Root = char(OutputRoot);
        return

    end

    ThisFile = mfilename('fullpath');
    PackageDir = fileparts(ThisFile);
    ProjectRoot = fileparts(PackageDir);
    Root = fullfile(ProjectRoot, 'production', 'Resilience');

end

function Truth = loadTruth(GroundTruthFile)
%LOADTRUTH Timestamped truth for evaluation/playback (read-only).

    Truth = [];

    if isempty(GroundTruthFile) || ~isfile(GroundTruthFile)

        return

    end

    Contents = whos('-file', GroundTruthFile);
    Name = '';

    for k = 1:numel(Contents)

        if strcmp(Contents(k).name, 'GroundTruth') && ...
                strcmp(Contents(k).class, 'struct')

            Name = Contents(k).name;
            break

        end

    end

    if isempty(Name)

        for k = 1:numel(Contents)

            if strcmp(Contents(k).class, 'struct') && ...
                    isequal(Contents(k).size, [1, 1])

                Name = Contents(k).name;
                break

            end

        end

    end

    if isempty(Name)

        return

    end

    Loaded = load(GroundTruthFile, Name);
    G = Loaded.(Name);

    Truth = struct();
    Truth.Time_s = G.Time_s(:);
    Truth.Latitude_rad = G.Position.Latitude_rad(:);
    Truth.Longitude_rad = G.Position.Longitude_rad(:);
    Truth.Altitude_m = G.Position.Altitude_m(:);
    Truth.VelocityBody_mps = G.VelocityBody_mps;
    Truth.Euler_rad = G.Euler_rad;

end
