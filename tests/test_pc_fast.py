"""The faster code of the self-hosted compiler (P-Type 1.2): random programs give the same answer as the reference VM.

What the programs are made to hit:
1. values that live in registers between two calls, and argument values that are last used by a call;
2. `if` / `break` / `end` as one jump, also as the first thing in a `loop` (which then tests at its end);
3. 32-bit rotations and the mask 0xffffffff, with constant and variable counts;
4. sums and differences made in one instruction, with every register as either operand;
5. constants stored straight into memory in every width;
6. functions that begin with a test of parameters and constants and return at once, which skip their frame.
Then a few fixed cases look at the machine code: the fast forms are really there.
"""
import concurrent.futures as cf, multiprocessing, os, random, subprocess, sys, tempfile
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'compiler'))
import pcore

SEED = os.environ.get('PC') or os.path.join(ROOT, 'bootstrap', 'pc-x86_64')
TMP = tempfile.mkdtemp()
M64 = 2 ** 64 - 1
CASES = int(os.environ.get('CASES', 400))
CC = ['eq', 'ne', 'lt', 'ge', 'le', 'gt', 'ult', 'uge', 'ule', 'ugt']
OPS = ['add', 'sub', 'add', 'sub', 'and', 'or', 'xor', 'mul', 'shl', 'shr', 'sar', 'rotl', 'rotr', 'rotl32', 'rotr32', 'rotr32']
NUMS = [0, 1, 2, 3, 7, 8, 31, 32, 33, 127, 128, 255, 256, -1, -2, -128, -129, 65535, 2 ** 31 - 1, 2 ** 31, -2 ** 31, -2 ** 31 - 1, 2 ** 32 - 1, 2 ** 32]
ok = 0
WRAP = '\nstatic OUTB 8\nfn main -> i64 !os\n  b = static OUTB\n  r = call f\n  st64 b 0 r\n  syscall 1 1 b\n  ret 0\nendfn\n'


def check(cond, what):
    global ok
    if not cond: print('FAIL:', what); sys.exit(1)
    ok += 1


def build(src):
    r = subprocess.run([SEED], input=src.encode(), capture_output=True)
    return (r.stdout, None) if r.returncode == 0 else (None, r.stderr.decode() or r.stdout.decode()[:200])


def native(src, name):
    elf, err = build(src + WRAP)
    if elf is None: return ('reject', err)
    p = os.path.join(TMP, name)
    with open(p, 'wb') as f: f.write(elf)
    os.chmod(p, 0o755)
    r = subprocess.run([p], capture_output=True, timeout=30); os.unlink(p)
    if r.returncode == -4: return 'trap'
    return int.from_bytes(r.stdout, 'little') if r.returncode == 0 and len(r.stdout) == 8 else ('exit', r.returncode)


def vm(src):
    mod = pcore.parse(src + WRAP); pcore.verify(mod)
    try: return pcore.run_vm(mod, 'f', [], fuel=3_000_000) & M64
    except pcore.PTrap: return 'trap'


