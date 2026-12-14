function Result = RunExperiment(Config)
%RUNEXPERIMENT Block 11 navigation-resilience experiment controller.
%
%   Result = RUNEXPERIMENT(Config) executes one matched resilience
%   experiment with the validated configuration from
%   resilience.ResilienceConfig. This single controller backs BOTH the
%   programmatic entry point (resilience.RunNavigationResilience) and the
%   graphical laboratory (resilience.ResilienceGUI): no experiment logic
%   is duplicated in GUI callbacks.
%
%   Execution flow per experiment:
%       1. validate the configuration (shared validator);
%       2. resolve the source flight: registered replay or new flight
%          through the EXISTING generation pipeline (RunFullPipeline);
%       3. validate the event windows against the actual flight timeline;
%       4. plan the matched branches (reference / IMU+mag / IMU-only /
%          all-healthy) - the reference runs automatically per estimator;
%       5. per branch (failure-isolated, failures recorded and remaining
%          branches continue):
%            build a degraded SOURCE COPY (immutable source preserved)
%            -> existing Block 9 preprocessing
%            -> existing Block 10 EKF/UKF estimation
%            -> causal mode/recovery/window analysis;
%       6. matched comparative evaluation and evidence-linked
%          explanations;
%       7. automatic persistence (including failed attempts) under
%          production/Resilience/<ExperimentID>/ and a read-only Block 12
%          handoff export.
%
%   Scientific integrity:
%       - Blocks 1-10 source is never modified; every output stays inside
%         the experiment workspace;
%       - ground truth is consumed ONLY by the existing evaluation stage;
%       - fault schedules are never given to the estimator or the mode
%         monitor;
%       - a physically explainable navigation error is an acceptable
%         result; nothing is retuned to make navigation look successful.
%
%   Result fields: ExperimentID, ExperimentDirectory, ManifestFile,
%   Status ('COMPLETED'|'PARTIAL'|'FAILED'), Manifest, BranchSummaries.
%
%   See also: ResilienceConfig, ValidateExperimentConfig,
%   RunResilienceMonteCarlo, LoadExperiment, ResilienceGUI.

    if nargin < 1 || isempty(Config)

        Config = resilience.ResilienceConfig();

    end

    %% Project paths and experiment identity

    ThisFile = mfilename('fullpath');
    PackageDir = fileparts(ThisFile);
    ProjectRoot = fileparts(PackageDir);

    OutputRoot = '';

    if isfield(Config, 'Output') && isfield(Config.Output, 'Root') ...
            && ~isempty(Config.Output.Root)

        OutputRoot = char(Config.Output.Root);

    else

        OutputRoot = fullfile(ProjectRoot, 'production', 'Resilience');

    end

    ExperimentID = '';

    if isfield(Config, 'Output') && ...
            isfield(Config.Output, 'ExperimentID') && ...
            ~isempty(Config.Output.ExperimentID)

        ExperimentID = char(Config.Output.ExperimentID);

    else

        Stamp = char(datetime('now', 'Format', 'yyyyMMdd_HHmmss'));
        ExperimentID = ['EXP_' Stamp];

    end

    ExperimentDir = fullfile(OutputRoot, ExperimentID);

    %% Stage 1: shared validation (structure-level)

    Check = resilience.ValidateExperimentConfig(Config);

    if ~Check.Passed

        error( ...
            'Resilience:RunExperiment:InvalidConfiguration', ...
            'Configuration rejected: %s', strjoin(Check.Issues, ' | '));

    end

    %% Stage 2: resolve the source flight

    SourceInfo = resolveSource(Config, ProjectRoot);

    %% Stage 3: source-bounds validation

    Check2 = resilience.ValidateExperimentConfig(Config, ...
        struct('StartTime_s', SourceInfo.StartTime_s, ...
        'EndTime_s', SourceInfo.EndTime_s, ...
        'LegacyGPSOutage_s', SourceInfo.LegacyGPSOutage_s));

    if ~Check2.Passed

        error( ...
            'Resilience:RunExperiment:InvalidEventWindows', ...
            'Event windows rejected: %s', strjoin(Check2.Issues, ' | '));

    end

    %% Stage 4: experiment directory and manifest (attempt saved BEFORE
    %% running)

    if ~isfolder(ExperimentDir)

        [Ok, Msg] = mkdir(ExperimentDir);

        if ~Ok

            error( ...
                'Resilience:RunExperiment:WorkspaceSetupFailed', ...
                'Cannot create "%s": %s', ExperimentDir, Msg);

        end

    end

    Manifest = buildManifest(Config, ExperimentID, ExperimentDir, ...
        SourceInfo, ProjectRoot);
    Manifest.Status = 'RUNNING';
    Manifest.Warnings = [Check.Warnings, Check2.Warnings];
    ManifestFile = resilience.SaveExperiment(ExperimentDir, Manifest);

    %% Stage 5: branch execution

    StreamTimes = readStreamTimes(SourceInfo.RunDirectory);
    Branches = planBranches(Config, SourceInfo);
    BranchRecords = [];

    addpath(ProjectRoot);

    for b = 1:numel(Branches)

        Spec = Branches(b);
        Rec = struct();
        Rec.BranchID = Spec.BranchID;
        Rec.Role = Spec.Role;
        Rec.EstimatorSelection = Config.Estimators;
        Rec.Status = 'RUNNING';
        Rec.ErrorIdentifier = '';
        Rec.ErrorMessage = '';
        Rec.RunID = SourceInfo.RunID;
        Rec.Notes = Spec.Notes;
        Rec.RealizedEvents = [];
        Rec.ModifiedFiles = {};
        Rec.PreparationWarnings = {};
        Rec.PreprocessID = '';
        Rec.EstimationID = '';
        Rec.EstimationDirectory = '';
        Rec.BranchSourceDirectory = '';
        Rec.SourceRunDirectory = '';
        Rec.EstimatorSelection = '';
        Rec.Analyses = struct();
        Rec.ComputeNote = [ ...
            'The selected estimator(s) are executed through the ', ...
            'authorized Options.EstimatorSelection seam: a single ', ...
            'selection executes one chain only (unselected chain ', ...
            'recorded NotExecuted); a combined selection executes both ', ...
            'chains, the historical behavior.'];

        try

            % Effective schedule for this branch (matched semantics).
            SchedEvents = Spec.Events;

            if Spec.SynthesizeMagLossFromGNSSDenial

                NewEvents = synthesizeMagLossEvents(SchedEvents, ...
                    StreamTimes, SourceInfo);

                if ~isempty(NewEvents) && ~isempty(SchedEvents)

                    SchedEvents = [orderfields(SchedEvents), ...
                        orderfields(NewEvents, SchedEvents)];

                elseif ~isempty(NewEvents)

                    SchedEvents = NewEvents;

                end

            end

            Schedule = resilience.BuildEventSchedule( ...
                SchedEvents, StreamTimes, trialSeedOf(Config));

            % Per-branch workspace (validation-lab pattern): the degraded
            % source copy lives at the workspace RunsRoot/<RunID> where
            % the existing evaluation stage resolves ground truth.
            % Branch workspaces live on LOCAL disk (outside the
            % OneDrive tree when the project is cloud-synced): copying
            % run folders into OneDrive transiently produces unreadable
            % placeholder states in freshly written MAT files (observed
            % repeatedly as MATLAB:whos:notValidMatFile during the copy
            % window, recovering minutes later). The experiment manifest
            % records the actual workspace paths. Override with the
            % environment variable MAJOR_WORKSPACE_ROOT if required.
            WSBranch = fullfile(localWorkspaceRoot(), ...
                ExperimentID, Spec.BranchID);
            workspaceSetup(ProjectRoot, WSBranch);
            addpath(WSBranch);

            BranchSourceDir = fullfile(WSBranch, 'production', ...
                'Runs', SourceInfo.RunID);

            Prep = resilience.PrepareBranchSource( ...
                SourceInfo.RunDirectory, BranchSourceDir, Schedule);

            Rec.RealizedEvents = Prep.RealizedEvents;
            Rec.ModifiedFiles = Prep.ModifiedFiles;
            Rec.PreparationWarnings = Prep.Warnings;
            Rec.BranchSourceDirectory = BranchSourceDir;
            Rec.SourceRunDirectory = SourceInfo.RunDirectory;

            if Spec.UnmaskLegacyOutage

                % Documented unmasked legacy measurements (values were
                % recorded at generation time; only availability was
                % masked). Labeled in the branch notes.
                Changed = unmaskLegacyWindow( ...
                    fullfile(BranchSourceDir, ...
                    'RealisticSensorTelemetry', 'GNSS.csv'), ...
                    SourceInfo.LegacyGPSOutage_s);

                if Changed

                    Rec.ModifiedFiles{end + 1} = ...
                        'RealisticSensorTelemetry/GNSS.csv (legacy unmask)';

                end

            end

            % Existing Block 9 preprocessing (unregistered branch copy:
            % explicit experiment approval via the documented option).
            PPCfg = preprocessing.PreprocessingConfig();
            PP = preprocessing.PreprocessRun(SourceInfo.RunID, PPCfg, ...
                struct('RunDirectory', BranchSourceDir, ...
                'ApproveUnregistered', true));
            Rec.PreprocessID = PP.PreprocessID;
            relocatePreprocessOutput(ProjectRoot, WSBranch, ...
                SourceInfo.RunID, PP.PreprocessID);

            % Existing Block 10 estimation (15-state EKF + UKF, consider
            % channel, production configuration).
            EstCfg = estimation.EstimationConfig();
            PerTypeMode = hasPartialLoss(Spec.Events);

            if PerTypeMode

                % Per-type eligibility mode: aggregate MeasurementValid
                % is dropped from the required row flags so the EXISTING
                % per-type non-finite contract realizes partial GNSS
                % availability (position vs velocity). Recorded.
                EstCfg.MeasurementPolicy.RequiredFlagsTrue = ...
                    {'Available', 'RowValid'};
                Rec.Notes{end + 1} = [ ...
                    'Per-type eligibility measurement policy active ', ...
                    '(RequiredFlagsTrue = {Available, RowValid}): ', ...
                    'partial GNSS loss is realized per measurement ', ...
                    'type through the existing non-finite eligibility ', ...
                    'contract.'];

            end

            EstRoot = fullfile(WSBranch, 'production', 'Estimation');

            % F03: pass the actual estimator selection to the existing
            % public entry point (single-chain runs execute one chain).
            if numel(Config.Estimators) == 1
                EstimatorSelection = char(Config.Estimators{1});
            else
                EstimatorSelection = 'Both';
            end

            E = estimation.RunStateReconstruction( ...
                SourceInfo.RunID, PP.PreprocessID, EstCfg, struct( ...
                'ProjectRootOverride', WSBranch, ...
                'OutputRoot', EstRoot, ...
                'EnableExport', true, ...
                'EstimatorSelection', EstimatorSelection));
            Rec.EstimationID = E.EstimationID;
            Rec.EstimationDirectory = E.OutputDirectory;
            Rec.EstimatorSelection = EstimatorSelection;

            % Causal records for analysis: preprocessed availability and
            % the rebuilt measurement timeline (pure derivation).
            WSPaths = estimation.ProjectPaths(WSBranch);
            [Data, ~] = estimation.LoadPreprocessedRun( ...
                SourceInfo.RunID, PP.PreprocessID, WSPaths);
            Timeline = estimation.BuildMeasurementTimeline(Data, EstCfg);
            Availability = extractAvailability(Data);
            Results = loadResults(E.OutputDirectory);

            FlightEnd = SourceInfo.EndTime_s;

            for e = 1:numel(Config.Estimators)

                EstName = char(Config.Estimators{e});
                Analysis = resilience.AnalyzeBranch(Results, Schedule, ...
                    EstName, Config.ModeMonitoring, Config.Recovery, ...
                    Availability, FlightEnd, Timeline);
                Rec.Analyses.(EstName) = Analysis;

            end

            % Persist the full per-branch analyses (window metrics,
            % recovery events, numerical results) to a dedicated JSON -
            % the compact manifest view intentionally drops them.
            try

                writeBranchAnalysis(ExperimentDir, Rec);

            catch MEw

                Rec.Warnings{end + 1} = sprintf( ...
                    'Branch analysis persistence failed: %s', ...
                    MEw.message);

            end

            Rec.Status = 'SUCCESS';

        catch ME

            Rec.Status = 'FAILED';
            Rec.ErrorIdentifier = ME.identifier;
            Rec.ErrorMessage = ME.message;

        end

        if isempty(BranchRecords)

            BranchRecords = Rec;

        else

            BranchRecords(end + 1) = Rec; %#ok<AGROW>

        end

        % Persist after every branch (failed attempts retained).
        Manifest.Branches = branchManifestView(BranchRecords);
        Manifest.Status = overallStatus( ...
            BranchRecords, numel(Branches));
        Manifest.UpdatedAt = char(datetime('now'));
        ManifestFile = resilience.SaveExperiment(ExperimentDir, Manifest);

    end

    %% Stage 6: matched comparison per selected estimator

    Comparisons = struct();

    for e = 1:numel(Config.Estimators)

        EstName = char(Config.Estimators{e});
        RecordsForEst = sliceAnalyses(BranchRecords, EstName);
        Comparisons.(EstName) = resilience.CompareBranches( ...
            RecordsForEst, []);

    end

    Manifest.Comparisons = comparisonManifestView(Comparisons);
    Manifest.Status = overallStatus(BranchRecords, numel(Branches));
    Manifest.CompletedAt = char(datetime('now'));
    Manifest.SoftwareRevision = gitRevision(ProjectRoot);
    Manifest.Environment.MATLABVersion = version();
    Manifest.Environment.Computer = computer();
    ManifestFile = resilience.SaveExperiment(ExperimentDir, Manifest);

    %% Stage 7: static figures and Block 12 handoff

    FigureFiles = {};

    try

        FigureFiles = resilience.ResiliencePlots( ...
            ExperimentDir, BranchRecords, Comparisons);

    catch ME

        Manifest.Warnings{end + 1} = sprintf( ...
            'Figure generation failed: %s', ME.message);
        ManifestFile = resilience.SaveExperiment( ...
            ExperimentDir, Manifest);

    end

    HandoffDir = '';

    try

        HandoffDir = resilience.ExportBlock12Handoff( ...
            ExperimentDir, BranchRecords);

    catch ME

        Manifest.Warnings{end + 1} = sprintf( ...
            'Block 12 handoff export failed: %s', ME.message);

    end

    Manifest.FigureFiles = FigureFiles;
    Manifest.Block12HandoffDirectory = HandoffDir;
    ManifestFile = resilience.SaveExperiment(ExperimentDir, Manifest);

    %% Result

    Result = struct();
    Result.ExperimentID = ExperimentID;
    Result.ExperimentDirectory = ExperimentDir;
    Result.ManifestFile = ManifestFile;
    Result.Status = Manifest.Status;
    Result.Manifest = Manifest;
    Result.BranchSummaries = BranchRecords;
    Result.Comparisons = Comparisons;
    Result.HandoffDirectory = HandoffDir;

