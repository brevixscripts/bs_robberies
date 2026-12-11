CUtils = {}

function CUtils.Face(coords)
    if not coords then return end
    TaskTurnPedToFaceCoord(cache.ped, coords.x, coords.y, coords.z, 800)
    Wait(800)
end

function CUtils.Entity(netId, timeout)
    if not netId then return nil end
    local t = GetGameTimer() + (timeout or 3000)
    repeat
        if NetworkDoesNetworkIdExist(netId) then
            local e = NetworkGetEntityFromNetworkId(netId)
            if e ~= 0 and DoesEntityExist(e) then return e end
        end
        if GetGameTimer() >= t then break end
        Wait(50)
    until false
    return nil
end

function CUtils.Control(entity, timeout)
    if not entity or not DoesEntityExist(entity) then return false end
    local t = GetGameTimer() + (timeout or 2000)
    NetworkRequestControlOfEntity(entity)
    while not NetworkHasControlOfEntity(entity) and GetGameTimer() < t do
        NetworkRequestControlOfEntity(entity)
        Wait(25)
    end
    return NetworkHasControlOfEntity(entity)
end

function CUtils.WithAnim(dict, clip, fn, flag)
    lib.requestAnimDict(dict)
    TaskPlayAnim(cache.ped, dict, clip, 3.0, 3.0, -1, flag or 1, 0, false, false, false)
    local res = fn()
    StopAnimTask(cache.ped, dict, clip, 1.0)
    RemoveAnimDict(dict)
    return res
end

function CUtils.Progress(label, seconds, anim, prop, canCancel)
    return lib.progressBar({
        duration = math.floor((seconds or 5) * 1000),
        label = label,
        useWhileDead = false,
        canCancel = canCancel ~= false,
        disable = { move = true, car = true, combat = true },
        anim = anim,
        prop = prop,
    })
end

function CUtils.Ptfx(asset, name, coords, scale, duration)
    lib.requestNamedPtfxAsset(asset)
    UseParticleFxAssetNextCall(asset)
    local fx = StartParticleFxLoopedAtCoord(name, coords.x, coords.y, coords.z, 0.0, 0.0, 0.0, scale or 1.0, false, false, false, false)
    if duration then
        SetTimeout(duration, function() StopParticleFxLooped(fx, false) RemoveNamedPtfxAsset(asset) end)
    end
    return fx
end

function CUtils.LocalPed(model, c, scenario)
    lib.requestModel(model)
    local ped = CreatePed(4, model, c.x, c.y, c.z - 1.0, c.w or 0.0, false, true)
    SetModelAsNoLongerNeeded(model)
    SetEntityInvincible(ped, true)
    SetBlockingOfNonTemporaryEvents(ped, true)
    FreezeEntityPosition(ped, true)
    if scenario then TaskStartScenarioInPlace(ped, scenario, 0, true) end
    return ped
end

function CUtils.VehicleDropoff(coords, radius, getVehicle, isActive, onDeliver)
    CreateThread(function()
        local shown = false
        while isActive() do
            local veh = getVehicle()
            local sleep = 1000
            if veh and cache.vehicle == veh then
                local d = #(GetEntityCoords(veh) - vector3(coords.x, coords.y, coords.z))
                if d < 40.0 then sleep = 0 end
                if d <= radius then
                    if not shown then lib.showTextUI(L('deliver_vehicle'), { icon = 'fa-solid fa-flag-checkered' }) shown = true end
                    if IsControlJustReleased(0, 38) then
                        lib.hideTextUI(); shown = false
                        onDeliver()
                        Wait(1000)
                    end
                elseif shown then lib.hideTextUI(); shown = false end
            elseif shown then lib.hideTextUI(); shown = false end
            Wait(sleep)
        end
        if shown then lib.hideTextUI() end
    end)
end

function CUtils.PedGroundZ(c)
    RequestCollisionAtCoord(c.x, c.y, c.z)
    local t = GetGameTimer() + 1500
    while not HasCollisionLoadedAroundEntity(cache.ped) and GetGameTimer() < t do Wait(0) end
    local found, gz = GetGroundZFor_3dCoord(c.x, c.y, c.z + 0.5, false)
    if found and c.z - gz <= 2.5 and gz - c.z <= 0.6 then return gz end
    return c.z
end
