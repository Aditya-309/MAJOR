# Block 12 evidence - NOT APPROVED

**Historical candidate below.** The 26 rows count to 24 PASS, 1 FAIL (T12-10), 0 BLOCKED and 1 NOT APPLICABLE (T12-19). The table of demonstration IDs contains ten unique entries; all ten were re-opened, including the full-duration root and no-op. `ReviewTests` verifies the count and exports. Original T12-21 was an offscreen helper check, insufficient to establish that a slider drag worked. See [corrections and rerun](BLOCK12_CORRECTIONS.md) for native gesture tests and event-equivalent refinement; the historical failure is retained.

Candidate at base `e6763726126bc86d637a26129e3a1234ab71bfbe` plus uncommitted working tree. [Usage and derivations](blocks/BLOCK_12.md). All results are simulated. The GUI workflow was automated offscreen, not visually approved. A passing item applies only to its stated evidence, not the entire flight envelope.

|Test|Result|Evidence and criterion|
|---|---|---|
|T12-01|PASS|11 packages, 217 files, 24 directories, 144436159 bytes, 1187 additional production entries. Zero differences against guard baseline. Existing legacy production junctions recorded by target without traversal.|
|T12-02|PASS|Registered Run_001_20261213_205518; Block 10 Run_001_20261212_104548__ES_20261212_104900_01 (7732 rows), Block 11 EXP_20261214_080714 (29602 rows). Missing, path and incomplete inputs rejected.|
|T12-03|PASS|30001 samples to 300 s; no-op maximum 0 m. One post-end step excluded. Component limits 1e-6 m, 1e-8 m/s, 1e-10 rad for roundoff.|
|T12-04|PASS|Exact prefix on parent and nested interventions. Negative test perturbs a prefix point and requires rejection.|
|T12-05|PASS|Cruise control and wind boundaries: 0.616957 m, 3.9515e-6 m/s, 6.803336e-8 rad per 10 ms vs <1 m, 0.2 m/s, 0.01 rad; bounded by 100 m/s, 20 m/s^2, 1 rad/s for this fixture. Not a trim test.|
|T12-06|PASS|30 s S1 +0.005 aileron window gives 3.898627 m final; +1 m/s east wind window 1.375966 m; both exceed 0.01 m discrimination floor. Seven command channels separately observed.|
|T12-07|PASS|GNSS denial at 6 s, 1 s long, exact Track equality. Separate matched navigation fixture rejects GNSS updates during outage.|
|T12-08|PASS|Same inherited aileron event, parent and root links, nested east ramp final 0.8190686 m vs parent. Reversed event time rejected.|
|T12-09|PASS|20.003 s realized 20.010 s on all seven physical channels; 24 s ramp first change 24.01 s. Norm-preserving body rotation; 3/4/-12 m -> H 5, altitude +12, 3D 13, q/-q error zero.|
|T12-10|FAIL|Native 0.01 vs 0.005 s on 2501 aligned samples: 117.675 m peak at 2 s vs <1 m. Same strict >2 s trim predicate switches on different steps. After 3 s <1 m; final differential effect error 0.00115016 m vs <0.02. Matched synthetic trim predicate ge 1.9975 gives 0.3085 m max. Separate diagnostic, not a waiver or source change.|
|T12-11|PASS|S1 local step +/-0.00075 at 20 s to 25 s: peak errors 0.00733/0.00728 m vs 0.14341/0.14366 m responses (<10%). Derivative relative change 0.000309669 (<0.03). Reduced analytic circle 1e-14 m, Jacobian relative 4.4e-11. Real forward 2 s endpoint error 0.809502 m is one observation, not a calibrated bound.|
|T12-12|PASS|Straight analytic covariance incl cross terms, affine UT to 1e-12; invalid inputs rejected. Combined case min eigenvalue 0.111253 m^2, analytical/MC endpoint relative difference 0.0483002 (100 draws).|
|T12-13|PASS|6000 draws, UT maximum mean discrepancy 0.185 standard errors (<5); covariance relative 0.0219 vs 5 sqrt(2/(N-1)).|
|T12-14|PASS|Identical seed and first substreams reproduce paths; counted 35/100 deliberately overflowing pairs. No such failures in the 100-pair demo.|
|T12-15|PASS|Sample moments, quantiles, ttest comparison and convergence checked independently; held-out synthetic vertical pointwise coverage 0.9477 vs 0.95 within five sampling SE. Not a simultaneous band.|
|T12-16|PASS|Future invalid state/covariance cannot change forecast. Modified future physical control at 7.5 s leaves 7 s estimate-based forecast and covariance exactly unchanged.|
|T12-17|PASS|EKF/UKF standalone equal to respective serial Both results; NotExecuted empty counterpart. Seven events, seven recovery records, 351 rows in short fixture. Integrated 801 rows per filter.|
|T12-18|PASS|Physical runtime smoke S1..7 end times 300/240/180/300/240/300/81.31 s; finite tracks. S7 terminates at simulated impact. Not full estimator acceptance in each scenario.|
|T12-19|NOT APPLICABLE|No autopilot exposed; no validated gains or feedback loop.|
|T12-20|PASS|Reloaded nested track identical, immutable repeat reused same ID, checksum and ancestry checked. Failed publication not retrievable.|
|T12-21|PASS|Automated MATLAB callback path: load, play, pause, seek, compute, overlay, resume, reselect, reload, plots. 13.56 / 12.93 offscreen timer updates/s below target. Human visual and rendering-rate acceptance pending.|
|T12-22|PASS|Unsupported event, invalid range, overlap, time reversal, traversal, missing branch, invalid forecast span after reservation, and failed-result guard tested. No forced executable crash.|
|T12-23|PASS|Two workers identical paths (0 m difference) and input order, nested call falls back to serial. Physical ensemble serial only.|
|T12-24|PASS|Launcher operation LaunchSimulationGUI executes, option 14 added. Diff retains 0-13 case bodies and old operations. No side-effecting rerun of historical menu operations.|
|T12-25|PASS|Frozen Block 11 fast regression: 6 pass, 0 fail/skip/not run, workspace override.|
|T12-26|PASS|MAJOR.Simulation/1.0 reopened with forward states, four stored measurement streams, prediction, 100 pairs, ancestry and comparisons. No simulation on access.|

