"""Self-hosting tests: the P-Type compiler written in P-Type (selfhost/pc.p).

1. The committed seed binary rebuilds itself byte for byte (fixpoint).
2. The Python reference toolchain, running pc.p, produces the same seed (so the seed is not a hidden blob).
3. Programs compiled by the seed agree with the reference VM (hand-written cases plus a random fuzz).
4. The seed rejects unsafe programs, and compiled programs trap on out-of-bounds access, division by zero and stack overflow.
"""
import os, random, subprocess, sys, tempfile
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'compiler'))
import pcore, ppre

SEED = os.path.join(ROOT, 'bootstrap', 'pc-x86_64')
PC = os.path.join(ROOT, 'selfhost', 'pc.p')
TMP = tempfile.mkdtemp()
ok = 0

def check(cond, what):
    global ok
    if not cond:
        print('FAIL:', what); sys.exit(1)
    ok += 1

def compile_with(binary, src):
    r = subprocess.run([binary], input=src.encode(), capture_output=True)
    return r.returncode, r.stdout, r.stderr.decode()

def run_elf(elf, stdin=b''):
    path = os.path.join(TMP, 'a.out')
    with open(path, 'wb') as f: f.write(elf)
    os.chmod(path, 0o755)
    r = subprocess.run([path], input=stdin, capture_output=True, timeout=20)
    return r.returncode, r.stdout

WRAP = """
static OUTB 8
fn main -> i64 !os
  b = static OUTB
  r = call f
  st64 b 0 r
  syscall 1 1 b
  ret 0
endfn
"""

def vm(src, fn='f'):
    """Reference result of fn, or 'trap'."""
    mod = pcore.parse(src); pcore.verify(mod)
    try:
        return pcore.run_vm(mod, fn, [], fuel=2_000_000) & (2**64 - 1)
    except (pcore.PError, pcore.PTrap):
        return 'trap'

def native(src):
    """Result of f compiled by the seed, or 'trap' (SIGILL), or ('reject', message)."""
    rc, elf, err = compile_with(SEED, src + WRAP)
    if rc != 0: return ('reject', err)
    rc, out = run_elf(elf)
    if rc == -4: return 'trap'
    assert rc == 0 and len(out) == 8, (rc, out)
    return int.from_bytes(out, 'little')

def agree(body, what):
    a, b = vm(body + WRAP), native(body)
    check(a == b, '%s: VM %r, self-hosted %r' % (what, a, b))

# 1. fixpoint
src = open(PC).read()
D = os.path.join(ROOT, 'selfhost', 'pc')
parts = [l.split()[0] for l in open(os.path.join(D, 'PARTS')) if l.strip() and not l.startswith('#')]
check(sorted(parts) == sorted(f for f in os.listdir(D) if f.endswith('.p')), 'PARTS names every part of the compiler')
check(''.join(open(os.path.join(D, f)).read() for f in parts) == src, 'selfhost/pc.p is its parts joined (selfhost/join.sh)')
seed = open(SEED, 'rb').read()
rc, out, err = compile_with(SEED, src)
check(rc == 0 and out == seed, 'seed compiles pc.p to itself (%d, %d vs %d bytes) %s' % (rc, len(out), len(seed), err))

# 2. the reference toolchain gives the same bytes
r = subprocess.run([sys.executable, os.path.join(ROOT, 'bin', 'p'), 'run', PC, 'main', '--target', 'x86_64'],
                   input=src.encode(), capture_output=True)
ref = r.stdout
if ref.endswith(b'0\n'): ref = ref[:-2]
check(ref == seed, 'Python reference running pc.p reproduces the seed')

