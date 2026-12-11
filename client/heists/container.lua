HeistClient.container = BuyerClient(`g_m_y_mexgoon_02`)

local DICT = 'anim@scripted@player@mission@tunf_train_ig1_container_p1@male@'
local placed = {}

local function modelOk(h)
    h = type(h) == 'string' and joaat(h) or h
    return IsModelInCdimage(h) and IsModelValid(h), h
end

local function isOpen(heist, id)
    for loc in pairs(Config.Heists[heist].locations or {}) do
        for _, v in ipairs(GlobalState[('bsr_open:%s:%s'):format(heist, loc)] or {}) do
            if v == id then return true end
        end
    end
    return false
end

local function transformFor(orig, def, newHash)
    local oMin, oMax = GetModelDimensions(GetEntityModel(orig))
    local nMin, nMax = GetModelDimensions(newHash)
    local center = GetOffsetFromEntityInWorldCoords(orig, (oMin.x + oMax.x) / 2, (oMin.y + oMax.y) / 2, oMin.z)
    local baseHead = GetEntityHeading(orig)
    lib.requestAnimDict(DICT)
    local best, bestD
    for _, h in ipairs({ baseHead, baseHead + 180.0 }) do
        local r = math.rad(h)
        local cx, cy = (nMin.x + nMax.x) / 2, (nMin.y + nMax.y) / 2
        local pos = vector3(center.x - (cx * math.cos(r) - cy * math.sin(r)), center.y - (cx * math.sin(r) + cy * math.cos(r)), center.z - nMin.z)
        local rot = vector3(0.0, 0.0, h)
        local start = GetAnimInitialOffsetPosition(DICT, 'action', pos.x, pos.y, pos.z, rot.x, rot.y, rot.z, 0.0, 2)
        local d = #(start.xy - def.door.xy)
        if not bestD or d < bestD then best, bestD = { pos = pos, rot = rot }, d end
    end
    return best.pos, best.rot
end

local function setOpenPose(p, phase)
    local scene = CreateSynchronizedScene(p.pos.x, p.pos.y, p.pos.z, p.rot.x, p.rot.y, p.rot.z, 2)
    PlaySynchronizedEntityAnim(p.container, scene, 'action_container', DICT, 1.0, -1.0, 0, 0)
    PlaySynchronizedEntityAnim(p.lock, scene, 'action_lock', DICT, 1.0, -1.0, 0, 0)
    ForceEntityAiAndAnimationUpdate(p.container)
    ForceEntityAiAndAnimationUpdate(p.lock)
    SetSynchronizedScenePhase(scene, phase or 0.99)
    if (phase or 0.99) >= 0.99 then SetSynchronizedSceneRate(scene, 0.0) end
    return scene
end

local hidden = {}

local function transformFromConfig(def, newHash)
    local okO, oHash = modelOk(def.model)
    local floorZ = def.coords.z
    if okO then
        lib.requestModel(oHash)
        local oMin = GetModelDimensions(oHash)
        floorZ = def.coords.z + oMin.z
        SetModelAsNoLongerNeeded(oHash)
    end
    local nMin, nMax = GetModelDimensions(newHash)
    local baseHead = def.heading or (def.door.w or 0.0)
    lib.requestAnimDict(DICT)
    local best, bestD
    for _, h in ipairs({ baseHead, baseHead + 180.0, baseHead + 90.0, baseHead - 90.0 }) do
        local r = math.rad(h)
        local cx, cy = (nMin.x + nMax.x) / 2, (nMin.y + nMax.y) / 2
        local pos = vector3(def.coords.x - (cx * math.cos(r) - cy * math.sin(r)), def.coords.y - (cx * math.sin(r) + cy * math.cos(r)), floorZ - nMin.z)
        local rot = vector3(0.0, 0.0, h)
        local start = GetAnimInitialOffsetPosition(DICT, 'action', pos.x, pos.y, pos.z, rot.x, rot.y, rot.z, 0.0, 2)
        local d = #(start.xy - def.door.xy)
        if not bestD or d < bestD then best, bestD = { pos = pos, rot = rot }, d end
    end
    return best.pos, best.rot
end

local SINK = 35.0

local function sink(obj, origPos)
    SetEntityCoordsNoOffset(obj, origPos.x, origPos.y, origPos.z - SINK, false, false, false)
    FreezeEntityPosition(obj, true)
    SetEntityVisible(obj, false, false)
    SetEntityCollision(obj, false, false)
