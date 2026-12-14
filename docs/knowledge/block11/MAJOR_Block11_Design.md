# MAJOR | Block 11 engineering design
**Revision 1.0 — Functional design frozen, 13 December 2026**

GPS-Denied Navigation and Adaptive Robustness Analysis

## 1. Purpose and authority
MAJOR is a research simulator with educational interactivity. Block 11 characterizes navigation under GNSS degradation, not a guarantee of accurate navigation. A physically explainable inaccurate estimate is a valid result; an invalid computation is not. Blocks 1–10 are accepted as the established baseline, not independently revalidated here. No implementation is authorized by this document alone.

Basis: user-approved 15 architecture choices and eight implementation choices; supplied docs(1).zip, docs/knowledge at documented revision 93ee26948340f7ed6222303080e4662cb1a52430. Live GitHub access to Aditya-309/MAJOR returned 404; direct Git access failed. Exact current signatures and compatibility remain to be resolved locally during implementation. No MATLAB tests were executed.

## 2. Frozen decisions
| ID | Requirement |
|---|---|
| F01 | Dedicated resilience layer, not a new estimator |
| F02 | Multiple independent GNSS windows, including until flight end |
| F03 | Select EKF, UKF or both |
| F04 | Compare IMU-only and IMU+magnetometer with GNSS-aided reference |
| F05 | Complete, intermittent, partial and corrupted GNSS |
| F06 | Existing recovery algorithm; new monitoring only |
| F07 | NORMAL, DEGRADED, DENIED, RECOVERING descriptive modes |
| F08 | TAS and dynamic pressure diagnostic only |
| F09 | All seven existing scenarios |
| F10 | New generation or registered flight replay |
| F11 | Outages within existing flight timeline |
| F12 | Configurable IMU and magnetometer degradation |
| F13 | Static results and dedicated MATLAB GUI; playback and modification in Block 12 |
| F14 | Error, drift, uncertainty, health and recovery analysis |
| F15 | Persistent experiments and multi-seed statistics |
| B01–B08 | Dedicated GUI; playback deferred; automatic matched reference; presets plus custom values; separate reacquisition and sustained convergence; auto-save including failures; serial with optional parallel; continue independent branches on failure |

## 3. Architecture and boundaries
```
GUI / programmatic experiment configuration
                |
    Existing RunFullPipeline generation OR registered source
                |
        Immutable source + provenance
                |
    Matched branch planner / degradation events
       |                 |                  |
    Reference       IMU-only*         IMU+mag*
       +-----------------+------------------+
                |
      Existing Block 9 preprocessing
                |
      Existing Block 10 EKF / UKF
                |
      Causal diagnostics and mode tracking
                |
      Independent evaluation <--- truth (evaluation only)
                |
      Comparative metrics / Monte Carlo aggregation
                |
      Static GUI results + experiment manifest
                |
      Block 12 timestamped read-only integration
```
*During complete GNSS loss; surviving GNSS updates remain eligible during partial/intermittent degradation. All branches share the physical flight; no physical trajectory branching in Block 11.

## 4. Reuse contract
| Existing owner / function | Block 11 action |
|---|---|
| RunFullPipeline | Invoke existing explicit operations; do not duplicate launcher |
| ApplyScenarioSensorEvents | Reuse or extend production event pattern |
| SensorDataContracts, PreprocessRun | Reuse canonical units, validity, availability and preprocessing |
| RunStateReconstruction, EstimationConfig | Public estimator entry/configuration; select existing chains |
| StateTransitionModel, RunFilter, BuildMeasurementTimeline | Internal; preserve equations, actual-dt propagation and eligibility |
| SensorHealthMonitor, MonitorUpdate | Consume existing diagnostics; no new FDIR algorithm |
| EvaluateAgainstGroundTruth, CalculateEstimationMetrics | Reuse evaluation and window metrics through supported interfaces |
| BuildInvestigationEvents, CalculateNISPerType, CompareEstimators | Reuse event and consistency outputs; extend aggregation only |
| RunMonteCarlo | Reuse compatible seed/statistical mechanisms; existing analytic truth/external root is not automatically JSBSim workflow |
| GetEstimationReport, DiscoverRuns, InspectRun | Read-only discovery and result access |

Most +estimation functions are internal. Prefer public API and existing reports; any required new public seam must be minimal, backward-compatible and explicitly authorized if it changes protected source. Do not copy existing algorithms. Preserve Blocks 1–8, +preprocessing, state layout, contracts, historical data and existing registered artifacts. New outputs through sanctioned writers only; no manual registry mutation.

## 5. Experiment configuration and branches
Configuration includes schema version, source mode and RunID or scenario, estimator selection, aiding selection, GNSS/IMU/mag event list, seed list, execution mode, recovery criteria, and preset provenance. Use actual source start/end timestamps and SI units. GUI and programmatic entry use the same validator and controller. Support S1 StraightAndLevelCruise, S2 ControlledClimb, S3 CoordinatedTurn, S4 CombinedManeuver, S5 WindDisturbance, S6 GPSOutageReference, S7 SimulatedControlFailure. Scenario 7 is not a crash model.

