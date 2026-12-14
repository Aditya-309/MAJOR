# BLOCK 11 — GPS-Denied Navigation and Adaptive Robustness Analysis

*(Knowledge document. Facts verified against source at implementation
time; acceptance evidence lives in
`production/Preprocessed/TestArtifacts/Block11_20261213/`.)*

## Purpose

Block 11 characterizes navigation under GNSS degradation using the
EXISTING estimators: matched experiment branches (GNSS-aided reference /
IMU+magnetometer / IMU-only) over one shared physical flight, with
causal navigation-mode diagnostics, recovery analysis, comparative
resilience metrics, Monte Carlo statistics and a dedicated MATLAB
graphical laboratory. A physically explainable navigation error is a
valid scientific result; nothing is retuned to make navigation look
successful.

## Package and entry points (NEW: `+resilience/`, 18 files)

| File | Responsibility |
|---|---|
| `RunNavigationResilience.m` | Public launcher (programmatic / GUI / load) |
| `ResilienceConfig.m` | Experiment config (schema 1.0) + preset catalog |
| `ValidateExperimentConfig.m` | Shared validator (GUI + programmatic) |
| `BuildEventSchedule.m` | Event realization plan on actual sample grids |
| `PrepareBranchSource.m` | Immutable-source copy + measurement degradation |
| `RunExperiment.m` | Experiment controller (matched branch orchestration) |
| `MonitorNavigationModes.m` | Causal NORMAL/DEGRADED/DENIED/RECOVERING modes |
| `AnalyzeRecovery.m` | Recovery events + operational/accuracy outcomes |
| `AnalyzeBranch.m` | Windowed error/drift/uncertainty/health analysis |
| `CompareBranches.m` | Matched comparisons + evidence-linked explanations |
| `RunResilienceMonteCarlo.m` | Multi-seed independent-trial statistics |
| `SaveExperiment.m` / `LoadExperiment.m` | Atomic persistence / read-only reload |
| `ExportBlock12Handoff.m` / `GetResilienceExport.m` | Block 12 read-only contract |
| `ResiliencePlots.m` | Static figures |
| `ResilienceGUI.m` | Graphical laboratory (uifigure, 3 tabs) |
| `RunResilienceTests.m` | T01–T14 acceptance harness |

## Reuse trace (no new estimators, filters, sensors or metric engines)

| Capability | Classification | Owner |
|---|---|---|
| Flight generation | REUSE | `RunFullPipeline` ('GenerateOnly') |
| Registered replay | REUSE | `preprocessing.InspectRun` |
| Preprocessing | REUSE | `preprocessing.PreprocessRun` (Options.RunDirectory + ApproveUnregistered; the established validation-lab branch-copy pattern) |
| Estimation | REUSE | `estimation.RunStateReconstruction` (ProjectRootOverride + OutputRoot; 15-state EKF+UKF, consider channel untouched) |
| Measurement eligibility | REUSE | `estimation.BuildMeasurementTimeline` (per-type non-finite contract) |
| Per-row error/NEES series | REUSE | exported `EstimationResults.Evaluation.Forward<EKF|UKF>` (produced by the sanctioned evaluator) |
| Innovation acceptance | REUSE | `Results.Diagnostics.Innovations.<Filter>` (Outcome labels) |
| NIS per type | REUSE | `estimation.CalculateNISPerType` |
| Fault presets | EXTEND (values only) | `+noisemodels/SensorNoiseConfig` documented parameters |
| Degradation realization | NEW | measurement-level, on run-folder copies |
| Mode/recovery/comparison/persistence/GUI/MC | NEW | `+resilience` |

## Key semantics (frozen during implementation)

- **Branch isolation**: each branch gets a copy of the run folder
  (`<workspace>/Branches/<BranchID>/Source/<RunID>`); the registered
  source stays byte-identical. The copy's `RealisticSensorTelemetry.mat`
  is deleted so a malformed rewritten CSV can never silently fall back
  to pristine measurements. Workspace = validation-lab pattern: NTFS
  junctions of the nine frozen packages; preprocessing resolves through
  the junction (probe-verified) so no protected tree is written.
- **Event boundaries**: ordinary windows half-open `[start, end)`;
  `End_s = Inf` = until flight end, final eligible sample included;
  legacy Scenario 6 outage stays inclusive `[60, 240] s`. Overlapping
  same-channel-group events rejected; adjacent allowed; simultaneous
  different-sensor faults compose deterministically.
- **Complete GNSS loss / intermittent**: `Available` flag on the GNSS
  CSV (same pattern as `ApplyScenarioSensorEvents`); periodic on/off or
  seeded per-sample dropout (deterministic fault streams:
  `FaultSeed(k) = mod(TrialSeed*1009 + k*7919, 2^31-1)`).
