# CONTRACT: B42_API — заземлённая поверхность движка (P12)

Источник истины по сигнатурам для шагов S03–S17. Правило R13: любой вызов движка
обязан опираться на запись ниже (файл:строка). Нет записи → UNVERIFIED + вопрос
человеку, не изобретать. Знание B41 по умолчанию неверно.

## Источники и метод
- **Первичный (авторитет TIS):** ванильный Lua TIS **42.23** — `b42/vanilla-lua-42.23.zip`
  ветки `upstream-original`, распакован в `/tmp/vanilla` (пути БЕЗ префикса `media/lua`:
  `shared/...`, `client/...`, `server/...`). 622 `.lua`.
- **Вторичный (кросс-чек):** Lua порта B42 **4.0.0** — `b42/42/media/lua` той же ветки.
  Помечается «порт, не TIS». В порте ровно те баги, от которых уходим: источники
  использованы ТОЛЬКО как свидетельство существования/сигнатуры, НЕ как образец логики.
- Метод: `grep -rn "<символ>" /tmp/vanilla | head -8`, затем кросс-чек по порту.
  Сигнатура снимается с определения (Lua) или с места вызова (Java-экспорт).
- Сторона: `shared` = обе стороны; `client`/`server` = где засвидетельствовано.
  Java-экспортированные методы актёра вызываются на обеих сторонах, но источник
  указывает сторону наблюдения.

## 1. Актёр: геометрия, идентичность, состояние
| Символ | Сигнатура вызова | Источник | Сторона |
|--------|------------------|----------|---------|
| getSquare | `actor:getSquare() → IsoGridSquare` | vanilla:shared/Items/OnBreak.lua:59 | shared |
| getX | `sq:getX() → int` (аналогично getY/getZ) | vanilla:shared/DebugCommands/DebugAddEnclosure.lua:23 | shared |
| getDir | `actor:getDir() → IsoDirections` | vanilla:server/Animal/ISScytheGrassCursor.lua:54 | server |
| isFemale | `actor:isFemale() → bool` | vanilla:shared/TimedActions/ISCutHair.lua:53 | shared |
| isDead | `actor:isDead() → bool` | vanilla:shared/TimedActions/ISReloadWeaponAction.lua:539 | shared |
| isProne | `zombie:isProne() → bool` | b42:shared/ZomboLewd/ZomboLewdZombieHandler.lua:462 — **порт, не TIS** | shared |
| isKnockedDown | `zombie:isKnockedDown() → bool` | b42:shared/ZomboLewd/ZomboLewdZombieHandler.lua:462 — **порт, не TIS** | shared |
| isLocalPlayer | `actor:isLocalPlayer() → bool` | vanilla:shared/Logs/ISPerkLog.lua:25 | shared |
| isAnimal | `body:isAnimal() → bool` | vanilla:client/DebugUIs/DebugContextMenu.lua:488 | client |
| getOnlineID | `actor:getOnlineID() → int` (НЕ идентичность, R3) | vanilla:shared/Definitions/animal/ButcheringUtil.lua:619 | shared |

## 2. Актёр: ModData, переменные, bump, knockdown, модель
| Символ | Сигнатура вызова | Источник | Сторона |
|--------|------------------|----------|---------|
| getModData | `actor:getModData() → table` (ModData) | vanilla:shared/Definitions/animal/ButcheringUtil.lua:70 | shared |
| setVariable | `actor:setVariable(name, value) → void` | vanilla:shared/TimedActions/ISReloadWeaponAction.lua:113 | shared |
| getVariableBoolean | `actor:getVariableBoolean(name) → bool` | vanilla:shared/TimedActions/ISReloadWeaponAction.lua:386 | shared |
| setBumpType | `actor:setBumpType(typeString) → void` | vanilla:client/DebugUIs/DebugContextMenu.lua:1398 | client |
| getBumpType | `zombie:getBumpType() → string` | b42:client/ZomboLewd/Mods/ProjectAlife.lua:252 — **порт, не TIS** (вызов под гардом `type(zombie.getBumpType)=="function"`) | client |
| setUseless | `zombie:setUseless(bool) → void` | vanilla:client/DebugUIs/DebugContextMenu.lua:669 | client |
| setAlwaysKnockedDown | `zombie:setAlwaysKnockedDown(bool) → void` | b42:shared/ZomboLewd/ZomboLewdZombieHandler.lua:444 — **порт, не TIS** | shared |
| setKnockedDown | `zombie:setKnockedDown(bool) → void` | b42:shared/ZomboLewd/ZomboLewdZombieHandler.lua:445 — **порт, не TIS** (порт гардит `type(...)=="function"`) | shared |
| setFakeDead | `zombie:setFakeDead(bool) → void` | vanilla:client/DebugUIs/DebugContextMenu.lua:659 | client |
| resetModel | `actor:resetModel() → void` | vanilla:shared/TimedActions/ISCutHair.lua:69 | shared |
| resetModelNextFrame | `actor:resetModelNextFrame() → void` | vanilla:shared/TimedActions/ISWashYourself.lua:109 | shared |

