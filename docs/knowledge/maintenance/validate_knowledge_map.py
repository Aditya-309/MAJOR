#!/usr/bin/env python3
"""Validate the MAJOR knowledge map: JSON schemas, source coverage,
cross-references and markdown links.

Run from anywhere: python docs/knowledge/maintenance/validate_knowledge_map.py
Exit 0 = all checks passed; 1 = failures (each printed with a reason).
"""
from __future__ import annotations

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
KDIR = ROOT / "docs" / "knowledge"

FAILURES: list = []
CHECKS = 0


def check(ok: bool, label: str, detail: str = "") -> None:
    global CHECKS
    CHECKS += 1
    if not ok:
        FAILURES.append(f"{label}: {detail}")


def load_json(rel: str):
    p = KDIR / rel
    try:
        return json.loads(p.read_text(encoding="utf-8"))
    except Exception as e:
        check(False, f"{rel} parses", str(e))
        return None


def main() -> int:
    # ---- JSON validity and schema shape -------------------------------
    manifest = load_json("graph/source_manifest.json")
    dep = load_json("graph/dependency_graph.json")
    kg = load_json("graph/knowledge_graph.json")
    if manifest:
        check(manifest.get("schema_version") == 1, "manifest schema_version")
        files = manifest.get("files", [])
        check(len(files) > 0, "manifest non-empty")
        for f in files:
            check(all(k in f for k in ("path", "sha256", "lines", "package",
                                       "kind", "functions", "classes")),
                  f"manifest fields for {f.get('path')}")
            check(re.fullmatch(r"[0-9a-f]{64}", f["sha256"] or "") is not None,
                  f"sha256 format {f['path']}")
        # determinism: paths strictly sorted
        paths = [f["path"] for f in files]
        check(paths == sorted(paths), "manifest sorted by path")
    if dep:
        node_ids = {n["id"] for n in dep.get("nodes", [])}
        check(len(node_ids) == len(dep.get("nodes", [])), "dep nodes unique")
        for e in dep.get("edges", []):
            check(e["from"] in node_ids and e["to"] in node_ids,
                  f"edge endpoints exist: {e['from']} -> {e['to']}")
            check(e["type"] in ("call", "inherit", "import"), f"edge type {e['type']}")
    if kg:
        check(kg.get("schema_version") == 1, "kg schema_version")
        check("curated" in kg and "structural" in kg, "kg curated/structural split")
        b_ids = [b["id"] for b in kg["curated"].get("blocks", [])]
        check(b_ids == list(range(1, 14)), "kg blocks 1..13 complete")

    # ---- source coverage: every production .m accounted for -----------
    if manifest:
        excluded_prefixes = ("production/Preprocessed/TestArtifacts/",)
        on_disk = set()
        skip_dirs = {".git", "FailedRuns", "WorkingRuns", "Runs", "Preprocessed",
                     "Estimation", "Resilience", "Workspace", "Simulation", "imports",
                     "temp", "node_modules", "__pycache__"}
        for p in ROOT.rglob("*.m"):
            rel = p.relative_to(ROOT).as_posix()
            if rel.startswith("docs/"):
                continue
            if any(part in skip_dirs for part in p.relative_to(ROOT).parts):
                if not rel.startswith(excluded_prefixes):
                    continue
            if rel.startswith(excluded_prefixes):
                continue
            on_disk.add(rel)
        in_manifest = {f["path"] for f in manifest["files"]}
        missing = on_disk - in_manifest
        extra = in_manifest - on_disk
        check(not missing, "every production .m in manifest",
              f"missing: {sorted(missing)[:5]}")
        check(not extra, "no phantom manifest entries",
              f"extra: {sorted(extra)[:5]}")

    # ---- markdown links resolve ---------------------------------------
    md_files = sorted(KDIR.rglob("*.md"))
    check(len(md_files) >= 25, "expected knowledge documents present",
          f"found {len(md_files)}")
    link_re = re.compile(r"\[[^\]]*\]\(([^)#]+)(#[^)]*)?\)")
    for md in md_files:
        text = md.read_text(encoding="utf-8")
        for m in link_re.finditer(text):
            target = m.group(1).strip()
            if target.startswith(("http://", "https://", "mailto:")):
                continue
            resolved = (md.parent / target).resolve()
            check(resolved.exists(), f"link in {md.relative_to(KDIR)}",
                  f"broken: {target}")

    # ---- generated regions present ------------------------------------
    for name, tag in (("DIRECTORY_MAP.md", "inventory"),
                      ("DEPENDENCIES.md", "dependency-graph")):
        p = KDIR / name
        if p.exists():
            t = p.read_text(encoding="utf-8")
            check(f"BEGIN GENERATED: {tag}" in t and f"END GENERATED: {tag}" in t,
                  f"generated markers in {name}")

    # ---- handoff revision footer --------------------------------------
    sh = KDIR / "SESSION_HANDOFF.md"
    if sh.exists():
        check("knowledge-map: rev=" in sh.read_text(encoding="utf-8"),
              "SESSION_HANDOFF rev footer")

    # ---- unresolved-call classification: internal arithmetic -----------
    cls = load_json("graph/unresolved_classification.json")
    if cls:
        qc = cls.get("qualified_calls", [])
        ds = cls.get("dynamic_sites", [])
        kinds: dict = {}
        sites: dict = {}
        dyn: dict = {}
        for q in qc:
            check(isinstance(q.get("name"), str) and q.get("category") and
                  isinstance(q.get("sites"), int),
                  f"classification entry fields: {q.get('name')}")
            check(q["sites"] == q.get("code_sites", -1) + q.get("string_sites", -1),
                  f"site contexts cross-foot: {q.get('name')}",
                  f"sites={q['sites']} code={q.get('code_sites')} string={q.get('string_sites')}")
            kinds[q["category"]] = kinds.get(q["category"], 0) + 1
            sites[q["category"]] = sites.get(q["category"], 0) + q["sites"]
        for s in ds:
            dyn[s["category"]] = dyn.get(s["category"], 0) + 1
        summ = cls.get("summary", {})
        check(summ.get("call_kinds") == kinds, "summary call_kinds matches entries")
        check(summ.get("call_sites") == sites, "summary call_sites matches entries")
        check(summ.get("dynamic_sites") == dyn, "summary dynamic_sites matches entries")
        tot = summ.get("totals", {})
        check(tot.get("call_kinds") == len(qc) == sum(kinds.values()),
              "call-kind total cross-foots")
        check(tot.get("call_sites") == sum(q["sites"] for q in qc) == sum(sites.values()),
              "call-site total cross-foots")
        check(tot.get("dynamic_sites") == len(ds) == sum(dyn.values()),
              "dynamic-site total cross-foots")
        allowed = {"matlab_builtin", "external", "internal_unresolved",
                   "dynamic_dispatch", "parser_limitation", "missing"}
        check(set(kinds) | set(dyn) <= allowed, "classification categories known")
        # Separation guarantee: dynamic sites are never counted as call kinds.
        check(tot.get("call_kinds") == len(qc) and tot.get("dynamic_sites") == len(ds),
              "call kinds and dynamic sites counted as separate populations")

    # ---- report ---------------------------------------------------------
    if FAILURES:
        print(f"FAIL — {len(FAILURES)} of {CHECKS} checks failed:")
        for f in FAILURES:
            print("  -", f)
        return 1
    print(f"PASS — {CHECKS} checks: JSON valid, edges consistent, "
          f"coverage complete, links resolve")
    return 0


if __name__ == "__main__":
    sys.exit(main())
