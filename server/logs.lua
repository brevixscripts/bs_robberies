Logs = {}

local W = ServerConfig.Webhooks or {}
local queue, sending = {}, false

local function urlFor(channel)
    local url = W[channel]
    if not url or url == '' then url = W.default end
    if type(url) ~= 'string' or not url:find('^https://') then return nil end
    return url
end

local function trimMoney(n)
    local s = tostring(math.floor(tonumber(n) or 0))
    return (s:reverse():gsub('(%d%d%d)', '%1 '):reverse():gsub('^ ', ''))
end
Logs.Money = function(n) return '$' .. trimMoney(n) end

function Logs.Player(src)
    if not src then return 'n/a' end
    local p = Profile and Profile.Get and Profile.Get(src)
    local alias = p and p.alias and (' · *%s*'):format(p.alias) or ''
    return ('**%s** [%s] `%s`%s'):format(Bridge.GetName(src) or GetPlayerName(src) or '?', src, Bridge.GetIdentifier(src) or '?', alias)
end

function Logs.Crew(s)
    local out = {}
    for src in pairs(s.members or {}) do out[#out + 1] = (src == s.leader and '👑 ' or '• ') .. Logs.Player(src) end
    for ident in pairs(s.offline or {}) do out[#out + 1] = ('• *(offline)* `%s`'):format(ident) end
    return table.concat(out, '\n')
end

function Logs.HeistFields(s, extra)
    local f = {
        { name = 'Heist', value = s.cfg and s.cfg.label or s.heist },
        { name = 'Location', value = s.loc and s.loc.label or s.locKey or '-' },
        { name = 'Session', value = '#' .. tostring(s.id) },
    }
    for _, e in ipairs(extra or {}) do f[#f + 1] = e end
    return f
end

local function pump()
    if sending then return end
    sending = true
    CreateThread(function()
        while #queue > 0 do
            local job = table.remove(queue, 1)
            local done, retry = false, nil
            PerformHttpRequest(job.url, function(status, _, headers)
                if status == 429 then
                    retry = 2000
                elseif status ~= 200 and status ~= 204 and Config.Debug then
                    print(('[bs_robberies] webhook %s returned %s'):format(job.channel, status))
                end
                done = true
            end, 'POST', job.body, { ['Content-Type'] = 'application/json' })
            local t = 0
            while not done and t < 10000 do Wait(100) t = t + 100 end
            if retry and (job.tries or 0) < 3 then
                job.tries = (job.tries or 0) + 1
                table.insert(queue, 1, job)
                Wait(retry)
            else
                Wait(350)
            end
        end
        sending = false
    end)
end

function Logs.Send(channel, title, description, color, fields)
    if ServerConfig.LogChannels and ServerConfig.LogChannels[channel] == false then return end
    local url = urlFor(channel)
    if not url then return end

    local cleanFields
    if fields then
        cleanFields = {}
        for _, f in ipairs(fields) do
            local v = tostring(f.value or '')
            if v ~= '' and #cleanFields < 25 then
                cleanFields[#cleanFields + 1] = { name = tostring(f.name):sub(1, 256), value = v:sub(1, 1024), inline = f.inline ~= false }
            end
        end
    end

    local payload = {
        username = ServerConfig.WebhookName,
        avatar_url = ServerConfig.WebhookAvatar ~= '' and ServerConfig.WebhookAvatar or nil,
        embeds = { {
            title = tostring(title or ''):sub(1, 256),
            description = tostring(description or ''):sub(1, 4000),
            color = ServerConfig.WebhookColors[color] or ServerConfig.WebhookColors.info or 0,
            fields = cleanFields,
            footer = { text = ('%s · %s'):format(ServerConfig.WebhookFooter or 'bs_robberies', channel) },
            timestamp = os.date('!%Y-%m-%dT%H:%M:%SZ'),
        } },
    }
    if #queue > 200 then table.remove(queue, 1) end
    queue[#queue + 1] = { url = url, channel = channel, body = json.encode(payload) }
    pump()
end
