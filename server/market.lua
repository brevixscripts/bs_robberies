Market = {}
local M = Config.Market

local daily = {}
local listings = {}
local listingReserved = {}
local dailyReserved = {}
local tasks = {}
local nextTask = 0
local ready = false

local function today() return os.date('%Y-%m-%d') end
local function label(item) return Bridge.ItemLabel(item) end
local function floor(n) return math.floor(tonumber(n) or 0) end

local function priceRange(item)
    local t = Config.Tools[item]
    if t and t.price then
        local p = t.price
        local max = p.max or p.bank or p.black_money
        if max then return p.min or math.floor(max * 0.8), max, p.gcoin end
    end
    local m = M.Items[item]
    if m then return m.min, m.max, nil end
end

local function saveDaily(item)
    local d = daily[item]
    MySQL.query('INSERT INTO bs_robberies_market_daily (item, daily, remaining, day) VALUES (?, ?, ?, ?) ON DUPLICATE KEY UPDATE daily = VALUES(daily), remaining = VALUES(remaining), day = VALUES(day)',
        { item, d.daily, d.remaining, d.day })
end

local function rollDay(item)
    local d = daily[item]
    if d and d.day ~= today() then
        d.day, d.remaining = today(), d.daily
        saveDaily(item)
    end
    return d
end

Database.Ready(function()
    for _, r in ipairs(MySQL.query.await('SELECT * FROM bs_robberies_market_daily') or {}) do
        daily[r.item] = { daily = tonumber(r.daily) or 0, remaining = tonumber(r.remaining) or 0, day = r.day }
    end
    for item, n in pairs(M.Daily or {}) do
        if not daily[item] then
            daily[item] = { daily = n, remaining = n, day = today() }
            saveDaily(item)
        end
    end
    for item in pairs(daily) do rollDay(item) end

    for _, r in ipairs(MySQL.query.await('SELECT * FROM bs_robberies_market_listings WHERE amount > 0') or {}) do
        listings[r.id] = { id = r.id, seller = r.seller, seller_alias = r.seller_alias, item = r.item,
            amount = tonumber(r.amount), price = tonumber(r.price) }
    end
    ready = true
end)

