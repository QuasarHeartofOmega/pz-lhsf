-- LHSF (Let's have some fun) | original mod & assets: see CREDITS.md
-- SERVER transport only (lesson u9): receive client commands -> validate ->
-- shared Commands core -> send responses. No scene decisions here. Module is
-- NET_MODULE ("LHSF"), never "ZomboLewd". SP runs the core directly (client/Net).
LHSF = LHSF or {}
if not LHSF.Commands then
    dofile("42/media/lua/shared/LHSF/Commands.lua")
end
LHSF.ServerNet = {}

local SN = LHSF.ServerNet
local C = LHSF.Commands

local LEGACY = { hello = true, ["scene.request"] = true, ["scene.close"] = true, ["scene.finish"] = true }

-- Unicast to a player; nil player broadcasts (B42_API §5 broadcast form).
function SN.send(player, command, args)
    if player then
        sendServerCommand(player, LHSF.Version.NET_MODULE, command, args)
    else
        sendServerCommand(LHSF.Version.NET_MODULE, command, args)
    end
end

-- Version handshake: mismatch -> Decline(version_mismatch), nothing accepted.
function SN.onHello(player, msg)
    local m = { type = "hello", protocol = msg.protocol, version = msg.version }
    return C.legacyHandle(m, player)
end
SN.handshake = SN.onHello

-- Broadcast a scene mirror to clients (clients write only their own actor, R2).
function SN.mirror(scene)
    if not scene then return end
    SN.send(nil, "mirror", {
        sceneKey = scene.key, state = scene.state,
        actors = scene.participants, ttlMs = scene.deadlines[scene.state] or 0,
    })
end

local function ctxFor(player)
    local handle = LHSF.Registry.issueHandle(player, player.onlineId, "player")
    return {
        handle = handle, actor = player,
        snapshot = function(h) return C.snapshots[h] end,
    }
end

-- Single OnClientCommand receiver: validate, route to the core, send responses.
function SN.dispatch(module, command, player, args)
    if module ~= LHSF.Version.NET_MODULE then return end
    local msg = args or {}
    msg.type = command
    local ok, err = LHSF.Schema.validate(msg)
    if not ok then
        sendServerCommand(player, LHSF.Version.NET_MODULE, "decline", { reason = err })
        return
    end
    local responses
    if LEGACY[command] then
        responses = C.legacyHandle(msg, player)
    else
        responses = C.handle(msg, ctxFor(player))
    end
    for _, r in ipairs(responses or {}) do
        sendServerCommand(r.target or player, LHSF.Version.NET_MODULE, r.command, r.args)
    end
end

function SN.reset()
    C.reset()
end

return SN
