# LHSF — план реализации

LHSF — чистая реализация сценического фреймворка для Project Zomboid B42 (42.23.0 bda9fe80f6),
взамен патч-стека ZomboLewd (u1–u10). Сетевой модуль — LHSF (не ZomboLewd).

## Структура
- `state.json` — единственный источник прогресса: unit_status P01–P10, шаги S01–S23, lock, human_pending.
- `RULES.md` — 12 правил (R1–R12), обязательные ссылки из шагов.
- `contracts/` — ENGINE_API, ASSET_IDS, SCENE_MODEL, PROTOCOL, ALIFE_API (P02–P06).
- `lessons/PATCH_HISTORY.md` — уроки патча u1–u10 (P04).
- `PLAN.md` + `steps/PHASE0..6.md` — мастер-таблица и шаги по шаблону (P07–P09).
- `templates/STEP.md` — шаблон шага: 7 разделов, ≤60 строк.
- `adr/` — решения об отклонениях от контрактов (R10).
- `HUMAN_TASKS.md` — живые смоуки и решения, которые принимает только человек (R9).
- `PROGRESS.md` — журнал: одна строка на прогон.

## Единицы плана (одна за прогон, R11)
| Unit | Результат |
|------|-----------|
| P01 | bootstrap: state.json, README, RULES, PROGRESS, HUMAN_TASKS, templates/STEP.md, adr/ |
| P02 | contracts/ENGINE_API.md (из SEED, дословно) |
| P03 | contracts/ASSET_IDS.md (из SEED) |
| P04 | lessons/PATCH_HISTORY.md (из SEED) |
| P05 | contracts/SCENE_MODEL.md + contracts/PROTOCOL.md (из SEED) |
| P06 | contracts/ALIFE_API.md — единственная единица с чтением источника (точечный grep по zip u10) |
| P07 | PLAN.md + steps/PHASE0.md + PHASE1.md |
| P08 | steps/PHASE2.md + PHASE3.md |
| P09 | steps/PHASE4.md + PHASE5.md + PHASE6.md |
| P10 | валидация плана скриптом python3, результат в PROGRESS.md |

## Протокол прогона
1. Прочитать `state.json`; взять первую единицу со статусом pending (нет state.json → P01).
2. Бюджет: ≤6 файлов, каждый ≤200 строк, только sed -n / grep -n; без cat больших файлов,
   без бинарников/ассетов, без клона патч-репо, без полной распаковки zip.
3. Выполнить единицу; обновить state.json (status/updated_at); одна строка в PROGRESS.md.
4. `git add -A && git commit -m "plan(<unit>): ..." && git push`. Не укладываешься — «wip:» + notes. СТОП.
5. Уже закоммиченное не перепроверять. Отчёт ≤10 строк.

## Фазы и шлюз
PHASE0–1 — unit (стаб), PHASE2–5 — live, PHASE6 — live|skip (ADR при skip).
Фаза N+1 не стартует, пока смоук фазы N (S11/S16/S18/S21) не пройден человеком (R9).
