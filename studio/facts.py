"""Facts about P-Type, read from the source every time: the parts of both compilers, every function, what calls
what, and one function followed from source to machine code. Nothing here is typed in by hand except the one-line
description of each part (PARTS), and tests/test_studio.py fails if a compiler file has none.
"""
import ast, bisect, difflib, glob, json, os, re, shutil, subprocess, sys, tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'compiler'))

# stage, title, what it does, files. `protected`: an agent may not change it together with anything else (prove.py).
PARTS = [
    ('lower', 'Lowering', 'Every sister language becomes core P-Type', ['ppre.py', 'pexpr.py', 'praise.py', 'pcon.py', 'pmo.py']),
    ('verify', 'Verifier', 'Parses, then checks types, bounds and capabilities. The one part everything trusts.', ['pcore.py']),
    ('optimise', 'Optimiser', 'Tidies, inlines, and picks settings per function', ['popt.py', 'plearn.py', 'ptune.py']),
    ('x86_64', 'x86-64', 'PCs and servers', ['px86.py', 'prt.py']),
    ('aarch64', 'AArch64', 'ARM machines, and bare metal; pca64 reads what pc reads', ['pa64.py', 'pa64bare.py', 'pca64.py']),
    ('riscv64', 'RISC-V', 'RISC-V machines', ['prv64.py']),
    ('design', 'Design', 'dP pages and their script', ['dp.py', 'pjs.py']),
    ('tools', 'Tools', 'Commands, reports and packages', ['pcli.py', 'preport.py', 'ppm.py']),
]
KERNELS = 'examples/bench3.p'
PROGRAMS = [KERNELS, 'selfhost/pc.p'] + ['std/*.p', 'lib/*.p']


def read(p):
    with open(os.path.join(ROOT, p), encoding='utf-8') as f:
        return f.read()


def git(*a, cwd=None):
    r = subprocess.run(['git', *a], cwd=cwd or ROOT, capture_output=True, text=True)
    return r.stdout.strip() if r.returncode == 0 else ''


def program_files():
    out = []
    for g in PROGRAMS:
        out += sorted(os.path.relpath(p, ROOT).replace(os.sep, '/') for p in glob.glob(os.path.join(ROOT, g)))
    return out


# ------------------------------------------------------------------ P-Type sources, read as text
FN = re.compile(r'^\s*fn\s+([A-Za-z_]\w*)(.*)$')
SECTION = re.compile(r'^;\s*-{8,}\s*(.+?)\s*$')


def scan_p(path):
    """every function of a P-Type file: name, first line, line count, calls, section heading above it"""
    lines = read(path).splitlines()
    fns, cur, section, sections = [], None, None, []
    for n, l in enumerate(lines, 1):
        m = SECTION.match(l)
        if m and cur is None:
            section = m.group(1); sections.append(dict(title=section, line=n))
        code = l.split(';')[0]
        m = FN.match(code)
        if m:
            cur = dict(name=m.group(1), line=n, section=section, head=code.strip(), calls=[])
        elif cur is not None:
            cur['calls'] += re.findall(r'\bcall\s+([A-Za-z_]\w*)', code) + re.findall(r'\b([A-Za-z_]\w*)\(', code)
            if code.strip() == 'endfn':
                cur['lines'] = n - cur['line'] + 1; fns.append(cur); cur = None
    names = {f['name'] for f in fns}
    for f in fns:
        f['calls'] = sorted({c for c in f['calls'] if c in names})
    for a, b in zip(sections, sections[1:] + [dict(line=len(lines) + 1)]):
        a['lines'] = b['line'] - a['line']
    return dict(file=path, lines=len(lines), sections=sections, functions=fns)


