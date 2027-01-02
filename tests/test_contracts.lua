-- LHSF (Let's have some fun) | original mod & assets: see CREDITS.md
-- S02: contract invariant suite. Behavioral tests on the stub engine (R1).
-- Stub-level invariants run now; PHASE1 module tests are pending until their
-- step (S03-S07) is done, then re-run automatically (read plan/state.json).
-- Single command: lua5.1 tests/test_contracts.lua  -> pass/fail/pending report.
local dir = arg[0]:match("^(.*)[/\\]") or "."
local root = dir .. "/.."
dofile(dir .. "/stub_engine.lua")

local passed, failed = 0, 0
local function check(name, fn)
    local ok, err = pcall(fn)
    if ok then
        passed = passed + 1
        print("ok   - " .. name)
    else
        failed = failed + 1
        print("FAIL - " .. name .. ": " .. tostring(err))
    end
end

-- Run an existing behavioral test file in an isolated lua5.1 process.
local fileCache = {}
local function runFile(path)
    if fileCache[path] == nil then
        local code = os.execute("lua5.1 '" .. root .. "/" .. path .. "'")
        fileCache[path] = (code == 0 or code == true)
    end
    return fileCache[path]
end

-- Read step statuses from the source of truth (plan/state.json).
local stepStatus = {}
do
    local f = assert(io.open(root .. "/plan/state.json", "r"))
    local txt = f:read("*a"); f:close()
    for id, st in txt:gmatch('"id":%s*"(S%d+)"[^}]-"status":%s*"([%a_]+)"') do
        stepStatus[id] = st
    end
end

-- Anchors required by plan/steps/PHASE0.md S02.
T = {}

-- ---- Stub-level invariants (run now) ----

-- ENGINE_API §8 / PATCH_HISTORY lesson 7: 0 and "" are truthy.
T.lua_truthy = function()
    Stub.new({ mode = "coop" })
    local x = 0
    assert((x or 42) == 0, "x=0 must NOT take default")
    assert(("" or "d") == "", "empty string is truthy")
    assert((nil or 7) == 7, "only nil falls back")
    local pendingSceneAt = 0
    assert((pendingSceneAt or getTimestampMs()) == 0, "lesson u10: truthy zero kept")
end

-- ENGINE_API §2 / R3: identity is the server handle, onlineId is volatile.
T.identity = function()
    local s = Stub.new({ mode = "coop" })
    local p = s.player
    local h = p.handle
    assert(h ~= p.onlineId, "handle must differ from onlineId")
    s:kill(p)
    assert(p.onlineId == -1 and p.handle == h, "death: onlineId -1, handle kept")
    s:reconnect(p)
    assert(p.onlineId == 26907 and p.handle == h, "reconnect: new onlineId, same handle")
end

-- ENGINE_API §4 / R6: ModOptions is null on the server; reading it is a trap.
T.options = function()
    local d = Stub.new({ mode = "dedicated" })
    assert(d.server.ModOptions == nil, "server state has null ModOptions")
    assert(not pcall(function() return PZAPI.ModOptions end), "server read must throw")
    assert(not pcall(function() return d:serverModOptions() end), "server path must throw")
    local c = Stub.new({ mode = "coop" })
    assert(type(c.client.ModOptions) == "table", "client state reads ModOptions")
end

-- PATCH_HISTORY lesson 2 / R4: no per-frame coordinate writes; counter is 0 idle.
T.coord_writes = function()
    local s = Stub.new({ mode = "coop" })
    s:tick()
    assert(s.coordWritesThisTick == 0, "idle tick must write 0 coordinates")
    s:setCoords(s.player, 10, 20, 0)
    assert(s.coordWritesThisTick == 1, "staging write counted")
    s:tick()
    assert(s.coordWritesThisTick == 0, "per-tick counter resets")
end

-- ASSET_IDS §1 / R7: registries keep the zombolewd:* namespace verbatim.
T.asset_namespace = function()
    Stub.new({ mode = "coop" })
    Stub.registered = { traits = {}, bodyLocations = {}, itemTags = {} }
    CharacterTrait.register("zombolewd:Sexaddict")
    ItemBodyLocation.register("zombolewd:PenisLoc")
    ItemTag.register("zombolewd:penis")
    assert(Stub.registered.traits[1] == "zombolewd:Sexaddict", "trait namespace preserved")
    assert(Stub.registered.bodyLocations[1] == "zombolewd:PenisLoc", "bodyLocation namespace preserved")
    assert(Stub.registered.itemTags[1] == "zombolewd:penis", "itemTag namespace preserved")
end

-- ASSET_IDS §2: the network module is LHSF, never ZomboLewd.
T.net_module = function()
    local s = Stub.new({ mode = "coop" })
    sendClientCommand("LHSF", "hello", { protocol = 1 })
    assert(s.sentClient[1].module == "LHSF", "transport must carry module LHSF")
    assert(s.sentClient[1].module ~= "ZomboLewd", "must not use ZomboLewd module")
end

-- PATCH_HISTORY lesson 3: isBusy uses hasActionType; clear() wipes the queue.
T.isbusy = function()
    local s = Stub.new({ mode = "coop" })
    local p = s.player
    p:queueAction({ type = "dress" })
    assert(p:isBusy("dress") == true, "isBusy sees typed action")
    assert(p:isBusy("walk") == false, "isBusy is type-specific")
    s:clearQueue()
    assert(p:isBusy("dress") == false, "clear wipes queue")
end

-- ENGINE_API §1 / SCENE_MODEL §3: server owns the scene; SP runs no client command.
T.sp_transport = function()
    local sp = Stub.new({ mode = "SP" })
    assert(isServer() == true, "SP is server-authoritative")
    local ran = false
    sp:onServerCommand(function() ran = true end)
    sendClientCommand("LHSF", "scene.request", {})
    assert(ran == false, "SP must not execute client commands")
    Stub.new({ mode = "dedicated" })
    assert(getPlayer() == nil, "dedicated has no local player")
end

local stubAnchors = {
    "lua_truthy", "identity", "options", "coord_writes",
    "asset_namespace", "net_module", "isbusy", "sp_transport",
}
for _, name in ipairs(stubAnchors) do
    check("stub:" .. name, T[name])
end

-- (c) S01 stub acceptance suite must pass.
check("stub:S01_test_stub", function()
    assert(runFile("tests/test_stub.lua"), "tests/test_stub.lua must pass")
end)

-- ---- PHASE1 module invariants (pending until owning step done) ----
-- Each group re-runs the existing behavioral module tests once the step is done.
-- Anchors scene_machine/idempotent_close/finish_by_handle/slot_of -> S04 (Registry);
-- handshake -> S05; validator/gates -> S03; options server path -> S03;
-- Renderer -> S06; log limiter -> S07.
T.scene_machine = { pending = "S04" }
T.idempotent_close = { pending = "S04" }
T.finish_by_handle = { pending = "S04" }
T.slot_of = { pending = "S04" }
T.handshake = function()
    assert(runFile("tests/test_net.lua"), "tests/test_net.lua (handshake/validator) must pass")
end
T.validator = { pending = "S03" }
T.gates = { pending = "S03" }

local phase1 = {
    { step = "S03", label = "shared Version/Ids/Schema/Gates/Options",
      files = { "tests/test_gates.lua", "tests/test_ids.lua", "tests/test_schema.lua" } },
    { step = "S04", label = "server Registry (scene machine, idempotent close, finish by handle, slots)",
      files = { "tests/test_registry.lua" } },
    { step = "S05", label = "Commands+Net+handshake",
      files = { "tests/test_net.lua" } },
    { step = "S06", label = "Renderer",
      files = { "tests/test_renderer.lua" } },
    { step = "S07", label = "log limiter",
      files = { "tests/test_log.lua" } },
}

local pendingSteps = {}
for _, g in ipairs(phase1) do
    local st = stepStatus[g.step]
    if st == "done" or st == "skipped" then
        for _, path in ipairs(g.files) do
            check(g.step .. ":" .. path, function()
                assert(runFile(path), path .. " must pass")
            end)
        end
    else
        pendingSteps[#pendingSteps + 1] = g.step
        print("pending - " .. g.step .. " " .. g.label .. " (status=" .. tostring(st) .. ")")
    end
end

-- S05 closed the pending handshake anchor: run it once the step is done.
if stepStatus["S05"] == "done" or stepStatus["S05"] == "skipped" then
    check("S05:handshake", T.handshake)
end

print(string.format("test_contracts: %d passed, %d failed, %d pending [%s]",
    passed, failed, #pendingSteps, table.concat(pendingSteps, ",")))
if failed > 0 then os.exit(1) end