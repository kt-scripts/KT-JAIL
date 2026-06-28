DB = DB or {}

local TABLE_NAME = Config.DatabaseTable

function DB.Init()
    local ok, err = pcall(function()
        MySQL.Sync.execute([[
            CREATE TABLE IF NOT EXISTS `]] .. TABLE_NAME .. [[` (
                `identifier` VARCHAR(64) NOT NULL,
                `name` VARCHAR(64) NOT NULL DEFAULT '',
                `remaining` INT NOT NULL DEFAULT 0,
                `reason` VARCHAR(255) NOT NULL DEFAULT '-',
                `jailed_by` VARCHAR(64) NOT NULL DEFAULT '',
                `jailed_at` INT NOT NULL DEFAULT 0,
                PRIMARY KEY (`identifier`)
            )
        ]])
    end)

    if not ok then
        print('[jailsystem] DB.Init Fehler: ' .. tostring(err))
    end

    return ok
end

function DB.LoadAll()
    local ok, rows = pcall(function()
        return MySQL.Sync.fetchAll('SELECT * FROM `' .. TABLE_NAME .. '`')
    end)

    if not ok or not rows then
        print('[jailsystem] DB.LoadAll Fehler: ' .. tostring(rows))
        return {}
    end

    return rows
end

function DB.Upsert(identifier, data)
    local ok, err = pcall(function()
        MySQL.Sync.execute(
            'INSERT INTO `' .. TABLE_NAME .. '` (identifier, name, remaining, reason, jailed_by, jailed_at) ' ..
            'VALUES (@identifier, @name, @remaining, @reason, @jailed_by, @jailed_at) ' ..
            'ON DUPLICATE KEY UPDATE name = @name, remaining = @remaining, reason = @reason, jailed_by = @jailed_by, jailed_at = @jailed_at',
            {
                ['@identifier'] = identifier,
                ['@name'] = data.name,
                ['@remaining'] = data.remaining,
                ['@reason'] = data.reason,
                ['@jailed_by'] = data.jailedBy,
                ['@jailed_at'] = data.jailedAt,
            }
        )
    end)

    if not ok then
        print('[jailsystem] DB.Upsert Fehler: ' .. tostring(err))
    end
end

function DB.UpdateRemaining(identifier, remaining)
    pcall(function()
        MySQL.Sync.execute(
            'UPDATE `' .. TABLE_NAME .. '` SET remaining = @remaining WHERE identifier = @identifier',
            { ['@remaining'] = remaining, ['@identifier'] = identifier }
        )
    end)
end

function DB.Delete(identifier)
    local ok, err = pcall(function()
        MySQL.Sync.execute(
            'DELETE FROM `' .. TABLE_NAME .. '` WHERE identifier = @identifier',
            { ['@identifier'] = identifier }
        )
    end)

    if not ok then
        print('[jailsystem] DB.Delete Fehler: ' .. tostring(err))
    end
end