# 3a. hand-written programs
CASES = {
 'arith': """
fn f -> i64
  a = 7
  b = -3
  c = mul a b
  d = div c 2
  e = rem c 4
  g = udiv c 3
  h = urem c 5
  x = xor d e
  x = add x g
  x = sub x h
  ret x
endfn""",
 'shifts_rot': """
fn f -> i64
  a = 0x8000000000000123
  b = shl a 4
  c = shr a 60
  d = sar a 60
  e = rotl a 8
  g = rotr a 8
  h = rotl32 0x80000001 1
  i = rotr32 0x80000001 1
  j = bswap32 0x11223344
  k = bswap64 0x0102030405060708
  m = popcnt a
  x = add b c
  x = xor x d
  x = add x e
  x = xor x g
  x = add x h
  x = xor x i
  x = add x j
  x = xor x k
  x = add x m
  ret x
endfn""",
 'div_edge': """
fn f -> i64
  m = 0x8000000000000000
  a = div m -1
  b = rem m -1
  c = div -7 2
  d = rem -7 2
  x = add a b
  x = add x c
  x = mul x d
  ret x
endfn""",
 'control': """
fn f -> i64
  s = 0
  for i 0 100
    r = rem i 3
    if eq r 0
      s = add s i
    else
      if ult r 2
        s = sub s 1
      else
        s = add s 2
      end
    end
    if gt s 1000
      break
    end
  end
  n = 0
  while lt n 50
    n = add n 7
  end
  loop
    n = sub n 1
    if le n 10
      break
    end
  end
  for j 10 0 -2
    s = add s j
  end
  x = mul s 1000
  x = add x n
  ret x
endfn""",
 'calls_bufs': """
const N 64
static B 512
fn fill b:buf n:i64
  for i 0 n
    v = mul i i
    st64 b i v
  end
endfn
fn sum b:buf -> i64
  s = 0
  n = len b
  n = shr n 3
  for i 0 n
    v = ld64 b i
    s = add s v
  end
  ret s
endfn
fn fib n:i64 -> i64
  if lt n 2
    ret n
  end
  a = sub n 1
  b = sub n 2
  x = call fib a
  y = call fib b
  r = add x y
  ret r
endfn
fn bytes b:buf -> i64
  st8 b 3 0x1ff
  st16 b 5 0x12345
  st32 b 3 0xdeadbeef
  a = ld8 b 3
  c = ld16 b 2
  d = ld32 b 1
  r = add a c
  r = add r d
  ret r
endfn
fn f -> i64
  b = static B
  call fill b N
  w = slice b 8 80
  s = call sum w
  t = call sum b
  q = call fib 20
  u = call bytes b
  x = add s t
  x = mul x 31
  x = add x q
  x = xor x u
  ret x
endfn""",
}
for name, body in CASES.items():
    agree(body, name)

# 3b. random straight-line and branching programs (VM vs self-hosted)
OPS = ['add', 'sub', 'mul', 'and', 'or', 'xor', 'shl', 'shr', 'sar', 'div', 'rem', 'udiv', 'urem', 'rotl', 'rotr', 'rotl32', 'rotr32']
UN = ['bswap32', 'bswap64', 'popcnt']
CC = ['eq', 'ne', 'lt', 'ge', 'le', 'gt', 'ult', 'uge', 'ule', 'ugt']
rng = random.Random(7)
def opnd(vs):
    if rng.random() < 0.3:
        return str(rng.choice([0, 1, -1, 2, 3, 63, 64, 255, -9223372036854775808, rng.randrange(-1000, 1000), rng.getrandbits(63)]))
    return rng.choice(vs)
def gen():
    vs = ['a', 'b', 'c', 'd']
    out = ['fn f -> i64'] + ['  %s = %d' % (v, rng.getrandbits(62) - 2**61) for v in vs]
    depth = 0
    for _ in range(rng.randrange(10, 40)):
        k = rng.random()
        if k < 0.1 and depth < 2:
            out.append('  ' * (depth + 1) + 'if %s %s %s' % (rng.choice(CC), rng.choice(vs), opnd(vs))); depth += 1
        elif k < 0.16 and depth < 2:
            out.append('  ' * (depth + 1) + 'for %s 0 %d' % ('ij'[depth], rng.randrange(1, 6))); depth += 1
        elif k < 0.24 and depth:
            depth -= 1; out.append('  ' * (depth + 1) + 'end')
        elif k < 0.3:
            out.append('  ' * (depth + 1) + '%s = %s %s' % (rng.choice(vs), rng.choice(UN), rng.choice(vs)))
        else:
            out.append('  ' * (depth + 1) + '%s = %s %s %s' % (rng.choice(vs), rng.choice(OPS), rng.choice(vs), opnd(vs)))
    while depth:
        depth -= 1; out.append('  ' * (depth + 1) + 'end')
    out += ['  x = xor a b', '  x = add x c', '  x = xor x d', '  ret x', 'endfn']
    return '\n'.join(out) + '\n'
