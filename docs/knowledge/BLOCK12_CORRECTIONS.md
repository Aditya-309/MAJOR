# Block 12 • correction review packet

**Candidate, not approved or frozen.** Base `e6763726126bc86d637a26129e3a1234ab71bfbe`, MATLAB R2024b, JSBSim 1.3.1, c172p. [Operator guide, methods and disabled capabilities](blocks/BLOCK_12.md) · [Original acceptance, preserved](BLOCK12_ACCEPTANCE.md) · [Consumer contract](BLOCK13_HANDOFF.md).

Evidence directory `C:/Users/lalit/AppData/Local/B12_e8b8d04177/corr_312d4e6e/` (here **E**). `before/`, `before.json`, `git-before.json`, `prior-runs.json` preserve the pre-correction package, knowledge, launcher, Git status and original simulation inventory. `snapshot.py diff` checks the before snapshot, launcher and pre-existing run entries and emits an incremental diff. The original `guard.py final` at E's parent compares both recovery sets and the protected project; run from MAJOR before any staging or future work. No baseline regeneration. Inventory SHA-256 `55e1909170114f36199ed6d9e86ee0d2cb366d8743be31b771c142b52c98fee1`. The primary and archive backups are `recovery/` below `%LOCALAPPDATA%/B12_e8b8d04177` and `../MAJOR_ARCHIVE/B12_e8b8d04177` respectively. Production experiments use new IDs in `production/Simulation`; do not move or stage them.

## Numerical disposition — two different questions

The native **T12-10 still fails**. `CoreTests/testSensitivity` is unchanged, including 1 m and 0.02 m limits. The first threshold is less than a fiftieth second of cruise; the second tests cancellation in a paired intervention. Native step sensitivity asks what happens when only the integrator step changes, without enforcing common switches. C12-05 asks how well the same switched problem converges. A controlled pass is not a waiver or a retroactive pass.

`mesh1.txt`: `simulation.RefinementTests` generated twelve isolated deterministic S1 runs (native/controlled, baseline/alternative, three grids), verified identical Init.xml, fixed model and atmosphere, no stochastic turbulence, all in-span ticks, unit quaternions and finite states. It checked the actual script notification order and the measured command. Input +0.005 normalized aileron in [20,22) s. Every comparison includes the reset, every common timestamp in [0,25] and the endpoint. Absolute attitude differences use hemisphere-aligned quaternion angles. The diagnostic requests each mesh tick, including 400 Hz, rather than subsampling the fine flight.

| Native mesh (ms) | Engine / trim / command on / off (s) | Position jump (m) | Δ altitude (m) | Velocity jump (m/s) | Attitude jump (rad) |
|---|---|---:|---:|---:|---:|
|10|0.01 / 2 / 20 / 22|117.1129|−13.36869|15.1743|0.2990631|
|5|0.01 / 2.005 / 20 / 22.005|117.9810|−13.47643|15.2283|0.2999885|
|2.5|0.01 / 2.0025 / 20 / 22|118.1369|−13.46353|15.22008|0.2998715|

`simulation/sim-time-sec gt 2` triggers `simulation/do_simple_trim=1`. Binary time accumulation makes the strict comparison grid-dependent. The measured state jump is on each notified trim tick, not displaced by plotting or a decimated output clock. At the shared 2 s observation the 10 ms flight has already reset while the 5 ms flight has not. A second difference is the withdrawal tick. The native 10/5 ms alternative therefore has peak **117.67455 m at 2 s**, endpoint 0.61697229 m, differential endpoint 0.0011501566 m. Earlier matched-trim diagnostic 0.3085 m preserved. No claim about unexported internal states or exact restart.

For synthetic S1 only, use `ge` at target minus 1.25 ms, midway from the immediately preceding finest tick. All grids contain each target, no grid contains an intermediate tick, and runtime notifications must agree to 1e−8 s. All controlled switches were 0.01/2/20/22 s. The usual source script and registered dt remain unchanged. `Δeffect` is the norm of the difference of the two within-grid alternative-minus-baseline vectors.

