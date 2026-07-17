PropAdmin = PropAdmin or {}

local adminOpen = false
local posThread = false

function OpenPropAdmin()
    local result = lib.callback.await('m-PropCreator:server:getAdminPanel', false)
    if not result or not result.ok then
        Framework.Notify(result and result.error or _('error_no_permission'), 'error')
        return
    end

    adminOpen = true
    SetNuiFocus(true, true)
    SendNUIMessage({ action = 'openAdmin', data = result.data })

    if not posThread then
        posThread = true
        CreateThread(function()
            while adminOpen do
                local ped = PlayerPedId()
                local c = GetEntityCoords(ped)
                SendNUIMessage({
                    action = 'adminPlayerPosition',
                    data = { x = c.x, y = c.y, z = c.z, heading = GetEntityHeading(ped) },
                })
                Wait(500)
            end
            posThread = false
        end)
    end
end

function ClosePropAdmin()
    adminOpen = false
    SendNUIMessage({ action = 'closeAdmin' })
    SetNuiFocus(false, false)
end

function PropAdmin.IsOpen()
    return adminOpen == true
end

RegisterNetEvent('m-PropCreator:client:openAdmin', function()
    OpenPropAdmin()
end)

RegisterNetEvent('m-PropCreator:client:notify', function(message, ntype, duration)
    Framework.Notify(message, ntype, duration)
end)
