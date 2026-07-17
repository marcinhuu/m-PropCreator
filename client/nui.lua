NUI = NUI or {}

local function getResource()
    return GetCurrentResourceName()
end

RegisterNUICallback('close', function(_, cb)
    ClosePropAdmin()
    cb({ ok = true })
end)

RegisterNUICallback('nuiCallback', function(data, cb)
    local name = data and data.name
    local payload = data and data.payload
    if not name then
        cb({ ok = false, error = 'Missing callback name' })
        return
    end
    local result = lib.callback.await('m-PropCreator:server:' .. name, false, payload)
    cb(result or { ok = false })
end)

RegisterNUICallback('startPlacement', function(data, cb)
    local model = data and data.model
    if not model or model == '' then
        cb({ ok = false, error = _('error_model_missing') })
        return
    end

    SendNUIMessage({ action = 'adminPlacementUi', data = { visible = false } })
    SetNuiFocus(false, false)

    local result = PropPlacement.RunRaycast({
        prop = model,
        heading = data and data.heading,
        confirmLabel = _('textui_place'),
    })

    if PropAdmin and PropAdmin.IsOpen and PropAdmin.IsOpen() then
        SendNUIMessage({ action = 'adminPlacementUi', data = { visible = true } })
        SetNuiFocus(true, true)
    end

    cb(result or { ok = false, error = _('error_placement_cancelled') })
end)

RegisterNUICallback('teleportToProp', function(data, cb)
    local x = tonumber(data and data.x)
    local y = tonumber(data and data.y)
    local z = tonumber(data and data.z)
    if not x or not y or not z then
        cb({ ok = false, error = _('error_invalid_coords') })
        return
    end

    local ped = PlayerPedId()
    SetEntityCoords(ped, x + 0.0, y + 0.0, z + 1.0, false, false, false, false)
    if data.heading then
        SetEntityHeading(ped, tonumber(data.heading) + 0.0)
    end
    cb({ ok = true })
end)

RegisterNUICallback('getPlayerPosition', function(_, cb)
    local ped = PlayerPedId()
    local c = GetEntityCoords(ped)
    cb({
        ok = true,
        x = c.x + 0.0,
        y = c.y + 0.0,
        z = c.z + 0.0,
        heading = GetEntityHeading(ped) + 0.0,
    })
end)

-- unused but kept for parity
function NUI.GetResource()
    return getResource()
end
