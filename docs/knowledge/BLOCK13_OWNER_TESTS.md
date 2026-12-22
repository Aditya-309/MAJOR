# VYOMAYAN | Owner acceptance workbook

**Owner acceptance completed.** The owner approved the corrected GUI. This historical workbook is not part of the simplified System catalogue. The checks below are retained for reference, not instructions to republish experiments. See [closure evidence](BLOCK13_EVIDENCE.md).

## Short read-only retest

1. Open the workstation as described below. Check Quick start, Guide / F1, the formatted manual, workbook link, scrolling and Limitations at compact and maximized sizes.
2. Load `Run_001_20261221_220635__ES_20261221_230155_01`. Switch Sensor tabs with one click. Zoom, pan and isolate IMU Z. Compare raw versus After trim, then Fit visible. Check one independent attitude plot and the NEES and NIS reference lines.
3. Load `EXP_20261221_231314`. Compare Actual windows, GNSS return and Recovery. Read the mode steps and verify the tables on your display.
4. Load SIM042. Play past 20 s, switch to What-If, then Prediction, Analysis and Flight View. Confirm that the aircraft stays paused, camera and layers survive, and one click is enough. Check Side view on SIM040 and SIM041, including coincident tracks. Review then Cancel a draft. Cancel a new flight request without clearing the existing flight. Never confirm execution.
5. Search for SIM043 by its exact ID `B12_2d26a55d-ea50-44b9-aca0-09d92f3411ab`. Check 17 s origin, 2 s horizon and approximately 0.26031 m endpoint error. On SIM030 toggle paths, mean and bounds. Check archive SIM001 remains playback-only, then Clear, close and reopen.

## Before touching the controls

1. Open MATLAB R2024b Update 9. Set Current Folder to the MAJOR project root. Do not open the backup or extract the review ZIP here.
2. Double-click `VYOMAYAN.m` in Current Folder. Click the green **Run** button once. Wait for the maximized window. If a path or dependency warning appears, record it and stop. Do not install or move anything.
3. The left rail chooses a module. The horizontal row chooses a page. The top field is the active identity; the lower bar is execution status. **Guide / F1** explains current options. **Clear** detaches the loaded selection; it does not erase a file. A library preview is not a load.
4. Use this check-in after every test: `Test / mode / window size / active ID / expected / observed / PASS, FAIL or BLOCKED / screenshot / question`. For a failure, capture the full window and **System → History**. Do not retry a write until you have checked whether a record already exists. A missing fixture means BLOCKED, not permission to regenerate it. PASS means the stated behaviour occurred, not that the science was certified.

## Record key for Phase A

Use **Library → Active → Reset**, paste the complete ID in **Search**, press Enter, click the matching row, check **Technical details**, compare the exact ID and click **Load selected**. Verify the header. Reuse this procedure whenever the guide says “load.” Filters can hide a record, so reset them first.

| Key | Existing record | Purpose |
|---|---|---|
| E | `Run_001_20261211_213056__ES_20261211_214109_01` | Estimation, run and preprocessing together |
| R | `Run_001_20261211_213056` | Underlying registered flight |
| P | `Run_001_20261211_213056__PP_20261211_213114_01` | Exact preprocessing revision for E |
| F | `EXP_20261214_080714` | Completed resilience experiment; source `Run_001_20261213_205518` |
| L | `B12_10c13e9e-487e-405a-9d9e-6c76f6ea5e74` | SIM030, S2 forecast with Monte Carlo |
| H | `B12_3eb8f17e-3c6d-466e-82f8-6d2e8434effd` | Historical playback under Library → Archives |

## Phase A — read-only, one module at a time

**Every A test: no experiment or revision is created or modified.** Do not click Confirm & execute, Run experiment, Run Monte Carlo or Review registered replay. A screenshot saved outside the project is fine.

### A1 · Home / Command centre — no write

1. On a fresh launch choose **Home → Command centre**. Check the logo, Beginner dropdown, readiness panel, recent records and status. Click **Quick start**, read it and dismiss it. Click ☰ twice. Open **Guide / F1**, then F1 again.
2. Look for **New flight →** and **Open experiment**. Switch to Research and back before editing anything.

**Pass:** no experiment starts, navigation restores, Help closes and mode changes only the presentation. **Fail:** an ID appears without a load, controls disappear or an error appears. **Avoid:** recent names are not an active selection. Resolution of a dependency is not proof of licensing.

### A2 · Flight Generation — no write

