Profile = {}
local cache = {}
local board, boardAt

local MAX_ALIAS = 32

local function isAnon(row) return row.anonymous == true or row.anonymous == 1 end

local ACCENTS = {
    ['á'] = 'a', ['é'] = 'e', ['í'] = 'i', ['ó'] = 'o', ['ö'] = 'o', ['ő'] = 'o', ['ú'] = 'u', ['ü'] = 'u', ['ű'] = 'u',
    ['Á'] = 'A', ['É'] = 'E', ['Í'] = 'I', ['Ó'] = 'O', ['Ö'] = 'O', ['Ő'] = 'O', ['Ú'] = 'U', ['Ü'] = 'U', ['Ű'] = 'U',
    ['ä'] = 'a', ['Ä'] = 'A', ['ß'] = 'ss', ['ç'] = 'c', ['ñ'] = 'n', ['č'] = 'c', ['š'] = 's', ['ž'] = 'z', ['ř'] = 'r',
}

local function cleanPart(s)
    s = tostring(s or '')
    s = s:gsub('[%z\1-\127\194-\244][\128-\191]*', function(ch) return ACCENTS[ch] or ch end)
    s = s:gsub('[^%w]', '')
    if s == '' then return nil end
    return s:sub(1, 1):upper() .. s:sub(2):lower()
end

local function icBase(src)
    local first, last = Bridge.GetCharName(src)
    first, last = cleanPart(first), cleanPart(last)
    if not first and not last then return nil end
    local base = first and last and (first .. '_' .. last) or (first or last)
    return base:sub(1, MAX_ALIAS - 3)
end

local function likeEscape(s) return (s:gsub('([%%_\\])', '\\%1')) end

local function freeIcAlias(base, identifier)
    local rows = MySQL.query.await('SELECT alias FROM bs_robberies_profiles WHERE alias LIKE ? AND identifier <> ?',
        { likeEscape(base) .. '%', identifier or '' }) or {}
    local taken = {}
    for _, r in ipairs(rows) do taken[r.alias:lower()] = true end
    if not taken[base:lower()] then return base end
    for n = 2, 999 do
        local candidate = base .. n
        if not taken[candidate:lower()] then return candidate end
    end
    return base .. math.random(1000, 9999)
end

