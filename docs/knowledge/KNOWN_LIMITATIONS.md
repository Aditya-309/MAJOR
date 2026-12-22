# KNOWN_LIMITATIONS

**Owner-approved Block 13:** synchronous computation, serial publishing, archive restrictions and tooltip fallbacks remain. Cached laboratory switches measured 91.53 ms median and 244.20 ms p95; initial openings can take seconds. Forecasting uses causal forward estimates over 0.1–5 s within remaining ticks. See [workstation evidence](BLOCK13_EVIDENCE.md). **T12-10 FAIL — 117.67455 m** is unchanged.

Block 12 correction: the native 5 ms case fires trim at 2.005 s and releases the window at 22.005 s, unlike the 10 ms case at 2 and 22 s. Matching **all** switches reduces the 10/5 ms full-span maximum to 0.3085 m but does not repair or change existing sources. Both inspected S1 runs reset by −13.36869 m vertically at trim. A break in displayed polylines is not deleted data. Use 3 s or later for edits. The native criterion remains failed. [Scope, regression and evidence](BLOCK12_CORRECTIONS.md).

Block 12 usability/storage: historical experiments live in a read-only archive and do **not** appear in the default active list; branch/cache lookups therefore cannot reuse them without explicit archive access. `Manifest.SHA256` is a documented content digest, not raw-file SHA-256 (raw hashes are recorded separately only for new experiments). EKF step corrections at estimator start, during GNSS outages and at the final sample are inherited estimator behavior and are presented without smoothing. `production/Simulation.zip` is a user-uploaded file added after the protected baseline: the integrity guard flags it and this work never modified it. [Usability correction evidence](BLOCK12_USABILITY.md).

Block 12: [scope and numerical limitations](blocks/BLOCK_12.md). The <10 m/s flat-Earth restriction still applies to inherited navigation. Follow now translates a fixed-axis scene, reducing the observed event-loop stalls. Layered graphics still delay event processing, and synchronous computation pauses playback. Timer updates and forced frame captures do not establish a sustained 20-30 rendered FPS. See [measurements](BLOCK12_CORRECTIONS.md#responsiveness). The owner confirmed human testing and GUI acceptance. **T12-10 FAIL: 117.67455 m** remains a release limitation; [closure record](BLOCK12_CLOSURE.md).

Verified limitations with evidence. Each entry: statement, evidence, impact.

- **L-01 Research software, not certified.** No operational, safety-of-flight or certification claims (README "Current validated performance and operating limitations"). Impact: results are validation evidence only.
- **L-02 S5 attitude-NEES inconsistency is unresolved.** Root cause identified: magnetometer observability null direction — rotation about the magnetic body direction B is unobservable from mag+GNSS; requires a state change to fix (forbidden at present). Evidence: robustness-cycle analysis (external, `MAJOR_ARCHIVE/Evidence/STAT_ACCEPT_2026-12-10/`). Impact: per-axis attitude consistency claims must be qualified; do not report S5 attitude NEES as passing.
- **L-03 Weakly observable inertial biases.** Individual accel/gyro bias estimates are not directly observable from the sensor set; consider-parameter propagation makes covariance honest but does not make the estimates observable (README; `InitializeConsider.m`). Impact: bias-state accuracy claims are invalid; only aggregate consistency is meaningful.
- **L-04 Correlated-sample statistics.** NEES/NIS over sequential flight timestamps are correlated; effective-sample-size corrections applied (`CalculateNISPerType.m`) but statistics remain indicative of a single flight, not guarantees (README).
- **L-05 Flat-Earth navigation model.** No Earth rotation/transport-rate terms; valid only for short (≤300 s), low-velocity (<10 m/s), low-latitude flights (`StateTransitionModel.m` header). Impact: Block 11 long-outage designs must not extend flight duration assumptions without revisiting.
- **L-06 Limited measurement set.** Magnetometer = sole attitude reference (plus GNSS); air data not fused (D-05). During GNSS outages the filter is effectively IMU + mag. Impact: this is exactly the Block 11 problem space; see `blocks/BLOCK_11_READINESS.md`.
- **L-07 Local worktree differences.** The pre-existing `ValidationLab/RunMonteCarlo.m` workspace change and deletions of `ekfukfrunss.txt` and `production/testrunscripts.txt` are unrelated to Block 12. They are not part of this release. Published maps describe committed sources; local refreshes include working-tree changes.
- **L-08 Monte Carlo statistical acceptance is external.** Held-out MC 100/100 seeds (725001+), NEES 20.3 / coverage 98.9% / RMSE 0.671, battery 8/8 and 168-check suite are **reported** results living in `MAJOR_ARCHIVE`; not reproducible from the active repository alone and not re-run for this map.
- **L-09 Scenario 7 is not a crash model.** `SimulatedControlFailure` is explicitly not a validated real-world crash/failure model (`ScenarioConfig.m` header).
- **L-10 SensorHealthMonitor limits.** Diagnostic aid only — not a safety monitor, no operational guarantee (README); `ImuStatus` is an inference from mag-vs-GNSS status, not an identification (`SensorHealthMonitor.m` header).
- **L-11 MATLAB packaged-classdef limitation.** Curvature-radius helpers not callable from packaged classdef (demonstrated defect) — estimator recomputes them locally from frozen constants (`ConvertLLA2NED.m:43-93`). Impact: duplicated formula code; Block 2 stays frozen.
- **L-12 Excluded synthetic fixtures.** Three `fake*.m` files under `production/Preprocessed/TestArtifacts/Phase3Fixtures/DependencyFixture/` are test fixtures and are excluded from the dependency graph and source manifest by design.
- **L-13 Static extraction is approximate.** MATLAB `.m` is parsed as MATLAB structure, not Objective-C. See `graph/unresolved_classification.json` for the current computed counts and call-site evidence. Property indexing, test methods, Java/.NET interop and dynamic dispatch are distinct. `maintenance/classify_unresolved.py` classifies qualified calls and dynamic sites separately; `validate_knowledge_map.py` checks the arithmetic. Static coverage cannot prove that all runtime inputs exist.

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
