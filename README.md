# Croqu3ta Fishing

![Croqu3ta Fishing in game](design/ingame-catch.jpg)

| Reeling | Fishing journal |
| --- | --- |
| ![Reel minigame with the controls on screen](design/ui-reel.png) | ![Fishing journal](design/ui-journal.png) |
| **Bait shop** | **Fish market** |
| ![Bait shop](design/ui-shop.png) | ![Fish market with daily prices](design/ui-market.png) |

A free and open-source fishing script for FiveM, with a minimal, modern UI. It works with **ESX**, **QBCore** and **Qbox**, and with nine inventories, detected on their own.

## Features

- **Fish in any open water.** No zones to set up: the script detects real water in front of you and whether it is the sea or fresh water (lakes, rivers), each with its own fish. Casting onto land never works.
- **24 species, 5 rarities.** Night-only and rain-only fish, and a weight and length for every catch.
- **Tension minigame.** Hold to reel, keep the line in the safe zone, and don't let it snap. Rarer fish fight harder. No cursor needed.
- **Catch card.** Species, rarity, weight, length, value, and "New record". Epic and legendary fish get a slow-motion reveal.
- **Journal.** Every species with its record weight, count and first catch date. Missing species show as silhouettes with a hint of where to find them.
- **Levels.** XP per catch unlocks better rods and bait.
- **Rods and bait.** 3 rods (line tolerance, rare chance) and 3 baits (bite speed, rare chance), sold by an NPC.
- **Fish market.** Prices change every day (±20%), with a "fish of the day" bonus. On inventories with metadata the price follows each fish's weight.
- **Server authority.** The server rolls the fish, checks the timing and position of every catch, sets every price, and rate limits every action. The client never says which fish it caught.
- **Languages.** English and Spanish; add your own in `locales/`.

## Requirements

- [ox_lib](https://github.com/overextended/ox_lib)
- [oxmysql](https://github.com/overextended/oxmysql)

## Install

1. Download the latest release and put the folder in your `resources`. Keep its name: **`croqu3ta_fishing`**.
2. Add the items to your inventory (see below) and copy `install/images/*.png` to your inventory's images folder.
3. Add `ensure croqu3ta_fishing` to `server.cfg`, **after** your framework, inventory, ox_lib and oxmysql.
4. For the admin commands, add `add_ace group.admin croqu3ta_fishing.admin allow` to `server.cfg`.
5. Restart. The script creates its two tables on first start. There is no SQL to import.
6. Check the shop and market coordinates in `config.lua` on your map (`/fishing debug` shows your position, the water ahead and the fish you can catch there).

### Items

| Inventory | File |
| --- | --- |
| ox_inventory (ESX, Qbox) | paste `install/ox_inventory.lua` into `ox_inventory/data/items.lua` |
| qb-inventory, ps-inventory, qs-inventory on QBCore | paste `install/qb-items.lua` into `qb-core/shared/items.lua` |
| codem-inventory | paste `install/qb-items.lua` into `codem-inventory/config/itemlist.lua` |
| qs-inventory on ESX / Qbox | paste `install/qb-items.lua` into `qs-inventory/shared/items.lua` |
| core_inventory, tgiann-inventory | import the ox or qb list from their admin tools |
| ESX default inventory | run `install/esx-items.sql` |

On qb-style inventories fish are `unique`, so every fish keeps its own weight and length.

## Compatibility

> **Tested in game:** ESX Legacy 1.13.4 with ox_lib, oxmysql and ox_inventory. QBCore, Qbox and the other inventories are written against their documented exports but are **not tested in game yet**: please open an issue if something fails.

| System | Supported |
| --- | --- |
| Framework | es_extended, qb-core, qbx_core |
| Inventory | ox_inventory, qb-inventory, ps-inventory, qs-inventory, origen_inventory, codem-inventory, core_inventory, tgiann-inventory, framework default, `custom` |
| Interaction | ox_target, qb-target, key prompt of [Croqu3ta Notify](https://github.com/pablosolsona01/croqu3ta_notify) or ox_lib TextUI |
| Notify | `auto` (default): [Croqu3ta Notify](https://github.com/pablosolsona01/croqu3ta_notify) if running, else okokNotify, ESX / QBCore or ox_lib. Or force one: `croqu3ta`, `ox_lib`, `framework`, `okokNotify`, `custom` |

Fish weight is kept per item on every inventory except the ESX default one, where the average weight of the species is used.

## How to play

| Key | Action |
| --- | --- |
| Use a rod | Start fishing |
| Space (hold) | Set the cast distance, release to cast |
| Space | Strike when a fish bites |
| Space (hold) | Reel: keep the tension in the safe zone |
| X | Reel in and stop fishing |
| `/fishing` | Open the journal |

## Configuration

Every option in `config.lua` has a comment in English and Spanish. Fish live in `fish.lua`.

| Option | What it does |
| --- | --- |
| `Config.Locale` | Language |
| `Config.Rarities` | Chance, XP and minigame difficulty of each rarity |
| `Config.Rods`, `Config.Baits` | Price, level and stats |
| `Config.Levels` | XP needed for each level |
| `Config.Market` | Daily price swing and fish of the day bonus |
| `Config.SeaLevel` | Water at or below this height is the sea, higher water is a lake |
| `Config.Shops`, `Config.Markets` | NPCs and blips |

Admin commands (ace `croqu3ta_fishing.admin`): `/fishing give <id> <species> [weight]`, `/fishing resetjournal <id>`, `/fishing force <species>` (your next cast hooks that species, for tests and recordings), `/fishing debug`.

## For developers

```lua
-- server: a player caught a fish
AddEventHandler('croqu3ta_fishing:caught', function(source, species, weight, size, rarity) end)

-- server: fishing level of a player
local level = exports.croqu3ta_fishing:getLevel(source)
```

## Croqu3ta Fishing Pro

Boats and deep-sea fishing, tournaments with a server leaderboard, legendary fish events, aquarium and trophy wall for housing, fishing crews, a fish auction, daily missions and Discord webhooks.

## License

Fonts: Barlow Condensed and Inter, served from `html/fonts/` under the SIL Open Font License 1.1 (see `html/fonts/OFL-*.txt`).

Code: [GPL-3.0](LICENSE). You may use, change and share it, but changed versions must stay open source under the same license.
