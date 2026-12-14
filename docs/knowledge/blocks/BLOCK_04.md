# BLOCK 04 — Ideal sensor generation (`+sensormodels`)

- **Purpose (source-verified "frozen Block 4 generator"):** deterministic ideal measurements from Block 7 ground truth — no noise, bias, corruption, outage or fault generation.
- **Source:** `+sensormodels/` — 9 files.
- **Public functions:** `GenerateIdealGNSS(GroundTruth, Timeline)` (position + NED velocity on native GNSS timeline), `GenerateIdealIMU` (specific force `f_b = dv_b/dt + ω_b×v_b − g_b` from Block 7 interface + Block 3 gravity + Block 2 conventions), `GenerateIdealMagnetometer` (body-frame field, WMM epoch 2024 via shared reference), `GenerateIdealAirData` (TAS + dynamic pressure from Block 7 velocity/density + Block 6 wind), `BuildIdealSensorTelemetry`, `BuildSensorTimeline`, `SensorConfig` (authoritative sample-rate defaults), `ValidateIdealSensorTelemetry`, `ValidateSensorConfig`.
- **Inputs:** frozen Block 7 `GroundTruth` struct (consumed unmodified), Block 6 `Timeline`/`Scenario`.
- **Outputs:** per-sensor ideal telemetry structs (`Time_s`, `SampleRate_Hz`, `SampleCount`, canonical channels).
- **Dependencies:** Blocks 2, 3, 6, 7 (see `../DEPENDENCIES.md`).
- **Units/frames:** SI, NED/body per Block 2; magnetic output in µT at this stage (canonical T established by Block 9 contracts).
- **Timing:** native per-sensor timelines from `BuildSensorTimeline`/`SensorConfig`.
- **Validation:** `ValidateIdealSensorTelemetry`/`ValidateSensorConfig` structural validators.
- **Known limitations:** ideal-only by design — any 'realism' must come from Blocks 5/8.
- **Upstream:** Blocks 2, 3, 6, 7. **Downstream:** Blocks 5, 8.
- **Freeze status:** FROZEN — never modify.
