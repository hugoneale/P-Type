"""Floating point in pc (selfhost/pc.p), checked against the reference.

1. Float literals: pc turns the text into bits with whole numbers only; every literal must give the bits Python gives.
2. Every float operation on awkward and random bit patterns gives what the reference VM gives, NaN and traps included.
3. examples/float.p and a program that mixes whole-number and float operations on one value.
"""
import os, random, struct, subprocess, sys, tempfile
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'compiler'))
import pcore

SEED = os.path.join(ROOT, 'bootstrap', 'pc-x86_64')
TMP = tempfile.mkdtemp()
ok = 0
M = 2**64 - 1


def check(cond, what, more=''):
    global ok
    if not cond:
        print('FAIL:', what, more); sys.exit(1)
    ok += 1


def build(src):
    r = subprocess.run([SEED], input=src.encode(), capture_output=True)
    return r.returncode, r.stdout, r.stderr.decode()


def run(elf):
    path = os.path.join(TMP, 'a.out')
    with open(path, 'wb') as f: f.write(elf)
    os.chmod(path, 0o755)
    r = subprocess.run([path], capture_output=True, timeout=30)
    return r.returncode, r.stdout


def many(bodies):
    """bodies: the lines of functions f0.. that give an i64. Returns what each gives when built by pc."""
    src = ''.join('fn f%d -> i64\n%s\nendfn\n' % (i, b) for i, b in enumerate(bodies))
    src += 'static OUTB %d\nfn main -> i64 !os\n  b = static OUTB\n' % (8 * len(bodies))
    src += ''.join('  r = call f%d\n  st64 b %d r\n' % (i, i) for i in range(len(bodies)))
    src += '  syscall 1 1 b\n  ret 0\nendfn\n'
    rc, elf, err = build(src)
    check(rc == 0, 'pc builds the program', err)
    rc, out = run(elf)
    check(rc == 0 and len(out) == 8 * len(bodies), 'the program runs', rc)
    return src, list(struct.unpack('<%dQ' % len(bodies), out))


def f64bits(x): return struct.unpack('<Q', struct.pack('<d', x))[0]
def f32bits(x): return struct.unpack('<I', struct.pack('<f', pcore._to_f32(x)))[0]


rng = random.Random(7)

# 1. literals
lits = ['0.0', '-0.0', '1.0', '0.5', '-104.0', '3.141592653589793', '0.1', '0.2', '0.3', '1e0', '1E3', '1e+3', '1.5e-10', '2.5f',
        '0.00000000019082149292705877', '123456789012345678901234567890.0', '9007199254740993.0', '9007199254740995.0',
        '9007199254740992.5', '9007199254740993.5', '1.7976931348623157e308', '1.7976931348623158e308', '1.7976931348623159e308',
        '1e308', '1e309', '1e400', '1e5000', '4.9e-324', '5e-324', '2.4703282292062327e-324', '2.4703282292062328e-324',
        '2.47e-324', '7.4e-324', '2.2250738585072014e-308', '2.2250738585072011e-308', '2.225073858507201e-308', '1e-400',
        '1e-5000', '0.000000000000000000000000000001', '8.41e21', '5e22', '1e23', '6.02214076e23', '1.0e-7', '100.',
        '4503599627370496.5', '4503599627370497.5', '0.9999999999999999', '0.99999999999999994', '0.99999999999999995',
        '17976931348623157' + '0' * 292 + '.0', '0.' + '0' * 320 + '49', '0.' + '0' * 323 + '25', '0.' + '0' * 323 + '24']
for _ in range(400):
    k = rng.choice((1, 3, 8, 15, 17, 18, 20, 30))
    d = ''.join(rng.choice('0123456789') for _ in range(k))
    p = rng.randrange(0, k + 1)
    t = (d[:p] or '0') + '.' + d[p:]
    if rng.random() < 0.6:
        t += rng.choice('eE') + rng.choice(('', '-', '+')) + str(rng.choice((0, 1, 5, 22, 23, 40, 150, 300, 307, 308, 310, 323, 324)))
    lits.append(rng.choice(('', '-')) + t)
for _ in range(200):                                       # the shortest text of a random double must read back as that double
    x = struct.unpack('<d', struct.pack('<Q', rng.getrandbits(64)))[0]
    if x == x and abs(x) != float('inf'):
        t = repr(x)
        lits.append(t if ('.' in t or 'e' in t) else t + '.0')
want = [f64bits(float(t.rstrip('f'))) for t in lits]
l32 = ['1.0f32', '0.1f32', '-2.5f32', '3f32', '16777217.0f32', '16777219.0f32', '3.4028235e38f32', '3.4028236e38f32', '1e39f32',
       '1e-45f32', '7e-46f32', '1.4e-45f32', '1e-46f32', '1.17549435e-38f32', '1.17549421e-38f32', '0.0f32', '-0.0f32', '1e-400f32',
       '1e400f32', '0.3f32', '1.00000005960464477539f32', '1.0000001788139343f32']