def gen(rng):
    """helpers of three kinds (inlined, called, called with a quick way out), g that calls them between its own values, then f"""
    def body(params, callees, budget, guard):
        ints, ro, out, n = list(params), [], [], [0]            # ro: loop counters, read but never assigned
        def new():
            n[0] += 1; return 'v%d' % n[0]
        def val():
            r = rng.random()
            if r < .25: return str(rng.choice(NUMS + [rng.getrandbits(63), 0xffffffff, 0xffffffff]))
            if r < .3: return 'KA'
            return rng.choice(ints + ro)
        def expr():
            op = rng.choice(OPS)
            if op in ('add', 'sub') and rng.random() < .5: return '%s %s %s' % (op, rng.choice(ints), rng.choice([rng.choice(ints), str(rng.choice(NUMS))]))
            if op == 'and' and rng.random() < .5: return 'and %s 0xffffffff' % rng.choice(ints)
            return '%s %s %s' % (op, val(), val())
        def call(pad):
            c = rng.choice(callees); t = []
            for _ in range(2):                                   # an argument is often a value made just for the call
                if rng.random() < .6:
                    v = new(); out.append('%s%s = %s' % (pad, v, expr())); t.append(v)
                else: t.append(val())
            v = rng.choice(ints + [new()]); out.append('%s%s = call %s b %s %s' % (pad, v, c, t[0], t[1]))
            if v not in ints: ints.append(v)
        def block(ind, depth, budget, inloop):
            pad = '  ' * ind; ro0 = len(ro)
            for _ in range(budget):
                k = rng.random(); mark = len(ints)
                if k < .22:
                    v = new(); out.append('%s%s = %s' % (pad, v, expr())); ints.append(v)
                elif k < .36:
                    out.append('%s%s = %s' % (pad, rng.choice(ints), expr()))
                elif k < .46:
                    x = rng.choice(ints); out.append('%s%s = and %s 7' % (pad, x, x))
                    out.append('%s%s b %s %s' % (pad, rng.choice(['st8', 'st16', 'st32', 'st64']), rng.choice([x, x, '0', '3', '7']), rng.choice([val(), str(rng.choice(NUMS))])))
                elif k < .54:
                    x = rng.choice(ints); out.append('%s%s = and %s 7' % (pad, x, x))
                    out.append('%s%s = %s b %s' % (pad, rng.choice(ints), rng.choice(['ld8', 'ld16', 'ld32', 'ld64']), rng.choice([x, '0', '5'])))
                elif k < .66 and callees and depth < 3:
                    call(pad)
                elif k < .74 and depth < 3:
                    out.append('%sif %s %s %s' % (pad, rng.choice(CC), val(), val())); block(ind + 1, depth + 1, rng.randrange(1, 4), inloop); del ints[mark:]
                    if rng.random() < .4: out.append(pad + 'else'); block(ind + 1, depth + 1, rng.randrange(1, 3), inloop); del ints[mark:]
                    out.append(pad + 'end')
                elif k < .86 and depth < 3:
                    # a plain loop that counts c up to a bound; the way out is an `if` / `break` / `end` first, in the middle or last
                    c = new(); out.append('%s%s = %d' % (pad, c, rng.randrange(0, 4))); ro.append(c); rmark = len(ro)
                    bound = rng.choice(['5', '6', 'KA', rng.choice(params)]); cc = rng.choice(['ge', 'uge', 'gt', 'eq', 'ugt'])
                    if bound in params: out.append('%sw%d = and %s 7' % (pad, n[0], bound)); bound = 'w%d' % n[0]
                    way = '%s  if %s %s %s\n%s    break\n%s  end' % (pad, cc if cc != 'eq' else 'uge', c, bound, pad, pad)
                    where = rng.randrange(3)
                    out.append(pad + 'loop')
                    if where == 0: out.append(way)
                    else: block(ind + 1, depth + 1, rng.randrange(1, 3), True)
                    if where == 1: out.append(way)
                    if rng.random() < .3: out.append('%s  if %s %s %s\n%s    break\n%s  end' % (pad, rng.choice(CC), val(), val(), pad, pad))
                    block(ind + 1, depth + 1, rng.randrange(0, 3), True)
                    out.append('%s  %s = add %s 1' % (pad, c, c))
                    if where == 2: out.append(way)
                    del ints[mark:], ro[rmark:]; out.append(pad + 'end')
                elif k < .92 and depth < 3:
                    v = new(); out.append('%sfor %s 0 %s' % (pad, v, rng.choice(['3', '5', 'KA']))); ro.append(v); rmark = len(ro) - 1
                    block(ind + 1, depth + 1, rng.randrange(1, 4), True)
                    if rng.random() < .4: out.append('%s  if %s %s %s\n%s    break\n%s  end' % (pad, rng.choice(CC), val(), val(), pad, pad))
                    del ints[mark:], ro[rmark:]; out.append(pad + 'end')
                else:
                    out.append('%s%s = %s' % (pad, rng.choice(ints), expr()))
            if depth: del ro[ro0:]                              # what a block declares ends with it
        if guard:                                               # the quick way out: parameters and constants only
            a = rng.choice(params); b = rng.choice(params + [str(rng.choice(NUMS)), 'KA', str(rng.getrandbits(40))])
            if rng.random() < .1: a, b = b, a                    # a constant first is no quick way out, and must still be right
            out.append('  if %s %s %s\n    ret %s\n  end' % (rng.choice(CC), a, b, rng.choice(params + [str(rng.choice(NUMS)), 'KA', str(rng.getrandbits(62))])))
        block(1, 0, budget, False)
        out.append('  x = xor %s %s' % (rng.choice(ints), rng.choice(ints)))
        for v in ints[:6]: out.append('  x = mul x 31\n  x = add x %s' % v)
        out.append('  ret x')
        return '\n'.join(out)
    src = 'const KA 6\nstatic S1 64\n'
    src += 'fn m b:buf p:i64 q:i64 -> i64\n' + body(['p', 'q'], [], rng.randrange(1, 4), rng.random() < .5) + '\nendfn\n'
    src += 'fn h b:buf p:i64 q:i64 -> i64\n' + body(['p', 'q'], ['m'], rng.randrange(8, 16), rng.random() < .7) + '\nendfn\n'
    src += 'fn e p:i64 b:buf q:i64 -> i64\n' + body(['p', 'q'], [], rng.randrange(6, 12), True).replace('call e b', 'call e') + '\nendfn\n'
    g = body(['p', 'q'], ['h', 'h', 'm', 'E'], rng.randrange(10, 26), rng.random() < .3)
    lines = []
    for l in g.split('\n'):                                    # e takes its buf second
        if 'call E b ' in l:
            head, args = l.split('call E b '); a = args.split(); l = '%scall e %s b %s' % (head, a[0], a[1])
        lines.append(l)
    src += 'fn g b:buf p:i64 q:i64 -> i64\n' + '\n'.join(lines) + '\nendfn\n'
    a, b = rng.choice(NUMS), rng.getrandbits(rng.choice([3, 20, 64]))
    src += 'fn f -> i64\n  b = static S1\n  x = call g b %d %d\n  y = call g b x 3\n  z = call h b y x\n  w = call e z b 2\n  x = mul x 7\n  x = add x y\n  x = xor x z\n  x = add x w\n' % (a, b)
    src += '  for i 0 8\n    v = ld64 b i\n    x = mul x 33\n    x = add x v\n  end\n  ret x\nendfn\n'
    return src


