-- Server helpers shared by the files in server/.

Core = exports['vanta-core']:GetCoreObject()
AddEventHandler('Vanta:Server:UpdateObject', function() Core = exports['vanta-core']:GetCoreObject() end)

Small = {}

--- The inventory resource vanta-core is set up with (vanta-inventory, or qb-inventory).
function Small.Inventory()
    return exports[Core.Config.Integrations.Inventory]
end

--- Shows the "item added/removed" popup.
function Small.ItemBox(src, itemName, kind, amount)
    local item = Core.Shared.Items[itemName]
    if item then
        TriggerClientEvent(Core.Config.Integrations.Inventory .. ':client:ItemBox', src, item, kind, amount or 1)
    end
end

function Small.Notify(src, text, kind, length)
    TriggerClientEvent('Vanta:Notify', src, text, kind, length)
end

--- A random whole number from a { min, max } range, or the number itself.
function Small.Roll(value)
    if type(value) == 'table' then return math.random(value[1], value[2] or value[1]) end
    return tonumber(value) or 0
end

--- Changes a needs value (hunger or thirst) by `amount`, kept between 0 and 100.
function Small.AddNeed(src, need, amount)
    local Player = Core.Functions.GetPlayer(src)
    if not Player or amount == 0 then return end
    local meta = Player.PlayerData.metadata
    local value = math.max(0, math.min(100, (tonumber(meta[need]) or 0) + amount))
    Player.Functions.SetMetaData(need, value)
    TriggerClientEvent('hud:client:UpdateNeeds', src, Player.PlayerData.metadata.hunger, Player.PlayerData.metadata.thirst)
end

function Small.RelieveStress(src, amount)
    if amount and amount > 0 and GetResourceState('vanta-hud') == 'started' then
        exports['vanta-hud']:RelieveStress(src, amount)
    end
end

--- Distance between a player and a point (or another player's ped).
function Small.DistanceTo(src, coords)
    local ped = GetPlayerPed(src)
    if ped == 0 then return math.huge end
    return #(GetEntityCoords(ped) - vector3(coords.x, coords.y, coords.z))
end

-- ── Timed uses ─────────────────────────────────────────────────────────────
-- Using an item (eating, putting on armour...) plays a progress bar on the client. The server decides
-- what happens and when: it starts the use, the client reports when the bar finished, and the server
-- checks that this use was started and has lasted long enough before it applies anything.

local pending = {} -- [src] = { id, key, started, duration, onFinish, onCancel }
local nextId = 0

--- Starts a timed use for a player. The client shows the progress bar for `key` (see client/consumables.lua).
--- @param src number
--- @param key string which progress bar to show
--- @param duration number milliseconds
--- @param onFinish fun(src: number) runs when the bar completes
--- @param extra table|nil sent to the client (for custom items: label, animation, prop)
--- @param onCancel fun(src: number)|nil
function Small.StartUse(src, key, duration, onFinish, extra, onCancel)
    local current = pending[src]
    if current and GetGameTimer() - current.started > current.duration + 15000 then
        current = nil -- the client never answered (crashed, or the bar was interrupted): let it go
    end
    if current then
        Small.Notify(src, Lang:t('consumables.busy'), 'error')
        return false
    end
    nextId += 1
    pending[src] = { id = nextId, key = key, started = GetGameTimer(), duration = duration, onFinish = onFinish, onCancel = onCancel }
    TriggerClientEvent('vanta-smallresources:client:StartUse', src, nextId, key, duration, extra)
    return true
end

function Small.IsBusy(src)
    return pending[src] ~= nil
end

RegisterNetEvent('vanta-smallresources:server:FinishUse', function(id, completed)
    local src = source
    local use = pending[src]
    if not use or use.id ~= id then return end
    pending[src] = nil
    if not completed then
        if use.onCancel then use.onCancel(src) end
        return
    end
    -- a little slack for network delay; finishing much sooner means the bar was skipped
    if GetGameTimer() - use.started < use.duration - 1000 then return end
    use.onFinish(src)
end)

AddEventHandler('playerDropped', function()
    pending[source] = nil
end)
