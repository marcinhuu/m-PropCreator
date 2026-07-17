WorldProps = WorldProps or {}

local propsData = {}
local spawned = {}

local function clearBlip(entry)
    if entry and entry.blip and DoesBlipExist(entry.blip) then
        RemoveBlip(entry.blip)
        entry.blip = nil
    end
end

local function despawnOne(id)
    local entry = spawned[id]
    if not entry then return end
    clearBlip(entry)
    if entry.entity and DoesEntityExist(entry.entity) then
        DeleteEntity(entry.entity)
    end
    spawned[id] = nil
end

local function despawnAll()
    for id in pairs(spawned) do
        despawnOne(id)
    end
end

local function loadModel(modelName)
    local hash = joaat(modelName)
    if not IsModelInCdimage(hash) and not IsModelValid(hash) then
        return nil
    end
    lib.requestModel(hash, 5000)
    if not HasModelLoaded(hash) then return nil end
    return hash
end

local function createBlip(prop)
    if not prop.show_blip then return nil end
    local blip = AddBlipForCoord(prop.x + 0.0, prop.y + 0.0, prop.z + 0.0)
    SetBlipSprite(blip, tonumber(prop.blip_sprite) or 1)
    SetBlipColour(blip, tonumber(prop.blip_color) or 3)
    SetBlipScale(blip, tonumber(prop.blip_scale) or 0.7)
    SetBlipAsShortRange(blip, true)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentSubstringPlayerName(prop.label or prop.model or 'Prop')
    EndTextCommandSetBlipName(blip)
    return blip
end

function WorldProps.SetData(list)
    despawnAll()
    propsData = {}
    for _, prop in ipairs(list or {}) do
        if prop and prop.id then
            propsData[prop.id] = prop
        end
    end
end

function WorldProps.GetData()
    local list = {}
    for _, prop in pairs(propsData) do
        list[#list + 1] = prop
    end
    return list
end

function WorldProps.RefreshNearby()
    local ped = PlayerPedId()
    local coords = GetEntityCoords(ped)
    local dist = Config.StreamDistance or 120.0
    local distSq = dist * dist

    for id, prop in pairs(propsData) do
        if not prop.enabled then
            despawnOne(id)
        else
            local dx = (prop.x or 0.0) - coords.x
            local dy = (prop.y or 0.0) - coords.y
            local dz = (prop.z or 0.0) - coords.z
            local near = (dx * dx + dy * dy + dz * dz) <= distSq
            local entry = spawned[id]

            if not entry then
                entry = { entity = nil, blip = nil }
                spawned[id] = entry
            end

            if near and (not entry.entity or not DoesEntityExist(entry.entity)) then
                local hash = loadModel(prop.model)
                if hash then
                    local obj = CreateObject(hash, prop.x + 0.0, prop.y + 0.0, prop.z + 0.0, false, false, false)
                    SetEntityHeading(obj, (prop.heading or 0.0) + 0.0)
                    FreezeEntityPosition(obj, prop.freeze ~= false)
                    SetEntityCollision(obj, prop.collision ~= false, prop.collision ~= false)
                    SetEntityAsMissionEntity(obj, true, true)
                    entry.entity = obj
                    SetModelAsNoLongerNeeded(hash)
                end
            elseif not near and entry.entity and DoesEntityExist(entry.entity) then
                DeleteEntity(entry.entity)
                entry.entity = nil
            end

            if prop.show_blip then
                if not entry.blip or not DoesBlipExist(entry.blip) then
                    entry.blip = createBlip(prop)
                end
            else
                clearBlip(entry)
            end
        end
    end
end

RegisterNetEvent('m-PropCreator:client:syncProps', function(list)
    WorldProps.SetData(list)
    WorldProps.RefreshNearby()
end)

CreateThread(function()
    Wait(1500)
    local list = lib.callback.await('m-PropCreator:server:getProps', false)
    if list then
        WorldProps.SetData(list)
        WorldProps.RefreshNearby()
    end

    local interval = Config.StreamInterval or 1500
    while true do
        WorldProps.RefreshNearby()
        Wait(interval)
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    despawnAll()
end)
