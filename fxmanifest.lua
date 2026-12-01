fx_version 'cerulean'
game 'gta5'
lua54 'yes'
use_experimental_fxv2_oal 'yes'
name 'vanta-smallresources'
author 'Vanta Core'
description 'Small gameplay features for Vanta Core (consumables, seatbelt, carwash, AFK kick, logs...), forked from qb-smallresources'
version '2.0.0'
repository 'https://github.com/Vanta-Core-FiveM/vanta-smallresources'

-- Lets resources that use exports['qb-smallresources'] run with this one instead.
provide 'qb-smallresources'

shared_scripts {
    '@vanta-core/shared/locale.lua',
    'locales/en.lua',
    'locales/*.lua',
    'config.lua',
}

server_scripts {
    'lib/server.lua',
    'server/*.lua',
}

-- No PolyZone needed: lib/zones.lua does the few box checks this resource uses.
client_scripts {
    'lib/client.lua',
    'lib/zones.lua',
    'client/*.lua',
}

data_file 'FIVEM_LOVES_YOU_4B38E96CC036038F' 'events.meta'
data_file 'FIVEM_LOVES_YOU_341B23A2F0E0F131' 'popgroups.ymt'

files {
    'events.meta',
    'popgroups.ymt',
    'relationships.dat',
}

dependency 'vanta-core'
