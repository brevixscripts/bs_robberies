-- =====================================================================
--  TOOLS (black market)
--    label / icon / description : name, image (ox_inventory image name), description
--    price      : max = the buyer NPC asks this much
--                 min = price after a successful haggle
--                 gcoin = fixed premium currency price (no haggling); leave out if it cannot be bought with it
--    minLevel   : level from which it can be bought
--    durability : number of uses (1 = single use)
--    failWear   : extra wear after a failed minigame
--  The daily stock: /heistadmin -> Black market (default: config/market.lua Daily).
-- =====================================================================
Config.Tools = {
    lockpick = {
        label = 'Lockpick', icon = 'lockpick.png',
        description = 'Opens cash registers, lockers and back doors. Breaks easily.',
        price = { min = 280, max = 350, gcoin = 2 },
        minLevel = 1,
        durability = 3, failWear = 1,
    },
    tow_rope = {
        label = 'Tow Rope', icon = 'tow_rope.png',
        description = 'Hook it to a wall ATM and floor it.',
        price = { min = 1200, max = 1500, gcoin = 6 },
        minLevel = 2,
        durability = 3, failWear = 0,
    },
    spoofing_card = {
        label = 'Spoofing Card', icon = 'spoofing_card.png',
        description = 'Clones keyless signals and disables the immobilizer.',
        price = { min = 3200, max = 4000, gcoin = 15 },
        minLevel = 3,
        durability = 1, failWear = 0,
    },
    phantom_usb = {
        label = 'Phantom USB', icon = 'phantom_usb.png',
        description = 'Hacking kit for alarm panels and terminals.',
        price = { min = 4800, max = 6000, gcoin = 25 },
        minLevel = 4,
        durability = 3, failWear = 1,
    },
    angle_grinder = {
        label = 'Angle Grinder', icon = 'angle_grinder.png',
        description = 'Cuts safe hinges and padlocks. Loud.',
        price = { min = 6400, max = 8000, gcoin = 30 },
        minLevel = 5,
        durability = 5, failWear = 0,
    },
    large_drill = {
        label = 'Large Drill', icon = 'large_drill.png',
        description = 'Industrial drill for safes and ATMs.',
        price = { min = 12000, max = 15000, gcoin = 60 },
        minLevel = 6,
        durability = 4, failWear = 1,
    },
    thermite = {
        label = 'Thermite Charge', icon = 'thermite.png',
        description = 'Burns through reinforced security doors.',
        price = { min = 8000, max = 10000, gcoin = 40 },
        minLevel = 8,
        durability = 1, failWear = 0,
    },
}

Config.BlackmarketMaxPerPurchase = 10   -- maximum amount of pieces per purchase
