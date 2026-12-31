-- LHSF (Let's have some fun) | original mod & assets: see CREDITS.md
-- Behavioral tests: server scene registry + command transport.
-- Covers: creation, state transitions, distance refusal, idempotent close,
-- foreign finale rejection, TTL expiry, module isolation.
dofile("tests/stub_engine.lua")
dofile("tests/harness.lua")
H.loadSkeleton()
dofile("42/media/lua/server/LHSF/Registry.lua")
dofile("42/media/lua/server/LHSF/Commands.lua")

local R = LHSF.Registry
local C = LHSF.Commands

local function fresh()
    R.reset()
    C.reset()
    LHSF.Options.reset()
    Stub.resetClock()
    Stub.resetSent()
end

local function player(x, consent)
    return { x = x, y = 0, z = 0, alive = true, consent = consent ~= false }
end

local function lastSent()
    return Stub.sentServer[#Stub.sentServer]
end

-- Transport: hello -> welcome with a server-issued handle (not getOnlineID).
fresh()
local pA, pB, pC = player(0), player(1), player(100)
Events.OnClientCommand.Fire("LHSF", "hello", pA, { protocol = 1, version = "0.1.0-alpha" })
H.eq(lastSent().command, "welcome", "hello produces welcome")
H.eq(lastSent().module, "LHSF", "welcome uses NET_MODULE LHSF")
local hA = lastSent().args.handle
H.check(LHSF.Ids.isHandle(hA), "welcome carries a valid server handle")
H.check(hA ~= tostring(getOnlineID()), "handle is not the broken online id")
Events.OnClientCommand.Fire("LHSF", "hello", pB, { protocol = 1, version = "0.1.0-alpha" })
local hB = lastSent().args.handle
Events.OnClientCommand.Fire("LHSF", "hello", pC, { protocol = 1, version = "0.1.0-alpha" })
local hC = lastSent().args.handle

-- Creation through transport: scene.request -> Registry.create -> scene.state to both.
C.registerSnapshot(hB, { x = 1, y = 0, z = 0, alive = true, consent = true })
local sentBefore = #Stub.sentServer
Events.OnClientCommand.Fire("LHSF", "scene.request", pA, { target = hB })
local key = LHSF.Ids.sceneKey(hA, hB)
local scene = R.get(key)
H.check(scene ~= nil and scene.state == "active", "scene created, state active")
H.eq(scene.key, key, "scene key is canonical")
H.eq(#Stub.sentServer - sentBefore, 2, "scene.state broadcast to both participants")
H.eq(lastSent().command, "scene.state", "last transport message is scene.state")

-- Idempotent creation: same pair returns the same live scene, no duplicate.
Events.OnClientCommand.Fire("LHSF", "scene.request", pA, { target = hB })
H.check(R.get(key) == scene, "repeated scene.request is idempotent (same scene object)")

-- Distance refusal through gates.
C.registerSnapshot(hC, { x = 100, y = 0, z = 0, alive = true, consent = true })
Events.OnClientCommand.Fire("LHSF", "scene.request", pA, { target = hC })
H.eq(lastSent().command, "refused", "far target refused")
H.eq(lastSent().args.reason, "gates refused", "refusal reason: gates")
H.check(R.get(LHSF.Ids.sceneKey(hA, hC)) == nil, "no scene created for refused pair")

-- Consent refusal.
C.registerSnapshot(hC, { x = 1, y = 0, z = 0, alive = true, consent = false })
Events.OnClientCommand.Fire("LHSF", "scene.request", pA, { target = hC })
H.eq(lastSent().args.reason, "gates refused", "missing consent refused")

-- Foreign finale rejection: a non-participant cannot finalize the scene.
Events.OnClientCommand.Fire("LHSF", "scene.finish", pC, { sceneKey = key })
H.eq(lastSent().command, "refused", "foreign finale produces refusal")
H.eq(lastSent().args.reason, "not a participant", "foreign finale reason")
H.eq(R.get(key).state, "active", "scene stays active after foreign finale")

-- Participant finale: active -> closed.
Events.OnClientCommand.Fire("LHSF", "scene.finish", pA, { sceneKey = key })
H.eq(R.get(key).state, "closed", "participant finale closes scene")
H.eq(R.get(key).closeReason, "finished", "close reason: finished")

-- Idempotent close: double close and close of an absent scene are no-op success.
local ok1 = R.close(key, hA)
local ok2, why2 = R.close(key, hA)
local ok3 = R.close("player:998|player:999", hA)
H.check(ok1 and ok2 and ok3, "close is idempotent (closed + absent scenes)")
H.eq(why2, "already closed", "second close reports already closed")

-- Non-participant close of a live scene is rejected; participant close works.
local scene2 = R.create(hA, hB, { x = 0, y = 0, alive = true, consent = true },
    { x = 1, y = 0, alive = true, consent = true })
H.check(scene2 ~= nil, "recreate after closed succeeds")
local okForeign, whyForeign = R.close(scene2.key, hC)
H.check(not okForeign, "non-participant close rejected")
H.eq(whyForeign, "not a participant", "non-participant close reason")
H.eq(R.get(scene2.key).state, "active", "scene untouched by foreign close")
H.check(R.close(scene2.key, hB), "participant close accepted")
H.eq(R.get(scene2.key).closeReason, "closed", "close reason: closed")

-- TTL expiry via tick.
local scene3 = R.create(hA, hB, { x = 0, y = 0, alive = true, consent = true },
    { x = 1, y = 0, alive = true, consent = true })
Stub.advance(LHSF.Options.get("sceneTtlMs"))
local expired = R.tick(Stub.time())
H.eq(#expired, 1, "tick expires exactly the TTL scene")
H.eq(expired[1], scene3.key, "expired key matches")
H.eq(R.get(scene3.key).state, "closed", "TTL scene closed")
H.eq(R.get(scene3.key).closeReason, "ttl", "close reason: ttl")
H.eq(#R.tick(Stub.time()), 0, "second tick is a no-op")

-- Module isolation: commands for the original mod are ignored.
fresh()
local n = #Stub.sentServer
Events.OnClientCommand.Fire("ZomboLewd", "hello", player(0), { protocol = 1, version = "x" })
H.eq(#Stub.sentServer, n, "foreign module ZomboLewd ignored (no collision)")

-- Invalid payloads are refused by the schema before reaching Registry.
Events.OnClientCommand.Fire("LHSF", "scene.request", player(0), {})
H.eq(lastSent().command, "refused", "missing target refused by schema")
Events.OnClientCommand.Fire("LHSF", "hello", player(0), { protocol = 999, version = "x" })
H.eq(lastSent().args.reason, "protocol mismatch", "hello with wrong protocol refused")

H.finish()