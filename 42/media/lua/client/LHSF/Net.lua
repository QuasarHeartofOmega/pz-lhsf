-- LHSF (Let's have some fun) | original mod & assets: see CREDITS.md
-- CLIENT transport only: send/receive + version handshake. Refuses on protocol
-- mismatch; after refusal no further commands are sent. Module is NET_MODULE
-- ("LHSF"). SP/coop-host run the shared core directly (lesson u9, ENGINE_API §1):
-- client commands never execute in SP, so the core is called server-side here.
LHSF = LHSF or {}
LHSF.Net = {
    refused = false,
    welcomed = false,
    handle = nil,
    lastState = nil,
    refuseReason = nil,
}

local Net = LHSF.Net

-- SP/coop-host: call the shared core directly, apply responses locally (no wire).
function Net.localHandle(msg)
    local player = getPlayer()
    local handle = LHSF.Registry.issueHandle(player, player and player.onlineId, "player")
    local ctx = {
        handle = handle, actor = player,
        snapshot = function(h) return LHSF.Commands.snapshots[h] end,
    }
    local responses = LHSF.Commands.handle(msg, ctx)
    for _, r in ipairs(responses or {}) do
        Net.onServerCommand(LHSF.Version.NET_MODULE, r.command, r.args)
    end
    return true
end

function Net.send(command, args)
    if Net.refused then
        return false, "refused"
    end
    local msg = args or {}
    msg.type = command
    local ok, err = LHSF.Schema.validate(msg)
    if not ok then
        return false, err
    end
    if isServer() and isClient() then
        return Net.localHandle(msg)
    end
    sendClientCommand(LHSF.Version.NET_MODULE, command, msg)
    return true
end

function Net.hello()
    return Net.send("hello", {
        protocol = LHSF.Version.PROTOCOL,
        version = LHSF.Version.VERSION,
    })
end

-- Handshake accept/refuse on the canonical welcome reply.
function Net.onHello(args)
    if args.protocol ~= LHSF.Version.PROTOCOL then
        Net.refused = true
        Net.refuseReason = "version_mismatch"
        return false
    end
    Net.welcomed = true
    Net.handle = args.handle
    return true
end
Net.handshake = Net.onHello

function Net.onServerCommand(module, command, args)
    if module ~= LHSF.Version.NET_MODULE then return end
    if command == "welcome" then
        if args.protocol ~= LHSF.Version.PROTOCOL then
            Net.refused = true
            Net.refuseReason = "protocol mismatch"
            return
        end
        Net.welcomed = true
        Net.handle = args.handle
    elseif command == "decline" or command == "refused" then
        Net.refused = true
        Net.refuseReason = args.reason
    elseif command == "scene.state" or command == "mirror" then
        Net.lastState = args
        if LHSF.Renderer then
            LHSF.Renderer.applySceneState(args)
        end
    end
end

function Net.reset()
    Net.refused = false
    Net.welcomed = false
    Net.handle = nil
    Net.lastState = nil
    Net.refuseReason = nil
end

if Events and Events.OnServerCommand then
    Events.OnServerCommand.Add(Net.onServerCommand)
end

return Net
