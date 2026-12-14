# BLOCK 08 — Realistic sensor simulation (`+sensorsimulation`)

- **Purpose (source-verified "Block 8", 35 in-source labels):** corrupt ideal telemetry with Block 5 error models and write realistic sensor telemetry; realize declared scenario sensor events.
- **Source:** `+sensorsimulation/` — 9 files.
- **Public functions:** `BuildSensorSimulation`, `ApplySensorSimulation`, `SimulateGNSS`, `SimulateIMU`, `SimulateMagnetometer`, `SimulateAirspeed`, `SensorSimulationConfig`, `WriteSensorTelemetry`, `ValidateSensorSimulationInput`.
- **Event realization (production layer, shared):** `production/ApplyScenarioSensorEvents.m` — `Scenario.Events.GPSOutage` → `GNSS.Available=false` inside the window (measurement interruption only; ground truth uninterrupted by design). EventReport recorded into generation provenance; "event metadata alone must never be presented as a simulated event".
- **Inputs:** Block 4 ideal telemetry, Block 5 noise/bias/scale models + RNG streams, Block 6 scenario events. **Outputs:** realistic telemetry files (CSV/MAT dialects declared in Block 9 `SensorDataContracts`).
- **Assumptions/units:** per-sensor error models additive/multiplicative per Block 5; deterministic seeds.
- **Validation:** `ValidateSensorSimulationInput`.
- **Known limitations:** textbook error realism (L-13 context: no cross-sensor error correlation beyond shared bias models); GPS outage is a rectangular availability window (no gradual degradation events).
- **Upstream:** Blocks 4, 5, 6 (events). **Downstream:** Block 9.
- **Freeze status:** FROZEN — never modify (event realization lives in `production/`, which is extendable with authorization).
