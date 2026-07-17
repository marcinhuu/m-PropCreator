fx_version 'cerulean'
game 'gta5'

author 'marcinhu'
description 'Prop Creator - admin raycast placement with map editor'
version '1.0'

lua54 'yes'

shared_scripts {
    '@ox_lib/init.lua',
    'config.lua',
    'locales/Locale.lua',
    'bridge/init.lua',
    'shared/utils.lua',
}

client_scripts {
    'bridge/framework/qbcore/client.lua',
    'bridge/framework/esx/client.lua',
    'client/placement.lua',
    'client/props.lua',
    'client/nui.lua',
    'client/admin.lua',
    'client/main.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'bridge/framework/qbcore/server.lua',
    'bridge/framework/esx/server.lua',
    'server/database.lua',
    'server/props.lua',
    'server/catalog.lua',
    'server/webhooks.lua',
    'server/admin.lua',
    'server/main.lua',
}

ui_page 'nui/index.html'

files {
    'nui/index.html',
    'nui/style.css',
    'nui/app.js',
    'nui/gta_map.jpg',
    'locales/*.lua',
}
