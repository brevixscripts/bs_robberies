CurrentLobby = nil

RegisterNetEvent('bs_robberies:client:lobby', function(lobby)
    CurrentLobby = lobby
    SendNUIMessage({ action = 'lobby', lobby = lobby, me = cache.serverId })
    if TabletOpen and lobby then Avatars.Sync({ lobby = lobby }) end
end)

RegisterNetEvent('bs_robberies:client:invite', function(inv)
    if type(inv) ~= 'table' then return end
    CreateThread(function()
        local res = lib.alertDialog({
            header = L('invite_header'),
            content = L('invite_body', inv.leader, inv.heist),
            centered = true,
            cancel = true,
            labels = { confirm = L('accept'), cancel = L('decline') },
        })
        local ok, err = lib.callback.await('bs_robberies:respondInvite', false, { lobbyId = inv.lobbyId, accept = res == 'confirm' })
        if not ok and err then Notify(err, 'error') end
    end)
end)
