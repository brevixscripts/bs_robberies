local hidden = {}
local hideLoop = false

local function findMapAtm(h)
    for _, obj in ipairs(GetGamePool('CObject')) do
        if GetEntityModel(obj) == h.model and not NetworkGetEntityIsNetworked(obj)
            and #(GetEntityCoords(obj) - h.coords) < 1.0 then
            return obj
        end
    end
end

local function applyHide(h)
    if h.obj and DoesEntityExist(h.obj) and not IsEntityVisible(h.obj) then return end
    local obj = findMapAtm(h)
    if not obj then return end
    h.obj = obj
    SetEntityVisible(obj, false, false)
    SetEntityCollision(obj, false, false)
end

local function startHideLoop()
    if hideLoop then return end
    hideLoop = true
    CreateThread(function()
        while next(hidden) do
            local pc = GetEntityCoords(cache.ped)
            local near = false
            for _, h in pairs(hidden) do
                if #(pc - h.coords) < 150.0 then
                    near = true
                    applyHide(h)
                end
            end
            Wait(near and 500 or 2500)
        end
        hideLoop = false
    end)
end

local function hide(key, h)
    if hidden[key] or type(h) ~= 'table' or not h.coords then return end
    hidden[key] = { coords = vector3(h.coords.x, h.coords.y, h.coords.z), model = h.model }
    applyHide(hidden[key])
    startHideLoop()
end

local function restore(key)
    local h = hidden[key]
    if not h then return end
    hidden[key] = nil
    local obj = (h.obj and DoesEntityExist(h.obj)) and h.obj or findMapAtm(h)
    if obj then
        SetEntityVisible(obj, true, false)
        SetEntityCollision(obj, true, true)
    end
end

RegisterNetEvent('bs_robberies:client:hideAtm', hide)
RegisterNetEvent('bs_robberies:client:restoreAtm', restore)

local function syncHidden()
    local list = lib.callback.await('bs_robberies:getHiddenAtms', false) or {}
    for k, h in pairs(list) do hide(k, h) end
end
RegisterNetEvent('esx:playerLoaded', function() SetTimeout(2000, syncHidden) end)
AddEventHandler('onClientResourceStart', function(res)
    if res == GetCurrentResourceName() then SetTimeout(2000, syncHidden) end
end)
AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    for k in pairs(hidden) do restore(k) end
end)

local function towStep(s)
    for _, st in ipairs(s.steps) do if st.type == 'tow' then return st end end
end

local buyer, buyerBlip

local function spawnBuyer(b)
    if buyer and DoesEntityExist(buyer) then return buyer end
    local model = type(b.model) == 'string' and joaat(b.model) or b.model
    lib.requestModel(model)
    local z = CUtils.PedGroundZ(b)
    buyer = CreatePed(4, model, b.x, b.y, z, b.w or 0.0, false, true)
    SetModelAsNoLongerNeeded(model)
    SetEntityInvincible(buyer, true)
    SetBlockingOfNonTemporaryEvents(buyer, true)
    SetPedCanRagdoll(buyer, false)
    FreezeEntityPosition(buyer, true)
    if b.scenario then TaskStartScenarioInPlace(buyer, b.scenario, 0, true) end
    return buyer
end

local function removeBuyer()
    Target.Remove('bsr_atm_buyer')
    if buyer and DoesEntityExist(buyer) then DeleteEntity(buyer) end
    buyer = nil
    if buyerBlip then RemoveBlip(buyerBlip) buyerBlip = nil end
end

local function stepOf(s, kind)
    for _, st in ipairs(s.steps) do if st.type == kind then return st end end
end

local watcher = false
local function watchBuyer(s, _, b)
    if watcher then return end
    watcher = true
    CreateThread(function()
        while true do
            local st = Session and Session.id == s.id and stepOf(Session, 'deliver')
            if not st or not st.available or st.done then break end
            local d = #(GetEntityCoords(cache.ped) - vector3(b.x, b.y, b.z))
            if d < 120.0 and not (buyer and DoesEntityExist(buyer)) then
                local ped = spawnBuyer(b)
                Target.Add('bsr_atm_buyer', {
                    entity = ped, distance = 2.5, label = st.label, icon = 'fa-solid fa-handshake',
                    onSelect = function() RunStep(st.idx, ped) end,
                })
            elseif d > 160.0 and buyer then
                Target.Remove('bsr_atm_buyer')
                if DoesEntityExist(buyer) then DeleteEntity(buyer) end
                buyer = nil
            end
            Wait(1000)
        end
        watcher = false
    end)
end

local TOW = Config.Heists.atm.tow
local vehTargetOn = false
local rope = { handle = nil, veh = nil, atm = nil }
local ropeLoop = false
local pulling = false

