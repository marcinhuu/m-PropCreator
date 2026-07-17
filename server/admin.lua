Admin = Admin or {}

function Admin.IsAllowed(source)
    local admins = Config.Admins or {}

    local cid = Framework.GetIdentifier and Framework.GetIdentifier(source)
    if cid then
        for _, allowed in ipairs(admins.citizenids or {}) do
            if allowed == cid then return true end
        end
    end

    for i = 0, GetNumPlayerIdentifiers(source) - 1 do
        local identifier = GetPlayerIdentifier(source, i)
        for _, allowed in ipairs(admins.licenses or {}) do
            if identifier == allowed then return true end
        end
    end

    return false
end

function Admin.GetPanel(source)
    if not Admin.IsAllowed(source) then
        return { ok = false, error = _('error_no_permission') }
    end
    return { ok = true, data = PropData.BuildAdminPayload() }
end

function Admin.SaveProp(source, payload)
    if not Admin.IsAllowed(source) then
        return { ok = false, error = _('error_no_permission') }
    end
    local createdBy = Framework.GetIdentifier and Framework.GetIdentifier(source)
        or Framework.GetPlayerName and Framework.GetPlayerName(source)
        or tostring(source)
    local result = PropData.Save(payload, createdBy)
    if result and result.ok and Webhooks then
        if result.isNew then
            Webhooks.PropCreated(source, result.prop)
        else
            Webhooks.PropUpdated(source, result.prop)
        end
    end
    return result
end

function Admin.DeleteProp(source, propId)
    if not Admin.IsAllowed(source) then
        return { ok = false, error = _('error_no_permission') }
    end
    local result = PropData.Delete(propId)
    if result and result.ok and Webhooks and result.prop then
        Webhooks.PropDeleted(source, result.prop)
    end
    return result
end

function Admin.BrowseCatalog(source, opts)
    if not Admin.IsAllowed(source) then
        return { ok = false, error = _('error_no_permission') }
    end
    return Catalog.Browse(opts)
end
