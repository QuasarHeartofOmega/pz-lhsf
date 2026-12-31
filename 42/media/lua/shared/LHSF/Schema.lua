-- LHSF (Let's have some fun) | original mod & assets: see CREDITS.md
-- Protocol v1 message schema + strict field validator. Pure data, no engine calls.
LHSF = LHSF or {}
LHSF.Schema = {}

local SCHEMA = {
    hello           = { protocol = "number", version = "string" },
    welcome         = { protocol = "number", version = "string", handle = "string" },
    refused         = { reason = "string" },
    ["scene.request"] = { target = "string" },
    ["scene.state"]   = { sceneKey = "string", state = "string", actors = "table", ttlMs = "number" },
    ["scene.close"]   = { sceneKey = "string" },
    ["scene.finish"]  = { sceneKey = "string" },
}

LHSF.Schema.TYPES = SCHEMA

-- Returns ok, err. Rejects: non-table, unknown type, missing/typed-wrong/unknown fields.
function LHSF.Schema.validate(msg)
    if type(msg) ~= "table" then
        return false, "message must be a table"
    end
    local spec = SCHEMA[msg.type]
    if not spec then
        return false, "unknown message type: " .. tostring(msg.type)
    end
    for field, expected in pairs(spec) do
        local v = msg[field]
        if v == nil then
            return false, "missing field: " .. field
        end
        if type(v) ~= expected then
            return false, "field " .. field .. " must be " .. expected
        end
    end
    for field in pairs(msg) do
        if field ~= "type" and spec[field] == nil then
            return false, "unknown field: " .. tostring(field)
        end
    end
    return true
end

return LHSF.Schema