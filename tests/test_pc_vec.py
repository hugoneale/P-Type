"""Bulk vector operations in pc (selfhost/pc.p): every operation of the reference, checked against the reference VM.

Each operation gets one program built by pc. It reads its buffers from stdin, runs the operation and writes the result and the
destination back, so one program is run on many inputs: all lengths around the block sizes, awkward f32 values, lengths that differ
and buffers that overlap (which must trap as in the reference). A program that uses no vector operation must not grow.
"""
import os, random, struct, subprocess, sys, tempfile
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'compiler'))
import pcore
from pcore import VECS, VECOPS, Buf

SEED = os.path.join(ROOT, 'bootstrap', 'pc-x86_64')
TMP = tempfile.mkdtemp()
ok = 0
M64 = 2**64 - 1
rnd = random.Random(11)


def check(cond, what, more=''):
    global ok
    if not cond:
        print('FAIL:', what, more); sys.exit(1)
    ok += 1


def build(src, name):
    r = subprocess.run([SEED], input=src.encode(), capture_output=True)
    check(r.returncode == 0, 'pc builds ' + name, r.stderr.decode())
    path = os.path.join(TMP, name)
    with open(path, 'wb') as f: f.write(r.stdout)
    os.chmod(path, 0o755)
    return path, len(r.stdout)


# stdin: lengths of the three buffers and the value (8 bytes each), then at 64, 4160 and 8256 the buffers. off moves the second
# buffer into the first one's room for the overlap cases.
MAIN = """
static M 16384
fn main -> i64 !os
  m = static M
  got = 0
  loop
    w = slice m got 4096
    r = syscall 0 0 w
    if le r 0
      break
    end
    got = add got r
    if uge got 12288
      break
    end
  end
  dn = ld64 m 0
  an = ld64 m 1
  bn = ld64 m 2
  x = ld64 m 3
  ao = ld64 m 4
  d = slice m 64 dn
  a = slice m ao an
  b = slice m 8256 bn
  r = call t d a b x
  st64 m 0 r
  w = slice m 0 4160
  syscall 1 1 w
  ret 0
endfn
"""


def fn_for(op):
    """the function under test, and main with the call that fits it"""
    nb, hasx, hasr, w = VECS[op]
    args = ' '.join(['d', 'a', 'b'][:nb]) + (' x' if hasx else '')
    pars = ' '.join(['d:buf', 'a:buf', 'b:buf'][:nb]) + (' x:i64' if hasx else '')
    body = f'  r = {op} {args}\n  ret r' if hasr else f'  {op} {args}\n  ret 0'
    return f'fn t {pars} -> i64\n{body}\nendfn\n', MAIN.replace('call t d a b x', 'call t ' + args)


