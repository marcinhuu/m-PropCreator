if Config.Framework ~= 'esx' then return end

local ESX = exports['es_extended']:getSharedObject()

Framework = Framework or {}

function Framework.GetIdentifier(source)
    local xPlayer = ESX.GetPlayerFromId(source)
    return xPlayer and xPlayer.identifier or nil
end

function Framework.GetPlayerName(source)
    local xPlayer = ESX.GetPlayerFromId(source)
    if xPlayer and xPlayer.getName then
        return xPlayer.getName()
    end
    return GetPlayerName(source) or 'Unknown'
end

function Framework.Notify(source, message, ntype, duration)
    TriggerClientEvent('m-PropCreator:client:notify', source, message, ntype, duration)
end
