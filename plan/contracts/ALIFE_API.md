# CONTRACT: ALIFE_API — API ProjectALifeNPCs для адаптера LHSF

Верифицировано по архиву u10: docs/ProjectALifeNPCs.zip (репо pz-zombolewd-unofficial-b42, ветка u10).
Метод: только листинг + точечный grep (unzip -p | grep -n), без распаковки. Полный аудит audit_alife_u4.md НЕ читался.
База путей ниже: `ProjectALifeNPCs/42.20/media/lua/`. Сторона: shared → both, server → server.
Правила: R8 (один адаптер), R3 (хендлы), R10 (отклонение через ADR). Реализация: S19, смоук S21.

## 1. Таблица символов (все найдены, UNVERIFIED нет)
| Символ | Сигнатура | Файл:строка | Сторона | Деградация при отсутствии |
|--------|-----------|-------------|---------|---------------------------|
| Talk.stance | Talk.stance(record, player) → «neutral»/«friendly»/«careful»/stance; fallback «neutral» (:225) | server/ProjectALife/Talk/ALifeTalk.lua:218 | server | считать stance «neutral», не гейтовать диалог по stance |
| Talk.choiceHandlers | Talk.choiceHandlers = {} (:1078); диспетчер Talk.choiceHandlers[intent] (:1045); handler(record, shell, player, context, now) (:1097) | server/ProjectALife/Talk/ALifeTalk.lua:1078 | server | не регистрировать свои обработчики выборов |
| TalkRowHook.register | Hook.register(def); def.id → Hook.rows[def.id] (:52) | shared/ProjectALife/Talk/ALifeTalkRowHook.lua:41 | both | не внедрять строки диалога |
| TalkRowHook.enabled | Hook.enabled(def); гейт FT.enabled(def.experiment) (:28) | shared/ProjectALife/Talk/ALifeTalkRowHook.lua:26 | both | считать хук выключенным, пропуск injection |
| TalkRowHook.rows | Hook.rows = {} (:9); экспорт ProjectALife.TalkRowHook (:11) | shared/ProjectALife/Talk/ALifeTalkRowHook.lua:9 | both | нет реестра строк — пропуск |
| TalkIntents.addChoice | Intents.addChoice(choice, before); экспорт ProjectALife.TalkIntents (:40) | shared/ProjectALife/Talk/ALifeTalkIntents.lua:447 | both | не добавлять выборы намерений |
| Speech.alive | Speech.alive(shell) | shared/ProjectALife/Talk/ALifeSpeech.lua:106 | both | пропуск реплик/пузырей |
| Speech.say | Speech.say(shell, text, options) | shared/ProjectALife/Talk/ALifeSpeech.lua:1299 | both | не озвучивать NPC через Speech |
| Reputation.onPlayerProvoked | Reputation.onPlayerProvoked(player, actorOrFaction) | server/ProjectALife/Decisions/ALifeReputation.lua:472 | server | не слать событие провокации репутации |
| ShellSimulation.markCorpse | Sim.markCorpse(shell); экспорт ProjectALife.ShellSimulation (:8) | shared/ProjectALife/Shells/ALifeShellSimulation.lua:27 | both | не зависеть от маркировки трупов; lease самодостаточен |
| AIFence.apply | Fence.apply(shell, suppliedData) — второй аргумент suppliedData подтверждён (вызов с marks :4126); экспорт ProjectALife.AIFence (:123) | shared/ProjectALife/Shells/ALifeAIFence.lua:1481 | both | не вызывать AI fence; без управления агрессией shell |
| recoverShell | ShellAdapter.recoverShell(actor, binding); экспорт в таблице (:753); стаб-фолбэк `recoverShell = function() return false end` | server/ProjectALife/Shells/ALifeShellAdapter.lua:696; фолбэк shared/ProjectALife/Core/ALifeExecutor.lua:2737 | server | фолбэк возвращает false — восстановление shell невозможно, сцена гасится |
| scrubShell | ShellAdapter.scrubShell(shell); вызовы через pcall (:150) | server/ProjectALife/Shells/ALifeShellAdapter.lua:249 | server | пропуск очистки shell; адаптер guards pcall/type |

## 2. Требования SEED к адаптеру (дословно, ENGINE_API §10)
- A-Life требует серверной авторитетности: «runtime_start_failed: server_authority_required».
- версионный хендшейк «[ALIFE-SERVER] ... side=client/dedicated».
- лимитер логов «[ALIFE-LOG] held back N lines».
- Урок u4: аудиовал A-Life 1.0.0 вместо 1.5.6 → хендшейк обязан сверять версию (ожидание 1.5.6), несовпадение → отказ/деградация.

## 3. Правила адаптера (S19)
- Один адаптер к чужому моду (R8): все обращения к ProjectALife.* — только через adapter-файл; прямые вызовы из ядра запрещены.
- Каждый символ перед вызовом проверяется на существование и тип (type == "function"); отсутствие → деградация по таблице, без краша.
- Идентичность участников — серверные хендлы LHSF (R3), не onlineId A-Life («shell_recovery ... onlineId=26905 newOnlineId=26907»).
- Серверная авторитетность: адаптер работает в серверном Lua-состоянии; в SP — напрямую (ENGINE_API §1).
- Отклонение от таблицы (например, вызов UNVERIFIED-символа) — только через ADR (R10).

## 4. Проверка
S02/S19 на стабе: отсутствие каждого символа → деградация по таблице без ошибки; подмена версии в хендшейке → отказ.
Живой гейт — СМОУК#4 (S21) с установленным ProjectALifeNPCs, принимает человек (R9).
