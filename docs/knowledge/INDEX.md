# MAJOR Knowledge Map — Index

[Usability, storage and visualization correction](BLOCK12_USABILITY.md) · [First-time user manual](BLOCK12_USER_MANUAL.md) · [Correction suite and numerical disposition](BLOCK12_CORRECTIONS.md) · [Original evidence](BLOCK12_ACCEPTANCE.md) · [Execution checkpoint](BLOCK12_CHECKPOINT.md)

[Block 12 - flight laboratory](blocks/BLOCK_12.md) | [Block 13 handoff](BLOCK13_HANDOFF.md). [Release record, storage audit and retained failure](BLOCK12_CLOSURE.md).

**Block 13 — owner-approved VYOMAYAN**: run `VYOMAYAN.m` · [User manual](BLOCK13_MANUAL.md) · [Architecture](BLOCK13_ARCHITECTURE.md) · [Closure and protection](BLOCK13_EVIDENCE.md) · [Corrections and timing](BLOCK13_CORRECTIONS.md) · [Owner workbook](BLOCK13_OWNER_TESTS.md) · [Recovery checkpoint](BLOCK13_CHECKPOINT.md).

Engineering knowledge base for **Adaptive Flight State Reconstruction and Trajectory Estimation** (MATLAB/JSBSim, Cessna 172P). Built 2026-12-12 from source-level investigation at `main @ 93ee26948340`.

**Read order for a new session:** [PROJECT_CONTEXT.md](PROJECT_CONTEXT.md) → [SESSION_HANDOFF.md](SESSION_HANDOFF.md) → `python docs/knowledge/maintenance/update_knowledge_map.py check` → only the detailed documents relevant to your task (table below).

## Documents

| Document | Contents | Read when |
|---|---|---|
| [PROJECT_CONTEXT.md](PROJECT_CONTEXT.md) | 500-1500 token startup context: identity, launcher, conventions, frozen boundaries | **Always first** |
| [SESSION_HANDOFF.md](SESSION_HANDOFF.md) | Current status, unresolved questions, next task | **Always second** |
| [ARCHITECTURE.md](ARCHITECTURE.md) | System architecture, block responsibilities, execution flow | Orientation, design work |
| [DIRECTORY_MAP.md](DIRECTORY_MAP.md) | Per-package file inventory (generated) | Locating code |
| [DEPENDENCIES.md](DEPENDENCIES.md) | Call/import/inherit edges, hubs, unresolved calls (generated) | Impact analysis |
| [DATA_FLOW.md](DATA_FLOW.md) | Data provenance, artifact contracts, runtime directories | Tracing data |
| [INTERFACES.md](INTERFACES.md) | Public APIs, ID grammars, contracts | Integration work |
| [MATHEMATICS.md](MATHEMATICS.md) | Conventions, frames, units, process/measurement models | Math questions |
| [STATE_ESTIMATION.md](STATE_ESTIMATION.md) | 15-state EKF/UKF, consider channel, FDIR, smoothing | Estimator work |
| [SENSOR_SYSTEM.md](SENSOR_SYSTEM.md) | Sensor simulation, noise/bias models, corruption, availability | Sensor work |
| [VALIDATION.md](VALIDATION.md) | Metrics, test suites, evidence catalogue, limitations | Verification claims |
| [DECISIONS.md](DECISIONS.md) | Accepted/rejected decisions, corrections, open questions | Before changing design |
| [KNOWN_LIMITATIONS.md](KNOWN_LIMITATIONS.md) | Verified limitations and caveats | Before making claims |
| [ROADMAP.md](ROADMAP.md) | Blocks 11-13 plan, exclusions | Planning |
| [blocks/BLOCK_01.md](blocks/BLOCK_01.md) … [BLOCK_10.md](blocks/BLOCK_10.md) | Per-block evidence dossiers | Deep dives |
| [blocks/BLOCK_11_READINESS.md](blocks/BLOCK_11_READINESS.md) | GPS-denied capability inventory (IMPLEMENTED/PARTIAL/MISSING) | Block 11 planning |

## Machine-readable and generated artifacts

| Path | Purpose |
|---|---|
| `graph/source_manifest.json` | Every source file: hash, kind, functions, classes, dynamic sites |
| `graph/dependency_graph.json` | All resolved dependency edges + unresolved qualified calls |
| `graph/knowledge_graph.json` | Curated block/sensor/estimator knowledge + structural summary |
| `visual/MAJOR_MINDMAP.html` | Interactive offline mind map (7 views) |
| `maintenance/update_knowledge_map.py` | `scan` / `check` / `update` / `mindmap` |
| `maintenance/validate_knowledge_map.py` | Schema, link and coverage validation |
| `maintenance/.state.json` | Recorded git revision + file hashes (freshness) |

## Maintenance contract

- **Freshness check (read-only):** `python docs/knowledge/maintenance/update_knowledge_map.py check`
- **Incremental update:** `python docs/knowledge/maintenance/update_knowledge_map.py update`
- Generated regions in markdown are machine-written between `<!-- BEGIN GENERATED -->` markers; everything outside markers is manually curated and never overwritten.
- Full operating notes: [maintenance/README.md](maintenance/README.md)

## Provenance

- Source analysed: 163 production `.m` files (49.5k lines, 694 functions, 2 classes); 3 synthetic test-fixture `.m` files under `production/Preprocessed/TestArtifacts/` are excluded by design.
- Claims are traceable to `path` / `function` / `path:line` references. Reported-but-unverified findings are labelled as such in [VALIDATION.md](VALIDATION.md).
- Historical validation evidence lives outside this repository: `C:\Users\lalit\OneDrive\Documents\Aditya Docs\ENGINEERING\MAJOR_ARCHIVE`.
