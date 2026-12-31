# B42-ассеты не импортированы

B42-ассеты не импортированы: в патч-репозитории их нет (вычищены из истории при пересоздании 2026-12-29). Нужен архив установки ZomboLewd_b42 4.0.0 (slava-1a). Загрузите incoming/ZomboLewd_b42_4.0.0.zip в ветку upstream-original через веб-интерфейс GitHub и перезапустите промпт.

## Состояние этой ветки (v0.0-alpha)

- `42/media` пуст: B41-ассеты НЕ подставляются вместо B42.
- Ассеты B41 (AnimSets, anims_X, scripts, sound, texturepacks, ui из ZomboLewd/media) лежат ТОЛЬКО в `legacy-b41/` в корне репозитория — справочно, вне paths мода. Lua-логика B41 не переносилась (остаётся в ветке upstream-original).
- `42/poster.png` — из b41/ZomboLewd/poster.png (единственный разрешённый fallback).
- Манифест: `tools/asset_manifest.json` (источник `b41-upstream`), проверка `python3 tools/verify_assets.py`.

## После дозагрузки архива

Повторный запуск продолжает с места остановки: распаковка в `b42/` ветки upstream-original (тег `upstream-b42-4.0.0`), перенос ассетов в `42/media/**` с сохранением путей и имён (fileGuidTable.xml — байт-в-байт), AnimationConfigs — в `docs/reference/animation-configs-b42/`, перегенерация манифеста (источник `b42-4.0.0`).