end

local function findOrig(def)
    local okO, oHash = modelOk(def.model)
    if not okO then return 0 end
    return GetClosestObjectOfType(def.coords.x, def.coords.y, def.coords.z, 1.5, oHash, false, false, false)
end

local function hideOrig(key, def)
    local h = hidden[key]
    if h then
        local again = findOrig(def)
        if again ~= 0 then
            local origPos = GetEntityCoords(again)
            sink(again, origPos)
            h.obj, h.origPos = again, origPos
        elseif h.obj and DoesEntityExist(h.obj) and GetEntityCoords(h.obj).z > h.origPos.z - (SINK - 5.0) then
            sink(h.obj, h.origPos)
        end
        return h
    end
    local okC, cHash = modelOk('tr_prop_tr_container_01a')
    if not okC then return nil end
    lib.requestModel(cHash)
    local orig = findOrig(def)
    local pos, rot, origPos
    if orig ~= 0 then
        pos, rot = transformFor(orig, def, cHash)
        origPos = GetEntityCoords(orig)
        sink(orig, origPos)
        Debug.Log('container', ('map container %s sunk %.0fm (%.2f, %.2f, %.2f)'):format(key, SINK, origPos.x, origPos.y, origPos.z))
    else
        pos, rot = transformFromConfig(def, cHash)
        orig = nil
    end
    h = { obj = orig, origPos = origPos, pos = pos, rot = rot }
    hidden[key] = h
    return h
end

local function restoreOrig(key)
    local h = hidden[key]
    if h and h.obj and DoesEntityExist(h.obj) then
        SetEntityCoordsNoOffset(h.obj, h.origPos.x, h.origPos.y, h.origPos.z, false, false, false)
        SetEntityVisible(h.obj, true, false)
        SetEntityCollision(h.obj, true, true)
    end
    hidden[key] = nil
end

local function wanted() return true end

local function place(key, heist, id, h)
    if not h or not h.pos then return nil end
    local okC, cHash = modelOk('tr_prop_tr_container_01a')
    local okL, lHash = modelOk('tr_prop_tr_lock_01a')
    if not (okC and okL) then return nil end
    local pos, rot = h.pos, h.rot
    lib.requestModel(cHash); lib.requestModel(lHash)
    local container = CreateObjectNoOffset(cHash, pos.x, pos.y, pos.z, false, false, false)
    SetEntityRotation(container, rot.x, rot.y, rot.z, 2, true)
    FreezeEntityPosition(container, true)
    local lock = CreateObjectNoOffset(lHash, pos.x, pos.y, pos.z, false, false, false)
    SetEntityRotation(lock, rot.x, rot.y, rot.z, 2, true)
    FreezeEntityPosition(lock, true)
    SetModelAsNoLongerNeeded(cHash); SetModelAsNoLongerNeeded(lHash)
    local crate
    local def = Config.Heists[heist].containers[id]
    local crHash = joaat(Config.Heists[heist].crateModel or 'prop_box_wood02a_pu')
    if not IsModelValid(crHash) then crHash = `prop_box_wood02a_pu` end
    if def.crate and IsModelValid(crHash) then
        lib.requestModel(crHash)
        crate = CreateObjectNoOffset(crHash, def.crate.x, def.crate.y, def.crate.z, false, false, false)
        SetEntityHeading(crate, rot.z)
        PlaceObjectOnGroundProperly(crate)
        FreezeEntityPosition(crate, true)
        SetModelAsNoLongerNeeded(crHash)
    end
    local cMin, cMax = GetModelDimensions(cHash)
    local dl = GetOffsetFromEntityGivenWorldCoords(container, def.door.x, def.door.y, def.door.z)
    local doorway = { minX = cMin.x, maxX = cMax.x, endY = dl.y >= 0 and cMax.y or cMin.y }
    local p = { container = container, lock = lock, crate = crate, pos = pos, rot = rot, open = false, heist = heist, id = id, doorway = doorway }
    placed[key] = p
    if isOpen(heist, id) then setOpenPose(p, 0.99); p.open = true end
    return p
end

local function unplace(key)
    local p = placed[key]
    if not p then return end
    if DoesEntityExist(p.container) then DeleteEntity(p.container) end
    if DoesEntityExist(p.lock) then DeleteEntity(p.lock) end
    if p.crate and DoesEntityExist(p.crate) then DeleteEntity(p.crate) end
    placed[key] = nil
