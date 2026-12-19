#!/usr/bin/env python3
"""Classify the extractor's unresolved qualified calls and dynamic-dispatch
sites into engineering categories. Evidence-based: string/comment contexts are
detected textually; a small verified-name map (from targeted source greps)
anchors Java/MATLAB-builtin classes.

Categories (task requirement):
    matlab_builtin      - MathWorks built-in classes/namespaces
    external            - non-repo dependencies (Java runtime interop)
    internal_unresolved - target is repo-defined but not statically resolvable
    dynamic_dispatch    - feval/str2func/eval/function-handle invocation
    parser_limitation   - regex artifacts: struct-field indexing or string text
    missing             - nothing matches: potentially missing dependency

Output: graph/unresolved_classification.json (deterministic).

Usage: python docs/knowledge/maintenance/classify_unresolved.py [repo_root]
"""
from __future__ import annotations

import json
import re
import sys
from pathlib import Path

ROOT = Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else Path(__file__).resolve().parents[3]
GDIR = ROOT / "docs/knowledge/graph"

# Verified by targeted greps (2026-12-12) — see KNOWN_LIMITATIONS L-13.
VERIFIED_MAP = {
    # Block 11/12 call-site review: property indexing, unit-test methods,
    # and Java/.NET interop. Only classify the observed qualified names.
    **dict.fromkeys((
        "C.CovDiagPeak", "Covariance.CovDiagEnd", "Covariance.CovDiagPeak",
        "Evidence.EligibleGNSSPosition", "Evidence.EligibleGNSSVelocity",
        "Evidence.UsableGNSS", "ex.stack", "fig.InnerPosition",
    ), "parser_limitation"),
    **dict.fromkeys((
        "T.assertEqual", "T.assertError", "tc.assertEqual", "tc.assertGreaterThan",
        "tc.assertTrue", "tc.press", "tc.verifyEqual", "tc.verifyError",
        "tc.verifyGreaterThan", "tc.verifyGreaterThanOrEqual", "tc.verifyLessThan",
        "tc.verifyLessThanOrEqual", "tc.verifyNotEmpty", "tc.verifyTrue",
    ), "matlab_builtin"),
    **dict.fromkeys((
        "Arrays.asList", "Directory.GetFileSystemEntries", "File.GetAttributes",
        "Files.isSymbolicLink", "MD.digest", "UUID.randomUUID", "attr.HasFlag",
        "h.digest", "j.exists", "j.getCanonicalPath", "j.getParentFile", "j.getPath",
        "j.isAbsolute", "j.toPath", "lang.ProcessBuilder", "lang.String", "m.digest",
        "parent.exists", "parent.getCanonicalPath", "parent.getParentFile", "parent.getPath",
        "parent.toPath", "pb.directory", "pb.redirectErrorStream", "pb.redirectOutput",
        "pb.start", "proc.destroyForcibly", "proc.exitValue", "proc.waitFor", "util.ArrayList",
    ), "external"),
    "containers.Map": "matlab_builtin",              # containers.Map class
    "lang.makeValidName": "matlab_builtin",          # matlab.lang.makeValidName
    "codetools.requiredFilesAndProducts": "matlab_builtin",
    "io.File": "external",                           # java.io.File
    "Files.createDirectories": "external",           # java.nio.file.Files
    "Files.createDirectory": "external",
    "MessageDigest.getInstance": "external",         # java.security.MessageDigest
    "Digest.digest": "external",                     # Java instance method
    "Digest.update": "external",
    "JavaFile.getCanonicalPath": "external",         # java.io.File instance
    "JavaFile.isAbsolute": "external",
}
STRING_ONLY_EXPECTED = {"RunMetadata.json", "p.WaitForExit"}  # verified string text