NF = int(os.environ.get('FUZZ', '150'))
traps = 0
for i in range(NF):
    body = gen()
    a = vm(body + WRAP)
    traps += a == 'trap'
    agree(body, 'fuzz %d\n%s' % (i, body))

# 3c. variables in registers: leaf and calling functions with many arguments, locals, bufs, constants and nested loops
LD = {'ld8': 1, 'ld16': 2, 'ld32': 4, 'ld64': 8}
def gen_regs(rng):
    """Functions h (no calls) and g (calls h) over two statics and a buf argument, then f."""
    def body(params, bufs, callees, small_=False):
        ints, consts, out = [p for p in params], [], []
        n = [0]
        def val():
            r = rng.random()
            if r < 0.2: return str(rng.choice([0, 1, 2, 3, 7, 8, 127, 128, 255, 256, -1, -128, -129, 65535, 2**31 - 1, 2**31, -2**31, 2**32, 1000003, rng.getrandbits(63)]))
            if r < 0.27: return rng.choice(['KA', 'KB', 'KC'])
            return rng.choice(ints + consts)
        def small(): return rng.choice(['0', '1', '3', '15', '16', 'KA'] * 6 + ints)
        def expr(ops):
            op = rng.choice(ops)
            d = str(rng.choice([1, 2, 3, 7, 10, 16, 255, 256, 65535, 1000003, 2**31 - 1, 2**31, 2**40, -1, -5]))
            return '%s %s %s' % (op, val(), d if op in ('div', 'rem', 'udiv', 'urem') and rng.random() < 0.95 else val())
        def block(ind, depth, budget):
            pad = '  ' * ind
            for _ in range(budget):
                k = rng.random()
                mark = len(ints), len(consts)
                if k < 0.10:
                    n[0] += 1; v = 'k%d' % n[0]
                    out.append('%s%s = %s' % (pad, v, rng.choice(['5', '-9', 'KB', '0x123456789a', '300']))); consts.append(v)
                elif k < 0.20:
                    n[0] += 1; v = 'v%d' % n[0]
                    out.append('%s%s = %s' % (pad, v, expr(OPS))); ints.append(v)
                elif k < 0.34:
                    v = rng.choice(ints); op = rng.choice(list(LD))
                    x = rng.choice(ints)
                    if rng.random() < 0.98: out.append('%s%s = and %s 7' % (pad, x, x))
                    out.append('%s%s = %s %s %s' % (pad, v, op, rng.choice(bufs), rng.choice([x, x, x, '0', '5', '7'])))
                elif k < 0.48:
                    x = rng.choice(ints)
                    if rng.random() < 0.98: out.append('%s%s = and %s 7' % (pad, x, x))
                    out.append('%s%s %s %s %s' % (pad, rng.choice(['st8', 'st16', 'st32', 'st64']), rng.choice(bufs), rng.choice([x, x, x, '0', '6', '7']), val()))
                elif k < 0.56 and depth < 3:
                    out.append('%sif %s %s %s' % (pad, rng.choice(CC), val(), val())); block(ind + 1, depth + 1, rng.randrange(1, 4))
                    del ints[mark[0]:], consts[mark[1]:]
                    if rng.random() < 0.5:
                        out.append(pad + 'else'); block(ind + 1, depth + 1, rng.randrange(1, 4)); del ints[mark[0]:], consts[mark[1]:]
                    out.append(pad + 'end')
                elif k < 0.64 and depth < 3:
                    n[0] += 1; v = 'i%d' % n[0]
                    out.append('%sfor %s %s %s%s' % (pad, v, rng.choice(['0', '1']), rng.choice(['4', '7', 'KA']), rng.choice(['', '', ' 2'])))
                    keep = list(ints); consts.append(v); block(ind + 1, depth + 1, rng.randrange(1, 5)); del ints[mark[0]:], consts[mark[1]:]
                    out.append(pad + 'end')
                elif k < 0.70 and depth < 3:
                    n[0] += 1; v = 'w%d' % n[0]
                    out.append('%s%s = %d' % (pad, v, rng.randrange(0, 5)))
                    out.append('%swhile %s %s 6' % (pad, rng.choice(['lt', 'ult', 'le', 'ne']), v)); consts.append(v)
                    out.append('%s  %s = add %s 1' % (pad, v, v))
                    if rng.random() < 0.3: out.append('%s  if eq %s 4\n%s    %s\n%s  end' % (pad, v, pad, rng.choice(['cont', 'break'] if depth == 0 else ['break']), pad))
                    block(ind + 1, depth + 1, rng.randrange(1, 4)); del ints[mark[0]:], consts[mark[1] + 1:]
                    out.append(pad + 'end')
                elif k < 0.76 and callees and depth < 2:
                    v = rng.choice(ints)
                    out.append('%s%s = call %s %s %s %s' % (pad, v, rng.choice(callees), rng.choice(bufs), val(), val()))
                elif k < 0.80:
                    a, src = rng.randrange(0, 8) * 8, rng.choice(['b', 'b1', 'b2'])
                    out.append('%ss = slice %s %d %d' % (pad, src, a, rng.choice([64, 72, 128 - a])))
                    out.append('%s%s = ld8 s %s' % (pad, rng.choice(ints), small())); out.append('%s%s = len s' % (pad, rng.choice(ints)))
                else:
                    v = rng.choice(ints)
                    out.append('%s%s = %s' % (pad, v, expr(OPS[:9] * 2 + OPS)))
        if small_ and rng.random() < 0.5: out.append('  if %s %s %s\n    ret %s\n  end' % (rng.choice(CC), val(), val(), val()))
        block(1, 0, rng.randrange(1, 4) if small_ else rng.randrange(6, 22))
        out.append('  x = xor %s %s' % (rng.choice(ints), rng.choice(ints)))
        for v in ints[:2 if small_ else None]: out.append('  x = mul x 31\n  x = add x %s' % v)
        out.append('  ret x')
        return '\n'.join('  b%d = static S%d' % (i, i) for i in (1, 2)) + '\n  s = slice b 0 64\n' + '\n'.join(out)
    src = 'const KA 6\nconst KB -77\nconst KC 0x7fffffffff\nstatic S1 128\nstatic S2 128\n'
    names = rng.sample(['m1', 'm2', 'm3'], 3)
    for j, m in enumerate(names):    # short functions, compiled into their callers; they call each other
        src += 'fn %s b:buf p:i64 q:i64 -> i64\n' % m + body(['p', 'q'], ['b', 'b1', 'b2', 's'], names[:j], True) + '\nendfn\n'
    src += 'fn h b:buf p:i64 q:i64 -> i64\n' + body(['p', 'q'], ['b', 'b1', 'b2', 's'], names) + '\nendfn\n'
    src += 'fn g p:i64 b:buf q:i64 -> i64\n' + body(['p', 'q'], ['b', 'b1', 'b2', 's'], ['h', 'h'] + names) + '\nendfn\n'
    src += 'fn f -> i64\n  b = static S1\n  c = static S2\n  x = call g 1 b 2\n  y = call h c x 5\n  z = call g y c x\n  x = mul x 7\n  x = add x y\n  x = xor x z\n'
    src += '  for i 0 16\n    v = ld64 b i\n    w = ld64 c i\n    x = mul x 33\n    x = add x v\n    x = xor x w\n  end\n  ret x\nendfn\n'
    return src
