-- LHSF (Let's have some fun) | original mod & assets: see CREDITS.md
-- Behavioral tests: gate predicates (defined only in Gates.lua).
dofile("tests/stub_engine.lua")
dofile("tests/harness.lua")
H.loadSkeleton()

local G = LHSF.Gates

local function snap(x, y, opts)
    local s = { x = x, y = y, z = 0, alive = true, consent = true }
    for k, v in pairs(opts or {}) do s[k] = v end
    return s
end

H.check(G.reach(snap(0, 0), snap(2, 0), 2.0), "reach: boundary distance is allowed (inclusive)")
H.check(not G.reach(snap(0, 0), snap(2.01, 0), 2.0), "reach: beyond boundary refused")
H.check(G.reach(snap(0, 0), snap(0, 0), 0), "reach: same square, zero budget")
H.check(not G.reach(snap(0, 0, { z = 0 }), snap(0, 0, { z = 3 }), 2.0), "reach: floor difference counts")

H.check(G.alive(snap(0, 0)), "alive: true snapshot passes")
H.check(not G.alive(snap(0, 0, { alive = false })), "alive: dead snapshot refused")
H.check(not G.alive({ x = 0, y = 0 }), "alive: missing flag is refusal")

H.check(G.consent(snap(0, 0)), "consent: explicit opt-in passes")
H.check(not G.consent(snap(0, 0, { consent = false })), "consent: explicit refusal")
H.check(not G.consent({ x = 0, y = 0, alive = true }), "consent: absence is refusal (default deny)")

H.check(G.canStart(snap(0, 0), snap(1, 0), 2.0), "canStart: all gates pass")
H.check(not G.canStart(snap(0, 0), snap(50, 0), 2.0), "canStart: distance refusal")
H.check(not G.canStart(snap(0, 0, { alive = false }), snap(1, 0), 2.0), "canStart: dead initiator refused")
H.check(not G.canStart(snap(0, 0), snap(1, 0, { alive = false }), 2.0), "canStart: dead target refused")
H.check(not G.canStart(snap(0, 0, { consent = false }), snap(1, 0), 2.0), "canStart: no consent refused")
H.check(not G.canStart(snap(0, 0), snap(1, 0, { consent = false }), 2.0), "canStart: target no consent refused")

H.finish()