FIELD_VOCAB = {
    "State", "NIS", "Z", "Type", "Events", "Time", "Available", "RowValid",
    "MeasurementValid", "Segments", "SegmentID", "SourceRowIdx", "CovDiag",
    "CovFull", "Innovation", "Outcome", "Names", "Units", "Runs", "Results",
    "Issues", "Warnings", "Objective", "Revision", "Stream", "Channels",
}
UNIT_SUFFIX = re.compile(r"_[A-Za-z0-9]+$")
STR_RE = re.compile(r"'([^']|'')*'")


def code_contexts(rel: str, token: str):
    """Yield (line, in_string_or_comment) for each `token(` occurrence."""
    text = (ROOT / rel).read_text(encoding="utf-8", errors="replace")
    for line in text.splitlines():
        # comment cut
        cpos = None
        in_str = False
        i = 0
        while i < len(line):
            ch = line[i]
            if ch == "'":
                if in_str and i + 1 < len(line) and line[i + 1] == "'":
                    i += 2
                    continue
                in_str = not in_str
            elif ch == "%" and not in_str:
                cpos = i
                break
            i += 1
        plain = line[:cpos] if cpos is not None else line
        # blank string contents but keep column alignment
        stripped = STR_RE.sub(lambda m: " " * (m.end() - m.start()), plain)
        # Token must start at the same name boundary the extractor's QUALCALL_RE
        # (\b before the first component) uses: `Registry.Runs(` must NOT match
        # inside `FinalRegistry.Runs(` (substring hit counted as the longer
        # name), while `io.File(` inside `java.io.File(` still matches.
        for m in re.finditer(r"(?<!\w)" + re.escape(token) + r"\s*\(", line):
            pos = m.start()
            ctx_code = pos < len(stripped) and stripped[pos:pos + len(token)] == token
            yield line.strip()[:110], ctx_code and (cpos is None or pos < cpos)


