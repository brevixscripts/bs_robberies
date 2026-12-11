local pending

function Minigame(kind, cfg)
    if pending or not Config.Minigames[kind] then return false end
    pending = promise.new()
    SetNuiFocus(true, true)
    SendNUIMessage({ action = 'minigame', kind = kind, config = Utils.Merge(Config.Minigames[kind], cfg) })
    local result = Citizen.Await(pending)
    pending = nil
    SetNuiFocus(TabletOpen == true, TabletOpen == true)
    return result == true
end

RegisterNUICallback('minigameResult', function(data, cb)
    cb('ok')
    if pending then pending:resolve(data and data.success == true) end
end)

exports('Minigame', Minigame)

if Config.Debug then
    RegisterCommand('bsr_minigame', function(_, args)
        local ok = Minigame(args[1] or 'numbers')
        print('minigame result', ok)
    end, false)
end
