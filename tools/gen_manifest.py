#!/usr/bin/env python3
"""LHSF asset manifest generator.

Scans asset roots (42/media, legacy-b41, 42/poster.png, 42/icon.png), records
path / size / sha256 / source / category for every asset, extracts AnimSets
identifier values (m_Name, m_StringValue, m_AnimName) and writes:
  - tools/asset_manifest.json
  - ASSET_MANIFEST.md

Lua logic is never part of the manifest; the only allowed .lua asset is
42/media/registries.lua (pure id constants, namespace zombolewd:* unchanged).
"""
import hashlib
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MANIFEST_PATH = ROOT / "tools" / "asset_manifest.json"
DOC_PATH = ROOT / "ASSET_MANIFEST.md"
OVERRIDES_PATH = ROOT / "tools" / "asset_source_overrides.json"

SCAN_ROOTS = ("42/media", "legacy-b41")
EXTRA_FILES = ("42/poster.png", "42/icon.png")
ALLOWED_LUA = {"42/media/registries.lua"}

CATEGORY_RULES = (
    ("AnimSets", "animset"),
    ("anims_X", "anim"),
    ("models_X", "model"),
    ("models", "model"),
    ("sound", "sound"),
    ("texturepacks", "texturepack"),
    ("textures", "texture"),
    ("clothing", "clothing"),
    ("scripts", "script"),
    ("ui", "ui"),
)

ANIM_TAGS = ("m_Name", "m_StringValue", "m_AnimName")


def sha256_of(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()


def category_of(rel: str) -> str:
    parts = rel.split("/")
    name = parts[-1]
    if name == "fileGuidTable.xml":
        return "guidtable"
    if name == "registries.lua":
        return "registry"
    if name in ("poster.png", "icon.png"):
        return "poster"
    for key, cat in CATEGORY_RULES:
        if key in parts:
            return cat
    return "other"


def source_of(rel: str, overrides: dict) -> str:
    if rel in overrides:
        return overrides[rel]
    if rel.startswith("legacy-b41/"):
        return "b41-upstream"
    if rel.startswith("42/media/"):
        return "b42-4.0.0"
    return "b41-upstream"


def extract_anim_names(path: Path) -> dict:
    text = path.read_text(encoding="utf-8", errors="replace")
    return {
        tag: re.findall(r"<%s>\s*(.*?)\s*</%s>" % (tag, tag), text, re.S)
        for tag in ANIM_TAGS
    }


def iter_asset_paths():
    found = set()
    for root in SCAN_ROOTS:
        d = ROOT / root
        if d.is_dir():
            for p in d.rglob("*"):
                if p.is_file():
                    found.add(p.relative_to(ROOT).as_posix())
    for rel in EXTRA_FILES:
        if (ROOT / rel).is_file():
            found.add(rel)
    return sorted(
        rel for rel in found
        if not rel.endswith(".lua") or rel in ALLOWED_LUA
    )


def build_manifest() -> dict:
    overrides = {}
    if OVERRIDES_PATH.is_file():
        overrides = json.loads(OVERRIDES_PATH.read_text(encoding="utf-8"))
    assets = []
    for rel in iter_asset_paths():
        p = ROOT / rel
        entry = {
            "path": rel,
            "size": p.stat().st_size,
            "sha256": sha256_of(p),
            "source": source_of(rel, overrides),
            "category": category_of(rel),
        }
        if entry["category"] == "animset" and rel.endswith(".xml"):
            entry["anim_names"] = extract_anim_names(p)
        assets.append(entry)
    return {"generated_by": "tools/gen_manifest.py", "asset_count": len(assets), "assets": assets}


def write_doc(manifest: dict) -> None:
    by_cat, by_src = {}, {}
    for a in manifest["assets"]:
        by_cat[a["category"]] = by_cat.get(a["category"], 0) + 1
        by_src[a["source"]] = by_src.get(a["source"], 0) + 1
    lines = [
        "# ASSET_MANIFEST — ассеты LHSF",
        "",
        "Сгенерировано `tools/gen_manifest.py`. Проверка: `python3 tools/verify_assets.py` (exit 1 при расхождении).",
        "Идентификаторы ассетов (m_Name/m_StringValue/m_AnimName, perform/id, pack, GUID, zombolewd:*) не переименовываются.",
        "",
        "Всего ассетов: **%d**" % manifest["asset_count"],
        "",
        "| Категория | Количество |",
        "|---|---|",
    ]
    for cat in sorted(by_cat):
        lines.append("| %s | %d |" % (cat, by_cat[cat]))
    lines += ["", "| Источник | Количество |", "|---|---|"]
    for src in sorted(by_src):
        lines.append("| %s | %d |" % (src, by_src[src]))
    lines += [
        "",
        "## Полный список",
        "",
        "| Путь | Категория | Источник | Размер | sha256 |",
        "|---|---|---|---|---|",
    ]
    for a in manifest["assets"]:
        lines.append("| %s | %s | %s | %d | `%s` |" % (a["path"], a["category"], a["source"], a["size"], a["sha256"]))
    lines.append("")
    DOC_PATH.write_text("\n".join(lines), encoding="utf-8")


def main() -> None:
    manifest = build_manifest()
    MANIFEST_PATH.write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    write_doc(manifest)
    print("manifest: %d assets -> %s" % (manifest["asset_count"], MANIFEST_PATH.relative_to(ROOT)))


if __name__ == "__main__":
    main()