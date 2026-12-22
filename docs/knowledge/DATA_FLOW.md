# DATA_FLOW — provenance, contracts and runtime artifacts

**VYOMAYAN:** preview → explicit load → verify immutable source tuple → display. A separate draft → confirmation → serialized backend request → verification selects new IDs. An earlier successful stage survives later failure. No production result is written directly by the presentation layer. See [Block 13](BLOCK13_ARCHITECTURE.md).

Block 12 reads registered truth, metadata and scenario definitions; regenerates JSBSim XML in fresh local workspaces; checks replay before branching. Separate committed IDs under `production/Simulation` feed the [read-only export](BLOCK13_HANDOFF.md). No new source registrations. `imports/Block11` supplies verified MAT/report pairs for eligible handoffs. `temp/Block12Work` is allocated on demand and never used to reopen a saved ID. See the [storage audit](BLOCK12_CLOSURE.md).

## Quantity provenance (measured / simulated / derived / corrupted / truth-only)

| Quantity | Category | Producer | Notes |
|---|---|---|---|
| Aircraft state (p,v,attitude, rates) | **ground truth only** | Block 7 JSBSim (`ConvertGroundTruthState`) | Never a measurement; used by sensor generation and (gated) evaluation |
| GNSS position (LLA/NED) | simulated → **corrupted** | Block 4 `GenerateIdealGNSS` → Block 5 GM bias + noise → Block 8 | Gauss-Markov position bias σ=[0.30 0.30 0.45] m, τ=60 s (`+estimation/InitializeConsider.m`) |
| GNSS NED velocity | simulated → **corrupted** | same chain (noise; optional constant velocity-bias model) | |
| Accelerometer specific force | simulated → **corrupted** | Block 4 `GenerateIdealIMU`: `f_b = dv_b/dt + ω_b×v_b − g_b` | turn-on bias, in-run bias RW, scale factor (Block 5) |
| Gyroscope angular rate | simulated → **corrupted** | same chain | |
| Magnetic field (body, T) | simulated → **corrupted** | Block 4 `GenerateIdealMagnetometer` (WMM epoch 2024) | source µT, canonical T (`SensorDataContracts`) |
| True airspeed, dynamic pressure | simulated → **corrupted** | Block 4 `GenerateIdealAirData` (uses Block 6 wind) | **diagnostic-only in Block 10 — never fused** |
| Sample times/availability | simulated + **event-modified** | Block 6 timelines; `production/ApplyScenarioSensorEvents.m` | GPS outage sets `GNSS.Available=false` in window |
| Wind profile | **truth-side input** | Block 6 `WindProfile` | no estimator wind state |

## Processing chain and per-stage contracts

1. **Generation** → `production/Runs/Run_<nnn>_<YYYYMMDD_HHMMSS>/`: ground-truth telemetry, ideal + realistic sensor CSV/MAT files, `RunMetadata`, generation provenance (incl. `EventReport` for applied events). Registered in `production/RunRegistry.json` by `RegisterProductionRun`.
2. **Block 9 preprocessing** (`PreprocessRun`) → `production/Preprocessed/<RunID>/<PreprocessID>/`:
   - Ingestion (`LoadSensorData`) → schema normalization (`NormalizeSensorSchema`) → unit normalization (`NormalizeSensorUnits`; µT→T etc., per `SensorDataContracts` channel table) → timestamp validation/segmentation (`ProcessSensorTimestamps`) → quality inspection (`InspectSensorQuality`) → outlier detection (`DetectSensorOutliers`, `QualityFlags`) → optional causal ZOH alignment (`BuildAlignedSensorData`, default **off**) → export (`ExportPreprocessedData`) + `BuildPreprocessingReport`.
   - Row semantics (verified): original rows never created/deleted/interpolated; **RowValid** (structural), **MeasurementValid** (data finiteness), **Available** (sensor-reported) are three distinct fields; duplicate timestamps keep the first (later rows flagged `DuplicateTimestampLater`); gaps flagged via absolute OR relative threshold; availability outages **never** split segments and never change RowValid (`InspectSensorQuality.m` header).
3. **Block 10 estimation** (`RunStateReconstruction`) → `production/Estimation/<RunID>/<EstimationID>/`: `EstimationReport.json`, state/innovation CSVs, diagnostics, figures (`ExportEstimationResults`), plus evaluation metrics when ground-truth evaluation is enabled.

## ID grammars (resolved by `+estimation` tooling)

- `RunID`: `Run_<nnn>_<YYYYMMDD_HHMMSS>` (registry identity)
- `PreprocessID`: preprocessing revision under `Preprocessed/<RunID>/` (see `+preprocessing/InspectRun.m`)
- `EstimationID`: `<RunID>__ES_<yyyymmdd_HHMMSS>_<nn>` (`GetEstimationReport.m` header) — strictly read-only resolution, no silent substitution.

## Missing / returning measurements

- **GNSS disappears:** rows get `Available=false` (scenario event) → Block 9 marks `SourceAvailable=false` → Block 10 timeline marks events ineligible → filter propagates on IMU only (degraded navigation), recording every skipped update with its reason (`RunFilter.m` validity policy).
- **GNSS corrupted (outliers/bias):** Block 9 outlier flags + chi-square innovation gate + `SensorHealthMonitor` CUSUM statuses (HEALTHY/DEGRADED/UNAVAILABLE).
- **GNSS returns:** eligibility resumes automatically at the measurement's own timestamp; recovery events recorded (no separate re-acquisition logic).

## Data excluded from context by policy

MAT files, telemetry CSVs, simulation outputs, logs, `production/` runtime trees, `MAJOR_ARCHIVE` datasets. Statistics must be computed locally; only compact summaries enter the model context. Dependency graphs exclude these artifacts; their schemas are documented by `+preprocessing/SensorDataContracts.m` (sensor CSV/MAT dialects) and `production/WriteRunMetadata.m`.
