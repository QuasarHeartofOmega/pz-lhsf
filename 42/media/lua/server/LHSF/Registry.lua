-- LHSF (Let's have some fun) | original mod & assets: see CREDITS.md
-- SERVER ONLY. Single owner of scenes: create/get/close/finish, states, TTL.
-- Clients never mutate scenes directly; all transport goes through Commands.lua.
-- States: "active" -> "closed" (closeReason: closed | finished | ttl).
LHSF = LHSF or {}
LHSF.Registry = {}

local scenes = {}

local function nowMs()
    if LHSF.clock then return LHSF.clock() end
    if getTimestampMs then return getTimestampMs() end
    return 0
end

-- Idempotent for the same unordered pair: returns the existing live scene.
-- Refuses when gates (reach/alive/consent, defined only in Gates.lua) fail.
function LHSF.Registry.create(handleA, handleB, snapA, snapB)
    if not LHSF.Ids.isHandle(handleA) or not LHSF.Ids.isHandle(handleB) then
        return nil, "invalid handle"
    end
    if handleA == handleB then
        return nil, "actors must differ"
    end
    local key = LHSF.Ids.sceneKey(handleA, handleB)
    local existing = scenes[key]
    if existing and existing.state ~= "closed" then
        return existing, "exists"
    end
    if not LHSF.Gates.canStart(snapA, snapB, LHSF.Options.get("reachDist")) then
        return nil, "gates refused"
    end
    local scene = {
        key = key,
        actors = { handleA, handleB },
        state = "active",
        createdMs = nowMs(),
        ttlMs = LHSF.Options.get("sceneTtlMs"),
    }
    scenes[key] = scene
    return scene
end

function LHSF.Registry.get(key)
    return scenes[key]
end

local function isParticipant(scene, handle)
    return scene.actors[1] == handle or scene.actors[2] == handle
end

-- Idempotent close: absent/already-closed scene is a no-op success.
-- Only a participant may close the scene.
function LHSF.Registry.close(key, byHandle)
    local scene = scenes[key]
    if not scene or scene.state == "closed" then
        return true, "already closed"
    end
    if not isParticipant(scene, byHandle) then
        return false, "not a participant"
    end
    scene.state = "closed"
    scene.closedMs = nowMs()
    scene.closeReason = "closed"
    return true
end

-- Finale: only participants may finalize; a foreign finale is rejected.
function LHSF.Registry.finish(key, byHandle)
    local scene = scenes[key]
    if not scene then
        return false, "no such scene"
    end
    if scene.state == "closed" then
        return false, "already closed"
    end
    if not isParticipant(scene, byHandle) then
        return false, "not a participant"
    end
    scene.state = "closed"
    scene.closedMs = nowMs()
    scene.closeReason = "finished"
    return true
end

-- TTL sweep; returns keys expired by this tick. No per-frame coordinate writes.
function LHSF.Registry.tick(now)
    local expired = {}
    for key, scene in pairs(scenes) do
        if scene.state ~= "closed" and now - scene.createdMs >= scene.ttlMs then
            scene.state = "closed"
            scene.closedMs = now
            scene.closeReason = "ttl"
            expired[#expired + 1] = key
        end
    end
    return expired
end

function LHSF.Registry.reset()
    scenes = {}
end

return LHSF.Registry