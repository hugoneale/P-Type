#!/usr/bin/env python3
"""`pc` reads compact P-Type itself (the section "compact P-Type" of selfhost/pc.p), by the rules of the reference front end.
  1. programs in the compact form: `pc` alone writes the same bytes as `p op` followed by `pc`, and they run to the right result;
  2. `s[i + 1] += 2` with an index that is worked out (both front ends once stored to the wrong place);
  3. an error names the line of the input, not of the lowered text; a broken expression is an error of its own;
  4. core lines pass untouched: an interrupt function's `isr` is not taken for a parameter;
  5. every example and library file in the compact form lowers to the same lines in both front ends."""
import os, subprocess, sys, tempfile
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PC = os.path.join(ROOT, 'bootstrap', 'pc-x86_64'); P = os.path.join(ROOT, 'bin', 'p')
checks = fails = 0
def check(ok, name, why=''):
    global checks, fails
    checks += 1
    if not ok: fails += 1; print('FAIL: ' + name + ' ' + str(why)[:300])

def pc(text):
    r = subprocess.run([PC], input=text.encode(), capture_output=True)
    return r.returncode, r.stdout, r.stderr.decode().strip()

def op(text, d):
    f = os.path.join(d, 'a.p'); open(f, 'w').write(text)
    r = subprocess.run([sys.executable, P, 'op', f], capture_output=True, text=True)
    return r.stdout if r.returncode == 0 else None

def run(img, d):
    f = os.path.join(d, 'a.out'); open(f, 'wb').write(img); os.chmod(f, 0o755)
    return subprocess.run([f]).returncode

PROGS = [("""fn h a b -> i64
  ret a * 3 + b
endfn
fn main -> i64 !os
  s = 0
  for i 0 10
    s += h(i, 1) ^ (i << 2)
  end
  ret s & 127
endfn
""", sum((i * 3 + 1) ^ (i << 2) for i in range(10)) & 127),
("""static B 64
fn fill b:buf n -> i64
  i = 0
  while i < n
    b[i] = i * 7 + 1
    i += 1
  end
  ret len(b)
endfn
fn main -> i64 !os
  b = static B
  n = fill(b, 16)
  t = 0
  for i 0 n-48
    if b[i] u> 100 break
    t += b[i]
  end
  b.u32[2] = t
  b.u16[1] |= 0x100
  ret (b.u32[2] + b.u16[1] + -(~t & 3)) & 255
endfn
""", None),
("""static B 64
fn main -> i64 !os
  s = static B
  i = 2
  s[i + 1] = 40
  s[i + 1] += 2
  s.u64[i * 2 - 1] -= 1
  x = s[3] + s.u64[3] + 2
  if (x) == 42 + 1
    ret s[i + 1]
  end
  ret 0
endfn
""", 42),
("""fn sum3 a b c -> i64
  ret a + b + c
endfn
fn main -> i64 !os
  le = 5
  r = 0
  if (le) < 6
    r = sum3(le, udiv(le * 4, 3), rotl32(1, 4))
  end
  assert r > 0
  k = 0
  loop
    k += 1
    if k >= 3 break
    if k == 1 cont
  end
  ret r + k
endfn
""", 5 + 6 + 16 + 3)]

