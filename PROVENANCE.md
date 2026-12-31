# PROVENANCE — происхождение файлов ветки upstream-original

## B41 — LLZomboLewd (ZomboLewd)

- Источник: https://github.com/G-Vodan/LLZomboLewd
- Коммит: `96976e9` (полный: `96976e957136576140cdd07de3d0e4deffe784a5`), 2022-02-22, «Merge pull request #6 from G-Vodan/development».
- Git-контрибьюторы апстрима: QueuedResonance, G-Vodan, flamingono.
- Wiki фреймворка: https://github.com/G-Vodan/LLZomboLewd/wiki/Project-Zombolewd-Framework
- Лицензия: отсутствует (license: null на GitHub; файла лицензии в дереве нет).
- Импорт: всё содержимое репозитория на указанном коммите (README.md, ZomboLewd.svg, ZomboLewd/, WMakeUp/, ZomboLewdDefeat/, _Mod_Template_For_ZomboLewd/) скопировано в `b41/` **без правок**.

## B42 — ZomboLewd_b42 4.0.0 (RU-порт)

- Автор: slava-1a
- Версия: 4.0.0; id мода: `ZomboLewdFramework`; versionMin: `42.23.0`.
- Источник: https://www.playground.ru/project_zomboid/file/project_zomboid_seks_s_zombi_i_nps_na_russkom_dlya_versii_b42-1793288
- Основан на ZomboLewd (b41) и ZomboWin (b41).
- Статус: **импортирован 2026-12-31** из архива `b42/ZomboLewd_b42_4.0.0.zip`, загруженного владельцем репозитория в ветку upstream-original (коммит `eb28d7e`).
- sha256 архива: `f922b754c15d7ef94de6263067becdcc6a5a11134d11451a91ff18e1f25f231c` (491 запись, CRC-проверка пройдена).
- Раскладка импорта **без правок**: `b42/42/` (mod.info, Credits.txt, poster.png, media/ — 297 файлов), `b42/common/` (AnimLog.txt), `b42/media/` (legacy b41-раскладка внутри архива — 128 файлов). Байт-в-байт сверка: 429/429.
- Особенности: `42/media/registries.lua` вызывает движковые API (`CharacterTrait.register`, `ItemBodyLocation.register`, `ItemTag.register`) и пишет неймспейс `zombolewd:*` в персонажа — файл сохранён дословно, переименования запрещены (потеря трейтов у старых сейвов). `42/media/fileGuidTable.xml` содержит BOM — сохранён байт-в-байт.

## Патч-слой u1–u10 (закрыт)

- Репозиторий: https://github.com/QuasarHeartofOmega/pz-zombolewd-unofficial-b42
- Статус: закрыт. Причина: отсутствие единого владельца сцены, три независимые Lua-машины (client/server/shared), 7 механизмов удержания тела, 232 pcall, 49 isClient/isServer, фиксы пинг-понгом. Замена — LHSF (этот репозиторий), самостоятельный мод с новым id и логикой с нуля.

## Лицензии

Ни одна версия апстрима не содержит файла лицензии. Ассеты принадлежат авторам из CREDITS.md.