local clerk
local active = false
local CLERK_MODEL = `mp_m_shopkeep_01`

local function aimStep(s)
    for _, st in ipairs(s.steps) do if st.type == 'aim_clerk' then return st end end
end

local function aimingAtClerk()
    if not clerk or not DoesEntityExist(clerk) then return false end
    if not CurrentWeapon() then return false end
    return IsPlayerFreeAimingAtEntity(cache.playerId, clerk) or IsPlayerTargettingEntity(cache.playerId, clerk)
end

HeistClient.store = {
    customTarget = { aim_clerk = true },

    start = function(s)
        local c = s.data and s.data.clerk
        if not c then return end
        clerk = CUtils.LocalPed(CLERK_MODEL, c)
        FreezeEntityPosition(clerk, false)
        SetEntityInvincible(clerk, false)
        active = true
        local sessionId = s.id
        CreateThread(function()
            while active and Session and Session.id == sessionId do
                local st = aimStep(Session)
                if not st or st.done then break end
                local sleep = 1000
                local d = #(GetEntityCoords(cache.ped) - GetEntityCoords(clerk))
                if d < 10.0 then
                    sleep = 200
                    if d < 4.5 and st.available and aimingAtClerk() then RunStep(st.idx) sleep = 1500 end
                end
                Wait(sleep)
            end
        end)
    end,

    stop = function()
        active = false
        if clerk and DoesEntityExist(clerk) then
            local ped = clerk
            SetTimeout(10000, function() if DoesEntityExist(ped) then DeleteEntity(ped) end end)
        end
        clerk = nil
    end,
}

StepHandlers.aim_clerk = {
    run = function(st)
        if not clerk then return false end
        lib.requestAnimDict('missminuteman_1ig_2')
        FreezeEntityPosition(clerk, true)
        TaskPlayAnim(clerk, 'missminuteman_1ig_2', 'handsup_base', 8.0, 8.0, -1, 49, 0, false, false, false)
        PlayPedAmbientSpeechNative(clerk, 'GENERIC_FRIGHTENED_HIGH', 'SPEECH_PARAMS_FORCE_SHOUTED')

        CreateThread(function()
            Wait(500)
            while lib.progressActive() do
                if not aimingAtClerk() then lib.cancelProgress() break end
                Wait(150)
            end
        end)
        local ok = lib.progressBar({
            duration = (st.time or 8) * 1000, label = L('prog_aim'), canCancel = true,
            disable = { move = true, car = true },
        })
        if clerk then
            ClearPedTasks(clerk)
            TaskPlayAnim(clerk, 'missminuteman_1ig_2', 'handsup_base', 8.0, 8.0, -1, 49, 0, false, false, false)
        end
        return ok
    end,
}