1. **Flight Generation → New flight → Use Defaults**. Open Scenario and confirm S1–S7. Choose S1. Inspect seed `20261210`, extra severities all `0`, and the read-only nominal noise panel. Choose **Full pipeline → Both → Forward only**.
2. As a draft, enter seed `72`, GNSS `17`, IMU `4`, Airspeed `8`, Magnetometer `2`, label `OWNER-PREVIEW`. Select **Review request →**. Read the requested settings and click **Cancel**, never Confirm. Reopen New flight and restore defaults.
3. Load E using the record key. Choose **Flight Generation → Telemetry → Altitude**. Try **Zoom +**, **Reset**, **Explain this graph**. Open **Home → Flight deck** to see the loaded flight.

**Pass:** review reflects the draft without publication, defaults return, telemetry has saved times and units. **Fail:** cancel publishes, a graph has no source or labels show a different flight. **Avoid:** corruption is additional severity, not percent missing. Zero does not turn off nominal noise. A trim reset is not a dive.

### A3 · Sensor Analysis — no write

1. Keep E loaded. **Sensor Analysis → Overview → Four-sensor overview**. Inspect the sample-count curves. Open **Channels** and select **Availability**, then **Preprocessed data quality**.
2. Use the quantity dropdown for **GNSS altitude**, **IMU acceleration X**, **Magnetometer X** and **Air data TAS**. Use **Explain this graph**; read the legend and units before comparing ideal, realistic and available preprocessed lines.

**Pass:** channels use their own timestamps; counts and gaps are plausible and unavailable data are identified. **Fail:** a sensor is silently replaced, axes have wrong units, or missing data appear as measured zero. **Avoid:** different sample rates are expected. Available does not mean quality-approved or fused. TAS is true airspeed, not ground speed.

### A4 · Reconstruction — no write

1. Load E again if necessary. Confirm R, P and E in the header; copy the field if it is too long. **Reconstruction → Results**. Choose **Forward position**, **Forward attitude**, **Forward accelerometer bias**, **Forward covariance: position**, **Forward NEES**, **NIS: GNSS position** and **Measurement acceptance: GNSS position** in turn.
2. Select **Smoothed position**. Compare only executed chains. Open **Combined**, **Preprocess** and **Estimate** to inspect input requirements; do not submit. Return to Results.

**Pass:** the same identity chain persists and unavailable smoother/filter results are explicit. **Fail:** an unexecuted curve is invented or another revision is substituted. **Avoid:** variance is squared uncertainty, not error. NEES uses simulated truth; NIS measures observation surprise. A high point alone is not proof of failure. Smoothing uses later data.

### A5 · Resilience — no write

1. Load F. Open **Resilience → Results**. In the table selector choose **Actual windows**, **Comparison**, **GNSS return**, **Recovery** and **Branch status**. In the chart selector compare **GNSS usability**, **Accepted updates**, **Navigation mode** and **3D position error**.
2. Compare timestamps before, during and after the saved fault. If an existing completed MC record is available under **Library → Active → Resilience**, load that record, select a saved trial, click **Open trial**, then **Back to Monte Carlo trials**. Otherwise mark only the optional drill-down BLOCKED. Do not start a trial.

**Pass:** branch IDs, actual fault timing and recorded classifications are traceable. **Fail:** a missing confirmation is displayed as immediate recovery or unlike branches are relabelled as identical. **Avoid:** restored reception, accepted corrections and restored accuracy are different outcomes. Do not use the sandbox trial IDs as production records.

### A6 · Flight Laboratory — no write

1. Load L. **Flight Laboratory → Flight View → Lineage**. Confirm the loaded ID, parent/root and comparison reference. The east-wind command requested at 60 s was realized at 60.01 s; GNSS loss was realized at 60 s. Forecast source and origin are 80 s; horizon 2 s. Close Lineage.
2. Select **Follow aircraft** and **Aircraft: adaptive**. Use **Play → Pause → Resume → Pause**. Seek to 10 s, try **+0.1 s**, **−0.1 s**, change speed to 2, then **Restart → Pause**. Scroll the right rail if needed. The clock should follow saved samples, not create data.
3. Drag over 3D to rotate, Shift-drag to pan and wheel to zoom. Seek and switch tabs, then return. Check manual orientation persists. Use **Fit / reset camera**, **Fit all**, **Fit event**. Try **Top view**, **Side view**, **Relative NED**. Select **3D only**, **Plan only**, **Height only**, then **All views**. Try compact and maximized sizes. Equal plan scale preserves angles; independent scale distorts them.
4. Toggle **Reference**, **Selected**, **EKF** and **Forecast** individually. Keep at least one path visible. UKF should not be invented on the EKF-only forecast. Change the reference and check the loaded ID stays L. Restore the parent. Turn **After trim** off and inspect the gap at 2 s, then restore it. Relative physical differences are selected minus reference; estimator offsets in Relative NED are errors against truth.
5. **What-If → Combined Experiment**: inspect the pending summary without confirming. **Prediction**: verify a single EKF or UKF, no Both, and a 5 s maximum. **Analysis → Forecast versus flight (Down)**, seek to 81 s and try **Zoom: horizontal → Zoom + → Reset**; repeat vertical and combined. Compare the other forecast and Monte Carlo North/East/Down views. Click legend keys and **Explain this graph**.