def one(seed):
    rng = random.Random(seed); src = gen(rng)
    try: want = vm(src)
    except pcore.PError as e:
        return None if 'too many live values' in str(e) else (False, 'case %d: the reference refuses: %s\n%s' % (seed, e, src), 0)
    got = native(src, 'c%d' % seed)
    return got == want, 'case %d: self-hosted %r, VM %r\n%s' % (seed, got, want, src), want == 'trap'


if __name__ == '__main__':
    # processes, not threads: a thread that starts a program while another writes one gets "text file busy"
    with cf.ProcessPoolExecutor(min(4, os.cpu_count() or 1), multiprocessing.get_context('fork')) as ex:
        done = [x for x in ex.map(one, range(CASES), chunksize=10) if x]
    for good, what, _ in done: check(good, what)
    check(len(done) > CASES * .8, 'only %d of %d random programs could be compared' % (len(done), CASES))
    traps = sum(t for _, _, t in done)
    check(traps < len(done) * .5, 'too many of the programs trap (%d of %d) to say much' % (traps, len(done)))

    # a system call takes its fourth argument in r10: a value that is last used as its fifth must not live there.
    # mmap of file -1 is refused with EBADF (-9); with the 2 of the fourth argument in its place the answer is another one
    got = native('fn f -> i64 !os\n  n = 1\n  r = 0\n  for i 0 2\n    fd = sub n 2\n    r = syscall 9 0 4096 1 2 fd 0\n    n = add n r\n    n = sub n r\n  end\n  ret r\nendfn\n', 'sys')
    check(got == -9 & M64, "a value last used as a system call's fifth argument arrives whole (%r)" % (got,))

    # the fast forms are there: look at the code of small fixed functions
    def code(fn):
        elf, err = build(fn + '\nfn main -> i64 !os\n  ret 0\nendfn\n')
        check(elf is not None, 'compiles: %s\n%s' % (err, fn))
        return elf
    # 6. the quick way out comes before the frame: cmp rdi, 2 ; jge ; mov rax, rdi ; ret, and only then push rbp
    fib = code('fn fib n:i64 -> i64\n  if lt n 2\n    ret n\n  end\n  a = sub n 1\n  x = call fib a\n  b = sub n 2\n  y = call fib b\n  x = add x y\n  ret x\nendfn')
    quick = bytes.fromhex('4883ff02' '7d04' '4889f8' 'c3' '55')
    check(quick in fib, 'a function that starts with a test of its parameter returns before it makes a frame')
    slow = code('fn fib n:i64 -> i64\n  m = add n 0\n  if lt m 2\n    ret n\n  end\n  a = sub n 1\n  x = call fib a\n  ret x\nendfn')
    check(bytes.fromhex('7d04' '4889f8' 'c3' '55') not in slow, 'but not when the test needs a value the function has to work out')
    # 1. and 4. the argument is made in r10 by one instruction: lea r10, [r13 - 1] ; mov rdi, r10
    check(bytes.fromhex('4d8d55ff' '4c89d7') in fib, "a call's argument is worked out in a register, in one instruction")
    # 3. ror r32, 7 with no count in cl, and the mask as a 32-bit move
    rot = code('fn r a:i64 b:i64 -> i64\n  x = rotr32 a 7\n  y = and b 0xffffffff\n  x = add x y\n  ret x\nendfn')
    check(b'\xc1\xc8\x07' in rot or b'\xc1\xc9\x07' in rot or b'\xc1\xca\x07' in rot or b'\xc1\xcb\x07' in rot or b'\xc1\xce\x07' in rot or b'\xc1\xcf\x07' in rot,
          'a 32-bit rotation by a constant is one instruction')
    check(b'\xd3\xc8' not in rot and b'\xb9\xff\xff\xff\xff' not in rot, 'and neither it nor the 32-bit mask loads a constant first')
    # 5. mov byte [rdi + r*1], 1 has its constant inside
    st = code('fn s b:buf n:i64\n  for i 0 n\n    st8 b i 1\n  end\nendfn')
    check(any(bytes([0x42, 0xc6, 0x04, sib, 0x01]) in st or bytes([0xc6, 0x04, sib, 0x01]) in st for sib in range(256)), 'a constant is stored without a register')
    # 2. a loop that begins with its way out has one jump a round: no jmp back to the top (e9 with a negative distance)
    lp = code('fn c n:i64 -> i64\n  i = 0\n  s = 0\n  loop\n    if ge i n\n      break\n    end\n    s = add s i\n    i = add i 1\n  end\n  ret s\nendfn')
    back = [i for i in range(len(lp) - 5) if lp[i] == 0xe9 and lp[i + 4] == 0xff and lp[i + 3] == 0xff]
    check(not back, 'a loop that begins with `if` / `break` / `end` jumps back with the test itself')
    print('pc_fast: %d checks ok (%d random programs, %d of them trap)' % (ok, len(done), traps))
