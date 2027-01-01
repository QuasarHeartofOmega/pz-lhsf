-- LHSF (Let's have some fun) | original mod & assets: see CREDITS.md
-- S03 acceptance: shared Version/Ids/Schema/Gates/Options contract checks.
-- Behavioral, on the stub engine (R1). Single command: lua5.1 tests/test_shared.lua
local dir = arg[0]:match("^(.*)[/\\]") or "."
local root = dir .. "/.."
dofile(dir .. "/stub_engine.lua")
dofile(root .. "/42/media/lua/shared/LHSF/Version.lua")
dofile(root .. "/42/media/lua/shared/LHSF/Ids.lua")
dofile(root .. "/42/media/lua/shared/LHSF/Schema.lua")
dofile(root .. "/42/media/lua/shared/LHSF/Gates.lua")
dofile(root .. "/42/media/lua/shared/LHSF/Options.lua")

local passed, failed = 0, 0
local function check(name, fn)
    local ok, err = pcall(fn)
    if ok then passed = passed + 1; print("ok   - " .. name)
    else failed = failed + 1; print("FAIL - " .. name .. ": " .. tostring(err)) end
end

local V, Ids, Schema, Gates, Options =
    LHSF.Version, LHSF.Ids, LHSF.Schema, LHSF.Gates, LHSF.Options

-- Version: single source of protocol + A-Life expectation.
check("version_constants", function()
    assert(V.PROTOCOL_VERSION == 1, "PROTOCOL_VERSION must be 1")
    assert(V.PROTOCOL == 1, "legacy PROTOCOL alias must stay 1")
    assert(V.ALIFE_EXPECTED == "1.5.6", "A-Life expected version 1.5.6")
    assert(V.NET_MODULE == "LHSF", "net module LHSF")
end)

-- Ids: immutable asset namespace + net module; identity helpers intact.
check("ids_constants_and_helpers", function()
    assert(Ids.NET_MODULE == "LHSF", "Ids.NET_MODULE LHSF")
    assert(Ids.ASSET_NAMESPACE == "zombolewd", "asset namespace zombolewd (R7)")
    assert(Ids.sceneKey("player:2", "player:1") == "player:1|player:2", "sceneKey canonical")
    assert(Ids.actorHandle("player", 7) == "player:7", "actorHandle format")
    assert(Ids.isHandle("npc:12") and not Ids.isHandle("player:-1"), "isHandle")
end)

-- (a) gate constants exactly 1.5/3/12 in the single Gates file.
check("gate_constants_single_source", function()
    assert(Gates.APPROACH_DIST == 1.5, "approach 1.5")
    assert(Gates.INTERACT_DIST == 3, "interact 3")
    assert(Gates.BROAD_DIST == 12, "broad 12")
end)

check("approach_euclid_same_z", function()
    local a = { x = 0, y = 0, z = 0 }
    assert(Gates.approach(a, { x = 1.5, y = 0, z = 0 }) == true, "boundary 1.5 inclusive")
    assert(Gates.approach(a, { x = 1.51, y = 0, z = 0 }) == false, "beyond 1.5 refused")
    assert(Gates.approach(a, { x = 0, y = 0, z = 1 }) == false, "different z refused")
end)

check("interact_chebyshev_same_z", function()
    local a = { x = 0, y = 0, z = 0 }
    assert(Gates.interact(a, { x = 3, y = 3, z = 0 }) == true, "Chebyshev 3 inclusive")
    assert(Gates.interact(a, { x = 3.01, y = 0, z = 0 }) == false, "beyond 3 refused")
    assert(Gates.interact(a, { x = 0, y = 0, z = 1 }) == false, "different z refused")
end)

check("broad_manhattan_z_agnostic", function()
    local a = { x = 0, y = 0, z = 0 }
    assert(Gates.broad(a, { x = 12, y = 0, z = 0 }) == true, "Manhattan 12 inclusive")
    assert(Gates.broad(a, { x = 12.01, y = 0, z = 0 }) == false, "beyond 12 refused")
    assert(Gates.broad(a, { x = 0, y = 0, z = 12 }) == true, "z counts (z-agnostic)")
end)

check("isBusy_via_hasActionType", function()
    local s = Stub.new({ mode = "coop" })
    local p = s.player
    p:queueAction({ type = "dress" })
    assert(Gates.isBusy(p, "dress") == true, "busy with typed action")
    assert(Gates.isBusy(p, "walk") == false, "type-specific")
    s:clearQueue()
    assert(Gates.isBusy(p, "dress") == false, "clear wipes")
end)

-- (b) server Options.get works while ModOptions is null; client path guarded.
check("options_server_path_no_modoptions", function()
    Stub.new({ mode = "dedicated" })
    Options.reset()
    assert(Options.get("reachDist") == 2.0, "server default reachDist")
    assert(Options.get("sceneTtlMs") == 30000, "server default sceneTtlMs")
    assert(not pcall(function() return PZAPI.ModOptions end), "server ModOptions is a trap")
    local ok, hello = pcall(Options.forHello)
    assert(ok and hello.reachDist == 2.0, "server forHello falls back to defaults, no crash")
end)

check("options_client_path_reads_modoptions", function()
    local c = Stub.new({ mode = "coop" })
    Options.reset()
    c.client.ModOptions.reachDist = 0 -- legitimate zero must survive (lesson u10)
    local hello = Options.forHello()
    assert(hello.reachDist == 0, "client zero value preserved, not defaulted")
end)

-- (c) validate rejects every wrong-typed field; all 9 PROTOCOL messages covered.
local SAMPLE = { number = 1, string = "s", table = {}, boolean = true }
local WRONG = { number = "x", string = 123, table = "x", boolean = "x" }

local function validMsg(name)
    local spec = Schema.TYPES[name]
    local msg = { type = name }
    for field, t in pairs(spec) do msg[field] = SAMPLE[t] end
    return msg, spec
end

check("schema_nine_protocol_messages_valid", function()
    assert(#Schema.PROTOCOL_MESSAGES == 9, "exactly 9 canonical messages")
    for _, name in ipairs(Schema.PROTOCOL_MESSAGES) do
        local msg = validMsg(name)
        local ok, err = Schema.validate(msg)
        assert(ok, "message " .. name .. " must validate: " .. tostring(err))
    end
end)

check("schema_rejects_each_wrong_typed_field", function()
    for _, name in ipairs(Schema.PROTOCOL_MESSAGES) do
        local msg, spec = validMsg(name)
        for field, t in pairs(spec) do
            local bad = validMsg(name)
            bad[field] = WRONG[t]
            local ok = Schema.validate(bad)
            assert(ok == false, name .. "." .. field .. " wrong type must be rejected")
            local missing = validMsg(name)
            missing[field] = nil
            assert(Schema.validate(missing) == false, name .. "." .. field .. " missing must be rejected")
        end
        local extra = validMsg(name)
        extra.bogusField = 1
        assert(Schema.validate(extra) == false, name .. " unknown field must be rejected")
    end
end)

check("schema_rejects_non_table_and_unknown_type", function()
    assert(Schema.validate("x") == false, "non-table rejected")
    assert(Schema.validate({ type = "nope" }) == false, "unknown type rejected")
end)

print(string.format("test_shared: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end