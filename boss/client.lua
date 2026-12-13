local boss = 'forge-boss'
local root = 'forge-smallresources'
local adapter

local function openAdmin()
    local token = adapter.session()
    local ok, access, reason = pcall(pr_lib.callback.await, 'forge-smallresources:boss:access', 5000)
    if adapter.session() ~= token then return end
    local options = {}
    if ok and type(access) == 'table' then
        if access.zones and ForgeSmall.openBossZones then
            options[#options + 1] = {
                title = locale('safezones.manager_title'),
                icon = 'shield-halved',
                arrow = true,
                onSelect = function() ForgeSmall.openBossZones(adapter) end,
            }
        end
        if access.emitters and ForgeSmall.openBossEmitters then
            options[#options + 1] = {
                title = locale('static_emitters.title'),
                icon = 'volume-high',
                arrow = true,
                onSelect = function() ForgeSmall.openBossEmitters(adapter) end,
            }
        end
    end
    if #options == 0 then
        local responded = ok and type(access) == 'table'
        if not responded then
            print(('[forge-smallresources] Falha ao consultar acesso administrativo: %s'):format(
                tostring(ok and (reason or 'resposta inválida') or access)))
        end
        return adapter.notify(responded and 'Nenhuma ferramenta disponível com suas permissões.'
            or 'Não foi possível consultar as permissões do Small Resources.', 'error')
    end
    adapter.registerContext({ id = root, title = 'Forge Small Resources', options = options })
    adapter.showContext(root)
end

assert(pr_lib.addExports('ForgeBossContext', function(packet, publish)
    if GetInvokingResource() ~= boss or type(packet) ~= 'table' then return { error = 'no_permission' } end
    if not adapter then
        local create = pr_lib.load('@forge-boss/context_adapter', nil, true)
        if not create then return { error = 'plugin_unavailable' } end
        adapter = create(root, openAdmin)
    end
    return adapter.handle(packet, publish)
end))
