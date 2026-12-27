"""Contract types (compiler/pcon.py): time, conf, src, epi and claims.
  1  the example runs the same in the VM and as native code, and the run-time checks trap
  2  every way of leaving out a source, a confidence, a time or a status, or of passing a plain number off as one,
     is refused at compile time with E-CONTRACT and the line it is on
  3  a program that uses none of this gets nothing added, and the types leave nothing behind: the lowered example
     builds with the self-hosted compiler"""
import os, subprocess, sys, tempfile
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SEED = os.path.join(ROOT, 'bootstrap', 'pc-x86_64')
P = [sys.executable, os.path.join(ROOT, 'bin', 'p')]
TMP = tempfile.mkdtemp()
ok = 0
def check(c, what):
    global ok
    if not c: print('FAIL:', what); sys.exit(1)
    ok += 1
def p(*args, **kw): return subprocess.run(P + list(args), capture_output=True, **kw)
def tmpfile(name, text):
    f = os.path.join(TMP, name); open(f, 'w').write(text); return f
EX = os.path.join(ROOT, 'examples', 'contracts.p')

# ---- 1
r = p('test', EX)
check(r.returncode == 0 and b'0 failures' in r.stdout and r.stdout.count(b'vm: pass   native: pass') == 2, 'the example passes in the VM and natively ' + r.stdout.decode()[-300:])
for back in ([], ['--vm']):
    r = p('run', EX, 'too_sure', '1000', *back); check(r.returncode == 0 and r.stdout.split()[-1:] == [b'1000'], f'conf(1000) is a confidence {back}')
    r = p('run', EX, 'too_sure', '1001', '--report', 'min', *back); check(r.returncode != 0 and b'E-' in r.stdout + r.stderr, f'conf(1001) traps {back}')
    r = p('run', EX, 'read_empty', '--report', 'min', *back); check(r.returncode != 0 and b'E-' in r.stdout + r.stderr, f'bytes that were never a claim cannot be read as a source {back}')

# ---- 2
HEAD = '''claim Fact id:4 end
struct Audit at:time what:4 end
fn takes c:conf -> i64
  ret 1
endfn
fn gives -> conf
  ret conf(5)
endfn
'''
def body(lines, sig='fn f b:buf n -> i64', tail='  ret 0\n'):
    return HEAD + sig + '\n  t = time(1)\n  s = src(Src.told, 1)\n  c = conf(900)\n  e = epi(Epi.stated)\n' + ''.join('  ' + l + '\n' for l in lines) + tail + 'endfn\n'
r = p('check', tmpfile('good.p', body(['know b Fact 0 at=t src=s conf=c epi=e id=n', 'x = takes(c)', 'c = gives()', 'c2 = c', 'if c2 >= c', 'n = 1', 'end'])))
check(r.returncode == 0, 'the well-formed program is accepted: ' + (r.stdout + r.stderr).decode()[-300:])
NLINE = HEAD.count('\n') + 6          # the line of the first statement after the four values
BAD = [
    ('a claim without a source', ['know b Fact 0 at=t conf=c epi=e id=n'], 'without a source'),
    ('a claim without a confidence', ['know b Fact 0 at=t src=s epi=e id=n'], 'without a confidence'),
    ('a claim without a time', ['know b Fact 0 src=s conf=c epi=e id=n'], 'without a time'),
    ('a claim without an epistemic status', ['know b Fact 0 at=t src=s conf=c id=n'], 'without an epistemic status'),
    ('a claim without one of its own fields', ['know b Fact 0 at=t src=s conf=c epi=e'], "without its field 'id'"),
    ('a plain number as the confidence of a claim', ['know b Fact 0 at=t src=s conf=900 epi=e id=n'], 'Fact.conf needs a confidence'),
    ('a variable that is a plain number as the source', ['know b Fact 0 at=t src=n conf=c epi=e id=n'], 'Fact.src needs a source'),
    ('a time where the confidence goes', ['know b Fact 0 at=t src=s conf=t epi=e id=n'], 'Fact.conf needs a confidence'),
    ('a confidence in a plain field', ['know b Fact 0 at=t src=s conf=c epi=e id=c'], 'not a number'),
    ('put into one field of a claim', ['put b Fact.conf 0 c'], 'written whole'),
    ('put of a plain number into a typed field', ['put b Audit.at 0 n'], 'Audit.at needs a time'),
    ('a raw store of a confidence', ['st64 b 0 c'], 'not a number'),
    ('arithmetic on a confidence', ['x = c + 1'], 'not a number'),
    ('a confidence compared with a plain number', ['if c > 500', 'n = 1', 'end'], 'both sides must be the same kind'),
    ('a confidence compared with a time', ['if c == t', 'n = 1', 'end'], 'both sides must be the same kind'),
    ('sources put in order', ['s2 = src(Src.model, 2)', 'if s < s2', 'n = 1', 'end'], '== and !='),
    ('a plain number passed as a confidence', ['x = takes(n)'], 'argument 1 of takes must be a confidence'),
    ('a literal passed as a confidence', ['x = takes(900)'], 'argument 1 of takes must be a confidence'),
    ('a confidence passed to a function that does not take one', ['x = plain(c)'], 'not known to take one'),
    ('a confidence put in a name that held a number', ['n = conf(1)'], 'holds a plain number'),
    ('a number put in a name that held a confidence', ['c = 5'], 'holds a confidence'),
    ('a time put in a name that held a confidence', ['c = time(5)'], 'holds a confidence'),
    ('a confidence over 1000', ['x = conf(1001)'], 'from 0 to 1000'),
    ('a source kind by number', ['x = src(1, 2)'], 'named, not numbered'),
    ('a source kind that does not exist', ['x = src(Src.guess, 2)'], 'is not one of'),
    ('a status that does not exist', ['x = epi(Epi.true)'], 'is not one of'),
    ('raw of a plain number', ['x = raw(n)'], 'already'),
    ('a confidence made from a confidence', ['x = conf(c)'], 'made from plain numbers'),
    ('the compiler\'s own cast written by hand', ['x = __as conf n'], 'cannot be written in a program'),
    ('the compiler\'s own check written by hand', ['conchk conf n'], 'cannot be written in a program'),
]
for what, lines, needle in BAD:
    r = p('check', tmpfile('bad.p', body(lines)), '--report', 'min'); o = (r.stdout + r.stderr).decode()
    check(r.returncode != 0 and 'E-CONTRACT' in o and needle in o, f'refused: {what}\n   got: {o[-300:]}')
    check(f'bad.p:{NLINE}' in o or f'bad.p:{NLINE + 1}' in o, f'the refusal names the line: {what}: {o[-200:]}')
