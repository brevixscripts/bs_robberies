HeistHooks.container = {
    onDone = function(s, idx, step, src)
        if not step.opensContainer then return end
        local key = ('bsr_open:%s:%s'):format(s.heist, s.locKey)
        local list = {}
        for i, v in ipairs(GlobalState[key] or {}) do list[i] = v end
        list[#list + 1] = step.opensContainer
        GlobalState[key] = list

        if not s.guardsSpawned and s.cfg.guards then
            s.guardsSpawned = true
            local g = s.cfg.guards
            local crew = 0
            for _ in pairs(s.members) do crew = crew + 1 end
            local count = math.max(g.min or 1, math.min(g.max or 10, crew * (g.perMember or 2)))
            local nets = HeistUtil.SpawnGuards(s, g, count)
            s.clientData.guards = nets
            for m in pairs(s.members) do Bridge.Notify(m, L('container_guards', #nets), 'warning') end
        end
    end

}
