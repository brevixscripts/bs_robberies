-- =====================================================================
--  BS ROBBERIES - GENERAL SETTINGS
--  This file is also sent to the clients: never put webhooks or other
--  secrets here (they belong in config/server.lua).
-- =====================================================================
Config = {}

Config.Framework = 'auto'            -- 'auto' | 'esx' | 'qb' | 'qbox'  (auto = detect the running framework)
Config.Locale    = 'en'              -- language, see editable/locale.lua

-- ---------------------------------------------------------------------
-- Debug / developer mode
--   Config.Debug is the master switch: when false, every option below it is ignored.
--   ALWAYS keep it false on a live server!
-- ---------------------------------------------------------------------
Config.Debug = false                 -- debug mode (ox_target zones visible, /bsr_minigame test command)
Config.DebugOptions = {
    LogServer     = false,           -- debug log in the server console
    LogClient     = false,           -- debug log in the client F8 console
    LogEvents     = false,           -- log every bs_robberies event (with parameters)
    LogCallbacks  = false,           -- log every callback (request, response, time)
    LogNui        = false,           -- log tablet (NUI) actions
    LogActions    = false,           -- log item / money / XP / premium currency / cooldown changes

    IgnoreMinPlayers = false,        -- every heist can be started alone
    IgnorePolice     = false,        -- every heist can be started without police
}

-- ---------------------------------------------------------------------
-- Compatibility
--   Inventory : 'auto' | 'ox_inventory' | 'framework'  (framework = ESX / QBCore built-in inventory)
--   Target    : 'auto' | 'ox_target' | 'textui'        (textui = [E] prompt with ox_lib text UI)
--   'auto' uses the ox_* resource when it is running, otherwise the fallback.
-- ---------------------------------------------------------------------
Config.Inventory = 'auto'
Config.Target    = 'auto'

-- Heists that need a third party MLO are DISABLED by default. Install the MLO first, then set it to true.
--   ifruit  : https://forum.cfx.re/t/mlo-ifruit-store/5322061
--   jewelry : https://forum.cfx.re/t/mlo-vangelico-jewelry/5282686
-- Every other heist can be switched off here too (add e.g. fleeca = false).
-- The heists themselves are configured in config/heists/<heist>.lua.
Config.EnabledHeists = {
    ifruit  = false,
    jewelry = false,
}

