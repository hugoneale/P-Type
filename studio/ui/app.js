// P-Type Studio. Draws what `p studio facts` found; it holds no facts of its own.
'use strict';
let F, view = 'map', picked = 'pc', fnKey = null, changeId = null;
const TITLES = {hash: 'Hashing', fib: 'Recursion', sieve: 'Sieve', sha: 'SHA-256', qsort: 'Sorting', matmul: 'Matrix'};
const HUES = ['#FFD23F', '#7FDCFF', '#A86BFF', '#5DFF9B', '#FF7A45', '#4D9BFF', '#FF6BB5'];
const app = document.getElementById('app');
const n = x => Number(x).toLocaleString('en');
function h(tag, a, ...kids) {
  const [name, ...cls] = tag.split('.'), e = document.createElement(name || 'div');
  if (cls.length) e.className = cls.join(' ');
  for (const k in a || {}) {
    if (k.startsWith('on')) e.addEventListener(k.slice(2), a[k]);
    else if (k === 'style') Object.assign(e.style, a[k]);
    else if (a[k] != null && a[k] !== false) e.setAttribute(k, a[k]);
  }
  for (const c of kids.flat(9)) if (c != null && c !== false) e.append(c);
  return e;
}
const S = 'http://www.w3.org/2000/svg';
function s(tag, a, text) { const e = document.createElementNS(S, tag); for (const k in a) e.setAttribute(k, a[k]); if (text != null) e.textContent = text; return e; }
const pub = u => /^https:\/\//.test(u || '') ? u : null;
const latest = () => F.scores.at(-1);
const fnOf = (file, name) => F.functions.find(f => f.file === file && f.name === name);
function go(v, x) { view = v; if (v === 'functions' && x) fnKey = x; if (v === 'changes' && x) changeId = x; location.hash = v + (x ? '/' + encodeURIComponent(x) : ''); draw(); scrollTo(0, 0); }

