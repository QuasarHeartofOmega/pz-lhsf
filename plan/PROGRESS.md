# PROGRESS — журнал прогонов (одна строка на прогон)

| Дата (UTC) | Unit | Итог |
|------------|------|------|
| 2026-12-31 | P01 | bootstrap: state.json (P01–P10, S01–S23), README, RULES (R1–R12), PROGRESS, HUMAN_TASKS, templates/STEP.md, adr/.gitkeep |
| 2027-01-01 | P02 | contracts/ENGINE_API.md: 10 разделов фактов B42 42.23.0 bda9fe80f6 из SEED дословно + следствия и сводка правил |
| 2027-01-01 | P03 | contracts/ASSET_IDS.md: таблицы неизменяемых/изменяемых ID из SEED, правило слияния fileguidtable.xml, персистентность zombolewd:* |
| 2027-01-01 | P04 | lessons/PATCH_HISTORY.md: 10 уроков u1–u10 в формате урок→правило→чем проверяется + список запрещённых антипаттернов |
| 2027-01-01 | P05 | contracts/SCENE_MODEL.md (сущность, proposed→…→closed, сервер-владелец, идемпотентное закрытие, финал по хендлу) + contracts/PROTOCOL.md (LHSF, версионный хендшейк, 9 сообщений, валидатор типов) |
| 2027-01-01 | P06 | contracts/ALIFE_API.md: 13 строк таблицы (11 символов, все найдены в zip u10 точечным grep), требования SEED к адаптеру, правила S19; UNVERIFIED нет |
| 2027-01-01 | P07 | PLAN.md (мастер-таблица 23 шагов, шлюзы фаз, константы) + steps/PHASE0.md (S01–S02) + steps/PHASE1.md (S03–S07), 7 разделов шаблона на шаг |
| 2027-01-01 | P08 | steps/PHASE2.md (S08 UI, S09 подход/барьер, S10 финал, S11 СМОУК#1) + steps/PHASE3.md (S12 lease, S13 зомби, S14 одежда, S15 персистентность, S16 СМОУК#2) |
| 2027-01-01 | P09 | steps/PHASE4.md (S17 перки/статы/опции, S18 СМОУК#3) + PHASE5.md (S19 адаптер A-Life, S20 CompanionDogs/GUID, S21 СМОУК#4) + PHASE6.md (S22 некро/ADR, S23 соло) |
| 2027-01-01 | P10 | валидация tools/validate_plan.py: VALIDATION OK, checks=736 errors=0; план построения завершён (P01–P10 done) |
| 2027-01-01 | S01 | stub_engine.lua расширен на месте (Stub.new/tick/kill/reconnect/setServerMode; 3 состояния; хендл≠onlineId; анимация сброс через 2 тика; ModOptions-ловушка; счётчики координат/сканов); tests/test_stub.lua — 10 сценариев; syntax/unit pass, assets unavailable (sparse без ассетов) |
| 2027-01-01 | S02 | tests/test_contracts.lua: 8 стаб-инвариантов (ENGINE §2/§4/§8, ASSET_IDS §1/§2, уроки 2/3/7) + S01 suite; модульные тесты PHASE1 pending по state.json (список S03–S07); 9 pass/0 fail/5 pending; syntax/unit pass, assets unavailable (sparse без ассетов) |
| 2027-01-01 | S03 | shared доведены до контракта: Version(PROTOCOL_VERSION=1,ALIFE_EXPECTED=1.5.6), Gates(approach/interact/broad/isBusy, константы 1.5/3/12 единый источник), Schema(9 канонических сообщений PROTOCOL аддитивно, legacy сохранены для S04/S05), Options.forHello(клиентский гард), Ids(NET_MODULE/ASSET_NAMESPACE); tests/test_shared.lua 12 проверок; syntax/unit/ci_guards pass, assets unavailable |
| 2027-01-01 | S04 | Registry.lua → SCENE_MODEL §1–§4: каноническая машина proposed→accepted→staging→running→closing→closed, issueHandle (счётчик≠onlineId, reconnect сохраняет хендл), create/close/transition/finish/onDeath/onDisconnect/slotOf/tick, дедлайны 30000/60000/5000; legacy-фасад для Commands (консолидация S05); test_registry.lua 85 проверок (a/b/c + машина + slotOf + дедлайны); syntax/unit pass, assets unavailable (sparse без ассетов) |
| 2027-01-01 | P12 | plan/contracts/B42_API.md: заземлённая поверхность движка B42 (первичный vanilla TIS 42.23, кросс-чек порт B42 4.0.0) — ~45 сигнатур с файл:строка, UNVERIFIED (IsoDirections.dx/dy, CharacterTrait.register, ItemTag.register, Events.OnPlayerUpdate), раздел B41-ловушек; R13 добавлен (RULES 13 правил, ЗАПРЕТЫ S01/S02/S03/S06/S09/S12/S13/S14); PHASE0 S01/S02 критерий «поверхность стаба == B42_API.md»; validate_plan.py расширен под P12/R13 |