local function towState()
    local s = Session
    if not s or s.heist ~= 'atm' then return nil end
    local st = towStep(s)
    if not st or st.done or not st.available then return nil end
    return s, st, s.data and s.data.rope
end

local function dropRope()
    if rope.handle then DeleteRope(rope.handle) end
    rope.handle, rope.veh, rope.atm = nil, nil, nil
end

local function makeRope(veh, atm)
    if rope.handle and rope.veh == veh and rope.atm == atm and DoesRopeExist(rope.handle) then return end
    dropRope()
    RopeLoadTextures()
    local t = GetGameTimer() + 3000
    while not RopeAreTexturesLoaded() and GetGameTimer() < t do Wait(0) end
    local vMin = GetModelDimensions(GetEntityModel(veh))
    local hitch = GetOffsetFromEntityInWorldCoords(veh, 0.0, vMin.y - 0.1, 0.0)
    local a = GetEntityCoords(atm)
    local atmPoint = vector3(a.x, a.y, a.z + 0.6)
    local r = AddRope(atmPoint.x, atmPoint.y, atmPoint.z, 0.0, 0.0, 0.0, TOW.ropeLength, 4, TOW.ropeLength, 1.0, 0.5, false, true, false, 1.0, false)
    AttachEntitiesToRope(r, veh, atm, hitch.x, hitch.y, hitch.z, atmPoint.x, atmPoint.y, atmPoint.z, TOW.ropeLength, false, false, nil, nil)
    rope.handle, rope.veh, rope.atm = r, veh, atm
end

local function angDiff(a, b) return math.abs(((b - a + 540.0) % 360.0) - 180.0) end

-- Before the rip-out: the ATM stays in the wall, exactly at its original position and rotation
-- (the rope physics must not be able to rotate / flip it)
local function holdInWall(atm, origin, rot)
    if not DoesEntityExist(atm) or not NetworkHasControlOfEntity(atm) then return end
    if not IsEntityPositionFrozen(atm) then FreezeEntityPosition(atm, true) end
    local p = GetEntityCoords(atm)
    if #(p - origin) > 0.02 then SetEntityCoordsNoOffset(atm, origin.x, origin.y, origin.z, false, false, false) end
    if rot then
        local r = GetEntityRotation(atm, 2)
        if angDiff(r.x, rot.x) > 0.5 or angDiff(r.y, rot.y) > 0.5 or angDiff(r.z, rot.z) > 0.5 then
            SetEntityRotation(atm, rot.x, rot.y, rot.z, 2, true)
        end
    end
    SetEntityVelocity(atm, 0.0, 0.0, 0.0)
end

local function groundZ(x, y, fromZ, ignore)
    local found, gz = GetGroundZFor_3dCoord(x, y, fromZ, false)
    if found then return gz end
    local ray = StartShapeTestLosProbe(x, y, fromZ, x, y, fromZ - 10.0, 1 + 16, ignore, 7)
    local res, hit, endPos
    repeat
        res, hit, endPos = GetShapeTestResult(ray)
        Wait(0)
    until res ~= 1
    if hit == 1 then return endPos.z end
    return nil
end

-- After the rip-out: it is laid down with the display side up, then frozen.
-- frontSign: +1 = the model's +Y axis faces away from the wall, -1 = the -Y axis
local function layFaceUp(atm, origin, frontSign)
    local pos = GetEntityCoords(atm)
    local heading = GetEntityHeading(atm)
    local vMin, vMax = GetModelDimensions(GetEntityModel(atm))
    local gz = groundZ(pos.x, pos.y, math.max(pos.z, origin.z) + 1.5, atm) or (origin.z - 1.0)
    local lift = frontSign > 0 and -vMin.y or vMax.y
    local target = vector3(pos.x, pos.y, gz + lift + 0.02)
    local pitch = frontSign > 0 and 90.0 or -90.0

    FreezeEntityPosition(atm, true)
    SetEntityVelocity(atm, 0.0, 0.0, 0.0)
    local from, fromRot = pos, GetEntityRotation(atm, 2)
    local function lerpAng(a, b, t) return a + ((((b - a) + 540.0) % 360.0) - 180.0) * t end
    local start, dur = GetGameTimer(), 400
    while GetGameTimer() - start < dur and DoesEntityExist(atm) do
        local t = (GetGameTimer() - start) / dur
        local p = from + (target - from) * t
        SetEntityCoordsNoOffset(atm, p.x, p.y, p.z, false, false, false)
        SetEntityRotation(atm, lerpAng(fromRot.x, pitch, t), lerpAng(fromRot.y, 0.0, t), lerpAng(fromRot.z, heading, t), 2, true)
        Wait(0)
    end
    if not DoesEntityExist(atm) then return end
    SetEntityCoordsNoOffset(atm, target.x, target.y, target.z, false, false, false)
    SetEntityRotation(atm, pitch, 0.0, heading, 2, true)
    FreezeEntityPosition(atm, true)