for what, src_, needle in [
    ('returning a plain number as a confidence', HEAD + 'fn f n -> conf\n  ret n\nendfn\n', 'returns a confidence'),
    ('returning a confidence from a function that returns a number', HEAD + 'fn f n -> i64\n  c = conf(n)\n  ret c\nendfn\n', 'does not say it returns one'),
    ('a claim that declares its own conf field', 'claim Bad conf:2 end\n', "already has the field 'conf'"),
    ('know on a plain struct', 'struct S a:8 end\nfn f b:buf\n  know b S 0 a=1\nendfn\n', 'is not a claim'),
    ('a contract fn line that disagrees with the function', 'contract fn f c:conf -> i64\nfn f c:time -> i64\n  ret 0\nendfn\n', 'does not match'),
    ('a function called conf', 'fn conf n -> conf\n  ret conf(n)\nendfn\n', 'cannot be the name of a function'),
]:
    r = p('check', tmpfile('bad.p', src_), '--report', 'min'); o = (r.stdout + r.stderr).decode()
    check(r.returncode != 0 and 'E-CONTRACT' in o and needle in o, f'refused: {what}\n   got: {o[-300:]}')
r = p('explain', 'E-CONTRACT'); check(b'know' in r.stdout, 'p explain E-CONTRACT has an entry')

# a typed function in a file compiled separately is reached through `contract fn`, and through `use`
r = p('check', tmpfile('proto.p', 'contract fn far c:conf t:time -> src\nfn f n -> i64\n  s = far(conf(n), time(n))\n  ret srcref(s)\nendfn\n'))
check(r.returncode != 0 and b'E-CONTRACT' not in r.stdout + r.stderr, 'contract fn: the types are accepted (the function itself is in another file)')
r = p('op', tmpfile('proto2.p', 'contract fn far c:conf -> src\nfn f n -> i64\n  s = far(n)\n  ret 0\nendfn\n')); check(b'argument 1 of far must be a confidence' in r.stdout, 'contract fn: a plain number is refused')
os.makedirs(os.path.join(TMP, 'm'), exist_ok=True)
tmpfile('m/facts.p', 'fn half c:conf -> conf\n  n = raw(c)\n  ret conf(n / 2)\nendfn\n')
r = p('run', tmpfile('m/main.p', 'use facts\nfn main n -> i64\n  k = conf(n)\n  c = call facts.half k\n  ret raw(c)\nendfn\n'), 'main', '800'); check(r.stdout.split()[-1:] == [b'400'], 'a typed function in a module is called with its types: ' + (r.stdout + r.stderr).decode()[-200:])
r = p('check', tmpfile('m/main2.p', 'use facts\nfn main n -> i64\n  c = call facts.half n\n  ret raw(c)\nendfn\n'), '--report', 'min'); check(b'E-CONTRACT' in r.stdout + r.stderr, 'a plain number passed to a typed function in a module is refused')

# ---- 3
for f in ('examples/core.p', 'examples/p7.p', 'examples/family/qp.p', 'examples/family/sp.p', 'lib/fx.p', 'lib/lm.p'):
    new = p('op', os.path.join(ROOT, f)).stdout
    check(b'Src.' not in new and b'contract' not in new and len(new) > 100, f'{f}: a program without contracts gets no contract names')
r = p('op', EX); core = r.stdout.decode()
check(r.returncode == 0 and not any(w in core for w in (':conf', ':time', ':src', ':epi', '__as', 'conchk', 'know ', 'claim ')), 'the lowered example has no types left in it')
# the self-hosted compiler reads core P-Type: it must build the lowered example with a main in front of it
start = core.index('fn test_written_and_read_back'); end_ = core.index('fn read_empty')
prog = 'static FACTS 256\n' + core[:start].replace('static FACTS 256\n', '') + core[end_:] + 'fn main -> i64\n  g = static FACTS\n  now = 5\n  call told g 0 1 42 now\n  k = call kind_of g 0\n  ok = call solid g 0\n  r = add k ok\n  ret r\nendfn\n'
r = subprocess.run([SEED], input=prog.encode(), capture_output=True)
check(r.returncode == 0 and len(r.stdout) > 200, 'the self-hosted compiler builds the lowered example: ' + r.stderr.decode()[-200:])
exe = os.path.join(TMP, 'c'); open(exe, 'wb').write(r.stdout); os.chmod(exe, 0o755)
check(subprocess.run([exe]).returncode == 2, 'and it runs: a told claim has source kind 1 and is solid')
print(f'contracts: {ok} checks passed')
