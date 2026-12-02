-- Cruise control. Off by default (Config.Cruise.enabled): vanta-hud has its own.
if not Config.Cruise.enabled then return end

local NO_CRUISE = { [13] = true, [14] = true, [15] = true, [16] = true, [21] = true } -- cycles, boats, helicopters, planes, trains
local active = false

local function fuelOf(vehicle)
    for _, resource in ipairs({ 'vanta-fuel', 'LegacyFuel', 'qb-fuel', 'cdn-fuel', 'ps-fuel' }) do
        if GetResourceState(resource) == 'started' then
            local ok, fuel = pcall(function() return exports[resource]:GetFuel(vehicle) end)
            if ok and fuel then return fuel end
        end
    end
    return GetVehicleFuelLevel(vehicle)
end

local function stop()
    active = false
    TriggerEvent('seatbelt:client:ToggleCruise', false)
    Small.Notify(Lang:t('cruise.deactivated'), 'error')
end

local function start(vehicle)
    local ped = PlayerPedId()
    local speed = GetEntitySpeed(vehicle)
    if speed <= 0 or GetVehicleCurrentGear(vehicle) <= 0 then return end
    if fuelOf(vehicle) <= 10 then return Small.Notify(Lang:t('cruise.not_Enough_Fuel'), 'error') end
    active = true
    TriggerEvent('seatbelt:client:ToggleCruise', true)
    Small.Notify(Lang:t('cruise.activated'))
    CreateThread(function()
        while active and GetPedInVehicleSeat(vehicle, -1) == ped do
            -- checked every frame (the old version only checked once, when cruise was switched on)
            local turning = IsControlPressed(2, 76) or IsControlPressed(2, 63) or IsControlPressed(2, 64)
            local current = GetEntitySpeed(vehicle)
            if IsControlJustPressed(2, 72) or (not turning and current < speed - 1.5) then
                stop() -- braking, or slowed down by hitting something
                break
            end
            if IsControlJustPressed(1, 246) then speed = current end -- Y while cruising: keep the new speed
            if not turning and IsVehicleOnAllWheels(vehicle) and current < speed then
                SetVehicleForwardSpeed(vehicle, speed)
            end
            Wait(0)
        end
        active = false
    end)
end

RegisterCommand('togglecruise', function()
    local ped = PlayerPedId()
    local vehicle = GetVehiclePedIsIn(ped, false)
    if vehicle == 0 or GetPedInVehicleSeat(vehicle, -1) ~= ped or NO_CRUISE[GetVehicleClass(vehicle)] then return end
    if active then stop() else start(vehicle) end
end, false)

RegisterKeyMapping('togglecruise', 'Toggle Cruise Control', 'keyboard', Config.Cruise.key)