- **Partial GNSS loss** (position-only / velocity-only): denied channel
  group set to **NaN** (not-measured, never zero-filled) and the branch
  runs with per-type eligibility measurement policy
  (`RequiredFlagsTrue = {'Available','RowValid'}`) so the EXISTING
  per-type non-finite eligibility in `BuildMeasurementTimeline`
  preserves the surviving group. Recorded per branch.
- **IMU-only branch**: magnetometer **availability loss** (approved
  event vocabulary) synthesized over the intervals where GNSS is fully
  unavailable — experiment policy, explicitly NOT FDIR isolation;
  `Magnetometer.EnableUpdates` stays on in ALL branches (common aiding
  settings), so before/after behavior is identical across branches.
- **Corruption / IMU / mag degradation**: additive (or multiplicative for
  scale factors) on the realistic CSV values with explicit SI units
  (mag CSV stores µT; canonical magnitudes are T); values remain subject
  to the existing quality checks and innovation gating.
- **Legacy S6 replay**: the reference branch uses the documented
  UNMASKED measurement values of the baked outage (values were recorded
  at generation; only the availability flag was masked) and is labeled
  as such; degraded branches keep the baked outage (legacy semantics
  preserved). If the unmasked values are absent, the matched reference
  is reported unavailable, never claimed.
- **Initialization rule**: GNSS-denying events overlapping the
  initialization window are rejected clearly (existing
  'FirstEligibleGNSSFix' policy cannot initialize without GNSS).
- **Modes** are causal descriptive diagnostics (eligibility + accepted
  updates + health outcomes only; no fault schedule, no truth); DENIED
  > DEGRADED > RECOVERING > NORMAL precedence; cadence-aware loss
  detection (expected GNSS samples, never IMU ticks).
- **Recovery** records: scheduled start/end (evaluation-side), actual
  loss, last accepted correction, availability/eligibility restoration,
  first accepted correction, sustained operational (dwell + min
  accepted updates) and sustained accuracy (truth-based, evaluator
  only) with outcomes Sustained/Interrupted/NeverAccepted/
  NotObservableFlightEnd/NoObservedLoss/NotAssessed. Unset criteria are
  reported 'NotAssessed' — no default threshold invented.
- **Truth isolation**: ground truth is consumed ONLY by the existing
  Block 10 evaluation stage and by the read-only Block 12 handoff
  reader; operational code paths never read it (T08 static scan).
- **Estimator selection (F03)**: the shared entry point computes both
  chains; analysis/reporting covers the selected estimators. NO
  single-chain execution is claimed (a true selector needs a minimal,
  backward-compatible seam in `+estimation/RunStateReconstruction` and
  requires explicit authorization — not implemented).

## Limitations (Block 11 specific)

- Flat-Earth model envelope (≤300 s, low speed) bounds absolute claims;
  out-of-envelope runs are labeled, not revalidated.
- Sequential NEES/NIS samples are temporally correlated: reported values
  are descriptive; formal consistency uses the fixed-time
  independent-ensemble ANEES across MC trials only.
- Parallel MC execution is optional with automatic serial fallback;
  nested parallelism is avoided (the estimator already parallelizes its
  chains internally).
- No checkpoint restart / exact simulation restart: the existing
  estimator does not export filter/health internal state; the Block 12
  handoff is references + schema + reader.
- GUI smoke tests run headless (`uifigure` construction, shared
  validator/controller callbacks); interactive rendering was not
  visually verified.

## Experiment persistence

`production/Resilience/<ExperimentID>/` (additive; nothing in protected
trees is modified):
`ExperimentManifest.json` (atomic write; schema 1.0; branch statuses
including failures, lineage, seeds, realized events, software revision),
`Workspace/` (per-branch source copies + existing-pipeline outputs),
`Figures/`, `Block12Export/<timestamp>/` (HandoffManifest +
HandoffSchema). MC: `production/Resilience/<MCID>/` with `MCSummary.csv`
and per-trial experiment directories.

## Acceptance

T01–T14 all executed against real MATLAB/JSBSim runs and all PASS.
Evidence: `production/Preprocessed/TestArtifacts/Block11_20261213/`
(per-stage `acceptance_*.txt` logs + `protected_baseline_sha256.json`).

