local handsUp = false
local DICT = 'missminuteman_1ig_2'

local function isHandcuffed()
    if Core.Functions.GetPlayerData().metadata.ishandcuffed then return true end
    for _, police in ipairs({ 'vanta-policejob', 'qb-policejob' }) do
        if GetResourceState(police) == 'started' then
            local ok, cuffed = pcall(function() return exports[police]:IsHandcuffed() end)
            return ok and cuffed or false
        end
    end
    return false
end

RegisterCommand(Config.HandsUp.command, function()
    local ped = PlayerPedId()
    if not handsUp and (isHandcuffed() or IsPedInAnyVehicle(ped, false)) then return end
    handsUp = not handsUp
    if handsUp then
        if not Small.LoadAnimDict(DICT) then handsUp = false return end
        TaskPlayAnim(ped, DICT, 'handsup_base', 8.0, 8.0, -1, 50, 0, false, false, false)
        exports[GetCurrentResourceName()]:addDisableControls(Config.HandsUp.controls)
    else
        StopAnimTask(ped, DICT, 'handsup_base', 1.0)
        exports[GetCurrentResourceName()]:removeDisableControls(Config.HandsUp.controls)
    end
end, false)

RegisterKeyMapping(Config.HandsUp.command, 'Hands Up', 'keyboard', Config.HandsUp.keybind)
exports('getHandsup', function() return handsUp end)
