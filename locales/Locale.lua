Locale = Locale or {}
Locale.currentLanguage = Config.Locale or 'en'
Locale.languages = {}

function Locale.load(language)
    local resourceName = GetCurrentResourceName()
    local content = LoadResourceFile(resourceName, ('locales/%s.lua'):format(language))
    if not content then return false end

    if content:sub(1, 3) == '\239\187\191' then
        content = content:sub(4)
    end

    local chunk, err = load(content, ('@@%s/locales/%s.lua'):format(resourceName, language))
    if not chunk then
        print(('[m-PropCreator] Locale load error (%s): %s'):format(language, tostring(err)))
        return false
    end

    local result = chunk()
    if result and type(result) == 'table' then
        Locale.languages[language] = result
        return true
    end
    return false
end

function Locale.get(key, ...)
    local language = Locale.currentLanguage
    local languageTable = Locale.languages[language]

    if not languageTable then
        if not Locale.load(language) then
            language = 'en'
            if not Locale.languages[language] then
                Locale.load(language)
            end
            languageTable = Locale.languages[language]
        else
            languageTable = Locale.languages[language]
        end
    end

    if not languageTable then
        return key
    end

    local value = languageTable[key]
    if not value then
        return key
    end

    if select('#', ...) > 0 then
        return string.format(value, ...)
    end
    return value
end

function Locale.set(language)
    Locale.currentLanguage = language
end

function Locale.getStrings()
    local language = Locale.currentLanguage or 'en'
    if not Locale.languages[language] then
        Locale.load(language)
    end
    return Locale.languages[language] or Locale.languages.en or {}
end

function _(key, ...)
    return Locale.get(key, ...)
end

Locale.load(Locale.currentLanguage)
if not Locale.languages[Locale.currentLanguage] then
    Locale.currentLanguage = 'en'
    Locale.load('en')
end
