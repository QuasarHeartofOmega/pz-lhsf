-- LHSF (Let's have some fun) | original mod & assets: see CREDITS.md
-- S05: Commands+Net+handshake. Behavioral tests on the stub engine (R1).
-- Acceptance (PHASE1 S05): (a) version mismatch -> refusal; (b) forged id/coords
-- in Propose ignored; (c) SP runs the core without client commands; (d) all 9
-- messages pass validate. Anchors: Commands.handle / Net.send / Net.onHello.
dofile("tests/stub_engine.lua")
dofile("tests/harness.lua")
H.loadSkeleton()
dofile("42/media/lua/server/LHSF/Registry.lua")
dofile("42/media/lua/server/LHSF/Commands.lua")
dofile("42/media/lua/client/LHSF/Renderer.lua")
dofile("42/media/lua/client/LHSF/Net.lua")

local R = LHSF.Registry
local C = LHSF.Commands
local SN = LHSF.ServerNet
local Net = LHSF.Net
local S = LHSF.Schema

local function fresh(mode)
    local s = Stub.new({ mode = mode or "coop" })
    R.reset()
    C.reset()
    LHSF.Options.reset()
    Net.reset()
    LHSF.Renderer.reset()
    Stub.resetClock()
    Stub.resetSent()
    return s
end

local function lastSent(s)
    local log = s.sentServer
    return log[#log]
end

local function pair(s)
    local a = s.player
    local b = s:addActor("p2")
    a.x, a.y, a.z = 0, 0, 0
    b.x, b.y, b.z = 1, 0, 0
    a.alive, a.consent = true, true
    b.alive, b.consent = true, true
    local ha = R.issueHandle(a, a.onlineId, "player")
    local hb = R.issueHandle(b, b.onlineId, "player")
    C.registerSnapshot(hb, { x = 1, y = 0, z = 0, alive = true, consent = true })
    return a, b, ha, hb, LHSF.Ids.sceneKey(ha, hb)
end

-- (d) all nine canonical PROTOCOL §3 messages pass the type validator.
H.eq(#S.PROTOCOL_MESSAGES, 9, "PROTOCOL defines exactly 9 messages")
local key = "player:1|player:2"
local valid = {
    { type = "hello", protocol = 1, version = "0.1.0-alpha" },
    { type = "propose", target = "player:2" },
    { type = "consent", sceneKey = key, accept = true },
    { type = "ready", sceneKey = key },
    { type = "go", sceneKey = key },
    { type = "finish", sceneKey = key },
    { type = "abort", sceneKey = key },
    { type = "decline", reason = "version_mismatch" },
    { type = "mirror", sceneKey = key, state = "proposed", actors = { "player:1", "player:2" }, ttlMs = 30000 },
}
for _, m in ipairs(valid) do
    H.check(S.validate(m), "validate passes: " .. m.type)
end
H.check(not S.validate({ type = "propose", target = "player:2", x = 9 }), "propose rejects forged coord field")

-- (a) version mismatch -> Decline(version_mismatch); nothing accepted afterwards.
local s = fresh("coop")
local a, b, ha, hb = pair(s)
Events.OnClientCommand.Fire("LHSF", "hello", a, { protocol = 999, version = "0.1.0-alpha" })
H.eq(lastSent(s).command, "decline", "mismatched hello -> decline")
H.eq(lastSent(s).args.reason, "version_mismatch", "decline reason version_mismatch")
H.check(R.get(LHSF.Ids.sceneKey(ha, hb)) == nil, "no scene created on mismatch")
-- core-level handshake also refuses mismatch
local resp = C.handle({ type = "hello", protocol = 999, version = "x" }, { handle = ha })
H.eq(resp[1].command, "decline", "core hello mismatch -> decline")
H.eq(resp[1].args.reason, "version_mismatch", "core decline reason")
-- client refuses on decline and blocks further sends
Net.reset()
Stub.resetSent()
Net.onServerCommand("LHSF", "decline", { reason = "version_mismatch" })
H.check(Net.refused and not Net.welcomed, "client refuses on decline")
H.eq(Net.refuseReason, "version_mismatch", "client stores decline reason")
H.check(not Net.send("propose", { target = hb }), "send blocked after refusal")
H.eq(#s.sentClient, 0, "nothing transmitted after refusal")

-- matching hello -> welcome with a valid server handle (handshake accept)
s = fresh("coop")
a, b, ha, hb = pair(s)
Events.OnClientCommand.Fire("LHSF", "hello", a, { protocol = 1, version = "0.1.0-alpha" })
H.eq(lastSent(s).command, "welcome", "matching hello -> welcome")
H.check(LHSF.Ids.isHandle(lastSent(s).args.handle), "welcome carries valid server handle")
H.check(Net.onHello({ protocol = 1, version = "0.1.0-alpha", handle = ha }), "Net.onHello accepts matching")
H.eq(Net.handle, ha, "Net.onHello stores server handle")

-- (b) forged target id and forged coords in Propose are ignored by the server.
s = fresh("coop")
a, b, ha, hb, key = pair(s)
Events.OnClientCommand.Fire("LHSF", "propose", a, { target = "player:999" })
H.eq(lastSent(s).command, "decline", "forged target id -> decline")
H.eq(lastSent(s).args.reason, "unknown target", "server does not trust client id")
Events.OnClientCommand.Fire("LHSF", "propose", a, { target = hb, x = 999, y = 999, z = 999 })
H.eq(lastSent(s).command, "decline", "forged coords in propose -> decline (unknown field)")
-- valid propose: origin comes from SERVER data, not the client
Events.OnClientCommand.Fire("LHSF", "propose", a, { target = hb })
local scene = R.get(key)
H.check(scene ~= nil, "valid propose creates a scene")
H.eq(scene.state, "proposed", "propose enters proposed")
H.eq(scene.origin.x, 0, "origin uses server coords (x=0), not client")
H.eq(lastSent(s).command, "mirror", "propose broadcasts mirror")

-- canonical machine via transport: consent -> ready -> go -> finish
Events.OnClientCommand.Fire("LHSF", "consent", a, { sceneKey = key, accept = true })
H.eq(R.get(key).state, "accepted", "consent -> accepted")
Events.OnClientCommand.Fire("LHSF", "ready", a, { sceneKey = key })
H.eq(R.get(key).state, "staging", "ready -> staging")
Events.OnClientCommand.Fire("LHSF", "go", a, { sceneKey = key })
H.eq(R.get(key).state, "running", "go -> running")
Events.OnClientCommand.Fire("LHSF", "finish", a, { sceneKey = key })
H.eq(R.get(key).state, "running", "finish half keeps running")
Events.OnClientCommand.Fire("LHSF", "finish", b, { sceneKey = key })
H.eq(R.get(key).state, "closed", "both halves finish -> closed")

-- abort extinguishes immediately and idempotently
s = fresh("coop")
a, b, ha, hb, key = pair(s)
Events.OnClientCommand.Fire("LHSF", "propose", a, { target = hb })
Events.OnClientCommand.Fire("LHSF", "abort", a, { sceneKey = key })
H.eq(R.get(key).state, "closed", "abort -> closed")
Events.OnClientCommand.Fire("LHSF", "abort", a, { sceneKey = key })
H.eq(R.get(key).state, "closed", "repeat abort idempotent")

-- (c) SP runs the shared core directly; client commands never execute.
s = fresh("SP")
a, b, ha, hb, key = pair(s)
H.check(isServer() and isClient(), "SP is server-authoritative client")
Stub.resetSent()
H.check(Net.send("propose", { target = hb }), "SP Net.send runs core directly")
H.eq(#s.sentClient, 0, "SP transmits no client command")
H.check(R.get(key) ~= nil, "SP core created the scene")
H.eq(R.get(key).state, "proposed", "SP scene enters proposed")
H.check(Net.lastState ~= nil, "SP mirror applied locally")

-- Mirror: client writes only its own actor (R2).
s = fresh("coop")
a, b, ha, hb, key = pair(s)
Net.onServerCommand("LHSF", "welcome", { protocol = 1, version = "0.1.0-alpha", handle = ha })
Events.OnClientCommand.Fire("LHSF", "propose", a, { target = hb })
SN.mirror(R.get(key))
Net.onServerCommand("LHSF", "mirror", {
    sceneKey = key, state = "proposed", actors = { ha, hb }, ttlMs = 30000,
})
H.check(LHSF.Renderer.mirrors[key] ~= nil, "mirror stored in Renderer")
H.check(LHSF.Renderer.isOwnActor(ha), "own actor identified by server handle")
H.check(not LHSF.Renderer.isOwnActor(hb), "other actor is read-only (R2)")

H.finish()
