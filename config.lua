Config = {}

-- Framework: 'auto' detects es_extended, qbx_core or qb-core. Force one with 'esx', 'qbx' or 'qb'.
-- Framework: 'auto' detecta es_extended, qbx_core o qb-core. Fuerza uno con 'esx', 'qbx' o 'qb'.
Config.Framework = 'auto'

-- Inventory: 'auto' uses the first one found (see bridge/server/inventory.lua), or force one:
-- 'ox_inventory', 'qb-inventory', 'ps-inventory', 'qs-inventory', 'origen_inventory', 'codem-inventory',
-- 'core_inventory', 'tgiann-inventory', 'framework' or 'custom' (fill Config.CustomInventory below).
-- Inventario: 'auto' usa el primero que encuentre, o fuerza uno de la lista.
Config.Inventory = 'auto'

-- Print every rejected action and its reason in the server console.
-- Imprime en la consola cada acción rechazada y el motivo.
Config.Debug = false

-- Language: 'en' or 'es' (add yours in locales/). / Idioma: 'en' o 'es'.
Config.Locale = 'en'

-- How players talk to the shop and market NPCs: 'auto' (ox_target > qb-target > textui), 'ox_target', 'qb-target' or 'textui'.
-- Cómo se habla con los NPC: 'auto', 'ox_target', 'qb-target' o 'textui'.
Config.Interaction = 'auto'

-- Notifications: 'ox_lib', 'framework', 'okokNotify' or 'custom'. / Notificaciones.
Config.Notify = 'ox_lib'

-- Command: '/fishing' opens the journal. Admins (ace below) also get:
-- /fishing give <id> <species> [weight] · /fishing resetjournal <id> · /fishing debug
-- Comando: '/fishing' abre el diario. Los admins también tienen give, resetjournal y debug.
Config.Command = 'fishing'
-- server.cfg: add_ace group.admin croqu3ta_fishing.admin allow
Config.AdminAce = 'croqu3ta_fishing.admin'

-- Accounts that pay in the shop, in order; account that receives market sales.
-- 'money' and 'cash' both mean cash on every framework.
-- Cuentas que pagan en la tienda, en orden; cuenta que cobra las ventas.
Config.PayFrom = { 'money', 'bank' }
Config.SellTo = 'money'

-- Casting / Lanzar
Config.Cast = {
    minDistance = 4.0,   -- meters in front of the player at zero power
    maxDistance = 22.0,  -- meters at full power
    biteMin = 5000,      -- ms, before the bait multiplier
    biteMax = 20000,
    reactionTime = 1800, -- ms to press after the bite before the fish leaves
    pendingTimeout = 120000, -- ms a cast stays valid on the server
    maxMoveDistance = 12.0, -- meters the player may move between cast and catch
}

-- Minigame difficulty by rarity. zone: size of the safe zone (0-1). pull: how hard the fish fights.
-- minTime: the server rejects a catch faster than this (ms, after the bite). snap: ms in the red before the line breaks.
-- Dificultad del minijuego por rareza.
Config.Rarities = {
    { id = 'common',    weight = 60, xp = 10,  zone = 0.34, pull = 0.45, minTime = 2500, snap = 1600 },
    { id = 'uncommon',  weight = 25, xp = 20,  zone = 0.30, pull = 0.60, minTime = 3000, snap = 1400 },
    { id = 'rare',      weight = 10, xp = 45,  zone = 0.26, pull = 0.80, minTime = 3500, snap = 1200 },
    { id = 'epic',      weight = 4,  xp = 100, zone = 0.22, pull = 1.00, minTime = 4500, snap = 1000 },
    { id = 'legendary', weight = 1,  xp = 250, zone = 0.18, pull = 1.25, minTime = 5500, snap = 900 },
}

