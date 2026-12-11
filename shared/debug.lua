Debug = {}

local IS_SERVER = IsDuplicityVersion()
local RES = GetCurrentResourceName()
local EVENT_PREFIX = RES .. ':'

local function opt(name)
    return Config.Debug == true and (Config.DebugOptions or {})[name] == true
end

Debug.Enabled = Config.Debug == true

local function dump(v, depth, seen)
    local t = type(v)
    if t == 'string' then
        if #v > 200 then v = v:sub(1, 200) .. '...' end
        return ('%q'):format(v)
    elseif t == 'vector3' then return ('vec3(%.2f, %.2f, %.2f)'):format(v.x, v.y, v.z)
    elseif t == 'vector4' then return ('vec4(%.2f, %.2f, %.2f, %.2f)'):format(v.x, v.y, v.z, v.w)
    elseif t == 'vector2' then return ('vec2(%.2f, %.2f)'):format(v.x, v.y)
    elseif t ~= 'table' then return tostring(v) end

    depth, seen = depth or 0, seen or {}
    if seen[v] then return '<cycle>' end
    if depth >= 4 then return '{...}' end
    seen[v] = true

    local parts, n = {}, 0
    local isArray = #v > 0
    for k, val in pairs(v) do
        n = n + 1
        if n > 30 then parts[#parts + 1] = '...'; break end
        if isArray and type(k) == 'number' then
            parts[#parts + 1] = dump(val, depth + 1, seen)
        else
            parts[#parts + 1] = tostring(k) .. '=' .. dump(val, depth + 1, seen)
        end
    end
    seen[v] = nil
    return '{' .. table.concat(parts, ', ') .. '}'
end
Debug.Dump = dump

local function dumpArgs(...)
    local n = select('#', ...)
    if n == 0 then return '' end
    local out = {}
    for i = 1, n do out[i] = dump((select(i, ...))) end
    return table.concat(out, ', ')
end
Debug.DumpArgs = dumpArgs

local COLORS = { event = '^5', callback = '^6', nui = '^4', action = '^2', bypass = '^3', info = '^7', error = '^1' }

function Debug.Log(scope, msg, ...)
    if not Config.Debug then return end
    if IS_SERVER and not opt('LogServer') then return end
    if not IS_SERVER and not opt('LogClient') then return end
    if select('#', ...) > 0 then
        local ok, res = pcall(string.format, msg, ...)
        msg = ok and res or (msg .. ' ' .. dumpArgs(...))
    end
    print(('^3[%s:debug]^7 %s[%s]^7 %s'):format(RES, COLORS[scope] or '^7', scope, tostring(msg)))
end

function Debug.MinPlayers(cfg)
    if opt('IgnoreMinPlayers') then return 1 end
    return cfg.minPlayers or 1
end

function Debug.RequiredPolice(cfg)
    if opt('IgnorePolice') then return 0 end
    return cfg.police or 0
end

if not Config.Debug then return end

local function isOurs(name) return type(name) == 'string' and name:sub(1, #EVENT_PREFIX) == EVENT_PREFIX end
local function short(name) return isOurs(name) and name:sub(#EVENT_PREFIX + 1) or tostring(name) end
local function srcTag()
    if not IS_SERVER then return '' end
    local s = tonumber(source)
    return (s and s > 0) and (' from #' .. s) or ''
end

if opt('LogEvents') then
    local function wrapHandler(name, fn)
        if type(fn) ~= 'function' and not (type(fn) == 'table' and getmetatable(fn) and getmetatable(fn).__call) then return fn end
        return function(...)
            Debug.Log('event', '<- %s%s (%s)', short(name), srcTag(), dumpArgs(...))
            return fn(...)
        end
    end

    local _AddEventHandler = AddEventHandler
    AddEventHandler = function(name, fn, ...)
        if isOurs(name) then fn = wrapHandler(name, fn) end
        return _AddEventHandler(name, fn, ...)
    end

    local _RegisterNetEvent = RegisterNetEvent
    RegisterNetEvent = function(name, fn, ...)
        if not fn or not isOurs(name) then return _RegisterNetEvent(name, fn, ...) end
        _RegisterNetEvent(name)
        return AddEventHandler(name, fn)
    end

    if IS_SERVER then
        local _TriggerClientEvent = TriggerClientEvent
        TriggerClientEvent = function(name, target, ...)
            if isOurs(name) then Debug.Log('event', '-> %s to %s (%s)', short(name), tostring(target), dumpArgs(...)) end
            return _TriggerClientEvent(name, target, ...)
        end
    else
        local _TriggerServerEvent = TriggerServerEvent
        TriggerServerEvent = function(name, ...)
            if isOurs(name) then Debug.Log('event', '-> %s (%s)', short(name), dumpArgs(...)) end
            return _TriggerServerEvent(name, ...)
        end
    end
end

if opt('LogCallbacks') and lib and lib.callback then
    local cbLib = lib.callback
    local clock = IS_SERVER and os.clock or function() return GetGameTimer() / 1000 end

    local _register = cbLib.register
    cbLib.register = function(name, fn, ...)
        if not isOurs(name) then return _register(name, fn, ...) end
        return _register(name, function(...)
            local t = clock()
            if IS_SERVER then
                Debug.Log('callback', '<- %s from #%s (%s)', short(name), tostring((...)), dumpArgs(select(2, ...)))
            else
                Debug.Log('callback', '<- %s (%s)', short(name), dumpArgs(...))
            end
            local res = table.pack(fn(...))
            Debug.Log('callback', '   %s returned in %.1fms: %s', short(name), (clock() - t) * 1000, dumpArgs(table.unpack(res, 1, res.n)))
            return table.unpack(res, 1, res.n)
        end, ...)
    end

    local _await = cbLib.await
    cbLib.await = function(name, target, ...)
        if not isOurs(name) then return _await(name, target, ...) end
        local t = clock()
        Debug.Log('callback', '-> %s%s (%s)', short(name), IS_SERVER and (' to #' .. tostring(target)) or '', dumpArgs(...))
        local res = table.pack(_await(name, target, ...))
        Debug.Log('callback', '   %s answered in %.1fms: %s', short(name), (clock() - t) * 1000, dumpArgs(table.unpack(res, 1, res.n)))
        return table.unpack(res, 1, res.n)
    end
end

if not IS_SERVER and opt('LogNui') then
    local _RegisterNUICallback = RegisterNUICallback
    RegisterNUICallback = function(name, fn)
        return _RegisterNUICallback(name, function(data, cb)
            Debug.Log('nui', '<- %s (%s)', name, dump(data))
            fn(data, function(res)
                Debug.Log('nui', '   %s -> %s', name, dump(res))
                cb(res)
            end)
        end)
    end
end

if IS_SERVER and opt('LogActions') then
    local WATCH = {
        Bridge    = { 'AddItem', 'RemoveItem', 'AddWeapon', 'AddMoney', 'RemoveMoney' },
        Profile   = { 'AddXP', 'AddGCoin', 'RemoveGCoin', 'AddStats', 'SetMode' },
        Cooldowns = { 'Set', 'Reset' },
    }
    CreateThread(function()
        for modName, fns in pairs(WATCH) do
            local mod = _G[modName]
            if type(mod) == 'table' then
                for _, fnName in ipairs(fns) do
                    local orig = mod[fnName]
                    if type(orig) == 'function' then
                        mod[fnName] = function(...)
                            local res = table.pack(orig(...))
                            Debug.Log('action', '%s.%s(%s) -> %s', modName, fnName, dumpArgs(...), dumpArgs(table.unpack(res, 1, res.n)))
                            return table.unpack(res, 1, res.n)
                        end
                    end
                end
            end
        end
    end)
end

CreateThread(function()
    local o = Config.DebugOptions or {}
    Debug.Log('info', '^1DEBUG MODE ON^7 (%s) | events=%s callbacks=%s nui=%s actions=%s | ^3bypass: minPlayers=%s police=%s^7',
        IS_SERVER and 'server' or 'client', tostring(o.LogEvents), tostring(o.LogCallbacks), tostring(o.LogNui),
        tostring(o.LogActions), tostring(o.IgnoreMinPlayers), tostring(o.IgnorePolice))
end)