// ---------------------------------------------------------------- map
function node(id, title, does, small, cls) {
  return h('button.node' + (cls || ''), {'aria-pressed': String(picked === id), onclick: () => { picked = id; draw(); }}, h('b', null, title), h('span', null, does), small && h('small', null, small));
}
function map() {
  const part = id => F.parts.find(p => p.id === id), P = (id, cls) => { const p = part(id); return node(id, p.title, p.does, p.protected ? n(p.lines) + ' lines. Needs you to change' : n(p.lines) + ' lines', cls); };
  const arrow = () => h('.arrow'), pc = F.programs.find(p => p.file === 'selfhost/pc.p');
  const cols = ['#7FDCFF', '#A86BFF', '#5DFF9B', '#FF7A45', '#FFD23F'], big = [...pc.sections].sort((a, b) => b.lines - a.lines).slice(0, 5);
  const fam = h('.card.fam', null, h('h3', null, 'The family'), h('p.q.s', null, F.family.length + ' sister languages'), F.family.map(x => h('button', {onclick: () => { picked = x.id; draw(); }, title: x.purpose}, h('b', {style: {color: x.colour}}, x.id[0], h('i', null, 'P')), x.name.replace(' P-Type', ''))));
  return h('.two', null, h('.scroll', null,
    h('h3.lead', null, 'Reference compiler ', h('span.q', {style: {fontWeight: 400}}, 'in Python')),
    h('.lane', null, fam, arrow(), P('lower'), arrow(), P('verify', '.lock'), arrow(), P('optimise'), arrow(), h('.targets', null, P('x86_64'), P('aarch64'), P('riscv64'))),
    h('.join', null, 'Both compilers must give the same answers'),
    h('h3.lead', null, 'Self-hosted compiler ', h('span.q', {style: {fontWeight: 400}}, 'in P-Type, builds NeOS')),
    h('.lane', null, h('p.q.s', {style: {textAlign: 'right'}}, 'Core P-Type only'), arrow(),
      h('button.node.wide', {'aria-pressed': String(picked === 'pc'), onclick: () => { picked = 'pc'; draw(); }}, h('b', null, 'pc.p'), h('span', null, `${n(pc.functions)} functions, ${n(pc.lines)} lines, ${n(F.seed_bytes)} bytes when compiled`),
        h('.strip', {'aria-hidden': 'true'}, pc.sections.map(x => h('i', {title: x.title + ': ' + x.lines + ' lines', style: {flex: x.lines, background: cols[big.indexOf(x)] || '#3a4674'}}))),
        h('.keys', null, big.map((x, i) => h('span', {style: {display: 'inline', fontSize: '12px'}}, h('i', {style: {background: cols[i]}}), x.title + ' ' + n(x.lines))))),
      arrow(), h('.node', null, h('b', null, 'NeOS'), h('span', null, 'Kernel, drivers, desktop and programs')))), inspector());
}
function against(rec) {
  if (!rec) return h('p.q.s', null, 'No speed record yet. Run: p studio score --save');
  const rows = Object.entries(rec.ms).map(([k, v]) => [k, v.ref / v.C, v.pc / v.C]).sort((a, b) => Math.max(b[1], b[2] || 0) - Math.max(a[1], a[2] || 0)), top = Math.max(...rows.flatMap(r => [r[1], r[2] || 0]));
  const line = (v, c) => h('div', null, h('i', {style: {width: `${v / top * 72}%`, background: c}}), v ? v.toFixed(2) : 'does not build');
  return h('div', null, h('p.q.s', null, 'Same source, same answers. C is 1.00, lower is better.'), rows.map(([k, a, b]) => h('.bar.num', null, h('span', null, TITLES[k]), line(a, 'var(--slate)'), line(b, 'var(--cyan)'))),
    h('.keys', {style: {marginTop: '10px'}}, h('span', null, h('i', {style: {background: 'var(--slate)'}}), 'Reference'), h('span', null, h('i', {style: {background: 'var(--cyan)'}}), 'pc.p')));
}
function fnList(fs) { return h('.list', null, fs.map(f => h('button', {onclick: () => go('functions', f.file + ':' + f.name)}, f.name, h('span.num', null, f.bytes != null ? n(f.bytes) + ' bytes' : n(f.lines) + ' lines')))); }
function inspector() {
  const x = F.family.find(f => f.id === picked);
  if (x) {
    const files = F.programs.filter(p => x.where.includes(p.file) || (x.where.includes('std/') && p.file.startsWith('std/'))), fs = F.functions.filter(f => files.some(p => p.file === f.file));
    return h('aside.insp', null, h('h2', null, x.name), h('p.q', null, x.purpose), h('h3', null, 'Where it lives'), h('p', null, x.where), files.some(p => !p.alone) && h('p.q.s', null, 'Its library compiles only as part of a program, so sizes are not shown.'), fs.length ? [h('h3', null, `${fs.length} functions`), fnList(fs)] : h('p.q.s', {style: {marginTop: '12px'}}, 'This one adds syntax. Lowering turns it into core P-Type.'));
  }
  if (picked === 'pc') {
    const fs = F.functions.filter(f => f.file === 'selfhost/pc.p').sort((a, b) => (b.bytes || b.lines) - (a.bytes || a.lines));
    return h('aside.insp', null, h('h2', null, 'pc.p'), h('p.q', null, 'The compiler NeOS is built with. It is written in P-Type and compiles itself.'), h('h3', null, 'Time against C'), against(latest()), h('h3', null, 'Largest functions first'), fnList(fs));
  }
  const p = F.parts.find(p => p.id === picked), fs = p.files.flatMap(f => f.functions.map(g => ({...g, file: f.file}))).sort((a, b) => b.lines - a.lines);
  return h('aside.insp', null, h('h2', null, p.title), h('p.q', null, p.does), p.protected && h('p.s', {style: {color: 'var(--warn)', marginTop: '10px'}}, 'Protected. The checks refuse a change here that is mixed with anything else.'),
    h('h3', null, 'Files'), h('table', null, p.files.map(f => h('tr', null, h('td', null, f.file.replace('compiler/', '')), h('td.r.num', null, n(f.lines) + ' lines')))), h('h3', null, `${fs.length} functions, largest first`),
    h('.list', null, fs.map(f => h('button', {disabled: '', style: {cursor: 'default'}}, f.name, h('span.num', null, `${n(f.lines)} lines`)))));
}

