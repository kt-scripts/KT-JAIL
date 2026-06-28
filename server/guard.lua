local L = Locales[Config.Locale] or Locales['de']

local askCooldownUntil = {}
local bribeCooldownUntil = {}
local pendingBribe = {}

local function minutesLeft(untilTs)
    return math.max(1, math.ceil((untilTs - os.time()) / 60))
end

local function isPlayerJailed(identifier)
    return identifier ~= nil and Jailed[identifier] ~= nil
end

RegisterNetEvent('jailsystem:server:askRelease')
AddEventHandler('jailsystem:server:askRelease', function()
    local src = source
    local identifier = Bridge.GetIdentifier(src)

    if not isPlayerJailed(identifier) then
        Bridge.Notify(src, L['guard_not_jailed'], 'error')
        return
    end

    local cooldownUntil = askCooldownUntil[identifier]
    if cooldownUntil and cooldownUntil > os.time() then
        Bridge.Notify(src, L['guard_cooldown']:format(minutesLeft(cooldownUntil)), 'error')
        return
    end

    if math.random(1, 100) <= Config.AskReleaseChance then
        Bridge.Notify(src, L['guard_ask_yes'], 'success')
        ReleaseByIdentifier(identifier, 'Waechter', false, src)
    else
        askCooldownUntil[identifier] = os.time() + (Config.AskCooldown * 60)
        Bridge.Notify(src, L['guard_ask_no'], 'error')
    end
end)

RegisterNetEvent('jailsystem:server:bribeGuard')
AddEventHandler('jailsystem:server:bribeGuard', function()
    local src = source
    local identifier = Bridge.GetIdentifier(src)

    if not isPlayerJailed(identifier) then
        Bridge.Notify(src, L['guard_not_jailed'], 'error')
        return
    end

    local cooldownUntil = bribeCooldownUntil[identifier]
    if cooldownUntil and cooldownUntil > os.time() then
        Bridge.Notify(src, L['guard_cooldown']:format(minutesLeft(cooldownUntil)), 'error')
        return
    end

    local money = Bridge.GetMoney(src)
    if money ~= nil and money < Config.BribeCost then
        Bridge.Notify(src, L['guard_not_enough_money']:format(Config.BribeCost), 'error')
        return
    end

    if Config.DispatchOnBribe then
        TriggerClientEvent('jailsystem:client:alertPolice', src)
    end

    if math.random(1, 100) <= Config.BribeChance then
        Bridge.RemoveMoney(src, Config.BribeCost) 
        pendingBribe[identifier] = true
        Bridge.Notify(src, L['guard_bribe_accept'], 'info')
        TriggerClientEvent('jailsystem:client:startBribeMinigame', src)
    else
        bribeCooldownUntil[identifier] = os.time() + (Config.BribeCooldown * 60)
        Bridge.Notify(src, L['guard_bribe_no'], 'error')
    end
end)

RegisterNetEvent('jailsystem:server:bribeMinigameResult')
AddEventHandler('jailsystem:server:bribeMinigameResult', function(success)
    local src = source
    local identifier = Bridge.GetIdentifier(src)

    if not identifier or not pendingBribe[identifier] then return end
    pendingBribe[identifier] = nil

    if not isPlayerJailed(identifier) then return end

    if success then
        Bridge.Notify(src, L['guard_bribe_success'], 'success')
        ReleaseByIdentifier(identifier, 'Waechter (bestochen)', false, src)
    else
        bribeCooldownUntil[identifier] = os.time() + (Config.BribeCooldown * 60)
        Bridge.Notify(src, L['guard_bribe_failed'], 'error')
    end
end)

AddEventHandler('playerDropped', function()
    local src = source
    local identifier = Bridge.GetIdentifier(src)
    if identifier then
        pendingBribe[identifier] = nil
    end
end)
