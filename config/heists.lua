-- =====================================================================
--  HEISTS
--
--  Heist fields
--    label / description / image : name, description, image (full URL, e.g. a webp from any image host)
--    tier          : difficulty tier (1-4), shown on the tablet card
--    minLevel      : minimum level to start
--    minPlayers / maxPlayers : crew size
--    police        : minimum police online
--    cooldown      : minutes, per location
--    cooldownGroup : shared cooldown group (Config.CooldownGroups)
--    requiredItems : tools needed to start (someone in the crew must have them)
--    optionalItems : tools needed for optional parts (display only)
--    rewards       : reward at the end of the heist (see below)
--
--  Step fields
--    type        : 'hack' | 'thermite' | 'drill' | 'lockpick' | 'grind' | 'loot' | 'keycode'
--                  'register' | 'smash' | 'aim_clerk' | 'spoof' | 'deliver' | 'tow'
--    label       : task text
--    coords      : location of the step
--    heading     : direction the player faces (when drilling)
--    prop        : model of the prop the interaction is attached to (may be a list; false = no prop)
--    item        : required tool (Config.Tools), it wears out when used
--    minigame    : 'numbers' | 'pincracker' | 'lockpick' | 'drill'  (mg = { ... } overrides the defaults)
--    time        : duration of the action (s)
--    maxDistance : maximum distance from the step (default: Config.MaxStepDistance)
--    alarm       : true = alerts the police when the step starts
--    optional    : true = the step can be skipped
--    needs       : { 1, 2 } = becomes available after these steps (parallel steps); {} = available right away
--    loot        : loot given for the step (same format as rewards)
--    takeProp    : true = the prop disappears (taken), it returns when the cooldown ends
--    opensDoor   : name(s) of the door(s) from the location's `doors` list that the step opens
--    opensVault  : true = opens the location's vault door (vaultDoor)
--    revealsCode : true = shows the crew the code of the keycode step
--    maxAttempts : keycode step: alarm after this many wrong attempts
--    deliverItems: items the buyer accepts on hand-in
--    randomBuyer : true = the buyer stands at a random point (Config.HeistBuyerLocations or buyerLocations)
--
--  Reward format
--    money = { min, max }                    -- money, split across the crew (Config.HeistPayoutAccount;
--                                               on drill steps Config.DirtyAccount = dirty money, except ATM)
--    items = { { name, min, max, chance } }  -- chance 0-100, per member
--    xp    = number                          -- per member
--    gcoin = { min, max }                    -- per member (premium currency)
-- =====================================================================

Config.MaxStepDistance = 3.5   -- default maximum distance from a step (m)

-- Shared cooldown groups: only one heist of a group can run at a time,
-- after it ends the whole group is locked for `cooldown` minutes.
Config.CooldownGroups = {
    big_banks = { cooldown = 90 },
}

-- ---------------------------------------------------------------------
-- Limits for parallel heists
--   * the same location (e.g. Fleeca - Hawick Ave) can only run once at a time,
--     other locations can still be started
--   * AlwaysAllowed: can be started any time and does not count towards any limit
--   * Exclusive: while one of these runs, nothing else can start; and it can only
--     start when no other heist is running (ExclusiveNeedsEmpty = true)
--   * Groups: at most `max` heists of the listed ones can run at the same time
-- ---------------------------------------------------------------------
Config.HeistLimits = {
    AlwaysAllowed = { 'atm', 'car_theft' },
    Exclusive = { 'national' },
    ExclusiveNeedsEmpty = true,
    Groups = {
        { label = 'Big heists', heists = { 'ifruit', 'jewelry', 'fleeca', 'container' }, max = 2 },
    },
}

-- Store robbery: cash register and safe prop models
local STORE_TILLS = { 'prop_till_01', 'prop_till_02', 'prop_till_03', 'prop_till_01_dam' }
local STORE_SAFES = { 'p_v_43_safe_s', 'prop_ld_int_safe_01', 'v_ilev_gangsafe', 'prop_v_safe' }

-- ---------------------------------------------------------------------
-- iFruit Rockford Hills (cfx-mxc-ifruitstore MLO)
--   office keypad -> office laptop (code) -> security door code -> security laptop
--   -> take the computers + warehouse boxes -> buyer
-- ---------------------------------------------------------------------
local function IFRUIT_TAKE(label, model, coords, item, time)
    return { type = 'loot', label = label, coords = coords, prop = model, maxDistance = 2.5, time = time or 3, optional = true,
             takeProp = true, loot = { items = { { item, 1, 1, 100 } } } }
end

