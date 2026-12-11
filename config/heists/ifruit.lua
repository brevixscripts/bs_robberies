-- =====================================================================
--  iFRUIT STORE ROBBERY
--  Needs the iFruit Store MLO: https://forum.cfx.re/t/mlo-ifruit-store/5322061
--  Disabled by default, enable it with Config.EnabledHeists.ifruit = true.
--
--  Flow: office keypad -> office laptop (code) -> security door -> disable the alarm
--        -> take the computers and the warehouse boxes -> hand everything to the buyer
-- =====================================================================

-- A prop that is picked up: label, prop model, position, item received, time (s)
local function TAKE(label, model, coords, item, time)
    return { type = 'loot', label = label, coords = coords, prop = model, maxDistance = 2.5, time = time or 3,
             optional = true, takeProp = true, loot = { items = { { item, 1, 1, 100 } } } }
end

-- One warehouse box column (bottom to top). x / y = column position, keymouse = model of the keyboard box
local function COLUMN(steps, x, y, keymouse)
    local boxes = {
        { 'mxc_ifruit_prop_boxstack_speakers_1',   17.881, 'Take the speakers',  'stolen_speaker' },
        { 'mxc_ifruit_prop_boxstack_headsetsv2_1', 18.182, 'Take the headsets',  'stolen_headset' },
        { 'mxc_ifruit_prop_boxstack_earbleeds_1',  18.552, 'Take the earbuds',   'stolen_earbuds' },
        { keymouse,                                18.922, 'Take the keyboards', 'stolen_keyboard' },
        { 'mxc_ifruit_prop_boxstack_rechargers_2', 19.240, 'Take the chargers',  'stolen_charger' },
    }
    for _, b in ipairs(boxes) do steps[#steps + 1] = TAKE(b[3], b[1], vec3(x, y, b[2]), b[4], 2) end
end

local ROCKFORD = {
    -- break in
    { type = 'hack', label = 'Hack the office keypad', coords = vec3(-1246.780, -805.685, 18.131),
      prop = 'vw_prop_casino_keypad_01', minigame = 'pincracker', mg = { digits = 4, attempts = 6 }, opensDoor = 'office' },
    { type = 'hack', label = 'Search the office laptop for the access code', coords = vec3(-1249.4196, -801.2293, 18.5969),
      minigame = 'numbers', mg = { time = 20 }, revealsCode = true },
    { type = 'keycode', label = 'Enter the code at the security door', coords = vec3(-1244.405, -808.724, 18.131),
      prop = 'vw_prop_casino_keypad_01', opensDoor = 'security', maxAttempts = 3 },
    { type = 'hack', label = 'Disable the security system', coords = vec3(-1245.3975, -812.2425, 18.8865),
      item = 'phantom_usb', minigame = 'numbers', mg = { time = 18 } },

    -- loot
    TAKE('Take the computer', 'mxc_ifruit_prop_case1', vec3(-1238.488, -797.117, 18.177), 'stolen_pc', 5),
    TAKE('Take the computer', 'mxc_ifruit_prop_case1', vec3(-1236.474, -795.544, 18.177), 'stolen_pc', 5),
}
-- warehouse: 4 columns x 5 boxes
COLUMN(ROCKFORD, -1245.469, -802.120, 'mxc_ifruit_prop_boxstack_keymouse_1')
COLUMN(ROCKFORD, -1247.345, -803.587, 'mxc_ifruit_prop_boxstack_keymouse_2')
COLUMN(ROCKFORD, -1240.637, -808.320, 'mxc_ifruit_prop_boxstack_keymouse_1')
COLUMN(ROCKFORD, -1242.511, -809.784, 'mxc_ifruit_prop_boxstack_keymouse_2')
-- hand-in (random point from Config.HeistBuyerLocations)
ROCKFORD[#ROCKFORD + 1] = {
    type = 'deliver', label = 'Hand the goods to the buyer', randomBuyer = true, maxDistance = 6.0, time = 4,
    deliverItems = { 'stolen_phone', 'stolen_tablet', 'stolen_monitor', 'stolen_pc', 'stolen_speaker', 'stolen_headset',
                     'stolen_earbuds', 'stolen_keyboard', 'stolen_charger', 'stolen_usb', 'stolen_laptop' },
}

Config.Heists.ifruit = {
    -- Display
    label       = 'iFruit Store Robbery',
    description = 'Break into the office, get the security door code, disable the alarm, clear out the store and the warehouse, then take it all to the buyer.',
    image       = 'https://r2.fivemanage.com/nPZXLU0mrrsTHv9Nrjeml/AUCvNq1EEvy7.webp',
    tier        = 2,

    -- Requirements
    minLevel = 4, minPlayers = 1, maxPlayers = 3,
    police   = 2,
    cooldown = 45,
    requiredItems = { 'phantom_usb' },

    -- Rewards (the stolen goods are worth ~$10 200 at most, so the cash part is capped at $4 000)
    rewards = { money = { 1500, 4000 }, xp = 180, gcoin = { 3, 6 } },

    -- Locations
    locations = {
        rockford = {
            label = 'iFruit – Rockford Hills',
            doors = {                  -- locked until an `opensDoor` step opens them
                office   = { model = 'mxc_littleifruit_prop_staffdoor', coords = vec3(-1247.796, -804.531, 17.986) },
                security = { model = 'mxc_littleifruit_prop_staffdoor', coords = vec3(-1243.533, -809.985, 17.986) },
            },
            doorOpenTime = 600,        -- seconds the doors stay open
            steps = ROCKFORD,
        },
    },
}