| Test | Result | Verified facts (from execution) |
|---|---|---|
| T01 legacy regression | PASS | `RunFullPipeline('PreprocessAndEstimate')` unchanged path produced `...__PP_20261213_211728_01` / `...__ES_20261213_212730_01` |
| T02 event boundaries | PASS (6) | half-open windows, until-flight-end inclusive, seeded dropout reproducible, periodic off-phase realization (regression) |
| T03 invalid config | PASS (8) | overlap/adjacency/duration/range/init/partial/intermittent/recovery rules reject clearly |
| T04 complete loss | PASS (4) | zero applied GNSS updates in both outages ([16,24], [25,37] s); valid propagation after |
| T05 partial/intermittent/corrupt | PASS (4) | velocity ineligible + position eligible in partial window; 90 of 815 samples dropped intermittently; corruption hits values not availability; gating records intact |
| T06 aiding comparison | PASS (4) | all matched branches executed; IMU-only mag availability removed on 1450 samples (denial windows only); IMU+mag retains all 4067; single shared source run (matched truth/noise) |
| T07 recovery | PASS (9) | per-event records with exact loss/last-accepted/first-accepted times; InterruptedRecovery / NoObservedLoss / NotObservableFlightEnd distinct; accuracy NotAssessed (no criterion supplied) |
| T08 causality scan | PASS (7) | no ground-truth reads and no fault-schedule consumption in operational code (string/comment-aware scan); prefix invariance NOT RUN (documented) |
| T09 metrics fixtures | PASS (3) | window entry/last/peak/RMSE/growth verified against known synthetic errors |
| T10 Monte Carlo | PASS (5) | 2 independent generated trials (seeds 11/22), failures-retained machinery, denominators, fixed-time ANEES Assessed with chi² bands; parallel path NOT RUN (serial fallback) |
| T11 persistence | PASS (5) | atomic manifest reload, software revision, branch statuses, source unchanged, failed-attempt retention |
| T12 GUI smoke | PASS (4) | uifigure construction, shared validator/controller callbacks (headless) |
| T13 Block 12 contract | PASS (8) | timestamped truth/forward states/covariance/schedule/modes/acceptance readable via `GetResilienceExport`; schema present; no playback/branching |
| T14 protection | PASS | 160/161 protected files hash-identical to the pre-implementation baseline; sole drift = sanctioned insert-only `RunRegistry.json` growth (48 insertions, 0 deletions) from registered generation during acceptance |

Superseded development attempts (two aborted, one pre-fix) are retained
under `production/Resilience/` with honest FAILED/PARTIAL statuses and
exact defect notes — no success is claimed for them.

## Closure (2026-12-13 review items)

**F03 estimator selection — IMPLEMENTED and runtime-tested.**
`Options.EstimatorSelection` on `estimation.RunStateReconstruction`
(''/'Both' = both chains, historical behavior unchanged; 'EKF'/
'UKF' = actual single-chain execution). Unselected chain recorded
`Status='NotExecuted'` end-to-end (series, evaluation, diagnostics).
Verified (acceptance_f03 log): EKF-only 7732 steps / UKF 0, UKF-only
mirrored, combined both, and each single chain **bit-for-bit equal**
to its combined counterpart (state/cov diff exactly 0).
Authorized protected-source changes (record:
`production/Preprocessed/TestArtifacts/Block11_20261213/authorized_changes_20261213.json`;
original baseline preserved):

| File | Change |
|---|---|
| `RunStateReconstruction.m` | selection seam; schema-derived `NotExecuted` placeholders; `P0` pass-through fix (restores parallel-chain scheduling); `Result.Forward/Smoothed/Evaluation` returned additively |
| `CalculateEstimationMetrics.m` | 0-step guard: `Status='NotExecuted'`, NaN summaries (valid inputs unchanged) |
| `EvaluateAgainstGroundTruth.m` | `Evaluated` stamped only when computed; four-way comparison requires both chains smoothed |

**T08 prefix invariance — VERIFIED.** Post-cutoff-only corruption;
pre-cutoff forward states/covariance **bitwise identical** (0 diff over
4500 rows, EKF and UKF) and causal modes identical (EXP_20261213_222200).
Preprocessing and initialization run on the full measurement set in both
branches and showed no pre-cutoff divergence.

**Parallel MC — VERIFIED (serial vs parallel, identical seeds):** both
runs COMPLETED, results bit-for-bit equal (state/cov diff 0),
denominators conserved; `ParallelExecuted` recorded in the MC manifest.

**GUI — verified headless** via the public entry
(`resilience.RunNavigationResilience('gui')` / `resilience.ResilienceGUI`):
configuration workflow, event table, estimator selection, results view
and saved-experiment loading all exercise the shared validator and
controller. Visual rendering NOT verified in batch; manual command:
`matlab -batch "resilience.RunNavigationResilience('gui')"` (or call
interactively). No playback/timestamp/Block 12 features added.

**Scenario support:** all 7 selectors resolve and validate
(configuration-path tested 1–7); runtime experiment evidence exists for
scenarios 1 (MC generation) and 7 (registered replay). Scenarios 2–6 are
configuration-verified only.

