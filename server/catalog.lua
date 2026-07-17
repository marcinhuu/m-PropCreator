Catalog = Catalog or {}

local cache = {}
local CACHE_TTL_MS = 5 * 60 * 1000
local SITE_PAGE_SIZE = 40

local CATEGORIES = {
    'construction',
    'bush',
    'rooftop',
    'bar',
    'other',
    'Walls and Fences',
    'potted',
    'utility',
    'procedural',
    'bins',
    'cacti',
    'ext_veg',
    'minigame',
    'storage',
    'halloween',
    'industrial',
    'seating',
    'rocks',
    'traffic_lights',
    'fastfood',
    'pieces',
    'garden',
    'Doors And Gates',
    'kitchen',
    'electrical',
    'seating_tables',
    'bathroom',
    'trees',
    'palm',
    'office',
    'garage',
    'farm',
    'crops',
    'rubbish',
    'snow',
    'recreational',
    'signs',
    'fanpalm',
    'Outdoor objects',
    'Buildings',
    'Interior objects',
    'Equipment',
    'Lightsources',
    'Vehicle parts',
    'Stunt objects',
    'Structures',
    'Transportation',
    'Weapon models',
    'xmas',
}

local function urlEncode(str)
    str = tostring(str or '')
    return (str:gsub('([^%w%-_%.~ ])', function(c)
        return string.format('%%%02X', string.byte(c))
    end):gsub(' ', '+'))
end

local function getPerPage()
    local n = tonumber(Config.Catalog and Config.Catalog.perPage) or 20
    return math.max(1, math.min(40, math.floor(n)))
end

local function buildUrl(opts)
    opts = opts or {}
    local parts = {}
    local search = opts.search and tostring(opts.search):gsub('^%s+', ''):gsub('%s+$', '') or ''
    local category = opts.category and tostring(opts.category) or ''
    local page = math.max(1, tonumber(opts.page) or 1)

    if search ~= '' then
        parts[#parts + 1] = 's=' .. urlEncode(search)
    end
    if category ~= '' and category ~= 'all' then
        parts[#parts + 1] = 'c=' .. urlEncode(category)
    end
    parts[#parts + 1] = 'page=' .. tostring(page)

    return 'https://gtahash.ru/?' .. table.concat(parts, '&')
end

local function parseItems(html)
    local items = {}
    local seen = {}
    if type(html) ~= 'string' then return items end

    for category, model in html:gmatch('/files/([^/"%s]+)/([^/"%s]+)%.jpg') do
        if model and not seen[model] then
            seen[model] = true
            items[#items + 1] = {
                model = model,
                category = category,
                image = ('https://gtahash.ru/files/%s/%s.jpg'):format(category, model),
                pageUrl = ('https://gtahash.ru/?s=%s'):format(urlEncode(model)),
            }
        end
    end
    return items
end

local function parseMaxPage(html)
    local maxPage = 1
    if type(html) ~= 'string' then return maxPage end
    for n in html:gmatch('page=(%d+)') do
        local v = tonumber(n)
        if v and v > maxPage then maxPage = v end
    end
    return maxPage
end

local function siteCacheKey(search, category, sitePage)
    return table.concat({ tostring(search or ''), tostring(category or ''), 'site', tostring(sitePage or 1) }, '|')
end

local function httpGet(url)
    local p = promise.new()
    PerformHttpRequest(url, function(status, body)
        p:resolve({ status = status or 0, body = body or '' })
    end, 'GET', '', {
        ['User-Agent'] = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.0.0 Safari/537.36',
        ['Accept'] = 'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
        ['Accept-Language'] = 'en-US,en;q=0.9',
    })
    return Citizen.Await(p)
end

local function fetchSitePage(search, category, sitePage)
    local key = siteCacheKey(search, category, sitePage)
    local now = GetGameTimer()
    local cached = cache[key]
    if cached and (now - cached.at) < CACHE_TTL_MS then
        return cached
    end

    local url = buildUrl({ search = search, category = category, page = sitePage })
    local res = httpGet(url)
    if not res or res.status < 200 or res.status >= 300 or res.body == '' then
        return nil
    end

    local items = parseItems(res.body)
    if #items == 0 then
        return nil
    end

    local entry = {
        at = now,
        items = items,
        maxPage = parseMaxPage(res.body),
        url = url,
    }
    if entry.maxPage < sitePage then entry.maxPage = sitePage end
    cache[key] = entry
    return entry
end

function Catalog.GetCategories()
    return CATEGORIES
end

function Catalog.GetPerPage()
    return getPerPage()
end

function Catalog.Browse(opts)
    opts = type(opts) == 'table' and opts or {}
    local search = tostring(opts.search or ''):gsub('^%s+', ''):gsub('%s+$', '')
    local category = tostring(opts.category or '')
    local uiPage = math.max(1, tonumber(opts.page) or 1)
    local perPage = getPerPage()

    if search ~= '' and #search < 2 then
        return {
            ok = true,
            items = {},
            page = 1,
            maxPage = 1,
            perPage = perPage,
            total = 0,
            categories = CATEGORIES,
        }
    end

    local globalStart = (uiPage - 1) * perPage
    local sitePage = math.floor(globalStart / SITE_PAGE_SIZE) + 1
    local offset = globalStart % SITE_PAGE_SIZE

    local site = fetchSitePage(search, category, sitePage)
    if not site then
        return { ok = false, error = _('error_catalog_failed'), items = {}, page = uiPage, maxPage = 1, perPage = perPage, total = 0, categories = CATEGORIES }
    end

    local items = {}
    local source = site.items or {}
    for i = offset + 1, math.min(#source, offset + perPage) do
        items[#items + 1] = source[i]
    end

    if #items < perPage and sitePage < (site.maxPage or 1) then
        local nextSite = fetchSitePage(search, category, sitePage + 1)
        if nextSite and nextSite.items then
            local need = perPage - #items
            for i = 1, math.min(need, #nextSite.items) do
                items[#items + 1] = nextSite.items[i]
            end
        end
    end

    local siteMax = site.maxPage or 1
    local estimatedTotal
    if sitePage >= siteMax then
        estimatedTotal = (siteMax - 1) * SITE_PAGE_SIZE + #source
    else
        estimatedTotal = siteMax * SITE_PAGE_SIZE
    end
    local maxPage = math.max(1, math.ceil(estimatedTotal / perPage))
    if #items == 0 and uiPage > 1 then
        maxPage = math.max(1, uiPage - 1)
    elseif uiPage > maxPage then
        maxPage = uiPage
    end

    return {
        ok = true,
        items = items,
        page = uiPage,
        maxPage = maxPage,
        perPage = perPage,
        total = #items,
        categories = CATEGORIES,
        source = site.url,
    }
end
