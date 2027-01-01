-- LHSF (Let's have some fun) | original mod & assets: see CREDITS.md
-- S01 acceptance: behavioral scenarios on the stub engine (R1: no grep tests).
-- Criteria (a)-(g) from plan/steps/PHASE0.md plus ENGINE_API §1/§4/§5/§9 checks.
local dir = arg[0]:match("^(.*)[/\\]") or "."
dofile(dir .. "/stub_engine.lua")

local passed = 0
local function check(name, fn)
    fn()
    passed = passed + 1
    print("PASS " .. name)
end

-- (a) after kill onlineId == -1
check("a_kill_onlineId_minus1", function()
    local s = Stub.new({ mode = "coop" })
    local p = s.player
    assert(p.onlineId == 26905, "fresh actor onlineId must be 26905")
    s:kill(p)
    assert(p.onlineId == -1, "kill must drop onlineId to -1")
    assert(p.dead == true, "kill must mark actor dead")
    assert(getOnlineID() == -1, "global getOnlineID must reflect death")
end)

-- (b) reconnect changes onlineId (26905 -> 26907), server handle unchanged
check("b_reconnect_new_onlineId_same_handle", function()
    local s = Stub.new({ mode = "coop" })
    local p = s.player
    local handle = p.handle
    assert(handle ~= p.onlineId, "R3: handle must differ from onlineId")
    s:kill(p)
    s:reconnect(p)
    assert(p.onlineId == 26907, "reconnect must issue 26907 after 26905")
    assert(p.handle == handle, "reconnect must keep the server handle")
    assert(p.dead == false, "reconnect revives the actor")
    s:reconnect(p)
    assert(p.onlineId == 26909, "second reconnect issues yet another onlineId")
    assert(p.handle == handle, "handle still unchanged")
end)

-- (c) animation reset after exactly 2 ticks (~35 ms), tick counter advances
check("c_anim_reset_exactly_two_ticks", function()
    local s = Stub.new({ mode = "coop" })
    local p = s.player
    Stub.resetClock()
    s:startAnim(p, "StrokeCock")
    assert(p.anim == "StrokeCock", "animation start must be stored")
    s:tick()
    assert(p.anim == "StrokeCock", "animation must survive tick 1")
    assert(s.tickCount == 1, "tick counter must advance")
    s:tick()
    assert(p.anim == nil, "animation must be reset at tick 2")
    assert(s.tickCount == 2, "tick counter must be 2")
    assert(Stub.time() >= 34 and Stub.time() <= 36, "2 ticks ~ 35 ms")
end)

-- (d) server access to PZAPI.ModOptions crashes (trap); client side reads fine
check("d_server_modoptions_trap", function()
    local d = Stub.new({ mode = "dedicated" })
    assert(d.server.ModOptions == nil, "server state must have null ModOptions")
    local ok = pcall(function() return PZAPI.ModOptions end)
    assert(not ok, "reading PZAPI.ModOptions on dedicated must throw")
    local ok2 = pcall(function() return d:serverModOptions() end)
    assert(not ok2, "explicit server-side read must throw in any mode")
    local c = Stub.new({ mode = "coop" })
    local ok3, opts = pcall(function() return PZAPI.ModOptions end)
    assert(ok3 and type(opts) == "table", "client state must read ModOptions")
    assert(c.client.ModOptions ~= nil, "ModOptions lives in the client state")
end)

-- (e) SP: isServer() true, client command logged but never executed
check("e_sp_client_command_not_executed", function()
    local sp = Stub.new({ mode = "SP" })
    assert(isServer() == true, "isServer() must be true in SP")
    assert(isClient() == true, "SP also hosts the client state")
    local executed = false
    sp:onServerCommand(function() executed = true end)
    sendClientCommand("LHSF", "Ping", {})
    assert(executed == false, "SP must not execute client commands")
    assert(#sp.sentClient == 1, "SP still logs the outgoing command")
    local co = Stub.new({ mode = "coop" })
    local got = false
    co:onServerCommand(function(module, command)
        assert(module == "LHSF" and command == "Ping")
        got = true
    end)
    sendClientCommand("LHSF", "Ping", {})
    assert(got == true, "coop must execute client commands on the server")
end)

-- (f) dedicated: getPlayer() == nil
check("f_dedicated_getPlayer_nil", function()
    Stub.new({ mode = "dedicated" })
    assert(getPlayer() == nil, "dedicated must have no local player")
    assert(isClient() == false, "dedicated has no client state")
    Stub.new({ mode = "coop" })
    assert(getPlayer() ~= nil, "coop host has a local player")
end)

-- (g) Lua semantics: 0 and "" are truthy; `x or default` keeps x=0
check("g_lua_truthy_zero", function()
    Stub.new({ mode = "coop" })
    local x = 0
    assert((x or 42) == 0, "x=0 must NOT fall back to default")
    local empty = ""
    assert((empty or "d") == "", "empty string is truthy in Lua")
    local nilValue = nil
    assert((nilValue or 7) == 7, "only nil falls back")
end)

-- ENGINE_API §1: three separate Lua states never leak writes
check("three_separate_states", function()
    local s = Stub.new({ mode = "coop" })
    assert(s.client ~= s.server and s.server ~= s.shared and s.client ~= s.shared,
        "states must be distinct tables")
    s.client.marker = 1
    assert(s.server.marker == nil and s.shared.marker == nil, "client write must not leak")
    s.server.marker = 2
    assert(s.client.marker == 1 and s.shared.marker == nil, "server write must not leak")
end)

-- ENGINE_API §5: action queue with clear(); isBusy via hasActionType (lesson u1)
check("queue_clear_and_isBusy", function()
    local s = Stub.new({ mode = "coop" })
    local p = s.player
    ISTimedActionQueue.add({ type = "dress", item = "shirt" })
    assert(p:isBusy("dress") == true, "isBusy must see the typed action")
    assert(p:isBusy("walk") == false, "isBusy must be type-specific")
    ISTimedActionQueue.clear()
    assert(p:isBusy("dress") == false, "clear() must wipe the dressing queue")
    assert(p:hasAction() == false, "queue empty after clear")
end)

-- R4 / ENGINE_API §9: coordinate-write and zombie-scan counters
check("counters_coords_and_scans", function()
    local s = Stub.new({ mode = "coop" })
    local p = s.player
    s:setCoords(p, 0, 0, 0)
    assert(s.coordWrites == 1 and s.coordWritesThisTick == 1, "write counted")
    s:tick()
    assert(s.coordWritesThisTick == 0, "per-tick counter resets on tick")
    assert(s.coordWrites == 1, "total counter keeps history")
    local list = getZombieList()
    assert(type(list) == "table" and s.zombieScans == 1, "full scan counted")
end)

print("test_stub: " .. passed .. " scenarios passed")