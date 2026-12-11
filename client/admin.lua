local adminOpen = false

RegisterNetEvent('bs_robberies:client:openAdmin', function(data)
    if type(data) ~= 'table' then return end
    if TabletOpen then CloseTablet() end
    adminOpen = true
    SetNuiFocus(true, true)
    SendNUIMessage({ action = 'admin', data = data })
end)

RegisterNUICallback('adminClose', function(_, cb)
    cb('ok')
    adminOpen = false
    SetNuiFocus(false, false)
end)

RegisterNUICallback('adminAction', function(req, cb)
    if not adminOpen or type(req) ~= 'table' then return cb({ ok = false }) end
    local ok, res = lib.callback.await('bs_robberies:admin', false, req.action, req.data)
    if not ok and type(res) == 'string' then Notify(res, 'error') end
    cb({ ok = ok == true, data = res })
end)

AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() and adminOpen then SetNuiFocus(false, false) end
end)
