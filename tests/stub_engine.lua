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
function isClient() return Stub.mode == "client" end
function isServer() return Stub.mode == "server" end

function sendClientCommand(module, command, args)
    Stub.sentClient[#Stub.sentClient + 1] = { module = module, command = command, args = args }
end

function sendServerCommand(player, module, command, args)
    Stub.sentServer[#Stub.sentServer + 1] = { player = player, module = module, command = command, args = args }
end

function getSquare(x, y, z)
    return { x = x, y = y, z = z }
end

-- B42 coop after "replacing dead player": getOnlineID() == -1 (proven by logs).
-- The stub reproduces this so tests prove identity does NOT depend on it.
function getOnlineID() return -1 end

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