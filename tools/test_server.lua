-- Exploit and regression tests for vanta-smallresources' server code, run with stock Lua 5.4 against
-- fake FiveM natives, a fake Vanta Core and a fake inventory.
-- Usage (from the repo root): lua tools/test_server.lua
local failures, passes = 0, 0
local realPrint = print
local function check(name, cond, detail)
    if cond then
        passes = passes + 1
    else
        failures = failures + 1
        realPrint('FAIL ' .. name .. (detail ~= nil and (': ' .. tostring(detail)) or ''))
    end
end
print = function() end

-- ── loading CfxLua files with stock Lua ──
local function toPlainLua(src)
    src = src:gsub('`([^`\n]*)`', "joaat('%1')")
    src = src:gsub('([%w_%.%[%]\'"]+)%s*([%+%-%*/])=%s*', '%1 = %1 %2 ')
    return src
end
local function loadFile(path)
    local f = assert(io.open(path, 'rb'))
    local src = f:read('a')
    f:close()
    assert(load(toPlainLua(src), '@' .. path, 't'))()
end

-- ── fake world ──
local vecMeta = {}
vecMeta.__index = vecMeta
vecMeta.__sub = function(a, b) return setmetatable({ x = a.x - b.x, y = a.y - b.y, z = (a.z or 0) - (b.z or 0) }, vecMeta) end
vecMeta.__len = function(v) return math.sqrt(v.x * v.x + v.y * v.y + v.z * v.z) end
function vector3(x, y, z) return setmetatable({ x = x, y = y, z = z }, vecMeta) end
vec3, vector4 = vector3, function(x, y, z) return vector3(x, y, z) end
function joaat(s) return #s end

