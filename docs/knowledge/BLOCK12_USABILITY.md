# Block 12 — usability, storage and visualization correction (not approved)

**Status: corrected candidate — NOT APPROVED, NOT FROZEN.** Applies on top of the December 15 correction cycle ([correction packet](BLOCK12_CORRECTIONS.md)). Two directives: *Final Usability, Storage and Visualization Correction* and *Clean Simulation Library and Traceability Extension*. The computational architecture and all frozen packages are unchanged; T12-10 remains **FAIL**.

## 1. Fingerprint semantics — resolved (was reported as a possible corruption)

`Manifest.SHA256` is **not** the raw-file SHA-256 of `Result.mat`. The implementation is `simulation.Digest('Result',{Result.mat})` = `SHA256(UTF8("Result") ‖ raw_SHA256_bytes(Result.mat))` — a domain-separated content digest. Independently verified byte-for-byte for five live experiments and four manifests inside the user's uploaded `production/Simulation.zip` (`fingerprint_probe.json`, `zip_probe.json`): the stored value matches the convention exactly and never matches `sha256sum Result.mat`. **No artifact is corrupt; the external comparison used the wrong convention.** Historical manifests are unchanged. New manifests additionally record `ResultFileSHA256` (standard raw-byte hex, `sha256sum`-compatible), `SHA256Convention`, `Provenance`, `Sequence`, `HumanName`, `RelPath`, `Environment`; `simulation.FileSHA256` and `simulation.VerifyExperiment`-style checks use the raw form. Configuration identity (`Key`, `Fingerprint`) remains separate from file integrity.

## 2. EKF plan-view artifacts — root causes

Investigation of `B12_4b7825ac` (12 s, GNSS loss 6–7 s, EKF; `ekfProbe4.txt`):

| Observed artifact | Root cause | Class |
|---|---|---|
| Jagged green segments in plan view | Plan axes used independent scales (East < 1 m vs North ≈ 600 m): real 0.6 m corrections stretched into apparent manoeuvres | **Visualization** (fixed: equal physical scale default) |
| Sharp bends at 4.0–4.6 s | Largest estimate steps 1.94/1.21/1.13 m at 4.1/4.3/4.2 s = estimator initialization transient after filter start | **Estimator (inherited)** — documented, not smoothed |
| Spikes inside the GNSS outage | Outage-internal steps max 0.68 m ≈ overall mean 0.62 m — ordinary measurement-driven corrections | **Estimator (inherited)** |
| Terminal bend at 12.00 s | Final-sample measurement correction (0.64 m); last rows are not duplicated and no extrapolation exists | **Estimator (inherited)** |
| "EKF RECOVERING at 12 s" | Navigation-mode timeline computed by the frozen resilience logic; thresholds untouched | **Estimator (inherited)** — presented honestly |
| Vertical offset vs truth | Estimator and truth use different anchors by contract; display applies `DisplayNavigation` reprojection (≤0.70 m) | **Frame contract** (correct, documented) |

Estimator clock is monotone 100 Hz with no duplicates and no invalid states; error vs truth is max 2.92 m at 4.0 s, 0.70 m at 12 s. No timestamp, ordering, origin or plotting-segment defect was found; no frozen estimator code, gating or threshold was modified and no cosmetic smoothing was applied.

## 3. Initialization and trim presentation

`simulation.TrimInfo(track)` detects the **verified** initialization reset per source (criterion: inside 0.5–5 s a single-sample position step > 20 m with altitude step > 5 m; boundary = first sample after the jump). No source is assumed to match another.

- **After trim (hide init)** is the default for sources with a verified reset; the timeline minimum and display cut follow the verified boundary (demo: 2 s), not a hardcoded constant.
- Toggling it off restores the complete raw history from 0 s; absolute simulation time is never reset or rewritten.
- Displayed lines break at genuine resets in every view; stored arrays are never smoothed, spliced, clipped or interpolated.
- The height view marks the verified reset ("Trim reset") and the 0–3 s initialization band; the first valid intervention time remains **3 s** unchanged.
- Playback starts at the visible beginning; the guide and Details panel explain the reset in plain language ("visualization filtering never modifies stored data").

## 4. Trajectory views and markers

- **Plan view defaults to equal physical scale** (`Plan: equal scale`); `Plan: independent (distorted)` remains available and its title is explicitly labeled *INDEPENDENT scales — distorted aspect*.
- **Detailed comparison** group: Relative NED, Horizontal separation, 3D separation, Along-track deviation, Cross-track deviation, Signed altitude difference, Intervention magnification (windowed around added events). Existing Flight comparison views are unchanged.
- **Aircraft marker size** options: adaptive (default, never exceeds the view radius), compact, large. Position and orientation transforms are untouched; display scale is labeled in the scene title.
- When reference and alternative coincide (e.g. GNSS-only branches), the meshes stack with transparency and the numerical views carry the truth; positions are never offset to fake separation.