-- Outline of interactable props (the prop at a step's coordinates gets an outline)
Config.TargetOutline = {
    Enabled         = true,                    -- outline on / off
    Color           = { 255, 255, 255, 255 },  -- color (RGBA)
    Shader          = 1,                       -- 0 = sharp line, 1 = soft glow
    SearchRadius    = 1.25,                    -- radius around the step coordinates in which the prop is searched (m)
    ResolveDistance = 60.0,                    -- distance from which the prop search starts (m)
    ShowDistance    = 30.0,                    -- the outline is visible within this distance (m)
}

-- Item image path used in the tablet. nil = automatic (ox_inventory / qb-inventory / esx_inventory images)
Config.ItemImagePath = nil           -- e.g. 'nui://ox_inventory/web/images/%s.png'

-- ---------------------------------------------------------------------
-- Basics
-- ---------------------------------------------------------------------
Config.TabletItem   = 'illegal_tablet'   -- name of the tablet item
Config.DirtyAccount = 'black_money'      -- the fence pays into this account (ESX account name)
Config.DirtyMoneyItem = 'black_money'    -- QBCore / Qbox only: item that represents dirty money
Config.HeistPayoutAccount = 'bank'       -- account that receives the heist payout (split across the crew)
Config.ShopAccount  = 'bank'             -- account shown in the tablet and used to pay on the market
Config.CurrencyName = 'Crypto'           -- name of the premium currency

Config.PoliceJobs   = { police = true, sheriff = true }   -- jobs that count as police

-- On (re)start every hidden item, ATM and door is restored.
-- After a heist the taken items come back when the location cooldown expires.
Config.RestoreObjectsOnRestart = true

-- Hostile guard blips on the map (only the crew sees them)
Config.GuardBlips = { Enabled = true, Sprite = 270, Color = 1, Scale = 0.75, Label = 'Hostile guard' }

Config.HeistTimeLimit = 45           -- minutes; the heist must be finished in this time, otherwise it fails
Config.EscapeDistance = 150.0        -- after the required steps you must get this far away to finish

-- Disconnect / crash / character switch during a heist: after reconnecting you continue
-- where you left off. If everyone is offline and nobody returns in time -> the heist fails.
Config.Rejoin = {
    Enabled      = true,              -- reconnecting on / off
    GraceMinutes = 10,                -- how long the heist waits when every crew member is offline
}

-- ---------------------------------------------------------------------
-- Levels / progression
-- ---------------------------------------------------------------------
Config.Progression = {
    MaxLevel     = 30,                -- maximum level
    -- total XP needed to reach a level (level 2 = 250, 10 ~ 7.5k, 20 ~ 23k, 30 ~ 46k)
    XPForLevel   = function(level)
        if level <= 1 then return 0 end
        return math.floor(250 * (level - 1) ^ 1.55)
    end,
    StartingGCoin = 0,                -- premium currency a new profile starts with
    FailXP        = 0,                -- XP for a failed heist (0 = none)
}

-- ---------------------------------------------------------------------
-- Lobby
-- ---------------------------------------------------------------------
Config.Lobby = {
    InviteRange     = 25.0,           -- the invited player must be within this distance of the leader (0 = anywhere)
    InviteTimeout   = 60,             -- seconds an invite stays valid
    ReadyTimeout    = 600,            -- seconds after which a lobby that was not started is disbanded
    PayoutSplit     = 'equal',        -- 'equal' = equal split | 'leader_bonus' = the leader gets more
    LeaderBonus     = 0.10,           -- extra share of the leader with 'leader_bonus' (0.10 = +10%)
}

-- ---------------------------------------------------------------------
-- Fence: loot sell price per piece (random between min and max, paid in dirty money)
--   sellable = false: the fence does not buy it (only the heist buyer does)
-- ---------------------------------------------------------------------
Config.Fence = {
    gold_bar         = { label = 'Gold Bar',               min = 4500, max = 6000 },
    painting         = { label = 'Stolen Painting',        min = 8000, max = 12000 },
    diamond          = { label = 'Diamond',                min = 2500, max = 3500 },
    rolex            = { label = 'Luxury Watch',           min = 900,  max = 1300 },
    gold_chain       = { label = 'Gold Chain',             min = 500,  max = 800 },
    gold_ring        = { label = 'Gold Ring',              min = 400,  max = 700 },
    jewel_necklace   = { label = 'Necklace',               min = 700,  max = 1100 },
    stolen_phone     = { label = 'Stolen iFruit Phone',    min = 350,  max = 550 },
    stolen_usb       = { label = 'Encrypted USB Drive',    min = 200,  max = 400 },
    stolen_laptop    = { label = 'Stolen Laptop',          min = 600,  max = 900 },
    stolen_tablet    = { label = 'Stolen Tablet',          min = 450,  max = 700 },
    stolen_monitor   = { label = 'Stolen Monitor',         min = 300,  max = 500 },
    stolen_pc        = { label = 'Stolen Computer',        min = 900,  max = 1400 },
    stolen_speaker   = { label = 'Stolen Speaker',         min = 250,  max = 450 },
    stolen_headset   = { label = 'Stolen Headset',         min = 200,  max = 400 },
    stolen_earbuds   = { label = 'Stolen Earbuds',         min = 150,  max = 300 },
    stolen_keyboard  = { label = 'Stolen Keyboard & Mouse', min = 120, max = 250 },
    stolen_charger   = { label = 'Stolen Charger',         min = 60,   max = 150 },
    car_parts        = { label = 'Car Parts',              min = 400,  max = 700 },
    weapon_parts     = { label = 'Weapon Parts',           min = 1500, max = 2200 },
    contraband_crate = { label = 'Contraband Crate',       min = 6000, max = 9000 },
    military_intel   = { label = 'Classified Military Documents', min = 15000, max = 20000 },
    atm_cassette     = { label = 'ATM Cash Cassette',      min = 2500, max = 4000, sellable = false },
}
Config.FenceMaxPerSale = 50          -- maximum amount of pieces per sale

-- ---------------------------------------------------------------------
-- Profile
--   'ic'        : alias = character name (First_Last, with a number when taken), avatar = the character's face
--   'anonymous' : random alias (e.g. Shadow_4821), not editable, avatar = initial letter
--   Players can never type their own alias.
-- ---------------------------------------------------------------------
Config.Profile = {
    DefaultMode       = 'anonymous',  -- default mode of a new profile: 'ic' | 'anonymous'
    AllowSwitch       = true,         -- may players switch between character name and anonymous?
    SwitchCooldown    = 60,           -- minutes between two switches
    NewAnonymousName  = true,         -- true = a new random name is generated every time a player switches to anonymous
    AnonymousWords    = {             -- words the anonymous names are built from
        'Shadow', 'Ghost', 'Cipher', 'Viper', 'Raven', 'Phantom', 'Specter', 'Wraith', 'Jackal', 'Nomad',
        'Glitch', 'Vector', 'Onyx', 'Cobalt', 'Echo', 'Zero', 'Hex', 'Static', 'Rogue', 'Mirage',
    },
}

-- ---------------------------------------------------------------------
-- Leaderboard
-- ---------------------------------------------------------------------
Config.Leaderboard = {
    Size         = 25,                -- number of players shown
    SortBy       = 'xp',              -- sorting: 'xp' | 'heists_completed'
    CacheSeconds = 120,               -- refresh interval in seconds
}

-- ---------------------------------------------------------------------
-- Minigame defaults (can be overridden per heist step with mg = { ... })
-- ---------------------------------------------------------------------
Config.Minigames = {
    numbers = {                       -- number grid: click the numbers in order starting from 1
        time       = 20,              -- time (s)
        gridSize   = 4,               -- grid size (4 = 4x4)
        shuffleOnMiss = true,         -- shuffles the numbers on a mistake
    },
    pincracker = {                    -- code cracking
        digits     = 4,               -- digits
        attempts   = 8,               -- attempts
        time       = 60,              -- time (s)
        allowDuplicates = false,      -- may digits repeat?
    },
    drill = {                         -- drilling: break the pins without overheating the drill
        pins         = 4,             -- number of pins
        depthSeconds = 10,            -- drilling time without pins (s)
        pinSeconds   = 1.6,           -- drilling time per pin (s)
        heatRate     = 14,            -- heating per second while drilling
        pinHeatRate  = 42,            -- heating per second while drilling a pin
        coolRate     = 32,            -- cooling per second when released
        attempts     = 2,             -- how many times it may overheat
        time         = 60,            -- time (s)
    },
    lockpick = {                      -- lockpicking: rotate the rings so the pins meet the same colored marks
        rings      = 5,               -- number of rings: a number, or { min, max } for random (max 5)
        dotsPerRing = 3,              -- colored pins per ring (1-3)
        segments   = 16,              -- positions per ring (more = harder)
        attempts   = 2,               -- wrong attempts
        time       = 45,              -- time (s)
    },
}
