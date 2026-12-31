-- LHSF (Let's have some fun) | original mod & assets: see CREDITS.md
-- Behavioral tests: identity helpers. Server handles, not getOnlineID().
dofile("tests/stub_engine.lua")
dofile("tests/harness.lua")
H.loadSkeleton()

local Ids = LHSF.Ids

H.eq(Ids.sceneKey("player:1", "player:2"), Ids.sceneKey("player:2", "player:1"),
    "sceneKey is order-independent")
H.eq(Ids.sceneKey("player:1", "player:2"), "player:1|player:2", "sceneKey canonical form")
H.check(Ids.sceneKey("player:1", "player:2") ~= Ids.sceneKey("player:1", "player:3"),
    "different pairs give different keys")
H.check(Ids.sceneKey("player:10", "player:2") ~= Ids.sceneKey("player:1", "player:20"),
    "no delimiter collisions between pairs")

H.eq(Ids.actorHandle("player", 7), "player:7", "actorHandle format")
H.eq(Ids.actorHandle("player", 7), Ids.actorHandle("player", 7), "actorHandle is pure/stable")
H.eq(Ids.actorHandle("zombie", 0), "zombie:0", "zombie handle with id 0")
H.check(Ids.isHandle("npc:12"), "isHandle accepts npc:12")
H.check(not Ids.isHandle("player:-1"), "isHandle rejects negative ids")
H.check(not Ids.isHandle("ZomboLewd:1"), "isHandle rejects foreign namespaces")
H.check(not Ids.isHandle(42), "isHandle rejects non-strings")

-- The engine stub reports getOnlineID() == -1 (B42 coop dead-player replacement);
-- handles must still work: identity is decoupled from the broken online id.
H.eq(getOnlineID(), -1, "stub reproduces broken getOnlineID() == -1")
H.check(Ids.isHandle(Ids.actorHandle("player", 1)), "handle valid despite getOnlineID() == -1")
H.check(Ids.sceneKey(Ids.actorHandle("player", 1), Ids.actorHandle("player", 2)) ~= nil,
    "sceneKey works with server handles while online id is -1")

H.check(not pcall(Ids.sceneKey, "player:1", "player:1"), "sceneKey rejects identical actors")
H.check(not pcall(Ids.sceneKey, "bad", "player:2"), "sceneKey rejects invalid handle")
H.check(not pcall(Ids.actorHandle, "bandit", 1), "actorHandle rejects unknown kind")
H.check(not pcall(Ids.actorHandle, "player", -1), "actorHandle rejects negative server id")
H.check(not pcall(Ids.actorHandle, "player", 1.5), "actorHandle rejects fractional server id")

-- registries.lua (original B42 asset) loads on the stub engine; the alias and
-- the zombolewd:* namespace must survive untouched (save compatibility).
H.check(LHSF.Traits ~= nil, "registries imported: Traits alias is live")
H.check(LHSF.Traits == ZombolewdRegistries, "Traits is an alias of ZombolewdRegistries")
H.eq(LHSF.Traits.Sexaddict.id, "zombolewd:Sexaddict", "trait namespace preserved: Sexaddict")
H.eq(LHSF.Traits.PenisLoc.id, "zombolewd:PenisLoc", "body location namespace preserved")
H.eq(LHSF.Traits.item_penis.id, "zombolewd:penis", "item tag namespace preserved")
local allNs = true
for _, id in ipairs(Stub.registered.traits) do
    if not id:match("^zombolewd:") then allNs = false end
end
H.check(allNs and #Stub.registered.traits == 7, "all 7 registered traits keep zombolewd:* namespace")

H.finish()