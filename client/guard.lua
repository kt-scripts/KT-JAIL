local L = Locales[Config.Locale] or Locales['de']

local spawnedPeds = {}
local nearGuard = false
local textUIShown = false
local minigameRunning = false
local useOxTarget = Config.UseOxTarget or false

local function buildGuardLocations()
    if Config.GuardLocations and #Config.GuardLocations > 0 then
        print(('[jailsystem] %d eigene Guard-Standort(e) aus Config.GuardLocations uebernommen.'):format(#Config.GuardLocations))
        return Config.GuardLocations
    end

    local locations = {}
    for _, loc in ipairs(Config.JailLocations) do
        local heading = loc.heading or 0.0
        local rad = math.rad(heading)
        local offset = 2.5
        local x = loc.coords.x + math.sin(rad) * offset
        local y = loc.coords.y + math.cos(rad) * offset
        table.insert(locations, vector4(x, y, loc.coords.z, (heading + 180.0) % 360.0))
    end

    print(('[jailsystem] %d Guard-Standort(e) automatisch aus Config.JailLocations abgeleitet.'):format(#locations))
    return locations
end

local function spawnGuardsUnsafe()
    print('[jailsystem] DEBUG: Starte Guard Spawn...')
    local primaryModel = Config.GuardModel or 's_m_y_cop_01'
    local fallbackModel = 's_m_y_cop_01'

    local function tryLoadModel(modelName)
        local hash = GetHashKey(modelName)
        RequestModel(hash)
        local attempts = 0
        while not HasModelLoaded(hash) and attempts < 200 do
            Wait(10)
            attempts = attempts + 1
        end
        return HasModelLoaded(hash), hash
    end

    local loaded, modelHash = tryLoadModel(primaryModel)

    if not loaded and primaryModel ~= fallbackModel then
        print(('[jailsystem] Warnung: Guard-Modell %s konnte nicht geladen werden. Fallback auf %s...'):format(primaryModel, fallbackModel))
        loaded, modelHash = tryLoadModel(fallbackModel)
    end

    if not loaded then
        print(('[jailsystem] Fehler: Weder %s noch Fallback %s konnten geladen werden.'):format(primaryModel, fallbackModel))
        return 0
    end

    local locations = buildGuardLocations()
    print(('[jailsystem] DEBUG: %d Guard-Positionen gefunden.'):format(#locations))

    if #locations == 0 then
        print('[jailsystem] Fehler: Keine Guard-Standorte vorhanden.')
        return 0
    end

    local randomIndex = math.random(1, #locations)
    local loc = locations[randomIndex]

    local x, y, z, heading = loc.x, loc.y, loc.z, loc.w or 0.0

    if type(x) ~= 'number' or type(y) ~= 'number' or type(z) ~= 'number' then
        print('[jailsystem] Fehler: Ungültige Koordinaten in GuardLocations.')
        return 0
    end

    local foundGround, groundZ = GetGroundZFor_3dCoord(x, y, z + 5.0, false)
    if foundGround then
        z = groundZ
    end

    local ped = CreatePed(4, modelHash, x, y, z, heading, false, true)

    if not ped or ped == 0 or not DoesEntityExist(ped) then
        print(('[jailsystem] Fehler: CreatePed bei %.2f, %.2f, %.2f fehlgeschlagen.'):format(x, y, z))
        return 0
    end

    SetEntityInvincible(ped, true)
    SetBlockingOfNonTemporaryEvents(ped, true)
    FreezeEntityPosition(ped, true)
    SetPedDiesWhenInjured(ped, false)
    SetPedCanPlayAmbientAnims(ped, true)
    SetEntityVisible(ped, true, false)
    TaskStartScenarioInPlace(ped, 'WORLD_HUMAN_GUARD_STAND', 0, true)

    if useOxTarget then
        exports.ox_target:addLocalEntity(ped, {
            {
                name = 'jailsystem_guard',
                icon = 'hand',
                label = 'Wächter interagieren',
                onSelect = function()
                    lib.showContext('jailsystem_guard_menu')
                end,
                distance = Config.GuardInteractDistance
            }
        })
    end

    table.insert(spawnedPeds, ped)

    SetModelAsNoLongerNeeded(modelHash)
    print(('[jailsystem] 1 Wächter gespawnt an zufälliger Position (%d/%d) bei %.2f, %.2f, %.2f'):format(randomIndex, #locations, x, y, z))

    return 1
end

local function removeAllGuards()
    for _, ped in ipairs(spawnedPeds) do
        if DoesEntityExist(ped) then
            if useOxTarget then
                pcall(function() exports.ox_target:removeLocalEntity(ped) end)
            end
            DeletePed(ped)
        end
    end
    spawnedPeds = {}
end

local function spawnGuards()
    local attempts = 0
    while (not PlayerPedId() or PlayerPedId() == 0 or not DoesEntityExist(PlayerPedId())) and attempts < 100 do
        Wait(100)
        attempts = attempts + 1
    end

    local ok, result = pcall(spawnGuardsUnsafe)
    if not ok then
        print(('[jailsystem] FEHLER beim Spawnen der Waechter: %s'):format(tostring(result)))
    end
end

CreateThread(function()
    Wait(1000)
    spawnGuards()
end)

CreateThread(function()
    while true do
        Wait(60 * 60 * 1000) -- 60 Minuten in Millisekunden

        if #spawnedPeds > 0 then
            print('[jailsystem] Wächter-Rotation: Der Wächter wechselt die Position (zufällig aus 6 Spots).')
            removeAllGuards()
            Wait(800)
            spawnGuards()
        end
    end
end)

RegisterCommand('jailguard', function()
    print('[jailsystem] Manueller Respawn der Waechter angefordert.')
    local myCoords = GetEntityCoords(PlayerPedId())
    print(('[jailsystem] Deine aktuelle Position: %.2f, %.2f, %.2f'):format(myCoords.x, myCoords.y, myCoords.z))
    removeAllGuards()
    spawnGuards()
end, false)

local registerOk = pcall(function()
    lib.registerContext({
        id = 'jailsystem_guard_menu',
        title = L['guard_ask_title'],
        options = {
            {
                title = L['guard_ask_title'],
                icon = 'hand',
                onSelect = function()
                    TriggerServerEvent('jailsystem:server:askRelease')
                end,
            },
            {
                title = L['guard_bribe_title']:format(Config.BribeCost),
                icon = 'money-bill',
                onSelect = function()
                    TriggerServerEvent('jailsystem:server:bribeGuard')
                end,
            },
        },
    })
end)

if not registerOk then
    print('[jailsystem] Warnung: lib.registerContext nicht verfuegbar. Bitte ox_lib aktualisieren. Waechter-Interaktion ist deaktiviert.')
end

RegisterNetEvent('jailsystem:client:startBribeMinigame')
AddEventHandler('jailsystem:client:startBribeMinigame', function()
    if minigameRunning then return end
    minigameRunning = true

    local ok, success = pcall(function()
        return lib.skillCheck(Config.BribeSkillCheck)
    end)

    if not ok then
        print('[jailsystem] Warnung: lib.skillCheck nicht verfuegbar. Bitte ox_lib aktualisieren.')
        success = false
    end

    TriggerServerEvent('jailsystem:server:bribeMinigameResult', success == true)
    minigameRunning = false
end)

CreateThread(function()
    while true do
        if registerOk and JailState.isJailed and #spawnedPeds > 0 then
            local ped = PlayerPedId()
            local coords = GetEntityCoords(ped)
            local closest = false

            for _, guardPed in ipairs(spawnedPeds) do
                if DoesEntityExist(guardPed) then
                    local dist = #(coords - GetEntityCoords(guardPed))
                    if dist <= Config.GuardInteractDistance then
                        closest = true
                        break
                    end
                end
            end

            if not useOxTarget then
                if closest and not textUIShown then
                    pcall(function() lib.showTextUI(L['guard_textui']) end)
                    textUIShown = true
                elseif not closest and textUIShown then
                    pcall(function() lib.hideTextUI() end)
                    textUIShown = false
                end

                nearGuard = closest

                if nearGuard and IsControlJustPressed(0, 38) then
                    pcall(function() lib.showContext('jailsystem_guard_menu') end)
                end
            end

            Wait(0)
        else
            if textUIShown then
                pcall(function() lib.hideTextUI() end)
                textUIShown = false
            end
            Wait(1000)
        end
    end
end)
