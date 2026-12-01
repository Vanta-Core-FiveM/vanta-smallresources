RegisterNetEvent('vanta-smallresources:server:KickForAFK', function()
    DropPlayer(source, Lang:t('afk.kick_message'))
end)

Core.Functions.CreateCallback('vanta-smallresources:server:GetPermissions', function(source, cb)
    cb(Core.Functions.GetPermission(source))
end)
