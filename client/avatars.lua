Avatars = {}

local shots = {}
local sentUrl = {}

local function release(id)
    local h = shots[id]
    if h then
        if IsPedheadshotValid(h) then UnregisterPedheadshot(h) end
        shots[id] = nil
        sentUrl[id] = nil
    end
end

local function waitShot(handle)
    local timeout = GetGameTimer() + 3000
    while not IsPedheadshotReady(handle) or not IsPedheadshotValid(handle) do
        if GetGameTimer() > timeout then return false end
        Wait(0)
    end
    return true
end

local function pedFor(id)
    if id == cache.serverId then return cache.ped end
    local player = GetPlayerFromServerId(id)
    if player == -1 then return nil end
    local ped = GetPlayerPed(player)
    return (ped ~= 0 and DoesEntityExist(ped)) and ped or nil
end

local function capture(id)
    local ped = pedFor(id)
    if not ped then return end
    local h = shots[id]
    if h and IsPedheadshotValid(h) and sentUrl[id] then
        SendNUIMessage({ action = 'avatar', id = tostring(id), url = sentUrl[id] })
        return
    end

    release(id)
    local handle = RegisterPedheadshotTransparent(ped)
    if not waitShot(handle) then
        if IsPedheadshotValid(handle) then UnregisterPedheadshot(handle) end
        handle = RegisterPedheadshot(ped)
        if not waitShot(handle) then
            if IsPedheadshotValid(handle) then UnregisterPedheadshot(handle) end
            return
        end
    end
    shots[id] = handle
    local txd = GetPedheadshotTxdString(handle)
    sentUrl[id] = ('https://nui-img/%s/%s?v=%d'):format(txd, txd, GetGameTimer())
    SendNUIMessage({ action = 'avatar', id = tostring(id), url = sentUrl[id] })
end

function Avatars.Sync(data)
    if type(data) ~= 'table' then return end
    local want = {}
    if data.profile then
        if not data.profile.anonymous then want[cache.serverId] = true else release(cache.serverId) end
    end
    local lists = {}
    if type(data.lobby) == 'table' and data.lobby.members then lists[#lists + 1] = data.lobby.members end
    if type(data.session) == 'table' and data.session.crew then lists[#lists + 1] = data.session.crew end
    for _, list in ipairs(lists) do
        for _, m in ipairs(list) do
            if m.id then
                if m.anonymous then release(m.id) else want[m.id] = true end
            end
        end
    end
    CreateThread(function()
        for id in pairs(want) do capture(id) end
    end)
end

function Avatars.Clear()
    for id in pairs(shots) do release(id) end
end

AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() then Avatars.Clear() end
end)
