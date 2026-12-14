# BLOCK 09 — Preprocessing (`+preprocessing`)

- **Purpose (source-verified "Block 9"):** turn raw realistic telemetry into estimator-ready, contract-conformant, quality-flagged data with full audit preservation.
- **Source:** `+preprocessing/` — 20 files, 324 functions (largest package). **Protection status: protected — never modify without explicit authorization.**
- **Pipeline (`PreprocessRun.m`):** validate config → resolve run via `InspectRun` (registry `FinalRunDirectory`; stale metadata paths never trusted) → eligibility enforcement (unregistered runs need `Options.ApproveUnregistered`; `WorkingRuns/FailedRuns` refused; `RunDirectory` override never counts as approval) → ingestion `LoadSensorData` → `NormalizeSensorSchema` → `NormalizeSensorUnits` (µT→T etc.) → `ProcessSensorTimestamps` → `InspectSensorQuality` → `DetectSensorOutliers`/`QualityFlags` → optional `BuildAlignedSensorData` (causal ZOH, default off) → `ExportPreprocessedData` + `BuildPreprocessingReport`.
- **Output:** `production/Preprocessed/<RunID>/<PreprocessID>/` (revisioned; consumed by Block 10).
- **Contracts:** `SensorDataContracts.m` — canonical fields/units/scales per stream (see [../DATA_FLOW.md](../DATA_FLOW.md)); `RateFallback_Hz` mirrors `SensorConfig` and is never proof of historical rates (provenance chain: recorded config → measured timestamps → code default).
- **Timestamp semantics (verified):** original rows never created/deleted/interpolated or reordered; duplicates keep first (`DuplicateTimestampLater` on later rows); backward jumps/gaps/non-finite times detected on original adjacency before duplicate exclusion; discontinuities segment the stream (availability outages do **not** split segments); gap policy OR of absolute/relative thresholds.
- **Row fields (three distinct):** `RowValid` (structural), `MeasurementValid` (finite values), `Available` (sensor-reported).
- **GNSS-loss behavior:** availability rows flagged `SourceAvailable=false`/`Unavailable`; estimator handles degradation (Block 10); reacquisition = normal rows again.
- **Validation mechanisms:** in-package suites `RunPreprocessingTests.m`, `RunPreprocessingStressTests.m` (failure-path injection via `Options.TestFailureInjection`), plus per-run `BuildPreprocessingReport`.
- **Interfaces to Block 10:** exported artifacts + report; `LoadPreprocessedRun`/`ValidatePreprocessedRun` on the estimation side consume them.
- **Known limitations:** alignment is optional and off by default (estimator uses native-rate events); no resampling/interpolation is performed anywhere (by design).
