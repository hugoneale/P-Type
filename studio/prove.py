"""Proof: every check on a change, in one run, on a private copy.

    p studio prove [--base REF] [--kind reorganise|improve|extend|protected] [--runs N] [--stress S] [--no-speed]

The candidate is this checkout as it stands (committed or not); the base is REF (default: where this branch left main).
Both are copied out first, so the checks never touch your files. A check answers pass, fail or skip, and a skip is
always shown as a skip.
"""
import concurrent.futures as cf, datetime, hashlib, ast, json, os, re, shutil, subprocess, sys, tempfile, time
from .facts import ROOT, git

KINDS = ('reorganise', 'improve', 'extend', 'protected')
# the parts of pcore.py that decide what may run: the binary decoder, the verifier and the reference machine
CORE = ('compiler/pcore.py', ('verify', 'decode', 'run_vm'))        # these and every function of the file they use
# files that say whether a change is good. pc.p checks programs too, but its checks are held by tests/test_selfhost.py
JUDGES = ('tests/', 'bench/', 'tools/bench_c.py', 'tools/token_count.py', 'examples/bench3.p', 'examples/bench_compact.p', 'examples/sha256_', 'studio/prove.py', 'studio/score.py')
NOISE = 0.03          # a difference below this is not a result on a shared machine
NEEDS = dict(test_a64='qemu-aarch64', test_a64_bare='qemu-system-aarch64')
SUITES = re.compile(r'for t in ([a-z0-9_ ]+); do')


def sh(cmd, cwd, timeout=900, **k):
    return subprocess.run(cmd, cwd=cwd, capture_output=True, text=True, timeout=timeout, **k)


# ------------------------------------------------------------------ the two copies
def copies(base, T):
    """(candidate dir, base dir): the candidate has uncommitted and new files too, but nothing git ignores"""
    cand, old = os.path.join(T, 'candidate'), os.path.join(T, 'base')
    names = subprocess.run(['git', 'ls-files', '-z', '--cached', '--others', '--exclude-standard'], cwd=ROOT, capture_output=True, check=True).stdout.decode().split('\0')
    for n in filter(None, names):
        s = os.path.join(ROOT, n)
        if os.path.isfile(s):
            os.makedirs(os.path.dirname(os.path.join(cand, n)), exist_ok=True); shutil.copy2(s, os.path.join(cand, n))
    os.makedirs(old)
    p = subprocess.Popen(['git', 'archive', base], cwd=ROOT, stdout=subprocess.PIPE)
    subprocess.run(['tar', 'x', '-C', old], stdin=p.stdout, check=True)
    if p.wait(): raise SystemExit(f'studio: no such version: {base}')
    return cand, old


def tree_files(d):
    out = {}
    for r, ds, fs in os.walk(d):
        ds[:] = [x for x in ds if x not in ('__pycache__', '.git')]
        for f in fs:
            p = os.path.join(r, f); out[os.path.relpath(p, d).replace(os.sep, '/')] = hashlib.sha256(open(p, 'rb').read()).hexdigest()
    return out


def content(d):
    """a fingerprint of a copy, without the Studio's own records"""
    return hashlib.sha256(json.dumps(sorted((k, v) for k, v in tree_files(d).items() if not k.startswith(('studio/changes/', 'studio/data/')))).encode()).hexdigest()[:16]


def changed(cand, old):
    a, b = tree_files(old), tree_files(cand)
    return sorted(k for k in a.keys() | b.keys() if a.get(k) != b.get(k)), a, b


def core_hash(d):
    """a fingerprint of the trusted functions, everything they call in the same file and the tables of that file;
    layout and comments do not count"""
    p = os.path.join(d, CORE[0])
    if not os.path.exists(p): return None
    top = ast.parse(open(p, encoding='utf-8').read()).body
    defs = {n.name: n for n in top if isinstance(n, (ast.FunctionDef, ast.ClassDef))}
    todo, seen = list(CORE[1]), set()
    while todo:
        n = todo.pop()
        if n in seen or n not in defs: continue
        seen.add(n); todo += [x.id for x in ast.walk(defs[n]) if isinstance(x, ast.Name)]
    tables = [n for n in top if not isinstance(n, (ast.FunctionDef, ast.ClassDef, ast.Import, ast.ImportFrom)) and not (isinstance(n, ast.Expr) and isinstance(n.value, ast.Constant))]
    return hashlib.sha256('\n'.join([ast.dump(defs[n]) for n in sorted(seen & defs.keys())] + [ast.dump(n) for n in tables]).encode()).hexdigest()[:16]


