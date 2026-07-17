Config = Config or {}

local function IsStarted(resourceName)
    if type(resourceName) ~= 'string' or resourceName == '' then return false end
    local state = GetResourceState(resourceName)
    return state == 'started' or state == 'starting'
end

local function DetectFramework()
    if Config.Framework and Config.Framework ~= 'auto' then
        return Config.Framework
    end
    if IsStarted('qbx_core') or IsStarted('qb-core') then return 'qbcore' end
    if IsStarted('es_extended') then return 'esx' end
    return 'custom'
end

Config.Framework = DetectFramework()

if IsDuplicityVersion() then
    print('')
    print('^5╔════════════════════════════════════════════════════╗')
    print('^5║^7           m-PropCreator Bridge              ^5')
    print('^5╠════════════════════════════════════════════════════╣')
    print(('^5║^3  Framework:^7 %-35s^5'):format(tostring(Config.Framework)))
    print('^5╚════════════════════════════════════════════════════╝^7')
    print('')
end
