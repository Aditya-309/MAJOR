# INTERFACES — public APIs and contracts

**Block 13:** run `VYOMAYAN` from MAJOR. `app=VYOMAYAN()` returns the existing or new window controller. `State()`, `History()` and `Help()` expose presentation state; `[rows,unbound]=app.Help()` audits rendered components. `Select(kind,id)` requires a unique catalog match. Ordinary users use Library, not controller methods. New publications require explicit confirmation. [Integration boundaries](BLOCK13_ARCHITECTURE.md).

`simulation.LabTiming(u,b,row)` is internal to the UI: row-based `Remaining`, `Field`, `Minimum`, `Maximum`, `Room` govern defaults, Compute availability and `LabControls` validation. `Manifest.Events` records requests; `Manifest.Realized` records observed times. No change to API command units or causal forecast selection.

`app=simulation.RunSimulationGUI()` exposes native controls plus Load, Play, Pause, Seek, Compute, Select, Current and Library. Start and slider snap to a single recorded time. `LabTiming` and `LabControls` share request limits. `LabLayout`, `LabScene` and `FlightView` are display-only: Follow uses a translated graphics group, not a new trajectory. Storage resolves through `simulation.Registry` (ID → readable folder; legacy UUID folders unchanged), `simulation.ExperimentName` derives `SIMnnn_*` labels, `simulation.ExperimentCatalog` writes the derived index files, `simulation.TrimInfo` reports verified initialization resets and `simulation.FileSHA256` is the standard raw-file hash. `RunBranch`/`CreateExperiment` accept an optional trailing provenance string. Read-only exports remain `MAJOR.Simulation/1.0`. See [correction tests](BLOCK12_CORRECTIONS.md) and [usability evidence](BLOCK12_USABILITY.md).

Block 12: `simulation.CreateExperiment(source,span,seed,provenance,corruption)` -> `simulation.RunBranch(parentID,events,selection,analysis)` -> `simulation.GetSimulationExport(id)`. Optional trailing arguments; use `simulation.Event` for deltas. `RunFullPipeline` adds `LaunchSimulationGUI` (14, returns App), `BrowseSimulationExperiments` (15, returns App and linked Library) and `LoadSimulationExperiment` (requires immutable `ExperimentID`, returns Experiment and ExperimentID, no recomputation). `ProjectInfo` adds SimulationRoot, SimulationWork, SimulationImports and SimulationArchive. Failed records are available through the registry only. See [Block 12](blocks/BLOCK_12.md).

## User-facing entry point

`RunFullPipeline.m` — the single launcher (interactive menu with 0–15 selections; programmatic `RunFullPipeline(Options)`). See [PROJECT_CONTEXT.md](PROJECT_CONTEXT.md) for the operation list and `RunFullPipeline.m:1-56` for the authoritative option/result contract. Result struct: `Operation, Status, RunID, PreprocessID, EstimationID, RunDirectory, EstimationDirectory, GenerationConfig, Validation, EventReport`; failures return `Status='Failed'` with `ErrorIdentifier/ErrorMessage` and are never reported as success.

## Block 9 public API (`+preprocessing`)

| Function | Contract |
|---|---|
| `PreprocessingConfig` / `ValidatePreprocessingConfig` | Pipeline configuration (timestamps, gaps, alignment, outlier policy) |
| `PreprocessRun(RunID, Config, Options)` | Full preprocessing for one run; `Options.ApproveUnregistered` (default false), `Options.RunDirectory` (synthetic/bench runs, never bypasses safety: basename must equal RunID, `WorkingRuns`/`FailedRuns` refused), `Options.TestFailureInjection` (test-only) |
| `SensorDataContracts()` | Canonical channel table: `CanonicalField, Unit, SourceUnit, ScaleToCanonical, IdealCsvField, RealisticCsvField, MatField, MatColumn` per stream; `Version`, `Streams`, `AuditFields`, `RateFallback_Hz` |
| `InspectRun`, `DiscoverRuns`, `ProjectPaths` | Run inspection/discovery (registry-aware) |

## Block 10 public API (`+estimation`)

Per `StateDefinition.m:53-55` the public API is: **`EstimationConfig`, `DiscoverRuns`, `InspectRun`, `RunStateReconstruction`, `GetEstimationReport`**. Everything else in `+estimation` is INTERNAL.

| Function | Contract |
|---|---|
| `EstimationConfig()` | 478-line authoritative estimator configuration (state, noise source bindings, gating, consider switches, evaluation, export) |
| `RunStateReconstruction(...)` | Drives EKF + UKF over a preprocessed revision (parallel chains via `parfeval`, `RunStateReconstruction.m:394-399`); returns Forward/Smoothing/evaluation + report artifacts |
| `GetEstimationReport(EstimationID[, OutputRoot])` | Strictly read-only decode of `EstimationReport.json`; EstimationID grammar `<RunID>__ES_<yyyymmdd_HHMMSS>_<nn>` |
| `DiscoverRuns` / `InspectRun` | Estimation-side run/preprocess revision discovery |

