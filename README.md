# Adaptive Flight State Reconstruction and Trajectory Estimation Using Multi-Sensor Fusion

**Start with [VYOMAYAN.m](VYOMAYAN.m)** — the owner-approved Block 13 workstation. Set MATLAB R2024b Current Folder to MAJOR, open the file and press **Run**. Check **System → Readiness**. To inspect an existing flight without publishing, choose **Library → Active**, preview a record and load it. Startup creates no experiment. [User manual](docs/knowledge/BLOCK13_MANUAL.md) · [Closure and verification](docs/knowledge/BLOCK13_EVIDENCE.md).

Generate a Cessna 172P flight with JSBSim, add realistic multi-sensor errors, preprocess measurements and reconstruct the flight using EKF/UKF sensor fusion. The workstation also exposes navigation resilience and the Flight Laboratory.

---

## Objective and current scope

Reconstruct the full aircraft state (position, velocity, attitude, inertial-sensor biases) from a noisy multi-sensor stream (GNSS, IMU, magnetometer, air data), and report statistically defensible accuracy and consistency metrics.

**Core pipeline (Blocks 1–10):** ground-truth generation, ideal and realistic sensor simulation, preprocessing/alignment, and 15-state EKF/UKF estimation with smoothing, evaluation and reporting.

**Blocks 11–12:** navigation resilience, interactive flight simulation and short-horizon prediction. See the [Block 12 release record](docs/knowledge/BLOCK12_CLOSURE.md). **Research only, not certified. T12-10 FAIL — 117.67455 m** remains; synchronized events do not replace the native test. S5 attitude NEES remains inconsistent. The 15-state estimator has weakly observable biases; air data are not fused and time samples are correlated. The GUI forecast uses forward estimates only, 0.1–5 s within the remaining flight. [Scientific limits](docs/knowledge/KNOWN_LIMITATIONS.md) · [Measured UI latency](docs/knowledge/BLOCK13_CORRECTIONS.md).

## Environment

- **MATLAB R2024b** (Sensor Fusion and Tracking Toolbox trackingEKF/trackingUKF).
- **JSBSim 1.3.1** (%LOCALAPPDATA%\JSBSim), **Cessna 172P** (c172p) model.
- Conventions: SI units, WGS-84, NED navigation frame, quaternion [w x y z] / ZYX Euler, double precision.

## Core architecture and execution flow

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

## MATLAB packages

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
| `+resilience` | Block 11 matched navigation branches, outage and recovery monitoring, Monte Carlo experiments |
| `+simulation` | Block 12 physical and navigation alternatives, combined events, prediction, saved flights and read-only export |
| `+vyom/+ui` | Block 13 presentation and verified calls to existing APIs; logo in `assets/` |

## Alternative command and batch execution

`RunFullPipeline.m` remains available unchanged for the original interactive menu and programmatic workflows. It is not required to launch VYOMAYAN.

- **Interactive:** `RunFullPipeline` (no arguments) opens a Command-Window menu:
  1 generate + full pipeline · 2 generate flight + sensors only · 3 preprocess an
  existing run · 4 EKF+UKF on existing preprocessed data · 5 preprocess + estimate an
  existing run · 6 view existing results and plots · 7 browse registered runs · 8–11 resilience GUI, browsing, loading and Monte Carlo ·
  12 project information · 13 resilience archive · 14 flight lab · 15 lab with Library · 0 exit.
  Select runs by number (no manual RunID typing); the menu returns after each operation.

- **Programmatic (batch/tests):** `RunFullPipeline(Options)` dispatches on
  `Options.Operation` (`FullPipeline` default, `GenerateOnly`, `PreprocessExisting`,
  `EstimateExisting`, `PreprocessAndEstimate`, `ViewResults`, `BrowseRuns`), plus
  `ScenarioSelector`, `NoiseSeed`, `Corruption`, `ExperimentLabel`, `SkipEstimation`,
  `RunID`, `PreprocessID`, `EstimationID`. Explicit batch operations do not prompt; GUI operations open windows.
  `LaunchSimulationGUI` returns `App`; `BrowseSimulationExperiments` returns `App` and its linked `Library`.
  `LoadSimulationExperiment` takes `ExperimentID` (immutable `B12_…`), verifies ancestry and returns `Experiment` without recomputation. See [all contracts](docs/knowledge/INTERFACES.md).

```matlab
cd('<project-root>'); addpath(pwd); addpath(fullfile(pwd,'production'));
RunFullPipeline();                                        % interactive menu
R = RunFullPipeline(struct('ScenarioSelector',5));         % full pipeline, scenario 5
R = RunFullPipeline(struct('Operation','EstimateExisting', ...  % EKF+UKF only
    'RunID','Run_...','PreprocessID','Run_...__PP_...'));
```

The production estimator is the approved 15-state EKF/UKF only; unsupported augmented
models are rejected clearly.

### Interactive Flight Simulation Laboratory

Choose a registered flight or new scenario. Set span, noise seed and sensor severities in Settings; 0% means no additional Block 8 corruption, not necessarily noise-free. Load, play and pause after initialization. Physical What-If changes a command or wind; Navigation What-If changes measurements and reconstructs the flight with EKF, UKF or both. Combined applies both. Future Prediction propagates a forward estimate and covariance; compare against paired Monte Carlo results, not a safety guarantee.

Open the Library to search, filter and sort. Confirm the loaded `SIMnnn` summary, not just the pending selection. Details gives the ID, hashes and ancestry. Each computed branch has a parent, root and immutable ID; failed numbers are never reassigned. For read-only consumption use `simulation.GetSimulationExport(id)` ([schema](docs/knowledge/BLOCK13_HANDOFF.md)).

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
  Resilience/                            Block 11 experiments and handoffs
  Simulation/                            experiment registry, category folders and derived indexes
  WorkingRuns/                           in-progress runs (transient)
  FailedRuns/                            failed runs (transient)
  RunRegistry.json                       active run registry (metadata)
```

## Historical archive

Keep `imports/Block11/` next to the source for verified Block 11 overlays. `temp/Block12Work/` is created on demand. Production data and local imports are not distributed via Git. The sibling `MAJOR_ARCHIVE/Simulation/` contains read-only historical results; `MAJOR_ARCHIVE/B12_Close/` contains recovery, verification and migration evidence. Do not redirect runtime reads to archived scratch folders.

## ValidationLab

`ValidationLab/` (BuildValidationRun, GenerateAnalyticGroundTruth, RunMonteCarlo) provides independent-seed Monte Carlo and analytic model-level validation driving the public estimation API. Dimension-agnostic (state count comes from EstimationConfig).

## Project references

The owner archived development files in the sibling `MAJOR_ARCHIVE/temp/` and `MAJOR_ARCHIVE/tests13/`. Neither is required at runtime. Administrative records belong in `MAJOR_ARCHIVE/B13_Close/`. See the [workstation architecture](docs/knowledge/BLOCK13_ARCHITECTURE.md), [knowledge map](docs/knowledge/INDEX.md) and [interactive mind map](docs/knowledge/visual/MAJOR_MINDMAP.html).
