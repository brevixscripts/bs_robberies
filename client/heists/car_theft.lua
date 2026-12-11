local function step(s, t)
    for _, st in ipairs(s.steps) do if st.type == t then return st end end
end

local watching = false

HeistClient.car_theft = {
    customTarget = { deliver = true },

    start = function(s)
        local d = s.data or {}
        HeistSetBlip(d.spawn, 523, d.vehicleLabel)
        Notify(('%s | %s'):format(d.vehicleLabel or '?', d.plate or ''), 'inform')
        Notify(L('car_hint'), 'inform')
    end,

    update = function(s)
        local spoof, deliver = step(s, 'spoof'), step(s, 'deliver')
        if spoof and spoof.done and deliver and not deliver.done and not watching then
            watching = true
            local d = s.data
            HeistSetBlip(d.dropoff, 524, L('step_deliver'))
            Notify(L('car_unlocked', d.vehicleLabel or ''), 'success')
            local sessionId = s.id
            CUtils.VehicleDropoff(deliver.coords, 6.0,
                function() return CUtils.Entity(d.vehicleNet, 0) end,
                function() return Session ~= nil and Session.id == sessionId and watching end,
                function() RunStep(deliver.idx) end)
        end
    end,

    stop = function(s)
        watching = false
        local veh = cache.vehicle
        local netId = s and s.data and s.data.vehicleNet
        if veh and veh ~= 0 and netId and NetworkGetEntityIsNetworked(veh)
            and NetworkGetNetworkIdFromEntity(veh) == netId then
            TaskLeaveVehicle(cache.ped, veh, 0)
        end
    end,
}
