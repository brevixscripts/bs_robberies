-- Paste the entries below into ox_inventory/data/items.lua
-- (skip 'lockpick' if you already have it). Images: install/items_images/*.png -> ox_inventory/web/images/

['illegal_tablet'] = {
    label = 'Encrypted Tablet', weight = 600, stack = false, close = true,
    description = 'Something you should not be carrying.',
    client = { export = 'bs_robberies.openTablet' },
},

['lockpick'] = {
    label = 'Lockpick', weight = 100, stack = false, close = true,
    description = 'Opens cash registers, lockers and back doors. Breaks easily. (3 uses)',
},
['tow_rope'] = {
    label = 'Tow Rope', weight = 3000, stack = false, close = true,
    description = 'Hook it to a wall ATM and floor it. (3 uses)',
},
['phantom_usb'] = {
    label = 'Phantom USB', weight = 50, stack = false, close = true,
    description = 'Hacking kit for alarm panels and terminals. (3 uses)',
},
['angle_grinder'] = {
    label = 'Angle Grinder', weight = 4000, stack = false, close = true,
    description = 'Cuts safe hinges and padlocks. Loud. (5 uses)',
},
['large_drill'] = {
    label = 'Large Drill', weight = 6000, stack = false, close = true,
    description = 'Industrial drill for safes and ATMs. (4 uses)',
},

['spoofing_card'] = {
    label = 'Spoofing Card', weight = 20, stack = true, close = true,
    description = 'Clones keyless signals and disables the immobilizer. Single use.',
},
['thermite'] = {
    label = 'Thermite Charge', weight = 1500, stack = true, close = true,
    description = 'Burns through reinforced security doors. Single use.',
},

['gold_bar']        = { label = 'Gold Bar',         weight = 1000, stack = true },
['painting']        = { label = 'Stolen Painting',  weight = 2500, stack = false },
['diamond']         = { label = 'Diamond',          weight = 20,   stack = true },
['rolex']           = { label = 'Luxury Watch',     weight = 150,  stack = true },
['gold_chain']      = { label = 'Gold Chain',       weight = 100,  stack = true },
['gold_ring']       = { label = 'Gold Ring',      weight = 30,   stack = true },
['jewel_necklace']  = { label = 'Necklace',         weight = 100,  stack = true },
['stolen_phone']    = { label = 'Stolen iFruit Phone', weight = 200, stack = true },
['stolen_usb']      = { label = 'Encrypted USB Drive', weight = 30,  stack = true },
['stolen_laptop']   = { label = 'Stolen Laptop',    weight = 1800, stack = true },
['stolen_tablet']   = { label = 'Stolen Tablet',    weight = 600,  stack = true },
['stolen_monitor']  = { label = 'Stolen Monitor',   weight = 3500, stack = true },
['stolen_pc'] = { label = 'Stolen Computer', weight = 9000, stack = true },
['stolen_speaker'] = { label = 'Stolen Speaker', weight = 1500, stack = true },
['stolen_headset'] = { label = 'Stolen Headset', weight = 500, stack = true },
['stolen_earbuds'] = { label = 'Stolen Earbuds', weight = 150, stack = true },
['stolen_keyboard'] = { label = 'Stolen Keyboard & Mouse', weight = 1200, stack = true },
['stolen_charger'] = { label = 'Stolen Charger', weight = 200, stack = true },
['car_parts']       = { label = 'Car Parts',        weight = 3000, stack = true },
['weapon_parts']    = { label = 'Weapon Parts',     weight = 1500, stack = true },
['contraband_crate']= { label = 'Contraband Crate', weight = 8000, stack = false },
['military_intel']  = { label = 'Classified Military Documents',   weight = 200,  stack = true },
['atm_cassette']    = { label = 'ATM Cash Cassette', weight = 2000, stack = true },
