# Block 12 handoff (2026-12-14, after Block 11 freeze)

Final revision: `f96af905e48f64dc109b64358a076b5d62b46754` on both
`main` and `robustness-candidate` (verified via `git ls-remote`).

## Architecture through Block 11
- 11 MATLAB packages; Blocks 1-10 frozen; Block 11 = `+resilience`
  (GPS-denied navigation + adaptive robustness), frozen.
- Production estimator: 15-state EKF/UKF (bias states preserved).
  `Options.EstimatorSelection` (''/'Both'/'EKF'/'UKF') seam in
  estimation.RunStateReconstruction; unselected chains = NotExecuted.
- Launcher: RunFullPipeline.m operations 1-13 (8-13 = resilience GUI,
  browse/load experiments, Monte Carlo, project info, archive).

## Resilience public interfaces
resilience.RunExperiment(Cfg), ResilienceConfig(), ValidateExperimentConfig,
BuildEventSchedule, PrepareBranchSource, MonitorNavigationModes,
AnalyzeBranch, AnalyzeRecovery, RunResilienceMonteCarlo(Config),
RunNavigationResilience('gui'), LoadExperiment, SaveExperiment,
GetResilienceExport, ExperimentResultsView, ExperimentDiagnosticsView,
ResolveSourceBounds, normalizeSensorFaultKind.

## Block 12 integration data (from GetResilienceExport / Block12Export)
Timestamped ground truth, forward estimates + covariance histories
(15-state), measurement references (Type/Outcome/Time_s), fault
schedules (requested + realized windows), navigation mode timeline
(NORMAL/DEGRADED/DENIED/RECOVERING + evidence counters), measurement
acceptance, recovery records (availability/eligibility/first-accepted/
operational onset+confirmed/accuracy, NotAssessed where absent).

## Persistent artifact locations
- User experiments: production/Resilience (normal storage; never
  redirected). Source flights: production/Runs (RunRegistry.json).
- Development evidence: MAJOR_ARCHIVE/TestArtifacts/Block11_20261213,
  MAJOR_ARCHIVE/Resilience, MAJOR_ARCHIVE/Evidence/Block11,
  MAJOR_ARCHIVE/MigrationManifests/B11_Archive_20261214.json,
  MAJOR_ARCHIVE/ResilienceWorkspaces (durable branch-estimation copies;
  see WORKSPACE_PROVENANCE.json in each experiment).
- Recovery backup: MAJOR_ARCHIVE/SafetyBackups/B11_Closure_20261214_130343
  (+ non-OneDrive copy under AppData/Local/MAJOR_SafetyBackup).

## Known limitations for Block 12
- No exact filter-state restart in the Block 12 export; physical
  simulation branching is future work; flat-Earth model envelope
  (<=300 s, low speed); mag aiding not uniformly beneficial; correlated
  NEES/NIS samples are descriptive; scenarios 2-6 config-path only.
- JSBSim integration: generation is run-scoped (RunID directories);
  branch recomputation uses isolated workspaces (local-disk default).
- Dashboard is Block 13, not Block 12.
