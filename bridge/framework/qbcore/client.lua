if Config.Framework ~= 'qbcore' then return end

Framework = Framework or {}

local function normalizeNotifyType(ntype)
    if ntype == 'inform' then return 'info' end
    if ntype == 'info' or ntype == 'success' or ntype == 'warning' or ntype == 'error' then
        return ntype
    end
    return 'info'
end

function Framework.Notify(message, ntype, duration)
    exports.ox_lib:notify({
        title = 'Prop Creator',
        description = message,
        type = normalizeNotifyType(ntype),
        duration = duration or 5000,
        icon = 'cube',
    })
end
