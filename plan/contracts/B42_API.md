# CONTRACT: B42_API — заземлённая поверхность движка (P12; классы доказательств P13)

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
- **Регистры порта:** `b42/42/media/registries.lua` ветки `upstream-original`
  (вне `media/lua`), 16 строк — `/tmp/registries.lua`.
- **Третичный (патч u10):** `pz-zombolewd-unofficial-b42`, ветка `u10`, `42/media/lua` —
  4 файла в `/tmp/patch`: ZomboLewdContextMenu.lua, ZLMultiplayer.lua,
  ApplyBasicTraits.lua, ZomboLewdAnimationHandler.lua.
- **Рантайм:** живой лог coop-консоли 42.23 (цитата в §6).
- Метод: `grep -rn "<символ>" /tmp/vanilla | head -8`, затем кросс-чек по порту и
  патчу u10. Сигнатура снимается с МЕСТА ВЫЗОВА: Java-методы в Lua не определяются,
  доказательство = call-site, не определение (Lua-определения — только для Lua-функций).
- Сторона: `shared` = обе стороны; `client`/`server` = где засвидетельствовано.
  Java-экспортированные методы актёра вызываются на обеих сторонах, но источник
  указывает сторону наблюдения.

## Легенда классов доказательств (P13)
- **T1** — vanilla call-site (TIS 42.23, `/tmp/vanilla`).
- **T2** — порт call-site (B42 4.0.0, `b42/42/media/lua`, «порт, не TIS»).
- **T3** — патч-u10 call-site (`pz-zombolewd-unofficial-b42`, ветка `u10`).
- **T4** — живой лог (рантайм, coop-консоль 42.23).
- **UNVERIFIED** — не найдено НИ в одном источнике; сигнатуру не выдумывать, вопрос человеку.
- Примечание: Java-методы в Lua не определяются; доказательство = место вызова, не определение.
- Соответствие строк ниже: префикс `vanilla:` = T1; `b42:` + «порт, не TIS» = T2;
  строки P13 несут явный класс.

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
| Events.OnPlayerUpdate | `Events.OnPlayerUpdate.Add(fn)` | vanilla:client/DebugUIs/Scenarios/FenrisScenario.lua:500 — **T1**; патч-u10:client/ZomboLewd/ZLMultiplayer.lua:337 `Events.OnPlayerUpdate.Add(onUpdate)`, client/ZomboLewd/Animation/Effects/ApplyBasicTraits.lua:319 — **T3** | client |
| Events.EveryOneMinute | `Events.EveryOneMinute.Add(fn)` | vanilla:shared/Logs/ISPerkLog.lua:118 | shared |
| Events.OnTick | `Events.OnTick.Add(fn)` | vanilla:server/HealthSystem/HealthUpdate.lua:45 (закомментирован, но символ существует) | server |

## 6. Регистры и направления — снятые UNVERIFIED (P13)
| Символ | Сигнатура вызова | Источник | Класс |
|--------|------------------|----------|-------|
| CharacterTrait.register | `CharacterTrait.register(id) → trait` (возврат используется) | порт:b42/42/media/registries.lua:4–10 (7 трейтов; :10 `Succuby = CharacterTrait.register("zombolewd:Succuby")`); живой лог coop-консоли: «[Zombolewd] /pStartGear/ZombolewdRegistries.Succuby: zombolewd:succuby» — возврат register отработал на 42.23 | T2+T4 |
| ItemBodyLocation.register | `ItemBodyLocation.register(id) → bodyLocation` | порт:b42/42/media/registries.lua:11 `PenisLoc = ItemBodyLocation.register("zombolewd:PenisLoc")`; T4 — тот же лог | T2+T4 |
| ItemTag.register | `ItemTag.register(id) → tag` | порт:b42/42/media/registries.lua:12 `item_penis = ItemTag.register("zombolewd:penis")`; T4 — тот же лог | T2+T4 |
| CharacterTrait.<CONST> / hasTrait | `CharacterTrait.INSOMNIAC`; `actor:hasTrait(trait) → bool` | vanilla:client/OptionScreens/CharacterCreationProfession.lua:884; vanilla:client/ISUI/ISWorldObjectContextMenu.lua:1068 | T1 |
| ItemTag.<CONST> / hasTag | `item:hasTag(ItemTag.HOLD_COMPOST) → bool` | vanilla:client/ISUI/ISWorldObjectContextMenu.lua:66 (также :70 `ItemTag.CUT_PLANT`) | T1 |
| ItemBodyLocation.get | `ItemBodyLocation.get(ResourceLocation.of(bodyLocation)) → bodyLocation` | vanilla:client/OptionScreens/CharacterCreationMain.lua:927 | T1 |
| IsoDirections.dx / dy | `dir:dx() → number`, `dir:dy() → number` (под гардом `type(dir.dx)=="function"` + pcall) | патч-u10:client/ZomboLewd/ContextMenu/ZomboLewdContextMenu.lua:166 `facingSquareCenter`, :176 гард, :177 `dir:dx(), dir:dy()`; u7 changelog: `getDirectionVector` не существует (комментарий :172). В vanilla вызовов `:dx()/:dy()` нет. | T3 |
| IsoDirections.N/S/E/W/NE/NW/SE/SW | константы-перечисления (`D.N`, `D.S`, …; противоположные `D.N↔D.S`, `D.E↔D.W`) | патч-u10:client/ZomboLewd/Animation/ZomboLewdAnimationHandler.lua:150 `facingUnit`, :126–129, :135–138; vanilla:client/OptionScreens/CharacterCreationAvatar.lua:20 (`IsoDirections.S`), client/ISUI/ISWorldObjectContextMenu.lua:976 (`IsoDirections.N`), :312 (`IsoDirections.fromIndex`) | T1+T3 |

## 7. UNVERIFIED — нет ни в одном источнике (сигнатуру НЕ выдумывать)
Записей нет (P13): все прежние UNVERIFIED-символы переведены в классы (§5–§6):
CharacterTrait.register / ItemTag.register / ItemBodyLocation.register → T2+T4;
Events.OnPlayerUpdate → T1+T3; IsoDirections.dx/dy → T3; константы IsoDirections → T1+T3.
Правило: символ без места вызова ни в одном источнике (T1–T4) попадает сюда + вопрос человеку.

## 8. B41-ловушки (знание B41 по умолчанию неверно, R13)
- **getDirectionVector** — метод B41. В B42 отсутствует (u7 changelog; комментарий
  патч-u10:ZomboLewdContextMenu.lua:172). Направление — `actor:getDir() → IsoDirections`
  (vanilla:server/Animal/ISScytheGrassCursor.lua:54); компоненты — `dir:dx()/dir:dy()`
  под гардом (T3, §6), константы `IsoDirections.N/...` (T1+T3, §6).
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