-- ── Tackle ─────────────────────────────────────────────────────────────────
-- The client says who it tackled; the server checks they're actually next to each other.

local lastTackle = {}

RegisterNetEvent('vanta-smallresources:server:Tackle', function(target)
    local src = source
    target = tonumber(target)
    if not target or target == src or GetPlayerPed(target) == 0 then return end
    local now = GetGameTimer()
    if lastTackle[src] and now - lastTackle[src] < 3000 then return end
    if #(GetEntityCoords(GetPlayerPed(src)) - GetEntityCoords(GetPlayerPed(target))) > 3.0 then return end
    lastTackle[src] = now
    TriggerClientEvent('vanta-smallresources:client:GetTackled', target)
end)

-- ── /id ────────────────────────────────────────────────────────────────────

Core.Commands.Add('id', Lang:t('commands.id'), {}, false, function(source)
    Small.Notify(source, 'ID: ' .. source)
end)

-- ── Race harness ───────────────────────────────────────────────────────────
-- Uses are counted on the server, on the item in the slot that was used.

local harness = {} -- [src] = slot of the harness being worn
local lastHarnessHit = {}

local function harnessSlotItem(src, slot)
    local item = Small.Inventory():GetItemBySlot(src, slot)
    if item and item.name == 'harness' then return item end
end

local function setHarnessUses(src, slot, uses)
    local item = harnessSlotItem(src, slot)
    if not item then return false end
    if uses <= 0 then
        Small.Inventory():RemoveItem(src, 'harness', 1, slot, 'vanta-smallresources:harness-worn-out')
        Small.ItemBox(src, 'harness', 'remove')
        return false
    end
    local info = item.info or {}
    info.uses = uses
    Small.Inventory():SetItemData(src, 'harness', 'info', info, slot)
    return true
end

local function inHarnessVehicle(src)
    local vehicle = GetVehiclePedIsIn(GetPlayerPed(src), false)
    if vehicle == 0 then return false end
    local kind = GetVehicleType(vehicle)
    return kind ~= 'bike' and kind ~= 'boat' and kind ~= 'submarine'
end

Core.Functions.CreateUseableItem('harness', function(source, item)
    local src = source
    if harness[src] then
        Small.StartUse(src, 'harness_off', 5000, function()
            harness[src] = nil
            TriggerClientEvent('vanta-smallresources:client:Harness', src, false)
        end)
        return
    end
    if not inHarnessVehicle(src) then
        return Small.Notify(src, Lang:t('seatbelt.no_car'), 'error')
    end
    local slot = item.slot
    Small.StartUse(src, 'harness_on', 5000, function()
        local current = harnessSlotItem(src, slot)
        if not current or not inHarnessVehicle(src) then return end
        local uses = (current.info and tonumber(current.info.uses) or Config.HarnessUses) - 1
        if not setHarnessUses(src, slot, uses) then return end
        harness[src] = slot
        TriggerClientEvent('vanta-smallresources:client:Harness', src, true, uses)
    end)
end)

-- a crash while wearing the harness wears it down
RegisterNetEvent('vanta-smallresources:server:HarnessHit', function()
    local src = source
    local slot = harness[src]
    if not slot then return end
    local now = GetGameTimer()
    if lastHarnessHit[src] and now - lastHarnessHit[src] < 2000 then return end
    lastHarnessHit[src] = now
    local item = harnessSlotItem(src, slot)
    local uses = (item and item.info and tonumber(item.info.uses) or 1) - 1
    if not item or not setHarnessUses(src, slot, uses) then
        harness[src] = nil
        TriggerClientEvent('vanta-smallresources:client:Harness', src, false)
        return
    end
    TriggerClientEvent('vanta-smallresources:client:Harness', src, true, uses)
end)

RegisterNetEvent('vanta-smallresources:server:HarnessOff', function()
    harness[source] = nil
end)

-- ── Carwash ────────────────────────────────────────────────────────────────

local function nearCarwash(src)
    for _, location in pairs(Config.CarWash.locations) do
        if Small.DistanceTo(src, location.coords) < math.max(location.length, location.width) + 5.0 then
            return true
        end
    end
    return false
end

RegisterNetEvent('vanta-smallresources:server:WashCar', function()
    local src = source
    local Player = Core.Functions.GetPlayer(src)
    if not Player or not nearCarwash(src) then return end
    local price = Config.CarWash.defaultPrice
    if Player.Functions.RemoveMoney('cash', price, 'car-washed') or Player.Functions.RemoveMoney('bank', price, 'car-washed') then
        TriggerClientEvent('vanta-smallresources:client:WashCar', src)
    else
        Small.Notify(src, Lang:t('wash.not_enough_money'), 'error')
    end
end)

-- ── Player count (Discord rich presence) ───────────────────────────────────

Core.Functions.CreateCallback('vanta-smallresources:server:GetCurrentPlayers', function(_, cb)
    cb(#GetPlayers())
end)

AddEventHandler('playerDropped', function()
    local src = source
    lastTackle[src], harness[src], lastHarnessHit[src] = nil, nil, nil
end)
