-- Kicks players who haven't moved for Config.AFK.secondsUntilKick. Staff in Config.AFK.ignoredGroups are exempt.

local isLoggedIn = LocalPlayer.state.isLoggedIn
local exempt = false
local prevPos, timeLeft = nil, nil

-- seconds left at which the player is warned
local WARN_AT = { [900] = true, [600] = true, [300] = true, [150] = true, [60] = true, [30] = true, [20] = true, [10] = true }

local function updatePermissionLevel()
    Core.Functions.TriggerCallback('vanta-smallresources:server:GetPermissions', function(groups)
        exempt = false
        for group in pairs(groups or {}) do
            if Config.AFK.ignoredGroups[group] then
                exempt = true
                break
            end
        end
    end)
end

RegisterNetEvent('Vanta:Client:OnPlayerLoaded', function()
    updatePermissionLevel()
    isLoggedIn = true
end)

RegisterNetEvent('Vanta:Client:OnPlayerUnload', function()
    isLoggedIn = false
end)

RegisterNetEvent('Vanta:Client:OnPermissionUpdate', updatePermissionLevel)

if isLoggedIn then updatePermissionLevel() end

CreateThread(function()
    while true do
        Wait(10000)
        if (isLoggedIn or Config.AFK.kickInCharMenu) and not exempt then
            local currPos = GetEntityCoords(PlayerPedId(), true)
            if prevPos and #(currPos - prevPos) < 0.1 then
                timeLeft = (timeLeft or Config.AFK.secondsUntilKick) - 10
                if timeLeft <= 0 then
                    TriggerServerEvent('vanta-smallresources:server:KickForAFK')
                elseif WARN_AT[timeLeft] then
                    if timeLeft >= 60 then
                        Small.Notify(Lang:t('afk.will_kick') .. math.ceil(timeLeft / 60) .. Lang:t('afk.time_minutes'), 'error', 10000)
                    else
                        Small.Notify(Lang:t('afk.will_kick') .. timeLeft .. Lang:t('afk.time_seconds'), 'error', 10000)
                    end
                end
            else
                timeLeft = nil
            end
            prevPos = currPos
        else
            prevPos, timeLeft = nil, nil
        end
    end
end)
