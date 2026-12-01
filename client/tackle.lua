local DIVE = 'swimming@first_person@diving'

local function tackleAnim()
    local ped = PlayerPedId()
    if not Small.LoadAnimDict(DIVE) then return end
    TaskPlayAnim(ped, DIVE, 'dive_run_fwd_-45_loop', 3.0, 3.0, -1, 49, 0, false, false, false)
    Wait(250)
    ClearPedTasksImmediately(ped)
    SetPedToRagdoll(ped, 150, 150, 0, false, false, false)
end

RegisterCommand('tackle', function()
    local ped = PlayerPedId()
    if GetEntitySpeed(ped) <= 2.5 or IsPedInAnyVehicle(ped, false) or IsPedRagdoll(ped) then return end
    if Core.Functions.GetPlayerData().metadata.ishandcuffed then return end
    local closestPlayer, distance = Core.Functions.GetClosestPlayer()
    if distance == -1 or distance >= 2 then return end
    -- the server checks the distance again before the other player falls
    TriggerServerEvent('vanta-smallresources:server:Tackle', GetPlayerServerId(closestPlayer))
    tackleAnim()
end, false)

RegisterKeyMapping('tackle', 'Tackle Someone', 'keyboard', 'LMENU')

RegisterNetEvent('vanta-smallresources:client:GetTackled', function()
    SetPedToRagdoll(PlayerPedId(), math.random(1000, 6000), math.random(1000, 6000), 0, false, false, false)
end)
