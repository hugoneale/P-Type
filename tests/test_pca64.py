#!/usr/bin/env python3
"""pca64 (pc's dialect compiled for AArch64) against the seed compiler: the same random programs are compiled by
bootstrap/pc-x86_64 and run on this machine, and by compiler/pca64.py and run in QEMU's virt machine. Every result
must be the same number, and a program that traps on one must trap on the other.
Needs qemu-system-aarch64 and an x86-64 Linux host.   python3 tests/test_pca64.py     (FUZZ=1000 for more cases)"""
import os, random, subprocess, sys, tempfile, re
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'compiler'))
import pca64
SEED = os.path.join(ROOT, 'bootstrap', 'pc-x86_64')
TMP = tempfile.mkdtemp()
fails = 0
def check(name, ok, extra=''):
    global fails
    print(('PASS ' if ok else 'FAIL ') + name + ((' ' + extra) if extra and not ok else '')); fails += (not ok)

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
def native(src):
    r = subprocess.run([SEED], input=(src + WRAP).encode(), capture_output=True)
    if r.returncode != 0: return ('reject', r.stderr.decode())
    path = os.path.join(TMP, 'a.out')
    open(path, 'wb').write(r.stdout); os.chmod(path, 0o755)
    q = subprocess.run([path], capture_output=True, timeout=20)
    if q.returncode == -4: return 'trap'
    assert q.returncode == 0 and len(q.stdout) == 8, (q.returncode, q.stdout)
    return int.from_bytes(q.stdout, 'little')

def prefixed(src, p):
    """the case's functions, statics and constants under names of their own, so many cases fit one image"""
    consts = set(re.findall(r'^const (\S+)', src, re.M))
    out = []
    for line in src.split('\n'):
        t = line.split(' ')
        for i, x in enumerate(t):
            prev = [y for y in t[:i] if y]
            if x in consts or (prev and prev[-1] in ('fn', 'call', 'static')): t[i] = p + x
        out.append(' '.join(t))
    return '\n'.join(out)

HARNESS = """
mmio UART 0x09000000 4096
static NEXT 8
static EXB 16
fn putc c:i64 !hw
  u = mmio UART
  st32 u 0 c
endfn
fn puthex x:i64 !hw
  for i 0 16
    s = mul i 4
    s = sub 60 s
    d = shr x s
    d = and d 15
    if ult d 10
      d = add d 48
    else
      d = add d 87
    end
    call putc d
  end
  call putc 10
endfn
fn rounds !hw
  nx = static NEXT
  loop
    i = ld64 nx 0
    if uge i NCASES
      break
    end
    j = add i 1
    st64 nx 0 j
    r = call run i
    call puthex r
  end
  b = static EXB
  st64 b 0 0x20026
  st64 b 1 0
  a = addr b
  r = semihost 0x20 a
endfn
fn exc_handler frame:i64 kind:i64 -> i64 !hw
  ; a trap: say so, and go on with the next case
  call putc 116
  call putc 10
  f = phys frame 288
  a = fnaddr rounds
  st64 f 31 a
  ret frame
endfn
fn main -> i64 !hw
  call rounds
  ret 0
endfn
"""
def arm(cases):
    """results of every case's f, in one boot"""
    src = 'target bare\nconst NCASES %d\n' % len(cases)
    run = 'fn run i:i64 -> i64\n'
    for i, c in enumerate(cases):
        src += prefixed(c, 'c%d_' % i) + '\n'
        run += '  if eq i %d\n    r = call c%d_f\n    ret r\n  end\n' % (i, i)
    src += run + '  ret 0\nendfn\n' + HARNESS
    img, _ = pca64.build(src, stack=0x400000)
    path = os.path.join(TMP, 'cases.img')
    open(path, 'wb').write(img)
    q = subprocess.run(['qemu-system-aarch64', '-M', 'virt', '-cpu', 'cortex-a72', '-m', '256M', '-nographic', '-semihosting-config',
                        'enable=on,target=native', '-kernel', path], capture_output=True, text=True, timeout=600)
    out = []
    for l in q.stdout.split():
        out.append('trap' if l == 't' else int(l, 16))
    return out

def compare(name, cases):
    want = [native(c) for c in cases]
    rej = [w for w in want if isinstance(w, tuple)]
    check(name + ': the seed compiler accepts every case', not rej, str(rej[:1]))
    got = arm(cases)
    bad = [i for i in range(len(cases)) if i >= len(got) or got[i] != want[i]]
    check('%s: %d programs give the same result on x86-64 and AArch64 (%d of them trap on both)' % (name, len(cases), sum(w == 'trap' for w in want)),
          not bad and len(got) == len(cases), ('first difference, case %d: x86 %r, arm %r\n%s' % (bad[0], want[bad[0]], got[bad[0]] if bad[0] < len(got) else None, cases[bad[0]])) if bad else 'count %d' % len(got))

OPS = ['add', 'sub', 'mul', 'and', 'or', 'xor', 'shl', 'shr', 'sar', 'div', 'rem', 'udiv', 'urem', 'rotl', 'rotr', 'rotl32', 'rotr32']
UN = ['bswap32', 'bswap64', 'popcnt']
CC = ['eq', 'ne', 'lt', 'ge', 'le', 'gt', 'ult', 'uge', 'ule', 'ugt']
def opnd(vs):
    if rng.random() < 0.3:
        return str(rng.choice([0, 1, -1, 2, 3, 63, 64, 255, -9223372036854775808, rng.randrange(-1000, 1000), rng.getrandbits(63)]))
    return rng.choice(vs)
def gen(nv=4, calls=False):
    vs = ['a', 'b', 'c', 'd'] + ['q%d' % i for i in range(nv - 4)]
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
        elif calls and k < 0.4:
            out.append('  ' * (depth + 1) + '%s = call mix %s %s' % (rng.choice(vs), rng.choice(vs), opnd(vs)))
        else:
            out.append('  ' * (depth + 1) + '%s = %s %s %s' % (rng.choice(vs), rng.choice(OPS), rng.choice(vs), opnd(vs)))
    while depth:
        depth -= 1; out.append('  ' * (depth + 1) + 'end')
    out += ['  x = xor a b', '  x = add x c', '  x = xor x d']
    for v in vs[4:]: out += ['  x = mul x 31', '  x = add x ' + v]
    out += ['  ret x', 'endfn']
    if calls: out = ['fn mix p:i64 q:i64 -> i64', '  r = rotl p 7', '  r = xor r q', '  ret r', 'endfn'] + out
    return '\n'.join(out) + '\n'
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

NF = int(os.environ.get('FUZZ', '300'))
rng = random.Random(7)
compare('arithmetic and branches', [gen() for _ in range(NF)])
rng = random.Random(11)
compare('registers, bufs, calls and loops', [gen_regs(rng) for _ in range(NF)])
rng = random.Random(int(os.environ.get('SEED', '2026')))
compare('a second set', [gen_regs(rng) for _ in range(NF)])
rng = random.Random(5)
compare('more variables than registers, no calls', [gen(40) for _ in range(NF)])
compare('more variables than registers, with calls', [gen(30, True) for _ in range(NF)])
