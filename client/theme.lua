---@diagnostic disable: undefined-global

Theme = Theme or {
    current = GetResourceKvpString('bs_robberies:theme') or (Config and Config.DefaultTheme) or 'dark',
}

local function valid(theme) return theme == 'light' and 'light' or 'dark' end

function Theme.Apply(theme)
    theme = valid(theme)
    Theme.current = theme
    SetResourceKvp('bs_robberies:theme', theme)
    SendNUIMessage({ action = 'theme', theme = theme })
end

RegisterNUICallback('setTheme', function(data, cb)
    cb('ok')
    Theme.Apply(data and data.theme)
end)

CreateThread(function()
    Wait(2000)
    SendNUIMessage({ action = 'theme', theme = Theme.current })
end)
