--[[
    BS Robberies - editable integrations
    ---------------------------------------------------------------------
    This file is loaded on the client AND the server. Everything below has a
    working default for ESX, QBCore and Qbox. To plug in your own system,
    simply overwrite the function you need (at the bottom of the matching
    section, or in the "YOUR OVERRIDES" blocks).

    Example (server side):
        function Editable.Notify(src, msg, kind)
            exports['my_notify']:Send(src, msg, kind)
        end
]]

Editable = Editable or {}

local function started(name) return GetResourceState(name) == 'started' end

local function detectFramework()
    local want = tostring(Config.Framework or 'auto'):lower()
    if want ~= 'auto' then return want end
    -- prefer the framework that is already running, otherwise the one that is installed
    -- (so the resource may also start before the framework)
    local order = { { 'qbx_core', 'qbox' }, { 'qb-core', 'qb' }, { 'es_extended', 'esx' } }
    for _, f in ipairs(order) do
        if started(f[1]) then return f[2] end
    end
    for _, f in ipairs(order) do
        local state = GetResourceState(f[1])
        if state ~= 'missing' and state ~= 'unknown' then return f[2] end
    end
    return 'standalone'
end

Editable.Framework = detectFramework()
local FW = Editable.Framework
local IS_QB = FW == 'qb' or FW == 'qbox'

-- =====================================================================
--  CLIENT
-- =====================================================================
if not IsDuplicityVersion() then
    -- Notification shown to the player. kind: 'inform' | 'success' | 'warning' | 'error'
    function Editable.Notify(msg, kind)
        lib.notify({ title = L('notify_title'), description = msg, type = kind or 'inform' })
    end

    -- Called when the tablet / admin panel opens or closes (hide your HUD here).
    --   state = true when opened, false when closed
    function Editable.OnTabletToggle(state)
        -- example: exports['my_hud']:SetVisible(not state)
    end

    return
end

-- =====================================================================
--  SERVER
-- =====================================================================
local ESX, QB

local function getESX()
    if not ESX then
        local ok, o = pcall(function() return exports['es_extended']:getSharedObject() end)
        ESX = ok and o or nil
    end
    return ESX
end

local function getQB()
    if not QB then
        local ok, o = pcall(function() return exports['qb-core']:GetCoreObject() end)
        QB = ok and o or nil
    end
    return QB
end

local function esxPlayer(src)
    local x = getESX()
    return x and x.GetPlayerFromId(src) or nil
end

local function qbPlayer(src)
    if FW == 'qbox' then
        local ok, p = pcall(function() return exports.qbx_core:GetPlayer(src) end)
        return ok and p or nil
    end
    local q = getQB()
    return q and q.Functions.GetPlayer(src) or nil
end

local function license(src)
    return GetPlayerIdentifierByType and GetPlayerIdentifierByType(src, 'license') or nil
end

if FW == 'standalone' then
    print('^3[bs_robberies] No supported framework found (ESX / QBCore / Qbox).^7 ' ..
        'Fill in the hooks in editable/custom.lua (identifier, money, inventory, police count).')
end

-- ---------------------------------------------------------------------
--  Notifications
-- ---------------------------------------------------------------------
function Editable.Notify(src, msg, kind)
    TriggerClientEvent('ox_lib:notify', src, { title = L('notify_title'), description = msg, type = kind or 'inform' })
end

-- ---------------------------------------------------------------------
--  Player data
-- ---------------------------------------------------------------------

-- Unique, persistent character identifier (used as the database key).
function Editable.GetIdentifier(src)
    if FW == 'esx' then
        local x = esxPlayer(src)
        return x and x.identifier or nil
    elseif IS_QB then
        local p = qbPlayer(src)
        return p and p.PlayerData and p.PlayerData.citizenid or nil
    end
    return license(src)
end

-- Character first / last name. Return nil when unknown.
function Editable.GetCharName(src)
    if FW == 'esx' then
        local x = esxPlayer(src)
        if not x then return nil end
        local first, last = x.get and x.get('firstName'), x.get and x.get('lastName')
        if (not first or first == '') and x.getName then
            local full = x.getName() or ''
            first, last = full:match('^(%S+)%s+(.+)$')
            first = first or full
        end
        return first, last
    elseif IS_QB then
        local p = qbPlayer(src)
        local ci = p and p.PlayerData and p.PlayerData.charinfo
        if ci then return ci.firstname, ci.lastname end
    end
    return nil
end

-- Full display name used in logs.
function Editable.GetName(src)
    local first, last = Editable.GetCharName(src)
    if first and first ~= '' then return (((first or '') .. ' ' .. (last or '')):gsub('%s+$', '')) end
    return GetPlayerName(src) or ('#' .. tostring(src))
end