// ---------------------------------------------------------------- functions
const cache = {};
async function detail(key) {
  const i = key.lastIndexOf(':'), file = key.slice(0, i), name = key.slice(i + 1);
  if (window.FACTS) return fnOf(file, name);
  return cache[key] ||= await (await fetch(`api/fn?file=${encodeURIComponent(file)}&name=${encodeURIComponent(name)}`)).json();
}
let query = '';
function functions() {
  fnKey ||= 'examples/bench3.p:fib';
  const box = h('div'), i = fnKey.lastIndexOf(':'), file = fnKey.slice(0, i), name = fnKey.slice(i + 1);
  const sel = h('select', {'aria-label': 'File', onchange: e => { const f = F.functions.find(f => f.file === e.target.value); go('functions', f.file + ':' + f.name); }}, F.programs.filter(p => p.functions).map(p => h('option', {value: p.file, selected: p.file === file ? '' : null}, p.file)));
  const sel2 = h('select', {'aria-label': 'Function', onchange: e => go('functions', file + ':' + e.target.value)}, F.functions.filter(f => f.file === file).map(f => h('option', {value: f.name, selected: f.name === name ? '' : null}, f.name)));
  const hits = h('div'), find = h('input', {type: 'search', placeholder: 'Find any function', 'aria-label': 'Find any function', value: query, oninput: e => { query = e.target.value; show(); }});
  const show = () => { hits.replaceChildren(); if (query.length > 1) { const r = F.functions.filter(f => f.name.includes(query)).slice(0, 40); hits.append(r.length ? h('.list', {style: {marginBottom: '16px', maxHeight: '220px'}}, r.map(f => h('button', {onclick: () => { query = ''; go('functions', f.file + ':' + f.name); }}, f.name, h('span', null, f.file)))) : h('p.q', {style: {marginBottom: '16px'}}, 'No function has that name.')); } };
  show();
  detail(fnKey).then(d => box.replaceChildren(lens(d)), () => box.replaceChildren(h('p', null, 'Could not read this function.')));
  return h('div', null, h('h2', null, name), h('p.q', null, 'From what was written to what the processor runs. Point at a line to see where it went.'), h('.pick', null, sel, sel2, find), hits, box);
}
function lens(d) {
  const all = [], hue = {}, wrap = h('.lens');
  const light = l => { for (const [e, m] of all) e.classList.toggle('hot', l != null && m === l); };
  const colour = l => l == null ? null : hue[l] ||= HUES[Object.keys(hue).length % HUES.length];
  if (d.steps) for (const x of d.steps) colour(x.line);
  const row = (l, cls, ...k) => { const e = h('.row' + cls, {style: hue[l] ? {borderColor: hue[l]} : {}, onmouseenter: () => light(l), onmouseleave: () => light(null)}, ...k); all.push([e, l]); return e; };
  wrap.append(h('.card.code', null, h('h3', null, 'Written'), h('p.q.s', null, `${d.file}, line ${d.line}`), h('.rows', null, d.source.map((t, i) => row(d.line + i, '', t || ' ')))));
  if (!d.steps) { wrap.append(h('.card', null, h('h3', null, 'Not compiled'), h('p.q', null, 'This file only compiles as part of a larger program, so there is no machine code to show.'))); return wrap; }
  wrap.append(h('.card.code', null, h('h3', null, 'After the optimiser'), h('p.q.s', null, `${d.ir} steps`), h('.rows', null, d.steps.map(x => row(x.line, '', x.text)))),
    h('.card.code', null, h('h3', null, 'Machine code'), h('p.q.s', null, `${n(d.bytes)} bytes, x86-64`), h('.rows', null, d.machine.map(m => row(m.step >= 0 ? d.steps[m.step].line : null, m.dead ? '.dead' : '', h('u', null, m.at.toString(16)), m.text)))));
  const dead = (d.dead || []).reduce((a, [x, y]) => a + y - x, 0), kern = {fnv: 'hash', fib: 'fib', sieve: 'sieve', sha256: 'sha', qsort: 'qsort', matmul: 'matmul'}[d.name], rec = latest(), ms = d.file === 'examples/bench3.p' && kern && rec && rec.ms[kern];
  const link = (t, l) => l.length ? [h('h3', {style: {marginTop: '14px'}}, t), h('.list', {style: {maxHeight: '180px'}}, l.map(x => h('button', {onclick: () => go('functions', d.file + ':' + x)}, x)))] : null;
  wrap.append(h('.stack', null, ms && h('.card', null, h('h3', null, 'Time on the benchmark'), [['C', ms.C, 'var(--slate)'], ['Reference', ms.ref, 'var(--cyan)'], ['pc.p', ms.pc, 'var(--cyan)']].map(([t, v, c]) => v && h('div', {style: {display: 'flex', alignItems: 'center', gap: '8px', marginTop: '8px', fontSize: '13px'}}, h('span.q', {style: {width: '66px'}}, t), h('i', {style: {height: '10px', borderRadius: '0 4px 4px 0', background: c, width: `${v / Math.max(ms.C, ms.ref, ms.pc || 0) * 110}px`}}), h('span.num', null, Math.round(v) + ' ms')))),
    h('.card', null, h('h3', null, 'What stands out'), h('p.s.q', {style: {marginTop: '6px'}}, dead ? `${dead} of ${n(d.bytes)} bytes are never reached. They are struck through.` : d.dead ? 'Every instruction can be reached.' : 'Install objdump to see single instructions.'), h('p.s.q', {style: {marginTop: '6px'}}, d.settings === 'exact' ? 'The compiler has tuned settings on file for this function.' : d.settings && d.settings.startsWith('neighbour') ? 'Uses settings learned from a similar function.' : 'Uses the default compiler settings.'), d.caps.length ? h('p.s.q', {style: {marginTop: '6px'}}, 'May use: ' + d.caps.join(', ')) : null),
    h('.card', null, h('h3', null, 'Connections'), link('Calls', d.calls), link('Called by', (fnOf(d.file, d.name) || {callers: []}).callers), !d.calls.length && h('p.q.s', null, 'Calls no other function in its file.'))));
  return wrap;
}