end

function TrialSeed = trialSeedOf(Config)
%TRIALSEEDOF Single-run trial seed (fault streams stay deterministic).

    TrialSeed = 0;

    if isfield(Config, 'MC') && isfield(Config.MC, 'Seeds') && ...
            ~isempty(Config.MC.Seeds)

        TrialSeed = Config.MC.Seeds(1);

    elseif isfield(Config, 'Source') && ...
            isfield(Config.Source, 'NoiseSeed') && ...
            ~isempty(Config.Source.NoiseSeed)

        TrialSeed = Config.Source.NoiseSeed;

    end

end

function SourceInfo = resolveSource(Config, ~)
%RESOLVESOURCE Registered replay or new generation (existing pipeline).

    SourceInfo = struct();
    SourceInfo.Mode = char(Config.Source.Mode);
    SourceInfo.RunID = '';
    SourceInfo.RunDirectory = '';
    SourceInfo.ScenarioName = '';
    SourceInfo.StartTime_s = 0;
    SourceInfo.EndTime_s = NaN;
    SourceInfo.LegacyGPSOutage_s = [];
    SourceInfo.Lineage = struct();

    if strcmpi(SourceInfo.Mode, 'Generate')

        GenOptions = struct( ...
            'Operation', 'GenerateOnly', ...
            'ScenarioSelector', Config.Source.ScenarioSelector, ...
            'NoiseSeed', Config.Source.NoiseSeed, ...
            'Corruption', Config.Source.Corruption, ...
            'ExperimentLabel', Config.Source.ExperimentLabel, ...
            'ShowPlots', false);
        GenResult = RunFullPipeline(GenOptions);

        if ~strcmp(GenResult.Status, 'Completed') && ...
                ~strcmp(GenResult.Status, ...
                'CompletedWithValidationFailures')

            error( ...
                'Resilience:RunExperiment:GenerationFailed', ...
                'Flight generation failed: %s', ...
                GenResult.ErrorMessage);

        end

        SourceInfo.RunID = GenResult.RunID;
        SourceInfo.RunDirectory = GenResult.RunDirectory;
        SourceInfo.Lineage.GeneratedBy = 'RunFullPipeline/GenerateOnly';
        SourceInfo.Lineage.ScenarioSelector = ...
            Config.Source.ScenarioSelector;
        SourceInfo.Lineage.NoiseSeed = Config.Source.NoiseSeed;

        % GenerateOnly does not carry EventReport (the FullPipeline
        % result does); recover the realized events from the generation
        % provenance when present.
        Report = getSub(GenResult, 'EventReport');

        if isempty(Report)

            Report = readRunEventReport(GenResult.RunDirectory);

        end

        SourceInfo.EventReport = Report;

    else

        SourceInfo.RunID = char(Config.Source.RunID);
        Inspection = preprocessing.InspectRun(SourceInfo.RunID);

        if ~isfield(Inspection, 'RunDirectory') || ...
                isempty(Inspection.RunDirectory) || ...
                ~isfolder(Inspection.RunDirectory)

            error( ...
                'Resilience:RunExperiment:SourceRunMissing', ...
                'Registered run "%s" not found.', SourceInfo.RunID);

        end

        SourceInfo.RunDirectory = Inspection.RunDirectory;
        SourceInfo.Lineage.ReplayedRunID = SourceInfo.RunID;
        SourceInfo.Lineage.InRegistry = getSub(Inspection, ...
            'InRegistry');
        SourceInfo.EventReport = readRunEventReport( ...
            SourceInfo.RunDirectory);

    end

    %% Actual source timeline from the realistic GNSS stream

    GnssFile = fullfile(SourceInfo.RunDirectory, ...
        'RealisticSensorTelemetry', 'GNSS.csv');

    if ~isfile(GnssFile)

        error( ...
            'Resilience:RunExperiment:SourceTelemetryMissing', ...
            'Source GNSS telemetry missing: "%s".', GnssFile);

    end

    Times = readCsvTimeColumn(GnssFile);
    SourceInfo.StartTime_s = min(Times);
    SourceInfo.EndTime_s = max(Times);

    %% Legacy Scenario 6 outage detection (preserved semantics)

    Report = SourceInfo.EventReport;

    if isstruct(Report) && isfield(Report, 'GPSOutage') && ...
            isfield(Report.GPSOutage, 'Applied') && Report.GPSOutage.Applied

        SourceInfo.LegacyGPSOutage_s = ...
            reshape(Report.GPSOutage.Window_s, 1, []);
        SourceInfo.ScenarioName = 'GPSOutageReference';

        % The legacy outage masks availability only; the measurement
        % VALUES of the window are present (documented unmasked
        % measurements). The reference branch may unmask them - labeled.
        SourceInfo.LegacyUnmaskedValuesPresent = valuesPresentInWindow( ...
            GnssFile, SourceInfo.LegacyGPSOutage_s);

    end