-- Server ids of every player that has a loaded character.
function Editable.GetPlayers()
    local out = {}
    if FW == 'esx' then
        local x = getESX()
        for _, p in pairs(x and x.GetExtendedPlayers() or {}) do out[#out + 1] = p.source end
    elseif FW == 'qb' then
        local q = getQB()
        for src in pairs(q and q.Functions.GetQBPlayers() or {}) do out[#out + 1] = tonumber(src) end
    elseif FW == 'qbox' then
        local ok, list = pcall(function() return exports.qbx_core:GetQBPlayers() end)
        for src in pairs(ok and list or {}) do out[#out + 1] = tonumber(src) end
    else
        for _, src in ipairs(GetPlayers()) do out[#out + 1] = tonumber(src) end
    end
    return out
end

-- True when the player has a character loaded.
function Editable.IsLoaded(src)
    if FW == 'esx' then return esxPlayer(src) ~= nil end
    if IS_QB then return qbPlayer(src) ~= nil end
    return GetPlayerName(src) ~= nil
end

-- Calls cb(src) every time a character finished loading.
function Editable.OnPlayerLoaded(cb)
    if FW == 'esx' then
        AddEventHandler('esx:playerLoaded', function(src) cb(src) end)
    elseif IS_QB then
        AddEventHandler('QBCore:Server:PlayerLoaded', function(player)
            local src = type(player) == 'table' and player.PlayerData and player.PlayerData.source or player
            if src then cb(src) end
        end)
    else
        AddEventHandler('playerJoining', function() cb(source) end)
    end
end

-- Makes an item usable. cb(src) runs when the player uses it.
-- Waits (up to 60 s) for the framework, so the start order does not matter.
function Editable.RegisterUsableItem(item, cb)
    CreateThread(function()
        for _ = 1, 120 do
            if FW == 'esx' then
                local x = getESX()
                if x then return x.RegisterUsableItem(item, cb) end
            elseif FW == 'qb' then
                local q = getQB()
                if q then return q.Functions.CreateUseableItem(item, function(src) cb(src) end) end
            elseif FW == 'qbox' then
                local ok = pcall(function() exports.qbx_core:CreateUseableItem(item, function(src) cb(src) end) end)
                if ok then return end
            else
                return
            end
            Wait(500)
        end
        print(('^3[bs_robberies] Could not register the usable item "%s": framework "%s" did not start.^7'):format(item, FW))
    end)
end

-- ---------------------------------------------------------------------
--  Money
--  Accounts used by the script: 'bank', 'money' (cash) and Config.DirtyAccount.
--  On QBCore / Qbox the dirty account is an ITEM (Config.DirtyMoneyItem).
-- ---------------------------------------------------------------------
local function qbAccount(account)
    if account == 'money' then return 'cash' end
    return account
end

local function isDirtyItem(account)
    return IS_QB and account == 'black_money'
end

function Editable.GetMoney(src, account)
    if FW == 'esx' then
        local x = esxPlayer(src)
        local acc = x and x.getAccount(account)
        return acc and acc.money or 0
    elseif IS_QB then
        if isDirtyItem(account) then return Editable.Inventory.GetCount(src, Config.DirtyMoneyItem or 'black_money') end
        local p = qbPlayer(src)
        return p and p.PlayerData.money and p.PlayerData.money[qbAccount(account)] or 0
    end
    return 0
end

function Editable.AddMoney(src, account, amount, reason)
    if FW == 'esx' then
        local x = esxPlayer(src)
        if not x then return false end
        x.addAccountMoney(account, amount, reason)
        return true
    elseif IS_QB then
        if isDirtyItem(account) then return Editable.Inventory.Add(src, Config.DirtyMoneyItem or 'black_money', amount) end
        local p = qbPlayer(src)
        if not p then return false end
        return p.Functions.AddMoney(qbAccount(account), amount, reason) and true or false
    end
    return false
end

function Editable.RemoveMoney(src, account, amount, reason)
    if FW == 'esx' then
        local x = esxPlayer(src)
        if not x then return false end
        x.removeAccountMoney(account, amount, reason)
        return true
    elseif IS_QB then
        if isDirtyItem(account) then return Editable.Inventory.Remove(src, Config.DirtyMoneyItem or 'black_money', amount) end
        local p = qbPlayer(src)
        if not p then return false end
        return p.Functions.RemoveMoney(qbAccount(account), amount, reason) and true or false
    end
    return false
end

-- ---------------------------------------------------------------------
--  Framework inventory
--  Only used when ox_inventory is NOT running (Config.Inventory = 'auto').
-- ---------------------------------------------------------------------
Editable.Inventory = {}

function Editable.Inventory.GetCount(src, item)
    if FW == 'esx' then
        local x = esxPlayer(src)
        local it = x and x.getInventoryItem(item)
        return it and it.count or 0
    elseif IS_QB then
        local p = qbPlayer(src)
        local it = p and p.Functions.GetItemByName(item)
        return it and (it.amount or it.count) or 0
    end
    return 0
end

function Editable.Inventory.CanCarry(src, item, count)
    if FW == 'esx' then
        local x = esxPlayer(src)
        return x ~= nil and x.canCarryItem(item, count)
    elseif IS_QB then
        local ok, res = pcall(function() return exports['qb-inventory']:CanAddItem(src, item, count) end)
        if ok then return res and true or false end
        return true
    end
    return false
end

function Editable.Inventory.Add(src, item, count, metadata)
    if FW == 'esx' then
        local x = esxPlayer(src)
        if not x then return false end
        x.addInventoryItem(item, count)
        return true
    elseif IS_QB then
        local p = qbPlayer(src)
        return p ~= nil and p.Functions.AddItem(item, count, false, metadata) and true or false
    end
    return false
end

function Editable.Inventory.Remove(src, item, count)
    if FW == 'esx' then
        local x = esxPlayer(src)
        if not x then return false end
        x.removeInventoryItem(item, count)
        return true
    elseif IS_QB then
        local p = qbPlayer(src)
        return p ~= nil and p.Functions.RemoveItem(item, count) and true or false
    end
    return false
end

function Editable.Inventory.AddWeapon(src, weapon, ammo)
    if FW == 'esx' then
        local x = esxPlayer(src)
        if not x or x.hasWeapon(weapon) then return false end
        x.addWeapon(weapon, ammo or 0)
        return true
    end
    return Editable.Inventory.Add(src, weapon, 1)
end

function Editable.Inventory.Label(item)
    if FW == 'esx' then
        local x = getESX()
        return x and x.GetItemLabel(item) or nil
    elseif IS_QB then
        local q = getQB()
        local data = q and q.Shared and q.Shared.Items and q.Shared.Items[item]
        return data and data.label or nil
    end
    return nil
end

-- ---------------------------------------------------------------------
--  Police
-- ---------------------------------------------------------------------

-- Server ids of the police officers that count for the heist requirements.
-- On QBCore / Qbox only officers that are on duty are counted.
function Editable.GetPolice()
    local out = {}
    for _, src in ipairs(Editable.GetPlayers()) do
        local job, onDuty
        if FW == 'esx' then
            local x = esxPlayer(src)
            job = x and x.job and x.job.name
            onDuty = true
        elseif IS_QB then
            local p = qbPlayer(src)
            job = p and p.PlayerData.job and p.PlayerData.job.name
            onDuty = p and p.PlayerData.job and p.PlayerData.job.onduty
        end
        if job and Config.PoliceJobs[job] and onDuty then out[#out + 1] = src end
    end
    return out
end

function Editable.GetPoliceCount()
    return #Editable.GetPolice()
end

-- ---------------------------------------------------------------------
--  Dispatch
--    heistId : heist identifier           coords : location (vector3)
--    label   : alert text                  kind   : 'alarm' | 'tracker'
--    info    : { session, heistLabel, location }
--  Default: a notification + temporary blip for every officer on duty.
--  Replace it with your dispatch resource, for example (ps-dispatch):
--
--    function Editable.Dispatch(heistId, coords, label, kind, info)
--        exports['ps-dispatch']:CustomAlert({
--            coords = coords, message = label, dispatchCode = '10-90',
--            description = info.location, radius = 0, sprite = 161, color = 1,
--            scale = 1.2, length = 3, job = { 'police' },
--        })
--    end
-- ---------------------------------------------------------------------
function Editable.Dispatch(heistId, coords, label, kind, info)
    for _, src in ipairs(Editable.GetPolice()) do
        TriggerClientEvent('bs_robberies:client:policeAlert', src, {
            coords = { x = coords.x, y = coords.y, z = coords.z }, label = label, kind = kind,
        })
    end
end

-- Called when a heist ends or is aborted, so you can clear the dispatch call.
--   reason : 'aborted' | 'timeout' | 'abandoned' | 'admin' | ...
function Editable.DispatchClear(heistId, session, reason)
end

-- ---------------------------------------------------------------------
--  Admin permission
--  Default: ACE (ServerConfig.AdminAce) or a framework group from ServerConfig.AdminGroups.
-- ---------------------------------------------------------------------
function Editable.IsAdmin(src)
    if ServerConfig.AdminAce and IsPlayerAceAllowed(src, ServerConfig.AdminAce) then return true end
    local groups = ServerConfig.AdminGroups or {}
    if FW == 'esx' then
        local x = esxPlayer(src)
        local g = x and x.getGroup and x.getGroup()
        for _, name in ipairs(groups) do if g == name then return true end end
    elseif FW == 'qb' then
        local q = getQB()
        for _, name in ipairs(groups) do
            local ok, has = pcall(q.Functions.HasPermission, src, name)
            if ok and has then return true end
        end
    elseif FW == 'qbox' then
        for _, name in ipairs(groups) do
            local ok, has = pcall(function() return exports.qbx_core:HasPermission(src, name) end)
            if ok and has then return true end
        end
    end
    return false
end
