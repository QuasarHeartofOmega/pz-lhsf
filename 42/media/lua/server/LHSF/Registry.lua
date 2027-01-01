-- LHSF (Let's have some fun) | original mod & assets: see CREDITS.md
-- SERVER ONLY. Single owner of scenes and actor handles (SCENE_MODEL §1–§4).
-- Identity is the server handle, never getOnlineID() (ENGINE_API §2, R3).
-- Clients never mutate the registry; transport goes through Commands.lua (R2).
-- Canonical machine: proposed→accepted→staging→running→closing→closed.
LHSF = LHSF or {}
LHSF.Registry = {}

local scenes = {}
local handles = {}   -- handle -> {actor, onlineId, handle}
local byActor = {}   -- actor object -> handle; reconnect keeps the handle
local nextHandleId = 0

-- PLAN.md deadlines: propose 30000 ms, staging 60000 ms, closing 5000 ms.
local DEADLINES = { proposed = 30000, staging = 60000, closing = 5000 }

local ALLOWED = {
    proposed = { accepted = true, closing = true },
    accepted = { staging = true, closing = true },
    staging  = { running = true, closing = true },
    running  = { closing = true },
    closing  = { closed = true },
    closed   = {},
}

local function nowMs()
    if LHSF.clock then return LHSF.clock() end
    if getTimestampMs then return getTimestampMs() end
    return 0
end

-- Server-issued monotonic handle, NOT onlineId (R3). Same actor object keeps
-- its handle across reconnect; only the recorded onlineId is refreshed.
function LHSF.Registry.issueHandle(actor, onlineId, kind)
    if actor == nil then return nil, "actor required" end
    local existing = byActor[actor]
    if existing then
        handles[existing].onlineId = onlineId
        return existing
    end
    nextHandleId = nextHandleId + 1
    local handle = LHSF.Ids.actorHandle(kind or "player", nextHandleId)
    handles[handle] = { actor = actor, onlineId = onlineId, handle = handle }
    byActor[actor] = handle
    return handle
end

function LHSF.Registry.handleOf(actor) return byActor[actor] end

function LHSF.Registry.actorOf(handle)
    local rec = handles[handle]
    return rec and rec.actor or nil
end

function LHSF.Registry.onlineIdOf(handle)
    local rec = handles[handle]
    return rec and rec.onlineId or nil
end

local function isParticipant(scene, handle)
    for _, h in ipairs(scene.participants) do
        if h == handle then return true end
    end
    return false
end

local function setState(scene, state)
    scene.state = state
    scene.stateSinceMs = nowMs()
end

-- Canonical create: opts {participants, key?, origin?, animId?, slots?}.
-- Server owns origin/slots (R4); slotOf reads scene.slots, not list order (u10).
local function createScene(opts)
    local parts = opts.participants
    if type(parts) ~= "table" or #parts < 2 then return nil, "need >=2 participants" end
    local seen = {}
    for _, h in ipairs(parts) do
        if not LHSF.Ids.isHandle(h) then return nil, "invalid handle" end
        if seen[h] then return nil, "actors must differ" end
        seen[h] = true
    end
    local key = opts.key
    if key == nil then
        if #parts ~= 2 then return nil, "key required for non-pair scene" end
        key = LHSF.Ids.sceneKey(parts[1], parts[2])
    end
    local existing = scenes[key]
    if existing and existing.state ~= "closed" then return existing, "exists" end
    local slots = opts.slots
    if slots == nil then
        slots = {}
        for i, h in ipairs(parts) do slots[h] = i - 1 end
    end
    local participants = {}
    for i, h in ipairs(parts) do participants[i] = h end
    local scene = {
        key = key,
        participants = participants,
        state = "proposed",
        origin = opts.origin,
        animId = opts.animId,
        slots = slots,
        deadlines = {
            proposed = DEADLINES.proposed,
            staging = DEADLINES.staging,
            closing = DEADLINES.closing,
        },
        finished = {},
        createdMs = nowMs(),
        stateSinceMs = nowMs(),
    }
    scenes[key] = scene
    return scene
end

-- Canonical create takes an opts table. The pair form (handleA, handleB,
-- snapA, snapB) is the legacy transport facade kept for Commands.lua until
-- the S05 consolidation; it gates reach/alive/consent and maps to the core.
function LHSF.Registry.create(a, b, snapA, snapB)
    if type(a) == "table" then return createScene(a) end
    if not LHSF.Ids.isHandle(a) or not LHSF.Ids.isHandle(b) then
        return nil, "invalid handle"
    end
    if a == b then return nil, "actors must differ" end
    local key = LHSF.Ids.sceneKey(a, b)
    local existing = scenes[key]
    if existing and existing.state ~= "closed" then return existing, "exists" end
    if not LHSF.Gates.canStart(snapA, snapB, LHSF.Options.get("reachDist")) then
        return nil, "gates refused"
    end
    local scene = createScene({
        participants = { a, b },
        origin = snapA and { x = snapA.x, y = snapA.y, z = snapA.z } or nil,
    })
    if scene then
        scene.actors = scene.participants
        scene.ttlMs = scene.deadlines.proposed
    end
    return scene
end

function LHSF.Registry.get(key) return scenes[key] end

-- Server-side state change; validates the transition and the actor handle.
function LHSF.Registry.transition(key, to, byHandle)
    local scene = scenes[key]
    if not scene then return false, "no such scene" end
    if byHandle ~= nil and not isParticipant(scene, byHandle) then
        return false, "not a participant"
    end
    local allowed = ALLOWED[scene.state]
    if not allowed or not allowed[to] then return false, "invalid transition" end
    setState(scene, to)
    return true
end

-- Immediate closing→closed; used by close/finish/death/disconnect/deadline.
local function forceClose(scene, reason)
    if scene.state == "closed" then return end
    if scene.state ~= "closing" then setState(scene, "closing") end
    setState(scene, "closed")
    scene.closedMs = nowMs()
    scene.closeReason = reason
end

-- Idempotent close: absent/already-closed scene is a no-op success.
-- Only a participant may close a live scene.
function LHSF.Registry.close(key, byHandle, reason)
    local scene = scenes[key]
    if not scene or scene.state == "closed" then return true, "already closed" end
    if not isParticipant(scene, byHandle) then return false, "not a participant" end
    forceClose(scene, reason or "closed")
    return true
end

-- Natural finale: authorized by participant handle, only while running, and
-- only after BOTH halves finish (SCENE_MODEL §4). Repeat on closed is no-op.
function LHSF.Registry.finish(key, byHandle)
    local scene = scenes[key]
    if not scene then return false, "no such scene" end
    if scene.state == "closed" then return true, "already closed" end
    if not isParticipant(scene, byHandle) then return false, "not a participant" end
    if scene.state ~= "running" then return false, "not running" end
    scene.finished[byHandle] = true
    for _, h in ipairs(scene.participants) do
        if not scene.finished[h] then return true, "half" end
    end
    forceClose(scene, "finished")
    return true, "finished"
end

local function extinguish(handle, reason)
    local closed = {}
    for key, scene in pairs(scenes) do
        if scene.state ~= "closed" and isParticipant(scene, handle) then
            forceClose(scene, reason)
            closed[#closed + 1] = key
        end
    end
    return closed
end

-- Death/disconnect extinguish the scene immediately (same tick), no waiting
-- for the second half (SCENE_MODEL §3/§4).
function LHSF.Registry.onDeath(handle) return extinguish(handle, "death") end
function LHSF.Registry.onDisconnect(handle) return extinguish(handle, "disconnect") end

-- slotOf comes from scene.slots (lesson u10), never from list remainder.
function LHSF.Registry.slotOf(scene, handle)
    if type(scene) == "string" then scene = scenes[scene] end
    if not scene then return nil end
    return scene.slots[handle]
end

-- Deadline sweep; returns keys expired this tick. No per-frame coord writes.
function LHSF.Registry.tick(now)
    local expired = {}
    for key, scene in pairs(scenes) do
        local dl = DEADLINES[scene.state]
        if dl and now - scene.stateSinceMs >= dl then
            forceClose(scene, "ttl")
            expired[#expired + 1] = key
        end
    end
    return expired
end

function LHSF.Registry.reset()
    scenes = {}
    handles = {}
    byActor = {}
    nextHandleId = 0
end