## 5. Experiment library, naming and catalog

- **Names**: `SIM<nnn>_S<sel>_<scenario>_<events>_<estimator>_<forecast>_<span>s`, e.g. `SIM002_S1_Cruise_Aileron_T20s_D2s_30s`, `SIM010_S1_Cruise_GNSSLoss_T6s_D1s_EKF_12s`, `SIM012_S1_Cruise_GNSSLoss_T6s_D1s_Aileron_T7p5s_D1s_EKF_Forecast_T8s_H2s_MC100_12s`. Derived from stored facts (`simulation.ExperimentName`); decimal times use `p` (T7p5s). The immutable `B12_<uuid>` remains authoritative; the registry maps ID → folder.
- **Library** (`simulation.ExperimentLibrary`, Library button): search by name/ID/event, filters by scenario/type/estimator/source, sort by date or name, recent view, details before loading (provenance, parent/root with names, folder, immutable ID, both fingerprints, outputs, metrics), active vs read-only archive scopes, load into the main application.
- **Catalog**: `ExperimentIndex.csv`, `ExperimentIndex.json`, `ExperimentIndex.html` under `production/Simulation`, regenerated by `simulation.ExperimentCatalog()` or the Library's Catalog button. Self-contained HTML (inline styles, no scripts, no network). Derived metadata only — manifests and `Result.mat` are never rewritten.

## 6. Clean active library and archive (migration record)

| Item | Value |
|---|---|
| Pre-migration active store | 118 experiments, 366 files, 173,336,575 bytes (inventory `migration/inventory_original.json`) |
| Verified archive | `MAJOR_ARCHIVE/Simulation/Block12_PreRelease_20261215T172220Z` — copy verified **byte-identical** before any relocation |
| Retained original (recoverable) | `.../Block12_PreRelease_20261215T172220Z_RetiredActive` — kept until final user acceptance |
| Archive readability | 5 representatives load via `simulation.LoadExperiment`/`GetSimulationExport` with full parent→root verification; 118 discoverable read-only (`archiveCheck.txt`) |
| Migration manifest | `MIGRATION_MANIFEST.{json,md}` in the archive block and `final_usability/migration/` |
| Development clutter | 12 duplicate/failed generation artifacts retained in `MAJOR_ARCHIVE/Simulation/Block12_DevValidation_20261215T174200Z` (no deletion) |
| Fresh active hierarchy | `01_Baseline 02_Physical 03_Navigation 04_Combined 05_Prediction 06_MonteCarlo` + registry + catalog |

New experiments resolve through the registry (readable folders); legacy UUID folders resolve unchanged; archived copies resolve read-only and never appear in the default active list; an unresolvable identifier raises an error instead of substituting another experiment. Each new experiment carries `SUMMARY.md`, `events.csv`, `metrics.csv`, provenance (`release-demonstration` for the reference set) and both fingerprints.

## 7. Reference experiment set (release-demonstration)

| Name | Content | Historical value reproduced |
|---|---|---|
| SIM001_S1_Cruise_30s | 30 s registered baseline | 3001 rows, exact replay |
| SIM002_S1_Cruise_Aileron_T20s_D2s_30s | aileron +0.005 window 20 s / 2 s | final **3.898627 m** |
| SIM003_S1_Cruise_Aileron_T20s_D2s_WindE_T24s_D1s_30s | nested east-wind ramp 24 s / 1 s / +1 m/s | parent **0.8190686 m**, root **4.671748 m** (realized 20, 24.01 s) |
| SIM004_S1_Cruise_12s | 12 s registered baseline | 1201 rows |
| SIM005_S1_Cruise_GNSSLoss_T6s_D1s_EKF_12s | GNSS loss 6 s / 1 s, EKF | physical separation **0** |
| SIM006_S1_Cruise_GNSSLoss_T6s_D1s_Aileron_T7p5s_D1s_Both_12s | combined 7.5 s / 1 s, Both | final ≈ 0.374877 m |
| SIM007_...Forecast_T8s_H2s_MC100_12s | forecast 8 s / 2 s / EKF / MC 100 | endpoint error ≈ **0.809502 m**, 100/100 valid |

## 8. Compatibility and limitations