end

CreateThread(function()
    while true do
        local pc = GetEntityCoords(cache.ped)
        local near = false
        for heist, cfg in pairs(Config.Heists) do
            for id, def in pairs(cfg.containers or {}) do
                local key = heist .. '|' .. id
                local d = #(pc - def.coords)
                if d < 200.0 then
                    near = true
                    local h = hideOrig(key, def)
                    local p = placed[key]
                    if p and not DoesEntityExist(p.container) then unplace(key); p = nil end
                    if wanted(heist, id) then
                        if not p then place(key, heist, id, h) end
                    elseif p then
                        unplace(key)
                    end
                elseif d > 250.0 then
                    if placed[key] then unplace(key) end
                    hidden[key] = nil
                end
            end
        end
        Wait(near and 1000 or 4000)
    end
end)

AddStateBagChangeHandler(nil, 'global', function(_, key, value)
    if type(key) ~= 'string' or key:find('bsr_open:', 1, true) ~= 1 then return end
    local heist = key:match('^bsr_open:([^:]+):')
    local want = {}
    for _, id in ipairs(value or {}) do want[id] = true end
    for pkey, p in pairs(placed) do
        if p.heist == heist then
            if want[p.id] and not p.open then
                p.open = true
                if not p.cutting then setOpenPose(p, 0.75) end
            elseif not want[p.id] and p.open then
                unplace(pkey)
            end
        end
    end
end)

CreateThread(function()
    while true do
        local sleep = 500
        local pc = GetEntityCoords(cache.ped)
        for _, p in pairs(placed) do
            if p.open and p.doorway and DoesEntityExist(p.container) and #(pc - p.pos) < 12.0 then
                sleep = 0
                local lp = GetOffsetFromEntityGivenWorldCoords(p.container, pc.x, pc.y, pc.z)
                local d = p.doorway
                if lp.x > d.minX + 0.15 and lp.x < d.maxX - 0.15 and math.abs(lp.y - d.endY) < 1.1 then
                    SetEntityNoCollisionEntity(cache.ped, p.container, true)
                end
            end
        end
        Wait(sleep)
    end
end)

function ContainerCut(st)
    local heist = Session and Session.heist
    local p = heist and placed[heist .. '|' .. st.opensContainer]
    if not p or not DoesEntityExist(p.container) then return nil end
    lib.requestAnimDict(DICT)
    lib.requestNamedPtfxAsset('scr_tn_tr')
    local gHash, bHash = `tr_prop_tr_grinder_01a`, `ch_p_m_bag_var02_arm_s`
    lib.requestModel(gHash); lib.requestModel(bHash)
    local c = GetEntityCoords(cache.ped)
    local grinder = CreateObject(gHash, c.x, c.y, c.z, true, true, false)
    local bag = CreateObject(bHash, c.x, c.y, c.z, true, true, false)
    SetEntityCollision(grinder, false, false)
    SetEntityCollision(bag, false, false)

    p.cutting = true
    local scene = NetworkCreateSynchronisedScene(p.pos.x, p.pos.y, p.pos.z, p.rot.x, p.rot.y, p.rot.z, 2, true, false, 1.0, 0.0, 1.0)
    NetworkAddPedToSynchronisedScene(cache.ped, scene, DICT, 'action', 4.0, -4.0, 1033, 0, 1000.0, 0)
    NetworkAddEntityToSynchronisedScene(grinder, scene, DICT, 'action_angle_grinder', 1.0, -1.0, 0)
    NetworkAddEntityToSynchronisedScene(bag, scene, DICT, 'action_bag', 1.0, -1.0, 0)
    NetworkStartSynchronisedScene(scene)
    local local_ = setOpenPose(p, 0.0)
    SetSynchronizedSceneRate(local_, 1.0)

    local total = GetAnimDuration(DICT, 'action') * 1000
    Wait(4000)
    UseParticleFxAssetNextCall('scr_tn_tr')
    local sparks = StartParticleFxLoopedOnEntity('scr_tn_tr_angle_grinder_sparks', grinder, 0.0, 0.25, 0.0, 0.0, 0.0, 0.0, 1.0, false, false, false)
    PlaySoundFromEntity(-1, 'Drill_Pin_Break', grinder, 'DLC_HEIST_FLEECA_SOUNDSET', true, 0)
    Wait(1500)
    StopParticleFxLooped(sparks, false)
    Wait(math.max(0, total - 5500))

    NetworkStopSynchronisedScene(scene)
    if DoesEntityExist(grinder) then DeleteEntity(grinder) end
    if DoesEntityExist(bag) then DeleteEntity(bag) end
    SetModelAsNoLongerNeeded(gHash); SetModelAsNoLongerNeeded(bHash)
    RemoveNamedPtfxAsset('scr_tn_tr')
    p.cutting = false
    p.open = true
    setOpenPose(p, 0.99)
    return true