## 3. Актёр: визуалы, инвентарь, тело, статистика, очередь
| Символ | Сигнатура вызова | Источник | Сторона |
|--------|------------------|----------|---------|
| getItemVisuals | `deadBody:getItemVisuals(list) → void` (заполняет list; IsoDeadBody) | b42:shared/ZomboLewd/ZomboLewdCorpseRepair.lua:93 — **порт, не TIS** | shared |
| getWornItems | `actor:getWornItems() → WornItems` (`:getItem(ItemBodyLocation.X)`) | vanilla:shared/TimedActions/ISResearchRecipe.lua:139 | shared |
| getInventory | `actor:getInventory() → InventoryContainer` | vanilla:shared/Items/SpawnItems.lua:8 | shared |
| getBodyParts | `actor:getBodyDamage():getBodyParts() → BodyPartList` (`:get(i)`) | vanilla:shared/TimedActions/ISReloadWeaponAction.lua:488 | shared |
| getStats | `actor:getStats() → CharacterStats` (`CharacterStat.X`) | vanilla:shared/TimedActions/ISBBQLightFromKindle.lua:11 | shared |
| getCharacterActions | `actor:getCharacterActions() → CharacterActionQueue` (`:isEmpty()/:get(i)`) | vanilla:client/OptionScreens/MainScreen.lua:1705 | client |

## 4. Очередь действий и подход (Lua-определения)
| Символ | Сигнатура вызова | Источник | Сторона |
|--------|------------------|----------|---------|
| ISTimedActionQueue.add | `ISTimedActionQueue.add(action) → queue` | vanilla:client/TimedActions/ISTimedActionQueue.lua:157 | client |
| ISTimedActionQueue.clear | `ISTimedActionQueue.clear(character) → queue` (затирает очередь!) | vanilla:client/TimedActions/ISTimedActionQueue.lua:236 | client |
| ISTimedActionQueue.hasAction | `ISTimedActionQueue.hasAction(action) → bool` (аргумент — объект action) | vanilla:client/TimedActions/ISTimedActionQueue.lua:245 | client |
| ISTimedActionQueue.hasActionType | `ISTimedActionQueue.hasActionType(character, typeString) → bool` | vanilla:client/TimedActions/ISTimedActionQueue.lua:252 | client |
| luautils.walkAdj | `luautils.walkAdj(playerObj, square, keepActions, excludeList) → bool` | vanilla:shared/luautils.lua:119 | shared |

