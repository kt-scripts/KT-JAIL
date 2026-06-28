Bridge = Bridge or {}
Bridge.Framework = nil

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
end

function Bridge.Notify(message, ntype)
    local ok = pcall(function()
        lib.notify({
            title = 'Jail-System',
            description = message,
            type = ntype or 'info',
            position = 'top',
        })
    end)

    if not ok then
        print('[jailsystem] Warnung: lib.notify fehlgeschlagen, nutze Chat-Fallback.')
        TriggerEvent('chat:addMessage', {
            color = { 255, 140, 0 },
            args = { '[Jail-System]', message }
        })
    end
end

RegisterNetEvent('jailsystem:client:notify')
AddEventHandler('jailsystem:client:notify', function(message, ntype)
    Bridge.Notify(message, ntype)
end)

CreateThread(function()
    Bridge.Detect()
end)
