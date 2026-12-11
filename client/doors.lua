local doors = {}

local function doorKey(heist, loc, name) return ('bsr_door:%s:%s:%s'):format(heist, loc, name) end

local doorCoords = {}

local function setDoor(key, unlocked)
    local hash = doors[key]
    if not hash then return end
    DoorSystemSetDoorState(hash, unlocked and 0 or 1, false, true)
    if not unlocked then DoorSystemSetOpenRatio(hash, 0.0, false, true) end
end

-- Doors / gates that have to be broken: always locked until a step opens them.
-- (no other script or the game itself may leave them open / open them)
CreateThread(function()
    while true do
        local sleep = 2000
        local pc = GetEntityCoords(cache.ped)
        for key, hash in pairs(doors) do
            local c = doorCoords[key]
            if c and GlobalState[key] == nil and #(pc - c) < 50.0 then
                sleep = 500
                if DoorSystemGetDoorState(hash) ~= 1 then DoorSystemSetDoorState(hash, 1, false, true) end
                if math.abs(DoorSystemGetOpenRatio(hash)) > 0.01 then DoorSystemSetOpenRatio(hash, 0.0, false, true) end
            end
        end
        Wait(sleep)
    end
end)

CreateThread(function()
    for heist, cfg in pairs(Config.Heists) do
        for loc, l in pairs(cfg.locations or {}) do
            for name, d in pairs(l.doors or {}) do
                local key = doorKey(heist, loc, name)
                local hash = joaat(('bsr_door_%s_%s_%s'):format(heist, loc, name))
                local model = type(d.model) == 'string' and joaat(d.model) or d.model
                if not IsDoorRegisteredWithSystem(hash) then
                    AddDoorToSystem(hash, model, d.coords.x, d.coords.y, d.coords.z, false, false, false)
                end
                doors[key] = hash
                doorCoords[key] = vector3(d.coords.x, d.coords.y, d.coords.z)
                setDoor(key, GlobalState[key] ~= nil)
            end
        end
    end
end)

local mapBlips = {}
CreateThread(function()
    for _, cfg in pairs(Config.Heists) do
        for _, l in pairs(cfg.locations or {}) do
            local b = l.mapBlip
            if b and b.coords then
                local blip = AddBlipForCoord(b.coords.x, b.coords.y, b.coords.z)
                SetBlipSprite(blip, b.sprite or 1)
                SetBlipColour(blip, b.color or 0)
                SetBlipScale(blip, b.scale or 0.8)
                SetBlipAsShortRange(blip, true)
                if b.coords.w then SetBlipRotation(blip, math.floor(b.coords.w)) end
                BeginTextCommandSetBlipName('STRING')
                AddTextComponentSubstringPlayerName(b.label or l.label or cfg.label)
                EndTextCommandSetBlipName(blip)
                mapBlips[#mapBlips + 1] = blip
            end
        end
    end
end)

local taken = {}
local hiddenObjs = {}
local loopRunning = false

local function findMapProp(e)
    local model = type(e.m) == 'string' and joaat(e.m) or e.m
    local c = vector3(e.x, e.y, e.z)
    local obj = GetClosestObjectOfType(c.x, c.y, c.z, 0.6, model, false, false, false)
    if obj ~= 0 and not NetworkGetEntityIsNetworked(obj) then return obj end
end

local function hideAll()
    local pc = GetEntityCoords(cache.ped)
    local near = false
    for _, list in pairs(taken) do
        for _, e in ipairs(list) do
            if #(pc - vector3(e.x, e.y, e.z)) < 80.0 then
                near = true
                local obj = findMapProp(e)
                if obj and IsEntityVisible(obj) then
                    SetEntityVisible(obj, false, false)
                    SetEntityCollision(obj, false, false)
                    hiddenObjs[obj] = true
                end
            end
        end
    end
    return near
end

local function startLoop()
    if loopRunning then return end
    loopRunning = true
    CreateThread(function()
        while next(taken) do
            local near = hideAll()
            Wait(near and 500 or 2500)
        end
        loopRunning = false
    end)
end

local function restoreList(list)
    for _, e in ipairs(list or {}) do
        local obj = findMapProp(e)
        if obj then
            SetEntityVisible(obj, true, false)
            SetEntityCollision(obj, true, true)
            hiddenObjs[obj] = nil
        end
    end
end

local function setTaken(key, list)
    if list and #list > 0 then
        taken[key] = list
        hideAll()
        startLoop()
    else
        restoreList(taken[key])
        taken[key] = nil
    end
end

AddStateBagChangeHandler(nil, 'global', function(_, key, value)
    if type(key) ~= 'string' then return end
    if key:find('bsr_door:', 1, true) == 1 then
        setDoor(key, value ~= nil)
    elseif key:find('bsr_taken:', 1, true) == 1 then
        setTaken(key, value)
    end
end)

CreateThread(function()
    Wait(1000)
    for heist, cfg in pairs(Config.Heists) do
        for loc in pairs(cfg.locations or {}) do
            local key = ('bsr_taken:%s:%s'):format(heist, loc)
            if GlobalState[key] then setTaken(key, GlobalState[key]) end
        end
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    for obj in pairs(hiddenObjs) do
        if DoesEntityExist(obj) then
            SetEntityVisible(obj, true, false)
            SetEntityCollision(obj, true, true)
        end
    end
    for _, b in ipairs(mapBlips) do RemoveBlip(b) end
    for _, hash in pairs(doors) do
        if IsDoorRegisteredWithSystem(hash) then RemoveDoorFromSystem(hash) end
    end
end)
