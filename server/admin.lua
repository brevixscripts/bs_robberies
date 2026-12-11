Admin = {}

function Admin.Is(src)
    if not src or src <= 0 then return false end
    return Editable.IsAdmin(src) == true
end

local function log(src, action, details)
    Debug.Log('action', 'ADMIN %s: %s %s', src, action, details or '')
    if ServerConfig.LogAdminActions then
        Logs.Send('admin', 'Admin action: ' .. action, ('%s\n%s'):format(Logs.Player(src), details or ''), 'admin')
    end
end

local function heistLabel(id) return Config.Heists[id] and Config.Heists[id].label or id end

local function profileRow(row, src)
    if not row then return nil end
    local xp = tonumber(row.xp) or 0
    return {
        identifier = row.identifier, alias = row.alias, anonymous = row.anonymous == true or row.anonymous == 1,
        level = Utils.LevelFromXP(xp), xp = xp, gcoin = tonumber(row.gcoin) or 0,
        completed = tonumber(row.heists_completed) or 0, failed = tonumber(row.heists_failed) or 0,
        earned = tonumber(row.total_earned) or 0, modeChangedAt = tonumber(row.mode_changed_at) or 0,
        online = src ~= nil, source = src, name = src and Bridge.GetName(src) or nil,
    }
end