**Pass:** pose, labels, ancestry, components, times and zoom behave as described. **Fail:** a hidden layer returns unexpectedly, identity changes with reference, motion crosses the reset, zoom alters the wrong dimension, or a draft looks computed. **Avoid:** symbols are enlarged; overlapping paths are valid. Local Up is not MSL altitude. Pointwise bounds are not flight safety guarantees.

### A7 · Library — no write

1. **Library → Active → Reset → Estimation**. Search E and press Enter. Toggle **Technical details**. Preview another row without loading and check that the active ID has not changed. Load E explicitly.
2. Reset, choose **Simulation → Failed**, inspect a failed identifier. Reset again, go to **Archives**, search H and use **Load for playback** if available. Inspect **Flight Laboratory → What-If**; **Review branch** must be disabled. Click **Clear**.

**Pass:** preview and load differ, failures keep their IDs, archive is read-only and Clear detaches only. **Fail:** failed data are treated as successful, or archive publishing is possible. **Avoid:** a filtered-out row is not a deleted record. Never regenerate a record to inspect it.

### A8 · System — no write

1. Reload E. **System → Readiness**, then **History**. Review paths and messages. **Limitations → A Scientific failures**. Both `T12-10 FAIL — 117.67455 m` and unresolved S5 attitude-NEES must stay visible.
2. In **Beginner** select B, C, D; scroll within the cards to the last entry. Repeat in **Research**, including A. Check technical evidence appears only in Research. Compare the 5 s interface cap with the 30 s lower-level limit. Open F1, close F1. Switch to Home and return to System → Limitations. Check the category and active IDs.
3. **System → Documents → BLOCK13_OWNER_TESTS**. Confirm this guide opens. Close the app when idle.

**Pass:** four categories, 13 cards, fixed failure banner, no overlapping text, readable at compact and maximized sizes. **Fail:** hidden failure, lost identity, unexpected computation or unreadable final card. **Avoid:** scroll the content area, not the entire desktop. The Research label is not a certification.

**STOP. Send the eight A results for review. Do not proceed to B automatically.**

## Phase B — proposed controlled live run, separate authorization required

Use only after the owner explicitly authorizes new production records, identifies the intended workspace and agrees to each publishing step. These are recommended settings and expected observations, **not executed results**. One writer only. Shut down any other launcher. Review the full request before **Confirm & execute**. If the source, budget or validation differs, cancel. The interface may pause; no mid-solver cancel. Do not close MATLAB, double-click or launch another job. Save every returned ID. A later failure need not undo an earlier stage.

| Setting | Recommended first run |
|---|---|
| Scenario / label | S1 level cruise / `OWNER-B01` (choose a fresh label if already used) |
| Noise seed | `20261210` |
| Additional GNSS / IMU / Airspeed / Magnetometer severity | `0 / 0 / 0 / 0` percent. Keep the displayed nominal noise model unchanged. |
| Workflow | Generate only, then Preprocess, then Estimate; do not also run Full pipeline |
| Estimator / smoothing | Both / Forward only |
| Resilience | Active registered flight, GNSS complete loss 60–70 s, EKF, watch 3 fixes |
| Laboratory | Registered replay 30 s; physical window 4–5 s; navigation loss 6–7 s; forecast from 8 s for 2 s |

### B1 · Home → Flight Generation → New flight — creates one registered run

**Home → New flight → Use Defaults**. Apply the table, **Generate only → Review request → Confirm & execute** once. Record the returned Run ID as `R1`. Inspect **Flight Generation → Telemetry → Altitude**. **Pass:** `R1` is registered, time extends beyond 70 s and no previous PP or ES is attached. **Fail/stop:** unsuccessful record, wrong seed or wrong scenario. **Avoid:** do not use the Phase A custom draft or also execute Full pipeline. The flight is simulated, not a measurement of real flight.

### B2 · Sensor Analysis → Overview / Channels — read-only

With `R1`, repeat A3 availability and GNSS altitude before preprocessing. **Pass:** realistic traces exist on their own clocks, with nominal noise even at zero extra corruption. **Fail:** the header differs or an uncomputed preprocessed stream is presented as valid. **Avoid:** no PP exists yet.