## Reproduction and execution

Run from MAJOR: `python C:/Users/lalit/AppData/Local/B12_e8b8d04177/guard.py final` before and after tests and before any future staging/commit. Require zero discrepancies; stop and preserve evidence otherwise. `addpath(pwd); report=simulation.RunSimulationTests();` returns AllCorePassed false while T12-10 remains failed. Tests require local registered and legacy fixtures. The 26 rows above classify requirements; the MATLAB runner has 10 core test functions plus navigation, integrated, and prediction stages, not one function per row. Several integration tests re-open cached branches; first computation and cache reuse have separate evidence.

Local evidence root `C:/Users/lalit/AppData/Local/B12_e8b8d04177/`: guard.py, baseline.json, numeric time-stamped check JSONs, recovery/, RunFullPipeline.m (original SHA-256 f41d2dce1d1c3761a91d9a27e63d32d8d2c18016b83645b5cc1de0535c4154a9), acceptRoot2.txt / acceptNeutral.txt (both 9 pass, 1 fail, 0 incomplete, process exit 1), combo2-summary.txt, regression.txt, channel-final.txt, fullAndTiming.txt. Second verified package backup: sibling MAJOR_ARCHIVE/B12_e8b8d04177/recovery. Baseline SHA-256 55e1909170114f36199ed6d9e86ee0d2cb366d8743be31b771c142b52c98fee1.

Earlier attempts retained: coreSuite1.txt included a test fixture mutating the speed before its norm check (fixed by using untouched source). coreSuite2.txt temporarily logged the native trim miss without failing; it is NOT the acceptance result. Original threshold restored. acceptRoot1.txt encountered the normal EOF status on sensor byte capture; direct probe read 17199/17199 bytes with code -4. Fixed by requesting exact sizes and checking read count. An early exact comparison to median dt was replaced by reading script dt and checking measured times. Wind local approximation had 0.035 m error vs 0.0593 m response; not exposed.

MATLAB R2024b Update 9, 24.2.0.3212159; checkout success for MATLAB, Control System, Statistics and Machine Learning, Parallel Computing, Sensor Fusion and Tracking, Navigation, Aerospace Toolbox, Aerospace Blockset, Optimization and Signal Processing (24.2). Block 12 directly uses MATLAB/Java/.NET, Statistics and optional Parallel; frozen estimation/sensor transforms retain their original dependencies. No Simulink model or new toolbox installation. JSBSim 1.3.1 build 1837. MATLAB checkcode across 38 files: 14 diagnostics: AGROW DiscoverExperiments (1), Fingerprint (3), LoadExperiment (1), RunSimulationGUI (1), Schedule (2) for incremental lists/XML; FNDSB LocalResponse (1), RunBranch (2) explicit indices; STRQUOT Flight (1) header quoting; ISCL PhysicalEnsemble (1) event count; NASGU RunSimulationTests (1) dynamic test call captured by evalc. No undefined-reference reports. Launcher 18 before and 18 after. No suppressions added.

S1-S7 JSBSim engine times 1.904/1.848/1.321/2.112/1.565/1.907/1.234 s. 30 s branch compute 1.077-1.330 s excluding final persistence, combined 12 s case 20.89 s; 20 paired nonlinear runs 27.85 s. Reduced 500 pairs serial 0.10197 s, two threads cold 6.55 s, warm 0.09444 s. GUI defaults to serial. Preview 0.00036-0.00363 s after offline fitting. These are individual local observations, not timing guarantees.

## Demonstration IDs in production/Simulation

|Role|ID|
|---|---|
|300 s registered root|B12_c5e7e735-421a-4d65-aa24-e7a9afa15c81|
|300 s no-op|B12_1725682b-3ee8-4520-ac4c-e2ce2f86b4a5|
|30 s root|B12_5ebf601d-06a2-4867-b6c5-d444b17a41f7|
|30 s no-op|B12_f10ae45b-43cb-42e0-8faf-22dd1a5d88fd|
|Aileron|B12_968aaf9d-065d-4e93-ace8-08f0f5b94264|
|Wind|B12_904d5f8e-7241-4f64-a48f-50245dc175b1|
|Nested wind ramp|B12_3b3b373c-812d-47fe-ae4b-08b648b6dc57|
|GNSS loss|B12_9c6bbd41-e647-4750-ab20-0dfca03b6aeb|
|Combined, forecast and 100 pairs|B12_1c354bba-eef8-4b4a-bdb9-325838aa66ec|
|Physical 20 pairs|B12_138b8634-b3a0-44cf-8e2d-e68ef2b51fa4|

For S1 at 7.5 s a +0.005, one-second aileron window with uniform common east wind +/-0.2 m/s and fractional gain +/-0.02 gave mean east effect 0.3732299 m, approximate 95% paired mean CI [0.371353,0.3751068]. Reduced future +1 deg/s rate change at 8 s for 2 s gave mean east effect 2.152914 m [2.152715,2.153114]. These are DIFFERENT interventions and models, not a comparison of their predictive accuracy.
