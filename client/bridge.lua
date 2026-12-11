Target = {}

local mode
local function getMode()
    if mode then return mode end
    mode = Config.Target
    if mode == 'auto' then
        mode = GetResourceState('ox_target') == 'started' and 'ox_target' or 'textui'
    end
    return mode
end
Target.Mode = getMode

local OUT = Config.TargetOutline or {}
local points = {}
local running = false
local resolving = false
local shown

function Notify(msg, ntype)
    Editable.Notify(msg, ntype)
end

local outlined = {}

local function setOutline(entity, on)
    if not OUT.Enabled or not entity or entity == 0 then return end
    if on and DoesEntityExist(entity) and IsEntityAPed(entity) then return end
    if on then
        if outlined[entity] or not DoesEntityExist(entity) then return end
        local c = OUT.Color or { 255, 255, 255, 255 }
        SetEntityDrawOutlineColor(c[1], c[2], c[3], c[4] or 255)
        SetEntityDrawOutlineShader(OUT.Shader or 1)
        SetEntityDrawOutline(entity, true)
        outlined[entity] = true
    elseif outlined[entity] then
        if DoesEntityExist(entity) then SetEntityDrawOutline(entity, false) end
        outlined[entity] = nil
    end
end

local function outlineIfNear(entity)
    if not entity or entity == 0 or not DoesEntityExist(entity) then return end
    local d = #(GetEntityCoords(cache.ped) - GetEntityCoords(entity))
    setOutline(entity, d <= (OUT.ShowDistance or 30.0))
end

local function findProp(coords, prop, searchRadius)
    if prop == false then return nil end
    local radius = OUT.SearchRadius or 1.25
    if prop then
        local models = type(prop) == 'table' and prop or { prop }
        local best, bestDist
        for _, m in ipairs(models) do
            local hash = type(m) == 'string' and joaat(m) or m
            local o = GetClosestObjectOfType(coords.x, coords.y, coords.z, searchRadius or math.max(radius + 1.25, 3.0), hash, false, false, false)
            if o ~= 0 then
                local d = #(GetEntityCoords(o) - coords)
                if not bestDist or d < bestDist then best, bestDist = o, d end
            end
        end
        return best
    end
    local best, bestDist
    for _, obj in ipairs(GetGamePool('CObject')) do
        if not IsEntityAttached(obj) and IsEntityVisible(obj) then
            local d = #(GetEntityCoords(obj) - coords)
            if d <= radius and (not bestDist or d < bestDist) then best, bestDist = obj, d end
        end
    end
    return best
end

local function oxOption(id, o)
    return {
        name = id, label = o.label, icon = o.icon or 'fa-solid fa-user-secret',
        distance = o.distance or 2.0,
        canInteract = o.canInteract and function(entity) return o.canInteract(entity) end or nil,
        onSelect = function(data) o.onSelect(data and data.entity, data and data.coords) end,
    }
end

local function oxDetach(id, p)
    if p.entity then
        if DoesEntityExist(p.entity) then exports.ox_target:removeLocalEntity(p.entity, id) end
        setOutline(p.entity, false)
        p.entity = nil
    end
    if p.zone then exports.ox_target:removeZone(p.zone); p.zone = nil end
end

local function oxBind(id, p)
    local ent = findProp(p.coords, p.prop, p.propRadius)
    if ent then
        if p.entity == ent then return end
        oxDetach(id, p)
        exports.ox_target:addLocalEntity(ent, { oxOption(id, p) })
        p.entity = ent
        outlineIfNear(ent)
    elseif not p.zone and not p.entity then
        p.zone = exports.ox_target:addSphereZone({
            coords = p.coords, radius = p.radius or 1.0, debug = false, options = { oxOption(id, p) },
        })
    end
end

local function startResolver()
    if resolving then return end
    resolving = true
    CreateThread(function()
        while next(points) do
            local pc = GetEntityCoords(cache.ped)
            local range = OUT.ResolveDistance or 60.0
            for id, p in pairs(points) do
                if p.kind == 'coords' then
                    local near = #(pc - p.coords) <= range
                    if p.entity and not DoesEntityExist(p.entity) then
                        setOutline(p.entity, false)
                        p.entity = nil
                    end
                    if near and not p.entity then
                        if getMode() == 'ox_target' then
                            oxBind(id, p)
                        else
                            p.entity = findProp(p.coords, p.prop, p.propRadius)
                            outlineIfNear(p.entity)
                        end
                    end
                elseif p.netId then
                    if NetworkDoesNetworkIdExist(p.netId) then
                        if getMode() == 'ox_target' and not p.bound then
                            exports.ox_target:addEntity(p.netId, { oxOption(id, p) })
                            p.bound = true
                        end
                        local e = NetworkGetEntityFromNetworkId(p.netId)
                        if e ~= 0 and DoesEntityExist(e) and e ~= p.entity then
                            if p.entity then setOutline(p.entity, false) end
                            p.entity = e
                            outlineIfNear(e)
                        end
                    end
                end
                if p.entity and p.kind ~= 'model' and p.outline ~= false then outlineIfNear(p.entity) end
            end
            Wait(1000)
        end
        resolving = false
    end)
