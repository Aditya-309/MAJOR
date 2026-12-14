"""Isolated synthetic-fixture test for the knowledge-map updater.

NEVER runs against production source. Builds a throwaway git repo in a temp
dir with a few .m files, then verifies:
  1. scan produces manifests + state
  2. check reports CURRENT when unchanged (exit 0)
  3. a modified file makes check report STALE (exit 1) and update flag the
     impacted curated document
  4. regenerated artifacts are deterministic (no diff on re-run)
  5. curated markdown content outside generated markers is preserved
"""
import json
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

UPDATER = Path(__file__).resolve().parent / "update_knowledge_map.py"


def run(cmd, cwd):
    return subprocess.run(cmd, cwd=cwd, capture_output=True, text=True)


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="km_fixture_"))
    failures = []
    try:
        # --- fixture repo -------------------------------------------------
        (tmp / "+estimation").mkdir()
        (tmp / "+estimation" / "Alpha.m").write_text(
            "function y = Alpha(x)\n%ALPHA test fixture\n"
            "    y = estimation.Beta(x);\nend\n", encoding="utf-8")
        (tmp / "+estimation" / "Beta.m").write_text(
            "function y = Beta(x)\n%BETA test fixture\n    y = x + 1;\nend\n",
            encoding="utf-8")
        (tmp / "RunMain.m").write_text(
            "function RunMain()\n    estimation.Alpha(1);\nend\n", encoding="utf-8")
        run(["git", "init", "-q"], tmp)
        run(["git", "config", "user.email", "fixture@test"], tmp)
        run(["git", "config", "user.name", "fixture"], tmp)
        run(["git", "add", "-A"], tmp)
        run(["git", "commit", "-qm", "fixture"], tmp)

        py = [sys.executable, str(UPDATER), "--root", str(tmp)]

        # 1. scan -----------------------------------------------------------
        r = run(py[:2] + ["scan", "--root", str(tmp)], tmp)
        if r.returncode != 0 or "scan complete: 3 .m files" not in r.stdout:
            failures.append(f"scan failed: {r.stdout} {r.stderr}")
        man = tmp / "docs/knowledge/graph/source_manifest.json"
        if not man.exists():
            failures.append("source_manifest.json not written")
        else:
            data = json.loads(man.read_text(encoding="utf-8"))
            if data["totals"]["dependency_edges"] < 2:
                failures.append(f"expected fixture edges, got {data['totals']}")
        if not (tmp / "docs/knowledge/maintenance/.state.json").exists():
            failures.append("state not recorded")

        # 2. check CURRENT ---------------------------------------------------
        r = run([sys.executable, str(UPDATER), "check", "--root", str(tmp)], tmp)
        if r.returncode != 0 or "CURRENT" not in r.stdout:
            failures.append(f"check should be CURRENT: {r.stdout}")

        # 3. curated preservation + determinism ------------------------------
        dmap = tmp / "docs/knowledge/DIRECTORY_MAP.md"
        dmap.write_text("# CUSTOM HEAD\n\nmy curated text\n\n" +
                        dmap.read_text(encoding="utf-8"), encoding="utf-8")
        before = (tmp / "docs/knowledge/graph/dependency_graph.json").read_bytes()
        r = run([sys.executable, str(UPDATER), "scan", "--root", str(tmp)], tmp)
        after = (tmp / "docs/knowledge/graph/dependency_graph.json").read_bytes()
        if before != after:
            failures.append("dependency_graph.json not deterministic across scans")
        txt = dmap.read_text(encoding="utf-8")
        if "my curated text" not in txt or "# CUSTOM HEAD" not in txt:
            failures.append("curated content outside markers was destroyed")

        # 4. change detection -------------------------------------------------
        (tmp / "+estimation" / "Alpha.m").write_text(
            "function y = Alpha(x)\n%ALPHA edited\n    y = estimation.Beta(x) + 2;\nend\n",
            encoding="utf-8")
        r = run([sys.executable, str(UPDATER), "check", "--root", str(tmp)], tmp)
        if r.returncode == 0 or "STALE" not in r.stdout:
            failures.append(f"check should be STALE after edit: {r.stdout}")
        r = run([sys.executable, str(UPDATER), "update", "--root", str(tmp)], tmp)
        if "changed" not in r.stdout or "impacted doc" not in r.stdout:
            failures.append(f"update should report change+impact: {r.stdout}")
        if "blocks/BLOCK_10.md" not in r.stdout:
            failures.append("estimation change should impact BLOCK_10.md")
        r = run([sys.executable, str(UPDATER), "check", "--root", str(tmp)], tmp)
        if r.returncode != 0:
            failures.append(f"check should be CURRENT after update: {r.stdout}")

        if failures:
            print("FIXTURE TEST FAIL:")
            for f in failures:
                print("  -", f)
            return 1
        print("FIXTURE TEST PASS: scan, CURRENT/STALE transitions, change "
              "detection with impacted-doc report, determinism, curated preservation")
        return 0
    finally:
        shutil.rmtree(tmp, ignore_errors=True)


if __name__ == "__main__":
    sys.exit(main())