end

function Report = readRunEventReport(RunDir)
%READRUNEVENTREPORT Generation-time event report from RunMetadata.json.

    Report = struct();
    MetaFile = fullfile(RunDir, 'RunMetadata.json');

    if ~isfile(MetaFile)

        return

    end

    try

        Meta = jsondecode(fileread(MetaFile));

        if isfield(Meta, 'GenerationConfig') && ...
                isfield(Meta.GenerationConfig, 'Scenario') && ...
                isfield(Meta.GenerationConfig.Scenario, ...
                'AppliedSensorEvents')

            Report = Meta.GenerationConfig.Scenario. ...
                AppliedSensorEvents;

        end

        if ~isfield(Report, 'ScenarioName') && ...
                isfield(Meta, 'GenerationConfig') && ...
                isfield(Meta.GenerationConfig, 'Scenario') && ...
                isfield(Meta.GenerationConfig.Scenario, 'Name')

            Report.ScenarioName = Meta.GenerationConfig.Scenario.Name;

        end

    catch

        Report = struct();

    end

end

function TF = valuesPresentInWindow(GnssFile, Window)
%VALUESPRESENTINWINDOW True when legacy-window GNSS values are finite.

    [Times, Data, Names] = readCsvFull(GnssFile);
    Mask = (Times >= Window(1) - 1e-9) & (Times <= Window(2) + 1e-9);

    if ~any(Mask)

        TF = false;
        return

    end

    Cols = [find(strcmp(Names, 'Latitude_rad'), 1), ...
        find(strcmp(Names, 'Longitude_rad'), 1), ...
        find(strcmp(Names, 'Altitude_m'), 1)];
    Block = Data(Mask, Cols);
    TF = all(isfinite(Block(:)));

