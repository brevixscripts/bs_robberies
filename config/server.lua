-- =====================================================================
--  BS ROBBERIES - SERVER CONFIG
--  This file is only loaded by the server, clients never download it.
--  Put webhooks and other secrets here (never in config/shared.lua).
-- =====================================================================
ServerConfig = {}

-- ---------------------------------------------------------------------
-- Discord webhooks
--   An empty ('') channel falls back to `default`. If that is empty too,
--   nothing is logged for the channel.
--   Webhooks are only set here (server side file, never sent to clients).
-- ---------------------------------------------------------------------
ServerConfig.Webhooks = {
    default     = '',   -- every channel without its own webhook goes here
    heists      = '',   -- heist started / completed / failed / aborted / finish button
    steps       = '',   -- step completion, alarms, guards
    loot        = '',   -- loot (items + money into the pot)
    payout      = '',   -- payouts per member (bank, XP, premium currency, weapon)
    delivery    = '',   -- hand-ins at the buyer (also partial ones)
    crew        = '',   -- lobby, invites, leave, kick, disconnect, reconnect
    blackmarket = '',   -- black market: orders, sales, haggling, purchases
    profile     = '',   -- profile (anonymous / character name switch)
    admin       = '',   -- admin panel and admin commands
    security    = '',   -- exploit attempts / suspicious actions
}

-- Channels on/off (false = never logs, even if a webhook is set)
ServerConfig.LogChannels = {
    steps = true, loot = true, payout = true, delivery = true, crew = true,
    heists = true, blackmarket = true, profile = true, admin = true, security = true,
}

ServerConfig.WebhookName   = 'BS Robberies'                 -- webhook display name on Discord
ServerConfig.WebhookAvatar = ''                             -- webhook avatar (image URL, empty = default)
ServerConfig.WebhookFooter = 'Brevix Scripts · bs_robberies' -- embed footer text
ServerConfig.WebhookColors = {                              -- embed colors (decimal)
    start = 3447003, complete = 3066993, fail = 15158332, market = 10181046, security = 15105570,
    info = 9807270, loot = 15844367, payout = 3066993, crew = 1752220, admin = 10038562, warn = 16098851,
}

-- ---------------------------------------------------------------------
-- Exploit protection
-- ---------------------------------------------------------------------
ServerConfig.Security = {
    DistanceSlack     = 1.5,   -- extra meters allowed on step distance checks (ping / desync)
    MinStepSeconds    = 2,     -- a step cannot be finished faster than this (seconds)
    EventRateLimit    = 10,    -- max requests per second per player
    KickOnExploit     = false, -- true = kick suspicious players, false = only log them
    LogFailedChecks   = true,  -- send failed checks to the security webhook
}

-- ---------------------------------------------------------------------
-- Admin
--   Who may use /heistadmin (panel), /heistxp, /heistgcoin and /heistresetcd.
--   Framework groups (ESX group / QBCore permission). Customize the whole
--   check with Editable.IsAdmin in editable/custom.lua.
-- ---------------------------------------------------------------------
ServerConfig.AdminGroups  = { 'admin', 'superadmin', 'god' }
-- Optional: anyone with this ACE permission is an admin too (framework independent)
--   add_ace identifier.license:xxxx bs_robberies.admin allow
ServerConfig.AdminAce     = 'bs_robberies.admin'
ServerConfig.AdminCommand = 'heistadmin'   -- command that opens the admin panel
ServerConfig.LogAdminActions = true        -- log admin actions to the admin webhook
