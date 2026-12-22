# VYOMAYAN · owner correction matrix

**Owner retest completed; GUI approved.** The historical correction matrix below preserves the measured performance qualification and the then-current nine-document test. The final owner catalogue contains five documents. See [closure evidence](BLOCK13_EVIDENCE.md). The prior correction package remains at `../VYOMAYAN_review_20261222/`. Do not install review files on the MATLAB path.

**18 PASS · 1 PARTIAL · 0 UNRESOLVED** across numbered sections 0–18, including scope and deliverables. PASS refers to the stated technical probe, not human sign-off, formal proof of responsiveness or a new validation of the numerical models. The original T13 matrix is historical. File references below are inside the external package; test summaries are under `matlab/`.

| Item | Correction and acceptance probe | Result |
|---|---|---|
| 0 | Original and pre-correction snapshots retained. Registry prefixes checked, zero corrections to protected entries. See `protection/ownerCorrections/`. | PASS |
| 1 | Stable same-module buttons. Empty, paused, playing, 30,002-row IMU, 40 rapid callbacks and first System press after isolated computation. `shell`, `lab`, `data`, `navigation`, `preview`. | PASS |
| 2 | Reuse pages, native sensor arrays, lines and limits. Stop hidden updates. Cached medians meet the aim, but lab p95 exceeds 200 ms and initial visits still cost seconds. See timing below. | PARTIAL |
| 3 | Six saved titles checked. Real registry names, readable parent, reference and selected flight; exact IDs preserved. Unknown titles fall back to immutable IDs. `final`, `navigation`, `records`. | PASS |
| 4 | SIM042 pauses on departure. Returning retains cursor, camera, zoom, pan, layer and trim choices, draft mode and chart limits. No automatic resume. `lab`, `navigation`, `stress`. | PASS |
| 5 | Scale only the glyph, not the track. SIM014/040/041/030: five cameras × four layouts, zoom, orbit and seek. SIM041 and parent translations and attitudes checked at 7, 13 and 25 s. `views`, `final`, `screens/overlap-*`. | PASS |
| 6 | Nine local documents, six invalid inputs rejected, real in-frame link, table and end scroll, code, compact and maximized renders. `docs`, `screens/docs/`. | PASS |
| 7 | What-If and Prediction show the real parent and separate comparison, not JSON in Beginner. Cancel review and Cancel new flight preserve selection; Clear detaches it. `lab`, `data`, `navigation`, `screens/review.png`. | PASS |
| 8 | Grouped 39 choices, actual clocks and counts, validity separate from availability, independent legend keys, fit, raw and verified trim. `adapters`, `checks`, `data`. | PASS |
| 9 | 79 reconstruction choices; 35 unavailable smoother views on this record. Independent components, wrapped errors, NEES and NIS compared with source. Three resilience chains, seven metrics, seven tables, ten unique marker times. `adapters`, `screens/modes.png`, `screens/recovery.png`. | PASS |
| 10 | Combined and six component forecast/ensemble views, paths, mean and pointwise bounds toggled separately. 100/100 valid, endpoint checked. `lab`, `records`, `screens/forecast.png`, `screens/mc.png`. | PASS |
| 11 | Exact-ID lookup, compact descriptions with full preview, integer seeds, filter/sort, three retained failures among 43 active simulations, pending versus verified and archive restrictions. `final`, `navigation`. | PASS |
| 12 | Home, Quick start, sidebar, nominal settings, readiness, history, limit-category scroll reset, both modes and F1. Native control tooltips and option help via F1 are distinct. `shell`, `screens/home.png`, `screens/limits.png`. | PASS |
| 13 | Shared chart, Flight View and Analysis explain what is shown, how to read it, recorded evidence and limits. Inspect `chart.m`, `lab.m` and analysis captures. | PASS |
| 14 | Retained failure strip, estimator and model limits, research-only status and archive restrictions. See `BLOCK13_MANUAL.md` and `screens/limits.png`. | PASS |
| 15 | Exact owner run, PP, ES and resilience records inspected. Five active simulations passed full result integrity. Archived SIM001 loaded playback-only. See recorded identities below. | PASS |
| 16 | R2024b startup, UI and adapter checks, repeated playback, teardown, reopen, help, memory and rendered review. `final.txt`: checkcode 38 files, zero findings. | PASS |
| 17 | Updated manual, architecture, evidence, checkpoint, retest, knowledge pointers and 37-row `FILE_CHANGES.tsv`. Package receipt is beside the ZIP; check every payload against `SHA256SUMS`. | PASS |
| 18 | Sole launcher preserved. No backend modification, production write, release, commit, push, freeze or approval. | PASS |

## Where time went

The earlier shell destroyed controls and recreated layouts, charts and experiment context on ordinary navigation. Stable tab handles now survive same-module navigation. The cache is limited to compatible loaded pages. Sensor reads are keyed by source and file metadata; plotted arrays have not been decimated. Display changes no longer require a new numerical-chain check. Verification still gates loading and execution.

During playback the delay could occur **before** the tab callback ran. One intermediate UI press took 30.466 s, leaving insufficient time for a two-second forecast review. In a controlled SIM042 probe, 55 ms fixed spacing gave 9.819 and 24.824 s to enter the callback, versus 0.166, 0.265 and 0.318 s at 110 ms. The first pair of callbacks themselves took only 0.205 and 0.090 s. This isolates rendering pressure on MATLAB UI test dispatch; it does not prove the cause of every physical mouse event. Final spacing is 110 ms after rendering. The simulator clock and files are unchanged. The same regression then passed on one press, **2.325 s** including first opening the form, paused at **21.25 s**. The check for enough remaining flight was retained.

