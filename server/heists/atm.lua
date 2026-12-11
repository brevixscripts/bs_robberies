local hidden = {}
local restoreAt = {}

local function atmKey(c, model)
    return ('atm_%.1f_%.1f_%.1f_%d'):format(c.x, c.y, c.z, model)
end

local function parseKey(key)
    local x, y, z, m = key:match('^atm_(%-?[%d%.]+)_(%-?[%d%.]+)_(%-?[%d%.]+)_(%-?%d+)$')
    if not x then return nil end
    return { coords = { x = tonumber(x), y = tonumber(y), z = tonumber(z) }, model = tonumber(m) }
end

local function hideAtm(key, info)
    if hidden[key] then return end
    hidden[key] = info
    TriggerClientEvent('bs_robberies:client:hideAtm', -1, key, info)
end

local function restoreAtm(key)
    if not hidden[key] then return end
    hidden[key] = nil
    restoreAt[key] = nil
    TriggerClientEvent('bs_robberies:client:restoreAtm', -1, key)
end

local function scheduleRestore(key)
    local rem = Cooldowns.Remaining('atm', key)
    if rem <= 0 then return restoreAtm(key) end
    local at = os.time() + rem
    restoreAt[key] = at
    SetTimeout(rem * 1000 + 500, function()
        if restoreAt[key] ~= at then return end
        if Cooldowns.Remaining('atm', key) > 0 then return scheduleRestore(key) end
        restoreAtm(key)
    end)
end

local function rebuild()
    for key in pairs(Cooldowns.List('atm')) do
        local info = parseKey(key)
        if info then
            hideAtm(key, info)
            scheduleRestore(key)
        end
    end
end
if not Config.RestoreObjectsOnRestart then
    if Cooldowns.loaded then CreateThread(rebuild) end
    AddEventHandler('bs_robberies:cooldownsLoaded', rebuild)
end

AddEventHandler('bs_robberies:cooldownCleared', function(heist, location)
    if heist ~= 'atm' or not hidden[location] then return end
    for _, s in pairs(Heists.sessions) do
        if s.data and s.data.atm and s.data.atm.key == location then return end
    end
    restoreAtm(location)
end)

AddEventHandler('bs_robberies:cooldownsReset', function(heist)
    if heist and heist ~= 'atm' then return end
    for key in pairs(hidden) do
        local busy = false
        for _, s in pairs(Heists.sessions) do
            if s.data and s.data.atm and s.data.atm.key == key then busy = true break end
        end
        if not busy then restoreAtm(key) end
    end
end)

local function validModel(model)
    for _, m in ipairs(Config.Heists.atm.atmModels) do if m == model then return true end end
    return false
end

local function nearAtm(src, a, step)
    local dist = step.maxDistance or 6.0
    if HeistUtil.Near(src, a.entity, dist) then return true end
    return step.coords ~= nil and Security.Near(src, step.coords, dist)
end

HeistHooks.atm = {
    cooldownKey = function() return nil end,

    begin = {},

    finish = {
        drill = function(s, step, src)
            local a = s.data.atm
            if not a or not nearAtm(src, a, step) then return false, L('too_far') end
            return Bridge.GetCount(src, step.item) > 0
        end,
    },

    cleanup = function(s)
        local a = s.data.atm
        if not a then return end
        Cooldowns.Set('atm', a.key, s.cfg.cooldown or 15)
        scheduleRestore(a.key)
    end,
}

HeistHooks.atm.begin.drill = function(s, step, src)
    local a = s.data.atm
    if not a or not nearAtm(src, a, step) then return false, L('too_far') end
    if GetVehiclePedIsIn(GetPlayerPed(src), false) ~= 0 then return false, L('too_far') end
    return true
end

lib.callback.register('bs_robberies:getHiddenAtms', function() return hidden end)

