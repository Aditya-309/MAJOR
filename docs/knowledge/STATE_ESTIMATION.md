# STATE_ESTIMATION — Block 10 deep map

Source of truth: `+estimation/` (50 files, 99 functions). Public API per `StateDefinition.m:53-55`: `EstimationConfig, DiscoverRuns, InspectRun, RunStateReconstruction, GetEstimationReport`.

## State vector (verified implementation)

`StateDefinition.m` — **approved production model = 15-state** (default flags false):

| Idx | State | Unit | Group |
|---|---|---|---|
| 1–3 | pN, pE, pD (NED position at run origin) | m | Position |
| 4–6 | vN, vE, vD | m/s | Velocity |
| 7–9 | roll, pitch, yaw (ZYX) | rad | Attitude |
| 10–12 | bax, bay, baz (accel bias, body) | m/s² | AccelBias |
| 13–15 | bgx, bgy, bgz (gyro bias, body) | rad/s | GyroBias |

Optional extensions exist and are **rejected in production** (`RunFullPipeline.m:30-32`): 18-state = +GNSS position GM bias states (bgn/bge/bgd, "realism change A1", 2026-11-21); 21-state = +GNSS velocity bias states (RC2, 2026-12-10; requires the 18-state flag — dimension map 15/18/21 kept unambiguous). ValidationLab may enable them explicitly; the launcher never does.

## Filter construction (shared EKF/UKF)

- `InitializeState.m` (870 lines): x0/P0 for both filters — leveling initialization (Jacobian/mapping helpers), navigation-origin anchoring, initial covariance incl. bias blocks; also consumes `+dynamics` gravity.
- `CreateEKF.m` / `CreateUKF.m`: toolbox `trackingEKF`/`trackingUKF` (R2024b), analytical `StateTransitionJacobian`, additive process/measurement noise, per-step Q(x,dt) swap, smoothing history sized to horizon. UKF: α=1e-3, β=2, κ=0 (recorded in report).
- `BuildNoiseModels.m`: Q/R construction — see [MATHEMATICS.md](MATHEMATICS.md).

## Forward filtering

`RunFilter.m` — causal event-timeline processing (rules verified in header):
1. Strict timeline order; no future data ever read.
2. Between events: propagate with held (ZOH) eligible IMU sample over **actual** dt; Q refreshed per predict.
3. Eligible measurements applied at their own timestamps via toolbox `correct`; innovation, innovation covariance and NIS recorded from `residual` **before** correction.
4. Magnetometer: attitude updates iff `Config.Magnetometer.EnableUpdates`, else diagnostic-only. **AirData always diagnostic-only.**
5. Validity policy (all must pass): Block 9 eligibility + flag policy, optional chi-square innovation gate, current estimate valid. **Every skipped update is recorded with its reason** — never silently dropped.
6. Euler pitch-singularity policy: warning event at warning threshold; at hard-stop threshold propagation halts and subsequent estimates are flagged invalid (state carried forward).

Measurement scheduling: `BuildMeasurementTimeline.m` (432 lines) merges streams into one chronological event timeline with per-row eligibility, flag resolution and reason aggregation (GNSS position/velocity, magnetometer; air data as diagnostics).

## Consider channel (non-estimated parameters)

See [MATHEMATICS.md](MATHEMATICS.md). Files: `InitializeConsider`, `ConsiderInitCrossCovariance`, `ConsiderPredict`, `ConsiderMeasurementUpdate`, `ConsiderPostUpdate`, `ProtectNullSpaceCovariance`, `ProtectVerticalConsiderCovariance`. Production robustness cycle corrections (2026-12-11): body→NED scale-factor injection fix (G_sf frame bug, FD 6.8e-9), init cross-covariance `Cov(dx_p,b)=−ρ·Var(b)`, toolbox-moment S.

## FDIR / robustness (robustness cycle C)

- `SensorHealthMonitor.m`: **truth-independent** (consumes only pre-gate normalized innovations). Per type (1 GNSS velocity, 2 GNSS position, 3 magnetometer, 4 air data): EWMA of NIS/DoF + one-sided CUSUM; states HEALTHY→DEGRADED→UNAVAILABLE with hysteresis + controlled recovery (RecoveryCount consecutive updates). Never isolates magnetometer as sole attitude reference (S5 divergence lesson).
- `ImuStatus` is **inferred** from mag-vs-GNSS-position status combination — an inference, not identification (documented in the header).
- `MonitorUpdate.m` feeds the monitor during `RunFilter`; `DetectModelMismatch.m` flags model/measurement inconsistency.

## Smoothing, evaluation, export

- `RunSmoothing.m` + `SlerpQuaternions.m`: backward smoothing over recorded forward history (horizon-bounded by `MaxSmoothingSteps`).
- `EvaluateAgainstGroundTruth.m` (48 truth references — evaluation only), `CalculateEstimationMetrics.m` (nav + attitude error), `CalculateConfidence`, `CalculateNISPerType` (effective sample size, exact mean CI), `CalculateIntegrityIndex`, `CalculateSensorContribution`, `CompareEstimators`, `CalculateEstimationMetrics`, `BuildDiagnostics`, `BuildInvestigationEvents`.
- `ExportEstimationResults.m`: state CSV, diagnostics CSV, events CSV, JSON; `BuildEstimationReport.m` + `GetEstimationReport.m` (read-only decode).

## Ground-truth isolation (verified)

- `RunFilter.m`: **0** references to truth. `BuildMeasurementTimeline.m`: **0**.
- `RunStateReconstruction.m:188-190`: truth is consumed only inside `if Config.Evaluation.EnableGroundTruthEvaluation` → `EvaluateAgainstGroundTruth` (evaluation stage, after filtering).
- `SensorHealthMonitor.m`: explicitly truth-free (NIS only).
- Conclusion: ground truth is isolated from operational estimator inputs; it enters only (a) upstream sensor simulation (Blocks 4/8) and (b) post-hoc evaluation.

## Open questions / uncertainties (do not fix silently)

- `StateTransitionModel` discretization error characterization is claimed (test suite) — evidence external, not re-run (see [VALIDATION.md](VALIDATION.md)).
- S5 attitude-NEES root cause (mag observability null direction, rotation about body B) is documented and unresolved; requires state change, currently forbidden.
- Weakly observable inertial biases: individual estimates not directly observable from the sensor set (README limitation) — consider propagation covers covariance honesty only.