# ------------------------------------------------------------------ checks. Each returns (state, one line, details)
def check_guard(cand, old, kind):
    files, a, _ = changed(cand, old)
    core = core_hash(cand) != core_hash(old)
    # a new test file only adds a judge; an edited or deleted one can move the goalposts
    judges = [f for f in files if f.startswith(JUDGES) and f in a]
    other = [f for f in files if not f.startswith(JUDGES) and f != CORE[0] and not f.startswith(('docs/', 'studio/', 'graphics/', 'brand/', 'CHANGELOG', 'README'))]
    d = dict(files=files, verifier_changed=core, tests_changed=judges)
    if kind == 'protected':
        if other: return 'fail', 'A protected change also touches: ' + ', '.join(other[:4]), d
        return 'pass', 'Only protected parts change, and they need your eyes', d
    if core: return 'fail', 'The verifier or the reference machine changed. That needs a separate, protected change', d
    if judges and kind != 'extend': return 'fail', 'Existing tests or benchmarks changed: ' + ', '.join(judges[:4]), d
    if judges: return 'pass', 'Verifier untouched. Existing tests were edited, so read them: ' + ', '.join(judges[:4]), d
    return 'pass', 'Verifier, tests and benchmarks untouched', d


def suites(d):
    m = SUITES.search(open(os.path.join(d, 'tests', 'run_all.sh')).read())
    names = m.group(1).split() + list(NEEDS)
    return names + sorted({f[:-3] for f in os.listdir(os.path.join(d, 'tests')) if re.fullmatch(r'test_\w+\.py', f)} - set(names))


def check_tests(cand, old, jobs):
    names, before = suites(cand), suites(old)
    gone = [s for s in before if s not in names]
    def one(t):
        if t in NEEDS and not shutil.which(NEEDS[t]): return t, 'skip', 'needs ' + NEEDS[t]
        try: r = sh([sys.executable, f'tests/{t}.py'], cand)
        except subprocess.TimeoutExpired: return t, 'fail', 'took longer than 15 minutes'
        lines = (r.stdout + r.stderr).strip().splitlines()
        return t, 'pass' if r.returncode == 0 else 'fail', '\n'.join(lines[-1:] if r.returncode == 0 else lines[-6:])
    with cf.ThreadPoolExecutor(jobs) as ex: res = list(ex.map(one, names))
    bad, skip = [t for t, s, _ in res if s == 'fail'], [t for t, s, _ in res if s == 'skip']
    part = [t for t, s, l in res if s == 'pass' and 'skipped (' in l]
    d = dict(suites=[dict(name=t, state=s, last=l) for t, s, l in res], removed=gone)
    if gone: return 'fail', 'Test suites were removed: ' + ', '.join(gone), d
    if bad: return 'fail', f'{len(bad)} of {len(res)} suites fail: ' + ', '.join(bad), d
    tail = (f'; not run here: {", ".join(skip)}' if skip else '') + (f'; {len(part)} skipped their boot part' if part else '')
    return 'pass', f'{len(res) - len(skip)} suites pass{tail}', d


def check_rebuild(cand):
    seed, src = os.path.join(cand, 'bootstrap', 'pc-x86_64'), open(os.path.join(cand, 'selfhost', 'pc.p'), 'rb').read()
    if not sys.platform.startswith('linux'): return 'skip', 'pc runs on Linux x86-64', {}
    r = subprocess.run([seed], input=src, capture_output=True, timeout=120)
    same = r.returncode == 0 and r.stdout == open(seed, 'rb').read()
    return ('pass', f'pc compiles its own source to the same {len(r.stdout):,} bytes', {}) if same else ('fail', 'pc does not rebuild itself: the seed and its source disagree', {})


def check_stress(cand, seconds):
    if not seconds: return 'skip', 'Turned off for this run', {}
    r = sh([sys.executable, 'tests/stress.py', str(seconds)], cand, timeout=seconds * 12 + 300)
    try: d = json.load(open(os.path.join(cand, 'tests', 'stress_results.json')))
    except (OSError, ValueError): d = {}
    if r.returncode or d.get('failures', 1): return 'fail', 'Broken or random programs got through: ' + (r.stdout + r.stderr).strip().splitlines()[-1][:160], d
    return 'pass', f"{d.get('A parser soup inputs', 0) + d.get('B mutants', 0):,} broken programs and {d.get('C optimiser VM comparisons', 0):,} random ones, no failures", d


