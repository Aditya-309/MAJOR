# VYOMAYAN · Block 13 verification and owner review

## Owner acceptance and administrative closure · 22 December 2026

The owner completed manual acceptance and approved the corrected GUI, including the simplified five-document catalogue. Launch `VYOMAYAN.m` from MAJOR. The authoritative synchronization and freeze record is `../MAJOR_ARCHIVE/B13_Close/closure.json`, issued only after the remote main branch matches the release commit. Its companion `baseline13.json` and `BLOCK13_FINAL_REVIEW.zip` are administrative evidence, not runtime files. Earlier reports below are historical.

**Read-only smoke:** MATLAB 24.2.0.3212159 (R2024b) Update 9 found all nine readiness items and the c172p model. Home and seven modules opened. All five documents rendered. The owner run, preprocessing and estimation chain and `EXP_20261221_231314` loaded. SIM043 advanced from 2.00 to 2.71 s; Analysis opened with zero playback timers. SIM001 loaded from Archives with review disabled. Closing left zero timers. The harness first used an unsupported Text regular expression and then an inconclusive fixed-delay assertion. The successful run used exact labels and waited for actual cursor advancement. No app changes, publications or numerical reruns. Presence checks do not test licenses or a new JSBSim run.

**Protection:** The owner moved 568 files into `../MAJOR_ARCHIVE/temp/` (all SHA-256 matched) and 16 regression scripts into `../MAJOR_ARCHIVE/tests13/` (all matched the correction bundle). The owner deleted the 273,588-byte duplicate `docs.zip` (prior SHA-256 `f6051f0e6b7f4eb22a91fb8704e0b2feff4a7138c8aefaa236fb0ea40517d7f1`). The catalogue and matching manual edits are preserved. No rollback. Before closure documentation, the original and pre-correction guards reported 680 and 1,153 differences respectively. The original comparison includes the earlier owner experiments. The relocation-aware audit found no unapproved changes. README is an authorized subsequent documentation change.

All 273 frozen package files and 25 retained imports matched the Block 12 inventory, as did the unchanged launcher and logo against their protection hashes. The three registry changes since Block 12 correspond to the previously verified owner additions. All 1,947 production paths in the pre-correction comparison matched, including workspace aliases. The older 19,802 archive entries were checked by path, size and modification time only; the freeze records and relocated files were separately hashed. No protected data belong in the Git commit.

**Research only, not certified. T12-10 FAIL — 117.67455 m** and S5 attitude-NEES inconsistency remain. Approval does not change the 15-state estimator, weak bias observability, air-data exclusion, correlated diagnostics, flat-Earth restrictions or causal 0.1–5 s GUI horizon. Cached lab p95 was 244.20 ms; initial visits may take seconds. See [timings](BLOCK13_CORRECTIONS.md). Archived tests reflect the earlier catalogue and original locations; do not run them in production.

## Owner correction pass · December 22, 2026

The owner completed A1–A8. See the [correction matrix](BLOCK13_CORRECTIONS.md), [read-only retest](BLOCK13_OWNER_TESTS.md) and sibling `VYOMAYAN_review_20261222/BLOCK13_REVIEW.zip`. This is a frontend regression report, not a repetition of all numerical acceptance tests. The original ZIP is preserved (SHA-256 `1144dcd01748aaa9eea62e58ed2993721375dc769b7e21867595ca0b520bba7f`). Review the new `matlab/` results, `screens/`, `FILE_CHANGES.tsv`, `protection/` and `SHA256SUMS` separately from earlier evidence.

**Two distinct comparisons.** The older baseline covers 21,969 files. The pre-correction snapshot covers 22,629. The difference is 660 additions plus three changes to existing registries and no removals. The owner run was appended without altering previous rows. Reconstructed old simulation registry and backup prefixes match their original hashes. SIM040 → SIM041 → SIM042 → SIM043 are linked in recorded order. Pre-existing work directories were retained; paths and timestamps alone cannot identify their creator. Archive verification covers paths, sizes and modification times only. Do not describe the original strict guard as passing against the post-owner tree.

### How to read the correction evidence

