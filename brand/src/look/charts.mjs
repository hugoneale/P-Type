// Every chart on GitHub, drawn from the measured files in bench/ and tools/errors/. No number is typed here.
import { json, render, done, esc } from './lib.mjs'
const B = json('bench/results.json'), R = B.results, M = B.meta, TOK = json('bench/tokens.json'), ERR = json('tools/errors/results.json'), PCH = json('bench/pc_history.json'), PRF = json('bench/rattle/proofs.json')['test programs']
const LANGS = ['C', 'C++', 'Rust', 'Go', 'Java', 'C#', 'JavaScript', 'Python', 'P-Type'], K = ['hash', 'fib', 'sieve', 'sha', 'qsort', 'matmul'], TK = ['hash', 'fib', 'sieve', 'sha256', 'quicksort', 'matmul']
const KN = { hash: 'FNV-1a hash', fib: 'Recursion, fib(38)', sieve: 'Prime sieve', sha: 'SHA-256', qsort: 'Quicksort', matmul: 'Matrix multiply' }
const geo = l => Math.exp(K.reduce((s, k) => s + Math.log(R[l][k].ms / R.C[k].ms), 0) / K.length)
const avgTok = l => TK.reduce((s, k) => s + TOK[l].by_kernel[k], 0) / TK.length
const isP = l => l.startsWith('P-Type')
const NAME = { 'P-Type': 'P-Type · pc', 'P-Type (p build)': 'P-Type · p build' }
const cpu = c => c.replace(/\(R\)|Processor/g, '').replace(/\s+/g, ' ').trim()
const machine = `${cpu(M.cpu)}, ${M.cores} cores`
const DAY = new Date(M.date).toLocaleDateString('en-GB', { day: 'numeric', month: 'long', year: 'numeric' }).replace(/ /g, '\u00a0')
const DATE = `<span style="white-space:nowrap">P-Type</span>\u00a0${M.versions['P-Type']}, compiler\u00a0${M.commit}, ${DAY}`
const bytes = b => b < 1e3 ? `${b} B` : b < 1e6 ? `${(b / 1000).toFixed(b < 1e4 ? 1 : 0)} KB` : `${(b / 1e6).toFixed(1)} MB`
const x2 = v => v < 10 ? v.toFixed(2) + '×' : Math.round(v) + '×'
/* ranked bars. rows: [label, value, p?], where a null value reads "not measured", fmt, optional cap (longer bars are cut and marked), optional ref line {v, label} */
function bars(t, rows, fmt, { lw = 86, rh = 25, th = 13, cap, ref, vw = 58, fs = 13 } = {}) {
  const max = Math.max(...rows.filter(r => r[1] !== null).map(r => Math.min(r[1], cap ?? Infinity)))
  return `<div style="position:relative;display:grid;gap:0">${rows.map(([l, v, p]) => { if (v === null) return `<div style="display:flex;align-items:center;height:${rh}px;font-size:${fs}px;color:${t.mute}"><span style="width:${lw}px;flex:none">${esc(l)}</span><span>not measured</span></div>`
    const cut = cap && v > cap, w = Math.min(v, cap ?? v) / max * 100
    return `<div style="display:flex;align-items:center;height:${rh}px;font-size:${fs}px"><span style="width:${lw}px;flex:none;white-space:nowrap;color:${p ? t.ink : t.soft};font-weight:${p ? 600 : 400}">${esc(l)}</span>
    <span style="flex:1;margin-right:${vw}px;position:relative;height:${th}px"><i style="position:absolute;left:0;top:0;height:${th}px;width:max(2px,${w}%);background:${p === 2 ? t.accent2 : p ? t.accent : t.bar};border-radius:0 3px 3px 0"></i>${cut ? `<i style="position:absolute;left:calc(${w}% - 22px);top:-2px;height:${th + 4}px;width:4px;background:${t.card};transform:skewX(-18deg)"></i>` : ''}<b class="num" style="position:absolute;left:calc(max(2px,${w}%) + 7px);top:50%;transform:translateY(-50%);white-space:nowrap;font-weight:${p ? 600 : 400};color:${p ? t.ink : t.soft}">${fmt(v)}</b></span></div>` }).join('')}
  ${ref ? `<i style="position:absolute;top:0;bottom:0;left:calc(${lw}px + (100% - ${lw + vw}px) * ${ref.v / max});border-left:1.5px dashed ${t.soft}"></i>` : ''}</div>` }
