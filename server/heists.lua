Heists = { sessions = {}, byPlayer = {}, byIdent = {} }
HeistHooks = HeistHooks or {}

local nextId = 0

local TypeChecks = {
    smash = function(s, step, src)
        local weapon = Bridge.CurrentWeapon(src)
        if not weapon then return false, L('need_weapon') end
        for _, w in ipairs(s.cfg.smashWeapons or {}) do
            if w == weapon then return true end
        end
        return false, L('need_weapon')
    end,
    aim_clerk = function(s, step, src)
        if not Bridge.CurrentWeapon(src) then return false, L('need_weapon') end
        return true
    end,
}

local function hooks(s) return HeistHooks[s.heist] or {} end

local function members(s)
    local list = {}
    for src in pairs(s.members) do list[#list + 1] = src end
    return list
end

local function each(s, fn) for src in pairs(s.members) do fn(src) end end

local function stepLabel(step) return step.label or L('step_' .. step.type) end

local function isAvailable(s, i)
    if s.phase == 'ended' or s.done[i] then return false end
    local needs = s.steps[i].needs
    if needs then
        for _, j in ipairs(needs) do if not s.done[j] then return false end end
        return true
    end
    for j = 1, i - 1 do
        if not s.steps[j].optional and not s.done[j] then return false end
    end
    return true
end

local function requiredDone(s)
    for i, st in ipairs(s.steps) do
        if not st.optional and not s.done[i] then return false end
    end
    return true
end

local function publicSteps(s)
    local out = {}
    for i, st in ipairs(s.steps) do
        out[i] = {
            idx = i, type = st.type,
            label = (st.type == 'keycode' and s.codeRevealed) and L('keycode_label', stepLabel(st), s.code)
                or (st.type == 'deliver' and st.deliverItems and select(2, Heists.DeliverProgress(s, st)) > 0)
                    and L('deliver_progress', stepLabel(st), Heists.DeliverProgress(s, st), select(2, Heists.DeliverProgress(s, st)))
                or stepLabel(st),
            coords = st.coords and vector3(st.coords.x, st.coords.y, st.coords.z) or nil,
            netId = st.netId, item = st.item, itemLabel = st.item and Bridge.ItemLabel(st.item) or nil,
            minigame = st.minigame, time = st.time, optional = st.optional or false, prop = st.prop, heading = st.heading, lock = st.lock, opensContainer = st.opensContainer, propRadius = st.propRadius,
            done = s.done[i] or false, available = isAvailable(s, i),
        }
    end
    return out
end

function Heists.Payload(s)
    return {
        id = s.id, heist = s.heist, label = s.cfg.label, location = s.locKey, locationLabel = s.loc.label,
        leader = s.leader, phase = s.phase, steps = publicSteps(s), origin = s.origin,
        escapeDistance = Config.EscapeDistance, data = s.clientData,
    }
end

function Heists.Summary(s)
    local steps = {}
    for i, st in ipairs(s.steps) do
        steps[i] = { label = stepLabel(st), done = s.done[i] or false, available = isAvailable(s, i), optional = st.optional or false }
    end
    local crew = {}
    for src in pairs(s.members) do
        local p = Profile.Get(src)
        crew[#crew + 1] = { id = src, alias = p and p.alias or ('#' .. src), level = p and Utils.LevelFromXP(p.xp) or 1,
            anonymous = p and p.anonymous or false, leader = src == s.leader, online = true }
    end
    table.sort(crew, function(a, b) return a.leader and not b.leader end)
    local now = os.time()
    for ident, since in pairs(s.offline or {}) do
        local a = s.aliases and s.aliases[ident] or {}
        crew[#crew + 1] = { alias = a.alias or '?', anonymous = a.anonymous or false, online = false,
            rejoinIn = math.max(0, (Config.Rejoin and Config.Rejoin.GraceMinutes or 10) * 60 - (now - since)) }
    end
    return { id = s.id, heist = s.heist, label = s.cfg.label, location = s.loc.label, phase = s.phase,
        leader = s.leader, steps = steps, startedAt = s.startedAt, timeLimit = Config.HeistTimeLimit * 60, crew = crew,
        canFinish = Heists.CanFinish(s) }
end

function Heists.Broadcast(s)
    local payload = Heists.Payload(s)
    each(s, function(src) TriggerClientEvent('bs_robberies:client:heistUpdate', src, payload) end)
end

function Heists.GetByPlayer(src)
    local id = Heists.byPlayer[src]
    return id and Heists.sessions[id]
end

function Heists.IsGroupBusy(group)
    if not group then return false end
    for _, s in pairs(Heists.sessions) do
        if s.cfg.cooldownGroup == group then return true end
    end
    return false
end

function Heists.IsLocationBusy(heistId, locKey)
    for _, s in pairs(Heists.sessions) do
        if s.heist == heistId and s.locKey == locKey and locKey ~= 'dynamic' then return true end
    end
    return false
end

function Heists.LimitReason(heistId)
    local lim = Config.HeistLimits
    if not lim then return nil end
    local free = {}
    for _, id in ipairs(lim.AlwaysAllowed or {}) do free[id] = true end
    if free[heistId] then return nil end
    local exclusive = {}
    for _, id in ipairs(lim.Exclusive or {}) do exclusive[id] = true end
    local running, count = {}, 0
    for _, s in pairs(Heists.sessions) do
        if s.phase ~= 'ended' and not free[s.heist] then
            running[s.heist] = (running[s.heist] or 0) + 1
            count = count + 1
        end
    end
    for id in pairs(exclusive) do
        if running[id] then return L('limit_exclusive', Config.Heists[id] and Config.Heists[id].label or id) end
    end
    if exclusive[heistId] and lim.ExclusiveNeedsEmpty ~= false and count > 0 then
        return L('limit_needs_empty', Config.Heists[heistId].label)
    end
    for _, g in ipairs(lim.Groups or {}) do
        local inGroup, n = false, 0
        for _, id in ipairs(g.heists or {}) do
            if id == heistId then inGroup = true end
            n = n + (running[id] or 0)
        end
        if inGroup and n >= (g.max or 1) then return L('limit_group', g.max or 1, g.label or '') end
    end
    return nil
end

function Heists.CooldownKey(heistId, leaderSrc, locKey)
    local h = HeistHooks[heistId]
    if h and h.cooldownKey then return h.cooldownKey(leaderSrc) end
    return locKey
end

function Heists.Dispatch(s, coords, kind)
    coords = coords or s.origin
    if not coords then return end
    local ok, err = pcall(Editable.Dispatch, s.heist, coords, ('%s - %s'):format(s.cfg.label, s.loc.label), kind or 'alarm',
        { session = s.id, heistLabel = s.cfg.label, location = s.loc.label })
    Logs.Send('steps', kind == 'tracker' and 'GPS tracker (police notified)' or 'Alarm (police notified)', Logs.Crew(s), 'warn', Logs.HeistFields(s, {
        { name = 'Coordinates', value = ('%.1f, %.1f, %.1f'):format(coords.x, coords.y, coords.z) },
        { name = 'Police online', value = tostring(Bridge.PoliceCount()) },
    }))
    if not ok then print('[bs_robberies] dispatch error: ' .. tostring(err)) end
end

-- dirty = true: the money goes into the dirty pot (Config.DirtyAccount), e.g. when drilling
function Heists.GiveLoot(s, src, loot, dirty)
    if not loot then return end
    local got = {}
    local function addPot(v)
        if dirty then s.dirtyPot = (s.dirtyPot or 0) + v else s.pot = s.pot + v end
    end
    if loot.money then
        local m = Utils.RandRange(loot.money)
        if m > 0 then addPot(m); got[#got + 1] = ('$%s%s'):format(m, dirty and ' (piszkos)' or '') end
    end
    for _, it in ipairs(loot.items or {}) do
        local name, min, max, chance = it[1], it[2] or 1, it[3] or 1, it[4] or 100
        if math.random(1, 100) <= chance then
            local count = math.random(min, max)
            if count > 0 then
                if Bridge.AddItem(src, name, count) then
                    s.looted = s.looted or {}
                    s.looted[name] = (s.looted[name] or 0) + count
                    got[#got + 1] = ('%dx %s'):format(count, Bridge.ItemLabel(name))
                else
                    local f = Config.Fence[name]
                    local value = (f and f.min or 250) * count
                    addPot(value)
                    Bridge.Notify(src, L('loot_converted', value), 'warning')
                end
            end
        end
    end
    if #got > 0 then
        Bridge.Notify(src, L('loot_received', table.concat(got, ', ')), 'success')
        Logs.Send('loot', 'Loot', Logs.Player(src), 'loot', Logs.HeistFields(s, {
            { name = 'Received', value = table.concat(got, ', '), inline = false },
            { name = 'Pot total', value = Logs.Money(s.pot) },
            { name = 'Dirty pot', value = Logs.Money(s.dirtyPot or 0) },
        }))
    end
end

local lastBuyer = {}

function Heists.PickBuyer(heist, list)
    list = list or Config.HeistBuyerLocations or {}
    if #list == 0 then return nil end
    local idx = math.random(#list)
    if #list > 1 and idx == lastBuyer[heist] then idx = (idx % #list) + 1 end
    lastBuyer[heist] = idx
    return list[idx]
end

local DefaultBegin, DefaultFinish = {}, {}

DefaultBegin.deliver = function(s, step, src)
    if not step.coords or not Security.Near(src, step.coords, step.maxDistance or 6.0) then return false, L('too_far') end
    local total = 0
    for _, item in ipairs(step.deliverItems) do total = total + Bridge.GetCount(src, item) end
    if total < 1 then return false, L('no_items_to_deliver') end
    return true
end

DefaultFinish.deliver = function(s, step, src)
    if not step.coords or not Security.Near(src, step.coords, step.maxDistance or 6.0) then return false, L('too_far') end
    local total, removed = 0, {}
    for _, item in ipairs(step.deliverItems) do
        local c = Bridge.GetCount(src, item)
        if c > 0 and Bridge.RemoveItem(src, item, c) then
            total = total + c
            removed[item] = c
            local f = Config.Fence[item]
            s.pot = s.pot + (f and f.min or 200) * c
        end
    end
    if total == 0 then return false, L('no_items_to_deliver') end
    local missing = Heists.RecordDelivery(s, step, removed, src)
    if missing > 0 then
        for m in pairs(s.members) do Bridge.Notify(m, L('deliver_partial', total, missing), 'inform') end
        Heists.Broadcast(s)
        return false
    end
    return true
end

local function hookFor(kind, h, step)
    local own = h[kind] and h[kind][step.type]
    if own then return own end
    if step.deliverItems then return (kind == 'begin' and DefaultBegin or DefaultFinish)[step.type] end
end

function Heists.DeliverProgress(s, step)
    local delivered, looted = 0, 0
    for _, item in ipairs(step.deliverItems or {}) do
        delivered = delivered + ((s.delivered or {})[item] or 0)
        looted = looted + ((s.looted or {})[item] or 0)
    end
    return delivered, looted
end

function Heists.RecordDelivery(s, step, removed, src)
    s.delivered = s.delivered or {}
    local lines = {}
    for item, c in pairs(removed) do
        s.delivered[item] = (s.delivered[item] or 0) + c
        lines[#lines + 1] = ('%dx %s'):format(c, Bridge.ItemLabel(item))
    end
    local missing = 0
    for _, item in ipairs(step.deliverItems or {}) do
        missing = missing + math.max(0, ((s.looted or {})[item] or 0) - (s.delivered[item] or 0))
    end
    local d, l = Heists.DeliverProgress(s, step)
    Logs.Send('delivery', missing > 0 and 'Partial hand-in at the buyer' or 'Hand-in at the buyer (everything delivered)', src and Logs.Player(src) or '', 'loot', Logs.HeistFields(s, {
        { name = 'Delivered', value = table.concat(lines, ', '), inline = false },
        { name = 'Status', value = ('%d / %d'):format(d, l) },
        { name = 'Pot', value = Logs.Money(s.pot) },
    }))
    return missing
end

local function deliverStep(s)
    for i, st in ipairs(s.steps) do
        if st.type == 'deliver' and st.deliverItems then return st, i end
    end
end

local function canFinish(s)
    local st, i = deliverStep(s)
    if not st or s.done[i] or not isAvailable(s, i) then return false end
    local delivered = Heists.DeliverProgress(s, st)
    return delivered > 0
end
Heists.CanFinish = canFinish

-- price of a delivered item (ATM cassette: the buyer's price, otherwise Config.Fence min)
local function deliverValue(s, item, count)
    if s.heist == 'atm' then
        local price = s.cfg.buyer and s.cfg.buyer.pricePerCassette or { 1800, 3400 }
        local sum = 0
        for _ = 1, count do sum = sum + Utils.RandRange(price) end
        return sum
    end
    local f = Config.Fence[item]
    return (f and f.min or 200) * count
end

-- Admin finish: takes the deliverable items that were not handed in yet from the crew members
-- (at most as many as they obtained in this heist) and credits their value to the pot.
function Heists.AdminCollectDeliveries(s)
    local st, i = deliverStep(s)
    if not st or s.done[i] then return end
    s.delivered = s.delivered or {}
    local removedAll, value = {}, 0
    for _, item in ipairs(st.deliverItems) do
        local looted = (s.looted or {})[item]
        local left = looted and math.max(0, looted - (s.delivered[item] or 0)) or math.huge
        for src in pairs(s.members) do
            if left <= 0 then break end
            if GetPlayerName(src) then
                local c = math.min(Bridge.GetCount(src, item), left)
                if c > 0 and Bridge.RemoveItem(src, item, c) then
                    left = left - c
                    removedAll[item] = (removedAll[item] or 0) + c
                    value = value + deliverValue(s, item, c)
                end
            end
        end
    end
    if next(removedAll) then
        s.pot = s.pot + value
        Heists.RecordDelivery(s, st, removedAll, nil)
    end
    return removedAll, value
end

-- delivery ratio: delivered / obtained deliverable items (no deliver step = 1)
function Heists.DeliveryRatio(s)
    local st = deliverStep(s)
    if not st then return 1.0 end
    local delivered, looted = Heists.DeliverProgress(s, st)
    if looted <= 0 then return delivered > 0 and 1.0 or 0.0 end
    return math.min(1.0, delivered / looted)
end

local function buildSteps(s)
    local out = {}
    for _, base in ipairs(s.loc.steps or {}) do
        if base.type == 'smash' and not base.coords then
            for _, c in ipairs(s.loc.cases or {}) do
                out[#out + 1] = { type = 'smash', coords = c, loot = s.loc.caseLoot, optional = true,
                    alarm = base.alarm, time = base.time or 4, maxDistance = 1.8 }
            end
        elseif base.type == 'carry' then
            for _ = 1, (s.cfg.carry and s.cfg.carry.crates or 1) do out[#out + 1] = Utils.DeepCopy(base) end
        else
            out[#out + 1] = Utils.DeepCopy(base)
        end
    end
    return out
end

function Heists.Start(lobby)
    local cfg = Config.Heists[lobby.heist]
    local locKey, loc = lobby.location, nil
    local limit = Heists.LimitReason(lobby.heist)
    if limit then return false, limit end
    if cfg.locations and locKey and cfg.locations[locKey] and Heists.IsLocationBusy(lobby.heist, locKey) then
        return false, L('location_busy')
    end

    if cfg.locations then
        if not locKey or locKey == 'random' or not cfg.locations[locKey] then
            local pool = {}
            for k in pairs(cfg.locations) do
                if Cooldowns.ForHeist(lobby.heist, k) == 0 and not Heists.IsLocationBusy(lobby.heist, k) then pool[#pool + 1] = k end
            end
            if #pool == 0 then return false, L('no_location') end
            locKey = pool[math.random(#pool)]
        end
        loc = cfg.locations[locKey]
    else
        locKey = 'dynamic'
        loc = { label = cfg.label, steps = cfg.steps }
    end

    nextId = nextId + 1
    local s = {
        id = nextId, heist = lobby.heist, cfg = cfg, locKey = locKey, loc = loc,
        leader = lobby.leader, members = {}, done = {}, busy = {}, pot = 0, dirtyPot = 0,
        startedAt = os.time(), phase = 'active', alarmed = false,
        entities = {}, data = {}, clientData = {}, idents = {}, offline = {},
    }
    for src in pairs(lobby.members) do
        s.members[src] = true
        s.idents[src] = Bridge.GetIdentifier(src)
        if lobby.shares and s.idents[src] then
            s.shares = s.shares or {}
            s.shares[s.idents[src]] = lobby.shares[src] or 0
        end
        local p = Profile.Get(src)
        s.aliases = s.aliases or {}
        if s.idents[src] then s.aliases[s.idents[src]] = { alias = p and p.alias or ('#' .. src), anonymous = p and p.anonymous or false } end
        Heists.byPlayer[src] = s.id
    end
    s.steps = buildSteps(s)
    for _, st in ipairs(s.steps) do
        if st.type == 'keycode' and not s.code then s.code = ('%04d'):format(math.random(0, 9999)); s.codeWrong = 0 end
        if st.type == 'deliver' and st.randomBuyer then
            local pick = Heists.PickBuyer(lobby.heist, st.buyerLocations)
            if pick then
                local c = pick.coords
                st.coords = vector3(c.x, c.y, c.z)
                st.npc = c
                st.label = L('deliver_to_buyer', pick.label)
                s.buyerLabel = pick.label
                s.clientData.npc = c
                s.clientData.place = pick.label
            end
        end
    end
    for _, st in ipairs(s.steps) do
        if st.coords then s.origin = vector3(st.coords.x, st.coords.y, st.coords.z) break end
    end
    s.cooldownKey = Heists.CooldownKey(s.heist, s.leader, locKey)
    Heists.sessions[s.id] = s

    if cfg.containers then GlobalState[('bsr_active:%s:%s'):format(s.heist, s.locKey)] = true end

    local h = hooks(s)
    if h.setup then
        local ok, err = pcall(h.setup, s)
        if not ok then
            print('[bs_robberies] setup failed: ' .. tostring(err))
            Heists.Cleanup(s)
            return false, L('invalid_request')
        end
    end

    local ids = {}
    each(s, function(src) ids[#ids + 1] = Bridge.GetIdentifier(src) end)
    s.historyId = MySQL.insert.await('INSERT INTO bs_robberies_history (heist, location, leader, members) VALUES (?, ?, ?, ?)',
        { s.heist, locKey, Bridge.GetIdentifier(s.leader) or '?', json.encode(ids) })

    SetTimeout(Config.HeistTimeLimit * 60000, function()
        if Heists.sessions[s.id] == s then Heists.Fail(s, 'timeout') end
    end)

    local payload = Heists.Payload(s)
    each(s, function(src)
        TriggerClientEvent('bs_robberies:client:heistStart', src, payload)
        Bridge.Notify(src, L('heist_started', cfg.label), 'success')
    end)

    local names = {}
    for _, src in ipairs(members(s)) do names[#names + 1] = Logs.Player(src) end
    Logs.Send('heists', ('Heist started: %s'):format(cfg.label), Logs.Crew(s), 'start', {
        { name = 'Location', value = loc.label or locKey },
        { name = 'Police online', value = tostring(Bridge.PoliceCount()) },
        { name = 'Session', value = '#' .. s.id },
    })
    return true
end

Security.Callback('beginStep', function(src, sessionId, idx, extra)
    local s = Heists.GetByPlayer(src)
    if not s or s.id ~= sessionId or s.phase == 'ended' then return false, L('invalid_request') end
    idx = tonumber(idx)
    local step = idx and s.steps[idx]
    if not step or step.type == 'eliminate' then return false, L('invalid_request') end
    if not isAvailable(s, idx) then return false, L('step_locked') end

    local b = s.busy[idx]
    if b and b.src ~= src and GetGameTimer() - b.t < 180000 and s.members[b.src] then return false, L('step_busy') end
    for i, bb in pairs(s.busy) do if bb.src == src and i ~= idx then s.busy[i] = nil end end

    if step.item and Bridge.GetCount(src, step.item) < 1 then
        return false, L('missing_item', Bridge.ItemLabel(step.item))
    end

    local h = hooks(s)
    local data
    local beginFn = hookFor('begin', h, step)
    if beginFn then
        local ok, err, d = beginFn(s, step, src, extra)
        if not ok then return false, err or L('invalid_request') end
        data = d
    else
        if step.coords and not Security.Near(src, step.coords, step.maxDistance) then
            Security.Flag(src, 'beginStep distance', ('%s step %d (%s)'):format(s.heist, idx, step.type))
            return false, L('too_far')
        end
        local check = TypeChecks[step.type]
        if check then
            local ok, err = check(s, step, src)
            if not ok then return false, err end
        end
    end

    s.busy[idx] = { src = src, t = GetGameTimer() }

    if step.alarm and not s.alarmed then
        s.alarmed = true
        Heists.Dispatch(s, step.coords or s.origin, 'alarm')
    end

    local mg = step.minigame and Utils.Merge(Config.Minigames[step.minigame], step.mg) or nil
    return true, { mg = mg, data = data }
end)

function Heists.MarkDone(s, idx, src)
    local step = s.steps[idx]
    s.done[idx] = true
    s.busy[idx] = nil
    if src then
        if step.item then Tools.Wear(src, step.item, 1) end
        Heists.GiveLoot(s, src, step.loot, step.type == 'drill' and s.heist ~= 'atm')
        Bridge.Notify(src, L('step_done', stepLabel(step)), 'success')
    end
    Logs.Send('steps', ('Step completed: %s'):format(stepLabel(step)), src and Logs.Player(src) or '*server*', 'info', Logs.HeistFields(s, {
        { name = 'Step', value = ('%d / %d'):format(idx, #s.steps) },
        { name = 'Tool', value = step.item and Bridge.ItemLabel(step.item) or '-' },
    }))
    if step.doorId then Bridge.UnlockDoor(step.doorId) end

    if step.opensDoor and s.loc.doors then
        local names = type(step.opensDoor) == 'table' and step.opensDoor or { step.opensDoor }
        for _, name in ipairs(names) do
            if s.loc.doors[name] then
                local key = ('bsr_door:%s:%s:%s'):format(s.heist, s.locKey, name)
                local token = os.time()
                GlobalState[key] = token
                SetTimeout((s.loc.doorOpenTime or 600) * 1000, function()
                    if GlobalState[key] == token then GlobalState[key] = nil end
                end)
            end
        end
    end

    if step.revealsCode and s.code and not s.codeRevealed then
        s.codeRevealed = true
        each(s, function(m) Bridge.Notify(m, L('code_found', s.code), 'success') end)
    end

    if step.takeProp and step.prop and step.coords then
        local key = ('bsr_taken:%s:%s'):format(s.heist, s.locKey)
        local list = GlobalState[key] or {}
        local copy = {}
        for i, e in ipairs(list) do copy[i] = e end
        copy[#copy + 1] = { m = type(step.prop) == 'table' and step.prop[1] or step.prop, x = step.coords.x, y = step.coords.y, z = step.coords.z }
        GlobalState[key] = copy
    end

    local allHacked = true
    for i, st in ipairs(s.steps) do
        if st.type == 'hack' and not s.done[i] then allHacked = false break end
    end
    local byStep = false
    for _, st in ipairs(s.steps) do if st.opensVault then byStep = true break end end
    local openNow = byStep and step.opensVault or (not byStep and step.type == 'hack' and allHacked)
    if openNow and s.loc.vaultDoor and not s.vaultOpened then
        s.vaultOpened = true
        local key = ('bsr_vault:%s:%s'):format(s.heist, s.locKey)
        local vd = s.loc.vaultDoor
        GlobalState[key] = { model = vd.model, coords = { x = vd.coords.x, y = vd.coords.y, z = vd.coords.z }, open = vd.open,
            closed = vd.closed, duration = vd.duration }
        SetTimeout((s.cfg.vaultOpenTime or 600) * 1000, function() GlobalState[key] = nil end)
    end

    local h = hooks(s)
    if h.onDone then h.onDone(s, idx, step, src) end

    if requiredDone(s) then
        local last = s.steps[#s.steps]
        if last.type == 'deliver' and s.done[#s.steps] then
            return Heists.Complete(s)
        elseif s.phase == 'active' then
            s.phase = 'escape'
            each(s, function(m) Bridge.Notify(m, L('escape_now', math.floor(Config.EscapeDistance)), 'inform') end)
        end
    end
    Heists.Broadcast(s)
end

Security.Callback('finishStep', function(src, sessionId, idx, success, extra)
    local s = Heists.GetByPlayer(src)
    if not s or s.id ~= sessionId or s.phase == 'ended' then return false end
    idx = tonumber(idx)
    local step = idx and s.steps[idx]
    local b = step and s.busy[idx]
    if not b or b.src ~= src then return false end
    s.busy[idx] = nil

    if success ~= true then
        if step.item and Config.Tools[step.item] and (Config.Tools[step.item].failWear or 0) > 0 then
            Tools.Wear(src, step.item, Config.Tools[step.item].failWear)
        end
        local h = hooks(s)
        if h.onFail then h.onFail(s, idx, step, src) end
        Bridge.Notify(src, L('step_failed'), 'error')
        Logs.Send('steps', ('Step failed: %s'):format(stepLabel(step)), Logs.Player(src), 'fail', Logs.HeistFields(s))
        return true
    end

    local elapsed = (GetGameTimer() - b.t) / 1000
    local minTime = math.max(ServerConfig.Security.MinStepSeconds, (step.time or 0) * 0.85)
    if elapsed < minTime then
        Security.Flag(src, 'finishStep too fast', ('%s step %d: %.1fs < %.1fs'):format(s.heist, idx, elapsed, minTime))
        return false
    end

    if step.type == 'keycode' then
        local code = type(extra) == 'table' and tostring(extra.code or '') or ''
        if not s.code or code ~= s.code then
            s.codeWrong = (s.codeWrong or 0) + 1
            local left = (step.maxAttempts or 3) - s.codeWrong
            if left <= 0 and not s.codeAlarm then
                s.codeAlarm = true
                s.alarmed = true
                Heists.Dispatch(s, step.coords, 'alarm')
                each(s, function(m) Bridge.Notify(m, L('code_alarm'), 'error') end)
            else
                Bridge.Notify(src, L('code_wrong', math.max(0, left)), 'error')
            end
            return false
        end
    end

    local h = hooks(s)
    local finishFn = hookFor('finish', h, step)
    if finishFn then
        local ok, err = finishFn(s, step, src, extra)
        if not ok then
            if err then Bridge.Notify(src, err, 'error') end
            return false
        end
    else
        if step.coords and not Security.Near(src, step.coords, step.maxDistance) then
            Security.Flag(src, 'finishStep distance', ('%s step %d (%s)'):format(s.heist, idx, step.type))
            return false
        end
        local check = TypeChecks[step.type]
        if check and step.type ~= 'aim_clerk' and not check(s, step, src) then return false end
        if step.item and Bridge.GetCount(src, step.item) < 1 then return false end
    end

    Heists.MarkDone(s, idx, src)
    return true
end)

Security.Callback('escape', function(src, sessionId)
    local s = Heists.GetByPlayer(src)
    if not s or s.id ~= sessionId or s.phase ~= 'escape' then return false end
    local pc = Security.Coords(src)
    if not pc or not s.origin or #(pc - s.origin) < Config.EscapeDistance then return false end

    -- The escape only succeeds when EVERY (online) member has left the area.
    local remaining = 0
    for m in pairs(s.members) do
        local mc = Security.Coords(m)
        if not mc or #(mc - s.origin) < Config.EscapeDistance then remaining = remaining + 1 end
    end
    if remaining > 0 then
        s.escapeWaitNotified = s.escapeWaitNotified or {}
        if not s.escapeWaitNotified[src] then
            s.escapeWaitNotified[src] = true
            Bridge.Notify(src, L('escape_wait', remaining), 'inform')
        end
        return false
    end

    Heists.Complete(s)
    return true
end)

Security.Callback('finishHeist', function(src)
    local s = Heists.GetByPlayer(src)
    if not s then return false, L('invalid_request') end
    if s.leader ~= src then return false, L('not_leader') end
    if not canFinish(s) then return false, L('finish_not_ready') end
    local st = deliverStep(s)
    local d, l = 0, 0
    if st then d, l = Heists.DeliverProgress(s, st) end
    Logs.Send('heists', ('Finish button: %s'):format(s.cfg.label), Logs.Player(src), 'warn', Logs.HeistFields(s, {
        { name = 'Delivered', value = ('%d / %d'):format(d, l) },
    }))
    Heists.Complete(s)
    return true
end)

Security.Callback('thermiteFx', function(src, pos, seconds)
    local s = Heists.GetByPlayer(src)
    if not s or type(pos) ~= 'table' or not tonumber(pos.x) then return false end
    local placing = false
    for i, st in ipairs(s.steps) do
        if st.type == 'thermite' and s.busy[i] and s.busy[i].src == src then placing = true break end
    end
    if not placing then return false end
    local p = vector3(pos.x + 0.0, pos.y + 0.0, pos.z + 0.0)
    if not Security.Near(src, p, 6.0) then return false end
    TriggerClientEvent('bs_robberies:client:thermiteFx', -1, { x = p.x, y = p.y, z = p.z }, math.min(30, tonumber(seconds) or 10))
    return true
end)

Security.Callback('abortHeist', function(src)
    local s = Heists.GetByPlayer(src)
    if not s then return false, L('invalid_request') end
    if s.leader ~= src then return false, L('not_leader') end
    Logs.Send('heists', ('Heist aborted: %s'):format(s.cfg.label), Logs.Player(src), 'fail', Logs.HeistFields(s))
    Heists.Fail(s, 'aborted')
    return true
end)

function Heists.Complete(s)
    if s.phase == 'ended' then return end
    s.phase = 'ended'
    local cfg, rewards = s.cfg, s.cfg.rewards or {}
    local online = {}
    for src in pairs(s.members) do
        if GetPlayerName(src) then online[#online + 1] = src end
    end

    local total = math.floor(s.pot + Utils.RandRange(rewards.money) * Heists.DeliveryRatio(s))
    local dirtyTotal = math.floor(s.dirtyPot or 0)
    local n = #online
    local function split(sum)
        local out = {}
        local weights, wsum = {}, 0
        if s.shares then
            for _, src in ipairs(online) do
                local w = s.shares[s.idents[src]] or 0
                weights[src] = w; wsum = wsum + w
            end
        end
        if n > 0 and wsum > 0 then
            -- percentage split set by the crew leader (the share of dropped members is split proportionally among the online members)
            for _, src in ipairs(online) do out[src] = math.floor(sum * weights[src] / wsum) end
        elseif n > 0 then
            if Config.Lobby.PayoutSplit == 'leader_bonus' and s.members[s.leader] and n > 1 then
                local b = Config.Lobby.LeaderBonus
                for _, src in ipairs(online) do
                    out[src] = math.floor(sum * ((src == s.leader) and (1 + b) or 1) / (n + b))
                end
            else
                for _, src in ipairs(online) do out[src] = math.floor(sum / n) end
            end
        end
        return out
    end
    local shares, dirtyShares = split(total), split(dirtyTotal)
    local dirtyAcc = Config.DirtyAccount or 'black_money'

    local fieldLines = {}
    for _, src in ipairs(online) do
        local cleanShare, dirtyShare = shares[src] or 0, dirtyShares[src] or 0
        if cleanShare > 0 then Bridge.AddMoney(src, Config.HeistPayoutAccount or 'bank', cleanShare, 'bs_robberies heist') end
        if dirtyShare > 0 then Bridge.AddMoney(src, dirtyAcc, dirtyShare, 'bs_robberies heist (drill)') end
        local share = cleanShare + dirtyShare
        local xpGain = rewards.xp or 0
        Profile.AddXP(src, xpGain)
        local gc = Utils.RandRange(rewards.gcoin)
        if gc > 0 then Profile.AddGCoin(src, gc) end
        Heists.GiveLoot(s, src, { items = rewards.items })
        for _, w in ipairs(cfg.weaponRewards or {}) do
            if math.random(1, 100) <= (w.chance or 0) then
                Bridge.AddWeapon(src, w.weapon, w.ammo)
                Logs.Send('payout', 'Weapon reward', Logs.Player(src), 'payout', Logs.HeistFields(s, {
                    { name = 'Weapon', value = tostring(w.weapon) }, { name = 'Ammo', value = tostring(w.ammo or 0) },
                }))
            end
        end
        Profile.AddStats(src, 1, 0, share)
        Bridge.Notify(src, L('heist_complete', share, xpGain, gc, Config.CurrencyName), 'success')
        TriggerClientEvent('bs_robberies:client:heistEnd', src, {
            success = true, label = cfg.label, money = share, xp = xpGain, gcoin = gc, currency = Config.CurrencyName,
        })
        fieldLines[#fieldLines + 1] = ('%s  $%s | %d XP | %d GC'):format(Logs.Player(src), share, xpGain, gc)
        Logs.Send('payout', ('Payout: %s'):format(cfg.label), Logs.Player(src), 'payout', Logs.HeistFields(s, {
            { name = 'Money (' .. tostring(Config.HeistPayoutAccount or 'bank') .. ')', value = Logs.Money(cleanShare) },
            { name = 'Dirty money (' .. tostring(dirtyAcc) .. ')', value = Logs.Money(dirtyShare) },
            { name = 'XP', value = tostring(xpGain) },
            { name = Config.CurrencyName or 'Crypto', value = tostring(gc) },
        }))
    end

    if s.historyId then
        MySQL.update('UPDATE bs_robberies_history SET status = ?, payout = ?, finished_at = NOW() WHERE id = ?', { 'completed', total + dirtyTotal, s.historyId })
    end
    if s.cooldownKey then Cooldowns.Set(s.heist, s.cooldownKey, cfg.cooldown) end
    if cfg.cooldownGroup then
        Cooldowns.Set('group_' .. cfg.cooldownGroup, 'all', Config.CooldownGroups[cfg.cooldownGroup] and Config.CooldownGroups[cfg.cooldownGroup].cooldown or cfg.cooldown)
    end

    Logs.Send('heists', ('Heist completed: %s'):format(cfg.label), table.concat(fieldLines, '\n'), 'complete', {
        { name = 'Location', value = s.loc.label or s.locKey },
        { name = 'Total payout', value = Logs.Money(total) },
        { name = 'Dirty money', value = Logs.Money(dirtyTotal) },
        { name = 'Session', value = '#' .. s.id },
        { name = 'Duration', value = Cooldowns.Format(os.time() - s.startedAt) },
    })
    Heists.Cleanup(s, true)
end

function Heists.Fail(s, reason)
    if s.phase == 'ended' then return end
    s.phase = 'ended'
    local reasonText = L('fail_' .. reason)
    for src in pairs(s.members) do
        if GetPlayerName(src) then
            Profile.AddStats(src, 0, 1, 0)
            if Config.Progression.FailXP > 0 then Profile.AddXP(src, Config.Progression.FailXP) end
            Bridge.Notify(src, L('heist_failed', reasonText), 'error')
            TriggerClientEvent('bs_robberies:client:heistEnd', src, { success = false, label = s.cfg.label, reason = reasonText })
        end
    end
    if s.historyId then
        MySQL.update('UPDATE bs_robberies_history SET status = ?, finished_at = NOW() WHERE id = ?', { reason == 'aborted' and 'aborted' or 'failed', s.historyId })
    end
    if s.cooldownKey and s.alarmed then Cooldowns.Set(s.heist, s.cooldownKey, math.ceil((s.cfg.cooldown or 0) / 2)) end
    Logs.Send('heists', ('Heist failed: %s'):format(s.cfg.label), ('**Reason:** %s\n%s'):format(reasonText, Logs.Crew(s)), 'fail', {
        { name = 'Duration', value = Cooldowns.Format(os.time() - s.startedAt) },
        { name = 'Pot (lost)', value = Logs.Money(s.pot + (s.dirtyPot or 0)) },
        { name = 'Location', value = s.loc.label or s.locKey },
        { name = 'Session', value = '#' .. s.id },
    })
    if Editable.DispatchClear then
        local ok, err = pcall(Editable.DispatchClear, s.heist, s.id, reason)
        if not ok then print('[bs_robberies] dispatch clear error: ' .. tostring(err)) end
    end
    Heists.Cleanup(s, false)
end

local function restoreLocation(heist, locKey, cooldownKey)
    local cfg = Config.Heists[heist]
    local loc = cfg and cfg.locations and cfg.locations[locKey]
    for name in pairs(loc and loc.doors or {}) do GlobalState[('bsr_door:%s:%s:%s'):format(heist, locKey, name)] = nil end
    GlobalState[('bsr_active:%s:%s'):format(heist, locKey)] = nil
    if loc and loc.vaultDoor then GlobalState[('bsr_vault:%s:%s'):format(heist, locKey)] = nil end
    local key = ('bsr_taken:%s:%s'):format(heist, locKey)
    local openKey = ('bsr_open:%s:%s'):format(heist, locKey)
    if not GlobalState[key] and not GlobalState[openKey] then return end
    local function try()
        local rem = cooldownKey and Cooldowns.Remaining(heist, cooldownKey) or 0
        if rem > 0 then return SetTimeout(rem * 1000 + 1000, try) end
        GlobalState[key] = nil
        GlobalState[openKey] = nil
    end
    try()
end
Heists.RestoreLocation = restoreLocation

function Heists.Cleanup(s, success)
    restoreLocation(s.heist, s.locKey, s.cooldownKey)
    s.phase = 'ended'
    local h = hooks(s)
    if h.cleanup then pcall(h.cleanup, s, success) end
    for src in pairs(s.members) do
        if Heists.byPlayer[src] == s.id then Heists.byPlayer[src] = nil end
    end
    for ident, sid in pairs(Heists.byIdent) do
        if sid == s.id then Heists.byIdent[ident] = nil end
    end
    Heists.sessions[s.id] = nil
    local ents = s.entities
    SetTimeout(15000, function()
        for _, e in ipairs(ents) do
            if DoesEntityExist(e) then DeleteEntity(e) end
        end
    end)
end

function Heists.RemoveMember(src, dropped)
    local s = Heists.GetByPlayer(src)
    if not s then return end
    local ident = s.idents and s.idents[src]
    s.members[src] = nil
    if s.idents then s.idents[src] = nil end
    Heists.byPlayer[src] = nil
    for i, b in pairs(s.busy) do if b.src == src then s.busy[i] = nil end end

    local canRejoin = dropped and Config.Rejoin and Config.Rejoin.Enabled and ident and s.phase ~= 'ended'
    if canRejoin then
        s.offline[ident] = os.time()
        Heists.byIdent[ident] = s.id
        if s.leader == src then s.leaderIdent = ident end
    end

    if not next(s.members) then
        if not canRejoin then return Heists.Fail(s, 'abandoned') end
        local sid, since = s.id, os.time()
        s.emptySince = since
        SetTimeout((Config.Rejoin.GraceMinutes or 10) * 60000, function()
            local cur = Heists.sessions[sid]
            if cur and cur.emptySince == since and not next(cur.members) then Heists.Fail(cur, 'abandoned') end
        end)
        return
    end
    if s.leader == src then s.leader = next(s.members) end
    Logs.Send('crew', canRejoin and 'Member disconnected during the heist (may return)' or 'Member left the heist',
        ('%s\n`%s`'):format(GetPlayerName(src) or ('#' .. src), ident or '?'), 'warn', Logs.HeistFields(s))
    if canRejoin then
        local name = Bridge.GetName(src)
        for m in pairs(s.members) do Bridge.Notify(m, L('heist_member_dropped', name, Config.Rejoin.GraceMinutes or 10), 'warning') end
    end
    Heists.Broadcast(s)
end

AddEventHandler('playerDropped', function(reason)
    Debug.Log('info', 'player %s dropped (%s) - heist place kept', source, tostring(reason))
    Heists.RemoveMember(source, true)
end)
AddEventHandler('esx:playerLogout', function(src)
    src = tonumber(src) or source
    if src and Heists.byPlayer[src] then
        TriggerClientEvent('bs_robberies:client:heistEnd', src, { success = false, silent = true })
        Heists.RemoveMember(src, true)
    end
end)

local function tryRejoin(src, ident)
    if not ident then return end
    local sid = Heists.byIdent[ident]
    local s = sid and Heists.sessions[sid]
    if not s or s.phase == 'ended' then Heists.byIdent[ident] = nil return end
    if Heists.byPlayer[src] then return end

    Heists.byIdent[ident] = nil
    s.offline[ident] = nil
    s.emptySince = nil
    s.members[src] = true
    s.idents[src] = ident
    do
        local p = Profile.Get(src)
        s.aliases = s.aliases or {}
        s.aliases[ident] = { alias = p and p.alias or ('#' .. src), anonymous = p and p.anonymous or false }
    end
    Heists.byPlayer[src] = s.id
    if s.leaderIdent == ident or not s.members[s.leader] then s.leader = src; s.leaderIdent = nil end

    TriggerClientEvent('bs_robberies:client:heistStart', src, Heists.Payload(s))
    Bridge.Notify(src, L('heist_rejoined', s.cfg.label), 'success')
    Logs.Send('crew', 'Member rejoined the heist', Logs.Player(src), 'crew', Logs.HeistFields(s))
    for m in pairs(s.members) do
        if m ~= src then Bridge.Notify(m, L('heist_member_back', Bridge.GetName(src)), 'inform') end
    end
    Heists.Broadcast(s)
end

Editable.OnPlayerLoaded(function(src)
    local ident = Bridge.GetIdentifier(src)
    SetTimeout(4000, function()
        if GetPlayerName(src) then tryRejoin(src, ident) end
    end)
end)

CreateThread(function()
    for heist, cfg in pairs(Config.Heists) do
        for locKey, loc in pairs(cfg.locations or {}) do
            GlobalState[('bsr_taken:%s:%s'):format(heist, locKey)] = nil
            GlobalState[('bsr_open:%s:%s'):format(heist, locKey)] = nil
            GlobalState[('bsr_active:%s:%s'):format(heist, locKey)] = nil
            GlobalState[('bsr_vault:%s:%s'):format(heist, locKey)] = nil
            for name in pairs(loc.doors or {}) do GlobalState[('bsr_door:%s:%s:%s'):format(heist, locKey, name)] = nil end
        end
    end
end)

local function busyAt(heist, locKey)
    for _, s in pairs(Heists.sessions) do
        if s.heist == heist and s.locKey == locKey then return true end
    end
end
AddEventHandler('bs_robberies:cooldownCleared', function(heist, location)
    local cfg = Config.Heists[heist]
    if cfg and cfg.locations and cfg.locations[location] and not busyAt(heist, location) then
        GlobalState[('bsr_taken:%s:%s'):format(heist, location)] = nil
        GlobalState[('bsr_open:%s:%s'):format(heist, location)] = nil
    end
end)
AddEventHandler('bs_robberies:cooldownsReset', function(heist)
    for id, cfg in pairs(Config.Heists) do
        if not heist or heist == id then
            for locKey in pairs(cfg.locations or {}) do
                if not busyAt(id, locKey) then
                    GlobalState[('bsr_taken:%s:%s'):format(id, locKey)] = nil
                    GlobalState[('bsr_open:%s:%s'):format(id, locKey)] = nil
                end
            end
        end
    end
end)
