-- =====================================================================
--  CONVENIENCE STORE ROBBERY
--  Flow: aim at the clerk -> empty the register -> (optional) pick the back safe
-- =====================================================================

local TILLS = { 'prop_till_01', 'prop_till_02', 'prop_till_03', 'prop_till_01_dam' }   -- cash register props
local SAFES = { 'p_v_43_safe_s', 'prop_ld_int_safe_01', 'v_ilev_gangsafe', 'prop_v_safe' } -- back safe props

local REGISTER_LOOT = { money = { 1200, 2200 } }
local SAFE_LOOT     = { money = { 2000, 3500 } }

-- One store: label, clerk position (vec4), register position, safe position
local function STORE(label, clerk, register, safe)
    return {
        label = label,
        clerk = clerk,
        steps = {
            { type = 'aim_clerk', coords = clerk.xyz, alarm = true, time = 8 },
            { type = 'register', coords = register, prop = TILLS, time = 15, loot = REGISTER_LOOT },
            { type = 'lockpick', coords = safe, prop = SAFES, item = 'lockpick', minigame = 'lockpick',
              optional = true, needs = { 1 }, loot = SAFE_LOOT },
        },
    }
end

Config.Heists.store = {
    -- Display
    label       = 'Convenience Store Robbery',
    description = 'Point a gun at the clerk, empty the register and, if you dare, crack the back safe.',
    image       = 'https://r2.fivemanage.com/nPZXLU0mrrsTHv9Nrjeml/9xiGqJ9VfGW8.webp',
    tier        = 1,

    -- Requirements
    minLevel = 1, minPlayers = 1, maxPlayers = 2,
    police   = 1,
    cooldown = 20,                 -- minutes, per store
    requiredItems  = {},
    requiresWeapon = true,         -- a weapon in hand is required to start

    -- Rewards
    rewards = { xp = 60, gcoin = { 0, 2 } },

    -- Locations
    locations = {
        innocence = STORE('24/7 Innocence Blvd', vec4(24.47, -1345.49, 29.50, 270.0),   vec3(24.94, -1347.30, 29.50),  vec3(28.21, -1338.83, 29.50)),
        grove     = STORE('LTD Grove Street',    vec4(-46.73, -1758.38, 29.42, 50.0),   vec3(-47.24, -1757.65, 29.42), vec3(-43.43, -1748.30, 29.42)),
        clinton   = STORE('24/7 Clinton Ave',    vec4(372.54, 326.38, 103.57, 255.0),   vec3(373.14, 328.62, 103.57),  vec3(378.17, 333.44, 103.57)),
    },
}
