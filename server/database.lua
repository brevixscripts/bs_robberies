Database = { ready = false }

local queue = {}
local PREFIX = '^5[bs_robberies:db]^7 '

local function log(msg, ...) print(PREFIX .. msg:format(...)) end
local function warn(msg, ...) print(PREFIX .. '^3' .. msg:format(...) .. '^7') end

function Database.Ready(cb)
    if Database.ready then
        CreateThread(cb)
    else
        queue[#queue + 1] = cb
    end
end

function Database.Await()
    while not Database.ready do Wait(50) end
end

local SCHEMA = {
    {
        name = 'bs_robberies_profiles',
        columns = {
            { name = 'identifier',       type = 'varchar(60)',       def = 'VARCHAR(60) NOT NULL' },
            { name = 'alias',            type = 'varchar(32)',       def = 'VARCHAR(32) NOT NULL' },
            { name = 'anonymous',        type = 'tinyint(1)',        def = 'TINYINT(1) NOT NULL DEFAULT 0', fill = 0 },
            { name = 'mode_changed_at',  type = 'int unsigned',      def = 'INT UNSIGNED NOT NULL DEFAULT 0', fill = 0 },
            { name = 'level',            type = 'smallint unsigned', def = 'SMALLINT UNSIGNED NOT NULL DEFAULT 1', fill = 1 },
            { name = 'xp',               type = 'int unsigned',      def = 'INT UNSIGNED NOT NULL DEFAULT 0', fill = 0 },
            { name = 'gcoin',            type = 'int unsigned',      def = 'INT UNSIGNED NOT NULL DEFAULT 0', fill = 0 },
            { name = 'heists_completed', type = 'int unsigned',      def = 'INT UNSIGNED NOT NULL DEFAULT 0', fill = 0 },
            { name = 'heists_failed',    type = 'int unsigned',      def = 'INT UNSIGNED NOT NULL DEFAULT 0', fill = 0 },
            { name = 'total_earned',     type = 'bigint unsigned',   def = 'BIGINT UNSIGNED NOT NULL DEFAULT 0', fill = 0 },
            { name = 'created_at',       type = 'timestamp',         def = 'TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP' },
            { name = 'updated_at',       type = 'timestamp',         def = 'TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP' },
        },
        primary = { 'identifier' },
        keys = {
            { name = 'uq_alias',               sql = 'UNIQUE KEY `uq_alias` (`alias`)' },
            { name = 'idx_leaderboard_xp',     sql = 'KEY `idx_leaderboard_xp` (`xp` DESC)' },
            { name = 'idx_leaderboard_heists', sql = 'KEY `idx_leaderboard_heists` (`heists_completed` DESC)' },
        },
    },
    {
        name = 'bs_robberies_tool_durability',
        columns = {
            { name = 'identifier', type = 'varchar(60)',       def = 'VARCHAR(60) NOT NULL' },
            { name = 'item',       type = 'varchar(50)',       def = 'VARCHAR(50) NOT NULL' },
            { name = 'durability', type = 'smallint unsigned', def = 'SMALLINT UNSIGNED NOT NULL', fill = 0 },
        },
        primary = { 'identifier', 'item' },
        keys = {},
    },
    {
        name = 'bs_robberies_history',
        columns = {
            { name = 'id',          type = 'int unsigned',    def = 'INT UNSIGNED NOT NULL AUTO_INCREMENT' },
            { name = 'heist',       type = 'varchar(32)',     def = 'VARCHAR(32) NOT NULL', fill = '' },
            { name = 'location',    type = 'varchar(32)',     def = "VARCHAR(32) NOT NULL DEFAULT 'default'", fill = 'default' },
            { name = 'leader',      type = 'varchar(60)',     def = 'VARCHAR(60) NOT NULL', fill = '?' },
            { name = 'members',     type = 'longtext',        def = 'LONGTEXT NOT NULL', fill = '[]' },
            { name = 'status',      type = "enum('active','completed','failed','aborted')",
                                    def = "ENUM('active','completed','failed','aborted') NOT NULL DEFAULT 'active'", fill = 'active' },
            { name = 'payout',      type = 'bigint unsigned', def = 'BIGINT UNSIGNED NOT NULL DEFAULT 0', fill = 0 },
            { name = 'started_at',  type = 'timestamp',       def = 'TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP' },
            { name = 'finished_at', type = 'timestamp',       def = 'TIMESTAMP NULL DEFAULT NULL', nullable = true },
        },
        primary = { 'id' },
        keys = {
            { name = 'idx_leader',       sql = 'KEY `idx_leader` (`leader`)' },
            { name = 'idx_heist_status', sql = 'KEY `idx_heist_status` (`heist`, `status`)' },
        },
    },
    {
        name = 'bs_robberies_cooldowns',
        columns = {
            { name = 'heist',      type = 'varchar(32)',  def = 'VARCHAR(32) NOT NULL', fill = '' },
            { name = 'location',   type = 'varchar(64)',  def = "VARCHAR(64) NOT NULL DEFAULT 'default'", fill = 'default' },
            { name = 'expires_at', type = 'int unsigned', def = 'INT UNSIGNED NOT NULL', fill = 0 },
        },
        primary = { 'heist', 'location' },
        keys = {},
    },
    {
        name = 'bs_robberies_transactions',
        columns = {
            { name = 'id',         type = 'int unsigned',              def = 'INT UNSIGNED NOT NULL AUTO_INCREMENT' },
            { name = 'identifier', type = 'varchar(60)',               def = 'VARCHAR(60) NOT NULL', fill = '?' },
            { name = 'type',       type = "enum('buy','sell')",        def = "ENUM('buy','sell') NOT NULL", fill = 'buy' },
            { name = 'item',       type = 'varchar(50)',               def = 'VARCHAR(50) NOT NULL', fill = '' },
            { name = 'amount',     type = 'int unsigned',              def = 'INT UNSIGNED NOT NULL', fill = 0 },
            { name = 'currency',   type = "enum('black_money','gcoin','bank')", def = "ENUM('black_money','gcoin','bank') NOT NULL", fill = 'black_money' },
            { name = 'price',      type = 'int unsigned',              def = 'INT UNSIGNED NOT NULL', fill = 0 },
            { name = 'created_at', type = 'timestamp',                 def = 'TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP' },
        },
        primary = { 'id' },
        keys = {
            { name = 'idx_identifier', sql = 'KEY `idx_identifier` (`identifier`)' },
        },
    },
    {
        name = 'bs_robberies_market_listings',
        columns = {
            { name = 'id',           type = 'int unsigned',    def = 'INT UNSIGNED NOT NULL AUTO_INCREMENT' },
            { name = 'seller',       type = 'varchar(60)',     def = 'VARCHAR(60) NOT NULL', fill = '?' },
            { name = 'seller_alias', type = 'varchar(32)',     def = "VARCHAR(32) NOT NULL DEFAULT ''", fill = '' },
            { name = 'item',         type = 'varchar(50)',     def = 'VARCHAR(50) NOT NULL', fill = '' },
            { name = 'amount',       type = 'int unsigned',    def = 'INT UNSIGNED NOT NULL', fill = 0 },
            { name = 'price',        type = 'int unsigned',    def = 'INT UNSIGNED NOT NULL', fill = 0 },
            { name = 'created_at',   type = 'timestamp',       def = 'TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP' },
        },
        primary = { 'id' },
        keys = {
            { name = 'idx_seller', sql = 'KEY `idx_seller` (`seller`)' },
            { name = 'idx_item',   sql = 'KEY `idx_item` (`item`)' },
        },
    },
    {
        name = 'bs_robberies_market_daily',
        columns = {
            { name = 'item',      type = 'varchar(50)',  def = 'VARCHAR(50) NOT NULL' },
            { name = 'daily',     type = 'int unsigned', def = 'INT UNSIGNED NOT NULL DEFAULT 0', fill = 0 },
            { name = 'remaining', type = 'int unsigned', def = 'INT UNSIGNED NOT NULL DEFAULT 0', fill = 0 },
            { name = 'day',       type = 'varchar(10)',  def = "VARCHAR(10) NOT NULL DEFAULT ''", fill = '' },
        },
        primary = { 'item' },
        keys = {},
    },
    {
        name = 'bs_robberies_market_payouts',
        columns = {
            { name = 'id',         type = 'int unsigned',    def = 'INT UNSIGNED NOT NULL AUTO_INCREMENT' },
            { name = 'identifier', type = 'varchar(60)',     def = 'VARCHAR(60) NOT NULL', fill = '?' },
            { name = 'amount',     type = 'bigint unsigned', def = 'BIGINT UNSIGNED NOT NULL', fill = 0 },
            { name = 'note',       type = 'varchar(120)',    def = "VARCHAR(120) NOT NULL DEFAULT ''", fill = '' },
            { name = 'created_at', type = 'timestamp',       def = 'TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP' },
        },
        primary = { 'id' },
        keys = {
            { name = 'idx_identifier', sql = 'KEY `idx_identifier` (`identifier`)' },
        },
    },
}

local ITEMS = {
    { 'illegal_tablet', 'Encrypted Tablet', 1, 1 },
    { 'angle_grinder', 'Angle Grinder', 4, 0 },
    { 'phantom_usb', 'Phantom USB', 1, 1 },
    { 'spoofing_card', 'Spoofing Card', 1, 1 },
    { 'thermite', 'Thermite Charge', 2, 1 },
    { 'large_drill', 'Large Drill', 6, 0 },
    { 'lockpick', 'Lockpick', 1, 0 },
    { 'tow_rope', 'Tow Rope', 3, 0 },
    { 'gold_bar', 'Gold Bar', 2, 1 },
    { 'painting', 'Stolen Painting', 3, 1 },
    { 'diamond', 'Diamond', 1, 1 },
    { 'rolex', 'Luxury Watch', 1, 0 },
    { 'gold_chain', 'Gold Chain', 1, 0 },
    { 'gold_ring', 'Gold Ring', 1, 0 },
    { 'jewel_necklace', 'Necklace', 1, 0 },
    { 'stolen_phone', 'Stolen iFruit Phone', 1, 0 },
    { 'stolen_usb', 'Encrypted USB Drive', 1, 0 },
    { 'stolen_laptop', 'Stolen Laptop', 2, 0 },
    { 'stolen_tablet', 'Stolen Tablet', 1, 0 },
    { 'stolen_monitor', 'Stolen Monitor', 3, 0 },
    { 'stolen_pc', 'Stolen Computer', 6, 0 },
    { 'stolen_speaker', 'Stolen Speaker', 2, 0 },
    { 'stolen_headset', 'Stolen Headset', 1, 0 },
    { 'stolen_earbuds', 'Stolen Earbuds', 1, 0 },
    { 'stolen_keyboard', 'Stolen Keyboard & Mouse', 1, 0 },
    { 'stolen_charger', 'Stolen Charger', 1, 0 },
    { 'car_parts', 'Car Parts', 3, 0 },
    { 'weapon_parts', 'Weapon Parts', 2, 1 },
    { 'contraband_crate', 'Contraband Crate', 8, 1 },
    { 'military_intel', 'Classified Military Documents', 1, 1 },
    { 'atm_cassette', 'ATM Cash Cassette', 2, 0 },
}

local function exec(query, params)
    local ok, res = pcall(MySQL.query.await, query, params or {})
    if not ok then
        warn('Query failed: %s\n  -> %s', query, tostring(res))
        return nil
    end
    return res or {}
end

local function normType(t)
    t = tostring(t or ''):lower()
    t = t:gsub('(int)%(%d+%)', '%1')
    t = t:gsub('%s+', ' '):gsub('^%s+', ''):gsub('%s+$', '')
    return t
end

local function quoteList(list)
    local out = {}
    for i, v in ipairs(list) do out[i] = '`' .. v .. '`' end
    return table.concat(out, ', ')
end

local function createTable(tbl)
    local lines = {}
    for _, c in ipairs(tbl.columns) do
        lines[#lines + 1] = ('`%s` %s'):format(c.name, c.def)
    end
    lines[#lines + 1] = ('PRIMARY KEY (%s)'):format(quoteList(tbl.primary))
    for _, k in ipairs(tbl.keys) do lines[#lines + 1] = k.sql end

    local sql = ('CREATE TABLE IF NOT EXISTS `%s` (\n  %s\n) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4')
        :format(tbl.name, table.concat(lines, ',\n  '))
    if exec(sql) then
        log('Created table ^2%s^7', tbl.name)
        return true
    end
    return false
end

local function repairTable(tbl)
    local fixes = 0

    local cur = {}
    for _, r in ipairs(exec([[
        SELECT COLUMN_NAME, COLUMN_TYPE, IS_NULLABLE FROM information_schema.COLUMNS
        WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = ?]], { tbl.name }) or {}) do
        cur[r.COLUMN_NAME:lower()] = r
    end

    local idx = {}
    for _, r in ipairs(exec([[
        SELECT DISTINCT INDEX_NAME FROM information_schema.STATISTICS
        WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = ?]], { tbl.name }) or {}) do
        idx[r.INDEX_NAME] = true
    end

    local prev
    for _, c in ipairs(tbl.columns) do
        local have = cur[c.name:lower()]
        local position = prev and (' AFTER `%s`'):format(prev) or ' FIRST'
        local def = c.def
        if not idx.PRIMARY and def:find('AUTO_INCREMENT', 1, true) then
            def = def:gsub('%s*AUTO_INCREMENT', '')
        end

        if not have then
            if exec(('ALTER TABLE `%s` ADD COLUMN `%s` %s%s'):format(tbl.name, c.name, def, position)) then
                log('Added column ^2%s.%s^7', tbl.name, c.name)
                fixes = fixes + 1
            end
        else
            local wrongType = normType(have.COLUMN_TYPE) ~= normType(c.type)
            local wrongNull = (have.IS_NULLABLE == 'YES') ~= (c.nullable == true)
            if wrongType or wrongNull then
                if not c.nullable and c.fill ~= nil and have.IS_NULLABLE == 'YES' then
                    exec(('UPDATE `%s` SET `%s` = ? WHERE `%s` IS NULL'):format(tbl.name, c.name, c.name), { c.fill })
                end
                if exec(('ALTER TABLE `%s` MODIFY COLUMN `%s` %s'):format(tbl.name, c.name, def)) then
                    log('Repaired column ^2%s.%s^7 (%s%s -> %s)', tbl.name, c.name,
                        have.COLUMN_TYPE, have.IS_NULLABLE == 'YES' and ' NULL' or '', c.def)
                    fixes = fixes + 1
                end
            end
        end
        prev = c.name
    end

    if not idx.PRIMARY then
        if exec(('ALTER TABLE `%s` ADD PRIMARY KEY (%s)'):format(tbl.name, quoteList(tbl.primary))) then
            log('Added primary key on ^2%s^7', tbl.name)
            fixes = fixes + 1
            for _, c in ipairs(tbl.columns) do
                if c.def:find('AUTO_INCREMENT', 1, true) then
                    exec(('ALTER TABLE `%s` MODIFY COLUMN `%s` %s'):format(tbl.name, c.name, c.def))
                end
            end
        else
            warn('Could not add primary key on %s (duplicate rows?) - clean them up manually.', tbl.name)
        end
    end

    for _, k in ipairs(tbl.keys) do
        if not idx[k.name] then
            if exec(('ALTER TABLE `%s` ADD %s'):format(tbl.name, k.sql)) then
                log('Added index ^2%s.%s^7', tbl.name, k.name)
                fixes = fixes + 1
            elseif k.sql:find('UNIQUE', 1, true) then
                warn('Could not add unique index %s.%s (duplicate values?)', tbl.name, k.name)
            end
        end
    end

    return fixes
end

local function installItems()
    local cols = {}
    for _, r in ipairs(exec([[
        SELECT COLUMN_NAME FROM information_schema.COLUMNS
        WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'items']]) or {}) do
        cols[r.COLUMN_NAME:lower()] = true
    end
    if not cols.name then return end

    local names, values, params = {}, {}, {}
    local fields = { 'name', 'label' }
    if cols.weight then fields[#fields + 1] = 'weight' end
    if cols.rare then fields[#fields + 1] = 'rare' end
    if cols.can_remove then fields[#fields + 1] = 'can_remove' end

    for _, it in ipairs(ITEMS) do
        local row = { it[1], it[2] }
        if cols.weight then row[#row + 1] = it[3] end
        if cols.rare then row[#row + 1] = it[4] end
        if cols.can_remove then row[#row + 1] = 1 end
        values[#values + 1] = '(' .. string.rep('?', #row, ', ') .. ')'
        for _, v in ipairs(row) do params[#params + 1] = v end
        names[#names + 1] = it[1]
    end

    local ok, affected = pcall(MySQL.update.await,
        ('INSERT IGNORE INTO `items` (%s) VALUES %s'):format(quoteList(fields), table.concat(values, ', ')), params)
    if not ok then
        warn('Could not insert items: %s', tostring(affected))
    elseif affected and affected > 0 then
        log('Inserted ^2%d^7 missing item(s) into `items`', affected)
    end
end


-- Tables used by the first (private) version of this resource. When found, they are renamed so no data is lost.
local LEGACY = {
    wl_heist_profiles         = 'bs_robberies_profiles',
    wl_heist_tool_durability  = 'bs_robberies_tool_durability',
    wl_heist_history          = 'bs_robberies_history',
    wl_heist_cooldowns        = 'bs_robberies_cooldowns',
    wl_heist_transactions     = 'bs_robberies_transactions',
    wl_market_listings        = 'bs_robberies_market_listings',
    wl_market_daily           = 'bs_robberies_market_daily',
    wl_market_payouts         = 'bs_robberies_market_payouts',
}

local function migrateLegacy()
    local have = {}
    for _, r in ipairs(exec([[
        SELECT TABLE_NAME FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE()]]) or {}) do
        have[r.TABLE_NAME:lower()] = true
    end
    for old, new in pairs(LEGACY) do
        if have[old] and not have[new] then
            if exec(('RENAME TABLE `%s` TO `%s`'):format(old, new)) then
                log('Migrated legacy table ^2%s^7 -> ^2%s^7', old, new)
            end
        end
    end
end

MySQL.ready(function()
    migrateLegacy()
    local existing = {}
    for _, r in ipairs(exec([[
        SELECT TABLE_NAME FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE()
        AND TABLE_NAME LIKE 'bs\_robberies\_%']]) or {}) do
        existing[r.TABLE_NAME:lower()] = true
    end

    local created, fixed = 0, 0
    for _, tbl in ipairs(SCHEMA) do
        if not existing[tbl.name] then
            if createTable(tbl) then created = created + 1 end
        else
            fixed = fixed + repairTable(tbl)
        end
    end

    installItems()

    if created + fixed > 0 then
        log('Schema ready (%d table(s) created, %d fix(es) applied)', created, fixed)
    else
        log('Schema OK')
    end

    Database.ready = true
    for _, cb in ipairs(queue) do CreateThread(cb) end
    queue = {}
end)