// ---------------------------------------------------------------- changes
const MARK = {pass: '✓', fail: '✕', skip: '!'}, WORD = {pass: 'Passed', fail: 'Failed', skip: 'Not checked'};
function dots(rows) {
  const W = 680, H = rows.length * 34 + 44, X0 = 150, X1 = 560, r = rows.map(x => [x, x.before / x.C, x.after / x.C]), hi = Math.max(1.5, ...r.flatMap(x => [x[1], x[2]])) * 1.03, X = v => X0 + (v - .9) / (hi - .9) * (X1 - X0);
  const g = s('svg', {viewBox: `0 0 ${W} ${H}`, width: '100%', role: 'img', 'aria-label': 'Time against C before and after, per program'});
  for (let v = 1; v < hi; v += hi > 3 ? 1 : .5) g.append(s('line', {x1: X(v), x2: X(v), y1: 8, y2: H - 28, stroke: v === 1 ? '#8a96bf' : '#1e2747'}), s('text', {x: X(v), y: H - 8, 'text-anchor': 'middle'}, v === 1 ? 'C' : v + 'x'));
  r.forEach(([x, a, b], i) => { const y = 26 + i * 34; g.append(s('text', {x: 0, y: y + 4}, `${TITLES[x.kernel]}, ${x.compiler === 'pc' ? 'pc' : 'reference'}`), s('line', {x1: X(a), x2: X(b), y1: y, y2: y, stroke: '#5b6891', 'stroke-width': 3}), s('circle', {cx: X(a), cy: y, r: 6, fill: '#0c1226', stroke: '#8a96bf', 'stroke-width': 2}), s('circle', {cx: X(b), cy: y, r: 6, fill: '#7FDCFF'}), s('text', {x: W, y: y + 4, 'text-anchor': 'end'}, `${Math.round(x.before)} to ${Math.round(x.after)} ms`)); });
  return g;
}
function changes() {
  if (!F.changes.length) return h('.card', null, h('h2', null, 'No changes yet'), h('p.q', null, 'An agent starts one with: p studio change new "title" --kind improve --why "reason"'));
  const c = F.changes.find(c => c.id === changeId) || F.changes.at(-1), at = {idea: 0, trying: 1, proved: 3, merged: 5, dropped: 5}[c.state], p = c.proof, sp = p && p.checks.find(x => x.id === 'speed'), moved = sp && sp.details.rows ? sp.details.rows.filter(r => !r.same_code) : [];
  const url = pub(c.pr);
  return h('div', null, F.changes.length > 1 && h('.pick', {style: {marginTop: 0}}, h('select', {'aria-label': 'Change', onchange: e => go('changes', e.target.value)}, F.changes.map(x => h('option', {value: x.id, selected: x.id === c.id ? '' : null}, `${x.id} ${x.title}`)))),
    h('.two', null, h('.stack', null, h('.steps', null, ['Idea', 'Try', 'Prove', 'Your decision', 'Merge'].map((t, i) => h('span' + (i < at ? '.done' : i === at ? '.now' : ''), null, `${i + 1}  ${t}`))),
      h('div', null, h('h2', null, c.title), h('p.q', {style: {marginTop: '8px'}}, c.why)), c.what && h('p', null, c.what), c.state === 'dropped' && h('p', {style: {color: 'var(--warn)'}}, 'Dropped: ' + c.dropped),
      moved.length > 0 && h('.card', null, h('h3', null, 'Speed against C'), h('p.q.s', null, `Best of ${sp.details.runs} runs, old and new in turns. Hollow is before, solid is after, left is faster. Only programs whose machine code changed.`), dots(moved)),
      c.tried.length > 0 && h('.card', null, h('h3', null, 'Also tried'), h('table', null, c.tried.map(t => h('tr', null, h('td', null, t.what), h('td.q', null, t.result)))))),
    h('aside.insp', null, h('h2', null, 'Proof'), p ? [h('p.q.s', null, `${p.ok ? 'Every check passed or is listed as not checked' : 'Not proved'}. ${p.when.slice(0, 10)}, ${p.seconds} seconds, against ${p.base}.`), p.checks.map(x => h('.check', null, h('.mark.' + x.state, {title: WORD[x.state], role: 'img', 'aria-label': WORD[x.state]}, MARK[x.state]), h('div', null, h('b', null, x.title), h('p', null, x.line))))] : h('p.q', null, 'Not proved yet.'),
      url ? h('a.go', {href: url, target: '_blank', rel: 'noopener'}, c.state === 'proved' ? 'Review and approve on GitHub' : 'Open on GitHub') : null, h('p.q.s', {style: {marginTop: '12px'}}, 'Only a merge on GitHub puts a change into P-Type. The Studio cannot do it for you, and neither can an agent through it.'))));
}

