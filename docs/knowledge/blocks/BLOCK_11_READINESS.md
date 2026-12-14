# BLOCK 11 READINESS — existing GPS-denied capabilities (starting point only)

Scope note: **no Block 11 algorithm is selected or designed here.** This inventory classifies what exists (task requirement) with source evidence. Classification: IMPLEMENTED / PARTIALLY IMPLEMENTED / EXPERIMENTAL / MISSING / UNVERIFIED.

| # | Capability | Class | Evidence |
|---|---|---|---|
| 1 | GPS/GNSS outage generation | **IMPLEMENTED** | Scenario 6 `GPSOutageReference`; `production/ApplyScenarioSensorEvents.m` `Events.GPSOutage` window → `GNSS.Available=false`; EventReport provenance |
| 2 | GNSS availability masks | **IMPLEMENTED** | `Stream.Available` → `SourceAvailable`/`Unavailable` findings; three-field validity (`InspectSensorQuality.m`); contracts in `SensorDataContracts` |
| 3 | Lost-measurement handling | **IMPLEMENTED** | `BuildMeasurementTimeline` eligibility; `RunFilter` records every skipped update with reason; no silent drops |
| 4 | Inertial propagation (dead reckoning core) | **IMPLEMENTED** | `StateTransitionModel` strapdown ZOH with bias RW states; outage behavior = IMU-only propagation (degraded navigation, "recovers afterwards") |
| 5 | Bias propagation | **IMPLEMENTED** | accel/gyro bias RW states + Q derivation; consider channel covers GNSS bias/scale factors |
| 6 | Magnetometer attitude aiding | **IMPLEMENTED** | optional attitude updates (WMM 2024 model); sole attitude reference during GNSS outages |
| 7 | Attitude estimation | **IMPLEMENTED** | EKF/UKF attitude states + leveling init (`InitializeState`); pitch-singularity policy |
| 8 | Covariance growth characterization | **IMPLEMENTED** | honest Q(x,dt) + consider `PExtra`; `Protect*` safeguards; `CovDiag`/`CovFull` recorded |
| 9 | Measurement rejection | **IMPLEMENTED** | chi-square innovation gate (optional), Block 9 flags, CUSUM statuses (HEALTHY/DEGRADED/UNAVAILABLE) |
| 10 | GNSS reacquisition | **PARTIALLY IMPLEMENTED** | eligibility resumes automatically at measurement timestamps; **no** re-acquisition-specific logic (no warm-start, no bias re-check on reacquire) |
| 11 | Estimator recovery management | **PARTIALLY IMPLEMENTED** | health-state hysteresis + controlled recovery (`SensorHealthMonitor`); no outage-length tracking or mode management |
| 12 | Drift measurement | **IMPLEMENTED** | `EvaluateAgainstGroundTruth` + `CalculateEstimationMetrics` over any window; `BuildInvestigationEvents` for event-anchored analysis |
| 13 | Robustness scenarios | **IMPLEMENTED** | scenario 5 `WindDisturbance`, 6 outage, 7 control failure; `Options.Corruption` percentages; ValidationLab MC battery |
| 14 | Airspeed aiding | **MISSING (by decision)** | air data diagnostic-only (RunFilter rule 5, D-05); no wind state; enabling it is a design decision for Block 11 |
| 15 | Wind sensitivity quantification | **EXPERIMENTAL / UNVERIFIED** | wind enters truth side only (`WindProfile` → ideal air data); estimator sees wind effects only via GNSS/attitude; no in-repo quantification |
| 16 | Explicit outage scenario tooling (variable length, partial degradation) | **PARTIALLY IMPLEMENTED** | rectangular windows only; corruption % knobs exist; no gradual-degradation event type |
| 17 | FDIR fault labels/truth independence | **IMPLEMENTED** (constraint) | monitor consumes innovations only (D-06); never isolate mag as sole attitude reference (S5 lesson, R-03) |

## Structural facts a Block 11 design must respect

- Production estimator stays **15-state**; preserve bias states; hidden-state/parameter estimation out of scope (roadmap). GNSS-bias state families (18/21) exist but are rejected in production (D-01).
- Flat-Earth process model limits (L-05) bound outage duration assumptions (≤300 s flights, <10 m/s corpus).
- Weakly observable biases (L-03) + mag observability null direction (L-02) are the dominant uncertainty during outages.
- Event realization extension pattern: `production/ApplyScenarioSensorEvents.m` (generation-time) — no frozen block modification.
- Evaluation hooks already exist for outage-window drift analysis (`BuildInvestigationEvents`, metrics with contiguous intervals).

## Explicitly not done here

Algorithm selection, sensor additions, state augmentation, filter redesign, new experiments. Next step per [../ROADMAP.md](../ROADMAP.md): Block 11 planning from this starting point.