`matlab/records.txt` reports full result-file integrity checks on the five active simulations. Loading via the interface uses the existing compatibility check; the separate readback does not upgrade an archived source. `matlab/navigation.txt` covers the real active and archive selections, and `matlab/preview.txt` is the post-computation check in the original isolated sandbox, not a production run. The test of the relocated sandbox was rejected because the numerical fingerprint differed. It was not overridden.

`matlab/checks.txt` includes the initial ALIGN finding and the IMU reconstruction; `matlab/final.txt` is the later analyzer and warm-navigation result. `historical/correction-runs/` retains intermediate failures, including a driver targeting an ambiguous Forecast control and a playback press delayed until too little flight remained. See the matrix for timing attribution. The diagnostic press probe produced a recursive-close **test cleanup** warning after recording its observations. Its enclosed harness now deletes the test figure on error and closes explicitly on success. The application close/reopen test is separate. `historical/help/` is the earlier inventory, not a new count of unique controls.

The original guard returned **1** (663 expected differences); the unchanged guard with the independent pre-correction inventory returned **0** (no differences). Of 22,629 entries, 2,827 have content hashes and 19,802 are archive metadata only. `protection/ownerCorrections/owner-paths.tsv` names the entire delta, including 568 existing work files. No corrections were made to the production store, scientific code or previous review packages.

## Historical technical matrix · before A1–A8

14 PASS, 0 FAIL, 0 BLOCKED, 0 N/A at that checkpoint. The following guard results, counts, package paths and instructions refer to the earlier build only. They do not supersede the correction matrix or authorize publishing.

## Launch and evidence index

**Packaging record.** A different root `+vyom.zip` appeared after the original owner-preparation checks. Its 18 files matched the current frontend helpers byte for byte. With separate owner authorization, the archive was copied to `../VYOMAYAN_packaging_backup_85d21357db03/+vyom.zip` and verified before source removal and again afterward (SHA-256 `a96626d53351df0c00c4c55afd0fa90b557e5c17494e1a098d4aadc14f824648`). The unchanged guard and independent comparison then both returned zero differences. `historical/packaging-guard.txt` retains the initial exception; `protection/packmove.json` identifies the second backup. The original owner backup and prior review ZIP remain intact. No MATLAB tests or experiments were rerun for packaging. The outer ZIP hash is external to avoid circular checksums.

1. Start the configured MATLAB R2024b on Windows. Set Current Folder to the MAJOR project root. Do not add a second copy of the project to the path.
2. Open the root `VYOMAYAN.m` and click **Run**, or enter `VYOMAYAN` once. No further command-line input is necessary. Startup does not create a flight. Inspect **System → Readiness**, then **Quick start** or **Library → Active**.
3. Read [the manual](BLOCK13_MANUAL.md), [architecture](BLOCK13_ARCHITECTURE.md) and [checkpoint](BLOCK13_CHECKPOINT.md). The ZIP is a review snapshot, not an installable replacement for MAJOR. Do not extract over production or put its test sources on the MATLAB path.

In `BLOCK13_REVIEW.zip`, `matlab/limits-output.txt` is the new run. `matlab/matlab-results.txt` and `matlab/readback.txt` are retained earlier parity and readback evidence. `protection/` contains the original guard and current results; `historical/` preserves superseded records including the prior failure. `help/inventory.tsv` records repeated observations by source and build. `screens/01` through `screens/08` cover all eight modules; `screens/limits/` and `screens/lab/` contain additional views. `FILE_CHANGES.tsv` distinguishes this cycle from earlier work. `SHA256SUMS` covers every other member. No production or archive datasets are included.

## Current owner-preparation checks

R2024b Update 9, `tests13/verifyLimitations.m`: 1040×680 normal and 1536×792 maximized; Beginner and Research; four categories each. All 13 cards expose meaning and impact, with 13 extra technical sections in Research. Both failure notices were asserted on every page. The test exercised top/bottom scrolling, label wrapping and widths, F1, category retention, module changes, Run/PP/ES preservation and shutdown. Rendered inspections included compact scroll endpoints and maximized failure details. No overlapping or inaccessible card text was observed. The compact identity field shows only part of a long chain; copy it for the full ID. Other DPI settings and physical mouse feel still require owner review.

