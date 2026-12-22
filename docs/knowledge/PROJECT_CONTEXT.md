# PROJECT_CONTEXT — startup document (read this first)

**Blocks 1–12 frozen; Block 13 accepted by the owner.** Start [VYOMAYAN](BLOCK13_MANUAL.md) from MAJOR. See [closure evidence](BLOCK13_EVIDENCE.md) and the [Block 12 record](BLOCK12_CLOSURE.md). The administrative freeze is bound to `../MAJOR_ARCHIVE/B13_Close/closure.json`, not to a GUI test count. **T12-10 FAIL — 117.67455 m** is retained.

**Project:** Adaptive Flight State Reconstruction and Trajectory Estimation (MATLAB R2024b + JSBSim 1.3.1, Cessna 172P `c172p`). Generate a flight with realistic multi-sensor corruption, preprocess measurements, reconstruct the aircraft state with a 15-state EKF/UKF, and report statistical accuracy/consistency. No AI/ML anywhere.

**Knowledge map:** this file is the compact entry point. Detailed docs live in `docs/knowledge/` ([INDEX.md](INDEX.md)). Freshness check: `python docs/knowledge/maintenance/update_knowledge_map.py check` (report says STALE → run `update` and review flagged docs).

## Architecture in one paragraph

The core pipeline uses ten MATLAB packages: scenario (`+flightscenario`, Block 6) → JSBSim ground truth (`+groundtruthtelemetry`, Block 7, 200 Hz) → ideal sensors (`+sensormodels`, Block 4) → noise/bias (`+noisemodels`, Block 5) → realistic sensors (`+sensorsimulation`, Block 8) → preprocessing/alignment/quality (`+preprocessing`, Block 9) → 15-state EKF/UKF reconstruction + smoothing + evaluation + reports (`+estimation`, Block 10). `+coordinates` (Block 2) and `+dynamics` (Block 3) supply conventions/transforms and supporting dynamics; `+config` (Block 1, inferred label) holds aircraft constants. Runtime outputs: `production/Runs|Preprocessed|Estimation/`, registry `production/RunRegistry.json` (protected).

`+resilience` (11) evaluates navigation faults and recovery. `+simulation` (12) branches physical and navigation histories, reconstructs EKF/UKF tracks and propagates short-horizon estimates with analytical and empirical uncertainty. Active records are in `production/Simulation`; verified handoff inputs remain in `imports/Block11`. Workspace strings in saved results are historical only.

## Launchers

**Recommended:** `VYOMAYAN.m` and `+vyom/+ui/`. The owner moved `temp/` and `tests13/` directly into the sibling `MAJOR_ARCHIVE/`. Neither is a runtime dependency. Do not restore old work files or add archived development trees to the MATLAB path.

`RunFullPipeline.m` — interactive menu (no args) or programmatic `RunFullPipeline(Options)` dispatching `Operation` = `FullPipeline` (default) / `GenerateOnly` / `PreprocessExisting` / `EstimateExisting` / `PreprocessAndEstimate` / `ViewResults` / `BrowseRuns`. Setup: `cd('<root>'); addpath(pwd); addpath(fullfile(pwd,'production'))`. Menus 8–11 manage resilience, 12–13 show project and archive information, 14 opens the flight lab and 15 its linked Library. GUI calls open windows. See [interfaces](INTERFACES.md) for ID-based loading.

## Production estimator configuration

15-state EKF **and** UKF (Sensor Fusion Toolbox `trackingEKF`/`trackingUKF`, R2024b): `x = [pN pE pD, vN vE vD, roll pitch yaw, bax bay baz, bgx bgy bgz]`. UKF sigma points α=1e-3, β=2, κ=0. Non-estimated **consider channel** (Schmidt-Kalman): `c = [b_gm(3); s_a(3); s_g(3)]` (GNSS GM position bias, IMU scale factors) propagated into covariance. Optional 18/21-state GNSS-bias models exist in `+estimation/StateDefinition.m` but production **rejects** them (15-state only). Magnetometer = optional attitude update; **air data is diagnostic-only, never fused**.

## Conventions (frozen)

SI units; WGS-84; local **NED** navigation frame anchored at the run origin (flat-Earth: no Earth rotation/transport rate — documented limit ≤300 s, <10 m/s flights); body axes [X fwd, Y right, Z down]; **ZYX** Euler (roll/pitch/yaw), quaternion scalar-first **[w x y z]**; magnetic field in **T** (source µT × 1e-6); first-order Euler integration with piecewise-constant (ZOH) IMU input over **actual** event-to-event dt.

## Frozen / protected boundaries

- Protect all twelve packages, runtime imports and existing registries. Require explicit authorization for any change.
- `production/Runs/`, `production/Preprocessed/`, `production/Estimation/`, `RunRegistry.json` are protected outputs.
- Historical archives (never regenerate, never edit): `MAJOR_ARCHIVE` sibling directory.
- Git: local commits only; no remote operations. Block 13 adds presentation and managed calls only; hidden-state/parameter estimation stays **out of scope**.

## Current phase and key limitations

See [release evidence](BLOCK12_CLOSURE.md) and [Block 11](blocks/BLOCK_11.md). Research/validation software — not certified, no operational claims. Known S5 attitude-NEES limitation: magnetometer observability null direction (rotation about body B); weakly observable biases rely on consider propagation; NIS/NEES statistics use correlated samples (indicative only). Full list: [KNOWN_LIMITATIONS.md](KNOWN_LIMITATIONS.md).

## Established workflow rules

Search before reading; targeted line ranges over whole files; git diffs over full contents; never ingest MAT/CSV/telemetry/log outputs into context (compute stats locally); exclude generated artifacts from exploration; MATLAB `.m` is **MATLAB** (never let tooling parse it as Objective-C); knowledge map updates are incremental (`update` command), never full re-audits. Verify estimator claims against source, never from documentation alone.

## 2026-12-14

Blocks 1-11 complete and frozen after final closure (selective archival
to MAJOR_ARCHIVE; normal production storage preserved; knowledge map
refreshed: 185 .m files, 956 functions). Central launcher
RunFullPipeline.m covers resilience operations 8-13 and estimator
selection.
