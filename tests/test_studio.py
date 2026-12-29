"""P-Type Studio (studio/): the facts match the source, and every check catches a change planted to fail it.

Needs no git and no network. The speed check is tested on made-up timings, because real ones need a quiet machine.
"""
import contextlib, glob, io, json, os, re, shutil, sys, tempfile, threading, urllib.error, urllib.request
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); sys.path.insert(0, ROOT)
from studio import facts as F, prove as P, score as S, changes as C, cli

n = 0
def check(ok, what):
    global n
    if not ok: print('FAIL:', what); sys.exit(1)
    n += 1


# ---- facts
x = F.facts()
have = {f['file'] for p in x['parts'] for f in p['files']}
check(have == {'compiler/' + os.path.basename(p) for p in glob.glob(ROOT + '/compiler/*.py')}, 'a compiler file is missing from PARTS in studio/facts.py: ' + str(have ^ {'compiler/' + os.path.basename(p) for p in glob.glob(ROOT + '/compiler/*.py')}))
check([p['id'] for p in x['parts'] if p['protected']] == ['verify'], 'the verifier is the protected part')
check(len(x['family']) == 13, 'thirteen sisters')
pc = [f for f in x['functions'] if f['file'] == 'selfhost/pc.p']
src = open(ROOT + '/selfhost/pc.p').read()
check(len(pc) == len(re.findall(r'^fn ', src, re.M)) and all(f.get('bytes') for f in pc), 'every function of pc.p is found and compiled')
check(all(src.splitlines()[f['line'] - 1].startswith('fn ' + f['name']) for f in pc), 'line numbers point at the functions')
check('main' in next(f for f in pc if f['name'] == 'pass2')['callers'], 'callers are the reverse of calls')
fib = F.lens('examples/bench3.p', 'fib')
check(fib['source'][0].startswith('fn fib') and fib['source'][-1] == 'endfn', 'the source is the whole function')
check(any(s['line'] == 30 and 'fib(' in s['text'] for s in fib['steps']), 'a step knows the line it came from')
if x['disassembler']:
    check(any(m['text'] == 'call fib' and fib['steps'][m['step']]['line'] == 30 for m in fib['machine']), 'machine code leads back to the same line')
    ats = [m['at'] for m in fib['machine']]
    check(ats == sorted(set(ats)) and ats[0] == 0, 'the machine code is in order')
    rows = [dict(at=0, text='jmp +0x8', to=8), dict(at=4, text='nop'), dict(at=8, text='ret')]
    check(F.dead_ranges(rows, 9) == [[4, 8]], 'code after a jump that nothing reaches is dead')
json.dumps(x)

# ---- the page and the server
with tempfile.TemporaryDirectory() as T:
    with contextlib.redirect_stdout(io.StringIO()): cli.export(T + '/s.html')
    page = open(T + '/s.html').read()
    check('window.FACTS=' in page and 'src="app.js"' not in page and 'href="style.css"' not in page, 'the export is one file')
    check(page.count('</script>') == 2, 'no text from the source can end the script early')
srv = cli.http.server.ThreadingHTTPServer(('127.0.0.1', 0), cli.Handler); threading.Thread(target=srv.serve_forever, daemon=True).start()
def get(path, host=None):
    r = urllib.request.Request(f'http://127.0.0.1:{srv.server_port}{path}', headers={'Host': host} if host else {})
    try:
        with urllib.request.build_opener(urllib.request.ProxyHandler({})).open(r) as a: return a.status, a.read()
    except urllib.error.HTTPError as e: return e.code, e.read()
check(get('/')[0] == 200 and get('/app.js')[0] == 200 and get('/api/stamp')[0] == 200, 'the server answers')
check(json.loads(get('/api/fn?file=examples/bench3.p&name=fib')[1])['bytes'] == fib['bytes'], 'one function over the server')
check(json.loads(get('/api/fn?file=lib/lm.p&name=' + F.scan_p('lib/lm.p')['functions'][0]['name'])[1]).get('why'), 'a library that needs its program still shows its source')
check(get('/api/fn?file=../../etc/passwd&name=x')[0] == 404 and get('/../compiler/pcore.py')[0] == 404, 'only P-Type files are served')
check(get('/api/facts', 'evil.example')[0] == 403, 'another site cannot read it through a renamed host')
srv.shutdown()