const rank = (f, ls = LANGS) => ls.map(l => [l, f(l), isP(l) ? 1 : 0]).sort((a, b) => a[1] - b[1])
// Rattle's compiler has no download and its build outgrows the test machine, so only its source could be counted (docs/BENCHMARKS.md)
const NM = ['Rattle', null], rattleWhy = 'Rattle has no ready-made compiler, and building it takes 32 GB of memory and hours, so its programs were not timed.'
const TLANGS = [...LANGS, 'Rattle'], star = rows => rows.map(([l, ...x]) => [l === 'Rattle' ? 'Rattle*' : l, ...x])
const card = (title, sub, body, foot) => `<div class="card" style="padding:28px 32px 24px"><h1>${title}</h1><div class="sub">${sub}</div><div style="margin-top:24px">${body}</div><div class="foot">${foot}</div></div>`
const panel = (h, s, b, t) => `<div><h2>${h}</h2><div style="font-size:12px;color:${t.mute};margin:2px 0 9px">${s}</div>${b}</div>`
const grid = (n, items, gap = '28px 30px') => `<div style="display:grid;grid-template-columns:repeat(${n},minmax(0,1fr));gap:${gap}">${items.join('')}</div>`
// a compiler that says nothing about a mistake (gcc, missing return) is not given credit for a short message
const errAvg = (l, m = 'default') => { const x = ERR.map(r => r[l][m].tokens).filter(Boolean); return x.reduce((a, b) => a + b, 0) / x.length }, errLangs = Object.keys(ERR[0]).filter(k => k !== 'case')
const pGeo = geo('P-Type'), refGeo = geo('P-Type (p build)')
const small = { lw: 74, rh: 21, th: 11, fs: 12.5, vw: 56 }
const speedLangs = [...LANGS, 'P-Type (p build)']
const kernelRows = k => speedLangs.map(l => [NAME[l] ?? l, R[l][k].ms / R.C[k].ms, l === 'P-Type' ? 1 : isP(l) ? 2 : 0]).sort((a, b) => a[1] - b[1])

// what each language did on four mistakes, in words, judged from the recorded outcome
function verdict(l, tag) {
  const s = R[l][tag] ?? ''
  if (tag === 'recursion' && /SIGSEGV/.test(s)) return ['bad', 'Crashes']
  if (/SIGSEGV/.test(s)) return ['bad', 'Crashes']
  if (/SIGFPE/.test(s)) return ['warn', 'Killed by CPU fault']
  if (/undefined/.test(s)) return ['warn', 'Carries on: undefined']
  if (/Infinity/.test(s)) return ['warn', 'Carries on: Infinity']
  if (/printed READ/.test(s)) return ['bad', 'Reads stray memory']
  if (/SIGILL/.test(s)) return ['good', 'Stopped by check']
  if (/StackOverflow|Stack overflow|stack exceeds|overflowed its stack|RecursionError|Maximum call|exit 1: .*bench\.js/i.test(s)) return ['good', 'Stopped by check']
  if (/SIGABRT|exit (1|2|101)/.test(s)) return ['good', 'Stopped by check']
  return ['warn', s.slice(0, 22) || '?']
}
const TAGS = [['oob_near', 'Read just past the end'], ['oob_far', 'Read far past the end'], ['recursion', 'Recursion never ends'], ['div_zero', 'Divide by zero']]

