-- Client side of usable items: the progress bars and the visual effects. The server starts each use
-- and applies the result (see server/consumables.lua); this file only reports whether the bar finished.

local alcoholCount = 0
local healing, parachuteEquipped = false, false
local currVest, currVestTexture = nil, nil

local BURGER = { model = 'prop_cs_burger_01', bone = 60309, coords = vec3(0.0, 0.0, -0.02), rotation = vec3(30, 0.0, 0.0) }
local WATER = { model = 'vw_prop_casino_water_bottle_01a', bone = 60309, coords = vec3(0.0, 0.0, -0.05), rotation = vec3(0.0, 0.0, -40) }
local BOTTLE = { model = 'prop_cs_beer_bot_40oz', bone = 60309, coords = vec3(0.0, 0.0, -0.05), rotation = vec3(0.0, 0.0, -40) }
local DRINK = { dict = 'mp_player_intdrink', clip = 'loop_bottle', flags = 49 }
local SMOKE = { dict = 'switch@trevor@trev_smoking_meth', clip = 'trev_smoking_meth_loop', flags = 49 }
local PILL = { dict = 'mp_suicide', clip = 'pill', flags = 49 }

-- Progress bar for each kind of use: label (locale key), animation, prop
local PRESETS = {
    eat = { label = 'consumables.eat_progress', anim = { dict = 'mp_player_inteat@burger', clip = 'mp_player_int_eat_burger', flags = 49 }, prop = BURGER },
    drink = { label = 'consumables.drink_progress', anim = DRINK, prop = WATER },
    alcohol = { label = 'consumables.liqour_progress', anim = DRINK, prop = BOTTLE },
    coke = { label = 'consumables.coke_progress', anim = SMOKE },
    crack = { label = 'consumables.crack_progress', anim = SMOKE },
    meth = { label = 'consumables.meth_progress', anim = SMOKE },
    ecstasy = { label = 'consumables.ecstasy_progress', anim = PILL },
    oxy = { label = 'consumables.healing_progress', anim = PILL },
    joint = { label = 'consumables.joint_progress' },
    armor = { label = 'consumables.armor_progress' },
    heavyarmor = { label = 'consumables.heavy_armor_progress' },
    removearmor = { label = 'consumables.remove_armor_progress' },
    parachute = { label = 'consumables.use_parachute_progress', anim = { dict = 'clothingshirt', clip = 'try_shirt_positive_d', flags = 49 } },
    packparachute = { label = 'consumables.pack_parachute_progress', anim = { dict = 'clothingshirt', clip = 'try_shirt_positive_d', flags = 49 } },
    firework = { label = 'firework.place_progress', anim = { dict = 'anim@narcotics@trash', clip = 'drop_front', flags = 16 }, disableMovement = true, disableCarMovement = true },
    harness_on = { label = 'seatbelt.use_harness_progress' },
    harness_off = { label = 'seatbelt.remove_harness_progress' },
}

RegisterNetEvent('vanta-smallresources:client:StartUse', function(id, key, duration, extra)
    local opts
    if key == 'custom' and extra then
        local anim, prop = extra.animation, extra.prop
        opts = {
            name = 'custom_consumable',
            label = extra.progress and extra.progress.label or Lang:t('consumables.eat_progress'),
            anim = anim and anim.animDict and { dict = anim.animDict, clip = anim.anim, flags = anim.flags } or nil,
            prop = prop and prop.model and prop or nil,
        }
    else
        local preset = PRESETS[key]
        if not preset then return TriggerServerEvent('vanta-smallresources:server:FinishUse', id, false) end
        opts = {
            name = 'vanta_' .. key,
            label = Lang:t(preset.label),
            anim = preset.anim,
            prop = preset.prop,
            disableMovement = preset.disableMovement,
            disableCarMovement = preset.disableCarMovement,
        }
    end
    opts.duration = duration
    Small.Progress(opts, function()
        TriggerServerEvent('vanta-smallresources:server:FinishUse', id, true)
    end, function()
        TriggerServerEvent('vanta-smallresources:server:FinishUse', id, false)
        Small.Notify(Lang:t('consumables.canceled'), 'error')
    end)
end)

-- ── Effects ────────────────────────────────────────────────────────────────

local function healOxy()
    if healing then return end
    healing = true
    for _ = 1, 9 do
        Wait(1000)
        local ped = PlayerPedId()
        SetEntityHealth(ped, math.min(GetEntityMaxHealth(ped), GetEntityHealth(ped) + 6))
    end
    healing = false
end

local function screenEffect(prefix, inTime, holdTime)
    StartScreenEffect(prefix .. 'In', 3.0, 0)
    Wait(inTime)
    StartScreenEffect(prefix, 3.0, 0)
    Wait(holdTime)
    StartScreenEffect(prefix .. 'Out', 3.0, 0)
    StopScreenEffect(prefix)
    StopScreenEffect(prefix .. 'In')
    StopScreenEffect(prefix .. 'Out')
end

local function trevorEffect() screenEffect('DrugsTrevorClownsFight', 3000, 3000) end
local function alienEffect() screenEffect('DrugsMichaelAliensFight', math.random(5000, 8000), math.random(5000, 8000)) end

local function ragdollIfRunning(ped, minMs, maxMs)
    if IsPedRunning(ped) then
        SetPedToRagdoll(ped, math.random(minMs, maxMs), math.random(minMs, maxMs), 3, false, false, false)
    end