-- warehouse box column (bottom to top): prop, height, label, received item
local function IFRUIT_COLUMN(out, x, y, keymouse)
    local col = {
        { 'mxc_ifruit_prop_boxstack_speakers_1',    17.881, 'Take the speakers',   'stolen_speaker' },
        { 'mxc_ifruit_prop_boxstack_headsetsv2_1',  18.182, 'Take the headsets', 'stolen_headset' },
        { 'mxc_ifruit_prop_boxstack_earbleeds_1',   18.552, 'Take the earbuds', 'stolen_earbuds' },
        { keymouse,                                 18.922, 'Take the keyboards', 'stolen_keyboard' },
        { 'mxc_ifruit_prop_boxstack_rechargers_2',  19.240, 'Take the chargers',       'stolen_charger' },
    }
    for _, c in ipairs(col) do out[#out + 1] = IFRUIT_TAKE(c[3], c[1], vec3(x, y, c[2]), c[4], 2) end
end

local IFRUIT_ROCKFORD_STEPS = {
    { type = 'hack', label = 'Hack the office keypad', coords = vec3(-1246.780, -805.685, 18.131),
      prop = 'vw_prop_casino_keypad_01', minigame = 'pincracker', mg = { digits = 4, attempts = 6 }, opensDoor = 'office' },
    { type = 'hack', label = 'Search the office laptop for the access code', coords = vec3(-1249.4196, -801.2293, 18.5969),
      minigame = 'numbers', mg = { time = 20 }, revealsCode = true },
    { type = 'keycode', label = 'Enter the code at the security door', coords = vec3(-1244.405, -808.724, 18.131),
      prop = 'vw_prop_casino_keypad_01', opensDoor = 'security', maxAttempts = 3 },
    { type = 'hack', label = 'Disable the security system', coords = vec3(-1245.3975, -812.2425, 18.8865),
      item = 'phantom_usb', minigame = 'numbers', mg = { time = 18 } },
    IFRUIT_TAKE('Take the computer', 'mxc_ifruit_prop_case1', vec3(-1238.488, -797.117, 18.177), 'stolen_pc', 5),
    IFRUIT_TAKE('Take the computer', 'mxc_ifruit_prop_case1', vec3(-1236.474, -795.544, 18.177), 'stolen_pc', 5),
}
-- warehouse: 4 columns x 5 boxes (x, y, model of the keyboard box)
IFRUIT_COLUMN(IFRUIT_ROCKFORD_STEPS, -1245.469, -802.120, 'mxc_ifruit_prop_boxstack_keymouse_1')
IFRUIT_COLUMN(IFRUIT_ROCKFORD_STEPS, -1247.345, -803.587, 'mxc_ifruit_prop_boxstack_keymouse_2')
IFRUIT_COLUMN(IFRUIT_ROCKFORD_STEPS, -1240.637, -808.320, 'mxc_ifruit_prop_boxstack_keymouse_1')
IFRUIT_COLUMN(IFRUIT_ROCKFORD_STEPS, -1242.511, -809.784, 'mxc_ifruit_prop_boxstack_keymouse_2')
-- hand-in to the heist buyer (random point: Config.HeistBuyerLocations)
IFRUIT_ROCKFORD_STEPS[#IFRUIT_ROCKFORD_STEPS + 1] = {
    type = 'deliver', label = 'Hand the goods to the buyer', randomBuyer = true,
    maxDistance = 6.0, time = 4,
    deliverItems = { 'stolen_phone', 'stolen_tablet', 'stolen_monitor', 'stolen_pc', 'stolen_speaker', 'stolen_headset',
                     'stolen_earbuds', 'stolen_keyboard', 'stolen_charger', 'stolen_usb', 'stolen_laptop' },
}


-- ---------------------------------------------------------------------
-- Heist buyers (the loot has to be brought here at the end of a heist)
--   Every heist gets a random point from the list, never the same as the last time.
--   This is NOT the black market (its couriers are in config/market.lua).
--   coords = ped position + heading
-- ---------------------------------------------------------------------
Config.HeistBuyerLocations = {
    { coords = vec4(1240.70, -3168.60, 6.10, 270.0),   label = 'Elysian Island, docks' },
    { coords = vec4(-14.18, -1441.33, 31.10, 180.0),   label = 'Forum Drive, Strawberry' },
    { coords = vec4(-1145.50, -1987.60, 13.16, 45.0),  label = 'LSIA, rear warehouses' },
    { coords = vec4(717.80, -963.90, 30.40, 270.0),    label = 'La Mesa, clothing factory' },
    { coords = vec4(-430.50, -1728.00, 19.40, 75.0),   label = 'Rancho, scrapyard' },
    { coords = vec4(1392.20, -2049.20, 52.00, 40.0),   label = 'El Burro Heights, oil fields' },
    { coords = vec4(-1080.70, -1677.30, 4.58, 300.0),  label = 'Vespucci, canals' },
}

-- ---------------------------------------------------------------------
-- Vangelico display case loot: 'ring' | 'watch' | 'mix' (ring + necklace)
-- ---------------------------------------------------------------------
local JEWEL_LOOT = {
    ring  = { items = { { 'gold_ring', 1, 2, 100 }, { 'diamond', 1, 1, 10 } } },
    watch = { items = { { 'rolex', 1, 2, 100 } } },
    mix   = { items = { { 'gold_ring', 1, 1, 100 }, { 'jewel_necklace', 1, 1, 80 }, { 'gold_chain', 1, 1, 40 } } },
}
local function JEWEL_CASE(label, coords, kind)
    return { type = 'smash', label = label, coords = coords, prop = 'mxc_jewelry_props_stand_04_glass_a', maxDistance = 2.0,
             time = 4, optional = true, alarm = true, takeProp = true, needs = {}, loot = JEWEL_LOOT[kind] }
end

-- ---------------------------------------------------------------------
-- Fleeca branch steps:
--   [1] hack the vault panel (Phantom USB) -> the vault door slowly opens
--   [2] thermite on the inner gate -> the gate opens
--   [3..5] three drilling points (two required, the third optional)
-- ---------------------------------------------------------------------
-- money received per drilling point
local FLEECA_LOOT = {
    { money = { 8000, 12000 } },
    { money = { 8000, 12000 } },
    { money = { 7000, 10000 } },
}
local function FLEECA(label, d)
    local steps = {
        { type = 'hack', label = 'Hack the vault panel', coords = d.panel.xyz, prop = false, maxDistance = 2.0,
          item = 'phantom_usb', minigame = 'pincracker', alarm = true, opensVault = true },
        { type = 'thermite', label = 'Thermite on the inner gate', coords = d.gate, prop = 'v_ilev_gb_vaubar', maxDistance = 2.5,
          item = 'thermite', opensDoor = 'gate', needs = { 1 },
          lock = d.lock },
    }
    for i, p in ipairs(d.drills) do
        steps[#steps + 1] = { type = 'drill', label = 'Drill the deposit box', coords = p.xyz, heading = p.w, prop = false, maxDistance = 1.8,
            item = 'large_drill', minigame = 'drill', time = 12, optional = i == 3, needs = { 2 }, loot = FLEECA_LOOT[i] }
    end
    return {
        label = label,
        vaultDoor = { model = `v_ilev_gb_vauldr`, coords = d.vault, closed = d.closed, open = d.open, duration = 8.0 },
        doors = { gate = { model = 'v_ilev_gb_vaubar', coords = d.gate } },
        doorOpenTime = 600,
        steps = steps,
    }
end

-- National Bank drilling point: position + heading, optional?, after which thermite step, inner (second) vault?
local function NATIONAL_DRILL(p, optional, after, inner)
    return { type = 'drill', label = inner and 'Drill the inner deposit box' or 'Drill the deposit box', coords = p.xyz, heading = p.w,
             prop = false, maxDistance = 1.8, item = 'large_drill', minigame = 'drill', mg = { pins = 5 }, time = 12,
             optional = optional, needs = { after },
             loot = inner and { money = { 18000, 26000 }, items = { { 'gold_bar', 1, 2, 70 } } }
                         or { money = { 14000, 20000 }, items = { { 'gold_bar', 0, 1, 40 } } } }
end

Config.Heists = {

    -- =================================================================
    --  STORE ROBBERY
    -- =================================================================
    store = {
        label = 'Convenience Store Robbery', tier = 1, image = 'https://r2.fivemanage.com/nPZXLU0mrrsTHv9Nrjeml/9xiGqJ9VfGW8.webp',
        description = 'Point a gun at the clerk, empty the register and, if you dare, crack the back safe.',
        minLevel = 1, minPlayers = 1, maxPlayers = 2,
        police = 1,
        cooldown = 20,
        requiredItems = {},
        requiresWeapon = true,             -- a weapon is required to start
        locations = {
            innocence = {
                label = '24/7 Innocence Blvd',
                clerk = vec4(24.47, -1345.49, 29.50, 270.0),   -- clerk position + heading
                steps = {
                    { type = 'aim_clerk', coords = vec3(24.47, -1345.49, 29.50), alarm = true, time = 8 },
                    { type = 'register',  coords = vec3(24.94, -1347.30, 29.50), prop = STORE_TILLS, time = 15,
                      loot = { money = { 1200, 2200 } } },
                    { type = 'lockpick',  coords = vec3(28.21, -1338.83, 29.50), prop = STORE_SAFES, item = 'lockpick', minigame = 'lockpick', optional = true, needs = { 1 },
                      loot = { money = { 2000, 3500 } } },
                },
            },
            grove = {
                label = 'LTD Grove Street',
                clerk = vec4(-46.73, -1758.38, 29.42, 50.0),
                steps = {
                    { type = 'aim_clerk', coords = vec3(-46.73, -1758.38, 29.42), alarm = true, time = 8 },
                    { type = 'register',  coords = vec3(-47.24, -1757.65, 29.42), prop = STORE_TILLS, time = 15,
                      loot = { money = { 1200, 2200 } } },
                    { type = 'lockpick',  coords = vec3(-43.43, -1748.30, 29.42), prop = STORE_SAFES, item = 'lockpick', minigame = 'lockpick', optional = true, needs = { 1 },
                      loot = { money = { 2000, 3500 } } },
                },
            },
            clinton = {
                label = '24/7 Clinton Ave',
                clerk = vec4(372.54, 326.38, 103.57, 255.0),
                steps = {
                    { type = 'aim_clerk', coords = vec3(372.54, 326.38, 103.57), alarm = true, time = 8 },
                    { type = 'register',  coords = vec3(373.14, 328.62, 103.57), prop = STORE_TILLS, time = 15,
                      loot = { money = { 1200, 2200 } } },
                    { type = 'lockpick',  coords = vec3(378.17, 333.44, 103.57), prop = STORE_SAFES, item = 'lockpick', minigame = 'lockpick', optional = true, needs = { 1 },
                      loot = { money = { 2000, 3500 } } },
                },
            },
        },
        rewards = { xp = 60, gcoin = { 0, 2 } },
    },

    -- =================================================================
    --  ATM ROBBERY (tow rope + vehicle + drill)
    -- =================================================================
    atm = {
        label = 'ATM Robbery', tier = 1, image = 'https://r2.fivemanage.com/nPZXLU0mrrsTHv9Nrjeml/P0lzMdDMQgYK.webp',
        description = 'Tie the wall ATM to your car, rip it out, drill it open and bring the cassettes to the buyer.',
        minLevel = 2, minPlayers = 1, maxPlayers = 2,
        police = 1,
        cooldown = 15,                      -- minutes, per ATM
        requiredItems = { 'tow_rope', 'large_drill' },
        atmModels = { `prop_atm_02`, `prop_atm_03`, `prop_fleeca_atm` },   -- ATM models that can be ripped out (wall ATMs)
        tow = {
            ropeLength      = 6.0,          -- rope length (m)
            pullDistance    = 2.5,          -- distance the ATM has to move away from the wall (m)
            blockedClasses  = { [8]=true, [13]=true, [14]=true, [15]=true, [16]=true, [21]=true },   -- blocked vehicle classes (motorcycle, bicycle, boat, heli, plane, train)
            maxTime         = 60,           -- seconds to rip it out after attaching the rope
        },
        steps = {
            { type = 'tow',   item = 'tow_rope', alarm = true },
            { type = 'drill', item = 'large_drill', minigame = 'drill', time = 12, maxDistance = 6.0,
              loot = { items = { { 'atm_cassette', 2, 4, 100 } } } },
            { type = 'deliver', time = 4, maxDistance = 6.0, deliverItems = { 'atm_cassette' } },
        },
        -- cassette buyer: stands at a random point per heist (Config.HeistBuyerLocations)
        buyer = {
            model    = 's_m_y_dealer_01',
            scenario = 'WORLD_HUMAN_SMOKING',
            pricePerCassette = { 1200, 2500 },   -- price per cassette (rolled separately for each cassette)
        },
        rewards = { xp = 90, gcoin = { 1, 3 } },
    },

    -- =================================================================
    --  CAR THEFT
    -- =================================================================
    car_theft = {
        label = 'Car Theft', tier = 2, image = 'https://r2.fivemanage.com/nPZXLU0mrrsTHv9Nrjeml/h9F3TlfFTzOo.webp',
        description = 'A buyer wants a specific car. Bypass the immobilizer and deliver it undamaged.',
        minLevel = 3, minPlayers = 1, maxPlayers = 2,
        police = 2,
        cooldown = 30,                       -- minutes, per crew
        requiredItems = { 'spoofing_card' },
        vehicles = {                         -- randomly chosen cars, value = payout
            { model = 'zentorno', label = 'Pegassi Zentorno', value = 6500 },
            { model = 't20',      label = 'Progen T20',       value = 6750 },
            { model = 'osiris',   label = 'Pegassi Osiris',   value = 6250 },
            { model = 'italigtb', label = 'Grotti Itali GTB', value = 5750 },
            { model = 'pariah',   label = 'Ocelot Pariah',    value = 5250 },
        },
        spawns = {                           -- possible vehicle locations
            vec4(-830.92, 115.55, 55.20, 90.0),
            vec4(-1546.44, 425.83, 109.50, 270.0),
            vec4(-102.30, 823.20, 235.70, 15.0),
            vec4(-1896.28, 642.71, 130.21, 140.0),
        },
        dropoffs = {                         -- drop-off points
            vec3(1204.20, -3116.80, 5.50),
            vec3(-1153.73, -2006.33, 13.18),
        },
        minHealth = 700.0,                  -- below this condition the payout is reduced
        trackerTime = 120,                  -- seconds the police receives a GPS signal
        steps = {
            { type = 'spoof',   item = 'spoofing_card', minigame = 'pincracker', alarm = true },
            { type = 'deliver', maxDistance = 8.0 },
        },
        rewards = {
            money = { 0, 0 },               -- the payout is based on vehicles[].value
            items = { { 'car_parts', 1, 3, 60 } },
            xp = 140, gcoin = { 2, 5 },
        },
    },

    -- =================================================================
    --  iFRUIT STORE (MLO required)
    -- =================================================================
    ifruit = {
        label = 'iFruit Store Robbery', tier = 2, image = 'https://r2.fivemanage.com/nPZXLU0mrrsTHv9Nrjeml/AUCvNq1EEvy7.webp',
        description = 'Break into the office, get the security door code, disable the alarm, clear out the store and the warehouse, then take it all to the buyer.',
        minLevel = 4, minPlayers = 1, maxPlayers = 3,
        police = 2,
        cooldown = 45,
        requiredItems = { 'phantom_usb' },
        locations = {
            rockford = {
                label = 'iFruit – Rockford Hills',
                steps = IFRUIT_ROCKFORD_STEPS,
                -- locked doors until an `opensDoor` step opens them
                doors = {
                    office   = { model = 'mxc_littleifruit_prop_staffdoor', coords = vec3(-1247.796, -804.531, 17.986) },
                    security = { model = 'mxc_littleifruit_prop_staffdoor', coords = vec3(-1243.533, -809.985, 17.986) },
                },
                doorOpenTime = 600,   -- seconds the door stays open
            },
        },
        -- balance note: the stolen goods are worth ~$10 200 at most, so the cash part is capped at $4 000
        rewards = { money = { 1500, 4000 }, xp = 180, gcoin = { 3, 6 } },
    },

    -- =================================================================
    --  VANGELICO JEWELRY STORE
    -- =================================================================
    jewelry = {
        label = 'Vangelico Jewelry Store', tier = 2, image = 'https://r2.fivemanage.com/nPZXLU0mrrsTHv9Nrjeml/GIsNSCUBWhXD.webp',
        description = 'Smash the display cases (a melee weapon or firearm is required), then bring the jewelry to the buyer. Optionally: use a Phantom USB to break into the office, get the safe code and empty the big display case.',
        minLevel = 5, minPlayers = 1, maxPlayers = 4,
        police = 3,
        cooldown = 60,
        requiredItems = {},
        optionalItems = { 'phantom_usb' },  -- for the optional vault part
        smashWeapons = {                    -- weapons that can smash the display cases
            `WEAPON_BAT`, `WEAPON_CROWBAR`, `WEAPON_HAMMER`, `WEAPON_GOLFCLUB`,
            `WEAPON_PISTOL`, `WEAPON_COMBATPISTOL`, `WEAPON_ASSAULTRIFLE`, `WEAPON_CARBINERIFLE`, `WEAPON_SMG`,
        },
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
                      -- balance note: the whole haul is worth ~$58 500 at most
                      loot = { items = {
                          { 'diamond', 1, 2, 100 }, { 'gold_ring', 2, 4, 100 }, { 'jewel_necklace', 1, 3, 100 },
                          { 'gold_chain', 1, 3, 100 }, { 'rolex', 1, 2, 100 },
                      } } },
                    -- [6-13] display cases (name, position, loot type)
                    JEWEL_CASE('Ring & necklace case', vec3(-622.854, -240.600, 37.804), 'mix'),
                    JEWEL_CASE('Wristwatch case',            vec3(-622.207, -241.721, 37.804), 'watch'),
                    JEWEL_CASE('Ring case',                  vec3(-621.063, -233.924, 37.804), 'ring'),
                    JEWEL_CASE('Watch case',                 vec3(-619.942, -233.276, 37.804), 'watch'),
                    JEWEL_CASE('Ring case',                  vec3(-617.327, -234.071, 37.803), 'ring'),
                    JEWEL_CASE('Ring & necklace case', vec3(-616.680, -235.192, 37.803), 'mix'),
                    JEWEL_CASE('Ring & necklace case', vec3(-618.424, -241.707, 37.803), 'mix'),
                    JEWEL_CASE('Ring case',                  vec3(-619.545, -242.355, 37.803), 'ring'),
                    -- [14] hand-in to the buyer (at one of the market drop-off points)
                    { type = 'deliver', label = 'Hand the jewelry to the buyer', randomBuyer = true, maxDistance = 6.0, time = 4,
                      buyerLocations = Config.Market.DropoffLocations,
                      deliverItems = { 'gold_ring', 'rolex', 'gold_chain', 'jewel_necklace', 'diamond' } },
                },
            },
        },
        rewards = { xp = 220, gcoin = { 4, 8 } },
    },

    -- =================================================================
    --  FLEECA BANKS
    -- =================================================================
    fleeca = {
        label = 'Bank Robbery', tier = 2, image = 'https://r2.fivemanage.com/nPZXLU0mrrsTHv9Nrjeml/jiIBWIFVCFLZ.webp',
        description = 'Hack the vault panel (Phantom USB), burn through the inner gate with thermite, then drill out the deposit boxes.',
        minLevel = 6, minPlayers = 2, maxPlayers = 4,
        police = 4,
        cooldown = 60,                       -- minutes, per branch
        requiredItems = { 'phantom_usb', 'thermite', 'large_drill' },
        vaultOpenTime = 600,                 -- seconds the vault stays open
        -- per branch: vault = vault door position, closed / open = closed / open angle,
        -- panel = vault panel, gate = inner gate, drills = drilling points (position + heading),
        -- lock = (optional) exact thermite position: vec4(x, y, z, heading)
        locations = {
            legion = FLEECA('Fleeca – Legion Square', {
                vault = vec3(148.027, -1044.364, 29.507), closed = -110.154, open = 149.846,
                panel = vec4(146.9034, -1046.1027, 29.3681, 234.0456),
                gate  = vec3(150.291, -1047.629, 29.666),
                drills = { vec4(150.3278, -1049.8346, 29.3464, 243.0155), vec4(148.1044, -1050.7745, 29.3464, 155.9636), vec4(146.8124, -1048.5474, 29.3463, 65.5053) },
            }),
            hawick = FLEECA('Fleeca – Hawick Ave', {
                vault = vec3(312.358, -282.730, 54.304), closed = -110.134, open = 149.846,
                panel = vec4(311.1990, -284.4293, 54.1648, 243.5349),
                gate  = vec3(314.624, -285.994, 54.463),
                drills = { vec4(314.9255, -288.2771, 54.1431, 250.7849), vec4(312.3720, -289.1089, 54.1431, 149.1984), vec4(311.1617, -286.9261, 54.1430, 56.4141) },
            }),
            burton = FLEECA('Fleeca – Boulevard Del Perro', {
                vault = vec3(-352.737, -53.572, 49.175), closed = -109.140, open = 149.846,
                panel = vec4(-353.8896, -55.3273, 49.0366, 216.4828),
                gate  = vec3(-350.414, -56.797, 49.335),
                drills = { vec4(-350.0846, -59.0869, 49.0149, 247.9375), vec4(-352.5804, -59.9667, 49.0149, 164.5430), vec4(-353.8890, -57.7180, 49.0148, 77.8558) },
            }),
            great_ocean = FLEECA('Fleeca – Great Ocean Hwy', {
                vault = vec3(-2958.539, 482.271, 15.836), closed = -2.458, open = -105.0,
                panel = vec4(-2956.5688, 481.7026, 15.6972, 345.8084),
                gate  = vec3(-2956.116, 485.421, 15.995),
                drills = { vec4(-2953.9824, 486.3794, 15.6754, 352.5023), vec4(-2952.4854, 484.1386, 15.6754, 243.5554), vec4(-2954.1641, 482.4675, 15.6753, 171.5779) },
            }),
        },
        rewards = { xp = 400, gcoin = { 8, 14 } },
    },


    -- =================================================================
    --  NATIONAL BANK (Pacific Standard)
    -- =================================================================
    national = {
        label = 'National Bank Heist', tier = 4, image = 'https://r2.fivemanage.com/nPZXLU0mrrsTHv9Nrjeml/VXj23s3cHI64.webp',
        description = 'The big score. Break through the doors and gates, get the vault code from the office, open the vault and drill out both inner safes.',
        minLevel = 20, minPlayers = 4, maxPlayers = 6,
        police = 7,
        cooldown = 180, cooldownGroup = 'big_banks',
        requiredItems = { 'lockpick', 'thermite', 'phantom_usb', 'large_drill' },   -- the full heist needs 4 thermite
        vaultOpenTime = 1200,
        locations = {
            default = {
                label = 'National Bank',
                doors = {
                    lp1      = { model = 'v_ilev_bk_door',             coords = vec3(237.770, 227.870, 106.426) },
                    lp2      = { model = 'v_ilev_bk_door',             coords = vec3(256.617, 206.152, 110.433) },
                    gate1    = { model = 'hei_v_ilev_bk_gate_pris',    coords = vec3(256.312, 220.658, 106.430) },
                    gate2    = { model = 'hei_v_ilev_bk_gate2_pris',   coords = vec3(262.198, 222.519, 106.430) },
                    office   = { model = 'v_ilev_bk_door2',            coords = vec3(262.537, 215.058, 110.433) },
                    locked   = { model = 'v_ilev_bk_door',             coords = vec3(266.362, 217.570, 110.433) },   -- never opens
                    safe1    = { model = 'hei_v_ilev_bk_safegate_pris', coords = vec3(251.858, 221.065, 101.832) },
                    safe2    = { model = 'hei_v_ilev_bk_safegate_pris', coords = vec3(261.300, 214.505, 101.832) },
                },
                doorOpenTime = 1200,
                vaultDoor = { model = `v_ilev_bk_vaultdoor`, coords = vec3(255.228, 223.976, 102.393), closed = 160.0, open = 0.0, duration = 10.0 },
                steps = {
                    -- [1-2] lockpicking the doors
                    { type = 'lockpick', label = 'Pick the door lock', coords = vec3(237.770, 227.870, 106.426), prop = 'v_ilev_bk_door',
                      maxDistance = 2.5, item = 'lockpick', minigame = 'lockpick', opensDoor = 'lp1', needs = {} },
                    { type = 'lockpick', label = 'Pick the door lock', coords = vec3(256.617, 206.152, 110.433), prop = 'v_ilev_bk_door',
                      maxDistance = 2.5, item = 'lockpick', minigame = 'lockpick', opensDoor = 'lp2', needs = {} },
                    -- [3-4] thermite on the gates
                    { type = 'thermite', label = 'Thermite on the gate', coords = vec3(256.312, 220.658, 106.430), prop = 'hei_v_ilev_bk_gate_pris',
                      maxDistance = 2.5, item = 'thermite', opensDoor = 'gate1', alarm = true, needs = {} },
                    { type = 'thermite', label = 'Thermite on the gate', coords = vec3(262.198, 222.519, 106.430), prop = 'hei_v_ilev_bk_gate2_pris',
                      maxDistance = 2.5, item = 'thermite', opensDoor = 'gate2', alarm = true, needs = {} },
                    -- [5] office door, [6] office computer (vault code)
                    { type = 'lockpick', label = 'Pick the office lock', coords = vec3(262.537, 215.058, 110.433), prop = 'v_ilev_bk_door2',
                      maxDistance = 2.5, item = 'lockpick', minigame = 'lockpick', opensDoor = 'office', needs = {} },
                    { type = 'hack', label = 'Get the vault code', coords = vec3(265.352, 211.922, 110.449), prop = 'hei_prop_hei_bank_mon',
                      maxDistance = 2.5, item = 'phantom_usb', minigame = 'numbers', mg = { time = 18 }, revealsCode = true, needs = { 5 } },
                    -- [7] code on the security panel -> the vault opens
                    { type = 'keycode', label = 'Enter the vault code', coords = vec3(252.917, 228.527, 102.088), prop = 'hei_prop_hei_securitypanel',
                      maxDistance = 2.5, opensVault = true, maxAttempts = 3, needs = { 1, 2, 3, 4, 5, 6 } },
                    -- [8] thermite on the gate of safe A, [9-12] drilling points
                    { type = 'thermite', label = 'Thermite on the inner safe gate', coords = vec3(251.858, 221.065, 101.832), prop = 'hei_v_ilev_bk_safegate_pris',
                      maxDistance = 2.5, item = 'thermite', opensDoor = 'safe1', needs = { 7 } },
                    NATIONAL_DRILL(vec4(258.9283, 218.2115, 101.6834, 335.6975), false, 8),
                    NATIONAL_DRILL(vec4(260.3204, 217.8200, 101.6834, 342.0211), false, 8),
                    NATIONAL_DRILL(vec4(258.9313, 213.8835, 101.6834, 150.1519), true, 8),
                    NATIONAL_DRILL(vec4(257.5732, 214.3631, 101.6834, 166.8189), true, 8),
                    -- [13] thermite on the gate of safe B, [14-16] drilling points
                    { type = 'thermite', label = 'Thermite on the second safe gate', coords = vec3(261.300, 214.505, 101.832), prop = 'hei_v_ilev_bk_safegate_pris',
                      maxDistance = 2.5, item = 'thermite', opensDoor = 'safe2', needs = { 9, 10 } },
                    NATIONAL_DRILL(vec4(264.6651, 216.2371, 101.6834, 334.2932), false, 13, true),
                    NATIONAL_DRILL(vec4(266.0347, 213.5517, 101.6834, 239.3176), true, 13, true),
                    NATIONAL_DRILL(vec4(263.3088, 212.3080, 101.6834, 145.2915), true, 13, true),
                },
            },
        },
        rewards = { xp = 2200, gcoin = { 35, 55 } },
    },

    -- =================================================================
    --  CONTAINER HEIST (harbor)
    -- =================================================================
    container = {
        label = 'Container Heist', tier = 3, image = 'https://r2.fivemanage.com/nPZXLU0mrrsTHv9Nrjeml/lLPXUD1951K5.webp',
        description = 'Cut open the container doors with an angle grinder, fight off the arriving guards, break open the crates and bring the loot to the buyer.',
        minLevel = 9, minPlayers = 2, maxPlayers = 4,
        police = 4,
        cooldown = 75,
        requiredItems = { 'angle_grinder' },
        -- containers that can be broken into: model = the original GTA container (it is moved underground),
        -- coords = its position, crate = position of the crate inside, door = where the crew stands while cutting (position + heading)
        containers = {
            A = { model = 'prop_contr_03b_ld', coords = vec3(959.113, -3101.609, 4.890), crate = vec3(959.113, -3101.609, 4.95), door = vec4(960.1052, -3101.8125, 5.9007, 82.3101) },
            B = { model = 'prop_contr_03b_ld', coords = vec3(959.015, -3093.330, 4.890), crate = vec3(959.015, -3093.330, 4.95), door = vec4(957.9958, -3093.2805, 5.9008, 262.5837) },
        },
        crateModel = 'gr_prop_gr_crates_weapons_01a',   -- model of the crate inside the container
        -- guards: arrive when the first container is opened; amount = crew size * perMember (between min and max)
        guards = {
            model = `s_m_y_blackops_01`,
            weapon = `WEAPON_SMG`,
            accuracy = 30, armour = 50, health = 200,
            perMember = 4, min = 4, max = 20,
            spawns = {   -- possible arrival points (random)
                vec4(975.0, -3105.0, 5.0, 90.0),  vec4(975.0, -3090.0, 5.0, 90.0),  vec4(943.0, -3105.0, 5.0, 270.0),
                vec4(943.0, -3088.0, 5.0, 270.0), vec4(960.0, -3120.0, 5.0, 0.0),   vec4(960.0, -3075.0, 5.0, 180.0),
                vec4(978.0, -3097.0, 5.0, 90.0),  vec4(940.0, -3097.0, 5.0, 270.0), vec4(968.0, -3118.0, 5.0, 20.0),
                vec4(950.0, -3118.0, 5.0, 340.0), vec4(968.0, -3077.0, 5.0, 160.0), vec4(950.0, -3077.0, 5.0, 200.0),
            },
        },
        locations = {
            port = {
                label = 'Port of Los Santos - Yard B',
                steps = {
                    -- [1-2] cutting the container doors with the grinder
                    { type = 'grind', label = 'Cut off the container door', coords = vec3(960.1052, -3101.8125, 5.9007), heading = 82.3101,
                      prop = false, maxDistance = 5.0, item = 'angle_grinder', time = 6, alarm = true, opensContainer = 'A', needs = {} },
                    { type = 'grind', label = 'Cut off the container door', coords = vec3(957.9958, -3093.2805, 5.9008), heading = 262.5837,
                      prop = false, maxDistance = 5.0, item = 'angle_grinder', time = 6, alarm = true, opensContainer = 'B', needs = {} },
                    -- [3-4] unloading the crates
                    { type = 'loot', label = 'Unload the crate (container A)', coords = vec3(959.113, -3101.609, 4.95), prop = { 'gr_prop_gr_crates_weapons_01a', 'prop_box_wood02a_pu' },
                      maxDistance = 3.0, time = 8, needs = { 1 },
                      loot = { items = { { 'contraband_crate', 1, 1, 100 }, { 'weapon_parts', 2, 4, 90 } } } },
                    { type = 'loot', label = 'Unload the crate (container B)', coords = vec3(959.015, -3093.330, 4.95), prop = { 'gr_prop_gr_crates_weapons_01a', 'prop_box_wood02a_pu' },
                      maxDistance = 3.0, time = 8, needs = { 2 },
                      loot = { items = { { 'contraband_crate', 1, 1, 100 }, { 'weapon_parts', 2, 4, 90 } } } },
                    -- [5] hand-in to the buyer
                    { type = 'deliver', label = 'Hand the loot to the buyer', randomBuyer = true, maxDistance = 6.0, time = 4,
                      deliverItems = { 'contraband_crate', 'weapon_parts' } },
                },
            },
        },
        weaponRewards = {                    -- weapon reward at the end, one roll per member (chance = chance %)
            { weapon = 'WEAPON_PISTOL50',   ammo = 36, chance = 25 },
            { weapon = 'WEAPON_MICROSMG',   ammo = 60, chance = 10 },
        },
        rewards = { money = { 10000, 16000 }, xp = 650, gcoin = { 10, 18 } },
    },
}

-- Remove the heists that are switched off in Config.EnabledHeists (config/shared.lua)
for id, enabled in pairs(Config.EnabledHeists or {}) do
    if enabled == false then Config.Heists[id] = nil end
end
