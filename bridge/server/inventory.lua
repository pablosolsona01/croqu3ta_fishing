-- Server inventory bridge. Signatures verified in docs/BRIDGES.md (paid inventories from vendor docs only).
-- Fish metadata keys: fish_weight (kg), fish_size (cm), description. Never `weight`: ox_inventory adds it to the item weight.
Inv = { name = nil, metadata = false }

-- Detection order. tgiann and qs also answer to framework calls, so they go before the framework default.
local RESOURCES = {
    'ox_inventory', 'qb-inventory', 'ps-inventory', 'qs-inventory', 'origen_inventory',
    'codem-inventory', 'core_inventory', 'tgiann-inventory',
}

-- Inventories that keep per-item metadata, so each fish keeps its own weight.
local WITH_METADATA = {
    ox_inventory = true, ['qb-inventory'] = true, ['ps-inventory'] = true, ['qs-inventory'] = true,
    origen_inventory = true, ['codem-inventory'] = true, core_inventory = true, ['tgiann-inventory'] = true,
}

local ex

function Inv.init()
    if Config.Inventory ~= 'auto' then
        Inv.name = Config.Inventory
    else
        Inv.name = FirstStarted(RESOURCES) or 'framework'
    end
    Inv.metadata = WITH_METADATA[Inv.name] == true
    if Inv.name ~= 'framework' and Inv.name ~= 'custom' then ex = exports[Inv.name] end
    print(('[%s] inventory: %s, framework: %s'):format(RES, Inv.name, tostring(Fw.name)))
end

local custom = function() return Config.CustomInventory end

local function esxPlayer(src)
    return Fw.name == 'esx' and Fw.player(src) or nil
end

-- Framework default inventory (QBCore / Qbox without a supported inventory resource).
local function qbPlayer(src)
    return Fw.name ~= 'esx' and Fw.player(src) or nil
end

function Inv.count(src, item)
    local n = Inv.name
    if n == 'custom' then return custom().count(src, item) or 0 end
    if n == 'ox_inventory' then return ex:GetItemCount(src, item) or 0 end
    if n == 'qb-inventory' then return ex:GetItemCount(src, item) or 0 end
    if n == 'ps-inventory' then
        local total = 0
        for _, s in ipairs(ex:GetItemsByName(src, item) or {}) do total = total + (s.amount or 0) end
        return total
    end
    if n == 'qs-inventory' then return ex:GetItemTotalAmount(src, item) or 0 end
    if n == 'origen_inventory' then return ex:getItemCount(src, item) or 0 end
    if n == 'codem-inventory' then return ex:GetItemsTotalAmount(src, item) or 0 end
    if n == 'core_inventory' then return ex:getItemCount(src, item) or 0 end
    if n == 'tgiann-inventory' then return ex:GetItemCount(src, item, nil, false) or 0 end
    local xp = esxPlayer(src)
    if xp then
        local it = xp.getInventoryItem(item)
        return it and it.count or 0
    end
    local p = qbPlayer(src)
    if p then
        local total = 0
        for _, s in pairs(p.PlayerData.items or {}) do
            if s.name == item then total = total + (s.amount or 0) end
        end
        return total
    end
    return 0
end

function Inv.canCarry(src, item, count)
    local n = Inv.name
    if n == 'custom' then return custom().canCarry(src, item, count) ~= false end
    if n == 'ox_inventory' then return ex:CanCarryItem(src, item, count) == true end
    if n == 'qb-inventory' then return (ex:CanAddItem(src, item, count)) == true end
    if n == 'qs-inventory' then return ex:CanCarryItem(src, item, count) ~= false end
    if n == 'origen_inventory' then return ex:canCarryItem(src, item, count) ~= false end
    if n == 'core_inventory' then return ex:canCarry(src, item, count) ~= false end
    if n == 'tgiann-inventory' then return ex:CanCarryItem(src, item, count) ~= false end
    -- ps-inventory and codem-inventory have no carry check: AddItem returns false when full.
    if n == 'ps-inventory' or n == 'codem-inventory' then return true end
    local xp = esxPlayer(src)
    if xp then return xp.canCarryItem(item, count) == true end
    return true
end

