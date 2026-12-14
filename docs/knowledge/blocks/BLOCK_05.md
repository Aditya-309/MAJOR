# BLOCK 05 — Sensor error models (`+noisemodels`)

- **Purpose (source-verified "authoritative Block 5 configuration"):** the single source of truth for sensor noise, bias and scale-factor parameters, plus deterministic independent RNG streams.
- **Source:** `+noisemodels/` — 15 files, 20 top-level functions.
- **Key functions:** `SensorNoiseConfig` (authoritative parameters), `BuildSensorNoiseModels` (assembles `NoiseModel`/`BiasModel`/`ScaleFactorModel` function handles per sensor), `GNSSNoiseModel`, `GNSSBiasModel` (Gauss-Markov position bias σ=[0.30 0.30 0.45] m, τ=60 s), `IMUNoiseModel`, `IMUBiasModel` (turn-on bias + in-run bias random walk), `IMUScaleFactorModel`, `MagnetometerNoiseModel`, `AirspeedNoiseModel`, `GenerateSensorNoise`/`ApplySensorNoise`, `DeriveStreamSeed`, `MakeAxisStreams`, `RandnAxes`, `ValidateSensorNoiseConfig`.
- **Math:** Gauss-Markov and random-walk processes per axis; scale factors constant per flight; Block 10 re-derives bias-RW diffusion by initial-variance-rate matching (see [../MATHEMATICS.md](../MATHEMATICS.md)).
- **Determinism:** per-sensor/axis independent streams from derived seeds — reproducible runs; default generation seed 20261210 (launcher).
- **Consumers:** Block 8 (injection), Block 9 (contract provenance), Block 10 (`BuildNoiseModels` Q/R with `NoiseModels.Provenance`; consider parameters read `SensorNoiseConfig` sigmas).
- **Dynamic dispatch note:** `BuildSensorNoiseModels` binds models via `@noisemodels.*` handles — statically resolvable; listed in `dynamic_sites` of the manifest.
- **Known limitations:** error models are textbook-level (no vibro-inertial, no atmospheric refraction, no multipath detail).
- **Upstream:** Block 4. **Downstream:** Blocks 8, 9, 10.
- **Freeze status:** FROZEN — never modify.
