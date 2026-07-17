PropPlacement = PropPlacement or {}

local PREVIEW_INTERVAL_MS = 33
local placing = false
local previewProp = nil
local previewModel = nil

local function rotationFromCam()
    return (GetGameplayCamRot(2).z or 0.0) + 180.0
end

function PropPlacement.RotationToDirection(rotation)
    local r = vector3(
        (math.pi / 180) * rotation.x,
        (math.pi / 180) * rotation.y,
        (math.pi / 180) * rotation.z
    )
    return vector3(
        -math.sin(r.z) * math.abs(math.cos(r.x)),
        math.cos(r.z) * math.abs(math.cos(r.x)),
        math.sin(r.x)
    )
end

function PropPlacement.RaycastFromCamera(maxDistance, ignoreEntity, flags)
    maxDistance = maxDistance or 100.0
    flags = flags or (1 + 16)
    local camCoords = GetGameplayCamCoord()
    local camRot = GetGameplayCamRot(2)
    local direction = PropPlacement.RotationToDirection(camRot)
    local destination = camCoords + direction * maxDistance
    local ignore = ignoreEntity or PlayerPedId()

    local handle = StartShapeTestRay(
        camCoords.x, camCoords.y, camCoords.z,
        destination.x, destination.y, destination.z,
        flags, ignore, 0
    )

    local retval, hit, endCoords = GetShapeTestResult(handle)
    local guard = 0
    while retval == 1 and guard < 25 do
        Wait(0)
        guard = guard + 1
        retval, hit, endCoords = GetShapeTestResult(handle)
    end

    if hit == 1 and endCoords then
        return true, vector3(endCoords.x, endCoords.y, endCoords.z), camCoords
    end

    return false, nil, camCoords
end

local BOX_EDGES = {
    { 1, 2 }, { 2, 3 }, { 3, 4 }, { 4, 1 },
    { 5, 6 }, { 6, 7 }, { 7, 8 }, { 8, 5 },
    { 1, 5 }, { 2, 6 }, { 3, 7 }, { 4, 8 },
}

function PropPlacement.DrawEntityWireframe(entity, valid)
    if not entity or not DoesEntityExist(entity) then return end
    local model = GetEntityModel(entity)
    local minDim, maxDim = GetModelDimensions(model)
    local offsets = {
        vector3(minDim.x, minDim.y, minDim.z),
        vector3(maxDim.x, minDim.y, minDim.z),
        vector3(maxDim.x, maxDim.y, minDim.z),
        vector3(minDim.x, maxDim.y, minDim.z),
        vector3(minDim.x, minDim.y, maxDim.z),
        vector3(maxDim.x, minDim.y, maxDim.z),
        vector3(maxDim.x, maxDim.y, maxDim.z),
        vector3(minDim.x, maxDim.y, maxDim.z),
    }

    local r = valid and 59 or 248
    local g = valid and 130 or 113
    local b = valid and 246 or 113
    local world = {}

    for i = 1, 8 do
        local o = offsets[i]
        world[i] = GetOffsetFromEntityInWorldCoords(entity, o.x, o.y, o.z)
    end

    for _, edge in ipairs(BOX_EDGES) do
        local p1 = world[edge[1]]
        local p2 = world[edge[2]]
        DrawLine(p1.x, p1.y, p1.z, p2.x, p2.y, p2.z, r, g, b, 255)
    end
end

function PropPlacement.DrawAimLine(fromCoords, toCoords, valid)
    if not fromCoords or not toCoords then return end
    local r, g, b = valid and 250 or 248, valid and 204 or 113, valid and 21 or 113
    DrawLine(fromCoords.x, fromCoords.y, fromCoords.z, toCoords.x, toCoords.y, toCoords.z, r, g, b, 200)
end

function PropPlacement.GetGroundSurfaceZ(x, y, hintZ)
    hintZ = tonumber(hintZ) or 0.0
    local found, z = GetGroundZFor_3dCoord(x + 0.0, y + 0.0, hintZ + 50.0, false)
    if found then return z end
    found, z = GetGroundZFor_3dCoord(x + 0.0, y + 0.0, hintZ + 200.0, false)
    if found then return z end
    return hintZ
end

function PropPlacement.GetPropBottomOffset(modelHash)
    if not modelHash then return 0.06 end
    local minDim = GetModelDimensions(modelHash)
    if minDim and minDim.z then
        return math.max(0.02, (-minDim.z) + 0.02)
    end
    return 0.06
end

function PropPlacement.ResolveSurfaceZ(x, y, hintZ, modelHash)
    hintZ = tonumber(hintZ) or 0.0
    local surfaceZ = PropPlacement.GetGroundSurfaceZ(x, y, hintZ)
    return surfaceZ + PropPlacement.GetPropBottomOffset(modelHash)
end

function PropPlacement.RaycastCoords(maxDistance, ignoreEntity)
    maxDistance = maxDistance or 100.0
    local ignore = ignoreEntity or previewProp or PlayerPedId()
    local hit, endCoords = PropPlacement.RaycastFromCamera(maxDistance, ignore, 1 + 16)
    if hit and endCoords then
        return endCoords
    end
    local ped = PlayerPedId()
    return GetOffsetFromEntityInWorldCoords(ped, 0.0, 2.0, -0.95)
end