| Controlled grids (ms) | Common n | Max position both at 2 s (m) | End baseline / alternative (m) | Max velocity (m/s) | Max attitude (rad) | Δeffect max and end (m) |
|---|---:|---:|---:|---:|---:|---:|
|10 / 5|2501|0.308500|0.30848773 / 0.30843862|0.02293451|0.000697765|0.000141391|
|5 / 2.5|5001|0.154250|0.15424382 / 0.15422082|0.01122512|0.000339172|0.0000692412|
|10 / 2.5|2501|0.462750|0.46273155 / 0.46265945|0.03415678|0.001036758|0.000210624|

Successive differences decrease for all four quantities; nonzero integration differences remain. Velocity maxima occur around 0.59 s, attitude around 0.4 s; pairwise effect maxima occur at 25 s. No extrapolation to all scenarios or discontinuities. See `mesh1.txt` for full precision, peak times and endpoint velocity/attitude.

`sources1.txt`: `simulation.SourceTests` independently loaded `Run_001_20261211_213056` and `Run_001_20261213_205518`. Each replay matched all 3,001 rows through 30 s (maximum absolute component error zero). MSL rose 13.36869 m then fell from 1513.3687 to 1500 m over 1.99→2.00 s; ΔNED [−116.3462, +0.5199541, +13.36869] m. The source altitude equals anchor minus Down to 1e−8 m. UI breaks the rendered line at the reset without removing observations, marks trim and disallows GUI changes before 3 s. `checkTiming2.txt`: both output requests 200 Hz, measured integration and recording 100 Hz. On the 12 s case GNSS/IMU/magnetometer/air data have 121/1201/601/601 rows; estimator times 4–12 s with 0.01 s median step. No general statement about uninspected flights.

## Original acceptance rerun

**Disposition: technical acceptance remains incomplete.** `originalCurrent.txt` is the final `simulation.RunSimulationTests()` on the completed source, including the display-only Follow change. MATLAB exited **1 at the retained overall assertion** — the preserved mandatory T12-10 failure, not an interrupted run. Source, Replay, Branches, Coordinates, Preview, Scenarios, Failures, GUI and Launcher passed; only `testSensitivity` failed (`+simulation/CoreTests.m:57`); no incomplete tests. The `testSensitivity` body (1254 bytes) is byte-identical to the pre-correction copy (SHA-256 `93d70e3d4fe02729834b93b6daaa2f0de23244bb7b098536b15a68bc7473ffbc`); the whole file changed later only in `testFailures`, whose storage-layout expectations were adapted to the mandated readable-folder layout (an implementation-detail probe, not a numerical criterion) — see [the usability record](BLOCK12_USABILITY.md). No averaging, startup deletion, replaced predicate or relaxed numerical criterion. Navigation, integration and prediction finished in 42.269, 78.633 and 9.244 s. GUI-versus-API flight positions, causal predictions, covariance and matched paths were exactly equal (`B12_6320f0ca-b4b9-41af-a480-d357a38ce898` vs `B12_5219b2bf-86a2-47c9-bdb6-e192e5382acf`); a separate MATLAB process reloaded nested `B12_94e89a4c-fa5b-42a7-8dce-939df1d20cc9` (parent `B12_aa74f38e-af1c-41e9-be27-db14bd99b4da`, root `B12_261ac1db-19f5-4358-b67e-9e788ec0eba4`, two events). Launcher checkcode: 18 informational findings. The pre-Follow rerun `originalFinal.txt` produced the same 9/1 core outcome and identical numbers.

