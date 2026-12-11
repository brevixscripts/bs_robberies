(() => {
    const $ = (id) => document.getElementById(id);
    const root = $('minigame'), body = $('mgBody'), title = $('mgTitle'), hint = $('mgHint'), bar = $('mgTimer');
    const clock = $('mgClock'), icon = $('mgIcon'), foot = $('mgFoot'), result = $('mgResult'), stamp = $('mgStamp');
    const card = root.querySelector('.mg-card');

    // Texts. To translate, copy the `en` block, rename it to your Config.Locale and translate the values.
    const TXT = {
        en: {
            win: 'ACCESS GRANTED', fail: 'FAILED', abort: 'abort',
            num_title: 'SEQUENCE HACK', num_hint: 'Click 1 → {0} in order', num_next: 'NEXT', num_goal: 'Click the numbers <b>in order</b>. A mistake shuffles the grid.',
            pin_title: 'PIN CRACKER', pin_hint: '{0} digits · {1} attempts', pin_left: '{0} attempts left',
            pin_ok: 'CORRECT SPOT', pin_near: 'WRONG SPOT', pin_none: 'NOT IN THE CODE', pin_clear: 'CLEAR', pin_submit: 'SUBMIT',
            pin_type: 'type', pin_del: 'delete', pin_send: 'submit',
            lp_title: 'LOCKPICK', lp_hint: 'Align every pin with the mark of its color',
            lp_goal: 'Work from the inside out. Turn the active ring until <b>every pin sits on the line of its own color</b>, then lock it.',
            lp_left: '◄ Left', lp_right: 'Right ►', lp_lock: 'Lock', lp_ring: 'RING {0}/{1}', lp_tries: 'TRIES', lp_rotate: 'rotate', lp_set: 'lock',
            dr_title: 'DRILL', dr_hint: 'Break through every pin without overheating',
            dr_goal: 'Hold to drill and break through every pin. <b>Watch the heat</b> – pins heat the bit fast, release to cool it down.',
            dr_heat: 'Heat', dr_depth: 'Depth', dr_pins: 'PINS {0}/{1}', dr_tries: 'BITS', dr_snapped: 'BIT SNAPPED', dr_hold: 'HOLD TO DRILL', dr_drill: 'drill',
            hg_title: 'HAGGLING', hg_hint: 'Stop the needle in the green zone',
            hg_goal: 'Stop the needle inside the green zone. You need <b>{1} of {0}</b> rounds.',
            hg_round: 'ROUND {0}/{1}', hg_hits: 'HITS {0}/{1}', hg_hit: 'He is giving in…', hg_miss: 'Not convinced.', hg_stop: 'NOW!', hg_press: 'stop',
        },
    };
    const lang = () => (typeof LANG === 'undefined' ? 'en' : LANG);
    const t = (k, ...a) => ((TXT[lang()] || TXT.en)[k] ?? TXT.en[k] ?? k).replace(/\{(\d+)\}/g, (_, i) => a[i] ?? '');

    const ICONS = {
        numbers: '<rect x="3" y="3" width="7" height="7" rx="1.5"/><rect x="14" y="3" width="7" height="7" rx="1.5"/><rect x="3" y="14" width="7" height="7" rx="1.5"/><rect x="14" y="14" width="7" height="7" rx="1.5"/>',
        pincracker: '<rect x="4" y="2" width="16" height="20" rx="3"/><path d="M8 7h.01M12 7h.01M16 7h.01M8 11h.01M12 11h.01M16 11h.01M8 15h.01M12 15h.01M16 15h.01M12 19h.01"/>',
        lockpick: '<circle cx="8" cy="15" r="5"/><path d="m11.5 11.5 9-9M17 6l3 3M14.5 8.5l2 2"/>',
        drill: '<path d="M3 9h9l3 3-3 3H3z"/><path d="M15 12h6M18 10l3 2-3 2"/><path d="M6 15v5h4"/>',
        haggle: '<path d="M12 3v18M5 7h14M5 7l-3 7a4 4 0 0 0 6 0zM19 7l-3 7a4 4 0 0 0 6 0z"/>',
    };

    let active = null;

    const shuffle = (a) => { for (let i = a.length - 1; i > 0; i--) { const j = Math.floor(Math.random() * (i + 1)); [a[i], a[j]] = [a[j], a[i]]; } return a; };
    const div = (cls, html) => { const d = document.createElement('div'); if (cls) d.className = cls; if (html != null) d.innerHTML = html; return d; };
    const btn = (label, cls, fn) => { const b = document.createElement('button'); b.className = 'mg-btn ' + (cls || ''); b.textContent = label; if (fn) b.onclick = fn; return b; };
    const lives = (left, max) => `<span class="mg-lives">${Array.from({ length: max }, (_, i) => `<i class="${i < left ? '' : 'off'}"></i>`).join('')}</span>`;
    const keys = (list) => {
        foot.innerHTML = list.concat([[['ESC'], t('abort')]])
            .map(([ks, label]) => `<span>${ks.map((k) => `<kbd>${k}</kbd>`).join('')} ${label}</span>`).join('');
    };
    const flash = () => { card.classList.remove('hit'); void card.offsetWidth; card.classList.add('hit'); setTimeout(() => card.classList.remove('hit'), 380); };

    function timer(seconds, onEnd) {
        const start = performance.now(), dur = seconds * 1000;
        let raf, stopped = false;
        const tick = (now) => {
            if (stopped) return;
            const left = Math.max(0, 1 - (now - start) / dur);
            const secs = (left * dur) / 1000;
            bar.style.transform = `scaleX(${left})`;
            bar.classList.toggle('low', left < 0.25);
            clock.textContent = secs >= 60 ? `${Math.floor(secs / 60)}:${String(Math.floor(secs % 60)).padStart(2, '0')}` : secs.toFixed(1).padStart(4, '0');
            clock.classList.toggle('low', left < 0.25);
            if (left <= 0) return onEnd();
            raf = requestAnimationFrame(tick);
        };
        raf = requestAnimationFrame(tick);
        return () => { stopped = true; cancelAnimationFrame(raf); };
    }

    function open(kind, name, hintText, seconds, done) {
        if (active) active.finish(false, true);
        root.classList.remove('hidden');
        card.classList.remove('fail', 'win', 'hit');
        card.dataset.kind = kind;
        card.style.animation = 'none'; void card.offsetWidth; card.style.animation = '';
        result.className = 'mg-result';
        icon.innerHTML = `<svg viewBox="0 0 24 24">${ICONS[kind] || ''}</svg>`;
        title.textContent = name;
        hint.textContent = hintText;
        body.innerHTML = '';
        foot.innerHTML = '';
        let finished = false;
        const ctx = {
            finish(success, silent) {
                if (finished) return;
                finished = true;
                ctx.stopTimer && ctx.stopTimer();
                document.removeEventListener('keydown', ctx.keyHandler);
                ctx.cleanup && ctx.cleanup();
                card.classList.add(success ? 'win' : 'fail');
                if (!silent) {
                    stamp.textContent = success ? t('win') : t('fail');
                    result.className = 'mg-result show ' + (success ? 'win' : 'fail');
                }
                setTimeout(() => {
                    root.classList.add('hidden');
                    body.innerHTML = '';
                    result.className = 'mg-result';
                    if (active === ctx) active = null;
                    if (!silent) done(success);
                }, silent ? 0 : success ? 750 : 900);
            },
            keyHandler: (e) => {
                if (e.key === 'Escape') { e.preventDefault(); ctx.finish(false); return; }
                ctx.onKey && ctx.onKey(e);
            },
        };
        document.addEventListener('keydown', ctx.keyHandler);
        ctx.stopTimer = timer(seconds, () => ctx.finish(false));
        active = ctx;
        return ctx;
    }

    // -----------------------------------------------------------------
    // Number grid
    // -----------------------------------------------------------------
    function numbers(cfg, done) {
        const size = cfg.gridSize || 4, total = size * size;
        const ctx = open('numbers', t('num_title'), t('num_hint', total), cfg.time || 20, done);
        const progress = div('ng-progress', `<span>${t('num_next')}</span><b>1</b><div class="bar"><i></i></div><span>0/${total}</span>`);
        const grid = div('num-grid');
        grid.style.gridTemplateColumns = `repeat(${size}, 1fr)`;
        body.append(div('mg-goal', t('num_goal')), progress, grid);
        keys([[['MOUSE'], 'click']]);
        let next = 1;

        const update = () => {
            const doneN = next - 1;
            progress.querySelector('b').textContent = Math.min(next, total);
            progress.querySelector('i').style.width = `${(doneN / total) * 100}%`;
            progress.lastElementChild.textContent = `${doneN}/${total}`;
        };
        const build = () => {
            grid.innerHTML = '';
            shuffle([...Array(total).keys()].map((i) => i + 1)).forEach((n) => {
                const b = document.createElement('button');
                b.className = 'num' + (n < next ? ' hit' : '');
                b.textContent = n;
                b.onclick = () => {
                    if (n === next) {
                        b.classList.add('hit');
                        next++;
                        update();
                        if (next > total) ctx.finish(true);
                    } else {
                        b.classList.add('miss');
                        if (cfg.shuffleOnMiss !== false) {
                            next = 1;
                            update();
                            flash();
                            setTimeout(build, 200);
                        } else setTimeout(() => b.classList.remove('miss'), 250);
                    }
                };
                grid.appendChild(b);
            });
        };
        build();
        update();
    }

    // -----------------------------------------------------------------
    // PIN cracker
    // -----------------------------------------------------------------
    function pincracker(cfg, done) {
        const digits = Math.min(cfg.digits || 4, 8);
        const unique = !cfg.allowDuplicates && digits <= 10;
        const attempts = cfg.attempts || 8;
        const ctx = open('pincracker', t('pin_title'), t('pin_hint', digits, attempts), cfg.time || 60, done);

        const code = unique ? shuffle([...Array(10).keys()]).slice(0, digits) : Array.from({ length: digits }, () => Math.floor(Math.random() * 10));
        let guess = [], used = 0;

        const board = div('pin-board');
        const current = div('pin-row pin-current');
        const chips = div('mg-chips');
        const legend = div('pin-legend', `<span><i style="background:#34d399"></i>${t('pin_ok')}</span><span><i style="background:#fbbf24"></i>${t('pin_near')}</span><span><i style="background:#3f3f46"></i>${t('pin_none')}</span>`);
        const pad = div('keypad');
        body.append(board, current, legend, chips, pad);
        keys([[['0-9'], t('pin_type')], [['⌫'], t('pin_del')], [['ENTER'], t('pin_send')]]);

        const keyEls = {};
        const drawCurrent = () => {
            current.innerHTML = `<span class="idx">${String(used + 1).padStart(2, '0')}</span>`;
            for (let i = 0; i < digits; i++) {
                const c = div('pin-cell' + (i < guess.length ? ' filled' : '') + (i === guess.length ? ' cur' : ''));
                if (guess[i] != null) c.textContent = guess[i];
                current.appendChild(c);
            }
            chips.innerHTML = `<span class="mg-chip accent">${t('pin_left', attempts - used)} ${lives(attempts - used, attempts)}</span>`;
            Object.entries(keyEls).forEach(([d, k]) => k.classList.toggle('used', unique && guess.includes(Number(d))));
        };

        const evaluate = (g) => {
            const res = Array(digits).fill('w');
            const left = {};
            code.forEach((d, i) => { if (g[i] === d) res[i] = 'g'; else left[d] = (left[d] || 0) + 1; });
            g.forEach((d, i) => { if (res[i] !== 'g' && left[d] > 0) { res[i] = 'y'; left[d]--; } });
            return res;
        };

        const submit = () => {
            if (guess.length !== digits) return flash();
            const res = evaluate(guess);
            const row = div('pin-row done', `<span class="idx">${String(used + 1).padStart(2, '0')}</span>`);
            guess.forEach((d, i) => { const c = div('pin-cell ' + res[i]); c.textContent = d; row.appendChild(c); });
            board.appendChild(row);
            board.scrollTop = board.scrollHeight;
            used++;
            guess = [];
            if (res.every((r) => r === 'g')) { drawCurrent(); return ctx.finish(true); }
            if (used >= attempts) { drawCurrent(); return ctx.finish(false); }
            drawCurrent();
        };
        const press = (d) => {
            if (guess.length >= digits) return;
            if (unique && guess.includes(d)) return;
            guess.push(d); drawCurrent();
        };
        const del = () => { guess.pop(); drawCurrent(); };

        [1, 2, 3, 4, 5, 6, 7, 8, 9, 0].forEach((d) => {
            const k = document.createElement('button'); k.className = 'key'; k.textContent = d; k.onclick = () => press(d);
            keyEls[d] = k; pad.appendChild(k);
        });
        const kd = document.createElement('button'); kd.className = 'key wide'; kd.textContent = t('pin_clear'); kd.onclick = del;
        const ke = document.createElement('button'); ke.className = 'key wide go'; ke.textContent = t('pin_submit'); ke.onclick = submit;
        pad.append(kd, document.createElement('div'), ke);

        ctx.onKey = (e) => {
            if (/^[0-9]$/.test(e.key)) press(Number(e.key));
            else if (e.key === 'Backspace') del();
            else if (e.key === 'Enter') submit();
        };
        drawCurrent();
    }

    // -----------------------------------------------------------------
    // Lockpick
    // -----------------------------------------------------------------
    const COLORS = ['#34d399', '#fb7185', '#fbbf24', '#38bdf8', '#a78bfa', '#fb923c'];
    const NS = 'http://www.w3.org/2000/svg';
    const el = (tag, attrs) => { const e = document.createElementNS(NS, tag); for (const k in attrs) e.setAttribute(k, attrs[k]); return e; };
    const randInt = (a, b) => a + Math.floor(Math.random() * (b - a + 1));

    function lockpick(cfg, done) {
        let rc = cfg.rings ?? [3, 4];
        if (typeof rc === 'object') rc = randInt(rc.min ?? rc[0] ?? 3, rc.max ?? rc[1] ?? 4);
        const ringsN = Math.max(2, Math.min(Number(rc) || 3, 5));
        const S = cfg.segments || 12;
        const pins = Math.max(1, Math.min(cfg.dotsPerRing || 3, 3, S - 1));
        const maxTries = cfg.attempts || 3;
        let tries = maxTries;
        const ctx = open('lockpick', t('lp_title'), t('lp_hint'), cfg.time || 60, done);

        const rings = [];
        for (let i = 0; i < ringsN; i++) {
            const colors = shuffle([...COLORS]).slice(0, pins);
            const positions = shuffle([...Array(S).keys()]).slice(0, pins);
            const shift = randInt(1, S - 1);
            rings.push({
                pins: positions.map((p, k) => ({ p, c: colors[k] })),
                marks: positions.map((p, k) => ({ p: (p + shift) % S, c: colors[k] })),
                shift, rot: 0, deg: 0, locked: false,
            });
        }
        const solved = (r) => ((r.rot - r.shift) % S + S) % S === 0;
        let cur = 0;

        const wrap = div('lp-wrap');
        const svg = el('svg', { viewBox: '0 0 320 320' });
        const defs = el('defs', {});
        const glow = el('filter', { id: 'lpGlow', x: '-50%', y: '-50%', width: '200%', height: '200%' });
        glow.appendChild(el('feGaussianBlur', { stdDeviation: 2.5 }));
        defs.appendChild(glow);
        svg.appendChild(defs);
        const C = 160, rMin = 50, rMax = 140;
        const gap = ringsN > 1 ? (rMax - rMin) / (ringsN - 1) : 0;
        const at = (radius, p, off = 0) => {
            const a = (p / S) * Math.PI * 2;
            return { x: C + (radius + off) * Math.sin(a), y: C - (radius + off) * Math.cos(a) };
        };

        const view = rings.map((r, i) => {
            const radius = rMin + gap * i;
            const track = el('circle', { cx: C, cy: C, r: radius, fill: 'none', 'stroke-width': 18 });
            const edge = el('circle', { cx: C, cy: C, r: radius, fill: 'none', 'stroke-width': 1.5, 'stroke-dasharray': '2 5' });
            svg.append(track, edge);
            const marks = r.marks.map((m) => {
                const a = at(radius, m.p, -12), b = at(radius, m.p, 12);
                const line = el('line', { x1: a.x, y1: a.y, x2: b.x, y2: b.y, stroke: m.c, 'stroke-width': 4, 'stroke-linecap': 'round' });
                svg.appendChild(line);
                return line;
            });
            const g = el('g', { class: 'lp-ring' });
            for (let k = 0; k < S; k++) {
                const d = at(radius, k);
                g.appendChild(el('circle', { cx: d.x, cy: d.y, r: 1.4, fill: '#4a4a52' }));
            }
            r.pins.forEach((pin) => {
                const d = at(radius, pin.p);
                g.appendChild(el('circle', { cx: d.x, cy: d.y, r: 9, fill: pin.c, opacity: .35, filter: 'url(#lpGlow)' }));
                g.appendChild(el('circle', { cx: d.x, cy: d.y, r: 6.5, fill: pin.c, stroke: '#0b0b0d', 'stroke-width': 2 }));
            });
            svg.appendChild(g);
            return { track, edge, marks, g };
        });

        const center = div('lp-key');
        wrap.append(svg, center);
        wrap.addEventListener('wheel', (e) => { e.preventDefault(); rotate(e.deltaY > 0 ? 1 : -1); }, { passive: false });

        const chips = div('mg-chips');
        const controls = div('lp-controls');

        function rotate(dir) {
            const r = rings[cur];
            if (!r || r.locked) return;
            r.rot = (r.rot + dir + S) % S;
            r.deg += dir * (360 / S);
            paint();
        }
        function lockRing() {
            const r = rings[cur];
            if (!r) return;
            if (solved(r)) {
                r.locked = true;
                cur++;
                paint();
                if (cur >= ringsN) return ctx.finish(true);
                return;
            }
            tries--;
            flash();
            if (tries <= 0) return ctx.finish(false);
            paint();
        }
        controls.append(btn(t('lp_left'), 'ghost', () => rotate(-1)), btn(t('lp_lock'), '', lockRing), btn(t('lp_right'), 'ghost', () => rotate(1)));
        body.append(div('mg-goal', t('lp_goal')), wrap, chips, controls);
        keys([[['A', 'D'], t('lp_rotate')], [['ENTER'], t('lp_set')]]);

        function paint() {
            rings.forEach((r, i) => {
                const v = view[i];
                const isActive = i === cur, future = i > cur;
                v.g.style.transform = `rotate(${r.deg}deg)`;
                v.g.style.opacity = future ? .3 : 1;
                v.marks.forEach((m) => { m.style.opacity = future ? .25 : r.locked ? .5 : 1; });
                v.track.setAttribute('stroke', r.locked ? '#34d399' : isActive ? '#34d399' : '#1d1d23');
                v.track.setAttribute('stroke-opacity', r.locked ? .22 : isActive ? .1 : 1);
                v.edge.setAttribute('stroke', isActive ? '#34d399' : '#2a2a31');
                v.edge.setAttribute('stroke-opacity', isActive ? .7 : .6);
            });
            chips.innerHTML = `<span class="mg-chip accent">${t('lp_ring', Math.min(cur + 1, ringsN), ringsN)}</span>`
                + `<span class="mg-chip">${t('lp_tries')} ${lives(tries, maxTries)}</span>`;
            center.textContent = `${Math.min(cur + 1, ringsN)}/${ringsN}`;
        }

        ctx.onKey = (e) => {
            const k = e.key.toLowerCase();
            if (k === 'a' || k === 'arrowleft') rotate(-1);
            else if (k === 'd' || k === 'arrowright') rotate(1);
            else if (k === 'enter' || k === ' ') { e.preventDefault(); lockRing(); }
        };
        paint();
    }

    // -----------------------------------------------------------------
    // Drill
    // -----------------------------------------------------------------
    function drill(cfg, done) {
        const pinsN = Math.max(1, Math.min(cfg.pins || 4, 7));
        const depthSeconds = cfg.depthSeconds || 10;
        const pinSeconds = cfg.pinSeconds || 1.6;
        const heatRate = cfg.heatRate || 14;
        const pinHeatRate = cfg.pinHeatRate || 42;
        const coolRate = cfg.coolRate || 32;
        const maxTries = cfg.attempts || 2;
        let tries = maxTries;
        const ctx = open('drill', t('dr_title'), t('dr_hint'), cfg.time || 60, done);

        const pins = [];
        for (let i = 0; i < pinsN; i++) {
            const base = 15 + (75 / pinsN) * (i + .5);
            pins.push({ at: Math.min(92, Math.max(10, base + (Math.random() - .5) * (55 / pinsN))), left: pinSeconds, broken: false });
        }
        pins.sort((a, b) => a.at - b.at);

        let depth = 0, heat = 0, drilling = false, cooldownUntil = 0, lastT = performance.now(), raf = null;

        const stage = div('dr-stage');
        const W = 440, H = 150, X0 = 92, X1 = 425;
        const svg = el('svg', { viewBox: `0 0 ${W} ${H}` });
        const defs = el('defs', {});
        const metal = el('linearGradient', { id: 'drMetal', x1: 0, y1: 0, x2: 0, y2: 1 });
        metal.append(el('stop', { offset: '0', 'stop-color': '#2a2a31' }), el('stop', { offset: '.5', 'stop-color': '#1a1a1f' }), el('stop', { offset: '1', 'stop-color': '#232329' }));
        const steel = el('linearGradient', { id: 'drSteel', x1: 0, y1: 0, x2: 0, y2: 1 });
        steel.append(el('stop', { offset: '0', 'stop-color': '#f4f4f5' }), el('stop', { offset: '1', 'stop-color': '#9f9fa8' }));
        defs.append(metal, steel);
        svg.appendChild(defs);
        svg.appendChild(el('rect', { x: X0, y: 35, width: X1 - X0, height: 80, rx: 10, fill: 'url(#drMetal)', stroke: 'rgba(255,255,255,.1)' }));
        for (let x = X0 + 14; x < X1; x += 22) svg.appendChild(el('circle', { cx: x, cy: 44, r: 1.5, fill: '#3a3a42' }));
        for (let x = X0 + 14; x < X1; x += 22) svg.appendChild(el('circle', { cx: x, cy: 106, r: 1.5, fill: '#3a3a42' }));
        svg.appendChild(el('rect', { x: X0, y: 68, width: X1 - X0, height: 14, fill: '#08080a' }));
        const bore = el('rect', { x: X0, y: 68, width: 0, height: 14, fill: '#3f3f46' });
        svg.appendChild(bore);
        const xAt = (p) => X0 + (X1 - X0) * (p / 100);
        const pinEls = pins.map((p) => {
            const g = el('g', {});
            g.appendChild(el('rect', { x: xAt(p.at) - 5, y: 40, width: 10, height: 70, rx: 3, fill: 'url(#drSteel)' }));
            g.appendChild(el('rect', { x: xAt(p.at) - 5, y: 40, width: 10, height: 12, rx: 3, fill: '#fbbf24' }));
            svg.appendChild(g);
            return g;
        });
        const bit = el('g', {});
        bit.appendChild(el('rect', { x: -78, y: 62, width: 58, height: 26, rx: 6, fill: '#fbbf24' }));
        bit.appendChild(el('rect', { x: -74, y: 66, width: 22, height: 18, rx: 3, fill: '#0b0b0d', opacity: .35 }));
        bit.appendChild(el('rect', { x: -20, y: 70, width: 22, height: 10, fill: 'url(#drSteel)' }));
        bit.appendChild(el('path', { d: 'M2 70 L13 75 L2 80 Z', fill: '#e4e4e7' }));
        const sparks = el('g', { opacity: 0 });
        for (let i = 0; i < 8; i++) {
            sparks.appendChild(el('line', { x1: 12, y1: 75, x2: 12 + Math.cos(i * .8) * 16, y2: 75 + Math.sin(i * 1.7) * 16, stroke: i % 2 ? '#fbbf24' : '#fb923c', 'stroke-width': 2, 'stroke-linecap': 'round' }));
        }
        bit.appendChild(sparks);
        svg.appendChild(bit);
        stage.appendChild(svg);

        const meters = div('dr-meters', `
            <div class="dr-meter"><span>${t('dr_heat')}</span><div class="dr-bar"><i></i><em></em></div><output>0%</output></div>
            <div class="dr-meter"><span>${t('dr_depth')}</span><div class="dr-bar depth"><i></i></div><output>0%</output></div>`);
        const chips = div('mg-chips');
        const holdBtn = btn(t('dr_hold'), 'block');
        body.append(div('mg-goal', t('dr_goal')), stage, meters, chips, holdBtn);
        keys([[['SPACE'], t('dr_drill')], [['MOUSE'], t('dr_drill')]]);
        const [heatEl, depthEl] = meters.querySelectorAll('.dr-bar i');
        const [heatOut, depthOut] = meters.querySelectorAll('output');

        const press = (on) => { drilling = on; holdBtn.classList.toggle('on', on); };
        holdBtn.addEventListener('mousedown', (e) => { e.preventDefault(); press(true); });
        stage.addEventListener('mousedown', (e) => { e.preventDefault(); press(true); });
        const up = () => press(false);
        const keyUp = (e) => { if (e.key === ' ' || e.code === 'Space') press(false); };
        document.addEventListener('mouseup', up);
        document.addEventListener('keyup', keyUp);
        ctx.onKey = (e) => { if (e.key === ' ' || e.code === 'Space') { e.preventDefault(); press(true); } };
        ctx.cleanup = () => {
            document.removeEventListener('mouseup', up);
            document.removeEventListener('keyup', keyUp);
            if (raf) cancelAnimationFrame(raf);
        };

        const nextPin = () => pins.find((p) => !p.broken);

        const step = (now) => {
            if (!document.body.contains(stage)) return ctx.cleanup();
            const dts = Math.min(.1, (now - lastT) / 1000); lastT = now;
            const on = drilling && now >= cooldownUntil;
            const pin = nextPin();
            const atPin = pin && depth >= pin.at - 0.5;

            if (on) {
                if (atPin) {
                    pin.left -= dts;
                    heat += pinHeatRate * dts;
                    if (pin.left <= 0) pin.broken = true;
                } else {
                    depth = Math.min(100, depth + (100 / depthSeconds) * dts);
                    if (pin && depth > pin.at - 0.5) depth = pin.at - 0.5;
                    heat += heatRate * dts;
                }
            } else {
                heat = Math.max(0, heat - coolRate * dts);
            }

            if (heat >= 100) {
                tries--;
                heat = 55;
                cooldownUntil = now + 900;
                flash();
                if (tries <= 0) return ctx.finish(false);
            }
            if (depth >= 100 && !nextPin()) { paint(now, false); return ctx.finish(true); }

            paint(now, on);
            raf = requestAnimationFrame(step);
        };

        function paint(now, on) {
            const tipX = xAt(depth);
            const shake = on ? (Math.random() - .5) * (heat > 70 ? 3 : 1.5) : 0;
            bit.setAttribute('transform', `translate(${tipX - 13}, ${shake})`);
            bore.setAttribute('width', Math.max(0, tipX - X0));
            sparks.setAttribute('opacity', on ? (0.5 + Math.random() * .5) : 0);
            pins.forEach((p, i) => { pinEls[i].style.opacity = p.broken ? .12 : 1; });
            const hc = heat > 80 ? '#fb7185' : heat > 55 ? '#fbbf24' : '#34d399';
            heatEl.style.width = `${heat}%`; heatEl.style.background = hc; heatEl.style.boxShadow = `0 0 8px ${hc}`;
            depthEl.style.width = `${depth}%`;
            heatOut.textContent = `${Math.round(heat)}%`; heatOut.style.color = hc;
            depthOut.textContent = `${Math.round(depth)}%`;
            const broken = pins.filter((p) => p.broken).length;
            chips.innerHTML = `<span class="mg-chip accent">${t('dr_pins', broken, pinsN)}</span><span class="mg-chip">${t('dr_tries')} ${lives(tries, maxTries)}</span>`
                + (now < cooldownUntil ? `<span class="mg-chip bad">${t('dr_snapped')}</span>` : '');
        }

        paint(performance.now(), false);
        raf = requestAnimationFrame(step);
    }

    // -----------------------------------------------------------------
    // Haggle
    // -----------------------------------------------------------------
    function haggle(cfg, done) {
        const rounds = cfg.rounds || 3, need = cfg.need || 2;
        let zone = cfg.zone || 0.22;
        const speed = cfg.speed || 1.25;
        const ctx = open('haggle', t('hg_title'), t('hg_hint'), cfg.time || 20, done);

        let round = 1, hits = 0, pos = 0, dir = 1, last = performance.now(), zoneStart = 0, raf = null, locked = false;
        const placeZone = () => { zoneStart = 0.1 + Math.random() * (0.8 - zone); };
        placeZone();

        const track = div('hg-bar');
        const zoneEl = div('hg-zone');
        const needle = div('hg-needle');
        track.append(zoneEl, needle);
        const chips = div('mg-chips');
        const msg = div('hg-msg');
        const stopBtn = btn(t('hg_stop'), 'block');
        body.append(div('mg-goal', t('hg_goal', rounds, need)), track, msg, chips, stopBtn);
        keys([[['SPACE'], t('hg_press')], [['MOUSE'], t('hg_press')]]);
        ctx.cleanup = () => { if (raf) cancelAnimationFrame(raf); };

        const paint = () => {
            zoneEl.style.left = `${zoneStart * 100}%`; zoneEl.style.width = `${zone * 100}%`;
            needle.style.left = `${pos * 100}%`;
            chips.innerHTML = `<span class="mg-chip accent">${t('hg_round', Math.min(round, rounds), rounds)}</span>`
                + `<span class="mg-chip ${hits >= need ? 'good' : ''}">${t('hg_hits', hits, need)}</span>`;
        };
        const step = (now) => {
            if (!document.body.contains(track)) return;
            const dt = Math.min(0.05, (now - last) / 1000); last = now;
            if (!locked) {
                pos += dir * speed * dt;
                if (pos >= 1) { pos = 1; dir = -1; } else if (pos <= 0) { pos = 0; dir = 1; }
            }
            paint();
            raf = requestAnimationFrame(step);
        };
        const press = () => {
            if (locked) return;
            locked = true;
            const ok = pos >= zoneStart && pos <= zoneStart + zone;
            if (ok) hits++; else flash();
            msg.textContent = ok ? t('hg_hit') : t('hg_miss');
            msg.className = 'hg-msg ' + (ok ? 'good' : 'bad');
            paint();
            setTimeout(() => {
                const remaining = rounds - round;
                if (hits >= need) return ctx.finish(true);
                if (hits + remaining < need) return ctx.finish(false);
                round++;
                zone = Math.max(0.08, zone * 0.75);
                placeZone();
                msg.textContent = ''; msg.className = 'hg-msg';
                locked = false;
            }, 650);
        };
        stopBtn.addEventListener('mousedown', (e) => { e.preventDefault(); press(); });
        track.addEventListener('mousedown', (e) => { e.preventDefault(); press(); });
        ctx.onKey = (e) => { if (e.key === ' ' || e.code === 'Space' || e.key === 'Enter') { e.preventDefault(); press(); } };
        paint();
        raf = requestAnimationFrame(step);
    }

    const games = { numbers, pincracker, lockpick, drill, haggle };
    window.Minigames = {
        start(kind, cfg, done) {
            const fn = games[kind];
            if (!fn) return done(false);
            fn(cfg || {}, done);
        },
        active: () => active !== null,
    };
})();
