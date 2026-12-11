# Adaptive Flight State Reconstruction and Trajectory Estimation Using Multi-Sensor Fusion

MATLAB/JSBSim flight-state reconstruction: generate a Cessna 172P flight with JSBSim, corrupt it with realistic multi-sensor errors, preprocess the measurements, and reconstruct the aircraft state with an EKF/UKF sensor-fusion estimator.

---

## Objective and current scope

Reconstruct the full aircraft state (position, velocity, attitude, inertial-sensor biases) from a noisy multi-sensor stream (GNSS, IMU, magnetometer, air data), and report statistically defensible accuracy and consistency metrics.

**In scope (Blocks 1-10, complete and frozen):** ground-truth generation, ideal and realistic sensor simulation, preprocessing/alignment, and 15-state EKF/UKF estimation with smoothing, evaluation and reporting.

**Out of scope (future):** Blocks 11 and 12 (see Future development). No AI/ML component is used anywhere in the pipeline.

## Environment

- **MATLAB R2024b** (Sensor Fusion and Tracking Toolbox trackingEKF/trackingUKF).
- **JSBSim 1.3.1** (C:\Users\lalit\AppData\Local\JSBSim), **Cessna 172P** (c172p) model.
- Conventions: SI units, WGS-84, NED navigation frame, quaternion [w x y z] / ZYX Euler, double precision.

## Architecture - Blocks 1-10 and execution flow

```
Scenario (Block 1) -> JSBSim ground truth (Blocks 2-4, 7)
                            |  [flightscenario, groundtruthtelemetry, dynamics, coordinates]
                            v
Ideal sensors (Block 5) -> Realistic sensors + noise + bias (Block 6)
                            |  [sensormodels, noisemodels, sensorsimulation]
                            v
Corruption injection (Block 8) -> Preprocessing / alignment / quality (Block 9)
                            |  [preprocessing]
                            v
EKF + UKF reconstruction, smoothing, evaluation, reporting (Block 10)
                            |  [estimation]
                            v
                  production/Estimation/ + RunRegistry.json
```

- **Blocks 1-8** - frozen generation modules (scenario -> ground truth -> sensors -> corruption).
- **Block 9** - preprocessing: timestamp alignment, normalization, outlier/quality flags.
- **Block 10** - estimation: 15-state EKF/UKF forward filter, backward smoothing, ground-truth evaluation, structured reporting.

## Ten MATLAB packages

| Package | Responsibility |
|---|---|
| `+config` | Aircraft configuration constants (mass, inertia, aerodynamics) |
| `+coordinates` | WGS-84, NED/ECEF/LLA, DCM and quaternion math |
| `+dynamics` | 6-DOF equations of motion, atmosphere, gravity, propulsion, trim |
| `+flightscenario` | Scenario definitions, control schedules, wind profiles, timelines |
| `+groundtruthtelemetry` | JSBSim script/init/output build & run, truth conversion, termination |
| `+noisemodels` | GNSS/IMU/magnetometer/airspeed noise & bias models, independent RNG streams |
| `+sensormodels` | Ideal sensor generation (GNSS, IMU, magnetometer, air data) |
| `+sensorsimulation` | Realistic sensor simulation and telemetry writing |
| `+preprocessing` | Alignment, normalization, quality/outlier flags, contracts |
| `+estimation` | EKF/UKF, state/measurement models, consider-parameter propagation, metrics, reporting |

## Production entry point and execution

**`RunFullPipeline.m`** is the single unified user-facing launcher.

- **Interactive:** `RunFullPipeline` (no arguments) opens a Command-Window menu:
  1 generate + full pipeline · 2 generate flight + sensors only · 3 preprocess an
  existing run · 4 EKF+UKF on existing preprocessed data · 5 preprocess + estimate an
  existing run · 6 view existing results and plots · 7 browse registered runs · 0 exit.
  Select runs by number (no manual RunID typing); the menu returns after each operation.

- **Programmatic (batch/tests):** `RunFullPipeline(Options)` dispatches on
  `Options.Operation` (`FullPipeline` default, `GenerateOnly`, `PreprocessExisting`,
  `EstimateExisting`, `PreprocessAndEstimate`, `ViewResults`, `BrowseRuns`), plus
  `ScenarioSelector`, `NoiseSeed`, `Corruption`, `ExperimentLabel`, `SkipEstimation`,
  `RunID`, `PreprocessID`, `EstimationID`. Explicit calls stay non-interactive and are
  suitable for Block 11/12 integration.

