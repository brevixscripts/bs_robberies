-- =====================================================================
--  FLEECA BANKS
--  Flow: [1] hack the vault panel (Phantom USB) -> the vault door slowly opens
--        [2] thermite on the inner gate -> the gate opens
--        [3-5] drill three deposit boxes (two required, the third optional)
-- =====================================================================

local DRILL_LOOT = {               -- money per drilling point (paid as dirty money)
    { money = { 8000, 12000 } },
    { money = { 8000, 12000 } },
    { money = { 7000, 10000 } },
}

-- One branch. d = {
--   vault  = vault door position, closed / open = door angle when closed / open,
--   panel  = vault panel (vec4), gate = inner gate position,
--   drills = { vec4, vec4, vec4 } drilling points (position + heading),
--   lock   = (optional) exact thermite position, vec4(x, y, z, heading)
-- }
local function BRANCH(label, d)
    local steps = {
        { type = 'hack', label = 'Hack the vault panel', coords = d.panel.xyz, prop = false, maxDistance = 2.0,
          item = 'phantom_usb', minigame = 'pincracker', alarm = true, opensVault = true },
        { type = 'thermite', label = 'Thermite on the inner gate', coords = d.gate, prop = 'v_ilev_gb_vaubar', maxDistance = 2.5,
          item = 'thermite', opensDoor = 'gate', needs = { 1 }, lock = d.lock },
    }
    for i, p in ipairs(d.drills) do
        steps[#steps + 1] = { type = 'drill', label = 'Drill the deposit box', coords = p.xyz, heading = p.w, prop = false, maxDistance = 1.8,
            item = 'large_drill', minigame = 'drill', time = 12, optional = i == 3, needs = { 2 }, loot = DRILL_LOOT[i] }
    end
    return {
        label = label,
        vaultDoor = { model = `v_ilev_gb_vauldr`, coords = d.vault, closed = d.closed, open = d.open, duration = 8.0 },
        doors = { gate = { model = 'v_ilev_gb_vaubar', coords = d.gate } },
        doorOpenTime = 600,
        steps = steps,
    }
end

Config.Heists.fleeca = {
    -- Display
    label       = 'Bank Robbery',
    description = 'Hack the vault panel (Phantom USB), burn through the inner gate with thermite, then drill out the deposit boxes.',
    image       = 'https://r2.fivemanage.com/nPZXLU0mrrsTHv9Nrjeml/jiIBWIFVCFLZ.webp',
    tier        = 2,

    -- Requirements
    minLevel = 6, minPlayers = 2, maxPlayers = 4,
    police   = 4,
    cooldown = 60,                 -- minutes, per branch
    requiredItems = { 'phantom_usb', 'thermite', 'large_drill' },

    -- Rewards (the money comes from the drilling points above)
    rewards = { xp = 400, gcoin = { 8, 14 } },

    -- Settings
    vaultOpenTime = 600,           -- seconds the vault stays open

    -- Locations
    locations = {
        legion = BRANCH('Fleeca – Legion Square', {
            vault = vec3(148.027, -1044.364, 29.507), closed = -110.154, open = 149.846,
            panel = vec4(146.9034, -1046.1027, 29.3681, 234.0456),
            gate  = vec3(150.291, -1047.629, 29.666),
            drills = { vec4(150.3278, -1049.8346, 29.3464, 243.0155), vec4(148.1044, -1050.7745, 29.3464, 155.9636), vec4(146.8124, -1048.5474, 29.3463, 65.5053) },
        }),
        hawick = BRANCH('Fleeca – Hawick Ave', {
            vault = vec3(312.358, -282.730, 54.304), closed = -110.134, open = 149.846,
            panel = vec4(311.1990, -284.4293, 54.1648, 243.5349),
            gate  = vec3(314.624, -285.994, 54.463),
            drills = { vec4(314.9255, -288.2771, 54.1431, 250.7849), vec4(312.3720, -289.1089, 54.1431, 149.1984), vec4(311.1617, -286.9261, 54.1430, 56.4141) },
        }),
        burton = BRANCH('Fleeca – Boulevard Del Perro', {
            vault = vec3(-352.737, -53.572, 49.175), closed = -109.140, open = 149.846,
            panel = vec4(-353.8896, -55.3273, 49.0366, 216.4828),
            gate  = vec3(-350.414, -56.797, 49.335),
            drills = { vec4(-350.0846, -59.0869, 49.0149, 247.9375), vec4(-352.5804, -59.9667, 49.0149, 164.5430), vec4(-353.8890, -57.7180, 49.0148, 77.8558) },
        }),
        great_ocean = BRANCH('Fleeca – Great Ocean Hwy', {
            vault = vec3(-2958.539, 482.271, 15.836), closed = -2.458, open = -105.0,
            panel = vec4(-2956.5688, 481.7026, 15.6972, 345.8084),
            gate  = vec3(-2956.116, 485.421, 15.995),
            drills = { vec4(-2953.9824, 486.3794, 15.6754, 352.5023), vec4(-2952.4854, 484.1386, 15.6754, 243.5554), vec4(-2954.1641, 482.4675, 15.6753, 171.5779) },
        }),
    },
}
