-- NUI bridge for the panels (journal, market, shop). The fishing HUD messages are sent from client/fishing.lua.
Nui = { focused = false, place = nil }

local function catalog()
    local fish = {}
    for _, f in ipairs(Fish) do
        fish[#fish + 1] = {
            id = f.id, name = FishLabel(f), rarity = f.rarity, zones = f.zones, time = f.time,
            rain = f.rain == true, shape = f.shape,
        }
    end
    local items = {}
    for _, r in ipairs(Config.Rods) do items[r.item] = ItemLabel(r) end
    for _, b in ipairs(Config.Baits) do items[b.item] = ItemLabel(b) end
    return { fish = fish, items = items, rarities = (function()
        local out = {}
        for _, r in ipairs(Config.Rarities) do out[#out + 1] = r.id end
        return out
    end)() }
end

local function show(panel, data)
    Nui.focused = true
    SetNuiFocus(true, true)
    SendNUIMessage({
        action = 'open', panel = panel, data = data, catalog = catalog(), locale = LocaleTable(),
        clock = ('%02d:%02d'):format(GetClockHours(), GetClockMinutes()),
    })
end

function Nui.close()
    if not Nui.focused then return end
    Nui.focused, Nui.place = false, nil
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })
end

local function call(name, ...)
    return lib.callback.await(RES .. ':' .. name, false, ...)
end

function Nui.openJournal()
    if Nui.focused or Fishing.active then return end
    local res = call('journal')
    if not res or not res.ok then return Notify(res and res.message or L('err_invalid'), 'error') end
    show('journal', res)
end

function Nui.openMarket(index)
    if Nui.focused or Fishing.active then return end
    local res = call('market', index)
    if not res or not res.ok then return Notify(res and res.message or L('err_invalid'), 'error') end
    Nui.place = index
    show('market', res)
end

function Nui.openShop(index)
    if Nui.focused or Fishing.active then return end
    local res = call('shop', index)
    if not res or not res.ok then return Notify(res and res.message or L('err_invalid'), 'error') end
    Nui.place = index
    show('shop', res)
end

RegisterNetEvent(RES .. ':openJournal', Nui.openJournal)

RegisterNUICallback('close', function(_, cb)
    Nui.close()
    cb({ ok = true })
end)

RegisterNUICallback('sell', function(data, cb)
    if not Nui.place then return cb({ ok = false }) end
    local species = data and type(data.species) == 'string' and data.species or nil
    cb(call('sell', Nui.place, species) or { ok = false })
end)

RegisterNUICallback('buy', function(data, cb)
    if not Nui.place or type(data) ~= 'table' then return cb({ ok = false }) end
    cb(call('buy', Nui.place, tostring(data.item or ''), tonumber(data.amount) or 1) or { ok = false })
end)

AddEventHandler('onResourceStop', function(name)
    if name == RES and Nui.focused then SetNuiFocus(false, false) end
end)
