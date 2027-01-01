"""Raise core P-Type to compact P-Type: the reverse of pexpr.lower.

    i = shl c 4
    i = add i f            ->   ret b.u64[(c << 4) + f]
    r = ld64 b i
    ret r

A value that is made on one line and used once on the next, and is dead after it, moves into that line. Then
`x = add x e` becomes `x += e`, `if cc a b / break / end` one line, and a loop that opens with such an exit a `while`.
Nothing else changes: comments, names and the order of every load, call and store stay as they were. A function with a
line this file does not know is left alone.

    p raise FILE [-o OUT]      python3 compiler/praise.py FILE

The proof that a raised file means the same is made by the caller: lower it again (`p op`) and compare what the
compiler writes (tools/raise_check.py)."""
import re, sys

BIN = {'or': (1, '|'), 'xor': (2, '^'), 'and': (3, '&'), 'shl': (4, '<<'), 'shr': (4, '>>'),
       'add': (5, '+'), 'sub': (5, '-'), 'mul': (6, '*'), 'div': (6, '/'), 'rem': (6, '%')}
FUNC2 = {'sar', 'udiv', 'urem', 'rotl', 'rotr', 'rotl32', 'rotr32'}
FUNC1 = {'bswap32', 'bswap64', 'popcnt', 'len'}
LOADS = {'ld8': '', 'ld16': '.u16', 'ld32': '.u32', 'ld64': '.u64'}
STORES = {'st8': '', 'st16': '.u16', 'st32': '.u32', 'st64': '.u64'}
TRAPPY = {'div', 'rem', 'udiv', 'urem'}
CC = {'eq': '==', 'ne': '!=', 'lt': '<', 'le': '<=', 'gt': '>', 'ge': '>=', 'ult': 'u<', 'ule': 'u<=', 'ugt': 'u>', 'uge': 'u>='}
INV = {'eq': 'ne', 'ne': 'eq', 'lt': 'ge', 'ge': 'lt', 'gt': 'le', 'le': 'gt', 'ult': 'uge', 'uge': 'ult', 'ule': 'ugt', 'ugt': 'ule'}
# names the compact form reads as operations when they are written as calls
RESERVED = {'add', 'sub', 'mul', 'and', 'or', 'xor', 'shl', 'shr', 'sar', 'div', 'rem', 'udiv', 'urem', 'rotl', 'rotr', 'rotl32',
            'rotr32', 'fadd', 'fsub', 'fmul', 'fdiv', 'feq', 'flt', 'fle', 'f32add', 'f32sub', 'f32mul', 'f32div', 'min', 'max',
            'umin', 'umax', 'shl32', 'shr32', 'sar32', 'src', 'bswap32', 'bswap64', 'popcnt', 'fsqrt', 'itof', 'ftoi', 'f32sqrt',
            'ftof32', 'f32tof', 'abs', 'len', 'u8', 'u16', 'u32', 'i8', 'i16', 'i32', 'time', 'conf', 'epi', 'raw', 'srckind',
            'srcref', 'fn', 'sig', 'import', 'bytes', 'table', 'say', 'print', 'query', 'static', 'slice', 'call', 'mmio', 'rd',
            'try', 'fnref', 'spawn', 'join', 'icall', 'syscall', 'value', 'moving', 'if', 'while', 'for', 'ret', 'return'}
NAME = re.compile(r'^[A-Za-z_][A-Za-z0-9_]*$')
NUM = re.compile(r'^-?(0x[0-9a-fA-F]+|\d+)$')
IDENT = re.compile(r'[A-Za-z_$][\w$]*')
# first words of lines that are whole statements with no block of their own and no compact form to gain
PLAIN = {'outb', 'outw', 'outl', 'cli', 'sti', 'hlt', 'pause', 'fence', 'lidt', 'lgdt', 'ltr', 'invlpg', 'int3', 'int', 'setcr0',
         'setcr3', 'setcr4', 'wrmsr', 'astore', 'dassert', 'st8', 'st16', 'st32', 'st64', 'call', 'syscall'}
