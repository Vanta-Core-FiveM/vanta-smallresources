-- No seat shuffling: in the passenger seat you stay put when the driver's seat empties. /shuff moves over.

local allowShuffle = false

Small.OnVehicle('enter', function(vehicle)
    local ped = PlayerPedId()
    while GetVehiclePedIsIn(ped, false) == vehicle do
        if not allowShuffle and GetPedInVehicleSeat(vehicle, 0) == ped and GetIsTaskActive(ped, 165) then
            SetPedIntoVehicle(ped, vehicle, 0)
            SetPedConfigFlag(ped, 184, true)
            Wait(0)
        else
            Wait(100)
        end
    end
end)

RegisterNetEvent('SeatShuffle', function()
    local ped = PlayerPedId()
    if not IsPedInAnyVehicle(ped, false) then return end
    allowShuffle = true
    SetPedConfigFlag(ped, 184, false)
    Wait(3000)
    allowShuffle = false
end)

RegisterCommand('shuff', function()
    TriggerEvent('SeatShuffle')
end, false)
