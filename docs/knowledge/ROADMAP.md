# ROADMAP — Blocks 11-13

The owner accepted [Block 13](BLOCK13_EVIDENCE.md) after manual testing. Launch `VYOMAYAN.m`. The [Block 12 release record](BLOCK12_CLOSURE.md) and native T12-10 failure remain applicable. Earlier milestones below are historical.

## Historical planning notes

Roadmap source: user directive 2026-12-12 (authoritative). Blocks 1–10 are complete and frozen; the roadmap is development-only work on top.

## Block 11 — GPS-denied navigation and robustness (IMPLEMENTED 2026-12-13)

**Status:** implemented in `+resilience/` (18 files) with T01–T14 acceptance
executed (evidence in `production/Preprocessed/TestArtifacts/Block11_20261213/`).
See [blocks/BLOCK_11.md](blocks/BLOCK_11.md) for the implementation map,
reuse trace and semantics. Awaiting independent review before acceptance.

**Starting point (established, not designed):** see [blocks/BLOCK_11_READINESS.md](blocks/BLOCK_11_READINESS.md) for the capability inventory. Existing assets: scenario-level GPS outage events + availability masks, inertial propagation with bias/consider handling, mag attitude aiding, chi-square gating, CUSUM-based FDIR with recovery hysteresis, drift/evaluation tooling. Gaps: no airspeed aiding (by design today), no explicit outage-length management, no re-acquisition tuning, wind sensitivity unquantified in the estimator.

**Constraints carried in:** production estimator remains 15-state; preserve existing estimator bias states; hidden-state/parameter estimation stays out of scope; Blocks 1-8 frozen (new behavior must live in Block 9/10 layers or the production/validation layers with explicit authorization); never isolate the magnetometer as the sole attitude reference in FDIR (S5 lesson).

## Block 12 — Interactive what-if simulation

Interactive scenario/parameter exploration on top of the sanctioned programmatic surface (`RunFullPipeline(Options)` explicit operations, `Options.Corruption`, `ScenarioSelector`, `NoiseSeed`, `ExperimentLabel`). Must not modify frozen generation blocks; extension pattern = production-layer drivers like `ApplyScenarioSensorEvents`.

## Block 13 — Final dashboard and visualization

[VYOMAYAN](BLOCK13_MANUAL.md) browses saved results read-only and submits separately confirmed requests through sanctioned APIs. See [architecture](BLOCK13_ARCHITECTURE.md).

## Exclusions (permanent unless re-decided)

- Hidden-state estimation and additional parameter estimation (user directive).
- 18/21-state production adoption (D-01) — models remain available only as validated non-production options.
- Any certification/operational claims (L-01).

## Sequencing note

Block 11 planning should read: `blocks/BLOCK_11_READINESS.md` → `STATE_ESTIMATION.md` → `MATHEMATICS.md` (process model limits L-05) → `VALIDATION.md` (what evidence exists and where). Do not re-audit the repository.

## 2026-12-14 status

Blocks 1-11 complete and frozen (Block 11 final closure + archival +
GitHub sync of main and robustness-candidate). Next: Block 12
(resilience scenario continuation / what-if integration), then Block 13
(the unified dashboard - NOT Block 12).