```text
Page checks 16 | captures 12 | help observations 232 | missing/unbound 0 | F1 cycles 4 | shutdown OK | playback timers 0
Owner guide opened through Documents, A1 and B9 present
SIM030 Flight View -> Limitations -> Flight View: ID and view preserved; timers 0
```

The first test measured label widths before layout settled. The harness now allows MATLAB to finish layout before checking widths. The harness also had an AGROW advisory for the bounded test-term list, explicitly annotated in source. Final checkcode findings: VYOMAYAN.m 0, limitationsPage.m 0, verifyLimitations.m 0. The two final lines above are separate read-only smoke checks. The lab source is unchanged against the prior verified package. No full matrix rerun. The owner accepts synchronous calls, temporary solver blocking, no mid-solver cancel and F1 option explanations in place of per-row hover. This is not acceptance of the application as a whole.

## Acceptance matrix

Historical results below are retained from the working checkpoint and previous implementation report, not represented as a fresh full-suite run. The targeted run used `tests13/verifyParity.m` on an existing simulation. Readback checked two existing sandbox revisions, not a new generation. Earlier full console transcripts are not reconstructed from code.

| Test | Verdict | Evidence, scope and limitations |
|---|---|---|
| T13-01 Startup | PASS | Earlier `Ready=1 found=9`; final GUI launched in R2024b U9. Dependency presence is not a licensing or model validation test. See Home and System captures. |
| T13-02 Backend workflows | PASS | Earlier isolated `T13 full verified 1 1 1`; generated run, independent PP and EKF, combined retry `Run_001_20261220_213308__ES_20261221_081436_01`, full Both and offline UKF smoothing. `exercisePublishing`, `verifyActions`, `verifySmoothing`. Some first attempts timed out; no rollback or rerun here. |
| T13-03 Generation | PASS | Fresh readback of S1 default and custom metadata, PP and ES links below. `M2-1` shows defaults. Custom evidence is the saved metadata and state readback, not a recreated screenshot. Seven choices exposed, not seven fresh flights. |
| T13-04 State | PASS | Earlier failed-ID preservation, Clear, source ancestry and archive interlock; new pose/clock persistence across tabs, camera changes and timeline seeking. The comparison selector does not reparent the loaded flight. |
| T13-05 Sensors | PASS | Earlier `Rendered native sensor curves identical: 12`. Availability vectors checked on native sensor times; preprocessing is separately identified. Missing data do not imply zero. See `inspectChoices`, `compareSaved`, Sensor capture. |
| T13-06 Reconstruction | PASS | Six active estimation revisions in earlier comparison; 60 timestamp/value vector pairs across sensor and position checks, maximum position delta 0 m. UKF-only smoothing had 3/3 exact position vectors, 14 populated choices. Fresh readback confirms 15 columns and unexecuted custom UKF. See NEES capture. |
| T13-07 Resilience | PASS | Earlier `Fault options exercised: 46`, matched experiment `EXP_20261220_215853`, serial `MC_20261220_221232` 2 valid, 0 failed; trial open/back exercised. Distinct interrupted `MC_20261220_220536_T101` retained as RUNNING in sandbox, not counted as a success. |
| T13-08 Laboratory | PASS | Earlier 36 analysis callbacks, physical/navigation/combined/forecast, both-filter overlay, 501-point offline preview, physical pairs 20/20. Targeted replay: five cameras, four layouts, step/play/pause, trim, layers, timing, separate pending form, cap, component plots and zoom. No new branch. |
| T13-09 Library | PASS | Earlier 71 active records, 437 archive entries, 3 failed simulation IDs; archive `B12_3eb8f17e-3c6d-466e-82f8-6d2e8434effd` loaded with branching disabled. Counts describe that inventory, not a guarantee that every stored record is scientifically eligible. |
| T13-10 Rendered GUI | PASS | R2024b `exportapp` at 1040×680 and 1320×760, visually inspected. Compact inner axes: 330.1×317.0 aircraft, 232.9×115.9 plan, 196.3×115.9 height. Orbit, shift translation, target zoom, reset and seek assertions passed. Human wheel/drag feel, high DPI and all monitors remain owner checks. |
| T13-11 Contextual help | PASS (technical) | 8,819 earlier observations plus 232 new (205 control-level and 27 option-level), zero missing. Repeated scopes, not distinct controls. Native tooltips are control-level; individual dropdown options are explained through F1. |
| T13-12 Execution | PASS | Earlier invalid fractional seed, review/cancel, failed loads and serialized publishing. Targeted navigation released pointer callbacks and left 0 playback timers. Long synchronous backend calls have no supported mid-solver cancel. |
| T13-13 Equivalence | PASS | Prior `Exact matched exports 36/36; scientifically compatible 28`. Earlier adapter sweep: 212 series checked; 12 unexecuted chains omitted. Fresh SIM030 exact comparisons 5/5 below. Equality to saved data is not scientific validity. No stored fingerprints were rewritten. |
| T13-14 Protection | PASS | Original unchanged guard exited 0 after authorized relocation. 21,969 matched; no modifications, removals or additions. Archive scope is metadata only. |