const jobs = [
  { out: 'docs/look/charts/overview', w: 880, html: t => card('P-Type beside nine other languages', 'Six measures, same six programs, one machine. Shorter is better in every panel.',
    grid(3, [
      panel('Source size', 'model tokens per task, average', bars(t, star(rank(avgTok, TLANGS)), v => Math.round(v), small), t),
      panel('Run time', 'relative to C, geometric mean', bars(t, [...rank(geo), NM], x2, { ...small, cap: 4 }), t),
      panel('Memory at rest', 'MB, program that does nothing', bars(t, [...rank(l => R[l].idle_mb), NM], v => v.toFixed(1), small), t),
      panel('Start-up', 'ms, start to exit', bars(t, [...rank(l => R[l].startup_ms), NM], v => v.toFixed(1), small), t),
      panel('Compiled program', 'KB on disk, compiled languages', bars(t, [...rank(l => R[l].bytes / 1000, ['C', 'C++', 'Rust', 'Go', 'P-Type']), NM], v => v < 10 ? v.toFixed(1) : Math.round(v).toLocaleString('en'), { ...small, vw: 52 }), t),
      panel('Cost of a mistake', 'tokens of compiler output, average', bars(t, [...rank(l => errAvg(l), errLangs), NM], v => Math.round(v), small), t),
    ]), `P-Type here is built by pc, the self-hosted compiler. The run-time bar for Python is cut. * Without proofs, Rattle code is the Rust program unchanged; with them it is several times longer. ${rattleWhy} C and C++ programs also need the C library that is on the system. ${machine}, ${DATE}.`) },

  { out: 'docs/look/charts/speed', w: 880, html: t => card('Speed, task by task', `Time relative to C (gcc -O2). 1.00× is as fast as C and shorter is better. Every program returns the same checksum.`,
    `<div style="display:flex;gap:20px;font-size:12.5px;color:${t.soft};margin:-8px 0 20px">${[[t.accent, 'P-Type · pc, the self-hosted compiler'], [t.accent2, 'P-Type · p build, the reference compiler'], [t.bar, 'other languages']].map(([c, n]) => `<span style="display:flex;align-items:center;gap:7px"><i style="width:12px;height:12px;border-radius:3px;background:${c}"></i>${n}</span>`).join('')}</div>` +
    grid(2, K.map(k => panel(KN[k], `C takes ${Math.round(R.C[k].ms)} ms`, bars(t, kernelRows(k), x2, { ...small, lw: 116, cap: 6.5, ref: { v: 1 } }), t)), '26px 40px'),
    `Dashed line: C. Cut bars run past 6.5×. Middle time of ${M.rounds} interleaved rounds (Python: ${M.python_rounds}). JavaScript has no fast 64-bit integer, so its hash and matrix code split each number. ${machine}, ${DATE}.`) },

  { out: 'docs/look/charts/speed-overall', w: 880, html: t => card('Speed overall', 'Geometric mean of the six tasks, relative to C (gcc -O2). Shorter is better.',
    bars(t, [...speedLangs.map(l => [NAME[l] ?? l, geo(l), l === 'P-Type' ? 1 : isP(l) ? 2 : 0]).sort((a, b) => a[1] - b[1]), NM], x2, { lw: 132, rh: 28, th: 15, cap: 6, ref: { v: 1 }, fs: 13.5 }),
    `Dashed line: C. The Python bar is cut. P-Type checks every memory access; C and C++ check none. ${rattleWhy} ${machine}, ${DATE}.`) },

  { out: 'docs/look/charts/tokens', w: 880, html: t => { const rows = star(rank(avgTok, TLANGS)), lo = k => Math.min(...LANGS.map(l => TOK[l].by_kernel[k]))
    return card('Tokens a model spends to write the same program', 'Average for one task, over the six benchmark tasks. Fewer is cheaper to write and to read back.',
      bars(t, rows, v => Math.round(v), { lw: 96, rh: 28, th: 15, fs: 13.5 }) +
      `<h2 style="margin:26px 0 8px">Task by task</h2><table class="num" style="width:100%;border-collapse:collapse;font-size:13px"><tr style="color:${t.mute}"><td></td>${['Hash', 'Recursion', 'Sieve', 'SHA-256', 'Quicksort', 'Matrix'].map(h => `<td style="text-align:right;padding:5px 8px">${h}</td>`).join('')}</tr>${rows.map(([l, , p]) => `<tr style="border-top:1px solid ${t.grid};${p ? `background:${t.tint}` : ''}"><td style="padding:5px 8px;font-weight:${p ? 600 : 400};color:${p ? t.ink : t.soft}">${l}</td>${TK.map(k => { const v = TOK[l.replace('*', '')].by_kernel[k], best = v === lo(k); return `<td style="text-align:right;padding:5px 8px;color:${best || p ? t.ink : t.soft};font-weight:${best ? 700 : 400}">${v}</td>` }).join('')}</tr>`).join('')}</table>`,
      'Bold is the fewest in each task. Counted with the o200k_base model tokenizer after each language’s usual formatter (clang-format, rustfmt, gofmt, black). Timed code only: no harness, comments or constant tables. cl100k_base gives the same order. * Rattle compiles the Rust programs unchanged, with no proofs. Proofs are what Rattle is for, and they come on top: its own ' + PRF.crates + ' proved test programs hold ' + PRF.per_code_token.toFixed(1) + ' tokens of specification and proof for each token of code.') } },

  { out: 'docs/look/charts/memory', w: 880, html: t => card('Memory', 'The most a program holds at any moment, in MB. Shorter is better.',
    grid(2, [
      panel('At rest', 'peak of a program that starts and exits', bars(t, rank(l => R[l].idle_mb), v => v.toFixed(1), { lw: 84, rh: 27, th: 14 }), t),
      panel('Sorting two million numbers', 'peak; the numbers alone are 15.3 MB', bars(t, rank(l => R[l].qsort.mb), v => v.toFixed(1), { lw: 84, rh: 27, th: 14, ref: { v: 16e6 / 1048576 } }), t),
    ], '28px 44px'), `Dashed line: the data itself. JavaScript stores the numbers in 4 bytes instead of 8, so it holds half as much. P-Type is built by pc and has no runtime, no garbage collector and no heap: a program reserves its buffers. ${DATE}.`) },

  { out: 'docs/look/charts/footprint', w: 880, html: t => card('Start-up and size', 'What you pay before any work is done. Shorter is better.',
    grid(2, [
      panel('Start to exit', 'milliseconds, middle of 20 runs', bars(t, rank(l => R[l].startup_ms), v => v.toFixed(2), { lw: 84, rh: 27, th: 14 }), t),
      panel('The six tasks as one program', 'on disk, symbols removed', bars(t, [...rank(l => R[l].bytes, ['C', 'C++', 'Rust', 'Go', 'P-Type']), ['C, static', R.C.bytes_static, 0]].sort((a, b) => a[1] - b[1]), bytes, { lw: 84, rh: 27, th: 14, vw: 66 }), t),
    ], '28px 44px'), `P-Type (pc), Go and static C stand alone. C, C++ and Rust as shown also use the system’s C library. Java, C#, JavaScript and Python need an installed runtime, so they have no single program to weigh. ${DATE}.`) },

  { out: 'docs/look/charts/safety', w: 880, html: t => card('Four mistakes, nine languages', 'Each program was run with the mistake in it. This is what happened.',
    `<table style="width:100%;border-collapse:separate;border-spacing:0 5px;font-size:12.5px"><tr style="color:${t.mute}"><td></td>${TAGS.map(([, h]) => `<td style="padding:0 6px 4px">${h}</td>`).join('')}</tr>${['P-Type', ...LANGS.slice(0, -1)].map(l => `<tr><td style="width:92px;font-size:13px;font-weight:${isP(l) ? 600 : 400}">${l}</td>${TAGS.map(([g]) => { const [k, s] = verdict(l, g); return `<td style="padding:0 3px"><div style="background:${{ good: t.tint, bad: t.badTint, warn: t.warnTint }[k]};border-radius:6px;padding:6px 10px;display:flex;gap:8px;align-items:center;white-space:nowrap"><b style="color:${t[k]};font-size:13px;width:11px">${{ good: '✓', bad: '✕', warn: '!' }[k]}</b>${s}</div></td>` }).join('')}</tr>`).join('')}</table>`,
    `“Stopped by check” means the language noticed and ended the program or raised an error. P-Type stops without a message. ${DATE}.`) },

  { out: 'docs/look/charts/mistakes', w: 880, html: t => card('What a compiler says about one mistake', 'Tokens an agent has to read before it can try again, average for one message. Shorter is better.',
    grid(2, [['default', 'As it comes', 'no options'], ['short', 'In its shortest setting', 'where the compiler has one']].map(([m, h, s]) =>
      panel(h, s, bars(t, rank(l => errAvg(l, m), errLangs), v => Math.round(v), { lw: 74, rh: 26, th: 14 }), t)), '28px 44px') +
    `<h2 style="margin-top:24px">What P-Type prints with --report min</h2><pre class="mono" style="font-size:11.5px;line-height:1.6;background:${t.code};border:1px solid ${t.line};border-radius:8px;padding:11px 14px;margin-top:8px;white-space:pre-wrap;color:${t.soft}">${esc(ERR.map(r => r['P-Type'].short.text).join('\n'))}</pre>`,
    'Four mistakes: an undeclared name, a wrong argument count, a buffer used as a number, a missing return. gcc accepts the last one silently, so C is averaged over three. A longer message is not a worse one: Rust and P-Type also suggest fixes. Shortest settings: p check --report min, rustc --error-format=short, gcc and g++ without the source line; go, javac and csc have none.') },

  { out: 'docs/look/charts/progress', w: 880, html: t => card('The self-hosted compiler since 22 December', 'Time relative to C (gcc -O2). The programs did not change, only pc did. Shorter is better.',
    `<div style="display:flex;gap:20px;font-size:12.5px;color:${t.soft};margin:-8px 0 14px">${[[t.bar, 'pc on 22 December'], [t.accent, `pc on ${DAY.replace(/\u00a0\d{4}$/, '')}`]].map(([c, n]) => `<span style="display:flex;align-items:center;gap:7px"><i style="width:12px;height:12px;border-radius:3px;background:${c}"></i>${n}</span>`).join('')}</div>` +
    (() => { const P = PCH.ms, max = Math.max(...K.map(k => P[k].before / P[k].C)); return K.map(k => `<div style="display:flex;align-items:center;padding:7px 0;border-top:1px solid ${t.grid}"><span style="width:150px;font-size:13.5px">${KN[k]}</span><div style="flex:1;margin-right:64px">${['before', 'after'].map(w => { const v = P[k][w] / P[k].C; return `<div style="display:flex;align-items:center;height:16px"><i style="height:12px;width:${v / max * 100}%;flex:none;background:${w === 'after' ? t.accent : t.bar};border-radius:0 3px 3px 0"></i><b class="num" style="margin-left:7px;font-size:12.5px;font-weight:${w === 'after' ? 600 : 400};color:${w === 'after' ? t.ink : t.soft}">${x2(v)}</b></div>` }).join('')}</div></div>`).join('') })(),
    `Geometric mean: ${x2(PCH.geomean.before)} before, ${x2(PCH.geomean.after)} now. Middle time of ${PCH.runs} interleaved runs. Commits ${PCH.before} and ${PCH.after}. ${cpu(PCH.cpu)}, ${DAY}.`) },
]
await render(jobs); await done()
console.log(LANGS.concat('P-Type (p build)').map(l => `${l}: geo ${geo(l).toFixed(2)}`).join('  '))
console.log(LANGS.map(l => `${l}: tok ${avgTok(l).toFixed(0)}`).join('  '))
