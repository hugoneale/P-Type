"""The self-hosted compiler turns a last self call whose result is added to something into a loop (`acclook` in selfhost/pc.p).

1. Random functions of that shape, and near misses of it, give the same answer as the reference VM.
2. The call is really gone: a depth that needed the whole stack before now runs, and a call that must stay still traps.
"""
import concurrent.futures as cf, multiprocessing, os, random, subprocess, sys, tempfile
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'compiler'))
import pcore

SEED = os.environ.get('PC') or os.path.join(ROOT, 'bootstrap', 'pc-x86_64')
TMP = tempfile.mkdtemp()
M64 = 2 ** 64 - 1
ACC = ('add', 'mul', 'xor', 'or', 'and')
OPS = ACC + ('sub',)
CASES, CALLS = 400, 6
ok = 0


def check(cond, what):
    global ok
    if not cond: print('FAIL:', what); sys.exit(1)
    ok += 1


def native(src, name):
    r = subprocess.run([SEED], input=src.encode(), capture_output=True)
    if r.returncode: return 'reject', r.stderr.decode()
    p = os.path.join(TMP, name)
    with open(p, 'wb') as f: f.write(r.stdout)
    os.chmod(p, 0o755)
    r = subprocess.run([p], capture_output=True, timeout=30); os.unlink(p)
    if r.returncode == -4: return 'trap', None
    return ('ok', [int.from_bytes(r.stdout[i:i + 8], 'little') for i in range(0, len(r.stdout), 8)]) if r.returncode == 0 else ('exit', r.returncode)


def main_of(calls):
    L = [f'static OUTB {8 * len(calls)}', 'fn main -> i64 !os', '  b = static OUTB']
    for i, a in enumerate(calls): L += [f'  r = call f {" ".join(map(str, a))}', f'  st64 b {i} r']
    return '\n'.join(L + [f'  syscall 1 1 b', '  ret 0', 'endfn', ''])


def gen(r):
    """-> source of f, number of parameters. The first parameter counts down, so it always ends"""
    np = r.randrange(1, 7); P = ['n'] + [f'p{i}' for i in range(1, np)]
    val = lambda vs: r.choice(vs) if r.random() < .75 else str(r.randrange(-60, 60))
    expr = lambda vs: f'{r.choice(OPS)} {r.choice(vs)} {val(vs)}'
    L, vs, helper = [], list(P), ''
    if r.random() < .3:
        helper = 'fn g a:i64 -> i64\n' + r.choice(['  r = mul a 3\n', '  r = a\n  for i 0 3\n    r = xor r i\n    r = add r a\n  end\n']) + '  ret r\nendfn\n'
    L += [f'  if lt n {r.randrange(1, 4)}'] + ([f'    q = {expr(vs)}', '    ret q'] if r.random() < .6 else [f'    ret {val(vs)}']) + ['  end']
    if r.random() < .35: L += [f'  if eq {r.choice(P)} {r.randrange(0, 6)}', f'    q = {expr(vs)}', '    ret q', '  end']
    for i in range(r.randrange(0, 9)):                      # enough values that some have no register
        L.append(f'  t{i} = {expr(vs)}'); vs.append(f't{i}')
    if r.random() < .3:
        L += ['  for i 0 3', f'    if eq i {r.randrange(1, 5)}', f'      ret {r.choice(vs)}', '    end'] * (r.random() < .5) or ['  for i 0 3']
        L += [f'    {r.choice(vs[1:] or ["n0"])} = {expr(vs + ["i"])}', '  end']
    if 'n0' in ' '.join(L): L.insert(0, '  n0 = 5')
    k = r.random()
    if k < .35: L += [f'  u = sub n {r.randrange(1, 3)}', f'  y = call f u {" ".join(val(vs) for _ in P[1:])}'.rstrip()]
    elif k < .55 and helper: L.append(f'  y = call g {r.choice(vs)}')
    elif k < .7: L.append(f'  y = {r.choice(P)}')           # what is added is a parameter that the jump overwrites
    else: L.append(f'  y = {expr(vs)}')
    vs.append('y')
    L.append(f'  m = sub n {r.randrange(1, 4)}')
    args = [r.choice(P[1:]) if r.random() < .5 else val(vs) for _ in P[1:]]      # often a permutation of the parameters
    L.append(f'  x = call f m {" ".join(args)}'.rstrip())
    miss = r.random()
    if miss < .06: L.append(f'  y = {expr(vs)}')            # near misses: something between, the wrong operation, twice the result
    op = 'sub' if .06 < miss < .12 else r.choice(ACC)
    a, b = ('y', 'x') if r.random() < .5 else ('x', 'y')
    if .12 < miss < .18: a = b = 'x'
    if .18 < miss < .24: a, b = r.choice([('x', '7'), ('x', '-3')])
    d = r.choice(['z', 'x', 'y'])
    L.append(f'  {d} = {op} {a} {b}')
    L.append('  ret ' + (d if miss < .9 else r.choice([d, 'y', 'n'])))
    return helper + 'fn f ' + ' '.join(f'{p}:i64' for p in P) + ' -> i64\n' + '\n'.join(L) + '\nendfn\n', np