### Actual targeted results

`matlab/readback.txt` records the following output from saved records. Field order for extra severity is GNSS, IMU, airspeed, magnetometer. **Zero additional severity still includes nominal noise.**

```text
Default: ZYX15, GNSS bias flags 0 0
Run_001_20261221_075625 S1 VYOMAYAN | seed 20261210 | GNSS IMU airspeed mag (%): 0 0 0 0
PP Run_001_20261221_075625__PP_20261221_075638_01 | ES Run_001_20261221_075625__ES_20261221_080306_01
EKF width 15 valid 29602/29602
UKF width 15 valid 29602/29602
Run_001_20261220_214646 S1 V13 regression | seed 72 | GNSS IMU airspeed mag (%): 17 4 8 2
PP Run_001_20261220_214646__PP_20261220_214715_01 | ES Run_001_20261220_214646__ES_20261220_215006_01
EKF width 15 valid 29602/29602
UKF no samples
B12_10c13e9e-487e-405a-9d9e-6c76f6ea5e74 track/navigation/forecast/empirical/id exact: 1 1 1 1 1
WindE requested 60 s realized 60.01 s
GNSSLoss requested 60 s realized 60 s
Forward time 80 s; origin 80 s; horizon 2 s
checkcode 27 files: 0 findings
```

The spot comparison uses `isequaln` on `GetSimulationExport` versus `LoadExperiment` for Selected/Track, Navigation, CausalPrediction/Forecast and Empirical/MC, plus manifest ID equality. It is not an independent solver rerun. The 15-state chain retains accelerometer and gyro biases. The two disabled flags are optional GNSS bias states, not inertial biases. The last wording-only edit to NIS was rechecked separately: `Final reconstruction 66 rows; NIS choices 3; gaps 0; analyzer 0`.

## What changed for Block 12 parity

Reference: frozen `LabScene`, `FlightView`, `RunSimulationGUI`, `PlotAnalysis`, `LabTiming`, the Block 12 user manual, usability, correction, closure and handoff documents. The frontend still delegates numerical work to the frozen packages.

- The old compact follow glyph was hard to see; the first split layout clipped axis labels and the full-flight mesh clipped at an endpoint. The corrected viewport fits the projected box and scales the symbol without moving its centre. Split or enlarge 3D, plan and height. All five camera modes remain available. The camera controller saves the eye, target, up vector, angle and bounds; the mode, layers and symbol preferences survive tab changes. No viewpoint changes truth geometry.
- The lab uses readable family names with the complete ID available in Guide and Lineage. Saved source, comparison-only reference and proposed request are separate. Intervention time is not inferred from the play cursor. Fit event uses realized times. Flight View and Analysis distinguish raw initialization from a verified reset. SIM030 had two profile traces split at 2 s. The first allowed GUI intervention is still 3 s.
- The first analysis probe lost its lookup tag when the frozen renderer reset the axes; the UI restores the tag after rendering. The horizontal zoom probe then exposed automatic Y refitting. Locking both ranges before zoom corrected it. A separate diagnostic initially queried `cfg.Model`; the schema is `cfg.State.Model`. These are not outstanding solver failures.
- All six per-component forecast/MC legend checks and both combined legends passed. Analysis zoom at 81 s preserved `[80.28571,81.71429] × [−190,−186]` horizontally, `[80,82] × [−189.4286,−186.5714]` vertically and both narrowed intervals in combined mode. Reset passed in each mode. The cursor does not force the data window to move.