`original1.txt` / `originalMetrics.txt`: actual `simulation.RunSimulationTests()` ran all four suites. Core 9 PASS, 1 FAIL, 0 incomplete; failed name `simulation.CoreTests/testSensitivity`. The enclosing batch returned nonzero as intended. Navigation, integration and prediction finished in 42.678, 84.280 and 10.028 s. Additional evidence `b11fast.txt`, `full300.txt`, `finalStatic.txt`, native GUI suite and safety guards. The 26 requirements are not 26 standalone matlab.unittest functions. **24 PASS, 1 FAIL, 0 BLOCKED, 1 NOT APPLICABLE** under the original criteria.

|Test|Result|Rerun evidence|
|---|---|---|
|T12-01|PASS|Original guard and targeted snapshot; counts below.|
|T12-02|PASS|Two S1 recordings; Block 10/11 imports 7732/29602 rows; invalid references rejected.|
|T12-03|PASS|300 s, 30001 samples, exact no-op. Engine 1.986 s, root 11.21 s.|
|T12-04|PASS|Identical prefixes, altered prefix rejected.|
|T12-05|PASS|Boundary changes 0.616957 m, 3.9515e−6 m/s, 6.803336e−8 rad.|
|T12-06|PASS|Physical aileron and wind branches with measured command changes.|
|T12-07|PASS|Loss at 6 s: unchanged open-loop truth.|
|T12-08|PASS|Nested wind, inheritance and parent/root selection.|
|T12-09|PASS|Time alignment, NED, body speed, quaternion and coordinate tests.|
|T12-10|FAIL|Native 117.675 m > 1 m. Controlled C12-05 separate.|
|T12-11|PASS|±0.00075 preview errors 0.007326/0.007278 m; circle 1e−14 m; relative Jacobian error 4.4e−11.|
|T12-12|PASS|Analytical cross-covariance and persistent input checks, integrated minimum eigenvalue 0.1112534.|
|T12-13|PASS|6000 independent draws: UT maximum mean discrepancy 0.185 SE, covariance discrepancy 0.0219.|
|T12-14|PASS|Seed and substream identity; 35/100 deliberately failed pairs accounted for.|
|T12-15|PASS|Held-out pointwise vertical coverage 0.9477; paired CI and moments independently checked.|
|T12-16|PASS|Invalid future data, changed future controls and 400 masked later rows do not change prefix forecast.|
|T12-17|PASS|EKF, UKF, Both, NotExecuted; 351 rows, 7 events/recoveries; both standalone chains match.|
|T12-18|PASS|JSBSim S1–S7 physical smoke end times 300/240/180/300/240/300/81.31 s. Not seven-scenario navigation acceptance. S7 is not a real crash validation.|
|T12-19|NOT APPLICABLE|No autopilot exposed.|
|T12-20|PASS|Cached same-ID reuse, integrity, ancestor and reload checks.|
|T12-21|PASS|Original helper test plus separate native UI events below.|
|T12-22|PASS|Failed publish remains unreadable, missing reference, overlap, traversal, invalid configurations.|
|T12-23|PASS|Two workers, input order and paths identical; 0 m maximum discrepancy, serial nested fallback.|
|T12-24|PASS|Operation 14 launch and close; diff against base preserves cases 0–13. No reruns of mutating menu operations.|
|T12-25|PASS|Isolated Block 11 fast: 6 passed, none failed/skipped/not run.|
|T12-26|PASS|Ten original and two rerun exports read via unchanged MAJOR.Simulation/1.0.|

## Focused correction requirements

These rows are requirement assessments, not independent test-method counts or user sign-off. `UIcurrent.txt` is the visible R2024b `matlab.uitest` run after the Follow change, with actual control gestures, **exit 0** and no detected callback errors. `meshFinal.txt` repeated the full refinement after endpoint validation changes. `replayFinal.txt` covers the 300 s repeat and channel sweep. The aggregate is **20 PASS, 0 FAIL, 0 BLOCKED, 0 NOT APPLICABLE** at the stated scope; C12-01 is closed by the required `guard.py final`, whose clean result is bound in the closure index. C12-05 and C12-17 are not a native-step waiver or an FPS guarantee. The historical test matrix remains separate.

