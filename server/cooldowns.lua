Cooldowns = {}
local list = {}

Database.Ready(function()
    local now = os.time()
    local rows = MySQL.query.await('SELECT heist, location, expires_at FROM bs_robberies_cooldowns WHERE expires_at > ?', { now }) or {}
    for _, r in ipairs(rows) do
        list[r.heist .. ':' .. r.location] = r.expires_at
    end
    MySQL.query('DELETE FROM bs_robberies_cooldowns WHERE expires_at <= ?', { now })
    Cooldowns.loaded = true
    TriggerEvent('bs_robberies:cooldownsLoaded')
end)

function Cooldowns.List(heist)
    local out, prefix, now = {}, heist .. ':', os.time()
    for k, e in pairs(list) do
        if e > now and k:sub(1, #prefix) == prefix then out[k:sub(#prefix + 1)] = e end
    end
    return out
end

function Cooldowns.Remaining(heist, location)
    local e = list[heist .. ':' .. (location or 'default')]
    if not e then return 0 end
    local rem = e - os.time()
    if rem <= 0 then
        list[heist .. ':' .. (location or 'default')] = nil
        return 0
    end
    return rem
end

function Cooldowns.Set(heist, location, minutes)
    if not minutes or minutes <= 0 then return end
    location = tostring(location or 'default'):sub(1, 64)
    local expires = os.time() + math.floor(minutes * 60)
    list[heist .. ':' .. location] = expires
    MySQL.insert('INSERT INTO bs_robberies_cooldowns (heist, location, expires_at) VALUES (?, ?, ?) ON DUPLICATE KEY UPDATE expires_at = VALUES(expires_at)',
        { heist, location, expires })
end

function Cooldowns.ForHeist(heistId, location)
    local cfg = Config.Heists[heistId]
    local rem = Cooldowns.Remaining(heistId, location)
    if cfg and cfg.cooldownGroup then
        rem = math.max(rem, Cooldowns.Remaining('group_' .. cfg.cooldownGroup, 'all'))
    end
    return rem
end

function Cooldowns.Reset(heist)
    for k in pairs(list) do
        if not heist or k:find(heist .. ':', 1, true) == 1 then list[k] = nil end
    end
    if heist then
        MySQL.query('DELETE FROM bs_robberies_cooldowns WHERE heist = ?', { heist })
    else
        MySQL.query('DELETE FROM bs_robberies_cooldowns')
    end
    TriggerEvent('bs_robberies:cooldownsReset', heist)
end

function Cooldowns.All()
    local out, now = {}, os.time()
    for k, e in pairs(list) do
        if e > now then
            local heist, location = k:match('^(.-):(.*)$')
            out[#out + 1] = { heist = heist, location = location, expires = e }
        end
    end
    table.sort(out, function(a, b) return a.expires < b.expires end)
    return out
end

function Cooldowns.Clear(heist, location)
    location = tostring(location or 'default')
    list[heist .. ':' .. location] = nil
    MySQL.query('DELETE FROM bs_robberies_cooldowns WHERE heist = ? AND location = ?', { heist, location })
    TriggerEvent('bs_robberies:cooldownCleared', heist, location)
end

function Cooldowns.Format(sec)
    local m = math.floor(sec / 60)
    if m >= 60 then return ('%dh %dm'):format(m // 60, m % 60) end
    if m > 0 then return ('%dm'):format(m) end
    return ('%ds'):format(sec)
end
