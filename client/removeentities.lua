-- Removes the props in Config.Objects (barriers and the like) when the player comes near them.

local function removeObjects()
    for _, v in ipairs(Config.Objects) do
        local model = type(v.model) == 'string' and joaat(v.model) or v.model
        local object = GetClosestObjectOfType(v.coords.x, v.coords.y, v.coords.z, 2.0, model, false, false, false)
        if object ~= 0 then
            SetEntityAsMissionEntity(object, true, true)
            DeleteObject(object)
        end
    end
end

-- Zones are set up once (the old version added them again on every login)
CreateThread(function()
    for _, v in ipairs(Config.Objects) do
        Zones.AddBox(v.coords, v.length, v.width, { heading = v.heading or 0.0 }, function()
            -- props stream in a moment after you arrive; try again shortly
            removeObjects()
            SetTimeout(2000, removeObjects)
        end)
    end
end)
