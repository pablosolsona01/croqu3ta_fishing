fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'croqu3ta_fishing'
author 'Croqu3ta'
description 'Croqu3ta Fishing · free fishing with minigame, journal, levels and market for ESX, QBCore and Qbox'
version '1.0.0'
license 'GPL-3.0'

dependencies {
    'ox_lib',
    'oxmysql',
}

shared_scripts {
    '@ox_lib/init.lua',
    'config.lua',
    'fish.lua',
    'locales/*.lua',
    'shared/init.lua',
}

client_scripts {
    'bridge/client/*.lua',
    'client/nui.lua',
    'client/fishing.lua',
    'client/world.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'bridge/server/*.lua',
    'server/db.lua',
    'server/main.lua',
}

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/style.css',
    'html/app.js',
    'html/fish.js',
    'html/fonts/*',
}