## 5. Сеть, игроки, время, рандом, текст, события
| Символ | Сигнатура вызова | Источник | Сторона |
|--------|------------------|----------|---------|
| sendClientCommand | `sendClientCommand(character, module, command, args) → void` | vanilla:shared/Logs/ISLogSystem.lua:81 | shared |
| sendServerCommand | `sendServerCommand(character, module, command, args) → void` | vanilla:shared/Items/ItemUtils.lua:30 | shared |
| sendServerCommand (broadcast) | `sendServerCommand(module, command, args) → void` (без игрока) | vanilla:shared/TimedActions/ISScything.lua:57 | shared |
| getOnlinePlayers | `getOnlinePlayers() → ArrayList<IsoPlayer>` (`:size()`, `:get(i)`, 0-based) | vanilla:shared/Util/LuaNet.lua:47 | shared |
| getPlayerFromUsername | `getPlayerFromUsername(username) → IsoPlayer\|nil` | b42:client/ZomboLewd/ZLMultiplayer.lua:38 — **порт, не TIS** | client |
| getTimestampMs | `getTimestampMs() → long` (мс) | vanilla:server/ISObjectClickHandler.lua:326 | server |
| ZombRand | `ZombRand(max) → int`; `ZombRand(min,max) → int`; `ZombRand(float,float) → float` | vanilla:shared/Items/SpawnItems.lua:116 | shared |
| getText | `getText(key) → string` (Translator, ключи IGUI_*) | vanilla:shared/BodyDragging/corpseStorageCheck.lua:73 | shared |
| Events.*.Add / .Remove | `Events.<Name>.Add(fn)` / `Events.<Name>.Remove(fn)` (Java Event) | vanilla:shared/Util/LuaNet.lua:260 | shared |
| Events.OnClientCommand | сервер принимает клиентскую команду | vanilla:shared/Logs/ISLogSystem.lua:94 | server |
| Events.OnServerCommand | клиент принимает серверную команду | vanilla:shared/Util/LuaNet.lua:263 | client |
| Events.OnPlayerDeath | `Events.OnPlayerDeath.Add(fn)` | vanilla:shared/Logs/ISPerkLog.lua:115 | shared |
| Events.EveryOneMinute | `Events.EveryOneMinute.Add(fn)` | vanilla:shared/Logs/ISPerkLog.lua:118 | shared |
| Events.OnTick | `Events.OnTick.Add(fn)` | vanilla:server/HealthSystem/HealthUpdate.lua:45 (закомментирован, но символ существует) | server |

## 6. UNVERIFIED — нет ни в vanilla, ни в порте (сигнатуру НЕ выдумывать)
| Символ | Статус | Что есть вместо |
|--------|--------|-----------------|
| IsoDirections.dx / IsoDirections.dy | **UNVERIFIED** | vanilla использует константы `IsoDirections.NE/SE/SW/...` (shared/Definitions/animal/ButcheringUtil.lua:576) и `getDir()/setDir()`. Полей/методов `.dx/.dy` нет. Вопрос человеку: как получать компоненты направления в B42. |
| CharacterTrait.register | **UNVERIFIED** | vanilla: константы `CharacterTrait.<CONST>` + `actor:hasTrait(...)` (shared/Items/SpawnItems.lua:184). Lua-регистрации трейта нет (определения — скрипты/Java). Вопрос человеку. |
| ItemTag.register | **UNVERIFIED** | vanilla: константы `ItemTag.<CONST>` + `hasEquippedTag/hasWornTag/getFirstTagRecurse` (shared/TimedActions/ISReloadWeaponAction.lua:88). Lua-регистрации тега нет. Вопрос человеку. |
| Events.OnPlayerUpdate | **UNVERIFIED** | не найден в vanilla/порте. Подтверждённые события — §5. |

## 7. B41-ловушки (знание B41 по умолчанию неверно, R13)
- **getDirectionVector** — метод B41. В B42 отсутствует (ни vanilla, ни порт).
  Направление — `actor:getDir() → IsoDirections` (vanilla:server/Animal/ISScytheGrassCursor.lua:54).
- **Remove = void** — `Events.<Name>.Remove(fn)` ничего не возвращает (Java Event);
  результат не проверять, не использовать как bool.
- **hasAction(action) ≠ hasActionType(character, type)** — `hasAction` принимает
  ОБЪЕКТ действия; `hasActionType` принимает character + строку типа. Путать нельзя
  (урок 3): `isBusy` строится на `hasActionType`, не на `hasAction`.
- **IsoAnimal ≠ IsoPlayer** — `IsoAnimal` отдельный класс (`IsoAnimal.new(...)`,
  vanilla:shared/Definitions/animal/ButcheringUtil.lua:242), не наследник IsoPlayer;
  различать через `isAnimal()`.
- **itemVisuals vs wornItems** — `getItemVisuals(list)` — поверхность IsoDeadBody
  (порт); `getWornItems()` — живой персонаж. Разные объекты, не подменять.
- **Инфекция/здоровье на BodyPart** — `getBodyDamage():getBodyParts():get(i)`;
  состояние раны/инфекции живёт на BodyPart, не на персонаже напрямую.
- **JSON-переводы** — B42 UI-строки через `getText("IGUI_*")` (Translator), не
  через самодельные JSON-файлы мода.
