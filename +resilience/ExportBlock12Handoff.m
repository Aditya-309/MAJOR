function HandoffDir = ExportBlock12Handoff(ExperimentDir, BranchRecords)
%EXPORTBLOCK12HANDOFF Read-only timestamped data handoff for Block 12.
%
%   HandoffDir = EXPORTBLOCK12HANDOFF(ExperimentDir, BranchRecords)
%   writes Block12Export/<timestamp>/ inside the experiment directory:
%
%       HandoffManifest.json - per-branch references and identifiers
%       HandoffSchema.json   - field schema, units and conventions
%
%   The handoff provides, per branch, a documented READ-ONLY interface to
%   the timestamped series Block 12 needs for interactive playback:
%       truth, forward states, covariance, original and modified
%       measurements, the realized event schedule, navigation modes and
%       measurement-acceptance records.
%
%   Large arrays are referenced (paths + field names + units), not
%   duplicated; the reader resilience.GetResilienceExport loads them on
%   demand. No playback, checkpoint restart or physical branching is
%   implemented here (Block 12 scope). Exact simulation restart is NOT
%   claimed: filter/health internal state is not exported by the
%   existing estimator.
%
%   See also: GetResilienceExport, RunExperiment.

    Stamp = char(datetime('now', 'Format', 'yyyyMMdd_HHmmss'));
    HandoffDir = fullfile(ExperimentDir, 'Block12Export', Stamp);

    if ~isfolder(HandoffDir)

        mkdir(HandoffDir);

    end

    Schema = struct();
    Schema.SchemaVersion = '1.0';
    Schema.GeneratedAt = char(datetime('now'));
    Schema.Time = struct('Field', 'Time_s', 'Unit', 's', ...
        'Convention', 'simulation time since flight start');
    Schema.Truth = struct( ...
        'File', '<RunDirectory>/GroundTruth/GroundTruthTelemetry.mat', ...
        'Variable', 'GroundTruth (resolved by inspection)', ...
        'Fields', {{'Time_s', 'Position.Latitude_rad', ...
        'Position.Longitude_rad', 'Position.Altitude_m', ...
        'VelocityBody_mps', 'Euler_rad'}}, ...
        'Unit', 'SI (rad, m, m/s, rad); VelocityBody in BODY axes');
    Schema.ForwardStates = struct( ...
        'File', '<EstimationDirectory>/EstimationResults.mat', ...
        'Variable', 'EstimationResults', ...
        'Path', 'Results.Forward.<EKF|UKF>.State (N x 15)', ...
        'Covariance', 'Results.Forward.<EKF|UKF>.CovDiag (N x 15)', ...
        'CovarianceFull', ['Results.Forward.<EKF|UKF>.CovFull ', ...
        '(N x 225, reshape(row, 15, 15))'], ...
        'Validity', 'Results.Forward.<EKF|UKF>.Valid (N x 1)', ...
        'StateOrder', [ ...
        '[pN pE pD vN vE vD roll pitch yaw bax bay baz bgx bgy bgz]']);
    Schema.Measurements = struct( ...
        'Original', '<RunDirectory>/RealisticSensorTelemetry/*.csv', ...
        'Modified', '<BranchSourceDirectory>/RealisticSensorTelemetry/', ...
        'Semantics', [ ...
        'unavailability = Available flag 0; partial GNSS loss = NaN ', ...
        'channel group (not-measured, never zero-filled); corruption ', ...
        'and sensor degradation modify values additively or ', ...
        'multiplicatively with SI units recorded in the event ', ...
        'schedule']);
    Schema.EventSchedule = struct( ...
        'Fields', {{'Label', 'Type', 'RequestedWindow_s', ...
        'RealizedWindow_s', 'RowsAffected', 'RealizationNotes', ...
        'FaultSeed'}}, ...
        'BoundarySemantics', [ ...
        'ordinary windows half-open [start, end); End_s = Inf includes ', ...
        'the final eligible sample; legacy Scenario 6 outage stays ', ...
        'inclusive [60, 240] s']);
    Schema.Modes = struct( ...
        'Fields', {{'Time_s', 'Mode', 'Status', 'Transitions'}}, ...
        'Modes', {{'NORMAL', 'DEGRADED', 'DENIED', 'RECOVERING'}}, ...
        'Note', ['causal descriptive diagnostics; no fault schedule ', ...
        'and no truth are consumed']);
    Schema.Acceptance = struct( ...
        'Path', 'Results.Diagnostics.Innovations.<EKF|UKF>', ...
        'Fields', {{'Time_s', 'Type', 'Stream', 'Outcome', 'NIS'}}, ...
        'OutcomeValues', {{'Applied', 'Gated', 'DiagnosticOnly', ...
        'Unavailable', 'Ineligible_*'}});
    Schema.Units = 'SI units throughout; magnetic field in tesla';
    Schema.Restart = [ ...
        'Checkpoint restart is NOT provided and exact restart is NOT ' ...
        'claimed: the existing estimator does not export filter or ' ...
        'health-monitor internal state. Deterministic replay of the ' ...
        'measurement-level branch is possible from the recorded ' ...
        'config, seeds and event schedule.'];

    writeJson(fullfile(HandoffDir, 'HandoffSchema.json'), Schema);

    Entries = struct( ...
        'BranchID', {}, 'Role', {}, 'Status', {}, 'RunID', {}, ...
        'PreprocessID', {}, 'EstimationID', {}, ...
        'RunDirectory', {}, 'BranchSourceDirectory', {}, ...
        'EstimationDirectory', {}, 'PreprocessDirectory', {}, ...
        'GroundTruthFile', {}, 'ResultsFile', {}, ...
        'EventSchedule', {}, 'Modes', {}, 'Recovery', {}, ...
        'EstimatorSelection', {}, 'Notes', {});

    for k = 1:numel(BranchRecords)

        R = BranchRecords(k);

        E = struct();
        E.BranchID = R.BranchID;
        E.Role = R.Role;
        E.Status = R.Status;
        E.RunID = R.RunID;
        E.PreprocessID = stringOrEmptyLocal(R, 'PreprocessID');
        E.EstimationID = stringOrEmptyLocal(R, 'EstimationID');
        E.RunDirectory = stringOrEmptyLocal(R, 'SourceRunDirectory');
        E.BranchSourceDirectory = stringOrEmptyLocal(R, ...
            'BranchSourceDirectory');
        E.EstimationDirectory = stringOrEmptyLocal(R, ...
            'EstimationDirectory');
        E.PreprocessDirectory = '';
        E.GroundTruthFile = '';
        E.ResultsFile = '';

        if ~isempty(E.BranchSourceDirectory)

            E.GroundTruthFile = fullfile(E.BranchSourceDirectory, ...
                'GroundTruth', 'GroundTruthTelemetry.mat');

        end

        if ~isempty(E.EstimationDirectory)

            E.ResultsFile = fullfile(E.EstimationDirectory, ...
                'EstimationResults.mat');

        end
        E.EventSchedule = [];
        E.Modes = [];
        E.Recovery = [];
        E.EstimatorSelection = R.EstimatorSelection;
        E.Notes = R.Notes;

        if isfield(R, 'RealizedEvents') && ~isempty(R.RealizedEvents)

            E.EventSchedule = R.RealizedEvents;

        end

        if isfield(R, 'Analyses')

            Names = fieldnames(R.Analyses);

            if ~isempty(Names)

                A = R.Analyses.(Names{1});
                E.Modes = safeSub(A, 'Modes');
                E.Recovery = safeSub(A, 'Recovery');

            end

        end

        if isempty(Entries)

            Entries = E;

        else

            Entries(end + 1) = E; %#ok<AGROW>

        end

    end

    Manifest = struct();
    Manifest.SchemaVersion = '1.0';
    Manifest.GeneratedAt = char(datetime('now'));
    Manifest.SchemaFile = fullfile(HandoffDir, 'HandoffSchema.json');
    Manifest.ReadOnly = true;
    Manifest.Entries = Entries;
    Manifest.Limitations = { ...
        'No timeline playback, pause, seek or physical branching is ', ...
        'implemented here (Block 12 scope).', ...
        'Exact simulation restart is not claimed (filter/health ', ...
        'internal state is not exported by the existing estimator).'};

    writeJson(fullfile(HandoffDir, 'HandoffManifest.json'), Manifest);

end

function writeJson(Path, Value)
%WRITEJSON Atomic JSON write with decode verification.

    Temp = [Path '.tmp'];
    Text = jsonencode(Value, 'PrettyPrint', true);

    FID = fopen(Temp, 'w');
    fprintf(FID, '%s\n', Text);
    fclose(FID);

    Decoded = jsondecode(fileread(Temp));

    if ~isstruct(Decoded)

        delete(Temp);

        error( ...
            'Resilience:ExportBlock12Handoff:VerificationFailed', ...
            'Handoff JSON failed decode verification.');

    end

    if isfile(Path)

        delete(Path);

    end

    movefile(Temp, Path);

end

function V = safeSub(S, Name)
%SAFESUB Safe field read.

    V = [];

    if isstruct(S) && isfield(S, Name)

        V = S.(Name);

    end

end

function V = stringOrEmptyLocal(S, Name)
%STRINGOREMPTYLOCAL Safe string field read.

    V = '';

    if isstruct(S) && isfield(S, Name) && ~isempty(S.(Name))

        V = char(S.(Name));

    end

end
