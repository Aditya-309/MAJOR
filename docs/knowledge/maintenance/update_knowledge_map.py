#!/usr/bin/env python3
"""MAJOR knowledge-map maintenance: structural extraction, freshness and
incremental updates.

Location : MAJOR/docs/knowledge/maintenance/update_knowledge_map.py
Run with : python docs/knowledge/maintenance/update_knowledge_map.py <cmd>
Commands :
    scan     full structural recompute -> graph/*.json + generated docs
    check    read-only freshness report (exit 1 when stale)
    update   incremental: rescan changed files only, list impacted docs
    mindmap  regenerate visual/MAJOR_MINDMAP.html from the graph JSONs
    state    print the recorded freshness state

Design rules (see maintenance/README.md):
  * Generated artifacts are deterministic (stable ordering, no timestamps
    inside regenerated files) so re-runs produce no spurious diffs.
  * Manually curated engineering content is NEVER overwritten; curated keys
    in knowledge_graph.json are preserved and only 'structural' is replaced.
  * Generated regions in markdown are delimited by markers and replaced in
    place; text outside markers is preserved verbatim.
  * Generated runtime artifacts (production runs, MAT/CSV/log outputs),
    .git and the knowledge map's own outputs are excluded from change
    detection and from the dependency graph.

This script is standard-library only (Python 3.8+). MATLAB-aware .m
parsing: the extractor is deliberately regex-based for STRUCTURE
(function/class/package declarations and call sites); semantic claims are
produced by manual source review and live in the curated documents.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
import subprocess
import sys
from pathlib import Path

SCHEMA_VERSION = 1

# ---------------------------------------------------------------------------
# Repository layout
# ---------------------------------------------------------------------------

EXCLUDE_DIRS = {".git", "docs", "FailedRuns", "WorkingRuns", "Runs",
                "Preprocessed", "Estimation", "Resilience", "Workspace",
                "Simulation", "imports", "temp",
                "node_modules", "__pycache__"}
GENERATED_EXTS = {".mat", ".csv", ".json", ".txt", ".log", ".png", ".fig",
                  ".mp4", ".zip", ".xlsx"}
STATE_REL = "docs/knowledge/maintenance/.state.json"
GENERATED_BEGIN = "<!-- BEGIN GENERATED: {tag} -->"
GENERATED_END = "<!-- END GENERATED: {tag} -->"

FUNC_RE = re.compile(r"^\s*function\s+(?:(?:\[[^\]]*\]|\w+)\s*=\s*)?(\w+)\s*(?:\(|$)", re.M)
CLASS_RE = re.compile(r"^\s*classdef\s+(\w+)(?:\s*<\s*([\w.\s]+))?", re.M)
IMPORT_RE = re.compile(r"^\s*import\s+([\w.*]+)", re.M)
CALL_RE = re.compile(r"(?<![\w.])([A-Za-z]\w*)\s*\(")
QUALCALL_RE = re.compile(r"\b([A-Za-z]\w*)\.([A-Za-z]\w*)\s*\(")
DYNAMIC_RE = re.compile(r"\b(feval|str2func|eval|evalin)\s*\(|@\s*\w+")
COMMENT_RE = re.compile(r"%.*$")
CONT_RE = re.compile(r"\.\.\..*$", re.M)
KEYWORDS = {
    "if", "for", "while", "switch", "elseif", "case", "catch", "return",
    "function", "end", "else", "try", "otherwise", "global", "persistent",
    "classdef", "properties", "methods", "enumeration", "arguments",
    "import", "parfor", "break", "continue",
}


# ---------------------------------------------------------------------------
# Extraction
# ---------------------------------------------------------------------------

def strip_comments(text: str) -> str:
    return COMMENT_RE.sub("", CONT_RE.sub("", text))


def package_of(rel: str) -> str:
    parts = rel.split("/")
    return ".".join(p[1:] for p in parts[:-1] if p.startswith("+"))


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with open(path, "rb") as fh:
        for chunk in iter(lambda: fh.read(1 << 16), b""):
            h.update(chunk)
    return h.hexdigest()


def iter_source_files(root: Path):
    for dirpath, dirnames, filenames in os.walk(root):
        dirnames[:] = sorted(d for d in dirnames if d not in EXCLUDE_DIRS)
        for f in sorted(filenames):
            p = Path(dirpath) / f
            rel = p.relative_to(root).as_posix()
            if rel.startswith("docs/knowledge/"):
                continue
            yield rel, p


def analyze_m_file(rel: str, path: Path) -> dict:
    raw = path.read_text(encoding="utf-8", errors="replace")
    text = strip_comments(raw)
    pkg = package_of(rel)
    rec = {
        "path": rel,
        "sha256": sha256_file(path),
        "bytes": path.stat().st_size,
        "lines": len(raw.splitlines()),
        "package": pkg,
        "kind": "script",
        "name": Path(rel).stem,
        "functions": [],
        "classes": [],
        "imports": [],
        "dynamic_sites": [],
        "calls": {},
    }
    for m in CLASS_RE.finditer(text):
        sup = (m.group(2) or "").strip()
        rec["classes"].append({
            "name": m.group(1),
            "superclass": sup.split(".")[-1] if sup else None,
            "superclass_full": sup or None,
        })
        rec["kind"] = "classdef"
    funcs = sorted(set(FUNC_RE.findall(text)))
    if rec["kind"] != "classdef" and funcs:
        rec["kind"] = "function"
        rec["name"] = funcs[0]
    rec["functions"] = funcs
    rec["imports"] = sorted(set(IMPORT_RE.findall(text)))
    for i, line in enumerate(text.splitlines(), 1):
        for dm in DYNAMIC_RE.finditer(line):
            rec["dynamic_sites"].append({"line": i, "code": line.strip()[:120]})
    for m in CALL_RE.finditer(text):
        name = m.group(1)
        if name.lower() not in KEYWORDS:
            rec["calls"][name] = rec["calls"].get(name, 0) + 1
    for m in QUALCALL_RE.finditer(text):
        key = m.group(1) + "." + m.group(2)
        rec["calls"][key] = rec["calls"].get(key, 0) + 1
    return rec


def build_symbol_index(files):
    symbol = {}
    for rec in files:
        pkg, base = rec["package"], rec["name"]
        names = [base, f"{pkg}.{base}" if pkg else base]
        for fn in rec["functions"]:
            names += [fn, f"{pkg}.{fn}" if pkg else fn]
        for cl in rec["classes"]:
            names += [cl["name"], f"{pkg}.{cl['name']}" if pkg else cl["name"]]
        for n in names:
            symbol.setdefault(n, set()).add(rec["path"])
    return symbol


def build_edges(files, symbol):
    edges = {}
    unresolved = {}
    for rec in files:
        for tgt, cnt in rec["calls"].items():
            paths = symbol.get(tgt) or symbol.get(tgt.split(".")[-1])
            if paths:
                for p2 in sorted(paths):
                    if p2 != rec["path"]:
                        key = (rec["path"], p2, "call")
                        edges[key] = edges.get(key, 0) + cnt
            elif "." in tgt:
                u = unresolved.setdefault(tgt, {"count": 0, "callers": set()})
                u["count"] += cnt
                u["callers"].add(rec["path"])
        for cl in rec["classes"]:
            sup = cl.get("superclass_full")
            if sup:
                for p2 in sorted(symbol.get(sup, ()) | symbol.get(sup.split(".")[-1], ())):
                    if p2 != rec["path"]:
                        key = (rec["path"], p2, "inherit")
                        edges[key] = edges.get(key, 0) + 1
        for imp in rec["imports"]:
            base = imp.split(".")[0]
            for p2 in sorted(symbol.get(imp, ()) | symbol.get(base, ())):
                if p2 != rec["path"]:
                    key = (rec["path"], p2, "import")
                    edges[key] = edges.get(key, 0) + 1
    edge_list = [
        {"from": a, "to": b, "type": t, "count": c}
        for (a, b, t), c in sorted(edges.items())
    ]
    unresolved_out = {
        k: {"count": v["count"], "callers": sorted(v["callers"])}
        for k, v in sorted(unresolved.items())
    }
    return edge_list, unresolved_out


# ---------------------------------------------------------------------------
# Git / state helpers
# ---------------------------------------------------------------------------

def git(root: Path, *args) -> str:
    try:
        out = subprocess.run(["git", "-C", str(root), *args],
                             capture_output=True, text=True, timeout=60)
        return out.stdout.strip() if out.returncode == 0 else ""
    except Exception:
        return ""


def git_state(root: Path) -> dict:
    head = git(root, "rev-parse", "HEAD")
    branch = git(root, "branch", "--show-current")
    # Knowledge-map outputs under docs/ are excluded: the map must not flag
    # itself stale because of its own generated files.
    status = [l for l in git(root, "status", "--porcelain").splitlines()
              if l.strip() and not l[3:].strip().strip('"').startswith("docs/")]
    return {"head": head, "branch": branch, "dirty": status}


def load_state(root: Path):
    p = root / STATE_REL
    if p.exists():
        return json.loads(p.read_text(encoding="utf-8"))
    return None


def save_state(root: Path, state: dict) -> None:
    p = root / STATE_REL
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_text(json.dumps(state, indent=1, sort_keys=True), encoding="utf-8")


# ---------------------------------------------------------------------------
# Generated markdown regions (curated text outside markers is preserved)
# ---------------------------------------------------------------------------

def replace_generated(md_path: Path, tag: str, body: str) -> None:
    begin = GENERATED_BEGIN.format(tag=tag)
    end = GENERATED_END.format(tag=tag)
    block = f"{begin}\n{body.rstrip()}\n{end}"
    if md_path.exists():
        text = md_path.read_text(encoding="utf-8")
        if begin in text and end in text:
            pre = text.split(begin, 1)[0]
            post = text.split(end, 1)[1]
            new = pre + block + post
        else:
            new = text.rstrip() + "\n\n" + block + "\n"
    else:
        new = f"# {tag}\n\n{block}\n"
    md_path.write_text(new, encoding="utf-8", newline="\n")


# ---------------------------------------------------------------------------
# Artifacts
# ---------------------------------------------------------------------------

def write_graphs(root: Path, files, edges, unresolved, gstate) -> dict:
    gdir = root / "docs/knowledge/graph"
    gdir.mkdir(parents=True, exist_ok=True)
    files = sorted(files, key=lambda f: f["path"])

    manifest = {
        "schema_version": SCHEMA_VERSION,
        "git": {"head": gstate["head"], "branch": gstate["branch"]},
        "totals": {
            "files": len(files),
            "lines": sum(f["lines"] for f in files),
            "functions": sum(len(f["functions"]) for f in files),
            "classes": sum(len(f["classes"]) for f in files),
            "dependency_edges": len(edges),
        },
        "files": [
            {k: f[k] for k in ("path", "sha256", "bytes", "lines", "package",
                               "kind", "name", "functions", "classes",
                               "imports", "dynamic_sites")}
            for f in files
        ],
    }
    (gdir / "source_manifest.json").write_text(
        json.dumps(manifest, indent=1, sort_keys=True) + "\n", encoding="utf-8")

    dep = {
        "schema_version": SCHEMA_VERSION,
        "nodes": [{"id": f["path"], "package": f["package"], "kind": f["kind"]}
                  for f in files],
        "edges": edges,
        "unresolved_qualified_calls": unresolved,
    }
    (gdir / "dependency_graph.json").write_text(
        json.dumps(dep, indent=1, sort_keys=True) + "\n", encoding="utf-8")

    # knowledge_graph.json: curated keys preserved, structural replaced.
    kg_path = gdir / "knowledge_graph.json"
    if kg_path.exists():
        kg = json.loads(kg_path.read_text(encoding="utf-8"))
    else:
        kg = {"schema_version": SCHEMA_VERSION, "curated": {}, "structural": {}}
    pkgs = {}
    for f in files:
        e = pkgs.setdefault(f["package"] or "(root)",
                            {"files": 0, "functions": 0, "classes": 0, "lines": 0})
        e["files"] += 1
        e["functions"] += len(f["functions"])
        e["classes"] += len(f["classes"])
        e["lines"] += f["lines"]
    hub = {}
    for e in edges:
        hub[e["to"]] = hub.get(e["to"], 0) + e["count"]
    kg["structural"] = {
        "git_head": gstate["head"],
        "packages": [{"name": k, **v} for k, v in sorted(pkgs.items())],
        "entry_points": [
            {"path": p, "incoming_refs": c}
            for p, c in sorted(hub.items(), key=lambda x: -x[1])[:25]
        ],
        "dynamic_dispatch_sites": sum(len(f["dynamic_sites"]) for f in files),
    }
    kg["schema_version"] = SCHEMA_VERSION
    kg_path.write_text(json.dumps(kg, indent=1, sort_keys=True) + "\n",
                       encoding="utf-8")
    return manifest


def write_generated_docs(root: Path, files, edges, unresolved, manifest) -> None:
    kdir = root / "docs/knowledge"

    # DIRECTORY_MAP.md — per-package inventory (generated region only).
    lines = []
    by_pkg = {}
    for f in files:
        by_pkg.setdefault(f["package"] or "(root)", []).append(f)
    for pkg in sorted(by_pkg):
        rows = by_pkg[pkg]
        lines.append(f"### `{pkg}` ({len(rows)} files, "
                     f"{sum(r['lines'] for r in rows)} lines)\n")
        lines.append("| File | Kind | Lines | Functions / classes |")
        lines.append("|---|---|---|---|")
        for r in sorted(rows, key=lambda x: x["path"]):
            syms = ", ".join(f"`{c['name']}`(class)" for c in r["classes"])
            fns = ", ".join(f"`{x}`" for x in r["functions"][:8])
            more = f" (+{len(r['functions']) - 8} more)" if len(r["functions"]) > 8 else ""
            lines.append(f"| `{r['path']}` | {r['kind']} | {r['lines']} | "
                         f"{syms}{(' ' if syms and fns else '') + fns + more} |")
        lines.append("")
    replace_generated(kdir / "DIRECTORY_MAP.md", "inventory", "\n".join(lines))

    # DEPENDENCIES.md — generated edge tables.
    lines = ["Total dependency edges: **%d** (call / inherit / import)."
             % len(edges), ""]
    lines.append("## Highest fan-in (most referenced units)\n")
    hub = {}
    for e in edges:
        hub[e["to"]] = hub.get(e["to"], 0) + e["count"]
    lines.append("| Referenced unit | Incoming refs |")
    lines.append("|---|---|")
    for p, c in sorted(hub.items(), key=lambda x: -x[1])[:30]:
        lines.append(f"| `{p}` | {c} |")
    lines.append("")
    lines.append("## All dependency edges\n")
    lines.append("| From | To | Type | Call sites |")
    lines.append("|---|---|---|---|")
    for e in edges:
        lines.append(f"| `{e['from']}` | `{e['to']}` | {e['type']} | {e['count']} |")
    lines.append("")
    lines.append("## Unresolved qualified calls (possible dynamic dispatch "
                 "or external API)\n")
    lines.append("| Call | Sites | Callers (first 3) |")
    lines.append("|---|---|---|")
    for k, v in unresolved.items():
        callers = ", ".join(f"`{c}`" for c in v["callers"][:3])
        lines.append(f"| `{k}` | {v['count']} | {callers} |")
    replace_generated(kdir / "DEPENDENCIES.md", "dependency-graph", "\n".join(lines))


# ---------------------------------------------------------------------------
# Curated-doc impact mapping
# ---------------------------------------------------------------------------

PACKAGE_DOC_MAP = {
    "config": ["blocks/BLOCK_01.md", "MATHEMATICS.md"],
    "coordinates": ["blocks/BLOCK_02.md", "MATHEMATICS.md"],
    "dynamics": ["blocks/BLOCK_03.md", "MATHEMATICS.md"],
    "sensormodels": ["blocks/BLOCK_04.md", "SENSOR_SYSTEM.md"],
    "noisemodels": ["blocks/BLOCK_05.md", "SENSOR_SYSTEM.md", "STATE_ESTIMATION.md"],
    "flightscenario": ["blocks/BLOCK_06.md", "SENSOR_SYSTEM.md", "ROADMAP.md"],
    "groundtruthtelemetry": ["blocks/BLOCK_07.md", "DATA_FLOW.md"],
    "sensorsimulation": ["blocks/BLOCK_08.md", "SENSOR_SYSTEM.md"],
    "preprocessing": ["blocks/BLOCK_09.md", "DATA_FLOW.md", "INTERFACES.md"],
    "simulation": ["blocks/BLOCK_12.md", "BLOCK13_HANDOFF.md", "INTERFACES.md", "MATHEMATICS.md"],
    "estimation": ["blocks/BLOCK_10.md", "STATE_ESTIMATION.md", "MATHEMATICS.md",
                   "VALIDATION.md"],
}
SPECIAL_DOC_MAP = {
    "RunFullPipeline.m": ["ARCHITECTURE.md", "INTERFACES.md", "PROJECT_CONTEXT.md"],
    "ValidationLab/RunMonteCarlo.m": ["VALIDATION.md", "blocks/BLOCK_11_READINESS.md"],
    "production/ApplyScenarioSensorEvents.m": ["SENSOR_SYSTEM.md",
                                               "blocks/BLOCK_11_READINESS.md"],
}


def impacted_docs(rel_path: str) -> list:
    docs = set(SPECIAL_DOC_MAP.get(rel_path, []))
    parts = rel_path.split("/")
    pkg = parts[0][1:] if parts[0].startswith("+") else None
    if pkg:
        docs.update(PACKAGE_DOC_MAP.get(pkg, []))
    if rel_path.startswith("production/"):
        docs.update(["DATA_FLOW.md", "VALIDATION.md"])
    return sorted(docs)


# ---------------------------------------------------------------------------
# Commands
# ---------------------------------------------------------------------------

def cmd_scan(root: Path, incremental: bool = False) -> int:
    gstate = git_state(root)
    state = load_state(root)
    prev_hashes = (state or {}).get("file_hashes", {})

    files, edges, unresolved = [], [], {}
    if incremental and prev_hashes:
        # Only files recorded in the hash map (production .m) can be "changed";
        # other files are covered by the git dirty-state check. Without this
        # rule every untracked non-source file is a false positive.
        changed = {rel for rel, p in iter_source_files(root)
                   if (rel in prev_hashes or rel.endswith(".m"))
                   and prev_hashes.get(rel) != sha256_file(p)}
        deleted = {r for r in prev_hashes if not (root / r).exists()}
        # Full structural recompute is cheap (<2 s for this repo) and
        # guarantees edge consistency; the incremental product is the
        # IMPACT REPORT below, not a partial graph.
        print(f"incremental: {len(changed)} changed, {len(deleted)} deleted")
        for rel in sorted(changed | deleted):
            for doc in impacted_docs(rel):
                print(f"  impacted doc (review): docs/knowledge/{doc}  <- {rel}")
    else:
        changed, deleted = set(), set()

    mfiles = []
    for rel, p in iter_source_files(root):
        if rel.endswith(".m"):
            mfiles.append(analyze_m_file(rel, p))
    symbol = build_symbol_index(mfiles)
    edges, unresolved = build_edges(mfiles, symbol)

    manifest = write_graphs(root, mfiles, edges, unresolved, gstate)
    write_generated_docs(root, mfiles, edges, unresolved, manifest)

    new_state = {
        "schema_version": SCHEMA_VERSION,
        "git_head": gstate["head"],
        "branch": gstate["branch"],
        "dirty_files": gstate["dirty"],
        "file_hashes": {f["path"]: f["sha256"] for f in mfiles},
        "totals": manifest["totals"],
    }
    save_state(root, new_state)
    print(f"scan complete: {manifest['totals']['files']} .m files, "
          f"{manifest['totals']['functions']} functions, "
          f"{manifest['totals']['classes']} classes, "
          f"{manifest['totals']['dependency_edges']} edges")
    print(f"git: {gstate['branch']} @ {gstate['head'][:12] if gstate['head'] else '(none)'}"
          f"  dirty={len(gstate['dirty'])}")
    return 0


def cmd_check(root: Path) -> int:
    state = load_state(root)
    if not state:
        print("STALE: no recorded state (run `scan` first)")
        return 1
    gstate = git_state(root)
    problems = []
    if gstate["head"] != state["git_head"]:
        problems.append(f"git HEAD changed: {state['git_head'][:12]} -> "
                        f"{gstate['head'][:12] if gstate['head'] else '(none)'}")
    if gstate["dirty"] != state["dirty_files"]:
        problems.append(f"working-tree changes differ: recorded "
                        f"{len(state['dirty_files'])} entries, now {len(gstate['dirty'])}")
    changed = []
    for rel, p in iter_source_files(root):
        if rel.endswith(".m"):
            if state["file_hashes"].get(rel) != sha256_file(p):
                changed.append(rel)
    deleted = [r for r in state["file_hashes"] if not (root / r).exists()]
    if changed:
        problems.append(f"{len(changed)} .m file(s) changed since the map was built: "
                        + ", ".join(changed[:8]) + (" ..." if len(changed) > 8 else ""))
    if deleted:
        problems.append(f"{len(deleted)} .m file(s) deleted: " + ", ".join(deleted[:8]))
    if problems:
        print("STALE — knowledge map needs an incremental update:")
        for p in problems:
            print("  -", p)
        print("run: python docs/knowledge/maintenance/update_knowledge_map.py update")
        return 1
    print(f"CURRENT — map matches {state['branch']} @ {state['git_head'][:12]} "
          f"({len(state['file_hashes'])} .m files tracked)")
    return 0


def cmd_update(root: Path) -> int:
    return cmd_scan(root, incremental=True)


def cmd_state(root: Path) -> int:
    state = load_state(root)
    print(json.dumps(state, indent=1, sort_keys=True) if state else "no state")
    return 0


def cmd_mindmap(root: Path) -> int:
    script = root / "docs/knowledge/maintenance/build_mindmap_data.py"
    gen = root / "docs/knowledge/maintenance/render_mindmap.py"
    if not gen.exists():
        print("render_mindmap.py not found; the mindmap is built by "
              "docs/knowledge/maintenance/render_mindmap.py")
        return 1
    subprocess.run([sys.executable, str(gen), str(root)], check=True)
    print("mindmap regenerated: docs/knowledge/visual/MAJOR_MINDMAP.html")
    return 0


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("command", choices=["scan", "check", "update", "state", "mindmap"])
    ap.add_argument("--root", default=None,
                    help="repository root (default: two levels above this script)")
    args = ap.parse_args()
    root = Path(args.root).resolve() if args.root else \
        Path(__file__).resolve().parents[3]
    if not root.exists():
        print(f"root not found: {root}", file=sys.stderr)
        return 2
    return {"scan": cmd_scan, "check": cmd_check, "update": cmd_update,
            "state": cmd_state, "mindmap": cmd_mindmap}[args.command](root)


if __name__ == "__main__":
    sys.exit(main())
