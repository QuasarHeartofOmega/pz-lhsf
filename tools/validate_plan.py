#!/usr/bin/env python3
"""P10: валидация плана LHSF. Запуск: python3 tools/validate_plan.py (из корня репо)."""
import json, re, sys, os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
errors, checks = [], 0

def ok(cond, msg):
    global checks
    checks += 1
    if not cond:
        errors.append(msg)

def read(rel):
    with open(os.path.join(ROOT, rel), encoding="utf-8") as f:
        return f.read()

# 1. Обязательные файлы
required = [
    "plan/state.json", "plan/README.md", "plan/RULES.md", "plan/PROGRESS.md",
    "plan/HUMAN_TASKS.md", "plan/templates/STEP.md", "plan/adr/.gitkeep",
    "plan/contracts/ENGINE_API.md", "plan/contracts/ASSET_IDS.md",
    "plan/contracts/SCENE_MODEL.md", "plan/contracts/PROTOCOL.md",
    "plan/contracts/ALIFE_API.md", "plan/lessons/PATCH_HISTORY.md",
    "plan/PLAN.md",
] + [f"plan/steps/PHASE{i}.md" for i in range(7)]
for rel in required:
    ok(os.path.isfile(os.path.join(ROOT, rel)), f"нет файла: {rel}")

# 2. state.json
state = json.loads(read("plan/state.json"))
for key in ("plan_version", "unit_status", "steps", "lock", "human_pending", "open_questions"):
    ok(key in state, f"state.json: нет ключа {key}")
units = [f"P{i:02d}" for i in range(1, 11)] + ["P12", "P13"]  # P11 свёрнут в P13
ok(sorted(state["unit_status"]) == units, "state.json: unit_status != P01..P10,P12,P13")
STATUSES = {"pending", "in_progress", "awaiting_live_smoke", "done", "blocked", "skipped"}
for u, s in state["unit_status"].items():
    ok(s in STATUSES, f"state.json: недопустимый статус {u}={s}")
ok(state["lock"].get("ttl_minutes") == 90, "state.json: lock.ttl_minutes != 90")

steps = state["steps"]
ids = [s["id"] for s in steps]
expected = [f"S{i:02d}" for i in range(1, 24)]
ok(ids == expected, f"state.json: шаги != S01..S23 (получено {ids})")
by_id = {s["id"]: s for s in steps}
RULES = {f"R{i}" for i in range(1, 14)}
GATES = {"unit", "live", "both", "live|skip"}
for s in steps:
    sid = s["id"]
    for key in ("id", "title", "phase", "depends_on", "gate", "status", "commit", "gates", "notes"):
        ok(key in s, f"{sid}: нет поля {key}")
    ok(s["status"] in STATUSES, f"{sid}: недопустимый статус {s['status']}")
    ok(s["gate"] in GATES, f"{sid}: недопустимый гейт {s['gate']}")
    ok(set(s["gates"]) <= RULES, f"{sid}: неизвестные правила {s['gates']}")
    for d in s["depends_on"]:
        ok(d in by_id, f"{sid}: зависимость {d} не существует")
        ok(d < sid, f"{sid}: зависимость {d} не раньше шага (цикл)")

# 3. RULES.md: R1..R13
rules_md = read("plan/RULES.md")
for r in sorted(RULES):
    ok(re.search(rf"\|\s*{r}\s*\|", rules_md), f"RULES.md: нет правила {r}")