local function overview()
    local players = {}
    for _, src in ipairs(Bridge.GetPlayers()) do
        local p = Profile.Get(src)
        if p then players[#players + 1] = profileRow(p, src) end
    end
    table.sort(players, function(a, b) return a.source < b.source end)

    local now = os.time()
    local cds = {}
    for _, c in ipairs(Cooldowns.All()) do
        cds[#cds + 1] = { heist = c.heist, label = c.heist:find('^group_') and c.heist or heistLabel(c.heist),
            location = c.location, remaining = c.expires - now }
    end

    local sessions = {}
    for id, s in pairs(Heists.sessions) do
        local names, done = {}, 0
        for src in pairs(s.members) do names[#names + 1] = Bridge.GetName(src) .. ' #' .. src end
        for i in ipairs(s.steps) do if s.done[i] then done = done + 1 end end
        sessions[#sessions + 1] = {
            id = id, heist = s.heist, label = s.cfg.label, location = s.loc and s.loc.label or '-',
            leader = Bridge.GetName(s.leader) .. ' #' .. s.leader, members = names, phase = s.phase,
            elapsed = now - s.startedAt, stepsDone = done, stepsTotal = #s.steps,
        }
    end

    local heists = {}
    for id, cfg in pairs(Config.Heists) do
        local locs = {}
        for key, loc in pairs(cfg.locations or {}) do locs[#locs + 1] = { key = key, label = loc.label } end
        table.sort(locs, function(a, b) return a.label < b.label end)
        heists[#heists + 1] = { id = id, label = cfg.label, cooldown = cfg.cooldown or 0, group = cfg.cooldownGroup, locations = locs }
    end
    table.sort(heists, function(a, b) return a.label < b.label end)

    local market = Market.AdminData()

    local levels = {}
    for l = 1, Config.Progression.MaxLevel do levels[l] = Config.Progression.XPForLevel(l) end

    return {
        locale = Config.Locale, currency = Config.CurrencyName, players = players, cooldowns = cds,
        sessions = sessions, heists = heists, market = market, levels = levels, maxLevel = Config.Progression.MaxLevel,
    }
end

local function num(v) return tonumber(v) end
local function str(v) return type(v) == 'string' and v ~= '' and v or nil end

local A = {}

A.overview = function() return true end

A.searchProfiles = function(_, d)
    local q = str(d.query)
    if not q or #q < 2 then return false, 'Enter at least 2 characters to search.' end
    local like = '%' .. q:gsub('([%%_\\])', '\\%1') .. '%'
    local rows = MySQL.query.await('SELECT * FROM bs_robberies_profiles WHERE alias LIKE ? OR identifier LIKE ? ORDER BY xp DESC LIMIT 25', { like, like }) or {}
    local out = {}
    for _, r in ipairs(rows) do out[#out + 1] = profileRow(r, Profile.SourceOf(r.identifier)) end
    return true, nil, { results = out }
end

local function needProfile(d)
    local id = str(d.identifier)
    if not id then return nil end
    local row, src = Profile.AdminGet(id)
    return row, src, id
end

A.setXp = function(src, d)
    local row, _, id = needProfile(d)
    local xp = num(d.xp)
    if not row or not xp or xp < 0 then return false end
    local ok = Profile.AdminSet(id, { xp = xp, level = Utils.LevelFromXP(xp) })
    log(src, 'setXp', ('%s -> %d XP'):format(id, xp))
    return ok
end

A.setLevel = function(src, d)
    local row, _, id = needProfile(d)
    local lvl = num(d.level)
    if not row or not lvl then return false end
    lvl = math.max(1, math.min(Config.Progression.MaxLevel, math.floor(lvl)))
    local xp = Config.Progression.XPForLevel(lvl)
    local ok = Profile.AdminSet(id, { xp = xp, level = lvl })
    log(src, 'setLevel', ('%s -> level %d (%d XP)'):format(id, lvl, xp))
    return ok
end

A.addXp = function(src, d)
    local row, _, id = needProfile(d)
    local amount = num(d.amount)
    if not row or not amount then return false end
    local xp = math.max(0, (tonumber(row.xp) or 0) + math.floor(amount))
    local ok = Profile.AdminSet(id, { xp = xp, level = Utils.LevelFromXP(xp) })
    log(src, 'addXp', ('%s %+d XP -> %d'):format(id, amount, xp))
    return ok
end

A.setGcoin = function(src, d)
    local row, _, id = needProfile(d)
    local amount = num(d.amount)
    if not row or not amount or amount < 0 then return false end
    local ok = Profile.AdminSet(id, { gcoin = amount })
    log(src, 'setGcoin', ('%s -> %d'):format(id, amount))
    return ok
end

A.addGcoin = function(src, d)
    local row, _, id = needProfile(d)
    local amount = num(d.amount)
    if not row or not amount then return false end
    local v = math.max(0, (tonumber(row.gcoin) or 0) + math.floor(amount))
    local ok = Profile.AdminSet(id, { gcoin = v })
    log(src, 'addGcoin', ('%s %+d -> %d'):format(id, amount, v))
    return ok
end

A.setStats = function(src, d)
    local row, _, id = needProfile(d)
    if not row then return false end
    local ok = Profile.AdminSet(id, {
        heists_completed = num(d.completed) or row.heists_completed,
        heists_failed = num(d.failed) or row.heists_failed,
        total_earned = num(d.earned) or row.total_earned,
    })
    log(src, 'setStats', ('%s -> %s/%s/$%s'):format(id, d.completed, d.failed, d.earned))
    return ok
end

A.resetSwitch = function(src, d)
    local row, _, id = needProfile(d)
    if not row then return false end
    local ok = Profile.AdminSet(id, { mode_changed_at = 0 })
    log(src, 'resetSwitch', id)
    return ok
end

A.setMode = function(src, d)
    local row, target, id = needProfile(d)
    if not row then return false end
    if not target then return false, 'The player is not available (offline).' end
    local ok, err = Profile.AdminSetMode(target, d.anonymous == true)
    log(src, 'setMode', ('%s -> %s'):format(id, d.anonymous and 'anonymous' or 'ic'))
    return ok, err
end

A.resetProfile = function(src, d)
    local row, _, id = needProfile(d)
    if not row then return false end
    local ok = Profile.AdminSet(id, { xp = 0, level = 1, gcoin = Config.Progression.StartingGCoin,
        heists_completed = 0, heists_failed = 0, total_earned = 0, mode_changed_at = 0 })
    log(src, 'resetProfile', id)
    return ok
end

A.cdClear = function(src, d)
    local heist, loc = str(d.heist), str(d.location)
    if not heist or not loc then return false end
    Cooldowns.Clear(heist, loc)
    log(src, 'cdClear', heist .. ':' .. loc)
    return true
end

A.cdClearHeist = function(src, d)
    local heist = str(d.heist)
    if not heist then return false end
    Cooldowns.Reset(heist)
    log(src, 'cdClearHeist', heist)
    return true
end

A.cdClearAll = function(src)
    Cooldowns.Reset(nil)
    log(src, 'cdClearAll')
    return true
end

A.cdSet = function(src, d)
    local heist, minutes = str(d.heist), num(d.minutes)
    local loc = str(d.location) or 'default'
    if not heist or not minutes or minutes <= 0 then return false end
    if not Config.Heists[heist] and not heist:find('^group_') then return false end
    Cooldowns.Set(heist, loc, minutes)
    log(src, 'cdSet', ('%s:%s %d min'):format(heist, loc, minutes))
    return true
end

A.endHeist = function(src, d)
    local s = Heists.sessions[num(d.id) or -1]
    if not s then return false end
    if d.success then
        Heists.AdminCollectDeliveries(s)
        Heists.Complete(s)
    else
        Heists.Fail(s, 'admin')
    end
    log(src, 'endHeist', ('%s #%s -> %s'):format(s.heist, s.id, d.success and 'complete' or 'fail'))
    return true
end

A.setDaily = function(src, d)
    local item, daily = str(d.item), num(d.daily)
    if not item or not daily then return false end
    local ok = Market.AdminSetDaily(item, daily, num(d.remaining))
    log(src, 'setDaily', ('%s -> %d/day (today: %s)'):format(item, daily, tostring(d.remaining)))
    return ok
end

A.removeListing = function(src, d)
    local ok = Market.AdminRemoveListing(num(d.id) or -1)
    log(src, 'removeListing', tostring(d.id))
    return ok, not ok and 'Cannot be removed (it is being ordered right now, or it does not exist).' or nil
end

lib.callback.register('bs_robberies:admin', function(src, action, data)
    if not Admin.Is(src) then
        Security.Flag(src, 'admin panel without permission', tostring(action))
        return false, L('invalid_request')
    end
    local fn = A[action]
    if not fn then return false, L('invalid_request') end
    local okCall, ok, err, extra = pcall(fn, src, type(data) == 'table' and data or {})
    if not okCall then
        print(('[bs_robberies] admin action %s errored: %s'):format(action, ok))
        return false, 'An error occurred during the action.'
    end
    if not ok then return false, err or L('invalid_request') end
    local res = overview()
    if extra then for k, v in pairs(extra) do res[k] = v end end
    return true, res
end)

RegisterCommand(ServerConfig.AdminCommand or 'heistadmin', function(src)
    if src <= 0 then return print('[bs_robberies] the admin panel can only be opened in-game') end
    if not Admin.Is(src) then return Bridge.Notify(src, L('invalid_request'), 'error') end
    TriggerClientEvent('bs_robberies:client:openAdmin', src, overview())
end, false)
