function BuyerClient(model)
    model = model or `g_m_m_chicold_01`
    local buyer, buyerBlip
    local watcher = false
    local targetId = 'bsr_buyer_' .. tostring(math.random(100000, 999999))

    local function deliverStep(s)
        for _, st in ipairs(s.steps) do if st.type == 'deliver' then return st end end
    end

    local function spawn(c)
        if buyer and DoesEntityExist(buyer) then return buyer end
        lib.requestModel(model)
        buyer = CreatePed(4, model, c.x, c.y, CUtils.PedGroundZ(c), c.w or 0.0, false, true)
        SetModelAsNoLongerNeeded(model)
        SetEntityInvincible(buyer, true)
        SetBlockingOfNonTemporaryEvents(buyer, true)
        SetPedCanRagdoll(buyer, false)
        FreezeEntityPosition(buyer, true)
        TaskStartScenarioInPlace(buyer, 'WORLD_HUMAN_SMOKING', 0, true)
        return buyer
    end

    local function remove()
        Target.Remove(targetId)
        if buyer and DoesEntityExist(buyer) then DeleteEntity(buyer) end
        buyer = nil
        if buyerBlip then RemoveBlip(buyerBlip) buyerBlip = nil end
    end

    local function watch(s, c)
        if watcher then return end
        watcher = true
        CreateThread(function()
            while true do
                local st = Session and Session.id == s.id and deliverStep(Session)
                if not st or not st.available or st.done then break end
                local d = #(GetEntityCoords(cache.ped) - vector3(c.x, c.y, c.z))
                if d < 120.0 and not (buyer and DoesEntityExist(buyer)) then
                    local ped = spawn(c)
                    Target.Add(targetId, {
                        entity = ped, distance = 2.5, label = st.label, icon = 'fa-solid fa-handshake',
                        onSelect = function() RunStep(st.idx, ped) end,
                    })
                elseif d > 160.0 and buyer then
                    Target.Remove(targetId)
                    if DoesEntityExist(buyer) then DeleteEntity(buyer) end
                    buyer = nil
                end
                Wait(1000)
            end
            watcher = false
        end)
    end

    -- Only show the buyer (blip + GPS) once the crew has worked at the location:
    -- at least one NON-deliver step is done. Until then the GPS points to the location.
    local function lootStarted(s)
        for _, st in ipairs(s.steps) do
            if st.type ~= 'deliver' and st.done then return true end
        end
        return false
    end

    return {
        customTarget = { deliver = true },
        update = function(s)
            local st = deliverStep(s)
            local c = s.data and s.data.npc
            if not st or not c then return end
            if st.available and not st.done then
                if not buyerBlip and lootStarted(s) then
                    if HeistSetBlipRoute then HeistSetBlipRoute(false) end
                    buyerBlip = AddBlipForCoord(c.x, c.y, c.z)
                    SetBlipSprite(buyerBlip, 500)
                    SetBlipColour(buyerBlip, 5)
                    SetBlipScale(buyerBlip, 0.9)
                    SetBlipRoute(buyerBlip, true)
                    BeginTextCommandSetBlipName('STRING')
                    AddTextComponentSubstringPlayerName(L('heist_buyer_blip'))
                    EndTextCommandSetBlipName(buyerBlip)
                    Notify(L('heist_buyer_ready', s.data.place or ''), 'inform')
                end
                watch(s, c)
            elseif st.done then
                remove()
            end
        end,
        stop = function() remove() end,
    }
end
