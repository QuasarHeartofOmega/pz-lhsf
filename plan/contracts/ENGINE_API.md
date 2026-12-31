# CONTRACT: ENGINE_API — Project Zomboid B42

Движок: **B42 42.23.0 bda9fe80f6**. Доказательства — живые логи (цитаты ниже дословны).
Факты зафиксированы SEED; по коду НЕ перепроверять. Отклонение — только через ADR (R10).

## 1. Lua-состояния и стороны
- три раздельных Lua-состояния; isServer() истинно в SP; getPlayer()=nil на dedicated; клиентские команды в SP не исполняются вовсе.
- Следствие: общее ядро логики, транспорт отдельно (клиент/сервер); код, видимый только в ServerCommands, в SP не работает.

## 2. Идентичность (R3)
- getOnlineID() НЕ идентичность: coop «wrong player connection index (-1)/(4)», EquipPacket Player.id=-1/4; A-Life «shell_recovery ... onlineId=26905 newOnlineId=26907»; «lost ... onlineId=-1».
- Следствие: идентичность участника — серверный хендл; onlineId не сохраняется между сессиями/после смерти.

## 3. Мёртвые тела
- клиентский IsoDeadBody:reanimate() → тело с id=-1 → «Zombie: removing stale zombie 5000 id=-1» → труп исчезает только у инициатора.
- Следствие: любые операции с телом — только серверные (R2, R3); некро — см. S22.

## 4. Опции (R6)
- PZAPI.ModOptions=null на сервере → краш ZomboLewdTraits.lua:18 в CreatePlayerPacket.processServer (воспроизведён дважды).
- Следствие: опции не читают PZAPI.ModOptions на сервере; серверный путь опций отдельный.

## 5. Анимации и очереди действий
- соло-анимация сбрасывается через ~35 мс (StrokeCock: start f:30999 → stop); ISTimedActionQueue.clear затирает очередь одевания.
- Следствие: удержание анимации — серверный lease (R8); не вызывать ISTimedActionQueue.clear без необходимости.

## 6. Животные
- IsoAnimal наследуется от IsoPlayer (CompanionDogs 0.9.2) → животное не игрок.
- Следствие: проверки «это игрок» не должны опираться только на instanceof IsoPlayer.

## 7. fileguidtable.xml (R7)
- media/fileguidtable.xml перекрывают и ProjectALifeNPCs, и ZomboLewdFramework → правило слияния обязательно.
- Следствие: GUID неизменны; при загрузке нескольких модов — детерминированное слияние, не перезапись.

## 8. Lua-семантика
- Lua: 0 и "" истинны; `x = x or default` при x=0 НЕ присваивает default.
- Следствие: дефолты только через явную проверку `x == nil`; запрещён паттерн `pendingSceneAt or getTimestampMs()` (урок u10).

## 9. Память хоста
- хост: java heap ~3072 MB, used 2860 MB → запрет полного скана getZombieList каждый тик.
- Следствие: поиск целей — событийный/инкрементальный, с лимитом частоты.

## 10. A-Life (внешний мод)
- A-Life требует серверной авторитетности: «runtime_start_failed: server_authority_required»; версионный хендшейк «[ALIFE-SERVER] ... side=client/dedicated»; лимитер логов «[ALIFE-LOG] held back N lines».
- Следствие: адаптер A-Life — серверный, с версионным хендшейком и деградацией при отсутствии (S19); лог LHSF — с лимитером (S07).

## Сводка запретов, вытекающих из контракта
| Факт | Правила | Шаги |
|------|---------|------|
| onlineId ≠ идентичность | R3 | S01, S04, S05 |
| клиентский reanimate ломает тело | R2, R3 | S22 |
| ModOptions=null на сервере | R6 | S03, S17 |
| сброс анимации / clear очереди | R8 | S12, S14, S23 |
| скан getZombieList каждый тик | R4 (производный запрет) | S13 |
| Lua-truthy 0/"" | R1 (тест на стабе) | S01, S02 |
