# ARCHITECTURE

The [owner-approved workstation](BLOCK13_ARCHITECTURE.md) uses `VYOMAYAN.m` and `+vyom/+ui` above the frozen APIs. Do not flatten the UI package: the Block 12 science fingerprint scans first-level package files. `RunFullPipeline.m` remains a separate command and batch entry point. Archived `tests13` and `temp` are not on the runtime path.

Block 12 separates the desktop lab and Library, replay and sensor branches, prediction, and storage in `+simulation`. Block 11 supplies read-only handoffs and event analysis. Registry IDs, not display labels, connect saved branches to the [read-only consumer](BLOCK13_HANDOFF.md). No changes to frozen estimators. [Architecture and boundaries](blocks/BLOCK_12.md).

Block responsibilities established from **source-level evidence** (in-source `Block N` labels), not assumed. Where source and README numbering differ, source wins and the divergence is noted (see [DECISIONS.md](DECISIONS.md)).

## Execution flow

```
RunFullPipeline.m (launcher, 7 operations)
  └─ production/ generation drivers (CreateProductionRun → GenerateProductionRun →
       ExecuteProductionRun → FinalizeProductionRun → RegisterProductionRun)
           │
           ├─ Block 6  +flightscenario    ScenarioConfig(1..7), control schedule, wind, timeline
           ├─ Block 7  +groundtruthtelemetry  JSBSim c172p truth @ 200 Hz (GenerateGroundTruth)
           ├─ Block 4  +sensormodels      ideal sensors from truth (GNSS, IMU, mag, air data)
           ├─ Block 5  +noisemodels       noise/bias/scale-factor models, independent RNG streams
           ├─ Block 8  +sensorsimulation  realistic sensors (ideal + errors), telemetry files
           └─ prod/ApplyScenarioSensorEvents  realizes declared events (GPS outage → GNSS.Available=false)
           │
           ├─ Block 9  +preprocessing     PreprocessRun: load→schema/units→timestamps→quality→
           │                              outliers→optional ZOH align→export (production/Preprocessed/)
           └─ Block 10 +estimation        RunStateReconstruction: init → EKF+UKF forward → smoothing →
                                          evaluation (gated) → export/reports (production/Estimation/)
```

## Block responsibilities (verified)

| Block | Package | Verified responsibility | Key evidence |
|---|---|---|---|
| 1 *(inferred label)* | `+config` | Aircraft constants (mass, inertia, aerodynamics) | `AircraftConfig.m` (classdef; `getAerodynamics`, `getStruct`); no in-source "Block 1" label exists |
| 2 | `+coordinates` | WGS-84 constants, DCM/quaternion/Euler math, ECEF/LLA/NED conversions | "frozen Block 2 package" (`+estimation/StateDefinition.m:38`), "Block 2 LLA2ECEF/ECEF2NED" (`BuildEstimationReport.m:148`) |
| 3 | `+dynamics` | 6-DOF dynamics, atmosphere, gravity, propulsion, trim | "existing Block 3 GravityModel" (`+sensormodels/GenerateIdealIMU.m:23`); called by estimation + ideal-IMU generation, **not** by the JSBSim truth path |
| 4 | `+sensormodels` | Ideal sensor generation from ground truth | "frozen Block 4 generator +sensormodels/GenerateIdealIMU.m" (`+estimation/StateTransitionModel.m` header) |
| 5 | `+noisemodels` | GNSS/IMU/mag/airspeed noise, bias, scale-factor models; independent RNG streams | "authoritative Block 5 configuration SensorNoiseConfig" (`+estimation/InitializeConsider.m`) |
| 6 | `+flightscenario` | 7 deterministic scenarios, control schedules, wind profiles, timelines | "authoritative Block 6 scenario identity" (`production/ProductionRunConfig.m:7`), `ScenarioConfig.m` header |
| 7 | `+groundtruthtelemetry` | JSBSim build/run, truth conversion, termination, validation (200 Hz truth) | "Public entry point for Block 7" (`GenerateGroundTruth.m`) |
| 8 | `+sensorsimulation` | Realistic sensor simulation + telemetry writing | 35 in-source "Block 8" labels in the package |
| 9 | `+preprocessing` | Ingestion, sync, normalization, validity/quality flags, contracts, export | 38 "Block 9" labels; `PreprocessRun.m` header |
| 10 | `+estimation` | 15-state EKF/UKF, consider channel, FDIR, smoothing, metrics, reporting | 56 "Block 10" labels; `StateDefinition.m` "approved 15-state" |

**Divergences from README.md wording:** README labels the scenario step "Block 1" and ideal sensors "Block 5"; in-source labels say Block 6 (scenarios) and Block 4 (ideal sensors), with Block 5 = noise models. `docs/knowledge` follows source labels; README's *flow diagram* remains correct as execution order. See [DECISIONS.md](DECISIONS.md) D-02.

## Layering and code roles

- **Production code:** `+estimation` (15-state path), `+preprocessing`, Blocks 2–8 packages, `production/*.m` drivers, `RunFullPipeline.m`.
- **Validation code:** `ValidationLab/` (`BuildValidationRun`, `GenerateAnalyticGroundTruth`, `RunMonteCarlo`) — drives the public estimation API in an isolated external workspace; analytic truth is **kinematic** by design (limitation vs Block 3 6-DOF physics, see `GenerateAnalyticGroundTruth.m:25`).
- **Test suites (in-package):** `+preprocessing/RunPreprocessingTests.m`, `RunPreprocessingStressTests.m`; estimation has no in-package test runner (tests live in external evidence).
- **Development utilities:** `InspectRun`, `DiscoverRuns`, `ProjectPaths` (duplicated in `+preprocessing` and `+estimation` — intentionally package-local).
- **Legacy/historical:** `ekfukfrunss.txt`, `production/testrunscripts.txt` (preserved run-script history — currently **deleted in the working tree**, uncommitted; see [KNOWN_LIMITATIONS.md](KNOWN_LIMITATIONS.md) L-07).
- **Generated artifacts (never source):** `production/Runs|Preprocessed|Estimation|WorkingRuns|FailedRuns/`, `+groundtruthtelemetry/Runs/`, `production/Preprocessed/TestArtifacts/` (synthetic fixtures).

## Where conceptual blocks share files

- `production/ApplyScenarioSensorEvents.m` implements a **Block 8 finalization step** (event realization) but lives in the production layer because both generation paths share it; it modifies no frozen code.
- `+dynamics` (Block 3) is not in the production truth path (JSBSim is Block 7); it supports ideal-IMU specific-force derivation (`GenerateIdealIMU.m`), gravity in the estimator, trim tooling, and ValidationLab physics.
- Noise parameters originate in **Block 5** `SensorNoiseConfig` and are consumed by Block 8 (injection), Block 9 (contracts/rates) and Block 10 (`BuildNoiseModels` derives Q/R with recorded provenance) — one authority, three consumers.

## Dependency structure

163 files / 377 resolved edges. Highest fan-in: `+preprocessing/PreprocessingConfig.m`, `+estimation/StateDefinition.m`, `+coordinates/*` transforms, `+estimation/ProjectPaths.m`. Full generated tables: [DEPENDENCIES.md](DEPENDENCIES.md); inventory: [DIRECTORY_MAP.md](DIRECTORY_MAP.md).
