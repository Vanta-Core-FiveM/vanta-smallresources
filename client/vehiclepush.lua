-- Push a broken-down vehicle: target its bonnet or boot. Works once its engine health is at or
-- below Config.DamageNeeded.

local NO_PUSH = { [13] = true, [14] = true, [15] = true, [16] = true } -- cycles, boats, helicopters, planes
local DICT, CLIP = 'missfinale_c2ig_11', 'pushcar_offcliff_m'

local function canPush(vehicle)
    local engine = GetVehicleEngineHealth(vehicle)
    return engine <= Config.DamageNeeded and engine >= 0 and not NO_PUSH[GetVehicleClass(vehicle)]
end

local function push(vehicle)
    local ped = PlayerPedId()
    if IsEntityAttachedToEntity(ped, vehicle) or not IsVehicleSeatFree(vehicle, -1) or IsPedInAnyVehicle(ped, false) then return end
    if #(GetEntityCoords(ped) - GetEntityCoords(vehicle)) > 3.0 then return end
    NetworkRequestControlOfEntity(vehicle)

    local dimension = GetModelDimensions(GetEntityModel(vehicle))
    local vehPos, forward = GetEntityCoords(vehicle), GetEntityForwardVector(vehicle)
    local pos = GetEntityCoords(ped)
    local inFront = #(vehPos + forward - pos) < #(vehPos - forward - pos)
    if inFront then
        AttachEntityToEntity(ped, vehicle, GetPedBoneIndex(ped, 6286), 0.0, dimension.y * -1 + 0.1, dimension.z + 1.0, 0.0, 0.0, 180.0, false, false, false, true, 0, true)
    else
        AttachEntityToEntity(ped, vehicle, GetPedBoneIndex(ped, 6286), 0.0, dimension.y - 0.3, dimension.z + 1.0, 0.0, 0.0, 0.0, false, false, false, true, 0, true)
    end
    if Small.LoadAnimDict(DICT) then
        TaskPlayAnim(ped, DICT, CLIP, 2.0, -8.0, -1, 35, 0, false, false, false)
    end
    exports['vanta-core']:DrawText(Lang:t('pushcar.stop_push'), 'left')

    while DoesEntityExist(vehicle) do
        if IsDisabledControlPressed(0, 34) then TaskVehicleTempAction(ped, vehicle, 11, 1000) end -- A: steer left
        if IsDisabledControlPressed(0, 9) then TaskVehicleTempAction(ped, vehicle, 10, 1000) end  -- D: steer right
        SetVehicleForwardSpeed(vehicle, inFront and -1.0 or 1.0)
        if HasEntityCollidedWithAnything(vehicle) then SetVehicleOnGroundProperly(vehicle) end
        if IsControlJustPressed(0, 38) or IsEntityDead(ped) then break end
        Wait(0)
    end

    exports['vanta-core']:HideText()
    DetachEntity(ped, false, false)
    StopAnimTask(ped, DICT, CLIP, 2.0)
    FreezeEntityPosition(ped, false)
end

RegisterNetEvent('vehiclepush:client:push', function(vehicle)
    if vehicle and DoesEntityExist(vehicle) and canPush(vehicle) then push(vehicle) end
end)

CreateThread(function()
    local target = GetResourceState('vanta-target') == 'started' and 'vanta-target' or (GetResourceState('qb-target') == 'started' and 'qb-target')
    if not target then return end
    exports[target]:AddTargetBone({ 'bonnet', 'boot' }, {
        options = {
            {
                icon = 'fas fa-wrench',
                label = Lang:t('pushcar.push'),
                action = function(vehicle)
                    if not canPush(vehicle) then
                        return Small.Notify(Lang:t('pushcar.notDamaged'), 'error')
                    end
                    push(vehicle)
                end,
            },
        },
        distance = 1.3,
    })
end)
