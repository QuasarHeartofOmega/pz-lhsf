-- LHSF (Let's have some fun) | original mod & assets: see CREDITS.md
-- Server-safe config. NEVER PZAPI.ModOptions on the server: it is null there
-- (original crash: ZomboLewdTraits.lua:18). Client-side ModOptions reading is a
-- later slice and must stay behind isClient() + existence guards.
LHSF = LHSF or {}
LHSF.Options = {}

local DEFAULTS = {
    reachDist = 2.0,
    sceneTtlMs = 30000,
}

local values = {
    reachDist = DEFAULTS.reachDist,
    sceneTtlMs = DEFAULTS.sceneTtlMs,
}

function LHSF.Options.get(key)
    return values[key]
end

-- Server-authoritative override only; never driven by client messages.
function LHSF.Options.set(key, value)
    if values[key] == nil then
        error("unknown option: " .. tostring(key), 2)
    end
    values[key] = value
end

function LHSF.Options.reset()
    for k, v in pairs(DEFAULTS) do values[k] = v end
end

return LHSF.Options