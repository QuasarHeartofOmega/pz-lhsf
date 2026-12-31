#!/usr/bin/env python3
"""LHSF asset verifier.

Compares the working tree against tools/asset_manifest.json:
  - every manifest asset exists, size and sha256 match;
  - no unlisted asset files appeared in the scanned roots;
  - AnimSets m_Name / m_StringValue / m_AnimName values match the manifest;
  - fileGuidTable.xml sha256 matches the manifest (byte-for-byte guarantee).

Exit 0 when everything matches, exit 1 on any divergence.
Usage: verify_assets.py [--only guidtable|animsets]
"""
import argparse
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from gen_manifest import (  # noqa: E402
    MANIFEST_PATH, ROOT, category_of, extract_anim_names, iter_asset_paths, sha256_of,
)


def load_manifest() -> dict:
    if not MANIFEST_PATH.is_file():
        print("FAIL: tools/asset_manifest.json missing")
        sys.exit(1)
    return json.loads(MANIFEST_PATH.read_text(encoding="utf-8"))


def verify(only: str | None) -> int:
    manifest = load_manifest()
    entries = {a["path"]: a for a in manifest["assets"]}
    problems = []

    current = set(iter_asset_paths())
    if only is None:
        for missing in sorted(set(entries) - current):
            problems.append("missing asset: %s" % missing)
        for extra in sorted(current - set(entries)):
            problems.append("unlisted asset (regenerate manifest?): %s" % extra)

    checked = 0
    for rel in sorted(set(entries) & current):
        entry = entries[rel]
        cat = entry["category"]
        if only == "guidtable" and cat != "guidtable":
            continue
        if only == "animsets" and cat != "animset":
            continue
        p = ROOT / rel
        if p.stat().st_size != entry["size"]:
            problems.append("size mismatch: %s" % rel)
            continue
        if sha256_of(p) != entry["sha256"]:
            problems.append("sha256 mismatch: %s" % rel)
            continue
        if "anim_names" in entry:
            actual = extract_anim_names(p)
            if actual != entry["anim_names"]:
                problems.append("AnimSets identifiers changed (m_Name/m_StringValue/m_AnimName): %s" % rel)
        checked += 1

    if only == "guidtable":
        present = [r for r in current if category_of(r) == "guidtable"]
        for rel in present:
            if rel not in entries:
                problems.append("fileGuidTable.xml present but absent from manifest: %s" % rel)
        if not present and not any(e["category"] == "guidtable" for e in entries.values()):
            print("note: fileGuidTable.xml not present (B42 assets not imported)")
    if only == "animsets":
        for rel in sorted(current):
            if category_of(rel) == "animset" and rel not in entries:
                problems.append("AnimSets file absent from manifest: %s" % rel)

    if problems:
        for msg in problems:
            print("FAIL: %s" % msg)
        print("verify_assets: %d problem(s)" % len(problems))
        return 1
    scope = {"guidtable": "fileGuidTable.xml", "animsets": "AnimSets identifiers"}.get(only, "all assets")
    print("verify_assets: OK (%s, %d checked)" % (scope, checked))
    return 0


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--only", choices=["guidtable", "animsets"])
    args = parser.parse_args()
    sys.exit(verify(args.only))


if __name__ == "__main__":
    main()