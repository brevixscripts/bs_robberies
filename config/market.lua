-- =====================================================================
--  BLACK MARKET (tablet -> Market)
--
--  BUYING
--    * Daily stock: the amount set per day by the admins
--      (/heistadmin -> Black market). It is refilled every day at midnight.
--    * Player offers: what other players are selling.
--    After ordering, you pick the goods up from an NPC standing at a RANDOM pickup point.
--    The NPC always asks for the HIGHEST price. You can haggle once on the spot:
--      success -> low price (the seller's price for player offers, the min. price for daily stock)
--      failure -> you have to buy at the higher price
--
--  SELLING
--    The player sets a unit price within the item's min-max range, then hands the item
--    to an NPC standing at a RANDOM drop-off point. Only after that does it go on the
--    market. The money is paid when someone picks it up (offline too: it is credited
--    on the next login).
-- =====================================================================
Config.Market = {
    Account        = 'bank',   -- account the buyer pays from and the seller is paid into
    AllowGCoin     = true,     -- daily stock (tools) can also be paid with the premium currency (fixed price, no haggling)

    MaxListingsPerPlayer = 5,  -- active offers a player may have at once
    MaxPerOrder          = 10, -- maximum amount of pieces per order
    MaxTasks             = 3,  -- open drop-offs / pickups a player may have at once
    DropoffMinutes       = 30, -- minutes you have to hand the item to the courier
    PickupMinutes        = 30, -- minutes you have to pick up the order

    -- ------------------------------------------------------------------
    -- Items players can sell and the unit price range ($)
    -- The seller sets the price within it; the NPC asks the buyer for the MAX price.
    -- ------------------------------------------------------------------
    Items = {
        stolen_phone     = { min = 350,   max = 650 },
        stolen_tablet    = { min = 450,   max = 800 },
        stolen_monitor   = { min = 300,   max = 550 },
        stolen_laptop    = { min = 600,   max = 1000 },
        stolen_usb       = { min = 200,   max = 450 },
        stolen_pc        = { min = 900, max = 1600 },
        stolen_speaker   = { min = 250, max = 500 },
        stolen_headset   = { min = 200, max = 450 },
        stolen_earbuds   = { min = 150, max = 350 },
        stolen_keyboard  = { min = 120, max = 280 },
        stolen_charger   = { min = 60, max = 170 },
        rolex            = { min = 900,   max = 1500 },
        gold_chain       = { min = 500,   max = 900 },
        gold_ring        = { min = 400,   max = 800 },
        jewel_necklace   = { min = 700,   max = 1200 },
        diamond          = { min = 2500,  max = 3800 },
        gold_bar         = { min = 4500,  max = 6500 },
        painting         = { min = 8000,  max = 13000 },
        car_parts        = { min = 400,   max = 750 },
        weapon_parts     = { min = 1500,  max = 2400 },
        contraband_crate = { min = 6000,  max = 9500 },
        military_intel   = { min = 15000, max = 21000 },
        lockpick         = { min = 250,   max = 450 },
        tow_rope         = { min = 1000,  max = 1800 },
        spoofing_card    = { min = 3000,  max = 4500 },
        phantom_usb      = { min = 4500,  max = 6500 },
        angle_grinder    = { min = 6000,  max = 8500 },
        large_drill      = { min = 11000, max = 16000 },
        thermite         = { min = 8000,  max = 11000 },
    },

    -- ------------------------------------------------------------------
    -- DEFAULT daily stock (written to the database on first start).
    -- Afterwards admins change it: /heistadmin -> Black market.
    -- Price: tools use price.min / price.max from config/tools.lua, everything else the Items range above.
    -- ------------------------------------------------------------------
    Daily = {
        lockpick      = 30,
        tow_rope      = 10,
        spoofing_card = 8,
        phantom_usb   = 8,
        angle_grinder = 5,
        large_drill   = 4,
        thermite      = 4,
    },

    -- ------------------------------------------------------------------
    -- Courier NPCs. Every drop-off / pickup gets a random point from the list.
    -- coords = ped position + heading
    -- ------------------------------------------------------------------
    Npc = {
        dropoffModel = 'g_m_y_mexgoon_01',     -- drop-off (the seller brings the item)
        pickupModel  = 's_m_y_dealer_01',      -- pickup (the buyer collects)
        scenario     = 'WORLD_HUMAN_SMOKING',
    },

    DropoffLocations = {
        { coords = vec4(-1182.1199, -1560.8018, 4.3579, 123.1780),  label = 'Vespucci Beach, Muscle Sands gym' },
        { coords = vec4(324.6438, -229.8639, 54.2212, 154.3886),    label = 'Pink Cage Motel, parking lot' },
        { coords = vec4(3.1017, -1310.0798, 30.1640, 7.0358),       label = 'Strawberry, Innocence Blvd' },
        { coords = vec4(472.8183, -1309.3430, 29.2314, 217.2672),   label = 'Hayes Autos, La Mesa' },
        { coords = vec4(1074.3790, -2450.7852, 29.1288, 94.9523),   label = 'Cypress Flats, industrial area' },
    },

    PickupLocations = {
        { coords = vec4(-1388.2266, -586.6464, 30.2171, 36.4135),   label = 'Bahama Mamas, back parking lot' },
        { coords = vec4(-566.4243, 274.4781, 83.0197, 204.3945),    label = 'Tequi-la-la, West Vinewood' },
        { coords = vec4(1130.2648, -989.0945, 45.9692, 102.8532),   label = 'Murrieta Heights, Rob\'s Liquor' },
        { coords = vec4(-1203.0103, -961.3508, 2.1502, 34.3717),    label = 'Vespucci, street behind Rob\'s Liquor' },
        { coords = vec4(1062.3770, -785.6666, 58.2627, 178.7650),   label = 'Mirror Park, southern residential area' },
    },
}

-- Haggling minigame (at the pickup NPC)
Config.Minigames.haggle = {
    rounds = 3,      -- number of rounds
    need   = 2,      -- hits needed for success
    zone   = 0.22,   -- width of the green zone (0-1), shrinks every round
    speed  = 1.25,   -- speed of the pointer (back and forth / s)
    time   = 20,
}
