Lobby = { lobbies = {}, byPlayer = {}, invites = {} }
local nextId = 0

local function get(src)
    local id = Lobby.byPlayer[src]
    return id and Lobby.lobbies[id]
end

-- equal split (percentages, always summing to 100); the remainder goes to the leader
local function resetShares(l)
    local n = #l.order
    l.shares = {}
    if n == 0 then return end
    local each = math.floor(100 / n)
    local used = 0
    for _, m in ipairs(l.order) do l.shares[m] = each; used = used + each end
    l.shares[l.leader] = (l.shares[l.leader] or 0) + (100 - used)
end

function Lobby.Serialize(l)
    local cfg = Config.Heists[l.heist]
    local members = {}
    for _, src in ipairs(l.order) do
        local p = Profile.Get(src)
        members[#members + 1] = {
            id = src, alias = p and p.alias or ('#' .. src), level = p and Utils.LevelFromXP(p.xp) or 1,
            anonymous = p and p.anonymous or false,
            ready = l.ready[src] or false, leader = src == l.leader, share = l.shares and l.shares[src] or 0,
        }
    end
    local locLabel = 'Random'
    if l.location ~= 'random' and cfg.locations and cfg.locations[l.location] then locLabel = cfg.locations[l.location].label end
    if not cfg.locations then locLabel = '-' end
    return {
        id = l.id, heist = l.heist, heistLabel = cfg.label, location = l.location, locationLabel = locLabel,
        leader = l.leader, minPlayers = Debug.MinPlayers(cfg), maxPlayers = cfg.maxPlayers, minLevel = cfg.minLevel,
        members = members,
    }
end

function Lobby.Push(l)
    local data = Lobby.Serialize(l)
    for _, src in ipairs(l.order) do TriggerClientEvent('bs_robberies:client:lobby', src, data) end
end

local function removeFromOrder(l, src)
    for i, s in ipairs(l.order) do if s == src then table.remove(l.order, i) break end end
end

function Lobby.Disband(l, silent)
    for _, src in ipairs(l.order) do
        Lobby.byPlayer[src] = nil
        TriggerClientEvent('bs_robberies:client:lobby', src, nil)
        if not silent then Bridge.Notify(src, L('lobby_disbanded'), 'inform') end
    end
    for target, inv in pairs(Lobby.invites) do
        if inv.lobbyId == l.id then Lobby.invites[target] = nil end
    end
    Lobby.lobbies[l.id] = nil
end

function Lobby.Leave(src, kicked)
    local l = get(src)
    if not l then return end
    Lobby.byPlayer[src] = nil
    l.ready[src] = nil
    removeFromOrder(l, src)
    if l.shares then resetShares(l) end
    Logs.Send('crew', kicked and 'Kicked from the lobby' or 'Left the lobby', Logs.Player(src), 'crew', {
        { name = 'Heist', value = Config.Heists[l.heist] and Config.Heists[l.heist].label or l.heist },
        { name = 'Lobby', value = '#' .. l.id },
    })
    TriggerClientEvent('bs_robberies:client:lobby', src, nil)
    if kicked then Bridge.Notify(src, L('kicked'), 'error') end
    if #l.order == 0 then
        Lobby.lobbies[l.id] = nil
        return
    end
    if l.leader == src then
        Lobby.Disband(l)
        return
    end
    for _, m in ipairs(l.order) do Bridge.Notify(m, L('left_lobby', Profile.Get(src) and Profile.Get(src).alias or src), 'inform') end
    Lobby.Push(l)
end

