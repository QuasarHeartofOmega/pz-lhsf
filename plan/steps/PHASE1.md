# PHASE1 — ядро: shared/server/client (гейт: unit)

Вход: S01+S02 done. Выход: S03–S07 done, контрактные тесты S02 полностью зелёные → PHASE2.
Общее ядро в shared, транспорт отдельно (урок u7); в SP ядро вызывается напрямую (ENGINE_API §1).

---
## S03 | shared Version/Ids/Schema/Gates/Options | зависимости: S02 | гейт: unit
### 1 ЦЕЛЬ
Единый источник версий, ID, схем сообщений, гейтов и опций для обеих сторон.
### 2 ВХОДЫ
PROTOCOL §1–§4; SCENE_MODEL §1; ENGINE_API §2,§4,§8; ASSET_IDS §1–§2; PLAN.md «Константы плана».
### 3 ФАЙЛЫ
42/media/lua/shared/LHSF/Version.lua, Ids.lua, Schema.lua, Gates.lua, Options.lua (новые; якоря: LHSF.Version, LHSF.Ids, LHSF.Schema.validate, LHSF.Gates.approach/interact/broad/isBusy, LHSF.Options.get).
### 4 РЕАЛИЗАЦИЯ
- Version: PROTOCOL_VERSION=1; ALIFE_EXPECTED="1.5.6".
- Ids: константы ассет-ID (неизменны, R7); модуль сети "LHSF".
- Schema: таблицы типов полей 9 сообщений; validate(msg)→ok,reason; дефолты только через `x == nil`.
- Gates: approach Euclid ≤1.5 same-z; interact Chebyshev ≤3 same-z; broad Manhattan ≤12 z-agnostic; isBusy через hasActionType; подход проверяется после walkAdj. Единственное определение (R5).
- Options: сервер хранит собственные дефолты и НЕ читает PZAPI.ModOptions (R6); клиент читает и передаёт в Hello (валидируется Schema).
### 5 ЗАПРЕТЫ
R5, R6, R7; `x or default` при возможном 0/"". R13 (вызовы движка — только по B42_API.md).
### 6 ТЕСТЫ + КРИТЕРИИ ПРИЁМКИ
S02-тесты T.gates/T.options/T.lua_truthy/T.validator зелёные; (a) константы гейтов ровно 1.5/3/12 в одном файле; (b) серверный Options.get работает при ModOptions=null; (c) validate отклоняет каждое поле неверного типа.
### 7 ЖИВОЙ СМОУК + ОТКАТ
Не требуется (unit). Откат: revert коммита S03.

---
## S04 | server Registry | зависимости: S03 | гейт: unit
### 1 ЦЕЛЬ
Серверный реестр сцен и хендлов — единственный владелец состояния сцены.
### 2 ВХОДЫ
SCENE_MODEL §1–§4; ENGINE_API §2; PROTOCOL §4.
### 3 ФАЙЛЫ
42/media/lua/server/LHSF/Registry.lua (новый; якоря: Registry.issueHandle, Registry.create, Registry.transition, Registry.close, Registry.onDeath, Registry.onDisconnect).
### 4 РЕАЛИЗАЦИЯ
- Хендл: серверный монотонный счётчик, не onlineId; таблица handle→актёр; при reconnect хендл сохраняется, onlineId обновляется.
- Сцены по key: {key, participants[handles], state, origin, animId, slots, deadlines}; дедлайны 30000/60000/5000 мс (PLAN.md).
- transition проверяет допустимость перехода; close идемпотентен; смерть/дисконнект → немедленное closing→closed.
- slotOf берётся из slots сцены (урок u10); финал авторизуется по хендлу.
### 5 ЗАПРЕТЫ
R3, R8; клиентских мутаций реестра нет (R2).
### 6 ТЕСТЫ + КРИТЕРИИ ПРИЁМКИ
S02-тесты T.scene_machine/T.idempotent_close/T.finish_by_handle зелёные; (a) два актёра с одинаковым onlineId получают разные хендлы; (b) повторный close — no-op; (c) смерть участника гасит сцену в том же тике.
### 7 ЖИВОЙ СМОУК + ОТКАТ
Не требуется (unit). Откат: revert коммита S04.