def one(seed):
    r = random.Random(seed); f, np = gen(r)
    mod = pcore.parse(f + main_of([[1] * np])); pcore.verify(mod)
    calls, want = [], []
    for _ in range(CALLS * 3):
        a = [r.randrange(-2, 14)] + [r.choice([r.randrange(0, 9), r.randrange(-2 ** 40, 2 ** 40)]) for _ in range(np - 1)]
        try: v = pcore.run_vm(mod, 'f', [x & M64 for x in a], fuel=300_000, depth_limit=200) & M64
        except pcore.PError: continue                        # too long for the VM
        except pcore.PTrap: continue
        calls.append(a); want.append(v)
        if len(calls) == CALLS: break
    if not calls: return None
    got = native(f + main_of(calls), f'c{seed}')
    return got == ('ok', want), f'case {seed}: self-hosted {got}, VM {want}, calls {calls}\n{f}'


# processes, not threads: a thread that starts a program while another writes one gets "text file busy"
with cf.ProcessPoolExecutor(min(4, os.cpu_count() or 1), multiprocessing.get_context('fork')) as ex:
    done = [x for x in ex.map(one, range(CASES), chunksize=10) if x]
for good, what in done: check(good, what)
check(len(done) > CASES * .9, f'only {len(done)} of {CASES} random functions could be compared')

# the call is gone: 50 million levels fit no stack. Both orders, every operation, against the same sum made by a loop
DEEP = 50_000_000
for op in ACC:
    start = {'mul': 1, 'and': M64}.get(op, 0)
    for order in ('y x', 'x y'):
        rec = f'fn f n:i64 -> i64\n  if lt n 1\n    ret 9\n  end\n  y = or n 1\n  m = sub n 1\n  x = call f m\n  z = {op} {order}\n  ret z\nendfn\n'
        loop = f'fn f n:i64 -> i64\n  s = 9\n  for i 1 n\n    y = or i 1\n    s = {op} s y\n  end\n  y = or n 1\n  s = {op} s y\n  ret s\nendfn\n'
        a, b = (native(s + main_of([[DEEP]]), 'deep') for s in (rec, loop))
        check(a[0] == 'ok' and a == b, f'deep {op} {order}: {a}, a loop gives {b}')

# what must stay a call still ends in the stack check
for body, why in (('  z = sub y x\n  ret z', 'the order of sub matters'), ('  z = add x x\n  ret z', 'the result is used twice'), ('  z = add y x\n  z = mul z 3\n  ret z', 'more happens after the add')):
    r = native(f'fn f n:i64 -> i64\n  if lt n 1\n    ret 9\n  end\n  y = or n 1\n  m = sub n 1\n  x = call f m\n{body}\nendfn\n' + main_of([[DEEP]]), 'deep')
    check(r[0] == 'trap', f'{why}: {r}')

# a function with no other way out never ends: it stays a call and runs into the stack check, it does not turn into a loop that hangs
for op in ACC:
    r = native(f'fn f n:i64 -> i64\n  x = call f n\n  z = {op} x 1\n  ret z\nendfn\n' + main_of([[1]]), 'deep')
    check(r[0] == 'trap', f'endless recursion with {op} must trap: {r}')

print(f'pc_accum: {ok} checks ok ({len(done)} random functions)')