local now = 0
local positions, armour, inVehicle = {}, {}, {}
local sent = {}
function GetGameTimer() return now end
function GetPlayerPed(src) return positions[src] and src or 0 end
function GetEntityCoords(ped) return positions[ped] or vector3(0, 0, 0) end
function GetPedArmour(ped) return armour[ped] or 0 end
function SetPedArmour(ped, value) armour[ped] = value end
function GetVehiclePedIsIn(ped) return inVehicle[ped] and 900 + ped or 0 end
function GetVehicleType(vehicle) for ped, kind in pairs(inVehicle) do if 900 + ped == vehicle then return kind end end end
function GetPlayers() return { '1', '2', '3' } end
function GetPlayerName(src) return 'Player' .. src end
function GetPlayerIdentifierByType() return nil end
function GetConvar(_, default) return default end
function GetResourceState() return 'missing' end
function GetInvokingResource() return nil end
function GetCurrentResourceName() return 'vanta-smallresources' end
function TriggerClientEvent(name, target, ...) sent[#sent + 1] = { name = name, target = target, args = { ... } } end
local localHandlers = {}
function TriggerEvent(name, ...)
    for _, fn in ipairs(localHandlers[name] or {}) do fn(...) end
end
function AddEventHandler(name, fn)
    localHandlers[name] = localHandlers[name] or {}
    table.insert(localHandlers[name], fn)
end
local netHandlers = {}
function RegisterNetEvent(name, fn) netHandlers[name] = fn end
function CreateThread() end -- background loops are not run in tests
function SetTimeout() end
function Wait() end
function DropPlayer(src, reason) sent[#sent + 1] = { name = 'drop', target = src, args = { reason } } end
local httpPosts = {}
function PerformHttpRequest(url, _, method, body) httpPosts[#httpPosts + 1] = { url = url, method = method, body = body } end
json = { encode = function() return '{}' end }

-- fires a net event as if `src` sent it
local function fromClient(src, name, ...)
    local fn = netHandlers[name]
    if not fn then return false end
    _G.source = src
    fn(...)
    _G.source = nil
    return true
end
local function dropped(src)
    _G.source = src
    TriggerEvent('playerDropped')
    _G.source = nil
end

-- ── fake inventory ──
local inventories = {}
local inventory = {}
function inventory:RemoveItem(src, name, amount, slot)
    local items = inventories[src]
    local item = slot and items[slot]
    if not item then
        for s, it in pairs(items) do if it.name == name then item, slot = it, s break end end
    end
    if not item or item.name ~= name or item.amount < amount then return false end
    item.amount = item.amount - amount
    if item.amount <= 0 then items[slot] = nil end
    return true
end
function inventory:AddItem(src, name, amount)
    local items = inventories[src]
    for _, it in pairs(items) do
        if it.name == name then it.amount = it.amount + amount return true end
    end
    items[#items + 1] = { name = name, amount = amount, slot = #items + 1, info = {} }
    return true
end
function inventory:GetItemBySlot(src, slot) return inventories[src][slot] end
function inventory:SetItemData(src, name, key, value, slot)
    local item = inventories[src][slot]
    if not item or item.name ~= name then return false end
    item[key] = value
    return true
end
local function count(src, name)
    local n = 0
    for _, it in pairs(inventories[src]) do if it.name == name then n = n + it.amount end end
    return n
end

-- ── fake Vanta Core ──
local players = {}
local useable, callbacks, commands = {}, {}, {}
local Core = {
    Config = { Integrations = { Inventory = 'vanta-inventory' } },
    Shared = { Items = setmetatable({}, { __index = function(_, k) return { name = k } end }), Vehicles = {} },
    Functions = {},
    Commands = {},
}
function Core.Functions.GetPlayer(src) return players[src] end
function Core.Functions.CreateUseableItem(name, fn) useable[name] = fn end
function Core.Functions.CreateCallback(name, fn) callbacks[name] = fn end
function Core.Functions.GetPermission() return { admin = true } end
function Core.Commands.Add(name, _, _, _, fn) commands[name] = fn end

local function newPlayer(src, job)
    local p = { PlayerData = { source = src, metadata = { hunger = 50, thirst = 50 }, job = { name = job or 'unemployed' }, money = { cash = 100, bank = 0 } }, Functions = {} }
    function p.Functions.SetMetaData(key, value) p.PlayerData.metadata[key] = value end
    function p.Functions.RemoveMoney(kind, amount)
        if p.PlayerData.money[kind] < amount then return false end
        p.PlayerData.money[kind] = p.PlayerData.money[kind] - amount
        return true
    end
    players[src] = p
    positions[src] = vector3(src * 100, 0, 0) -- far apart unless a test moves them
    inventories[src] = {}
    return p
end

local registeredExports = {}
local resources = {
    ['vanta-core'] = { GetCoreObject = function() return Core end },
    ['vanta-inventory'] = inventory,
}
exports = setmetatable({}, {
    __call = function(_, name, fn) registeredExports[name] = fn end,
    __index = function(_, name) return resources[name] end,
})

-- ── load the resource ──
if io.open('../vanta-core/shared/locale.lua') then
    loadFile('../vanta-core/shared/locale.lua')
else -- vanta-core isn't next to this repo: a stand-in that returns the key
    Locale = { new = function() return { t = function(_, key) return key end } end }
end
loadFile('locales/en.lua')
loadFile('config.lua')
for _, path in ipairs({ 'lib/server.lua', 'server/afk.lua', 'server/consumables.lua', 'server/entities.lua', 'server/logs.lua', 'server/main.lua', 'server/timedjobs.lua' }) do
    loadFile(path)
end

local function lastSent(name, target)
    for i = #sent, 1, -1 do
        if sent[i].name == name and (not target or sent[i].target == target) then return sent[i] end
    end
end
local function use(src, name, slot)
    useable[name](src, inventories[src][slot] or { name = name, slot = slot })
    local start = lastSent('vanta-smallresources:client:StartUse', src)
    return start and start.args[1], start and start.args[3]
end
local function give(src, name, amount, info)
    local items = inventories[src]
    local slot = #items + 1
    items[slot] = { name = name, amount = amount or 1, slot = slot, info = info or {} }
    return slot
end

-- ── the old exploit events are gone ──
for _, name in ipairs({
    'consumables:server:addHunger', 'consumables:server:addThirst', 'consumables:server:AddParachute',
    'consumables:server:resetArmor', 'equip:harness', 'seatbelt:DoHarnessDamage', 'qb-log:server:CreateLog',
    'tackle:server:TacklePlayer', 'qb-carwash:server:washCar',
}) do
    check('removed net event ' .. name, netHandlers[name] == nil)
end

-- ── eating ──
do
    local p = newPlayer(1)
    local slot = give(1, 'sandwich', 2)
    local id, duration = use(1, 'sandwich', slot)
    check('eating starts a 5s use', id and duration == 5000, duration)
    now = now + 1000
    fromClient(1, 'vanta-smallresources:server:FinishUse', id, true)
    check('finishing after 1s does nothing', count(1, 'sandwich') == 2 and p.PlayerData.metadata.hunger == 50)

    id = use(1, 'sandwich', slot) -- the early finish ended the use, so it can start again
    now = now + 5000
    fromClient(1, 'vanta-smallresources:server:FinishUse', id + 100, true)
    check('a wrong use id does nothing', count(1, 'sandwich') == 2)
    fromClient(1, 'vanta-smallresources:server:FinishUse', id, true)
    local hunger = p.PlayerData.metadata.hunger
    check('finishing takes one sandwich', count(1, 'sandwich') == 1, count(1, 'sandwich'))
    check('hunger rises by 35-54', hunger >= 85 and hunger <= 100, hunger)
    fromClient(1, 'vanta-smallresources:server:FinishUse', id, true)
    check('the same use can\'t be finished twice', count(1, 'sandwich') == 1 and p.PlayerData.metadata.hunger == hunger)

    id = use(1, 'sandwich', slot)
    now = now + 6000
    fromClient(1, 'vanta-smallresources:server:FinishUse', id, false)
    check('cancelling keeps the item', count(1, 'sandwich') == 1)

    p.PlayerData.metadata.hunger = 90
    id = use(1, 'sandwich', slot)
    now = now + 5000
    fromClient(1, 'vanta-smallresources:server:FinishUse', id, true)
    check('hunger stops at 100', p.PlayerData.metadata.hunger == 100, p.PlayerData.metadata.hunger)

    -- item gone (dropped, given away) during the animation: no effect
    slot = give(1, 'water_bottle', 1)
    p.PlayerData.metadata.thirst = 10
    id = use(1, 'water_bottle', slot)
    inventories[1][slot] = nil
    now = now + 5000
    fromClient(1, 'vanta-smallresources:server:FinishUse', id, true)
    check('no drink, no thirst', p.PlayerData.metadata.thirst == 10, p.PlayerData.metadata.thirst)

    -- one use at a time
    slot = give(1, 'water_bottle', 2)
    local first = use(1, 'water_bottle', slot)
    sent = {}
    useable['water_bottle'](1, inventories[1][slot])
    check('a second use while busy is refused', lastSent('vanta-smallresources:client:StartUse', 1) == nil)
    now = now + 25000
    local second = use(1, 'water_bottle', slot)
    check('a use the client never answered stops blocking after a while', second and second ~= first)
    dropped(1)
end

-- ── amounts are rolled each time ──
do
    local p = newPlayer(2)
    local seen = {}
    local slot = give(2, 'water_bottle', 40)
    for _ = 1, 40 do
        p.PlayerData.metadata.thirst = 0
        local id = use(2, 'water_bottle', slot)
        now = now + 5000
        fromClient(2, 'vanta-smallresources:server:FinishUse', id, true)
        seen[p.PlayerData.metadata.thirst] = true
    end
    local distinct = 0
    for _ in pairs(seen) do distinct = distinct + 1 end
    check('water gives different amounts (rolled per use, not once at startup)', distinct > 3, distinct)
    dropped(2)
end

-- ── armour ──
do
    newPlayer(3)
    local slot = give(3, 'armor', 1)
    armour[3] = 80
    sent = {}
    useable['armor'](3, inventories[3][slot])
    check('armour refused when already armoured', lastSent('vanta-smallresources:client:StartUse', 3) == nil)
    armour[3] = 0
    local id = use(3, 'armor', slot)
    now = now + 5000
    fromClient(3, 'vanta-smallresources:server:FinishUse', id, true)
    check('armour is set by the server', armour[3] == 75 and count(3, 'armor') == 0, armour[3])
    check('armour is saved to metadata', players[3].PlayerData.metadata.armor == 75)

    sent = {}
    commands['resetarmor'](3)
    check('/resetarmor refused for non-police', lastSent('vanta-smallresources:client:StartUse', 3) == nil)
    players[3].PlayerData.job.name = 'police'
    commands['resetarmor'](3)
    check('/resetarmor refused without a heavy vest used', lastSent('vanta-smallresources:client:StartUse', 3) == nil)

    slot = give(3, 'heavyarmor', 1)
    armour[3] = 0
    id = use(3, 'heavyarmor', slot)
    now = now + 5000
    fromClient(3, 'vanta-smallresources:server:FinishUse', id, true)
    commands['resetarmor'](3)
    id = lastSent('vanta-smallresources:client:StartUse', 3).args[1]
    now = now + 2500
    fromClient(3, 'vanta-smallresources:server:FinishUse', id, true)
    check('/resetarmor gives the heavy vest back', count(3, 'heavyarmor') == 1 and armour[3] == 0)
    sent = {}
    commands['resetarmor'](3)
    check('...only once', lastSent('vanta-smallresources:client:StartUse', 3) == nil)
    dropped(3)
end

-- ── parachute ──
do
    newPlayer(4)
    sent = {}
    commands['resetparachute'](4)
    check('/resetparachute without a parachute gives nothing', lastSent('vanta-smallresources:client:StartUse', 4) == nil and count(4, 'parachute') == 0)
    local slot = give(4, 'parachute', 1)
    local id = use(4, 'parachute', slot)
    now = now + 5000
    fromClient(4, 'vanta-smallresources:server:FinishUse', id, true)
    check('using the parachute takes it', count(4, 'parachute') == 0)
    commands['resetparachute'](4)
    id = lastSent('vanta-smallresources:client:StartUse', 4).args[1]
    now = now + 40000
    fromClient(4, 'vanta-smallresources:server:FinishUse', id, true)
    check('packing an unused parachute gives it back', count(4, 'parachute') == 1)

    id = use(4, 'parachute', next(inventories[4]))
    now = now + 5000
    fromClient(4, 'vanta-smallresources:server:FinishUse', id, true)
    fromClient(4, 'vanta-smallresources:server:ParachuteUsed')
    sent = {}
    commands['resetparachute'](4)
    check('an opened parachute can\'t be packed back', lastSent('vanta-smallresources:client:StartUse', 4) == nil)
    dropped(4)
end

-- ── tackle ──
do
    newPlayer(5)
    newPlayer(6)
    sent = {}
    fromClient(5, 'vanta-smallresources:server:Tackle', 6)
    check('tackling someone across the map does nothing', lastSent('vanta-smallresources:client:GetTackled') == nil)
    positions[6] = vector3(501, 0, 0)
    fromClient(5, 'vanta-smallresources:server:Tackle', 6)
    check('tackling someone next to you works', lastSent('vanta-smallresources:client:GetTackled', 6) ~= nil)
    sent = {}
    now = now + 500
    fromClient(5, 'vanta-smallresources:server:Tackle', 6)
    check('tackles have a cooldown', lastSent('vanta-smallresources:client:GetTackled') == nil)
    fromClient(5, 'vanta-smallresources:server:Tackle', 5)
    check('you can\'t tackle yourself', lastSent('vanta-smallresources:client:GetTackled') == nil)
    dropped(5)
    dropped(6)
end

-- ── harness ──
do
    newPlayer(7)
    local slot = give(7, 'harness', 1)
    sent = {}
    useable['harness'](7, inventories[7][slot])
    check('harness needs a vehicle', lastSent('vanta-smallresources:client:StartUse', 7) == nil)
    inVehicle[7] = 'bike'
    useable['harness'](7, inventories[7][slot])
    check('no harness on a bike', lastSent('vanta-smallresources:client:StartUse', 7) == nil)

    fromClient(7, 'vanta-smallresources:server:HarnessHit')
    check('a crash without a harness on does nothing', inventories[7][slot].info.uses == nil)

    inVehicle[7] = 'automobile'
    local id = use(7, 'harness', slot)
    now = now + 5000
    fromClient(7, 'vanta-smallresources:server:FinishUse', id, true)
    check('putting the harness on uses one use', inventories[7][slot].info.uses == Config.HarnessUses - 1, inventories[7][slot].info.uses)

    fromClient(7, 'vanta-smallresources:server:HarnessHit')
    check('a crash wears it down', inventories[7][slot].info.uses == Config.HarnessUses - 2)
    fromClient(7, 'vanta-smallresources:server:HarnessHit')
    check('crash reports have a cooldown', inventories[7][slot].info.uses == Config.HarnessUses - 2)

    inventories[7][slot].info.uses = 1
    now = now + 3000
    fromClient(7, 'vanta-smallresources:server:HarnessHit')
    check('a worn-out harness is removed', count(7, 'harness') == 0)
    now = now + 3000
    fromClient(7, 'vanta-smallresources:server:HarnessHit')
    check('...and further crashes do nothing', count(7, 'harness') == 0)
    dropped(7)
end

-- ── carwash ──
do
    local p = newPlayer(8)
    sent = {}
    fromClient(8, 'vanta-smallresources:server:WashCar')
    check('no carwash far from a carwash', p.PlayerData.money.cash == 100 and lastSent('vanta-smallresources:client:WashCar') == nil)
    local loc = Config.CarWash.locations[1].coords
    positions[8] = vector3(loc.x, loc.y, loc.z)
    fromClient(8, 'vanta-smallresources:server:WashCar')
    check('carwash charges and washes', p.PlayerData.money.cash == 100 - Config.CarWash.defaultPrice and lastSent('vanta-smallresources:client:WashCar', 8) ~= nil)
    dropped(8)
end

-- ── logs ──
do
    check('logs: server-side event still works', localHandlers['qb-log:server:CreateLog'] ~= nil and localHandlers['vanta-log:server:CreateLog'] ~= nil)
    check('logs: CreateLog export', registeredExports['CreateLog'] ~= nil)
end

-- ── timed jobs ──
do
    local ran = {}
    local a = registeredExports['CreateTimedJob'](1, 0, function() ran[#ran + 1] = 'a' end)
    local b = registeredExports['CreateTimedJob'](2, 0, function() ran[#ran + 1] = 'b' end)
    local c = registeredExports['CreateTimedJob'](3, 0, function() ran[#ran + 1] = 'c' end)
    registeredExports['StopTimedJob'](b)
    registeredExports['ForceRunTimedJob'](a)
    registeredExports['ForceRunTimedJob'](b)
    registeredExports['ForceRunTimedJob'](c)
    check('stopping a timed job leaves the others', table.concat(ran, ',') == 'a,c', table.concat(ran, ','))
    local bad = registeredExports['CreateTimedJob'](4, 0, function() error('boom') end)
    local ok = pcall(registeredExports['ForceRunTimedJob'], bad)
    check('a failing timed job doesn\'t throw', ok)
end

-- ── exports ──
do
    local added = registeredExports['AddFood']('burger', { 20, 30 })
    check('AddFood registers a usable item', added and useable['burger'] ~= nil)
    check('AddFood refuses duplicates', registeredExports['AddFood']('burger', 10) == false)
    local p = newPlayer(9)
    registeredExports['AddHunger'](9, 30)
    check('AddHunger export', p.PlayerData.metadata.hunger == 80)
end

realPrint(('%d passed, %d failed'):format(passes, failures))
os.exit(failures == 0 and 0 or 1)
