-- =====================================================================
--  VANGELICO JEWELRY STORE
--  Needs the Vangelico Jewelry MLO: https://forum.cfx.re/t/mlo-vangelico-jewelry/5282686
--  Disabled by default, enable it with Config.EnabledHeists.jewelry = true.
--
--  Flow: smash the display cases -> hand the jewelry to the buyer
--  Optional vault part (Phantom USB): office keypad -> watch tray -> safe code -> vault -> big case
-- =====================================================================

-- Display case loot: 'ring' | 'watch' | 'mix' (ring + necklace)
local CASE_LOOT = {
    ring  = { items = { { 'gold_ring', 1, 2, 100 }, { 'diamond', 1, 1, 10 } } },
    watch = { items = { { 'rolex', 1, 2, 100 } } },
    mix   = { items = { { 'gold_ring', 1, 1, 100 }, { 'jewel_necklace', 1, 1, 80 }, { 'gold_chain', 1, 1, 40 } } },
}

-- One display case: label, position, loot type
local function CASE(label, coords, kind)
    return { type = 'smash', label = label, coords = coords, prop = 'mxc_jewelry_props_stand_04_glass_a', maxDistance = 2.0,
             time = 4, optional = true, alarm = true, takeProp = true, needs = {}, loot = CASE_LOOT[kind] }
end

Config.Heists.jewelry = {
    -- Display
    label       = 'Vangelico Jewelry Store',
    description = 'Smash the display cases (a melee weapon or firearm is required), then bring the jewelry to the buyer. Optionally: use a Phantom USB to break into the office, get the safe code and empty the big display case.',
    image       = 'https://r2.fivemanage.com/nPZXLU0mrrsTHv9Nrjeml/GIsNSCUBWhXD.webp',
    tier        = 2,

    -- Requirements
    minLevel = 5, minPlayers = 1, maxPlayers = 4,
    police   = 3,
    cooldown = 60,
    requiredItems = {},
    optionalItems = { 'phantom_usb' },     -- for the optional vault part

    -- Rewards (the jewelry itself is the main payout)
    rewards = { xp = 220, gcoin = { 4, 8 } },

    -- Settings
    smashWeapons = {                       -- weapons that can smash the display cases
        `WEAPON_BAT`, `WEAPON_CROWBAR`, `WEAPON_HAMMER`, `WEAPON_GOLFCLUB`,
        `WEAPON_PISTOL`, `WEAPON_COMBATPISTOL`, `WEAPON_ASSAULTRIFLE`, `WEAPON_CARBINERIFLE`, `WEAPON_SMG`,
    },

    -- Locations
    locations = {
        vangelico = {
            label = 'Vangelico – Rockford Hills',
            -- map blip for everybody (sprite / color: docs.fivem.net/docs/game-references/blips)
            mapBlip = { coords = vec3(-619.9116, -237.8781, 38.1702), sprite = 617, color = 3, scale = 1.2, label = 'Vangelico Jewelry Store' },
            doors = {
                office_l = { model = 'mxc_jewelry_props_door1', coords = vec3(-616.209, -227.942, 38.583) },
                office_r = { model = 'mxc_jewelry_props_door1', coords = vec3(-614.935, -230.148, 38.583) },
            },
            doorOpenTime = 600,
            -- vault door: opens from the `closed` angle to the `open` angle in `duration` seconds
            vaultDoor = { model = `sc_vaultdoor_1a`, coords = vec3(-612.163, -238.301, 38.679), closed = -150.0, open = -20.0, duration = 8.0 },

            steps = {
                -- [1-5] optional vault part (Phantom USB)
                { type = 'hack', label = 'Hack the office keypad', coords = vec3(-614.977, -230.498, 38.428), prop = 'vw_prop_casino_keypad_01',
                  item = 'phantom_usb', minigame = 'pincracker', mg = { digits = 4, attempts = 6 }, opensDoor = { 'office_l', 'office_r' },
                  optional = true, needs = {} },
                { type = 'loot', label = 'Empty the watch tray', coords = vec3(-611.680, -230.849, 37.670), prop = 'mxc_jewelry_props_cratetray_01_a',
                  maxDistance = 2.5, time = 8, optional = true, takeProp = true, needs = { 1 },
                  loot = { items = { { 'rolex', 3, 5, 100 } } } },
                { type = 'hack', label = 'Get the safe code', coords = vec3(-613.850, -227.022, 37.993), prop = 'prop_monitor_04a',
                  item = 'phantom_usb', minigame = 'numbers', mg = { time = 20 }, revealsCode = true, optional = true, needs = { 1 } },
                { type = 'keycode', label = 'Enter the safe code', coords = vec3(-613.183, -241.482, 38.428), prop = 'vw_prop_casino_keypad_01',
                  opensVault = true, maxAttempts = 3, optional = true, needs = { 3 } },
                { type = 'smash', label = 'Smash the safe display case', coords = vec3(-609.043, -240.747, 38.106), prop = 'mxc_jewelry_props_vip_03_glass_a',
                  maxDistance = 2.5, time = 8, takeProp = true, optional = true, needs = { 4 },
                  loot = { items = {
                      { 'diamond', 1, 2, 100 }, { 'gold_ring', 2, 4, 100 }, { 'jewel_necklace', 1, 3, 100 },
                      { 'gold_chain', 1, 3, 100 }, { 'rolex', 1, 2, 100 },
                  } } },

                -- [6-13] display cases
                CASE('Ring & necklace case', vec3(-622.854, -240.600, 37.804), 'mix'),
                CASE('Wristwatch case',      vec3(-622.207, -241.721, 37.804), 'watch'),
                CASE('Ring case',            vec3(-621.063, -233.924, 37.804), 'ring'),
                CASE('Watch case',           vec3(-619.942, -233.276, 37.804), 'watch'),
                CASE('Ring case',            vec3(-617.327, -234.071, 37.803), 'ring'),
                CASE('Ring & necklace case', vec3(-616.680, -235.192, 37.803), 'mix'),
                CASE('Ring & necklace case', vec3(-618.424, -241.707, 37.803), 'mix'),
                CASE('Ring case',            vec3(-619.545, -242.355, 37.803), 'ring'),

                -- [14] hand-in (at one of the black market drop-off points)
                { type = 'deliver', label = 'Hand the jewelry to the buyer', randomBuyer = true, maxDistance = 6.0, time = 4,
                  buyerLocations = Config.Market.DropoffLocations,
                  deliverItems = { 'gold_ring', 'rolex', 'gold_chain', 'jewel_necklace', 'diamond' } },
            },
        },
    },
}