// ---------------------------------------------------------------- scoreboard
function trend(recs) {
  const W = 760, H = 270, L = 40, R = 660, T = 20, B = 216, all = recs.flatMap(r => [r.gap_ref, r.gap_pc]).filter(Boolean), hi = Math.ceil(Math.max(...all) * 2) / 2, X = i => L + 24 + i * (R - L - 24) / Math.max(1, recs.length - 1), Y = v => B - (v - 1) / (hi - 1) * (B - T);
  const g = s('svg', {viewBox: `0 0 ${W} ${H}`, width: '100%', style: 'max-width:900px;display:block', role: 'img', 'aria-label': 'Average time against C for each measured version'});
  for (let v = 1; v <= hi; v += hi > 4 ? 1 : .5) g.append(s('line', {x1: L, x2: R, y1: Y(v), y2: Y(v), stroke: v === 1 ? '#8a96bf' : '#1e2747'}), s('text', {x: L - 8, y: Y(v) + 4, 'text-anchor': 'end'}, v === 1 ? 'C' : v + 'x'));
  recs.forEach((r, i) => g.append(s('text', {x: X(i), y: B + 22, 'text-anchor': 'middle'}, r.date.slice(5)), s('text', {x: X(i), y: B + 38, 'text-anchor': 'middle', style: 'fill:var(--quiet)'}, r.commit)));
  for (const [k, c, t] of [['gap_ref', '#8a96bf', 'Reference'], ['gap_pc', '#7FDCFF', 'pc.p']]) {
    const pts = recs.map((r, i) => [X(i), r[k]]).filter(p => p[1]);
    g.append(s('polyline', {points: pts.map(p => p[0] + ',' + Y(p[1])).join(' '), fill: 'none', stroke: c, 'stroke-width': 2}));
    pts.forEach(p => { const d = s('circle', {cx: p[0], cy: Y(p[1]), r: 5, fill: c}); d.append(s('title', {}, `${t}: ${p[1].toFixed(2)}x C`)); g.append(d); });
    if (pts.length) g.append(s('text', {x: pts.at(-1)[0] + 12, y: Y(pts.at(-1)[1]) + 4}, `${t} ${pts.at(-1)[1].toFixed(2)}x`));
  }
  return g;
}
function scoreboard() {
  const r = latest(); if (!r) return h('.card', null, h('h2', null, 'Nothing measured yet'), h('p.q', null, 'Run: p studio score --save'));
  const tok = Object.entries(r.tokens || {}).sort((a, b) => a[1] - b[1]), max = Math.max(1, ...tok.map(t => t[1])), same = F.scores.filter(x => x.measured === r.measured);
  return h('.stack', null, h('div', null, h('h2', null, `P-Type takes ${r.gap_ref.toFixed(2)} times as long as C` + (r.gap_pc ? `, or ${r.gap_pc.toFixed(2)} times when pc builds it` : '')), h('p.q', null, `The average of six programs, best of ${r.runs} runs, measured ${r.measured.slice(0, 10)}. Every answer was the same as C's.`)),
    same.length > 1 && h('.card', null, h('h3', null, 'Version by version'), h('p.q.s', null, 'All measured in one session on one machine, so the versions compare fairly. Lower is faster.'), trend(same)),
    h('.card.scroll', null, h('h3', {style: {marginBottom: '8px'}}, 'Each program, in milliseconds'), h('table.num', null, h('thead', null, h('tr', null, ['Program', 'C', 'Reference', 'pc.p', 'Reference against C', 'pc.p against C'].map((t, i) => h('th' + (i ? '.r' : ''), null, t)))), Object.entries(r.ms).map(([k, v]) => h('tr', null, h('td', null, TITLES[k]), [v.C, v.ref, v.pc].map(x => h('td.r', null, x == null ? 'not built' : Math.round(x))), [v.ref, v.pc].map(x => h('td.r', null, x == null ? '' : (x / v.C).toFixed(2) + 'x')))))),
    tok.length > 0 && h('.card', null, h('h3', null, 'Source size of the same six programs'), h('p.q.s', null, 'Counted in words, numbers and symbols. Fewer means less for a person or an agent to read and write.'), tok.map(([k, v]) => h('div', {style: {display: 'grid', gridTemplateColumns: '150px 1fr 50px', gap: '10px', alignItems: 'center', marginTop: '8px', fontSize: '13px'}}, h('span', null, k), h('i', {style: {height: '11px', borderRadius: '0 4px 4px 0', width: v / max * 100 + '%', background: k.startsWith('P-Type') ? 'var(--cyan)' : 'var(--slate)'}}), h('span.num.r', null, n(v))))));
}

