local tasks = {}
local peds = {}
local blips = {}
local loop = false
local offerOpen = false

local function snapZ(c) return CUtils.PedGroundZ(c) end

local function despawn(id)
    Target.Remove('bsr_market_' .. id)
    if peds[id] and DoesEntityExist(peds[id]) then DeleteEntity(peds[id]) end
    peds[id] = nil
end

local function spawn(t)
    local model = joaat(t.model)
    lib.requestModel(model)
    local ped = CreatePed(4, model, t.coords.x, t.coords.y, snapZ(t.coords), t.coords.w or 0.0, false, true)
    SetModelAsNoLongerNeeded(model)
    SetEntityInvincible(ped, true)
    SetBlockingOfNonTemporaryEvents(ped, true)
    SetPedCanRagdoll(ped, false)
    FreezeEntityPosition(ped, true)
    if t.scenario then TaskStartScenarioInPlace(ped, t.scenario, 0, true) end
    peds[t.id] = ped

    local isDrop = t.kind == 'dropoff'
    Target.Add('bsr_market_' .. t.id, {
        entity = ped, distance = 2.5, icon = isDrop and 'fa-solid fa-box' or 'fa-solid fa-handshake',
        label = L(isDrop and 'market_target_dropoff' or 'market_target_pickup', t.amount, t.itemLabel),
        onSelect = function()
            if isDrop then
                local ok, err = lib.callback.await('bs_robberies:marketDropoff', false, t.id)
                if not ok and err then Notify(err, 'error') end
            else
                OpenMarketOffer(t.id)
            end
        end,
    })
end

local function setBlip(t)
    if blips[t.id] then return end
    local b = AddBlipForCoord(t.coords.x, t.coords.y, t.coords.z)
    SetBlipSprite(b, t.kind == 'dropoff' and 478 or 501)
    SetBlipColour(b, t.kind == 'dropoff' and 47 or 2)
    SetBlipScale(b, 0.85)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentSubstringPlayerName(L(t.kind == 'dropoff' and 'market_blip_dropoff' or 'market_blip_pickup'))
    EndTextCommandSetBlipName(b)
    blips[t.id] = b
end

local function startLoop()
    if loop then return end
    loop = true
    CreateThread(function()
        while next(tasks) do
            local pc = GetEntityCoords(cache.ped)
            for id, t in pairs(tasks) do
                local d = #(pc - vector3(t.coords.x, t.coords.y, t.coords.z))
                if d < 120.0 and not (peds[id] and DoesEntityExist(peds[id])) then
                    spawn(t)
                elseif d > 160.0 and peds[id] then
                    despawn(id)
                end
            end
            Wait(1000)
        end
        loop = false
    end)
end

RegisterNetEvent('bs_robberies:client:marketTasks', function(list)
    local keep = {}
    for _, t in ipairs(list or {}) do
        keep[t.id] = true
        tasks[t.id] = t
        setBlip(t)
    end
    for id in pairs(tasks) do
        if not keep[id] then
            tasks[id] = nil
            despawn(id)
            if blips[id] then RemoveBlip(blips[id]) blips[id] = nil end
        end
    end
    startLoop()
end)

RegisterNUICallback('marketWaypoint', function(data, cb)
    cb('ok')
    local t = type(data) == 'table' and tasks[tonumber(data.id)]
    if t then
        SetNewWaypoint(t.coords.x, t.coords.y)
        Notify(t.place, 'inform')
    end
end)

function OpenMarketOffer(id)
    if offerOpen then return end
    local ok, offer = lib.callback.await('bs_robberies:marketOffer', false, id)
    if not ok then return Notify(offer or L('invalid_request'), 'error') end
    offerOpen = true
    SetNuiFocus(true, true)
    SendNUIMessage({ action = 'marketOffer', offer = offer, haggle = Config.Minigames.haggle })
end

RegisterNUICallback('marketPickup', function(data, cb)
    if type(data) ~= 'table' then return cb({ ok = false }) end
    local ok, res = lib.callback.await('bs_robberies:marketPickup', false, data)
    if not ok and type(res) == 'string' then Notify(res, 'error') end
    cb({ ok = ok == true, data = res })
end)

RegisterNUICallback('marketOfferClose', function(_, cb)
    cb('ok')
    offerOpen = false
    SetNuiFocus(TabletOpen == true, TabletOpen == true)
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    for id in pairs(peds) do despawn(id) end
    for _, b in pairs(blips) do RemoveBlip(b) end
    if offerOpen then SetNuiFocus(false, false) end
end)
