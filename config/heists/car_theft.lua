-- =====================================================================
--  CAR THEFT
--  Flow: find the ordered car -> bypass the immobilizer -> deliver it undamaged
-- =====================================================================

Config.Heists.car_theft = {
    -- Display
    label       = 'Car Theft',
    description = 'A buyer wants a specific car. Bypass the immobilizer and deliver it undamaged.',
    image       = 'https://r2.fivemanage.com/nPZXLU0mrrsTHv9Nrjeml/h9F3TlfFTzOo.webp',
    tier        = 2,

    -- Requirements
    minLevel = 3, minPlayers = 1, maxPlayers = 2,
    police   = 2,
    cooldown = 30,                 -- minutes, per crew
    requiredItems = { 'spoofing_card' },

    -- Rewards (the money comes from vehicles[].value)
    rewards = {
        money = { 0, 0 },
        items = { { 'car_parts', 1, 3, 60 } },
        xp = 140, gcoin = { 2, 5 },
    },

    -- Settings
    minHealth   = 700.0,           -- below this condition the payout is reduced
    trackerTime = 120,             -- seconds the police receives the GPS signal
    vehicles = {                   -- one is picked at random, value = payout
        { model = 'zentorno', label = 'Pegassi Zentorno', value = 6500 },
        { model = 't20',      label = 'Progen T20',       value = 6750 },
        { model = 'osiris',   label = 'Pegassi Osiris',   value = 6250 },
        { model = 'italigtb', label = 'Grotti Itali GTB', value = 5750 },
        { model = 'pariah',   label = 'Ocelot Pariah',    value = 5250 },
    },
    spawns = {                     -- where the car can be parked
        vec4(-830.92, 115.55, 55.20, 90.0),
        vec4(-1546.44, 425.83, 109.50, 270.0),
        vec4(-102.30, 823.20, 235.70, 15.0),
        vec4(-1896.28, 642.71, 130.21, 140.0),
    },
    dropoffs = {                   -- where it has to be delivered
        vec3(1204.20, -3116.80, 5.50),
        vec3(-1153.73, -2006.33, 13.18),
    },

    -- Steps
    steps = {
        { type = 'spoof',   item = 'spoofing_card', minigame = 'pincracker', alarm = true },
        { type = 'deliver', maxDistance = 8.0 },
    },
}
