local resource = GetCurrentResourceName()
local boss = 'forge-boss'
local connected = false

pr_lib.callback.register('forge-smallresources:boss:access', function(source)
    source = tonumber(source)
    if not source or source < 1 then return { zones = false, emitters = false } end
    local zones = ForgeSmall.canManageZones ~= nil and ForgeSmall.canManageZones(source)
    local emitters = ForgeSmall.canManageEmitters ~= nil and ForgeSmall.canManageEmitters(source)
    return { zones = zones, emitters = emitters }
end)

local function register()
    if connected or GetResourceState(boss) ~= 'started' or GetResourceState(resource) ~= 'started' then return end
    local requiredPerms = {}
    if ForgeSmall.canManageZones then
        local config = ForgeSmall.SafezoneConfig
        requiredPerms[#requiredPerms + 1] = config.permission or 'group.admin'
        requiredPerms[#requiredPerms + 1] = 'command.' .. (config.command or 'forgezones')
    end
    if ForgeSmall.canManageEmitters then
        requiredPerms[#requiredPerms + 1] = ForgeSmallConfig.staticEmittersAce or 'admin'
    end
    if #requiredPerms == 0 then return end

    local ok, accepted, reason = pcall(function()
        return exports[boss]:RegisterPlugin({
            id = resource,
            label = 'Forge Small Resources',
            icon = 'bi-tools',
            category = 'servidor',
            categoryLabel = 'Servidor',
            description = 'Gerencie zonas seguras e de risco e consulte os emissores de áudio do mapa.',
            requiredPerms = requiredPerms,
            context = { handler = 'ForgeBossContext' },
        })
    end)
    connected = ok and accepted == true
    if not connected then
        print(('[%s] Plugin do Forge Boss indisponível: %s'):format(resource, tostring(reason or accepted)))
    end
end

AddEventHandler('forge-boss:server:pluginsReady', register)
AddEventHandler('onServerResourceStart', function(name)
    if name == resource or name == boss then register() end
end)
AddEventHandler('onResourceStop', function(name)
    if name == boss then connected = false end
end)
