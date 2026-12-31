-- LHSF (Let's have some fun) | original mod & assets: see CREDITS.md
-- Behavioral test harness: H.check / H.eq / H.finish.
-- H.finish reads VERSION (Version.lua) and cross-checks 42/VERSION.txt.
H = { passed = 0, failed = 0 }

function H.check(cond, name)
    if cond then
        H.passed = H.passed + 1
        print("ok   - " .. name)
    else
        H.failed = H.failed + 1
        print("FAIL - " .. name)
    end
end

function H.eq(got, want, name)
    H.check(got == want, name .. " (got " .. tostring(got) .. ", want " .. tostring(want) .. ")")
end

function H.loadSkeleton()
    dofile("42/media/lua/shared/LHSF/Version.lua")
    dofile("42/media/lua/shared/LHSF/Ids.lua")
    dofile("42/media/lua/shared/LHSF/Schema.lua")
    dofile("42/media/lua/shared/LHSF/Gates.lua")
    dofile("42/media/lua/shared/LHSF/Options.lua")
    local rf = io.open("42/media/registries.lua", "r")
    if rf then
        rf:close()
        dofile("42/media/registries.lua")
    end
    dofile("42/media/lua/shared/LHSF/Traits.lua")
    LHSF.clock = getTimestampMs
end

function H.finish()
    local f = io.open("42/VERSION.txt", "r")
    local txt = f and f:read("*l") or nil
    if f then f:close() end
    H.check(txt == LHSF.Version.VERSION,
        "42/VERSION.txt matches Version.lua VERSION (" .. tostring(txt) .. " == " .. LHSF.Version.VERSION .. ")")
    print(string.format("%d passed, %d failed", H.passed, H.failed))
    if H.failed > 0 then
        os.exit(1)
    end
    os.exit(0)
end