MAXLEN = 118


def leaf(x): return bool(NAME.match(x) or NUM.match(x))


class E:
    """An expression: a leaf (name or number) or an operation over expressions. lvl: 0 pure, 1 may trap or reads memory, 2 calls."""
    __slots__ = ('op', 'a', 'lvl')
    def __init__(self, op, a=()):
        self.op, self.a = op, list(a)
        own = 0 if op is None or op in BIN and op not in TRAPPY or op in FUNC1 - {'len'} or op in FUNC2 - TRAPPY else 2 if op == 'call' else 1
        self.lvl = max([own] + [x.lvl for x in self.a if isinstance(x, E)])
    def names(self, out=None):
        out = [] if out is None else out
        for x in self.a:
            if isinstance(x, E): x.names(out)
            elif NAME.match(x): out.append(x)
        return out


def prec(e):
    return BIN[e.op][0] if isinstance(e, E) and e.op in BIN else 9


def show(e, parent=0, right=False):
    if not isinstance(e, E): return e
    op, a = e.op, e.a
    if op is None: return show(a[0], parent, right)
    if op in BIN:
        p, sym = BIN[op]
        s = f'{show(a[0], p)} {sym} {show(a[1], p, True)}'
        return f'({s})' if p < parent or (right and p == parent) else s
    if op in LOADS: return f'{a[0]}{LOADS[op]}[{show(a[1])}]'
    if op == 'call': return f'{a[0]}({", ".join(show(x) for x in a[1:])})'
    return f'{op}({", ".join(show(x) for x in a)})'


def cond(e, cc):
    """A test in the compact form. A left side that begins with a word the core form reads as a comparison (a variable named
    `le`, `eq`, ...) goes in brackets, or the line would be taken for a core one."""
    a = show(e.a[0])
    if a.split()[0] in CC: a = f'({a})'
    return f'{a} {CC[cc]} {show(e.a[1])}'


def subst(e, v, new):
    """Put `new` where the one use of v is. Returns False when something that runs before that place does not commute with it."""
    start = 1 if e.op in LOADS or e.op in STORES or e.op == 'call' else 0
    for k in range(start, len(e.a)):
        x = e.a[k]
        if isinstance(x, E):
            if v in x.names():
                return subst(x, v, new)
            if not (min(x.lvl, new.lvl) == 0 or max(x.lvl, new.lvl) <= 1):
                return False
        elif x == v:
            e.a[k] = new
            return True
    return False


def relevel(e):
    if isinstance(e, E):
        for x in e.a: relevel(x)
        own = 0 if e.op is None or e.op in BIN and e.op not in TRAPPY or e.op in FUNC1 - {'len'} or e.op in FUNC2 - TRAPPY else 2 if e.op == 'call' else 1
        e.lvl = max([own] + [x.lvl for x in e.a if isinstance(x, E)])


class S:
    """One statement. kind: 'def' (dst = expr), 'store', 'callst', 'ret', 'if', 'assert', 'opaque', or a block word."""
    def __init__(self, kind, text, ind):
        self.kind, self.text, self.ind = kind, text, ind
        self.dst = None; self.e = None; self.cc = None; self.head = None
        self.uses = set(); self.defs = set(); self.body = None; self.other = None; self.after = set(); self.changed = False; self.pre = []; self.known = set()

    def render(self):
        if not self.changed: return self.text
        i = self.ind
        if self.kind == 'def':
            e = self.e
            if e.op in COMPOUND and e.a[0] == self.dst and not (isinstance(e.a[1], E) and e.a[1].op is None):
                return f'{i}{self.dst} {BIN[e.op][1]}= {show(e.a[1])}'
            return f'{i}{self.dst} = {show(e)}'
        if self.kind == 'store': return f'{i}{self.e.a[0]}{STORES[self.head]}[{show(self.e.a[1])}] = {show(self.e.a[2])}'
        if self.kind == 'callst': return f'{i}{show(self.e)}'
        if self.kind == 'ret': return f'{i}ret {show(self.e.a[0])}'
        return f'{i}{self.head} {cond(self.e, self.cc)}'