end

local function pullAsDriver(veh, atm, origin, rot)
    if pulling then return end
    pulling = true
    CreateThread(function()
        Notify(L('atm_drive_hint'), 'inform')
        local strain, freed, freedAt, success = 0, false, 0, false
        local frontSign = 1
        local endAt = GetGameTimer() + TOW.maxTime * 1000
        while GetGameTimer() < endAt and towState() do
            Wait(100)
            if not DoesEntityExist(atm) then break end
            if not freed then
                if not DoesEntityExist(veh) or cache.vehicle ~= veh or GetPedInVehicleSeat(veh, -1) ~= cache.ped then break end
                if not NetworkHasControlOfEntity(atm) then NetworkRequestControlOfEntity(atm) end
                holdInWall(atm, origin, rot)
                local d = #(GetEntityCoords(veh) - origin)
                if d >= TOW.ropeLength - 0.5 and IsControlPressed(0, 71) then
                    strain = strain + 100
                    ShakeGameplayCam('SMALL_EXPLOSION_SHAKE', 0.05)
                    if strain >= 3000 then
                        freed, freedAt = true, GetGameTimer()
                        endAt = math.max(endAt, freedAt + 20000)
                        CUtils.Control(atm)
                        RequestCollisionAtCoord(origin.x, origin.y, origin.z)
                        local dir = GetEntityCoords(veh) - origin
                        dir = vector3(dir.x, dir.y, 0.0)
                        dir = #dir > 0.01 and dir / #dir or vector3(0.0, 1.0, 0.0)
                        local fwd = GetEntityForwardVector(atm)
                        frontSign = (fwd.x * dir.x + fwd.y * dir.y) >= 0.0 and 1 or -1
                        SetEntityCoordsNoOffset(atm, origin.x + dir.x * 0.45, origin.y + dir.y * 0.45, origin.z + 0.15, false, false, false)
                        SetEntityCollision(atm, true, true)
                        SetEntityHasGravity(atm, true)
                        FreezeEntityPosition(atm, false)
                        SetEntityDynamic(atm, true)
                        ActivatePhysics(atm)
                        ApplyForceToEntity(atm, 1, dir.x * 4.0, dir.y * 4.0, 1.0, 0.0, 0.0, 0.0, 0, false, true, true, false, true)
                        PlaySoundFromCoord(-1, 'Crash', origin.x, origin.y, origin.z, 'DLC_HEIST_HACKING_SNAKE_SOUNDS', false, 0, false)
                        Notify(L('atm_ripped'), 'success')
                    end
                else
                    strain = math.max(0, strain - 50)
                end
            else
                local pos = GetEntityCoords(atm)
                if pos.z < origin.z - 2.0 then
                    CUtils.Control(atm)
                    local found, gz = GetGroundZFor_3dCoord(pos.x, pos.y, origin.z + 2.0, false)
                    SetEntityVelocity(atm, 0.0, 0.0, 0.0)
                    SetEntityCoordsNoOffset(atm, pos.x, pos.y, (found and gz or origin.z) + 0.4, false, false, false)
                    pos = GetEntityCoords(atm)
                end
                if not NetworkHasControlOfEntity(atm) then NetworkRequestControlOfEntity(atm) end
                local moved = #(pos - origin)
                if moved >= TOW.pullDistance or (GetGameTimer() - freedAt > 6000 and moved >= 1.0 and GetEntitySpeed(atm) < 0.3) then
                    success = true
                    break
                end
            end
        end

        if freed and DoesEntityExist(atm) then
            dropRope()
            local settle = GetGameTimer() + 4000
            while GetGameTimer() < settle and GetEntitySpeed(atm) > 0.15 do Wait(100) end
            if CUtils.Control(atm) then
                local pos = GetEntityCoords(atm)
                if pos.z < origin.z - 2.0 then
                    local found, gz = GetGroundZFor_3dCoord(pos.x, pos.y, origin.z + 2.0, false)
                    SetEntityCoordsNoOffset(atm, pos.x, pos.y, (found and gz or origin.z) + 0.4, false, false, false)
                    Wait(600)
                end
                SetEntityVelocity(atm, 0.0, 0.0, 0.0)
                layFaceUp(atm, origin, frontSign)
            end
        end
        if success then
            local p = GetEntityCoords(atm)
            local ok, err = lib.callback.await('bs_robberies:atmRipped', false, { x = p.x, y = p.y, z = p.z })
            if not ok and err then Notify(err, 'error') end
        end
        pulling = false
    end)
end

