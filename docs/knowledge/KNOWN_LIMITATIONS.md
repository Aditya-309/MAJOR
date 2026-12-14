# KNOWN_LIMITATIONS

Verified limitations with evidence. Each entry: statement, evidence, impact.

- **L-01 Research software, not certified.** No operational, safety-of-flight or certification claims (README "Current validated performance and operating limitations"). Impact: results are validation evidence only.
- **L-02 S5 attitude-NEES inconsistency is unresolved.** Root cause identified: magnetometer observability null direction — rotation about the magnetic body direction B is unobservable from mag+GNSS; requires a state change to fix (forbidden at present). Evidence: robustness-cycle analysis (external, `MAJOR_ARCHIVE/Evidence/STAT_ACCEPT_2026-12-10/`). Impact: per-axis attitude consistency claims must be qualified; do not report S5 attitude NEES as passing.
- **L-03 Weakly observable inertial biases.** Individual accel/gyro bias estimates are not directly observable from the sensor set; consider-parameter propagation makes covariance honest but does not make the estimates observable (README; `InitializeConsider.m`). Impact: bias-state accuracy claims are invalid; only aggregate consistency is meaningful.
- **L-04 Correlated-sample statistics.** NEES/NIS over sequential flight timestamps are correlated; effective-sample-size corrections applied (`CalculateNISPerType.m`) but statistics remain indicative of a single flight, not guarantees (README).
- **L-05 Flat-Earth navigation model.** No Earth rotation/transport-rate terms; valid only for short (≤300 s), low-velocity (<10 m/s), low-latitude flights (`StateTransitionModel.m` header). Impact: Block 11 long-outage designs must not extend flight duration assumptions without revisiting.
- **L-06 Limited measurement set.** Magnetometer = sole attitude reference (plus GNSS); air data not fused (D-05). During GNSS outages the filter is effectively IMU + mag. Impact: this is exactly the Block 11 problem space; see `blocks/BLOCK_11_READINESS.md`.
- **L-07 Working-tree documentation inconsistency (2026-12-12).** `ekfukfrunss.txt` and `production/testrunscripts.txt` are **deleted in the working tree (uncommitted)** while `README.md:84-85,140` still calls them preserved historical scripts (byte-identical). Impact: historical-script provenance is ambiguous until the user resolves (commit deletions or restore). Untracked third change: `ValidationLab/RunMonteCarlo.m` +9 lines (creates external `ValRoot` workspace dir if missing).
- **L-08 Monte Carlo statistical acceptance is external.** Held-out MC 100/100 seeds (725001+), NEES 20.3 / coverage 98.9% / RMSE 0.671, battery 8/8 and 168-check suite are **reported** results living in `MAJOR_ARCHIVE`; not reproducible from the active repository alone and not re-run for this map.
- **L-09 Scenario 7 is not a crash model.** `SimulatedControlFailure` is explicitly not a validated real-world crash/failure model (`ScenarioConfig.m` header).
- **L-10 SensorHealthMonitor limits.** Diagnostic aid only — not a safety monitor, no operational guarantee (README); `ImuStatus` is an inference from mag-vs-GNSS status, not an identification (`SensorHealthMonitor.m` header).
- **L-11 MATLAB packaged-classdef limitation.** Curvature-radius helpers not callable from packaged classdef (demonstrated defect) — estimator recomputes them locally from frozen constants (`ConvertLLA2NED.m:43-93`). Impact: duplicated formula code; Block 2 stays frozen.
- **L-12 Excluded synthetic fixtures.** Three `fake*.m` files under `production/Preprocessed/TestArtifacts/Phase3Fixtures/DependencyFixture/` are test fixtures and are excluded from the dependency graph and source manifest by design.
- **L-13 Graphify unavailable for MATLAB.** No verified MATLAB `.m` support (Objective-C misparse risk) and no CLI installed; the local extractor is regex-based for structure only — semantic conclusions in these documents come from targeted source reading. The 257 unresolved qualified call kinds (584 sites) and 19 dynamic-dispatch sites are **classified automatically** in `graph/unresolved_classification.json` (`maintenance/classify_unresolved.py`; totals are computed from the recorded data by the script and cross-footed by `validate_knowledge_map.py`, never hardcoded): **242 kinds / 559 sites** are parser limitations (struct-field indexing `S.Field(...)`, proven by non-call usage of the field name), **4 kinds / 6 sites** are function-handle-field invocations (dynamic dispatch: `Binding.Jacobian` ×3, `Binding.Meas`, `Binding.MeasBuilder`, `NoiseModels.QHandle`), **8 kinds / 11 sites** are Java runtime interop (external: `java.io.File`, `java.security.MessageDigest`, `java.nio.file.Files`), **3 kinds / 8 sites** are MATLAB built-ins (`containers.Map`, `matlab.lang.makeValidName`, `codetools.requiredFilesAndProducts`). The **19 dynamic sites are counted separately** (never as call kinds): 9 MATLAB built-in function handles, 9 internal resolvable handles (`@noisemodels.*`, `@runOneChain`), 1 string `eval` in a test utility. Call kinds and dynamic sites are separate populations in `summary` (`call_kinds` / `call_sites` / `dynamic_sites` / `totals`); per-entry `sites` = `code_sites` + `string_sites` for every entry. **Potentially missing dependencies: none (0).**

## 2026-12-14 additions

- Position RMSE reporting convention: PositionRMSE_m components are
  N/E/D; horizontal = hypot(N,E), vertical = |D|, 3D = norm. Earlier
  GUI reporting showed components under H/V labels (fixed).
- Magnetometer aiding does NOT always improve navigation: the 30-s and
  120-s denial experiments showed benefits, the 180-s experiment
  (EXP_20261214_025535) showed slight position-performance deterioration
  with magnetometer aiding. The three experiments are not a controlled
  outage-duration sensitivity study (different source flights and noise
  realizations).
- Recovery classification: operational recovery uses accepted GNSS
  updates + dwell; only renewed GNSS-service loss interrupts it. A
  synthesized magnetometer window is accounted separately and does not
  interrupt GNSS recovery.
- Scenario coverage: only scenarios 1 (MC generation + registered
  replay) and 7 (registered replay) have full runtime acceptance;
  scenarios 2-6 are configuration-path validated only.
- Block 12 export does NOT provide exact filter-state restart; physical
  simulation branching is future work.
- Branch workspace absolute paths under AppData/Local/Temp are
  provenance records only; required estimation outputs are preserved in
  MAJOR_ARCHIVE/ResilienceWorkspaces (WORKSPACE_PROVENANCE.json in each
  experiment).
