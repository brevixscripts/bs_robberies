HeistHooks.car_theft = {
    cooldownKey = function(leaderSrc) return Bridge.GetIdentifier(leaderSrc) end,

    setup = function(s)
        local cfg = s.cfg
        local v = cfg.vehicles[math.random(#cfg.vehicles)]
        local sp = cfg.spawns[math.random(#cfg.spawns)]
        local drop = cfg.dropoffs[math.random(#cfg.dropoffs)]

        local veh = HeistUtil.Vehicle(v.model, sp)
        if not veh then error('vehicle spawn failed: ' .. v.model) end
        SetVehicleDoorsLocked(veh, 2)
        local plate = ('BS%06d'):format(math.random(0, 999999))
        SetVehicleNumberPlateText(veh, plate)
        s.entities[#s.entities + 1] = veh

        local netId = HeistUtil.NetId(veh)
        s.data.vehicle = { entity = veh, netId = netId, value = v.value, label = v.label }
        s.origin = vector3(sp.x, sp.y, sp.z)

        for _, st in ipairs(s.steps) do
            if st.type == 'spoof' then st.coords = s.origin; st.netId = netId end
            if st.type == 'deliver' then st.coords = drop end
        end
        s.clientData = { vehicleNet = netId, vehicleLabel = v.label, plate = plate, dropoff = drop, spawn = s.origin }
    end,

    begin = {
        spoof = function(s, step, src)
            if not HeistUtil.Near(src, s.data.vehicle.entity, 4.0) then return false, L('too_far') end
            return true
        end,
        deliver = function(s, step, src)
            if not HeistUtil.VehicleAt(src, s.data.vehicle.entity, step.coords, step.maxDistance or 8.0) then
                return false, L('vehicle_not_here')
            end
            return true
        end,
    },

    finish = {
        spoof = function(s, step, src)
            local veh = s.data.vehicle.entity
            if not HeistUtil.Near(src, veh, 5.0) then return false, L('too_far') end
            if Bridge.GetCount(src, step.item) < 1 then return false end
            SetVehicleDoorsLocked(veh, 1)
            local trackerEnd = os.time() + (s.cfg.trackerTime or 0)
            for m in pairs(s.members) do Bridge.Notify(m, L('car_tracker'), 'warning') end
            CreateThread(function()
                while Heists.sessions[s.id] == s and os.time() < trackerEnd and DoesEntityExist(veh) do
                    Heists.Dispatch(s, GetEntityCoords(veh), 'tracker')
                    Wait(15000)
                end
            end)
            return true
        end,
        deliver = function(s, step, src)
            local veh = s.data.vehicle.entity
            if not HeistUtil.VehicleAt(src, veh, step.coords, step.maxDistance or 8.0) then return false, L('vehicle_not_here') end
            local health = GetVehicleBodyHealth(veh)
            local factor = health >= (s.cfg.minHealth or 0) and 1.0 or math.max(0.2, health / 1000.0)
            s.pot = s.pot + math.floor(s.data.vehicle.value * factor)
            return true
        end,
    },
}
