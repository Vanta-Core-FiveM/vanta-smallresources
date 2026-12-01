-- Usable items: food, drinks, alcohol, drugs, armour, parachutes, fireworks, lockpicks, binoculars.
--
-- The server decides everything. Using an item starts a timed use (see Small.StartUse in lib/server.lua);
-- when the client's progress bar finishes, the server takes the item and applies the effect itself:
-- clients never send hunger, thirst or armour values, and can't ask for free items.

local armorWorn = {}      -- [src] = 'armor' | 'heavyarmor', so /resetarmor only gives back a vest that was used
local parachuteOn = {}    -- [src] = true while wearing a used parachute, so packing it gives one back
local alcoholDrinks = {}  -- [src] = { count, last } for the drunk effect

local function take(src, itemName, slot, reason)
    if not Small.Inventory():RemoveItem(src, itemName, 1, slot, reason) then return false end
    Small.ItemBox(src, itemName, 'remove')
    return true
end

--- Registers a usable item that plays a progress bar and then runs `effect`.
--- @param itemName string
--- @param key string progress bar preset on the client
--- @param duration number|table milliseconds, or { min, max }
--- @param effect fun(src: number, itemName: string)|nil
--- @param extra table|nil sent to the client with the bar
local function timedItem(itemName, key, duration, effect, extra)
    Core.Functions.CreateUseableItem(itemName, function(source, item)
        local src = source
        Small.StartUse(src, key, Small.Roll(duration), function()
            if not take(src, itemName, item.slot, 'vanta-smallresources:' .. key) then return end
            if effect then effect(src, itemName) end
            TriggerClientEvent('vanta-smallresources:client:Used', src, key, itemName)
        end, extra)
    end)
end

-- ── Food, drink, alcohol, custom ───────────────────────────────────────────

local function addEat(name)
    timedItem(name, 'eat', 5000, function(src)
        Small.AddNeed(src, 'hunger', Small.Roll(Config.Consumables.eat[name]))
        Small.RelieveStress(src, math.random(2, 4))
    end)
end

local function addDrink(name)
    timedItem(name, 'drink', 5000, function(src)
        Small.AddNeed(src, 'thirst', Small.Roll(Config.Consumables.drink[name]))
    end)
end

local function addAlcohol(name)
    timedItem(name, 'alcohol', { 3000, 6000 }, function(src)
        Small.AddNeed(src, 'thirst', Small.Roll(Config.Consumables.alcohol[name]))
        Small.RelieveStress(src, math.random(2, 4))
        local drinks = alcoholDrinks[src] or { count = 0 }
        -- one drink wears off every 15 minutes
        if drinks.last then drinks.count = math.max(0, drinks.count - math.floor((os.time() - drinks.last) / 900)) end
        drinks.count += 1
        drinks.last = os.time()
        alcoholDrinks[src] = drinks
        TriggerClientEvent('vanta-smallresources:client:Drunk', src, drinks.count)
    end)
end

local function addCustom(name)
    local data = Config.Consumables.custom[name]
    timedItem(name, 'custom', data.progress and data.progress.time or 5000, function(src)
        local replenish = data.replenish or {}
        if replenish.type then
            Small.AddNeed(src, replenish.type:lower(), Small.Roll(replenish.replenish))
        end
        if replenish.isAlcohol then
            local drinks = alcoholDrinks[src] or { count = 0 }
            drinks.count += 1
            drinks.last = os.time()
            alcoholDrinks[src] = drinks
            TriggerClientEvent('vanta-smallresources:client:Drunk', src, drinks.count)
        end
        if replenish.event then
            if replenish.server then
                TriggerEvent(replenish.event, src)
            else
                TriggerClientEvent(replenish.event, src)
            end
        end
    end, { progress = data.progress, animation = data.animation, prop = data.prop })
end

for name in pairs(Config.Consumables.eat) do addEat(name) end
for name in pairs(Config.Consumables.drink) do addDrink(name) end
for name in pairs(Config.Consumables.alcohol) do addAlcohol(name) end
for name in pairs(Config.Consumables.custom) do addCustom(name) end

-- ── Drugs ──────────────────────────────────────────────────────────────────

timedItem('joint', 'joint', 1500, function(src)
    Small.RelieveStress(src, Small.Roll(Config.RelieveWeedStress))
end)
timedItem('cokebaggy', 'coke', { 5000, 8000 })
timedItem('crack_baggy', 'crack', { 7000, 10000 })
timedItem('xtcbaggy', 'ecstasy', 3000)
timedItem('oxy', 'oxy', 2000)
timedItem('meth', 'meth', 1500)

-- ── Armour ─────────────────────────────────────────────────────────────────

