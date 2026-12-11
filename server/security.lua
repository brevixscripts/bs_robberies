Security = {}

local hits = {}

function Security.RateLimit(src)
    local now = os.time()
    local h = hits[src]
    if not h or h.t ~= now then
        hits[src] = { t = now, c = 1 }
        return true
    end
    h.c = h.c + 1
    return h.c <= ServerConfig.Security.EventRateLimit
end

function Security.Flag(src, reason, details)
    if ServerConfig.Security.LogFailedChecks then
        Logs.Send('security', 'Suspicious action (exploit check)', ('%s\n**Reason:** %s\n%s'):format(Logs.Player(src), reason, details or ''), 'security')
    end
    if Config.Debug then print(('[bs_robberies] flag %s: %s %s'):format(src, reason, details or '')) end
    if ServerConfig.Security.KickOnExploit then
        DropPlayer(src, 'bs_robberies: ' .. reason)
    end
end

function Security.Coords(src)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then return nil end
    return GetEntityCoords(ped)
end

function Security.Near(src, coords, maxDist)
    if not coords then return false end
    local pc = Security.Coords(src)
    if not pc then return false end
    local c = vector3(coords.x + 0.0, coords.y + 0.0, coords.z + 0.0)
    return #(pc - c) <= (maxDist or Config.MaxStepDistance) + ServerConfig.Security.DistanceSlack
end

function Security.Callback(name, fn)
    lib.callback.register('bs_robberies:' .. name, function(src, ...)
        if not Security.RateLimit(src) then return false, L('rate_limited') end
        local ok, a, b = pcall(fn, src, ...)
        if not ok then
            print(('[bs_robberies] callback %s errored: %s'):format(name, a))
            return false, L('invalid_request')
        end
        return a, b
    end)
end

AddEventHandler('playerDropped', function() hits[source] = nil end)
