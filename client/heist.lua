Session = nil
StepHandlers = StepHandlers or {}
HeistClient = HeistClient or {}

local busy = false
local blip
local escapeThread = false

local ICONS = {
    hack = 'fa-solid fa-laptop-code', thermite = 'fa-solid fa-fire', drill = 'fa-solid fa-screwdriver',
    lockpick = 'fa-solid fa-unlock', grind = 'fa-solid fa-gear', loot = 'fa-solid fa-sack-dollar',
    register = 'fa-solid fa-cash-register', smash = 'fa-solid fa-gem', spoof = 'fa-solid fa-microchip',
    deliver = 'fa-solid fa-handshake', carry = 'fa-solid fa-box', tow = 'fa-solid fa-link', keycode = 'fa-solid fa-keyboard',
}

local function hook() return Session and HeistClient[Session.heist] or {} end

local function pushHud()
    if not Session then
        SendNUIMessage({ action = 'hud', session = false })
        return
    end
    local steps = {}
    for i, st in ipairs(Session.steps) do
        steps[i] = { label = st.label, done = st.done, available = st.available, optional = st.optional }
    end
    SendNUIMessage({ action = 'hud', session = {
        label = Session.label, location = Session.locationLabel, phase = Session.phase, steps = steps,
        escapeLabel = L('step_escape'),
    } })
end

local function refreshTargets()
    Target.Clear('bsr_step_')
    if not Session then return end
    local custom = hook().customTarget or {}
    for _, st in ipairs(Session.steps) do
        if st.available and not st.done and st.type ~= 'eliminate' and not custom[st.type] and (st.coords or st.netId) then
            Target.Add('bsr_step_' .. st.idx, {
                coords = st.coords, netId = st.netId, prop = st.prop, propRadius = st.propRadius, radius = 1.0,
                distance = st.netId and 3.0 or 1.8,
                label = st.label .. (st.itemLabel and (' [' .. st.itemLabel .. ']') or ''),
                icon = ICONS[st.type],
                onSelect = function(entity, hit) LastTargetHit = hit; RunStep(st.idx, entity) end,
            })
        end
    end
end

local function setBlip(coords, sprite, label)
    if blip then RemoveBlip(blip) blip = nil end
    if not coords then return end
    blip = AddBlipForCoord(coords.x, coords.y, coords.z)
    SetBlipSprite(blip, sprite or 586)
    SetBlipColour(blip, 1)
    SetBlipScale(blip, 0.9)
    SetBlipRoute(blip, true)
    SetBlipRouteColour(blip, 1)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentSubstringPlayerName(label or 'Heist')
    EndTextCommandSetBlipName(blip)
end
HeistSetBlip = setBlip
-- toggles the route of the location blip (e.g. when you have to go to the buyer already)
HeistSetBlipRoute = function(on)
    if blip and DoesBlipExist(blip) then SetBlipRoute(blip, on == true) end
end

local function startEscape()
    if escapeThread then return end
    escapeThread = true
    CreateThread(function()
        local sent = false
        while Session and Session.phase == 'escape' do
            if Session.origin and not sent and #(GetEntityCoords(cache.ped) - Session.origin) > Session.escapeDistance then
                sent = true
                lib.callback.await('bs_robberies:escape', false, Session.id)
                Wait(3000)
                sent = false
            end
            Wait(1000)
        end
        escapeThread = false
    end)
end

function RunStep(idx, entity)
    if busy or not Session then return end
    local st = Session.steps[idx]
    if not st or st.done or not st.available then return end
    local handler = StepHandlers[st.type]
    if not handler then return Notify('No handler for this step: ' .. st.type, 'error') end

    busy = true
    local extra
    if handler.pre then
        extra = handler.pre(st, entity)
        if extra == false then busy = false return end
        if extra == true then extra = nil end
    end

    local sessionId = Session.id
    local ok, res = lib.callback.await('bs_robberies:beginStep', false, sessionId, idx, extra)
    if not ok then
        Notify(res or L('step_failed'), 'error')
        busy = false
        return
    end

    local success, out = false, nil
    local okRun, err = pcall(function() success, out = handler.run(st, res or {}, entity) end)
    if not okRun then print('[bs_robberies] step error: ' .. tostring(err)) success = false end
    if not cache.vehicle then ClearPedTasks(cache.ped) end

    if Session and Session.id == sessionId then
        lib.callback.await('bs_robberies:finishStep', false, sessionId, idx, success == true, out)
    end
    busy = false
end

local function apply(payload)
    Session = payload
    refreshTargets()
    pushHud()
    if Session.phase == 'escape' then startEscape() end
end

RegisterNetEvent('bs_robberies:client:heistStart', function(payload)
    if Session then
        local h = hook()
        if h.stop then h.stop(Session) end
    end
    apply(payload)
    setBlip(payload.origin, 586, payload.label)
    local h = hook()
    if h.start then h.start(Session) end
    if h.update then h.update(Session) end
end)

RegisterNetEvent('bs_robberies:client:heistUpdate', function(payload)
    if not Session or Session.id ~= payload.id then return end
    apply(payload)
    if TabletOpen then SendNUIMessage({ action = 'refreshTablet' }) end
    local h = hook()
    if h.update then h.update(Session) end
end)