HeistHooks.atm.setup = function(s)
    local b = s.cfg.buyer
    if not b then return end
    local pick = Heists.PickBuyer('atm', b.locations)
    if not pick then return end
    local c = pick.coords
    for _, st in ipairs(s.steps) do
        if st.type == 'deliver' then
            st.coords = vector3(c.x, c.y, c.z)
            st.label = L('step_atm_deliver', pick.label)
        end
    end
    s.data.buyer = pick
    s.clientData.buyer = { x = c.x, y = c.y, z = c.z, w = c.w, model = b.model, scenario = b.scenario, label = pick.label }
end

local function cassetteItems(step) return step.deliverItems or { 'atm_cassette' } end

HeistHooks.atm.begin.deliver = function(s, step, src)
    if not step.coords or not Security.Near(src, step.coords, step.maxDistance or 6.0) then return false, L('too_far') end
    local total = 0
    for _, item in ipairs(cassetteItems(step)) do total = total + Bridge.GetCount(src, item) end
    if total < 1 then return false, L('no_items_to_deliver') end
    return true
end

HeistHooks.atm.finish.deliver = function(s, step, src)
    if not step.coords or not Security.Near(src, step.coords, step.maxDistance or 6.0) then return false, L('too_far') end
    local price = s.cfg.buyer and s.cfg.buyer.pricePerCassette or { 1800, 3400 }
    local count, paid, removed = 0, 0, {}
    for _, item in ipairs(cassetteItems(step)) do
        local c = Bridge.GetCount(src, item)
        if c > 0 and Bridge.RemoveItem(src, item, c) then
            for _ = 1, c do paid = paid + Utils.RandRange(price) end
            count = count + c
            removed[item] = c
        end
    end
    if count == 0 then return false, L('no_items_to_deliver') end
    s.pot = s.pot + paid
    Bridge.Notify(src, L('atm_buyer_paid', count, paid), 'success')
    local missing = Heists.RecordDelivery(s, step, removed, src)
    if missing > 0 then
        for m in pairs(s.members) do Bridge.Notify(m, L('deliver_partial', count, missing), 'inform') end
        Heists.Broadcast(s)
        return false
    end
    return true
end

local function towIndex(s)
    for i, st in ipairs(s.steps) do if st.type == 'tow' then return i, st end end
end

local function atmSession(src)
    local s = Heists.GetByPlayer(src)
    if not s or s.heist ~= 'atm' or s.phase == 'ended' then return nil end
    local idx, st = towIndex(s)
    if not idx or s.done[idx] then return nil end
    return s, idx, st
end

local function pushRope(s)
    local a = s.data.atm
    s.clientData.rope = a and a.ropeOnAtm and {
        atmNet = a.netId, vehNet = a.vehNet,
        origin = { x = a.coords.x, y = a.coords.y, z = a.coords.z },
        rot = a.rot and { x = a.rot.x, y = a.rot.y, z = a.rot.z } or nil,
    } or nil
    Heists.Broadcast(s)
end

