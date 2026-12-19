# Knowledge-map maintenance

Tools for the `docs/knowledge/` engineering knowledge map. Standard-library Python 3.8+; native Windows tested.

## Commands (run from the repository root)

```bat
python docs\knowledge\maintenance\update_knowledge_map.py check     :: read-only freshness check (exit 1 = stale)
python docs\knowledge\maintenance\update_knowledge_map.py update    :: incremental update + impacted-doc report
python docs\knowledge\maintenance\update_knowledge_map.py scan      :: full recompute of generated artifacts
python docs\knowledge\maintenance\update_knowledge_map.py mindmap    :: regenerate visual/MAJOR_MINDMAP.html
python docs\knowledge\maintenance\update_knowledge_map.py state     :: print recorded revision + hashes
python docs\knowledge\maintenance\render_mindmap.py                 :: mindmap renderer (used by `mindmap`)
python docs\knowledge\maintenance\classify_unresolved.py            :: classify unresolved calls / dynamic sites
python docs\knowledge\maintenance\test_updater_fixture.py           :: synthetic-fixture test suite
python docs\knowledge\maintenance\validate_knowledge_map.py         :: schema/link/coverage validation
```

## What is tracked

- Git HEAD, branch, working-tree status (uncommitted changes are part of freshness).
- SHA-256 + structure of every production `.m` file (added/deleted/renamed/modified detection via the recorded manifest).
- Dependency relationships (call / class-inherit / package-import edges, statically resolved).
- Documentation freshness: changed source files map to the curated documents that describe them (impact report).

Excluded from change detection and the graph: `.git`, `docs/knowledge/` outputs, generated runtime artifacts (`production/Runs|Preprocessed|Estimation|Resilience|Simulation|WorkingRuns|FailedRuns`, `imports`, `temp`, `+groundtruthtelemetry/Runs`), MAT/CSV/log/binary data, and the synthetic test fixtures under `production/Preprocessed/TestArtifacts/` (see KNOWN_LIMITATIONS L-12).

## Generated vs curated content

- **Generated** (machine-written, deterministic — no timestamps, stable ordering): `graph/source_manifest.json`, `graph/dependency_graph.json`, `graph/knowledge_graph.json` *structural* key, and the marked regions in `DIRECTORY_MAP.md` / `DEPENDENCIES.md` (`<!-- BEGIN GENERATED: … -->` markers). Re-running never diffs when nothing changed.
- **Curated** (human/agent engineering content — never overwritten): all other documents, and the `curated` key of `knowledge_graph.json`. `update` prints which curated documents are **impacted** by a change and need review; it never edits them.

## Update workflow

1. `check` at session start. `CURRENT` → trust the map. `STALE` → continue with 2.
2. `update` — reads the report (changed files, impacted docs) and reads only those diffs (`git diff`) to revise the flagged documents manually.
3. `update` again to re-record the revision, then `validate_knowledge_map.py` to confirm integrity.
4. Update `SESSION_HANDOFF.md` at milestones only.

## Verification fixtures

The updater is tested against synthetic fixture repositories (never against production source): create a temp directory with a couple of `.m` files, `git init`, run `scan`, mutate a file, and assert `check` exits 1 and `update` reports the impacted documents. The knowledge-map HTML is verified offline by loading `visual/MAJOR_MINDMAP.html` in a browser with networking disabled.

## Notes

- MATLAB `.m` parsing is regex-based **structure only** (function/class/package declarations, call sites); dynamic-dispatch sites (`feval`, `str2func`, `eval`, function handles) are recorded per file in the manifest and unresolved qualified calls are listed in `dependency_graph.json` — treat them as the documented analysis boundary.
- Graphify was rejected for this purpose (no verified MATLAB support; Objective-C misparse risk) — see `../DECISIONS.md` R-04.