**Open item (authorization pending):** the single-chain **export/report**
path needs a 4-line summary guard in `BuildEstimationReport.m` (it indexes
`Time_s(1)/Time_s(end)/CovDiag(end,:)` on the not-executed chain).
Execution/evaluation/analysis for single-chain runs are verified without
export; persistence of single-chain runs through the shared report
awaits that guard.

## Final Completion Authorization round (2026-12-13/14)

**TASK 1 — F03 COMPLETE (11/11 full-path checks).** The authorized
`BuildEstimationReport.m` summary guard (`forwardSummary()` local:
zero-step chain summarized `Status='NotExecuted'`, NaN time range/sigma,
zero predicts; executed chains byte-identical to the historical inline
construction) closed the single-chain export path (the open item above is
resolved). Verified end-to-end (`acceptance_f03_20261214_011254.txt`):
actual EKF-only 7732 steps/UKF 0, UKF-only mirrored, unselected chain
`NotExecuted` in exported results + report, report persistence/reload via
`GetEstimationReport`, default combined unchanged, each single chain
bit-for-bit equal to its combined counterpart, single-estimator
resilience run COMPLETED and Block 12 export returns EKF series with UKF
`NotExecuted`. The resilience controller now passes `Config.Estimators`
through `Options.EstimatorSelection` (`RunExperiment`).
Authorized protected-source record (4 files, baseline preserved):
`authorized_changes_20261213.json` (schema 1.1) —
`RunStateReconstruction.m` (65c243ac3a36→24f08348ce4a),
`CalculateEstimationMetrics.m` (93875d7fc5d0→0e6918906db9),
`EvaluateAgainstGroundTruth.m` (4697f8ec9334→6b9ffea89736),
`BuildEstimationReport.m` (50dab652069a→60aa5c616175).
T14 final: 161 protected files, all deviations recorded.

**TASK 2 — GUI corrected and visually inspected.** `ResilienceGUI.m`
rewritten around nested `uigridlayout` containers with explicit
row/column assignments: 5 numbered Configuration sections (flight/source,
estimator/execution, degradation events, monitoring/recovery, execution/
saved experiments), event table with Type/Preset dropdown columns,
Add/Remove event buttons, a dedicated "Params JSON for selected row"
editor (full JSON visible and editable), integer `%d` seed display,
valid defaults (EKF checked), source-mode and execution enable/disable
rules, separate experiment-ID load field. Results/Diagnostics tabs
inspected and kept. Structural + callback tests 10/10
(`acceptance_gui3_*`): nested grids, 16 controls explicitly assigned,
flexible table row, dropdown columns, Add/Remove round-trip, integer
seed, enable/disable rules, shared-validator round-trip. **Actual
visual inspection performed** via desktop screenshots (two rounds;
fixed: truncated accuracy label, Params column width, parameter
editing) — remaining known cosmetic: very long Params JSON truncates
inside the table cell (full text editable in the row editor). Note:
MATLAB `-batch` never renders uifigure layouts, so pixel geometry is
not measurable in batch (documented in the test).

## Manual acceptance corrections (2026-12-14)

User manual testing (EXP_20261214_080714 success; EXP_20261214_072536 IMU
"Unknown corruption kind Noise" failure) drove six corrections, all
closed and runtime-tested: kind-vocabulary unification
(`normalizeSensorFaultKind`), GUI usability (defaults, remove-selected,
edit commit, bounds validation, prominent errors, status vocabulary,
run lock), completed Results and Diagnostics tabs
(`ExperimentResultsView` / `ExperimentDiagnosticsView`, saved-experiment
load populates both without rerun), and corrected numerical reporting
(component-wise velocity RMSE, explicit error landmarks, sigma
clarification: 2.095 m is the first post-correction state; pre-return
sigma ~52 m). Focused suites: KINDS 46/46, GUIDATA 20/20, NUMERIC 11/11,
GUIGEOM 10/10. See FINAL_IMPLEMENTATION_SUMMARY.md (archive).

## Final closure (2026-12-14)

Reporting corrections 6.1-6.5, RunFullPipeline integration (ops 8-13 +
estimator selection), selective archival, focused verification (CORR61
7/7, CORR62 5/5 + earlier KINDS 46/46, GUIDATA 20/20, NUMERIC 11/11,
GUIGEOM 10/10, T14 protection 161 files), documentation and GitHub
synchronization of main and robustness-candidate. Normal production
storage preserved (production/Resilience is the working home for user
experiments; archives hold development artifacts). Final status:
APPROVED - COMPLETED - FROZEN after independent review of this cycle.
