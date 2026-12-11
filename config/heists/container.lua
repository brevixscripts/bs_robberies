-- =====================================================================
--  CONTAINER HEIST (harbor)
--  Flow: cut open the containers -> guards arrive -> unload the crates -> hand the loot to the buyer
-- =====================================================================

local CRATE_LOOT  = { items = { { 'contraband_crate', 1, 1, 100 }, { 'weapon_parts', 2, 4, 90 } } }
local CRATE_PROPS = { 'gr_prop_gr_crates_weapons_01a', 'prop_box_wood02a_pu' }

Config.Heists.container = {
    -- Display
    label       = 'Container Heist',
    description = 'Cut open the container doors with an angle grinder, fight off the arriving guards, break open the crates and bring the loot to the buyer.',
    image       = 'https://r2.fivemanage.com/nPZXLU0mrrsTHv9Nrjeml/lLPXUD1951K5.webp',
    tier        = 3,

    -- Requirements
    minLevel = 9, minPlayers = 2, maxPlayers = 4,
    police   = 4,
    cooldown = 75,
    requiredItems = { 'angle_grinder' },

    -- Rewards
    rewards = { money = { 10000, 16000 }, xp = 650, gcoin = { 10, 18 } },
    weaponRewards = {              -- one roll per member at the end (chance in %)
        { weapon = 'WEAPON_PISTOL50', ammo = 36, chance = 25 },
        { weapon = 'WEAPON_MICROSMG', ammo = 60, chance = 10 },
    },

    -- Settings
    -- containers: model = the original GTA container (it is moved underground), coords = its position,
    -- crate = crate position inside, door = where the crew stands while cutting (position + heading)
    containers = {
        A = { model = 'prop_contr_03b_ld', coords = vec3(959.113, -3101.609, 4.890), crate = vec3(959.113, -3101.609, 4.95), door = vec4(960.1052, -3101.8125, 5.9007, 82.3101) },
        B = { model = 'prop_contr_03b_ld', coords = vec3(959.015, -3093.330, 4.890), crate = vec3(959.015, -3093.330, 4.95), door = vec4(957.9958, -3093.2805, 5.9008, 262.5837) },
    },
    crateModel = 'gr_prop_gr_crates_weapons_01a',   -- crate model inside the container
    -- guards arrive when the first container is opened; amount = crew size * perMember (between min and max)
    guards = {
        model    = `s_m_y_blackops_01`,
        weapon   = `WEAPON_SMG`,
        accuracy = 30, armour = 50, health = 200,
        perMember = 4, min = 4, max = 20,
        spawns = {                 -- possible arrival points (random)
            vec4(975.0, -3105.0, 5.0, 90.0),  vec4(975.0, -3090.0, 5.0, 90.0),  vec4(943.0, -3105.0, 5.0, 270.0),
            vec4(943.0, -3088.0, 5.0, 270.0), vec4(960.0, -3120.0, 5.0, 0.0),   vec4(960.0, -3075.0, 5.0, 180.0),
            vec4(978.0, -3097.0, 5.0, 90.0),  vec4(940.0, -3097.0, 5.0, 270.0), vec4(968.0, -3118.0, 5.0, 20.0),
            vec4(950.0, -3118.0, 5.0, 340.0), vec4(968.0, -3077.0, 5.0, 160.0), vec4(950.0, -3077.0, 5.0, 200.0),
        },
    },

    -- Locations
    locations = {
        port = {
            label = 'Port of Los Santos - Yard B',
            steps = {
                -- [1-2] cut the container doors
                { type = 'grind', label = 'Cut off the container door', coords = vec3(960.1052, -3101.8125, 5.9007), heading = 82.3101,
                  prop = false, maxDistance = 5.0, item = 'angle_grinder', time = 6, alarm = true, opensContainer = 'A', needs = {} },
                { type = 'grind', label = 'Cut off the container door', coords = vec3(957.9958, -3093.2805, 5.9008), heading = 262.5837,
                  prop = false, maxDistance = 5.0, item = 'angle_grinder', time = 6, alarm = true, opensContainer = 'B', needs = {} },
                -- [3-4] unload the crates
                { type = 'loot', label = 'Unload the crate (container A)', coords = vec3(959.113, -3101.609, 4.95), prop = CRATE_PROPS,
                  maxDistance = 3.0, time = 8, needs = { 1 }, loot = CRATE_LOOT },
                { type = 'loot', label = 'Unload the crate (container B)', coords = vec3(959.015, -3093.330, 4.95), prop = CRATE_PROPS,
                  maxDistance = 3.0, time = 8, needs = { 2 }, loot = CRATE_LOOT },
                -- [5] hand-in
                { type = 'deliver', label = 'Hand the loot to the buyer', randomBuyer = true, maxDistance = 6.0, time = 4,
                  deliverItems = { 'contraband_crate', 'weapon_parts' } },
            },
        },
    },
}
