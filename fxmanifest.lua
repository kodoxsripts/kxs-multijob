fx_version 'cerulean'

game 'gta5'

name 'KodoXScripts'
description 'Multi Job System - Compatible with QBCore, QBox, ESX'
author 'KXS Scripts'
version '1.1.0'

shared_script 'config.lua'

client_script 'client.lua'

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server.lua',
}

ui_page 'html/index.html'

files {
    'html/*',
}
