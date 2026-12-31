# TESTING — поведенческие тесты на стаб-движке

**Наличие строки в файле не доказывает работоспособность** — это ошибка предшественника (патч-слой u1–u10: фиксы пинг-понгом, 232 pcall, три независимые реконструкции состояния). Поэтому тесты LHSF — поведенческие: они исполняют код на стаб-движке и проверяют наблюдаемое поведение, а не наличие текста.

## Инфраструктура

- `tests/stub_engine.lua` — стаб PZ: `IsoPlayer`/`IsoZombie`/`getSquare`/`getOnlineID`/`isClient`/`isServer`/`getTimestampMs`/`sendClientCommand`/`sendServerCommand`/`Events`, а также `CharacterTrait`/`ItemBodyLocation`/`ItemTag` (движковые API, которые вызывает оригинальный ассет `42/media/registries.lua`). Управляемые часы, логи команд, шина событий. `getOnlineID()` возвращает -1 (воспроизводит B42 coop «replacing dead player»).
- `tests/harness.lua` — `H.check`/`H.eq`/`H.finish`; читает VERSION и сверяет `42/VERSION.txt` с `Version.lua`.

## Наборы

| Файл | Проверяемое поведение |
|---|---|
| `test_ids.lua` | канонический ключ пары, чистота хендлов, независимость идентичности от `getOnlineID() == -1`, отказ на невалидных входах, алиас Traits и сохранность неймспейса `zombolewd:*` |
| `test_gates.lua` | граница дистанции включительно, этажи, alive/consent (отсутствие = отказ), матрица canStart |
| `test_registry.lua` | создание сцены через транспорт, переходы active→closed, отказ по дистанции/consent, идемпотентность создания и закрытия, **отклонение чужого финала**, TTL-tick, изоляция модуля ZomboLewd, отказ схемы до Registry |
| `test_schema.lua` | валидные/невалидные сообщения, хендшейк, отказ при несовпадении протокола, блокировка отправок после отказа, зеркалирование scene.state |

## Запуск

```sh
find 42/media -name '*.lua' -print0 | xargs -0 -n1 luac5.1 -p
for t in tests/test_*.lua; do lua5.1 "$t" || exit 1; done
python3 tools/verify_assets.py
python3 tools/ci_guards.py
```

CI (`.github/workflows/ci.yml`) делает то же самое на push/PR в v0.1-alpha.

## Предел стаб-тестов

Стаб не воспроизводит движок B42. Шлюз приёмки любого геймплейного среза — **живой прогон 2 клиента + dedicated** (SLICES.md). Тесты на стабе доказывают логику каркаса, но не заменяют живой прогон.