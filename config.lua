Config = {}

Config.Debug = false

-- Language: en, pt
Config.Locale = 'en'

-- auto-detected: qbcore, esx, custom
Config.Framework = 'auto'

Config.Command = 'propcreator'

-- Admin access (citizenid / license identifiers)
Config.Admins = {
    citizenids = {
        -- 'ABC12345',
    },
    licenses = {
        'license:XXXXXXXXXXXXX',
        -- 'fivem:xxxxxxxx',
        -- 'discord:xxxxxxxx',
    },
}

-- Default blip when creating a new prop
Config.DefaultBlip = {
    show = false,
    sprite = 1,
    color = 3,
    scale = 0.7,
}

-- Prop catalog source (https://gtahash.ru/)
Config.Catalog = {
    perPage = 21,
    imageBase = 'https://gtahash.ru/files',
}

-- Stream distance for world props (meters)
Config.StreamDistance = 120.0

-- How often clients refresh nearby props (ms)
Config.StreamInterval = 1500
