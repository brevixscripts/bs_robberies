-- =====================================================================
--  HEISTS - GENERAL
--
--  Every heist lives in its own file in this folder (config/heists/<id>.lua).
--  Turn a heist off with Config.EnabledHeists in config/shared.lua.
--
--  Every heist file uses the same layout:
--    1. Display      label, description, image, tier
--    2. Requirements minLevel, crew size, police, cooldown, tools
--    3. Rewards      what every crew member gets at the end
--    4. Settings     things only this heist uses (vehicles, guards, ATM models...)
--    5. Locations    where it happens and the steps to complete it
--
--  ---------------------------------------------------------------------
--  HEIST FIELDS
--    label / description / image : name, description, image (full URL or a file in web/img/heists/)
--    tier          : difficulty tier (1-4), shown on the tablet card
--    minLevel      : minimum level to start
--    minPlayers / maxPlayers : crew size
--    police        : minimum police on duty
--    cooldown      : minutes, per location
--    cooldownGroup : shared cooldown group (Config.CooldownGroups below)
--    requiredItems : tools needed to start (someone in the crew must have them)
--    optionalItems : tools for optional parts (only shown on the tablet)
--    rewards       : reward at the end of the heist (format below)
--
--  STEP FIELDS
--    type        : 'hack' | 'thermite' | 'drill' | 'lockpick' | 'grind' | 'loot' | 'keycode'
--                  'register' | 'smash' | 'aim_clerk' | 'spoof' | 'deliver' | 'tow'
--    label       : task text shown to the crew
--    coords      : position of the step
--    heading     : direction the player faces (drilling)
--    prop        : prop model the interaction is attached to (may be a list; false = no prop)
--    item        : required tool (Config.Tools), it wears out when used
--    minigame    : 'numbers' | 'pincracker' | 'lockpick' | 'drill'   (mg = { ... } overrides the defaults)
--    time        : duration of the action (s)
--    maxDistance : maximum distance from the step (default: Config.MaxStepDistance)
--    alarm       : true = alerts the police when the step starts
--    optional    : true = the step can be skipped
--    needs       : { 1, 2 } = available after these steps (parallel steps); {} = available right away
--    loot        : loot for the step (same format as rewards)
--    takeProp    : true = the prop disappears (taken) and returns when the cooldown ends
--    opensDoor   : name(s) of the door(s) in the location's `doors` list that the step opens
--    opensVault  : true = opens the location's vault door (vaultDoor)
--    revealsCode : true = shows the crew the code for the keycode step
--    maxAttempts : keycode step: alarm after this many wrong attempts
--    deliverItems: items the buyer accepts on hand-in
--    randomBuyer : true = the buyer stands at a random point (Config.HeistBuyerLocations or buyerLocations)
--
--  REWARD FORMAT
--    money = { min, max }                    -- split across the crew (Config.HeistPayoutAccount;
--                                               drill steps pay Config.DirtyAccount, except ATM)
--    items = { { name, min, max, chance } }  -- chance 0-100, per member
--    xp    = number                          -- per member
--    gcoin = { min, max }                    -- premium currency, per member
-- =====================================================================

Config.Heists = {}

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
--   * AlwaysAllowed : can start any time and never counts towards a limit
--   * Exclusive     : while one of these runs nothing else can start, and it only
--                     starts when no other heist is running (ExclusiveNeedsEmpty = true)
--   * Groups        : at most `max` of the listed heists can run at the same time
-- ---------------------------------------------------------------------
Config.HeistLimits = {
    AlwaysAllowed = { 'atm', 'car_theft' },
    Exclusive = { 'national' },
    ExclusiveNeedsEmpty = true,
    Groups = {
        { label = 'Big heists', heists = { 'ifruit', 'jewelry', 'fleeca', 'container' }, max = 2 },
    },
}

-- ---------------------------------------------------------------------
-- Heist buyers (the loot is brought here at the end of a heist)
--   Every heist gets a random point, never the same as the last time.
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
