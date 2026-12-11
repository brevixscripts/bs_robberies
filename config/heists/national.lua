-- =====================================================================
--  NATIONAL BANK (Pacific Standard)
--  Flow: [1-2] pick two door locks       [3-4] thermite on two gates
--        [5-6] office lock + vault code   [7] enter the code -> the vault opens
--        [8] thermite on safe A  -> [9-12] drill
--        [13] thermite on safe B -> [14-16] drill
-- =====================================================================

local OUTER_LOOT = { money = { 14000, 20000 }, items = { { 'gold_bar', 0, 1, 40 } } }   -- safe A drilling points
local INNER_LOOT = { money = { 18000, 26000 }, items = { { 'gold_bar', 1, 2, 70 } } }   -- safe B drilling points

-- One drilling point: position + heading, optional?, unlocked after step, inner (safe B)?
local function DRILL(p, optional, after, inner)
    return { type = 'drill', label = inner and 'Drill the inner deposit box' or 'Drill the deposit box', coords = p.xyz, heading = p.w,
             prop = false, maxDistance = 1.8, item = 'large_drill', minigame = 'drill', mg = { pins = 5 }, time = 12,
             optional = optional, needs = { after }, loot = inner and INNER_LOOT or OUTER_LOOT }
end

Config.Heists.national = {
    -- Display
    label       = 'National Bank Heist',
    description = 'The big score. Break through the doors and gates, get the vault code from the office, open the vault and drill out both inner safes.',
    image       = 'https://r2.fivemanage.com/nPZXLU0mrrsTHv9Nrjeml/VXj23s3cHI64.webp',
    tier        = 4,

    -- Requirements
    minLevel = 20, minPlayers = 4, maxPlayers = 6,
    police   = 7,
    cooldown = 180, cooldownGroup = 'big_banks',
    requiredItems = { 'lockpick', 'thermite', 'phantom_usb', 'large_drill' },   -- the full heist uses 4 thermite

    -- Rewards (the money comes from the drilling points above)
    rewards = { xp = 2200, gcoin = { 35, 55 } },

    -- Settings
    vaultOpenTime = 1200,

    -- Locations
    locations = {
        default = {
            label = 'National Bank',
            doors = {
                lp1    = { model = 'v_ilev_bk_door',              coords = vec3(237.770, 227.870, 106.426) },
                lp2    = { model = 'v_ilev_bk_door',              coords = vec3(256.617, 206.152, 110.433) },
                gate1  = { model = 'hei_v_ilev_bk_gate_pris',     coords = vec3(256.312, 220.658, 106.430) },
                gate2  = { model = 'hei_v_ilev_bk_gate2_pris',    coords = vec3(262.198, 222.519, 106.430) },
                office = { model = 'v_ilev_bk_door2',             coords = vec3(262.537, 215.058, 110.433) },
                locked = { model = 'v_ilev_bk_door',              coords = vec3(266.362, 217.570, 110.433) },   -- never opens
                safe1  = { model = 'hei_v_ilev_bk_safegate_pris', coords = vec3(251.858, 221.065, 101.832) },
                safe2  = { model = 'hei_v_ilev_bk_safegate_pris', coords = vec3(261.300, 214.505, 101.832) },
            },
            doorOpenTime = 1200,
            vaultDoor = { model = `v_ilev_bk_vaultdoor`, coords = vec3(255.228, 223.976, 102.393), closed = 160.0, open = 0.0, duration = 10.0 },

            steps = {
                -- [1-2] door locks
                { type = 'lockpick', label = 'Pick the door lock', coords = vec3(237.770, 227.870, 106.426), prop = 'v_ilev_bk_door',
                  maxDistance = 2.5, item = 'lockpick', minigame = 'lockpick', opensDoor = 'lp1', needs = {} },
                { type = 'lockpick', label = 'Pick the door lock', coords = vec3(256.617, 206.152, 110.433), prop = 'v_ilev_bk_door',
                  maxDistance = 2.5, item = 'lockpick', minigame = 'lockpick', opensDoor = 'lp2', needs = {} },
                -- [3-4] gates
                { type = 'thermite', label = 'Thermite on the gate', coords = vec3(256.312, 220.658, 106.430), prop = 'hei_v_ilev_bk_gate_pris',
                  maxDistance = 2.5, item = 'thermite', opensDoor = 'gate1', alarm = true, needs = {} },
                { type = 'thermite', label = 'Thermite on the gate', coords = vec3(262.198, 222.519, 106.430), prop = 'hei_v_ilev_bk_gate2_pris',
                  maxDistance = 2.5, item = 'thermite', opensDoor = 'gate2', alarm = true, needs = {} },
                -- [5-6] office and vault code
                { type = 'lockpick', label = 'Pick the office lock', coords = vec3(262.537, 215.058, 110.433), prop = 'v_ilev_bk_door2',
                  maxDistance = 2.5, item = 'lockpick', minigame = 'lockpick', opensDoor = 'office', needs = {} },
                { type = 'hack', label = 'Get the vault code', coords = vec3(265.352, 211.922, 110.449), prop = 'hei_prop_hei_bank_mon',
                  maxDistance = 2.5, item = 'phantom_usb', minigame = 'numbers', mg = { time = 18 }, revealsCode = true, needs = { 5 } },
                -- [7] vault
                { type = 'keycode', label = 'Enter the vault code', coords = vec3(252.917, 228.527, 102.088), prop = 'hei_prop_hei_securitypanel',
                  maxDistance = 2.5, opensVault = true, maxAttempts = 3, needs = { 1, 2, 3, 4, 5, 6 } },
                -- [8-12] safe A
                { type = 'thermite', label = 'Thermite on the inner safe gate', coords = vec3(251.858, 221.065, 101.832), prop = 'hei_v_ilev_bk_safegate_pris',
                  maxDistance = 2.5, item = 'thermite', opensDoor = 'safe1', needs = { 7 } },
                DRILL(vec4(258.9283, 218.2115, 101.6834, 335.6975), false, 8),
                DRILL(vec4(260.3204, 217.8200, 101.6834, 342.0211), false, 8),
                DRILL(vec4(258.9313, 213.8835, 101.6834, 150.1519), true,  8),
                DRILL(vec4(257.5732, 214.3631, 101.6834, 166.8189), true,  8),
                -- [13-16] safe B
                { type = 'thermite', label = 'Thermite on the second safe gate', coords = vec3(261.300, 214.505, 101.832), prop = 'hei_v_ilev_bk_safegate_pris',
                  maxDistance = 2.5, item = 'thermite', opensDoor = 'safe2', needs = { 9, 10 } },
                DRILL(vec4(264.6651, 216.2371, 101.6834, 334.2932), false, 13, true),
                DRILL(vec4(266.0347, 213.5517, 101.6834, 239.3176), true,  13, true),
                DRILL(vec4(263.3088, 212.3080, 101.6834, 145.2915), true,  13, true),
            },
        },
    },
}
