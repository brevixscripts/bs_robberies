HeistHooks = HeistHooks or {}
HeistUtil = {}

local function waitExists(ent)
    local t = 0
    while ent and ent ~= 0 and not DoesEntityExist(ent) and t < 100 do Wait(20) t = t + 1 end
    return ent and ent ~= 0 and DoesEntityExist(ent)
end

function HeistUtil.Vehicle(model, c)
    local hash = type(model) == 'string' and joaat(model) or model
    local veh = CreateVehicleServerSetter(hash, 'automobile', c.x, c.y, c.z, c.w or 0.0)
    if not waitExists(veh) then return nil end
    if SetEntityOrphanMode then SetEntityOrphanMode(veh, 2) end
    return veh
end

function HeistUtil.Object(model, c, heading)
    local obj = CreateObjectNoOffset(model, c.x, c.y, c.z, true, true, false)
    if not waitExists(obj) then return nil end
    if SetEntityOrphanMode then SetEntityOrphanMode(obj, 2) end
    SetEntityHeading(obj, heading or 0.0)
    FreezeEntityPosition(obj, true)
    return obj
end

function HeistUtil.Ped(model, c)
    local ped = CreatePed(4, model, c.x, c.y, c.z, c.w or 0.0, true, true)
    if not waitExists(ped) then return nil end
    if SetEntityOrphanMode then SetEntityOrphanMode(ped, 2) end
    return ped
end

function HeistUtil.NetId(ent) return NetworkGetNetworkIdFromEntity(ent) end

function HeistUtil.Near(src, ent, dist)
    if not ent or not DoesEntityExist(ent) then return false end
    return Security.Near(src, GetEntityCoords(ent), dist)
end

function HeistUtil.VehicleAt(src, veh, coords, dist)
    if not veh or not DoesEntityExist(veh) then return false end
    if GetVehiclePedIsIn(GetPlayerPed(src), false) ~= veh then return false end
    return #(GetEntityCoords(veh) - vector3(coords.x, coords.y, coords.z)) <= dist + ServerConfig.Security.DistanceSlack
end

function HeistUtil.SpawnGuards(s, g, count)
    local pool = {}
    for i = 1, #g.spawns do pool[i] = g.spawns[i] end
    for i = #pool, 2, -1 do local j = math.random(i); pool[i], pool[j] = pool[j], pool[i] end
    local nets = {}
    for i = 1, math.min(count, #pool) do
        local sp = pool[i]
        local ped = HeistUtil.Ped(g.model, vector4(sp.x, sp.y, sp.z + 0.5, sp.w or 0.0))
        if ped then
            GiveWeaponToPed(ped, g.weapon, 500, false, true)
            SetPedArmour(ped, g.armour or 0)
            Entity(ped).state:set('bsrGuard', { session = s.id, health = g.health, accuracy = g.accuracy }, true)
            s.entities[#s.entities + 1] = ped
            nets[#nets + 1] = HeistUtil.NetId(ped)
        end
    end
    return nets
end
