Config = {}

-- Language
Config.Locale = 'de'

-- Framework (nil = auto detect)
Config.ForceFramework = nil

-- Jail positions (random pick)
Config.JailLocations = {
    { coords = vector3(1767.07, 2498.49, 45.74), heading = 299.67 },
    { coords = vector3(1763.95, 2496.63, 45.74), heading = 299.67 },
    { coords = vector3(1760.80, 2494.82, 45.74), heading = 299.67 },
    { coords = vector3(1754.55, 2491.20, 45.74), heading = 299.67 },
    { coords = vector3(1751.38, 2489.34, 45.74), heading = 299.67 },
    { coords = vector3(1748.22, 2487.55, 45.74), heading = 299.67 },
}

-- Release position
Config.ReleaseLocation = {
    coords  = vector3(1848.13, 2586.05, 45.67),
    heading = 269.5,
}

Config.MaxJailTime = 0
Config.DatabaseTable = 'jailsystem'
Config.SaveInterval = 15000

Config.Commands = {
    jail     = 'jail',
    unjail   = 'unjail',
    jailtime = 'jailtime',
}

Config.AdminGroups = {
    esx = { 'admin', 'superadmin' },
    qb  = { 'admin', 'god' },
}

Config.DiscordWebhook = ''
Config.DiscordWebhookName = 'Jail-System'

-- Guard settings (only 1 guard active, rotates every 60 minutes)
Config.GuardLocations = {
    vector4(1771.5841, 2491.6069, 49.6901, 299.6738),
    vector4(1686.9078, 2538.2922, 54.8775, 99.7677),
    vector4(1625.4628, 2579.9321, 45.5648, 88.7736),
    vector4(1750.7972, 2555.1685, 43.5854, 155.8490),
    vector4(1716.3488, 2487.6931, 45.8257, 5.6602),
    vector4(1651.9218, 2541.9846, 45.5648, 232.2857),
}

Config.GuardModel = 's_m_y_cop_01'
Config.GuardInteractDistance = 2.5

-- Use ox_target instead of textUI + E key (recommended)
Config.UseOxTarget = true

-- Early release
Config.AskReleaseChance = 11
Config.AskCooldown = 15

-- Bribe
Config.BribeChance = 35
Config.BribeCooldown = 30
Config.BribeCost = 5000
Config.BribeSkillCheck = { 'medium', 'medium', 'hard', 'hard', 'medium' }

Config.DispatchOnBribe = true
Config.DispatchJobs = { 'police' }
