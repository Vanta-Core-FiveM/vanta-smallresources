-- World tweaks: blacklisted scenarios, no random cops or dispatch, pause-menu title, idle camera,
-- pistol whipping, blacklisted weapons, car radio.

CreateThread(function()
    while true do
        for _, scenarioType in ipairs(Config.BlacklistedScenarios.types) do
            SetScenarioTypeEnabled(scenarioType, false)
        end
        for _, scenarioGroup in ipairs(Config.BlacklistedScenarios.groups) do
            SetScenarioGroupEnabled(scenarioGroup, false)
        end
        Wait(10000)
    end
end)

-- Pause menu title
CreateThread(function()
    local mapText = Config.PauseMapText
    if mapText == '' or type(mapText) ~= 'string' then mapText = 'FiveM' end
    AddTextEntry('FE_THDR_GTAO', mapText)
end)

-- One-time settings
CreateThread(function()
    if Config.Disable.ambience then
        StartAudioScene('CHARACTER_CHANGE_IN_SKY_SCENE')
        SetAudioFlag('DisableFlightMusic', true)
    end
    SetAudioFlag('PoliceScannerDisabled', true)
    SetGarbageTrucks(false)
    SetCreateRandomCops(false)
    SetCreateRandomCopsNotOnScenarios(false)
    SetCreateRandomCopsOnScenarios(false)
    DistantCopCarSirens(false)

    -- no parked cars spawning around hospitals and police stations
    local areas = {
        { 335.2616, -1432.455, 46.51, 300.0 },  -- central Los Santos medical center
        { 441.8465, -987.99, 30.68, 500.0 },    -- Mission Row police station
        { 316.79, -592.36, 43.28, 300.0 },      -- Pillbox
        { -2150.44, 3075.99, 32.8, 500.0 },     -- military base (the old version had one corner's sign wrong)
        { -1108.35, 4920.64, 217.2, 300.0 },    -- nudist camp
        { -458.24, 6019.81, 31.34, 300.0 },     -- Paleto police station
        { 1854.82, 3679.4, 33.82, 300.0 },      -- Sandy Shores police station
        { -724.46, -1444.03, 5.0, 300.0 },      -- helipad
    }
    for _, a in ipairs(areas) do
        local x, y, z, r = a[1], a[2], a[3], a[4]
        RemoveVehiclesFromGeneratorsInArea(x - r, y - r, z - r, x + r, y + r, z + r)
    end

    for i = 1, 15 do
        EnableDispatchService(i, Config.AIResponse.dispatchServices[i] or false)
    end
    SetMaxWantedLevel(Config.AIResponse.wantedLevels and 5 or 0)

    if Config.Disable.driveby then
        SetPlayerCanDoDriveBy(PlayerId(), false)
    end
end)

-- Peds don't drop their weapons when killed
CreateThread(function()
    while true do
        local peds = GetGamePool('CPed')
        for i = 1, #peds do
            SetPedDropsWeaponsWhenDead(peds[i], false)
        end
        Wait(5000)
    end
end)

-- Stun guns keep you down for 4-7 seconds
CreateThread(function()
    while true do
        local ped = PlayerPedId()
        if IsPedBeingStunned(ped, 0) then
            SetPedMinGroundTimeForStungun(ped, math.random(4000, 7000))
            Wait(0)
        else
            Wait(500)
        end
    end
end)

if Config.Disable.idleCamera then
    CreateThread(function()
        while true do
            InvalidateIdleCam()
            InvalidateVehicleIdleCam()
            Wait(1000)
        end
    end)
end

-- While holding a weapon: no pistol whipping, endless fire extinguisher and jerry can
CreateThread(function()
    while true do
        local ped = PlayerPedId()
        local weapon = GetSelectedPedWeapon(ped)
        if weapon == `WEAPON_UNARMED` then
            Wait(500)
        else
            if Config.Disable.pistolWhipping and IsPedArmed(ped, 6) then
                DisableControlAction(1, 140, true)
                DisableControlAction(1, 141, true)
                DisableControlAction(1, 142, true)
            end
            if (weapon == `WEAPON_FIREEXTINGUISHER` or weapon == `WEAPON_PETROLCAN`) and IsPedShooting(ped) then
                SetPedInfiniteAmmo(ped, true, weapon)
            end
            Wait(0)
        end
    end
end)

-- Blacklisted weapons are taken away
CreateThread(function()
    while true do
        Wait(2500)
        local ped = PlayerPedId()
        local weapon = GetSelectedPedWeapon(ped)
        if Config.BlacklistedWeapons[weapon] then
            RemoveWeaponFromPed(ped, weapon)
        end
    end
end)

if Config.Disable.carRadio then
    Small.OnVehicle('enter', function(vehicle)
        SetVehRadioStation(vehicle, 'OFF')
    end)
end