end

function Branches = planBranches(Config, SourceInfo)
%PLANBRANCHES Matched branch set (design document sections 3 and 5).

    GNSSMask = arrayfun(@(E) isGNSSEvent(E), Config.Events);
    OtherMask = ~GNSSMask;
    GNSSEvents = Config.Events(GNSSMask);
    OtherEvents = Config.Events(OtherMask);
    HasGNSSEvents = ~isempty(GNSSEvents);
    HasOtherEvents = ~isempty(OtherEvents);

    Branches = struct( ...
        'BranchID', {}, 'Role', {}, 'Events', {}, 'Notes', {}, ...
        'SynthesizeMagLossFromGNSSDenial', {}, 'UnmaskLegacyOutage', {});

    % Reference: automatic per estimator. GNSS-aided with the same
    % truth/noise and the same non-target settings. With combined
    % faults this is the GNSS-only matched control.
    if Config.Branches.Reference

        RefEvents = OtherEvents;
        Notes = {};

        if HasGNSSEvents && HasOtherEvents

            Notes{end + 1} = [ ...
                'GNSS-only matched control: non-GNSS faults retained, ', ...
                'GNSS degradation removed.'];

        elseif HasGNSSEvents

            Notes{end + 1} = ...
                'Matched GNSS-aided reference (all healthy).';

        end

        Unmask = false;

        if ~isempty(SourceInfo.LegacyGPSOutage_s)

            if isfield(SourceInfo, 'LegacyUnmaskedValuesPresent') && ...
                    SourceInfo.LegacyUnmaskedValuesPresent

                Unmask = true;
                Notes{end + 1} = [ ...
                    'Legacy Scenario 6 outage: the reference uses the ', ...
                    'documented UNMASKED measurement values of the ', ...
                    'legacy window (values were recorded; only the ', ...
                    'availability flag was masked at generation time). ', ...
                    'The source is NOT labeled healthy.'];

            else

                Notes{end + 1} = [ ...
                    'Legacy Scenario 6 outage with unmasked values ', ...
                    'NOT present: matched GNSS-aided reference is ', ...
                    'UNAVAILABLE and is not claimed.'];

            end

        end

        Branches(end + 1) = branchSpec('REF', 'Reference', ...
            RefEvents, Notes, false, Unmask);

    end

    % Degraded variants. With complete GNSS denial the design compares
    % IMU-only (magnetometer availability removed during denial by
    % experiment policy) and IMU+magnetometer.
    HasCompleteDenial = any(arrayfun(@(E) isCompleteDenial(E), ...
        GNSSEvents));

    if Config.Branches.IMUMag

        Notes = {'GNSS degradation applied; magnetometer retained.'};

        Branches(end + 1) = branchSpec('IMUMAG', 'IMUMag', ...
            [GNSSEvents, OtherEvents], Notes, false, false);

    end

    if Config.Branches.IMUOnly

        Notes = {};

        if HasCompleteDenial

            Notes{end + 1} = [ ...
                'GNSS denied and magnetometer availability removed ', ...
                'during complete denial windows (experiment policy, ', ...
                'NOT FDIR isolation); common aiding settings before ', ...
                'and after.'];

        else

            Notes{end + 1} = [ ...
                'No complete GNSS denial window in this experiment: ', ...
                'an IMU-only variant is not applicable (partial / ', ...
                'intermittent / corrupted windows keep the label of ', ...
                'the actually available sensors).'];

        end

        Branches(end + 1) = branchSpec('IMUONLY', 'IMUOnly', ...
            [GNSSEvents, OtherEvents], Notes, HasCompleteDenial, ...
            false);

    end

    % All-healthy comparison: only meaningful with combined faults and
    % labeled separately from the GNSS-only matched control.
    if Config.Branches.AllHealthy && HasOtherEvents

        Notes = { ...
            'All-healthy comparison (separately labeled): no faults ', ...
            'applied.'};
        Branches(end + 1) = branchSpec('ALLHEALTHY', 'AllHealthy', ...
            Config.Events([]), Notes, false, false);

    end

