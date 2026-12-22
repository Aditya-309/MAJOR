# Adaptive Flight State Reconstruction and Trajectory Estimation Using Multi-Sensor Fusion

**VYOMAYAN — Integrated Flight Reconstruction & Simulation**

VYOMAYAN is a MATLAB and JSBSim research platform for simulating aircraft motion, reconstructing flight states from noisy sensor measurements, investigating navigation degradation and comparing alternative flight trajectories. It integrates the simulation, estimation and analysis workflows in a single graphical application.

![VYOMAYAN logo](assets/VYOMAYAN_logo.png)

## Key capabilities

- **Flight generation:** simulate a Cessna 172P using JSBSim across seven flight scenarios.
- **Sensor simulation and analysis:** generate ideal and realistic GNSS, IMU, magnetometer and air-data measurements, with configurable noise and corruption.
- **State reconstruction:** estimate position, velocity, attitude and inertial sensor biases using 15-state EKF and UKF algorithms.
- **Navigation resilience:** compare GNSS-aided and degraded navigation during sensor outages, including recovery and convergence.
- **Flight Laboratory:** visualize recorded flight trajectories, explore physical and sensor-related What-If scenarios, and compare parent and alternative flights.
- **Future prediction:** generate short-horizon causal trajectory forecasts and inspect covariance and Monte Carlo results.
- **Experiment Library:** search, filter, load and compare saved flight and analysis results.
- **Interactive analysis:** inspect component-wise plots, estimation errors, uncertainty and statistical consistency metrics.

## System architecture

```
Flight scenario
      |
      v
JSBSim ground truth
      |
      v
Ideal sensors -> Realistic sensors + noise, bias and corruption
      |
      v
Preprocessing and time alignment
      |
      v
EKF / UKF state reconstruction
      |
      +--> Accuracy and consistency evaluation
      +--> Navigation resilience analysis
      +--> Flight simulation and prediction
      |
      v
VYOMAYAN graphical workstation
```

## Supported flight scenarios

| Scenario | Description |
|---|---|
| S1 | Straight and level cruise |
| S2 | Controlled climb |
| S3 | Coordinated turn |
| S4 | Combined maneuver |
| S5 | Wind disturbance |
| S6 | GNSS outage reference |
| S7 | Simulated control failure |

## Sensor models

| Sensor | Measurements |
|---|---|
| GNSS | Position and velocity |
| IMU | Accelerometer and gyroscope |
| Magnetometer | Magnetic field |
| Air data | True airspeed and dynamic pressure |

The simulated measurement models include sensor noise, biases, drift and configurable additional corruption. Air-data measurements are available for analysis but are not fused into the navigation estimator.

## State estimation

The production estimator uses a 15-state Extended Kalman Filter (EKF) or Unscented Kalman Filter (UKF):

- Position and velocity in the local North-East-Down (NED) frame.
- Roll, pitch and yaw.
- Accelerometer and gyroscope biases.

Both estimation methods support forward reconstruction and offline smoothing. Weakly observable nuisance parameters are accounted for through consider-parameter uncertainty propagation. Sensor health monitoring provides diagnostic information about anomalous measurements and gating.

Evaluation includes RMSE, NEES, NIS, covariance and uncertainty coverage. Independent-seed Monte Carlo and analytic validation tools are available in `ValidationLab/`.

## Requirements

- MATLAB R2024b with the Sensor Fusion and Tracking Toolbox and Statistics and Machine Learning Toolbox.
- JSBSim 1.3.1 with the Cessna 172P (`c172p`) aircraft model.
- Windows workstation with the required dependencies installed and configured.

## Getting started

1. Clone or download this repository.
2. Open MATLAB and set the current folder to the repository root.
3. Open [VYOMAYAN.m](VYOMAYAN.m) and select **Run**, or enter:

   ```matlab
   VYOMAYAN
   ```

4. Check **System → Readiness** to verify dependency availability.
5. Use **Flight Generation** to create a flight, or **Library → Active** to load an available local result.

Startup does not run a simulation. Numerical operations require explicit confirmation. Saved production data and local import datasets are not distributed with the Git repository, so existing records depend on the datasets available on the workstation.

## Application modules

| Module | Purpose |
|---|---|
| Home | Project overview and workflow guidance |
| Flight Generation | Configure scenarios and generate flight and sensor data |
| Sensor Analysis | Inspect sensor channels, sample availability and data quality |
| Reconstruction | Preprocess data, run estimation and analyze reconstructed states |
| Resilience | Study sensor outages, navigation modes and recovery |
| Flight Laboratory | Replay flights, explore What-If scenarios, predict and compare trajectories |
| Library | Find, load and inspect saved experiments |
| System | Dependency readiness, activity history, documentation and limitations |

## MATLAB packages

| Package | Responsibility |
|---|---|
| `+config` | Aircraft configuration |
| `+coordinates` | Coordinate transformations and attitude mathematics |
| `+dynamics` | Flight dynamics, atmosphere and propulsion |
| `+flightscenario` | Flight scenarios and control schedules |
| `+groundtruthtelemetry` | JSBSim integration and ground-truth processing |
| `+sensormodels`, `+noisemodels`, `+sensorsimulation` | Sensor measurements, noise and simulation |
| `+preprocessing` | Measurement alignment and quality assessment |
| `+estimation` | EKF/UKF reconstruction, smoothing and evaluation |
| `+resilience` | Navigation outage and recovery analysis |
| `+simulation` | Alternative flight simulation, prediction and comparison |
| `+vyom/+ui` | VYOMAYAN graphical interface |

The command-line and programmatic workflow remains available through `RunFullPipeline.m`. See the [interface reference](docs/knowledge/INTERFACES.md) for API details.

## Scientific limitations

VYOMAYAN is **research software, not certified for flight navigation or safety-of-flight decisions**.

- Navigation uses a local flat-Earth approximation within its documented modelling envelope.
- Inertial bias observability is limited, and attitude-NEES inconsistency remains unresolved in the wind-disturbance scenario.
- NEES and NIS samples from an individual flight are time-correlated; they are not independent statistical trials.
- The timestep comparison retains an unresolved maximum discrepancy of **117.67455 m** at the initialization/trim reset.
- Future prediction uses a reduced-order causal model, not a future JSBSim intervention simulation. The GUI forecast horizon is **0.1–5 seconds**, subject to the remaining recorded flight.
- Monte Carlo empirical bounds are pointwise, not simultaneous confidence bands.

See [Known limitations](docs/knowledge/KNOWN_LIMITATIONS.md) and [Scientific validation](docs/knowledge/VALIDATION.md) for further details.

## Documentation

- [VYOMAYAN user manual](docs/knowledge/BLOCK13_MANUAL.md)
- [Flight Laboratory manual](docs/knowledge/BLOCK12_USER_MANUAL.md)
- [State estimation methodology](docs/knowledge/STATE_ESTIMATION.md)
- [Scientific validation](docs/knowledge/VALIDATION.md)
- [Known limitations](docs/knowledge/KNOWN_LIMITATIONS.md)
