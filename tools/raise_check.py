#!/usr/bin/env python3
"""Raise a core P-Type program to the compact form and prove, function by function, that it still compiles to the same bytes.

    python3 tools/raise_check.py PROGRAM.p [--pc bootstrap/pc-x86_64] [-o RAISED.p] [--keep FILE]

PROGRAM.p is a whole program as `pc` takes it. It is compiled as it is; then raised (compiler/praise.py), lowered again
(`p op`) and compiled. A function whose machine code differs is put back as it was, and the two are compiled again, until
the two images are byte for byte the same. Prints how many functions were raised and writes the names of the ones put back."""
import os, re, subprocess, sys
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'compiler'))
import praise, pexpr
sys.setrecursionlimit(100000)


def compile_(pc, text, tag):
    """(image, [(address, name)], '') or (None, line of the error, message)."""
    import tempfile
    with tempfile.NamedTemporaryFile() as mp:
        p = subprocess.run(['sh', '-c', f'exec "$0" 3> "$1"', pc, mp.name], input=('map 3\n' + text).encode(), capture_output=True)
        if p.returncode:
            m = re.search(rb'line (\d+)', p.stderr)
            return None, int(m.group(1)) - 1 if m else -1, p.stderr.decode(errors='replace').strip()
        fns = [(int(l[:16], 16), l[17:].strip()) for l in open(mp.name).read().splitlines() if l.strip()]
    return p.stdout, fns, ''


def lower(text):
    """The compact statements of every function to core lines, as `p op` does it (compiler/pexpr.py), and nothing else."""
    out, inside = [], False
    for n, l in enumerate(text.split('\n'), 1):
        s = l.strip()
        if l.startswith('fn '): inside = True; pexpr.BUFW.clear()
        elif s == 'endfn': inside = False
        elif inside and re.match(r'''[^;"']*["']''', s): pass          # a text or a character: pc takes it out itself
        elif inside and s and not s.startswith(';'):
            low = pexpr.lower(s, n)
            if low is not None:
                out += low; continue
        out.append(l)
    return '\n'.join(out)


def fn_at(text, line):
    name = None
    for k, l in enumerate(text.split('\n')):
        if l.startswith('fn '): name = l.split()[1]
        if k + 1 >= line: return name
    return name


class Program:
    """The program cut at its functions, with each function's raised and lowered text made once."""
    def __init__(self, src):
        self.parts, self.fn = [], {}          # parts: plain text or a function name, in order
        cur, plain = None, []
        for l in src.split('\n'):
            if cur is None and l.startswith('fn ') and len(l.split()) > 1:
                self.parts.append('\n'.join(plain)); plain = []; cur = [l]
            elif cur is not None:
                cur.append(l)
                if l.strip() == 'endfn':
                    n = cur[0].split()[1]; t = '\n'.join(cur)
                    r = praise.raise_text(t)
                    try: low = lower(r)
                    except Exception: r = low = t
                    self.fn[n] = (t, r, low); self.parts.append((n,)); cur = None
            else: plain.append(l)
        self.parts.append('\n'.join(plain if cur is None else plain + cur))
        self.changed = {n for n, (t, r, low) in self.fn.items() if r != t}

    def text(self, bad, which):
        """which: 1 the raised program, 2 the raised program lowered again. Functions in bad are as they were."""
        return '\n'.join(p if isinstance(p, str) else self.fn[p[0]][0 if p[0] in bad else which] for p in self.parts)


def main():
    a = sys.argv[1:]
    opt = lambda n, d=None: a[a.index(n) + 1] if n in a else d
    pc = opt('--pc', os.path.join(ROOT, 'bootstrap', 'pc-x86_64'))
    src = open(a[0]).read()
    base, fns, err = compile_(pc, src, 'base')
    if base is None: sys.exit(f'the program does not compile as it is: {err}')
    P = Program(src)
    order = sorted(fns)
    size = {n: (order[k + 1][0] - ad if k + 1 < len(order) else None) for k, (ad, n) in enumerate(order)}
    calls = {n: set(re.findall(r'\bcall (\w+)', t[0])) for n, t in P.fn.items()}
    short = {n: sum(1 for l in t[0].split('\n') if l.strip() and not l.strip().startswith(';')) <= 40 for n, t in P.fn.items()}
    bad = set(P.fn) - P.changed
    same = lambda: compile_(pc, P.text(bad, 2), '')[0] == base
    rounds, blamed, limit = 0, set(), int(opt('--tries', '600'))
    while True:
        rounds += 1
        low = P.text(bad, 2)
        img, fns2, err = compile_(pc, low, 'raised')
        if img is None:
            n = fn_at(low, fns2)
            if n is None or n in bad: sys.exit(f'the raised program does not compile: {err}')
            bad.add(n); print(f'  put back {n}: {err}'); continue
        if img == base: break
        o2 = sorted(fns2)
        diff = set()
        for k, (ad, n) in enumerate(o2):                      # functions of another length
            ln = o2[k + 1][0] - ad if k + 1 < len(o2) else None
            if ln is None:                                    # the last function: nothing after it says where it ends
                if not diff and (len(img) != len(base) or img[ad - BASE:] != base[ad - BASE:]): diff.add(n)
            elif ln != size[n]: diff.add(n)
        if not diff:                                          # every address is where it was: look at the bytes of each
            for k, (ad, n) in enumerate(o2[:-1]):
                if img[ad - BASE:o2[k + 1][0] - BASE] != base[ad - BASE:o2[k + 1][0] - BASE]: diff.add(n)
        new = diff - bad
        if new:
            bad |= new
            print(f'  round {rounds}: {len(new)} functions compile to other bytes and are put back'); continue
        # Only functions already put back differ: a short function compiled into them (or into one compiled into them) is the
        # cause. Put every such function back, then raise them again by halves to find the few that matter.
        seen, todo = set(), list(diff)
        while todo:
            for c in calls.get(todo.pop(), ()):
                if c not in seen and short.get(c): seen.add(c); todo.append(c)
        cand = sorted(seen - bad)
        if not cand: sys.exit(f'the images differ in {sorted(diff)[:5]} and no raised function explains it')
        bad |= set(cand); blamed |= set(cand)
        print(f'  round {rounds}: {len(cand)} short functions that are compiled into others are put back for now')
    # the image is the same. Raise the ones put back without proof again, by halves, to find the few that do change a caller
    culprits, tries = [], [0]
    def add(xs):
        if tries[0] >= limit: return
        bad.difference_update(xs); tries[0] += 1
        if same(): return
        bad.update(xs)
        if len(xs) == 1: culprits.append(xs[0]); return
        add(xs[:len(xs) // 2]); add(xs[len(xs) // 2:])
    if blamed:
        add(sorted(blamed))
        print(f'  of those {len(blamed)}, {len(blamed - bad)} are raised after all ({tries[0]} compilations)')
    put = bad & P.changed
    print(f'{len(P.fn)} functions: {len(P.changed)} have a shorter form, {len(P.changed) - len(put)} of those compile to the same bytes '
          f'and {len(put)} do not; the image with them raised is the same {len(base)} bytes')
    if opt('-o'): open(opt('-o'), 'w').write(P.text(bad, 1))
    if opt('--all'): open(opt('--all'), 'w').write(P.text(set(), 1))
    if opt('--keep'): open(opt('--keep'), 'w').write('\n'.join(sorted(put)) + '\n')


BASE = 0x100000   # where a bare image is loaded: byte 0 of the file
if __name__ == '__main__':
    main()
