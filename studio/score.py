"""The scoreboard: six programs, built by gcc -O2 and by both P-Type compilers, run in turns so all of them face the
same machine load. Every answer is compared. One line per measured version goes into studio/data/scores.jsonl.

    p studio score [--runs N] [--tree DIR ...] [--save]

`ref` is the reference compiler (Python), `pc` is the self-hosted one that builds NeOS.
"""
import hashlib, json, math, os, platform, re, struct, subprocess, sys, tempfile, datetime
from .facts import ROOT, git

KERNELS = ['hash', 'fib', 'sieve', 'sha', 'qsort', 'matmul']
TITLES = dict(hash='Hashing', fib='Recursion', sieve='Sieve', sha='SHA-256', qsort='Sorting', matmul='Matrix')
STEP = '''      for j p n i
        st8 s j 1
      end
'''
# pc only takes a constant loop step, so for pc the same loop is spelled out
STEP_PC = '''      j = add p 0
      while ult j n
        st8 s j 1
        j = add j i
      end
'''


def _hexes(tree, f):
    return [int(x, 16) for x in open(os.path.join(tree, 'examples', f)).read().split(',') if x.strip()]


def pc_program(k, src, tree=ROOT):
    """bench3.p plus a main for pc: the same work and the same answer as bench/pith/loader.c"""
    decl = setup = ''; after = '  r = add r 0\n'
    if k == 'hash':
        decl, setup = 'static B 67108864\n', '  b = static B\n  call fill b\n'
        run = '  r = 0xcbf29ce484222325\n  for k 0 4\n    r = call fnv b r\n  end\n'
    elif k == 'fib': run = '  r = call fib 38\n'
    elif k == 'sieve': decl, setup, run = 'static B 50000000\n', '  b = static B\n', '  r = call sieve b\n'
    elif k == 'sha':
        decl, setup = 'static B 33554432\nstatic CTX 544\n', '  b = static B\n  call fill b\n  c = static CTX\n'
        for i, v in enumerate(_hexes(tree, 'sha256_h.txt')): setup += f'  st32 c {i} {v}\n'
        for i, v in enumerate(_hexes(tree, 'sha256_k.txt')): setup += f'  st32 c {72 + i} {v}\n'
        run, after = '  call sha256 c b\n', '  r = ld32 c 0\n  r = shl r 32\n  x = ld32 c 1\n  r = or r x\n'
    elif k == 'qsort':
        decl, setup, run = 'static B 16000000\n', '  b = static B\n  call fill64 b\n', '  call qsort b 0 1999999\n'
        after = '  r = ld64 b 0\n' + ''.join(f'  x = ld64 b {i}\n  x = mul x {m}\n  r = add r x\n' for i, m in ((500000, 3), (1000000, 5), (1999999, 7)))
    else:
        n = 384 * 384
        decl, setup = f'static B {24 * n}\n', f'  b = static B\n  w = slice b 0 {16 * n}\n  call fill64 w\n'
        run, after = '  call matmul b 384\n', f'  r = 0\n  for i {2 * n} {3 * n}\n    x = ld64 b i\n    r = add r x\n  end\n'
    clock = lambda t: f'  syscall 228 1 {t}\n'
    return ('static T0 16\nstatic T1 16\nstatic OUTB 16\n' + decl + src.replace(STEP, STEP_PC) +
            '\nfn main -> i64 !os\n  t0 = static T0\n  t1 = static T1\n  o = static OUTB\n' + setup + clock('t0') + run + clock('t1') + after +
            '  st64 o 0 r\n  a = ld64 t0 0\n  d = ld64 t1 0\n  d = sub d a\n  d = mul d 1000000000\n  a = ld64 t1 1\n  d = add d a\n'
            '  a = ld64 t0 1\n  d = sub d a\n  st64 o 1 d\n  syscall 1 1 o\n  ret 0\nendfn\n')


class Notes(dict):
    code = None       # {version: {(compiler, kernel): hash of the machine code}}


def build(tree, d, kernels=KERNELS):
    """builds the programs of one checkout into d; returns {(compiler, kernel): command} and what could not be built"""
    os.makedirs(d, exist_ok=True); cmds, missing = {}, {}
    # always today's programs, so only the compiler differs between versions
    bench = os.path.join(ROOT, 'examples', 'bench3.p'); src = open(bench).read()
    r = subprocess.run([sys.executable, os.path.join(tree, 'bin', 'p'), 'build', bench, '--target', 'x86_64', '-o', os.path.join(d, 'bench.bin')], capture_output=True, text=True)
    if r.returncode: missing['ref'] = (r.stdout + r.stderr)[-200:]
    else:
        for k in kernels: cmds['ref', k] = ['../loader', k]
    pc = os.path.join(tree, 'bootstrap', 'pc-x86_64')
    for k in kernels:
        if not os.path.exists(pc): missing['pc'] = 'no self-hosted compiler'; break
        try: r = subprocess.run([pc], input=pc_program(k, src).encode(), capture_output=True, timeout=60)
        except (OSError, subprocess.TimeoutExpired) as e: missing['pc ' + k] = str(e); continue
        if r.returncode or not r.stdout: missing['pc ' + k] = r.stderr.decode()[-200:] or f'exit {r.returncode}'; continue
        out = os.path.join(d, 'pc_' + k); open(out, 'wb').write(r.stdout); os.chmod(out, 0o755)
        cmds['pc', k] = [out]
    return cmds, missing