COMPOUND = set(BIN)


def parse_stmt(line):
    ind = line[:len(line) - len(line.lstrip())]
    s = line.strip()
    t = s.split()
    k = t[0]
    def opaque(kind='opaque'):
        st = S(kind, line, ind)
        st.uses = set(x.split('.')[0] for x in IDENT.findall(s))
        return st
    if ';' in s or '"' in s or "'" in s:
        return None if k in ('if', 'while', 'for', 'loop', 'else', 'end', 'break', 'cont', 'trap', 'ret') else opaque()
    if k in ('if', 'assert') and len(t) == 4 and t[1] in CC and leaf(t[2]) and leaf(t[3]):
        st = S(k, line, ind); st.head = k; st.cc = t[1]; st.e = E('cond', t[2:])
        st.uses = set(st.e.names()); return st
    if k == 'if':
        return opaque('ifline' if t[-1] in ('break', 'cont') else 'if')
    if k == 'while': return opaque('while')
    if k == 'for':
        st = opaque('for'); return st
    if k in ('loop', 'else', 'end', 'break', 'cont', 'trap') and len(t) == 1: return S(k, line, ind)
    if k == 'ret':
        if len(t) == 1: return S('ret0', line, ind)
        if len(t) == 2 and leaf(t[1]):
            st = S('ret', line, ind); st.e = E('retv', t[1:]); st.uses = set(st.e.names()); return st
        return opaque('ret0')
    if k in STORES and len(t) == 4 and NAME.match(t[1]) and leaf(t[2]) and leaf(t[3]):
        st = S('store', line, ind); st.head = k; st.e = E(k, t[1:]); st.uses = set(st.e.names()); return st
    if k == 'call' and len(t) >= 2 and NAME.match(t[1]) and t[1] not in RESERVED and all(leaf(x) for x in t[2:]):
        st = S('callst', line, ind); st.e = E('call', t[1:]); st.uses = set(st.e.names()) - {t[1]}; return st
    if len(t) >= 3 and t[1] == '=' and NAME.match(k):
        op, a = t[2], t[3:]
        e = None
        if len(t) == 3 and leaf(op): e = E(None, [op])
        elif (op in BIN or op in FUNC2) and len(a) == 2 and all(map(leaf, a)): e = E(op, a)
        elif op in FUNC1 and len(a) == 1 and leaf(a[0]): e = E(op, a)
        elif op in LOADS and len(a) == 2 and NAME.match(a[0]) and leaf(a[1]): e = E(op, a)
        elif op == 'call' and a and NAME.match(a[0]) and a[0] not in RESERVED and all(map(leaf, a[1:])): e = E('call', a)
        if e is not None:
            st = S('def', line, ind); st.dst = k; st.e = e; st.defs = {k}
            st.uses = set(e.names()) - ({a[0]} if op == 'call' else set()); return st
        st = opaque()
        if NAME.match(k) and len(t) >= 3 and NAME.match(op) and not re.search(r'[\[\](),+*/%&|^~<>!-]', s.split('=', 1)[1]):
            st.defs = {k}; st.uses = set(x.split('.')[0] for x in IDENT.findall(s.split('=', 1)[1]))   # a core line of some other kind
        return st
    if k in PLAIN: return opaque()
    if re.match(r'^[A-Za-z_$][\w.$]*\s*(\(|\[|[-+*/%&|^]=|<<=|>>=)', s): return opaque()    # already compact
    return None


def build(stmts):
    """Nest a flat list into blocks. Returns the tree or None when the words do not pair up."""
    pos = [0]
    def block(stop):
        out = []
        while pos[0] < len(stmts):
            st = stmts[pos[0]]
            if st.kind in stop: return out
            pos[0] += 1
            if st.kind in ('if', 'loop', 'for', 'while'):
                st.body = block(('else', 'end') if st.kind == 'if' else ('end',))
                if pos[0] >= len(stmts): raise ValueError
                if stmts[pos[0]].kind == 'else':
                    st.mid = stmts[pos[0]]; pos[0] += 1
                    st.other = block(('end',))
                    if pos[0] >= len(stmts): raise ValueError
                st.close = stmts[pos[0]]; pos[0] += 1
            elif st.kind in ('else', 'end'): raise ValueError
            out.append(st)
        return out
    try:
        tree = block(())
    except ValueError:
        return None
    return tree if pos[0] == len(stmts) else None