---
## S05 | Commands+Net+хендшейк | зависимости: S03,S04 | гейт: unit
### 1 ЦЕЛЬ
Транспорт LHSF с версионным хендшейком и валидацией; ядро команд общее для SP/coop/dedicated.
### 2 ВХОДЫ
PROTOCOL §1–§5; ENGINE_API §1; PATCH_HISTORY урок 9.
### 3 ФАЙЛЫ
42/media/lua/shared/LHSF/Commands.lua (ядро обработчиков), 42/media/lua/client/LHSF/Net.lua, 42/media/lua/server/LHSF/Net.lua (новые; якоря: Commands.handle, Net.send, Net.onHello, Net handshake).
### 4 РЕАЛИЗАЦИЯ
- Модуль "LHSF"; 9 сообщений (Hello, Propose, Consent, Ready, Go, Finish, Abort, Decline(reason), Mirror).
- Hello: версия PROTOCOL_VERSION; несовпадение → Decline(reason="version_mismatch"), сообщения не принимаются.
- Каждое сообщение через LHSF.Schema.validate до обработчика; клиентские координаты/id не принимаются на веру — сервер берёт свои данные.
- SP: клиентские команды не исполняются → прямой вызов Commands.handle серверной стороной; coop/dedicated: sendClientCommand/sendServerCommand.
- Mirror: сервер рассылает состояние сцены; клиент применяет только к своему актёру.
### 5 ЗАПРЕТЫ
R2, R3; логика только в Commands (общее ядро), в Net — лишь транспорт.
### 6 ТЕСТЫ + КРИТЕРИИ ПРИЁМКИ
S02-тесты T.handshake/T.validator зелёные; (a) несовпадение версий → отказ; (b) подделанный id/координаты в Propose игнорируются; (c) SP-путь исполняет ядро без клиентских команд; (d) все 9 сообщений проходят validate.
### 7 ЖИВОЙ СМОУК + ОТКАТ
Не требуется (unit). Откат: revert коммита S05.

---
## S06 | Renderer | зависимости: S05 | гейт: unit
### 1 ЦЕЛЬ
Клиентский рендер сцены только по Mirror-состоянию, без записи чужих актёров и координат.
### 2 ВХОДЫ
SCENE_MODEL §2,§4; PROTOCOL §3 (Mirror); ENGINE_API §5; PATCH_HISTORY уроки 2,5.
### 3 ФАЙЛЫ
42/media/lua/client/LHSF/Renderer.lua (новый; якоря: Renderer.onMirror, Renderer.applyOwnActor, Renderer.render).
### 4 РЕАЛИЗАЦИЯ
- onMirror обновляет локальную копию состояния; applyOwnActor пишет только своему актёру (R2).
- Никаких per-frame записей координат (R4): позиции из origin/slots сервера; счётчик записей в стабе == 0 вне staging.
- Анимация: удержание через lease-обновление каждый тик (сброс движка ~35 мс / 2 тика стаба).
### 5 ЗАПРЕТЫ
R2, R4; ISTimedActionQueue.clear без необходимости (ENGINE_API §5). R13 (вызовы движка — только по B42_API.md).
### 6 ТЕСТЫ + КРИТЕРИИ ПРИЁМКИ
(a) Mirror чужой сцены не мутирует чужого актёра в стабе; (b) счётчик per-frame записей координат == 0; (c) анимация своего актёра жива >2 тиков при активном lease.
### 7 ЖИВОЙ СМОУК + ОТКАТ
Не требуется (unit). Откат: revert коммита S06.

---
## S07 | Лог [LHSF] с лимитером | зависимости: S03 | гейт: unit
### 1 ЦЕЛЬ
Единый лог с префиксом [LHSF] и лимитером, не топящий хост.
### 2 ВХОДЫ
ENGINE_API §10 (образец «[ALIFE-LOG] held back N lines»); PLAN.md «Константы плана».
### 3 ФАЙЛЫ
42/media/lua/shared/LHSF/Log.lua (новый; якоря: Log.info, Log.warn, Log.error, Log.flush).
### 4 РЕАЛИЗАЦИЯ
- Префикс [LHSF]; уровни info/warn/error; лимит 20 строк/с.
- Сверх лимита — счётчик; каждые 5000 мс одна строка «[LHSF-LOG] held back N lines».
- Никаких логов в per-frame циклах без лимитера.
### 5 ЗАПРЕТЫ
R1 (тесты поведения лимитера, не grep).
### 6 ТЕСТЫ + КРИТЕРИИ ПРИЁМКИ
(a) 100 сообщений за тик → ≤20 строк сразу; (b) через 5000 мс ровно одна сводка с верным N; (c) error не лимитируется молча (всегда проходит).
### 7 ЖИВОЙ СМОУК + ОТКАТ
Не требуется (unit). Откат: revert коммита S07.
