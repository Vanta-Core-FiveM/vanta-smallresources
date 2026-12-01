-- Fireworks. Using one plays the placing animation (server/consumables.lua), then this launches it.

local ASSETS = {
    ['proj_xmas_firework'] = {
        'scr_firework_xmas_ring_burst_rgw',
        'scr_firework_xmas_burst_rgw',
        'scr_firework_xmas_repeat_burst_rgw',
        'scr_firework_xmas_spiral_burst_rgw',
        'scr_xmas_firework_sparkle_spawn',
    },
    ['scr_indep_fireworks'] = {
        'scr_indep_firework_sparkle_spawn',
        'scr_indep_firework_starburst',
        'scr_indep_firework_shotburst',
        'scr_indep_firework_trailburst',
        'scr_indep_firework_trailburst_spawn',
        'scr_indep_firework_burst_spawn',
        'scr_indep_firework_trail_spawn',
        'scr_indep_firework_fountain',
    },
    ['proj_indep_firework'] = {
        'scr_indep_firework_grd_burst',
        'scr_indep_launcher_sparkle_spawn',
        'scr_indep_firework_air_burst',
        'proj_indep_flare_trail',
    },
    ['proj_indep_firework_v2'] = {
        'scr_firework_indep_burst_rwb',
        'scr_firework_indep_spiral_burst_rwb',
        'scr_xmas_firework_sparkle_spawn',
        'scr_firework_indep_ring_burst_rwb',
        'scr_xmas_firework_burst_fizzle',
        'scr_firework_indep_repeat_burst_rwb',
    },
}

-- Which effects each firework item uses (items not listed use proj_indep_firework)
local ITEM_ASSET = {
    firework1 = 'proj_indep_firework',
    firework2 = 'proj_indep_firework_v2',
    firework3 = 'proj_xmas_firework',
    firework4 = 'scr_indep_fireworks',
}

local function loadAsset(asset)
    if HasNamedPtfxAssetLoaded(asset) then return true end
    RequestNamedPtfxAsset(asset)
    local timeout = GetGameTimer() + 5000
    while not HasNamedPtfxAssetLoaded(asset) do
        if GetGameTimer() > timeout then return false end
        Wait(10)
    end
    return true
end

local function launch(asset, coords)
    CreateThread(function()
        for secondsLeft = Config.Fireworks.delay, 1, -1 do
            if #(GetEntityCoords(PlayerPedId()) - coords) < 50.0 then
                exports['vanta-core']:DrawText(Lang:t('firework.time_left') .. ' ' .. secondsLeft, 'left')
            end
            Wait(1000)
        end
        exports['vanta-core']:HideText()
        if not loadAsset(asset) then return end
        local effects = ASSETS[asset]
        for _ = 1, math.random(5, 10) do
            UseParticleFxAssetNextCall(asset)
            StartNetworkedParticleFxNonLoopedAtCoord(effects[math.random(#effects)], coords.x, coords.y, coords.z + 42.5, 0.0, 0.0, 0.0, math.random() * 0.3 + 0.5, false, false, false)
            Wait(math.random(0, 500))
        end
        RemoveNamedPtfxAsset(asset)
    end)
end

AddEventHandler('vanta-smallresources:client:LaunchFirework', function(itemName)
    StopAnimTask(PlayerPedId(), 'anim@narcotics@trash', 'drop_front', 1.0)
    launch(ITEM_ASSET[itemName] or 'proj_indep_firework', GetEntityCoords(PlayerPedId()))
end)
