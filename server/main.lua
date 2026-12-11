Editable.RegisterUsableItem(Config.TabletItem, function(src)
    TriggerClientEvent('bs_robberies:client:openTablet', src)
end)

local function heistList(src, level)
    local policeOk = Bridge.PoliceCount()
    local list = {}
    for id, cfg in pairs(Config.Heists) do
        local required = {}
        for _, item in ipairs(cfg.requiredItems or {}) do
            required[#required + 1] = { name = item, label = Bridge.ItemLabel(item), has = Bridge.GetCount(src, item) > 0 }
        end
        local optional = {}
        for _, item in ipairs(cfg.optionalItems or {}) do
            optional[#optional + 1] = { name = item, label = Bridge.ItemLabel(item), has = Bridge.GetCount(src, item) > 0 }
        end
        local locations = {}
        if cfg.locations then
            for key, loc in pairs(cfg.locations) do
                locations[#locations + 1] = { key = key, label = loc.label, cooldown = Cooldowns.ForHeist(id, key), busy = Heists.IsLocationBusy(id, key) }
            end
            table.sort(locations, function(a, b) return a.label < b.label end)
        end
        local cdKey = HeistHooks[id] and HeistHooks[id].cooldownKey and HeistHooks[id].cooldownKey(src)
        list[#list + 1] = {
            id = id, label = cfg.label, description = cfg.description, tier = cfg.tier or 1, image = cfg.image,
            minLevel = cfg.minLevel, minPlayers = Debug.MinPlayers(cfg), maxPlayers = cfg.maxPlayers,
            police = cfg.police or 0, policeOk = policeOk >= Debug.RequiredPolice(cfg),
            locked = level < cfg.minLevel, required = required, optional = optional, locations = locations,
            cooldown = cdKey and Cooldowns.ForHeist(id, cdKey) or (cfg.cooldownGroup and Cooldowns.Remaining('group_' .. cfg.cooldownGroup, 'all') or 0),
            xp = cfg.rewards and cfg.rewards.xp or 0,
            blocked = Heists.LimitReason(id),
        }
    end
    table.sort(list, function(a, b)
        if a.minLevel == b.minLevel then return a.label < b.label end
        return a.minLevel < b.minLevel
    end)
    return list
end

function BuildTabletData(src)
    local profile = Profile.Public(src)
    if not profile then return nil end
    local lobbyId = Lobby.byPlayer[src]
    local session = Heists.GetByPlayer(src)
    return {
        me = src,
        locale = Config.Locale,
        switchCooldown = Config.Profile.SwitchCooldown,
        currency = Config.CurrencyName,
        imagePath = Bridge.ImagePath(),
        profile = profile,
        money = Bridge.GetMoney(src, Config.ShopAccount),
        heists = heistList(src, profile.level),
        tools = Tools.List(src),
        market = Market.TabletData(src),
        lobby = lobbyId and Lobby.lobbies[lobbyId] and Lobby.Serialize(Lobby.lobbies[lobbyId]) or nil,
        session = session and Heists.Summary(session) or nil,
    }
end

Security.Callback('getTabletData', function(src)
    if Bridge.GetCount(src, Config.TabletItem) < 1 then return false, L('no_tablet') end
    return true, BuildTabletData(src)
end)

Security.Callback('getLeaderboard', function(src)
    if Bridge.GetCount(src, Config.TabletItem) < 1 then return false, L('no_tablet') end
    local p = Profile.Get(src)
    return true, { rows = Profile.Leaderboard(), me = p and p.alias }
end)

Security.Callback('setProfileMode', function(src, data)
    local ok, err = Profile.SetMode(src, type(data) == 'table' and data.anonymous == true)
    if not ok then return false, err end
    local p = Profile.Get(src)
    Bridge.Notify(src, L('alias_set', p and p.alias or '?'), 'success')
    Logs.Send('profile', 'Profile mode changed', Logs.Player(src), 'info', {
        { name = 'Mode', value = (p and p.anonymous) and 'Anonymous' or 'Character name' }, { name = 'New alias', value = p and p.alias or '?' },
    })
    return true, BuildTabletData(src)
end)

local function adminCommand(name, help, handler)
    RegisterCommand(name, function(src, args)
        if src > 0 and not Admin.Is(src) then
            return Bridge.Notify(src, L('invalid_request'), 'error')
        end
        local actor = src > 0 and Logs.Player(src) or '*console*'
        local ok, err = handler(src, args, actor)
        if ok == false and err then
            if src > 0 then Bridge.Notify(src, err, 'error') else print('[bs_robberies] ' .. err) end
        end
    end, false)
    if help then TriggerEvent('chat:addSuggestion', '/' .. name, help) end
end

local function targetPlayer(args)
    local id = tonumber(args[1])
    if not id or not GetPlayerName(id) or not Bridge.GetIdentifier(id) then return nil end
    return id
end

adminCommand('heistxp', 'Give heist XP: /heistxp [id] [amount]', function(_, args, actor)
    local target, amount = targetPlayer(args), tonumber(args[2])
    if not target or not amount then return false, 'Usage: /heistxp [id] [amount]' end
    Profile.AddXP(target, amount)
    Logs.Send('admin', 'Admin command: /heistxp', actor, 'admin', {
        { name = 'Target', value = Logs.Player(target) }, { name = 'XP', value = tostring(amount) },
    })
end)

adminCommand('heistgcoin', 'Give premium currency: /heistgcoin [id] [amount]', function(_, args, actor)
    local target, amount = targetPlayer(args), tonumber(args[2])
    if not target or not amount then return false, 'Usage: /heistgcoin [id] [amount]' end
    Profile.AddGCoin(target, amount)
    Logs.Send('admin', 'Admin command: /heistgcoin', actor, 'admin', {
        { name = 'Target', value = Logs.Player(target) }, { name = Config.CurrencyName or 'Crypto', value = tostring(amount) },
    })
end)

adminCommand('heistresetcd', 'Reset heist cooldowns: /heistresetcd [heist|all]', function(src, args, actor)
    local heist = args[1]
    if not heist then return false, 'Usage: /heistresetcd [heist|all]' end
    Cooldowns.Reset(heist ~= 'all' and heist or nil)
    Logs.Send('admin', 'Admin command: /heistresetcd', actor, 'admin', {
        { name = 'Heist', value = tostring(heist) },
    })
    if src > 0 then Bridge.Notify(src, 'Cooldowns reset', 'success') else print('[bs_robberies] cooldowns reset') end
end)
