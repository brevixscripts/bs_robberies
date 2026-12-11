-- =====================================================================
--  ATM ROBBERY
--  Flow: tie a wall ATM to a vehicle -> rip it out -> drill it -> bring the cassettes to the buyer
--  Works on any matching ATM model in the map, no fixed locations.
-- =====================================================================

Config.Heists.atm = {
    -- Display
    label       = 'ATM Robbery',
    description = 'Tie the wall ATM to your car, rip it out, drill it open and bring the cassettes to the buyer.',
    image       = 'https://r2.fivemanage.com/nPZXLU0mrrsTHv9Nrjeml/P0lzMdDMQgYK.webp',
    tier        = 1,

    -- Requirements
    minLevel = 2, minPlayers = 1, maxPlayers = 2,
    police   = 1,
    cooldown = 15,                 -- minutes, per ATM
    requiredItems = { 'tow_rope', 'large_drill' },

    -- Rewards (the cassette money comes from the buyer below)
    rewards = { xp = 90, gcoin = { 1, 3 } },

    -- Settings
    atmModels = { `prop_atm_02`, `prop_atm_03`, `prop_fleeca_atm` },   -- wall ATMs that can be ripped out
    tow = {
        ropeLength     = 6.0,      -- rope length (m)
        pullDistance   = 2.5,      -- how far the ATM has to move away from the wall (m)
        maxTime        = 60,       -- seconds to rip it out after attaching the rope
        -- blocked vehicle classes: motorcycle, bicycle, boat, heli, plane, train
        blockedClasses = { [8] = true, [13] = true, [14] = true, [15] = true, [16] = true, [21] = true },
    },
    buyer = {                      -- cassette buyer, random point from Config.HeistBuyerLocations
        model    = 's_m_y_dealer_01',
        scenario = 'WORLD_HUMAN_SMOKING',
        pricePerCassette = { 1200, 2500 },   -- rolled separately for every cassette
    },

    -- Steps
    steps = {
        { type = 'tow',     item = 'tow_rope', alarm = true },
        { type = 'drill',   item = 'large_drill', minigame = 'drill', time = 12, maxDistance = 6.0,
          loot = { items = { { 'atm_cassette', 2, 4, 100 } } } },
        { type = 'deliver', time = 4, maxDistance = 6.0, deliverItems = { 'atm_cassette' } },
    },
}