|Test|Result|Evidence and limits|
|---|---|---|
|C12-01|PASS|`guard.py final` from the MAJOR root: 11 packages, 217 files, 24 directories, 144436159 bytes, 1187 production entries, discrepancies `{}`; baseline `55e1909170114f36199ed6d9e86ee0d2cb366d8743be31b771c142b52c98fee1`; both recovery sets verified; 201 pre-existing Simulation entries unchanged.|
|C12-02|PASS|Continuous `drag` and release on the reported source, arbitrary/reverse/end/active seeks, child selection, load at multiple spans, close, reopen and 4.2 s drag. No callback errors found.|
|C12-03|PASS|Nearest actual sample drives slider, Start, clock and aircraft. Both transforms checked at 27.6 s against independent Euler rotation and recorded NED position. Nominal 8 s request and forward fix agree.|
|C12-04|PASS|No-flight state, load, play, pause, step both directions, restart, stop, invalid request, correction, compute, resume, close.|
|C12-05|PASS|Equivalent switches on all three grids and all pairs below both limits. Native T12-10 remains FAIL.|
|C12-06|PASS|Both named recordings, observed reset and unchanged replays. After trim view enforces earliest 3 s without deleting data.|
|C12-07|PASS|Display mesh with fuselage, wings and tail; both aircraft matrix position error below 1e−9 m and normalized orientation matrix error below 1e−10 in the sampled pose. Display scale only.|
|C12-08|PASS|Six real camera menu selections, layer hide/show and relative view. At 29 s Follow retained its camera and both legend entries; displayed selected origin and reference offset agreed within 1e-9 m.|
|C12-09|PASS|2 s default, invalid 180 s rejected without branch replacement; last valid vs first invalid ticks exercised for window, step, loss and forecast. `edgeActual.txt` includes last-window execution.|
|C12-10|PASS|Demo 30 s, pause and set 20 s, aileron +0.005 for 2 s, JSBSim child, synchronized resume. Final 3.8986269 m.|
|C12-11|PASS|12 s: loss at 6 s, inherited control request 7.5 s (observed 7.51), Both, then EKF forecast at 8 s. Separate combined simultaneous branch.|
|C12-12|PASS|Nested +1 m/s east ramp at 24 s, observed 24.01 s. Reload identical, inherited events preserved. 0.819068559 m vs parent; 4.67174847 m vs root.|
|C12-13|PASS|Forecast prefix invariance; unsupported local response and out-of-range preview rejected. Reduced model only.|
|C12-14|PASS|Pair reconstruction, substreams, t and binomial intervals, covariance, masking and invalid-pair accounting.|
|C12-15|PASS|All 15 menu choices exercised: 14 populated with labeled axes, one explicitly unavailable. Separate physical branch without forecast shows empty state. No implicit computation on tab changes.|
|C12-16|PASS|Main scene and controls separated at 1200×700 and 1480×770; axes widths 798/1078 px, timeline widths 1130/1410 px. Right panel scrolls, including lower summary on compact display. No claim for other DPI settings.|
|C12-17|PASS|Measurement requirement only. Timer, camera, drag and analysis measurements below; 20–30 rendered FPS **not demonstrated**.|
|C12-18|PASS|S7 requested 180 s; slider and step capped at 81.31 s. Compute unavailable at endpoint.|
|C12-19|PASS|Launcher operation 14, close, reopen, load and seek passed. Existing 0–13 paths verified by diff, not by executing mutating operations.|
|C12-20|PASS|Ten historic IDs and API integration exports, plus UI nested and forecast exports. No change to the dashboard contract.|

### What failed before the fixes

