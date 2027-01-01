-- LHSF (Let's have some fun) | original mod & assets: see CREDITS.md
-- SHARED core (PATCH_HISTORY lesson u9): all command/scene logic lives here so it
-- is visible in SP; Net is transport only. Identity is the server handle (R3);
-- client coords/id are never trusted (PROTOCOL §4). Handlers are pure: they
-- RETURN response lists {target, command, args}; the transport sends them.
LHSF = LHSF or {}
LHSF.Commands = {}

local C = LHSF.Commands

-- ---- server-issued handles (legacy facade kept for the Registry transport) ----
local playerHandles = {}
local playerByHandle = {}
local nextServerId = 0
C.snapshots = {}

-- Deliberately NOT getOnlineID(): B42 coop "replacing dead player" yields -1.
function C.handleForPlayer(player)
    if not playerHandles[player] then
        nextServerId = nextServerId + 1
        local handle = LHSF.Ids.actorHandle("player", nextServerId)
        playerHandles[player] = handle
        playerByHandle[handle] = player
    end
    return playerHandles[player]
end

function C.registerSnapshot(handle, snap) C.snapshots[handle] = snap end

function C.snapshotOf(player)
    return {
        x = player.x == nil and 0 or player.x,
        y = player.y == nil and 0 or player.y,
        z = player.z == nil and 0 or player.z,
        alive = player.alive ~= false,
        consent = player.consent == true,
    }
end

local function resp(target, command, args)
    return { target = target, command = command, args = args }
end
local function refuseResp(player, reason) return resp(player, "refused", { reason = reason }) end
local function declineResp(player, reason) return resp(player, "decline", { reason = reason }) end

local function mirrorArgs(key)
    local s = LHSF.Registry.get(key)
    if not s then return nil end
    return {
        sceneKey = s.key, state = s.state, actors = s.participants,
        ttlMs = s.deadlines[s.state] or 0,
    }
end

-- Legacy wire facade (hello/scene.request/scene.close/scene.finish), preserved
-- behaviorally for the Registry transport; consolidated onto this shared core.
function C.legacyHandle(msg, player)
    local command = msg.type
    local handle = C.handleForPlayer(player)
    if command == "hello" then
        if msg.protocol ~= LHSF.Version.PROTOCOL then
            return { declineResp(player, "version_mismatch") }
        end
        return { resp(player, "welcome", {
            protocol = LHSF.Version.PROTOCOL,
            version = LHSF.Version.VERSION,
            handle = handle,
        }) }
    elseif command == "scene.request" then
        local snapB = C.snapshots[msg.target]
        if not snapB then return { refuseResp(player, "unknown target") } end
        local scene, why = LHSF.Registry.create(handle, msg.target, C.snapshotOf(player), snapB)
        if not scene then return { refuseResp(player, why) } end
        local stateMsg = {
            sceneKey = scene.key, state = scene.state,
            actors = scene.actors, ttlMs = scene.ttlMs,
        }
        local out = { resp(player, "scene.state", stateMsg) }
        local other = playerByHandle[msg.target]
        if other then out[#out + 1] = resp(other, "scene.state", stateMsg) end
        return out
    elseif command == "scene.close" then
        local closed, why = LHSF.Registry.close(msg.sceneKey, handle)
        if not closed then return { refuseResp(player, why) } end
        return {}
    elseif command == "scene.finish" then
        local finished, why = LHSF.Registry.finish(msg.sceneKey, handle)
        if not finished then return { refuseResp(player, why) } end
        return {}
    end
    return { refuseResp(player, "unknown message type: " .. tostring(command)) }
end

-- Canonical PROTOCOL §3 core (9 messages). ctx = {handle, actor, snapshot(h)}.
-- Server-authoritative: origin/slots come from server data, never the client.
function C.handle(msg, ctx)
    local ok, err = LHSF.Schema.validate(msg)
    if not ok then return { declineResp(nil, err) } end
    local t = msg.type
    local R = LHSF.Registry
    if t == "hello" then
        if msg.protocol ~= LHSF.Version.PROTOCOL_VERSION then
            return { declineResp(nil, "version_mismatch") }
        end
        return { resp(nil, "welcome", {
            protocol = LHSF.Version.PROTOCOL_VERSION,
            version = LHSF.Version.VERSION, handle = ctx.handle,
        }) }
    elseif t == "propose" then
        local snapB = ctx.snapshot(msg.target)
        if not snapB then return { declineResp(nil, "unknown target") } end
        local scene, why = R.create(ctx.handle, msg.target, C.snapshotOf(ctx.actor), snapB)
        if not scene then return { declineResp(nil, why) } end
        return { resp(nil, "mirror", mirrorArgs(scene.key)) }
    elseif t == "consent" then
        if msg.accept then
            local ok2, why = R.transition(msg.sceneKey, "accepted", ctx.handle)
            if not ok2 then return { declineResp(nil, why) } end
        else
            R.close(msg.sceneKey, ctx.handle, "declined")
        end
    elseif t == "ready" then
        local ok2, why = R.transition(msg.sceneKey, "staging", ctx.handle)
        if not ok2 then return { declineResp(nil, why) } end
    elseif t == "go" then
        local ok2, why = R.transition(msg.sceneKey, "running", ctx.handle)
        if not ok2 then return { declineResp(nil, why) } end
    elseif t == "finish" then
        local ok2, why = R.finish(msg.sceneKey, ctx.handle)
        if not ok2 then return { declineResp(nil, why) } end
    elseif t == "abort" then
        local ok2, why = R.close(msg.sceneKey, ctx.handle, "abort")
        if not ok2 then return { declineResp(nil, why) } end
    elseif t == "decline" then
        return {}
    elseif t == "mirror" then
        return { declineResp(nil, "mirror is server-only") }
    end
    local m = mirrorArgs(msg.sceneKey)
    if m then return { resp(nil, "mirror", m) } end
    return {}
end

function C.reset()
    playerHandles = {}
    playerByHandle = {}
    nextServerId = 0
    C.snapshots = {}
end

return C
