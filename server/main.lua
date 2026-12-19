-- Server authority: the server rolls every fish, checks every catch, sets every price.
-- The client only reports where it cast and whether the minigame was won.

local pending = {}  -- src -> the cast in progress
local lastAction = {} -- src -> { [action] = GetGameTimer() }
local stats = {}    -- owner -> { xp, total }
local forced = {}   -- src -> species id for the next cast (admin, for recordings and tests)
local current = '?' -- callback being handled, for debug output

local function fail(key, vars)
    if Config.Debug then print(('[%s] %s rejected: %s'):format(RES, current, key)) end
    return { ok = false, message = L(key, vars) }
end

local function register(name, fn)
    lib.callback.register(RES .. ':' .. name, function(src, ...)
        if Config.Debug then current = ('%s by %s'):format(name, src) end
        return fn(src, ...)
    end)
end

local function throttled(src, action, ms)
    local now = GetGameTimer()
    local t = lastAction[src]
    if not t then t = {}; lastAction[src] = t end
    if t[action] and now - t[action] < ms then return true end
    t[action] = now
    return false
end

local function pedCoords(src)
    local ped = GetPlayerPed(src)
    if ped == 0 then return nil end
    return GetEntityCoords(ped)
end

local function nearPoint(src, coords, extra)
    local pos = pedCoords(src)
    if not pos then return false end
    return #(pos - vec3(coords.x, coords.y, coords.z)) <= Config.InteractDistance + (extra or 5.0)
end

local function getStats(owner)
    if not stats[owner] then stats[owner] = Db.player(owner) end
    return stats[owner]
end

local function round(n, places)
    local m = 10 ^ (places or 0)
    return math.floor(n * m + 0.5) / m
end

local function hasValue(list, value)
    for _, v in ipairs(list) do if v == value then return true end end
    return false
end

-- ---------------------------------------------------------------- market prices

-- Deterministic pseudo-random number in [0, 1) from integers, so every player sees the same daily prices.
local function hash01(a, b)
    local x = (a * 73856093 ~ b * 19349663) & 0x7FFFFFFF
    for _ = 1, 3 do
        x = (x ~ (x << 13)) & 0x7FFFFFFF
        x = x ~ (x >> 17)
        x = (x ~ (x << 5)) & 0x7FFFFFFF
    end
    return (x % 100000) / 100000
end

local function dayKey(offset)
    return tonumber(os.date('%Y%m%d', os.time() - (offset or 0) * 86400))
end

local function multiplier(fish, offset)
    local swing = Config.Market.dailySwing
    return 1 + (hash01(dayKey(offset), fish.index) * 2 - 1) * swing
end