Reference is the matched GNSS-aided source with the same truth, underlying noise, initialization policy and non-target settings. For combined faults, provide a GNSS-only matched control retaining other configured faults when feasible; label any all-healthy comparison separately. Reference is automatic per selected estimator. Do not call an already degraded source healthy. S6 legacy outage 60–240 s inclusive: use documented unmasked measurements or regenerate matched measurements with existing pipeline; if not possible, report reference unavailable and do not claim matched comparison. Do not silently restore missing measurements. Branch B disables magnetometer by experiment policy during complete denial; branch C retains it. This is intentional configuration, not FDIR isolation. Before/after, use common aiding settings. For partial/intermittent/corrupt windows, label configurations by actual available sensors rather than calling them IMU-only. If scheduled mag switching is unsupported, seek authorization for minimal interface extension; do not silently use whole-flight disable as equivalent.

## 6. Event realization
New events use [start,end), except until-flight-end includes final eligible sample. Preserve legacy S6 semantics. Reject negative/nonfinite duration, out-of-range events, conflicting same-channel overlaps and unsupported parameters. Adjacent windows allowed; simultaneous different-sensor faults allowed with deterministic composition or reject ambiguity. Record requested and realized boundaries, affected sample counts, units, seeds and original availability. Do not create fake samples or split segments solely for availability. Initialization at flight start without GNSS requires supported causal initialization; otherwise reject clearly.

| Event | Realization / controls |
|---|---|
| Complete GNSS | All GNSS updates unavailable |
| Intermittent | Periodic on/off durations or seeded per-sample dropout; validate probabilities and durations |
| Partial | Position-only or velocity-only availability; use existing per-type contract if supported; never zero-fill missing channels |
| Corruption | Constant bias, ramp, noise increase, transient outliers; available measurements remain subject to normal quality/gating |
| IMU | Accelerometer/gyro noise, offset, drift, scale factor; use existing sensor models and declared units |
| Magnetometer | Noise, bias, transient disturbance, availability loss; preserve sole-reference FDIR policy |

Presets must derive from existing documented noise/config values or explicit user parameters; no invented validated magnitudes. Record additive vs replacement semantics, axes and units; avoid double noise injection and do not give true injected errors to estimator. Complete IMU loss is outside ordinary supported scope; invalid propagation inputs produce explicit branch failure, not a fabricated motion model. Partial GNSS and timed mag controls are source-dependent integration gaps, not proven current capabilities.

## 7. Navigation mathematics and modes
Preserve x=[pN,pE,pD,vN,vE,vD,roll,pitch,yaw,bax,bay,baz,bgx,bgy,bgz], 15 states, existing nine non-estimated consider parameters, EKF/UKF settings, Q/R provenance, WGS-84/local NED, body x forward y right z down, ZYX Euler, scalar-first quaternion, SI and magnetic T. Keep actual-dt ZOH IMU propagation and existing covariance protections. No new states, airspeed fusion, covariance inflation, forced resets, retuning or truth-assisted correction. Forward estimates are primary; smoothing if produced remains separately labeled offline.

Modes are causal descriptive diagnostics, not filter switches. NORMAL: required aiding available and accepted under existing health logic. DEGRADED: partial aiding or detected degradation. DENIED: no usable GNSS over configured cadence-aware monitoring interval. RECOVERING: aiding resumes after degraded/denied state until sustained operational criterion met. Denial takes precedence; renewed degradation interrupts recovery. No fault schedule or truth labels enter mode logic; scheduled windows shown separately in evaluation. Initialization/unavailable diagnostic data uses an explicit status flag rather than inventing a mode. Use actual expected sample cadence, not IMU tick absence, to detect loss. Record transition timestamp and reason. Operational recovery is distinct from truth-based accuracy recovery.

## 8. Recovery and evaluation
Record configured end, first available/eligible returning measurement, first accepted correction, and sustained recovery time separately. Operational criterion uses configurable accepted-update/health dwell; accuracy criterion uses user-specified error bound and dwell with truth only in evaluator. No universal threshold is asserted. If unset, report convergence not assessed. If interrupted, never accepted, flight ends, or branch fails, report distinct outcomes; do not assign zero recovery time. Use first sustained interval and record onset and confirmation time. Adjacent outages limit recovery observation.

Use existing metric conventions and angle wrapping. Position error e=estimate−truth; horizontal norm sqrt(eN²+eE²); 3D norm sqrt(eN²+eE²+eD²); RMSE=sqrt(mean(norm(e)²)) on declared common evaluation grid. Report sample count, interval, units, alignment and missing data. Separate pre/during/post and per-event entry, last in-window, peak, RMSE, net error growth and growth rate (actual elapsed time; undefined for zero duration). Velocity and attitude errors, bias estimates (not individual accuracy guarantees), covariance, NIS, NEES, coverage, acceptance/rejection, runtime and TAS/q diagnostics. Use existing evaluation subspace, covariance convention and stable solves. Do not interpret sequential NEES/NIS as independent trials. No invented numerical results or performance pass thresholds.