### B3 · Reconstruction → Preprocess — creates a preprocessing revision

Verify `R1`, click **Review request → Confirm & execute** once. Record `P1`. Return to **Sensor Analysis → Channels → Preprocessed data quality**. **Pass:** `P1` belongs to `R1`, and quality is distinguishable from raw availability. **Fail:** a different run is used or no committed PP is returned. **Avoid:** Combined would also request estimation; do not repeat preprocessing.

### B4 · Reconstruction → Estimate — creates an estimation revision

Verify `R1/P1`. Set **Both → Forward only → Review request → Confirm & execute**. Record `E1`. Open **Results → Forward position**, then **Forward NEES**. **Pass:** `E1` references `P1` and both executed chains are identifiable. **Fail:** wrong ancestry, missing requested chain or fabricated smoother. **Avoid:** similar lines can overlap; low RMSE does not prove covariance consistency.

### B5 · Resilience → Configure — creates a resilience experiment and branch results

Load `E1` if necessary. Choose **Active: R1** (the actual ID), not New. Use a single **GNSS: complete loss** window; Start `60`, End `70` seconds (exclusive). Select **EKF**, Watch `3`, check **GNSS reference** and **IMU + magnetometer** only. Leave **IMU only**, **All healthy**, optional Operational and Accuracy criteria off. Click **Validate** first. If valid and authorized, **Run experiment → Confirm & execute**. Record `F1-ID`. Inspect Actual windows, GNSS usability, 3D position error and Recovery.

**Pass:** both requested branches are traceable and faulted availability differs from reference in the window. An unassessed recovery must stay unassessed. **Fail:** wrong source, unexplained missing branch or false recovery. **Avoid:** the F1 keyboard key means Help, not the experiment ID. Do not launch Monte Carlo or use a new scenario.

### B6 · Flight Laboratory → Flight View — may create or reuse a simulation root

**Clear → Library → Active → load E1 → Flight Laboratory → Flight View**. Set **Registered replay span (s)** `30`, **Navigation overlay** `None`. Choose **Review registered replay**, check `R1` and confirm once. Save returned root `L0`. **Pass:** actual time covers the proposed edits and the root is eligible. **Fail/stop:** playback-only, wrong source or insufficient ticks. **Avoid:** a matching saved result can be reused. Do not use Generate laboratory flight as a substitute. Resilience is a sibling experiment, not automatically inherited by this root.

### B7 · Flight Laboratory → What-If — two separate child requests

1. **Creates/reuses physical child `L1`.** With `L0`, choose **Physical What-If**, Cursor `4`, **Aileron**, **window**, normalized change `0.005`, duration `1`, Reconstruction `None`, Paired trials `0`. Check **Review branch** before confirming. **Pass:** parent `L0`, saved physical event, readable requested and realized times. **Fail:** wrong parent or rejected schedule. **Avoid:** `0.005` is not degrees; a window releases, a step persists.
2. **Creates/reuses navigation child `L2`.** With `L1` loaded, select **Navigation What-If**, Cursor `6`, **GNSSLoss**, duration `1`, Reconstruction **EKF**, trials `0`. Review, then confirm once if authorized. **Pass:** parent `L1`, earlier physical event retained, GNSS event and forward EKF available. **Fail:** lost ancestry or missing requested chain. **Avoid:** changing Reference is not loading the next parent. Sensor loss alone need not alter physical motion.

### B8 · Flight Laboratory → Prediction — creates/reuses a forecast child

With `L2`, set Cursor `8`, Reconstruction **EKF**, Horizon `2`, trials `0`. If valid and authorized, **Review branch → Confirm & execute** once. Save `L3`. **Analysis → Forecast versus flight (East)**, then **Forecast error**. **Pass:** correct parent, source no later than origin and at most 1 s old, 2 s forecast within actual time. **Fail/stop:** unavailable valid source, unexpected identity or a future measurement used as input. **Avoid:** no Monte Carlo band was requested. This predicts motion from an estimate, not a JSBSim future control schedule.

### B9 · Library → Active and System → History — read-only closure

Search each returned ID. Check `R1 → P1 → E1`, the separate resilience record on `R1`, and `L0 → L1 → L2 → L3`. Copy the actual IDs and final status, inspect **System → Limitations**, and send the worksheet. **Pass:** every committed stage is traceable, with no unexpected duplicate. **Fail:** missing ID, mismatched parent or hidden failure. **Avoid:** do not delete failed records, repeat jobs, or regenerate a baseline after planned production changes. Stop for the owner's decision.
