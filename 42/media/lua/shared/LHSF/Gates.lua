-- LHSF (Let's have some fun) | original mod & assets: see CREDITS.md
-- ALL gate predicates are defined ONLY here (enforced by CI guard).
-- Pure functions over actor snapshots {x, y, z, alive, consent}; no engine calls.
LHSF = LHSF or {}
LHSF.Gates = {}

-- Euclidean distance between snapshots, inclusive boundary.
function LHSF.Gates.reach(a, b, maxDist)
    local dx = a.x - b.x
    local dy = a.y - b.y
    local dz = (a.z or 0) - (b.z or 0)
    return math.sqrt(dx * dx + dy * dy + dz * dz) <= maxDist
end

function LHSF.Gates.alive(actor)
    return actor.alive == true
end

-- Explicit opt-in only; absence of consent is refusal.
function LHSF.Gates.consent(actor)
    return actor.consent == true
end

function LHSF.Gates.canStart(a, b, maxDist)
    return LHSF.Gates.alive(a) and LHSF.Gates.alive(b)
        and LHSF.Gates.consent(a) and LHSF.Gates.consent(b)
        and LHSF.Gates.reach(a, b, maxDist)
end

return LHSF.Gates