Bridge = Bridge or {}
Bridge.Framework = nil
Bridge.Core = nil

local function resourceStarted(name)
    return GetResourceState(name) == 'started'
end

function Bridge.Detect()
    if Config.ForceFramework then
        Bridge.Framework = Config.ForceFramework
    elseif resourceStarted('qbx_core') then
        Bridge.Framework = 'qbox'
    elseif resourceStarted('qb-core') then
        Bridge.Framework = 'qbcore'
    elseif resourceStarted('es_extended') then
        Bridge.Framework = 'esx'
    else
        Bridge.Framework = 'standalone'
    end

    if Bridge.Framework == 'esx' then
        local ok, core = pcall(function() return exports['es_extended']:getSharedObject() end)
        Bridge.Core = ok and core or nil
    elseif Bridge.Framework == 'qbcore' then
        local ok, core = pcall(function() return exports['qb-core']:GetCoreObject() end)
        Bridge.Core = ok and core or nil
    end

    print(('[jailsystem] Framework erkannt: %s'):format(Bridge.Framework))
end

function Bridge.GetIdentifier(src)
    for _, id in ipairs(GetPlayerIdentifiers(src) or {}) do
        if string.find(id, 'license:') then
            return id
        end
    end
    return nil
end

function Bridge.GetPlayerName(src)
    return GetPlayerName(src) or ('Spieler %s'):format(src)
end

function Bridge.IsAdmin(src)
    local adminGroups = Config.AdminGroups or { esx = {}, qb = {} }

    if Bridge.Framework == 'esx' and Bridge.Core then
        local ok, xPlayer = pcall(function() return Bridge.Core.GetPlayerFromId(src) end)
        if ok and xPlayer then
            local group = xPlayer.getGroup and xPlayer.getGroup() or 'user'
            for _, g in ipairs(adminGroups.esx or {}) do
                if g == group then return true end
            end
        end
    elseif Bridge.Framework == 'qbcore' and Bridge.Core then
        for _, g in ipairs(adminGroups.qb or {}) do
            local ok, has = pcall(function() return Bridge.Core.Functions.HasPermission(src, g) end)
            if ok and has then return true end
        end
    elseif Bridge.Framework == 'qbox' then
        for _, g in ipairs(adminGroups.qb or {}) do
            local ok, has = pcall(function() return exports.qbx_core:HasPermission(src, g) end)
            if ok and has then return true end
        end
    end

    if IsPlayerAceAllowed(src, 'jailsystem.admin') then
        return true
    end

    return false
end

function Bridge.GetMoney(src)
    if Bridge.Framework == 'esx' and Bridge.Core then
        local ok, xPlayer = pcall(function() return Bridge.Core.GetPlayerFromId(src) end)
        if ok and xPlayer and xPlayer.getMoney then
            return xPlayer.getMoney()
        end
    elseif Bridge.Framework == 'qbcore' and Bridge.Core then
        local ok, player = pcall(function() return Bridge.Core.Functions.GetPlayer(src) end)
        if ok and player and player.PlayerData and player.PlayerData.money then
            return player.PlayerData.money['cash']
        end
    elseif Bridge.Framework == 'qbox' then
        local ok, player = pcall(function() return exports.qbx_core:GetPlayer(src) end)
        if ok and player and player.PlayerData and player.PlayerData.money then
            return player.PlayerData.money['cash']
        end
    end

    return nil
end

function Bridge.RemoveMoney(src, amount)
    if Bridge.Framework == 'esx' and Bridge.Core then
        local ok = pcall(function()
            local xPlayer = Bridge.Core.GetPlayerFromId(src)
            xPlayer.removeMoney(amount)
        end)
        return ok
    elseif Bridge.Framework == 'qbcore' and Bridge.Core then
        local ok, result = pcall(function()
            local player = Bridge.Core.Functions.GetPlayer(src)
            return player.Functions.RemoveMoney('cash', amount)
        end)
        return ok and result
    elseif Bridge.Framework == 'qbox' then
        local ok, result = pcall(function()
            local player = exports.qbx_core:GetPlayer(src)
            return player.Functions.RemoveMoney('cash', amount)
        end)
        return ok and result
    end

    return false
end

function Bridge.Notify(src, message, ntype)
    TriggerClientEvent('jailsystem:client:notify', src, message, ntype or 'info')
end
