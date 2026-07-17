Webhooks = Webhooks or {}

local WEBHOOKS = {
    propCreate = '',
    propUpdate = '',
    propDelete = '',
}

local COLORS = {
    info = 3447003,
    success = 5763719,
    warning = 16776960,
    danger = 15548997,
}

local function trim(url)
    if type(url) ~= 'string' then return '' end
    return (url:gsub('^%s+', ''):gsub('%s+$', ''))
end

local function isConfigured(url)
    url = trim(url)
    return url ~= '' and url:find('https://', 1, true) == 1
end

local function playerName(source)
    if not source or source == 0 then return 'Server' end
    if Framework and Framework.GetPlayerName then
        local name = Framework.GetPlayerName(source)
        if name and name ~= '' then return name end
    end
    return GetPlayerName(source) or ('ID %s'):format(source)
end

local function playerId(source)
    if not source or source == 0 then return nil end
    if Framework and Framework.GetIdentifier then
        return Framework.GetIdentifier(source)
    end
    return nil
end

local function send(url, payload)
    url = trim(url)
    if not isConfigured(url) then return end
    PerformHttpRequest(url, function() end, 'POST', json.encode(payload), {
        ['Content-Type'] = 'application/json',
    })
end

local function embedPayload(title, color, fields)
    return {
        username = 'm-PropCreator',
        embeds = {{
            title = title,
            color = color or COLORS.info,
            fields = fields,
            timestamp = os.date('!%Y-%m-%dT%H:%M:%SZ'),
            footer = { text = 'm-PropCreator' },
        }},
    }
end

local function propFields(source, prop)
    prop = prop or {}
    local fields = {
        { name = 'Player', value = playerName(source), inline = true },
        { name = 'Label', value = tostring(prop.label or 'n/a'), inline = true },
        { name = 'Model', value = tostring(prop.model or 'n/a'), inline = true },
        { name = 'Category', value = tostring(prop.category or 'general'), inline = true },
        {
            name = 'Coords',
            value = ('%.2f, %.2f, %.2f'):format(
                tonumber(prop.x) or 0.0,
                tonumber(prop.y) or 0.0,
                tonumber(prop.z) or 0.0
            ),
            inline = false,
        },
        { name = 'Id', value = tostring(prop.id or 'n/a'), inline = true },
    }
    local cid = playerId(source)
    if cid then
        fields[#fields + 1] = { name = 'Identifier', value = cid, inline = true }
    end
    return fields
end

function Webhooks.Send(channel, title, color, fields)
    local url = WEBHOOKS[channel]
    if not isConfigured(url) then return false end
    send(url, embedPayload(title, color, fields))
    return true
end

function Webhooks.PropCreated(source, prop)
    Webhooks.Send('propCreate', 'Prop Created', COLORS.success, propFields(source, prop))
end

function Webhooks.PropUpdated(source, prop)
    Webhooks.Send('propUpdate', 'Prop Updated', COLORS.info, propFields(source, prop))
end

function Webhooks.PropDeleted(source, prop)
    Webhooks.Send('propDelete', 'Prop Deleted', COLORS.danger, propFields(source, prop))
end
