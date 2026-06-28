local L = Locales[Config.Locale] or Locales['de']

local isAdmin = false
local nearbyTargetSrc = nil
local radialItemAdded = false
local radialAvailable = false

local RADIAL_ITEM_ID = 'jailsystem_target'
local RADIAL_MENU_ID  = 'jailsystem_menu'

local function refreshAdminStatus()
    local ok, result = pcall(function()
        return lib.callback.await('jailsystem:checkAdmin', false)
    end)
    isAdmin = ok and result == true

    if not ok then
        print('[jailsystem] Warnung: Admin-Status konnte nicht abgefragt werden (lib.callback). Radial-Menue bleibt deaktiviert.')
    end
end

CreateThread(function()
    Wait(1000)
    refreshAdminStatus()
end)

RegisterNetEvent('jailsystem:client:refreshAdmin')
AddEventHandler('jailsystem:client:refreshAdmin', function()
    refreshAdminStatus()
end)

local registerOk = pcall(function()
    lib.registerRadial({
        id = RADIAL_MENU_ID,
        items = {
            {
                label = L['radial_jail'],
                icon = 'lock',
                onSelect = function()
                    if not nearbyTargetSrc then return end

                    local input = lib.inputDialog(L['radial_jail_title'], {
                        {
                            type = 'number',
                            label = L['radial_minutes'],
                            required = true,
                            min = 1,
                            default = 5,
                        },
                        {
                            type = 'input',
                            label = L['radial_reason'],
                            required = false,
                        },
                    })

                    if not input then return end

                    TriggerServerEvent('jailsystem:server:jailFromRadial', nearbyTargetSrc, input[1], input[2] or '-')
                end,
            },
            {
                label = L['radial_unjail'],
                icon = 'unlock',
                onSelect = function()
                    if not nearbyTargetSrc then return end
                    TriggerServerEvent('jailsystem:server:unjailFromRadial', nearbyTargetSrc)
                end,
            },
        },
    })
end)

radialAvailable = registerOk

if not radialAvailable then
    print('[jailsystem] Warnung: lib.registerRadial nicht verfuegbar. Bitte ox_lib aktualisieren. Radial-Menue ist deaktiviert, /jail und /unjail funktionieren trotzdem.')
end

CreateThread(function()
    while true do
        Wait(500)

        if isAdmin and radialAvailable then
            local ped = PlayerPedId()
            local coords = GetEntityCoords(ped)
            local closestId, closestDist = nil, 3.0

            for _, playerId in ipairs(GetActivePlayers()) do
                if playerId ~= PlayerId() then
                    local targetPed = GetPlayerPed(playerId)
                    if targetPed and targetPed ~= 0 then
                        local dist = #(coords - GetEntityCoords(targetPed))
                        if dist < closestDist then
                            closestDist = dist
                            closestId = playerId
                        end
                    end
                end
            end

            if closestId then
                nearbyTargetSrc = GetPlayerServerId(closestId)
                if not radialItemAdded then
                    pcall(function()
                        lib.addRadialItem({
                            id = RADIAL_ITEM_ID,
                            label = L['radial_label'],
                            icon = 'gavel',
                            menu = RADIAL_MENU_ID,
                        })
                    end)
                    radialItemAdded = true
                end
            else
                nearbyTargetSrc = nil
                if radialItemAdded then
                    pcall(function() lib.removeRadialItem(RADIAL_ITEM_ID) end)
                    radialItemAdded = false
                end
            end
        elseif radialItemAdded then
            pcall(function() lib.removeRadialItem(RADIAL_ITEM_ID) end)
            radialItemAdded = false
            nearbyTargetSrc = nil
        end
    end
end)