for _ in range(200):
    l32.append('%s%d.%de%df32' % (rng.choice(('', '-')), rng.randrange(1000), rng.randrange(10**9), rng.randrange(-50, 42)))
want += [f32bits(float(t[:-3])) for t in l32]
lits += l32
_, got = many(['  x = %s\n  ret x' % t for t in lits])
bad = [(t, hex(w), hex(g)) for t, w, g in zip(lits, want, got) if w != g]
check(not bad, '%d float literals give the bits Python gives' % len(lits), bad[:5])
for t in ('1.2.3', '1e', '1e+', '5f', '1.5x', '1.0f3', '1e5e5', '9' * 801 + '.0'):
    rc, _, err = build('fn main -> i64\n  x = %s\n  ret 0\nendfn\n' % t)
    strict = t in ('1.2.3', '5f', '1e5e5', '9' * 801 + '.0')
    check(rc == 1 and err.startswith('pc: error 106 line 2: ' if strict else 'pc: error'), 'rejected: ' + t[:12], err)

# 2. operations against the reference VM
SPECIAL = [0, 1 << 63, f64bits(1.0), f64bits(-1.0), f64bits(0.5), f64bits(2.0), 0x7FF0000000000000, 0xFFF0000000000000,
           0x7FF8000000000000, 0x7FF0000000000001, 0xFFF8000000000001, 1, 0x000FFFFFFFFFFFFF, 0x0010000000000000,
           0x7FEFFFFFFFFFFFFF, f64bits(9.3e18), f64bits(-9.3e18), f64bits(2.0**63), f64bits(-2.0**63), f64bits(1e-320),
           0x3F800000, 0xBF800000, 0x7F800000, 0xFF800000, 0x7FC00000, 0x7F800001, 0x80000000, 0x00000001, 0x7F7FFFFF,
           f64bits(3.4e38), f64bits(1e-46), f64bits(123456.789), 42, M, 0x4F000000, 0x00800000]


def arg():
    r = rng.random()
    if r < 0.5: return rng.choice(SPECIAL)
    if r < 0.7: return rng.getrandbits(64)
    if r < 0.8: return rng.getrandbits(32)
    if r < 0.9: return f64bits(rng.uniform(-1e6, 1e6))
    return rng.getrandbits(64) & 0x800FFFFFFFFFFFFF | rng.choice((0, 0x3FF, 0x400, 0x7FE, 0x7FF, 1)) << 52


TWO = ['fadd', 'fsub', 'fmul', 'fdiv', 'feq', 'flt', 'fle', 'f32add', 'f32sub', 'f32mul', 'f32div']
ONE = ['fsqrt', 'itof', 'f32sqrt', 'ftof32', 'f32tof']
bodies = []
for op in TWO:
    for _ in range(150):
        bodies.append('  a = 0x%x\n  b = 0x%x\n  r = %s a b\n  ret r' % (arg(), arg(), op))
    for a in SPECIAL[:20]:
        bodies.append('  a = 0x%x\n  r = %s a a\n  ret r' % (a, op))
for op in ONE:
    for _ in range(150):
        bodies.append('  a = 0x%x\n  r = %s a\n  ret r' % (arg(), op))
ftoi = [arg() for _ in range(150)] + SPECIAL + [f64bits(x) for x in (9.2233720368547748e18, -9.2233720368547758e18, 0.999, -0.999,
                                                                   1e19, -1e19, 2.5, -2.5, 4.6e18)]
trap = set()
for a in ftoi:
    body = '  a = 0x%x\n  r = ftoi a\n  ret r' % a
    mod = pcore.parse('fn f -> i64\n%s\nendfn\n' % body); pcore.verify(mod)
    try:
        pcore.run_vm(mod, 'f', [])
        bodies.append(body)
    except (pcore.PError, pcore.PTrap):
        trap.add(a)
src, got = many(bodies)
mod = pcore.parse(src[:src.index('static OUTB')]); pcore.verify(mod)
bad = []
for i, g in enumerate(got):
    w = pcore.run_vm(mod, 'f%d' % i, []) & M
    if w != g: bad.append((bodies[i], hex(w), hex(g)))
check(not bad, '%d float operations agree with the reference VM' % len(bodies), bad[:4])
check(len(trap) >= 8, 'the reference traps on some ftoi cases', len(trap))
for a in sorted(trap):
    rc, elf, err = build('fn main -> i64\n  a = 0x%x\n  r = ftoi a\n  ret 0\nendfn\n' % a)
    check(rc == 0, 'ftoi builds', err)
    rc, _ = run(elf)
    check(rc == -4, 'ftoi of 0x%x traps as in the reference' % a, rc)