# ---- the checks, each against a change planted to fail it
IGNORE = shutil.ignore_patterns('.git', '__pycache__', 'img', 'graphics', 'brand')
def planted(T, name, *edits):
    d = os.path.join(T, name); shutil.copytree(ROOT, d, ignore=IGNORE)
    for f, a, b in edits:
        p = os.path.join(d, f); s = open(p).read()
        if a not in s: print(f'FAIL: nothing to plant in {f}: {a!r}'); sys.exit(1)
        open(p, 'w').write(s.replace(a, b, 1))
    return d
state = lambda r: r[0]
with tempfile.TemporaryDirectory() as T:
    old = planted(T, 'old')
    ver = planted(T, 'verifier', ('compiler/pcore.py', "        raise PError(f\"fn {nm}, instr {i}: {msg}\")", "        return None"))
    check(state(P.check_guard(ver, old, 'improve')) == 'fail', 'guard: a weaker verifier')
    check(state(P.check_guard(ver, old, 'protected')) == 'pass', 'guard: the same as a change of its own')
    both = planted(T, 'both', ('compiler/pcore.py', "        raise PError(f\"fn {nm}, instr {i}: {msg}\")", "        return None"), ('compiler/popt.py', 'PEEL = False', 'PEEL = True'))
    check(state(P.check_guard(both, old, 'protected')) == 'fail', 'guard: a protected change mixed with another')
    vm = planted(T, 'vm', ('compiler/pcore.py', "def _norm(x, ty):", "def _norm(x, ty):\n    x += 0"))
    check(P.core_hash(vm) == P.core_hash(old) or state(P.check_guard(vm, old, 'improve')) == 'fail', 'guard: helpers count when the trusted functions use them')
    note = planted(T, 'note', ('compiler/pcore.py', 'import struct, sys, re, difflib', 'import struct, sys, re, difflib   # a comment'))
    check(state(P.check_guard(note, old, 'improve')) == 'pass', 'guard: a comment is not a change to the verifier')
    judge = planted(T, 'judge', ('tests/test_opt.py', "'COUNT', 300", "'COUNT', 3"))
    check(state(P.check_guard(judge, old, 'improve')) == 'fail', 'guard: an easier test')
    easy = planted(T, 'easy', ('studio/prove.py', 'NOISE = 0.03', 'NOISE = 0.9'))
    check(state(P.check_guard(easy, old, 'improve')) == 'fail', 'guard: an easier check')

    keep = P.suites; P.suites = lambda d: ['test_float'] if d.endswith('nosuite') else ['test_core', 'test_float']
    wrong = planted(T, 'wrong', ('compiler/popt.py', "'rotl', 'rotr') and v == 0: return ('set', d, a)", "'rotl', 'rotr') and v == 0: return ('set', d, ('i', 0))"))
    bad = planted(T, 'bad', ('compiler/px86.py', 'def compile_module(mod, info', 'def compile_module(*a, **k):\n    raise SystemExit(3)\n\n\ndef was(mod, info'))
    r = P.check_tests(bad, old, 2); check(state(r) == 'fail', 'tests: a back end that does not work')
    check(state(P.check_tests(planted(T, 'nosuite'), old, 2)) == 'fail', 'tests: a removed suite')
    check(state(P.check_tests(old, old, 2)) == 'pass', 'tests: an unchanged tree passes')
    P.suites = keep

    stale = planted(T, 'stale', ('selfhost/pc.p', 'const INLMIN 8', 'const INLMIN 4'))
    check(state(P.check_rebuild(stale)) == 'fail', 'rebuild: a source its seed was not built from')
    check(state(P.check_rebuild(old)) == 'pass', 'rebuild: the real one')

    align = planted(T, 'align', ('compiler/px86.py', 'FN_ALIGN = 16', 'FN_ALIGN = 32'))
    check(state(P.check_same_output(align, old, 'reorganise')) == 'fail', 'output: reorganising must not change a byte')
    check(state(P.check_same_output(align, old, 'improve')) == 'pass', 'output: an improvement may')
    std = planted(T, 'std', ('std/hash.p', 'ret h', 'ret 0') if 'ret h' in open(ROOT + '/std/hash.p').read() else ('std/sort.p', 'add', 'sub'))
    check(state(P.check_same_output(std, old, 'reorganise')) == 'fail', "output: the library's own programs count")
    name = planted(T, 'name', ('compiler/popt.py', 'def pow2(v): return v > 0 and v & (v - 1) == 0', 'def pow2(value): return value > 0 and value & (value - 1) == 0'))
    check(state(P.check_same_output(name, old, 'reorganise')) == 'pass', 'output: renaming changes nothing')
    check(state(P.check_same_output(bad, old, 'improve')) == 'fail', 'output: a compiler that stops')

    check(state(P.check_stress(wrong, 3)) == 'fail', 'stress: an optimiser that gives wrong answers')

    # speed: 5% slower twice is slower; once is noise; the same machine code is never slower
    real = S.measure
    def fake(first, second, same=()):
        calls = []
        def m(trees, runs, kernels=S.KERNELS, log=None):
            f = first if not calls else second; calls.append(1); nt = S.Notes(base={}, candidate={})
            nt.code = {t: {(w, k): k if (w, k) in same else t for w in ('ref', 'pc') for k in kernels} for t in trees}
            return {t: {k: dict(C=100, ref=100 * (f if t == 'candidate' and k == 'fib' else 1), pc=100) for k in kernels} for t in trees}, nt
        return m
    for first, second, same, kind, want in ((1.05, 1.05, (), 'extend', 'fail'), (1.05, 1.0, (), 'extend', 'pass'), (1.05, .97, (), 'extend', 'pass'), (1.05, 1.05, (('ref', 'fib'),), 'extend', 'pass'), (.8, .8, (), 'improve', 'pass'), (.99, .99, (), 'improve', 'fail'), (.8, .8, (('ref', 'fib'),), 'improve', 'fail')):
        S.measure = fake(first, second, same)
        check(state(P.check_speed(old, old, kind, 1)) == want, f'speed: {first} then {second}, same code {same}, {kind}')
    S.measure = real

    # ---- changes: nothing is put forward without a proof of exactly these files
    C.DIR = T + '/changes'; C.fingerprint = lambda: 'now'
    def refused(*a):
        try: C.main(list(a))
        except SystemExit: return True
        return False
    out, sys.stdout = sys.stdout, open(os.devnull, 'w')
    try:
        C.main(['new', 'A test', '--kind', 'improve', '--why', 'because'])
        r = [refused('new', 'No reason', '--kind', 'improve'), refused('ready', '1')]
        c = C.load(1); full = [dict(id=k, state='pass', line='') for k in P.TITLES]
        for proof in (dict(ok=False, content='now', checks=full), dict(ok=True, content='before', checks=full), dict(ok=True, content='now', checks=full[1:])):
            c['proof'] = proof; C.save(c); r.append(refused('ready', '1'))
        c['proof'] = dict(ok=True, content='now', checks=full); C.save(c)
        r += [refused('ready', '1', '--pr', 'javascript:alert(1)'), not refused('ready', '1', '--pr', 'https://github.com/a/b/pull/1'), C.load(1)['state'] == 'proved']
    finally: sys.stdout = out
    check(all(r), f'a change needs a reason, a passing, complete and current proof, and a real link: {r}')
check(any('Loop rotation' in e['what'] for e in C.similar('move the loop exit test to the bottom')), 'past experiments are found')
print(f'studio: {n} checks ok')