function Inv.add(src, item, count, metadata)
    local n = Inv.name
    if n == 'custom' then return custom().addItem(src, item, count, metadata) ~= false end
    if n == 'ox_inventory' then return (ex:AddItem(src, item, count, metadata)) == true end
    if n == 'qb-inventory' or n == 'ps-inventory' then
        local ok = ex:AddItem(src, item, count, nil, metadata, 'croqu3ta_fishing')
        if ok and n == 'qb-inventory' then
            local qb = Fw.qb()
            local def = qb and qb.Shared.Items[item]
            if def then TriggerClientEvent('qb-inventory:client:ItemBox', src, def, 'add', count) end
        end
        return ok == true
    end
    if n == 'qs-inventory' or n == 'codem-inventory' or n == 'tgiann-inventory' then
        return ex:AddItem(src, item, count, nil, metadata) ~= false
    end
    if n == 'origen_inventory' then return ex:addItem(src, item, count, metadata) ~= false end
    if n == 'core_inventory' then return ex:addItem(src, item, count, metadata) ~= false end
    local xp = esxPlayer(src)
    if xp then
        -- ESX 1.13 default inventory: no metadata, no return value, no weight check (done by canCarry first).
        if not xp.canCarryItem(item, count) then return false end
        xp.addInventoryItem(item, count)
        return true
    end
    local p = qbPlayer(src)
    if p then return p.Functions.AddItem(item, count, nil, metadata) ~= false end
    return false
end

-- slot: optional, from Inv.list.
function Inv.remove(src, item, count, slot)
    local n = Inv.name
    if n == 'custom' then return custom().removeItem(src, item, count, slot) ~= false end
    if n == 'ox_inventory' then return (ex:RemoveItem(src, item, count, nil, slot)) == true end
    if n == 'qb-inventory' then return ex:RemoveItem(src, item, count, slot, 'croqu3ta_fishing') == true end
    if n == 'ps-inventory' then return ex:RemoveItem(src, item, count, slot) == true end
    if n == 'qs-inventory' or n == 'codem-inventory' or n == 'tgiann-inventory' then
        return ex:RemoveItem(src, item, count, slot) ~= false
    end
    if n == 'origen_inventory' then return ex:removeItem(src, item, count, nil, slot) ~= false end
    if n == 'core_inventory' then return ex:removeItem(src, item, count) ~= false end
    local xp = esxPlayer(src)
    if xp then
        if Inv.count(src, item) < count then return false end
        xp.removeInventoryItem(item, count)
        return true
    end
    local p = qbPlayer(src)
    if p then return p.Functions.RemoveItem(item, count, slot) ~= false end
    return false
end

-- Every stack of the given items: { name, count, slot, metadata }. Inventories without a documented
-- slot listing return one entry per item with its total count and no metadata (average weight is used).
function Inv.list(src, names)
    local n = Inv.name
    if n == 'custom' then return custom().list(src, names) or {} end
    local out = {}
    if n == 'ox_inventory' then
        for _, name in ipairs(names) do
            for _, s in ipairs(ex:Search(src, 'slots', name) or {}) do
                out[#out + 1] = { name = s.name, count = s.count, slot = s.slot, metadata = s.metadata }
            end
        end
        return out
    end
    if n == 'qb-inventory' or n == 'ps-inventory' then
        for _, name in ipairs(names) do
            for _, s in ipairs(ex:GetItemsByName(src, name) or {}) do
                out[#out + 1] = { name = s.name, count = s.amount, slot = s.slot, metadata = s.info }
            end
        end
        return out
    end
    local p = Inv.name == 'framework' and qbPlayer(src)
    if p then
        for _, s in pairs(p.PlayerData.items or {}) do
            for _, name in ipairs(names) do
                if s.name == name then
                    out[#out + 1] = { name = s.name, count = s.amount, slot = s.slot, metadata = s.info }
                end
            end
        end
        return out
    end
    for _, name in ipairs(names) do
        local c = Inv.count(src, name)
        if c > 0 then out[#out + 1] = { name = name, count = c } end
    end
    return out
end

-- Usable items go through the framework on every inventory (ox, qs, codem, core and tgiann call it).
function Inv.registerUsable(item, fn)
    if Fw.name == 'esx' then
        Fw.esx().RegisterUsableItem(item, function(source) fn(source) end)
    elseif Fw.name == 'qbx' then
        exports.qbx_core:CreateUseableItem(item, function(source) fn(source) end)
    elseif Fw.name == 'qb' then
        Fw.qb().Functions.CreateUseableItem(item, function(source) fn(source) end)
    end
end
