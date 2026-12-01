-- Crash ejection and the race harness.
--
-- The seatbelt itself is vanta-hud's (Config.Seatbelt.UseHud): this file reads it from there. Without
-- vanta-hud, set UseHud = false and the seatbelt key below is used instead.
--
-- In a hard crash an unbelted player can fly out; a belted one only in a very hard crash; one in a race
-- harness never does, but each crash wears the harness down (counted on the server).

local NO_BELT = { [8] = true, [13] = true, [14] = true } -- motorcycles, cycles, boats
local ownBelt = false
local harnessOn = false

local function hudBelt()
    return Config.Seatbelt.UseHud and GetResourceState('vanta-hud') == 'started'
end

local function isBelted()
    if hudBelt() then return exports['vanta-hud']:IsSeatbeltOn() end
    return ownBelt
end

local function setOwnBelt(on)
    ownBelt = on
    SetPedConfigFlag(PlayerPedId(), 32, not on) -- 32: can fly through the windscreen
    TriggerEvent('vanta-hud:client:SetSeatbelt', on) -- keeps a HUD's belt icon in step
    TriggerServerEvent('InteractSound_SV:PlayWithinDistance', 5.0, on and 'carbuckle' or 'carunbuckle', 0.25)
end

local function setHarness(on, uses)
    harnessOn = on
    if on and hudBelt() then TriggerEvent('vanta-hud:client:SetSeatbelt', true) end
    TriggerEvent('hud:client:UpdateHarness', on and uses or 0)
end

RegisterNetEvent('vanta-smallresources:client:Harness', setHarness)

local function ejectFromVehicle(vehicle, velocity)
    local ped = PlayerPedId()
    local coords = GetOffsetFromEntityInWorldCoords(vehicle, 1.0, 0.0, 1.0)
    SetEntityCoords(ped, coords.x, coords.y, coords.z, false, false, false, false)
    Wait(1)
    SetPedToRagdoll(ped, 5511, 5511, 0, false, false, false)
    SetEntityVelocity(ped, velocity.x * 4, velocity.y * 4, velocity.z * 4)
    local damage = math.ceil(GetEntitySpeed(ped) * 8)
    SetEntityHealth(ped, math.max(0, GetEntityHealth(ped) - damage))
end

--- What happens in a crash at `speed` km/h.
local function onCrash(vehicle, speed, velocity)
    if NO_BELT[GetVehicleClass(vehicle)] then return end
    local belted = isBelted()
    local roll = math.random(math.ceil(speed))
    local throw
    if harnessOn then
        throw = false
        TriggerServerEvent('vanta-smallresources:server:HarnessHit')
    elseif belted then
        throw = speed > 150 and roll > 150
    else
        throw = roll > 60
    end
    if throw then ejectFromVehicle(vehicle, velocity) end
end

-- Crash detection: a big drop in speed with body damage, checked every frame while moving fast
local function watchCrashes(vehicle)
    local lastSpeed, lastBody, velocity = 0.0, GetVehicleBodyHealth(vehicle), vector3(0, 0, 0)
    local cooldownUntil = 0
    while GetVehiclePedIsIn(PlayerPedId(), false) == vehicle do
        local speed = GetEntitySpeed(vehicle) * 3.6
        local body = GetVehicleBodyHealth(vehicle)
        local now = GetGameTimer()
        if now > cooldownUntil and lastSpeed > 110 and speed < lastSpeed * 0.75 and lastBody - body > 0 then
            cooldownUntil = now + 2000
            SetVehicleEngineOn(vehicle, false, true, true)
            onCrash(vehicle, lastSpeed, velocity)
        elseif body < 350.0 and lastBody >= 350.0 then
            SetVehicleEngineOn(vehicle, false, true, true) -- badly damaged: stalls
        end
        lastSpeed, lastBody, velocity = speed, body, GetEntityVelocity(vehicle)
        Wait(speed > 60 and 0 or 100)
    end
end

Small.OnVehicle('enter', function(vehicle)
    SetPedHelmet(PlayerPedId(), false)
    watchCrashes(vehicle)
end)

Small.OnVehicle('leave', function()
    SetPedHelmet(PlayerPedId(), true)
    if ownBelt then setOwnBelt(false) end
    if harnessOn then
        setHarness(false)
        TriggerServerEvent('vanta-smallresources:server:HarnessOff')
    end
end)

-- Own seatbelt key, only without vanta-hud's
if not Config.Seatbelt.UseHud then
    RegisterCommand('toggleseatbelt', function()
        local ped = PlayerPedId()
        if not IsPedInAnyVehicle(ped, false) or IsPauseMenuActive() then return end
        if NO_BELT[GetVehicleClass(GetVehiclePedIsUsing(ped))] or harnessOn then return end
        setOwnBelt(not ownBelt)
    end, false)
    RegisterKeyMapping('toggleseatbelt', 'Toggle Seatbelt', 'keyboard', Config.Seatbelt.key)

    -- while buckled, the exit key does nothing
    CreateThread(function()
        while true do
            if ownBelt or harnessOn then
                DisableControlAction(0, 75, true)
                DisableControlAction(27, 75, true)
                Wait(0)
            else
                Wait(250)
            end
        end
    end)
end

exports('HasHarness', function() return harnessOn end)
exports('HasSeatbeltOn', function() return isBelted() or harnessOn end)
