fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'KT-SCRIPTS'
author 'Fabi'
description ''
version '1.0.0'

dependencies {
    'oxmysql',
    'ox_lib'
}

shared_scripts {
    '@ox_lib/init.lua',
    'config.lua',
    'locales/*.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/bridge.lua',
    'server/db.lua',
    'server/main.lua',
    'server/guard.lua'
}

client_scripts {
    'client/bridge.lua',
    'client/radial.lua',
    'client/main.lua',
    'client/guard.lua',
    'client/dispatch.lua'
}
