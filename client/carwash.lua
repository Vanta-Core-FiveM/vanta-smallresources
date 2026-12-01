local washing = false

local function requestWash()
    local ped = PlayerPedId()
    local vehicle = GetVehiclePedIsIn(ped, false)
    if vehicle == 0 or GetPedInVehicleSeat(vehicle, -1) ~= ped or washing then return end
    if GetVehicleDirtLevel(vehicle) <= Config.CarWash.dirtLevel then
        return Small.Notify(Lang:t('wash.dirty'), 'error')
    end
    TriggerServerEvent('vanta-smallresources:server:WashCar')
end

RegisterNetEvent('vanta-smallresources:client:WashCar', function()
    local vehicle = GetVehiclePedIsIn(PlayerPedId(), false)
    if vehicle == 0 then return end
    washing = true
    Small.Progress({
        name = 'carwash',
        label = Lang:t('wash.in_progress'),
        duration = math.random(4000, 8000),
        disableMovement = true,
        disableCarMovement = true,
    }, function()
        SetVehicleDirtLevel(vehicle, 0.0)
        SetVehicleUndriveable(vehicle, false)
        WashDecalsFromVehicle(vehicle, 1.0)
        washing = false
    end, function()
        Small.Notify(Lang:t('wash.cancel'), 'error')
        washing = false
    end)
end)

-- While in a carwash and in a vehicle, E washes it
local inside = 0

local function promptLoop()
    CreateThread(function()
        local shown = false
        while inside > 0 do
            local inVehicle = IsPedInAnyVehicle(PlayerPedId(), false)
            if inVehicle ~= shown then
                shown = inVehicle
                if shown then
                    exports['vanta-core']:DrawText(Lang:t('wash.wash_vehicle'), 'left')
                else
                    exports['vanta-core']:HideText()
                end
            end
            if shown and not washing and IsControlJustPressed(0, 38) then requestWash() end
            Wait(shown and 0 or 250)
        end
        if shown then exports['vanta-core']:HideText() end
    end)
end

CreateThread(function()
    if Config.UseTarget then while GetResourceState('vanta-target') ~= 'started' do Wait(100) end end -- target points need it running
    for k, v in pairs(Config.CarWash.locations) do
        if Config.UseTarget then
            exports['vanta-target']:AddBoxZone('carwash_' .. k, v.coords, v.length, v.width, {
                name = 'carwash_' .. k,
                heading = v.heading,
                minZ = v.coords.z - 5,
                maxZ = v.coords.z + 5,
            }, {
                options = {
                    {
                        icon = 'fas fa-car',
                        label = Lang:t('wash.wash_vehicle_target'),
                        action = requestWash,
                        canInteract = function() return IsPedInAnyVehicle(PlayerPedId(), false) end,
                    },
                },
                distance = 3,
            })
        else
            Zones.AddBox(v.coords, v.length, v.width, { heading = v.heading, minZ = v.coords.z - 5, maxZ = v.coords.z + 5 }, function()
                inside += 1
                if inside == 1 then promptLoop() end
            end, function()
                inside = math.max(0, inside - 1)
            end)
        end

        local blip = AddBlipForCoord(v.coords.x, v.coords.y, v.coords.z)
        SetBlipSprite(blip, 100)
        SetBlipDisplay(blip, 4)
        SetBlipScale(blip, 0.75)
        SetBlipAsShortRange(blip, true)
        SetBlipColour(blip, 37)
        BeginTextCommandSetBlipName('STRING')
        AddTextComponentSubstringPlayerName(Lang:t('wash.blip'))
        EndTextCommandSetBlipName(blip)
    end
end)
