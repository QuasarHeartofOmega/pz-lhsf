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

-- Plan constants (PLAN.md «Константы плана», fixed in S03; change only via ADR).
-- Single source of the gate distances (R5): no other file may redefine them.
LHSF.Gates.APPROACH_DIST = 1.5 -- Euclid, same-z
LHSF.Gates.INTERACT_DIST = 3   -- Chebyshev, same-z
LHSF.Gates.BROAD_DIST = 12     -- Manhattan, z-agnostic

-- Approach gate: Euclidean <= 1.5 on the same z. Evaluate AFTER walkAdj (lesson u1).
function LHSF.Gates.approach(a, b)
    if (a.z or 0) ~= (b.z or 0) then return false end
    local dx, dy = a.x - b.x, a.y - b.y
    return math.sqrt(dx * dx + dy * dy) <= LHSF.Gates.APPROACH_DIST
end

-- Interact gate: Chebyshev <= 3 on the same z.
function LHSF.Gates.interact(a, b)
    if (a.z or 0) ~= (b.z or 0) then return false end
    return math.max(math.abs(a.x - b.x), math.abs(a.y - b.y)) <= LHSF.Gates.INTERACT_DIST
end

-- Broad gate: Manhattan <= 12, z-agnostic.
function LHSF.Gates.broad(a, b)
    local dx = math.abs(a.x - b.x)
    local dy = math.abs(a.y - b.y)
    local dz = math.abs((a.z or 0) - (b.z or 0))
    return dx + dy + dz <= LHSF.Gates.BROAD_DIST
end

-- isBusy via hasActionType (lesson u1), never mere action presence.
function LHSF.Gates.isBusy(actor, actionType)
    if type(actor.hasActionType) ~= "function" then return false end
    return actor:hasActionType(actionType) == true
end

return LHSF.Gates