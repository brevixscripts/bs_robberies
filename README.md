# BS Robberies

![BS Robberies](preview.png)

**Author:** Brevix Scripts
**Version:** 2.0.0
**Discord:** [discord.gg/vKarEkmfXD](https://discord.gg/vKarEkmfXD)

Tablet driven heist system for FiveM. Players order contracts on an encrypted "dark web" tablet, build a crew in a lobby, pull off multi step heists with minigames, sell the loot, buy tools on a player driven black market and level up. Works with ESX, QBCore and Qbox.

## Features

- **Tablet UI** – Contracts, crew lobby, black market, leaderboard and profile in one custom NUI. Dark and light theme.
- **8 ready made heists** – Convenience store, ATM (tow rope), car theft, iFruit store, Vangelico jewelry, Fleeca banks, National Bank and container heist. Every heist has its own file in `config/heists/`, new ones are plain Lua tables, no code needed.
- **Step system** – Hack, thermite, drill, lockpick, grinder, loot, keycode, smash, register, spoof, tow, deliver... Steps can be parallel, optional, tool based, alarm triggering, and can open doors and vaults.
- **4 minigames** – Number grid, PIN cracker, drill and lockpick, plus a haggling minigame. Every minigame is configurable per step and available as an export.
- **Crew lobbies** – Invite by server ID, ready check, kick, leader controlled payout split, reconnect handling (a player who crashes can rejoin the running heist).
- **Black market** – Daily admin set stock, player to player offers, couriers at random drop-off / pickup points, one haggling attempt per order.
- **Tool durability** – Tools wear out (ox_inventory durability or database), failed minigames can add extra wear.
- **Progression** – XP, 30 levels, premium currency, anonymous or character name profile, leaderboard.
- **Cooldowns & limits** – Per location cooldowns, shared cooldown groups, limits for parallel heists, police requirements.
- **Admin panel** – `/heistadmin`: profiles (XP, level, currency, stats), cooldowns, running heists (finish / abort), black market stock and offers.
- **Discord logging** – 10 log channels with separate webhooks, set in `config/server.lua`.
- **Exploit protection** – Server side distance, timing and rate limit checks. Nothing is trusted from the client.
- **Automatic database** – All tables are created and repaired on startup. No `.sql` import.
- **Automatic Framework Detection** – ESX, QBCore and Qbox through one `Editable` layer. Every integration can be overridden in `editable/custom.lua`.

## Requirements

| Resource | Needed |
|---|---|
| `ox_lib` | Yes |
| `oxmysql` | Yes |
| ESX, QBCore or Qbox | Yes (or fill in the hooks in `editable/custom.lua`) |
| `ox_inventory` | Optional (recommended, enables tool durability). Without it the framework inventory is used |
| `ox_target` | Optional. Without it an `[E]` prompt (ox_lib text UI) is used |
| `ox_doorlock` | Optional |
| [iFruit Store MLO](https://forum.cfx.re/t/mlo-ifruit-store/5322061) | Only for the iFruit heist. **Disabled by default** |
| [Vangelico Jewelry MLO](https://forum.cfx.re/t/mlo-vangelico-jewelry/5282686) | Only for the jewelry heist. **Disabled by default** |

## Installation

1. Place the `bs_robberies` folder into your server's resources directory.
2. Add the items to your inventory:
   - **ox_inventory:** paste `install/ox_inventory_items.lua` into `ox_inventory/data/items.lua`.
   - **QBCore / Qbox (qb-inventory):** paste `install/qb_items.lua` into `qb-core/shared/items.lua`.
   - **ESX (esx_inventory):** the items are inserted into the `items` table automatically on the first start.
   - Copy `install/items_images/*.png` to your inventory's image folder.
3. Add it to `server.cfg`. The framework, `ox_lib` and `oxmysql` must start first:

```cfg
ensure oxmysql
ensure ox_lib
ensure es_extended   # or qb-core / qbx_core
ensure ox_inventory
ensure ox_target
ensure bs_robberies
```

4. Give yourself admin access (see [Admin](#admin)).
5. Start the server. The tables are created automatically. Give a player the `illegal_tablet` item and use it.

> `Config.Debug` in `config/shared.lua` is `false` by default. Keep it that way on a live server, debug mode lets players start heists alone and shows target zones.

## Framework Support

| Framework | Identifier | Money | Dirty money | Inventory | Police count |
|---|---|---|---|---|---|
| ESX | `identifier` | accounts | `black_money` account | ox_inventory / ESX | job name |
| QBCore | `citizenid` | cash / bank | item (`Config.DirtyMoneyItem`) | ox_inventory / qb-inventory | job name + on duty |
| Qbox | `citizenid` | cash / bank | item (`Config.DirtyMoneyItem`) | ox_inventory | job name + on duty |

- `Config.Framework = 'auto'` picks the running framework. Set `'esx'`, `'qb'` or `'qbox'` to force one.
- Anything defined in `editable/custom.lua` overrides the automatic behavior.

## Configuration

| File | Content |
|---|---|
| `config/shared.lua` | General settings, compatibility, progression, lobby, fence prices, profile, leaderboard, minigame defaults |
| `config/heists/_general.lua` | Field reference, parallel heist limits, cooldown groups, heist buyer locations |
| `config/heists/<heist>.lua` | One file per heist: display, requirements, rewards, settings, locations and steps |
| `config/tools.lua` | Black market tools (price, level, durability) |
| `config/market.lua` | Black market rules, sellable items, couriers, haggle minigame |
| `config/server.lua` | **Server only.** Webhooks, exploit protection, admin groups |
| `editable/custom.lua` | Framework integration hooks (notify, money, inventory, police, dispatch, admin check) |
| `editable/locale.lua` | Server and in-game texts |

The most used options in `config/shared.lua`:

| Option | Default | Description |
|---|---|---|
| `Config.Framework` | `'auto'` | `'auto'`, `'esx'`, `'qb'`, `'qbox'` |
| `Config.Locale` | `'en'` | Language, see [Language](#language) |
| `Config.Inventory` | `'auto'` | `'auto'`, `'ox_inventory'`, `'framework'` |
| `Config.Target` | `'auto'` | `'auto'`, `'ox_target'`, `'textui'` |
| `Config.TabletItem` | `'illegal_tablet'` | Item that opens the tablet |
| `Config.DirtyAccount` | `'black_money'` | Account paid by the fence / drilling |
| `Config.HeistPayoutAccount` | `'bank'` | Account that receives heist payouts |
| `Config.ShopAccount` | `'bank'` | Account used on the black market |
| `Config.CurrencyName` | `'Crypto'` | Name of the premium currency |
| `Config.PoliceJobs` | `police`, `sheriff` | Jobs that count as police |
| `Config.HeistTimeLimit` | `45` | Minutes to finish a heist |
| `Config.Rejoin` | enabled, 10 min | Reconnect handling |
| `Config.Lobby.PayoutSplit` | `'equal'` | `'equal'` or `'leader_bonus'` |
| `Config.Profile.DefaultMode` | `'anonymous'` | `'anonymous'` or `'ic'` (character name) |

## Heists

| Heist | Level | Crew | Police | Required tools | Notes |
|---|---|---|---|---|---|
| Convenience Store | 1 | 1-2 | 1 | – | Needs a weapon in hand. Optional back safe with a lockpick |
| ATM Robbery | 2 | 1-2 | 1 | Tow rope, large drill | Rip a wall ATM out with a car |
| Car Theft | 3 | 1-2 | 2 | Spoofing card | Delivered vehicle, GPS tracker alerts the police |
| iFruit Store | 4 | 1-3 | 2 | Phantom USB | Needs the [iFruit Store MLO](https://forum.cfx.re/t/mlo-ifruit-store/5322061), disabled by default |
| Vangelico Jewelry | 5 | 1-4 | 3 | – (Phantom USB optional) | Needs the [Vangelico Jewelry MLO](https://forum.cfx.re/t/mlo-vangelico-jewelry/5282686), disabled by default |
| Fleeca Bank | 6 | 2-4 | 4 | Phantom USB, thermite, large drill | 4 branches |
| Container Heist | 9 | 2-4 | 4 | Angle grinder | Guards arrive after the first container opens |
| National Bank | 20 | 4-6 | 7 | Lockpick, thermite, phantom USB, large drill | Big bank cooldown group |

The iFruit and Vangelico heists are mapped for the MLOs linked above and are **off by default**. After installing the MLO, enable them in `config/shared.lua`:

```lua
Config.EnabledHeists = {
    ifruit  = true,
    jewelry = true,
}
```

Any other heist can be hidden the same way (`fleeca = false`).

Heist images (`image = ...`) can be a full URL or a file name in `web/img/heists/`.

## Admin

Admins are detected in this order:

1. ACE permission `bs_robberies.admin`
2. Framework group from `ServerConfig.AdminGroups` (ESX group / QBCore permission)
3. Your own function: replace `Editable.IsAdmin` in `editable/custom.lua`

```cfg
add_ace identifier.license:0123456789abcdef0123456789abcdef01234567 bs_robberies.admin allow
```

| Command | Description |
|---|---|
| `/heistadmin` | Open the admin panel (command name: `ServerConfig.AdminCommand`) |
| `/heistxp [id] [amount]` | Give heist XP |
| `/heistgcoin [id] [amount]` | Give premium currency |
| `/heistresetcd [heist\|all]` | Reset cooldowns |
| `/bsr_minigame [name]` | Test a minigame (only with `Config.Debug = true`) |

## Editable Integrations

All of these live in `editable/custom.lua`. Every function has a framework default, overwrite the ones you need.

| Function | Side | Purpose |
|---|---|---|
| `Editable.Notify` | client / server | Notifications (default: ox_lib notify) |
| `Editable.OnTabletToggle` | client | `function(state)`. Hide your HUD while the tablet is open |
| `Editable.GetIdentifier` | server | Persistent character identifier (database key) |
| `Editable.GetCharName` / `GetName` | server | Character name for IC profiles and logs |
| `Editable.GetPlayers` / `IsLoaded` / `OnPlayerLoaded` | server | Online players and the character loaded event |
| `Editable.RegisterUsableItem` | server | Makes the tablet item usable |
| `Editable.GetMoney` / `AddMoney` / `RemoveMoney` | server | Account handling |
| `Editable.Inventory.*` | server | Framework inventory (used when ox_inventory is not running) |
| `Editable.GetPolice` / `GetPoliceCount` | server | Police officers that count for the heist requirements |
| `Editable.Dispatch` | server | Police alert (default: notification + temporary blip) |
| `Editable.DispatchClear` | server | Remove the alert when the heist ends |
| `Editable.IsAdmin` | server | Admin check |

Example, sending alerts to ps-dispatch:

```lua
function Editable.Dispatch(heistId, coords, label, kind, info)
    exports['ps-dispatch']:CustomAlert({
        coords = coords, message = label, dispatchCode = '10-90',
        description = info.location, radius = 0, sprite = 161, color = 1,
        scale = 1.2, length = 3, job = { 'police' },
    })
end
```

## Database

The resource detects and creates everything on startup, no `.sql` import. Missing columns and indexes of existing tables are repaired as well.

| Table | Content |
|---|---|
| `bs_robberies_profiles` | Profile, XP, level, premium currency, stats |
| `bs_robberies_tool_durability` | Tool wear (framework inventory) |
| `bs_robberies_history` | Heist history |
| `bs_robberies_cooldowns` | Location and group cooldowns |
| `bs_robberies_transactions` | Black market purchase and sale log |
| `bs_robberies_market_listings` | Player offers |
| `bs_robberies_market_daily` | Daily stock |
| `bs_robberies_market_payouts` | Payouts for offline sellers |

> Coming from the private `wl_robberies` version? The old `wl_heist_*` / `wl_market_*` tables are renamed automatically on the first start, no data is lost.

## Discord (optional)

Webhooks live in **`config/server.lua`**. That file is server only and never sent to players. Do not put secrets in `config/shared.lua`, it is downloaded by every client.

```lua
ServerConfig.Webhooks = {
    default  = 'https://discord.com/api/webhooks/...',
    security = 'https://discord.com/api/webhooks/...',
}
```

- Channels: `default`, `heists`, `steps`, `loot`, `payout`, `delivery`, `crew`, `blackmarket`, `profile`, `admin`, `security`.
- A channel without a webhook falls back to `default`. If that is empty too, nothing is logged.
- Turn single channels off with `ServerConfig.LogChannels`.

## Exports

**Server**

```lua
exports.bs_robberies:GetProfile(src)
exports.bs_robberies:AddXP(src, amount)
exports.bs_robberies:AddGCoin(src, amount)
exports.bs_robberies:RemoveGCoin(src, amount)
```

**Client**

```lua
local success = exports.bs_robberies:Minigame('pincracker', { digits = 5 })   -- 'numbers' | 'pincracker' | 'drill' | 'lockpick'
exports.bs_robberies:openTablet()
```

## Language

The bundled language is English (`Config.Locale = 'en'`). To add one, copy the `Locales.en` block in `editable/locale.lua`, translate it and give it a new key (for example `Locales.de`). The tablet texts are in the `I18N` / `A_TXT` blocks of `web/js/app.js` and `web/js/admin.js`, copy the `en` block there too, then set `Config.Locale = 'de'`. Missing keys fall back to English. The `%s` and `%d` placeholders must stay in the same order.

## Security Notes

- Every step, delivery and market action is validated on the server: distance, timing, tools, lobby membership and cooldowns.
- Callbacks are rate limited per player (`ServerConfig.Security`). Failed checks are logged to the `security` webhook, optionally with a kick.
- All SQL queries use parameters, no player input is ever concatenated into a query.
- Webhooks live in `config/server.lua` only.
- Keep `Config.Debug = false` in production.

## Support

Need help? Join our Discord: **[discord.gg/vKarEkmfXD](https://discord.gg/vKarEkmfXD)**

Brevix Scripts · BS Robberies v2.0.0. See `LICENSE` for the license terms.