Failure explanation records observed behavior, evidence pointers, possible contributors and limitations. Distinguish injected truth-side event, detected fault, accepted measurement, actual error and numerical failure. Never assert unique cause from correlation. No external AI.

## 9. Statistical execution
Single run or explicit independent seed list. Match underlying noise and truth within each seed; distinct streams for injected faults; record seed derivation. For registered-flight Monte Carlo, regenerate sensor realizations using supported existing pipeline or reject if impossible; repeating identical data is not independent MC. Use existing statistical helpers; fixed-time independent ensemble ANEES with appropriate degrees of freedom and stated confidence; single-flight metrics descriptive. Report mean, median, SD, quantiles, paired differences, recovery counts and denominators. Failed branches remain visible; report valid sample counts and censoring. Serial default; optional parallel only if supported, no nested pools or concurrent unsafe registry writes. Continue independent branches after failure; no automatic retuning or silent retries.

## 10. GUI and persistence
Dedicated MATLAB graphical configuration interface with source selector, event table, presets/custom parameters, estimator and aiding selectors, seed controls, recovery criteria, run progress, error messages and static plots. Show NED 3D/horizontal trajectory, altitude, errors, covariance, bias estimates, NIS/NEES, health/availability/acceptance/modes, recovery, air data and MC distributions using existing plots where possible. No playback, pause, seek, speed or physical branching until Block 12. Provide programmatic equivalent; no manual source editing for normal use.

Proposed additive experiment root production/ResilienceExperiments with ExperimentID, versioned config, manifest, metrics, diagnostics, figures and references to existing RunID→PreprocessID→EstimationID. Use actual project conventions where compatible. Save execution attempt before running; persist each branch status and errors, final complete/partial/failed status, software revision, source hashes, settings, seeds, timestamps and artifact references. Atomic writes and single registry writer; preserve existing data and archive. No large duplicated arrays if existing artifacts suffice. Failed validation/execution attempts have clear status; no success for incomplete runs.

Block 12 read-only handoff: timestamped truth, forward states, covariance, original/modified measurements, event schedule, modes, acceptance, source/branch IDs, config/seeds and units. Save references and schemas. Exact restart may require filter/health internal state or deterministic replay; do not claim checkpoint support or implement it now.

## 11. Acceptance matrix
| Test | Required outcome |
|---|---|
| T01 Legacy no-fault | Existing launcher and outputs unchanged within established tolerance |
| T02 Event boundaries | Multiple/adjacent/end-of-flight events realize correct samples; legacy S6 unchanged |
| T03 Invalid input | Overlap, invalid duration, unsupported init rejected clearly |
| T04 Complete loss | No GNSS updates accepted during outage; valid propagation continues |
| T05 Partial/intermittent/corrupt | Correct per-type eligibility and existing gating; deterministic seeded dropout |
| T06 Aiding comparison | Same truth/noise; timed mag policy correct; no FDIR redesign |
| T07 Recovery | Accepted/rejected return, interrupted and unobserved recovery recorded |
| T08 Causality | Truth/fault labels excluded from operational inputs; prefix invariance where supported; offline smoothing separate |
| T09 Metrics | Known synthetic errors, angle wrap, missing data and event windows verified |
| T10 MC | Independent seeds, matched branches, valid counts and failure retention; serial/parallel equivalence within existing tolerance |
| T11 Persistence | Source unchanged; lineage resolvable; failed attempts saved; reload works |
| T12 GUI | New/replay workflow, all seven scenarios, both estimators, static results and error handling |
| T13 Integration | Timestamped Block 12 contract readable; no playback or branching implementation |
| T14 Protection | No unauthorized protected changes, historical artifact edits or duplicate filter implementation |

Passing means correct feature behavior, not guaranteed navigation accuracy. Record actual test evidence; unavailable tests are not passes. Use existing numerical tolerances or justify new test-specific tolerances without claiming navigation performance.

## 12. Limitations and design defaults
Documented flat-Earth envelope ≤300 s, <10 m/s, low latitude may not cover actual C172 flight speeds; retain model and label out-of-envelope runs, no expanded validation claim. S5 attitude NEES unresolved; weak bias observability, correlated samples, diagnostic-only health, external historical evidence and Scenario 7 limits remain. Do not reopen baseline review. Proposed engineering defaults: half-open new events, reject conflicting overlaps, exclude complete IMU loss, nine logical responsibilities (controller, source/branch, degradation, estimator adapter, status, evaluation, statistics, GUI, persistence), additive experiment root and explicit missing recovery criteria. These are design conventions, not verified source APIs. If a required feature cannot be realized without protected changes, stop only affected work, report exact blocker and request authorization; do not quietly reduce scope.

## 13. Source references
Supplied docs/knowledge: PROJECT_CONTEXT.md; INTERFACES.md; DATA_FLOW.md; DECISIONS.md; ROADMAP.md; blocks/BLOCK_10.md; blocks/BLOCK_11_READINESS.md; STATE_ESTIMATION.md; MATHEMATICS.md; KNOWN_LIMITATIONS.md; VALIDATION.md. Repository: https://github.com/Aditya-309/MAJOR (live access not established). User decisions in current design conversation are authoritative for new scope.