- The original anonymous callback captured `slider` while constructing it. Direct calls to `Seek` did not run that callback. The new slider and numeric field read their callback source, and dragging reads the event value. `p0.txt` was a test-call signature error; `p01.txt` reached the real 16.7 s value. `layout1.txt` and `uiFlight1.txt` preserve an early layout construction error and an unsupported tree gesture. The new test selects an actual tree node. `resize3.txt` and the final two-size checks supersede the stalled compact layout.
- `uiAll2.txt` and `diagnose1.txt` exposed the 7.9999999999998739 s origin, 7.99 s fix and misleadingly **smaller** 0.724649369 m error. The correct nominal input matches the API and gives 0.809502356 m. `UIverify3.txt` and `edgeProbe.txt` confirm the corrected input and identical physical and forecast positions. The causal filter itself was not relaxed. `checkTiming.txt` used a nonexistent metadata field; the corrected probe is `checkTiming2.txt`.
- `edgeProbe.txt` found an enabled window at 29.94–29.96 s despite insufficient ticks. `LabTiming` now supplies one actual-row budget to UI and request validation. `edgeActual.txt`: 29.93 s, duration 0.04 s, actual 29.93 s; 29.94 s disabled. Six ticks rejected and seven ticks accepted for the shortest window on all three grids. The numerical criterion in `CoreTests.m` (`testSensitivity`) is byte-identical to the pre-correction copy. `meshFinal.txt` reproduced all numerical results without changing native predicates.

### Demonstration IDs and inspection