// ---------------------------------------------------------------- history
let hq = '';
function history_() {
  const body = h('tbody'), fill = () => body.replaceChildren(...F.experiments.filter(e => (e.what + e.area + e.result).toLowerCase().includes(hq.toLowerCase())).map(e => h('tr', null, h('td', null, h('b', {style: {fontWeight: 600}}, e.what), h('.q', null, e.area)), h('td', null, h('span.tag.' + (e.kept ? 'kept' : 'off'), null, e.kept ? 'Kept' : 'Not kept')), h('td.q', null, e.result))));
  fill();
  return h('.stack', null, h('div', null, h('h2', null, `${F.experiments.length} experiments, ${F.experiments.filter(e => !e.kept).length} not kept`), h('p.q', null, 'Agents search this list before they start, so a failed idea is only tried again for a new reason.')), h('.pick', {style: {margin: 0}}, h('input', {type: 'search', placeholder: 'Search experiments', 'aria-label': 'Search experiments', value: hq, oninput: e => { hq = e.target.value; fill(); }})), h('.card.scroll', null, h('table', null, h('thead', null, h('tr', null, h('th', null, 'What was tried'), h('th', null, 'Outcome'), h('th', null, 'What happened'))), body)));
}

const VIEWS = {map: ['Map', map], changes: ['Changes', changes], functions: ['Functions', functions], scoreboard: ['Scoreboard', scoreboard], history: ['History', history_]};
function draw() {
  document.getElementById('nav').replaceChildren(...Object.entries(VIEWS).map(([k, [t]]) => h('button', {'aria-current': k === view ? 'page' : null, onclick: () => go(k)}, t)));
  document.getElementById('state').textContent = F.health ? `${F.health.ok ? 'Checks pass' : 'Checks fail'} at ${F.health.commit}` : 'Not checked yet';
  document.getElementById('version').textContent = `P-Type ${F.version}, ${F.commit}${F.edited ? ' with edits' : ''}`;
  app.replaceChildren(VIEWS[view][1]());
}
function route() { const [v, ...x] = location.hash.slice(1).split('/'); if (VIEWS[v]) { view = v; const k = decodeURIComponent(x.join('/')); if (k && v === 'functions') fnKey = k; if (k && v === 'changes') changeId = k; } }
async function start() {
  if (window.FACTS) F = window.FACTS;
  else {
    F = await (await fetch('api/facts')).json(); let stamp = null;
    setInterval(async () => { try { const x = await (await fetch('api/stamp')).text(); if (stamp && x !== stamp) { F = await (await fetch('api/facts')).json(); for (const k in cache) delete cache[k]; draw(); } stamp = x; } catch { /* the server stopped */ } }, 2000);
  }
  route(); addEventListener('popstate', () => { route(); draw(); }); draw();
}
start().catch(e => app.replaceChildren(h('p', null, 'The Studio could not read P-Type: ' + e.message)));