### Help and scientific wording

Hover text belongs to the control. For individual choices, use **Guide / F1**, including unselected options. F1 is the accessible fallback, not a native popup on each dropdown row. Dynamic inventory includes repeated controls, IDs and contexts, and preserves older wording as historical evidence. Use the parity and final reconstruction captures for updated pages. The review was an engineering wording check, not independent scientific sign-off.

- Diagonal covariance entries are variances in squared units. Their square roots are standard deviations, not measured errors. Forecast position spread uses the square root of the sum of position variances.
- NIS tests measurement-minus-prediction surprise against innovation uncertainty; NEES compares state error against truth using state uncertainty. Both use inverse covariance weighting. High values alone do not diagnose a fault. Samples are time-correlated.
- Operational recovery requires accepted corrections under the selected criterion. Accuracy recovery uses a retrospective truth bound and hold time. A missing confirmation is not a zero delay.
- Aileron primarily controls roll, elevator pitch, rudder yaw; normalized inputs are not angles. Throttle is a power command, not a speed. Wind additions point toward the indicated NED direction. A step persists; a window ends; a ramp builds.
- Forecasts use one valid forward EKF or UKF, not Both or smoothing, at or before origin and no more than 1 s old. GUI horizon 0.1–5 s subject to remaining samples; lower-level 30 s is not a GUI promise. No future fixes. This is a reduced turn model, not JSBSim control propagation. The clean-S1 local response preview is an offline fitted estimate. Pointwise sampled bounds are neither simultaneous coverage nor a safety guarantee.

## Protection report

Original baseline SHA-256 before/after: `74a24c67b92157d61581d0fa764ec0f7cd7d9fffa7ba1a5a9ebfb991bd2cd91a`. It was not replaced or initialized. The complete guard output is in `protection/guard-result.txt`.

```text
files, hashed, baseline sha256, changes: 21969 2167 74a24c67b92157d61581d0fa764ec0f7cd7d9fffa7ba1a5a9ebfb991bd2cd91a 0 []
```

| Original scope | Verification | Result |
|---|---|---|
| Project outside `.git`, docs, `+vyom`, `tests13`, `VYOMAYAN.m` | SHA-256, byte length and modification timestamp | 2,167/2,167 matched. No new entry. |
| Twelve frozen package trees (subset) | Same content and metadata check | 273/273 matched, including 50 estimation and 56 simulation files. |
| `production` (subset) | Same check | 1,859/1,859 matched, including Runs 255, Preprocessed 286, Estimation 36, Resilience 1,041, Simulation 228, plus root files. Run registry, simulation registry and its backup matched. |
| Sibling `MAJOR_ARCHIVE` | Relative path, byte length and modification time **only** | 19,802/19,802 matched. No archive-content hashing claim. Same-size changes with preserved timestamps cannot be excluded. |

`RunFullPipeline.m` SHA-256 `b11b76d450c5600b1aba11c7f6165920a8e8431a662a1a3439e351ca290434f6`; `production/RunRegistry.json` SHA-256 `9c7434d44d322cbe77c71f650653cbf028bf6dbbe290e3294593e7dd836a3552`. Targeted Git diff against HEAD was empty. The independent `compare13.py` preserves strict nonzero exit for any difference. `protection/protection.json` records the final grouped counts and identities; archive member names are in the relocation receipts.

The previous strict guard failed solely on root `+vyom.zip`. Its SHA-256 `b70185eb30c1419593b498d57fff8f179b7e989d2609d3de6bc7ea81ba78baed`, CRC and 16 frontend filenames were checked against the prior review. With owner authorization it was copied exclusively to `../VYOMAYAN_owner_backup_915c636368e8/+vyom.zip`, flushed and rehashed before removal of the original, then checked again. The same sibling backup holds the previous review ZIP (`01920067033995e3b05c6bf8b7692c7b7a600a7d67865db6837333ffbad4b249`, 86 prior checksums verified). See `protection/ownerMove.json` for member names and destinations. No guard exemption or baseline change. Documentation is outside guard scope; the review ZIP has its own checksums.

## Change inventory and remaining limitations

