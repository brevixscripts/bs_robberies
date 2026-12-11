Bridge = {}

local invMode
function Bridge.InvMode()
    if invMode then return invMode end
    local cfg = Config.Inventory
    if cfg == 'auto' then
        invMode = GetResourceState('ox_inventory') == 'started' and 'ox' or 'framework'
    else
        invMode = cfg == 'ox_inventory' and 'ox' or 'framework'
    end
    return invMode
end

local Inv = Editable.Inventory

function Bridge.GetIdentifier(src) return Editable.GetIdentifier(src) end

function Bridge.GetName(src) return Editable.GetName(src) end

function Bridge.GetCharName(src) return Editable.GetCharName(src) end

function Bridge.GetPlayers() return Editable.GetPlayers() end

function Bridge.GetCount(src, item)
    if Bridge.InvMode() == 'ox' then
        return tonumber(exports.ox_inventory:Search(src, 'count', item)) or 0
    end
    return Inv.GetCount(src, item)
end

function Bridge.CanCarry(src, item, count)
    if Bridge.InvMode() == 'ox' then
        return exports.ox_inventory:CanCarryItem(src, item, count) and true or false
    end
    return Inv.CanCarry(src, item, count) and true or false
end

function Bridge.AddItem(src, item, count, metadata)
    count = math.floor(tonumber(count) or 0)
    if count < 1 then return false end
    if not Bridge.CanCarry(src, item, count) then return false end
    if Bridge.InvMode() == 'ox' then
        local ok = exports.ox_inventory:AddItem(src, item, count, metadata)
        return ok and true or false
    end
    return Inv.Add(src, item, count, metadata)
end

function Bridge.RemoveItem(src, item, count)
    count = math.floor(tonumber(count) or 0)
    if count < 1 or Bridge.GetCount(src, item) < count then return false end
    if Bridge.InvMode() == 'ox' then
        return exports.ox_inventory:RemoveItem(src, item, count) and true or false
    end
    return Inv.Remove(src, item, count)
end

local function slotDurability(slot)
    local d = slot.metadata and tonumber(slot.metadata.durability)
    if not d or d > 100 then return 100 end
    return d
end

local function wornSlot(src, item)
    local slots = exports.ox_inventory:Search(src, 'slots', item)
    if type(slots) ~= 'table' then return nil end
    local best
    for _, s in pairs(slots) do
        if s and s.count and s.count > 0 and (not best or slotDurability(s) < slotDurability(best)) then best = s end
    end
    return best
end

function Bridge.OxWearTool(src, item, uses, amount)
    local slot = wornSlot(src, item)
    if not slot then return false end
    local dur = slotDurability(slot) - (100 / uses) * amount
    dur = math.floor(dur * 10 + 0.5) / 10
    if dur <= 0.5 then
        exports.ox_inventory:RemoveItem(src, item, 1, nil, slot.slot)
        if slot.count > 1 then exports.ox_inventory:SetDurability(src, slot.slot, 100) end
        return true
    end
    exports.ox_inventory:SetDurability(src, slot.slot, dur)
    return false
end

function Bridge.OxToolUsesLeft(src, item, uses)
    local slot = wornSlot(src, item)
    if not slot then return nil end
    return math.max(1, math.ceil(slotDurability(slot) / 100 * uses - 0.001))
end

function Bridge.AddWeapon(src, weapon, ammo)
    if Bridge.InvMode() == 'ox' then
        return Bridge.AddItem(src, weapon, 1)
    end
    return Inv.AddWeapon(src, weapon, ammo)
end

local labelCache = {}
function Bridge.ItemLabel(item)
    if labelCache[item] then return labelCache[item] end
    local label
    if Bridge.InvMode() == 'ox' then
        local data = exports.ox_inventory:Items(item)
        label = data and data.label
    else
        label = Inv.Label(item)
    end
    label = label or (Config.Tools[item] and Config.Tools[item].label) or (Config.Fence[item] and Config.Fence[item].label) or item
    labelCache[item] = label
    return label
end

function Bridge.ImagePath()
    if Config.ItemImagePath then return Config.ItemImagePath end
    if Bridge.InvMode() == 'ox' then return 'nui://ox_inventory/web/images/%s.png' end
    if GetResourceState('qb-inventory') == 'started' then return 'nui://qb-inventory/html/images/%s.png' end
    if GetResourceState('esx_inventory') == 'started' then return 'nui://esx_inventory/web/images/%s.png' end
    return ''
end

function Bridge.GetMoney(src, account) return Editable.GetMoney(src, account) end

function Bridge.AddMoney(src, account, amount, reason)
    amount = math.floor(tonumber(amount) or 0)
    if amount < 1 then return false end
    return Editable.AddMoney(src, account, amount, reason or 'bs_robberies')
end

function Bridge.RemoveMoney(src, account, amount, reason)
    amount = math.floor(tonumber(amount) or 0)
    if amount < 1 or Bridge.GetMoney(src, account) < amount then return false end
    return Editable.RemoveMoney(src, account, amount, reason or 'bs_robberies')
end

function Bridge.PoliceCount() return Editable.GetPoliceCount() end

function Bridge.UnlockDoor(doorId)
    if not doorId or GetResourceState('ox_doorlock') ~= 'started' then return end
    pcall(function() exports.ox_doorlock:setDoorState(doorId, 0) end)
end

function Bridge.Notify(src, msg, ntype)
    Editable.Notify(src, msg, ntype)
end

-- Hash of the weapon in the player's hand (nil when unarmed).
-- With ox_inventory the inventory's active weapon is used (the GetSelectedPedWeapon
-- native is not reliable on the server), otherwise the native is used as a fallback.
function Bridge.CurrentWeapon(src)
    if Bridge.InvMode() == 'ox' then
        local ok, w = pcall(function() return exports.ox_inventory:GetCurrentWeapon(src) end)
        if ok and type(w) == 'table' and w.name then return GetHashKey(w.name), w.name end
        return nil
    end
    local hash = GetSelectedPedWeapon(GetPlayerPed(src))
    if not hash or hash == 0 or hash == `WEAPON_UNARMED` then return nil end
    return hash
end