end

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    for key in pairs(placed) do unplace(key) end
    for key in pairs(hidden) do restoreOrig(key) end
end)

local crateLoop = false
local crateTargets = {}

local function crateFor(coords)
    for _, p in pairs(placed) do
        if p.crate and DoesEntityExist(p.crate) and #(GetEntityCoords(p.crate).xy - coords.xy) < 2.0 then return p.crate, p end
    end
end

local function lootSteps(s)
    local out = {}
    for _, st in ipairs(s.steps) do
        if st.type == 'loot' and st.coords and st.available and not st.done then out[#out + 1] = st end
    end
    return out
end

local function startCrateLoop()
    if crateLoop then return end
    crateLoop = true
    CreateThread(function()
        local shown
        while Session and Session.heist == 'container' do
            local sleep = 750
            local pc = GetEntityCoords(cache.ped)
            local best, bestD
            local live = {}
            for _, st in ipairs(lootSteps(Session)) do
                live[st.idx] = true
                local crate, cp = crateFor(st.coords)
                if crate and crateTargets[st.idx] ~= crate then
                    local cpos = GetEntityCoords(crate)
                    local nearCrate = function() return #(GetEntityCoords(cache.ped) - cpos) < 2.5 end
                    Target.Remove('bsr_crate_' .. st.idx)
                    Target.Remove('bsr_crate_c_' .. st.idx)
                    Target.Add('bsr_crate_' .. st.idx, {
                        entity = crate, distance = 2.5, label = st.label, icon = 'fa-solid fa-box-open',
                        onSelect = function() RunStep(st.idx, crate) end,
                    })
                    if cp and cp.container and DoesEntityExist(cp.container) then
                        Target.Add('bsr_crate_c_' .. st.idx, {
                            entity = cp.container, distance = 7.0, label = st.label, icon = 'fa-solid fa-box-open', outline = false,
                            canInteract = nearCrate,
                            onSelect = function() RunStep(st.idx, crate) end,
                        })
                    end
                    crateTargets[st.idx] = crate
                end
                local pos = crate and GetEntityCoords(crate) or st.coords
                local d = #(pc - pos)
                if d < 8.0 then sleep = 0 end
                if d < 1.8 and (not bestD or d < bestD) then best, bestD = st, d end
            end
            for idx in pairs(crateTargets) do
                if not live[idx] then Target.Remove('bsr_crate_' .. idx); Target.Remove('bsr_crate_c_' .. idx); crateTargets[idx] = nil end
            end
            if best and not cache.vehicle then
                if shown ~= best.idx then
                    lib.showTextUI(('[E] %s'):format(best.label), { icon = 'fa-solid fa-box-open' })
                    shown = best.idx
                end
                if IsControlJustReleased(0, 38) then
                    lib.hideTextUI(); shown = nil
                    RunStep(best.idx, crateFor(best.coords))
                    Wait(500)
                end
            elseif shown then
                lib.hideTextUI(); shown = nil
            end
            Wait(sleep)
        end
        if shown then lib.hideTextUI() end
        for idx in pairs(crateTargets) do Target.Remove('bsr_crate_' .. idx); Target.Remove('bsr_crate_c_' .. idx) end
        crateTargets = {}
        crateLoop = false
    end)
end

do
    local base = HeistClient.container
    base.customTarget.loot = true
    local baseUpdate, baseStop = base.update, base.stop
    base.update = function(s)
        baseUpdate(s)
        startCrateLoop()
    end
    base.stop = function(s)
        baseStop(s)
        for idx in pairs(crateTargets) do Target.Remove('bsr_crate_' .. idx); Target.Remove('bsr_crate_c_' .. idx) end
        crateTargets = {}
    end
end
