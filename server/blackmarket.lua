Tools = {}

local function isOx() return Bridge.InvMode() == 'ox' end

local function getDurability(identifier, item)
    local tool = Config.Tools[item]
    local d = MySQL.scalar.await('SELECT durability FROM bs_robberies_tool_durability WHERE identifier = ? AND item = ?', { identifier, item })
    return d or tool.durability
end

local function setDurability(identifier, item, value)
    if value == nil then
        MySQL.query('DELETE FROM bs_robberies_tool_durability WHERE identifier = ? AND item = ?', { identifier, item })
    else
        MySQL.query('INSERT INTO bs_robberies_tool_durability (identifier, item, durability) VALUES (?, ?, ?) ON DUPLICATE KEY UPDATE durability = VALUES(durability)',
            { identifier, item, value })
    end
end

function Tools.Wear(src, item, amount)
    local tool = Config.Tools[item]
    amount = math.floor(amount or 1)
    if not tool or amount <= 0 then return false end
    if Bridge.GetCount(src, item) < 1 then return false end

    if (tool.durability or 1) <= 1 then
        Bridge.RemoveItem(src, item, 1)
        Bridge.Notify(src, L('tool_broke', tool.label), 'warning')
        return true
    end

    if isOx() then
        local broke = Bridge.OxWearTool(src, item, tool.durability, amount)
        if broke then Bridge.Notify(src, L('tool_broke', tool.label), 'warning') end
        return broke
    end

    local identifier = Bridge.GetIdentifier(src)
    local cur = getDurability(identifier, item) - amount
    if cur <= 0 then
        Bridge.RemoveItem(src, item, 1)
        Bridge.Notify(src, L('tool_broke', tool.label), 'warning')
        setDurability(identifier, item, Bridge.GetCount(src, item) > 0 and tool.durability or nil)
        return true
    end
    setDurability(identifier, item, cur)
    return false
end

function Tools.List(src)
    local ox = isOx()
    local dur = {}
    if not ox then
        local rows = MySQL.query.await('SELECT item, durability FROM bs_robberies_tool_durability WHERE identifier = ?', { Bridge.GetIdentifier(src) }) or {}
        for _, r in ipairs(rows) do dur[r.item] = r.durability end
    end

    local out = {}
    for name, t in pairs(Config.Tools) do
        local owned = Bridge.GetCount(src, name)
        local uses = t.durability or 1
        local current
        if owned > 0 and uses > 1 then
            current = ox and Bridge.OxToolUsesLeft(src, name, uses) or dur[name] or uses
        end
        out[#out + 1] = {
            name = name, label = t.label, description = t.description,
            minLevel = t.minLevel or 1,
            durability = t.durability or 1,
            currentDurability = current,
            owned = owned,
        }
    end
    table.sort(out, function(a, b) return a.minLevel < b.minLevel end)
    return out
end
