-- LHSF (Let's have some fun) | original mod & assets: see CREDITS.md
-- CLIENT ONLY (S06). Scene rendering from the server Mirror only.
--  * R2: the mirror is kept as a LOCAL COPY; only the OWN actor is written.
--    Other participants are never resolved to an actor object at all.
--  * R4 (lessons 2/5): no per-frame coordinate writes. Placement geometry is
--    server-owned (origin/slots, computed in S09); the renderer records the
--    intent read-only and writes no coordinates, so the stub counter stays 0.
--  * ENGINE_API §5 / R8: the engine drops a solo animation after ~35 ms (2 stub
--    ticks). ONE lease is renewed every tick; renewal delegates to LHSF.Lease
--    (S12) once it exists, otherwise to the single effect port below.
--  * R13: B42_API grounds no animation/coordinate setter yet, so the effect port
--    stays unbound in production (no Java method is invented) and is bound to
--    the stub in tests. The only engine call here is the verified client tick
--    hook Events.OnPlayerUpdate.Add (B42_API §6, T1+T3).
LHSF = LHSF or {}
LHSF.Renderer = {
    mirrors = {},    -- sceneKey -> local copy of the server mirror
    leases = {},     -- sceneKey -> {handle, animId, ticks, renewedMs}
    placement = {},  -- sceneKey -> {origin, slot} server intent, read-only
    effects = nil,   -- single effect port {anim(actor, animId)}; nil = unbound
}

local Renderer = LHSF.Renderer

-- SCENE_MODEL §2 machine; only staging/running hold an animation lease.
local STATES = {
    proposed = true, accepted = true, staging = true,
    running = true, closing = true, closed = true,
}
local HELD = { staging = true, running = true }

local function nowMs()
    if LHSF.clock then return LHSF.clock() end
    if getTimestampMs then return getTimestampMs() end
    return 0
end

local function ownHandle()
    return LHSF.Net and LHSF.Net.handle or nil
end

-- SP/coop-host keep the server scene in the same process (precedent:
-- client/Net.localHandle). A dedicated client has no Registry: no anim id.
local function sceneOf(key)
    local R = LHSF.Registry
    if R and R.get then return R.get(key) end
    return nil
end

local function participates(mirror, handle)
    if handle == nil then return false end
    for _, h in ipairs(mirror.actors) do
        if h == handle then return true end
    end
    return mirror.actors[handle] ~= nil
end

function Renderer.isOwnActor(handle)
    return handle ~= nil and LHSF.Net ~= nil and LHSF.Net.handle == handle
end

function Renderer.localActor()
    if type(getPlayer) ~= "function" then return nil end
    return getPlayer()
end

function Renderer.reset()
    Renderer.mirrors = {}
    Renderer.leases = {}
    Renderer.placement = {}
end

-- Canonical Mirror (PROTOCOL §3): validate, then keep a local copy of the
-- server state. The server table is never retained nor mutated (R2).
function Renderer.onMirror(mirror)
    if type(mirror) ~= "table" then return false, "mirror must be a table" end
    local msg = {
        type = "mirror", sceneKey = mirror.sceneKey, state = mirror.state,
        actors = mirror.actors, ttlMs = mirror.ttlMs,
    }
    local ok, err = LHSF.Schema.validate(msg)
    if not ok then return false, err end
    if not STATES[msg.state] then
        return false, "unknown scene state: " .. tostring(msg.state)
    end
    local copy = { sceneKey = msg.sceneKey, state = msg.state, ttlMs = msg.ttlMs, actors = {} }
    for k, v in pairs(msg.actors) do copy.actors[k] = v end
    Renderer.mirrors[copy.sceneKey] = copy
    Renderer.syncLease(copy)
    return true
end

-- The lease follows the mirrored state: held in staging/running, dropped else.
function Renderer.syncLease(mirror)
    local key = mirror.sceneKey
    local own = ownHandle()
    if not HELD[mirror.state] or not participates(mirror, own) then
        Renderer.leases[key] = nil
        Renderer.placement[key] = nil
        return nil
    end
    local lease = Renderer.leases[key]
    if not lease then
        lease = { handle = own, ticks = 0 }
        Renderer.leases[key] = lease
    end
    local scene = sceneOf(key)
    if scene and scene.animId then lease.animId = scene.animId end
    lease.renewedMs = nowMs()
    if mirror.state == "staging" and scene then
        -- Server geometry only (S09 owns origin/slots); slotOf from scene.slots
        -- (lesson u10). Recorded, never written to the actor here (R4).
        Renderer.placement[key] = { origin = scene.origin, slot = scene.slots and scene.slots[own] }
    end
    return lease
end

-- One renewal per tick (R8): LHSF.Lease (S12) owns the body once it exists.
function Renderer.renewLease(key, actor)
    local lease = Renderer.leases[key]
    if not lease or actor == nil then return false end
    lease.ticks = lease.ticks + 1
    lease.renewedMs = nowMs()
    if LHSF.Lease and LHSF.Lease.renew then
        return LHSF.Lease.renew(key, lease.handle) and true or false
    end
    local fx = Renderer.effects
    if fx and fx.anim and lease.animId then
        fx.anim(actor, lease.animId)
        return true
    end
    return false
end

-- Writes ONLY the own actor: the handle must be ours AND the object must be the
-- local player. A foreign actor is refused before any effect runs (R2).
function Renderer.applyOwnActor(mirror, actor, handle)
    if type(mirror) ~= "table" or actor == nil then return false, "mirror and actor required" end
    local own = handle or ownHandle()
    if not Renderer.isOwnActor(own) then return false, "not own actor" end
    if actor ~= Renderer.localActor() then return false, "not the local player" end
    if not participates(mirror, own) then return false, "not a participant" end
    if not HELD[mirror.state] then return false, "state holds no lease" end
    if not Renderer.leases[mirror.sceneKey] then return false, "no lease" end
    return Renderer.renewLease(mirror.sceneKey, actor)
end

-- Per-tick entry. No coordinate write exists anywhere in this path (R4).
function Renderer.render()
    local own = ownHandle()
    local actor = Renderer.localActor()
    local renewed = 0
    if own == nil or actor == nil then return renewed end
    for key, mirror in pairs(Renderer.mirrors) do
        if mirror.state == "closed" then
            Renderer.leases[key] = nil
            Renderer.placement[key] = nil
        elseif participates(mirror, own) then
            Renderer.syncLease(mirror)
            if Renderer.applyOwnActor(mirror, actor, own) then renewed = renewed + 1 end
        end
    end
    return renewed
end

-- Legacy facade (pre-S06 wire "scene.state"): canonical mirrors go through
-- onMirror; the legacy shape is stored verbatim so old callers keep working.
function Renderer.applySceneState(state)
    if type(state) ~= "table" or type(state.sceneKey) ~= "string" then return false end
    if STATES[state.state] then return Renderer.onMirror(state) end
    Renderer.mirrors[state.sceneKey] = state
    return true
end

if Events and Events.OnPlayerUpdate and Events.OnPlayerUpdate.Add then
    Events.OnPlayerUpdate.Add(Renderer.render)
end

return Renderer
