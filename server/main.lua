local L = Locales[Config.Locale] or Locales['de']

Jailed = Jailed or {}
local onlineByIdentifier = {}
local sourceToIdentifier = {}

local function formatTime(seconds)
    seconds = math.max(0, math.floor(seconds))
    local m = math.floor(seconds / 60)
    local s = seconds % 60
    return ('%02d:%02d'):format(m, s)
end

local function discordLog(message)
    if not Config.DiscordWebhook or Config.DiscordWebhook == '' then return end
    PerformHttpRequest(Config.DiscordWebhook, function() end, 'POST',
        json.encode({ username = Config.DiscordWebhookName, content = message }),
        { ['Content-Type'] = 'application/json' })
end

local function pickJailLocation()
    local idx = math.random(1, #Config.JailLocations)
    return idx, Config.JailLocations[idx]
end

local function sendJailedToClient(src, data)
    local loc = Config.JailLocations[data.locationIndex] or Config.JailLocations[1]
    TriggerClientEvent('jailsystem:client:setJailed', src, {
        coords = { x = loc.coords.x, y = loc.coords.y, z = loc.coords.z },
        heading = loc.heading,
        remaining = data.remaining,
        reason = data.reason,
    })
end

local function exceedsLimit(minutes)
    return Config.MaxJailTime > 0 and minutes > Config.MaxJailTime
end

local function jailByIdentifier(identifier, name, minutes, reason, jailedByName, targetSrc)
    local idx, _ = pickJailLocation()

    local data = {
        name = name,
        remaining = minutes * 60,
        reason = reason,
        jailedBy = jailedByName,
        jailedAt = os.time(),
        locationIndex = idx,
    }

    Jailed[identifier] = data
    DB.Upsert(identifier, data)

    discordLog(L['log_jailed']:format(name, jailedByName, minutes, reason))

    local src = targetSrc or onlineByIdentifier[identifier]
    if src then
        onlineByIdentifier[identifier] = src
        sourceToIdentifier[src] = identifier
        sendJailedToClient(src, data)
        Bridge.Notify(src, L['jailed_target']:format(minutes, reason), 'error')
        print(('[jailsystem] Teleport-Event an src %s gesendet.'):format(src))
    else
        print(('[jailsystem] Warnung: Kein Online-Spieler fuer Identifier %s gefunden, Teleport wird beim naechsten Login nachgeholt.'):format(identifier))
    end

    print(('[jailsystem] %s wurde von %s fuer %s Minuten inhaftiert.'):format(name, jailedByName, minutes))
end

function ReleaseByIdentifier(identifier, releasedByName, isAuto, targetSrc)
    local data = Jailed[identifier]
    if not data then return false end

    Jailed[identifier] = nil
    DB.Delete(identifier)

    if isAuto then
        discordLog(L['log_auto_released']:format(data.name))
    else
        discordLog(L['log_released']:format(data.name, releasedByName or 'System'))
    end

    local src = targetSrc or onlineByIdentifier[identifier]
    if src then
        TriggerClientEvent('jailsystem:client:release', src, {
            coords = { x = Config.ReleaseLocation.coords.x, y = Config.ReleaseLocation.coords.y, z = Config.ReleaseLocation.coords.z },
            heading = Config.ReleaseLocation.heading,
        })
        Bridge.Notify(src, L['released_target'], 'success')
    end

    print(('[jailsystem] %s wurde entlassen (%s).'):format(data.name, isAuto and 'automatisch' or (releasedByName or 'System')))

    return true
end

local function resolveOnlineTarget(idStr)
    local src = tonumber(idStr)
    if not src or not GetPlayerName(src) then return nil, nil end
    return src, Bridge.GetIdentifier(src)
end

AddEventHandler('playerJoining', function()
    local src = source
    local identifier = Bridge.GetIdentifier(src)
    if not identifier then return end

    onlineByIdentifier[identifier] = src
    sourceToIdentifier[src] = identifier

    if Jailed[identifier] then
        CreateThread(function()
            Wait(3000)
            local data = Jailed[identifier]
            if data then sendJailedToClient(src, data) end
        end)
    end
end)

AddEventHandler('playerDropped', function()
    local src = source
    local identifier = sourceToIdentifier[src]
    if identifier then
        onlineByIdentifier[identifier] = nil
        sourceToIdentifier[src] = nil
    end
end)

CreateThread(function()
    while true do
        Wait(1000)
        for identifier, data in pairs(Jailed) do
            local src = onlineByIdentifier[identifier]
            if src then
                data.remaining = data.remaining - 1
                if data.remaining <= 0 then
                    ReleaseByIdentifier(identifier, nil, true)
                else
                    TriggerClientEvent('jailsystem:client:updateTime', src, data.remaining)
                end
            end
        end
    end
end)

CreateThread(function()
    while true do
        Wait(Config.SaveInterval)
        for identifier, data in pairs(Jailed) do
            if onlineByIdentifier[identifier] then
                DB.UpdateRemaining(identifier, data.remaining)
            end
        end
    end
end)

RegisterCommand(Config.Commands.jail, function(source, args)
    local src = source
    print(('[jailsystem] /%s ausgefuehrt von %s mit Argumenten: %s'):format(Config.Commands.jail, src, table.concat(args, ' ')))

    if src == 0 then
        print('[jailsystem] Befehl von der Konsole wird nicht unterstuetzt, bitte exports[\'jailsystem\']:JailPlayer(...) nutzen.')
        return
    end

    if not Bridge.IsAdmin(src) then
        print(('[jailsystem] %s hat keine Berechtigung fuer /%s.'):format(src, Config.Commands.jail))
        Bridge.Notify(src, L['no_permission'], 'error')
        return
    end

    local targetSrc, targetIdentifier = resolveOnlineTarget(args[1])
    if not targetSrc then
        Bridge.Notify(src, L['invalid_player'], 'error')
        return
    end

    local minutes = tonumber(args[2])
    if not minutes or minutes <= 0 then
        Bridge.Notify(src, L['invalid_time'], 'error')
        return
    end

    if exceedsLimit(minutes) then
        Bridge.Notify(src, L['limit_exceeded']:format(Config.MaxJailTime), 'error')
        return
    end

    local reason = table.concat(args, ' ', 3)
    if reason == '' then reason = '-' end

    jailByIdentifier(targetIdentifier, Bridge.GetPlayerName(targetSrc), minutes, reason, Bridge.GetPlayerName(src), targetSrc)
    Bridge.Notify(src, L['jailed_admin']:format(Bridge.GetPlayerName(targetSrc), minutes), 'success')
end, false)

RegisterCommand(Config.Commands.unjail, function(source, args)
    local src = source
    if src == 0 then return end

    if not Bridge.IsAdmin(src) then
        Bridge.Notify(src, L['no_permission'], 'error')
        return
    end

    local targetSrc, targetIdentifier = resolveOnlineTarget(args[1])
    if not targetIdentifier then
        targetIdentifier = args[1]
    end

    if not targetIdentifier or not Jailed[targetIdentifier] then
        Bridge.Notify(src, L['not_jailed'], 'error')
        return
    end

    local targetName = Jailed[targetIdentifier].name
    ReleaseByIdentifier(targetIdentifier, Bridge.GetPlayerName(src), false, targetSrc)
    Bridge.Notify(src, L['released_admin']:format(targetName), 'success')
end, false)

RegisterCommand(Config.Commands.jailtime, function(source)
    local src = source
    if src == 0 then return end

    local identifier = Bridge.GetIdentifier(src)
    local data = identifier and Jailed[identifier]

    if not data then
        Bridge.Notify(src, L['already_free'], 'info')
        return
    end

    Bridge.Notify(src, L['jailtime_self']:format(formatTime(data.remaining)), 'info')
end, false)

local callbackOk = pcall(function()
    lib.callback.register('jailsystem:checkAdmin', function(source)
        return Bridge.IsAdmin(source)
    end)
end)

if not callbackOk then
    print('[jailsystem] Warnung: ox_lib Callback konnte nicht registriert werden. Ist ox_lib korrekt gestartet?')
end

RegisterNetEvent('jailsystem:server:jailFromRadial')
AddEventHandler('jailsystem:server:jailFromRadial', function(targetSrc, minutes, reason)
    local src = source

    if not Bridge.IsAdmin(src) then
        Bridge.Notify(src, L['no_permission'], 'error')
        return
    end

    targetSrc = tonumber(targetSrc)
    if not targetSrc or not GetPlayerName(targetSrc) then
        Bridge.Notify(src, L['invalid_player'], 'error')
        return
    end

    minutes = tonumber(minutes)
    if not minutes or minutes <= 0 then
        Bridge.Notify(src, L['invalid_time'], 'error')
        return
    end

    if exceedsLimit(minutes) then
        Bridge.Notify(src, L['limit_exceeded']:format(Config.MaxJailTime), 'error')
        return
    end

    reason = (reason and reason ~= '') and reason or '-'
    local targetIdentifier = Bridge.GetIdentifier(targetSrc)
    if not targetIdentifier then return end

    jailByIdentifier(targetIdentifier, Bridge.GetPlayerName(targetSrc), minutes, reason, Bridge.GetPlayerName(src), targetSrc)
    Bridge.Notify(src, L['jailed_admin']:format(Bridge.GetPlayerName(targetSrc), minutes), 'success')
end)

RegisterNetEvent('jailsystem:server:unjailFromRadial')
AddEventHandler('jailsystem:server:unjailFromRadial', function(targetSrc)
    local src = source

    if not Bridge.IsAdmin(src) then
        Bridge.Notify(src, L['no_permission'], 'error')
        return
    end

    targetSrc = tonumber(targetSrc)
    local targetIdentifier = targetSrc and Bridge.GetIdentifier(targetSrc)
    if not targetIdentifier or not Jailed[targetIdentifier] then
        Bridge.Notify(src, L['not_jailed'], 'error')
        return
    end

    local targetName = Jailed[targetIdentifier].name
    ReleaseByIdentifier(targetIdentifier, Bridge.GetPlayerName(src), false, targetSrc)
    Bridge.Notify(src, L['released_admin']:format(targetName), 'success')
end)

exports('JailPlayer', function(src, minutes, reason, jailedByName)
    local identifier = Bridge.GetIdentifier(src)
    if not identifier then return false end

    if exceedsLimit(minutes) then
        print(('[jailsystem] JailPlayer-Export abgelehnt: %s Minuten ueberschreitet das Limit von %s Minuten.'):format(minutes, Config.MaxJailTime))
        return false
    end

    jailByIdentifier(identifier, Bridge.GetPlayerName(src), minutes, reason or '-', jailedByName or 'System', src)
    return true
end)

exports('UnjailPlayer', function(src)
    local identifier = sourceToIdentifier[src] or Bridge.GetIdentifier(src)
    if not identifier then return false end
    return ReleaseByIdentifier(identifier, 'System', false, src)
end)

exports('IsJailed', function(src)
    local identifier = sourceToIdentifier[src] or Bridge.GetIdentifier(src)
    return identifier ~= nil and Jailed[identifier] ~= nil
end)

exports('GetRemainingTime', function(src)
    local identifier = sourceToIdentifier[src] or Bridge.GetIdentifier(src)
    if not identifier or not Jailed[identifier] then return 0 end
    return Jailed[identifier].remaining
end)

CreateThread(function()
    Bridge.Detect()
    DB.Init()

    local rows = DB.LoadAll()
    for _, row in ipairs(rows) do
        Jailed[row.identifier] = {
            name = row.name,
            remaining = row.remaining,
            reason = row.reason,
            jailedBy = row.jailed_by,
            jailedAt = row.jailed_at,
            locationIndex = 1,
        }
    end

    for _, srcStr in ipairs(GetPlayers()) do
        local src = tonumber(srcStr)
        local identifier = Bridge.GetIdentifier(src)
        if identifier then
            onlineByIdentifier[identifier] = src
            sourceToIdentifier[src] = identifier

            if Jailed[identifier] then
                local data = Jailed[identifier]
                CreateThread(function()
                    Wait(2000)
                    sendJailedToClient(src, data)
                end)
            end
        end
    end

    print(('[jailsystem] %d Insasse(n) aus der Datenbank geladen, %d Spieler bereits online erkannt. Befehle: /%s, /%s, /%s'):format(
        #rows, #GetPlayers(), Config.Commands.jail, Config.Commands.unjail, Config.Commands.jailtime))
end)