end

function Spec = branchSpec(BranchID, Role, Events, Notes, ...
    SynthMag, Unmask)
%BRANCHSPEC One branch specification record.

    Spec = struct( ...
        'BranchID', BranchID, ...
        'Role', Role, ...
        'Events', Events, ...
        'Notes', {Notes}, ...
        'SynthesizeMagLossFromGNSSDenial', SynthMag, ...
        'UnmaskLegacyOutage', Unmask);

end

function TF = isGNSSEvent(E)
%ISGNSSEVENT True for events targeting the GNSS stream.

    TF = any(strcmp(char(E.Type), ...
        {'GNSSCompleteLoss', 'GNSSIntermittent', 'GNSSPartialLoss', ...
         'GNSSCorruption'}));

end

function TF = isCompleteDenial(E)
%ISCOMPLETEDENIAL True for events that fully remove GNSS measurements.

    TF = strcmp(char(E.Type), 'GNSSCompleteLoss');

end

function TF = hasPartialLoss(Events)
%HASPARTIALLOSS True when any event needs per-type GNSS eligibility.

    TF = false;

    for k = 1:numel(Events)

        if strcmp(char(Events(k).Type), 'GNSSPartialLoss')

            TF = true;
            return

        end

    end

end

function Events = synthesizeMagLossEvents(GNSSEvents, StreamTimes, ...
    SourceInfo) %#ok<INUSL>
%SYNTHESIZEMAGLOSSEVENTS Magnetometer availability loss during denial.
%
%   The IMU-only branch removes magnetometer availability over the time
%   intervals where GNSS measurements are fully unavailable (complete
%   loss windows and intermittent off-phases). This is EXPERIMENT
%   POLICY realized at measurement level (availability loss), never FDIR
%   isolation.

    Events = struct( ...
        'Label', {}, 'Type', {}, 'Start_s', {}, 'End_s', {}, ...
        'Preset', {}, 'Params', {});

    Times = StreamTimes.GNSS(:);
    Denying = false(size(Times));

    for k = 1:numel(GNSSEvents)

        E = GNSSEvents(k);

        if ~any(strcmp(char(E.Type), ...
                {'GNSSCompleteLoss', 'GNSSIntermittent'}))

            continue

        end

        if isinf(E.End_s)

            Mask = Times >= E.Start_s - 1e-12;

        else

            Mask = (Times >= E.Start_s - 1e-12) & ...
                (Times < E.End_s - 1e-12);

        end

        if strcmp(char(E.Type), 'GNSSIntermittent') && ...
                isfield(E.Params, 'Mode') && ...
                strcmp(char(E.Params.Mode), 'Periodic')

            Sub = find(Mask);

            if ~isempty(Sub)

                T0 = Times(Sub(1));
                Cycle = E.Params.OnDuration_s + E.Params.OffDuration_s;
                Phase = mod(Times(Sub) - T0, Cycle);
                Mask(Sub) = Phase < E.Params.OffDuration_s;

            end

        end

        Denying = Denying | Mask;

    end

    if ~any(Denying)

        return

    end

    % Denied intervals: maximal runs of denying GNSS samples extended by
    % half the GNSS sample period so magnetometer samples between GNSS
    % samples are covered deterministically.
    if numel(Times) > 2

        Half = 0.5 * median(diff(Times));

    else

        Half = 0.05;

    end

    D = find(Denying);
    Runs = splitRuns(D);
    T1 = max(Times);

    for r = 1:size(Runs, 1)

        I0 = Runs(r, 1);
        I1 = Runs(r, 2);

        WStart = max(0, Times(I0) - Half);
        WEnd = Times(I1) + Half;

        if I1 >= numel(Times)

            WEnd = Inf;

        end

        E = struct( ...
            'Label', sprintf('SynthMagLoss_%02d', r), ...
            'Type', 'MagnetometerDegradation', ...
            'Start_s', WStart, ...
            'End_s', WEnd, ...
            'Preset', '', ...
            'Params', struct('Kind', 'AvailabilityLoss'));

        if isempty(Events)

            Events = E;

        else

            Events(end + 1) = E; %#ok<AGROW>

        end

    end

end

function Runs = splitRuns(Idx)
%SPLITRUNS Maximal consecutive-index runs as [first last] rows.

    Runs = zeros(0, 2);

    if isempty(Idx)

        return

    end

    Idx = Idx(:);
    Breaks = find(diff(Idx) > 1);
    Starts = [1; Breaks + 1];
    Ends = [Breaks; numel(Idx)];
    Runs = [Idx(Starts), Idx(Ends)];

end