Security.Callback('createLobby', function(src, data)
    if type(data) ~= 'table' then return false, L('invalid_request') end
    local heistId, location = data.heist, data.location or 'random'
    local cfg = Config.Heists[heistId]
    if not cfg then return false, L('invalid_request') end
    if Bridge.GetCount(src, Config.TabletItem) < 1 then return false, L('no_tablet') end
    if get(src) then return false, L('already_in_lobby') end
    if Heists.GetByPlayer(src) then return false, L('already_in_heist') end
    if Profile.Level(src) < cfg.minLevel then return false, L('level_too_low', cfg.minLevel) end
    local limit = Heists.LimitReason(heistId)
    if limit then return false, limit end
    if location ~= 'random' and not (cfg.locations and cfg.locations[location]) then location = 'random' end
    if cfg.locations then
        local keys, free = {}, {}
        for k in pairs(cfg.locations) do
            keys[#keys + 1] = k
            if Cooldowns.ForHeist(heistId, k) == 0 and not Heists.IsLocationBusy(heistId, k) then free[#free + 1] = k end
        end
        if #free == 0 then return false, L('no_location') end
        if #keys == 1 then location = keys[1] end
        if location ~= 'random' then
            local ok = false
            for _, k in ipairs(free) do if k == location then ok = true break end end
            if not ok then return false, L('on_cooldown', Cooldowns.Format(Cooldowns.ForHeist(heistId, location))) end
        end
    end

    nextId = nextId + 1
    local l = { id = nextId, heist = heistId, location = location, leader = src, order = { src }, ready = { [src] = true }, createdAt = os.time() }
    resetShares(l)
    Lobby.lobbies[l.id] = l
    Lobby.byPlayer[src] = l.id
    Lobby.Push(l)
    Logs.Send('crew', ('Lobby created: %s'):format(cfg.label), Logs.Player(src), 'crew', {
        { name = 'Location', value = location == 'random' and 'Random' or (cfg.locations and cfg.locations[location] and cfg.locations[location].label or location) },
        { name = 'Lobby', value = '#' .. l.id },
    })
    return true, Lobby.Serialize(l)
end)

Security.Callback('invite', function(src, data)
    local l = get(src)
    if not l then return false, L('not_in_lobby') end
    if l.leader ~= src then return false, L('not_leader') end
    local target = tonumber(type(data) == 'table' and data.id)
    if not target then return false, L('invalid_request') end
    target = math.floor(target)
    if target == src then return false, L('cant_invite_self') end
    if not GetPlayerName(target) or not Editable.IsLoaded(target) then return false, L('player_offline') end
    if get(target) or Heists.GetByPlayer(target) then return false, L('player_busy') end
    local cfg = Config.Heists[l.heist]
    if #l.order >= cfg.maxPlayers then return false, L('lobby_full') end
    if Config.Lobby.InviteRange > 0 then
        local a, b = Security.Coords(src), Security.Coords(target)
        if not a or not b or #(a - b) > Config.Lobby.InviteRange then return false, L('player_too_far') end
    end
    local tp = Profile.Get(target)
    if tp and Utils.LevelFromXP(tp.xp) < cfg.minLevel then return false, L('player_level_low', tp.alias, cfg.minLevel) end

    Lobby.invites[target] = { lobbyId = l.id, expires = os.time() + Config.Lobby.InviteTimeout }
    local leaderP = Profile.Get(src)
    TriggerClientEvent('bs_robberies:client:invite', target, { lobbyId = l.id, leader = leaderP and leaderP.alias or ('#' .. src), heist = cfg.label })
    Bridge.Notify(src, L('invite_sent', tp and tp.alias or target), 'success')
    return true
end)

Security.Callback('respondInvite', function(src, data)
    local inv = Lobby.invites[src]
    Lobby.invites[src] = nil
    if not inv or type(data) ~= 'table' or data.lobbyId ~= inv.lobbyId then return false, L('invite_expired') end
    local l = Lobby.lobbies[inv.lobbyId]
    if not l or os.time() > inv.expires then return false, L('invite_expired') end
    local p = Profile.Get(src)
    local alias = p and p.alias or tostring(src)
    if not data.accept then
        Bridge.Notify(l.leader, L('invite_declined', alias), 'inform')
        return true
    end
    if get(src) or Heists.GetByPlayer(src) then return false, L('already_in_lobby') end
    if #l.order >= Config.Heists[l.heist].maxPlayers then return false, L('lobby_full') end

    l.order[#l.order + 1] = src
    l.ready[src] = false
    Lobby.byPlayer[src] = l.id
    resetShares(l)
    for _, m in ipairs(l.order) do if m ~= src then Bridge.Notify(m, L('joined_lobby', alias), 'inform') end end
    Logs.Send('crew', 'Joined the lobby', Logs.Player(src), 'crew', {
        { name = 'Heist', value = Config.Heists[l.heist].label }, { name = 'Leader', value = Logs.Player(l.leader) },
        { name = 'Lobby', value = '#' .. l.id },
    })
    Lobby.Push(l)
    return true
end)

Security.Callback('setReady', function(src, data)
    local l = get(src)
    if not l then return false, L('not_in_lobby') end
    l.ready[src] = type(data) == 'table' and data.ready == true
    Lobby.Push(l)
    return true
end)

Security.Callback('setShare', function(src, data)
    local l = get(src)
    if not l then return false, L('not_in_lobby') end
    if l.leader ~= src then return false, L('not_leader') end
    if type(data) ~= 'table' then return false, L('invalid_request') end
    local target, pct = tonumber(data.id), tonumber(data.percent)
    if not target or not pct or target == src or Lobby.byPlayer[target] ~= l.id then return false, L('invalid_request') end
    pct = math.max(0, math.min(100, math.floor(pct + 0.5)))
    local others, sum = {}, 0
    for _, m in ipairs(l.order) do
        if m ~= target then others[#others + 1] = m; sum = sum + (l.shares[m] or 0) end
    end
    local rest = 100 - pct
    local used = 0
    for _, m in ipairs(others) do
        local v = sum > 0 and math.floor(rest * (l.shares[m] or 0) / sum) or math.floor(rest / #others)
        l.shares[m] = v; used = used + v
    end
    l.shares[target] = pct
    l.shares[src] = l.shares[src] + (rest - used)
    Lobby.Push(l)
    return true
end)

Security.Callback('kick', function(src, data)
    local l = get(src)
    if not l then return false, L('not_in_lobby') end
    if l.leader ~= src then return false, L('not_leader') end
    local target = tonumber(type(data) == 'table' and data.id)
    if not target or target == src or Lobby.byPlayer[target] ~= l.id then return false, L('invalid_request') end
    Lobby.Leave(target, true)
    return true
end)

Security.Callback('leaveLobby', function(src)
    if not get(src) then return false, L('not_in_lobby') end
    Lobby.Leave(src)
    return true
end)

Security.Callback('startHeist', function(src)
    local l = get(src)
    if not l then return false, L('not_in_lobby') end
    if l.leader ~= src then return false, L('not_leader') end
    local cfg = Config.Heists[l.heist]

    if #l.order < Debug.MinPlayers(cfg) then return false, L('need_players', Debug.MinPlayers(cfg)) end
    if #l.order < cfg.minPlayers then Debug.Log('bypass', 'minPlayers %d skipped for %s (crew: %d)', cfg.minPlayers, l.heist, #l.order) end
    for _, m in ipairs(l.order) do
        if not l.ready[m] then return false, L('not_all_ready') end
        if Heists.GetByPlayer(m) then return false, L('player_busy') end
        local p = Profile.Get(m)
        if not p or Utils.LevelFromXP(p.xp) < cfg.minLevel then return false, L('player_level_low', p and p.alias or m, cfg.minLevel) end
    end
    local police = Bridge.PoliceCount()
    if police < Debug.RequiredPolice(cfg) then return false, L('not_enough_police') end
    if police < (cfg.police or 0) then Debug.Log('bypass', 'police %d required, %d online - skipped for %s', cfg.police, police, l.heist) end

    local key = Heists.CooldownKey(l.heist, src, l.location ~= 'random' and l.location or nil)
    if key then
        local rem = Cooldowns.ForHeist(l.heist, key)
        if rem > 0 then return false, L('on_cooldown', Cooldowns.Format(rem)) end
        if Heists.IsLocationBusy(l.heist, key) then return false, L('location_busy') end
    elseif cfg.cooldownGroup then
        local rem = Cooldowns.Remaining('group_' .. cfg.cooldownGroup, 'all')
        if rem > 0 then return false, L('on_cooldown', Cooldowns.Format(rem)) end
    end
    if Heists.IsGroupBusy(cfg.cooldownGroup) then return false, L('group_busy') end
    local limit = Heists.LimitReason(l.heist)
    if limit then return false, limit end

    for _, item in ipairs(cfg.requiredItems or {}) do
        local has = false
        for _, m in ipairs(l.order) do
            if Bridge.GetCount(m, item) > 0 then has = true break end
        end
        if not has then return false, L('missing_tool', Bridge.ItemLabel(item)) end
    end

    local ok, err = Heists.Start({ heist = l.heist, location = l.location, leader = l.leader, members = l.ready, shares = l.shares })
    if not ok then
        Logs.Send('crew', ('Start denied: %s'):format(cfg.label), ('%s\n**Reason:** %s'):format(Logs.Player(src), tostring(err)), 'warn')
        return false, err
    end
    Lobby.Disband(l, true)
    return true
end)

AddEventHandler('playerDropped', function()
    local src = source
    Lobby.invites[src] = nil
    if get(src) then Lobby.Leave(src) end
end)

CreateThread(function()
    while true do
        Wait(30000)
        local now = os.time()
        for target, inv in pairs(Lobby.invites) do
            if now > inv.expires then Lobby.invites[target] = nil end
        end
        for _, l in pairs(Lobby.lobbies) do
            if now - l.createdAt > Config.Lobby.ReadyTimeout then Lobby.Disband(l) end
        end
    end
end)
