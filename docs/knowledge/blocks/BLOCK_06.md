# BLOCK 06 — Flight scenarios (`+flightscenario`)

- **Purpose (source-verified "authoritative Block 6 scenario identity"):** canonical deterministic scenario definitions, control schedules, wind profiles and flight timelines for the C172P.
- **Source:** `+flightscenario/` — 6 files.
- **Public functions:** `ScenarioConfig(ScenarioSelector)` — 7 scenarios: 1 `StraightAndLevelCruise`, 2 `ControlledClimb`, 3 `CoordinatedTurn`, 4 `CombinedManeuver`, 5 `WindDisturbance`, 6 `GPSOutageReference`, 7 `SimulatedControlFailure` (explicitly not a validated crash model); also `BuildControlSchedule`, `SmoothControlProfile`, `BuildScenarioTimeline`, `WindProfile`, `ValidateScenario`.
- **Inputs/outputs:** selector (numeric 1–7 or name) → scenario struct independent of JSBSim property names; timeline struct consumed by Blocks 4/7.
- **Scenario events:** scenarios may declare `Events.GPSOutage` (window) — realized later by `production/ApplyScenarioSensorEvents.m` (Block 8 finalization step).
- **Assumptions:** deterministic, repeatable flights; wind is scenario-side truth (estimator has no wind state).
- **Timing:** scenario timeline drives the 200 Hz truth generation (Block 7) and per-sensor native rates (Block 4).
- **Validation:** `ValidateScenario` structural validation.
- **Known limitations:** 7 fixed scenarios only; no stochastic scenario generator.
- **Upstream:** — **Downstream:** Blocks 4, 7, 8 (event metadata), production drivers, ValidationLab (`ScenarioName`).
- **Freeze status:** FROZEN — never modify.
