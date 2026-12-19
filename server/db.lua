-- Storage: two tables of our own, created on first start. Nothing else in the database is touched.
Db = {}

function Db.init()
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `croqu3ta_fishing_players` (
            `identifier` VARCHAR(64) NOT NULL,
            `xp` INT UNSIGNED NOT NULL DEFAULT 0,
            `total_catches` INT UNSIGNED NOT NULL DEFAULT 0,
            PRIMARY KEY (`identifier`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]])
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `croqu3ta_fishing_journal` (
            `identifier` VARCHAR(64) NOT NULL,
            `species` VARCHAR(32) NOT NULL,
            `count` INT UNSIGNED NOT NULL DEFAULT 0,
            `record_weight` DECIMAL(8,2) NOT NULL DEFAULT 0,
            `first_caught_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
            PRIMARY KEY (`identifier`, `species`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]])
end

-- { xp, total } (zeros for a new player).
function Db.player(owner)
    local row = MySQL.single.await('SELECT xp, total_catches FROM croqu3ta_fishing_players WHERE identifier = ?', { owner })
    if not row then return { xp = 0, total = 0 } end
    return { xp = row.xp, total = row.total_catches }
end

-- species -> { count, record, first } for one player.
function Db.journal(owner)
    local rows = MySQL.query.await(
        'SELECT species, `count`, record_weight, UNIX_TIMESTAMP(first_caught_at) AS first FROM croqu3ta_fishing_journal WHERE identifier = ?',
        { owner }
    ) or {}
    local out = {}
    for _, r in ipairs(rows) do
        out[r.species] = { count = r.count, record = tonumber(r.record_weight) or 0, first = r.first }
    end
    return out
end

-- Records one catch: XP, total and the journal entry. Returns the previous record weight (nil if first catch).
function Db.addCatch(owner, species, weight, xp)
    local prev = MySQL.scalar.await(
        'SELECT record_weight FROM croqu3ta_fishing_journal WHERE identifier = ? AND species = ?', { owner, species }
    )
    MySQL.prepare.await([[
        INSERT INTO croqu3ta_fishing_players (identifier, xp, total_catches) VALUES (?, ?, 1)
        ON DUPLICATE KEY UPDATE xp = xp + VALUES(xp), total_catches = total_catches + 1
    ]], { owner, xp })
    MySQL.prepare.await([[
        INSERT INTO croqu3ta_fishing_journal (identifier, species, `count`, record_weight) VALUES (?, ?, 1, ?)
        ON DUPLICATE KEY UPDATE `count` = `count` + 1, record_weight = GREATEST(record_weight, VALUES(record_weight))
    ]], { owner, species, weight })
    return prev and tonumber(prev) or nil
end

function Db.resetJournal(owner)
    MySQL.query.await('DELETE FROM croqu3ta_fishing_journal WHERE identifier = ?', { owner })
    MySQL.query.await('DELETE FROM croqu3ta_fishing_players WHERE identifier = ?', { owner })
end
