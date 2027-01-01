#!/usr/bin/env python3
"""`p raise` (compiler/praise.py): core P-Type to the compact form, with the same meaning.
  1. small cases: what is folded, and what must not be (a value used twice, a value needed later, a call moved past a call,
     a name that would lose the line that first assigns it, a variable named like a comparison, names `p op` makes up);
  2. the compiler itself: selfhost/pc.p raised, lowered and compiled gives a compiler that writes the seed byte for byte."""
import re, os, subprocess, sys, tempfile
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'compiler')); sys.path.insert(0, os.path.join(ROOT, 'tools'))
sys.setrecursionlimit(100000)
import praise, raise_check as rc
PC = os.path.join(ROOT, 'bootstrap', 'pc-x86_64')
fails = 0
def check(name, ok, why=''):
    global fails
    print(('PASS ' if ok else 'FAIL ') + name + ('' if ok else '   ' + why))
    fails += 0 if ok else 1

def body(src):
    return [l.strip() for l in praise.raise_text('fn f a:i64 b:buf -> i64\n' + src + '\nendfn').split('\n')[1:-1]]

check('a chain becomes one line', body('i = shl a 4\ni = add i 1\nr = ld64 b i\nret r') == ['ret b.u64[(a << 4) + 1]'])
check('a value used twice stays', body('i = shl a 4\nr = add i i\nret r') == ['i = a << 4', 'ret i + i'])
check('a value needed later stays', body('i = shl a 4\nr = add i 1\nst64 b 0 i\nret r')[0] == 'i = a << 4')
check('a call is not moved past a call', body('x = call g a\ny = call h a\nr = sub y x\nret r')[0] == 'x = g(a)')
check('a load may move past arithmetic', body('x = ld8 b a\ny = add a 1\nr = sub y x\nret r') == ['ret a + 1 - b[a]'])
check('a loop that opens with an exit is a while',
      body('i = 0\nloop\nif ge i a\nbreak\nend\ni = add i 1\nend\nret i') == ['i = 0', 'while i < a', 'i += 1', 'end', 'ret i'])
check('a variable named like a comparison goes in brackets', body('le = add a 1\nif eq le 3\nret 1\nend\nret le')[1] == 'if (le) == 3')
t = body('x = add a 1\ny = mul x 2\nif gt a 0\nx = 5\nelse\nx = 6\nend\nret x')
check('the line that first assigns a name stays when a later use needs it', t[0] == 'x = a + 1', str(t))
t = '\n'.join(body('_t0 = mul a 6\n_t0 = ld64 b _t0\n_t1 = mul a 6\nif gt a 0\n_t1 = 3\nend\n_t1 = add _t1 1\n_t1 = ld64 b _t1\n_t0 = add _t0 _t1\nret _t0'))
low = rc.lower('fn f a:i64 b:buf -> i64\n' + t + '\nendfn')
check('names that `p op` makes up are renamed, so lowering cannot reuse them', '_s0' in t and '_t0 = mul a 6\n_t0 = ld64' not in low.replace('  ', ''), t)

# the compiler, raised, still writes the seed
src = open(os.path.join(ROOT, 'selfhost', 'pc.p')).read()
raised = praise.raise_text(src)
with tempfile.TemporaryDirectory() as d:
    pc2 = os.path.join(d, 'pc2')
    r = subprocess.run([PC], input=rc.lower(raised).encode(), capture_output=True)
    check('pc.p raised and lowered compiles', r.returncode == 0, r.stderr.decode()[:200])
    if r.returncode == 0:
        open(pc2, 'wb').write(r.stdout); os.chmod(pc2, 0o755)
        out = subprocess.run([pc2], input=src.encode(), capture_output=True).stdout
        check('the compiler built from it writes the seed byte for byte', out == open(PC, 'rb').read())
n0, n1 = len(src.split('\n')), len(raised.split('\n'))
gen = sum(len(m.split('\n')) for m in re.findall(r'^; (?:errors|vec)-begin.*?^; (?:errors|vec)-end', src, re.S | re.M))   # written by tools: nothing to fold
check(f'pc.p is shorter raised ({n0} to {n1} lines, {gen} of them generated)', n1 - gen < (n0 - gen) * 0.92)
print('test_raise:', 'all passed' if not fails else f'{fails} failed')
sys.exit(1 if fails else 0)
