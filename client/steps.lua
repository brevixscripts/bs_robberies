StepHandlers = StepHandlers or {}

local function minigame(st, res)
    if not st.minigame then return true end
    return Minigame(st.minigame, res.mg)
end

StepHandlers.hack = {
    run = function(st, res, entity)
        CUtils.Face(entity and entity ~= 0 and DoesEntityExist(entity) and GetEntityCoords(entity) or st.coords)
        return CUtils.WithAnim('anim@heists@prison_heiststation@cop_reactions', 'cop_b_idle', function()
            return minigame(st, res)
        end)
    end,
}

local function placement(st, door)
    if st.lock then
        local l = st.lock
        local h = (l.w or 0.0) + 0.0
        local back = vector3(-math.sin(math.rad(h)), math.cos(math.rad(h)), 0.0)
        local pos = vector3(l.x, l.y, l.z)
        return pos, pos - back * 0.6, h
    end
    local hit = LastTargetHit
    LastTargetHit = nil
    if hit and door then
        local from = GetPedBoneCoords(cache.ped, 31086, 0.0, 0.0, 0.0)
        local target = vector3(hit.x, hit.y, hit.z)
        local dir = target - from
        local len = #dir
        if len > 0.01 then
            dir = dir / len
            local ray = StartExpensiveSynchronousShapeTestLosProbe(from.x, from.y, from.z,
                target.x + dir.x * 0.5, target.y + dir.y * 0.5, target.z + dir.z * 0.5, 16 + 1, cache.ped, 0)
            local _, didHit, endPos, normal, ent = GetShapeTestResult(ray)
            if didHit == 1 and (ent == door or #(endPos - target) < 0.5) then
                local n = vector3(normal.x, normal.y, 0.0)
                if #n < 0.01 then n = vector3(-dir.x, -dir.y, 0.0) end
                n = n / #n
                local face = GetHeadingFromVector_2d(-n.x, -n.y)
                local pos = endPos + n * 0.03
                return pos, vector3(endPos.x + n.x * 0.6, endPos.y + n.y * 0.6, GetEntityCoords(cache.ped).z), face
            end
        end
    end
    if door then
        local min, max = GetModelDimensions(GetEntityModel(door))
        local lp = GetOffsetFromEntityGivenWorldCoords(door, GetEntityCoords(cache.ped))
        local side = lp.y >= 0 and 1 or -1
        local x = math.abs(min.x) > math.abs(max.x) and (min.x + 0.12) or (max.x - 0.12)
        local y = side > 0 and (max.y + 0.03) or (min.y - 0.03)
        local z = math.min(max.z - 0.15, min.z + 1.05)
        return GetOffsetFromEntityInWorldCoords(door, x, y, z), GetOffsetFromEntityInWorldCoords(door, x, y + side * 0.55, min.z),
            GetEntityHeading(door) + (side > 0 and 180.0 or 0.0)
    end
end

StepHandlers.thermite = {
    run = function(st, res, entity)
        local door = entity and entity ~= 0 and DoesEntityExist(entity) and entity or nil
        local lock, stand, face = placement(st, door)
        if lock then
            TaskGoStraightToCoord(cache.ped, stand.x, stand.y, stand.z, 1.0, 3000, face, 0.2)
            local t = GetGameTimer() + 3000
            while #(GetEntityCoords(cache.ped).xy - stand.xy) > 0.25 and GetGameTimer() < t do Wait(50) end
            ClearPedTasks(cache.ped)
            SetEntityHeading(cache.ped, face)
        else
            CUtils.Face(st.coords)
        end
        if not minigame(st, res) then return false end

        local dict = 'anim@heists@ornate_bank@thermal_charge'
        local model = `hei_prop_heist_thermite`
        lib.requestAnimDict(dict)
        lib.requestModel(model)
        local c = GetEntityCoords(cache.ped)
        local bomb = CreateObject(model, c.x, c.y, c.z + 0.2, true, true, true)
        SetEntityCollision(bomb, false, true)
        AttachEntityToEntity(bomb, cache.ped, GetPedBoneIndex(cache.ped, 28422), 0.0, 0.0, 0.0, 0.0, 0.0, 200.0, true, true, false, true, 1, true)
        TaskPlayAnim(cache.ped, dict, 'thermal_charge', 3.0, -1.0, -1, 0, 0, false, false, false)
        Wait(4000)
        DetachEntity(bomb, true, true)
        if lock then
            SetEntityCoordsNoOffset(bomb, lock.x, lock.y, lock.z, false, false, false)
            SetEntityRotation(bomb, 0.0, 0.0, face + 180.0, 2, true)
        end
        FreezeEntityPosition(bomb, true)
        ClearPedTasks(cache.ped)

        local fxPos = lock or (GetEntityCoords(bomb) + GetEntityForwardVector(cache.ped) * 0.1)
        local burn = st.time or 10
        lib.callback.await('bs_robberies:thermiteFx', false, { x = fxPos.x, y = fxPos.y, z = fxPos.z }, burn)
        local fwd = GetEntityForwardVector(cache.ped)
        TaskGoStraightToCoord(cache.ped, c.x - fwd.x * 1.5, c.y - fwd.y * 1.5, c.z, 1.0, 2000, GetEntityHeading(cache.ped), 0.5)
        local ok = CUtils.Progress(L('prog_thermite'), burn, nil, nil, false)
        DeleteEntity(bomb)
        SetModelAsNoLongerNeeded(model)
        RemoveAnimDict(dict)
        return ok
    end,
}

RegisterNetEvent('bs_robberies:client:thermiteFx', function(pos, seconds)
    if type(pos) ~= 'table' then return end
    local p = vector3(pos.x, pos.y, pos.z)
    if #(GetEntityCoords(cache.ped) - p) > 120.0 then return end
    local fx = CUtils.Ptfx('scr_ornate_heist', 'scr_heist_ornate_thermal_burn', p, 1.0)
    PlaySoundFromCoord(-1, 'Thermal_Burn_Loop', p.x, p.y, p.z, 'dlc_heist_ornate_bank_sounds', false, 0, false)
    SetTimeout(math.floor((tonumber(seconds) or 10) * 1000), function()
        StopParticleFxLooped(fx, false)
        RemoveNamedPtfxAsset('scr_ornate_heist')
    end)
end)

StepHandlers.drill = {
    run = function(st, res, entity)
        if st.heading then
            SetEntityHeading(cache.ped, st.heading + 0.0)
        elseif entity and entity ~= 0 then
            CUtils.Face(GetEntityCoords(entity))
        else
            CUtils.Face(st.coords)
        end
        if st.minigame == 'drill' then
            local model = `hei_prop_heist_drill`
            lib.requestModel(model)
            local c = GetEntityCoords(cache.ped)
            local prop = CreateObject(model, c.x, c.y, c.z, true, true, false)
            AttachEntityToEntity(prop, cache.ped, GetPedBoneIndex(cache.ped, 57005), 0.14, 0.0, -0.01, 90.0, -90.0, 180.0, true, true, false, true, 1, true)
            SetModelAsNoLongerNeeded(model)
            local ok = CUtils.WithAnim('anim@heists@fleeca_bank@drilling', 'drill_straight_idle', function()
                return minigame(st, res)
            end)
            if DoesEntityExist(prop) then DeleteEntity(prop) end
            return ok
        end

        local ok = CUtils.WithAnim('anim@heists@fleeca_bank@drilling', 'drill_straight_idle', function()
            return minigame(st, res)
        end)
        if not ok then return false end
        return CUtils.Progress(L('prog_drill'), st.time or 20,
            { dict = 'anim@heists@fleeca_bank@drilling', clip = 'drill_straight_idle', flag = 1 },
            { model = `hei_prop_heist_drill`, bone = 57005, pos = vec3(0.14, 0.0, -0.01), rot = vec3(90.0, -90.0, 180.0) })
    end,
}

StepHandlers.lockpick = {
    run = function(st, res, entity)
        CUtils.Face(entity and entity ~= 0 and DoesEntityExist(entity) and GetEntityCoords(entity) or st.coords)
        local ok = CUtils.WithAnim('mp_arresting', 'a_uncuff', function()
            return minigame(st, res)
        end)
        if not ok then return false end
        return CUtils.Progress(L('prog_lockpick'), st.time or 3, { dict = 'mp_arresting', clip = 'a_uncuff', flag = 1 })
    end,
}

StepHandlers.grind = {
    run = function(st, res, entity)
        if st.opensContainer and ContainerCut then
            local ok = ContainerCut(st)
            if ok ~= nil then return ok end
        end
        if st.heading then
            SetEntityHeading(cache.ped, st.heading + 0.0)
        else
            CUtils.Face(entity and entity ~= 0 and DoesEntityExist(entity) and GetEntityCoords(entity) or st.coords)
        end
        if not minigame(st, res) then return false end

        local tool = `tr_prop_tr_grinder_01a`
        if not (IsModelInCdimage(tool) and IsModelValid(tool)) then
            return CUtils.Progress(L('prog_grind'), st.time or 15, { scenario = 'WORLD_HUMAN_WELDING' })
        end
        lib.requestModel(tool)
        local dict = 'anim@heists@fleeca_bank@drilling'
        lib.requestAnimDict(dict)
        local c = GetEntityCoords(cache.ped)
        local grinder = CreateObject(tool, c.x, c.y, c.z, true, true, false)
        AttachEntityToEntity(grinder, cache.ped, GetPedBoneIndex(cache.ped, 57005), 0.15, 0.0, -0.02, 90.0, 0.0, 180.0, true, true, false, true, 1, true)
        SetModelAsNoLongerNeeded(tool)
        lib.requestNamedPtfxAsset('core')
        UseParticleFxAssetNextCall('core')
        local sparks = StartParticleFxLoopedOnEntity('ent_brk_sparking_wires', grinder, 0.0, 0.25, 0.0, 0.0, 0.0, 0.0, 1.2, false, false, false)
        PlaySoundFromEntity(-1, 'Drill_Pin_Break', grinder, 'DLC_HEIST_FLEECA_SOUNDSET', true, 0)

        local ok = CUtils.Progress(L('prog_grind'), st.time or 15, { dict = dict, clip = 'drill_straight_idle', flag = 1 })

        StopParticleFxLooped(sparks, false)
        RemoveNamedPtfxAsset('core')
        if DoesEntityExist(grinder) then DeleteEntity(grinder) end
        RemoveAnimDict(dict)
        return ok
    end,
}

StepHandlers.loot = {
    run = function(st, res, entity)
        CUtils.Face(entity and entity ~= 0 and DoesEntityExist(entity) and GetEntityCoords(entity) or st.coords)
        if not minigame(st, res) then return false end
        return CUtils.Progress(L('prog_loot'), st.time or 8,
            { dict = 'anim@heists@ornate_bank@grab_cash', clip = 'grab', flag = 1 },
            { model = `hei_p_m_bag_var22_arm_s`, bone = 57005, pos = vec3(0.0, 0.0, -0.16), rot = vec3(250.0, -30.0, 0.0) })
    end,
}

StepHandlers.register = {
    run = function(st, res)
        CUtils.Face(st.coords)
        return CUtils.Progress(L('prog_register'), st.time or 15, { dict = 'oddjobs@shop_robbery@rob_till', clip = 'loop', flag = 1 })
    end,
}

local function holdsSmashWeapon()
    local w = CurrentWeapon()
    if not w then return false end
    for _, allowed in ipairs((Config.Heists.jewelry or {}).smashWeapons or {}) do
        if allowed == w then return true end
    end
    return false
end

StepHandlers.smash = {
    pre = function()
        if not holdsSmashWeapon() then Notify(L('need_weapon'), 'error') return false end
        return true
    end,
    run = function(st)
        CUtils.Face(st.coords)
        CUtils.Ptfx('scr_jewelheist', 'scr_jewel_cab_smash', st.coords, 1.0, 2500)
        PlaySoundFromCoord(-1, 'Glass_Smash', st.coords.x, st.coords.y, st.coords.z, '', false, 0, false)
        return CUtils.Progress(L('prog_smash'), st.time or 4, { dict = 'missheist_jewel', clip = 'smash_case', flag = 1 })
    end,
}

StepHandlers.deliver = {
    run = function(st)
        if cache.vehicle then
            SetVehicleHandbrake(cache.vehicle, true)
            local ok = lib.progressBar({ duration = 3000, label = L('prog_deliver'), canCancel = false, disable = { car = true } })
            SetVehicleHandbrake(cache.vehicle, false)
            return ok
        end
        CUtils.Face(st.coords)
        return CUtils.Progress(L('prog_deliver'), st.time or 3, { dict = 'mp_common', clip = 'givetake1_a', flag = 49 })
    end,
}

StepHandlers.spoof = {
    run = function(st, res, entity)
        local veh = entity and entity ~= 0 and entity or CUtils.Entity(st.netId)
        if veh then CUtils.Face(GetEntityCoords(veh)) end
        local ok = CUtils.WithAnim('anim@amb@clubhouse@tutorial@bkr_tut_ig3@', 'machinic_loop_mechandplayer', function()
            return minigame(st, res)
        end)
        if ok and veh and CUtils.Control(veh) then
            SetVehicleDoorsLocked(veh, 1)
            SetVehicleNeedsToBeHotwired(veh, false)
        end
        return ok
    end,
}

StepHandlers.keycode = {
    run = function(st, res, entity)
        CUtils.Face(entity and entity ~= 0 and DoesEntityExist(entity) and GetEntityCoords(entity) or st.coords)
        lib.requestAnimDict('anim@heists@keypad@')
        TaskPlayAnim(cache.ped, 'anim@heists@keypad@', 'idle_a', 3.0, 3.0, -1, 49, 0, false, false, false)
        local input = lib.inputDialog(L('keycode_title'), {
            { type = 'input', label = L('keycode_input'), placeholder = '0000', required = true, min = 4, max = 4 },
        })
        StopAnimTask(cache.ped, 'anim@heists@keypad@', 'idle_a', 1.0)
        if not input or not input[1] then return false end
        return true, { code = tostring(input[1]):gsub('%s', '') }
    end,
}
