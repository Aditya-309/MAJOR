# DECISIONS — engineering decision memory

Format: **D-nn** accepted decisions, **R-nn** rejected approaches, **C-nn** corrections with reasons. Confirmed facts vs reported vs inferred are labelled. Historical decisions are recorded only where source comments or repository documentation evidence them; nothing invented.

## Accepted design decisions

- **D-01 (confirmed, source):** Production estimator = **15-state EKF/UKF only**; 18/21-state GNSS-bias families exist in `StateDefinition.m` but are rejected by the launcher (`RunFullPipeline.m:30-32`). Preserve existing estimator bias states; hidden-state/parameter estimation excluded from the roadmap (user directive 2026-12-12). *(Constraint: 15-state architecture intended to remain; independently verified as implemented.)*
- **D-02 (confirmed, source):** In-source block numbering (B2 coordinates … B10 estimation) is authoritative over README prose labels; README flow diagram remains valid as execution order. Recorded in [ARCHITECTURE.md](ARCHITECTURE.md).
- **D-03 (confirmed, source):** Weakly observable nuisance parameters (GNSS GM bias, IMU scale factors) are **consider parameters** (Schmidt-Kalman, non-estimated) rather than states — "so reported covariance reflects their effect without the state-estimate ambiguity that estimating them would introduce" (README; `InitializeConsider.m`).
- **D-04 (confirmed, source):** Flat-Earth local NED without Earth-rotation/transport terms — justified for ≤300 s, <10 m/s flights; assumption and limits recorded in the estimation report (`StateTransitionModel.m` header).
- **D-05 (confirmed, source):** Air data is **diagnostic-only** — true airspeed never fused as ground velocity (RunFilter rule 5).
- **D-06 (confirmed, source):** Truth-independence of FDIR: `SensorHealthMonitor` consumes only filter innovations, never truth labels (robustness cycle C).
- **D-07 (confirmed, source):** One authoritative noise parameter source (`SensorNoiseConfig`, Block 5) with recorded provenance in derived Q/R ("No value is invented and neither Q nor R is ever zero", `BuildNoiseModels.m`).
- **D-08 (confirmed, 2026-12-12):** Knowledge map lives in `docs/knowledge/` with generated/curated separation; Graphify rejected for dependency extraction (see R-04).

## Rejected approaches

- **R-01 (confirmed, source):** Estimating GNSS bias as states in production — replaced by the consider channel (D-03); 18/21-state models kept only as validated non-production options.
- **R-02 (confirmed, source):** Fusing airspeed as ground velocity — rejected (D-05).
- **R-03 (reported, memory of robustness cycle):** Isolating the magnetometer as sole attitude reference in FDIR — rejected after S5 divergence; never isolate mag (SensorHealthMonitor design).
- **R-04 (confirmed, 2026-12-12):** Graphify for the dependency graph — no MATLAB `.m` support verified (and no CLI installed); would risk Objective-C misparse of `.m`. Local MATLAB-aware extractor built instead (`docs/knowledge/maintenance/update_knowledge_map.py`).

## Corrections with reasons

- **C-01 (2026-12-11, confirmed by prior executed evidence):** G_sf consider frame bug fixed: scale-factor injection body→NED (finite-difference 6.8e-9); init cross-covariance `Cov(dx_p,b)=−ρ·Var(b)`; toolbox-moment S. Reasons: wrong-frame injection biased the consider contribution; anchor correlation missing at init.
- **C-02 (2026-12-10, source comments):** RC2 — persistent GNSS velocity measurement offset modeled explicitly (21-state option) instead of absorbing it into aircraft velocity state.

## Frozen interfaces (never change without explicit authorization)

Blocks 1–8 source packages; `+preprocessing` package; `production/Runs|Preprocessed|Estimation`, `RunRegistry.json`; the 15-state production state layout (`StateDefinition` 15-state map); sensor data contracts (`SensorDataContracts`); ID grammars ([INTERFACES.md](INTERFACES.md)); conventions (frames/units/quaternion order).

## Outstanding engineering questions

1. S5 attitude-NEES mag observability null direction — fix requires state change (currently forbidden).
2. Weakly observable inertial-bias individual accuracy — physically unobservable; acceptable per D-03, but any Block 11 GNSS-denied design must account for bias drift over outages.
3. `ekfukfrunss.txt` / `production/testrunscripts.txt` deletions (uncommitted) vs README claiming they are preserved — resolution pending user decision ([KNOWN_LIMITATIONS.md](KNOWN_LIMITATIONS.md) L-07).

## Current development priorities (roadmap, user-confirmed)

1. **Block 11** — GPS-denied navigation and robustness (starting point: [BLOCK_11_READINESS.md](blocks/BLOCK_11_READINESS.md))
2. **Block 12** — interactive what-if simulation
3. **Block 13** — final dashboard and visualization
Hidden-state and additional parameter estimation remain out of scope.
