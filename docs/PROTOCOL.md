# PROTOCOL — LHSF v1

Транспорт: `sendClientCommand` / `sendServerCommand`, модуль **`LHSF`** (`LHSF.Version.NET_MODULE`). Модуль `"ZomboLewd"` запрещён — коллизия команд с оригинальным модом.

## Версионирование

- `PROTOCOL = 1` — целое, повышается при любом несовместимом изменении схемы/семантики.
- `VERSION = "0.1.0-alpha"` — версия мода (должна совпадать с `42/VERSION.txt`).
- Хендшейк: клиент шлёт `hello {protocol, version}`; сервер отвечает `welcome {protocol, version, handle}` либо `refused {reason}`.
- **Отказ при несовпадении:** `protocol` клиента ≠ серверному → `refused("protocol mismatch")`, клиент блокирует дальнейшие отправки. Различие `version` при равном `protocol` допустимо (сервер возвращает свою версию в welcome).

## Сообщения (protocol v1)

| Тип | Направление | Поля | Семантика |
|---|---|---|---|
| `hello` | client→server | `protocol:number`, `version:string` | начало хендшейка |
| `welcome` | server→client | `protocol:number`, `version:string`, `handle:string` | принят; выдан серверный хендл актёра |
| `refused` | server→client | `reason:string` | отказ (схема/протокол/гейты/права) |
| `scene.request` | client→server | `target:string` (хендл) | запрос сцены; решение принимает только Registry |
| `scene.state` | server→client | `sceneKey:string`, `state:string`, `actors:table`, `ttlMs:number` | зеркало состояния сцены (обоим участникам) |
| `scene.close` | client→server | `sceneKey:string` | закрытие участником; идемпотентно |
| `scene.finish` | client→server | `sceneKey:string` | финал; только участник, чужой финал отклоняется |

## Валидация

`shared/LHSF/Schema.lua` — строгий валидатор: неизвестный тип, отсутствующее поле, неверный тип поля, лишнее поле → отказ. Валидация выполняется до любого обращения к Registry.

## Идентичность

Хендл актёра — строка `kind:serverId` (`player|zombie|npc`), выдаётся сервером. `getOnlineID()` не используется нигде (B42 coop: -1 после «replacing dead player»). Ключ сцены — каноническая неупорядоченная пара `sceneKey(a,b)`.

## Гарантии

- Сервер — единственный владелец сцены; клиентские сообщения — это запросы, не команды состояния.
- Закрытие идемпотентно; чужой финал/закрытие → `refused("not a participant")`.
- TTL: сцена закрывается серверным `tick` по истечении `sceneTtlMs` (причина `ttl`).