end

--- Faster sprinting and stamina for `seconds`, with an effect now and then.
local function stimulant(seconds, sprint, staminaChance, effect, effectChance, ragdollChance)
    local ped = PlayerPedId()
    effect()
    SetRunSprintMultiplierForPlayer(PlayerId(), sprint)
    for _ = 1, seconds do
        Wait(1000)
        if math.random(1, 100) <= staminaChance then RestorePlayerStamina(PlayerId(), 1.0) end
        if ragdollChance and math.random(1, 100) <= ragdollChance then ragdollIfRunning(ped, 1000, 2000) end
        if math.random(1, 100) <= effectChance then effect() end
    end
    ragdollIfRunning(ped, 1000, 3000)
    SetRunSprintMultiplierForPlayer(PlayerId(), 1.0)
end

local function ecstasyEffect()
    SetFlash(0, 0, 500, 7000, 500)
    for _ = 1, 30 do
        Wait(1000)
        RestorePlayerStamina(PlayerId(), 1.0)
        if math.random(1, 100) <= 50 then
            SetFlash(0, 0, 500, 7000, 500)
            ShakeGameplayCam('SMALL_EXPLOSION_SHAKE', 0.08)
        end
    end
    ragdollIfRunning(PlayerPedId(), 1000, 3000)
end

local function setHeavyVest()
    if Config.Disable.vestDrawable then return end
    local ped = PlayerPedId()
    currVest = GetPedDrawableVariation(ped, 9)
    currVestTexture = GetPedTextureVariation(ped, 9)
    if Core.Functions.GetPlayerData().charinfo.gender == 0 then
        if currVest == 7 then
            SetPedComponentVariation(ped, 9, 19, currVestTexture, 2)
        else
            SetPedComponentVariation(ped, 9, 5, 2, 2)
        end
    else
        SetPedComponentVariation(ped, 9, 30, 0, 2)
    end
end

local EFFECTS = {
    eat = function() end,
    drink = function() end,
    alcohol = function() end, -- see vanta-smallresources:client:Drunk
    coke = function()
        TriggerEvent('evidence:client:SetStatus', 'widepupils', 200)
        stimulant(20, 1.1, 20, alienEffect, 3, 10)
    end,
    crack = function()
        TriggerEvent('evidence:client:SetStatus', 'widepupils', 300)
        stimulant(8, 1.3, 10, alienEffect, 50, 60)
    end,
    meth = function()
        TriggerEvent('evidence:client:SetStatus', 'widepupils', 300)
        TriggerEvent('evidence:client:SetStatus', 'agitated', 300)
        stimulant(8, 1.49, 5, trevorEffect, 50)
    end,
    ecstasy = ecstasyEffect,
    oxy = function()
        ClearPedBloodDamage(PlayerPedId())
        healOxy()
    end,
    joint = function()
        Core.Functions.PlayAnim('timetable@gardener@smoking_joint', 'smoke_idle', false)
        TriggerEvent('evidence:client:SetStatus', 'weedsmell', 300)
    end,
    heavyarmor = setHeavyVest,
    removearmor = function()
        if currVest then SetPedComponentVariation(PlayerPedId(), 9, currVest, currVestTexture or 0, 2) end
        currVest, currVestTexture = nil, nil
    end,
    parachute = function()
        local ped = PlayerPedId()
        GiveWeaponToPed(ped, `GADGET_PARACHUTE`, 1, false, false)
        TriggerEvent('vanta-clothing:client:loadOutfit', { outfitData = { ['bag'] = { item = 7, texture = 0 } } })
        parachuteEquipped = true
        TaskPlayAnim(ped, 'clothingshirt', 'exit', 8.0, 1.0, -1, 49, 0, false, false, false)
    end,
    packparachute = function()
        TriggerEvent('vanta-clothing:client:loadOutfit', { outfitData = { ['bag'] = { item = 0, texture = 0 } } })
        parachuteEquipped = false
        TaskPlayAnim(PlayerPedId(), 'clothingshirt', 'exit', 8.0, 1.0, -1, 49, 0, false, false, false)
    end,
    firework = function(itemName)
        TriggerEvent('vanta-smallresources:client:LaunchFirework', itemName)
    end,
}

RegisterNetEvent('vanta-smallresources:client:Used', function(key, itemName)
    local effect = EFFECTS[key]
    if effect then effect(itemName) end
end)

RegisterNetEvent('vanta-smallresources:client:Drunk', function(count)
    alcoholCount = count
    if count >= 4 then
        TriggerEvent('evidence:client:SetStatus', 'heavyalcohol', 200)
    elseif count > 1 then
        TriggerEvent('evidence:client:SetStatus', 'alcohol', 200)
    end
end)

-- Once the parachute has been opened, packing it doesn't give one back
CreateThread(function()
    while true do
        if parachuteEquipped then
            local ped = PlayerPedId()
            if GetPedParachuteState(ped) >= 1 or not HasPedGotWeapon(ped, `GADGET_PARACHUTE`, false) then
                parachuteEquipped = false
                TriggerServerEvent('vanta-smallresources:server:ParachuteUsed')
            end
            Wait(500)
        else
            Wait(2000)
        end
    end
end)

exports('GetAlcoholCount', function() return alcoholCount end)
