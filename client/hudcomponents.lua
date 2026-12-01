-- Hidden HUD components, disabled controls and traffic/ped density. These natives only last one frame,
-- so they're applied every frame.

local disableHudComponents = Config.Disable.hudComponents
local disableControls = Config.Disable.controls
local displayAmmo = Config.Disable.displayAmmo

exports('DecorSet', function(kind, value)
    if Config.Density[kind] ~= nil then Config.Density[kind] = value end
end)

CreateThread(function()
    while true do
        for i = 1, #disableHudComponents do
            HideHudComponentThisFrame(disableHudComponents[i])
        end
        for i = 1, #disableControls do
            DisableControlAction(2, disableControls[i], true)
        end
        DisplayAmmoThisFrame(displayAmmo)

        local density = Config.Density
        SetParkedVehicleDensityMultiplierThisFrame(density.parked)
        SetVehicleDensityMultiplierThisFrame(density.vehicle)
        SetRandomVehicleDensityMultiplierThisFrame(density.multiplier)
        SetPedDensityMultiplierThisFrame(density.peds)
        SetScenarioPedDensityMultiplierThisFrame(density.scenario, density.scenario)
        Wait(0)
    end
end)

local function add(list, value)
    if type(value) == 'number' then
        list[#list + 1] = value
    elseif type(value) == 'table' then
        for i = 1, #value do list[#list + 1] = value[i] end
    end
end

-- Removes one copy of each value. Goes backwards so removing doesn't skip the next entry.
local function remove(list, value)
    local values = type(value) == 'table' and value or { value }
    for v = 1, #values do
        for i = #list, 1, -1 do
            if list[i] == values[v] then
                table.remove(list, i)
                break
            end
        end
    end
end

exports('addDisableHudComponents', function(components) add(disableHudComponents, components) end)
exports('removeDisableHudComponents', function(components) remove(disableHudComponents, components) end)
exports('getDisableHudComponents', function() return disableHudComponents end)

exports('addDisableControls', function(controls) add(disableControls, controls) end)
exports('removeDisableControls', function(controls) remove(disableControls, controls) end)
exports('getDisableControls', function() return disableControls end)

exports('setDisplayAmmo', function(bool) displayAmmo = bool end)
exports('getDisplayAmmo', function() return displayAmmo end)