def f32s(n, wild):
    sp = [0, 0x80000000, 0x3F800000, 0xBF800000, 0x7F800000, 0xFF800000, 0x7FC00000, 0xFFC00001, 0x7F800001, 1, 0x007FFFFF,
          0x00800000, 0x7F7FFFFF, 0x3EAAAAAB, 0x33800000]
    out = []
    for _ in range(n // 4):
        q = rnd.random()
        if wild and q < 0.35: out.append(rnd.choice(sp))
        elif wild and q < 0.45: out.append(rnd.getrandbits(32))
        else: out.append(struct.unpack('<I', struct.pack('<f', rnd.uniform(-50, 50) * 10 ** rnd.choice((-20, 0, 0, 0, 18))))[0])
    return struct.pack(f'<{n // 4}I', *out) + bytes(rnd.randrange(256) for _ in range(n % 4))


def one(path, mod, dn, an, bn, x, d, a, b, ao=4160):
    """run one input through pc's program and the VM; True when they agree"""
    img = bytearray(12288)
    img[0:40] = struct.pack('<5Q', dn, an, bn, x, ao)
    img[64:64 + len(d)] = d
    img[8256:8256 + len(b)] = b
    if ao == 4160: img[4160:4160 + len(a)] = a
    r = subprocess.run([path], input=bytes(img), capture_output=True)
    mem = bytearray(img)
    try:
        v = pcore.run_vm(mod, 't', [Buf(mem, 64, dn), Buf(mem, ao, an), Buf(mem, 8256, bn)][:NB] + ([x] if HX else [])) & M64
    except pcore.PTrap:
        return r.returncode == -4
    if r.returncode != 0 or len(r.stdout) != 4160: return False
    return struct.unpack('<Q', r.stdout[:8])[0] == v and r.stdout[64:4160] == bytes(mem[64:4160])


total = 0
for op in VECOPS:
    nb, hasx, hasr, w = VECS[op]
    src, main = fn_for(op)
    mod = pcore.parse(src); pcore.verify(mod)
    path, _ = build(src + main, op)
    NB, HX = nb, hasx
    isf, red = op.startswith('vf32'), op in ('vf32dot', 'vf32sum')
    bad = []
    lens = [0, 1, 2, 3, 4, 5, 7, 8, 12, 15, 16, 17, 20, 28, 31, 32, 33, 36, 60, 64, 68, 100, 128, 132, 257, 400, 1024]
    for n in lens:
        for wild in (0, 1):
            mk = (lambda k: f32s(k, wild)) if isf else (lambda k: bytes(rnd.randrange(256) for _ in range(k)))
            d, a, b = mk(n), mk(n), mk(n)
            if op == 'veq' and wild: a = d
            x = rnd.getrandbits(64) if not isf else struct.unpack('<I', f32s(4, wild))[0] | rnd.getrandbits(32) << 32
            if op == 'vfind8' and n and wild: x = d[rnd.randrange(n)]
            dn, an = (4, n) if red else (n, n)
            if red: d, a = bytes(4), d
            if not one(path, mod, dn, an, n, x, d, a, b): bad.append(('len', n, wild))
            total += 1
    # lengths that differ, and a destination of the wrong size
    for dn, an, bn in ((16, 12, 16), (16, 16, 12), (12, 16, 16), (6, 6, 6), (8, 8, 8), (4, 8, 12), (3, 8, 8), (4, 6, 6), (0, 4, 4)):
        if not one(path, mod, dn, an, bn, 3, f32s(dn, 1), f32s(an, 1), f32s(bn, 1)): bad.append(('sizes', dn, an, bn))
        total += 1
    # the second buffer inside the first one's room: the same place, apart, and half over it
    for off, n in ((0, 64), (8, 32), (16, 16), (4, 40), (64, 32), (32, 32), (60, 64), (4, 4), (0, 0)):
        d = f32s(128, 1) if isf else bytes(rnd.randrange(256) for _ in range(128))
        dn, an = (4, n) if red else (n, n)
        if not one(path, mod, dn, an, n, 0x40200000, d, b'', f32s(n, 0), ao=64 + off): bad.append(('overlap', off, n))
        total += 1
    check(not bad, f'{op}: agrees with the reference VM on every input', bad[:4])

# wrong shapes are refused, in words
for src, what in (('fn main -> i64\n  x = vadd8 1 2\n  ret 0\nendfn\n', 'a result from an operation that gives none'),
                  ('static A 8\nfn main -> i64\n  a = static A\n  vsum8 a\n  ret 0\nendfn\n', 'no place for the result'),
                  ('static A 8\nfn main -> i64\n  a = static A\n  vadd8 a a\n  ret 0\nendfn\n', 'too few buffers'),
                  ('static A 8\nfn main -> i64\n  a = static A\n  vf32scal a a\n  ret 0\nendfn\n', 'the value is missing')):
    r = subprocess.run([SEED], input=src.encode(), capture_output=True)
    check(r.returncode == 1 and r.stderr.decode().startswith('pc: error 107 line '), 'refused: ' + what, r.stderr.decode())

# a variable that lives across a vector operation keeps its value, and so do loop counters
keep = """
static A 256
static B 256
static R 4
fn f -> i64
  a = static A
  b = static B
  r = static R
  acc = 7
  k = 1.5f32
  for i 0 64
    v = itof i
    v = ftof32 v
    st32 a i v
    st32 b i k
  end
  for j 0 5
    vf32axpy a b k
    vf32dot r a b
    s = ld32 r 0
    s = f32tof s
    s = ftoi s
    acc = add acc s
    acc = add acc j
  end
  x = vsum8 a
  acc = xor acc x
  ret acc
endfn
"""
mod = pcore.parse(keep); pcore.verify(mod)
want = pcore.run_vm(mod, 'f', []) & M64
path, _ = build(keep + 'static OUTB 8\nfn main -> i64 !os\n  b = static OUTB\n  r = call f\n  st64 b 0 r\n  syscall 1 1 b\n  ret 0\nendfn\n', 'keep')
r = subprocess.run([path], capture_output=True)
check(r.returncode == 0 and struct.unpack('<Q', r.stdout)[0] == want, 'values in registers live across vector operations', (r.returncode, r.stdout, want))

# the helpers are only in a program that uses them
plain = 'static A 64\nfn main -> i64\n  a = static A\n  x = ld8 a 3\n  ret x\nendfn\n'
_, n0 = build(plain, 'plain')
_, n1 = build(plain.replace('  x = ld8 a 3', '  vfill8 a 7\n  x = ld8 a 3'), 'withvec')
check(n1 - n0 > 4000, 'a program with a vector operation carries the helpers', (n0, n1))
r = subprocess.run([os.path.join(TMP, 'withvec')]); check(r.returncode == 7, 'and runs', r.returncode)

g = subprocess.run([sys.executable, os.path.join(ROOT, 'tools', 'gen_pcrt.py'), '--check'], capture_output=True, text=True)
check(g.returncode == 0, 'pc.p carries the helpers of compiler/prt.py as they are now', g.stderr)

print('pc_vec: %d checks ok (%d operations, %d inputs)' % (ok, len(VECOPS), total))