local function startRopeLoop()
    if ropeLoop then return end
    ropeLoop = true
    CreateThread(function()
        while true do
            local s, st, r = towState()
            if not s or not r or not r.vehNet then break end
            local origin = vector3(r.origin.x, r.origin.y, r.origin.z)
            local rot = r.rot and vector3(r.rot.x, r.rot.y, r.rot.z) or nil
            local near = #(GetEntityCoords(cache.ped) - origin) < 120.0
            local veh = CUtils.Entity(r.vehNet, 0)
            local atm = CUtils.Entity(r.atmNet, 0)
            if near and veh and atm then
                if not pulling then
                    holdInWall(atm, origin, rot)
                    makeRope(veh, atm)
                    holdInWall(atm, origin, rot)
                end
                if cache.vehicle == veh and GetPedInVehicleSeat(veh, -1) == cache.ped then pullAsDriver(veh, atm, origin, rot) end
            elseif not pulling then
                dropRope()
            end
            Wait(500)
        end
        if not pulling then dropRope() end
        RopeUnloadTextures()
        ropeLoop = false
    end)
end

local function attachAtm(entity)
    if not entity or entity == 0 then return end
    local ok = CUtils.Progress(L('atm_target_atm'), 3, { dict = 'mini@repair', clip = 'fixing_a_ped', flag = 1 })
    if not ok then return end
    local c = GetEntityCoords(entity)
    local rot = GetEntityRotation(entity, 2)
    local res, err = lib.callback.await('bs_robberies:atmRopeAtm', false,
        { x = c.x, y = c.y, z = c.z, model = GetEntityModel(entity), heading = GetEntityHeading(entity),
          rx = rot.x, ry = rot.y, rz = rot.z })
    if not res and err then Notify(err, 'error') end
end

local function attachVehicle(veh)
    if not veh or veh == 0 then return end
    CUtils.Face(GetEntityCoords(veh))
    local ok = CUtils.Progress(L('atm_target_vehicle'), 2.5, { dict = 'mini@repair', clip = 'fixing_a_ped', flag = 1 })
    if not ok then return end
    local res, err = lib.callback.await('bs_robberies:atmRopeVehicle', false, VehToNet(veh))
    if not res and err then Notify(err, 'error') end
end

local function setVehicleTarget(on)
    if on == vehTargetOn or GetResourceState('ox_target') ~= 'started' then return end
    vehTargetOn = on
    if on then
        exports.ox_target:addGlobalVehicle({ {
            name = 'bsr_atm_vehicle', label = L('atm_target_vehicle'), icon = 'fa-solid fa-link', distance = 3.0,
            canInteract = function(entity)
                local s, _, r = towState()
                if not s or not r or r.vehNet or cache.vehicle then return false end
                if TOW.blockedClasses[GetVehicleClass(entity)] then return false end
                return #(GetEntityCoords(entity) - vector3(r.origin.x, r.origin.y, r.origin.z)) <= TOW.ropeLength + 6.0
            end,
            onSelect = function(data) attachVehicle(data.entity) end,
        } })
    else
        exports.ox_target:removeGlobalVehicle('bsr_atm_vehicle')
    end
end

HeistClient.atm = {
    customTarget = { tow = true, deliver = true },
    update = function(s)
        local st = towStep(s)
        local r = s.data and s.data.rope
        if st and st.available and not st.done then
            Target.Add('bsr_atm_tow', {
                models = Config.Heists.atm.atmModels, distance = 1.6,
                label = L('atm_target_atm') .. ' [' .. (st.itemLabel or '') .. ']', icon = 'fa-solid fa-link',
                canInteract = function() return not (r and r.vehNet) end,
                onSelect = function(entity) attachAtm(entity) end,
            })
            setVehicleTarget(r ~= nil and not r.vehNet)
            if r and r.vehNet then startRopeLoop() end
        else
            Target.Remove('bsr_atm_tow')
            setVehicleTarget(false)
            if not pulling then dropRope() end
        end

        local dv = stepOf(s, 'deliver')
        local b = s.data and s.data.buyer
        if dv and b and dv.available and not dv.done then
            if not buyerBlip then
                buyerBlip = AddBlipForCoord(b.x, b.y, b.z)
                SetBlipSprite(buyerBlip, 500)
                SetBlipColour(buyerBlip, 5)
                SetBlipScale(buyerBlip, 0.9)
                SetBlipRoute(buyerBlip, true)
                BeginTextCommandSetBlipName('STRING')
                AddTextComponentSubstringPlayerName(L('atm_buyer_blip'))
                EndTextCommandSetBlipName(buyerBlip)
                Notify(L('step_atm_deliver', b.label or ''), 'inform')
            end
            watchBuyer(s, dv, b)
        elseif dv and dv.done then
            removeBuyer()
        end
    end,
    stop = function()
        Target.Remove('bsr_atm_tow')
        setVehicleTarget(false)
        dropRope()
        removeBuyer()
    end,
}

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    setVehicleTarget(false)
    dropRope()
end)
