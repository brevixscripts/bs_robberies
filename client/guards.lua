local GROUP = `BSR_HEIST_GUARDS`
local groupReady = false
local configured = {}
local blips = {}
local BL = Config.GuardBlips or {}

local function dropBlip(net)
    if blips[net] then RemoveBlip(blips[net]) blips[net] = nil end
end

local function syncBlip(net, ped)
    if not BL.Enabled then return end
    if not ped or IsEntityDead(ped) then return dropBlip(net) end
    if blips[net] and DoesBlipExist(blips[net]) and GetBlipInfoIdEntityIndex(blips[net]) == ped then return end
    dropBlip(net)
    local b = AddBlipForEntity(ped)
    SetBlipSprite(b, BL.Sprite or 270)
    SetBlipColour(b, BL.Color or 1)
    SetBlipScale(b, BL.Scale or 0.75)
    SetBlipAsShortRange(b, false)
    ShowHeadingIndicatorOnBlip(b, true)
    SetBlipCategory(b, 7)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentSubstringPlayerName(BL.Label or 'Enemy')
    EndTextCommandSetBlipName(b)
    blips[net] = b
end

local function ensureGroup()
    if groupReady then return end
    AddRelationshipGroup('BSR_HEIST_GUARDS')
    SetRelationshipBetweenGroups(5, GROUP, `PLAYER`)
    SetRelationshipBetweenGroups(5, `PLAYER`, GROUP)
    SetRelationshipBetweenGroups(0, GROUP, GROUP)
    groupReady = true
end

local function unstick(ped)
    local p = GetEntityCoords(ped)
    local ok, safe = GetSafeCoordForPed(p.x, p.y, p.z, true, 16)
    if not ok then ok, safe = GetSafeCoordForPed(p.x, p.y, p.z + 1.0, false, 16) end
    if ok and #(safe - p) > 0.6 then
        SetEntityCoordsNoOffset(ped, safe.x, safe.y, safe.z, false, false, false)
    end
end

local function makeVisible(ped)
    if not IsEntityVisible(ped) then SetEntityVisible(ped, true, false) end
    ResetEntityAlpha(ped)
end

local function configure(ped, cfg)
    unstick(ped)
    makeVisible(ped)
    SetEntityCollision(ped, true, true)
    SetPedRelationshipGroupHash(ped, GROUP)
    SetCanAttackFriendly(ped, false, false)
    SetPedCanBeTargetted(ped, true)
    SetPedMaxHealth(ped, cfg.health or 200)
    SetEntityHealth(ped, cfg.health or 200)
    SetPedAccuracy(ped, cfg.accuracy or 35)
    SetPedCombatAttributes(ped, 46, true)
    SetPedCombatAttributes(ped, 5, true)
    SetPedCombatAbility(ped, 2)
    SetPedCombatRange(ped, 2)
    SetPedCombatMovement(ped, 2)
    SetPedFleeAttributes(ped, 0, false)
    SetPedDropsWeaponsWhenDead(ped, false)
    SetPedKeepTask(ped, true)
    TaskCombatHatedTargetsAroundPed(ped, 150.0, 0)
end

CreateThread(function()
    while true do
        local nets = Session and Session.data and Session.data.guards
        if nets and #nets > 0 then
            ensureGroup()
            local live = {}
            for _, net in ipairs(nets) do
                live[net] = true
                local alive
                if NetworkDoesNetworkIdExist(net) then
                    local ped = NetworkGetEntityFromNetworkId(net)
                    if ped ~= 0 and DoesEntityExist(ped) and not IsEntityDead(ped) then
                        alive = ped
                        makeVisible(ped)
                        if NetworkGetEntityOwner(ped) == PlayerId() then
                            if configured[net] ~= ped then
                                configure(ped, Entity(ped).state.bsrGuard or {})
                                configured[net] = ped
                            end
                        else
                            configured[net] = nil
                        end
                    end
                end
                if alive then syncBlip(net, alive) else dropBlip(net) end
            end
            for net in pairs(blips) do if not live[net] then dropBlip(net) end end
            Wait(1000)
        else
            if next(configured) then configured = {} end
            for net in pairs(blips) do dropBlip(net) end
            Wait(3000)
        end
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    for net in pairs(blips) do dropBlip(net) end
end)
