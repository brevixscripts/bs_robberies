(() => {
    const $ = (id) => document.getElementById(id);
    const root = $('minigame'), body = $('mgBody'), title = $('mgTitle'), hint = $('mgHint'), bar = $('mgTimer');
    const card = root.querySelector('.mg-card');

    let active = null;

    const shuffle = (a) => { for (let i = a.length - 1; i > 0; i--) { const j = Math.floor(Math.random() * (i + 1)); [a[i], a[j]] = [a[j], a[i]]; } return a; };

    function timer(seconds, onEnd) {
        const start = performance.now(), dur = seconds * 1000;
        let raf, stopped = false;
        const tick = (t) => {
            if (stopped) return;
            const left = Math.max(0, 1 - (t - start) / dur);
            bar.style.transform = `scaleX(${left})`;
            bar.classList.toggle('low', left < 0.25);
            if (left <= 0) return onEnd();
            raf = requestAnimationFrame(tick);
        };
        raf = requestAnimationFrame(tick);
        return () => { stopped = true; cancelAnimationFrame(raf); };
    }

    function open(kind, name, hintText, seconds, done) {
        if (active) active.finish(false, true);
        root.classList.remove('hidden');
        card.classList.remove('fail', 'win');
        title.textContent = name;
        hint.textContent = hintText;
        body.innerHTML = '';
        let finished = false;
        const ctx = {
            finish(success, silent) {
                if (finished) return;
                finished = true;
                ctx.stopTimer && ctx.stopTimer();
                document.removeEventListener('keydown', ctx.keyHandler);
                card.classList.add(success ? 'win' : 'fail');
                setTimeout(() => {
                    root.classList.add('hidden');
                    body.innerHTML = '';
                    if (active === ctx) active = null;
                    if (!silent) done(success);
                }, success ? 450 : 650);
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

    function numbers(cfg, done) {
        const size = cfg.gridSize || 4, total = size * size;
        const ctx = open('numbers', 'SEQUENCE HACK', `Click 1 → ${total} in order`, cfg.time || 20, done);
        const grid = document.createElement('div');
        grid.className = 'num-grid';
        grid.style.gridTemplateColumns = `repeat(${size}, 1fr)`;
        body.appendChild(grid);
        let next = 1;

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
                        if (next > total) ctx.finish(true);
                    } else {
                        b.classList.add('miss');
                        if (cfg.shuffleOnMiss !== false) {
                            next = 1;
                            setTimeout(build, 180);
                        } else setTimeout(() => b.classList.remove('miss'), 250);
                    }
                };
                grid.appendChild(b);
            });
        };
        build();
    }

    function pincracker(cfg, done) {
        const digits = Math.min(cfg.digits || 4, 8);
        const unique = !cfg.allowDuplicates && digits <= 10;
        const attempts = cfg.attempts || 8;
        const ctx = open('pincracker', 'PIN CRACKER', `${digits} digits · ${attempts} attempts`, cfg.time || 60, done);

        const pool = [...Array(10).keys()];
        const code = unique ? shuffle(pool).slice(0, digits) : Array.from({ length: digits }, () => Math.floor(Math.random() * 10));
        let guess = [], used = 0;

        const rows = document.createElement('div'); rows.className = 'pin-rows';
        const current = document.createElement('div'); current.className = 'pin-row';
        const legend = document.createElement('div'); legend.className = 'legend';
        legend.innerHTML = '<span><i style="background:#34d399"></i>CORRECT SPOT</span><span><i style="background:#fbbf24"></i>WRONG SPOT</span><span><i style="background:#3f3f46"></i>NOT IN THE CODE</span>';
        const pad = document.createElement('div'); pad.className = 'keypad';
        body.append(rows, current, legend, pad);

        const drawCurrent = () => {
            current.innerHTML = '';
            for (let i = 0; i < digits; i++) {
                const c = document.createElement('div');
                c.className = 'pin-cell' + (i === guess.length ? ' cur' : '');
                c.textContent = guess[i] ?? '';
                current.appendChild(c);
            }
            hint.textContent = `${attempts - used} attempts left`;
        };

        const evaluate = (g) => {
            const res = Array(digits).fill('w');
            const left = {};
            code.forEach((d, i) => { if (g[i] === d) res[i] = 'g'; else left[d] = (left[d] || 0) + 1; });
            g.forEach((d, i) => { if (res[i] !== 'g' && left[d] > 0) { res[i] = 'y'; left[d]--; } });
            return res;
        };

        const submit = () => {
            if (guess.length !== digits) return;
            const res = evaluate(guess);
            const row = document.createElement('div'); row.className = 'pin-row';
            guess.forEach((d, i) => {
                const c = document.createElement('div');
                c.className = 'pin-cell ' + res[i];
                c.textContent = d;
                row.appendChild(c);
            });
            rows.appendChild(row);
            rows.scrollTop = rows.scrollHeight;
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
            const k = document.createElement('button'); k.className = 'key'; k.textContent = d; k.onclick = () => press(d); pad.appendChild(k);
        });
        const kd = document.createElement('button'); kd.className = 'key wide'; kd.textContent = 'CLEAR'; kd.onclick = del;
        const ke = document.createElement('button'); ke.className = 'key wide go'; ke.textContent = 'SUBMIT'; ke.onclick = submit;
        const spacer = document.createElement('div');
        pad.append(kd, spacer, ke);

        ctx.onKey = (e) => {
            if (/^[0-9]$/.test(e.key)) press(Number(e.key));
            else if (e.key === 'Backspace') del();
            else if (e.key === 'Enter') submit();
        };
        drawCurrent();
    }

    const COLORS = ['#34d399', '#fb7185', '#fbbf24', '#38bdf8', '#a78bfa', '#fb923c'];
    const NS = 'http://www.w3.org/2000/svg';
    const el = (tag, attrs) => { const e = document.createElementNS(NS, tag); for (const k in attrs) e.setAttribute(k, attrs[k]); return e; };
    const lang = () => (typeof LANG === 'undefined' ? 'en' : LANG);
    const LP_TXT = {
        en: {
            title: 'LOCKPICK', hint: 'A/D rotate · ENTER lock',
            goal: 'Work from the inside out. Turn the active ring until <b>every pin sits on the line of its own colour</b>, then lock it.',
            left: '◄ Left', right: 'Right ►', lock: 'Lock', ring: 'Ring {0}/{1}', tries: 'Attempts',
        },
    };
    const lt = (k, ...a) => (LP_TXT[lang()] || LP_TXT.en)[k].replace(/\{(\d+)\}/g, (_, i) => a[i]);
    const randInt = (a, b) => a + Math.floor(Math.random() * (b - a + 1));

    function lockpick(cfg, done) {
        let rc = cfg.rings ?? [3, 4];
        if (typeof rc === 'object') rc = randInt(rc.min ?? rc[0] ?? 3, rc.max ?? rc[1] ?? 4);
        const ringsN = Math.max(2, Math.min(Number(rc) || 3, 5));
        const S = cfg.segments || 12;
        const pins = Math.max(1, Math.min(cfg.dotsPerRing || 3, 3, S - 1));
        const maxTries = cfg.attempts || 3;
        let tries = maxTries;
        const ctx = open('lockpick', lt('title'), lt('hint'), cfg.time || 60, done);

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

        const goal = document.createElement('div'); goal.className = 'lp-goal';
        goal.innerHTML = lt('goal');

        const wrap = document.createElement('div'); wrap.className = 'lp-wrap';
        const svg = el('svg', { viewBox: '0 0 320 320' });
        const C = 160, rMin = 48, rMax = 138;
        const gap = ringsN > 1 ? (rMax - rMin) / (ringsN - 1) : 0;
        const at = (radius, p, off = 0) => {
            const a = (p / S) * Math.PI * 2;
            return { x: C + (radius + off) * Math.sin(a), y: C - (radius + off) * Math.cos(a) };
        };

        const view = rings.map((r, i) => {
            const radius = rMin + gap * i;
            const track = el('circle', { cx: C, cy: C, r: radius, fill: 'none', 'stroke-width': 16 });
            svg.appendChild(track);
            const marks = r.marks.map((m) => {
                const a = at(radius, m.p, -11), b = at(radius, m.p, 11);
                const line = el('line', { x1: a.x, y1: a.y, x2: b.x, y2: b.y, stroke: m.c, 'stroke-width': 4, 'stroke-linecap': 'round' });
                svg.appendChild(line);
                return line;
            });
            const g = el('g', { class: 'lp-ring' });
            for (let k = 0; k < S; k++) {
                const d = at(radius, k);
                g.appendChild(el('circle', { cx: d.x, cy: d.y, r: 1.5, fill: '#52525b' }));
            }
            r.pins.forEach((pin) => {
                const d = at(radius, pin.p);
                g.appendChild(el('circle', { cx: d.x, cy: d.y, r: 6.5, fill: pin.c, stroke: '#0b0b0d', 'stroke-width': 2 }));
            });
            svg.appendChild(g);
            return { track, marks, g };
        });

        const center = document.createElement('div'); center.className = 'lp-key';
        wrap.append(svg, center);
        wrap.addEventListener('wheel', (e) => { e.preventDefault(); rotate(e.deltaY > 0 ? 1 : -1); }, { passive: false });

        const status = document.createElement('div'); status.className = 'lp-status';
        const controls = document.createElement('div'); controls.className = 'lp-controls';
        const mk = (label, cls, fn) => { const b = document.createElement('button'); b.className = 'btn ' + cls; b.textContent = label; b.onclick = fn; return b; };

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
                if (cur >= ringsN) { paint(); return ctx.finish(true); }
                paint();
                return;
            }
            tries--;
            card.classList.remove('fail'); void card.offsetWidth; card.classList.add('fail');
            setTimeout(() => card.classList.remove('fail'), 420);
            if (tries <= 0) return ctx.finish(false);
            paint();
        }
        controls.append(mk(lt('left'), 'ghost', () => rotate(-1)), mk(lt('lock'), '', lockRing), mk(lt('right'), 'ghost', () => rotate(1)));
        body.append(goal, wrap, status, controls);

        function paint() {
            rings.forEach((r, i) => {
                const v = view[i];
                const active = i === cur, future = i > cur;
                v.g.style.transform = `rotate(${r.deg}deg)`;
                v.g.style.opacity = future ? .35 : 1;
                v.marks.forEach((m) => { m.style.opacity = future ? .3 : r.locked ? .55 : 1; });
                v.track.setAttribute('stroke', r.locked ? '#34d399' : active ? '#ffffff' : '#232329');
                v.track.setAttribute('stroke-opacity', r.locked ? .3 : active ? .14 : 1);
            });
            const pips = `${'●'.repeat(tries)}${'○'.repeat(Math.max(0, maxTries - tries))}`;
            status.innerHTML = `<span class="lp-pill">${lt('ring', Math.min(cur + 1, ringsN), ringsN)}</span>
                <span class="lp-pill">${lt('tries')}: ${pips}</span>`;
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

    const DR_TXT = {
        en: {
            title: 'DRILL', hint: 'Hold SPACE / left mouse: drill · release: cool',
            goal: 'Hold to drill and break through every pin. <b>Watch the heat</b> – pins heat the bit fast, release to cool it down.',
            heat: 'Heat', depth: 'Depth', pins: 'Pin {0}/{1}', tries: 'Drill bits', snapped: 'The bit snapped!', hold: 'HOLD TO DRILL',
        },
    };
    const dt = (k, ...a) => (DR_TXT[lang()] || DR_TXT.en)[k].replace(/\{(\d+)\}/g, (_, i) => a[i]);

    function drill(cfg, done) {
        const pinsN = Math.max(1, Math.min(cfg.pins || 4, 7));
        const depthSeconds = cfg.depthSeconds || 10;
        const pinSeconds = cfg.pinSeconds || 1.6;
        const heatRate = cfg.heatRate || 14;
        const pinHeatRate = cfg.pinHeatRate || 42;
        const coolRate = cfg.coolRate || 32;
        const maxTries = cfg.attempts || 2;
        let tries = maxTries;
        const ctx = open('drill', dt('title'), dt('hint'), cfg.time || 60, done);

        const pins = [];
        for (let i = 0; i < pinsN; i++) {
            const base = 15 + (75 / pinsN) * (i + .5);
            pins.push({ at: Math.min(92, Math.max(10, base + (Math.random() - .5) * (55 / pinsN))), left: pinSeconds, broken: false });
        }
        pins.sort((a, b) => a.at - b.at);

        let depth = 0, heat = 0, drilling = false, cooldownUntil = 0, lastT = performance.now(), raf = null;

        const goal = document.createElement('div'); goal.className = 'lp-goal'; goal.innerHTML = dt('goal');
        const stage = document.createElement('div'); stage.className = 'dr-stage';
        const W = 440, H = 150, X0 = 92, X1 = 425;
        const svg = el('svg', { viewBox: `0 0 ${W} ${H}` });
        svg.appendChild(el('rect', { x: X0, y: 35, width: X1 - X0, height: 80, rx: 10, fill: '#18181c', stroke: 'rgba(255,255,255,.12)' }));
        svg.appendChild(el('rect', { x: X0, y: 68, width: X1 - X0, height: 14, fill: '#0b0b0d' }));
        const bore = el('rect', { x: X0, y: 68, width: 0, height: 14, fill: '#3f3f46' });
        svg.appendChild(bore);
        const xAt = (p) => X0 + (X1 - X0) * (p / 100);
        const pinEls = pins.map((p) => {
            const g = el('g', {});
            g.appendChild(el('rect', { x: xAt(p.at) - 5, y: 40, width: 10, height: 70, rx: 3, fill: '#a1a1aa' }));
            g.appendChild(el('rect', { x: xAt(p.at) - 5, y: 40, width: 10, height: 12, rx: 3, fill: '#fbbf24' }));
            svg.appendChild(g);
            return g;
        });
        const bit = el('g', {});
        bit.appendChild(el('rect', { x: -70, y: 66, width: 52, height: 18, rx: 4, fill: '#fbbf24' }));
        const shaft = el('rect', { x: -20, y: 70, width: 22, height: 10, fill: '#d4d4d8' });
        bit.appendChild(shaft);
        bit.appendChild(el('path', { d: 'M2 70 L12 75 L2 80 Z', fill: '#d4d4d8' }));
        const sparks = el('g', { opacity: 0 });
        for (let i = 0; i < 6; i++) {
            sparks.appendChild(el('line', { x1: 10, y1: 75, x2: 10 + Math.cos(i) * 14, y2: 75 + Math.sin(i * 1.7) * 14, stroke: i % 2 ? '#fbbf24' : '#fb923c', 'stroke-width': 2, 'stroke-linecap': 'round' }));
        }
        bit.appendChild(sparks);
        svg.appendChild(bit);
        stage.appendChild(svg);

        const meters = document.createElement('div'); meters.className = 'dr-meters';
        meters.innerHTML = `
            <div class="dr-meter"><span>${dt('heat')}</span><div class="dr-bar"><i id="drHeat"></i><em></em></div></div>
            <div class="dr-meter"><span>${dt('depth')}</span><div class="dr-bar depth"><i id="drDepth"></i></div></div>`;
        const status = document.createElement('div'); status.className = 'lp-status';
        const holdBtn = document.createElement('button'); holdBtn.className = 'btn dr-hold'; holdBtn.textContent = dt('hold');
        body.append(goal, stage, meters, status, holdBtn);
        const heatEl = meters.querySelector('#drHeat'), depthEl = meters.querySelector('#drDepth');

        const press = (on) => { drilling = on; holdBtn.classList.toggle('on', on); };
        holdBtn.addEventListener('mousedown', (e) => { e.preventDefault(); press(true); });
        stage.addEventListener('mousedown', (e) => { e.preventDefault(); press(true); });
        const up = () => press(false);
        document.addEventListener('mouseup', up);
        ctx.onKey = (e) => { if (e.key === ' ' || e.code === 'Space') { e.preventDefault(); press(true); } };
        const keyUp = (e) => { if (e.key === ' ' || e.code === 'Space') press(false); };
        document.addEventListener('keyup', keyUp);

        const nextPin = () => pins.find((p) => !p.broken);

        const step = (t) => {
            if (!document.body.contains(stage)) {
                document.removeEventListener('mouseup', up);
                document.removeEventListener('keyup', keyUp);
                return;
            }
            const dts = Math.min(.1, (t - lastT) / 1000); lastT = t;
            const active = drilling && t >= cooldownUntil;
            const pin = nextPin();
            const atPin = pin && depth >= pin.at - 0.5;

            if (active) {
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
                cooldownUntil = t + 900;
                card.classList.remove('fail'); void card.offsetWidth; card.classList.add('fail');
                setTimeout(() => card.classList.remove('fail'), 420);
                if (tries <= 0) { cleanupInput(); return ctx.finish(false); }
            }
            if (depth >= 100 && !nextPin()) { cleanupInput(); paint(t, false); return ctx.finish(true); }

            paint(t, active);
            raf = requestAnimationFrame(step);
        };
        function cleanupInput() {
            document.removeEventListener('mouseup', up);
            document.removeEventListener('keyup', keyUp);
            if (raf) cancelAnimationFrame(raf);
        }

        function paint(t, active) {
            const tipX = xAt(depth);
            const shake = active ? (Math.random() - .5) * (heat > 70 ? 3 : 1.5) : 0;
            bit.setAttribute('transform', `translate(${tipX - 12}, ${shake})`);
            shaft.setAttribute('x', -20); shaft.setAttribute('width', 22);
            bore.setAttribute('width', Math.max(0, tipX - X0));
            sparks.setAttribute('opacity', active ? (0.5 + Math.random() * .5) : 0);
            pins.forEach((p, i) => { pinEls[i].style.opacity = p.broken ? .15 : 1; });
            const hc = heat > 80 ? '#fb7185' : heat > 55 ? '#fbbf24' : '#34d399';
            heatEl.style.width = `${heat}%`; heatEl.style.background = hc;
            depthEl.style.width = `${depth}%`;
            const broken = pins.filter((p) => p.broken).length;
            const pips = `${'●'.repeat(tries)}${'○'.repeat(Math.max(0, maxTries - tries))}`;
            status.innerHTML = `<span class="lp-pill">${dt('pins', broken, pinsN)}</span><span class="lp-pill">${dt('tries')}: ${pips}</span>`
                + (t < cooldownUntil ? `<span class="lp-pill bad">${dt('snapped')}</span>` : '');
        }

        paint(performance.now(), false);
        raf = requestAnimationFrame(step);
    }

    function haggle(cfg, done) {
        const rounds = cfg.rounds || 3, need = cfg.need || 2;
        let zone = cfg.zone || 0.22;
        const speed = cfg.speed || 1.25;
        const T = { title: 'HAGGLING', hint: 'SPACE / click: now!', goal: 'Stop the needle inside the green zone. You need <b>{1} of {0}</b> rounds.', round: 'Round {0}/{1}', hits: 'Hits: {0}/{1}', hit: 'He is giving in…', miss: 'Not convinced.', stop: 'NOW!' };
        const f = (s, ...a) => s.replace(/\{(\d+)\}/g, (_, i) => a[i]);
        const ctx = open('haggle', T.title, T.hint, cfg.time || 20, done);

        let round = 1, hits = 0, pos = 0, dir = 1, last = performance.now(), zoneStart = 0, raf = null, locked = false;
        const placeZone = () => { zoneStart = 0.1 + Math.random() * (0.8 - zone); };
        placeZone();

        const goal = document.createElement('div'); goal.className = 'lp-goal'; goal.innerHTML = f(T.goal, rounds, need);
        const bar = document.createElement('div'); bar.className = 'hg-bar';
        const zoneEl = document.createElement('div'); zoneEl.className = 'hg-zone';
        const needle = document.createElement('div'); needle.className = 'hg-needle';
        bar.append(zoneEl, needle);
        const status = document.createElement('div'); status.className = 'lp-status';
        const msg = document.createElement('div'); msg.className = 'hg-msg';
        const btn = document.createElement('button'); btn.className = 'btn dr-hold'; btn.textContent = T.stop;
        body.append(goal, bar, msg, status, btn);

        const paint = () => {
            zoneEl.style.left = `${zoneStart * 100}%`; zoneEl.style.width = `${zone * 100}%`;
            needle.style.left = `${pos * 100}%`;
            status.innerHTML = `<span class="lp-pill">${f(T.round, Math.min(round, rounds), rounds)}</span><span class="lp-pill ${hits >= need ? 'good' : ''}">${f(T.hits, hits, need)}</span>`;
        };
        const step = (t) => {
            if (!document.body.contains(bar)) return;
            const dt = Math.min(0.05, (t - last) / 1000); last = t;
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
            if (ok) hits++;
            msg.textContent = ok ? T.hit : T.miss;
            msg.className = 'hg-msg ' + (ok ? 'good' : 'bad');
            paint();
            setTimeout(() => {
                const remaining = rounds - round;
                if (hits >= need) { cancelAnimationFrame(raf); return ctx.finish(true); }
                if (hits + remaining < need) { cancelAnimationFrame(raf); return ctx.finish(false); }
                round++;
                zone = Math.max(0.08, zone * 0.75);
                placeZone();
                msg.textContent = ''; msg.className = 'hg-msg';
                locked = false;
            }, 650);
        };
        btn.addEventListener('mousedown', (e) => { e.preventDefault(); press(); });
        bar.addEventListener('mousedown', (e) => { e.preventDefault(); press(); });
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
