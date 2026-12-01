-- Vehicle names in the game (the name shown when you get in) from vanta-core's shared vehicle list.
-- A name that already includes the brand is shown as "Brand Model" with the brand only once.

CreateThread(function()
    for _, v in pairs(Core.Shared.Vehicles) do
        local name = v.name or ''
        local text = name
        if v.brand and v.brand ~= '' then
            -- plain find: the old pattern match broke on brands with characters like '-' or '.'
            local at = name:lower():find(v.brand:lower(), 1, true)
            if at then
                local rest = (name:sub(1, at - 1) .. name:sub(at + #v.brand)):gsub('^%s+', ''):gsub('%s+$', '')
                text = v.brand .. ' ' .. rest
            end
        end
        if v.hash and v.hash ~= 0 and text ~= '' then
            AddTextEntryByHash(v.hash, text)
        end
    end
end)