local function tasksOf(ident)
    local out = {}
    for _, t in pairs(tasks) do if t.owner == ident then out[#out + 1] = t end end
    table.sort(out, function(a, b) return a.id < b.id end)
    return out
end

local function clientTasks(ident)
    local out, now = {}, os.time()
    for _, t in ipairs(tasksOf(ident)) do
        local c = t.coords
        out[#out + 1] = {
            id = t.id, kind = t.kind, item = t.item, itemLabel = label(t.item), amount = t.amount, place = t.place,
            coords = { x = c.x, y = c.y, z = c.z, w = c.w }, expiresIn = math.max(0, t.expires - now),
            model = t.kind == 'dropoff' and M.Npc.dropoffModel or M.Npc.pickupModel, scenario = M.Npc.scenario,
        }
    end
    return out
end

local function pushTasks(ident)
    local src = Profile.SourceOf(ident)
    if src then TriggerClientEvent('bs_robberies:client:marketTasks', src, clientTasks(ident)) end
end

local function releaseTask(t)
    if t.kind == 'pickup' then
        if t.listingId then
            listingReserved[t.listingId] = math.max(0, (listingReserved[t.listingId] or 0) - t.amount)
        elseif t.dailyItem then
            dailyReserved[t.dailyItem] = math.max(0, (dailyReserved[t.dailyItem] or 0) - t.amount)
        end
    end
    tasks[t.id] = nil
end

local lastLoc = {}

local function newTask(ident, kind, locs, fields)
    nextTask = nextTask + 1
    local idx = math.random(#locs)
    local key = ident .. ':' .. kind
    if #locs > 1 and idx == lastLoc[key] then idx = (idx % #locs) + 1 end
    lastLoc[key] = idx
    local loc = locs[idx]
    local minutes = kind == 'dropoff' and M.DropoffMinutes or M.PickupMinutes
    local t = { id = nextTask, owner = ident, kind = kind, coords = loc.coords, place = loc.label,
        expires = os.time() + (minutes or 30) * 60 }
    for k, v in pairs(fields) do t[k] = v end
    tasks[t.id] = t
    return t
end

CreateThread(function()
    while true do
        Wait(30000)
        local now = os.time()
        for id, t in pairs(tasks) do
            if t.expires <= now then
                releaseTask(t)
                local src = Profile.SourceOf(t.owner)
                if src then Bridge.Notify(src, L('market_task_expired', ('%dx %s'):format(t.amount, label(t.item))), 'warning') end
                pushTasks(t.owner)
            end
        end
    end
end)

local function paySeller(ident, amount, note)
    if amount <= 0 then return end
    local src = Profile.SourceOf(ident)
    if src then
        Bridge.AddMoney(src, M.Account, amount, 'bs_robberies market')
        Bridge.Notify(src, L('market_sold', note, amount), 'success')
    else
        MySQL.insert('INSERT INTO bs_robberies_market_payouts (identifier, amount, note) VALUES (?, ?, ?)', { ident, amount, note:sub(1, 120) })
    end
end

Editable.OnPlayerLoaded(function(src)
    local ident = Bridge.GetIdentifier(src)
    if not ident then return end
    SetTimeout(5000, function()
        if not GetPlayerName(src) then return end
        local rows = MySQL.query.await('SELECT id, amount FROM bs_robberies_market_payouts WHERE identifier = ?', { ident }) or {}
        local sum, ids = 0, {}
        for _, r in ipairs(rows) do sum = sum + (tonumber(r.amount) or 0); ids[#ids + 1] = r.id end
        if sum > 0 then
            MySQL.query.await(('DELETE FROM bs_robberies_market_payouts WHERE id IN (%s)'):format(table.concat(ids, ',')))
            Bridge.AddMoney(src, M.Account, sum, 'bs_robberies market (offline sales)')
            Bridge.Notify(src, L('market_payout_login', sum), 'success')
        end
        pushTasks(ident)
    end)
end)

function Market.TabletData(src)
    local ident = Bridge.GetIdentifier(src)
    local level = Profile.Level(src)

    local dl = {}
    for item in pairs(daily) do
        local d = rollDay(item)
        local min, max, gc = priceRange(item)
        if max and d.daily > 0 then
            local tool = Config.Tools[item]
            local minLevel = tool and tool.minLevel or 1
            dl[#dl + 1] = { item = item, label = label(item), remaining = math.max(0, d.remaining - (dailyReserved[item] or 0)),
                daily = d.daily, low = min, high = max, gcoin = (M.AllowGCoin and gc) or nil,
                minLevel = minLevel, locked = level < minLevel, owned = Bridge.GetCount(src, item) }
        end
    end
    table.sort(dl, function(a, b) return a.minLevel == b.minLevel and a.label < b.label or a.minLevel < b.minLevel end)

    local ls, mine = {}, {}
    for id, l in pairs(listings) do
        local _, max = priceRange(l.item)
        local avail = l.amount - (listingReserved[id] or 0)
        local row = { id = id, item = l.item, label = label(l.item), seller = l.seller_alias, available = avail,
            amount = l.amount, price = l.price, high = math.max(l.price, max or l.price), mine = l.seller == ident,
            reserved = listingReserved[id] or 0 }
        if row.mine then mine[#mine + 1] = row elseif avail > 0 then ls[#ls + 1] = row end
    end
    table.sort(ls, function(a, b) return a.label == b.label and a.price < b.price or a.label < b.label end)
    table.sort(mine, function(a, b) return a.id < b.id end)

    local sellable = {}
    for item, r in pairs(M.Items) do
        local owned = Bridge.GetCount(src, item)
        if owned > 0 then sellable[#sellable + 1] = { item = item, label = label(item), owned = owned, min = r.min, max = r.max } end
    end
    table.sort(sellable, function(a, b) return a.label < b.label end)

    return {
        daily = dl, listings = ls, myListings = mine, sellable = sellable, tasks = clientTasks(ident),
        maxPerOrder = M.MaxPerOrder, maxListings = M.MaxListingsPerPlayer, account = M.Account,
    }
end

local function guard(src)
    if not ready then return nil, L('invalid_request') end
    if Bridge.GetCount(src, Config.TabletItem) < 1 then return nil, L('no_tablet') end
    local ident = Bridge.GetIdentifier(src)
    if not ident then return nil, L('invalid_request') end
    if #tasksOf(ident) >= (M.MaxTasks or 3) then return nil, L('market_task_limit', M.MaxTasks or 3) end
    return ident
end

Security.Callback('marketOrder', function(src, data)
    if type(data) ~= 'table' then return false, L('invalid_request') end
    local ident, err = guard(src)
    if not ident then return false, err end
    local amount = floor(data.amount)
    if amount < 1 or amount > (M.MaxPerOrder or 10) then return false, L('invalid_request') end

    local t
    if data.kind == 'daily' then
        local item = tostring(data.item or '')
        local d = rollDay(item)
        local min, max, gc = priceRange(item)
        if not d or not max then return false, L('invalid_request') end
        local tool = Config.Tools[item]
        if tool and Profile.Level(src) < (tool.minLevel or 1) then return false, L('level_too_low', tool.minLevel) end
        if d.remaining - (dailyReserved[item] or 0) < amount then return false, L('market_not_available') end
        dailyReserved[item] = (dailyReserved[item] or 0) + amount
        t = newTask(ident, 'pickup', M.PickupLocations, { item = item, amount = amount, dailyItem = item,
            low = min, high = max, gcoin = (M.AllowGCoin and gc) or nil })
    elseif data.kind == 'listing' then
        local l = listings[floor(data.id)]
        if not l then return false, L('market_not_available') end
        if l.seller == ident then return false, L('market_own_listing') end
        if l.amount - (listingReserved[l.id] or 0) < amount then return false, L('market_not_available') end
        local _, max = priceRange(l.item)
        listingReserved[l.id] = (listingReserved[l.id] or 0) + amount
        t = newTask(ident, 'pickup', M.PickupLocations, { item = l.item, amount = amount, listingId = l.id,
            low = l.price, high = math.max(l.price, max or l.price) })
    else
        return false, L('invalid_request')
    end

    Bridge.Notify(src, L('market_pickup_set', t.place), 'success')
    Logs.Send('blackmarket', 'Market order (courier pickup)', Logs.Player(src), 'market', {
        { name = 'Item', value = ('%dx %s'):format(amount, label(t.item)) },
        { name = 'Price (no haggle / successful haggle)', value = ('%s / %s'):format(Logs.Money(t.high * amount), Logs.Money(t.low * amount)) },
        { name = 'Source', value = t.listingId and ('Player offer #%s'):format(t.listingId) or 'Daily stock' },
        { name = 'Place', value = tostring(t.place) },
    })
    pushTasks(ident)
    return true, BuildTabletData(src)
end)

Security.Callback('marketList', function(src, data)
    if type(data) ~= 'table' then return false, L('invalid_request') end
    local ident, err = guard(src)
    if not ident then return false, err end
    local item = tostring(data.item or '')
    local r = M.Items[item]
    local amount, price = floor(data.amount), floor(data.price)
    if not r or amount < 1 or amount > 100 then return false, L('invalid_request') end
    if price < r.min or price > r.max then return false, L('market_price_range', r.min, r.max) end
    if Bridge.GetCount(src, item) < amount then return false, L('not_enough_items') end

    local active = 0
    for _, l in pairs(listings) do if l.seller == ident then active = active + 1 end end
    for _, t in ipairs(tasksOf(ident)) do if t.kind == 'dropoff' then active = active + 1 end end
    if active >= (M.MaxListingsPerPlayer or 5) then return false, L('market_listing_limit', M.MaxListingsPerPlayer or 5) end

    local t = newTask(ident, 'dropoff', M.DropoffLocations, { item = item, amount = amount, price = price })
    Bridge.Notify(src, L('market_dropoff_set', t.place), 'success')
    Logs.Send('blackmarket', 'Sell offer started (courier drop-off)', Logs.Player(src), 'market', {
        { name = 'Item', value = ('%dx %s'):format(amount, label(item)) },
        { name = 'Unit price', value = Logs.Money(price) }, { name = 'Place', value = tostring(t.place) },
    })
    pushTasks(ident)
    return true, BuildTabletData(src)
end)

Security.Callback('marketCancelTask', function(src, data)
    local ident = Bridge.GetIdentifier(src)
    local t = type(data) == 'table' and tasks[floor(data.id)]
    if not t or t.owner ~= ident then return false, L('invalid_request') end
    releaseTask(t)
    pushTasks(ident)
    Bridge.Notify(src, L('market_cancelled'), 'inform')
    Logs.Send('blackmarket', 'Market task cancelled', Logs.Player(src), 'market', {
        { name = 'Item', value = ('%dx %s'):format(t.amount or 0, label(t.item)) }, { name = 'Type', value = tostring(t.kind) },
    })
    return true, BuildTabletData(src)
end)

Security.Callback('marketCancelListing', function(src, data)
    local ident = Bridge.GetIdentifier(src)
    local l = type(data) == 'table' and listings[floor(data.id)]
    if not l or l.seller ~= ident then return false, L('invalid_request') end
    if (listingReserved[l.id] or 0) > 0 then return false, L('market_listing_reserved') end
    if not Bridge.CanCarry(src, l.item, l.amount) then return false, L('cant_carry') end
    listings[l.id] = nil
    MySQL.query.await('DELETE FROM bs_robberies_market_listings WHERE id = ?', { l.id })
    Bridge.AddItem(src, l.item, l.amount)
    Bridge.Notify(src, L('market_cancelled'), 'inform')
    Logs.Send('blackmarket', 'Sell offer withdrawn', Logs.Player(src), 'market', {
        { name = 'Item', value = ('%dx %s'):format(l.amount, label(l.item)) }, { name = 'Offer', value = '#' .. l.id },
    })
    return true, BuildTabletData(src)
end)

local function myTask(src, id, kind)
    local t = tasks[floor(id)]
    if not t or t.kind ~= kind or t.owner ~= Bridge.GetIdentifier(src) then return nil, L('invalid_request') end
    if not Security.Near(src, vector3(t.coords.x, t.coords.y, t.coords.z), 6.0) then return nil, L('too_far') end
    return t
end

Security.Callback('marketDropoff', function(src, id)
    local t, err = myTask(src, id, 'dropoff')
    if not t then return false, err end
    if Bridge.GetCount(src, t.item) < t.amount then return false, L('not_enough_items') end
    if not Bridge.RemoveItem(src, t.item, t.amount) then return false, L('not_enough_items') end

    local ident = t.owner
    local p = Profile.Get(src)
    local alias = p and p.alias or '?'
    local newId = MySQL.insert.await('INSERT INTO bs_robberies_market_listings (seller, seller_alias, item, amount, price) VALUES (?, ?, ?, ?, ?)',
        { ident, alias, t.item, t.amount, t.price })
    if not newId then
        Bridge.AddItem(src, t.item, t.amount)
        return false, L('invalid_request')
    end
    listings[newId] = { id = newId, seller = ident, seller_alias = alias, item = t.item, amount = t.amount, price = t.price }
    tasks[t.id] = nil
    Bridge.Notify(src, L('market_dropoff_done', t.amount, label(t.item)), 'success')
    Logs.Send('blackmarket', 'Market offer listed', Logs.Player(src), 'market', {
        { name = 'Item', value = ('%dx %s'):format(t.amount, label(t.item)) },
        { name = 'Unit price', value = ('$%s'):format(t.price) },
    })
    pushTasks(ident)
    return true
end)

Security.Callback('marketOffer', function(src, id)
    local t, err = myTask(src, id, 'pickup')
    if not t then return false, err end
    return true, {
        id = t.id, item = t.item, itemLabel = label(t.item), amount = t.amount,
        high = t.high * t.amount, low = t.low * t.amount,
        gcoin = t.gcoin and (t.gcoin * t.amount) or nil, currency = Config.CurrencyName,
        haggled = t.haggled == true,
    }
end)

Security.Callback('marketPickup', function(src, data)
    if type(data) ~= 'table' then return false, L('invalid_request') end
    local t, err = myTask(src, data.id, 'pickup')
    if not t then return false, err end
    if not Bridge.CanCarry(src, t.item, t.amount) then return false, L('cant_carry') end

    local mode = data.mode
    local total, paidGcoin, forced = t.high * t.amount, nil, false
    if mode == 'haggle' then
        if t.haggled then return false, L('market_haggle_used') end
        t.haggled = true
        if data.success == true then total = t.low * t.amount else forced = true end
        Logs.Send('blackmarket', data.success == true and 'Haggle successful' or 'Haggle failed (higher price)', Logs.Player(src), 'market', {
            { name = 'Item', value = ('%dx %s'):format(t.amount, label(t.item)) }, { name = 'Price', value = Logs.Money(total) },
        })
    elseif mode == 'gcoin' then
        if not t.gcoin then return false, L('invalid_request') end
        paidGcoin = t.gcoin * t.amount
    end

    if paidGcoin then
        if not Profile.RemoveGCoin(src, paidGcoin) then return false, L('not_enough_gcoin', Config.CurrencyName) end
    elseif not Bridge.RemoveMoney(src, M.Account, total, 'bs_robberies market') then
        if forced then
            Logs.Send('blackmarket', 'Order lost (could not pay after the haggle)', Logs.Player(src), 'market', {
                { name = 'Item', value = ('%dx %s'):format(t.amount, label(t.item)) }, { name = 'Price', value = Logs.Money(total) },
            })
            releaseTask(t)
            pushTasks(t.owner)
            return false, L('market_cant_afford_forced')
        end
        return false, L('not_enough_money')
    end

    local tool = Config.Tools[t.item]
    local meta = (Bridge.InvMode() == 'ox' and tool and (tool.durability or 1) > 1) and { durability = 100 } or nil
    if not Bridge.AddItem(src, t.item, t.amount, meta) then
        if paidGcoin then Profile.AddGCoin(src, paidGcoin) else Bridge.AddMoney(src, M.Account, total, 'bs_robberies market refund') end
        return false, L('cant_carry')
    end

    if t.dailyItem then
        local d = daily[t.dailyItem]
        dailyReserved[t.dailyItem] = math.max(0, (dailyReserved[t.dailyItem] or 0) - t.amount)
        if d then d.remaining = math.max(0, d.remaining - t.amount); saveDaily(t.dailyItem) end
    elseif t.listingId then
        local l = listings[t.listingId]
        listingReserved[t.listingId] = math.max(0, (listingReserved[t.listingId] or 0) - t.amount)
        if l then
            l.amount = l.amount - t.amount
            if l.amount <= 0 then
                listings[l.id] = nil
                MySQL.query('DELETE FROM bs_robberies_market_listings WHERE id = ?', { l.id })
            else
                MySQL.query('UPDATE bs_robberies_market_listings SET amount = ? WHERE id = ?', { l.amount, l.id })
            end
            paySeller(l.seller, l.price * t.amount, ('%dx %s'):format(t.amount, label(t.item)))
            Logs.Send('blackmarket', 'Seller paid', ('Seller: `%s`\nBuyer: %s'):format(l.seller, Logs.Player(src)), 'payout', {
                { name = 'Item', value = ('%dx %s'):format(t.amount, label(t.item)) }, { name = 'Amount', value = Logs.Money(l.price * t.amount) },
            })
        end
    end
    tasks[t.id] = nil

    if paidGcoin then
        Bridge.Notify(src, L('market_bought_gcoin', t.amount, label(t.item), paidGcoin, Config.CurrencyName), 'success')
    else
        Bridge.Notify(src, L('market_bought', t.amount, label(t.item), total), 'success')
    end
    MySQL.insert('INSERT INTO bs_robberies_transactions (identifier, type, item, amount, currency, price) VALUES (?, ?, ?, ?, ?, ?)',
        { t.owner, 'buy', t.item, t.amount, paidGcoin and 'gcoin' or 'bank', paidGcoin or total })
    Logs.Send('blackmarket', 'Market purchase', Logs.Player(src), 'market', {
        { name = 'Item', value = ('%dx %s'):format(t.amount, label(t.item)) },
        { name = 'Paid', value = paidGcoin and ('%s %s'):format(paidGcoin, Config.CurrencyName) or ('$%s'):format(total) },
        { name = 'Source', value = t.listingId and ('Player offer #%s'):format(t.listingId) or 'Daily stock' },
    })
    pushTasks(t.owner)
    return true, { paid = paidGcoin or total, gcoin = paidGcoin ~= nil }
end)

function Market.AdminData()
    local dl = {}
    for item in pairs(daily) do
        local d = rollDay(item)
        dl[#dl + 1] = { item = item, label = label(item), daily = d.daily, remaining = d.remaining, reserved = dailyReserved[item] or 0 }
    end
    table.sort(dl, function(a, b) return a.label < b.label end)
    local ls = {}
    for id, l in pairs(listings) do
        ls[#ls + 1] = { id = id, item = l.item, label = label(l.item), seller = l.seller_alias, amount = l.amount, price = l.price,
            reserved = listingReserved[id] or 0 }
    end
    table.sort(ls, function(a, b) return a.id < b.id end)
    local items = {}
    for name, t in pairs(Config.Tools) do items[#items + 1] = { item = name, label = t.label } end
    for name in pairs(M.Items) do
        if not Config.Tools[name] then items[#items + 1] = { item = name, label = label(name) } end
    end
    table.sort(items, function(a, b) return a.label < b.label end)
    return { daily = dl, listings = ls, items = items }
end

function Market.AdminSetDaily(item, dailyN, remaining)
    if not priceRange(item) then return false end
    dailyN = math.max(0, floor(dailyN))
    remaining = remaining ~= nil and math.max(0, floor(remaining)) or dailyN
    daily[item] = { daily = dailyN, remaining = remaining, day = today() }
    saveDaily(item)
    return true
end

function Market.AdminRemoveListing(id)
    local l = listings[floor(id)]
    if not l then return false end
    if (listingReserved[l.id] or 0) > 0 then return false end
    listings[l.id] = nil
    MySQL.query('DELETE FROM bs_robberies_market_listings WHERE id = ?', { l.id })
    local src = Profile.SourceOf(l.seller)
    if src and Bridge.AddItem(src, l.item, l.amount) then
        Bridge.Notify(src, L('market_admin_removed'), 'warning')
    else
        paySeller(l.seller, l.price * l.amount, ('%dx %s (admin)'):format(l.amount, label(l.item)))
    end
    return true
end
