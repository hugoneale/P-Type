#!/usr/bin/env python3
"""Writes pc's error words from selfhost/errors.txt into selfhost/pc/errwords.p and selfhost/README.md.

pc has no strings yet, so each message is packed eight letters to a number and printed by errw.
Run after a change to errors.txt, then selfhost/bootstrap.sh.  --check only says whether the files are up to date."""
import glob, os, re, subprocess, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, 'selfhost', 'errors.txt')
PARTS = os.path.join(ROOT, 'selfhost', 'pc')
PC = os.path.join(PARTS, 'errwords.p')
DOC = os.path.join(ROOT, 'selfhost', 'README.md')
B0, B1 = '; errors-begin: written by tools/gen_pcerr.py from selfhost/errors.txt, do not edit\n', '; errors-end\n'
D0, D1 = '<!-- errors-begin: written by tools/gen_pcerr.py -->\n', '<!-- errors-end -->\n'


def read():
    out = []
    for ln in open(SRC, encoding='ascii'):
        ln = ln.strip()
        if not ln or ln.startswith('#'):
            continue
        n, words = ln.split(' ', 1)
        if len(words) > 80:
            sys.exit('gen_pcerr: error %s is over 80 characters' % n)
        out.append((int(n), words))
    if [n for n, _ in out] != sorted(set(n for n, _ in out)):
        sys.exit('gen_pcerr: numbers must rise and not repeat')
    return out


def block(errs):
    o = [B0, 'fn errtext e:i64 !os\n']
    for n, words in errs:
        o.append('  if eq e %d\n    ; %s\n' % (n, words))
        b = words.encode('ascii')
        for i in range(0, len(b), 8):
            o.append('    call errw 0x%x\n' % int.from_bytes(b[i:i + 8], 'little'))
        o.append('  end\n')
    o.append('endfn\n')
    o.append(B1)
    return ''.join(o)


def table(errs):
    o = [D0, '| Error | Meaning |\n|---|---|\n']
    o += ['| %d | %s |\n' % e for e in errs]
    o.append(D1)
    return ''.join(o)


def put(path, a, b, new):
    text = open(path, encoding='utf-8').read()
    i, j = text.index(a), text.index(b) + len(b)
    return path, text, text[:i] + new + text[j:]


def main():
    errs = read()
    used = set(int(x) for x in re.findall(r'(?:call die |die\(|call noname \w+ )(\d+)', ''.join(open(p).read() for p in glob.glob(PARTS + '/*.p'))))
    miss = sorted(used - set(n for n, _ in errs))
    if miss:
        sys.exit('gen_pcerr: pc.p raises errors with no words: %s' % miss)
    stale = 0
    for path, old, new in (put(PC, B0, B1, block(errs)), put(DOC, D0, D1, table(errs))):
        if old != new:
            stale = 1
            if '--check' not in sys.argv:
                open(path, 'w', encoding='utf-8').write(new)
    if '--check' not in sys.argv: subprocess.check_call([os.path.join(ROOT, 'selfhost', 'join.sh')])
    if '--check' in sys.argv and stale:
        sys.exit('gen_pcerr: selfhost/pc/errwords.p or selfhost/README.md is not up to date with errors.txt')


main()