OUTPUTS = r'''
import sys, os, json, glob, hashlib, subprocess
tree, corpus = sys.argv[1:]; sys.path.insert(0, os.path.join(tree, 'compiler'))
import pcli, px86, pa64, prv64, pcore
out = {}
h = lambda b: hashlib.sha256(b).hexdigest()[:16]
for p in sorted(glob.glob(corpus + '/examples/*.p') + glob.glob(corpus + '/std/*.p') + glob.glob(corpus + '/lib/*.p') + [corpus + '/selfhost/pc.p']):
    n = os.path.relpath(p, corpus)
    try: mod, d = pcli.front(p, keep_all=True); info = pcore.verify(mod)
    except Exception: continue
    for t, f in (('x86_64', lambda: px86.compile_module(mod, info, {}, 0, d['back'])[0]), ('aarch64', lambda: pa64.compile_module(mod, info, stack_limit=0)[0]), ('riscv64', lambda: prv64.compile_module(mod, info, stack_limit=0)[0])):
        try: out[n + ' ' + t] = h(f())
        except Exception as e: out[n + ' ' + t] = 'refused'
pc = os.path.join(tree, 'bootstrap', 'pc-x86_64')
for p in sorted(glob.glob(corpus + '/examples/bare/*.p') + [corpus + '/selfhost/pc.p']):
    try: r = subprocess.run([pc], stdin=open(p), capture_output=True, timeout=60); out[os.path.relpath(p, corpus) + ' pc'] = h(r.stdout) if r.returncode == 0 else 'refused'
    except OSError: pass
print(json.dumps(out))
'''


def check_same_output(cand, old, kind):
    """compile the base version's programs with both versions of both compilers and compare the bytes. To reorganise,
    the candidate's own programs must come out the same too; pc.p itself may differ, because its output is what counts"""
    runs = [(old, old), (cand, old)] + ([(cand, cand)] if kind == 'reorganise' else [])
    with cf.ThreadPoolExecutor(len(runs)) as ex: r = list(ex.map(lambda t: sh([sys.executable, '-c', OUTPUTS, *t], old), runs))
    for x in r:
        if x.returncode: return 'fail', 'The compiler stopped: ' + (x.stderr.strip() or 'no message').splitlines()[-1][:160], {}
    a, b, *own = (json.loads(x.stdout) for x in r)
    diff = {k for k in a.keys() | b.keys() if a.get(k) != b.get(k)}
    if own: diff |= {k for k in a.keys() | own[0].keys() if a.get(k) != own[0].get(k) and not k.startswith('selfhost/pc.p')}
    diff = sorted(diff)
    lost = [k for k in diff if a.get(k) not in (None, 'refused') and b.get(k) in (None, 'refused')]
    d = dict(compared=len(a), different=diff)
    if lost: return 'fail', f'{len(lost)} programs no longer compile: ' + ', '.join(lost[:3]), d
    if kind == 'reorganise':
        return ('fail', f'{len(diff)} compiled programs changed: ' + ', '.join(diff[:3]), d) if diff else ('pass', f'All {len(a)} compiled programs are the same, byte for byte', d)
    return 'pass', f'{len(diff)} of {len(a)} compiled programs changed' if diff else f'None of {len(a)} compiled programs changed', d


def check_speed(cand, old, kind, runs):
    """old and new in turns. The same machine code counts as the same speed, whatever the clock says, and a
    difference has to show again in a second, longer measurement before it counts."""
    from . import score
    trees = {'base': old, 'candidate': cand}
    res, notes = score.measure(trees, runs)
    if notes['candidate'] and not notes['base']: return 'fail', 'A benchmark no longer builds: ' + str(notes['candidate'])[:200], dict(missing=notes['candidate'])
    same = {(w, k) for w in ('ref', 'pc') for k in score.KERNELS if notes.code['base'].get((w, k)) == notes.code['candidate'].get((w, k))}
    delta = lambda r, k, w: r['candidate'][k][w] / r['base'][k][w] - 1
    pairs = [(k, w) for k in score.KERNELS for w in ('ref', 'pc') if w in res['base'][k] and w in res['candidate'][k]]
    again = sorted({k for k, w in pairs if (w, k) not in same and abs(delta(res, k, w)) > NOISE}, key=score.KERNELS.index)
    if again:
        second, _ = score.measure(trees, runs * 2, again)
    rows, faster, slower = [], [], []
    for k, w in pairs:
        g = 0.0 if (w, k) in same else delta(res, k, w)
        if abs(g) > NOISE:
            g2 = delta(second, k, w)
            g = min(g, g2, key=abs) if g * g2 > 0 else 0.0
        rows.append(dict(kernel=k, compiler=w, C=res['base'][k]['C'], before=res['base'][k][w], after=res['candidate'][k][w], same_code=(w, k) in same, change=round(g, 4)))
        if g < -NOISE: faster.append((g, k, w))
        if g > NOISE: slower.append((g, k, w))
    say = lambda x: ', '.join(f'{score.TITLES[k]} ({"pc" if w == "pc" else "reference"}) {abs(g):.0%}' for g, k, w in sorted(x, key=lambda t: -abs(t[0]))[:3])
    d = dict(runs=runs, noise=NOISE, rows=rows, gap={n: {w: score.gap(res[n], w) for w in ('ref', 'pc')} for n in res})
    if slower: return 'fail', 'Slower: ' + say(slower) + ('. Faster: ' + say(faster) if faster else ''), d
    if faster: return 'pass', 'Faster: ' + say(faster), d
    if len(same) == 2 * len(score.KERNELS): return ('fail' if kind == 'improve' else 'pass'), 'The benchmark programs are the same machine code as before', d
    return ('fail' if kind == 'improve' else 'pass'), f'No difference above {NOISE:.0%}, which is the noise', d