def liveness(block, out, brk, head):
    """Backward pass. Sets st.after (what is live once st has run; for an `if`, once its test has run) and returns what is live before."""
    live = set(out)
    for st in reversed(block):
        k = st.kind
        if k in ('if',):
            a = liveness(st.body, live, brk, head)
            b = liveness(st.other, live, brk, head) if st.other is not None else live
            st.after = a | b
            live = st.after | st.uses
        elif k in ('loop', 'for', 'while'):
            inn = set(live) | st.uses if k != 'loop' else set()
            while True:
                h = (inn | live | st.uses) if k != 'loop' else inn
                new = liveness(st.body, h, live, h) | (st.uses | live if k != 'loop' else set())
                if new <= inn: break
                inn |= new
            st.after = set(live)
            live = inn
        elif k == 'break': st.after = set(); live = set(brk)
        elif k == 'cont': st.after = set(); live = set(head)
        elif k in ('ret0', 'trap'):
            st.after = set(); live = set(st.uses)
        elif k == 'ret':
            st.after = set(); live = set(st.uses)
        elif k == 'ifline':
            st.after = set(live); live = live | st.uses | set(brk) | set(head)
        else:
            st.after = set(live)
            live = (live - st.defs) | st.uses
    return live


def occurs_later(v, rest):
    """The line that first gave v a value is about to go. A name lives in the block that first assigns it, so every later use of
    v must still come after an assignment in its own block or one around it. True when that holds."""
    def block(bl, have):
        for st in bl:
            direct = v in st.defs and v not in st.uses
            if v in st.uses and not have: return None
            if st.body is not None:
                inner = have or (st.kind == 'for' and v in st.uses)
                if block(st.body, inner) is None: return None
                if st.other is not None and block(st.other, inner) is None: return None
            if v in st.defs:
                if not direct and not have: return None
                have = True
        return have
    return block(rest, False) is not None


def all_names(st):
    out = set(st.uses) | st.defs
    for b in (st.body, st.other):
        if b:
            for x in b: out |= all_names(x)
    return out


def fold(block, scope):
    """Move single-use values into the line that uses them. scope: names that exist before this block."""
    known = set(scope)
    k = 0
    while k < len(block):
        st = block[k]
        if st.kind in ('if', 'loop', 'for', 'while'):
            inner = set(known) | (st.uses if st.kind == 'for' else set())
            fold(st.body, inner)
            if st.other is not None: fold(st.other, inner)
        if k and block[k - 1].kind == 'def' and st.e is not None and st.kind in ('def', 'store', 'callst', 'ret', 'if', 'assert'):
            d = block[k - 1]; v = d.dst
            n = st.e.names()
            start = 1 if st.kind == 'callst' or st.e.op in LOADS or st.e.op == 'call' or st.kind == 'store' else 0
            cnt = sum(1 for x in walk(st.e) if x == v)
            first = v not in d.known
            if cnt == 1 and not st.pre and (v not in st.after or v in st.defs) and not (st.kind == 'store' and st.e.a[0] == v) \
               and (not first or v in st.defs or occurs_later(v, block[k + 1:])) and d.e.op is not None:
                import copy
                trial = copy.deepcopy(st.e)
                if subst(trial, v, d.e):
                    relevel(trial)
                    old = st.e; st.e = trial; was = st.changed; st.changed = True
                    if len(st.render()) <= MAXLEN:
                        st.uses = (st.uses - {v}) | d.uses | ({v} if v in d.uses else set())
                        st.uses = set(x for x in st.e.names()) - callees(st.e)
                        st.pre = d.pre; known = set(d.known)
                        del block[k - 1]; k -= 1
                        continue
                    st.e = old; st.changed = was
        st.known = set(known)
        known |= st.defs
        k += 1


