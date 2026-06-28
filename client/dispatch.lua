local L = Locales[Config.Locale] or Locales['de']

local function tryPsDispatch(coords, message)
    if GetResourceState('ps-dispatch') ~= 'started' then return false end

    local ok = pcall(function()
        exports['ps-dispatch']:CustomAlert({
            coords = coords,
            message = message,
            dispatchCode = '10-15',
            description = L['dispatch_title'],
            radius = 0,
            sprite = 60,
            color = 1,
            scale = 1.0,
            length = 3,
            recipientList = Config.DispatchJobs,
        })
    end)

    if ok then return true end

    ok = pcall(function()
        TriggerServerEvent('ps-dispatch:server:notify', {
            message = message,
            codeName = 'jailsystem_bribe',
            code = '10-15',
            icon = 'fas fa-hand-holding-dollar',
            priority = 2,
            coords = coords,
            jobs = Config.DispatchJobs,
        })
    end)

    return ok
end

local function tryEmergencyDispatch(coords, message)
    if GetResourceState('emergencydispatch') ~= 'started' then return false end

    return pcall(function()
        TriggerEvent('emergencydispatch:emergencycall:new', 'police', message, coords, true)
    end)
end

local function tryRoadphone(coords, message)
    if GetResourceState('roadphone') ~= 'started' then return false end

    return pcall(function()
        exports['roadphone']:sendDispatch(message, 'police', coords)
    end)
end

local function alertPolice()
    if not Config.DispatchOnBribe then return end

    local coords = GetEntityCoords(PlayerPedId())
    local message = L['dispatch_message']

    local triggered = false
    if tryPsDispatch(coords, message) then triggered = true end
    if tryEmergencyDispatch(coords, message) then triggered = true end
    if tryRoadphone(coords, message) then triggered = true end

    if not triggered then
        print('[jailsystem] Kein unterstuetztes Dispatch-System gefunden (ps-dispatch / emergencydispatch / roadphone). Polizei-Alarmierung uebersprungen.')
    end
end

RegisterNetEvent('jailsystem:client:alertPolice')
AddEventHandler('jailsystem:client:alertPolice', function()
    alertPolice()
end)