local function armorItem(itemName, amount)
    Core.Functions.CreateUseableItem(itemName, function(source, item)
        local src = source
        if GetPedArmour(GetPlayerPed(src)) >= amount then
            return Small.Notify(src, Lang:t('consumables.armor_full'), 'error')
        end
        Small.StartUse(src, itemName, 5000, function()
            if not take(src, itemName, item.slot, 'vanta-smallresources:' .. itemName) then return end
            SetPedArmour(GetPlayerPed(src), amount)
            local Player = Core.Functions.GetPlayer(src)
            if Player then Player.Functions.SetMetaData('armor', amount) end -- kept across relogs
            armorWorn[src] = itemName
            TriggerClientEvent('vanta-smallresources:client:Used', src, itemName, itemName)
        end)
    end)
end

armorItem('armor', 75)
armorItem('heavyarmor', 100)

Core.Commands.Add('resetarmor', Lang:t('commands.resetarmor'), {}, false, function(source)
    local src = source
    local Player = Core.Functions.GetPlayer(src)
    if not Player or Player.PlayerData.job.name ~= 'police' then
        return Small.Notify(src, Lang:t('consumables.police_only'), 'error')
    end
    if armorWorn[src] ~= 'heavyarmor' then
        return Small.Notify(src, Lang:t('consumables.armor_empty'), 'error')
    end
    Small.StartUse(src, 'removearmor', 2500, function()
        if armorWorn[src] ~= 'heavyarmor' then return end
        armorWorn[src] = nil
        SetPedArmour(GetPlayerPed(src), 0)
        local Player = Core.Functions.GetPlayer(src)
        if Player then Player.Functions.SetMetaData('armor', 0) end
        Small.Inventory():AddItem(src, 'heavyarmor', 1, false, false, 'vanta-smallresources:resetarmor')
        Small.ItemBox(src, 'heavyarmor', 'add')
        TriggerClientEvent('vanta-smallresources:client:Used', src, 'removearmor')
    end)
end)

-- ── Parachute ──────────────────────────────────────────────────────────────

Core.Functions.CreateUseableItem('parachute', function(source, item)
    local src = source
    Small.StartUse(src, 'parachute', 5000, function()
        if not take(src, 'parachute', item.slot, 'vanta-smallresources:parachute') then return end
        parachuteOn[src] = true
        TriggerClientEvent('vanta-smallresources:client:Used', src, 'parachute')
    end)
end)

Core.Commands.Add('resetparachute', Lang:t('commands.resetparachute'), {}, false, function(source)
    local src = source
    if not parachuteOn[src] then
        return Small.Notify(src, Lang:t('consumables.no_parachute'), 'error')
    end
    Small.StartUse(src, 'packparachute', 40000, function()
        if not parachuteOn[src] then return end
        parachuteOn[src] = nil
        Small.Inventory():AddItem(src, 'parachute', 1, false, false, 'vanta-smallresources:resetparachute')
        Small.ItemBox(src, 'parachute', 'add')
        TriggerClientEvent('vanta-smallresources:client:Used', src, 'packparachute')
    end)
end)

-- the parachute was opened (or lost): packing it no longer gives one back
RegisterNetEvent('vanta-smallresources:server:ParachuteUsed', function()
    parachuteOn[source] = nil
end)

-- ── Fireworks, lockpicks, binoculars ───────────────────────────────────────

for _, name in ipairs(Config.Fireworks.items) do
    timedItem(name, 'firework', 3000)
end

Core.Functions.CreateUseableItem('lockpick', function(source)
    TriggerClientEvent('lockpicks:UseLockpick', source, false)
end)

Core.Functions.CreateUseableItem('advancedlockpick', function(source)
    TriggerClientEvent('lockpicks:UseLockpick', source, true)
end)

Core.Functions.CreateUseableItem('binoculars', function(source)
    TriggerClientEvent('binoculars:Toggle', source)
end)

AddEventHandler('playerDropped', function()
    local src = source
    armorWorn[src], parachuteOn[src], alcoholDrinks[src] = nil, nil, nil
end)

-- ── Exports: add items from other resources ────────────────────────────────
-- replenish is a number or a { min, max } range.

local function adder(category, register)
    return function(name, data)
        if Config.Consumables[category][name] ~= nil then return false, 'already added' end
        Config.Consumables[category][name] = data
        register(name)
        return true, 'success'
    end
end

exports('AddFood', adder('eat', addEat))
exports('AddDrink', adder('drink', addDrink))
exports('AddAlcohol', adder('alcohol', addAlcohol))
exports('AddCustom', adder('custom', addCustom))

-- Server-side needs changes for other resources (the old client events that set these were removed:
-- any client could set its own hunger and thirst with them).
exports('AddHunger', function(src, amount) Small.AddNeed(src, 'hunger', tonumber(amount) or 0) end)
exports('AddThirst', function(src, amount) Small.AddNeed(src, 'thirst', tonumber(amount) or 0) end)
