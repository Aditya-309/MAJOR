# PROJECT_CONTEXT — startup document (read this first)

**Project:** Adaptive Flight State Reconstruction and Trajectory Estimation (MATLAB R2024b + JSBSim 1.3.1, Cessna 172P `c172p`). Generate a flight with realistic multi-sensor corruption, preprocess measurements, reconstruct the aircraft state with a 15-state EKF/UKF, and report statistical accuracy/consistency. No AI/ML anywhere.

**Knowledge map:** this file is the compact entry point. Detailed docs live in `docs/knowledge/` ([INDEX.md](INDEX.md)). Freshness check: `python docs/knowledge/maintenance/update_knowledge_map.py check` (report says STALE → run `update` and review flagged docs).

## Architecture in one paragraph

Ten MATLAB packages implement the pipeline: scenario (`+flightscenario`, Block 6) → JSBSim ground truth (`+groundtruthtelemetry`, Block 7, 200 Hz) → ideal sensors (`+sensormodels`, Block 4) → noise/bias (`+noisemodels`, Block 5) → realistic sensors (`+sensorsimulation`, Block 8) → preprocessing/alignment/quality (`+preprocessing`, Block 9) → 15-state EKF/UKF reconstruction + smoothing + evaluation + reports (`+estimation`, Block 10). `+coordinates` (Block 2) and `+dynamics` (Block 3) supply conventions/transforms and supporting dynamics; `+config` (Block 1, inferred label) holds aircraft constants. Runtime outputs: `production/Runs|Preprocessed|Estimation/`, registry `production/RunRegistry.json` (protected).

## Primary launcher

`RunFullPipeline.m` — interactive menu (no args) or programmatic `RunFullPipeline(Options)` dispatching `Operation` = `FullPipeline` (default) / `GenerateOnly` / `PreprocessExisting` / `EstimateExisting` / `PreprocessAndEstimate` / `ViewResults` / `BrowseRuns`. Setup: `cd('<root>'); addpath(pwd); addpath(fullfile(pwd,'production'))`. Explicit calls are non-interactive and suitable for Block 11/12 integration.

## Production estimator configuration

15-state EKF **and** UKF (Sensor Fusion Toolbox `trackingEKF`/`trackingUKF`, R2024b): `x = [pN pE pD, vN vE vD, roll pitch yaw, bax bay baz, bgx bgy bgz]`. UKF sigma points α=1e-3, β=2, κ=0. Non-estimated **consider channel** (Schmidt-Kalman): `c = [b_gm(3); s_a(3); s_g(3)]` (GNSS GM position bias, IMU scale factors) propagated into covariance. Optional 18/21-state GNSS-bias models exist in `+estimation/StateDefinition.m` but production **rejects** them (15-state only). Magnetometer = optional attitude update; **air data is diagnostic-only, never fused**.

## Conventions (frozen)

SI units; WGS-84; local **NED** navigation frame anchored at the run origin (flat-Earth: no Earth rotation/transport rate — documented limit ≤300 s, <10 m/s flights); body axes [X fwd, Y right, Z down]; **ZYX** Euler (roll/pitch/yaw), quaternion scalar-first **[w x y z]**; magnetic field in **T** (source µT × 1e-6); first-order Euler integration with piecewise-constant (ZOH) IMU input over **actual** event-to-event dt.

## Frozen / protected boundaries

- Blocks 1–8 source packages are **frozen** (`+preprocessing` is also protected). Never modify.
- `production/Runs/`, `production/Preprocessed/`, `production/Estimation/`, `RunRegistry.json` are protected outputs.
- Historical archives (never regenerate, never edit): `MAJOR_ARCHIVE` sibling directory.
- Git: local commits only; no remote operations. Current roadmap (Blocks 11 GPS-denied navigation & robustness → 12 interactive what-if simulation → 13 dashboard) is development only; hidden-state/parameter estimation stays **out of scope**.

## Current phase and key limitations

Blocks 1–10 complete and validated (FINAL ROBUSTNESS cycle 2026-12-11, `main @ 93ee269`). **Block 11 implemented 2026-12-13** in `+resilience/` (GPS-denied navigation & adaptive robustness: matched branch experiments, causal mode/recovery diagnostics, MC statistics, GUI laboratory, Block 12 handoff; T01–T14 acceptance executed — see [blocks/BLOCK_11.md](blocks/BLOCK_11.md)), awaiting independent review. Working tree holds the pre-existing uncommitted changes (see [SESSION_HANDOFF.md](SESSION_HANDOFF.md)) plus the new `+resilience/` package and knowledge docs. Research/validation software — not certified, no operational claims. Known S5 attitude-NEES limitation: magnetometer observability null direction (rotation about body B); weakly observable biases rely on consider propagation; NIS/NEES statistics use correlated samples (indicative only). Full list: [KNOWN_LIMITATIONS.md](KNOWN_LIMITATIONS.md).

## Established workflow rules

Search before reading; targeted line ranges over whole files; git diffs over full contents; never ingest MAT/CSV/telemetry/log outputs into context (compute stats locally); exclude generated artifacts from exploration; MATLAB `.m` is **MATLAB** (never let tooling parse it as Objective-C); knowledge map updates are incremental (`update` command), never full re-audits. Verify estimator claims against source, never from documentation alone.

## 2026-12-14

Blocks 1-11 complete and frozen after final closure (selective archival
to MAJOR_ARCHIVE; normal production storage preserved; knowledge map
refreshed: 185 .m files, 956 functions). Central launcher
RunFullPipeline.m covers resilience operations 8-13 and estimator
selection.
