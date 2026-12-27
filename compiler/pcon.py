#!/usr/bin/env python3
"""pcon: contract types. Four kinds of value that a program cannot make by accident, and a record that cannot be
written without them. They exist at compile time only: after this pass every one is a plain i64 and the output
is core P-Type, so the verifier, the optimiser and the self-hosted compiler need to know nothing about them.

  time   when: seconds since 1970-01-01 UTC. Time.unknown (0) says the time is not known
  conf   how sure: 0 to 1000 (Conf.max)
  src    where from: a kind (Src.told, Src.noticed, ...) and a reference number below 2^56
  epi    what sort of knowledge: Epi.stated, Epi.observed, Epi.inferred, Epi.predicted, Epi.superseded, Epi.retracted

  t = time(secs)   c = conf(n)   s = src(Src.told, ref)   e = epi(Epi.stated)      the only ways to make one
  n = raw(c)   k = srckind(s)   r = srcref(s)                                      the only ways to take the number out
  fn f c:conf t:time -> src       parameters and results carry the type; a call is checked against it
  contract fn f c:conf -> src     the same for a function in a file that is compiled separately
  struct Audit at:time who:src what:4 end     a typed field takes its width from the type (8, 8, 2, 1 bytes)
  claim Fact id:4 words:8 end                 a struct that always starts with at:time src:src conf:conf epi:epi
  know BUF Fact BASE at=t src=s conf=c epi=e id=n words=w     the only way to write a claim: all four, and every field
  x = get BUF Fact.conf BASE                  a typed field read back has its type; bytes that are not one trap

Everything else done with a typed value is refused: arithmetic, a store, a comparison with a plain number, a call
to a function that does not take one, a return from a function that does not say so. A name keeps one kind for the
whole function. ppre.py lowers struct, claim, know, get and put and leaves three marks for check() below:
`conchk TYPE V WHAT`, `x = __as TYPE v` and `contract fn`, none of which a source file may write itself."""
import re
from pcore import PError

TYPES = {'time': 8, 'src': 8, 'conf': 2, 'epi': 1}
WORD = {'time': 'a time', 'src': 'a source', 'conf': 'a confidence', 'epi': 'an epistemic status', None: 'a plain number'}
MAKE = {'time': 'time(seconds)', 'src': 'src(Src.told, ref)', 'conf': 'conf(n) with n from 0 to 1000', 'epi': 'epi(Epi.stated)'}
SRC = ['told', 'noticed', 'document', 'sensor', 'model', 'derived', 'system', 'peer']        # 1..8; 0 is never a source
EPI = ['stated', 'observed', 'inferred', 'predicted', 'superseded', 'retracted']             # 1..6; 0 is never a status
CONF_MAX = 1000
REF_LIMIT = 1 << 56
HEADER = [('at', 'time'), ('src', 'src'), ('conf', 'conf'), ('epi', 'epi')]                  # the start of every claim
PRELUDE = ([f'const Src.{k} {i + 1}' for i, k in enumerate(SRC)] + [f'const Epi.{k} {i + 1}' for i, k in enumerate(EPI)]
           + [f'const Conf.max {CONF_MAX}', 'const Time.unknown 0'])
MAKERS = {'time': 1, 'conf': 1, 'epi': 1, 'raw': 1, 'srckind': 1, 'srcref': 1, 'src': 2}     # word -> operands
CCS = ('eq', 'ne', 'lt', 'le', 'gt', 'ge', 'ult', 'ule', 'ugt', 'uge')
LIT = re.compile(r'^-?(0x[0-9a-fA-F]+|\d+)$')
SCRATCH = re.compile(r'^(_t\d+|_r|__\w*)$')              # the compiler's own temporaries: retyped by each assignment
USES = re.compile(r'(?<![\w.])(Src|Epi|Conf|Time)\.[a-z]')


class Reg:
    """what is known across the files of one compilation: typed signatures, and whether any contract form was used"""
    def __init__(self):
        self.sigs, self.used = {}, False


def err(n, msg):
    raise PError(f"line {n}: contract: {msg}")


