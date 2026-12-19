--[[
    Fish species. Each one becomes the item `fish_<id>` (see install/ for the item lists).
    Especies. Cada una es el item `fish_<id>` (ver install/).

    rarity: common | uncommon | rare | epic | legendary
    zones:  any of sea, pier, river, lake
    time:   'any', 'day' (06:00-20:00) or 'night'
    rain:   true = only while it rains
    weight: kg range, size: cm range. Heavier fish are rarer inside the range.
    price:  sale price of a fish of average weight; the market scales it by weight.
    shape:  icon in the UI (classic, long, flat, round, eel, shark, tuna, sword, cat, gar)
]]
Fish = {
    -- Common
    { id = 'mackerel',        label = 'Mackerel',          rarity = 'common',    zones = { 'sea', 'pier' },   time = 'any',   weight = { 0.3, 1.2 },  size = { 25, 45 },   price = 18,  shape = 'classic' },
    { id = 'sea_bass',        label = 'Sea Bass',          rarity = 'common',    zones = { 'sea', 'pier' },   time = 'any',   weight = { 0.5, 3.0 },  size = { 30, 60 },   price = 24,  shape = 'classic' },
    { id = 'flounder',        label = 'Flounder',          rarity = 'common',    zones = { 'sea', 'pier' },   time = 'any',   weight = { 0.4, 2.5 },  size = { 25, 50 },   price = 22,  shape = 'flat' },
    { id = 'bluegill',        label = 'Bluegill',          rarity = 'common',    zones = { 'lake', 'river' }, time = 'any',   weight = { 0.1, 0.6 },  size = { 12, 25 },   price = 14,  shape = 'round' },
    { id = 'carp',            label = 'Carp',              rarity = 'common',    zones = { 'lake', 'river' }, time = 'any',   weight = { 1.0, 8.0 },  size = { 35, 80 },   price = 20,  shape = 'classic' },
    { id = 'perch',           label = 'Perch',             rarity = 'common',    zones = { 'lake', 'river' }, time = 'any',   weight = { 0.2, 1.5 },  size = { 15, 40 },   price = 16,  shape = 'round' },
    -- Uncommon
    { id = 'red_snapper',     label = 'Red Snapper',       rarity = 'uncommon',  zones = { 'sea' },           time = 'any',   weight = { 1.0, 7.0 },  size = { 35, 75 },   price = 55,  shape = 'classic' },
    { id = 'halibut',         label = 'Halibut',           rarity = 'uncommon',  zones = { 'sea', 'pier' },   time = 'any',   weight = { 2.0, 15.0 }, size = { 45, 110 },  price = 60,  shape = 'flat' },
    { id = 'mullet',          label = 'Mullet',            rarity = 'uncommon',  zones = { 'pier', 'sea' },   time = 'day',   weight = { 0.5, 3.0 },  size = { 30, 60 },   price = 45,  shape = 'long' },
    { id = 'rainbow_trout',   label = 'Rainbow Trout',     rarity = 'uncommon',  zones = { 'river' },         time = 'any',   weight = { 0.5, 4.0 },  size = { 30, 70 },   price = 50,  shape = 'long' },
    { id = 'catfish',         label = 'Catfish',           rarity = 'uncommon',  zones = { 'lake', 'river' }, time = 'night', weight = { 2.0, 20.0 }, size = { 50, 130 },  price = 58,  shape = 'cat' },
    { id = 'largemouth_bass', label = 'Largemouth Bass',   rarity = 'uncommon',  zones = { 'lake' },          time = 'any',   weight = { 0.8, 5.0 },  size = { 30, 65 },   price = 52,  shape = 'classic' },
    -- Rare
    { id = 'striped_bass',    label = 'Striped Bass',      rarity = 'rare',      zones = { 'sea', 'pier' },   time = 'night', weight = { 2.0, 18.0 }, size = { 50, 120 },  price = 140, shape = 'classic' },
    { id = 'mahi_mahi',       label = 'Mahi-Mahi',         rarity = 'rare',      zones = { 'sea' },           time = 'day',   weight = { 3.0, 20.0 }, size = { 60, 140 },  price = 150, shape = 'long' },
    { id = 'pike',            label = 'Northern Pike',     rarity = 'rare',      zones = { 'lake', 'river' }, time = 'any',   weight = { 2.0, 12.0 }, size = { 50, 120 },  price = 130, shape = 'long' },
    { id = 'salmon',          label = 'King Salmon',       rarity = 'rare',      zones = { 'river' },         time = 'any',   rain = true,    weight = { 4.0, 25.0 }, size = { 60, 130 }, price = 160, shape = 'classic' },
    { id = 'eel',             label = 'Eel',               rarity = 'rare',      zones = { 'river', 'lake' }, time = 'night', weight = { 0.5, 4.0 },  size = { 50, 130 },  price = 135, shape = 'eel' },
    -- Epic
    { id = 'barracuda',       label = 'Barracuda',         rarity = 'epic',      zones = { 'sea', 'pier' },   time = 'day',   weight = { 3.0, 25.0 }, size = { 70, 170 },  price = 420, shape = 'long' },
    { id = 'swordfish',       label = 'Swordfish',         rarity = 'epic',      zones = { 'sea' },           time = 'any',   weight = { 40, 250 },   size = { 150, 400 }, price = 520, shape = 'sword' },
    { id = 'sturgeon',        label = 'Sturgeon',          rarity = 'epic',      zones = { 'river', 'lake' }, time = 'any',   weight = { 10, 90 },    size = { 100, 250 }, price = 480, shape = 'gar' },
    { id = 'golden_trout',    label = 'Golden Trout',      rarity = 'epic',      zones = { 'river' },         time = 'any',   rain = true,    weight = { 0.5, 3.5 }, size = { 30, 60 }, price = 450, shape = 'long' },
    -- Legendary
    { id = 'bluefin_tuna',    label = 'Bluefin Tuna',      rarity = 'legendary', zones = { 'sea' },           time = 'night', weight = { 80, 400 },   size = { 150, 300 }, price = 1800, shape = 'tuna' },
    { id = 'hammerhead',      label = 'Hammerhead Shark',  rarity = 'legendary', zones = { 'sea', 'pier' },   time = 'any',   rain = true,    weight = { 60, 300 }, size = { 200, 450 }, price = 2000, shape = 'shark' },
    { id = 'alligator_gar',   label = 'Alligator Gar',     rarity = 'legendary', zones = { 'lake', 'river' }, time = 'night', weight = { 20, 130 },   size = { 120, 280 }, price = 1700, shape = 'gar' },
}
