fx_version 'cerulean'
game 'gta5'
lua54 'yes'
use_fxv2_oal 'yes'

name 'bs_robberies'
author 'Brevix Scripts'
description 'BS Robberies - tablet driven heist system with lobbies, black market and progression. ESX / QBCore / Qbox.'
version '2.0.0'

shared_scripts {
    '@ox_lib/init.lua',
    'config/shared.lua',
    'config/tools.lua',
    'config/market.lua',
    'config/heists/_general.lua',
    'config/heists/store.lua',
    'config/heists/atm.lua',
    'config/heists/car_theft.lua',
    'config/heists/ifruit.lua',
    'config/heists/jewelry.lua',
    'config/heists/fleeca.lua',
    'config/heists/national.lua',
    'config/heists/container.lua',
    'shared/utils.lua',
    'shared/debug.lua',
    'editable/locale.lua',
    'editable/custom.lua',
}

client_scripts {
    'client/bridge.lua',
    'client/utils.lua',
    'client/minigames.lua',
    'client/avatars.lua',
    'client/main.lua',
    'client/theme.lua',
    'client/admin.lua',
    'client/lobby.lua',
    'client/heist.lua',
    'client/doors.lua',
    'client/market.lua',
    'client/steps.lua',
    'client/buyer.lua',
    'client/guards.lua',
    'client/heists/*.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'config/server.lua',
    'server/database.lua',
    'server/bridge.lua',
    'server/logs.lua',
    'server/security.lua',
    'server/profile.lua',
    'server/cooldowns.lua',
    'server/blackmarket.lua',
    'server/market.lua',
    'server/heists.lua',
    'server/lobby.lua',
    'server/main.lua',
    'server/admin.lua',
    'server/heists/util.lua',
    'server/heists/atm.lua',
    'server/heists/car_theft.lua',
    'server/heists/container.lua',
    'server/heists/ifruit.lua',
    'server/heists/store.lua',
}

ui_page 'web/index.html'

files {
    'web/index.html',
    'web/css/*.css',
    'web/js/*.js',
    'web/img/**/*',
}

dependencies {
    'oxmysql',
    'ox_lib',
}

-- Optional: ox_inventory, ox_target, ox_doorlock, es_extended / qb-core / qbx_core
