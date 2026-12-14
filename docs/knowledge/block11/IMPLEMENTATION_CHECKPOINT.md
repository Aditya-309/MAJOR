# BLOCK 11 IMPLEMENTATION CHECKPOINT (compact, updated at milestones)

Session: 2026-12-13 (execution session, authorized consolidated cycle).
Baseline: `main @ 93ee26948340f7ed6222303080e4662cb1a52430`, dirty tree
preserved (ValidationLab/RunMonteCarlo.m modified, 2 deletions, untracked
AGENTS.md/docs.zip/docs/ - all pre-existing, untouched).

## Current phase
Stage 7 (integrated acceptance testing). Package implemented (18 files in
`+resilience/`), checkcode gate run (65 informational, 0 undefined refs).

## Completed
- Stage 1: skills loaded (asrte-pipeline, matlab), knowledge docs read,
  design docs read, integration signatures verified against source.
- Protected SHA-256 baseline recorded (161 files):
  `production/Preprocessed/TestArtifacts/Block11_20261213/protected_baseline_sha256.json`.
- Stage 2-6: `+resilience` package implemented:
  ResilienceConfig, ValidateExperimentConfig, BuildEventSchedule,
  PrepareBranchSource, RunExperiment, MonitorNavigationModes,
  AnalyzeRecovery, AnalyzeBranch, CompareBranches,
  RunResilienceMonteCarlo, SaveExperiment, LoadExperiment,
  ExportBlock12Handoff, GetResilienceExport, ResiliencePlots,
  ResilienceGUI, RunNavigationResilience, RunResilienceTests.

## Key engineering decisions (confirmed by source probes)
1. Partial GNSS loss realized WITHOUT protected changes: NaN channel
   group + per-type eligibility via the EXISTING non-finite contract in
   `+estimation/BuildMeasurementTimeline` (GNSS position/velocity events
   carry separate eligibility). Requires branch measurement policy
   RequiredFlagsTrue = {'Available','RowValid'} (recorded per branch).
   `ValidatePreprocessedRun` does not reject non-finite measurement
   values (verified).
2. Timed magnetometer denial realized as magnetometer AVAILABILITY LOSS
   (approved event vocabulary) on the measurement copy - experiment
   policy, NOT FDIR isolation; common aiding settings before/after.
3. Branch isolation via workspace junction root (validated-lab pattern):
   9 frozen package junctions; `which('preprocessing.PreprocessRun')`
   resolves through the junction (probe verified) so preprocessing
   writes stay in the workspace; defensive relocation covers the
   canonicalized case.
4. Estimator selection (F03): shared RunStateReconstruction computes both
   chains; analysis/reporting covers selected estimators; NO one-chain
   execution claimed (no protected seam without authorization).
5. S6 legacy replay: reference uses documented UNMASKED values (values
   recorded at generation, only availability masked), labeled; degraded
   branches keep the baked outage (legacy semantics preserved).
6. Initialization rule: GNSS-denying events overlapping the init window
   are rejected clearly (no supported causal init without first fix).

## Test status (FINAL)
- checkcode: informational messages only; 0 undefined references.
- Fast stage: 6/6 PASS (T02 6, T03 8, T08 7, T09 3, T12 4, T14-pre 1).
- MAIN stage: 7/7 PASS (T04 4, T05 4, T06 4, T07 9, T11 5, T13 8;
  fixture EXP_20261213_201726, all four matched branches SUCCESS with
  real PreprocessID/EstimationID each).
- MC stage: T10 PASS (5 checks; 2 independent trials seeds 11/22, 0
  failures; fixed-time ANEES Assessed; parallel path NOT RUN).
- Legacy stage: T01 PASS (4 checks; legacy PP/ES IDs allocated).
- Final protection: T14 PASS (160/161 hash-identical; sole drift =
  sanctioned insert-only RunRegistry.json growth, git numstat 48/0).
- OVERALL: T01-T14 executed, all PASS. NOT RUN (honestly): parallel MC
  execution, prefix invariance, interactive GUI rendering.

## Final state
- BLOCK_11.md acceptance table + SESSION_HANDOFF updated; knowledge map
  refreshed incrementally.
- Status: NOT APPROVED - awaiting independent review (never self-approve).