TITLES = dict(guard='Protected parts', tests='Tests', rebuild='Rebuilds itself', output='Compiled programs', stress='Hostile input', speed='Speed')


def prove(base=None, kind='improve', runs=9, stress=5, speed=True, jobs=None, only=None, log=print):
    if kind not in KINDS: raise SystemExit(f'studio: kind is one of {", ".join(KINDS)}')
    base = base or git('merge-base', 'HEAD', 'origin/main') or git('merge-base', 'HEAD', 'main') or 'HEAD'
    jobs = jobs or max(1, (os.cpu_count() or 2) - 1)
    t0, out = time.time(), []
    with tempfile.TemporaryDirectory(prefix='pstudio-') as T:
        cand, old = copies(base, T); proved = content(cand)
        files = changed(cand, old)[0]                       # before the checks write their own files into the copy
        def speed_check():
            if not speed: return 'skip', 'Turned off for this run', {}
            try: return check_speed(cand, old, kind, runs)
            except FileNotFoundError: return 'skip', 'needs gcc', {}
            except RuntimeError as e: return 'skip', str(e), {}
        # speed runs last and alone, so nothing else loads the machine while it measures
        for cid, f in (('guard', lambda: check_guard(cand, old, kind)), ('rebuild', lambda: check_rebuild(cand)), ('output', lambda: check_same_output(cand, old, kind)),
                       ('tests', lambda: check_tests(cand, old, jobs)), ('stress', lambda: check_stress(cand, stress)), ('speed', speed_check)):
            if only and cid not in only: continue
            t = time.time()
            try: s, line, d = f()
            except AssertionError as e: s, line, d = 'fail', str(e)[:300], {}
            out.append(dict(id=cid, title=TITLES[cid], state=s, line=line, seconds=round(time.time() - t, 1), details=d))
            log(f"{dict(**{'pass': 'ok  '}, fail='FAIL', skip='skip')[s]} {TITLES[cid]:18} {line}")
    return dict(kind=kind, base=git('rev-parse', '--short', base), commit=git('rev-parse', '--short', 'HEAD'), content=proved, files=len(files),
                when=datetime.datetime.now(datetime.timezone.utc).strftime('%Y-%m-%dT%H:%MZ'), seconds=round(time.time() - t0),
                ok=all(c['state'] != 'fail' for c in out), checks=out)


def main(args):
    opt = lambda n, d=None: args[args.index(n) + 1] if n in args else d
    r = prove(opt('--base'), opt('--kind', 'improve'), int(opt('--runs', 9)), float(opt('--stress', 5)), '--no-speed' not in args,
              only=opt('--only').split(',') if '--only' in args else None, log=(lambda *_: None) if '--json' in args else print)
    if '--json' in args: print(json.dumps(r, indent=1))
    else: print(('PROVED' if r['ok'] else 'NOT PROVED') + f" in {r['seconds']} s")
    if '--health' in args:
        full = {c['id']: c for c in r['checks']}
        with open(os.path.join(ROOT, 'studio', 'data', 'health.jsonl'), 'a') as f:
            f.write(json.dumps(dict(when=r['when'], commit=r['commit'], ok=r['ok'], checks=[{k: c[k] for k in ('id', 'title', 'state', 'line')} for c in full.values()])) + '\n')
    return 0 if r['ok'] else 1