def main() -> int:
    dep = json.loads((GDIR / "dependency_graph.json").read_text(encoding="utf-8"))
    manifest = json.loads((GDIR / "source_manifest.json").read_text(encoding="utf-8"))
    repo_syms = set()
    for f in manifest["files"]:
        repo_syms.update(f["functions"])
        repo_syms.update(c["name"] for c in f["classes"])

    # Evidence sets gathered from the code text itself:
    #   field_like  - tokens used as `X.token` WITHOUT a following `(` anywhere
    #                 (proves token is a struct/object field name, not a call)
    #   handle_fields - fields assigned a function handle (`X.token = @...`)
    field_like = set()
    handle_fields = set()
    for f in manifest["files"]:
        raw = (ROOT / f["path"]).read_text(encoding="utf-8", errors="replace")
        text = "\n".join(STR_RE.sub(lambda m: " " * (m.end() - m.start()), ln.split("%")[0])
                         if not ln.strip().startswith("%") else ""
                         for ln in raw.splitlines())
        for m in re.finditer(r"\.([A-Za-z]\w*)", text):
            after = text[m.end():m.end() + 20]
            if not re.match(r"\s*\(", after):
                field_like.add(m.group(1))
        for m in re.finditer(r"\.([A-Za-z]\w*)\s*=\s*@", text):
            handle_fields.add(m.group(1))
        for m in re.finditer(r"'([A-Za-z]\w*)'\s*,\s*@", raw):
            handle_fields.add(m.group(1))

    out = {"schema_version": 2, "git_head": manifest["git"]["head"],
           "method": "rule-based with textual string/comment detection and "
                     "verified-name anchoring (see script header)",
           "qualified_calls": [], "dynamic_sites": [], "summary": {}}

    for name, info in sorted(dep["unresolved_qualified_calls"].items()):
        callers = info["callers"]
        code_hits, str_hits = 0, 0
        sample = ""
        for c in callers:
            for line, in_code in code_contexts(c, name):
                if in_code:
                    code_hits += 1
                    sample = sample or line
                else:
                    str_hits += 1
        if code_hits == 0:
            cat = "parser_limitation"
            why = "occurs only in string/comment text (no code call site)"
        elif name in VERIFIED_MAP:
            cat = VERIFIED_MAP[name]
            why = "verified by targeted source grep"
        else:
            second = name.split(".", 1)[1]
            if second in handle_fields:
                cat = "dynamic_dispatch"
                why = "struct field holds a function handle (`X.f = @...`); " \
                      "invocation target resolved at run time"
            elif second in repo_syms:
                cat = "internal_unresolved"
                why = "second component matches a repo-defined symbol; call likely " \
                      "through a handle/variable (statically unresolvable)"
            elif UNIT_SUFFIX.search(second) or second in FIELD_VOCAB or second in field_like:
                cat = "parser_limitation"
                why = "struct-field indexing `S.Field(...)` captured by the call regex " \
                      "(field name proven non-call usage elsewhere)"
            else:
                cat = "missing"
                why = "no repo, MATLAB or verified-external match — review"
        out["qualified_calls"].append({
            "name": name, "category": cat, "sites": info["count"],
            "code_sites": code_hits, "string_sites": str_hits,
            "callers": callers[:3], "reason": why, "sample": sample})

    # Dynamic sites: feval/str2func/eval/@handles from the manifest
    for f in manifest["files"]:
        for s in f.get("dynamic_sites", []):
            code = s["code"]
            m = re.search(r"@\s*([\w.]+)", code)
            if m:
                target = m.group(1)
                if target.split(".")[-1] in repo_syms or target.startswith("noisemodels."):
                    cat, why = "internal_unresolved", "function handle to repo/package symbol " \
                                                     "(resolvable: listed in dependency edges)"
                elif re.fullmatch(r"[a-z][A-Za-z0-9_]*", target):
                    cat, why = "matlab_builtin", "function handle to MATLAB built-in"
                else:
                    cat, why = "dynamic_dispatch", "handle target unresolved"
            elif re.search(r"\beval\s*\(", code):
                cat, why = "dynamic_dispatch", "string eval (test utility)"
            else:
                cat, why = "dynamic_dispatch", "feval/str2func"
            out["dynamic_sites"].append({"path": f["path"], "line": s["line"],
                                         "code": code, "category": cat, "reason": why})
    # Totals computed from the recorded data — never hardcoded.
    kind_counts: dict = {}
    site_counts: dict = {}
    dyn_counts: dict = {}
    for q in out["qualified_calls"]:
        kind_counts[q["category"]] = kind_counts.get(q["category"], 0) + 1
        site_counts[q["category"]] = site_counts.get(q["category"], 0) + q["sites"]
    for s in out["dynamic_sites"]:
        dyn_counts[s["category"]] = dyn_counts.get(s["category"], 0) + 1
    out["summary"] = {
        "call_kinds": kind_counts,
        "call_sites": site_counts,
        "dynamic_sites": dyn_counts,
        "totals": {
            "call_kinds": sum(kind_counts.values()),
            "call_sites": sum(site_counts.values()),
            "dynamic_sites": sum(dyn_counts.values()),
        },
    }
    (GDIR / "unresolved_classification.json").write_text(
        json.dumps(out, indent=1, sort_keys=True) + "\n", encoding="utf-8")

    t = out["summary"]["totals"]
    print(f"qualified-call kinds: {t['call_kinds']} | sites: {t['call_sites']}")
    for cat in sorted(kind_counts):
        print(f"  {cat}: {kind_counts[cat]} kinds, {site_counts.get(cat, 0)} sites")
    for q in out["qualified_calls"]:
        if q["category"] in ("missing", "internal_unresolved", "matlab_builtin", "external"):
            print(f"  [{q['category']}] {q['name']} x{q['sites']} — {q['reason']}")
    print(f"dynamic sites: {t['dynamic_sites']}")
    for cat in sorted(dyn_counts):
        print(f"  {cat}: {dyn_counts[cat]}")
    print("summary:", out["summary"])
    return 0


if __name__ == "__main__":
    sys.exit(main())