local function randomAnonAlias()
    local words = Config.Profile.AnonymousWords
    return ('%s_%04d'):format(words[math.random(#words)], math.random(0, 9999))
end

local function freeAnonAlias(identifier)
    for _ = 1, 25 do
        local alias = randomAnonAlias()
        local taken = MySQL.scalar.await('SELECT 1 FROM bs_robberies_profiles WHERE alias = ? AND identifier <> ?', { alias, identifier or '' })
        if not taken then return alias end
    end
    return ('Ghost_%08x'):format(math.random(0, 0x7FFFFFFF))
end

local function aliasFor(src, identifier, anonymous)
    if not anonymous then
        local base = icBase(src)
        if base then return freeIcAlias(base, identifier), false end
    end
    return freeAnonAlias(identifier), true
end

local function storeAlias(src, identifier, anonymous, changedAt)
    for _ = 1, 5 do
        local alias, anon = aliasFor(src, identifier, anonymous)
        local ok = pcall(MySQL.update.await,
            'UPDATE bs_robberies_profiles SET alias = ?, anonymous = ?, mode_changed_at = COALESCE(?, mode_changed_at) WHERE identifier = ?',
            { alias, anon and 1 or 0, changedAt, identifier })
        if ok then return alias, anon end
    end
end

function Profile.Get(src)
    if cache[src] then return cache[src] end
    local identifier = Bridge.GetIdentifier(src)
    if not identifier then return nil end

    Database.Await()
    local row = MySQL.single.await('SELECT * FROM bs_robberies_profiles WHERE identifier = ?', { identifier })
    if not row then
        local wantAnon = Config.Profile.DefaultMode == 'anonymous'
        for _ = 1, 5 do
            local alias, anon = aliasFor(src, identifier, wantAnon)
            local ok, affected = pcall(MySQL.update.await,
                'INSERT IGNORE INTO bs_robberies_profiles (identifier, alias, anonymous, gcoin) VALUES (?, ?, ?, ?)',
                { identifier, alias, anon and 1 or 0, Config.Progression.StartingGCoin })
            if ok and affected and affected > 0 then break end
        end
        row = MySQL.single.await('SELECT * FROM bs_robberies_profiles WHERE identifier = ?', { identifier })
        if not row then return nil end
    elseif not isAnon(row) then
        local base = icBase(src)
        if base then
            local cur = row.alias or ''
            local suffix = cur:sub(#base + 1)
            if cur:lower():sub(1, #base) ~= base:lower() or not suffix:match('^%d*$') then
                local alias = storeAlias(src, identifier, false, nil)
                if alias then row.alias = alias end
            end
        end
    end

    row.anonymous = isAnon(row)
    row.mode_changed_at = tonumber(row.mode_changed_at) or 0
    row.source = src
    cache[src] = row
    return row
end

function Profile.Public(src)
    local p = Profile.Get(src)
    if not p then return nil end
    local level, cur, nxt = Utils.LevelProgress(p.xp)
    local wait = 0
    if Config.Profile.AllowSwitch and p.mode_changed_at > 0 then
        wait = math.max(0, p.mode_changed_at + Config.Profile.SwitchCooldown * 60 - os.time())
    end
    return {
        alias = p.alias, anonymous = p.anonymous, canSwitch = Config.Profile.AllowSwitch, switchIn = wait,
        level = level, xp = p.xp, levelXp = cur, nextXp = nxt,
        maxLevel = Config.Progression.MaxLevel, gcoin = p.gcoin,
        completed = p.heists_completed, failed = p.heists_failed, earned = p.total_earned,
    }
end

function Profile.Level(src)
    local p = Profile.Get(src)
    return p and Utils.LevelFromXP(p.xp) or 1
end

function Profile.AddXP(src, amount)
    local p = Profile.Get(src)
    amount = math.floor(tonumber(amount) or 0)
    if not p or amount <= 0 then return false, p and p.level or 1 end
    local before = Utils.LevelFromXP(p.xp)
    p.xp = p.xp + amount
    p.level = Utils.LevelFromXP(p.xp)
    MySQL.update('UPDATE bs_robberies_profiles SET xp = ?, level = ? WHERE identifier = ?', { p.xp, p.level, p.identifier })
    if p.level > before then
        Bridge.Notify(src, L('level_up', p.level), 'success')
        return true, p.level
    end
    return false, p.level
end

function Profile.AddGCoin(src, amount)
    local p = Profile.Get(src)
    amount = math.floor(tonumber(amount) or 0)
    if not p or amount <= 0 then return false end
    p.gcoin = p.gcoin + amount
    MySQL.update('UPDATE bs_robberies_profiles SET gcoin = gcoin + ? WHERE identifier = ?', { amount, p.identifier })
    return true
end

function Profile.RemoveGCoin(src, amount)
    local p = Profile.Get(src)
    amount = math.floor(tonumber(amount) or 0)
    if not p or amount <= 0 or p.gcoin < amount then return false end
    local affected = MySQL.update.await('UPDATE bs_robberies_profiles SET gcoin = gcoin - ? WHERE identifier = ? AND gcoin >= ?',
        { amount, p.identifier, amount })
    if not affected or affected < 1 then return false end
    p.gcoin = p.gcoin - amount
    return true
end

function Profile.AddStats(src, completed, failed, earned)
    local p = Profile.Get(src)
    if not p then return end
    p.heists_completed = p.heists_completed + (completed or 0)
    p.heists_failed = p.heists_failed + (failed or 0)
    p.total_earned = p.total_earned + (earned or 0)
    MySQL.update('UPDATE bs_robberies_profiles SET heists_completed = heists_completed + ?, heists_failed = heists_failed + ?, total_earned = total_earned + ? WHERE identifier = ?',
        { completed or 0, failed or 0, earned or 0, p.identifier })
end

function Profile.SetMode(src, anonymous)
    local p = Profile.Get(src)
    if not p then return false, L('invalid_request') end
    anonymous = anonymous == true
    if not Config.Profile.AllowSwitch then return false, L('profile_switch_disabled') end
    if p.anonymous == anonymous then return false, L('profile_mode_same') end

    local wait = p.mode_changed_at + Config.Profile.SwitchCooldown * 60 - os.time()
    if p.mode_changed_at > 0 and wait > 0 then
        return false, L('profile_switch_cooldown', Cooldowns.Format(wait))
    end
    if not anonymous and not icBase(src) then return false, L('profile_no_ic_name') end

    local now = os.time()
    local alias, anon = storeAlias(src, p.identifier, anonymous, now)
    if not alias then return false, L('invalid_request') end
    p.alias, p.anonymous, p.mode_changed_at = alias, anon, now
    board = nil
    return true
end

function Profile.Drop(src) cache[src] = nil end

local ADMIN_FIELDS = {
    xp = true, level = true, gcoin = true, heists_completed = true, heists_failed = true,
    total_earned = true, mode_changed_at = true,
}

function Profile.SourceOf(identifier)
    for src, row in pairs(cache) do
        if row.identifier == identifier then return src end
    end
    for _, src in ipairs(Bridge.GetPlayers()) do
        if Bridge.GetIdentifier(src) == identifier then return src end
    end
end

function Profile.AdminGet(identifier)
    local src = Profile.SourceOf(identifier)
    if src and cache[src] then return cache[src], src end
    return MySQL.single.await('SELECT * FROM bs_robberies_profiles WHERE identifier = ?', { identifier }), src
end

function Profile.AdminSet(identifier, fields)
    local sets, params = {}, {}
    for k, v in pairs(fields) do
        if ADMIN_FIELDS[k] then
            v = math.max(0, math.floor(tonumber(v) or 0))
            fields[k] = v
            sets[#sets + 1] = ('`%s` = ?'):format(k)
            params[#params + 1] = v
        end
    end
    if #sets == 0 then return false end
    params[#params + 1] = identifier
    local affected = MySQL.update.await(('UPDATE bs_robberies_profiles SET %s WHERE identifier = ?'):format(table.concat(sets, ', ')), params)
    if not affected or affected < 1 then return false end
    local src = Profile.SourceOf(identifier)
    if src and cache[src] then
        for k, v in pairs(fields) do if ADMIN_FIELDS[k] then cache[src][k] = v end end
    end
    board = nil
    return true
end

function Profile.AdminSetMode(src, anonymous)
    local p = Profile.Get(src)
    if not p then return false, L('invalid_request') end
    if not anonymous and not icBase(src) then return false, L('profile_no_ic_name') end
    local alias, anon = storeAlias(src, p.identifier, anonymous == true, nil)
    if not alias then return false, L('invalid_request') end
    p.alias, p.anonymous = alias, anon
    board = nil
    return true
end

function Profile.ResetBoard() board = nil end

AddEventHandler('playerDropped', function() cache[source] = nil end)
AddEventHandler('esx:playerLogout', function(src) cache[src or source] = nil end)
AddEventHandler('esx:playerLoaded', function(src) cache[src] = nil end)

board, boardAt = nil, 0
local SORTS = { xp = 'xp', heists_completed = 'heists_completed' }

function Profile.Leaderboard()
    if board and os.time() - boardAt < Config.Leaderboard.CacheSeconds then return board end
    local col = SORTS[Config.Leaderboard.SortBy] or 'xp'
    local rows = MySQL.query.await(
        ('SELECT identifier, alias, anonymous, xp, heists_completed, total_earned FROM bs_robberies_profiles ORDER BY %s DESC LIMIT ?'):format(col),
        { Config.Leaderboard.Size }) or {}
    for i, r in ipairs(rows) do
        r.rank = i
        r.level = Utils.LevelFromXP(r.xp)
        r.anonymous = isAnon(r)
        r.identifier = nil
    end
    board, boardAt = rows, os.time()
    return board
end

exports('GetProfile', function(src) return Profile.Public(src) end)
exports('AddXP', function(src, amount) return Profile.AddXP(src, amount) end)
exports('AddGCoin', function(src, amount) return Profile.AddGCoin(src, amount) end)
exports('RemoveGCoin', function(src, amount) return Profile.RemoveGCoin(src, amount) end)