function workspaceSetup(ProjectRoot, WSRoot)
%WORKSPACESETUP Isolated experiment workspace with frozen-package links.
%
%   The workspace mirrors the established validation-lab pattern: the
%   nine frozen package folders are joined (NTFS junctions) so the
%   existing preprocessing and estimation path resolution stays inside
%   the experiment workspace and NO protected production tree is written.

    Dirs = {WSRoot, fullfile(WSRoot, 'production'), ...
        fullfile(WSRoot, 'production', 'Runs'), ...
        fullfile(WSRoot, 'production', 'Preprocessed'), ...
        fullfile(WSRoot, 'production', 'Estimation'), ...
        fullfile(WSRoot, 'Branches')};

    for k = 1:numel(Dirs)

        if ~isfolder(Dirs{k})

            [Ok, Msg] = mkdir(Dirs{k});

            if ~Ok

                error( ...
                    'Resilience:RunExperiment:WorkspaceSetupFailed', ...
                    'Cannot create "%s": %s', Dirs{k}, Msg);

            end

        end

    end

    Packages = {'+config', '+coordinates', '+dynamics', ...
        '+flightscenario', '+groundtruthtelemetry', '+noisemodels', ...
        '+preprocessing', '+sensormodels', '+sensorsimulation'};

    for k = 1:numel(Packages)

        Link = fullfile(WSRoot, Packages{k});

        if isfolder(Link)

            continue

        end

        Target = fullfile(ProjectRoot, Packages{k});

        if ~isfolder(Target)

            error( ...
                'Resilience:RunExperiment:WorkspaceSetupFailed', ...
                'Frozen package "%s" not found at "%s".', ...
                Packages{k}, Target);

        end

        Cmd = sprintf('cmd /c mklink /J "%s" "%s"', Link, Target);
        [Status, Msg] = system(Cmd);

        if Status ~= 0

            error( ...
                'Resilience:RunExperiment:WorkspaceSetupFailed', ...
                'Junction creation failed for "%s": %s', ...
                Packages{k}, Msg);

        end

    end

end

function relocatePreprocessOutput(ProjectRoot, WSRoot, RunID, ...
    PreprocessID)
%RELOCATEPREPROCESSOUTPUT Keep preprocessing output inside the workspace.
%
%   Depending on MATLAB's junction path resolution the existing
%   preprocessing writer may place its output in the workspace (desired)
%   or in the real production tree (the established validation-lab
%   pattern relocates it). This defensive step enforces that nothing new
%   remains in the protected production tree.

    Src = fullfile(ProjectRoot, 'production', 'Preprocessed', ...
        RunID, PreprocessID);
    DstDir = fullfile(WSRoot, 'production', 'Preprocessed', RunID);
    Dst = fullfile(DstDir, PreprocessID);

    if isfolder(Src) && ~isfolder(Dst)

        if ~isfolder(DstDir)

            mkdir(DstDir);

        end

        movefile(Src, Dst);

    end

end

function Availability = extractAvailability(Data)
%EXTRACTAVAILABILITY GNSS availability series from preprocessed data.

    Availability = [];

    if isstruct(Data) && isfield(Data, 'NativeRate') && ...
            isfield(Data.NativeRate, 'GNSS')

        S = Data.NativeRate.GNSS;

        if isfield(S, 'Time_s') && isfield(S, 'Available')

            Availability = struct('Time_s', S.Time_s(:), ...
                'Available', logical(S.Available(:)));

        end

    end

end

function Results = loadResults(OutputDirectory)
%LOADRESULTS Load EstimationResults.mat (variable resolved by inspection).

    Results = [];
    MatFile = fullfile(OutputDirectory, 'EstimationResults.mat');

    if ~isfile(MatFile)

        error( ...
            'Resilience:RunExperiment:ResultsMissing', ...
            'Estimation results not found: "%s".', MatFile);

    end

    Contents = whos('-file', MatFile);
    Name = '';

    for k = 1:numel(Contents)

        if strcmp(Contents(k).name, 'EstimationResults')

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

        error( ...
            'Resilience:RunExperiment:ResultsMalformed', ...
            'No scalar struct variable in "%s".', MatFile);

    end

    Loaded = load(MatFile, Name);
    Results = Loaded.(Name);

end

function StreamTimes = readStreamTimes(RunDir)
%READSTREAMTIMES Measurement time vectors of the source (CSVs).

    SensorDir = fullfile(RunDir, 'RealisticSensorTelemetry');
    StreamTimes = struct();
    StreamTimes.GNSS = readCsvTimeColumn( ...
        fullfile(SensorDir, 'GNSS.csv'));
    StreamTimes.IMU = readCsvTimeColumn( ...
        fullfile(SensorDir, 'IMU.csv'));
    StreamTimes.Magnetometer = readCsvTimeColumn( ...
        fullfile(SensorDir, 'Magnetometer.csv'));

end

function Times = readCsvTimeColumn(Path)
%READCSVTIMECOLUMN First column (Time_s) of one telemetry CSV.

    if ~isfile(Path)

        error( ...
            'Resilience:RunExperiment:SourceTelemetryMissing', ...
            'Telemetry CSV missing: "%s".', Path);

    end

    FID = fopen(Path, 'r');
    HeaderLine = strrep(fgetl(FID), sprintf('\r'), '');
    fclose(FID);
    Names = strsplit(HeaderLine, ',');

    if ~strcmp(Names{1}, 'Time_s')

        error( ...
            'Resilience:RunExperiment:UnexpectedSchema', ...
            'CSV "%s" does not start with Time_s.', Path);

    end

    Data = readmatrix(Path, 'NumHeaderLines', 1);
    Times = Data(:, 1);

end

function [Times, Data, Names] = readCsvFull(Path)
%READCSVFULL Full numeric CSV with header names.

    FID = fopen(Path, 'r');
    HeaderLine = strrep(fgetl(FID), sprintf('\r'), '');
    fclose(FID);
    Names = strsplit(HeaderLine, ',');
    Data = readmatrix(Path, 'NumHeaderLines', 1);
    Times = Data(:, 1);

end

