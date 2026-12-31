# Let's have some fun (LHSF)

> **ALPHA — каркас, геймплея ещё нет.** Серверно-авторитетная архитектура, протокол v1, поведенческие тесты. Игровые срезы — по дорожной карте ниже.

> **Оригинал и авторы** (полностью: [CREDITS.md](CREDITS.md), [NOTICE.md](NOTICE.md))
> Оригинал B41 — [LLZomboLewd](https://github.com/G-Vodan/LLZomboLewd) @ `96976e9` (2022-02-22), [wiki фреймворка](https://github.com/G-Vodan/LLZomboLewd/wiki/Project-Zombolewd-Framework).
> Programmers: Jaivodents, Lizzy the LizardQueen, QueuedResonance · Models: Flipdark95, Herr Jordel · Textures: Stan · SFX: Bullfye · Translations: Jaivodents, AsmodeusBarro.
> Git-контрибьюторы апстрима: QueuedResonance, G-Vodan, flamingono. B42-порт (RU): slava-1a, 4.0.0 ([раздача](https://www.playground.ru/project_zomboid/file/project_zomboid_seks_s_zombi_i_nps_na_russkom_dlya_versii_b42-1793288)).
> Вклад LHSF — только Lua-логика; ассеты принадлежат авторам выше. 18+.

> **НЕ включать одновременно с оригинальным ZomboLewdFramework** — оба перекрывают одни текстуры, `fileGuidTable.xml` и имена анимаций.

## Ветки

- [upstream-original](https://github.com/QuasarHeartofOmega/pz-lhsf/tree/upstream-original) — оригиналы B41/B42 как есть, без правок.
- [v0.0-alpha](https://github.com/QuasarHeartofOmega/pz-lhsf/tree/v0.0-alpha) — только ассеты, вся логика вырезана.
- **v0.1-alpha (эта, default)** — каркас новой архитектуры.

Предшественник (патч-слой u1–u10, закрыт): https://github.com/QuasarHeartofOmega/pz-zombolewd-unofficial-b42

## Что есть в каркасе

- `42/media/lua/{shared,server,client}/LHSF/` — модули с контрактами: серверный Registry (единственный владелец сцен), протокол v1 + хендшейк, чистые гейты, серверно-безопасные опции, клиентские зеркала и Credits-панель. Геймплея нет.
- `docs/` — [ARCHITECTURE](docs/ARCHITECTURE.md) (9 обязательных правил), [PROTOCOL](docs/PROTOCOL.md), [SLICES](docs/SLICES.md), [TESTING](docs/TESTING.md), [CREDITS_POLICY](docs/CREDITS_POLICY.md); справочник [AnimationConfigs B42](docs/reference/animation-configs-b42/).
- `tests/` — поведенческие тесты на стаб-движке (создание сцены, переходы состояний, отказ по дистанции, идемпотентность закрытия, отклонение чужого финала, неймспейс `zombolewd:*`). Наличие строки в файле не доказывает работоспособность.
- `tools/` — манифест ассетов и CI-guards; `.github/workflows/ci.yml` — luac5.1 + тесты + verify_assets + guards.

## Дорожная карта

S0 каркас+тесты (готово) → S1 игрок–игрок → S2 зомби → S3 одежда/внешность/персистентность → S4 перки/статы → S5 A-Life. Некро — последним или никогда. Шлюз каждого среза: живой прогон 2 клиента + dedicated.

## Статус ассетов

**B42-ассеты импортированы 2026-12-31** из архива ZomboLewd_b42 4.0.0 (slava-1a): `42/media/` — 217 ассетов с сохранением путей и имён, `fileGuidTable.xml` байт-в-байт (с BOM), `registries.lua` дословно (глобал `ZombolewdRegistries`, неймспейс `zombolewd:*` не менялся; алиас `shared/LHSF/Traits.lua` активен). Манифест: [ASSET_MANIFEST.md](ASSET_MANIFEST.md). Идентификаторы ассетов (`m_Name`/`m_AnimName`/`perform`/`pack`/GUID/`zombolewd:*`) не переименовываются.

## Запуск проверок

```sh
find 42/media -name '*.lua' -print0 | xargs -0 -n1 luac5.1 -p
for t in tests/test_*.lua; do lua5.1 "$t"; done
python3 tools/verify_assets.py
python3 tools/ci_guards.py
```