local function fishOfDay(offset)
    local pool = {}
    for _, f in ipairs(Fish) do
        if f.rarity ~= 'legendary' then pool[#pool + 1] = f end
    end
    return pool[math.floor(hash01(dayKey(offset), 7919) * #pool) + 1]
end

local function unitPrice(fish, weight, offset)
    local price = fish.price * ((weight or fish.avgWeight) / fish.avgWeight) * multiplier(fish, offset)
    if fishOfDay(offset) == fish then price = price * (1 + Config.Market.fishOfTheDayBonus) end
    return math.max(1, math.floor(price + 0.5))
end

-- ---------------------------------------------------------------- rolling a fish

local function pickRarity(bonus)
    local total, weights = 0, {}
    for i, r in ipairs(Config.Rarities) do
        local w = r.weight * (1 + bonus * (i - 1))
        weights[i] = w
        total = total + w
    end
    local roll = math.random() * total
    for i, w in ipairs(weights) do
        roll = roll - w
        if roll <= 0 then return i end
    end
    return 1
end

local function eligible(f, zone, night, raining)
    if not hasValue(f.zones, zone) then return false end
    if f.time == 'day' and night then return false end
    if f.time == 'night' and not night then return false end
    if f.rain and not raining then return false end
    return true
end

-- Picks a species for the zone and conditions; steps down in rarity when none fits.
local function rollFish(zone, night, raining, bonus)
    for i = pickRarity(bonus), 1, -1 do
        local rarity = Config.Rarities[i].id
        local pool = {}
        for _, f in ipairs(Fish) do
            if f.rarity == rarity and eligible(f, zone, night, raining) then pool[#pool + 1] = f end
        end
        if #pool > 0 then return pool[math.random(#pool)] end
    end
    return Fish[1]
end

-- Heavier fish are rarer: the roll is skewed toward the low end of the range.
local function rollSize(f)
    local u = math.random() ^ 1.8
    local weight = round(f.weight[1] + (f.weight[2] - f.weight[1]) * u, 2)
    local s = u ^ 0.6 * (0.92 + math.random() * 0.08)
    local size = math.floor(f.size[1] + (f.size[2] - f.size[1]) * s + 0.5)
    return weight, size
end

-- ---------------------------------------------------------------- fishing

local function bestBait(src, level)
    for _, b in ipairs(Config.Baits) do
        if b.level <= level and Inv.count(src, b.item) > 0 then return b end
    end
end

-- data: { rod = item, target = {x,y,z}, waterZ, hour, raining }
register('cast', function(src, data)
    if throttled(src, 'cast', 1500) then return fail('err_slow_down') end
    if type(data) ~= 'table' or type(data.target) ~= 'table' then return fail('err_invalid') end
    local p = pending[src]
    if p and GetGameTimer() - p.castAt < Config.Cast.pendingTimeout then return fail('err_busy') end
    pending[src] = nil

    local rod = RodByItem[data.rod]
    if not rod or Inv.count(src, rod.item) < 1 then return fail('err_no_rod') end
    local owner = Fw.ownerId(src)
    if not owner then return fail('err_invalid') end
    local level = LevelForXp(getStats(owner).xp)
    if rod.level > level then return fail('err_rod_level', { level = rod.level }) end

    local tx, ty, tz = tonumber(data.target.x), tonumber(data.target.y), tonumber(data.target.z)
    local pos = pedCoords(src)
    if not tx or not ty or not tz or not pos then return fail('err_invalid') end
    local target = vec3(tx, ty, tz)
    if #(pos.xy - target.xy) > Config.Cast.maxDistance + 6.0 then return fail('err_too_far') end

    local bait = bestBait(src, level)
    if not bait then return fail('err_no_bait') end
    if not Inv.remove(src, bait.item, 1) then return fail('err_no_bait') end

    local hour = math.floor(tonumber(data.hour) or 12) % 24
    local zone = ZoneAt(tonumber(data.waterZ))
    local fish = rollFish(zone, IsNight(hour), data.raining == true, rod.rare + bait.rare)
    if forced[src] then fish, forced[src] = FishById[forced[src]], nil end
    local weight, size = rollSize(fish)
    local rarity = RarityById[fish.rarity]
    local biteIn = math.floor(math.random(Config.Cast.biteMin, Config.Cast.biteMax) * bait.bite)
    local now = GetGameTimer()

    pending[src] = {
        fish = fish, weight = weight, size = size, rarity = rarity,
        castAt = now, biteAt = now + biteIn, from = pos,
    }
    if Config.Debug then
        print(('[%s] %s cast in %s: %s %.2f kg, bite in %d ms'):format(RES, src, zone, fish.id, weight, biteIn))
    end
    return {
        ok = true,
        biteIn = biteIn,
        zone = zone,
        rarity = rarity.id,
        difficulty = {
            zone = math.min(0.6, rarity.zone * rod.tolerance),
            pull = rarity.pull,
            snap = math.floor(rarity.snap * rod.tolerance),
        },
    }
end)

-- The player struck after the bite.
register('strike', function(src)
    local p = pending[src]
    if not p then return fail('err_no_cast') end
    local now = GetGameTimer()
    if now < p.biteAt - 500 then pending[src] = nil; return fail('fish_escaped') end
    if now > p.biteAt + Config.Cast.reactionTime + 1500 then pending[src] = nil; return fail('too_late') end
    p.struckAt = now
    return { ok = true }
end)

register('lose', function(src)
    pending[src] = nil
    return { ok = true }
end)

register('catch', function(src)
    if throttled(src, 'catch', 1000) then return fail('err_slow_down') end
    local p = pending[src]
    if not p or not p.struckAt then return fail('err_no_cast') end
    pending[src] = nil
    local now = GetGameTimer()
    if now - p.struckAt < p.rarity.minTime then return fail('err_invalid') end
    local pos = pedCoords(src)
    if not pos or #(pos - p.from) > Config.Cast.maxMoveDistance then return fail('err_too_far') end
    local owner = Fw.ownerId(src)
    if not owner then return fail('err_invalid') end

    local f = p.fish
    if not Inv.canCarry(src, f.item, 1) then return fail('err_full') end
    local metadata = {
        fish_weight = p.weight, fish_size = p.size,
        description = ('%s · %.2f kg · %d cm'):format(L('rarity_' .. f.rarity), p.weight, p.size),
    }
    if not Inv.add(src, f.item, 1, metadata) then return fail('err_full') end

    local s = getStats(owner)
    local before = LevelForXp(s.xp)
    local xp = p.rarity.xp
    local prev = Db.addCatch(owner, f.id, p.weight, xp)
    s.xp, s.total = s.xp + xp, s.total + 1
    local level, progress = LevelProgress(s.xp)

    local record = nil
    if not prev then record = 'first' elseif p.weight > prev then record = 'record' end
    local result = {
        ok = true,
        fish = { id = f.id, rarity = f.rarity, shape = f.shape, time = f.time, rain = f.rain == true },
        weight = p.weight,
        size = p.size,
        value = unitPrice(f, p.weight),
        record = record,
        xp = xp,
        level = level,
        progress = progress,
        levelUp = level > before,
    }
    -- For other resources (leaderboards, logs, webhooks).
    TriggerEvent(RES .. ':caught', src, f.id, p.weight, p.size, f.rarity)
    return result
end)

-- ---------------------------------------------------------------- journal

register('journal', function(src)
    local owner = Fw.ownerId(src)
    if not owner then return fail('err_invalid') end
    local s = getStats(owner)
    local level, progress = LevelProgress(s.xp)
    return { ok = true, level = level, progress = progress, xp = s.xp, total = s.total, entries = Db.journal(owner) }
end)

-- ---------------------------------------------------------------- market

local fishNames = {}
for _, f in ipairs(Fish) do fishNames[#fishNames + 1] = f.item end
local fishByItem = {}
for _, f in ipairs(Fish) do fishByItem[f.item] = f end

local function marketView(src)
    local rows, byId = {}, {}
    for _, e in ipairs(Inv.list(src, fishNames)) do
        local f = fishByItem[e.name]
        if f and e.count > 0 then
            local row = byId[f.id]
            if not row then
                local today, yesterday = unitPrice(f), unitPrice(f, nil, 1)
                row = {
                    id = f.id, rarity = f.rarity, shape = f.shape, count = 0, total = 0, unit = today,
                    trend = today > yesterday and 1 or (today < yesterday and -1 or 0),
                    fod = fishOfDay() == f,
                }
                byId[f.id] = row
                rows[#rows + 1] = row
            end
            local w = e.metadata and tonumber(e.metadata.fish_weight) or nil
            row.count = row.count + e.count
            row.total = row.total + unitPrice(f, w) * e.count
        end
    end
    table.sort(rows, function(a, b) return a.total > b.total end)
    local fod = fishOfDay()
    return { ok = true, rows = rows, fod = fod and fod.id, fodBonus = Config.Market.fishOfTheDayBonus, date = os.date('%d/%m') }
end

local function marketAt(index)
    return Config.Markets[tonumber(index) or 0]
end

register('market', function(src, index)
    local m = marketAt(index)
    if not m or not nearPoint(src, m.coords) then return fail('err_too_far') end
    return marketView(src)
end)

-- species: id to sell every fish of that species, or nil to sell all fish.
register('sell', function(src, index, species)
    if throttled(src, 'sell', 800) then return fail('err_slow_down') end
    local m = marketAt(index)
    if not m or not nearPoint(src, m.coords) then return fail('err_too_far') end
    local names = fishNames
    if species ~= nil then
        local f = FishById[species]
        if not f then return fail('err_invalid') end
        names = { f.item }
    end
    local total, count = 0, 0
    for _, e in ipairs(Inv.list(src, names)) do
        local f = fishByItem[e.name]
        if f and e.count > 0 and Inv.remove(src, e.name, e.count, e.slot) then
            local w = e.metadata and tonumber(e.metadata.fish_weight) or nil
            total = total + unitPrice(f, w) * e.count
            count = count + e.count
        end
    end
    if count == 0 then return fail('no_fish') end
    Fw.addMoney(src, total, Config.SellTo, 'Fish market')
    local view = marketView(src)
    view.message = L('sold', { count = count, total = total })
    return view
end)

-- ---------------------------------------------------------------- shop

local function shopAt(index)
    return Config.Shops[tonumber(index) or 0]
end

local function shopView(src)
    local owner = Fw.ownerId(src)
    if not owner then return fail('err_invalid') end
    local level = LevelForXp(getStats(owner).xp)
    local function row(def, kind)
        return {
            item = def.item, kind = kind, price = def.price, level = def.level, locked = def.level > level,
            tolerance = def.tolerance, rare = def.rare, bite = def.bite,
        }
    end
    local rods, baits = {}, {}
    for _, r in ipairs(Config.Rods) do rods[#rods + 1] = row(r, 'rod') end
    for i = #Config.Baits, 1, -1 do baits[#baits + 1] = row(Config.Baits[i], 'bait') end
    return { ok = true, level = level, rods = rods, baits = baits }
end

register('shop', function(src, index)
    local s = shopAt(index)
    if not s or not nearPoint(src, s.coords) then return fail('err_too_far') end
    return shopView(src)
end)

register('buy', function(src, index, item, amount)
    if throttled(src, 'buy', 600) then return fail('err_slow_down') end
    local s = shopAt(index)
    if not s or not nearPoint(src, s.coords) then return fail('err_too_far') end
    local def = RodByItem[item] or BaitByItem[item]
    if not def then return fail('err_invalid') end
    amount = math.floor(tonumber(amount) or 1)
    if RodByItem[item] then amount = 1 end
    if amount < 1 or amount > 50 then return fail('err_invalid') end
    local owner = Fw.ownerId(src)
    if not owner then return fail('err_invalid') end
    if def.level > LevelForXp(getStats(owner).xp) then return fail('err_level', { level = def.level }) end
    if not Inv.canCarry(src, def.item, amount) then return fail('err_full') end
    local price = def.price * amount
    if not Fw.pay(src, price, Config.PayFrom, 'Bait shop') then return fail('err_no_money') end
    if not Inv.add(src, def.item, amount) then
        Fw.addMoney(src, price, Config.PayFrom[1], 'Bait shop refund')
        return fail('err_full')
    end
    local view = shopView(src)
    view.message = L('bought', { name = (amount > 1 and (amount .. ' x ') or '') .. ItemLabel(def), price = price })
    return view
end)

-- ---------------------------------------------------------------- admin command

local function isAdmin(src)
    return src == 0 or IsPlayerAceAllowed(src, Config.AdminAce)
end

local function reply(src, msg)
    if src == 0 then print(msg) else TriggerClientEvent(RES .. ':notify', src, msg, 'info') end
end

RegisterCommand(Config.Command, function(src, args)
    local sub = args[1]
    if not sub then
        if src > 0 then TriggerClientEvent(RES .. ':openJournal', src) end
        return
    end
    if not isAdmin(src) then return end
    if sub == 'give' then
        local target, f = tonumber(args[2]), FishById[args[3] or '']
        if not target or GetPlayerPed(target) == 0 then return reply(src, L('admin_no_player')) end
        if not f then return reply(src, L('admin_no_species')) end
        local weight, size = rollSize(f)
        local w = tonumber(args[4])
        if w then weight = math.max(f.weight[1], math.min(f.weight[2], round(w, 2))) end
        Inv.add(target, f.item, 1, {
            fish_weight = weight, fish_size = size,
            description = ('%s · %.2f kg · %d cm'):format(L('rarity_' .. f.rarity), weight, size),
        })
        return reply(src, L('admin_given', { name = FishLabel(f), id = target }))
    elseif sub == 'resetjournal' then
        local target = tonumber(args[2])
        local owner = target and Fw.ownerId(target)
        if not owner then return reply(src, L('admin_no_player')) end
        Db.resetJournal(owner)
        stats[owner] = nil
        return reply(src, L('admin_reset', { id = target }))
    elseif sub == 'force' and src > 0 then
        local f = FishById[args[2] or '']
        if not f then return reply(src, L('admin_no_species')) end
        forced[src] = f.id
        return reply(src, L('admin_forced', { name = FishLabel(f) }))
    elseif sub == 'debug' and src > 0 then
        TriggerClientEvent(RES .. ':debug', src)
        return
    end
    reply(src, L('admin_usage', { cmd = Config.Command }))
end, false)

-- ---------------------------------------------------------------- lifecycle

AddEventHandler('playerDropped', function()
    local src = source
    pending[src] = nil
    lastAction[src] = nil
    forced[src] = nil
end)

-- Server export for other resources: fishing level of a player.
exports('getLevel', function(src)
    local owner = Fw.ownerId(src)
    return owner and LevelForXp(getStats(owner).xp) or 1
end)

CreateThread(function()
    Fw.init()
    Inv.init()
    Db.init()
    for _, rod in ipairs(Config.Rods) do
        Inv.registerUsable(rod.item, function(src)
            TriggerClientEvent(RES .. ':useRod', src, rod.item)
        end)
    end
end)