# 3. whole programs: the example, and whole-number and float operations mixed on one value
ex = open(os.path.join(ROOT, 'examples', 'float.p')).read()
mix = """
fn horner x:i64 -> i64
  ; a polynomial in x, in registers across a loop
  acc = 0.0
  k = 1.0
  for i 0 12
    c = itof i
    c = fmul c 0.25
    acc = fmul acc x
    acc = fadd acc c
    k = fmul k -1.0
  end
  acc = fmul acc k
  ret acc
endfn
fn absf x:i64 -> i64
  r = and x 0x7FFFFFFFFFFFFFFF
  ret r
endfn
fn expo x:i64 -> i64
  r = shr x 52
  r = and r 2047
  r = sub r 1023
  ret r
endfn
fn dot32 s:buf n:i64 -> i64
  acc = 0
  for i 0 n
    o = mul i 4
    w = slice s o 4
    a = ld32 w 0
    b = f32mul a a
    acc = f32add acc b
  end
  ret acc
endfn
static W 64
fn f -> i64
  w = static W
  for i 0 16
    x = itof i
    x = fdiv x 3.0
    y = ftof32 x
    o = mul i 4
    v = slice w o 4
    st32 v 0 y
  end
  d = call dot32 w 16
  d = f32tof d
  h = call horner 1.5
  h = call absf h
  e = call expo h
  e = itof e
  r = fadd d h
  r = fadd r e
  ret r
endfn
"""
def whole(name, text, calls):
    mod = pcore.parse(text); pcore.verify(mod)
    want = [pcore.run_vm(mod, fn, list(args)) & M for fn, args in calls]
    t = text + 'static OUTB %d\nfn main -> i64 !os\n  b = static OUTB\n' % (8 * len(calls))
    for k, (fn, args) in enumerate(calls):
        t += '  r = call %s %s\n  st64 b %d r\n' % (fn, ' '.join('0x%x' % a for a in args), k)
    t += '  syscall 1 1 b\n  ret 0\nendfn\n'
    rc, elf, err = build(t)
    check(rc == 0, 'pc builds ' + name, err)
    rc, out = run(elf)
    got = list(struct.unpack('<%dQ' % len(calls), out)) if rc == 0 else rc
    check(got == want, '%s gives what the reference gives (%d calls)' % (name, len(calls)), (got, want))


vals = [f64bits(x) for x in (0.0, 1.0, -1.0, 0.5, 1e308, 5e-324, float('inf'), float('nan'), 123456.789, 2.0**62)]
calls = [('fops', (a, b)) for a in vals for b in vals] + [('cmp', (a, b)) for a in vals for b in vals]
calls += [('area', (a,)) for a in vals] + [('conv', (n,)) for n in (0, 1, 3, 999999999, 12345)]
whole('examples/float.p', ex, calls)
whole('a program mixing whole-number and float operations', mix, [('f', ())])

# 4. float literals in the compact form: the sign of an exponent is no operation, the point no field
comp = """fn g a b -> i64
  x = fadd(a, 1.5e-10)
  y = fmul(x, -2.0) ^ (1 << 63)
  z = fsub(fdiv(y, 0.25), b)
  if flt(z, 1e+3) != 0
    z = fadd(z, 2.5e+2f)
  end
  w = f32tof(f32mul(ftof32(z), 3f32))
  k = 1e-3
  ret fadd(w, k) + (ftoi(w) - 3)
endfn
"""
open(os.path.join(TMP, 'c.p'), 'w').write(comp)
r = subprocess.run([sys.executable, os.path.join(ROOT, 'bin', 'p'), 'op', os.path.join(TMP, 'c.p')], capture_output=True, text=True)
check(r.returncode == 0, 'p op takes the compact program', r.stderr)
low = r.stdout
check('1.5e-10' in low and '1e+3' in low and '2.5e+2f' in low and '3f32' in low and 'k = 1e-3' in low, 'p op keeps float literals whole', low)
calls = [('g', (f64bits(a), f64bits(b))) for a in (0.0, 1.5, -7.25, 1e10) for b in (0.0, 3.0, -1e3)]
whole('the lowered compact program', low, calls)
r1, r2 = build(comp + 'fn main -> i64\n  ret 0\nendfn\n'), build(low + 'fn main -> i64\n  ret 0\nendfn\n')
check(r1[0] == 0 and r1[1] == r2[1], 'pc alone and p op + pc write the same bytes', r1[2])

print('pc_float: %d checks ok (%d literals, %d operations, %d traps)' % (ok, len(lits), len(bodies), len(trap)))
