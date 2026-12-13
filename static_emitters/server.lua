if not ForgeSmall.isEnabled('staticEmitters') then return end

local config = pr_lib.load('static_emitters.config')
if not config.enabled then return end

local permission = ForgeSmallConfig.staticEmittersAce or 'admin'
local function canManage(source)
    return source > 0 and (IsPlayerAceAllowed(source, permission)
        or pr_lib.ace.isPlayerAceAllowed(source, permission))
end

ForgeSmall.canManageEmitters = canManage
pr_lib.callback.register('forge-smallresources:server:isStaticEmitterAdmin', canManage)

pr_lib.addCommand('staticemitters', {
    help = 'Abrir o diagnóstico dos emissores de áudio',
    restricted = true,
    ace = permission,
    canAccess = canManage,
    suggestionAccess = canManage,
}, function(source)
    if not canManage(source) then return end
    TriggerClientEvent('forge-smallresources:staticEmitters:openManager', source)
end)