Profiling 16 warm switches also attributed 0.5731 s to an unrestricted help-overlay search and 0.9805 s to four camera-handler releases. Guide lookup is now depth-limited. Camera detachment remains intentional so parked pages do not own input. A nonuniform side projection had compressed a physically scaled aircraft almost to a line. The outer display transform compensates the unequal aspect without moving its center. The overlapping reference is larger and translucent; glyphs are not to scale.

## Timing on the configured workstation

Milliseconds, **median / p95**. `bench13.m` runs the same direct button or selector callbacks plus `drawnow` at 1260 × 735, using the owner ES and SIM042. It includes lookup and first visits to some tabs, not hardware input latency. `before.txt` and `after.txt` contain every observation. With six or eight observations the high percentile is particularly sensitive to first construction. The zoom test is a zoom/reset pair, not a pan frame-rate test.

| Action | n per build | Before | After | Median reduction |
|---|---:|---:|---:|---:|
| IMU X/Z selection | 6 | 714.90 / 1138.32 | 147.60 / 472.89 | 79.4% |
| Sensor zoom + reset | 8 | 155.14 / 203.78 | 136.79 / 145.06 | 11.8% |
| Loaded sensor tabs | 6 | 921.37 / 1561.99 | 35.73 / 47.66 | 96.1% |
| Laboratory tabs | 8 | 6050.33 / 8728.96 | 294.18 / 1587.94 | 95.1% |

`checkCached.m` warms every target first and reuses the button handles. For 24 switches each: sensor tabs **21.58 / 25.79 ms**, laboratory tabs **91.53 / 244.20 ms**. The latter combines four destinations; median times from the rounded observations are approximately 213.5 ms into What-If, 23.9 into Prediction, 36.3 into Analysis and 149.9 into Flight View. These are not first-open guarantees. Owner retest should focus on transitions out of playback and dragging dense charts.

## What was verified

- `shell.txt`, `data.txt`, `lab.txt`, `views.txt` and `stress.txt`: respectively 36, 11, 20, 60 and 65 single UI button presses, **192 in total**, with 1,811 help observations, zero reported binding gaps and zero playback timers at teardown. These are repeated actions, not 192 unique targets. The separate 40 rapid callbacks were not 40 physical clicks. At 1040 × 680 and maximized (captures 1536 × 794), manual headings, local links, tables, wrapping, code and scroll were exercised. Unselected dropdown options remain in Guide / F1, not per-row hover.
- Four stress cycles of three playback/navigation loops each: 4 panels and 417 graphics objects each time; MATLAB memory 3294.2, 3295.0, 3295.0 and 3295.0 MiB. No continuing growth observed over this test; not a long-duration leak guarantee. Closing during playback and reopening cleared the selection. The only new numerical preview ran in the original verified sandbox, producing three 501-point curves with registry count unchanged at eight.
- `Run_001_20261221_220635`, `Run_001_20261221_220635__PP_20261221_225251_01`, `Run_001_20261221_220635__ES_20261221_230155_01`, `EXP_20261221_231314`. GNSS, IMU, magnetometer and air data respectively had 3,002, 30,002, 15,002 and 15,002 available rows. Availability does not assert measurement validity, fusion or acceptance.
- The ideal IMU spike is present before noise. Differentiating body velocity across the verified 2 s reset and including rotation and gravity reproduced the saved accelerometer near trim with maximum discrepancy **0 m/s²**. Absolute X/Y/Z peaks at 1.99 s were 286.400923, 14.3105851 and 163.051697 m/s². No values above half each peak occurred outside ±0.05 s of reset. Each raw axis retained 30,002 samples. After trim is an explicit display filter, not a scientific correction.
- `records.txt` and `protection/ownerCorrections/owner-delta.json` identify SIM040 → SIM041 → SIM042 → SIM043. Aileron +0.005 normalized requested at 10 s for 1 s, realized start **10.01 s**. EKF GNSS loss requested 15–20 s, realized start **15 s**. Forecast source and origin 17 s, horizon 2 s, endpoint error **0.260308769 m**. SIM030 is the 120 s S2 climb with a post-initialization heading range of 202.626° and 100/100 valid trials. Archive SIM001 remains playback-only. Exact IDs are retained in `tests13/checkNames.m` and the verification results.
- Reused evidence: `views.txt`, `navigation.txt` and `preview.txt` are targeted runs during this correction cycle, before final pacing and compact label adjustments. Final lab, stress, library, geometry, data, documents, benchmark and shell checks cover the changed paths. Earlier failed trials remain in `historical/correction-runs/`. No new production experiment or full scientific rerun was required.

## Scientific boundary

**T12-10 FAIL — 117.67455 m** remains. S5 attitude-NEES inconsistency, weak bias observability, existing estimator steps, flat-Earth envelope and initialization discontinuities remain. Air data are not fused. Navigation NEES (9 DoF) and three-axis NIS (3 DoF) have reference means 9 and 3, not acceptance thresholds. Innovations are not necessarily applied updates; correlated samples are not independent trials. Low RMSE does not prove consistency. Forecasting is reduced-order, forward only, 0.1–5 s subject to remaining ticks, with no future measurement or smoothing leakage. Empirical bounds are pointwise, not simultaneous. Numerical compatibility is not scientific validation. Research only, not certified.
