# Let's have some fun (LHSF)

> **v0.0-alpha — ТОЛЬКО АССЕТЫ, играть нечем. Рабочая ветка [v0.1-alpha](https://github.com/QuasarHeartofOmega/pz-lhsf/tree/v0.1-alpha).**

> **Оригинал и авторы** (полностью: [CREDITS.md](CREDITS.md), [NOTICE.md](NOTICE.md))
> Оригинал B41 — [LLZomboLewd](https://github.com/G-Vodan/LLZomboLewd) @ `96976e9` (2022-02-22), [wiki фреймворка](https://github.com/G-Vodan/LLZomboLewd/wiki/Project-Zombolewd-Framework).
> Programmers: Jaivodents, Lizzy the LizardQueen, QueuedResonance · Models: Flipdark95, Herr Jordel · Textures: Stan · SFX: Bullfye · Translations: Jaivodents, AsmodeusBarro.
> Git-контрибьюторы апстрима: QueuedResonance, G-Vodan, flamingono. B42-порт (RU): slava-1a, 4.0.0 ([раздача](https://www.playground.ru/project_zomboid/file/project_zomboid_seks_s_zombi_i_nps_na_russkom_dlya_versii_b42-1793288)).
> Вклад LHSF — только Lua-логика; ассеты принадлежат авторам выше. 18+.

> **НЕ включать одновременно с оригинальным ZomboLewdFramework** — оба перекрывают одни текстуры, `fileGuidTable.xml` и имена анимаций.

## Что в ветке

- `42/` — корень мода (`mod.info`, `Credits.txt`, `poster.png`). **B42-ассеты не импортированы**: [42/ASSETS_MISSING.md](42/ASSETS_MISSING.md). B41-ассеты вместо B42 не подставляются.
- `legacy-b41/` — ассеты B41 (AnimSets, anims_X, scripts, sound, texturepacks, ui) справочно, вне paths мода. Без Lua-логики.
- `ASSET_MANIFEST.md` + `tools/asset_manifest.json` — путь, размер, sha256, источник, категория каждого ассета.
- `tools/gen_manifest.py` — генератор; `tools/verify_assets.py` — проверка (exit 1 при расхождении).
- `.github/workflows/assets.yml` — CI: verify_assets + guards (никакой Lua-логики в `42/media/lua`; sha256 `fileGuidTable.xml`; неизменность `m_Name`/`m_AnimName` в AnimSets).

## Ссылки

- Оригиналы как есть: [upstream-original](https://github.com/QuasarHeartofOmega/pz-lhsf/tree/upstream-original) (B41: [G-Vodan/LLZomboLewd](https://github.com/G-Vodan/LLZomboLewd), B42: [slava-1a 4.0.0](https://www.playground.ru/project_zomboid/file/project_zomboid_seks_s_zombi_i_nps_na_russkom_dlya_versii_b42-1793288))
- Рабочая ветка (каркас архитектуры): [v0.1-alpha](https://github.com/QuasarHeartofOmega/pz-lhsf/tree/v0.1-alpha)
- Закрытый патч-слой u1–u10: https://github.com/QuasarHeartofOmega/pz-zombolewd-unofficial-b42

## Идентификаторы ассетов

Не переименовываются: `m_Name`/`m_StringValue` в AnimSets, `m_AnimName`, id анимаций и строки `perform`, `pack=ZomboLewdTiles`, GUID в `fileGuidTable.xml`, неймспейс `zombolewd:*`, пути текстур, имена предметов/трейтов и звуков. Это совместимость с ассетами и сейвами, не претензия на авторство (см. NOTICE.md).