Use [the operating guide](blocks/BLOCK_12.md#run-it). The demo source is `Run_001_20261213_205518`. The user's `Run_001_20261211_213056` is also tested directly at 30 s, including 16.73 s, 5.19 s, both endpoints, active dragging and the final valid controls. No experiment ID is needed to create these cases.

|Saved case|ID|
|---|---|
|30 s reference|`B12_261ac1db-19f5-4358-b67e-9e788ec0eba4`|
|Aileron|`B12_aa74f38e-af1c-41e9-be27-db14bd99b4da`|
|Nested east ramp|`B12_94e89a4c-fa5b-42a7-8dce-939df1d20cc9`|
|GNSS loss|`B12_4b7825ac-18f0-45d7-9932-b266a622e813`|
|Both estimators|`B12_72dcb7a9-f08d-48c2-a0d2-82c9df92f41a`|
|EKF forecast|`B12_6320f0ca-b4b9-41af-a480-d357a38ce898`|
|Simultaneous combined|`B12_54f7d06d-7895-43a1-9fa9-d09470280052`|
|S7|`B12_dd45d074-12c5-4c5e-af19-616cba0af5b6`|
|Earlier 300 s root / replay (read-only fixtures)|`B12_0f4cdf39-bef2-4dae-9ce6-a4deb0ed0237` / `B12_6d9dc4a4-e97f-4e6e-bbd7-d38978304b83`|

`replayFinal.txt`: 30,001 rows, zero reference and no-op errors, engine 2.1463 s and root 12.566 s. Seven individual S1 windows (20.003 s, duration 1 s) all began at 20.01 and returned at 21.01 s, with identical position prefixes. Aileron, elevator, rudder, throttle increments 0.005, 0.002, 0.003, 0.01 normalized; north/east/down wind increments 0.2, 1, 0.2 m/s. These are checks of the selected cases, not certified operating limits.

E/`views_353ab948-10f6-419e-a022-6b4efb4dd405` contains the current 14 `exportapp` images. Inspected `userSource.png`, `compact.png`, `paused.png`, `configuration.png`, `aircraft.png`, `nested.png`, `separation.png`, `prediction.png` and `Covariance.png`. The paused and configured views show the same 20 s settings; the nested view shows the 24 s event under the 20 s child. The forecast and its parent share a physical path, so their zero physical separation is not the forecast error. The RMS spread plot is in metres, not square metres. Full flight uses enlarged symbols and separation can be invisible at this scale. The compact view needs scrolling; nearly coincident curves, tight axis/title spacing and dim disabled controls merit human inspection. The app uses local #121212, #30343B, #FFFFFF and #F97316. Native system widgets retain some platform styling. The earlier `UIaccept4.txt` captures remain in E/`views_1dee14c5-f62b-4a0f-841e-66d0e01e2aaa`. No manual acceptance.

### Responsiveness

Current `UIcurrent.txt` automated controls (includes driver and button overhead): 23.09 callbacks/s full flight, 21.95 alternative, 22.19 both filters, 17.70 forecast. Median/max in seconds: drag 1.758/2.018, camera selection 0.9986/1.445, analysis selection 0.5627/1.131. The alternative benchmark used 6.15 s wall time and advanced 5.56 s despite only 1.8 s requested pause between button actions. The two 12 s cases reached the endpoint. Do not interpret these tests as precise pause latency, a guarantee of instant UI response, or a reliable real-time rendering rate.

`displayFinal.txt` uncovered a problem not detected by timer counts: the foreground `drawnow` loop could fail to return until the end of the alternative or forecast. `followProbe.txt`, `followStress.txt` and `followRate.txt` distinguish ordinary pauses, event-loop saturation and timer period. Changing fixed rate to fixed spacing did not resolve the stall. The original 2 s Follow stress probe returned in 5.2661 and 10.14 s with only one distinct observation each in fixed-rate mode. `LabScene` now translates the complete 3D group around the selected aircraft instead of resetting limits and camera every tick. The timer, underlying clock and saved numerical arrays are unchanged. `followFix.txt`: the same probe returned in 2.0169 and 2.3465 s with 9 and 12 distinct observations. The legend retained both tracks; see `followsmoke.png`.

|Visible 2 s probe|Before: wall s / distinct states|After: wall s / distinct states|After: simulation advance s / callbacks|Max sampled clock difference after (s)|
|---|---:|---:|---:|---:|
|300 s full|2.079 / 46|2.080 / 47|2.06 / 51|0.04374|
|Alternative, Follow|7.127 / 1|2.615 / 4|2.60 / 64|0.005259|
|EKF and UKF|2.084 / 26|2.117 / 13|2.10 / 52|0.01736|
|EKF and forecast, Follow|4.126 / 1|2.321 / 16|2.31 / 57|0.03182|

`displayFollow.txt` used the same saved flights and the same `display_validation.m` driver as `displayFinal.txt`. Each observed cursor was an actual row, agreed with both controls and matched the aircraft transform. Flight and chart agreed at 24.230 s; closing during playback left 0 timers (0 before). All ten forced axes captures changed in each run, 0.7697 vs 0.8124 captures/s including seek, draw and pixel transfer. **Neither callbacks, observed states nor forced captures measure monitor FPS.** Multiple overlays still reduce responsiveness; the two-filter observation count was worse on this repeat, and the sampled clock differences cannot bound unobserved stalls. The target of 20-30 displayed FPS and human usability remain unverified.

Historical offscreen 13.56/12.93 timer updates/s, intermediate `original1.txt` 12.81/s. Visible `UIaccept4.txt`, including press and pause overhead: full-view 52 callbacks in 2.382 s (21.83/s), alternative 107 in 4.962 s (21.56/s), both filters 59 in 3.210 s (18.38/s), follow with forecast 64 in 6.155 s (10.40/s, reached endpoint). Median/max automated gesture wall times: drag 1.794/2.139 s, camera 0.9746/1.323 s, analysis 0.5218/1.171 s. These include the test driver's activity and settling, not event-handler latency alone. Timer completions are not frames presented to the monitor. Cached paths, per-frame transforms, elapsed time and dropped late callbacks avoid advancing time by frame count. Camera redraws, multiple layers and synchronous recomputation remain constraints. No guaranteed speedup or FPS.

## Conditional inference and persistence

`originalCurrent.txt` independently repeated the checks below with root `B12_e9922202-2731-43dc-9695-e2597750e2d0`, loss `B12_4b7825ac-18f0-45d7-9932-b266a622e813`, combined `B12_5219b2bf-86a2-47c9-bdb6-e192e5382acf` and physical ensemble `B12_764aa3e2-7d98-49c9-b9f5-400f31ccbb4a`. Both estimators had 801 rows; physical separation was 0.374877 m. `ReviewTests` printed `historical PASS=*** FAIL=1 BLOCKED=0 NA=1`, `13/14/20 PASS old=10 rerun=2`. Replacing all 400 later filter rows with nonfinite values left forecast positions and both covariance calculations exactly unchanged. This is a forecast-prefix check, not a universal claim about every filter or future flight. Historical exports are read-only where the model/source fingerprint no longer matches; reload the original source to branch.

`stats1.txt`, `finalStatic.txt`: the [original ten IDs](BLOCK12_ACCEPTANCE.md#demonstration-ids-in-productionsimulation) are independently counted from the table, checksummed and re-opened. Registered long replay `B12_f79b8ee6-3f0f-4239-8239-ddc9a6818c92` → `B12_324c6e6d-07b2-4834-9cc2-b689fda0c5c9`. Integrated 12 s root `B12_e9bba0e3-c024-48cc-9af1-34ac3f9c2fe7` → loss `B12_97fcc57d-ecaa-488c-a7b3-a7d045fc23d4` → combined `B12_b2b30a42-74a7-4725-acf4-a89bc9bef725`: 801 rows per filter, final 0.374877 m, 20.71 s. Forecast 8→10 s, 100/100 pairs, 0.80950236 m error, relative covariance discrepancy 0.04830023. Paired rate-change mean east CI [2.1527147,2.153114] m is **not** a physical control effect. Jacobian and UT use the same forward marginal, constant rotation and persistent acceleration assumptions. The S1 aileron sensitivity is API-only, single step at 20 s over 5 s, |delta|≤0.001. At both limits error 0.009762684 m vs response ≥0.191214 m; unsupported wind and larger change rejected. See the [model equations](blocks/BLOCK_12.md#predictions-and-probability).

Physical comparison `B12_99334194-50be-4340-9400-5fc777eb0334`: 20/20 paired JSBSim trials in 30.62 s. Threefry substreams regenerated exactly. Same uniform east wind ±0.2 m/s in both trajectories; independent uniform fractional control gain ±0.02 on the alternative. Mean east 0.373229903 m, sample SD 0.004010284 m, SE 0.000896727 m. Independent ttest gives 95% mean CI [0.371353033,0.375106774] m. Draw correlations with effect: wind −0.1464, gain 0.99872. Narrow CI consistent with shared wind and small gain range, not comprehensive uncertainty. Exact binomial interval [0.831567,1] for positive east effect is conditional on this experiment only. Do not use time samples as independent trials. Pointwise empirical intervals are neither simultaneous trajectory bands nor mean CIs. No real-world outcome guarantees. Invalid trials remain counted; inference conditional on valid pairs risks selection bias. No distributions were tuned.

## Reproduction and authority

From the MAJOR root use `python C:/Users/lalit/AppData/Local/B12_e8b8d04177/guard.py final`. The existing `python -B C:/Users/lalit/AppData/Local/B12_e8b8d04177/corr_312d4e6e/run.py UNIQUE_NAME "simulation.CorrectionTests('all');" runs a dedicated MATLAB batch from E with the project on path and executes the guard after exit. Use a different unused name for each invocation. Other entry points: `simulation.RefinementTests()`, `simulation.SourceTests()`, `simulation.RunSimulationTests()`, `simulation.ReviewTests(physicalID,combinedID)`. Supply the two IDs above. Tests generate local workspaces and new experiments; do not purge them. Closing integrity is captured non-destructively in E by `snapshot.py diff` (`after-*.json`, `changes-*.diff`), `guard.py final` and `check_packet.py close` (`closure-*.json`, `report-*.md`); the closure index hashes the guard result, snapshot manifest, diff, report and every referenced evidence file. This is not permission to stage or publish. Review the retained native failure and the inspected UI evidence independently before approval.
