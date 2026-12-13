if not ForgeSmall.isEnabled('staticEmitters') then return end

local config = pr_lib.load('static_emitters.config')
if not config.enabled then return end

local root = 'forge-smallresources:staticEmitters'
local gameBuild = GetGameBuildNumber()
local groups, catalog
local markerLoops = {}

local function canManage()
    local ok, allowed = pcall(pr_lib.callback.await, 'forge-smallresources:server:isStaticEmitterAdmin', false)
    return ok and allowed == true
end

local function loadCatalog()
    if catalog then return end
    groups, catalog = {}, {}
    for build, buildGroups in pairs(config.gameBuild) do
        if gameBuild >= build then
            for name, settings in pairs(buildGroups) do
                if not catalog[name] or build > catalog[name].build then
                    catalog[name] = { build = build, settings = settings }
                end
            end
        end
    end

    for name, group in pairs(catalog) do
        group.title = name:gsub('%f[%a].', string.upper)
        group.emitters = {}
        for emitter, settings in pairs(group.settings.emitters) do
            local disabled = group.settings.disable or settings.disable
            SetStaticEmitterEnabled(emitter, not disabled)
            group.emitters[#group.emitters + 1] = {
                name = emitter, position = settings.position, disabled = disabled,
            }
        end
        table.sort(group.emitters, function(a, b) return a.name < b.name end)
        groups[#groups + 1] = name
    end
    table.sort(groups)
end

local function describe(emitter)
    local pos = emitter.position
    local coords = ('%.2f, %.2f, %.2f'):format(pos.x, pos.y, pos.z)
    return ('%s | %s'):format(locale(emitter.disabled and 'static_emitters.disabled' or 'static_emitters.enabled'), coords)
end

local function goToEmitter(emitter, ui)
    local session = ui and ui.session()
    if not canManage() then
        local message = 'Você não tem permissão para acessar os emissores.'
        if ui then ui.notify(message, 'error') else ForgeSmall.notify(message, 'error') end
        return
    end
    if ui and ui.session() ~= session then return end
    local pos = emitter.position
    if config.menu.copyToClipboard then pr_lib.setClipboard(('%.2f, %.2f, %.2f'):format(pos.x, pos.y, pos.z)) end
    SetEntityCoords(pr_lib.cache.ped, pos.x, pos.y, pos.z, true, false, false, false)
end

local function showMarkers(getOpenMenu)
    if markerLoops[getOpenMenu] then return end
    markerLoops[getOpenMenu] = true
    CreateThread(function()
        while true do
            local menu = getOpenMenu()
            if type(menu) ~= 'string' or (menu ~= root and menu:sub(1, #root + 1) ~= root .. ':') then break end
            local coords = GetEntityCoords(pr_lib.cache.ped)
            for _, group in pairs(catalog) do
                for _, emitter in ipairs(group.emitters) do
                    local pos = emitter.position
                    if #(coords - pos) < 200.0 then
                        local r, g = emitter.disabled and 255 or 50, emitter.disabled and 50 or 255
                        DrawMarker(28, pos.x, pos.y, pos.z, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0, 1.0, 1.0, r, g, 50, 100, false, false, 0, true, false, false, false)
                        pr_lib.drawtext.draw3d({ coords = pos, text = emitter.name })
                    end
                end
            end
            Wait(0)
        end
        markerLoops[getOpenMenu] = nil
    end)
end

local function registerNativeMenus()
    local options = {}
    for _, name in ipairs(groups) do
        local group = catalog[name]
        local submenu = root .. ':' .. name
        local emitters = {}
        options[#options + 1] = { label = group.title, description = locale('static_emitters.game_build', group.build), icon = 'folder' }
        for index, emitter in ipairs(group.emitters) do
            emitters[index] = { label = emitter.name, description = describe(emitter), icon = emitter.disabled and 'toggle-off' or 'toggle-on' }
        end
        pr_lib.registerMenu({ id = submenu, title = group.title, position = 'top-right', menu = root,
            options = emitters, onClose = function() pr_lib.showMenu(root) end,
        }, function(selected)
            local emitter = group.emitters[selected]
            if emitter then goToEmitter(emitter) end
        end)
    end
    pr_lib.registerMenu({ id = root, title = locale('static_emitters.title'), position = 'top-right', options = options }, function(selected)
        if groups[selected] then pr_lib.showMenu(root .. ':' .. groups[selected], 1) end
    end)
end

local nativeRegistered = false
RegisterNetEvent('forge-smallresources:staticEmitters:openManager', function()
    if source ~= 65535 or not canManage() then return end
    loadCatalog()
    if not nativeRegistered then
        registerNativeMenus()
        nativeRegistered = true
    end
    pr_lib.showMenu(root, 1)
    showMarkers(pr_lib.getOpenMenu)
end)

function ForgeSmall.openBossEmitters(ui)
    local session = ui.session()
    if not canManage() then return ui.notify('Você não tem permissão para acessar os emissores.', 'error') end
    if ui.session() ~= session then return end
    loadCatalog()
    local options = {}
    for _, name in ipairs(groups) do
        local group = catalog[name]
        local submenu = root .. ':' .. name
        local emitters = {}
        options[#options + 1] = { title = group.title, description = locale('static_emitters.game_build', group.build), icon = 'folder', menu = submenu }
        for _, emitter in ipairs(group.emitters) do
            emitters[#emitters + 1] = {
                title = emitter.name, description = describe(emitter) .. ' · Ir até o local',
                icon = emitter.disabled and 'toggle-off' or 'toggle-on',
                onSelect = function()
                    goToEmitter(emitter, ui)
                    if ui.session() == session then
                        ui.showContext(submenu)
                        showMarkers(ui.getOpenContextMenu)
                    end
                end,
            }
        end
        ui.registerContext({ id = submenu, menu = root, title = group.title, options = emitters })
    end
    ui.registerContext({ id = root, menu = 'forge-smallresources', title = locale('static_emitters.title'), options = options })
    ui.showContext(root)
    showMarkers(ui.getOpenContextMenu)
end

CreateThread(function()
    while not NetworkIsSessionStarted() do Wait(500) end
    if canManage() then loadCatalog() end
end)
