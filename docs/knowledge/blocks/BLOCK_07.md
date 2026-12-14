# BLOCK 07 — Ground-truth generation (`+groundtruthtelemetry`)

- **Purpose (source-verified "Public entry point for Block 7"):** generate validated 200 Hz flight ground truth via **JSBSim 1.3.1** (Cessna 172P `c172p`, installed at `C:\Users\lalit\AppData\Local\JSBSim`), convert to project conventions and validate.
- **Source:** `+groundtruthtelemetry/` — 11 `.m` files (+ `Runs/` JSBSim working data).
- **Pipeline (header of `GenerateGroundTruth.m`):** `Scenario + Timeline → BuildJSBSimRun → (BuildJSBSimScript/Initialization/Output → RunJSBSim) → ConvertGroundTruthState → DetectTermination → ValidateGroundTruthState/ValidateGroundTruthTelemetry → BuildGroundTruthTelemetry`.
- **Inputs:** frozen Block 6 `Scenario`, `Timeline`. **Outputs:** immutable ground-truth struct in SI / NED / Body / WGS-84 / ZYX / `[w x y z]`.
- **Data dependencies:** JSBSim external binary + `c172p` model files (outside the repo); run outputs under `+groundtruthtelemetry/Runs/` (generated, excluded from the dependency graph).
- **Timing:** 200 Hz truth sampling; `DetectTermination` handles flight end (incl. crash/failure scenarios).
- **Validation mechanisms:** `ValidateGroundTruthState`, `ValidateGroundTruthTelemetry` (interface conformance to the frozen contract consumed by `GenerateIdealIMU` — "actual frozen Block 7 GroundTruth interface").
- **Known limitations:** depends on external JSBSim install; truth quality = JSBSim model fidelity (not validated against real flight data).
- **Upstream:** Block 6. **Downstream:** Blocks 4, 8 (truth for sensors), Block 10 (evaluation only, gated).
- **Freeze status:** FROZEN — never modify.