with tempfile.TemporaryDirectory() as d:
    for k, (src, want) in enumerate(PROGS):
        rc, img, err = pc(src)
        check(rc == 0, f'program {k} compiles in the compact form', err)
        low = op(src, d)
        check(low is not None, f'program {k}: p op takes it')
        if rc == 0 and low is not None:
            rc2, img2, err2 = pc(low)
            check(rc2 == 0 and img2 == img, f'program {k}: pc alone and p op + pc write the same bytes', err2)
            got = run(img, d)
            if want is not None: check(got == want, f'program {k} runs to {want}', got)
            check(got == run(img2, d), f'program {k}: both run the same')

    # 3. errors
    rc, _, err = pc("fn main -> i64 !os\n  x = 1 + 2\n  ; a comment\n  y = x * (3 + 4)\n  while y > 0\n    y -= 1\n  end\n  z = nosuch + 1\n  ret z\nendfn\n")
    check(rc == 1 and err == 'pc: error 4 line 8: a name that is not a number and not a constant\n    z = nosuch + 1', 'an unknown name is reported on its input line, in words, with the line', err)
    rc, _, err = pc("fn main -> i64 !os\n  x = 1 +\n  ret x\nendfn\n")
    check(rc == 1 and err.startswith('pc: error 103 line 2: '), 'an expression that stops short is error 103', err)
    rc, _, err = pc("fn main -> i64 !os\n  x = 1\n  if x + 1\n    x = 2\n  end\n  ret x\nendfn\n")
    check(rc == 1 and err.startswith('pc: error 104 line 3: '), 'a compact test with no comparison is error 104', err)
    rc, _, err = pc("fn main -> i64 !os\n  x = (1 + 2) 3\n  ret x\nendfn\n")
    check(rc == 1 and err.startswith('pc: error 105 line 2: '), 'words left over after an expression are error 105', err)
    rc, _, err = pc("fn main -> i64 !os\n  x = 1 @ 2\n  ret x + 1\nendfn\n")
    check(rc == 1 and err.startswith('pc: error 100 line 3') or err.startswith('pc: error'), 'a sign the compact form does not know is an error', err)

    scoped = "fn g a:i64 -> i64\n  if gt a 0\n    t = 5\n  end\n  ret a\nendfn\nfn main -> i64\n  a = 1\n  if a > 0\n    for i 0 3\n      q = 1\n    end\n  end\n  b = g(a)\n  a = a + %s\n  ret a\nendfn\n"
    rc, _, err = pc(scoped % 'q')
    check(rc == 1 and err.startswith('pc: error 108 line 15: this name was set inside a block that has ended'), 'a name that ended with its block is explained', err)
    rc, _, err = pc(scoped % 't')
    check(rc == 1 and err.startswith('pc: error 4 line 15: '), 'a name of a function compiled in place is not mistaken for one', err)
    rc, _, err = pc("fn f a:i64\nendfn\n")
    check(rc == 1 and err == 'pc: error 90: there is no function main', 'an error about the whole program names no line', err)
    g = subprocess.run([sys.executable, os.path.join(ROOT, 'tools', 'gen_pcerr.py'), '--check'], capture_output=True, text=True)
    check(g.returncode == 0, 'every error of pc.p has its words, and pc.p and the README table are up to date', g.stderr)

    # 4. an interrupt function keeps its mark
    k = open(os.path.join(ROOT, 'examples', 'bare', 'interrupts.p')).read()
    rc, img, err = pc(k)
    check(rc == 0 and len(img) > 1000, 'a kernel with interrupt functions still compiles', err)

    # 5. the same lines as the reference, for every compact file here: pc.p with a main that only lowers and prints
    t = open(os.path.join(ROOT, 'selfhost', 'pc.p')).read()
    t = t[:t.index('fn main -> i64 !os')] + """fn main -> i64 !os
  call readall
  call lowerall
  s = static SRC
  n = call vget VSRCLEN
  p = 0
  while ult p n
    m = sub n p
    w = slice s p m
    r = syscall 1 1 w
    if le r 0
      break
    end
    p = add p r
  end
  ret 0
endfn
"""
    rc, lowp, err = pc(t)
    check(rc == 0, 'a pc that only lowers builds', err)
    lowf = os.path.join(d, 'pclow'); open(lowf, 'wb').write(lowp); os.chmod(lowf, 0o755)
    norm = lambda s: [l.split(';')[0].strip() for l in s.split('\n') if l.split(';')[0].strip()]
    same = other = 0
    files = [os.path.join(ROOT, 'bench', 'ptype', 'kernels.p'), os.path.join(ROOT, 'selfhost', 'pc.p')]
    for sub in ('lib', 'examples', 'std'):
        for r_, _, fs in os.walk(os.path.join(ROOT, sub)):
            files += [os.path.join(r_, f) for f in fs if f.endswith('.p')]
    for f in sorted(files):
        src = open(f, errors='replace').read()
        # the reference does more than lower (use, struct, macro, the sister languages): compare where it only lowers
        if any(l.split() and l.split()[0] in ('use', 'struct', 'enum', 'macro', 'expand', 'table', 'bytes', 'switch', 'test', 'device', 'slot', 'spring',
                                             'motion', 'anim', 'claim', 'import', 'dispatch', 'design', 'pragma', 'sig', 'say', 'print', 'bench', 'fuzz')
               for l in src.split('\n')): continue
        a = subprocess.run([sys.executable, P, 'op', f], capture_output=True, text=True)
        if a.returncode: continue
        b = subprocess.run([lowf], input=src.encode(), capture_output=True)
        if b.returncode == 0 and norm(a.stdout) == norm(b.stdout.decode(errors='replace')): same += 1
        else:
            other += 1; x, y = norm(a.stdout), norm(b.stdout.decode(errors='replace'))
            w = next(((p_, q) for p_, q in zip(x, y) if p_ != q), ('length', f'{len(x)} {len(y)}'))
            print('FAIL: lowers differently:', os.path.relpath(f, ROOT), b.stderr.decode().strip(), w)
    check(other == 0 and same >= 10, f'{same} files lower to the same lines in both front ends, {other} differ')
print(f'pc_compact: {checks - fails} of {checks} checks ok')
sys.exit(1 if fails else 0)