function View = branchManifestView(BranchRecords)
%BRANCHMANIFESTVIEW Compact per-branch manifest entries.

    View = struct( ...
        'BranchID', {}, 'Role', {}, 'Status', {}, ...
        'RunID', {}, 'PreprocessID', {}, 'EstimationID', {}, ...
        'BranchSourceDirectory', {}, ...
        'ErrorIdentifier', {}, 'ErrorMessage', {}, 'Notes', {});

    for k = 1:numel(BranchRecords)

        R = BranchRecords(k);
        V = struct( ...
            'BranchID', R.BranchID, ...
            'Role', R.Role, ...
            'Status', R.Status, ...
            'RunID', stringOrEmpty(R, 'RunID'), ...
            'PreprocessID', stringOrEmpty(R, 'PreprocessID'), ...
            'EstimationID', stringOrEmpty(R, 'EstimationID'), ...
            'BranchSourceDirectory', ...
            stringOrEmpty(R, 'BranchSourceDirectory'), ...
            'ErrorIdentifier', R.ErrorIdentifier, ...
            'ErrorMessage', R.ErrorMessage, ...
            'Notes', {R.Notes});

        if isempty(View)

            View = V;

        else

            View(end + 1) = V; %#ok<AGROW>

        end

    end

end

function V = stringOrEmpty(S, Name)
%STRINGOREMPTY Safe string field read.

    V = '';

    if isfield(S, Name) && ~isempty(S.(Name))

        V = char(S.(Name));

    end

end

function Status = overallStatus(BranchRecords, PlannedCount)
%OVERALLSTATUS Experiment-level status from branch outcomes.
%
%   COMPLETED is reported only when EVERY planned branch has finished
%   successfully; an in-progress experiment reads 'RUNNING' (never a
%   premature 'COMPLETED' on a partial record set).

    if nargin < 2

        PlannedCount = numel(BranchRecords);

    end

    if isempty(BranchRecords)

        Status = 'FAILED';
        return

    end

    Ok = 0;

    for k = 1:numel(BranchRecords)

        if strcmp(BranchRecords(k).Status, 'SUCCESS')

            Ok = Ok + 1;

        end

    end

    if Ok == numel(BranchRecords) && numel(BranchRecords) < PlannedCount

        Status = 'RUNNING';

    elseif Ok == numel(BranchRecords)

        Status = 'COMPLETED';

    elseif Ok > 0

        Status = 'PARTIAL';

    else

        Status = 'FAILED';

    end

end

function Records = sliceAnalyses(BranchRecords, EstName)
%SLICEANALYSES Per-estimator view for the comparison stage.

    Records = struct( ...
        'BranchID', {}, 'Role', {}, 'Status', {}, 'Analysis', {});

    for k = 1:numel(BranchRecords)

        R = BranchRecords(k);
        S = struct('BranchID', R.BranchID, 'Role', R.Role, ...
            'Status', R.Status, 'Analysis', []);

        if strcmp(R.Status, 'SUCCESS') && isfield(R, 'Analyses') && ...
                isfield(R.Analyses, EstName)

            S.Analysis = R.Analyses.(EstName);

        elseif strcmp(R.Status, 'SUCCESS')

            S.Status = 'FAILED';
            S.Analysis = [];

        end

        if isempty(Records)

            Records = S;

        else

            Records(end + 1) = S; %#ok<AGROW>

        end

    end

end

function View = comparisonManifestView(Comparisons)
%COMPARISONMANIFESTVIEW Compact comparison summary for the manifest.

    View = struct();

    Names = fieldnames(Comparisons);

    for k = 1:numel(Names)

        C = Comparisons.(Names{k});
        Entry = struct();
        Entry.Notes = C.Notes;
        Entry.FailedBranches = C.FailedBranches;
        Entry.PairCount = numel(C.Pairs);
        View.(Names{k}) = Entry;

    end

end

function Rev = gitRevision(ProjectRoot)
%GITREVISION Current source revision (local; no remote operations).

    Rev = 'unknown';

    try

        [Status, Out] = system(sprintf( ...
            'git -C "%s" rev-parse HEAD', ProjectRoot));

        if Status == 0

            Rev = strtrim(Out);

        end

    catch

    end

end

function Changed = unmaskLegacyWindow(GnssFile, Window)
%UNMASKLEGACYWINDOW Restore availability of documented unmasked values.
%
%   Legacy Scenario 6 realized its outage by masking the Available flag
%   at generation time while recording the measurement values. For the
%   matched GNSS-aided reference of such a source the design document
%   sanctions using those documented unmasked measurements. Values are
%   never fabricated: the flag is restored only where the recorded
%   values are finite, and the step is labeled in the branch record.

    Changed = false;

    if isempty(Window) || ~isfile(GnssFile)

        return

    end

    [Times, Data, Names] = readCsvFull(GnssFile);
    Mask = (Times >= Window(1) - 1e-9) & (Times <= Window(2) + 1e-9);

    if ~any(Mask)

        return

    end

    ValueCols = find(~ismember(Names, {'Time_s', 'Available'}));
    FiniteRows = all(isfinite(Data(Mask, ValueCols)), 2);
    Restore = find(Mask);
    Restore = Restore(FiniteRows);

    if isempty(Restore)

        return

    end

    AvailCol = find(strcmp(Names, 'Available'), 1);
    Data(Restore, AvailCol) = 1;

    Stream = struct('Path', GnssFile, 'Names', {Names}, 'Data', Data);

    writeCsvLocal(GnssFile, Stream);
    Changed = true;

end

function writeCsvLocal(Path, Stream)
%WRITECSVLOCAL Write one numeric CSV back with its original header.

    FID = fopen(Path, 'w');

    if FID < 0

        error( ...
            'Resilience:RunExperiment:WriteFailed', ...
            'Cannot write "%s".', Path);

    end

    fprintf(FID, '%s\n', strjoin(Stream.Names, ','));

    for r = 1:size(Stream.Data, 1)

        for c = 1:size(Stream.Data, 2)

            if c > 1

                fprintf(FID, ',');

            end

            fprintf(FID, '%.17g', Stream.Data(r, c));

        end

        fprintf(FID, '\n');

    end

    fclose(FID);

end

function Manifest = buildManifest(Config, ExperimentID, ExperimentDir, ...
    SourceInfo, ProjectRoot) %#ok<INUSL>
