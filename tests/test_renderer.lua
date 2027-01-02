-- LHSF (Let's have some fun) | original mod & assets: see CREDITS.md
-- S06: Renderer. Behavioral tests on the stub engine (R1), no grep assertions.
-- Acceptance (PHASE1 S06): (a) a foreign mirror mutates no foreign actor;
-- (b) the per-frame coordinate write counter stays 0; (c) the own actor's
-- animation lives > 2 ticks while the lease is renewed. Anchors:
-- Renderer.onMirror / Renderer.applyOwnActor / Renderer.render.
dofile("tests/stub_engine.lua")
dofile("tests/harness.lua")
H.loadSkeleton()
dofile("42/media/lua/server/LHSF/Registry.lua")
dofile("42/media/lua/server/LHSF/Commands.lua")
-- B42_API §6 (T1+T3): the verified client tick hook the renderer registers on.
local updateHandlers = {}
Events.OnPlayerUpdate = { Add = function(fn) updateHandlers[#updateHandlers + 1] = fn end }
dofile("42/media/lua/client/LHSF/Renderer.lua")
dofile("42/media/lua/client/LHSF/Net.lua")

local R = LHSF.Registry
local Net = LHSF.Net
local SN = LHSF.ServerNet
local Rd = LHSF.Renderer
local ANIM = "zombolewd:scene_a"

local function fresh(mode)
    local s = Stub.new({ mode = mode or "coop" })
    R.reset()
    LHSF.Commands.reset()
    LHSF.Options.reset()
    Net.reset()
    Rd.reset()
    Rd.effects = { anim = function(actor, id) Stub.current:startAnim(actor, id) end }
    Stub.resetClock()
    Stub.resetSent()
    return s
end

local function pair(s)
    local a, b = s.player, s:addActor("p2")
    a.x, a.y, a.z = 0, 0, 0
    b.x, b.y, b.z = 3, 0, 0
    local ha = R.issueHandle(a, a.onlineId, "player")
    local hb = R.issueHandle(b, b.onlineId, "player")
    local sc = R.create({
        participants = { ha, hb }, origin = { x = 0, y = 0, z = 0 },
        animId = ANIM, slots = { [ha] = 0, [hb] = 1 },
    })
    return a, b, ha, hb, sc
end

-- The wire payload is built by the real server transport, not hand-written.
-- Broadcast uses the 3-arg sendServerCommand(module, command, args) form, which
-- the stub logs with the payload in .command (B42_API §5 broadcast form).
local function mirrorOf(s, sc)
    SN.mirror(sc)
    local entry = s.sentServer[#s.sentServer]
    local wire = entry.args or entry.command
    Net.onServerCommand("LHSF", "mirror", wire)
    return wire
end

local function welcome(handle)
    Net.onServerCommand("LHSF", "welcome", {
        protocol = LHSF.Version.PROTOCOL, version = LHSF.Version.VERSION, handle = handle,
    })
end

local function toRunning(sc, ha)
    R.transition(sc.key, "accepted", ha)
    R.transition(sc.key, "staging", ha)
    R.transition(sc.key, "running", ha)
end

H.check(type(Rd.onMirror) == "function", "anchor Renderer.onMirror")
H.check(type(Rd.applyOwnActor) == "function", "anchor Renderer.applyOwnActor")
H.check(type(Rd.render) == "function", "anchor Renderer.render")
H.eq(#updateHandlers, 1, "render registered on Events.OnPlayerUpdate (B42_API §6)")

-- onMirror validates the canonical Mirror and keeps a LOCAL COPY (R2).
local s = fresh("coop")
local a, b, ha, hb, sc = pair(s)
welcome(ha)
H.check(not Rd.onMirror(nil), "onMirror rejects a non-table")
H.check(not Rd.onMirror({ sceneKey = sc.key, state = "running", actors = { ha, hb } }),
    "onMirror rejects a mirror without ttlMs")
H.check(not Rd.onMirror({ sceneKey = sc.key, state = "active", actors = { ha, hb }, ttlMs = 1 }),
    "onMirror rejects a state outside SCENE_MODEL §2")
H.check(next(Rd.mirrors) == nil, "invalid mirrors store nothing")
local wire = mirrorOf(s, sc)
H.check(Rd.mirrors[sc.key] ~= nil, "canonical mirror stored")
H.check(Rd.mirrors[sc.key] ~= wire, "local copy, not the server table")
H.check(Rd.mirrors[sc.key].actors ~= sc.participants, "participants copied too")
wire.state = "running"
H.eq(Rd.mirrors[sc.key].state, "proposed", "server mutation does not leak into the copy")

-- (a) a scene we do not participate in writes nobody; foreign actors refused.
s = fresh("coop")
a, b, ha, hb, sc = pair(s)
welcome(ha)
local c, d = s:addActor("p3"), s:addActor("p4")
local hc = R.issueHandle(c, c.onlineId, "player")
local hd = R.issueHandle(d, d.onlineId, "player")
local foreign = R.create({ participants = { hc, hd }, origin = { x = 5, y = 5, z = 0 }, animId = ANIM })
R.transition(foreign.key, "accepted", hc)
R.transition(foreign.key, "staging", hc)
mirrorOf(s, foreign)
for _ = 1, 6 do Rd.render(); s:tick() end
H.check(c.anim == nil and d.anim == nil, "foreign scene animates nobody (R2)")
H.eq(s.coordWrites, 0, "foreign scene writes no coordinates")
H.check(Rd.leases[foreign.key] == nil, "no lease for a non-participant scene")
H.check(Rd.applyOwnActor(Rd.mirrors[foreign.key], c, hc) == false, "foreign handle refused")
H.check(Rd.applyOwnActor(Rd.mirrors[foreign.key], a, ha) == false, "own actor refused when not a participant")
H.check(c.anim == nil and a.anim == nil, "refused calls wrote nothing")

-- (a)+(b)+(c) on our own scene: the other participant stays read-only.
s = fresh("coop")
a, b, ha, hb, sc = pair(s)
welcome(ha)
toRunning(sc, ha)
mirrorOf(s, sc)
local bx, by, bz = b.x, b.y, b.z
for _ = 1, 6 do Rd.render(); s:tick() end
H.eq(b.x, bx, "other participant x untouched (R2)")
H.eq(b.y, by, "other participant y untouched (R2)")
H.eq(b.z, bz, "other participant z untouched (R2)")
H.check(b.anim == nil, "other participant never animated (R2)")
H.check(Rd.applyOwnActor(Rd.mirrors[sc.key], b, hb) == false, "applyOwnActor refuses a foreign actor")
H.check(b.anim == nil, "refused foreign actor still untouched")

-- (b) zero coordinate writes in EVERY state of the machine, tick after tick.
s = fresh("coop")
a, b, ha, hb, sc = pair(s)
welcome(ha)
mirrorOf(s, sc)
for _, st in ipairs({ "accepted", "staging", "running", "closing", "closed" }) do
    H.check(R.transition(sc.key, st, ha), "server transition -> " .. st)
    mirrorOf(s, sc)
    for _ = 1, 5 do
        Rd.render()
        s:tick()
        H.eq(s.coordWritesThisTick, 0, "no per-frame coord write in " .. st)
    end
    if st == "staging" then
        H.check(Rd.placement[sc.key] ~= nil, "staging records the server placement intent")
        H.eq(Rd.placement[sc.key].slot, 0, "slot read from scene.slots (u10)")
        H.eq(Rd.placement[sc.key].origin.x, 0, "origin read from the server scene")
    end
end
H.eq(s.coordWrites, 0, "total coordinate writes == 0 (R4, lessons 2/5)")

-- (c) the engine drops a solo animation after 2 ticks; the lease keeps it alive.
s = fresh("coop")
a, b, ha, hb, sc = pair(s)
welcome(ha)
toRunning(sc, ha)
mirrorOf(s, sc)
Stub.current:startAnim(a, ANIM)
s:tick(); s:tick()
H.check(a.anim == nil, "engine drops the solo animation after 2 ticks (ENGINE_API §5)")
for _ = 1, 6 do
    updateHandlers[1]()
    s:tick()
end
H.check(a.anim ~= nil, "own animation alive > 2 ticks with an active lease")
H.eq(a.anim, ANIM, "animId comes from the server scene (R7)")
H.check(Rd.leases[sc.key].ticks >= 6, "lease renewed every tick")
H.eq(s.coordWrites, 0, "animation holding writes no coordinates (R4)")
R.close(sc.key, ha, "abort")
mirrorOf(s, sc)
Rd.render()
H.check(Rd.leases[sc.key] == nil, "lease dropped when the scene closes")
H.check(Rd.placement[sc.key] == nil, "placement intent dropped on close")
s:tick(); s:tick()
H.check(a.anim == nil, "animation not held after close")

-- R8: one holding mechanism — renewal delegates to LHSF.Lease (S12) when present.
s = fresh("coop")
a, b, ha, hb, sc = pair(s)
welcome(ha)
toRunning(sc, ha)
mirrorOf(s, sc)
local renewCalls, animCalls = 0, 0
LHSF.Lease = { renew = function() renewCalls = renewCalls + 1; return true end }
Rd.effects = { anim = function() animCalls = animCalls + 1 end }
Rd.render()
H.eq(renewCalls, 1, "renewal delegated to the single lease (R8)")
H.eq(animCalls, 0, "no second holding mechanism (R8)")
LHSF.Lease = nil
Rd.effects = nil
H.check(Rd.renewLease(sc.key, a) == false, "unbound effect port writes nothing (R13)")

-- No handshake handle / dedicated server: the renderer stays inert.
s = fresh("coop")
a, b, ha, hb, sc = pair(s)
toRunning(sc, ha)
mirrorOf(s, sc)
H.eq(Rd.render(), 0, "render without own handle does nothing")
H.check(Rd.leases[sc.key] == nil, "no lease without own handle")
s = fresh("dedicated")
a, b, ha, hb, sc = pair(s)
welcome(ha)
toRunning(sc, ha)
mirrorOf(s, sc)
H.check(getPlayer() == nil, "dedicated has no local player (ENGINE_API §1)")
H.eq(Rd.render(), 0, "dedicated render writes nothing")
H.eq(s.coordWrites, 0, "dedicated writes no coordinates")

-- SP: same rendering path, no client command on the wire.
s = fresh("SP")
a, b, ha, hb, sc = pair(s)
welcome(ha)
toRunning(sc, ha)
mirrorOf(s, sc)
Stub.resetSent()
for _ = 1, 4 do Rd.render(); s:tick() end
H.eq(#s.sentClient, 0, "SP renderer transmits no client command")
H.check(a.anim ~= nil, "SP own animation held")
H.eq(s.coordWrites, 0, "SP writes no coordinates (R4)")

H.finish()