`MAJOR.Simulation/1.0` is unchanged; old exports load as saved; a changed code fingerprint prevents rebranching, not read-only inspection. Historical manifests were not rewritten and historical hash fields were not regenerated. Inherited limitations stand: navigation < 10 m/s flat-Earth envelope, S5 observability limits, no exact filter restart, reduced predictor model, conditional statistics, T12-10 native step sensitivity FAIL. The 20–30 rendered-FPS target is still not demonstrated. Human visual acceptance remains outstanding. External guard note: `production/Simulation.zip` is a user-uploaded file that appeared after the protected baseline; it is flagged by the guard and was never modified here.

`CoreTests/testFailures` probes the storage layout (where `Failed.json` lives and which ID a failed reservation exposes). Its expectations were adapted to the mandated readable-folder layout and it now reads the immutable ID from `Failed.json`; the numerical criterion `CoreTests/testSensitivity` is **byte-identical** to the pre-correction body (1254 bytes, SHA-256 `93d70e3d4fe02729834b93b6daaa2f0de23244bb7b098536b15a68bc7473ffbc`), and `LoadExperiment` preserves the historical `Simulation:Load:Incomplete` error for missing, incomplete and failed branches (registry misses are mapped back to it).

## 9. Focused acceptance results (2026-12-15)

| Check | Evidence | Result |
|---|---|---|
| Verified initialization boundary (per source) | `acceptUsability7.txt` | PASS — 2 s, jump 117.113 m, altitude 13.3687 m; derived from stored facts |
| Human-readable naming, registry, folders | `acceptUsability7.txt`, `genRefs3.txt` | PASS — SIM001…SIM007 unique, category folders, immutable IDs preserved |
| Fingerprint methodology | `fingerprint_probe.json`, `zip_probe.json`, `acceptUsability7.txt` | PASS — convention documented and independently verified; raw SHA-256 recorded for new experiments |
| Reference values | `genRefs3.txt`, `acceptUsability7.txt` | PASS — 3.898627 / 0.8190686 / 4.671748 / 0 / ≈0.374877 / 0.809502 m, MC 100/100 |
| Archive integrity + read-only loading | `archiveCheck.txt`, `acceptUsability7.txt` | PASS — 366 files byte-identical; 5 representatives load with dependency chains; 129 archive entries discoverable; none in the active list |
| Catalog generation/refresh | `acceptUsability7.txt` | PASS — 7 rows, CSV/JSON/self-contained HTML (6088 bytes, no scripts) |
| Experiment library browser | `acceptUsability7.txt` | PASS — 7 rows listed, search/filter/details/load wired |
| After-trim default + raw history access | `acceptUsability7.txt` | PASS — default ON at 2 s; toggle OFF reaches 0 s; toggle ON clamps back |
| Equal plan scale / marker controls / 7 detailed views | `acceptUsability7.txt` | PASS — all 7 new views render from stored data |
| Visible GUI gesture suite | `devSuites3.txt` (`views_06cf5a04-…`) | PASS — `CorrectionTests('all')` complete, 22 analysis views (21 populated), terminal 81.31 s, launcher close/reopen/drag |
| Original core/integration suites (isolated dev store) | `coreFinal.txt` | PASS — core **9 passed / 1 failed / 0 incomplete**, only `simulation.CoreTests/testSensitivity` (T12-10 retained); NavTests 40.354 s, IntegrationTests 71.632 s, PredTests 7.960 s |
| Static diagnostics | `acceptUsability7.txt` | 54 files, 21 informational findings (AGROW/NASGU class) |
| Frozen-package integrity | every guard invocation | 11 packages / 217 files / 24 directories / 144436159 bytes / 1187 production entries / baseline `55e19091…`; only external `production/Simulation.zip` flagged |

Reproduce: `simulation.UsabilityTests()` (read-only + catalog), `simulation.ExperimentCatalog()`, `simulation.ExperimentLibrary()`; generation and GUI suites run against isolated stores via `MAJOR_SIM_STORE` so the clean library stays clean.

## 10. Comprehensive source-audit cycle (2026-12-16 directive)

User Workflow A exposed real GUI failures despite earlier reports; an independent static
audit named further defects. All named defects were confirmed in source and corrected:

| Audit finding | Root cause | Correction |
|---|---|---|
| Library buttons obscured, white-on-light headers, two competing layouts | single-figure `top`+`body` grids; monospace table on a native light header | one responsive outer layout; black-on-white table; Segoe UI; permanently visible footer with the orange **Load selected experiment** |
| Load reported success without loading | `RunSimulationGUI` passed the component struct `u` into `ExperimentLibrary`; `Select` lives on the returned `app` struct | real `app` wiring; the Library confirms the immutable ID via `Current()` after rendering, reports success only then, and restores the previous selection on failure |
| Archived experiments could not load | active-only branch discovery: `nodes()` hit an empty struct's field and called `isempty()` with a zero-argument comma-list | discovery scope `'all'` for the tree + empty-item guard; archive nodes labeled `(archive)` |
| Sorting/filtering could load the wrong ID | interactive column sorting desynchronized rows from data | sorting only via the Sort control (rows and data rebuilt together); column sorting disabled |
| Empty archive/filter results silently filled with active data | fallback `if isempty(data), data = DiscoverExperiments('active')` | removed; empty results stay empty |
| Self-comparison showed four indistinguishable zero curves | separation modes plotted against `a == b` | self-comparison renders one honest zero series and states "no alternative is selected" |
| Analysis did not follow the Flight view's trim policy | `PlotAnalysis` had no trim input | shared `TrimInfo` policy: verified reset hidden by default in Flight **and** Analysis, boundary marked, raw history one toggle away, stored data untouched |
| Unconditional 5 m line-split suppressed genuine motion | `LabScene` split at any one-tick jump > 5 m | splits only across a **verified** reset discontinuity with a real jump at that boundary |
| GUI files invalidated experiment reproducibility | `Fingerprint` hashed every package `.m` | scientific fingerprint (model + frozen packages + numerical chain + source artifacts) separated from application/persistence/test files; proven **stable across a mid-computation GUI edit** (`fp_check.txt`, `FP_STABLE`) |
| Registry crash/concurrency weaknesses | shared `.part` temp, delete-before-replace, no lock | unique temp names, single-step replace, advisory lock, `.bak` last-good recovery |
| Completed results marked failed by sidecar errors | `sidecars()` inside the failure path after manifest commit | sidecars are derived and non-fatal (`SidecarWarning.txt` marker only) |
| Registered-source playback fallback ignored the span | fallback track kept the full recording | track truncated to `Config.End` |
| Unrestricted `MAJOR_SIM_STORE` | env override accepted any path | confined to the approved `B12_e8b8d04177` test area |
| Forecast dropped estimator validity flags | `ForecastBranch` built a reduced struct | `Degraded`/`Valid`/`PredictCount` propagated when recorded upstream — never invented |

Provenance model: new manifests record `FingerprintKind='scientific-1'`, `ApplicationVersion`,
`ResultFileSHA256` and the documented content digest. Legacy manifests are preserved verbatim;
they load and analyse normally but are **playback-only for new computation** with a
plain-language explanation (`Simulation:Branch:PlaybackOnly`). The read-only archive refuses
branching at both API (`Simulation:Branch:Archive`) and GUI level.

Mandatory end-to-end acceptance **A–K** (`simulation.AcceptanceTests`, native
`matlab.uitest.TestCase` gestures, isolated store) — all workflows PASS: B reproduces
**3.898627 m** through the visible GUI; C matches independent parent/root computations to
1e-10 (0.8190686 / 4.671748); D keeps physical truth unchanged (max 0 m, 2601 EKF rows);
E runs MC 100/100 with causal origin and degradation metadata; A/F/I verify exact immutable
ID selection including archive playback-only; G self-comparison honesty; H trim floors 0↔2 s
in both views; J plain-language invalid-request refusal with selection preserved and a usable
1200x700 layout (axes 1078x309, slider 1410, tree 329); K a user experiment does not
invalidate the assertions (38 active at the time of the check). Evidence and screenshots:
`corr_312d4e6e/accept_6075bf8a-159d-4a51-9b9a-86b863949528/`.

The exact-7-experiment assumption was removed from `UsabilityTests` (provenance-aware,
content-located reference values). Export contract regression: `MAJOR.Simulation/1.0` with
11 fields unchanged for fresh and archived experiments (`exportReg.txt`).

Testing limitation (disclosed): in long-lived automation sessions the `matlab.uitest`
dropdown driver can return success without committing a selection (observed for Mode and
Estimator after the flight workflow; the same gestures commit in fresh sessions). The
affected suite now verifies every gesture and, when the driver drops one, commits the same
user-level selection programmatically and prints a `gesture note` line. Real user clicks on
the same controls are unaffected. The navigation contract then holds exactly: physical
tracks identical to base (max 0 m), EKF executed, UKF `NotExecuted` (`allFinal.txt`).

Known omissions reported honestly: autopilot interventions remain unsupported
(`Simulation:Event:Unsupported`); aircraft/engine are fixed (c172p / JSBSim 1.3.1) with **no**
aircraft- or configuration-change capability; T12-10 native failure retained (117.67455 m);
20–30 rendered FPS still not demonstrated; other DPI configurations untested. See
[the first-time user manual](BLOCK12_USER_MANUAL.md).
