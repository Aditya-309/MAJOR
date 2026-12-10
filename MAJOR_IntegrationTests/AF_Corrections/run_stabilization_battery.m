function Battery = run_stabilization_battery()
%RUN_STABILIZATION_BATTERY Section 6 validation battery via RunFullPipeline.
%
%   Executes the directive's minimum operational test set through the
%   single entry point, with the SHIPPED DEFAULT estimator (15-state):
%
%       1 clean baseline   (StraightAndLevelCruise)
%       2 climb            (ControlledClimb)
%       3 coordinated turn (CoordinatedTurn)
%       4 combined manoeuvre (CombinedManeuver)
%       5 wind disturbance (WindDisturbance)
%       6 sensor corruption/faults (severity 10 on all four families)
%       7 genuine GPS outage (scenario event now realized in the stream)
%       8 control failure (SimulatedControlFailure, in-envelope)
%
%   Each case runs generation -> preprocessing -> estimation (EKF+UKF)
%   -> validation. Results are appended to BatteryManifest.json in the
%   evidence folder. Prints a summary card at the end.

    HarnessRoot = fileparts(mfilename('fullpath'));
    ProjectRoot = fileparts(fileparts(HarnessRoot));
    addpath(ProjectRoot);
    addpath(fullfile(ProjectRoot, 'production'));
    addpath(HarnessRoot);

    EvidenceDir = fullfile(ProjectRoot, 'MAJOR_IntegrationTests', ...
        'Evidence', 'FINAL_CYCLE_2026-12-10', '09_stabilization');

    if ~isfolder(EvidenceDir)
        mkdir(EvidenceDir);
    end

    Clean = struct('GNSS', 0, 'IMU', 0, 'Airspeed', 0, ...
        'Magnetometer', 0);
    Faulted = struct('GNSS', 10, 'IMU', 10, 'Airspeed', 10, ...
        'Magnetometer', 10);

    Cases = { ...
        struct('Name', 'Baseline', 'Selector', 1, ...
        'Corruption', Clean), ...
        struct('Name', 'Climb', 'Selector', 2, ...
        'Corruption', Clean), ...
        struct('Name', 'CoordinatedTurn', 'Selector', 3, ...
        'Corruption', Clean), ...
        struct('Name', 'CombinedManeuver', 'Selector', 4, ...
        'Corruption', Clean), ...
        struct('Name', 'WindDisturbance', 'Selector', 5, ...
        'Corruption', Clean), ...
        struct('Name', 'SensorFaults', 'Selector', 1, ...
        'Corruption', Faulted), ...
        struct('Name', 'GPSOutage', 'Selector', 6, ...
        'Corruption', Clean), ...
        struct('Name', 'ControlFailure', 'Selector', 7, ...
        'Corruption', Clean)};

    Battery = struct('Case', {}, 'Status', {}, 'RunID', {}, ...
        'PreprocessID', {}, 'EstimationID', {}, 'EventReport', {}, ...
        'Validation', {});

    for k = 1:numel(Cases)
        C = Cases{k};
        fprintf('\n########## CASE %d/%d: %s ##########\n', ...
            k, numel(Cases), C.Name);

        Opts = struct();
        Opts.ScenarioSelector = C.Selector;
        Opts.NoiseSeed = 20261210;
        Opts.Corruption = C.Corruption;
        Opts.EstimatorModel = 'Default15';
        Opts.ExperimentLabel = ['Stabilization_' C.Name];

        R = RunFullPipeline(Opts);

        E = struct('Applied', false);

        if isfield(R, 'EventReport') && isfield(R.EventReport, ...
                'GPSOutage')
            E = R.EventReport.GPSOutage;
        end

        Battery(end + 1) = struct('Case', C.Name, ...
            'Status', R.Status, 'RunID', getOr(R, 'RunID', ''), ...
            'PreprocessID', getOr(R, 'PreprocessID', ''), ...
            'EstimationID', getOr(R, 'EstimationID', ''), ...
            'EventReport', E, ...
            'Validation', getOr(R, 'Validation', struct()));

        saveManifest(Battery, EvidenceDir);
    end

    %% Summary card

    fprintf('\n============================================================\n');
    fprintf(' STABILIZATION BATTERY - summary\n');
    fprintf('============================================================\n');

    for k = 1:numel(Battery)
        B = Battery(k);
        OutageNote = '';

        if isfield(B.EventReport, 'Applied') && B.EventReport.Applied
            OutageNote = sprintf(' (outage %.0f-%.0f s)', ...
                B.EventReport.Window_s);
        end

        fprintf(' %-18s %-10s %s%s\n', B.Case, B.Status, ...
            B.EstimationID, OutageNote);
    end

    fprintf('============================================================\n');
    fprintf(' manifest: %s\n', fullfile(EvidenceDir, ...
        'BatteryManifest.json'));
end

function V = getOr(S, Name, Default)
    if isstruct(S) && isfield(S, Name)
        V = S.(Name);
    else
        V = Default;
    end
end

function saveManifest(Battery, EvidenceDir)
    % JSON summary (keep it serializable: strip raw validation arrays
    % into verdict strings).
    Summary = struct('Case', {}, 'Status', {}, 'RunID', {}, ...
        'PreprocessID', {}, 'EstimationID', {}, 'OutageApplied', {}, ...
        'OutageWindow_s', {}, 'Checks', {});

    for k = 1:numel(Battery)
        B = Battery(k);
        Checks = '';

        if isstruct(B.Validation) && isfield(B.Validation, 'Checks')

            for j = 1:numel(B.Validation.Checks)
                Checks = sprintf('%s%s=%s; ', Checks, ...
                    B.Validation.Checks{j}, B.Validation.Verdicts{j});
            end

        end

        OutageApplied = false;
        Window = [NaN, NaN];

        if isfield(B.EventReport, 'Applied') && B.EventReport.Applied
            OutageApplied = true;
            Window = B.EventReport.Window_s;
        end

        Summary(end + 1) = struct('Case', B.Case, 'Status', B.Status, ...
            'RunID', B.RunID, 'PreprocessID', B.PreprocessID, ...
            'EstimationID', B.EstimationID, ...
            'OutageApplied', OutageApplied, 'OutageWindow_s', Window, ...
            'Checks', strtrim(Checks)); %#ok<AGROW>
    end

    ManifestPath = fullfile(EvidenceDir, 'BatteryManifest.json');
    Txt = jsonencode(Summary);
    Fid = fopen(ManifestPath, 'w');

    if Fid == -1
        error('Battery:ManifestWriteFailed', ...
            'Could not write %s', ManifestPath);
    end

    fwrite(Fid, Txt, 'char');
    fclose(Fid);
end