-- LHSF (Let's have some fun) | original mod & assets: see CREDITS.md
-- Pure identity helpers. Identity is a server-issued handle, NEVER getOnlineID():
-- in B42 coop after "replacing dead player" getOnlineID() == -1 (proven by logs).
LHSF = LHSF or {}
LHSF.Ids = {}

-- Immutable asset identifiers (R7): the zombolewd:* namespace is written into
-- characters/saves and must never be renamed. Network module is LHSF (ASSET_IDS §2).
LHSF.Ids.NET_MODULE = "LHSF"
LHSF.Ids.ASSET_NAMESPACE = "zombolewd"

local HANDLE_PATTERN = "^[a-z]+:%d+$"

local function assertHandle(h)
    if type(h) ~= "string" or not h:match(HANDLE_PATTERN) then
        error("invalid actor handle: " .. tostring(h), 3)
    end
end

-- Canonical key for an unordered pair of distinct actor handles.
function LHSF.Ids.sceneKey(a, b)
    assertHandle(a)
    assertHandle(b)
    if a == b then
        error("sceneKey: actors must differ", 2)
    end
    if a > b then a, b = b, a end
    return a .. "|" .. b
end

-- Server-issued handle. kind: "player"|"zombie"|"npc"; serverId: server-assigned integer.
function LHSF.Ids.actorHandle(kind, serverId)
    if kind ~= "player" and kind ~= "zombie" and kind ~= "npc" then
        error("invalid actor kind: " .. tostring(kind), 2)
    end
    if type(serverId) ~= "number" or serverId < 0 or serverId % 1 ~= 0 then
        error("invalid server id: " .. tostring(serverId), 2)
    end
    return string.format("%s:%d", kind, serverId)
end

function LHSF.Ids.isHandle(h)
    return type(h) == "string" and h:match(HANDLE_PATTERN) ~= nil
end

return LHSF.Ids