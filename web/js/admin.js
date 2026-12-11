(() => {
    const A_TXT = {
        en: {
            players: 'Players', cooldowns: 'Cooldowns', sessions: 'Active heists', market: 'Blackmarket',
            online: 'Online', offline: 'Offline', search: 'Search name / identifier (offline too)…', searchBtn: 'Search', results: 'Results',
            pick: 'Pick a player from the list.', none: 'No data.',
            level: 'Level', xp: 'XP', set: 'Set', add: 'Add', gcoin: 'Crypto', stats: 'Stats',
            completed: 'Completed', failed: 'Failed', earned: 'Earned ($)', save: 'Save',
            identity: 'Identity', ic: 'IC name', anon: 'Anonymous', resetSwitch: 'Reset switch cooldown', needOnline: 'Online players only',
            danger: 'Danger zone', resetProfile: 'Reset profile', resetProfileQ: 'Really reset {0}? (XP, level, Crypto, stats)',
            active: 'Active cooldowns', heist: 'Heist', location: 'Location', remaining: 'Remaining', clear: 'Clear', clearHeist: 'Clear whole heist',
            clearAll: 'Clear all cooldowns', clearAllQ: 'Really clear ALL cooldowns?', setCd: 'Set cooldown', minutes: 'Minutes',
            custom: 'Custom key', noCd: 'No active cooldowns.',
            noSessions: 'No heist in progress.', leader: 'Leader', members: 'Members', phase: 'Phase', elapsed: 'Elapsed', steps: 'Steps',
            fail: 'Abort (fail)', complete: 'Complete (with rewards)', failQ: 'Abort this heist?', completeQ: 'Complete this heist? The crew gets the rewards.',
            stock: 'Stock', unlimited: 'Unlimited', tool: 'Item', dailyStock: 'Daily stock', dailyHint: 'refills every day at midnight', perDay: 'Per day', today: 'Left today', reservedCol: 'Reserved', listings: 'Player offers', seller: 'Seller', amountCol: 'Qty', unitPrice: 'Unit price', remove: 'Remove', removeListingQ: 'Remove this offer? The goods go back to the seller (offline: they get the listed value).', addDaily: 'Add / change daily stock', dailyNote: '0 per day removes the item from the daily stock. Prices: config/tools.lua for tools, config/market.lua for the rest.', cancel: 'Cancel', confirm: 'Confirm', saved: 'Saved', refresh: 'Refresh',
        },
    };
    let lang = 'en';
    const at = (k, ...a) => ((A_TXT[lang] || A_TXT.en)[k] || k).replace(/\{(\d+)\}/g, (_, i) => a[i] ?? '');

    const S = { data: null, tab: 'players', selected: null, results: null, query: '', cdHeist: null };
    const TABS = [['players', 'users'], ['cooldowns', 'clock'], ['sessions', 'radio'], ['market', 'bag']];

    async function act(action, data = {}) {
        const r = await post('adminAction', { action, data });
        if (r && r.ok && r.data) {
            S.data = r.data;
            if (r.data.results) S.results = r.data.results;
            refreshSelected();
            render();
        }
        return r && r.ok;
    }
    function refreshSelected() {
        if (!S.selected || !S.data) return;
        const id = S.selected.identifier;
        const fresh = S.data.players.find((p) => p.identifier === id) || (S.results || []).find((p) => p.identifier === id);
        if (fresh) S.selected = fresh;
    }

    function open(data) {
        S.data = data;
        lang = data.locale && A_TXT[data.locale] ? data.locale : 'en';
        $('admin').classList.remove('hidden');
        render();
    }
    function close() {
        $('admin').classList.add('hidden');
        $('admDialog').classList.add('hidden');
        post('adminClose');
    }
    $('admClose').innerHTML = ic('x');
    $('admClose').addEventListener('click', close);
    document.addEventListener('keydown', (e) => {
        if (e.key !== 'Escape' || $('admin').classList.contains('hidden')) return;
        if (!$('admDialog').classList.contains('hidden')) return $('admDialog').classList.add('hidden');
        close();
    });

    function confirmBox(text, toneName = 'rose') {
        return new Promise((resolve) => {
            $('admDialogCard').innerHTML = `<h3>${esc(at('confirm'))}</h3><p>${esc(text)}</p>
                <div class="actions"><button class="btn ghost" id="admNo">${esc(at('cancel'))}</button>
                <button class="btn tone" style="${tone(toneName)}" id="admYes">${esc(at('confirm'))}</button></div>`;
            $('admDialog').classList.remove('hidden');
            $('admNo').onclick = () => { $('admDialog').classList.add('hidden'); resolve(false); };
            $('admYes').onclick = () => { $('admDialog').classList.add('hidden'); resolve(true); };
        });
    }

    function render() {
        if (!S.data) return;
        $('admTabs').innerHTML = TABS.map(([k, icon]) => `<button class="seg ${S.tab === k ? 'active' : ''}" data-tab="${k}">${ic(icon)} ${esc(at(k))}${
            k === 'cooldowns' && S.data.cooldowns.length ? ` <span class="adm-count">${S.data.cooldowns.length}</span>` : ''}${
            k === 'sessions' && S.data.sessions.length ? ` <span class="adm-count live">${S.data.sessions.length}</span>` : ''}</button>`).join('');
        $$('#admTabs .seg').forEach((b) => b.addEventListener('click', () => { S.tab = b.dataset.tab; render(); }));
        const body = $('admBody');
        if (S.tab === 'players') body.innerHTML = playersView();
        else if (S.tab === 'cooldowns') body.innerHTML = cooldownsView();
        else if (S.tab === 'sessions') body.innerHTML = sessionsView();
        else body.innerHTML = marketView();
        bind(body);
    }

    const playerItem = (p) => `<button class="adm-player ${S.selected && S.selected.identifier === p.identifier ? 'active' : ''}" data-pid="${esc(p.identifier)}">
        ${avatar({ alias: p.alias, anonymous: p.anonymous }, 'round')}
        <span class="grow"><b>${esc(p.alias)}</b><small>${p.online ? `#${p.source} · ${esc(p.name || '')}` : esc(at('offline'))}</small></span>
        <span class="tag" style="${tone('violet')}">${esc(at('level'))} ${p.level}</span>
    </button>`;

    function playersView() {
        const list = S.data.players;
        const p = S.selected;
        return `<div class="adm-split">
            <aside class="adm-list panel">
                <div class="invite"><input class="field" id="admSearch" placeholder="${esc(at('search'))}" value="${esc(S.query)}"><button class="btn small" id="admSearchBtn">${ic('search')}</button></div>
                <div class="label" style="margin-top:14px">${esc(at('online'))} · ${list.length}</div>
                <div class="stack-sm">${list.map(playerItem).join('') || `<div class="muted">${esc(at('none'))}</div>`}</div>
                ${S.results ? `<div class="label" style="margin-top:14px">${esc(at('results'))} · ${S.results.length}</div>
                    <div class="stack-sm">${S.results.map(playerItem).join('') || `<div class="muted">${esc(at('none'))}</div>`}</div>` : ''}
            </aside>
            <section class="adm-detail">${p ? playerDetail(p) : `<div class="empty panel"><div class="empty-ic">${ic('user')}</div>${esc(at('pick'))}</div>`}</section>
        </div>`;
    }

    function playerDetail(p) {
        const lvlOpts = S.data.levels.map((xp, i) => `<option value="${i + 1}" ${p.level === i + 1 ? 'selected' : ''}>${i + 1} (${fmt(xp)} XP)</option>`).join('');
        return `<div class="panel adm-profile">
                ${avatar({ alias: p.alias, anonymous: p.anonymous })}
                <div class="grow"><h2>${esc(p.alias)}</h2>
                    <div class="tags"><span class="tag" style="${tone(p.online ? 'emerald' : 'mono')}">${esc(p.online ? `${at('online')} #${p.source}` : at('offline'))}</span>
                    <span class="tag" style="${tone(p.anonymous ? 'violet' : 'sky')}">${esc(p.anonymous ? at('anon') : at('ic'))}</span>
                    ${p.name ? `<span class="tag">${esc(p.name)}</span>` : ''}</div>
                    <small class="muted adm-id">${esc(p.identifier)}</small></div>
            </div>
            <div class="adm-grid">
                <div class="panel">
                    <div class="panel-title">${ic('star')} ${esc(at('level'))} / ${esc(at('xp'))}<span class="tag" style="${tone('violet')}">${esc(at('level'))} ${p.level} · ${fmt(p.xp)} XP</span></div>
                    <div class="label">${esc(at('level'))}</div>
                    <div class="invite"><select class="field" id="aLevel">${lvlOpts}</select><button class="btn small" data-a="setLevel">${esc(at('set'))}</button></div>
                    <div class="label" style="margin-top:12px">${esc(at('xp'))}</div>
                    <div class="invite"><input class="field" id="aXp" type="number" min="0" value="${p.xp}"><button class="btn small" data-a="setXp">${esc(at('set'))}</button></div>
                    <div class="adm-quick">${[-1000, -100, 100, 1000, 5000].map((v) => `<button class="choice" data-addxp="${v}">${v > 0 ? '+' : ''}${fmt(v)}</button>`).join('')}</div>
                </div>
                <div class="panel">
                    <div class="panel-title">${ic('coin')} ${esc(S.data.currency || at('gcoin'))}<span class="tag" style="${tone('violet')}">${fmt(p.gcoin)}</span></div>
                    <div class="label">${esc(at('set'))}</div>
                    <div class="invite"><input class="field" id="aGcoin" type="number" min="0" value="${p.gcoin}"><button class="btn small" data-a="setGcoin">${esc(at('set'))}</button></div>
                    <div class="label" style="margin-top:12px">${esc(at('add'))}</div>
                    <div class="adm-quick">${[-100, -10, 10, 50, 100, 500].map((v) => `<button class="choice" data-addgc="${v}">${v > 0 ? '+' : ''}${v}</button>`).join('')}</div>
                </div>
                <div class="panel">
                    <div class="panel-title">${ic('trophy')} ${esc(at('stats'))}</div>
                    <div class="adm-form3">
                        <label><span class="label">${esc(at('completed'))}</span><input class="field" id="aComp" type="number" min="0" value="${p.completed}"></label>
                        <label><span class="label">${esc(at('failed'))}</span><input class="field" id="aFail" type="number" min="0" value="${p.failed}"></label>
                        <label><span class="label">${esc(at('earned'))}</span><input class="field" id="aEarn" type="number" min="0" value="${p.earned}"></label>
                    </div>
                    <button class="btn small block" style="margin-top:10px" data-a="setStats">${ic('check')} ${esc(at('save'))}</button>
                </div>
                <div class="panel">
                    <div class="panel-title">${ic('id')} ${esc(at('identity'))}</div>
                    <div class="adm-quick">
                        <button class="choice ${!p.anonymous ? 'active' : ''}" data-mode="ic" ${!p.online || !p.anonymous ? 'disabled' : ''}>${esc(at('ic'))}</button>
                        <button class="choice ${p.anonymous ? 'active' : ''}" data-mode="anon" ${!p.online || p.anonymous ? 'disabled' : ''}>${esc(at('anon'))}</button>
                    </div>
                    ${!p.online ? `<p class="hint">${ic('alert')}${esc(at('needOnline'))}</p>` : ''}
                    <button class="btn ghost small block" style="margin-top:10px" data-a="resetSwitch">${ic('clock')} ${esc(at('resetSwitch'))}</button>
                </div>
            </div>
            <div class="panel adm-danger">
                <div class="panel-title" style="margin:0">${ic('alert')} ${esc(at('danger'))}</div>
                <button class="btn danger small" data-a="resetProfile">${esc(at('resetProfile'))}</button>
            </div>`;
    }

    function cooldownsView() {
        const cds = S.data.cooldowns;
        const heists = S.data.heists;
        if (!S.cdHeist && heists.length) S.cdHeist = heists[0].id;
        const h = heists.find((x) => x.id === S.cdHeist) || heists[0];
        const locOpts = h ? (h.locations.length ? h.locations.map((l) => `<option value="${esc(l.key)}">${esc(l.label)}</option>`).join('') : '<option value="default">default</option>') : '';
        return `<div class="adm-split wide">
            <section class="panel">
                <div class="panel-title">${ic('clock')} ${esc(at('active'))}<button class="btn danger small" data-a="cdClearAll">${esc(at('clearAll'))}</button></div>
                ${cds.length ? `<div class="adm-table">
                    <div class="adm-row head"><span>${esc(at('heist'))}</span><span>${esc(at('location'))}</span><span>${esc(at('remaining'))}</span><span></span></div>
                    ${cds.map((c) => `<div class="adm-row">
                        <span><b>${esc(c.label)}</b><small class="muted"> ${esc(c.heist)}</small></span>
                        <span class="mono-sm">${esc(c.location)}</span>
                        <span><span class="tag" style="${tone('orange')}">${ic('clock')}${esc(fmtTime(c.remaining))}</span></span>
                        <span class="r"><button class="btn ghost small" data-cdclear="${esc(c.heist)}" data-loc="${esc(c.location)}">${esc(at('clear'))}</button>
                            <button class="btn ghost small" data-cdheist="${esc(c.heist)}" title="${esc(at('clearHeist'))}">${ic('x')}</button></span>
                    </div>`).join('')}
                </div>` : `<div class="empty"><div class="empty-ic">${ic('check')}</div>${esc(at('noCd'))}</div>`}
            </section>
            <aside class="panel">
                <div class="panel-title">${ic('flame')} ${esc(at('setCd'))}</div>
                <div class="label">${esc(at('heist'))}</div>
                <select class="field block" id="cdHeist">${heists.map((x) => `<option value="${esc(x.id)}" ${x.id === S.cdHeist ? 'selected' : ''}>${esc(x.label)} (${x.cooldown} min)</option>`).join('')}</select>
                <div class="label" style="margin-top:12px">${esc(at('location'))}</div>
                <select class="field block" id="cdLoc">${locOpts}</select>
                <div class="label" style="margin-top:12px">${esc(at('custom'))}</div>
                <input class="field block" id="cdCustom" placeholder="${esc(at('custom'))}">
                <div class="label" style="margin-top:12px">${esc(at('minutes'))}</div>
                <input class="field block" id="cdMin" type="number" min="1" value="${h ? h.cooldown || 15 : 15}">
                <button class="btn block" style="margin-top:14px" data-a="cdSet">${ic('check')} ${esc(at('set'))}</button>
            </aside>
        </div>`;
    }

    function sessionsView() {
        const list = S.data.sessions;
        if (!list.length) return `<div class="empty panel"><div class="empty-ic">${ic('radio')}</div>${esc(at('noSessions'))}</div>`;
        return `<div class="grid cards">${list.map((s) => `<div class="panel adm-session">
            <div class="panel-title"><span>${esc(s.label)} <small class="muted">#${s.id}</small></span><span class="tag" style="${tone(s.phase === 'escape' ? 'amber' : 'rose')}">${esc(s.phase)}</span></div>
            <div class="adm-kv"><span>${esc(at('location'))}</span><b>${esc(s.location)}</b></div>
            <div class="adm-kv"><span>${esc(at('leader'))}</span><b>${esc(s.leader)}</b></div>
            <div class="adm-kv"><span>${esc(at('members'))}</span><b>${s.members.map(esc).join(', ')}</b></div>
            <div class="adm-kv"><span>${esc(at('elapsed'))}</span><b>${esc(fmtTime(s.elapsed))}</b></div>
            <div class="adm-kv"><span>${esc(at('steps'))}</span><b>${s.stepsDone}/${s.stepsTotal}</b></div>
            <div class="lvl-row"><div class="bar"><i style="width:${s.stepsTotal ? (s.stepsDone / s.stepsTotal) * 100 : 0}%"></i></div></div>
            <div class="adm-quick" style="margin-top:12px">
                <button class="btn danger small" data-end="${s.id}">${esc(at('fail'))}</button>
                <button class="btn tone small" style="${tone('emerald')}" data-endok="${s.id}">${esc(at('complete'))}</button>
            </div>
        </div>`).join('')}</div>`;
    }

    function marketView() {
        const mk = S.data.market || { daily: [], listings: [], items: [] };
        return `<div class="adm-split wide">
            <section class="stack">
                <div class="panel">
                    <div class="panel-title">${ic('clock')} ${esc(at('dailyStock'))}<span class="tag" style="${tone('sky')}">${esc(at('dailyHint'))}</span></div>
                    <div class="adm-table">
                        <div class="adm-row head adm-row5"><span>${esc(at('tool'))}</span><span>${esc(at('perDay'))}</span><span>${esc(at('today'))}</span><span>${esc(at('reservedCol'))}</span><span></span></div>
                        ${mk.daily.map((d) => `<div class="adm-row adm-row5">
                            <span><b>${esc(d.label)}</b><small class="muted"> ${esc(d.item)}</small></span>
                            <span><input class="field" type="number" min="0" value="${d.daily}" data-dd="${esc(d.item)}"></span>
                            <span><input class="field" type="number" min="0" value="${d.remaining}" data-dr="${esc(d.item)}"></span>
                            <span>${d.reserved ? `<span class="tag" style="${tone('orange')}">${d.reserved}</span>` : '<span class="muted">-</span>'}</span>
                            <span class="r"><button class="btn small" data-daily="${esc(d.item)}">${esc(at('save'))}</button></span>
                        </div>`).join('') || `<div class="muted">${esc(at('none'))}</div>`}
                    </div>
                </div>
                <div class="panel">
                    <div class="panel-title">${ic('users')} ${esc(at('listings'))}<span class="tag" style="${tone('sky')}">${mk.listings.length}</span></div>
                    ${mk.listings.length ? `<div class="adm-table">
                        <div class="adm-row head adm-row5"><span>${esc(at('tool'))}</span><span>${esc(at('seller'))}</span><span>${esc(at('amountCol'))}</span><span>${esc(at('unitPrice'))}</span><span></span></div>
                        ${mk.listings.map((l) => `<div class="adm-row adm-row5">
                            <span><b>${esc(l.label)}</b><small class="muted"> #${l.id}</small></span>
                            <span>${esc(l.seller)}</span>
                            <span>${l.amount}${l.reserved ? ` <span class="tag" style="${tone('orange')}">${l.reserved}</span>` : ''}</span>
                            <span>$${fmt(l.price)}</span>
                            <span class="r"><button class="btn ghost small" data-rmlisting="${l.id}" ${l.reserved ? 'disabled' : ''}>${esc(at('remove'))}</button></span>
                        </div>`).join('')}
                    </div>` : `<div class="empty"><div class="empty-ic">${ic('bag')}</div>${esc(at('none'))}</div>`}
                </div>
            </section>
            <aside class="panel">
                <div class="panel-title">${ic('bag')} ${esc(at('addDaily'))}</div>
                <div class="label">${esc(at('tool'))}</div>
                <select class="field block" id="adItem">${mk.items.map((i) => `<option value="${esc(i.item)}">${esc(i.label)}</option>`).join('')}</select>
                <div class="label" style="margin-top:12px">${esc(at('perDay'))}</div>
                <input class="field block" id="adDaily" type="number" min="0" value="10">
                <button class="btn block" style="margin-top:14px" id="adAdd">${ic('check')} ${esc(at('save'))}</button>
                <p class="hint">${ic('alert')}${esc(at('dailyNote'))}</p>
            </aside>
        </div>`;
    }

    function bind(root) {
        const sel = () => S.selected && S.selected.identifier;
        const val = (id) => { const e = $(id); return e ? e.value : ''; };

        $$('[data-pid]', root).forEach((b) => b.addEventListener('click', () => {
            const id = b.dataset.pid;
            S.selected = S.data.players.find((p) => p.identifier === id) || (S.results || []).find((p) => p.identifier === id);
            render();
        }));
        const doSearch = () => { S.query = val('admSearch').trim(); act('searchProfiles', { query: S.query }); };
        if ($('admSearchBtn')) {
            $('admSearchBtn').onclick = doSearch;
            $('admSearch').addEventListener('keydown', (e) => { if (e.key === 'Enter') doSearch(); });
        }
        $$('[data-addxp]', root).forEach((b) => b.addEventListener('click', () => act('addXp', { identifier: sel(), amount: Number(b.dataset.addxp) })));
        $$('[data-addgc]', root).forEach((b) => b.addEventListener('click', () => act('addGcoin', { identifier: sel(), amount: Number(b.dataset.addgc) })));
        $$('[data-mode]', root).forEach((b) => b.addEventListener('click', () => act('setMode', { identifier: sel(), anonymous: b.dataset.mode === 'anon' })));

        $$('[data-a]', root).forEach((b) => b.addEventListener('click', async () => {
            const a = b.dataset.a;
            const id = sel();
            switch (a) {
                case 'setLevel': return act(a, { identifier: id, level: Number(val('aLevel')) });
                case 'setXp': return act(a, { identifier: id, xp: Number(val('aXp')) });
                case 'setGcoin': return act(a, { identifier: id, amount: Number(val('aGcoin')) });
                case 'setStats': return act(a, { identifier: id, completed: Number(val('aComp')), failed: Number(val('aFail')), earned: Number(val('aEarn')) });
                case 'resetSwitch': return act(a, { identifier: id });
                case 'resetProfile': if (await confirmBox(at('resetProfileQ', S.selected.alias))) act(a, { identifier: id }); return;
                case 'cdClearAll': if (await confirmBox(at('clearAllQ'))) act(a); return;
                case 'cdSet': {
                    const custom = val('cdCustom').trim();
                    return act(a, { heist: val('cdHeist'), location: custom || val('cdLoc') || 'default', minutes: Number(val('cdMin')) });
                }
            }
        }));

        if ($('cdHeist')) $('cdHeist').addEventListener('change', (e) => { S.cdHeist = e.target.value; render(); });
        $$('[data-cdclear]', root).forEach((b) => b.addEventListener('click', () => act('cdClear', { heist: b.dataset.cdclear, location: b.dataset.loc })));
        $$('[data-cdheist]', root).forEach((b) => b.addEventListener('click', () => act('cdClearHeist', { heist: b.dataset.cdheist })));

        $$('[data-end]', root).forEach((b) => b.addEventListener('click', async () => { if (await confirmBox(at('failQ'))) act('endHeist', { id: Number(b.dataset.end), success: false }); }));
        $$('[data-endok]', root).forEach((b) => b.addEventListener('click', async () => { if (await confirmBox(at('completeQ'), 'emerald')) act('endHeist', { id: Number(b.dataset.endok), success: true }); }));

        $$('[data-daily]', root).forEach((b) => b.addEventListener('click', () => {
            const item = b.dataset.daily;
            const dd = root.querySelector(`[data-dd="${item}"]`), dr = root.querySelector(`[data-dr="${item}"]`);
            act('setDaily', { item, daily: Number(dd && dd.value), remaining: Number(dr && dr.value) });
        }));
        $$('[data-rmlisting]', root).forEach((b) => b.addEventListener('click', async () => {
            if (await confirmBox(at('removeListingQ'))) act('removeListing', { id: Number(b.dataset.rmlisting) });
        }));
        if ($('adAdd')) $('adAdd').onclick = () => act('setDaily', { item: $('adItem').value, daily: Number($('adDaily').value) });
    }

    window.addEventListener('message', (e) => {
        const m = e.data || {};
        if (m.action === 'admin') open(m.data || {});
    });
})();