def scan_py(path):
    src = read(path); tree = ast.parse(src); fns = []
    def visit(node, prefix):
        for x in getattr(node, 'body', []):
            if isinstance(x, ast.ClassDef): visit(x, x.name + '.')
            elif isinstance(x, ast.FunctionDef):
                calls = set()
                for c in ast.walk(x):
                    if isinstance(c, ast.Call):
                        calls.add(c.func.id if isinstance(c.func, ast.Name) else getattr(c.func, 'attr', ''))
                fns.append(dict(name=prefix + x.name, line=x.lineno, lines=x.end_lineno - x.lineno + 1, calls=sorted(calls - {''})))
    visit(tree, '')
    imports = sorted({a.name for n in ast.walk(tree) if isinstance(n, ast.Import) for a in n.names} | {n.module for n in ast.walk(tree) if isinstance(n, ast.ImportFrom) and n.module})
    return dict(file=path, lines=len(src.splitlines()), functions=fns, imports=imports)


# ------------------------------------------------------------------ one function, source to machine code
CC = dict(eq='==', ne='!=', lt='<', le='<=', gt='>', ge='>=', ult='<u', ule='<=u', ugt='>u', uge='>=u')
OP = {'add': '+', 'sub': '-', 'mul': '*', 'and': '&', 'or': '|', 'xor': '^', 'shl': '<<', 'shr': '>>'}


def ir_text(ins, name, mod):
    k = ins[0]
    def o(x):
        if x is None: return ''
        if x[0] == 'r': return name(x[1])
        v = x[1] - (1 << 64) if x[1] >> 63 else x[1]
        return str(v) if abs(v) < 1 << 16 else hex(x[1])
    if k == 'set': return f'{name(ins[1])} = {o(ins[2])}'
    if k == 'alu':
        if ins[4] is None: return f'{name(ins[2])} = {ins[1]} {o(ins[3])}'
        if ins[1] in OP: return f'{name(ins[2])} = {o(ins[3])} {OP[ins[1]]} {o(ins[4])}'
        return f'{name(ins[2])} = {ins[1]} {o(ins[3])} {o(ins[4])}'
    if k == 'ld': return f'{name(ins[2])} = {name(ins[3])}.u{ins[1]}[{o(ins[4])}]'
    if k == 'st': return f'{name(ins[2])}.u{ins[1]}[{o(ins[3])}] = {o(ins[4])}'
    if k == 'len': return f'{name(ins[1])} = len {name(ins[2])}'
    if k == 'slice': return f'{name(ins[1])} = slice {name(ins[2])} {o(ins[3])} {o(ins[4])}'
    if k == 'call':
        args = ', '.join(o(a) if isinstance(a, tuple) else str(a) for a in ins[3])
        return (f'{name(ins[2])} = ' if ins[2] is not None else '') + f'{mod.funcs[ins[1]].name}({args})'
    if k == 'if': return f'if {o(ins[2])} {CC[ins[1]]} {o(ins[3])}'
    if k == 'assert': return f'assert {o(ins[2])} {CC[ins[1]]} {o(ins[3])}'
    if k == 'ret': return 'ret' + (f' {o(ins[1])}' if ins[1] is not None else '')
    return ' '.join([k] + [str(x[1] if isinstance(x, tuple) and len(x) == 2 else x) for x in ins[1:] if x is not None])


def dead_ranges(rows, end):
    """instructions no path reaches: after an unconditional jump or return, up to the next jump target"""
    targets = {r['to'] for r in rows if r.get('to') is not None}
    dead, out = False, []
    for r, nxt in zip(rows, [x['at'] for x in rows[1:]] + [end]):
        if r['at'] in targets: dead = False
        if dead: out.append([r['at'], nxt]); r['dead'] = True
        if r['text'].split()[0] in ('jmp', 'ret', 'ud2'): dead = True
    return out