def field(spec, n):
    """`name:8` or `name:conf` -> (name, width in bytes, type or None)"""
    if ':' not in spec: raise PError(f"line {n}: a field is NAME:WIDTH or NAME:TYPE, found '{spec}'")
    name, w = spec.split(':', 1)
    if w in TYPES: return name, TYPES[w], w
    try: return name, int(w), None
    except ValueError: raise PError(f"line {n}: field {name}: '{w}' is not a width in bytes (1, 2, 4, 8) or a type (time, conf, src, epi)")


def valid(ty, v, tmp='__v'):
    """core lines that trap unless the number in v can be a value of type ty"""
    if ty == 'conf': return [f'assert ule {v} {CONF_MAX}']
    if ty == 'src': return [f'{tmp} = shr {v} 56', f'{tmp} = sub {tmp} 1', f'assert ult {tmp} {len(SRC)}']
    if ty == 'epi': return [f'{tmp} = sub {v} 1', f'assert ult {tmp} {len(EPI)}']
    return []


def _sig(t, n):
    """tokens after `fn`: NAME p:TY ... [-> TY] [!cap ...] -> (name, [param types], return type, the line with plain types)"""
    if len(t) < 1: err(n, 'fn needs a name')
    ptypes, ret, plain, i = [], None, [t[0]], 1
    while i < len(t):
        x = t[i]
        if x == '->' and i + 1 < len(t):
            r = t[i + 1]
            if r in TYPES: ret, r = r, 'i64'
            plain += ['->', r]; i += 2; continue
        if ':' in x and not x.startswith('!'):
            nm, ty = x.split(':', 1)
            if ty in TYPES: ptypes.append((nm, ty)); x = nm + ':i64'
            else: ptypes.append((nm, None))
        elif not x.startswith('!'):
            ptypes.append((x, None))
        plain.append(x); i += 1
    return t[0], ptypes, ret, ' '.join(plain)


def _typed(sig): return sig[1] is not None or any(sig[0])


