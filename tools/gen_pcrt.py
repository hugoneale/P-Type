#!/usr/bin/env python3
"""Writes the bulk vector helpers into selfhost/pc/veccode.p: the table of operations (from pcore.VECS) and the x86-64 machine code of
compiler/rt/x86_64.asm as compiler/prt.py holds it. pc has no way to carry data yet, so the bytes are written as calls of e8.
Run after tools/build_rt.py, then selfhost/bootstrap.sh.  --check only says whether pc.p is up to date."""
import os, subprocess, sys
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'compiler'))
import prt
from pcore import VECS, VECOPS
PC = os.path.join(ROOT, 'selfhost', 'pc', 'veccode.p')
B0, B1 = '; vec-begin: written by tools/gen_pcrt.py from compiler/pcore.py and compiler/rt/x86_64.asm, do not edit\n', '; vec-end\n'


def block():
    blob = prt.blob('x86_64')[0]
    o = [B0, '; what the word v is as a vector operation: 0 none, else 1 + its number | bufs << 8 | takes a value << 16 | gives one << 17\n',
         'fn vec_of v:i64 -> i64\n  r = 0\n']
    for i, op in enumerate(VECOPS):
        if len(op) > 8: sys.exit('gen_pcrt: %s is over eight letters, pc cannot tell it apart' % op)
        nb, hasx, hasr, _ = VECS[op]
        o.append('  if eq v 0x%x\n    ; %s\n    r = %d\n  end\n' % (int.from_bytes(op.encode(), 'little'), op, (i + 1) | nb << 8 | hasx << 16 | hasr << 17))
    o.append('  ret r\nendfn\n\n; the helpers: a table of %d offsets, then the code (%d bytes)\nfn vec_blob\n' % (len(VECOPS), len(blob)))
    n8 = len(blob) // 8 * 8
    for i in range(0, n8, 8):
        o.append('  call e8 0x%x\n' % int.from_bytes(blob[i:i + 8], 'little'))
    for b in blob[n8:]:
        o.append('  call e1 %d\n' % b)
    o.append('endfn\n')
    o.append(B1)
    return ''.join(o)


text = open(PC).read()
i, j = text.index(B0), text.index(B1) + len(B1)
new = text[:i] + block() + text[j:]
if new != text:
    if '--check' in sys.argv: sys.exit('gen_pcrt: selfhost/pc/veccode.p is not up to date with the vector helpers')
    open(PC, 'w').write(new)
if '--check' not in sys.argv: subprocess.check_call([os.path.join(ROOT, 'selfhost', 'join.sh')])