def disassemble(code):
    """[(offset, bytes, text, jump target)] for a whole module, or None without objdump"""
    tool = shutil.which('objdump')
    if not tool: return None
    with tempfile.NamedTemporaryFile(suffix='.bin', delete=False) as f: f.write(code)
    try:
        r = subprocess.run([tool, '-D', '-b', 'binary', '-m', 'i386:x86-64', '-M', 'intel', '-w', f.name], capture_output=True, text=True)
    finally: os.unlink(f.name)
    if r.returncode: return None
    out = []
    for l in r.stdout.splitlines():
        m = re.match(r'\s*([0-9a-f]+):\t([0-9a-f ]+?)\s*\t(.*)$', l)
        if not m: continue
        t = re.sub(r'\s+', ' ', m.group(3)).strip()
        j = re.match(r'j\w+ 0x([0-9a-f]+)$', t)
        out.append((int(m.group(1), 16), len(m.group(2).split()), t, int(j.group(1), 16) if j else None, m.group(2)))
    return out


class Program:
    """a P-Type file through the reference compiler, keeping the link between source, steps and machine code"""
    def __init__(self, path):
        import pcli, px86, pcore
        self.path = path
        self.mod, self.d = pcli.front(os.path.join(ROOT, path), keep_all=True)
        info = pcore.verify(self.mod)
        self.code, self.offs = px86.compile_module(self.mod, info, {}, 0, self.d['back'])
        self.marks = px86.compile_module.marks
        self.dis = disassemble(self.code)
        order = sorted(self.offs.items(), key=lambda t: t[1])
        self.end = {n: (order[i + 1][1] if i + 1 < len(order) else len(self.code)) for i, (n, _) in enumerate(order)}
        self.names = {o: n for n, o in order}
        self.starts = [r[0] for r in self.dis] if self.dis else []
        self.dbg = {f.name: f for f in self.d['dbg'].funcs}
        self.src = read(path).splitlines()

    def steps(self, f):
        """the optimised steps with the source line each came from. The optimiser keeps no line numbers, so the two
        instruction lists are aligned by kind and operation; a step it invented takes the line before it."""
        g = self.dbg[f.name]
        origins = getattr(self.d['text'], 'origins', ())
        key = lambda i: (i[0], i[1]) if i[0] in ('alu', 'if', 'ld', 'st', 'call') else (i[0],)
        a, b = [key(i) for i in g.body], [key(i) for i in f.body]
        line = {}
        for m in difflib.SequenceMatcher(None, a, b, autojunk=False).get_matching_blocks():
            for k in range(m.size):
                pl = g.lines[m.a + k] if m.a + k < len(g.lines) else 0
                if 0 < pl <= len(origins) and origins[pl - 1][0].endswith(os.path.basename(self.path)): line[m.b + k] = origins[pl - 1][1]
        names, last, out, ind = {}, None, [], 0
        for s, n, _ in g.decls: names.setdefault(s, n)
        nm = lambda s: names.get(s, f't{s}')
        for i, ins in enumerate(f.body):
            last = line.get(i, last)
            if ins[0] in ('end', 'else'): ind -= 1
            try: t = ir_text(ins, nm, self.mod)
            except (TypeError, IndexError, KeyError): t = ' '.join(map(str, ins))
            out.append(dict(text='  ' * max(ind, 0) + t, line=last, new=i not in line))
            if ins[0] in ('loop', 'if', 'else'): ind += 1
        return out

    def machine(self, f, steps):
        a, e = self.offs[f.name], self.end[f.name]
        while e > a and self.code[e - 1] == 0xCC: e -= 1
        marks = self.marks[f.name]; at = [m[0] for m in marks]
        def step_of(off):
            i = bisect.bisect_right(at, off) - 1
            return marks[i][1] if i >= 0 else -3
        rows = []
        if self.dis:
            i = bisect.bisect_left(self.starts, a)
            while i < len(self.dis) and self.dis[i][0] < e:
                o, n, t, to, hx = self.dis[i]; i += 1
                s = step_of(o - a)
                c = re.match(r'call 0x([0-9a-f]+)$', t)
                if c: t = 'call ' + self.names.get(int(c.group(1), 16), 'runtime')
                rows.append(dict(at=o - a, text=t if to is None else f'{t.split()[0]} +{to - a:#x}', to=None if to is None else to - a, step=s, hex=hx))
        else:
            cuts = sorted({0, *[m for m in at if m < e - a], e - a})
            for x, y in zip(cuts, cuts[1:]): rows.append(dict(at=x, text=self.code[a + x:a + y].hex(' '), step=step_of(x)))
        for r in rows: r['line'] = steps[r['step']]['line'] if 0 <= r['step'] < len(steps) else None
        dead = dead_ranges(rows, e - a) if self.dis else None
        return e - a, rows, dead

    def fn(self, name, detail=True):
        f = self.mod.funcs[self.mod.func(name)]
        st = self.steps(f); size, rows, dead = self.machine(f, st)
        r = dict(file=self.path, name=name, params=list(f.params), ret=f.ret, caps=list(f.caps), ir=len(f.body), bytes=size,
                 settings=self.d['srcs'].get(name), dead=dead)
        if detail:
            r['steps'], r['machine'] = st, rows
        return r