# 4. Шаги в файлах PHASE0..6: шапка, 7 разделов, <=60 строк, соответствие state
file_steps = {}
for phase in range(7):
    text = read(f"plan/steps/PHASE{phase}.md")
    blocks = re.split(r"^## (S\d{2}) \|", text, flags=re.M)
    for i in range(1, len(blocks), 2):
        sid, body = blocks[i], blocks[i + 1]
        header = body.splitlines()[0]
        hm = re.match(r"^(.*?)\s*\|\s*зависимости:\s*(.*?)\s*\|\s*гейт:\s*(.+)$", header)
        ok(bool(hm), f"{sid}: шапка не по шаблону (название|зависимости|гейт)")
        deps = [] if not hm or hm.group(2).strip() in ("—", "-", "") else [
            d.strip() for d in hm.group(2).split(",") if d.strip()]
        gate = hm.group(3).strip() if hm else "?"
        lines = [l for l in body.splitlines() if l.strip() and l.strip() != "---"]
        ok(len(lines) <= 60, f"{sid}: {len(lines)} строк > 60")
        for n in range(1, 8):
            ok(re.search(rf"^### {n} ", body, flags=re.M), f"{sid}: нет раздела {n}")
        st = by_id.get(sid)
        ok(st is not None, f"{sid}: есть в файле, нет в state.json")
        if st:
            ok(st["phase"] == phase, f"{sid}: фаза в файле {phase} != state {st['phase']}")
            ok(set(deps) == set(st["depends_on"]), f"{sid}: зависимости файл {deps} != state {st['depends_on']}")
            ok(gate == st["gate"], f"{sid}: гейт файл {gate} != state {st['gate']}")
        ok(sid not in file_steps, f"{sid}: дублируется в файлах")
        file_steps[sid] = phase
ok(sorted(file_steps) == expected, f"файлы шагов: набор != S01..S23 ({sorted(file_steps)})")

# 5. PLAN.md: мастер-таблица содержит все шаги
plan_md = read("plan/PLAN.md")
for sid in expected:
    ok(re.search(rf"\|\s*{sid}\s*\|", plan_md), f"PLAN.md: нет шага {sid} в мастер-таблице")

# 6. HUMAN_TASKS: H1..H5
ht = read("plan/HUMAN_TASKS.md")
for h in ("H1", "H2", "H3", "H4", "H5"):
    ok(re.search(rf"\|\s*{h}\s*\|", ht), f"HUMAN_TASKS.md: нет {h}")

# 7. PROGRESS.md: строка на каждую завершённую единицу P01..P09
prog = read("plan/PROGRESS.md")
for u in units[:9]:
    if state["unit_status"][u] == "done":
        ok(re.search(rf"\|\s*{u}\s*\|", prog), f"PROGRESS.md: нет строки {u}")

# 8. P13: классы доказательств B42_API + скетчи S01/S09/S10 (остаток P11 свёрнут в P13)
b42 = read("plan/contracts/B42_API.md")
for t in ("T1", "T2", "T3", "T4", "UNVERIFIED"):
    ok(t in b42, f"B42_API.md: нет класса доказательств {t}")
for sid, phase in (("S01", 0), ("S09", 2), ("S10", 2)):
    rel = f"plan/sketches/{sid}.md"
    exists = os.path.isfile(os.path.join(ROOT, rel))
    ok(exists, f"нет файла: {rel}")
    if exists:
        m = re.search(r"```lua\n(.*?)```", read(rel), flags=re.S)
        ok(bool(m), f"{rel}: нет Lua-каркаса")
        if m:
            n = len([l for l in m.group(1).splitlines() if l.strip()])
            ok(20 <= n <= 40, f"{rel}: {n} строк каркаса вне 20–40")
    ok(f"sketches/{sid}.md" in read(f"plan/steps/PHASE{phase}.md"),
       f"PHASE{phase}.md: нет ссылки на sketches/{sid}.md")
for u in ("P12", "P13"):
    if state["unit_status"].get(u) == "done":
        ok(re.search(rf"\|\s*{u}\s*\|", prog), f"PROGRESS.md: нет строки {u}")

print(f"checks={checks} errors={len(errors)}")
for e in errors:
    print("FAIL:", e)
if errors:
    print("VALIDATION FAILED")
    sys.exit(1)
print("VALIDATION OK")
