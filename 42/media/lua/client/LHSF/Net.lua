-- LHSF (Let's have some fun) | original mod & assets: see CREDITS.md
-- CLIENT ONLY. Send/receive + version handshake. Refuses on protocol mismatch;
-- after refusal no further commands are sent. Module is NET_MODULE ("LHSF").
LHSF = LHSF or {}
LHSF.Net = {
    refused = false,
    welcomed = false,
    handle = nil,
    lastState = nil,
    refuseReason = nil,
}

function LHSF.Net.send(command, args)
    if LHSF.Net.refused then
        return false, "refused"
    end
    local msg = args or {}
    msg.type = command
    local ok, err = LHSF.Schema.validate(msg)
    if not ok then
        return false, err
    end
    sendClientCommand(LHSF.Version.NET_MODULE, command, msg)
    return true
end

function LHSF.Net.hello()
    return LHSF.Net.send("hello", {
        protocol = LHSF.Version.PROTOCOL,
        version = LHSF.Version.VERSION,
    })
end

function LHSF.Net.onServerCommand(module, command, args)
    if module ~= LHSF.Version.NET_MODULE then return end
    if command == "welcome" then
        if args.protocol ~= LHSF.Version.PROTOCOL then
            LHSF.Net.refused = true
            LHSF.Net.refuseReason = "protocol mismatch"
            return
        end
        LHSF.Net.welcomed = true
        LHSF.Net.handle = args.handle
    elseif command == "refused" then
        LHSF.Net.refused = true
        LHSF.Net.refuseReason = args.reason
    elseif command == "scene.state" then
        LHSF.Net.lastState = args
        if LHSF.Renderer then
            LHSF.Renderer.applySceneState(args)
        end
    end
end

function LHSF.Net.reset()
    LHSF.Net.refused = false
    LHSF.Net.welcomed = false
    LHSF.Net.handle = nil
    LHSF.Net.lastState = nil
    LHSF.Net.refuseReason = nil
end

if Events and Events.OnServerCommand then
    Events.OnServerCommand.Add(LHSF.Net.onServerCommand)
end

return LHSF.Net