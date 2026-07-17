PropData = PropData or {}

local cache = {}

local function rowToProp(row)
    if not row then return nil end
    return {
        id = row.id,
        label = row.label or 'Prop',
        model = row.model,
        x = tonumber(row.coord_x) or 0.0,
        y = tonumber(row.coord_y) or 0.0,
        z = tonumber(row.coord_z) or 0.0,
        heading = tonumber(row.heading) or 0.0,
        freeze = row.freeze == 1 or row.freeze == true,
        collision = row.collision == 1 or row.collision == true,
        show_blip = row.show_blip == 1 or row.show_blip == true,
        blip_sprite = tonumber(row.blip_sprite) or 1,
        blip_color = tonumber(row.blip_color) or 3,
        blip_scale = tonumber(row.blip_scale) or 0.7,
        category = row.category or 'general',
        enabled = row.enabled == 1 or row.enabled == true,
        created_by = row.created_by,
    }
end

function PropData.GetAll()
    local list = {}
    for _, prop in pairs(cache) do
        list[#list + 1] = prop
    end
    table.sort(list, function(a, b)
        return (a.label or '') < (b.label or '')
    end)
    return list
end

function PropData.Get(id)
    return cache[id]
end

function PropData.Reload()
    local rows = MySQL.query.await('SELECT * FROM m_propcreator_props') or {}
    cache = {}
    for _, row in ipairs(rows) do
        local prop = rowToProp(row)
        if prop and prop.id then
            cache[prop.id] = prop
        end
    end
    Utils.Debug(('Loaded %s props'):format(#rows))
end

function PropData.Broadcast()
    TriggerClientEvent('m-PropCreator:client:syncProps', -1, PropData.GetAll())
end

function PropData.ReloadAndBroadcast()
    PropData.Reload()
    PropData.Broadcast()
end

function PropData.BuildAdminPayload()
    return {
        props = PropData.GetAll(),
        categories = Catalog.GetCategories and Catalog.GetCategories() or {},
        defaultBlip = Config.DefaultBlip or {},
        catalogPerPage = Catalog.GetPerPage and Catalog.GetPerPage() or 20,
        locale = Locale.getStrings and Locale.getStrings() or {},
        localeCode = Config.Locale or 'en',
    }
end

function PropData.Save(payload, createdBy)
    if type(payload) ~= 'table' then
        return { ok = false, error = _('error_invalid_payload') }
    end

    local model = tostring(payload.model or ''):gsub('%s+', '')
    if model == '' then
        return { ok = false, error = _('error_model_required') }
    end

    local id = tostring(payload.id or '')
    local isNew = id == '' or not PropData.Get(id)
    if id == '' then
        id = Utils.NewId(payload.label or model)
    end

    local defaults = Config.DefaultBlip or {}
    local label = tostring(payload.label or model):sub(1, 128)
    local x = tonumber(payload.x) or 0.0
    local y = tonumber(payload.y) or 0.0
    local z = tonumber(payload.z) or 0.0
    local heading = tonumber(payload.heading) or 0.0
    local freeze = payload.freeze ~= false and 1 or 0
    local collision = payload.collision ~= false and 1 or 0
    local showBlip = payload.show_blip
    if showBlip == nil then showBlip = defaults.show ~= false end
    showBlip = showBlip and 1 or 0
    local blipSprite = tonumber(payload.blip_sprite) or defaults.sprite or 1
    local blipColor = tonumber(payload.blip_color) or defaults.color or 3
    local blipScale = tonumber(payload.blip_scale) or defaults.scale or 0.7
    local category = tostring(payload.category or 'general'):sub(1, 64)
    local enabled = payload.enabled ~= false and 1 or 0

    MySQL.query.await([[
        INSERT INTO m_propcreator_props
            (id, label, model, coord_x, coord_y, coord_z, heading, freeze, collision,
             show_blip, blip_sprite, blip_color, blip_scale, category, enabled, created_by)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        ON DUPLICATE KEY UPDATE
            label = VALUES(label),
            model = VALUES(model),
            coord_x = VALUES(coord_x),
            coord_y = VALUES(coord_y),
            coord_z = VALUES(coord_z),
            heading = VALUES(heading),
            freeze = VALUES(freeze),
            collision = VALUES(collision),
            show_blip = VALUES(show_blip),
            blip_sprite = VALUES(blip_sprite),
            blip_color = VALUES(blip_color),
            blip_scale = VALUES(blip_scale),
            category = VALUES(category),
            enabled = VALUES(enabled)
    ]], {
        id, label, model, x, y, z, heading, freeze, collision,
        showBlip, blipSprite, blipColor, blipScale, category, enabled, createdBy,
    })

    PropData.ReloadAndBroadcast()
    return {
        ok = true,
        id = id,
        isNew = isNew,
        prop = PropData.Get(id),
        props = PropData.GetAll(),
    }
end

function PropData.Delete(id)
    if not id or id == '' then
        return { ok = false, error = _('error_missing_id') }
    end
    local existing = PropData.Get(id)
    MySQL.query.await('DELETE FROM m_propcreator_props WHERE id = ?', { id })
    PropData.ReloadAndBroadcast()
    return { ok = true, prop = existing, props = PropData.GetAll() }
end
