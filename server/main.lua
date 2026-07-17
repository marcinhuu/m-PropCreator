lib.callback.register('m-PropCreator:server:getAdminPanel', function(source)
    return Admin.GetPanel(source)
end)

lib.callback.register('m-PropCreator:server:saveProp', function(source, payload)
    return Admin.SaveProp(source, payload)
end)

lib.callback.register('m-PropCreator:server:deleteProp', function(source, propId)
    return Admin.DeleteProp(source, propId)
end)

lib.callback.register('m-PropCreator:server:browseCatalog', function(source, opts)
    return Admin.BrowseCatalog(source, opts)
end)

lib.callback.register('m-PropCreator:server:getProps', function()
    return PropData.GetAll()
end)

lib.addCommand(Config.Command, {
    help = 'Open Prop Creator (admin)',
}, function(source)
    if not Admin.IsAllowed(source) then
        Framework.Notify(source, _('error_no_permission'), 'error')
        return
    end
    TriggerClientEvent('m-PropCreator:client:openAdmin', source)
end)

MySQL.ready(function()
    Database.Init()
    PropData.Reload()
    print('^2[m-PropCreator]^7 Ready — /' .. Config.Command)
end)

AddEventHandler('playerJoining', function()
    local src = source
    SetTimeout(2500, function()
        if GetPlayerPed(src) and GetPlayerPed(src) ~= 0 then
            TriggerClientEvent('m-PropCreator:client:syncProps', src, PropData.GetAll())
        end
    end)
end)

AddEventHandler('onResourceStart', function(res)
    if res ~= GetCurrentResourceName() then return end
    SetTimeout(1000, function()
        PropData.Broadcast()
    end)
end)
