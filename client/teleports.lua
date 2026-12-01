-- Teleport pads (elevators, doors) from Config.Teleports. Standing on a pad shows a prompt and E goes to
-- the other pad of its group. In groups with more than two pads, E goes to each of the others in turn.
-- No qb-menu needed.

local current -- { group, pad } the player is standing on
local nextChoice = {} -- [group] = index of the last destination used

local function destinations(group, pad)
    local list = {}
    for k, v in pairs(Config.Teleports[group]) do
        if k ~= pad then list[#list + 1] = v end
    end
    return list
end

local function teleportTo(coords, heading, keepVehicle)
    local ped = PlayerPedId()
    DoScreenFadeOut(500)
    Wait(500)
    if keepVehicle then
        SetPedCoordsKeepVehicle(ped, coords.x, coords.y, coords.z)
    else
        SetEntityCoords(ped, coords.x, coords.y, coords.z, false, false, false, false)
    end
    SetEntityHeading(ped, heading or 0.0)
    Wait(500)
    DoScreenFadeIn(500)
end

local function usePad(group, pad)
    local from = Config.Teleports[group][pad]
    if IsPedInAnyVehicle(PlayerPedId(), false) and not from.allowVeh then return end
    local list = destinations(group, pad)
    if #list == 0 then return end
    local index = ((nextChoice[group] or 0) % #list) + 1
    nextChoice[group] = index
    local to = list[index].poly
    teleportTo(to.coords, to.heading, from.allowVeh)
end

local function promptLoop()
    CreateThread(function()
        while current do
            if IsControlJustPressed(0, 38) then
                local group, pad = current.group, current.pad
                exports['vanta-core']:HideText()
                usePad(group, pad)
            end
            Wait(0)
        end
    end)
end

CreateThread(function()
    for group, pads in pairs(Config.Teleports) do
        for pad, v in pairs(pads) do
            local portal = v.poly
            Zones.AddBox(portal.coords, portal.length, portal.width, {
                heading = portal.heading,
                minZ = portal.coords.z - 5,
                maxZ = portal.coords.z + 5,
            }, function()
                local wasIdle = current == nil
                current = { group = group, pad = pad }
                exports['vanta-core']:DrawText(v.label or ('[E] ' .. Lang:t('teleport.teleport_default')), 'left')
                if wasIdle then promptLoop() end
            end, function()
                if current and current.group == group and current.pad == pad then
                    current = nil
                    exports['vanta-core']:HideText()
                end
            end)
        end
    end
end)

-- Old event, still triggered by other resources' menus
RegisterNetEvent('teleports:chooseloc', function(data)
    if type(data) ~= 'table' or not data.coords then return end
    teleportTo(data.coords, data.heading, data.car)
end)
