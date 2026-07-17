if Config.Framework ~= 'qbcore' then return end

local QBCore
if GetResourceState('qb-core') == 'started' then
    QBCore = exports['qb-core']:GetCoreObject()
elseif GetResourceState('qbx_core') == 'started' then
    QBCore = exports.qbx_core:GetCoreObject()
end

Framework = Framework or {}

function Framework.GetIdentifier(source)
    local Player = QBCore and QBCore.Functions.GetPlayer(source)
    return Player and Player.PlayerData and Player.PlayerData.citizenid or nil
end

function Framework.GetPlayerName(source)
    local Player = QBCore and QBCore.Functions.GetPlayer(source)
    if Player and Player.PlayerData and Player.PlayerData.charinfo then
        return (Player.PlayerData.charinfo.firstname or '') .. ' ' .. (Player.PlayerData.charinfo.lastname or '')
    end
    return GetPlayerName(source) or 'Unknown'
end

function Framework.Notify(source, message, ntype, duration)
    TriggerClientEvent('m-PropCreator:client:notify', source, message, ntype, duration)
end
