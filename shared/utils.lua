Utils = Utils or {}

function Utils.Debug(...)
    if Config.Debug then
        print(('^3[%s]^7'):format(GetCurrentResourceName()), ...)
    end
end

function Utils.Slugify(str)
    str = tostring(str or ''):lower()
    str = str:gsub('[^%w]+', '_'):gsub('^_+', ''):gsub('_+$', '')
    if str == '' then str = 'prop' end
    return str:sub(1, 48)
end

function Utils.NewId(prefix)
    prefix = Utils.Slugify(prefix or 'prop')
    return ('%s_%s_%s'):format(prefix, os.time(), math.random(1000, 9999))
end