Security.Callback('atmRopeAtm', function(src, extra)
    local s, idx, step = atmSession(src)
    if not s then return false, L('invalid_request') end
    if Bridge.GetCount(src, 'tow_rope') < 1 then return false, L('missing_tool', Bridge.ItemLabel('tow_rope')) end

    if not s.data.atm then
        if type(extra) ~= 'table' or type(extra.x) ~= 'number' or type(extra.y) ~= 'number' or type(extra.z) ~= 'number' then
            return false, L('invalid_request')
        end
        local model = tonumber(extra.model)
        if not model or not validModel(model) then return false, L('invalid_request') end
        local coords = vector3(extra.x, extra.y, extra.z)
        if not Security.Near(src, coords, 3.0) then
            Security.Flag(src, 'atm tow distance')
            return false, L('too_far')
        end
        local key = atmKey(coords, model)
        if hidden[key] or Cooldowns.Remaining('atm', key) > 0 then return false, L('atm_cooldown') end
        local heading = tonumber(extra.heading) or 0.0
        local rot = vector3(tonumber(extra.rx) or 0.0, tonumber(extra.ry) or 0.0, tonumber(extra.rz) or heading)
        local obj = HeistUtil.Object(model, coords, heading)
        if not obj then return false, L('invalid_request') end
        SetEntityRotation(obj, rot.x, rot.y, rot.z, 2, true)
        s.entities[#s.entities + 1] = obj
        s.data.atm = { key = key, coords = coords, rot = rot, model = model, entity = obj, netId = HeistUtil.NetId(obj) }
        s.origin = coords
        hideAtm(key, { coords = { x = coords.x, y = coords.y, z = coords.z }, model = model })
    elseif not HeistUtil.Near(src, s.data.atm.entity, 6.0) and not Security.Near(src, s.data.atm.coords, 6.0) then
        return false, L('too_far')
    end

    local a = s.data.atm
    a.ropeOnAtm, a.ropeBy, a.vehNet = true, src, nil
    if step.alarm and not s.alarmed then
        s.alarmed = true
        Heists.Dispatch(s, a.coords, 'alarm')
    end
    for m in pairs(s.members) do Bridge.Notify(m, L('atm_rope_on_atm'), 'inform') end
    pushRope(s)
    return true
end)

Security.Callback('atmRopeVehicle', function(src, vehNet)
    local s = atmSession(src)
    local a = s and s.data.atm
    if not a or not a.ropeOnAtm then return false, L('atm_rope_first') end
    vehNet = tonumber(vehNet)
    local veh = vehNet and NetworkGetEntityFromNetworkId(vehNet)
    if not veh or veh == 0 or not DoesEntityExist(veh) or GetEntityType(veh) ~= 2 then return false, L('invalid_request') end
    if GetVehicleType(veh) ~= 'automobile' then return false, L('atm_bad_vehicle') end
    local vpos = GetEntityCoords(veh)
    if not Security.Near(src, vpos, 6.0) then return false, L('too_far') end
    local tow = s.cfg.tow or {}
    if #(vpos - a.coords) > (tow.ropeLength or 6.0) + 6.0 then return false, L('atm_vehicle_far', math.floor((tow.ropeLength or 6.0) + 6)) end
    a.vehNet = vehNet
    for m in pairs(s.members) do Bridge.Notify(m, L('atm_rope_on_vehicle'), 'success') end
    pushRope(s)
    return true
end)

Security.Callback('atmRipped', function(src, pos)
    local s, idx = atmSession(src)
    local a = s and s.data.atm
    if not a or not a.vehNet or not DoesEntityExist(a.entity) then return false, L('atm_lost') end
    local veh = NetworkGetEntityFromNetworkId(a.vehNet)
    local driving = veh ~= 0 and GetVehiclePedIsIn(GetPlayerPed(src), false) == veh
    if not driving and not HeistUtil.Near(src, a.entity, 40.0) then return false, L('too_far') end

    local p = GetEntityCoords(a.entity)
    if #(p - a.coords) < 1.0 and type(pos) == 'table' and tonumber(pos.x) and tonumber(pos.y) and tonumber(pos.z) then
        local cp = vector3(pos.x + 0.0, pos.y + 0.0, pos.z + 0.0)
        local moved = #(cp - a.coords)
        if moved >= 1.0 and moved <= 60.0 and Security.Near(src, cp, 60.0) then p = cp end
    end
    if #(p - a.coords) < 1.0 then return false, L('atm_not_pulled') end

    for _, st in ipairs(s.steps) do
        if st.type == 'drill' then
            st.coords = p
            st.netId = a.netId
            st.maxDistance = st.maxDistance or 6.0
        end
    end
    a.ropeOnAtm, a.vehNet = false, nil
    s.clientData.rope = nil
    local by = (a.ropeBy and s.members[a.ropeBy] and Bridge.GetCount(a.ropeBy, 'tow_rope') > 0) and a.ropeBy or src
    Heists.MarkDone(s, idx, by)
    return true
end)