rng = random.Random(11)
rtraps = 0
for i in range(NF):
    while True:
        body = gen_regs(rng)
        try: a = vm(body); break
        except pcore.PError as e:
            if 'too many live values' not in str(e): raise     # the reference holds 24 values at a time, the self-hosted compiler has no such limit
    rtraps += a == 'trap'
    agree(body, 'register fuzz %d\n%s' % (i, body))

# 3d. output through syscalls, and reading stdin
echo = """
static IN 4096
fn main -> i64 !os
  b = static IN
  n = syscall 0 0 b
  w = slice b 0 n
  for i 0 n
    c = ld8 w i
    if uge c 97
      if ule c 122
        c = sub c 32
        st8 w i c
      end
    end
  end
  syscall 1 1 w
  ret n
endfn
"""
rc, elf, err = compile_with(SEED, echo)
rc, out = run_elf(elf, b'hello, p-type\n')
check(rc == 14 and out == b'HELLO, P-TYPE\n', 'stdin to stdout program: %r %r' % (rc, out))

# 4a. rejections: every one of these must fail to compile
BAD = {
 'syscall without !os': 'fn main -> i64\n  x = syscall 39\n  ret x\nendfn\n',
 'callee needs a capability the caller lacks': 'fn g -> i64 !os\n  ret 1\nendfn\nfn main -> i64\n  x = call g\n  ret x\nendfn\n',
 'unknown function': 'fn main -> i64\n  x = call nope\n  ret x\nendfn\n',
 'wrong arity': 'fn g a:i64 -> i64\n  ret a\nendfn\nfn main -> i64\n  x = call g 1 2\n  ret x\nendfn\n',
 'buf used as integer': 'static S 8\nfn main -> i64\n  b = static S\n  x = add b 1\n  ret x\nendfn\n',
 'integer used as buf': 'fn main -> i64\n  b = 5\n  x = ld8 b 0\n  ret x\nendfn\n',
 'missing ret': 'fn main -> i64\n  x = 1\nendfn\n',
 'unclosed block': 'fn main -> i64\n  if eq 1 1\n  ret 0\nendfn\n',
 'break outside loop': 'fn main -> i64\n  break\n  ret 0\nendfn\n',
 'unknown name': 'fn main -> i64\n  x = add y 1\n  ret x\nendfn\n',
 'bad number': 'fn main -> i64\n  x = 12z\n  ret x\nendfn\n',
 'import (unsupported here)': 'import std.mem\nfn main -> i64\n  ret 0\nendfn\n',
 'cont inside for': 'fn main -> i64\n  for i 0 3\n    cont\n  end\n  ret 0\nendfn\n',
 'no main': 'fn g -> i64\n  ret 0\nendfn\n',
 'duplicate function': 'fn main -> i64\n  ret 0\nendfn\nfn main -> i64\n  ret 0\nendfn\n',
 'duplicate static': 'static S 8\nstatic S 16\nfn main -> i64\n  ret 0\nendfn\n',
 'two values for one constant': 'const K 1\nconst K 2\nfn main -> i64\n  ret 0\nendfn\n',
 'too many parameter slots': 'fn g a:buf b:buf c:buf d:i64 -> i64\n  ret d\nendfn\nfn main -> i64\n  ret 0\nendfn\n',
}
BAD.update({
 'port I/O without !hw': 'fn main -> i64\n  outb 0xe9 65\n  ret 0\nendfn\n',
 'hlt without !hw': 'fn main -> i64\n  hlt\n  ret 0\nendfn\n',
 'mmio without !hw': 'mmio V 0xb8000 4000\nfn main -> i64\n  v = mmio V\n  ret 0\nendfn\n',
 'static used as mmio': 'static S 8\nfn main -> i64 !hw\n  v = mmio S\n  ret 0\nendfn\n',
 'syscall in a bare kernel': 'target bare\nfn main -> i64 !os\n  x = syscall 39\n  ret x\nendfn\n',
 'target after code': 'static S 8\ntarget bare\nfn main -> i64\n  ret 0\nendfn\n',
})
for what, prog in BAD.items():
    rc, out, err = compile_with(SEED, prog)
    check(rc == 1 and out == b'' and err.startswith('pc: error'), 'reject %s: rc %d %r' % (what, rc, err))

