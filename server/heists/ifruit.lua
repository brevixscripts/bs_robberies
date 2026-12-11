local function deliverItems(step)
    return step.deliverItems or { 'stolen_phone', 'stolen_usb', 'stolen_laptop' }
end

HeistHooks.ifruit = {
    setup = function(s)
        for _, st in ipairs(s.steps) do
            if st.type == 'deliver' and st.npc then
                s.clientData = { npc = st.npc, place = s.buyerLabel }
            end
        end
    end,

    begin = {
        deliver = function(s, step, src)
            if not Security.Near(src, step.coords, step.maxDistance) then return false, L('too_far') end
            local total = 0
            for _, item in ipairs(deliverItems(step)) do total = total + Bridge.GetCount(src, item) end
            if total < 1 then return false, L('no_items_to_deliver') end
            return true
        end,
    },

    finish = {
        deliver = function(s, step, src)
            if not Security.Near(src, step.coords, step.maxDistance) then return false, L('too_far') end
            local total, removed = 0, {}
            for _, item in ipairs(deliverItems(step)) do
                local c = Bridge.GetCount(src, item)
                if c > 0 and Bridge.RemoveItem(src, item, c) then
                    total = total + c
                    removed[item] = c
                    local f = Config.Fence[item]
                    s.pot = s.pot + (f and f.min or 200) * c
                end
            end
            if total == 0 then return false, L('no_items_to_deliver') end
            local missing = Heists.RecordDelivery(s, step, removed, src)
            if missing > 0 then
                for m in pairs(s.members) do Bridge.Notify(m, L('deliver_partial', total, missing), 'inform') end
                Heists.Broadcast(s)
                return false
            end
            return true
        end,
    },
}