def run_one(who, cmd, cwd):
    r = subprocess.run(cmd, cwd=cwd, capture_output=True)
    if r.returncode: raise RuntimeError(f'{cmd} exited {r.returncode}')
    if who == 'pc':
        v, ns = struct.unpack('<Qq', r.stdout); return v, ns / 1e6
    _, v, ms = r.stdout.split(); return int(v) & (1 << 64) - 1, float(ms)


def measure(trees, runs=9, kernels=KERNELS, log=lambda *_: None):
    """trees: {name: checkout}. Returns {name: {kernel: {C, ref, pc}}} in ms, the best of `runs`, and the notes."""
    if not (sys.platform.startswith('linux') and platform.machine() == 'x86_64'): raise RuntimeError('speed is measured on Linux x86-64 only')
    with tempfile.TemporaryDirectory() as T:
        for out, src in (('c', 'bench/c/bench.c'), ('loader', 'bench/pith/loader.c')):
            subprocess.run(['gcc', '-O2', '-w', '-o', os.path.join(T, out), os.path.join(ROOT, src)], check=True, capture_output=True)
        built, notes = {}, Notes(); notes.code = {}
        for i, (n, t) in enumerate(trees.items()):
            d = os.path.join(T, str(i)); cm, notes[n] = build(t, d, kernels); built[n] = (d, cm)
            digest = lambda p: hashlib.sha256(open(p, 'rb').read()).hexdigest()
            notes.code[n] = {(w, k): digest(os.path.join(d, 'bench.bin') if w == 'ref' else c[0]) for (w, k), c in cm.items()}
        res = {n: {k: {} for k in kernels} for n in trees}
        for k in kernels:
            best, answers = {}, {}
            for _ in range(runs):
                jobs = [(('C', None), 'C', [os.path.join(T, 'c'), k], T)]
                jobs += [((who, n), who, cm[who, k], d) for n, (d, cm) in built.items() for who in ('ref', 'pc') if (who, k) in cm]
                for key, who, cmd, cwd in jobs:
                    v, ms = run_one(who, cmd, cwd); best[key] = min(best.get(key, 1e9), ms); answers[key] = v
            if len(set(answers.values())) != 1: raise AssertionError(f'{k}: the answers differ: {answers}')
            for n in trees:
                res[n][k] = {'C': round(best['C', None], 1), **{w: round(best[w, n], 1) for w in ('ref', 'pc') if (w, n) in best}}
            log(k, {n: res[n][k] for n in trees})
    return res, notes


def gap(ms, who):
    """geometric mean of time against C over the programs `who` ran, or None unless it ran all of them"""
    r = [v[who] / v['C'] for v in ms.values() if who in v]
    return round(math.exp(sum(map(math.log, r)) / len(r)), 3) if r and len(r) == len(ms) else None


def tokens():
    r = subprocess.run([sys.executable, os.path.join(ROOT, 'tools', 'token_count.py'), '--json'], capture_output=True, text=True)
    return {k: v['tokens'] for k, v in json.loads(r.stdout).items()} if r.returncode == 0 else {}


def record(tree, ms, notes, runs, session):
    pc = os.path.join(tree, 'bootstrap', 'pc-x86_64')
    v = os.path.join(tree, 'VERSION')
    return dict(measured=session, commit=git('rev-parse', '--short', 'HEAD', cwd=tree), date=git('show', '-s', '--format=%cs', 'HEAD', cwd=tree),
                version=open(v).read().strip() if os.path.exists(v) else None, runs=runs, ms=ms, gap_ref=gap(ms, 'ref'), gap_pc=gap(ms, 'pc'),
                pc_bytes=os.path.getsize(pc) if os.path.exists(pc) else None, missing=notes)


def main(args):
    runs = int(args[args.index('--runs') + 1]) if '--runs' in args else 9
    trees = [args[i + 1] for i, a in enumerate(args) if a == '--tree'] or [ROOT]
    session = datetime.datetime.now(datetime.timezone.utc).strftime('%Y-%m-%dT%H:%MZ')
    res, notes = measure({t: t for t in trees}, runs, log=lambda *a: print(*a, flush=True))
    recs = [record(t, res[t], notes[t], runs, session) for t in trees]
    recs[-1]['tokens'] = tokens()
    for r in recs: print(f"{r['commit']} {r['date']}  reference {r['gap_ref']}x C, pc {r['gap_pc']}x C  {r['missing'] or ''}")
    if '--save' in args:
        with open(os.path.join(ROOT, 'studio', 'data', 'scores.jsonl'), 'a', encoding='utf-8') as f:
            for r in recs: f.write(json.dumps(r) + '\n')
    return 0
