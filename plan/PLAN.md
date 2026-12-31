# PLAN — мастер-таблица реализации LHSF

Контракты: contracts/ENGINE_API.md, ASSET_IDS.md, SCENE_MODEL.md, PROTOCOL.md, ALIFE_API.md.
Уроки: lessons/PATCH_HISTORY.md. Правила: RULES.md (R1–R12). Шаги: steps/PHASE0–6.md (шаблон templates/STEP.md).
Прогресс и статусы — только в state.json. Шлюз: фаза N+1 не стартует, пока смоук фазы N не пройден человеком (R9).

## Единицы плана
P01 bootstrap · P02 ENGINE_API · P03 ASSET_IDS · P04 PATCH_HISTORY · P05 SCENE_MODEL+PROTOCOL ·
P06 ALIFE_API (verify) · P07 PLAN+PHASE0+1 · P08 PHASE2+3 · P09 PHASE4+5+6 · P10 валидация python3.

## Мастер-таблица шагов
| id | Название | Фаза | Зависит от | Гейт | Правила | Статус |
|----|----------|------|------------|------|---------|--------|
| S01 | Стаб-движок tests/stub_engine.lua | 0 | — | unit | R1,R3 | pending |
| S02 | Контрактные тесты инвариантов | 0 | S01 | unit | R1,R5,R6 | pending |
| S03 | shared Version/Ids/Schema/Gates/Options | 1 | S02 | unit | R5,R6,R7 | pending |
| S04 | server Registry | 1 | S03 | unit | R3,R8 | pending |
| S05 | Commands+Net+хендшейк | 1 | S03,S04 | unit | R2,R3 | pending |
| S06 | Renderer | 1 | S05 | unit | R2,R4 | pending |
| S07 | Лог [LHSF] с лимитером | 1 | S03 | unit | R1 | pending |
| S08 | UI+переводы | 2 | S06,S07 | live | R2,R7 | pending |
| S09 | origin/слоты/подход/барьер | 2 | S08 | live | R4,R5,R9 | pending |
| S10 | финал/отмена/смерть | 2 | S09 | live | R3,R8 | pending |
| S11 | СМОУК#1 (шлюз→PHASE3) | 2 | S10 | live | R9 | pending |
| S12 | единый lease+верёвка | 3 | S11 | live | R8 | pending |
| S13 | сцена с зомби | 3 | S12 | live | R3,R8 | pending |
| S14 | одежда/внешность | 3 | S13 | live | R2,R7 | pending |
| S15 | персистентность | 3 | S14 | live | R3,R7 | pending |
| S16 | СМОУК#2 (шлюз→PHASE4) | 3 | S15 | live | R9 | pending |
| S17 | перки/статы/опции | 4 | S16 | live | R6 | pending |
| S18 | СМОУК#3 (шлюз→PHASE5) | 4 | S17 | live | R9 | pending |
| S19 | адаптер A-Life | 5 | S18 | live | R8,R10 | pending |
| S20 | CompanionDogs/порядок загрузки | 5 | S19 | live | R7,R8 | pending |
| S21 | СМОУК#4 (шлюз→PHASE6) | 5 | S20 | live | R9 | pending |
| S22 | некро серверный либо отказ (ADR) | 6 | S21 | live\|skip | R2,R3,R10 | pending |
| S23 | соло-действия | 6 | S22 | live\|skip | R2,R4 | pending |

## Фазы и шлюзы
- PHASE0 (unit): стаб + контрактные тесты. Вход в PHASE1: S01+S02 done.
- PHASE1 (unit): ядро shared/server/client. Вход в PHASE2: S03–S07 done.
- PHASE2 (live): базовая сцена. Шлюз: СМОУК#1 человеком (H1).
- PHASE3 (live): lease/зомби/одежда/персистентность. Шлюз: СМОУК#2 (H2).
- PHASE4 (live): перки/статы/опции. Шлюз: СМОУК#3 (H3).
- PHASE5 (live): A-Life/CompanionDogs. Шлюз: СМОУК#4 (H4).
- PHASE6 (live|skip): некро/соло; skip S22 — только через ADR (R10, H5).

## Константы плана (фиксируются в S03, изменение — через ADR)
- Гейты: approach Euclid ≤1.5 same-z; interact Chebyshev ≤3 same-z; broad Manhattan ≤12 z-agnostic.
- Дедлайны: propose 30000 мс; staging 60000 мс; closing 5000 мс.
- Стаб: сброс анимации через 2 тика (~35 мс); lease обновляется каждый тик.
- Лог: ≤20 строк/с, сводка «held back N lines» каждые 5000 мс.
- Версии: LHSF protocol=1; ожидание A-Life 1.5.6 (хендшейк, отказ при несовпадении).
- Зомби-скан: не каждый тик; троттлинг ≥2000 мс, только по событиям/радиусу.