# 4b. run-time traps
TRAPS = {
 'load past the end': 'static S 16\nfn main -> i64\n  b = static S\n  x = ld64 b 2\n  ret x\nendfn\n',
 'store before the start': 'static S 16\nfn main -> i64\n  b = static S\n  st8 b -1 0\n  ret 0\nendfn\n',
 'slice too long': 'static S 16\nfn main -> i64\n  b = static S\n  w = slice b 8 9\n  ret 0\nendfn\n',
 'divide by zero': 'fn main -> i64\n  z = 0\n  x = div 1 z\n  ret x\nendfn\n',
 'assert': 'fn main -> i64\n  assert eq 1 2\n  ret 0\nendfn\n',
 'stack overflow': 'fn r n:i64 -> i64\n  m = add n 1\n  x = call r m\n  ret x\nendfn\nfn main -> i64\n  x = call r 0\n  ret x\nendfn\n',
}
for what, prog in TRAPS.items():
    rc, elf, err = compile_with(SEED, prog)
    check(rc == 0, 'compiles: ' + what)
    rc, out = run_elf(elf)
    check(rc == -4, 'traps (SIGILL) on %s: rc %d' % (what, rc))

# 4b. `map N`: one line for each function, its address and its name, on a file descriptor the build opens. The program is the
# same bytes with and without the line, and with nothing open there no map is written and nothing fails
import tempfile
MAPSRC = 'fn helper x:i64 -> i64\n  y = 0\n  for i 0 x\n    y = add y i\n  end\n  ret y\nendfn\nmap 3\nfn main -> i64 !os\n  r = call helper 6\n  ret r\nendfn\n'
with tempfile.TemporaryDirectory() as td:
    mp = os.path.join(td, 'm')
    r = subprocess.run(['sh', '-c', 'exec "$0" 3> "$1"', SEED, mp], input=MAPSRC.encode(), capture_output=True)
    mlines = open(mp).read().split('\n')
