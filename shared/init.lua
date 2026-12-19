RES = GetCurrentResourceName()

local strings = Locales[Config.Locale] or Locales.en

-- L('key', { name = 'X' }) -> translated string with {placeholders} filled.
function L(key, vars)
    local s = strings[key] or Locales.en[key] or key
    if vars then
        for k, v in pairs(vars) do
            s = s:gsub('{' .. k .. '}', (tostring(v):gsub('%%', '%%%%')))
        end
    end
    return s
end

function LocaleTable()
    local out = {}
    for k, v in pairs(Locales.en) do out[k] = v end
    for k, v in pairs(strings) do out[k] = v end
    return out
end

local function started(name)
    local state = GetResourceState(name)
    return state == 'started' or state == 'starting'
end

-- Framework detection. qbx_core is checked before qb-core because Qbox also provides qb-core.
function DetectFramework()
    if Config.Framework ~= 'auto' then return Config.Framework end
    if started('es_extended') then return 'esx' end
    if started('qbx_core') then return 'qbx' end
    if started('qb-core') then return 'qb' end
    return nil
end

-- First started resource of a list, or nil.
function FirstStarted(list)
    for _, name in ipairs(list) do
        if started(name) then return name end
    end
end

-- Lookups
FishById, RarityById, RodByItem, BaitByItem = {}, {}, {}, {}
for i, r in ipairs(Config.Rarities) do
    r.index = i
    RarityById[r.id] = r
end
for i, f in ipairs(Fish) do
    f.index = i
    f.item = 'fish_' .. f.id
    f.avgWeight = (f.weight[1] + f.weight[2]) / 2
    FishById[f.id] = f
end
for i, r in ipairs(Config.Rods) do r.index = i; RodByItem[r.item] = r end
for i, b in ipairs(Config.Baits) do b.index = i; BaitByItem[b.item] = b end

-- Label in the active locale, falling back to the one in fish.lua / config.lua.
function FishLabel(f)
    local key = 'fish_' .. f.id
    local s = L(key)
    return s ~= key and s or f.label
end

function ItemLabel(def)
    local s = L(def.item)
    return s ~= def.item and s or def.label
end

function LevelForXp(xp)
    local level = 1
    for i, need in ipairs(Config.Levels) do
        if xp >= need then level = i end
    end
    return level
end

-- XP still missing for the next level, and the progress (0-1) inside the current one.
function LevelProgress(xp)
    local level = LevelForXp(xp)
    local from = Config.Levels[level]
    local to = Config.Levels[level + 1]
    if not to then return level, 1, 0 end
    return level, (xp - from) / (to - from), to - xp
end

-- Water type at a point: the first config zone that contains it, else sea or river by height.
function ZoneAt(coords, waterZ)
    for _, z in ipairs(Config.Zones) do
        local dx, dy = coords.x - z.coords.x, coords.y - z.coords.y
        if dx * dx + dy * dy <= z.radius * z.radius then return z.type, z.label end
    end
    if (waterZ or coords.z) < Config.SeaLevel then return 'sea' end
    return 'river'
end

function IsNight(hour)
    return hour < 6 or hour >= 20
end
