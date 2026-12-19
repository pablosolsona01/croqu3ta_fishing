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

-- Notifications: 'auto' (Croqu3ta Notify if started; else okokNotify, ESX/QBCore or ox_lib, whichever it finds), 'croqu3ta', 'ox_lib', 'framework', 'okokNotify' or 'custom'.
-- Key prompts: 'auto', 'croqu3ta' or 'ox_lib'. Free Croqu3ta Notify: https://github.com/pablosolsona01/croqu3ta_notify
-- Notificaciones y avisos de tecla.
Config.Notify = 'auto'
Config.TextHelp = 'auto'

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
    reactionTime = 2500, -- ms to press after the bite before the fish leaves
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

-- Water type is detected, there are no fishing zones: you can fish in any open water.
-- Water at or below this height (meters) is the sea; higher water is a lake (fresh water).
-- El tipo de agua se detecta solo: mar si está a esta altura o menos, lago si está más alta.
Config.SeaLevel = 2.0

-- Highest the player may stand above the water surface (piers, bridges, cliffs).
-- Altura máxima sobre el agua desde la que se puede pescar.
Config.MaxHeightAboveWater = 25.0

-- Bait shop and fish market NPCs. Remove `blip` to hide it.
-- NPC de la tienda de cebos y del mercado. Comprueba las coordenadas en tu mapa.
Config.Shops = {
    { label = 'Bait Shop', coords = vec4(-1830.26, -1245.47, 13.00, 59.53), ped = 'a_m_m_hillbilly_01',
      blip = { sprite = 68, color = 0, scale = 0.7 } },
}
Config.Markets = {
    { label = 'Fish Market', coords = vec4(-1828.39, -1245.32, 13.00, 345.83), ped = 's_m_m_linecook',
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