def check(lines, origins, fname, reg):
    """Type-check the core lines of one file (lines adopted from a module were checked when it was loaded and pass
    through) and take the types out. Returns (lines, origins)."""
    own = [o[0] == fname for o in origins]
    toks = [l.split(';')[0].replace(',', ' ').split() if m else None for l, m in zip(lines, own)]
    # pass 1: every signature, so a call may come before the function it calls
    local = {}
    for t, o in zip(toks, origins):
        if not t: continue
        n = o[1]
        if t[0] == 'contract':
            if len(t) < 3 or t[1] != 'fn': err(n, 'the form is: contract fn NAME p:TYPE ... -> TYPE')
            name, ps, ret, _ = _sig(t[2:], n)
            sig = ([ty for _, ty in ps], ret)
            if not _typed(sig): err(n, f"contract fn {name} names no time, conf, src or epi: it says nothing")
            if local.get(name, sig) != sig: err(n, f"{name} is declared twice with different types")
            local[name] = sig; reg.used = True
        elif t[0] == 'fn' and len(t) >= 2:
            name, ps, ret, _ = _sig(t[1:], n)
            sig = ([ty for _, ty in ps], ret)
            if name in local and local[name] != sig and (_typed(sig) or _typed(local[name])):
                err(n, f"fn {name} does not match its `contract fn` line: the types of the parameters and the result must be the same")
            if _typed(sig): reg.used = True
            if _typed(sig) or name not in reg.sigs: local[name] = sig
    reg.sigs.update(local)

    out, org = [], []
    env, plain, fret, fn_name = {}, set(), None, None
    def ty(x): return env.get(x)
    def what(x): return f"'{x}' is {WORD[ty(x)]}"
    def assign(x, T, n):
        if SCRATCH.match(x):
            if T: env[x] = T
            else: env.pop(x, None)
            return
        if T is None:
            if x in env: err(n, f"'{x}' holds {WORD[env[x]]} in this function and cannot be given a plain number (make one with {MAKE[env[x]]}, or use another name)")
            plain.add(x)
        else:
            if x in plain: err(n, f"'{x}' holds a plain number in this function and cannot be given {WORD[T]}: use another name")
            if env.get(x, T) != T: err(n, f"'{x}' holds {WORD[env[x]]} in this function and cannot be given {WORD[T]}: use another name")
            env[x] = T
    def no_typed(ts, n, doing):
        for x in ts:
            if ty(x): err(n, f"{what(x)}, not a number, and cannot be used in {doing}: take the number out with raw({x})")
    def same(a, b, n, doing, order=True):
        if ty(a) != ty(b): err(n, f"{doing} compares {WORD[ty(a)]} ('{a}') with {WORD[ty(b)]} ('{b}'): both sides must be the same kind")
        if ty(a) in ('src', 'epi') and not order: err(n, f"{WORD[ty(a)]} can only be compared with == and !=")
    def named(prefix, names, x, n):
        if not x.startswith(prefix + '.'): return False
        if x[len(prefix) + 1:] not in names: err(n, f"'{x}' is not one of {', '.join(prefix + '.' + k for k in names)}")
        return True

    for line, t, o in zip(lines, toks, origins):
        if t is None or not t:
            out.append(line); org.append(o); continue
        n = o[1]
        def emit(*ls):
            for l in ls: out.append(l); org.append(o)
        if USES.search(line): reg.used = True
        k = t[0]
        if k == 'contract': continue
        if k == 'fn':
            fn_name, ps, fret, plain_line = _sig(t[1:], n)
            env = {nm: ty_ for nm, ty_ in ps if ty_}; plain = {nm for nm, ty_ in ps if not ty_}
            if fn_name in MAKERS: err(n, f"'{fn_name}' makes or opens a contract value and cannot be the name of a function")
            emit('fn ' + plain_line if _typed(reg.sigs.get(fn_name, ([], None))) else line); continue
        if k == 'conchk':
            T, v, where = t[1], t[2], ' '.join(t[3:])
            if ty(v) != T:
                err(n, f"{where} needs {WORD[T]}, and {what(v) if not LIT.match(v) else repr(v) + ' is a plain number'} (make one with {MAKE[T]})")
            continue
        if len(t) >= 3 and t[1] == '=':
            x, op, a = t[0], t[2], t[3:]
            if op == '__as' and len(a) == 2:
                assign(x, a[0], n); emit(f'{x} = {a[1]}'); continue
            if op in MAKERS and len(a) == MAKERS[op]:
                reg.used = True
                if op in ('raw', 'srckind', 'srcref'):
                    v = a[0]
                    if op == 'raw' and not ty(v): err(n, f"raw takes the number out of a time, a confidence, a source or a status, and {what(v) if not LIT.match(v) else v + ' is a plain number'} already")
                    if op != 'raw' and ty(v) != 'src': err(n, f"{op} takes a source, and {what(v)}")
                    assign(x, None, n)
                    emit({'raw': f'{x} = {v}', 'srckind': f'{x} = shr {v} 56', 'srcref': f'{x} = and {v} {hex(REF_LIMIT - 1)}'}[op]); continue
                for v in a:
                    if ty(v): err(n, f"{op}(...) is made from plain numbers, and {what(v)}")
                v = a[-1]
                if op == 'time': emit(f'{x} = {v}')
                elif op == 'conf':
                    if LIT.match(v):
                        if not 0 <= int(v, 0) <= CONF_MAX: err(n, f"a confidence is from 0 to {CONF_MAX}, and {v} is not")
                    elif v != 'Conf.max': emit(*valid('conf', v))
                    emit(f'{x} = {v}')
                elif op == 'epi':
                    if LIT.match(v): err(n, f"an epistemic status is named, not numbered: write one of {', '.join('Epi.' + e for e in EPI)}")
                    if not named('Epi', EPI, v, n): emit(*valid('epi', v, '__s'))
                    emit(f'{x} = {v}')
                else:
                    kind, ref = a
                    if LIT.match(kind): err(n, f"the kind of a source is named, not numbered: write one of {', '.join('Src.' + s for s in SRC)}")
                    if LIT.match(ref):
                        if not 0 <= int(ref, 0) < REF_LIMIT: err(n, f"the reference of a source is from 0 to 2^56 - 1, and {ref} is not")
                    else: emit(f'assert ult {ref} {hex(REF_LIMIT)}')
                    if not named('Src', SRC, kind, n): emit(f'__s = sub {kind} 1', f'assert ult __s {len(SRC)}')
                    emit(f'__s = shl {kind} 56', f'{x} = or __s {ref}')
                assign(x, op, n); continue
            if len(t) == 3:                                   # a copy keeps the kind
                assign(x, ty(op), n); emit(line); continue
            if op == 'call' or (op == 'try' and a[:1] == ['call']):
                f, args = (a[0], a[1:]) if op == 'call' else (a[1], a[2:])
                assign(x, call(f, args, n, reg, ty, what), n); emit(line); continue
            if op == 'sel' and len(a) == 5 and a[0] in CCS:
                same(a[1], a[2], n, 'sel', a[0] in ('eq', 'ne'))
                if ty(a[3]) != ty(a[4]): err(n, f"sel chooses between {WORD[ty(a[3])]} ('{a[3]}') and {WORD[ty(a[4])]} ('{a[4]}'): both must be the same kind")
                assign(x, ty(a[3]), n); emit(line); continue
            if op in ('min', 'max', 'umin', 'umax') and len(a) == 2 and (ty(a[0]) or ty(a[1])):
                if ty(a[0]) != ty(a[1]) or ty(a[0]) not in ('time', 'conf'): err(n, f"{op} takes two times or two confidences, and {what(a[0])} while {what(a[1])}")
                assign(x, ty(a[0]), n); emit(line); continue
            no_typed(a, n, f"'{op}'")
            assign(x.split(':')[0], None, n); emit(line); continue
        if k == 'call' and len(t) >= 2:
            call(t[1], t[2:], n, reg, ty, what); emit(line); continue
        if k == 'try' and len(t) >= 3 and t[1] == 'call':
            call(t[2], t[3:], n, reg, ty, what); emit(line); continue
        if k == 'ret':
            v = t[1] if len(t) > 1 else None
            if v is not None and ty(v) != fret:
                if fret: err(n, f"fn {fn_name} returns {WORD[fret]}, and {what(v) if not LIT.match(v) else v + ' is a plain number'} (make one with {MAKE[fret]})")
                err(n, f"{what(v)}, and fn {fn_name} does not say it returns one: write `-> {ty(v)}` on the fn line, or return raw({v})")
            emit(line); continue
        if k in ('if', 'assert', 'while') and len(t) == 4 and t[1] in CCS:
            same(t[2], t[3], n, k, t[1] in ('eq', 'ne')); emit(line); continue
        if k == 'for' and len(t) >= 2: assign(t[1], None, n)
        no_typed(t[1:], n, f"'{k}'")
        emit(line)
    return out, org


def call(f, args, n, reg, ty, what):
    """check the arguments of a call against what is known of f; returns the type of the result"""
    sig = reg.sigs.get(f)
    if sig is None:
        for a in args:
            if ty(a): err(n, f"{what(a)}, and {f} is not known to take one: give {f} a typed parameter, declare it with `contract fn {f} ...`, or pass raw({a})")
        return None
    ptypes, ret = sig
    for i, a in enumerate(args):
        P = ptypes[i] if i < len(ptypes) else None
        if ty(a) != P:
            if P: err(n, f"argument {i + 1} of {f} must be {WORD[P]}, and {what(a) if not LIT.match(a) else a + ' is a plain number'} (make one with {MAKE[P]})")
            err(n, f"argument {i + 1} of {f} is a plain number, and {what(a)}: pass raw({a})")
    return ret


def prelude(lines, origins, fname):
    """the names Src.told ..., Epi.stated ..., Conf.max and Time.unknown, in front of a file that uses contracts"""
    return PRELUDE + lines, [(fname, 1, '')] * len(PRELUDE) + origins