local function cleanupPreview()
    if previewProp and DoesEntityExist(previewProp) then
        DeleteEntity(previewProp)
    end
    previewProp = nil
    previewModel = nil
end

local function loadModel(modelName)
    if not modelName or modelName == '' then return nil end
    local hash = type(modelName) == 'number' and modelName or joaat(modelName)
    if not IsModelInCdimage(hash) and not IsModelValid(hash) then
        return nil
    end
    lib.requestModel(hash, 5000)
    if not HasModelLoaded(hash) then return nil end
    return hash
end

local function ensurePropPreview(propModel)
    local hash = loadModel(propModel)
    if not hash then
        cleanupPreview()
        return false
    end

    if previewProp and DoesEntityExist(previewProp) and previewModel == hash then
        return true
    end

    cleanupPreview()
    previewModel = hash

    local c = GetEntityCoords(PlayerPedId())
    previewProp = CreateObject(hash, c.x, c.y, c.z, false, false, false)
    SetEntityInvincible(previewProp, true)
    FreezeEntityPosition(previewProp, true)
    SetEntityAlpha(previewProp, 190, false)
    SetEntityCollision(previewProp, false, false)
    return true
end

local function setPropPreviewPose(prop, x, y, z, heading, propHash, snapCache)
    if not prop or not DoesEntityExist(prop) then return end
    propHash = propHash or previewModel
    snapCache = snapCache or {}

    local qx = math.floor((x or 0.0) * 4.0)
    local qy = math.floor((y or 0.0) * 4.0)
    if snapCache.qx == qx and snapCache.qy == qy and snapCache.z then
        SetEntityCoords(prop, x, y, snapCache.z, false, false, false, true)
        SetEntityHeading(prop, heading + 0.0)
        return
    end

    local surfaceZ = PropPlacement.ResolveSurfaceZ(x, y, z, propHash)
    snapCache.qx = qx
    snapCache.qy = qy
    snapCache.z = surfaceZ
    SetEntityCoords(prop, x, y, surfaceZ, false, false, false, true)
    SetEntityHeading(prop, heading + 0.0)
end

local function showHints(confirmLabel)
    lib.showTextUI(_('textui_hints', confirmLabel, _('textui_rotate'), _('textui_cancel')), {
        position = 'bottom-center',
    })
end

function PropPlacement.RunRaycast(options)
    if placing then return { ok = false, error = _('error_placement_busy') } end
    placing = true
    options = options or {}

    local propModel = options.prop
    if not propModel or propModel == '' then
        placing = false
        return { ok = false, error = _('error_model_missing') }
    end

    if not ensurePropPreview(propModel) then
        placing = false
        return { ok = false, error = _('error_model_not_found', tostring(propModel)) }
    end

    local heading = tonumber(options.heading) or rotationFromCam()
    local coords = PropPlacement.RaycastCoords(100.0)
    local result = nil
    local propSnapCache = {}
    local lastPreviewAt = 0
    local confirmLabel = options.confirmLabel or _('textui_place')

    showHints(confirmLabel)

    while placing do
        DisableControlAction(0, 38, true)
        DisableControlAction(0, 200, true)
        DisableControlAction(0, 322, true)
        DisableControlAction(0, 241, true)
        DisableControlAction(0, 242, true)
        DisableControlAction(0, 24, true)
        DisableControlAction(0, 25, true)

        local ped = PlayerPedId()
        local pedCoords = GetEntityCoords(ped)
        local ignore = previewProp or ped
        local now = GetGameTimer()

        if (now - lastPreviewAt) >= PREVIEW_INTERVAL_MS then
            lastPreviewAt = now
            coords = PropPlacement.RaycastCoords(100.0, ignore)

            if previewProp and DoesEntityExist(previewProp) then
                setPropPreviewPose(previewProp, coords.x, coords.y, coords.z, heading, previewModel, propSnapCache)
                PropPlacement.DrawEntityWireframe(previewProp, true)
                PropPlacement.DrawAimLine(pedCoords, coords, true)
            end
        end

        if IsDisabledControlJustPressed(0, 241) then
            heading = heading + 5.0
            if previewProp and DoesEntityExist(previewProp) then
                SetEntityHeading(previewProp, heading + 0.0)
            end
        elseif IsDisabledControlJustPressed(0, 242) then
            heading = heading - 5.0
            if previewProp and DoesEntityExist(previewProp) then
                SetEntityHeading(previewProp, heading + 0.0)
            end
        end

        if IsDisabledControlJustPressed(0, 38) then
            coords = PropPlacement.RaycastCoords(100.0, ignore)
            local placeZ = PropPlacement.ResolveSurfaceZ(coords.x, coords.y, coords.z, previewModel)
            result = {
                ok = true,
                x = coords.x + 0.0,
                y = coords.y + 0.0,
                z = placeZ + 0.0,
                heading = heading + 0.0,
            }
            placing = false
        elseif IsDisabledControlJustReleased(0, 200) or IsDisabledControlJustReleased(0, 322) then
            result = { ok = false, error = _('error_placement_cancelled') }
            placing = false
        end

        Wait(0)
    end

    cleanupPreview()
    lib.hideTextUI()
    return result or { ok = false, error = _('error_placement_cancelled') }
end

function PropPlacement.IsPlacing()
    return placing
end

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    placing = false
    cleanupPreview()
    lib.hideTextUI()
end)