rc0, plain, _ = compile_with(SEED, MAPSRC.replace('map 3\n', ''))
rc1, nofd, _ = compile_with(SEED, MAPSRC)
addr = {l.split(' ')[1]: int(l.split(' ')[0], 16) for l in mlines if l}
check(r.returncode == 0 and mlines[-1] == '' and [l[17:] for l in mlines[:-1]] == ['helper', 'main'] and all(len(l.split(' ')[0]) == 16 for l in mlines[:-1]),
      'map 3 writes one line a function, address then name: %r' % mlines)
check(0x400000 < addr.get('helper', 0) < addr.get('main', 0) < 0x400000 + len(r.stdout), 'the addresses are inside the program, in the order of the source')
check(r.stdout == plain == nofd and rc0 == rc1 == 0, 'the program is the same bytes with the map, without the line, and with nothing open to take the map')
first = r.stdout.find(b'\xe8')            # the start code's call of main is the first call in the program
check(first > 0 and 0x400000 + first + 5 + int.from_bytes(r.stdout[first + 1:first + 5], 'little', signed=True) == addr.get('main'),
      'the start code calls the address the map gives for main')
for bad, what in (('map 2\n', 'a descriptor below 3'), ('map 10\n', 'a descriptor above 9'), ('map\n', 'no descriptor'), ('map x\n', 'a word for a descriptor')):
    rcb, _, errb = compile_with(SEED, bad + 'fn main -> i64\n  ret 0\nendfn\n')
    check(rcb == 1 and errb.startswith('pc: error 87'), 'map: %s is error 87 (%r)' % (what, errb))

# 4c. `map N lines`: the line each place comes from. Programs that stop at a check are run under ptrace, and the address the processor
# stops at has to belong to the line with the mistake: in a loop, in a function compiled in place, in a call's argument, in the compact form
import ctypes
libc = ctypes.CDLL(None, use_errno=True)
libc.ptrace.argtypes = [ctypes.c_long, ctypes.c_long, ctypes.c_void_p, ctypes.c_void_p]; libc.ptrace.restype = ctypes.c_long
def stops_at(elf):
    """run the program; the address it gets SIGILL at"""
    with tempfile.TemporaryDirectory() as td:
        exe = os.path.join(td, 'x'); open(exe, 'wb').write(elf); os.chmod(exe, 0o755)
        pid = os.fork()
        if pid == 0:
            libc.ptrace(0, 0, None, None); os.execv(exe, [exe])
        os.waitpid(pid, 0); libc.ptrace(7, pid, None, None); _, st = os.waitpid(pid, 0)
        regs = (ctypes.c_ulonglong * 27)()
        if os.WIFSTOPPED(st): libc.ptrace(12, pid, None, ctypes.cast(regs, ctypes.c_void_p)); os.kill(pid, 9); os.waitpid(pid, 0); return regs[16]
def line_table(src):
    with tempfile.TemporaryDirectory() as td:
        mp = os.path.join(td, 'm')
        r = subprocess.run(['sh', '-c', 'exec "$0" 3> "$1"', SEED, mp], input=src.encode(), capture_output=True)
        t = [l.split(' :') for l in open(mp).read().split('\n') if ' :' in l]
    return r.returncode, r.stdout, [(int(a, 16), int(n, 16)) for a, n in t]