_programs = {}
def program(path):
    if path not in _programs: _programs[path] = Program(path)
    return _programs[path]


def lens(path, name):
    """everything about one function, for a screen or an agent"""
    s = next((f for f in scan_p(path)['functions'] if f['name'] == name), None)
    if s is None: raise KeyError(f'no function {name} in {path}')
    r = program(path).fn(name)
    src = read(path).splitlines()[s['line'] - 1:s['line'] - 1 + s['lines']]
    return dict(r, line=s['line'], lines=s['lines'], source=src, calls=s['calls'])


# ------------------------------------------------------------------ everything
def load_jsonl(name):
    p = os.path.join(ROOT, 'studio', 'data', name)
    if not os.path.exists(p): return []
    return [json.loads(l) for l in open(p, encoding='utf-8') if l.strip()]


def load_changes():
    return [json.load(open(p, encoding='utf-8')) for p in sorted(glob.glob(os.path.join(ROOT, 'studio', 'changes', '*.json')))]


def facts(details=False):
    fam = json.loads(read('brand/family.json'))
    parts = []
    for pid, title, does, files in PARTS:
        fs = [scan_py('compiler/' + f) for f in files]
        parts.append(dict(id=pid, title=title, does=does, protected=pid == 'verify', lines=sum(f['lines'] for f in fs),
                          files=[dict(f, functions=f['functions']) for f in fs]))
    programs, functions = [], []
    for path in program_files():
        s = scan_p(path); p = None; why = None
        try: p = program(path)
        except Exception as e: why = str(e)          # a library that only compiles as part of another program
        for f in s['functions']:
            r = dict(f, file=path)
            if p is not None and p.mod.func(f['name']) is not None: r.update(p.fn(f['name'], detail=details))
            if details: r['source'] = read(path).splitlines()[f['line'] - 1:f['line'] - 1 + f['lines']]
            functions.append(r)
        programs.append(dict(file=path, lines=s['lines'], sections=s['sections'], functions=len(s['functions']), alone=p is not None, why=why))
    called = {}
    for f in functions:
        for c in f['calls']: called.setdefault((f['file'], c), []).append(f['name'])
    for f in functions: f['callers'] = called.get((f['file'], f['name']), [])
    return dict(version=read('VERSION').strip(), commit=git('rev-parse', '--short', 'HEAD'), date=git('show', '-s', '--format=%cs', 'HEAD'),
                edited=bool(git('status', '--porcelain', '--', 'compiler', 'selfhost', 'std', 'lib', 'bootstrap')),
                family=[dict(id=x['id'], name=x['name'], colour=x['colour'], purpose=x['purpose'], where=x['where']) for x in fam['primary']],
                parts=parts, programs=programs, functions=functions, seed_bytes=os.path.getsize(os.path.join(ROOT, 'bootstrap', 'pc-x86_64')),
                disassembler=shutil.which('objdump') is not None,
                scores=load_jsonl('scores.jsonl'), experiments=load_jsonl('experiments.jsonl'), health=(load_jsonl('health.jsonl') or [None])[-1],
                changes=load_changes())
