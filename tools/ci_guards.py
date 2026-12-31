#!/usr/bin/env python3
"""LHSF CI guards.

1. Gate predicates (reach/alive/consent) are defined ONLY in Gates.lua.
2. Transport calls use NET_MODULE ("LHSF"), never "ZomboLewd".
3. Every .lua under 42/media/lua starts with the credits header line.

Exit 1 on any violation.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LUA_ROOT = ROOT / "42" / "media" / "lua"
HEADER = "-- LHSF (Let's have some fun) | original mod & assets: see CREDITS.md"
GATES = ("reach", "alive", "consent")

problems = []


def main() -> int:
    if not LUA_ROOT.is_dir():
        print("FAIL: 42/media/lua missing")
        return 1
    files = sorted(LUA_ROOT.rglob("*.lua"))
    gates_file = LUA_ROOT / "shared" / "LHSF" / "Gates.lua"
    if not gates_file.is_file():
        problems.append("Gates.lua missing: gate predicates must live there")

    gate_def = re.compile(
        r"function\s+[A-Za-z0-9_.:\[\]\"']*(%s)\s*\(" % "|".join(GATES))
    gate_assign = re.compile(r"\b(%s)\s*=\s*function" % "|".join(GATES))
    transport = re.compile(r"send(?:Client|Server)Command\s*\(")

    for p in files:
        rel = p.relative_to(ROOT).as_posix()
        text = p.read_text(encoding="utf-8", errors="replace")
        lines = text.splitlines()

        if not lines or lines[0] != HEADER:
            problems.append("credits header missing/wrong first line: %s" % rel)

        if p.name != "Gates.lua":
            for m in gate_def.finditer(text):
                problems.append("gate predicate '%s' defined outside Gates.lua: %s" % (m.group(1), rel))
            for m in gate_assign.finditer(text):
                problems.append("gate predicate '%s' assigned outside Gates.lua: %s" % (m.group(1), rel))

        for i, line in enumerate(lines, 1):
            if transport.search(line):
                if "ZomboLewd" in line:
                    problems.append("transport uses ZomboLewd module: %s:%d" % (rel, i))
                elif "NET_MODULE" not in line and '"LHSF"' not in line:
                    problems.append("transport must use NET_MODULE: %s:%d" % (rel, i))

    if problems:
        for msg in problems:
            print("FAIL: %s" % msg)
        return 1
    print("ci_guards: OK (%d lua files; gates only in Gates.lua; NET_MODULE transport; headers)" % len(files))
    return 0


if __name__ == "__main__":
    sys.exit(main())