end

local function resolve(p)
    if p.netId then
        if not NetworkDoesNetworkIdExist(p.netId) then return nil end
        local e = NetworkGetEntityFromNetworkId(p.netId)
        if e == 0 or not DoesEntityExist(e) then return nil end
        return GetEntityCoords(e), e
    end
    if p.models then
        local pc = GetEntityCoords(cache.ped)
        for _, m in ipairs(p.models) do
            local o = GetClosestObjectOfType(pc.x, pc.y, pc.z, 3.0, m, false, false, false)
            if o ~= 0 then return GetEntityCoords(o), o end
        end
        return nil
    end
    if p.kind == 'local' then
        if not DoesEntityExist(p.entity) then return nil end
        return GetEntityCoords(p.entity), p.entity
    end
    if p.entity and DoesEntityExist(p.entity) then return p.coords, p.entity end
    return p.coords
end

local function startThread()
    if running then return end
    running = true
    CreateThread(function()
        while next(points) do
            local pc = GetEntityCoords(cache.ped)
            local best, bestDist, bestEnt, near = nil, nil, nil, false
            if not cache.vehicle then
                for id, p in pairs(points) do
                    local c, ent = resolve(p)
                    if c then
                        local d = #(pc - c)
                        if d < 20.0 then near = true end
                        if d <= (p.distance or 1.8) and (not bestDist or d < bestDist)
                            and (not p.canInteract or p.canInteract(ent)) then
                            best, bestDist, bestEnt = id, d, ent
                        end
                    end
                end
            end
            if best then
                if shown ~= best then
                    lib.showTextUI(('[E] %s'):format(points[best].label), { icon = points[best].icon })
                    shown = best
                end
                if IsControlJustReleased(0, 38) then
                    local p = points[best]
                    lib.hideTextUI(); shown = nil
                    p.onSelect(bestEnt)
                    Wait(500)
                end
                Wait(0)
            else
                if shown then lib.hideTextUI(); shown = nil end
                Wait(near and 250 or 1000)
            end
        end
        if shown then lib.hideTextUI(); shown = nil end
        running = false
    end)
end

function Target.Add(id, o)
    Target.Remove(id)
    local p = {}
    for k, v in pairs(o) do p[k] = v end
    p.kind = o.netId and 'entity' or o.models and 'model' or o.entity and 'local' or 'coords'
    if p.kind == 'local' then p.coords = GetEntityCoords(o.entity) end

    if getMode() == 'ox_target' then
        if p.kind == 'entity' then
            if NetworkDoesNetworkIdExist(o.netId) then
                exports.ox_target:addEntity(o.netId, { oxOption(id, o) })
                p.bound = true
            end
        elseif p.kind == 'model' then
            exports.ox_target:addModel(o.models, { oxOption(id, o) })
        elseif p.kind == 'local' then
            exports.ox_target:addLocalEntity(o.entity, { oxOption(id, o) })
            if o.outline ~= false then outlineIfNear(o.entity) end
        end
        points[id] = p
        if p.kind == 'coords' and #(GetEntityCoords(cache.ped) - p.coords) <= (OUT.ResolveDistance or 60.0) then
            oxBind(id, p)
        end
        startResolver()
        return
    end

    points[id] = p
    if p.kind == 'local' and o.outline ~= false then outlineIfNear(o.entity) end
    startThread()
    startResolver()
end

function Target.Remove(id)
    local p = points[id]
    if not p then return end
    points[id] = nil
    if getMode() == 'ox_target' then
        if p.kind == 'entity' then
            if p.bound then exports.ox_target:removeEntity(p.netId, id) end
        elseif p.kind == 'model' then exports.ox_target:removeModel(p.models, id)
        elseif p.kind == 'local' then
            if DoesEntityExist(p.entity) then exports.ox_target:removeLocalEntity(p.entity, id) end
            setOutline(p.entity, false)
        else oxDetach(id, p) end
    else
        setOutline(p.entity, false)
        if shown == id then lib.hideTextUI(); shown = nil end
    end
    if p.kind == 'entity' then setOutline(p.entity, false) end
end

function Target.Clear(prefix)
    for id in pairs(points) do
        if not prefix or id:find(prefix, 1, true) == 1 then Target.Remove(id) end
    end
end

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    Target.Clear()
    for ent in pairs(outlined) do setOutline(ent, false) end
end)

-- Hash of the weapon in hand (nil when unarmed). With ox_inventory the inventory's
-- active weapon is used, otherwise the GetSelectedPedWeapon native.
local function useOx()
    local cfg = Config.Inventory
    if cfg == 'auto' then return GetResourceState('ox_inventory') == 'started' end
    return cfg == 'ox_inventory'
end

function CurrentWeapon()
    if useOx() then
        local ok, w = pcall(function() return exports.ox_inventory:getCurrentWeapon() end)
        if ok and type(w) == 'table' and w.name then return w.hash or GetHashKey(w.name), w.name end
        return nil
    end
    local hash = GetSelectedPedWeapon(cache.ped)
    if not hash or hash == 0 or hash == `WEAPON_UNARMED` then return nil end
    return hash
end
