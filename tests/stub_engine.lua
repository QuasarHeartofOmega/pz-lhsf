-- LHSF (Let's have some fun) | original mod & assets: see CREDITS.md
-- Minimal Project Zomboid engine stub for behavioral tests (lua5.1).
-- Controllable clock, command logs, event bus. No real engine, no gameplay.
Stub = { mode = "server", sentClient = {}, sentServer = {} }

local clock = 0

local function eventBus()
    local bus = { handlers = {} }
    function bus.Add(fn)
        bus.handlers[#bus.handlers + 1] = fn
    end
    function bus.Fire(...)
        for _, fn in ipairs(bus.handlers) do
            fn(...)
        end
    end
    return bus
end

Events = {
    OnClientCommand = eventBus(),
    OnServerCommand = eventBus(),
}

function Stub.time() return clock end
function Stub.advance(ms) clock = clock + ms end
function Stub.resetClock() clock = 0 end
function Stub.resetSent()
    Stub.sentClient = {}
    Stub.sentServer = {}
end

function getTimestampMs() return clock end

-- Side-aware globals: delegate to the current instance (S01) when present,
-- otherwise keep the legacy single-state behavior for pre-S01 tests.
function isClient()
    local c = Stub.current
    if c then return c.mode == "SP" or c.mode == "coop" end
    return Stub.mode == "client"
end

function isServer()
    local c = Stub.current
    if c then return true end -- SP/coop/dedicated all host a server state
    return Stub.mode == "server"
end

-- ENGINE_API §1: getPlayer() == nil on a dedicated server.
function getPlayer()
    local c = Stub.current
    if c then
        if c.mode == "dedicated" then return nil end
        return c.player
    end
    if Stub.mode == "server" then return nil end
    return { onlineId = -1 }
end

function sendClientCommand(module, command, args)
    local c = Stub.current
    if c then return c:clientCommand(module, command, args) end
    Stub.sentClient[#Stub.sentClient + 1] = { module = module, command = command, args = args }
end

function sendServerCommand(player, module, command, args)
    local c = Stub.current
    local log = c and c.sentServer or Stub.sentServer
    log[#log + 1] = { player = player, module = module, command = command, args = args }
end

function getSquare(x, y, z)
    return { x = x, y = y, z = z }
end

-- B42 coop after "replacing dead player": getOnlineID() == -1 (proven by logs).
-- The stub reproduces this so tests prove identity does NOT depend on it.
function getOnlineID()
    local c = Stub.current
    if c then return c.player.onlineId end
    return -1
end

IsoPlayer = {}
function IsoPlayer.getOnlineID() return -1 end

IsoZombie = {}
function IsoZombie.getOnlineID() return -1 end

-- B42 registry APIs used by the original asset 42/media/registries.lua.
-- The stub records registrations so tests can assert the zombolewd:* namespace.
Stub.registered = { traits = {}, bodyLocations = {}, itemTags = {} }

CharacterTrait = {}
function CharacterTrait.register(id)
    Stub.registered.traits[#Stub.registered.traits + 1] = id
    return { id = id }
end

ItemBodyLocation = {}
function ItemBodyLocation.register(id)
    Stub.registered.bodyLocations[#Stub.registered.bodyLocations + 1] = id
    return { id = id }
end

ItemTag = {}
function ItemTag.register(id)
    Stub.registered.itemTags[#Stub.registered.itemTags + 1] = id
    return { id = id }
end

-- S01: instance-based engine model reproducing ENGINE_API §1–§9.
-- Anchors: Stub.new, Stub:tick, Stub:kill, Stub:reconnect, Stub:setServerMode.
Stub.current = nil

local ACTOR = {}
ACTOR.__index = ACTOR

function ACTOR:queueAction(action)
    self.queue[#self.queue + 1] = action
end

function ACTOR:hasAction()
    return #self.queue > 0
end

function ACTOR:hasActionType(actionType)
    for _, action in ipairs(self.queue) do
        if action.type == actionType then return true end
    end
    return false
end

-- Lesson u1: isBusy must check hasActionType, not mere action presence.
function ACTOR:isBusy(actionType)
    return self:hasActionType(actionType)
end

function Stub.new(opts)
    local self = setmetatable({}, { __index = Stub })
    local mode = (opts and opts.mode) or "coop"
    if mode ~= "SP" and mode ~= "coop" and mode ~= "dedicated" then
        error("Stub.new: unknown mode " .. tostring(mode))
    end
    self.mode = mode
    -- ENGINE_API §1: three separate Lua states; writes never leak across them.
    self.client = {}
    self.server = {}
    self.shared = {}
    self.sentClient = {}
    self.sentServer = {}
    self.actors = {}
    self.zombies = {}
    self.tickCount = 0
    self.coordWrites = 0
    self.coordWritesThisTick = 0
    self.zombieScans = 0
    self.onlineIdSeq = 26905
    self.handleSeq = 0
    self.serverHandler = nil
    -- ENGINE_API §4: ModOptions exists only in the client state; server = null.
    self.client.ModOptions = {}
    self.server.ModOptions = nil
    self.player = self:addActor("player")
    Stub.current = self
    Stub.mode = mode
    return self
end

function Stub:setServerMode(mode)
    if mode ~= "SP" and mode ~= "coop" and mode ~= "dedicated" then
        error("setServerMode: unknown mode " .. tostring(mode))
    end
    self.mode = mode
    Stub.mode = mode
    Stub.current = self
end

function Stub:addActor(name)
    self.handleSeq = self.handleSeq + 1
    local actor = setmetatable({
        name = name,
        -- R3: identity is the server handle; onlineId is a separate volatile field.
        handle = "srv-handle-" .. self.handleSeq,
        onlineId = self.onlineIdSeq,
        lastOnlineId = nil,
        dead = false,
        anim = nil,
        animTicks = 0,
        queue = {},
        x = 0, y = 0, z = 0,
    }, ACTOR)
    self.onlineIdSeq = self.onlineIdSeq + 2
    self.actors[#self.actors + 1] = actor
    return actor
end

-- ENGINE_API §2: death drops onlineId to -1; the server handle survives.
function Stub:kill(actor)
    actor.lastOnlineId = actor.onlineId
    actor.dead = true
    actor.onlineId = -1
    actor.anim = nil
    actor.animTicks = 0
    actor.queue = {}
end

-- ENGINE_API §2: reconnect issues a NEW onlineId (26905 -> 26907); handle unchanged.
function Stub:reconnect(actor)
    local base = actor.lastOnlineId or actor.onlineId
    actor.onlineId = base + 2
    actor.lastOnlineId = nil
    actor.dead = false
end

-- ENGINE_API §5: solo animation start is stored, reset after exactly 2 ticks (~35 ms).
function Stub:startAnim(actor, animName)
    actor.anim = animName
    actor.animTicks = 0
end

function Stub:tick()
    self.tickCount = self.tickCount + 1
    self.coordWritesThisTick = 0
    Stub.advance(17.5) -- 2 ticks ~ 35 ms
    for _, actor in ipairs(self.actors) do
        if actor.anim then
            actor.animTicks = actor.animTicks + 1
            if actor.animTicks >= 2 then
                actor.anim = nil
                actor.animTicks = 0
            end
        end
    end
end

-- R4 / lesson u3: stub counts coordinate writes so tests can demand 0 per tick.
function Stub:setCoords(actor, x, y, z)
    actor.x, actor.y, actor.z = x, y, z
    self.coordWrites = self.coordWrites + 1
    self.coordWritesThisTick = self.coordWritesThisTick + 1
end

-- ENGINE_API §9: full getZombieList scans are counted (no per-tick full scans).
function Stub:getZombieList()
    self.zombieScans = self.zombieScans + 1
    return self.zombies
end

-- ENGINE_API §5: ISTimedActionQueue.clear wipes queues (the S14 dressing hazard).
function Stub:clearQueue()
    for _, actor in ipairs(self.actors) do
        actor.queue = {}
    end
end

function Stub:onServerCommand(handler)
    self.serverHandler = handler
end

-- ENGINE_API §1: client commands in SP are logged but never executed.
function Stub:clientCommand(module, command, args)
    self.sentClient[#self.sentClient + 1] = { module = module, command = command, args = args }
    if self.mode == "SP" then return false end
    if self.serverHandler then self.serverHandler(module, command, args) end
    return true
end

-- ENGINE_API §4: reading ModOptions on the server side is a crash trap.
function Stub:serverModOptions()
    error("PZAPI.ModOptions is null on the server (ENGINE_API §4): server read trap")
end

PZAPI = setmetatable({}, {
    __index = function(_, key)
        if key ~= "ModOptions" then return nil end
        local c = Stub.current
        local serverOnly = (c and c.mode == "dedicated") or (not c and Stub.mode == "server")
        if serverOnly then
            error("PZAPI.ModOptions is null on the server (ENGINE_API §4): server read trap")
        end
        if c then return c.client.ModOptions end
        return {}
    end,
})

ISTimedActionQueue = {}
function ISTimedActionQueue.add(action)
    local c = Stub.current
    if c then c.player:queueAction(action) end
end
function ISTimedActionQueue.clear()
    local c = Stub.current
    if c then c:clearQueue() end
end

function getZombieList()
    local c = Stub.current
    if c then return c:getZombieList() end
    return {}
end