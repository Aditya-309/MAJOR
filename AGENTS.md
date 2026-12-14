# MAJOR — agent instructions

Engineering source is **read-only** unless the user explicitly authorizes a change. Blocks 1–8 (+coordinates through +sensorsimulation), `+preprocessing`, `production/Runs|Preprocessed|Estimation`, and `RunRegistry.json` are protected. Git: local commits only; never pull/push/reset/switch branches unasked. Never ingest MAT/CSV/telemetry/log outputs into context — compute statistics locally. MATLAB `.m` is MATLAB, never Objective-C. Production estimator stays 15-state; preserve estimator bias states.

## Session initialization (every MAJOR session)

1. Read `docs/knowledge/PROJECT_CONTEXT.md`, then `docs/knowledge/SESSION_HANDOFF.md`.
2. Lightweight freshness check: `python docs/knowledge/maintenance/update_knowledge_map.py check` — if STALE, run `update` and review only the flagged documents.
3. Retrieve further documents (`INDEX.md` → task-relevant detail docs) only when the task needs them. Routine initialization budget: **~2,000–3,000 retrieval tokens**.

## Retrieval discipline

- Never retrieve historical conversations or re-read previous acceptance reports when the knowledge map answers the question.
- Do not load `graph/*.json` (dependency/classification data) unless the task specifically requires it; when it does, query locally and compute totals from source data — never hardcode totals.
- Never repeat a full repository investigation or architectural audit — the map is the audit. Inspect actual source only when the map is insufficient (search before reading; targeted line ranges).
- Avoid unnecessary tool calls; batch independent reads.

## After authorized engineering changes

Run `update`, revise the flagged knowledge documents and `SESSION_HANDOFF.md` incrementally (preserving manually curated content). Never load the full knowledge graph or all supporting documents into context; consult `graph/*.json` with local queries instead.