-- Rods: item name -> stats. tolerance widens the safe zone and slows the snap; rare adds rarity chance.
-- Cañas: tolerance amplía la zona segura; rare suma probabilidad de rareza.
Config.Rods = {
    { item = 'fishing_rod_basic',  label = 'Basic Rod',  price = 150,  level = 1, tolerance = 1.00, rare = 0.00 },
    { item = 'fishing_rod_carbon', label = 'Carbon Rod', price = 850,  level = 4, tolerance = 1.20, rare = 0.15 },
    { item = 'fishing_rod_pro',    label = 'Pro Rod',    price = 2600, level = 8, tolerance = 1.40, rare = 0.35 },
}

-- Baits, used best first. bite multiplies the waiting time; rare adds rarity chance. One is used per cast.
-- Cebos: se usa el mejor que tengas. bite multiplica la espera.
Config.Baits = {
    { item = 'fishing_bait_lure',   label = 'Lure',   price = 40, level = 6, bite = 0.65, rare = 0.25 },
    { item = 'fishing_bait_shrimp', label = 'Shrimp', price = 15, level = 3, bite = 0.80, rare = 0.10 },
    { item = 'fishing_bait_worm',   label = 'Worm',   price = 5,  level = 1, bite = 1.00, rare = 0.00 },
}

-- Total XP needed for each level (index = level). / XP total para cada nivel.
Config.Levels = { 0, 100, 250, 450, 700, 1000, 1400, 1900, 2500, 3200, 4000, 5000 }

-- Market / Mercado
Config.Market = {
    dailySwing = 0.20,    -- prices move up to ±20% each day (same for every player, changes at midnight server time)
    fishOfTheDayBonus = 0.50, -- +50% for the fish of the day
}

-- Zones change the fish table. Any water works outside them: sea below Config.SeaLevel, river above it.
-- radius in meters. Check the coordinates on your map with /fishing debug.
-- Las zonas cambian la tabla de peces. Fuera de ellas: mar por debajo de SeaLevel, río por encima.
Config.SeaLevel = 2.0
Config.Zones = {
    { type = 'pier', label = 'Del Perro Pier', coords = vec3(-1838.0, -1250.0, 8.6), radius = 140.0 },
    { type = 'pier', label = 'Paleto Pier',    coords = vec3(-275.0, 6635.0, 7.4),   radius = 90.0 },
    { type = 'lake', label = 'Alamo Sea',      coords = vec3(1300.0, 4000.0, 30.0),  radius = 1100.0 },
    { type = 'lake', label = 'Land Act Reservoir', coords = vec3(1900.0, 230.0, 162.0), radius = 280.0 },
}

-- Bait shop and fish market NPCs. Remove `blip` to hide it.
-- NPC de la tienda de cebos y del mercado. Comprueba las coordenadas en tu mapa.
Config.Shops = {
    { label = 'Bait Shop', coords = vec4(-1599.6, -1052.4, 13.0, 50.0), ped = 'a_m_m_hillbilly_01',
      blip = { sprite = 68, color = 0, scale = 0.7 } },
}
Config.Markets = {
    { label = 'Fish Market', coords = vec4(-1593.7, -1046.2, 13.0, 50.0), ped = 's_m_m_linecook',
      blip = { sprite = 356, color = 0, scale = 0.7 } },
}

-- Distance (meters) at which the TextUI / target appears.
Config.InteractDistance = 2.5

-- Optional hooks for systems we don't support out of the box.
-- Client side. Replace with your notification export.
Config.CustomNotify = function(message, type) lib.notify({ description = message, type = type }) end
-- Server side. Only used with Config.Inventory = 'custom'. See bridge/server/inventory.lua for what each must return.
Config.CustomInventory = {
    addItem = function(src, item, count, metadata) return false end,
    removeItem = function(src, item, count, slot) return false end,
    count = function(src, item) return 0 end,
    canCarry = function(src, item, count) return true end,
    -- list of { name, count, slot, metadata } for the given item names
    list = function(src, names) return {} end,
}