RegisterNetEvent('bs_robberies:client:heistEnd', function(result)
    local h = hook()
    if Session and h.stop then h.stop(Session) end
    Session = nil
    busy = false
    Target.Clear('bsr_')
    setBlip(nil)
    pushHud()
    if not (type(result) == 'table' and result.silent) then
        SendNUIMessage({ action = 'summary', result = result })
    end
end)

RegisterNetEvent('bs_robberies:client:policeAlert', function(a)
    local c = a.coords
    local label = a.kind == 'tracker' and L('police_tracker') or L('police_alert', a.label)
    Notify(label, 'warning')
    PlaySoundFrontend(-1, 'Lose_1st', 'GTAO_FM_Events_Soundset', false)
    local b = AddBlipForCoord(c.x, c.y, c.z)
    SetBlipSprite(b, a.kind == 'tracker' and 225 or 161)
    SetBlipColour(b, 1)
    SetBlipScale(b, a.kind == 'tracker' and 0.9 or 1.4)
    SetBlipFlashes(b, true)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentSubstringPlayerName(label)
    EndTextCommandSetBlipName(b)
    SetTimeout(a.kind == 'tracker' and 15000 or 90000, function() RemoveBlip(b) end)
end)

local vaultThreads = {}
local vaultOpenObjs = {}
local function applyVault(key, v)
    if not v then return end
    if vaultThreads[key] then return end
    vaultThreads[key] = true
    CreateThread(function()
        local c = vector3(v.coords.x, v.coords.y, v.coords.z)
        local opened, original, animated = false, nil, false
        local function delta(a, b) return ((b - a + 540.0) % 360.0) - 180.0 end
        while GlobalState[key] do
            local d = #(GetEntityCoords(cache.ped) - c)
            if d < 60.0 then
                local obj = GetClosestObjectOfType(c.x, c.y, c.z, 2.5, v.model, false, false, false)
                if obj ~= 0 and not opened then
                    original = original or (v.closed and (v.closed % 360.0)) or GetEntityHeading(obj)
                    FreezeEntityPosition(obj, true)
                    if not animated and (v.duration or 0) > 0 then
                        animated = true
                        local from = GetEntityHeading(obj)
                        local diff = delta(from, v.open + 0.0)
                        local start, dur = GetGameTimer(), v.duration * 1000
                        PlaySoundFromCoord(-1, 'vault_unlock', c.x, c.y, c.z, 'dlc_heist_fleeca_bank_door_sounds', false, 0, false)
                        while GetGameTimer() - start < dur and DoesEntityExist(obj) do
                            local t = (GetGameTimer() - start) / dur
                            t = t < 0.5 and 2 * t * t or 1 - (-2 * t + 2) ^ 2 / 2
                            SetEntityHeading(obj, from + diff * t)
                            Wait(0)
                        end
                    end
                    if DoesEntityExist(obj) then SetEntityHeading(obj, v.open + 0.0) end
                    vaultOpenObjs[key] = { obj = obj, original = original }
                    opened = true
                end
            else
                opened = false
            end
            Wait(2500)
        end
        local obj = GetClosestObjectOfType(c.x, c.y, c.z, 2.5, v.model, false, false, false)
        if obj ~= 0 and original then SetEntityHeading(obj, original) end
        vaultOpenObjs[key] = nil
        vaultThreads[key] = nil
    end)
end

-- Vault / safe doors: frozen at the closed angle until the heist opens them
CreateThread(function()
    local vaults = {}
    for id, cfg in pairs(Config.Heists) do
        for loc, l in pairs(cfg.locations or {}) do
            local v = l.vaultDoor
            if v and v.closed then
                vaults[#vaults + 1] = { key = ('bsr_vault:%s:%s'):format(id, loc), model = v.model,
                    coords = vector3(v.coords.x, v.coords.y, v.coords.z), closed = v.closed % 360.0 }
            end
        end
    end
    if #vaults == 0 then return end
    while true do
        local sleep = 2500
        local pc = GetEntityCoords(cache.ped)
        for _, v in ipairs(vaults) do
            if not GlobalState[v.key] and not vaultThreads[v.key] and #(pc - v.coords) < 60.0 then
                sleep = 1000
                local model = type(v.model) == 'string' and joaat(v.model) or v.model
                local obj = GetClosestObjectOfType(v.coords.x, v.coords.y, v.coords.z, 2.5, model, false, false, false)
                if obj ~= 0 then
                    FreezeEntityPosition(obj, true)
                    local diff = ((v.closed - GetEntityHeading(obj) + 540.0) % 360.0) - 180.0
                    if math.abs(diff) > 0.5 then SetEntityHeading(obj, v.closed) end
                end
            end
        end
        Wait(sleep)
    end
end)

AddStateBagChangeHandler(nil, 'global', function(_, key, value)
    if type(key) == 'string' and key:find('bsr_vault:', 1, true) == 1 and value then
        applyVault(key, value)
    end
end)

CreateThread(function()
    for id, cfg in pairs(Config.Heists) do
        for loc in pairs(cfg.locations or {}) do
            local key = ('bsr_vault:%s:%s'):format(id, loc)
            if GlobalState[key] then applyVault(key, GlobalState[key]) end
        end
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    for _, v in pairs(vaultOpenObjs) do
        if v.obj and DoesEntityExist(v.obj) and v.original then SetEntityHeading(v.obj, v.original) end
    end
    if Session then
        local h = hook()
        if h.stop then pcall(h.stop, Session) end
    end
    if blip then RemoveBlip(blip) end
end)
