const RES = typeof GetParentResourceName === 'function' ? GetParentResourceName() : 'bs_robberies';
const $ = (id) => document.getElementById(id);
const $$ = (sel, root = document) => Array.from(root.querySelectorAll(sel));
const esc = (s) => String(s ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
const fmt = (n) => Number(n || 0).toLocaleString('en-US');
const fmtTime = (s) => { s = Math.max(0, Math.floor(s)); const m = Math.floor(s / 60); return m >= 60 ? `${Math.floor(m / 60)}h ${m % 60}m` : m > 0 ? `${m}m ${s % 60}s` : `${s}s`; };

async function post(name, data = {}) {
    try {
        const r = await fetch(`https://${RES}/${name}`, {
            method: 'POST', headers: { 'Content-Type': 'application/json; charset=UTF-8' }, body: JSON.stringify(data),
        });
        return await r.json();
    } catch (e) { return null; }
}

const I18N = {
    en: {
        brand_sub: 'Dark Web', nav_contracts: 'Contracts', nav_lobby: 'Crew', nav_market: 'Market', nav_ranks: 'Ranks', nav_profile: 'Profile',
        contracts_title: 'Contracts', contracts_sub: 'Pick a target. Higher tiers unlock with reputation.',
        u_players: 'players', u_officers: 'officers',
        stat_ready: '{0} available', stat_cooldown: '{0} on cooldown', stat_locked: '{0} locked',
        filter_all: 'All', filter_ready: 'Available', filter_locked: 'Locked',
        lobby_title: 'Crew', lobby_sub: 'Invite your crew by server ID. Everyone has to be ready.',
        market_title: 'Blackmarket', market_sub: 'Daily stock, player offers, couriers. Every hand-over happens in person.',
        my_tasks: 'My tasks', daily_stock: 'Daily stock', daily_sub: 'Quantity set by the admins every day',
        player_offers: 'Player offers', player_offers_sub: 'Goods other players put up for sale',
        courier_price: 'Courier price', haggle_price: 'If you haggle', today_left: 'Today: {0}/{1}', order: 'Order', no_offers: 'Nobody is selling anything right now.',
        avail_qty: 'Available: {0}', unit_price: 'Unit price', amount: 'Amount', hand_to_courier: 'Hand to courier', no_sellable: 'You carry nothing sellable.',
        my_listings: 'My offers', cancel_listing: 'Withdraw', reserved: 'Being picked up: {0}',
        tasks_title: 'Open drop-offs and pick-ups', task_dropoff: 'Drop-off', task_pickup: 'Pick-up', gps: 'GPS', expires_in: 'Expires: {0}', no_tasks: 'No open tasks.',
        how_buy: 'After ordering, pick the goods up from a courier at a random spot. The courier always asks the higher price - you may haggle once. If it fails you pay the higher price.',
        how_sell: 'Set a unit price within the range, then bring the goods to the courier. The offer goes live after the hand-over. You get paid when someone picks it up (even while offline).',
        offer_title: 'Courier - pick-up', offer_asks: 'Courier asks', haggle_hint: 'You can try to haggle once. If it fails you must pay the higher price.',
        haggle_used: 'You already haggled on this order.', haggle: 'Haggle', pay_high: 'Pay (${0})', pay_gcoin: 'Pay: {0} {1}',
        haggle_ok: 'Deal!', haggle_fail: 'No discount', offer_done: 'Purchased', paid: 'You paid: {0}', order_lost: 'You could not pay the higher price, the order is lost.', close: 'Close',
        ranks_title: 'Most Wanted', ranks_sub: 'The city’s top criminals. Refreshes every few minutes.',
        profile_title: 'Profile', profile_sub: 'Your identity and criminal record.',
        search: 'Search…', buy: 'Buy', sell: 'Sell',
        tier: 'TIER', level: 'Level', lvl: 'LVL', crew: 'Crew', police: 'Police', tools: 'Tools', xp: 'XP',
        loc_busy: 'In progress', status_blocked: 'Cannot start now', available: 'Available', locked_lvl: 'Requires level {0}', cooldown: 'Cooldown {0}', missing_tools: 'Missing tools', no_police: 'Not enough police',
        open_contract: 'Details', no_tools_needed: 'No tools needed', required_tools: 'Required tools (crew-wide)', optional_tools: 'Optional tools (for the extra parts)',
        location: 'Location', random: 'Random', no_free_location: 'No free location', cancel: 'Cancel', create_lobby: 'Create lobby', already_lobby: 'Already in a lobby', on_heist: 'On a heist',
        min_level: 'Min level', reward_xp: 'Reward XP',
        active_op: 'Active operation', escape: 'Escape the scene', in_progress: 'In progress', left: '{0} left', abort: 'Abort', finish: 'Finish', finish_title: 'Finish the heist?', finish_body: 'Everything handed over so far is split across the crew and the heist ends successfully. Items not handed in stay with their owners.', optional: 'optional',
        no_lobby: 'No active crew', no_lobby_sub: 'Pick a contract to assemble a crew.', browse: 'Browse contracts',
        leader: 'Leader', crew_online: 'Online', crew_dropped: 'Dropped', crew_offline: 'Offline · can rejoin for {0}', ready: 'Ready', not_ready: 'Not ready', kick: 'Kick', open_slot: 'Open slot', share: 'Payout share', share_hint: 'The crew leader sets how the total payout is split between members (sums to 100%).',
        invite_by_id: 'Invite by server ID', player_id: 'Player ID', invite: 'Invite', invite_hint: 'Invited players must be nearby and at least level {0}.',
        checklist: 'Launch checklist', check_crew: 'Crew size', check_ready: 'Everyone ready',
        ready_up: 'Ready up', unready: 'Not ready', start: 'Start heist', need_players: 'Need {0} players', waiting: 'Waiting for crew',
        disband: 'Disband lobby', leave: 'Leave lobby', control: 'Control',
        uses: '{0} uses', single_use: 'Single use', owned: 'Owned {0}', stock: 'Stock {0}', purchase: 'Purchase', sold_out: 'Sold out', lvl_required: 'Level {0} required',
        you_have: 'You have {0}', per_unit: '/ unit', fence: 'Fence', dirty: 'Dirty $', bank: 'Bank', bank_balance: 'Bank balance', nothing_found: 'Nothing found',
        loading: 'Decrypting…', conn_lost: 'Connection lost.', no_records: 'No records yet.', heists: 'Heists', rank: '#', alias: 'Alias',
        identity: 'Identity', mode_ic: 'IC name', mode_ic_desc: 'Your character’s name (First_Last, numbered if taken). Picture: your character’s face.',
        mode_anon: 'Anonymous', mode_anon_desc: 'A random free handle that can’t be edited. Picture: a single letter.',
        switch_in: 'You can switch again in {0}', switch_off: 'Switching is disabled on this server.',
        switch_title: 'Switch identity?', switch_to_anon: 'You will get a new random anonymous name and your face will be hidden.', switch_to_ic: 'Your IC name and character picture will be shown to others.',
        switch_cd: 'You can switch again only after {0}.', confirm: 'Confirm',
        total_xp: 'Total XP', earned: 'Earned', completed: 'Completed', failed: 'Failed', success_rate: 'Success rate',
        toolkit: 'Toolkit', no_tools: 'No tools yet. Visit the blackmarket.', single: 'single use', max: 'MAX',
        heist_complete: 'Heist complete', heist_failed: 'Heist failed', objectives_done: '{0} done', more: '+{0} more',
    },
};
let LANG = 'en';
const t = (key, ...args) => {
    const s = (I18N[LANG] && I18N[LANG][key]) || I18N.en[key] || key;
    return s.replace(/\{(\d+)\}/g, (_, i) => args[i] ?? '');
};
function applyI18n() {
    document.documentElement.lang = LANG;
    $$('[data-i18n]').forEach((el) => { el.textContent = t(el.dataset.i18n); });
    $$('[data-i18n-ph]').forEach((el) => { el.placeholder = t(el.dataset.i18nPh); });
}

const ICONS = {
    target: '<circle cx="12" cy="12" r="9"/><circle cx="12" cy="12" r="5"/><circle cx="12" cy="12" r="1"/>',
    users: '<path d="M16 20v-1a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v1"/><circle cx="9" cy="8" r="4"/><path d="M22 20v-1a4 4 0 0 0-3-3.87M16 4.13a4 4 0 0 1 0 7.75"/>',
    bag: '<path d="M6 7h12l1 13H5z"/><path d="M9 7a3 3 0 0 1 6 0"/>',
    trophy: '<path d="M8 21h8M12 17v4M7 4h10v5a5 5 0 0 1-10 0z"/><path d="M17 5h3v2a3 3 0 0 1-3 3M7 5H4v2a3 3 0 0 0 3 3"/>',
    user: '<circle cx="12" cy="8" r="4"/><path d="M4 21a8 8 0 0 1 16 0"/>',
    coin: '<circle cx="12" cy="12" r="9"/><path d="M14.5 9a3 3 0 0 0-2.5-1c-1.7 0-3 .9-3 2s1.3 1.6 3 2 3 .9 3 2-1.3 2-3 2a3 3 0 0 1-2.5-1M12 6v2m0 8v2"/>',
    bank: '<path d="M3 21h18M4 10h16M12 3l9 5H3z"/><path d="M6 10v8M10 10v8M14 10v8M18 10v8"/>',
    cash: '<rect x="2" y="6" width="20" height="12" rx="2"/><circle cx="12" cy="12" r="2.5"/><path d="M6 10v4M18 10v4"/>',
    x: '<path d="M18 6 6 18M6 6l12 12"/>',
    moon: '<path d="M21 12.8A9 9 0 1 1 11.2 3a7 7 0 0 0 9.8 9.8z"/>',
    sun: '<circle cx="12" cy="12" r="4"/><path d="M12 2v2M12 20v2M4.9 4.9l1.4 1.4M17.7 17.7l1.4 1.4M2 12h2M20 12h2M4.9 19.1l1.4-1.4M17.7 6.3l1.4-1.4"/>',
    search: '<circle cx="11" cy="11" r="7"/><path d="m21 21-4.3-4.3"/>',
    lock: '<rect x="4" y="11" width="16" height="10" rx="2"/><path d="M8 11V7a4 4 0 0 1 8 0v4"/>',
    shield: '<path d="M12 3 4 6v6c0 5 3.5 8 8 9 4.5-1 8-4 8-9V6z"/>',
    star: '<path d="m12 3 2.7 5.6 6.1.9-4.4 4.3 1 6.1L12 17l-5.4 2.9 1-6.1-4.4-4.3 6.1-.9z"/>',
    wrench: '<path d="M14.7 6.3a4 4 0 0 0 5 5L22 14l-8 8-2.3-2.3a4 4 0 0 0-5-5L4 12l8-8z"/>',
    clock: '<circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/>',
    check: '<path d="m5 12 5 5L20 7"/>',
    alert: '<path d="M12 3 2 21h20z"/><path d="M12 10v4M12 18h.01"/>',
    flame: '<path d="M12 22a7 7 0 0 0 7-7c0-4-3-6-4-9-1 2-2 3-4 3 0-2-1-4-2-5-1 4-4 6-4 11a7 7 0 0 0 7 7z"/>',
    pin: '<path d="M12 22s7-6.2 7-12a7 7 0 0 0-14 0c0 5.8 7 12 7 12z"/><circle cx="12" cy="10" r="2.5"/>',
    play: '<path d="m7 4 13 8-13 8z"/>',
    send: '<path d="m22 2-7 20-4-9-9-4z"/><path d="M22 2 11 13"/>',
    logout: '<path d="M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4M16 17l5-5-5-5M21 12H9"/>',
    mask: '<path d="M3 8c3-2 15-2 18 0 0 6-3 10-6 10-1.5 0-2-2-3-2s-1.5 2-3 2c-3 0-6-4-6-10z"/><path d="M8 11h2M14 11h2"/>',
    car: '<path d="M5 16V11l2-5h10l2 5v5"/><path d="M3 16h18v3H3zM5 11h14"/><circle cx="7.5" cy="19" r="1.5"/><circle cx="16.5" cy="19" r="1.5"/>',
    gem: '<path d="M6 3h12l3 6-9 12L3 9z"/><path d="M3 9h18M9 3l3 18 3-18"/>',
    phone: '<rect x="7" y="2" width="10" height="20" rx="2"/><path d="M11 18h2"/>',
    box: '<path d="M3 7l9-4 9 4v10l-9 4-9-4z"/><path d="M3 7l9 4 9-4M12 11v10"/>',
    store: '<path d="M3 9l2-5h14l2 5"/><path d="M3 9h18v2a3 3 0 0 1-6 0 3 3 0 0 1-6 0 3 3 0 0 1-6 0zM5 13v8h14v-8M10 21v-5h4v5"/>',
    id: '<rect x="3" y="5" width="18" height="14" rx="2"/><circle cx="9" cy="11" r="2"/><path d="M6 16a3 3 0 0 1 6 0M15 10h3M15 13h3"/>',
    radio: '<circle cx="12" cy="12" r="2"/><path d="M16.2 7.8a6 6 0 0 1 0 8.4M7.8 16.2a6 6 0 0 1 0-8.4M19 5a10 10 0 0 1 0 14M5 19A10 10 0 0 1 5 5"/>',
};
const ic = (name) => `<svg class="ic" viewBox="0 0 24 24">${ICONS[name] || ''}</svg>`;
function hydrateIcons(root = document) { $$('i[data-icon]', root).forEach((el) => { el.outerHTML = ic(el.dataset.icon); }); }

const TONES = ['emerald', 'sky', 'violet', 'amber', 'rose', 'orange'];
const tone = (name) => (name === 'mono' ? '--c:var(--text);--c-rgb:var(--text-rgb);' : `--c:var(--${name});--c-rgb:var(--${name}-rgb);`);
const TIER_TONE = ['emerald', 'emerald', 'sky', 'violet', 'amber', 'rose'];
const TIER_ROMAN = ['', 'I', 'II', 'III', 'IV', 'V'];
const HEIST_ICON = { store: 'store', atm: 'cash', car_theft: 'car', ifruit: 'phone', jewelry: 'gem', fleeca: 'bank', national: 'bank', container: 'box' };
const GLYPH = { store: '24/7', atm: 'ATM', car_theft: 'CAR', ifruit: 'iF', jewelry: 'VJ', fleeca: 'FLC', national: 'PSB', container: 'POL' };

const state = {
    data: null, lobby: null, me: null, view: 'contracts', marketTab: 'buy', filter: 'all', search: '',
    location: 'random', currency: {}, qty: {}, avatars: {}, board: null,
};

const itemImg = (name) => state.data && state.data.imagePath ? state.data.imagePath.replace('%s', name) : '';
const imgTag = (name) => { const src = itemImg(name); return src ? `<img src="${esc(src)}" onerror="this.style.visibility='hidden'">` : ''; };
const heistImgUrl = (img) => (/^(https?:|nui:|data:)/i.test(img) ? img : `img/heists/${img}`);
const heistArt = (h) => h.image ? `background-image:url('${esc(heistImgUrl(h.image))}');` : '';

function hashTone(str) { let h = 0; for (const ch of String(str)) h = (h * 31 + ch.charCodeAt(0)) >>> 0; return TONES[h % TONES.length]; }
function initials(alias) {
    const parts = String(alias || '?').replace(/\d+$/, '').split('_').filter(Boolean);
    return ((parts[0] || '?')[0] + (parts[1] ? parts[1][0] : '')).toUpperCase();
}
function avatar({ id, alias, anonymous }, extra = '') {
    if (anonymous) return `<div class="avatar anon ${extra}">${esc(String(alias || 'A')[0].toUpperCase())}</div>`;
    const url = id != null ? state.avatars[String(id)] : null;
    const toneName = hashTone(alias);
    if (url) return `<div class="avatar photo ${extra}" style="${tone(toneName)}"><img src="${esc(url)}" onerror="this.parentNode.classList.remove('photo');this.parentNode.textContent='${esc(initials(alias))}'"></div>`;
    return `<div class="avatar ${extra}" style="${tone(toneName)}">${esc(initials(alias))}</div>`;
}

function setTheme(theme, fromGame) {
    theme = theme === 'light' ? 'light' : 'dark';
    document.documentElement.dataset.theme = theme;
    const btn = $('themeBtn');
    btn.innerHTML = ic(theme === 'dark' ? 'sun' : 'moon');
    try { localStorage.setItem('bsr_theme', theme); } catch (e) {  }
    if (!fromGame) post('setTheme', { theme }); 
}
(() => { let th = 'dark'; try { th = localStorage.getItem('bsr_theme') || 'dark'; } catch (e) {  } setTheme(th, true); })();
$('themeBtn').addEventListener('click', () => setTheme(document.documentElement.dataset.theme === 'dark' ? 'light' : 'dark'));

function openTablet(data) {
    state.data = data;
    state.me = data.me;
    state.lobby = data.lobby || null;
    if (data.locale && I18N[data.locale]) LANG = data.locale;
    applyI18n();
    $('tablet').classList.remove('hidden');
    renderAll();
}

function closeTablet(notify = true) {
    $('tablet').classList.add('hidden');
    closeDrawer(); closeDialog();
    state.avatars = {};
    if (notify) post('close');
}

async function refresh() {
    const d = await post('refresh');
    if (d) setData(d);
}
function setData(d) {
    if (d && typeof d === 'object' && d.profile) { state.data = d; state.lobby = d.lobby || null; renderAll(); }
}

function switchView(v) {
    state.view = v;
    $$('.nav-btn[data-view]').forEach((b) => b.classList.toggle('active', b.dataset.view === v));
    $$('.view').forEach((s) => s.classList.toggle('active', s.id === `view-${v}`));
    if (v === 'leaderboard') loadBoard();
}
$$('.nav-btn[data-view]').forEach((b) => b.addEventListener('click', () => switchView(b.dataset.view)));
$('meChip').addEventListener('click', () => switchView('profile'));
$('closeBtn').addEventListener('click', () => closeTablet());

$$('#marketTabs .seg').forEach((b) => b.addEventListener('click', () => switchMarketTab(b.dataset.tab)));
$('marketSearch').addEventListener('input', (e) => { state.search = e.target.value.trim().toLowerCase(); renderMarket(); });
$$('#contractFilter .seg').forEach((b) => b.addEventListener('click', () => {
    state.filter = b.dataset.filter;
    $$('#contractFilter .seg').forEach((x) => x.classList.toggle('active', x === b));
    renderContracts();
}));

document.addEventListener('keydown', (e) => {
    if (e.key !== 'Escape' || window.Minigames.active() || $('tablet').classList.contains('hidden')) return;
    if (!$('dialog').classList.contains('hidden')) return closeDialog();
    if (!$('drawer').classList.contains('hidden')) return closeDrawer();
    closeTablet();
});
$('drawer').addEventListener('click', (e) => { if (e.target.id === 'drawer') closeDrawer(); });
$('dialog').addEventListener('click', (e) => { if (e.target.id === 'dialog') closeDialog(); });

function closeDrawer() { $('drawer').classList.add('hidden'); }
function closeDialog() { $('dialog').classList.add('hidden'); }

function confirmDialog({ title, body, confirm, toneName = 'sky' }) {
    return new Promise((resolve) => {
        $('dialogCard').innerHTML = `<h3>${esc(title)}</h3><p>${body}</p>
            <div class="actions"><button class="btn ghost" id="dlgNo">${esc(t('cancel'))}</button>
            <button class="btn tone" style="${tone(toneName)}" id="dlgYes">${esc(confirm || t('confirm'))}</button></div>`;
        $('dialog').classList.remove('hidden');
        $('dlgNo').onclick = () => { closeDialog(); resolve(false); };
        $('dlgYes').onclick = () => { closeDialog(); resolve(true); };
    });
}

function renderAll() {
    if (!state.data) return;
    renderTopbar();
    renderContracts();
    renderLobby();
    renderMarket();
    renderProfile();
    if (state.view === 'leaderboard' && state.board) renderBoard(state.board);
}

function xpProgress(p) {
    const span = Math.max(1, p.nextXp - p.levelXp);
    const maxed = p.level >= p.maxLevel;
    return { span, maxed, pct: maxed ? 100 : Math.min(100, ((p.xp - p.levelXp) / span) * 100) };
}

function renderTopbar() {
    const p = state.data.profile;
    $('tbAlias').textContent = p.alias;
    $('tbLevel').textContent = `${t('level').toUpperCase()} ${p.level}`;
    $('tbAvatar').innerHTML = avatar({ id: state.me, alias: p.alias, anonymous: p.anonymous }, 'round');
    $('tbXp').style.width = `${xpProgress(p).pct}%`;
    $('tbGcoin').textContent = fmt(p.gcoin);
    if (state.data && state.data.currency) $('tbGcoin').parentElement.title = state.data.currency;
    $('tbMoney').textContent = `$${fmt(state.data.money)}`;
    $('tbMoney').parentNode.title = t('bank_balance');
    $('lobbyDot').classList.toggle('on', !!state.lobby);
}

function heistStatus(h) {
    const reqOk = h.required.every((r) => r.has);
    if (h.locked) return { key: 'locked', toneName: 'mono', icon: 'lock', text: t('locked_lvl', h.minLevel) };
    if (h.cooldown > 0) return { key: 'cooldown', toneName: 'orange', icon: 'flame', text: t('cooldown', fmtTime(h.cooldown)) };
    if (h.blocked) return { key: 'blocked', toneName: 'rose', icon: 'lock', text: h.blocked };
    if (!h.policeOk) return { key: 'police', toneName: 'rose', icon: 'shield', text: t('no_police') };
    if (!reqOk) return { key: 'tools', toneName: 'amber', icon: 'wrench', text: t('missing_tools') };
    return { key: 'ready', toneName: 'emerald', icon: 'check', text: t('available') };
}

function renderContracts() {
    renderActiveOp();
    const all = state.data.heists;
    const nReady = all.filter((h) => heistStatus(h).key === 'ready').length;
    const nCd = all.filter((h) => !h.locked && h.cooldown > 0).length;
    const nLocked = all.filter((h) => h.locked).length;
    $('contractStats').innerHTML = `<span class="hs" style="${tone('emerald')}"><i></i>${esc(t('stat_ready', nReady))}</span>`
        + (nCd ? `<span class="hs" style="${tone('orange')}"><i></i>${esc(t('stat_cooldown', nCd))}</span>` : '')
        + (nLocked ? `<span class="hs" style="${tone('mono')}"><i></i>${esc(t('stat_locked', nLocked))}</span>` : '');
    let list = state.data.heists;
    if (state.filter === 'ready') list = list.filter((h) => !h.locked && h.cooldown <= 0);
    if (state.filter === 'locked') list = list.filter((h) => h.locked);

    $('contractGrid').innerHTML = list.length ? list.map((h) => {
        const st = heistStatus(h);
        const toneName = TIER_TONE[h.tier] || 'emerald';
        const toolsHave = h.required.filter((r) => r.has).length;
        return `<div class="contract card-base ${h.locked ? 'locked' : ''} st-${st.key}" data-id="${esc(h.id)}" style="${tone(toneName)}">
            <div class="cover ${h.image ? 'has-img' : ''}" style="${heistArt(h)}">
                <span class="tier">${t('tier')} ${TIER_ROMAN[h.tier] || ''}</span>
                <span class="glyph">${GLYPH[h.id] || ''}</span>
                <span class="hicon">${ic(HEIST_ICON[h.id] || 'target')}</span>
                ${h.locked ? `<div class="lock-veil">${ic('lock')}<b>${esc(t('lvl'))} ${h.minLevel}</b></div>` : ''}
            </div>
            <div class="body">
                <h3>${esc(h.label)}</h3>
                <div class="desc">${esc(h.description)}</div>
                <div class="facts">
                    <div class="fact" style="${tone('violet')}" title="${esc(t('min_level'))}">${ic('star')}<b>${h.minLevel}+</b></div>
                    <div class="fact" style="${tone('sky')}" title="${esc(t('crew'))}">${ic('users')}<b>${h.minPlayers}-${h.maxPlayers}</b></div>
                    <div class="fact ${h.policeOk ? 'ok' : 'bad'}" style="${tone(h.policeOk ? 'emerald' : 'rose')}" title="${esc(t('police'))}">${ic('shield')}<b>${h.police}+</b></div>
                    <div class="fact ${h.required.length && toolsHave < h.required.length ? 'bad' : 'ok'}" style="${tone(toolsHave < h.required.length ? 'amber' : 'emerald')}" title="${esc(t('tools'))}">${ic('wrench')}<b>${h.required.length ? `${toolsHave}/${h.required.length}` : '—'}</b></div>
                </div>
                <div class="status">
                    <span class="tag" style="${tone(st.toneName)}">${ic(st.icon)}${esc(st.text)}</span>
                    ${h.xp ? `<span class="tag" style="${tone('violet')}">+${fmt(h.xp)} XP</span>` : ''}
                </div>
            </div>
        </div>`;
    }).join('') : `<div class="empty" style="grid-column:1/-1"><div class="empty-ic">${ic('search')}</div><b>${esc(t('nothing_found'))}</b></div>`;
    $$('#contractGrid .contract:not(.locked)').forEach((c) => c.addEventListener('click', () => openDetail(c.dataset.id)));
}

function renderActiveOp() {
    const s = state.data.session;
    const op = $('activeOp');
    if (!s) { op.innerHTML = ''; return; }
    let firstOpen = true;
    const items = s.steps.map((st) => {
        let cls = st.done ? 'done' : '';
        if (!st.done && st.available && firstOpen) { cls = 'now'; firstOpen = false; }
        return `<li class="${cls}">${esc(st.label)}${st.optional ? ` <span class="muted">(${esc(t('optional'))})</span>` : ''}</li>`;
    }).join('');
    const elapsed = Math.floor(Date.now() / 1000) - s.startedAt;
    op.innerHTML = `<div class="active-op">
        <div class="op-icon">${ic('radio')}</div>
        <div>
            <div class="label" style="color:var(--rose);margin:0">${esc(t('active_op'))}</div>
            <h3>${esc(s.label)}</h3>
            <div class="op-meta">
                <span class="tag" style="${tone('sky')}">${ic('pin')}${esc(s.location)}</span>
                ${s.phase === 'escape' ? `<span class="tag" style="${tone('amber')}">${ic('alert')}${esc(t('escape'))}</span>` : `<span class="tag" style="${tone('emerald')}">${esc(t('in_progress'))}</span>`}
                <span class="tag" style="${tone('orange')}">${ic('clock')}${esc(t('left', fmtTime(s.timeLimit - elapsed)))}</span>
            </div>
            <ul class="objectives">${items}</ul>
        </div>
        ${s.leader === state.me ? `<div class="stack" style="gap:6px">
            ${s.canFinish ? `<button class="btn tone small" style="${tone('emerald')}" id="finishBtn">${ic('check')}${esc(t('finish'))}</button>` : ''}
            <button class="btn danger small" id="abortBtn">${esc(t('abort'))}</button></div>` : '<span></span>'}
    </div>`;
    const ab = $('abortBtn');
    if (ab) ab.onclick = async () => { const r = await post('abortHeist'); if (r && r.ok) refresh(); };
    const fb = $('finishBtn');
    if (fb) fb.onclick = () => askFinish();
}

async function askFinish() {
    const ok = await confirmDialog({ title: t('finish_title'), body: esc(t('finish_body')), confirm: t('finish'), toneName: 'emerald' });
    if (!ok) return;
    const r = await post('finishHeist');
    if (r && r.ok) refresh();
}

function openDetail(id) {
    const h = state.data.heists.find((x) => x.id === id);
    if (!h) return;
    const toneName = TIER_TONE[h.tier] || 'emerald';
    const inLobby = !!state.lobby, onHeist = !!state.data.session;
    const st = heistStatus(h);
    const free = h.locations.filter((l) => l.cooldown <= 0 && !l.busy);
    const hasLocs = h.locations.length > 0;
    const showRandom = h.locations.length > 1;
    const randomOk = showRandom && free.length > 0;
    state.location = !hasLocs ? 'random' : randomOk ? 'random' : (free[0] ? free[0].key : null);
    const noFree = hasLocs && !state.location;
    const locs = hasLocs ? `<div><div class="label">${esc(t('location'))}</div><div class="choices" id="locSelect">
            ${showRandom ? `<button class="choice ${state.location === 'random' ? 'active' : ''}" data-loc="random" ${randomOk ? '' : 'disabled'}>${esc(t('random'))}</button>` : ''}
            ${h.locations.map((l) => `<button class="choice ${state.location === l.key ? 'active' : ''}" data-loc="${esc(l.key)}" ${l.cooldown > 0 || l.busy ? 'disabled' : ''}>${esc(l.label)}${l.busy ? ` · ${esc(t('loc_busy'))}` : l.cooldown > 0 ? ` · ${fmtTime(l.cooldown)}` : ''}</button>`).join('')}
        </div>${noFree ? `<p class="hint">${ic('clock')}${esc(t('no_free_location'))}</p>` : ''}</div>` : '';

    $('drawerCard').innerHTML = `
        <div class="cover ${h.image ? 'has-img' : ''}" style="${tone(toneName)}${heistArt(h)}">
            <span class="tier">${t('tier')} ${TIER_ROMAN[h.tier] || ''}</span>
            <button class="icon-btn" id="dClose">${ic('x')}</button>
            <span class="glyph">${GLYPH[h.id] || ''}</span>
        </div>
        <div class="inner">
            <div>
                <h2>${esc(h.label)}</h2>
                <p class="muted" style="line-height:1.55;margin-top:4px">${esc(h.description)}</p>
                <div style="margin-top:10px"><span class="tag" style="${tone(st.toneName)}">${ic(st.icon)}${esc(st.text)}</span></div>
            </div>
            <div class="stats dstats">
                <div class="dstat" style="${tone('violet')}"><i>${ic('star')}</i><div><span>${esc(t('min_level'))}</span><b>${esc(t('lvl'))} ${h.minLevel}</b></div></div>
                <div class="dstat" style="${tone('sky')}"><i>${ic('users')}</i><div><span>${esc(t('crew'))}</span><b>${h.minPlayers}-${h.maxPlayers} <small>${esc(t('u_players'))}</small></b></div></div>
                <div class="dstat ${h.policeOk ? '' : 'bad'}" style="${tone(h.policeOk ? 'emerald' : 'rose')}"><i>${ic('shield')}</i><div><span>${esc(t('police'))}</span><b>${h.police}+ <small>${esc(t('u_officers'))}</small></b></div></div>
                <div class="dstat" style="${tone('amber')}"><i>${ic('trophy')}</i><div><span>${esc(t('reward_xp'))}</span><b>+${fmt(h.xp)} <small>XP</small></b></div></div>
            </div>
            <div><div class="label">${esc(t('required_tools'))}</div><div class="req-list">
                ${h.required.length ? h.required.map((r) => `<div class="req ${r.has ? 'has' : 'missing'}"><span class="thumb">${imgTag(r.name)}</span>${esc(r.label)}${ic(r.has ? 'check' : 'x')}</div>`).join('') : `<span class="muted">${esc(t('no_tools_needed'))}</span>`}
            </div></div>
            ${(h.optional || []).length ? `<div><div class="label">${esc(t('optional_tools'))}</div><div class="req-list">
                ${h.optional.map((r) => `<div class="req ${r.has ? 'has' : ''}"><span class="thumb">${imgTag(r.name)}</span>${esc(r.label)}${r.has ? ic('check') : ''}</div>`).join('')}
            </div></div>` : ''}
            ${locs}
        </div>
        <div class="foot">
            <button class="btn ghost" id="dCancel">${esc(t('cancel'))}</button>
            <button class="btn" id="dCreate" ${inLobby || onHeist || noFree || h.blocked ? 'disabled' : ''}>${ic('users')}${esc(inLobby ? t('already_lobby') : onHeist ? t('on_heist') : h.blocked ? t('status_blocked') : noFree ? t('no_free_location') : t('create_lobby'))}</button>
        </div>`;
    $('drawer').classList.remove('hidden');
    $('dClose').onclick = closeDrawer;
    $('dCancel').onclick = closeDrawer;
    $$('#locSelect .choice').forEach((o) => o.addEventListener('click', () => {
        if (o.disabled) return;
        state.location = o.dataset.loc;
        $$('#locSelect .choice').forEach((x) => x.classList.toggle('active', x === o));
    }));
    $('dCreate').onclick = async () => {
        $('dCreate').disabled = true;
        const r = await post('createLobby', { heist: h.id, location: state.location });
        if (r && r.ok) {
            state.lobby = r.data;
            closeDrawer();
            renderTopbar(); renderLobby(); switchView('lobby');
        } else $('dCreate').disabled = false;
    };
}

function renderLobby() {
    const l = state.lobby;
    const el = $('lobbyBody');
    if (!l && state.data && state.data.session) return renderSessionCrew(el, state.data.session);
    if (!l) {
        el.innerHTML = `<div class="empty panel"><div class="empty-ic">${ic('users')}</div><b>${esc(t('no_lobby'))}</b>${esc(t('no_lobby_sub'))}
            <button class="btn" id="goContracts" style="margin-top:6px">${ic('target')}${esc(t('browse'))}</button></div>`;
        $('goContracts').onclick = () => switchView('contracts');
        return;
    }
    const leader = l.leader === state.me;
    const me = l.members.find((m) => m.id === state.me);
    const allReady = l.members.every((m) => m.ready || m.leader);
    const enough = l.members.length >= l.minPlayers;
    const slots = Math.max(0, l.maxPlayers - l.members.length);
    const check = (ok, label, value) => `<li style="${tone(ok ? 'emerald' : 'amber')}"><span class="ck">${ic(ok ? 'check' : 'clock')}</span>${esc(label)}<small>${value}</small></li>`;

    el.innerHTML = `<div class="lobby">
        <div class="panel">
            <div class="panel-title"><span>${esc(l.heistLabel)} <span class="muted" style="font-family:var(--font);font-weight:500;font-size:.8em">· ${esc(l.locationLabel)}</span></span>
                <span class="tag" style="${tone('sky')}">${ic('users')}${l.members.length}/${l.maxPlayers}</span></div>
            <div class="crew">
                ${l.members.map((m) => `<div class="member">
                    ${avatar(m)}
                    <div class="name"><b>${esc(m.alias)} ${m.leader ? `<span class="tag" style="${tone('amber')}">${ic('star')}${esc(t('leader'))}</span>` : ''}</b>
                        <span>ID ${m.id} · ${esc(t('level'))} ${m.level}</span></div>
                    <span class="tag" style="${tone(m.ready || m.leader ? 'emerald' : 'orange')}">${ic(m.ready || m.leader ? 'check' : 'clock')}${esc(m.ready || m.leader ? t('ready') : t('not_ready'))}</span>
                    ${leader && !m.leader && l.members.length > 1
                        ? `<input class="field" type="number" min="0" max="100" step="1" value="${m.share}" data-share="${m.id}" title="${esc(t('share'))}" style="width:72px;text-align:right"><span>%</span>`
                        : `<span class="tag" style="${tone('sky')}" title="${esc(t('share'))}">${m.share}%</span>`}
                    ${leader && !m.leader ? `<button class="btn ghost small" data-kick="${m.id}">${esc(t('kick'))}</button>` : ''}
                </div>`).join('')}
                ${Array.from({ length: slots }, () => `<div class="member slot">${ic('user')} ${esc(t('open_slot'))}</div>`).join('')}
            </div>
        </div>
        <div class="panel">
            <div class="panel-title">${esc(t('control'))}</div>
            ${leader ? `<div class="label">${esc(t('invite_by_id'))}</div>
                <div class="invite"><input class="field" id="inviteId" type="number" min="1" placeholder="${esc(t('player_id'))}"><button class="btn tone" style="${tone('sky')}" id="inviteBtn">${ic('send')}${esc(t('invite'))}</button></div>
                <p class="hint">${ic('pin')}${esc(t('invite_hint', l.minLevel))}</p>
                <p class="hint">${ic('pin')}${esc(t('share_hint'))}</p><div style="height:16px"></div>` : ''}
            <div class="label">${esc(t('checklist'))}</div>
            <ul class="checklist">
                ${check(enough, t('check_crew'), `${l.members.length}/${l.minPlayers}+`)}
                ${check(allReady, t('check_ready'), `${l.members.filter((m) => m.ready || m.leader).length}/${l.members.length}`)}
            </ul>
            <div class="stack">
                ${!leader ? `<button class="btn lg block ${me && me.ready ? 'ghost' : 'tone'}" style="${tone('emerald')}" id="readyBtn">${ic('check')}${esc(me && me.ready ? t('unready') : t('ready_up'))}</button>` : ''}
                ${leader ? `<button class="btn lg block tone" style="${tone('emerald')}" id="startBtn" ${allReady && enough ? '' : 'disabled'}>${ic('play')}${esc(!enough ? t('need_players', l.minPlayers) : !allReady ? t('waiting') : t('start'))}</button>` : ''}
                <button class="btn ghost block" id="leaveBtn">${ic('logout')}${esc(leader ? t('disband') : t('leave'))}</button>
            </div>
        </div>
    </div>`;

    const inv = $('inviteBtn');
    if (inv) {
        const send = async () => { const id = parseInt($('inviteId').value, 10); if (id > 0) { await post('invite', { id }); $('inviteId').value = ''; } };
        inv.onclick = send;
        $('inviteId').addEventListener('keydown', (e) => { if (e.key === 'Enter') send(); });
    }
    const rb = $('readyBtn'); if (rb) rb.onclick = () => post('setReady', { ready: !(me && me.ready) });
    const sb = $('startBtn'); if (sb) sb.onclick = async () => { sb.disabled = true; const r = await post('startHeist'); if (!r || !r.ok) sb.disabled = false; };
    $('leaveBtn').onclick = async () => { const r = await post('leaveLobby'); if (r && r.ok) { state.lobby = null; renderLobby(); renderTopbar(); } };
    $$('[data-share]', el).forEach((i) => i.addEventListener('change', () => {
        const v = Math.max(0, Math.min(100, parseInt(i.value, 10) || 0));
        post('setShare', { id: Number(i.dataset.share), percent: v });
    }));
    $$('[data-kick]', el).forEach((b) => b.addEventListener('click', () => post('kick', { id: Number(b.dataset.kick) })));
}

function renderSessionCrew(el, s) {
    const crew = s.crew || [];
    const done = s.steps.filter((x) => x.done).length;
    const pct = s.steps.length ? (done / s.steps.length) * 100 : 0;
    const elapsed = Math.floor(Date.now() / 1000) - s.startedAt;
    const leader = s.leader === state.me;
    el.innerHTML = `<div class="lobby">
        <div class="panel">
            <div class="panel-title"><span>${esc(s.label)} <span class="muted" style="font-family:var(--font);font-weight:500;font-size:.8em">· ${esc(s.location)}</span></span>
                <span class="tag" style="${tone('rose')}">${ic('radio')}${esc(t('in_progress'))}</span></div>
            <div class="crew">
                ${crew.map((m) => `<div class="member" ${m.online ? '' : 'style="opacity:.6"'}>
                    ${avatar(m)}
                    <div class="name"><b>${esc(m.alias)} ${m.leader ? `<span class="tag" style="${tone('amber')}">${ic('star')}${esc(t('leader'))}</span>` : ''}</b>
                        <span>${m.online ? `ID ${m.id} · ${esc(t('level'))} ${m.level}` : esc(t('crew_offline', fmtTime(m.rejoinIn || 0)))}</span></div>
                    <span class="tag" style="${tone(m.online ? 'emerald' : 'orange')}">${ic(m.online ? 'check' : 'clock')}${esc(m.online ? t('crew_online') : t('crew_dropped'))}</span>
                </div>`).join('')}
            </div>
        </div>
        <div class="panel">
            <div class="panel-title">${esc(t('active_op'))}</div>
            <div class="lvl-row" style="margin-bottom:14px">
                <div class="meta"><span>${esc(t('objectives_done', `${done}/${s.steps.length}`))}</span><span>${esc(t('left', fmtTime(s.timeLimit - elapsed)))}</span></div>
                <div class="bar"><i style="width:${pct}%"></i></div>
            </div>
            <div class="stack">
                <button class="btn block" id="crewToOp">${ic('target')}${esc(t('nav_contracts'))}</button>
                ${leader && s.canFinish ? `<button class="btn tone block" style="${tone('emerald')}" id="crewFinish">${ic('check')}${esc(t('finish'))}</button>` : ''}
                ${leader ? `<button class="btn danger block" id="crewAbort">${esc(t('abort'))}</button>` : ''}
            </div>
        </div>
    </div>`;
    $('crewToOp').onclick = () => switchView('contracts');
    const ab = $('crewAbort');
    if (ab) ab.onclick = async () => { const r = await post('abortHeist'); if (r && r.ok) refresh(); };
    const cf = $('crewFinish');
    if (cf) cf.onclick = () => askFinish();
}

function qtyControl(key, max) {
    const v = state.qty[key] || 1;
    return `<div class="qty" data-key="${esc(key)}" data-max="${max}"><button data-d="-1">−</button><input value="${v}"><button data-d="1">+</button></div>`;
}
function bindQty(root) {
    $$('.qty', root).forEach((q) => {
        const key = q.dataset.key, max = Number(q.dataset.max) || 1, input = q.querySelector('input');
        const set = (v) => { v = Math.max(1, Math.min(max, Math.floor(Number(v) || 1))); state.qty[key] = v; input.value = v; };
        $$('button', q).forEach((b) => b.addEventListener('click', () => set((state.qty[key] || 1) + Number(b.dataset.d))));
        input.addEventListener('change', () => set(input.value));
    });
}
const matches = (label) => !state.search || String(label).toLowerCase().includes(state.search);

function renderMarket() {
    const grid = $('marketGrid');
    const m = state.data.market || { daily: [], listings: [], myListings: [], sellable: [], tasks: [] };
    const cname = state.data.currency;
    const maxOrder = m.maxPerOrder || 10;
    $('taskCount').textContent = m.tasks.length ? m.tasks.length : '';

    if (state.marketTab === 'buy') {
        const daily = m.daily.filter((x) => matches(x.label));
        const offers = m.listings.filter((x) => matches(x.label));
        grid.innerHTML = `
            <div class="mk-info">${ic('alert')}<span>${esc(t('how_buy'))}</span></div>
            <div class="mk-head"><h3>${ic('clock')} ${esc(t('daily_stock'))}</h3><span class="muted">${esc(t('daily_sub'))}</span></div>
            <div class="grid items">${daily.map((x) => {
                const soldOut = x.remaining <= 0;
                const max = Math.max(1, Math.min(x.remaining, maxOrder));
                return `<div class="item card-base ${x.locked || soldOut ? 'locked' : ''}" style="${tone('amber')}">
                    <div class="top"><div class="img">${imgTag(x.item)}</div>
                        <div style="min-width:0"><h3>${esc(x.label)}</h3><div class="tags">
                            <span class="tag" style="${tone(soldOut ? 'rose' : 'sky')}">${esc(t('today_left', x.remaining, x.daily))}</span>
                            ${x.minLevel > 1 ? `<span class="tag" style="${tone('violet')}">${ic('star')}${x.minLevel}+</span>` : ''}
                            ${x.owned ? `<span class="tag" style="${tone('emerald')}">${esc(t('owned', x.owned))}</span>` : ''}
                        </div></div></div>
                    <div class="mk-prices">
                        <div><span>${esc(t('courier_price'))}</span><b class="price dm">$${fmt(x.high)}</b></div>
                        <div><span>${esc(t('haggle_price'))}</span><b class="price ok">$${fmt(x.low)}</b></div>
                        ${x.gcoin ? `<div><span>${esc(cname)}</span><b class="price gc">${fmt(x.gcoin)}</b></div>` : ''}
                    </div>
                    <div class="row"><span class="muted">${esc(t('per_unit'))}</span>${qtyControl('d_' + x.item, max)}</div>
                    <button class="btn block" data-order-daily="${esc(x.item)}" ${x.locked || soldOut ? 'disabled' : ''}>${
                        x.locked ? ic('lock') + esc(t('lvl_required', x.minLevel)) : soldOut ? esc(t('sold_out')) : ic('bag') + esc(t('order'))}</button>
                </div>`;
            }).join('') || emptyBlock()}</div>
            <div class="mk-head"><h3>${ic('users')} ${esc(t('player_offers'))}</h3><span class="muted">${esc(t('player_offers_sub'))}</span></div>
            <div class="grid items">${offers.map((x) => {
                const max = Math.max(1, Math.min(x.available, maxOrder));
                return `<div class="item card-base" style="${tone('sky')}">
                    <div class="top"><div class="img">${imgTag(x.item)}</div>
                        <div style="min-width:0"><h3>${esc(x.label)}</h3><div class="tags">
                            <span class="tag" style="${tone('violet')}">${ic('user')}${esc(x.seller)}</span>
                            <span class="tag" style="${tone('sky')}">${esc(t('avail_qty', x.available))}</span>
                        </div></div></div>
                    <div class="mk-prices">
                        <div><span>${esc(t('courier_price'))}</span><b class="price dm">$${fmt(x.high)}</b></div>
                        <div><span>${esc(t('haggle_price'))}</span><b class="price ok">$${fmt(x.price)}</b></div>
                    </div>
                    <div class="row"><span class="muted">${esc(t('per_unit'))}</span>${qtyControl('l_' + x.id, max)}</div>
                    <button class="btn block tone" style="${tone('sky')}" data-order-listing="${x.id}">${ic('bag')}${esc(t('order'))}</button>
                </div>`;
            }).join('') || `<div class="empty" style="grid-column:1/-1"><div class="empty-ic">${ic('users')}</div>${esc(t('no_offers'))}</div>`}</div>`;

        $$('[data-order-daily]', grid).forEach((b) => b.addEventListener('click', async () => {
            const item = b.dataset.orderDaily;
            b.disabled = true;
            const r = await post('marketOrder', { kind: 'daily', item, amount: state.qty['d_' + item] || 1 });
            if (r && r.ok) { setData(r.data); switchMarketTab('tasks'); } else b.disabled = false;
        }));
        $$('[data-order-listing]', grid).forEach((b) => b.addEventListener('click', async () => {
            const id = Number(b.dataset.orderListing);
            b.disabled = true;
            const r = await post('marketOrder', { kind: 'listing', id, amount: state.qty['l_' + id] || 1 });
            if (r && r.ok) { setData(r.data); switchMarketTab('tasks'); } else b.disabled = false;
        }));
    } else if (state.marketTab === 'sell') {
        const sell = m.sellable.filter((x) => matches(x.label));
        grid.innerHTML = `
            <div class="mk-info">${ic('alert')}<span>${esc(t('how_sell'))}</span></div>
            <div class="grid items">${sell.map((x) => {
                const key = 'p_' + x.item;
                const price = Math.min(x.max, Math.max(x.min, state.qty[key] || Math.round((x.min + x.max) / 2)));
                return `<div class="item card-base" style="${tone('emerald')}">
                    <div class="top"><div class="img">${imgTag(x.item)}</div>
                        <div style="min-width:0"><h3>${esc(x.label)}</h3><div class="tags">
                            <span class="tag" style="${tone('emerald')}">${esc(t('you_have', x.owned))}</span>
                            <span class="tag" style="${tone('amber')}">$${fmt(x.min)} – $${fmt(x.max)}</span>
                        </div></div></div>
                    <div class="label" style="margin:0">${esc(t('unit_price'))}: <b class="price ok" id="pv_${esc(x.item)}">$${fmt(price)}</b></div>
                    <input class="mk-range" type="range" min="${x.min}" max="${x.max}" step="${Math.max(1, Math.round((x.max - x.min) / 100))}" value="${price}" data-price="${esc(x.item)}">
                    <div class="row"><span class="muted">${esc(t('amount'))}</span>${qtyControl('s_' + x.item, x.owned)}</div>
                    <button class="btn block tone" style="${tone('emerald')}" data-list="${esc(x.item)}">${ic('send')}${esc(t('hand_to_courier'))}</button>
                </div>`;
            }).join('') || `<div class="empty" style="grid-column:1/-1"><div class="empty-ic">${ic('bag')}</div>${esc(t('no_sellable'))}</div>`}</div>
            ${myListingsBlock(m)}`;

        $$('[data-price]', grid).forEach((r) => r.addEventListener('input', () => {
            const key = 'p_' + r.dataset.price;
            state.qty[key] = Number(r.value);
            $('pv_' + r.dataset.price).textContent = `$${fmt(r.value)}`;
        }));
        $$('[data-list]', grid).forEach((b) => b.addEventListener('click', async () => {
            const item = b.dataset.list;
            const range = grid.querySelector(`[data-price="${item}"]`);
            b.disabled = true;
            const r = await post('marketList', { item, amount: state.qty['s_' + item] || 1, price: Number(range.value) });
            if (r && r.ok) { setData(r.data); switchMarketTab('tasks'); } else b.disabled = false;
        }));
    } else {
        grid.innerHTML = `
            <div class="mk-head"><h3>${ic('radio')} ${esc(t('tasks_title'))}</h3></div>
            ${m.tasks.length ? `<div class="stack">${m.tasks.map((x) => `<div class="panel mk-task" style="${tone(x.kind === 'dropoff' ? 'emerald' : 'sky')}">
                <div class="mk-task-ic">${ic(x.kind === 'dropoff' ? 'send' : 'bag')}</div>
                <div class="grow"><b>${esc(x.kind === 'dropoff' ? t('task_dropoff') : t('task_pickup'))}: ${x.amount}x ${esc(x.itemLabel)}</b>
                    <div class="tags"><span class="tag" style="${tone('sky')}">${ic('pin')}${esc(x.place)}</span>
                    <span class="tag" style="${tone('orange')}">${ic('clock')}${esc(t('expires_in', fmtTime(x.expiresIn)))}</span></div></div>
                <button class="btn small" data-gps="${x.id}">${ic('pin')} ${esc(t('gps'))}</button>
                <button class="btn ghost small" data-cancel-task="${x.id}">${esc(t('cancel'))}</button>
            </div>`).join('')}</div>` : `<div class="empty panel"><div class="empty-ic">${ic('radio')}</div>${esc(t('no_tasks'))}</div>`}
            ${myListingsBlock(m)}`;
        $$('[data-gps]', grid).forEach((b) => b.addEventListener('click', () => post('marketWaypoint', { id: Number(b.dataset.gps) })));
        $$('[data-cancel-task]', grid).forEach((b) => b.addEventListener('click', async () => {
            const r = await post('marketCancelTask', { id: Number(b.dataset.cancelTask) });
            if (r && r.ok) setData(r.data);
        }));
    }
    $$('[data-cancel-listing]', grid).forEach((b) => b.addEventListener('click', async () => {
        b.disabled = true;
        const r = await post('marketCancelListing', { id: Number(b.dataset.cancelListing) });
        if (r && r.ok) setData(r.data); else b.disabled = false;
    }));
    bindQty(grid);
}

function myListingsBlock(m) {
    if (!m.myListings.length) return '';
    return `<div class="mk-head"><h3>${ic('cash')} ${esc(t('my_listings'))}</h3><span class="muted">${m.myListings.length}/${m.maxListings || 5}</span></div>
        <div class="stack">${m.myListings.map((x) => `<div class="panel mk-task" style="${tone('amber')}">
            <div class="mk-task-ic">${imgTag(x.item) || ic('bag')}</div>
            <div class="grow"><b>${x.amount}x ${esc(x.label)}</b>
                <div class="tags"><span class="tag" style="${tone('emerald')}">$${fmt(x.price)} ${esc(t('per_unit'))}</span>
                ${x.reserved ? `<span class="tag" style="${tone('orange')}">${esc(t('reserved', x.reserved))}</span>` : ''}</div></div>
            <button class="btn ghost small" data-cancel-listing="${x.id}" ${x.reserved ? 'disabled' : ''}>${esc(t('cancel_listing'))}</button>
        </div>`).join('')}</div>`;
}

function switchMarketTab(tab) {
    state.marketTab = tab;
    $$('#marketTabs .seg').forEach((x) => x.classList.toggle('active', x.dataset.tab === tab));
    renderMarket();
}

const offerState = { offer: null, cfg: null, busy: false };
function closeOffer() {
    $('offer').classList.add('hidden');
    offerState.offer = null;
    post('marketOfferClose');
}
function renderOffer(result) {
    const o = offerState.offer;
    if (!o) return;
    const cname = o.currency || 'Crypto';
    if (result) {
        $('offerCard').innerHTML = `<div class="offer-ic ${result.ok ? 'ok' : 'bad'}">${ic(result.ok ? 'check' : 'x')}</div>
            <h3>${esc(result.title)}</h3><p>${esc(result.text)}</p>
            <div class="actions"><button class="btn" id="offClose">${esc(t('close'))}</button></div>`;
        $('offClose').onclick = closeOffer;
        return;
    }
    $('offerCard').innerHTML = `<div class="offer-ic">${ic('bag')}</div>
        <span class="label" style="margin:0">${esc(t('offer_title'))}</span>
        <h3>${o.amount}x ${esc(o.itemLabel)}</h3>
        <div class="mk-prices big">
            <div><span>${esc(t('offer_asks'))}</span><b class="price dm">$${fmt(o.high)}</b></div>
            <div><span>${esc(t('haggle_price'))}</span><b class="price ok">$${fmt(o.low)}</b></div>
            ${o.gcoin ? `<div><span>${esc(cname)}</span><b class="price gc">${fmt(o.gcoin)}</b></div>` : ''}
        </div>
        <p class="muted">${esc(o.haggled ? t('haggle_used') : t('haggle_hint'))}</p>
        <div class="stack">
            ${!o.haggled && o.low < o.high ? `<button class="btn lg block tone" style="${tone('emerald')}" id="offHaggle">${ic('users')} ${esc(t('haggle'))}</button>` : ''}
            <button class="btn lg block" id="offPay">${ic('cash')} ${esc(t('pay_high', fmt(o.high)))}</button>
            ${o.gcoin ? `<button class="btn block tone" style="${tone('violet')}" id="offGcoin">${ic('coin')} ${esc(t('pay_gcoin', fmt(o.gcoin), cname))}</button>` : ''}
            <button class="btn ghost block" id="offCancel">${esc(t('cancel'))}</button>
        </div>`;
    const pay = async (mode, success) => {
        if (offerState.busy) return;
        offerState.busy = true;
        const r = await post('marketPickup', { id: o.id, mode, success });
        offerState.busy = false;
        if (r && r.ok) {
            const paid = r.data && r.data.gcoin ? `${fmt(r.data.paid)} ${cname}` : `$${fmt(r.data ? r.data.paid : 0)}`;
            const title = mode === 'haggle' ? (success ? t('haggle_ok') : t('haggle_fail')) : t('offer_done');
            renderOffer({ ok: true, title, text: t('paid', paid) });
        } else if (mode === 'haggle') {
            renderOffer({ ok: false, title: t('haggle_fail'), text: t('order_lost') });
        }
    };
    $('offPay').onclick = () => pay('pay');
    if ($('offGcoin')) $('offGcoin').onclick = () => pay('gcoin');
    $('offCancel').onclick = closeOffer;
    if ($('offHaggle')) $('offHaggle').onclick = () => {
        $('offer').classList.add('hidden');
        window.Minigames.start('haggle', offerState.cfg || {}, (success) => {
            $('offer').classList.remove('hidden');
            pay('haggle', success === true);
        });
    };
}
window.addEventListener('message', (e) => {
    const msg = e.data || {};
    if (msg.action !== 'marketOffer') return;
    offerState.offer = msg.offer;
    offerState.cfg = msg.haggle;
    $('offer').classList.remove('hidden');
    renderOffer();
});
document.addEventListener('keydown', (e) => {
    if (e.key !== 'Escape' || $('offer').classList.contains('hidden') || window.Minigames.active()) return;
    closeOffer();
});
const emptyBlock = () => `<div class="empty" style="grid-column:1/-1"><div class="empty-ic">${ic('search')}</div><b>${esc(t('nothing_found'))}</b></div>`;

async function loadBoard() {
    if (!state.board) $('boardBody').innerHTML = `<div class="empty panel"><div class="empty-ic">${ic('radio')}</div>${esc(t('loading'))}</div>`;
    const r = await post('getLeaderboard');
    if (!r || !r.ok) { $('boardBody').innerHTML = `<div class="empty panel"><div class="empty-ic">${ic('alert')}</div>${esc(t('conn_lost'))}</div>`; return; }
    state.board = r.data;
    renderBoard(r.data);
}

function renderBoard(data) {
    const rows = data.rows || [];
    if (!rows.length) { $('boardBody').innerHTML = `<div class="empty panel"><div class="empty-ic">${ic('trophy')}</div>${esc(t('no_records'))}</div>`; return; }
    const meAlias = state.data && state.data.profile.alias;
    const selfId = (x) => (x.alias === meAlias ? state.me : null);
    const top = rows.slice(0, 3);
    const order = top.length === 3 ? [top[1], top[0], top[2]] : top;
    const podium = order.map((x) => `<div class="pod card-base p${x.rank}">
        ${avatar({ id: selfId(x), alias: x.alias, anonymous: x.anonymous }, 'round')}
        <span class="medal">#${x.rank}</span>
        <b>${esc(x.alias)}</b>
        <div class="tags"><span class="tag" style="${tone('violet')}">${esc(t('lvl'))} ${x.level}</span><span class="tag" style="${tone('sky')}">${fmt(x.xp)} XP</span></div>
    </div>`).join('');
    const list = rows.map((x) => `<div class="brow ${x.alias === meAlias ? 'me' : ''}">
        <span class="rank">${String(x.rank).padStart(2, '0')}</span>
        <span class="who">${avatar({ id: selfId(x), alias: x.alias, anonymous: x.anonymous }, 'round')}<b>${esc(x.alias)}</b></span>
        <span class="r" style="color:var(--violet)">${x.level}</span>
        <span class="r">${fmt(x.heists_completed)}</span>
        <span class="r hide-sm">${fmt(x.xp)}</span>
    </div>`).join('');
    $('boardBody').innerHTML = `<div class="podium">${podium}</div>
        <div class="board card-base">
            <div class="brow head"><span>${esc(t('rank'))}</span><span>${esc(t('alias'))}</span><span class="r">${esc(t('lvl'))}</span><span class="r">${esc(t('heists'))}</span><span class="r hide-sm">XP</span></div>
            ${list}
        </div>`;
}

function renderProfile() {
    const p = state.data.profile;
    const xp = xpProgress(p);
    const owned = state.data.tools.filter((x) => x.owned > 0);
    const rate = p.completed + p.failed ? Math.round((p.completed / (p.completed + p.failed)) * 100) : 0;
    const canSwitch = p.canSwitch && !(p.switchIn > 0);
    const modeCard = (anon) => {
        const active = !!p.anonymous === anon;
        return `<button class="mode ${active ? 'active' : ''}" data-mode="${anon ? 'anon' : 'ic'}" style="${tone(anon ? 'violet' : 'sky')}" ${active || !canSwitch ? 'disabled' : ''}>
            <div class="mode-head">
                ${anon ? avatar({ alias: 'A', anonymous: true }) : (p.anonymous ? `<div class="avatar" style="${tone('sky')}">${ic('user')}</div>` : avatar({ id: state.me, alias: p.alias, anonymous: false }))}
                <b>${esc(anon ? t('mode_anon') : t('mode_ic'))}</b>
                <span class="check">${ic('check')}</span>
            </div>
            <p>${esc(anon ? t('mode_anon_desc') : t('mode_ic_desc'))}</p>
        </button>`;
    };

    $('profileBody').innerHTML = `<div class="profile">
        <div class="stack">
            <div class="panel idcard">
                ${avatar({ id: state.me, alias: p.alias, anonymous: p.anonymous })}
                <h2>${esc(p.alias)}</h2>
                <span class="tag" style="${tone(p.anonymous ? 'violet' : 'sky')}">${ic(p.anonymous ? 'mask' : 'id')}${esc(p.anonymous ? t('mode_anon') : t('mode_ic'))}</span>
                <div class="lvl-row">
                    <div class="meta"><span>${esc(t('level'))} <b>${p.level}</b></span><span>${xp.maxed ? esc(t('max')) : `${fmt(p.xp - p.levelXp)} / ${fmt(xp.span)} XP`}</span></div>
                    <div class="bar"><i style="width:${xp.pct}%"></i></div>
                </div>
            </div>
            <div class="panel">
                <div class="panel-title">${esc(t('identity'))}</div>
                <div class="modes">${modeCard(false)}${modeCard(true)}</div>
                ${!p.canSwitch ? `<p class="hint">${ic('lock')}${esc(t('switch_off'))}</p>` : p.switchIn > 0 ? `<p class="hint">${ic('clock')}${esc(t('switch_in', fmtTime(p.switchIn)))}</p>` : ''}
            </div>
        </div>
        <div class="stack">
            <div class="statgrid">
                <div class="stat tone" style="${tone('violet')}"><span>${ic('star')}${esc(t('total_xp'))}</span><b>${fmt(p.xp)}</b></div>
                <div class="stat tone" style="${tone('violet')}"><span>${ic('coin')}${esc(state.data.currency)}</span><b>${fmt(p.gcoin)}</b></div>
                <div class="stat tone" style="${tone('amber')}"><span>${ic('cash')}${esc(t('earned'))}</span><b>$${fmt(p.earned)}</b></div>
                <div class="stat tone" style="${tone('emerald')}"><span>${ic('check')}${esc(t('completed'))}</span><b>${fmt(p.completed)}</b></div>
                <div class="stat tone" style="${tone('rose')}"><span>${ic('x')}${esc(t('failed'))}</span><b>${fmt(p.failed)}</b></div>
                <div class="stat tone" style="${tone('sky')}"><span>${ic('target')}${esc(t('success_rate'))}</span><b>${rate}%</b></div>
            </div>
            <div class="panel">
                <div class="panel-title">${esc(t('toolkit'))}<span class="tag" style="${tone('sky')}">${owned.length}</span></div>
                ${owned.length ? owned.map((x) => {
                    const cur = x.currentDurability || x.durability;
                    const pct = (cur / x.durability) * 100;
                    return `<div class="tool-row"><span class="thumb">${imgTag(x.name)}</span><span class="grow">${esc(x.label)} <span class="muted">×${x.owned}</span></span>
                        ${x.durability > 1 ? `<div class="dura" style="${tone(pct > 50 ? 'emerald' : pct > 20 ? 'amber' : 'rose')}"><i style="width:${pct}%"></i></div><span class="muted num">${cur}/${x.durability}</span>` : `<span class="muted">${esc(t('single'))}</span>`}
                    </div>`;
                }).join('') : `<div class="muted">${esc(t('no_tools'))}</div>`}
            </div>
        </div>
    </div>`;

    $$('#profileBody .mode').forEach((b) => b.addEventListener('click', async () => {
        const toAnon = b.dataset.mode === 'anon';
        const ok = await confirmDialog({
            title: t('switch_title'),
            body: `${esc(toAnon ? t('switch_to_anon') : t('switch_to_ic'))}<br><br><span class="muted">${esc(t('switch_cd', fmtTime((state.data.switchCooldown || 0) * 60) || '—'))}</span>`,
            toneName: toAnon ? 'violet' : 'sky',
        });
        if (!ok) return;
        const r = await post('setProfileMode', { anonymous: toAnon });
        if (r && r.ok) setData(r.data);
    }));
}

function renderHud(s) {
    const hud = $('hud');
    if (!s) { hud.classList.add('hidden'); return; }
    hud.classList.remove('hidden');
    $('hudTitle').textContent = s.label;
    $('hudSub').textContent = (s.location || '').toUpperCase();
    let firstOpen = true;
    const lines = [];
    const open = s.steps.filter((st) => !st.done);
    const doneCount = s.steps.length - open.length;
    if (doneCount) lines.push(`<li class="done">${esc(t('objectives_done', doneCount))}</li>`);
    open.slice(0, 6).forEach((st) => {
        let cls = '';
        if (st.available && firstOpen && !st.optional) { cls = 'now'; firstOpen = false; }
        lines.push(`<li class="${cls}">${esc(st.label)}${st.optional ? ` <span>(${esc(t('optional'))})</span>` : ''}</li>`);
    });
    if (open.length > 6) lines.push(`<li class="more">${esc(t('more', open.length - 6))}</li>`);
    if (s.phase === 'escape') lines.push(`<li class="escape">${esc(s.escapeLabel || t('escape'))}</li>`);
    $('hudSteps').innerHTML = lines.join('');
}

function showResult(r) {
    const el = $('resultToast');
    el.className = r.success ? 'win' : 'lose';
    el.innerHTML = r.success
        ? `<h2>${esc(t('heist_complete'))}</h2><p>${esc(r.label)}</p><div class="rw">
            <span style="background:rgba(251,191,36,.15);color:#fbbf24">$${fmt(r.money)}</span>
            <span style="background:rgba(167,139,250,.15);color:#a78bfa">+${fmt(r.xp)} XP</span>
            <span style="background:rgba(56,189,248,.15);color:#38bdf8">+${fmt(r.gcoin)} ${esc(r.currency)}</span></div>`
        : `<h2>${esc(t('heist_failed'))}</h2><p>${esc(r.label)}${r.reason ? ` · ${esc(r.reason)}` : ''}</p>`;
    clearTimeout(showResult.t);
    showResult.t = setTimeout(() => el.classList.add('hidden'), 7000);
}

window.addEventListener('message', (e) => {
    const m = e.data || {};
    switch (m.action) {
        case 'open': openTablet(m.data); break;
        case 'close': closeTablet(false); break;
        case 'lobby':
            state.lobby = m.lobby || null;
            if (m.me) state.me = m.me;
            if (state.data) { renderTopbar(); renderLobby(); }
            break;
        case 'avatar':
            state.avatars[m.id] = m.url;
            if (state.data && !$('tablet').classList.contains('hidden')) {
                renderTopbar(); renderLobby(); renderProfile();
                if (state.view === 'leaderboard' && state.board) renderBoard(state.board);
            }
            break;
        case 'theme': setTheme(m.theme, true); break;
        case 'hud': renderHud(m.session); break;
        case 'refreshTablet': if (!$('tablet').classList.contains('hidden')) refresh(); break;
        case 'summary':
            showResult(m.result || {});
            if (!$('tablet').classList.contains('hidden')) refresh();
            break;
        case 'minigame':
            window.Minigames.start(m.kind, m.config, (success) => post('minigameResult', { success }));
            break;
    }
});

hydrateIcons();
applyI18n();

(() => {
    const panels = ['tablet', 'admin', 'offer'].map((id) => document.getElementById(id)).filter(Boolean);
    const sync = () => document.body.classList.toggle('ui-busy', panels.some((el) => !el.classList.contains('hidden')));
    const mo = new MutationObserver(sync);
    panels.forEach((el) => mo.observe(el, { attributes: true, attributeFilter: ['class'] }));
    sync();
})();