- This continuation changed `VYOMAYAN.m`, added `+vyom/+ui/limitationsPage.m` and `tests13/verifyLimitations.m`, updated the manual, architecture, evidence, checkpoint, handoff, review package and incremental map outputs, and added `BLOCK13_OWNER_TESTS.md`. The earlier lab and graph corrections are retained unchanged. See `FILE_CHANGES.tsv`. The logo and unrelated working changes, including `ValidationLab/RunMonteCarlo.m` and two prior deletions, were left alone.
- **T12-10 FAIL — 117.67455 m.** Native 10 ms versus 5 ms trim/release timing remains different. Display breaks do not correct the physics. S5 attitude NEES remains inconsistent. Inertial biases are weakly observable. Air data are not fused. Inherited EKF initialization, outage and endpoint steps persist. Low-latitude flat-Earth envelope ≤300 s and <10 m/s; faster JSBSim flights are exploratory. No Earth rotation or transport rate.
- Equal-scale plan views can be narrow, coincident tracks can occlude each other and small uncertainty bands may be thinner than a pixel. Use individual panels, layer isolation, axis-specific zoom or component plots. Scroll the rail and captions at compact sizes. No uncorrected clipping was seen in the reviewed final views. Playback may drop display frames. No physical mouse smoothness benchmark, exhaustive visual equivalence or independent usability approval is claimed.
- Synchronous solver calls may block interaction; elapsed time updates at stage boundaries. No mid-solver cancel. Do not run another writer. Unverified historical simulations remain constrained by their saved classification. A sandbox timeout and an earlier incompatible 10 s sandbox family remain evidence, not repaired results.

## Owner acceptance walkthrough — read-only

Record actual result, screen size, ID and any mismatch at each step. **Do not confirm a publishing request** for this review.

1. Launch as above. Check logo, Beginner mode, readiness, no automatically generated flight and the eight sidebar entries. Collapse and restore the sidebar. Try Research, then Beginner; verify selected IDs have not changed.
2. Hover over an input, press F1 and locate explanations for unselected options. Close the guide. Open Flight Generation, inspect seven scenarios and nominal noise, enter seed 72 and 17/4/8/2, inspect Review, **Cancel**, then Use Defaults. Confirm the field reset and no new record.
3. Select a completed active estimation in Library. Note Run, PP and ES identities. Inspect Telemetry, the four sensor channels and their different clocks. In Reconstruction inspect position, biases, covariance, NIS, NEES and any available smoothing; missing chains must not appear as zero.
4. Load a completed resilience experiment. Compare actual windows, GNSS usability, accepted corrections and recovery. Inspect MC trial detail and Back where available. Do not run a new trial.
5. Load SIM030 (`B12_10c13e9e-487e-405a-9d9e-6c76f6ea5e74`). Try 1040×680 and maximized. Compare All views with each enlarged panel. Check aircraft shape at both endpoints, labels, zoom, wheel response, drag and Shift-drag. Change marker size, play/pause/resume, seek and switch tabs. Confirm pose persistence until reset.
6. Use Fit all, Fit event and Relative NED. Toggle reference, selected, EKF and forecast independently. UKF should be disabled for this EKF forecast. Try a different family reference and check that the loaded ID and parent do not change. Open Lineage: WindE 60 → 60.01 s; GNSS loss 60 → 60 s.
7. Toggle After trim: raw data show a break at 2 s, not a connecting maneuver. Verify the visible start and ±0.1 s stepping. In What-If change a physical command and choose Combined; inspect the uncomputed request separately from saved data. Check Prediction excludes Both and caps at 5 s. Do not execute.
8. In Analysis compare forecast and Monte Carlo N/E/D components individually. Select Down forecast; zoom horizontally, vertically and together, seek to 81 s and reset. Verify the other axis stays fixed in single-axis modes. Try legend toggles, Explain this graph and export to a **new** file outside engineering storage.
9. Preview a failed entry, then load a supported archive for playback only. Verify failed IDs remain visible, no substitution occurs and branch execution is disabled. Clear. In System → Limitations locate **T12-10 FAIL — 117.67455 m**. Close during playback and check no extra window remains.
10. Review `protection/guard-result.txt`, the relocation receipt and the archive metadata limitation. Record the independent decision separately; this report grants no approval.
