-- LHSF (Let's have some fun) | original mod & assets: see CREDITS.md
-- SERVER ONLY. Transport: receive client commands -> validate -> call Registry.
-- No scene decisions here; Registry is the single owner. Module is NET_MODULE
-- ("LHSF"), never "ZomboLewd" (command collision with the original mod).
LHSF = LHSF or {}
LHSF.Commands = {}

local playerHandles = {}
local playerByHandle = {}
local nextServerId = 0

LHSF.Commands.snapshots = {}

-- Server-issued handle per player object. Deliberately NOT getOnlineID():
-- B42 coop "replacing dead player" yields -1. Real engine binding lands in S1.
function LHSF.Commands.handleForPlayer(player)
    if not playerHandles[player] then
        nextServerId = nextServerId + 1
        local handle = LHSF.Ids.actorHandle("player", nextServerId)
        playerHandles[player] = handle
        playerByHandle[handle] = player
    end
    return playerHandles[player]
end

-- Adapter stub: snapshot fields only, fed by the engine adapter in later slices.
function LHSF.Commands.registerSnapshot(handle, snap)
    LHSF.Commands.snapshots[handle] = snap
end

local function snapshotOf(player)
    return {
        x = player.x or 0,
        y = player.y or 0,
        z = player.z or 0,
        alive = player.alive ~= false,
        consent = player.consent == true,
    }
end

local function refuse(player, reason)
    sendServerCommand(player, LHSF.Version.NET_MODULE, "refused", { reason = reason })
end

function LHSF.Commands.onClientCommand(module, command, player, args)
    if module ~= LHSF.Version.NET_MODULE then return end
    local msg = args or {}
    msg.type = command
    local ok, err = LHSF.Schema.validate(msg)
    if not ok then
        refuse(player, err)
        return
    end
    local handle = LHSF.Commands.handleForPlayer(player)

    if command == "hello" then
        if msg.protocol ~= LHSF.Version.PROTOCOL then
            refuse(player, "protocol mismatch")
            return
        end
        sendServerCommand(player, LHSF.Version.NET_MODULE, "welcome", {
            protocol = LHSF.Version.PROTOCOL,
            version = LHSF.Version.VERSION,
            handle = handle,
        })
    elseif command == "scene.request" then
        local snapB = LHSF.Commands.snapshots[msg.target]
        if not snapB then
            refuse(player, "unknown target")
            return
        end
        local scene, why = LHSF.Registry.create(handle, msg.target, snapshotOf(player), snapB)
        if not scene then
            refuse(player, why)
            return
        end
        local stateMsg = {
            sceneKey = scene.key,
            state = scene.state,
            actors = scene.actors,
            ttlMs = scene.ttlMs,
        }
        sendServerCommand(player, LHSF.Version.NET_MODULE, "scene.state", stateMsg)
        local other = playerByHandle[msg.target]
        if other then
            sendServerCommand(other, LHSF.Version.NET_MODULE, "scene.state", stateMsg)
        end
    elseif command == "scene.close" then
        local closed, why = LHSF.Registry.close(msg.sceneKey, handle)
        if not closed then refuse(player, why) end
    elseif command == "scene.finish" then
        local finished, why = LHSF.Registry.finish(msg.sceneKey, handle)
        if not finished then refuse(player, why) end
    end
end

function LHSF.Commands.reset()
    playerHandles = {}
    playerByHandle = {}
    nextServerId = 0
    LHSF.Commands.snapshots = {}
end

if Events and Events.OnClientCommand then
    Events.OnClientCommand.Add(LHSF.Commands.onClientCommand)
end

return LHSF.Commands