```matlab
cd('<project-root>'); addpath(pwd); addpath(fullfile(pwd,'production'));
RunFullPipeline();                                        % interactive menu
R = RunFullPipeline(struct('ScenarioSelector',5));         % full pipeline, scenario 5
R = RunFullPipeline(struct('Operation','EstimateExisting', ...  % EKF+UKF only
    'RunID','Run_...','PreprocessID','Run_...__PP_...'));
```

The production estimator is the approved 15-state EKF/UKF only; unsupported augmented
models are rejected clearly. `ekfukfrunss.txt` and `production/testrunscripts.txt` are
preserved historical scripts (byte-identical).

## Supported flight scenarios

`1 StraightAndLevelCruise` - `2 ControlledClimb` - `3 CoordinatedTurn` - `4 CombinedManeuver` - `5 WindDisturbance` - `6 GPSOutageReference` - `7 SimulatedControlFailure` (registered in ScenarioConfig).

## Four sensor categories

1. **GNSS** - position + velocity (with Gauss-Markov position bias).
2. **IMU** - accelerometer + gyroscope (turn-on bias, in-run bias random walk, scale factor).
3. **Magnetometer** - magnetic field (WMM reference).
4. **Air data** - true airspeed + dynamic pressure.

## Estimator

- **Production 15-state EKF and UKF** (identical measurement/covariance treatment): x = [pN pE pD, vN vE vD, roll pitch yaw, bax bay baz, bgx bgy bgz] - position, velocity, attitude, accelerometer biases, gyroscope biases. An optional 18-state model (GNSS-bias states) exists but is **not** the production default.
- **Non-estimated consider-parameter uncertainty propagation:** weakly observable nuisance terms are propagated into the state covariance as *considered* uncertainty (not estimated as states), so reported covariance reflects their effect without the state-estimate ambiguity that estimating them would introduce.
- **Sensor health monitoring** (SensorHealthMonitor, MonitorUpdate) flags anomalous measurements and gating. **Limitations:** it is a diagnostic aid - it detects and reports anomalies but is **not** a safety monitor and provides no operational guarantee.

## Current validated performance and operating limitations

Performance is validated statistically (block NEES, per-type NIS, sigma-coverage, RMSE) across the registered scenarios and independent-seed Monte Carlo; the authoritative numbers live in the run/estimation reports under `production/Estimation/` and the validation evidence (see the archive). Key operating limitations:

- Consistency is reported from NEES/NIS statistics over **correlated** time samples; these are indicative of a single flight, not formal guarantees.
- This is **research/validation** software: it is **not** certified and makes **no** operational or safety-of-flight claims.
- Nominal Monte Carlo performance (fault-free) is reported separately from fault-scenario performance (corruption / GPS outage / control failure); the two are not interchangeable.
- Weakly observable states (inertial biases) rely on consider-parameter propagation; their individual estimates are not directly observable from the sensor set.

## Runtime output directory structure

```
production/
  Runs/Run_<nnn>_<YYYYMMDD_HHMMSS>/      per-run ground truth + ideal/realistic sensors
  Preprocessed/<RunID>/<PreprocessID>/   Block 9 aligned/normalized output
  Estimation/<RunID>/<EstimationID>/     EKF/UKF results, reports, figures
  WorkingRuns/                           in-progress runs (transient)
  FailedRuns/                            failed runs (transient)
  RunRegistry.json                       active run registry (metadata)
```

## Historical archive

Historical generated outputs, integration-test evidence and superseded artifacts are preserved under: `C:\Users\lalit\OneDrive\Documents\Aditya Docs\ENGINEERING\MAJOR_ARCHIVE` (see MIGRATION_MANIFEST_PHASE*.txt and PHASE3_SOURCE_REVIEW.md).

## ValidationLab

`ValidationLab/` (BuildValidationRun, GenerateAnalyticGroundTruth, RunMonteCarlo) provides independent-seed Monte Carlo and analytic model-level validation driving the public estimation API. Dimension-agnostic (state count comes from EstimationConfig).

## Future development

- **Block 11** - future development (not implemented).
- **Block 12** - future development (not implemented).

---

*ekfukfrunss.txt is a preserved historical run script and is intentionally unchanged.*