%BUILDMANIFEST Experiment manifest skeleton (design section 14).

    Manifest = struct();
    Manifest.SchemaVersion = '1.0';
    Manifest.ImplementationProvenance = implementationProvenance(ProjectRoot);
    Manifest.ExperimentID = ExperimentID;
    Manifest.ExperimentDirectory = ExperimentDir;
    Manifest.CreatedAt = char(datetime('now'));
    Manifest.Status = 'RUNNING';
    Manifest.Configuration = Config;
    Manifest.Source = struct( ...
        'Mode', SourceInfo.Mode, ...
        'RunID', SourceInfo.RunID, ...
        'RunDirectory', SourceInfo.RunDirectory, ...
        'ScenarioName', SourceInfo.ScenarioName, ...
        'StartTime_s', SourceInfo.StartTime_s, ...
        'EndTime_s', SourceInfo.EndTime_s, ...
        'LegacyGPSOutage_s', SourceInfo.LegacyGPSOutage_s, ...
        'Lineage', SourceInfo.Lineage);
    Manifest.EstimatorSelection = Config.Estimators;
    Manifest.EstimatorSelectionNote = [ ...
        'Selected estimators are executed via the authorized ', ...
        'Options.EstimatorSelection seam (single selection = single ', ...
        'chain). Analysis and reporting cover the selected estimator(s).'];
    Manifest.RequestedEvents = Config.Events;
    Manifest.SeedProvenance = struct( ...
        'SourceNoiseSeed', Config.Source.NoiseSeed, ...
        'FaultSeedDerivation', [ ...
        'FaultSeed(k) = mod(TrialSeed*1009 + k*7919, 2^31-1) in ', ...
        'double arithmetic; independent RandStream(''mt19937ar'', ', ...
        'Seed) per stochastic fault realization.'], ...
        'PresetProvenance', 'ResilienceConfig.Presets (derived from +noisemodels/SensorNoiseConfig.m)');
    Manifest.Warnings = {};
    Manifest.Branches = struct([]);

end

function V = getSub(S, Name)
%GETSUB Safe field access (returns [] when absent).

    V = [];

    if isstruct(S) && isfield(S, Name)

        V = S.(Name);

    end

end

function writeBranchAnalysis(ExperimentDir, Rec)
%WRITEBRANCHANALYSIS Atomically persist one branch's full analyses.
%
%   File: <ExperimentDir>/Analyses_<BranchID>.json (schema 1.0).
%   Contains the complete per-estimator analysis structs (window
%   metrics, recovery records, mode time statistics, first/last
%   accepted GNSS, comparisons) exactly as produced by AnalyzeBranch.

    Payload = struct();
    Payload.SchemaVersion = '1.0';
    Payload.BranchID = Rec.BranchID;
    Payload.Role = Rec.Role;
    Payload.Status = Rec.Status;
    Payload.RunID = Rec.RunID;
    Payload.PreprocessID = Rec.PreprocessID;
    Payload.EstimationID = Rec.EstimationID;
    Payload.EstimatorSelection = Rec.EstimatorSelection;
    Payload.Analyses = Rec.Analyses;

    File = fullfile(ExperimentDir, ...
        ['Analyses_' Rec.BranchID '.json']);
    TempFile = fullfile(ExperimentDir, ...
        ['Analyses_' Rec.BranchID '_tmp_' char(datetime('now', ...
        'Format', 'yyyyMMdd_HHmmss_SSS')) '.json']);

    Text = jsonencode(Payload, 'PrettyPrint', true, ...
        'ConvertInfAndNaN', true);
    Fid = fopen(TempFile, 'w', 'n', 'UTF-8');

    if Fid < 0

        error( ...
            'Resilience:RunExperiment:AnalysisWriteFailed', ...
            'Cannot open "%s" for writing.', TempFile);

    end

    Cleaner = onCleanup(@() fclose(Fid));
    fwrite(Fid, Text, 'char');
    clear Cleaner;

    [Ok, Msg] = movefile(TempFile, File, 'f');

    if ~Ok

        error( ...
            'Resilience:RunExperiment:AnalysisPublishFailed', ...
            'Cannot publish "%s": %s', File, Msg);

    end

end

function Root = localWorkspaceRoot()
%LOCALWORKSPACEROOT Local (non-cloud) root for branch workspaces.

    Root = getenv('MAJOR_WORKSPACE_ROOT');

    if isempty(Root)

        Root = getenv('TMPDIR');

    end

    if isempty(Root)

        Root = tempdir;

    end

    Root = fullfile(Root, 'MAJOR_ResilienceWorkspaces');

    if ~isfolder(Root)

        [Ok, Msg] = mkdir(Root);

        if ~Ok

            error( ...
                'Resilience:RunExperiment:WorkspaceRootFailed', ...
                'Cannot create workspace root "%s": %s', Root, Msg);

        end

    end

end


function P = implementationProvenance(ProjectRoot)
%IMPLEMENTATIONPROVENANCE Git and MATLAB provenance captured at execution.
%   Best-effort: records Git HEAD, branch, working-tree modification
%   status and the MATLAB release at the time the experiment runs. Never
%   raises: missing Git yields 'Unavailable'. Historical experiments are
%   never retroactively attributed to revisions.

    P = struct( ...
        'GitHead', 'Unavailable', ...
        'GitBranch', 'Unavailable', ...
        'GitDirty', 'Unavailable', ...
        'MATLABRelease', version('-release'), ...
        'CapturedAt', char(datetime('now')));

    try

        [St, Out] = system(sprintf('git -C "%s" rev-parse HEAD', ...
            ProjectRoot));

        if St == 0

            P.GitHead = strtrim(Out);

        end

        [St, Out] = system(sprintf( ...
            'git -C "%s" rev-parse --abbrev-ref HEAD', ProjectRoot));

        if St == 0

            P.GitBranch = strtrim(Out);

        end

        [St, Out] = system(sprintf('git -C "%s" status --porcelain', ...
            ProjectRoot));

        if St == 0

            P.GitDirty = ~isempty(strtrim(Out));

        end

    catch

        % Provenance is informational; never fail the experiment.

    end

end
