fx_version 'cerulean'
game 'gta5'

name 'appearance'
description 'NYRA-I appearance'
version '1.0.0'

dependencies {
    'gangclothing',
    'ox_lib',
    'oxmysql',
}

shared_scripts {
    '@ox_lib/init.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/validate.lua',
    'server/main.lua',
}

client_scripts {
    '@core/client/init.lua',
    'game/util.lua',
    'game/customization.lua',
    'game/nui.lua',
    'client/main.lua',
}

files {
    'config/*.lua',
    'game/constants.lua',
    'data/*.lua',
}

lua54 'yes'
use_experimental_fxv2_oal 'yes'
