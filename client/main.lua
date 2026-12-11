TabletOpen = false
local tabletProp

local ANIM_DICT, ANIM_CLIP = 'amb@code_human_in_bus_passenger_idles@female@tablet@base', 'base'
local PROP = `prop_cs_tablet`

local function startAnim()
    lib.requestAnimDict(ANIM_DICT)
    lib.requestModel(PROP)
    local c = GetEntityCoords(cache.ped)
    tabletProp = CreateObject(PROP, c.x, c.y, c.z + 0.2, true, true, false)
    AttachEntityToEntity(tabletProp, cache.ped, GetPedBoneIndex(cache.ped, 60309), 0.03, 0.002, -0.0, 10.0, 160.0, 0.0, true, false, false, false, 2, true)
    SetModelAsNoLongerNeeded(PROP)
    TaskPlayAnim(cache.ped, ANIM_DICT, ANIM_CLIP, 3.0, 3.0, -1, 49, 0, false, false, false)
end

local function stopAnim()
    StopAnimTask(cache.ped, ANIM_DICT, ANIM_CLIP, 1.0)
    if tabletProp and DoesEntityExist(tabletProp) then DeleteEntity(tabletProp) end
    tabletProp = nil
end

function OpenTablet()
    if TabletOpen or IsPauseMenuActive() or IsEntityDead(cache.ped) then return end
    local ok, data = lib.callback.await('bs_robberies:getTabletData', false)
    if not ok then return Notify(data or L('no_tablet'), 'error') end
    TabletOpen = true
    if not cache.vehicle then startAnim() end
    SetNuiFocus(true, true)
    Editable.OnTabletToggle(true)
    SendNUIMessage({ action = 'open', data = data })
    Avatars.Sync(data)
end

function CloseTablet()
    if not TabletOpen then return end
    TabletOpen = false
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })
    Editable.OnTabletToggle(false)
    stopAnim()
    Avatars.Clear()
end

RegisterNetEvent('bs_robberies:client:openTablet', OpenTablet)

exports('openTablet', function() OpenTablet() end)

RegisterNUICallback('close', function(_, cb) cb('ok') CloseTablet() end)

RegisterNUICallback('refresh', function(_, cb)
    local ok, data = lib.callback.await('bs_robberies:getTabletData', false)
    if ok then Avatars.Sync(data) end
    cb(ok and data or false)
end)

local forwards = {
    'marketOrder', 'marketList', 'marketCancelTask', 'marketCancelListing', 'createLobby', 'invite', 'kick', 'setShare', 'leaveLobby', 'setReady',
    'startHeist', 'setProfileMode', 'getLeaderboard', 'abortHeist', 'finishHeist',
}
for _, name in ipairs(forwards) do
    RegisterNUICallback(name, function(data, cb)
        local ok, res = lib.callback.await('bs_robberies:' .. name, false, data)
        if not ok and type(res) == 'string' then Notify(res, 'error') end
        if ok and type(res) == 'table' and (res.profile or res.members) then
            Avatars.Sync(res.profile and res or { lobby = res })
        end
        cb({ ok = ok == true, data = res })
    end)
end

RegisterNetEvent('bs_robberies:client:heistStart', function()
    if TabletOpen then CloseTablet() end
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    if TabletOpen then SetNuiFocus(false, false) end
    stopAnim()
end)
