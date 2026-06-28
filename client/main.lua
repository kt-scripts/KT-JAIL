local L = Locales[Config.Locale] or Locales['de']

JailState = JailState or { isJailed = false }
local remainingTime = 0
local reasonText = '-'
local lastNotifyAt = 0

local function teleportTo(coords, heading)
    if not coords or not coords.x then
        print('[jailsystem] Fehler: Keine gueltigen Koordinaten zum Teleportieren erhalten.')
        return
    end

    local ped = PlayerPedId()
    DoScreenFadeOut(400)
    Wait(450)
    SetEntityCoordsNoOffset(ped, coords.x, coords.y, coords.z, false, false, false)
    SetEntityHeading(ped, heading or 0.0)
    Wait(200)
    DoScreenFadeIn(600)
end

RegisterNetEvent('jailsystem:client:setJailed')
AddEventHandler('jailsystem:client:setJailed', function(data)
    print('[jailsystem] setJailed empfangen.')

    JailState.isJailed = true
    remainingTime = data.remaining or 0
    reasonText = data.reason or '-'
    lastNotifyAt = GetGameTimer()

    teleportTo(data.coords, data.heading)
    Bridge.Notify(L['jailed_target']:format(math.ceil(remainingTime / 60), reasonText), 'error')
end)

RegisterNetEvent('jailsystem:client:updateTime')
AddEventHandler('jailsystem:client:updateTime', function(seconds)
    remainingTime = seconds
end)

RegisterNetEvent('jailsystem:client:release')
AddEventHandler('jailsystem:client:release', function(data)
    print('[jailsystem] release empfangen.')

    JailState.isJailed = false
    remainingTime = 0

    teleportTo(data.coords, data.heading)
end)

CreateThread(function()
    while true do
        if JailState.isJailed then
            if GetGameTimer() - lastNotifyAt >= 60000 then
                lastNotifyAt = GetGameTimer()
                local minutesLeft = math.ceil(remainingTime / 60)
                Bridge.Notify(L['remaining_minutes']:format(minutesLeft), 'info')
            end
        end

        Wait(1000)
    end
end)
