-- Discord / FiveManage logging. Put your Discord webhook URLs below (this file only runs on the server).

local Webhooks = {
    ['default'] = '',
    ['testwebhook'] = '',
    ['playermoney'] = '',
    ['playerinventory'] = '',
    ['robbing'] = '',
    ['cuffing'] = '',
    ['drop'] = '',
    ['trunk'] = '',
    ['stash'] = '',
    ['glovebox'] = '',
    ['banking'] = '',
    ['vehicleshop'] = '',
    ['vehicleupgrades'] = '',
    ['shops'] = '',
    ['dealers'] = '',
    ['storerobbery'] = '',
    ['bankrobbery'] = '',
    ['powerplants'] = '',
    ['death'] = '',
    ['joinleave'] = '',
    ['ooc'] = '',
    ['report'] = '',
    ['me'] = '',
    ['pmelding'] = '',
    ['112'] = '',
    ['bans'] = '',
    ['anticheat'] = '',
    ['weather'] = '',
    ['moneysafes'] = '',
    ['bennys'] = '',
    ['bossmenu'] = '',
    ['robbery'] = '',
    ['casino'] = '',
    ['traphouse'] = '',
    ['911'] = '',
    ['palert'] = '',
    ['house'] = '',
    ['qbjobs'] = '',
}

local colors = { -- https://www.spycolor.com/
    ['default'] = 14423100,
    ['blue'] = 255,
    ['red'] = 16711680,
    ['green'] = 65280,
    ['white'] = 16777215,
    ['black'] = 0,
    ['orange'] = 16744192,
    ['yellow'] = 16776960,
    ['pink'] = 16761035,
    ['lightgreen'] = 65309,
}

-- Discord rate-limits webhooks, so embeds are queued and sent in batches of up to 10:
-- as soon as 10 are waiting, or once a minute.
local logQueue = {} -- [webhook url] = { embeds = {}, tag = boolean }

local function flush(webhook)
    local queue = logQueue[webhook]
    if not queue or #queue.embeds == 0 then return end
    logQueue[webhook] = nil
    local postData = { username = 'Vanta Logs', embeds = queue.embeds }
    if queue.tag then postData.content = '@everyone' end
    PerformHttpRequest(webhook, function() end, 'POST', json.encode(postData), { ['Content-Type'] = 'application/json' })
end

--- @param name string webhook name from the table above
--- @param title string
--- @param color string colour name from the table above
--- @param message string
--- @param tagEveryone boolean|nil
--- @param imageUrl string|nil
--- @param src number|nil player the log is about (FiveManage metadata)
local function createLog(name, title, color, message, tagEveryone, imageUrl, src)
    if Config.Logging == 'discord' then
        if not Webhooks[name] then
            print(('Tried to call a log that isn\'t configured with the name of %s'):format(name))
            return
        end
        local webhook = Webhooks[name] ~= '' and Webhooks[name] or Webhooks['default']
        if webhook == '' then return end -- no webhook set up: nothing to send to
        local queue = logQueue[webhook] or { embeds = {}, tag = false }
        queue.embeds[#queue.embeds + 1] = {
            title = title,
            color = colors[color] or colors['default'],
            footer = { text = os.date('%c') },
            description = message,
            author = { name = 'Vanta Logs' },
            image = imageUrl and imageUrl ~= '' and { url = imageUrl } or nil,
        }
        queue.tag = queue.tag or tagEveryone == true
        logQueue[webhook] = queue
        if #queue.embeds >= 10 then flush(webhook) end
    elseif Config.Logging == 'fivemanage' then
        local apiKey = GetConvar('FIVEMANAGE_LOGS_API_KEY', 'false')
        if apiKey == 'false' then
            print('You need to set the FiveManage API key in your server.cfg')
            return
        end
        local metadata = { description = message }
        if src and GetPlayerName(src) then
            metadata.playerId = src
            metadata.playerLicense = GetPlayerIdentifierByType(src, 'license')
            metadata.playerDiscord = GetPlayerIdentifierByType(src, 'discord')
        end
        PerformHttpRequest('https://api.fivemanage.com/api/logs', function() end, 'POST', json.encode({
            level = tagEveryone and 'warn' or 'info',
            message = title,
            metadata = metadata,
            resource = GetInvokingResource(),
        }), {
            ['Authorization'] = apiKey,
            ['Content-Type'] = 'application/json',
        })
    end
end

-- Server-side only. These used to be net events, so any client could post to your log channels
-- (and @everyone). Server code triggers them with TriggerEvent, as vanta-core does.
AddEventHandler('vanta-log:server:CreateLog', createLog)
AddEventHandler('qb-log:server:CreateLog', createLog)
exports('CreateLog', createLog)

CreateThread(function()
    while true do
        Wait(60000)
        for webhook in pairs(logQueue) do flush(webhook) end
    end
end)

Core.Commands.Add('testwebhook', Lang:t('commands.testwebhook'), {}, false, function()
    createLog('testwebhook', 'Test Webhook', 'default', 'Webhook setup successfully')
    for webhook in pairs(logQueue) do flush(webhook) end
end, 'god')
