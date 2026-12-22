# VALIDATION — evidence catalogue and status

**Block 13:** [Owner acceptance, MATLAB R2024b verification and protection checks](BLOCK13_EVIDENCE.md). GUI acceptance is not a new scientific validation of Blocks 1–12.

**Block 12:** [release evidence](BLOCK12_CLOSURE.md) distinguishes owner acceptance and focused administrative checks from the [original results](BLOCK12_ACCEPTANCE.md). **T12-10 FAIL (117.67455 m)** is unchanged. The synchronized-event comparison uses different switch timing. The following historical catalogue was not rerun.

**Policy:** historical reported results are labelled *reported*; nothing was re-run for this knowledge map (source-level investigation only). Independently verified current behaviour = static source evidence + prior executed suites whose outputs live in the evidence locations named below.

## Metrics implemented (source-verified)

| Metric | Implementation | Notes |
|---|---|---|
| RMSE | `CalculateEstimationMetrics.m` (nav + attitude error, quaternion-based) | per-state-group spans from `StateDefinition.Span` |
| NEES | evaluation + MC | block NEES over nav DoF (d=9 in MC tests) |
| NIS per type | `CalculateNISPerType.m` | effective-sample-size correction, exact mean CI (correlated samples handled) |
| ANEES (MC) | `ValidationLab/RunMonteCarlo.m` | fixed-time ensemble, chi2 bands `[chi2inv(.025,M·d)/M, chi2inv(.975,M·d)/M]` |
| Sigma coverage / CI | `CalculateConfidence.m` (contiguous intervals), `ChiSquareQuantile.m` | |
| Consistency/mismatch | `DetectModelMismatch.m`, `CalculateIntegrityIndex.m`, `CalculateSensorContribution.m` | |
| EKF vs UKF | `CompareEstimators.m` | comparison from results only |

## Test suites located (in-repo)

- `+preprocessing/RunPreprocessingTests.m` (5.5k lines) and `RunPreprocessingStressTests.m` (1.9k lines) — in-package Block 9 suites (timestamp rules, contracts, alignment, failure paths via `Options.TestFailureInjection`).
- Numerical characterization claims in `StateTransitionModel` / `BuildNoiseModels` headers ("exercised in the numerical test suite", TestConsiderChannel K4 finite-difference verification) — **evidence external** (test code not in this repository).
- ValidationLab battery: independent-seed MC (production-default 15-state), analytic kinematic-truth model checks.

## Evidence locations

| Evidence | Location | Status |
|---|---|---|
| Per-run estimation reports (authoritative numbers) | `production/Estimation/<RunID>/<EstimationID>/` (4 run dirs at map time) | in-repo, current |
| Robustness-cycle acceptance (FINAL ROBUSTNESS 2026-12-11) | `MAJOR_ARCHIVE` — `Evidence/STAT_ACCEPT_2026-12-10/FINAL_ROBUSTNESS_ACCEPTANCE.md` | **external archive** |
| Held-out MC 100/100 seeds (725001+): NEES 20.3, coverage 98.9%, RMSE 0.671 | external archive (reported; not re-run) | external |
| Battery 8/8; suite 168 checks 0 failures | external archive (reported) | external |
| Phase 2 archived run outputs (SHA-256 verified) | `MAJOR_ARCHIVE/Historical_Runtime_Outputs/` | external |
| Integration-test evidence, superseded artifacts | `MAJOR_ARCHIVE` (MIGRATION_MANIFEST_PHASE*.txt, PHASE3_SOURCE_REVIEW.md) | external |

Unavailable from the active repository without external archives: MC raw outputs, statistical acceptance reports, numerical test-suite code, historical run scripts' execution logs.

## Known validation caveats (verified in source/README)

1. NEES/NIS statistics over **correlated** time samples are indicative of a single flight, not formal guarantees (README).
2. Nominal (fault-free) MC performance and fault-scenario performance are reported separately and are not interchangeable (README).
3. Fixed-time ensemble ANEES is the only formal MC consistency test; sequential timestamps are never independent trials (RunMonteCarlo header).
4. S5 attitude-NEES inconsistency root cause identified (mag observability null direction) but **not fixed** — state change forbidden; see [KNOWN_LIMITATIONS.md](KNOWN_LIMITATIONS.md) L-02.
5. Research/validation software: no certification, no operational or safety-of-flight claims.

## Current engineering status (2026-12-12)

- Blocks 1–10 complete; final robustness verdict recorded as **IMPROVED AND VALIDATED subject to independent review** (independent reviewer approval is authoritative — no self-approval).
- Working tree deviations (uncommitted) affect ValidationLab MC workspace creation and delete two historical run-script files — see [SESSION_HANDOFF.md](SESSION_HANDOFF.md).