Internal but load-bearing (see [STATE_ESTIMATION.md](STATE_ESTIMATION.md)): `StateDefinition`, `InitializeState`, `StateTransitionModel(Jacobian)`, `MeasurementModel(Jacobian)`, `BuildMeasurementTimeline`, `BuildNoiseModels`, `CreateEKF`/`CreateUKF`, `RunFilter`, `RunSmoothing`, `Consider*`, `SensorHealthMonitor`, `MonitorUpdate`, `EvaluateAgainstGroundTruth`, `ExportEstimationResults`.

## Generation layer (`production/`)

`CreateProductionRun`, `GenerateProductionRun`, `ExecuteProductionRun`, `ApplyScenarioSensorEvents`, `WriteGroundTruthTelemetry`, `WriteIdealSensorTelemetry`, `WriteRunMetadata`, `FinalizeProductionRun`, `RegisterProductionRun`, `ValidateProductionRun`, `ProductionRunConfig`, `BuildGenerationConfig`. Shared invariants (from headers): never modify Blocks 1–8; registry (`RunRegistry.json`) is the source of run identity; `ApplyScenarioSensorEvents` is shared by both generation paths so interactive and programmatic runs have identical event semantics.

## ValidationLab API

`BuildValidationRun`, `GenerateAnalyticGroundTruth` (kinematic truth), `RunMonteCarlo(ScenarioName, NSamples, Seed0, Duration_s, ValRoot, EnableGNSSVelocityBiasStates, EnableGNSSBiasStates)` — seeds `Seed0+1..Seed0+NSamples`, full chain truth→sensors→preprocessing→estimation in an **external** `ValRoot`; production default estimator (both augmentation flags default false).

## Cross-cutting conventions (frozen)

SI units; WGS-84; local NED at run origin; body [X fwd, Y right, Z down]; ZYX Euler; quaternion `[w x y z]`; magnetic T; **200 Hz** ground truth; actual-dt ZOH IMU propagation. Error convention in the consider channel: `dx = x_true − x_nominal`, update `x ← x + K·ν` (`+estimation/InitializeConsider.m`).

## Extension points for Blocks 12–13 (do not implement here)

- `RunFullPipeline` explicit operations are the sanctioned integration surface for Block 12 what-if runs.
- `ApplyScenarioSensorEvents` is the pattern for new scenario-level sensor events (e.g. richer outages).
- `EstimationConfig.Consider` / `StateDefinition` flags are the documented places for estimator changes — production remains 15-state unless explicitly re-decided ([DECISIONS.md](DECISIONS.md) D-01).
- Block 12 playback data: `resilience.GetResilienceExport` (read-only timestamped series + schema), produced by `resilience.ExportBlock12Handoff`.

## Block 11 public API (`+resilience`, NEW)

Per `RunNavigationResilience.m`: **`RunNavigationResilience`, `ResilienceConfig`, `ValidateExperimentConfig`, `RunExperiment`, `RunResilienceMonteCarlo`, `LoadExperiment`, `GetResilienceExport`, `ResilienceGUI`**. Shared internals: `BuildEventSchedule`, `PrepareBranchSource`, `MonitorNavigationModes`, `AnalyzeRecovery`, `AnalyzeBranch`, `CompareBranches`, `SaveExperiment`, `ExportBlock12Handoff`, `ResiliencePlots`, `RunResilienceTests`. Experiment outputs: `production/Resilience/<ExperimentID>/` (atomic `ExperimentManifest.json`, per-branch workspaces, figures, Block12Export). Nothing in Blocks 1–10 is modified; branches run the existing preprocessing/estimation entry points on degraded run-folder copies.

## RunFullPipeline interface additions (2026-12-14)

New programmatic operations (existing 1-7 unchanged):
LaunchResilienceGUI, BrowseResilienceExperiments, LoadResilienceExperiment
(Options.ExperimentID/ExperimentDir), RunResilienceMonteCarlo
(Options.Config), RunResilienceExperiment (Options.Config,
non-interactive), ProjectInfo, OpenExperimentArchive. Estimator selection:
Options.EstimatorSelection (""/"Both" default combined; "EKF"/"UKF"
single chain) passed to estimation.RunStateReconstruction; unselected
chains report NotExecuted. Menu groups 8-13 + 0 Exit; dashboard is
Block 13 (not Block 12).
