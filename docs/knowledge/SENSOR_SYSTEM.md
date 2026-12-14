# SENSOR_SYSTEM — simulation, errors, corruption and availability

## Sensor categories (4)

| Category | Ideal generator (Block 4) | Realistic simulator (Block 8) | Error models (Block 5) |
|---|---|---|---|
| GNSS position + NED velocity | `GenerateIdealGNSS` | `SimulateGNSS` | `GNSSNoiseModel`, `GNSSBiasModel` (Gauss-Markov position bias σ=[0.30 0.30 0.45] m, τ=60 s) |
| IMU (accel specific force + gyro rate) | `GenerateIdealIMU` | `SimulateIMU` | `IMUNoiseModel`, `IMUBiasModel` (turn-on bias, in-run bias random walk), `IMUScaleFactorModel` |
| Magnetometer (body, T) | `GenerateIdealMagnetometer` (WMM epoch 2024) | `SimulateMagnetometer` | `MagnetometerNoiseModel` |
| Air data (TAS, dynamic pressure) | `GenerateIdealAirData` (uses Block 6 wind) | `SimulateAirspeed` | `AirspeedNoiseModel` |

Ideal generators consume **frozen Block 7 ground truth** without modification (`GenerateIdealIMU.m`: "GroundTruth is consumed without modification"). `BuildSensorTimeline`/`SensorConfig` define native per-sensor sample rates (Block 9 `RateFallback_Hz` mirrors `SensorConfig` values — code-default reference only, never proof of historical rates).

## Noise architecture (Block 5)

`+noisemodels/` (15 files): per-sensor noise/bias models as function handles assembled by `BuildSensorNoiseModels` (e.g. `'NoiseModel', @noisemodels.GNSSNoiseModel, 'BiasModel', @noisemodels.GNSSBiasModel` — the only notable dynamic-dispatch surface, resolved statically). **Independent RNG streams** per sensor/axis: `DeriveStreamSeed`, `MakeAxisStreams`, `RandnAxes` — deterministic seeding (default seed 20261210 in the launcher) makes runs reproducible and streams independent. `ApplySensorNoise`/`GenerateSensorNoise` inject errors into ideal telemetry. `SensorNoiseConfig` is the **single authoritative error-parameter source**, consumed by Block 8 (injection), Block 9 (contracts) and Block 10 (`BuildNoiseModels` Q/R derivation with provenance).

## Corruption and scenario events

- Launcher corruption knobs: `Options.Corruption` struct with `GNSS/IMU/Airspeed/Magnetometer` percentages (`RunFullPipeline.m:22`).
- Scenario-level events (`production/ApplyScenarioSensorEvents.m`, shared by both generation paths): **`Scenario.Events.GPSOutage`** (`Enabled, StartTime_s, EndTime_s`) sets `GNSS.Available=false` for every GNSS sample in the window — a measurement interruption; ground truth stays uninterrupted **by design**. `EventReport.GPSOutage` (Applied, Window_s, RowsAffected, RowsTotal) is recorded into generation provenance. Event metadata alone is never presented as a simulated event.
- Scenario 7 `SimulatedControlFailure` is a simulated crash/failure — explicitly **not** a validated real-world crash model (`ScenarioConfig.m` header).

## Determinism and provenance

- Scenarios 1–7 are canonical and deterministic (`ScenarioConfig`), with control schedules (`BuildControlSchedule`, `SmoothControlProfile`), wind profiles (`WindProfile`) and timelines (`BuildScenarioTimeline`).
- Noise seeds: deterministic derivation per stream; MC seeds `Seed0+1..Seed0+N` in ValidationLab.
- Data provenance recorded per run: `WriteRunMetadata`, `RunRegistry.json` registration, generation `EventReport`.

## Availability and validity semantics (Block 9)

Three distinct per-row fields (never conflated): **RowValid** (structural: finite timestamps, first duplicate), **MeasurementValid** (finite measurement values), **Available** (sensor-reported; false during outages). Availability outages do not split segments and never change RowValid (`InspectSensorQuality.m`). This is the mechanism Block 11 will consume for GPS-denied logic.

## Ground truth vs measurement boundary

Physically "measured" quantities are all **simulated**: GNSS position/velocity, specific force, angular rate, magnetic field, TAS/dynamic pressure. Truth-only: full aircraft state, exact wind, exact bias values. Derived: dynamic pressure/airspeed from Block 7 body velocity + air density + wind. Corrupted: every measurement stream (noise + bias + scale factor + scenario events). No real sensor data is used anywhere in the pipeline.