LINES = {
    'a loop': 'fn main -> i64\n  b = static B\n  s = 0\n  for i 0 9\n    s = add s 1\n    x = ld8 b i     ; HERE\n    s = add s x\n  end\n  ret s\nendfn\nstatic B 8\n',
    'a function compiled in place': 'static B 8\nfn get i:i64 -> i64\n  b = static B\n  r = ld8 b i      ; HERE\n  ret r\nendfn\nfn main -> i64\n  a = 7\n  r = call get a\n  a = add a 1\n  q = call get a\n  r = add r q\n  ret r\nendfn\n',
    'the second of two checks alike': 'fn main -> i64\n  a = 3\n  b = 0\n  for i 0 2\n    a = add a b\n  end\n  c = udiv a a\n  d = udiv a b     ; HERE\n  e = add c d\n  ret e\nendfn\n',
    'the compact form': 'static B 8\n\nfn sum n:i64 -> i64\n  b = static B\n  s = 0\n  i = 0\n  while i < n\n    s += i * 2\n    s = (s + 3) * 2 + b[i + 1]   ; HERE\n    i += 1\n  end\n  ret s\nendfn\n\nfn main -> i64\n  ret sum(20)\nendfn\n'}
for what, src in LINES.items():
    want = [i + 1 for i, l in enumerate(src.split('\n')) if 'HERE' in l][0]
    rcl, elf, t = line_table(src + 'map 3 lines\n')
    rip = stops_at(elf)
    got = [n for a, n in t if rip and a <= rip][-1:]
    check(rcl == 0 and got == [want], 'map lines, %s: it stops at line %d, the table says %r' % (what, want, got))
    check(elf == compile_with(SEED, src)[1] and all(a < b for (a, _), (b, _) in zip(t, t[1:])), 'map lines, %s: the program is the same bytes, and the places rise' % what)
rcb, _, errb = compile_with(SEED, 'map 3 line\nfn main -> i64\n  ret 0\nendfn\n')
check(rcb == 1 and errb.startswith('pc: error 87'), 'map: a word that is not `lines` is error 87 (%r)' % errb)
# `p op` with P_LINES: which line of the file each line it writes came from
with tempfile.TemporaryDirectory() as td:
    src = LINES['the compact form']; open(os.path.join(td, 'a.p'), 'w').write(src)
    r = subprocess.run([sys.executable, os.path.join(ROOT, 'bin', 'p'), 'op', 'a.p'], cwd=td, env={**os.environ, 'P_LINES': 'n'}, capture_output=True, text=True)
    noted = open(os.path.join(td, 'n', 'a.p')).read().split('\n')[:-1]
    check(noted[0] == '=a.p' and [l.partition(' ')[2] for l in noted[1:]] == r.stdout.split('\n')[:-1]
          and {l.split(' ')[0] for l in noted if 'ld8' in l} == {'9'}, 'p op notes the line of every line it writes (P_LINES)')

# 5. a bare-metal kernel: multiboot, its own switch to long mode, VGA text, port I/O, then QEMU power-off with the result
import shutil
booted = 'skipped (no qemu-system-x86_64)'
rc, img, err = compile_with(SEED, 'target bare\n' + ''.join('static S%d 8\n' % i for i in range(1500))
    + 'fn main -> i64 !hw\n  b = static S1499\n  st64 b 0 1\n  ret 0\nendfn\n')
check(rc == 0 and len(img) > 32, 'a program with 1500 statics compiles: rc %d %s' % (rc, err))
if shutil.which('qemu-system-x86_64'):
    rc, img, err = compile_with(SEED, open(os.path.join(ROOT, 'examples', 'bare', 'hello_kernel.p')).read())
    check(rc == 0 and img[:4] == bytes.fromhex('02b0ad1b'), 'kernel image with a multiboot header ' + err)
    kp = os.path.join(TMP, 'k.bin'); open(kp, 'wb').write(img)
    r = subprocess.run(['qemu-system-x86_64', '-kernel', kp, '-debugcon', 'stdio', '-device', 'isa-debug-exit,iobase=0xf4,iosize=4',
                        '-display', 'none', '-no-reboot'], capture_output=True, timeout=60)
    check(r.returncode == (55 << 1 | 1) and r.stdout == b'Hello from P-Type\n', 'kernel boots in QEMU: rc %d %r' % (r.returncode, r.stdout))
    booted = 'booted in QEMU'

print('selfhost: %d checks ok (fixpoint, %d programs, %d fuzz cases of which %d trap, %d with registers of which %d trap, %d rejections, %d traps, kernel %s)' % (
    ok, len(CASES), NF, traps, NF, rtraps, len(BAD), len(TRAPS), booted))
