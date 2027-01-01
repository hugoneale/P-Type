#!/usr/bin/env python3
"""How many tokens a model spends on the six benchmark kernels in each language. Writes bench/tokens.json.
Each language's kernels (the timed code only: no harness, comments or SHA-256 constant tables) are laid out by that language's usual
formatter, then counted with two published model tokenizers, o200k_base and cl100k_base.
  python3 tools/token_count.py        needs: node with gpt-tokenizer, clang-format, black, rustfmt, gofmt
Set NODE_PATH to the node_modules folder that holds gpt-tokenizer.
  python3 tools/token_count.py --json prints words, numbers and symbols instead. It needs none of these; the Studio's scoreboard uses it."""
import json, os, re, subprocess, sys
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); H = os.path.join(ROOT, 'bench')
p = lambda f: open(os.path.join(H, f)).read()
cut = lambda t, s, e: t[t.index(s):t.index(e)]
drop = lambda t: '\n'.join(l for l in t.splitlines() if not re.search(r'[KH]256\s*(\[[^\]]*\])?\s*(:[^=]*)?=', l))
c = p('c/bench.c')
RAW = {
    'C': drop(cut(c, 'static void fill(', 'static uint8_t get(') + cut(c, 'static const uint32_t K256', '/* ---- harness')),
    'C++': drop(cut(p('cpp/bench.cpp'), 'static void fill(', 'static volatile int64_t sink')),
    'Rust': drop(cut(p('rust/bench.rs'), 'fn fill', 'fn rec')),
    'Go': cut(p('go/bench.go'), 'func fill', '// ---- harness'),
    'Java': drop(cut(p('java/Bench.java'), '  static void fill', '  static volatile long sink')),
    'C#': drop(cut(p('cs/Program.cs'), '  static void Fill(', '  static volatile int sink')),
    'JavaScript': cut(p('js/bench.js'), 'function fill', '// ---- harness'),
    'Python': cut(p('py/bench.py'), 'def fill', '# ---- harness'),
    'P-Type': cut(p('ptype/kernels.p'), 'fn fill', '; ---- below'),
}
# Rattle compiles the Rust kernels unchanged in its Rust dialect (bench/rattle/check.py), so this is Rust's text. Proofs are not in it.
RAW['Rattle'] = RAW['Rust']
COMMENT = {'P-Type': r'[ \t]*;[^\n]*', 'Python': r'[ \t]*#[^\n]*'}
def pipe(cmd, t):
    r = subprocess.run(cmd, input=t, capture_output=True, text=True)
    if r.returncode: sys.exit(f'{cmd}: {r.stderr[:400]}')
    return r.stdout
CF = lambda name, style='LLVM': ['clang-format', f'--style={{BasedOnStyle: {style}, IndentWidth: 4, ColumnLimit: 100}}', f'--assume-filename={name}']
WRAP = 'class W {\n%s\n}\n'
def unwrap(t): return '\n'.join(l[4:] if l.startswith('    ') else l for l in t.strip().splitlines()[1:-1])
def layout(lang, t):
    t = re.sub(COMMENT.get(lang, r'/\*.*?\*/|[ \t]*//[^\n]*'), '', t)
    if lang == 'C': t = pipe(CF('a.c'), t)
    elif lang == 'C++': t = pipe(CF('a.cpp'), t)
    elif lang == 'Java': t = unwrap(pipe(CF('A.java'), WRAP % t))
    elif lang == 'C#': t = unwrap(pipe(CF('a.cs', 'Microsoft'), WRAP % t))
    elif lang in ('Rust', 'Rattle'): t = pipe(['rustfmt', '--edition', '2021', '--emit', 'stdout'], t)
    elif lang == 'Go': t = pipe(['gofmt'], 'package p\n' + t).split('\n', 2)[2]
    elif lang == 'Python': t = pipe(['black', '-q', '-'], t)
    return re.sub(r'\n\s*\n+', '\n', t).strip() + '\n'
JS = """const s=JSON.parse(require('fs').readFileSync(0));const o=require('gpt-tokenizer/encoding/o200k_base'),c=require('gpt-tokenizer/encoding/cl100k_base');
const r={};for(const k in s)r[k]={o200k:o.encode(s[k]).length,cl100k:c.encode(s[k]).length};console.log(JSON.stringify(r))"""
def count(texts):
    r = subprocess.run(['node', '-e', JS], input=json.dumps(texts), capture_output=True, text=True)
    if r.returncode: sys.exit(r.stderr[-600:])
    return json.loads(r.stdout)
FUN = {'hash': r'fnv', 'fib': r'fib', 'sieve': r'sieve', 'sha256': r'sha256|\bror', 'quicksort': r'qs|qsort', 'matmul': r'matmul', 'fill': r'fill(?!64)', 'fill64': r'fill64'}
def split(t):
    """one entry per top-level function"""
    out, cur = {}, None
    for l in t.splitlines():
        if l and not l[0].isspace() and '(' in l or re.match(r'fn \w+', l):
            name = next((k for k, v in reversed(FUN.items()) if re.search(rf'\b({v})\b', l.split('(')[0] if not l.startswith('fn ') or '(' in l else ' '.join(l.split()[:2]), re.I)), None)
            if name: cur = name
        out.setdefault(cur or 'other', []).append(l)
    return {k: '\n'.join(v) + '\n' for k, v in out.items()}
def words():
    """a count without a model tokenizer: every name, number and symbol is one"""
    ex = lambda f: cut(p(f'../examples/{f}'), 'fn fill', '; ---- below')
    src = {k: v for k, v in RAW.items() if k not in ('P-Type', 'Rattle')} | {'P-Type (core form)': ex('bench3.p'), 'P-Type (compact)': ex('bench_compact.p')}
    code = {k: re.sub(COMMENT.get(k.split(' (')[0], r'/\*.*?\*/|//[^\n]*'), '', v) for k, v in src.items()}
    return {k: {'tokens': len(re.findall(r'[A-Za-z_][A-Za-z_0-9.]*|0x[0-9a-fA-F]+|\d+|[^\sA-Za-z_0-9]', v)), 'lines': sum(1 for l in v.splitlines() if l.strip())} for k, v in code.items()}
if __name__ == '__main__':
    if '--json' in sys.argv: print(json.dumps(words(), indent=1)); sys.exit()
    code = {k: layout(k, v) for k, v in RAW.items()}
    total = count(code); parts = {}
    for k, v in code.items():
        s = split(v); n = count(s); parts[k] = {f: n[f]['o200k'] for f in n}
    R = {k: dict(total[k], chars=len(re.sub(r'\s+', ' ', code[k])), lines=code[k].count('\n'), by_kernel=parts[k]) for k in code}
    json.dump(R, open(os.path.join(H, 'tokens.json'), 'w'), indent=1)
    if '--show' in sys.argv: print(code[sys.argv[sys.argv.index('--show') + 1]])
    for k, v in sorted(R.items(), key=lambda x: x[1]['o200k']):
        print(f"{k:11} o200k {v['o200k']:5} ({v['o200k'] / R['C']['o200k']:.2f}x C)  cl100k {v['cl100k']:5}  chars {v['chars']:5}  lines {v['lines']:4}  {v['by_kernel']}")
