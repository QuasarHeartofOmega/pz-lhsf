-- LHSF (Let's have some fun) | original mod & assets: see CREDITS.md
-- Behavioral tests: message schema validation + client handshake/refusal.
dofile("tests/stub_engine.lua")
dofile("tests/harness.lua")
H.loadSkeleton()
dofile("42/media/lua/client/LHSF/Renderer.lua")
dofile("42/media/lua/client/LHSF/Net.lua")

local S = LHSF.Schema
local Net = LHSF.Net

-- Schema: valid messages pass.
H.check(S.validate({ type = "hello", protocol = 1, version = "0.1.0-alpha" }), "hello valid")
H.check(S.validate({ type = "welcome", protocol = 1, version = "0.1.0-alpha", handle = "player:1" }), "welcome valid")
H.check(S.validate({ type = "scene.request", target = "player:2" }), "scene.request valid")
H.check(S.validate({ type = "scene.state", sceneKey = "player:1|player:2", state = "active",
    actors = { "player:1", "player:2" }, ttlMs = 30000 }), "scene.state valid")
H.check(S.validate({ type = "scene.close", sceneKey = "player:1|player:2" }), "scene.close valid")
H.check(S.validate({ type = "scene.finish", sceneKey = "player:1|player:2" }), "scene.finish valid")

-- Schema: invalid messages are rejected with a reason.
local ok, err = S.validate("not a table")
H.check(not ok and err ~= nil, "non-table rejected")
H.check(not S.validate({ type = "bogus" }), "unknown type rejected")
H.check(not S.validate({ type = "hello", version = "x" }), "missing field rejected")
H.check(not S.validate({ type = "hello", protocol = "1", version = "x" }), "wrong field type rejected")
H.check(not S.validate({ type = "hello", protocol = 1, version = "x", extra = 1 }), "unknown field rejected")
H.check(not S.validate({ type = "scene.request" }), "scene.request without target rejected")

-- Handshake: matching welcome is accepted, handle stored.
Net.reset()
Stub.resetSent()
Net.onServerCommand("LHSF", "welcome", { protocol = 1, version = "0.1.0-alpha", handle = "player:1" })
H.check(Net.welcomed and not Net.refused, "matching welcome accepted")
H.eq(Net.handle, "player:1", "server handle stored on welcome")

-- Handshake: protocol mismatch -> refusal, further sends blocked.
Net.reset()
Stub.resetSent()
Net.onServerCommand("LHSF", "welcome", { protocol = 999, version = "0.1.0-alpha", handle = "player:1" })
H.check(Net.refused and not Net.welcomed, "protocol mismatch refuses handshake")
local sentOk = Net.send("scene.close", { sceneKey = "player:1|player:2" })
H.check(not sentOk, "send blocked after refusal")
H.eq(#Stub.sentClient, 0, "nothing transmitted after refusal")

-- Server-side refusal also blocks the client.
Net.reset()
Net.onServerCommand("LHSF", "refused", { reason = "gates refused" })
H.check(Net.refused, "server refusal propagates")
H.eq(Net.refuseReason, "gates refused", "refusal reason stored")

-- Foreign module is ignored by the client.
Net.reset()
Net.onServerCommand("ZomboLewd", "welcome", { protocol = 999, version = "x", handle = "player:1" })
H.check(not Net.refused and not Net.welcomed, "foreign module ignored by client")

-- hello() transmits via NET_MODULE with protocol/version.
Net.reset()
Stub.resetSent()
H.check(Net.hello(), "hello() sent")
H.eq(Stub.sentClient[1].module, "LHSF", "hello uses NET_MODULE LHSF")
H.eq(Stub.sentClient[1].command, "hello", "hello command name")
H.eq(Stub.sentClient[1].args.protocol, LHSF.Version.PROTOCOL, "hello carries PROTOCOL")

-- scene.state mirrors into Renderer; own-actor check uses the server handle.
Net.reset()
Net.onServerCommand("LHSF", "welcome", { protocol = 1, version = "0.1.0-alpha", handle = "player:1" })
Net.onServerCommand("LHSF", "scene.state", { sceneKey = "player:1|player:2", state = "active",
    actors = { "player:1", "player:2" }, ttlMs = 30000 })
H.check(LHSF.Renderer.mirrors["player:1|player:2"] ~= nil, "scene.state mirrored in Renderer")
H.check(LHSF.Renderer.isOwnActor("player:1"), "own actor identified by server handle")
H.check(not LHSF.Renderer.isOwnActor("player:2"), "other actor is not own")

H.finish()