def walk(e):
    for x in e.a:
        if isinstance(x, E): yield from walk(x)
        else: yield x


def callees(e):
    out = set()
    if e.op == 'call': out.add(e.a[0])
    for x in e.a:
        if isinstance(x, E): out |= callees(x)
    return out


def shape(block, lines):
    """Write the block out, with `if .. break` on one line and `while` for a loop that opens with an exit."""
    one = lambda st: st.kind == 'if' and st.other is None and st.e is not None and len(st.body) == 1 and not st.body[0].pre and not st.close.pre
    for st in block:
        lines += st.pre
        if one(st) and st.body[0].kind in ('break', 'cont'):
            st.changed = True
            lines.append(st.render() + ' ' + st.body[0].kind); continue
        if st.kind == 'loop' and st.body and one(st.body[0]) and st.body[0].body[0].kind == 'break' and not st.body[0].pre:
            c = st.body[0]
            w = f'{st.ind}while {cond(c.e, INV[c.cc])}'
            if len(w) <= MAXLEN:
                lines.append(w)
                shape(st.body[1:], lines); lines += st.close.pre; lines.append(st.close.text); continue
        lines.append(st.render())
        if st.body is not None:
            shape(st.body, lines)
            if st.other is not None:
                lines += st.mid.pre; lines.append(st.mid.text); shape(st.other, lines)
            lines += st.close.pre; lines.append(st.close.text)


def raise_fn(head, body):
    """body: the lines between `fn` and `endfn`. Returns new lines, or the same ones when the function is left alone."""
    stmts, pend = [], []
    text = '\n'.join(body)
    if re.search(r'\b_(t\d+|r)\b', text):                # names `p op` makes up for itself: lowering the raised lines would
        if re.search(r'\b_(s\d+|sr)\b', text): return body  # use them again, so the ones already here get names of their own
        body = re.sub(r'\b_t(\d+)\b', r'_s\1', re.sub(r'\b_r\b', '_sr', text)).split('\n')
    for ln in body:
        s = ln.strip()
        if not s or s.startswith(';'):
            pend.append(ln); continue
        st = parse_stmt(ln)
        if st is None: return body
        st.pre = pend; pend = []
        stmts.append(st)
    tail = pend
    tree = build(stmts)
    if tree is None: return body
    params = set()
    for x in head.split()[2:]:
        if x == '->' or x.startswith('!'): break
        params.add(x.split(':')[0])
    for st in stmts: st.known = set()
    liveness(tree, set(), set(), set())
    if FULL:
        for st in stmts:
            if st.e is not None: st.changed = True
    fold(tree, params)
    lines = []
    shape(tree, lines)
    return lines + tail


FULL = True      # write every statement in the compact form, not only the ones that took a value in


def raise_text(text, only=None, skip=None):
    """only / skip: sets of function names to raise or to leave alone."""
    out, lines, k = [], text.split('\n'), 0
    while k < len(lines):
        ln = lines[k]
        if ln.startswith('fn ') and len(ln.split()) > 1:
            j = k + 1
            while j < len(lines) and lines[j].strip() != 'endfn': j += 1
            name = ln.split()[1]
            body = lines[k + 1:j]
            ok = j < len(lines) and (only is None or name in only) and (skip is None or name not in skip)

            out.append(ln)
            out += raise_fn(ln, body) if ok else body
            k = j
            continue
        out.append(ln); k += 1
    return '\n'.join(out)


def split_fns(text):
    """The functions of a program, each as one string, in order."""
    out, cur = [], None
    for l in text.split('\n'):
        if l.startswith('fn '): cur = [l]
        elif cur is not None:
            cur.append(l)
            if l.strip() == 'endfn': out.append('\n'.join(cur)); cur = None
    return out


if __name__ == '__main__':
    a = sys.argv[1:]
    t = raise_text(open(a[0]).read())
    if '-o' in a: open(a[a.index('-o') + 1], 'w').write(t)
    else: sys.stdout.write(t)
