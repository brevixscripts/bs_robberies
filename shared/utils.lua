Utils = {}

-- Remove the heists that are switched off in Config.EnabledHeists (config/shared.lua)
for id, enabled in pairs(Config.EnabledHeists or {}) do
    if enabled == false then Config.Heists[id] = nil end
end

function Utils.LevelFromXP(xp)
    local level = 1
    for l = 2, Config.Progression.MaxLevel do
        if xp >= Config.Progression.XPForLevel(l) then level = l else break end
    end
    return level
end

function Utils.LevelProgress(xp)
    local level = Utils.LevelFromXP(xp)
    local cur = Config.Progression.XPForLevel(level)
    local nxt = level >= Config.Progression.MaxLevel and cur or Config.Progression.XPForLevel(level + 1)
    return level, cur, nxt
end

function Utils.DeepCopy(t)
    if type(t) ~= 'table' then return t end
    local out = {}
    for k, v in pairs(t) do out[k] = Utils.DeepCopy(v) end
    return out
end

function Utils.Merge(a, b)
    local out = {}
    for k, v in pairs(a or {}) do out[k] = v end
    for k, v in pairs(b or {}) do out[k] = v end
    return out
end

function Utils.RandRange(r)
    if type(r) ~= 'table' then return 0 end
    local a, b = r[1] or 0, r[2] or r[1] or 0
    if b < a then a, b = b, a end
    return math.random(a, b)
end

function Utils.ToVec3(c)
    if not c then return nil end
    return vector3(c.x + 0.0, c.y + 0.0, c.z + 0.0)
end

Locales = Locales or {}

function L(key, ...)
    local dict = Locales[Config.Locale] or Locales.en or {}
    local str = dict[key] or (Locales.en and Locales.en[key]) or key
    if select('#', ...) > 0 then
        local ok, res = pcall(string.format, str, ...)
        return ok and res or str
    end
    return str
end
