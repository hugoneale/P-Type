#!/usr/bin/env python3
"""pca64: the dialect of the self-hosted compiler `pc`, compiled for AArch64.

    python3 compiler/pca64.py < program.p > image          (like bootstrap/pc-x86_64 < program.p > image)
    python3 compiler/pca64.py program.p -o image [--map image.map] [--base 0x40080000] [--stack 0x40000]

`pc` writes x86-64 only. NeOS is 220,000 lines in pc's dialect, and the reference front end (pcore.py) reads a
different one: 24 live values a function, reserved words such as `slot`, bufs among the first ten values. This
compiler reads exactly what `pc` reads and writes AArch64, so one source builds the same system for both machines.

  target bare   a flat kernel image for the Linux arm64 boot protocol (QEMU virt `-kernel`, Raspberry Pi kernel8.img):
                Image header, boot stub, exception vectors, code. Statics follow the code and are zeroed by the stub.
  target user   a flat NeOS user image, the same header as pc writes with the machine marked in the version word:
                NUSR, version 1 | 0xA64 << 16, code bytes, data bytes, code base, data base; entry = code base + 32.
                `syscall n a..` is `svc #0x80` with the number in x14 and the arguments in x8 x9 x12 x5 x7 x6, the
                result in x14; main's result is the exit code.

Same rules as pc: every load, store and slice is bounds-checked, division by zero traps, a function may only call
functions whose capabilities it holds, hardware forms need !hw. A violation at run time is `brk #1`.

Hardware forms. Shared with pc: mmio, phys, addr, fnaddr, dataend, cli, sti, hlt, pause, fence, rdtsc (the virtual
counter), aload astore aadd axchg acas (exclusive load and store pairs, so any ARMv8 core runs them), `int N` (svc #N).
Port I/O (inb inw inl outb outw outl) has no instruction here: it becomes a call of the program's own
`fn port_in port:i64 size:i64 -> i64 !hw` and `fn port_out port:i64 v:i64 size:i64 !hw`, which decide what a port is on
this machine (a PCI I/O window, a debug port, or nothing: read all ones, write lost).
`rdtsc` is the virtual counter, or a call of `fn tsc_now -> i64 !hw` when the program has one: code written for a
processor clock of about a GHz can then be given nanoseconds, whatever the counter's own rate is.
AArch64 only: `x = mrs REG`, `msr REG v`, `isb dsb tlbi iciall wfe sev svc`, `tlbiva a`, `dcflush a`, `x = codeend`,
`x = bootarg`, `x = semihost op arg`, `x = hvc a b c d`, `x = smc a b c d`, `x = cpuentry` (address a second processor
starts at: x0 is the top of its exception stack, the word there the stack it runs on; it calls `fn ap_main`).
The other x86 forms (control registers, MSRs, cpuid, descriptor tables, isr/esr functions) are refused by name.

Stacks (target bare): the program runs at EL1 on SP_EL0 (EL1t); every exception arrives on SP_EL1, a stack of its own
that follows the boot stack (64 KiB). So an exception caused by a bad stack is still handled, the saved frame of a
thread always lies at the same place, and a thread's own stack pointer is a word of that frame.
Exceptions: `fn exc_handler frame:i64 kind:i64 -> i64 !hw` gets the address of 38 saved words and the vector number
(0 synchronous, 1 interrupt from the kernel's threads; 4 and 5 from inside a handler; 8 and 9 from a program). The frame
address it returns is the one resumed: the same one, with another thread's words copied in, switches threads. The words:
0-14 x0-x14, 15 ESR, 16 ELR, 17 where it came from (3: a program), 18 SPSR, 19 SP_EL0 (the stack pointer of what was
running, kernel thread or program), 20 FAR, 21-36 x15-x30. Words 14 to 19 and the system call's registers sit
where pc's x86 frame has rax, the error code, rip, cs, rflags, rsp and rdi rsi rdx r10 r8 r9, so kernel code that reads
a saved frame by those numbers is the same source on both machines.
Statics are zeroed by the boot stub from the address in the image header (offset 0x20; 0x28 holds their end), so a
packer can append data for the first static to the file and move that address up.

Code: variables live in registers by weight (x19-x28, and x10-x15 in a function that calls nothing), the rest in the
frame; a name assigned once from a number or a static is a constant, and its bounds checks are done here.
"""
import sys, struct, re

M64 = (1 << 64) - 1
CCS = dict(eq=0, ne=1, lt=11, le=13, gt=12, ge=10, ult=3, ule=9, ugt=8, uge=2)
INV = dict(eq='ne', ne='eq', lt='ge', ge='lt', gt='le', le='gt', ult='uge', uge='ult', ule='ugt', ugt='ule')
ALU2 = ('add', 'sub', 'mul', 'and', 'or', 'xor', 'shl', 'shr', 'sar', 'div', 'rem', 'udiv', 'urem',
        'rotl', 'rotr', 'rotl32', 'rotr32')
ALU1 = ('bswap32', 'bswap64', 'popcnt')
X86ONLY = ('rdmsr', 'wrmsr', 'cpuid', 'lidt', 'lgdt', 'ltr', 'invlpg',
           'setcr0', 'setcr3', 'setcr4', 'cr0', 'cr2', 'cr3', 'cr4', 'iframe', 'mbinfo', 'mbmagic', 'rflags', 'int3')
SYSREGS = {'sctlr_el1': (3, 0, 1, 0, 0), 'cpacr_el1': (3, 0, 1, 0, 2), 'ttbr0_el1': (3, 0, 2, 0, 0), 'ttbr1_el1': (3, 0, 2, 0, 1),
           'tcr_el1': (3, 0, 2, 0, 2), 'esr_el1': (3, 0, 5, 2, 0), 'far_el1': (3, 0, 6, 0, 0), 'mair_el1': (3, 0, 10, 2, 0),
           'vbar_el1': (3, 0, 12, 0, 0), 'elr_el1': (3, 0, 4, 0, 1), 'spsr_el1': (3, 0, 4, 0, 0), 'sp_el0': (3, 0, 4, 1, 0),
           'currentel': (3, 0, 4, 2, 2), 'daif': (3, 3, 4, 2, 1), 'nzcv': (3, 3, 4, 2, 0), 'midr_el1': (3, 0, 0, 0, 0),
           'mpidr_el1': (3, 0, 0, 0, 5), 'id_aa64mmfr0_el1': (3, 0, 0, 7, 0), 'id_aa64isar0_el1': (3, 0, 0, 6, 0),
           'id_aa64pfr0_el1': (3, 0, 0, 4, 0), 'cntfrq_el0': (3, 3, 14, 0, 0), 'cntvct_el0': (3, 3, 14, 0, 2),
           'cntpct_el0': (3, 3, 14, 0, 1), 'cntv_ctl_el0': (3, 3, 14, 3, 1), 'cntv_tval_el0': (3, 3, 14, 3, 0),
           'cntv_cval_el0': (3, 3, 14, 3, 2), 'cntp_ctl_el0': (3, 3, 14, 2, 1), 'cntp_tval_el0': (3, 3, 14, 2, 0),
           'cntkctl_el1': (3, 0, 14, 1, 0), 'tpidr_el1': (3, 0, 13, 0, 4), 'tpidr_el0': (3, 3, 13, 0, 2),
           'tpidrro_el0': (3, 3, 13, 0, 3), 'hcr_el2': (3, 4, 1, 1, 0), 'vbar_el2': (3, 4, 12, 0, 0),
           'rndr': (3, 3, 2, 4, 0), 'par_el1': (3, 0, 7, 4, 0), 'ctr_el0': (3, 3, 0, 0, 1), 'dczid_el0': (3, 3, 0, 0, 7),
           'cnthctl_el2': (3, 4, 14, 1, 0), 'cntvoff_el2': (3, 4, 14, 0, 3), 'spsr_el2': (3, 4, 4, 0, 0),
           'elr_el2': (3, 4, 4, 0, 1), 'sp_el1': (3, 4, 4, 1, 0)}
SP = XZR = 31
T0, T1, T2, T3, T4 = 16, 17, 8, 18, 9          # scratch
CALLEE = list(range(19, 29))
LEAFPOOL = [10, 11, 12, 13, 14, 15]
UBASE, UDATA, USTK = 0x8000000000, 0x8000100000, 0xe000
SYSNR, SYSARGS = 14, (8, 9, 12, 5, 7, 6)        # where the kernel's shared code finds them in the saved frame
NUM = re.compile(r'-?(0x[0-9a-fA-F]+|\d+)\Z')


class Err(Exception):
    def __init__(self, msg, line=0):
        super().__init__(msg); self.msg, self.line = msg, line


def s64(x):
    x &= M64
    return x - (1 << 64) if x >> 63 else x


def sysreg_code(name):
    t = SYSREGS.get(name)
    if t is None:
        m = re.fullmatch(r's(\d)_(\d)_c(\d+)_c(\d+)_(\d)', name)
        if not m: return None
        t = tuple(int(x) for x in m.groups())
    o0, o1, cn, cm, o2 = t
    return ((o0 & 1) << 19) | (o1 << 16) | (cn << 12) | (cm << 8) | (o2 << 5)


def logimm(v):
    """the N:immr:imms field of a 64-bit logical immediate, or None"""
    v &= M64
    if v == 0 or v == M64: return None
    for size in (2, 4, 8, 16, 32, 64):
        mask = (1 << size) - 1
        pat = v & mask
        if any(((v >> s) & mask) != pat for s in range(0, 64, size)): continue
        if pat == 0 or pat == mask: return None
        for rot in range(size):
            r = ((pat >> rot) | (pat << (size - rot))) & mask     # r = pat rotated right by rot
            ones = bin(r).count('1')
            if r == (1 << ones) - 1:
                immr = (size - rot) % size
                n = 1 if size == 64 else 0
                imms = ((~(size * 2 - 1)) & 0x3F if size != 64 else 0) | (ones - 1)
                return (n << 12) | (immr << 6) | (imms & 0x3F)
        return None
    return None


class Fn:
    def __init__(self, name, params, ret, caps, line):
        self.name, self.params, self.ret, self.caps, self.line = name, params, ret, caps, line
        self.body = []           # (line, tokens)
        self.off = None


class Prog:
    def __init__(self):
        self.target = None
        self.consts, self.fns, self.fnlist = {}, {}, []
        self.statics, self.stalist = {}, []      # name -> (kind, addr-or-offset, size)
        self.dsize = 0
        self.init = []                           # (name, bytes): statics that start with contents, `static NAME hex 6162`


def tokens(line):
    i = line.find(';')
    if i >= 0: line = line[:i]
    return line.replace(',', ' ').split()


def parse(src):
    P = Prog()
    cur = None
    for n, raw in enumerate(src.split('\n'), 1):
        t = tokens(raw)
        if not t: continue
        k = t[0]
        if cur is not None:
            if k == 'endfn':
                cur = None
            else:
                cur.body.append((n, t))
            continue
        if k == 'target':
            if len(t) != 2 or t[1] not in ('bare', 'user'): raise Err("target bare | target user", n)
            P.target = t[1]
        elif k == 'const':
            if len(t) != 3: raise Err("const NAME VALUE", n)
            v = cval(P, t[2], n)
            if t[1] in P.consts and P.consts[t[1]] != v: raise Err(f"const '{t[1]}' has two values", n)
            P.consts[t[1]] = v
        elif k == 'static' and len(t) == 4 and t[2] == 'hex':
            if t[1] in P.statics: raise Err(f"duplicate static '{t[1]}'", n)
            try: d = bytes.fromhex(t[3])
            except ValueError: d = b''
            if not d: raise Err("static NAME hex: two hex digits for each byte", n)
            P.statics[t[1]] = ('static', None, len(d)); P.stalist.append(t[1]); P.init.append((t[1], d))
        elif k == 'static':
            if len(t) != 3: raise Err("static NAME SIZE", n)
            x = cval(P, t[2], n)
            if not 0 < x <= 0x40000000: raise Err("a static is 1 byte to 1 GiB", n)
            if t[1] in P.statics: raise Err(f"duplicate static '{t[1]}'", n)
            P.statics[t[1]] = ('static', P.dsize, x); P.stalist.append(t[1])
            P.dsize = (P.dsize + x + 15) & ~15
        elif k == 'mmio':
            if len(t) != 4: raise Err("mmio NAME BASE SIZE", n)
            if t[1] in P.statics: raise Err(f"duplicate static '{t[1]}'", n)
            P.statics[t[1]] = ('mmio', cval(P, t[2], n), cval(P, t[3], n))
        elif k == 'fn':
            if len(t) < 2: raise Err("fn NAME ...", n)
            if t[1] in P.fns: raise Err(f"duplicate fn '{t[1]}'", n)
            params, ret, caps, i = [], False, set(), 2
            while i < len(t):
                x = t[i]
                if x in ('isr', 'esr'):
                    e = Err("isr/esr functions are x86 only: on AArch64 every exception goes to exc_handler", n)
                    if ERRORS is None: raise e
                    ERRORS.append(e); i += 1; continue
                if x.startswith('!'): caps.add(x[1:])
                elif x == '->':
                    i += 1
                    if i >= len(t) or t[i] not in ('i64', 'void'): raise Err("-> i64", n)
                    ret = t[i] == 'i64'
                else:
                    if ':' not in x: raise Err(f"parameter '{x}' needs a type", n)
                    nm, ty = x.split(':', 1)
                    if ty not in ('i64', 'buf'): raise Err(f"parameter type '{ty}'", n)
                    params.append((nm, 'b' if ty == 'buf' else 'i'))
                i += 1
            if len(params) > 6 or sum(2 if ty == 'b' else 1 for _, ty in params) > 6:
                raise Err("at most 6 argument slots (a buf takes two)", n)
            cur = Fn(t[1], params, ret, caps, n)
            P.fns[t[1]] = cur; P.fnlist.append(cur)
        else:
            raise Err(f"'{k}' outside a function", n)
    if cur is not None: raise Err("missing endfn", cur.line)
    return P


def cval(P, tok, n):
    if NUM.match(tok): return s64(int(tok, 0))
    if tok in P.consts: return P.consts[tok]
    raise Err(f"unknown constant '{tok}'", n)


class Gen:
    """one function"""
    def __init__(self, P, f, long=False, nstat=2):
        self.P, self.f, self.long, self.nstat = P, f, long, nstat
        self.w = []
        self.labels, self.fix = {}, []
        self.callfix, self.addrfix = [], []       # (word, fn name) ; (word, kind, name, addend)
        self.nl = 0
        self.traps = []                           # pending far trap branches
        self.line = f.line

    # ---------------------------------------------------------------- plumbing
    def err(self, msg): raise Err(f"fn {self.f.name}: {msg}", self.line)
    def e(self, word): self.w.append(word & 0xFFFFFFFF)

    def lab(self):
        self.nl += 1
        return self.nl

    def bind(self, l): self.labels[l] = len(self.w)

    def b(self, l):
        self.fix.append((len(self.w), l, 'b')); self.e(0x14000000)

    def bcc(self, cc, l):
        if self.long:
            self.e(0x54000000 | (2 << 5) | CCS[INV[cc]]); self.b(l)
        else:
            self.fix.append((len(self.w), l, 'c')); self.e(0x54000000 | CCS[cc])

    def cbz(self, r, l, nz=False):
        if self.long:
            self.e((0xB4000000 if nz else 0xB5000000) | (2 << 5) | r); self.b(l)
        else:
            self.fix.append((len(self.w), l, 'c')); self.e((0xB5000000 if nz else 0xB4000000) | r)

    def trap_unless(self, cc):
        """continue when cc holds, else trap"""
        if self.long:
            self.e(0x54000000 | (2 << 5) | CCS[cc]); self.e(0xD4200020)
        else:
            self.fix.append((len(self.w), 0, 'c')); self.e(0x54000000 | CCS[INV[cc]])

    def trap_if_zero(self, r):
        if self.long:
            self.e(0xB5000000 | (2 << 5) | r); self.e(0xD4200020)
        else:
            self.fix.append((len(self.w), 0, 'c')); self.e(0xB4000000 | r)

    # ---------------------------------------------------------------- instructions
    def mov_imm(self, rd, v):
        v &= M64
        if v < 0x10000:
            self.e(0xD2800000 | (v << 5) | rd); return
        if (~v & M64) < 0x10000:
            self.e(0x92800000 | ((~v & 0xFFFF) << 5) | rd); return
        parts = [(v >> (16 * h)) & 0xFFFF for h in range(4)]
        nz = [h for h in range(4) if parts[h]]
        nf = [h for h in range(4) if parts[h] != 0xFFFF]
        if len(nz) > 1 and len(nf) > 1:
            li = logimm(v)
            if li is not None:
                self.e(0xB2000000 | (li << 10) | (XZR << 5) | rd); return       # orr rd, xzr, #imm
        if len(nf) < len(nz):
            first = True
            for h in nf:
                if first: self.e(0x92800000 | (h << 21) | ((~parts[h] & 0xFFFF) << 5) | rd); first = False
                else: self.e(0xF2800000 | (h << 21) | (parts[h] << 5) | rd)
            return
        first = True
        for h in nz:
            self.e((0xD2800000 if first else 0xF2800000) | (h << 21) | (parts[h] << 5) | rd)
            first = False

    def mov(self, rd, rm):
        if rd != rm: self.e(0xAA0003E0 | (rm << 16) | rd)

    def mov_addr(self, rd, kind, name, addend=0):
        """rd = address of a static (+ addend), a function, or a layout symbol: patched when the image is laid out"""
        self.addrfix.append((len(self.w), kind, name, addend))
        self.e(0xD2800000 | rd)
        for h in range(1, self.nstat): self.e(0xF2800000 | (h << 21) | rd)

    def ldr_sp(self, rt, off): self.e(0xF9400000 | ((off // 8) << 10) | (SP << 5) | rt)
    def str_sp(self, rt, off): self.e(0xF9000000 | ((off // 8) << 10) | (SP << 5) | rt)

    def add_imm(self, rd, rn, v, sub=False):
        """rd = rn +- v for 0 <= v < 2^24"""
        op = 0xD1000000 if sub else 0x91000000
        lo, hi = v & 0xFFF, v >> 12
        if hi:
            self.e(op | (1 << 22) | (hi << 10) | (rn << 5) | rd); rn = rd
        if lo or not hi:
            self.e(op | (lo << 10) | (rn << 5) | rd)

    # ---------------------------------------------------------------- variables
    def prescan(self):
        """weights, assignment counts and single constant values of every (name, type)"""
        f = self.f
        W, A, C = {}, {}, {}
        depth = 0
        self.has_call = False
        kinds = []

        def use(tok, ty='i', w=1):
            key = (tok, ty)
            W[key] = W.get(key, 0) + w * (8 ** min(depth, 4))

        def assign(tok, ty, cv=None):
            key = (tok, ty)
            A[key] = A.get(key, 0) + 1
            C[key] = cv
            use(tok, ty)

        for nm, ty in f.params:
            A[(nm, ty)] = 2; W[(nm, ty)] = 1
        for n, t in f.body:
            k = t[0]
            if len(t) >= 3 and t[1] == '=':
                r = t[2]
                if r in ('static', 'mmio'):
                    assign(t[0], 'b', ('s', t[3]) if len(t) == 4 and t[3] in self.P.statics else None)
                elif r in ('slice', 'phys'):
                    if r == 'slice' and len(t) > 3: use(t[3], 'b')
                    for x in t[4 if r == 'slice' else 3:]: use(x)
                    assign(t[0], 'b')
                else:
                    if r in ('call', 'syscall', 'semihost', 'hvc', 'smc', 'inb', 'inw', 'inl') or (r == 'rdtsc' and 'tsc_now' in self.P.fns):
                        self.has_call = True
                        fn = self.P.fns.get(t[3]) if r == 'call' and len(t) > 3 else None
                        for j, x in enumerate(t[4 if r == 'call' else 3:]):
                            isb = fn is not None and j < len(fn.params) and fn.params[j][1] == 'b'
                            if r == 'syscall' and (x, 'b') in A: isb = True
                            use(x, 'b' if isb else 'i')
                    elif r in ('len', 'addr'):
                        if len(t) > 3: use(t[3], 'b')
                    elif r in ('ld8', 'ld16', 'ld32', 'ld64', 'aload', 'aadd', 'axchg', 'acas'):
                        if len(t) > 3: use(t[3], 'b', 2)
                        for x in t[4:]: use(x)
                    elif len(t) == 3:
                        use(r)
                    else:
                        for x in t[3:]: use(x)
                    cv = None
                    if len(t) == 3:
                        if NUM.match(r): cv = ('i', s64(int(r, 0)))
                        elif r in self.P.consts and (r, 'i') not in A: cv = ('i', self.P.consts[r])
                    assign(t[0], 'i', cv)
            elif k in ('st8', 'st16', 'st32', 'st64', 'astore'):
                if len(t) > 1: use(t[1], 'b', 2)
                for x in t[2:]: use(x)
            elif k in ('call', 'syscall', 'outb', 'outw', 'outl'):
                self.has_call = True
                fn = self.P.fns.get(t[1]) if k == 'call' and len(t) > 1 else None
                for j, x in enumerate(t[2 if k == 'call' else 1:]):
                    isb = fn is not None and j < len(fn.params) and fn.params[j][1] == 'b'
                    if k == 'syscall' and (x, 'b') in A: isb = True
                    use(x, 'b' if isb else 'i')
            elif k == 'for':
                if len(t) > 3:
                    use(t[2]); A[(t[1], 'i')] = A.get((t[1], 'i'), 0) + 2
                    kinds.append('loop'); depth += 1
                    use(t[1], 'i', 3); use(t[3])
            elif k in ('loop', 'while'):
                kinds.append('loop'); depth += 1
                for x in t[2:]: use(x)
            elif k == 'if':
                kinds.append('if')
                for x in t[2:]: use(x)
            elif k == 'end':
                if kinds and kinds.pop() == 'loop': depth -= 1
            else:
                for x in t[1:]: use(x)
        self.constof = {key: C[key] for key in A if A[key] == 1 and C.get(key) is not None}
        # homes
        cand = []
        for (nm, ty), w in W.items():
            if (nm, ty) not in A or (nm, ty) in self.constof: continue
            if ty == 'b': cand += [(w, nm, ty, 0), (w, nm, ty, 1)]
            else: cand.append((w, nm, ty, 0))
        cand.sort(key=lambda c: -c[0])
        pool = CALLEE[:] if self.has_call else LEAFPOOL + CALLEE
        self.home, self.used = {}, []
        spills = []
        for w, nm, ty, part in cand:
            if pool:
                r = pool.pop(0); self.home[(nm, ty, part)] = ('r', r)
                if r in CALLEE: self.used.append(r)
            else:
                spills.append((nm, ty, part))
        saved = self.used + ([30] if self.has_call else [])
        self.saved = saved
        base = 8 * len(saved)
        for j, key in enumerate(spills):
            self.home[key] = ('m', base + 8 * j)
        self.frame = (base + 8 * len(spills) + 15) & ~15
        if self.frame > 32760: self.err("frame too large")

    # ---------------------------------------------------------------- operands
    def lookup(self, tok, ty):
        for sc in reversed(self.scopes):
            if tok in sc:
                return sc[tok]
        return None

    def declare(self, tok, ty):
        cur = self.lookup(tok, ty)
        if cur is not None:
            if cur != ty: self.err(f"'{tok}' already has another type")
            return
        self.scopes[-1][tok] = ty

    def opk(self, tok):
        """integer operand: ('i', value) | ('r', reg) | ('m', frame offset)"""
        ty = self.lookup(tok, 'i')
        if ty is not None:
            if ty != 'i': self.err(f"'{tok}' is a buf, a number is needed")
            c = self.constof.get((tok, 'i'))
            if c is not None: return c
            return self.home[(tok, 'i', 0)]
        if NUM.match(tok): return ('i', s64(int(tok, 0)))
        if tok in self.P.consts: return ('i', self.P.consts[tok])
        self.err(f"unknown value '{tok}'")

    def reg(self, o, scratch):
        """operand in a register (scratch when it is not already in one)"""
        if o[0] == 'r': return o[1]
        if o[0] == 'i':
            if o[1] == 0: return XZR
            self.mov_imm(scratch, o[1])
        else: self.ldr_sp(scratch, o[1])
        return scratch

    def regnz(self, o, scratch):
        """like reg, but never the zero register (for places where 31 means sp)"""
        r = self.reg(o, scratch)
        if r == XZR: self.mov_imm(scratch, 0); r = scratch
        return r

    def into(self, rd, o):
        if o[0] == 'r': self.mov(rd, o[1])
        elif o[0] == 'i': self.mov_imm(rd, o[1])
        else: self.ldr_sp(rd, o[1])

    def dst(self, tok, ty='i', part=0):
        """register to compute a result in, and what to do afterwards"""
        h = self.home.get((tok, ty, part))
        if h is None: self.err(f"'{tok}' cannot be assigned here")
        return h[1] if h[0] == 'r' else (T0 if part == 0 else T1)

    def put(self, tok, r, ty='i', part=0):
        h = self.home[(tok, ty, part)]
        if h[0] == 'r': self.mov(h[1], r)
        else: self.str_sp(r, h[1])

    def target(self, tok, ty):
        if NUM.match(tok) or tok in ('static', 'call'): self.err(f"'{tok}' is not a name")
        self.declare(tok, ty)
        if (tok, ty) in self.constof: return False       # a constant: nothing to store
        return True

    def bufk(self, tok):
        """buf operand: ('s', static name) when it is a known static, else (ptr operand, len operand)"""
        ty = self.lookup(tok, 'b')
        if ty != 'b': self.err(f"'{tok}' is not a buf")
        c = self.constof.get((tok, 'b'))
        if c is not None: return c
        return (self.home[(tok, 'b', 0)], self.home[(tok, 'b', 1)])

    def bufregs(self, bk, sp, sl):
        """a buf's pointer and length in registers"""
        if bk[0] == 's':
            kind, a, size = self.P.statics[bk[1]]
            if kind == 'static': self.mov_addr(sp, 'static', bk[1])
            else: self.mov_imm(sp, a)
            self.mov_imm(sl, size)
            return sp, sl
        return self.regnz(bk[0], sp), self.reg(bk[1], sl)

    # ---------------------------------------------------------------- element access
    def access(self, btok, itok, k):
        """checked address of element itok of buf btok (size 1 << k): returns (base reg, index reg or None, byte offset)"""
        bk = self.bufk(btok)
        ix = self.opk(itok)
        if bk[0] == 's':
            kind, a, size = self.P.statics[bk[1]]
            lim = size >> k
            if ix[0] == 'i':
                if not 0 <= ix[1] < lim:
                    self.e(0xD4200020)                                   # always out of range
                    self.mov_imm(T0, 0); return T0, None, 0
                if kind == 'static': self.mov_addr(T0, 'static', bk[1], ix[1] << k)
                else: self.mov_imm(T0, a + (ix[1] << k))
                return T0, None, 0
            ri = self.reg(ix, T1)
            if lim < 4096: self.e(0xF1000000 | (lim << 10) | (ri << 5) | XZR)
            else:
                self.mov_imm(T0, lim); self.e(0xEB000000 | (T0 << 16) | (ri << 5) | XZR)
            self.trap_unless('ult')
            if kind == 'static': self.mov_addr(T0, 'static', bk[1])
            else: self.mov_imm(T0, a)
            return T0, ri, 0
        rl = self.regnz(bk[1], T0)
        if ix[0] == 'i' and 0 <= ix[1] and (ix[1] + 1) << k < 4096:
            self.e(0xF1000000 | (((ix[1] + 1) << k) << 10) | (rl << 5) | XZR)   # cmp len, #(index + 1) * size
            self.trap_unless('uge')
            return self.regnz(bk[0], T0), None, ix[1]
        ri = self.regnz(ix, T1)
        self.e(0xEB400000 | (rl << 16) | (k << 10) | (ri << 5) | XZR)    # cmp idx, len lsr #k
        self.trap_unless('ult')
        rp = self.regnz(bk[0], T0)
        return rp, ri, 0

    def memop(self, load, k, rt, base, idx, off=0):
        if idx is None:
            self.e((0x39400000 if load else 0x39000000) | (k << 30) | (off << 10) | (base << 5) | rt)
        else:
            self.e(0x38200800 | (k << 30) | ((1 if load else 0) << 22) | (idx << 16) | (3 << 13) | ((1 if k else 0) << 12) | (base << 5) | rt)

    # ---------------------------------------------------------------- arithmetic
    def cmp(self, a, b):
        ra = self.regnz(a, T0)
        if b[0] == 'i' and 0 <= b[1] < 4096:
            self.e(0xF1000000 | (b[1] << 10) | (ra << 5) | XZR)
        elif b[0] == 'i' and -4096 < b[1] < 0:
            self.e(0xB1000000 | ((-b[1]) << 10) | (ra << 5) | XZR)       # cmn
        else:
            rb = self.reg(b, T1)
            self.e(0xEB000000 | (rb << 16) | (ra << 5) | XZR)

    def alu(self, op, D, a, b):
        if a[0] == 'i' and b[0] == 'i' and op not in ('div', 'rem', 'udiv', 'urem'):
            v = fold(op, a[1], b[1])
            if v is not None: self.mov_imm(D, v); return
        if op in ('add', 'sub'):
            if b[0] == 'i' and -(1 << 24) < b[1] < (1 << 24):
                ra = self.regnz(a, T0)
                self.add_imm(D, ra, abs(b[1]), sub=(op == 'sub') != (b[1] < 0)); return
            if op == 'add' and a[0] == 'i' and 0 <= a[1] < (1 << 24):
                rb = self.regnz(b, T1)
                self.add_imm(D, rb, a[1]); return
            ra = self.reg(a, T0); rb = self.reg(b, T1)
            self.e((0x8B000000 if op == 'add' else 0xCB000000) | (rb << 16) | (ra << 5) | D); return
        if op in ('and', 'or', 'xor'):
            base = {'and': 0x8A000000, 'or': 0xAA000000, 'xor': 0xCA000000}[op]
            ib = {'and': 0x92000000, 'or': 0xB2000000, 'xor': 0xD2000000}[op]
            if a[0] == 'i' and b[0] != 'i': a, b = b, a
            if b[0] == 'i':
                li = logimm(b[1])
                if li is not None:
                    ra = self.reg(a, T0)
                    self.e(ib | (li << 10) | (ra << 5) | D); return
            ra = self.reg(a, T0); rb = self.reg(b, T1)
            self.e(base | (rb << 16) | (ra << 5) | D); return
        if op in ('shl', 'shr', 'sar'):
            if b[0] == 'i':
                n = b[1] & 63
                ra = self.reg(a, T0)
                if op == 'shl': self.e(0xD3400000 | (((64 - n) & 63) << 16) | ((63 - n) << 10) | (ra << 5) | D)
                elif op == 'shr': self.e(0xD340FC00 | (n << 16) | (ra << 5) | D)
                else: self.e(0x9340FC00 | (n << 16) | (ra << 5) | D)
                return
            ra = self.reg(a, T0); rb = self.reg(b, T1)
            self.e({'shl': 0x9AC02000, 'shr': 0x9AC02400, 'sar': 0x9AC02800}[op] | (rb << 16) | (ra << 5) | D); return
        if op == 'mul':
            for x, y in ((a, b), (b, a)):
                if y[0] == 'i' and y[1] > 0 and y[1] & (y[1] - 1) == 0:
                    n = y[1].bit_length() - 1
                    rx = self.reg(x, T0)
                    if n == 0: self.mov(D, rx) if rx != XZR else self.mov_imm(D, 0)
                    else: self.e(0xD3400000 | (((64 - n) & 63) << 16) | ((63 - n) << 10) | (rx << 5) | D)
                    return
            ra = self.reg(a, T0); rb = self.reg(b, T1)
            self.e(0x9B007C00 | (rb << 16) | (ra << 5) | D); return
        if op in ('div', 'rem', 'udiv', 'urem'):
            if b[0] == 'i' and b[1] == 0:
                self.e(0xD4200020); return
            if op in ('udiv', 'urem') and b[0] == 'i' and b[1] > 0 and b[1] & (b[1] - 1) == 0:
                n = b[1].bit_length() - 1
                ra = self.reg(a, T0)
                if op == 'udiv':
                    if n == 0: self.mov(D, ra) if ra != XZR else self.mov_imm(D, 0)
                    else: self.e(0xD340FC00 | (n << 16) | (ra << 5) | D)
                else:
                    if n == 0: self.mov_imm(D, 0)
                    else: self.e(0x92400000 | ((n - 1) << 10) | (ra << 5) | D)      # and D, ra, #(2^n - 1)
                return
            ra = self.reg(a, T0); rb = self.reg(b, T1)
            if b[0] != 'i': self.trap_if_zero(rb)
            sd = 0x9AC00C00 if op in ('div', 'rem') else 0x9AC00800
            if op in ('div', 'udiv'):
                self.e(sd | (rb << 16) | (ra << 5) | D)
            else:
                self.e(sd | (rb << 16) | (ra << 5) | T2)
                self.e(0x9B008000 | (rb << 16) | (ra << 10) | (T2 << 5) | D)        # msub D, x8, rb, ra
            return
        if op in ('rotl', 'rotr', 'rotl32', 'rotr32'):
            wide = op in ('rotl', 'rotr')
            ra = self.reg(a, T0)
            if b[0] == 'i':
                size = 64 if wide else 32
                n = b[1] % size
                if op.startswith('rotl'): n = (size - n) % size
                if wide: self.e(0x93C00000 | (ra << 16) | (n << 10) | (ra << 5) | D)        # ror = extr
                else: self.e(0x13800000 | (ra << 16) | (n << 10) | (ra << 5) | D)
                return
            rb = self.reg(b, T1)
            if op.startswith('rotl'):
                self.e(0xCB000000 | (rb << 16) | (XZR << 5) | T1); rb = T1                    # neg
            self.e((0x9AC02C00 if wide else 0x1AC02C00) | (rb << 16) | (ra << 5) | D); return
        self.err(f"unknown operation '{op}'")

    def unop(self, op, D, a):
        ra = self.reg(a, T0)
        if op == 'bswap32': self.e(0x5AC00800 | (ra << 5) | D)
        elif op == 'bswap64': self.e(0xDAC00C00 | (ra << 5) | D)
        elif op == 'popcnt':
            # no vector registers anywhere: an interrupt does not save them
            self.mov(T0, ra) if ra != XZR else self.mov_imm(T0, 0)
            self.mov_imm(T1, 0x5555555555555555)
            self.e(0x8A400000 | (T0 << 16) | (1 << 10) | (T1 << 5) | T1)   # x17 = x17 & (x16 >> 1)
            self.e(0xCB000000 | (T1 << 16) | (T0 << 5) | T0)               # x16 -= x17
            self.mov_imm(T1, 0x3333333333333333)
            self.e(0x8A400000 | (T0 << 16) | (2 << 10) | (T1 << 5) | T2)   # x8 = x17 & (x16 >> 2)
            self.e(0x8A000000 | (T1 << 16) | (T0 << 5) | T0)               # x16 &= x17
            self.e(0x8B000000 | (T2 << 16) | (T0 << 5) | T0)               # x16 += x8
            self.e(0x8B400000 | (T0 << 16) | (4 << 10) | (T0 << 5) | T0)   # x16 += x16 >> 4
            self.mov_imm(T1, 0x0F0F0F0F0F0F0F0F)
            self.e(0x8A000000 | (T1 << 16) | (T0 << 5) | T0)
            self.mov_imm(T1, 0x0101010101010101)
            self.e(0x9B007C00 | (T1 << 16) | (T0 << 5) | T0)               # x16 *= x17
            self.e(0xD340FC00 | (56 << 16) | (T0 << 5) | D)                # D = x16 >> 56
        else: self.err(f"unknown operation '{op}'")

    # ---------------------------------------------------------------- calls
    def needcap(self, c):
        if c not in self.f.caps: self.err(f"needs !{c}")

    def args(self, toks, params, regs=(0, 1, 2, 3, 4, 5, 6, 7)):
        """load arguments into x0.. (or the system call's registers); sources are never argument registers"""
        r = 0
        for tok, ty in zip(toks, params):
            if ty == 'b':
                bk = self.bufk(tok)
                if bk[0] == 's':
                    a, b = self.bufregs(bk, regs[r], regs[r + 1])
                else:
                    self.into(regs[r], bk[0]); self.into(regs[r + 1], bk[1])
                r += 2
            else:
                self.into(regs[r], self.opk(tok)); r += 1
        return r

    def port(self, name, size, toks, dtok):
        """port I/O is what the program's own port_in / port_out make of it (a PCI I/O window, a debug port, or nothing)"""
        self.needcap('hw')
        fn = self.P.fns.get(name)
        want = ['i', 'i'] if name == 'port_in' else ['i', 'i', 'i']
        if fn is None or [ty for _, ty in fn.params] != want or fn.ret != (name == 'port_in'):
            self.err("port I/O on AArch64 needs: fn port_in port:i64 size:i64 -> i64 !hw  and  fn port_out port:i64 v:i64 size:i64 !hw")
        if len(toks) != len(want) - 1: self.err("x = inb PORT | outb PORT VALUE")
        for j, x in enumerate(toks): self.into(j, self.opk(x))
        self.mov_imm(len(toks), size)
        self.callfix.append((len(self.w), name)); self.e(0x94000000)
        if dtok is not None:
            if self.target(dtok, 'i'): self.put(dtok, 0)

    def call(self, t, i, dtok):
        fn = self.P.fns.get(t[i])
        if fn is None: self.err(f"unknown fn '{t[i]}'")
        a = t[i + 1:]
        if len(a) != len(fn.params): self.err(f"'{fn.name}' takes {len(fn.params)} arguments, got {len(a)}")
        if not fn.caps <= self.f.caps: self.err(f"'{fn.name}' needs !{' !'.join(sorted(fn.caps - self.f.caps))}")
        if dtok is not None and not fn.ret: self.err(f"'{fn.name}' returns nothing")
        self.args(a, [ty for _, ty in fn.params])
        self.callfix.append((len(self.w), fn.name)); self.e(0x94000000)
        if dtok is not None:
            if self.target(dtok, 'i'): self.put(dtok, 0)

    def syscall(self, t, i, dtok):
        if self.P.target != 'user': self.err("syscall exists only in a target user program")
        self.needcap('os')
        a = t[i:]
        if not 1 <= len(a) <= 7: self.err("syscall NR [up to 6 arguments]")
        tys = ['b' if self.lookup(x, 'b') == 'b' else 'i' for x in a[1:]]
        if sum(2 if ty == 'b' else 1 for ty in tys) > 6: self.err("syscall takes at most 6 argument registers")
        self.into(SYSNR, self.opk(a[0]))
        self.args(a[1:], tys, SYSARGS)
        self.e(0xD4000001 | (0x80 << 5))                                    # svc #0x80
        if dtok is not None:
            if self.target(dtok, 'i'): self.put(dtok, SYSNR)

    # ---------------------------------------------------------------- statements
    def assign(self, t):
        x, r, nt = t[0], t[2], len(t)
        if r == 'call': return self.call(t, 3, x)
        if r == 'syscall': return self.syscall(t, 3, x)
        if r in ('inb', 'inw', 'inl'): return self.port('port_in', {'inb': 1, 'inw': 2, 'inl': 4}[r], t[3:], x)
        if r in X86ONLY: self.err(f"'{r}' is an x86 form")
        if r == 'len':
            bk = self.bufk(t[3])
            if self.target(x, 'i'):
                if bk[0] == 's': D = self.dst(x); self.mov_imm(D, self.P.statics[bk[1]][2]); self.put(x, D)
                else: self.put(x, self.reg(bk[1], T0))
            return
        if r == 'slice':
            if nt != 6: self.err("x = slice BUF OFFSET LENGTH")
            bk = self.bufk(t[3]); off = self.opk(t[4]); n = self.opk(t[5])
            if bk[0] == 's':
                kind, a, size = self.P.statics[bk[1]]
                self.mov_imm(T0, size); rl = T0
            else:
                rl = self.reg(bk[1], T0)
            ro = self.reg(off, T1)
            self.e(0xEB000000 | (ro << 16) | (rl << 5) | T2)               # x8 = len - off
            self.trap_unless('uge')
            rn = self.reg(n, T3)
            self.e(0xEB000000 | (T2 << 16) | (rn << 5) | XZR)              # cmp n, x8
            self.trap_unless('ule')
            if bk[0] == 's':
                kind, a, size = self.P.statics[bk[1]]
                if kind == 'static': self.mov_addr(T0, 'static', bk[1])
                else: self.mov_imm(T0, a)
                rp = T0
            else:
                rp = self.reg(bk[0], T0)
            self.e(0x8B000000 | (ro << 16) | (rp << 5) | T0)               # x16 = ptr + off
            self.mov(T2, rn) if rn != XZR else self.mov_imm(T2, 0)
            self.target(x, 'b')
            self.put(x, T0, 'b', 0); self.put(x, T2, 'b', 1)
            return
        if r in ('static', 'mmio'):
            if nt != 4 or t[3] not in self.P.statics or self.P.statics[t[3]][0] != r: self.err(f"unknown {r} '{t[3] if nt > 3 else ''}'")
            if r == 'mmio': self.needcap('hw')
            if self.target(x, 'b'):
                rp, rl = self.bufregs(('s', t[3]), T0, T1)
                self.put(x, rp, 'b', 0); self.put(x, rl, 'b', 1)
            return
        if r == 'phys':
            if nt != 5: self.err("w = phys ADDRESS LENGTH")
            self.needcap('hw')
            a = self.opk(t[3]); n = self.opk(t[4])
            ra = self.regnz(a, T0); rn = self.regnz(n, T1)
            self.target(x, 'b')
            self.mov(T0, ra); self.mov(T1, rn)
            self.put(x, T0, 'b', 0); self.put(x, T1, 'b', 1)
            return
        if r == 'addr':
            self.needcap('hw')
            bk = self.bufk(t[3])
            rp, _ = (self.bufregs(bk, T0, T1) if bk[0] == 's' else (self.regnz(bk[0], T0), None))
            if self.target(x, 'i'): self.put(x, rp)
            return
        if r in ('fnaddr', 'dataend', 'codeend', 'bootarg', 'cpuentry'):
            self.needcap('hw')
            if r == 'fnaddr':
                if nt != 4 or t[3] not in self.P.fns: self.err("x = fnaddr FUNCTION")
                self.mov_addr(T0, 'fn', t[3])
            else:
                if self.P.target != 'bare' and r != 'dataend': self.err(f"'{r}' exists only in a kernel")
                self.mov_addr(T0, r, None)
                if r == 'bootarg': self.e(0xF9400000 | (T0 << 5) | T0)
            if self.target(x, 'i'): self.put(x, T0)
            return
        if r == 'mrs':
            self.needcap('hw')
            c = sysreg_code(t[3]) if nt == 4 else None
            if c is None: self.err("x = mrs REGISTER")
            self.e(0xD5300000 | c | T0)
            if self.target(x, 'i'): self.put(x, T0)
            return
        if r == 'rdtsc':
            self.needcap('hw')
            if 'tsc_now' in self.P.fns:                                     # the program's own clock (see the notes at the top)
                self.callfix.append((len(self.w), 'tsc_now')); self.e(0x94000000)
                if self.target(x, 'i'): self.put(x, 0)
                return
            self.e(0xD53BE040 | T0)                                         # mrs x16, cntvct_el0
            if self.target(x, 'i'): self.put(x, T0)
            return
        if r in ('semihost', 'hvc', 'smc'):
            self.needcap('hw')
            n = 2 if r == 'semihost' else 4
            if nt != 3 + n: self.err(f"x = {r} takes {n} values")
            for j in range(n): self.into(j, self.opk(t[3 + j]))
            self.e({'semihost': 0xD45E0000, 'hvc': 0xD4000002, 'smc': 0xD4000003}[r])
            if self.target(x, 'i'): self.put(x, 0)
            return
        if r in ('aload', 'aadd', 'axchg', 'acas'):
            na = dict(aload=0, aadd=1, axchg=1, acas=2)[r]
            if nt != 5 + na: self.err(f"x = {r} BUF INDEX ...")
            v1 = self.opk(t[5]) if na >= 1 else None
            v2 = self.opk(t[6]) if na == 2 else None
            base, idx, off = self.access(t[3], t[4], 3)
            if idx is not None: self.e(0x8B000C00 | (idx << 16) | (base << 5) | T0)     # x16 = base + idx * 8
            else: self.add_imm(T0, base, off * 8)
            self.e(0xF240081F | (T0 << 5)); self.trap_unless('eq')                      # tst x16, #7
            if r == 'aload':
                self.e(0xC8DFFC00 | (T0 << 5) | T2)                                     # ldar x8
            elif r in ('aadd', 'axchg'):
                rv = self.reg(v1, T1)
                top = len(self.w)
                self.e(0xC85FFC00 | (T0 << 5) | T2)                                     # ldaxr x8, [x16]
                if r == 'aadd':
                    self.e(0x8B000000 | (rv << 16) | (T2 << 5) | T4); rn = T4           # x9 = x8 + v
                else: rn = rv
                self.e(0xC800FC00 | (T3 << 16) | (T0 << 5) | rn)                        # stlxr w18, rn, [x16]
                self.e(0x35000000 | (((top - len(self.w)) & 0x7FFFF) << 5) | T3)        # cbnz w18, top
            else:
                re_ = self.reg(v1, T1); rn = self.reg(v2, T4)
                top = len(self.w)
                self.e(0xC85FFC00 | (T0 << 5) | T2)                                     # ldaxr x8, [x16]
                self.e(0xEB000000 | (re_ << 16) | (T2 << 5) | XZR)                      # cmp x8, expect
                self.e(0x54000000 | (3 << 5) | 1)                                       # b.ne +3
                self.e(0xC800FC00 | (T3 << 16) | (T0 << 5) | rn)                        # stlxr w18, new, [x16]
                self.e(0x35000000 | (((top - len(self.w)) & 0x7FFFF) << 5) | T3)        # cbnz w18, top
                self.e(0xD503305F)                                                      # clrex
            if self.target(x, 'i'): self.put(x, T2)
            return
        if r in ('ld8', 'ld16', 'ld32', 'ld64'):
            if nt != 5: self.err(f"x = {r} BUF INDEX")
            k = {'ld8': 0, 'ld16': 1, 'ld32': 2, 'ld64': 3}[r]
            base, idx, off = self.access(t[3], t[4], k)
            if self.target(x, 'i'):
                D = self.dst(x); self.memop(True, k, D, base, idx, off); self.put(x, D)
            return
        if nt == 5:
            if r not in ALU2: self.err(f"unknown operation '{r}'")
            a, b = self.opk(t[3]), self.opk(t[4])
            if self.target(x, 'i'):
                D = self.dst(x); self.alu(r, D, a, b); self.put(x, D)
            return
        if nt == 4:
            a = self.opk(t[3])
            if self.target(x, 'i'):
                D = self.dst(x); self.unop(r, D, a); self.put(x, D)
            return
        if nt != 3: self.err(f"cannot read '{' '.join(t)}'")
        if self.lookup(r, 'b') == 'b': self.err("a buf cannot be copied; use slice")
        o = self.opk(r)
        if self.target(x, 'i'):
            h = self.home[(x, 'i', 0)]
            if h[0] == 'r': self.into(h[1], o)
            else: self.str_sp(self.reg(o, T0), h[1])

    def store(self, t):
        if len(t) != 4: self.err(f"{t[0]} BUF INDEX VALUE")
        k = {'st8': 0, 'st16': 1, 'st32': 2, 'st64': 3}[t[0]]
        v = self.opk(t[3])
        rv = self.reg(v, T2)
        base, idx, off = self.access(t[1], t[2], k)
        self.memop(False, k, rv, base, idx, off)

    def push(self, kind, **kw):
        b = dict(kind=kind, **kw)
        self.blocks.append(b); self.scopes.append({})
        return b

    def inner(self):
        for b in reversed(self.blocks):
            if b['kind'] in ('loop', 'while', 'for'): return b
        return None

    def cond_back(self, b):
        """test a kept condition again at the end of a loop and go round while it holds"""
        a, c = self.opk(b['a']), self.opk(b['b'])
        self.cmp(a, c); self.bcc(b['cc'], b['body'])

    def stmt(self, t):
        k = t[0]
        if len(t) > 1 and t[1] == '=':
            if len(t) < 3: self.err("x = VALUE")
            return self.assign(t)
        if k == 'ret':
            if (len(t) == 2) != self.f.ret: self.err("ret VALUE in a function with -> i64, plain ret otherwise")
            if len(t) == 2: self.into(0, self.opk(t[1]))
            self.b(self.EPI)
        elif k == 'trap': self.e(0xD4200020)
        elif k == 'if':
            if len(t) != 4 or t[1] not in CCS: self.err("if CONDITION A B")
            a, b = self.opk(t[2]), self.opk(t[3])
            els = self.lab()
            if a[0] == 'i' and b[0] == 'i':
                if not cond(t[1], a[1], b[1]): self.b(els)
            elif t[1] in ('eq', 'ne') and b == ('i', 0) and a[0] != 'i':
                self.cbz(self.reg(a, T0), els, nz=(t[1] == 'eq'))
            else:
                self.cmp(a, b); self.bcc(INV[t[1]], els)
            self.push('if', els=els, end=None)
        elif k == 'else':
            if not self.blocks or self.blocks[-1]['kind'] != 'if': self.err("else without if")
            b = self.blocks[-1]
            b['end'] = self.lab(); self.b(b['end']); self.bind(b['els']); b['els'] = None; b['kind'] = 'else'
            self.scopes[-1] = {}
        elif k == 'end':
            if not self.blocks: self.err("end without a block")
            b = self.blocks.pop(); self.scopes.pop()
            if b['kind'] in ('if', 'else'):
                if b['els'] is not None: self.bind(b['els'])
                if b['end'] is not None: self.bind(b['end'])
            else:
                if b['kind'] == 'loop':
                    self.b(b['top'])
                else:
                    if b['kind'] == 'for':
                        v = self.home[(b['var'], 'i', 0)]
                        st = b['step']
                        if v[0] == 'r': self.add_step(v[1], v[1], st)
                        else:
                            self.ldr_sp(T0, v[1]); self.add_step(T0, T0, st); self.str_sp(T0, v[1])
                    self.cond_back(b)
                self.bind(b['out'])
        elif k == 'loop':
            top = self.lab(); self.bind(top)
            self.push('loop', top=top, out=self.lab())
        elif k == 'while':
            if len(t) != 4 or t[1] not in CCS: self.err("while CONDITION A B")
            top, out, body = self.lab(), self.lab(), self.lab()
            self.bind(top)
            self.cmp(self.opk(t[2]), self.opk(t[3])); self.bcc(INV[t[1]], out)
            self.bind(body)
            self.push('while', top=top, out=out, body=body, cc=t[1], a=t[2], b=t[3])
        elif k == 'for':
            if not 4 <= len(t) <= 5: self.err("for NAME FROM TO [STEP]")
            o = self.opk(t[2])
            if (t[1], 'i') in self.constof: self.err("internal: loop variable seen as a constant")
            self.target(t[1], 'i')
            h = self.home[(t[1], 'i', 0)]
            if h[0] == 'r': self.into(h[1], o)
            else: self.str_sp(self.reg(o, T0), h[1])
            step = cval(self.P, t[4], self.line) if len(t) == 5 else 1
            out, body = self.lab(), self.lab()
            self.cmp(self.opk(t[1]), self.opk(t[3])); self.bcc('ge', out)
            self.bind(body)
            self.push('for', out=out, body=body, cc='lt', a=t[1], b=t[3], var=t[1], step=step)
        elif k == 'break':
            b = self.inner()
            if b is None: self.err("break outside a loop")
            self.b(b['out'])
        elif k == 'cont':
            b = self.inner()
            if b is None or b['kind'] == 'for': self.err("cont needs a loop or while around it")
            self.b(b['top'])
        elif k == 'assert':
            if len(t) != 4 or t[1] not in CCS: self.err("assert CONDITION A B")
            self.cmp(self.opk(t[2]), self.opk(t[3])); self.trap_unless(t[1])
        elif k == 'call': self.call(t, 1, None)
        elif k == 'syscall': self.syscall(t, 1, None)
        elif k in ('outb', 'outw', 'outl'): self.port('port_out', {'outb': 1, 'outw': 2, 'outl': 4}[k], t[1:], None)
        elif k == 'int':
            self.needcap('hw')
            if len(t) != 2: self.err('int N')
            self.e(0xD4000001 | ((cval(self.P, t[1], self.line) & 0xFFFF) << 5))           # svc #N
        elif k in ('st8', 'st16', 'st32', 'st64'): self.store(t)
        elif k == 'astore':
            if len(t) != 4: self.err("astore BUF INDEX VALUE")
            rv = self.reg(self.opk(t[3]), T2)
            base, idx, off = self.access(t[1], t[2], 3)
            if idx is not None: self.e(0x8B000C00 | (idx << 16) | (base << 5) | T0)
            else: self.add_imm(T0, base, off * 8)
            self.e(0xF240081F | (T0 << 5)); self.trap_unless('eq')
            self.e(0xC89FFC00 | (T0 << 5) | rv)                                         # stlr
        elif k in ('cli', 'sti', 'hlt') and len(t) == 1:
            self.needcap('hw')
            self.e({'cli': 0xD50342DF, 'sti': 0xD50342FF, 'hlt': 0xD503207F}[k])
        elif k in ('pause', 'fence') and len(t) == 1:
            self.e({'pause': 0xD503203F, 'fence': 0xD5033BBF}[k])
        elif k in ('isb', 'dsb', 'tlbi', 'iciall', 'svc', 'wfe', 'sev') and len(t) == 1:
            self.needcap('hw')
            self.e({'isb': 0xD5033FDF, 'dsb': 0xD5033F9F, 'tlbi': 0xD508871F, 'iciall': 0xD508751F, 'svc': 0xD4000001,
                    'wfe': 0xD503205F, 'sev': 0xD503209F}[k])
        elif k in ('dcflush', 'tlbiva') and len(t) == 2:
            self.needcap('hw')
            r = self.regnz(self.opk(t[1]), T0)
            if k == 'tlbiva':
                self.e(0xD34CFC00 | (r << 5) | T0); r = T0                              # lsr x16, r, #12
                self.e(0xD5088720 | r)                                                  # tlbi vae1, x16
            else: self.e(0xD50B7E20 | r)                                                # dc civac
        elif k == 'msr':
            self.needcap('hw')
            c = sysreg_code(t[1]) if len(t) == 3 else None
            if c is None: self.err("msr REGISTER VALUE")
            self.e(0xD5100000 | c | self.regnz(self.opk(t[2]), T0))
        elif k in X86ONLY: self.err(f"'{k}' is an x86 form")
        else: self.err(f"cannot read '{' '.join(t)}'")

    def add_step(self, rd, rn, st):
        if 0 <= st < (1 << 24): self.add_imm(rd, rn, st)
        elif -(1 << 24) < st < 0: self.add_imm(rd, rn, -st, sub=True)
        else:
            self.mov_imm(T1, st); self.e(0x8B000000 | (T1 << 16) | (rn << 5) | rd)

    def gen(self):
        f = self.f
        self.prescan()
        self.scopes, self.blocks = [{}], []
        self.EPI = self.lab()
        # prologue
        if self.frame: self.add_imm(SP, SP, self.frame, sub=True)
        for j, r in enumerate(self.saved): self.str_sp(r, 8 * j)
        r = 0
        for nm, ty in f.params:
            if nm in self.scopes[0]: self.err(f"two parameters named '{nm}'")
            self.scopes[0][nm] = ty
            for part in range(2 if ty == 'b' else 1):
                h = self.home.get((nm, ty, part))
                if h is not None:
                    if h[0] == 'r': self.mov(h[1], r)
                    else: self.str_sp(r, h[1])
                r += 1
        last_ret = False
        for n, t in f.body:
            self.line = n
            last_ret = t[0] == 'ret' and not self.blocks
            self.stmt(t)
        if self.blocks: self.err("unclosed block")
        if last_ret and self.fix and self.fix[-1][0] == len(self.w) - 1 and self.fix[-1][1] == self.EPI:
            self.fix.pop(); self.w.pop()                    # a last `ret` falls into the epilogue
        self.bind(self.EPI)
        for j, r in enumerate(self.saved): self.ldr_sp(r, 8 * j)
        if self.frame: self.add_imm(SP, SP, self.frame)
        self.e(0xD65F03C0)
        self.labels[0] = len(self.w)
        if any(l == 0 for _, l, _ in self.fix): self.e(0xD4200020)          # brk #1
        for at, l, kind in self.fix:
            off = self.labels[l] - at
            if kind == 'b': self.w[at] |= off & 0x3FFFFFF
            else:
                if not -(1 << 18) <= off < (1 << 18): return None             # too far: compile again with long jumps
                self.w[at] |= (off & 0x7FFFF) << 5
        return self.w


def cond(cc, a, b):
    ua, ub = a & M64, b & M64
    return dict(eq=a == b, ne=a != b, lt=a < b, le=a <= b, gt=a > b, ge=a >= b, ult=ua < ub, ule=ua <= ub, ugt=ua > ub, uge=ua >= ub)[cc]


def fold(op, a, b):
    ua, ub = a & M64, b & M64
    if op == 'add': return s64(a + b)
    if op == 'sub': return s64(a - b)
    if op == 'mul': return s64(a * b)
    if op == 'and': return s64(ua & ub)
    if op == 'or': return s64(ua | ub)
    if op == 'xor': return s64(ua ^ ub)
    if op == 'shl': return s64(ua << (ub & 63))
    if op == 'shr': return s64(ua >> (ub & 63))
    if op == 'sar': return s64(a >> (ub & 63))
    return None


# ---------------------------------------------------------------- image
class Asm:
    """just enough of an assembler for the boot stub and the exception path"""
    def __init__(self, base):
        self.base, self.w, self.labels, self.fix = base, [], {}, []

    def pc(self): return self.base + 4 * len(self.w)
    def e(self, word): self.w.append(word & 0xFFFFFFFF)
    def label(self, name): self.labels[name] = len(self.w)

    def mov_imm(self, rd, v):
        v &= M64
        first = True
        for hw in range(4):
            part = (v >> (16 * hw)) & 0xFFFF
            if part == 0 and not (first and hw == 3): continue
            self.e((0xD2800000 if first else 0xF2800000) | (hw << 21) | (part << 5) | rd)
            first = False

    def b(self, target): self.fix.append((len(self.w), target, 'b')); self.e(0x14000000)
    def bl_abs(self, addr): self.e(0x94000000 | (((addr - self.pc()) >> 2) & 0x3FFFFFF))
    def bcond(self, cc, target): self.fix.append((len(self.w), target, 'c')); self.e(0x54000000 | cc)
    def adr(self, rd, target): self.fix.append((len(self.w), target, 'a')); self.e(0x10000000 | rd)
    def mrs(self, rt, name): self.e(0xD5300000 | sysreg_code(name) | rt)
    def msr(self, name, rt): self.e(0xD5100000 | sysreg_code(name) | rt)

    def resolve(self):
        for at, t, kind in self.fix:
            off = self.labels[t] - at
            if kind == 'b': self.w[at] |= off & 0x3FFFFFF
            elif kind == 'c': self.w[at] |= (off & 0x7FFFF) << 5
            else: self.w[at] |= (((off * 4) & 3) << 29) | ((off & 0x7FFFF) << 5)      # adr: a byte offset
        return struct.pack(f'<{len(self.w)}I', *self.w)


def stp(rt, rt2, rn, off): return 0xA9000000 | (((off // 8) & 0x7F) << 15) | (rt2 << 10) | (rn << 5) | rt
def ldp(rt, rt2, rn, off): return 0xA9400000 | (((off // 8) & 0x7F) << 15) | (rt2 << 10) | (rn << 5) | rt
def str_(rt, rn, off): return 0xF9000000 | ((off // 8) << 10) | (rn << 5) | rt
def ldr_(rt, rn, off): return 0xF9400000 | ((off // 8) << 10) | (rn << 5) | rt

STUB_OFF, CELL_OFF, VEC_OFF, COMMON_OFF, CODE_OFF = 0x40, 0x400, 0x800, 0x1000, 0x2000
FRAME = 304
XSTACK = 0x10000


ERRORS = None            # a list: collect every function's first error instead of stopping at the first (--all-errors)


def compile_fns(P, nstat):
    words, callfix, addrfix = [], [], []
    for f in P.fnlist:
        try:
            g = Gen(P, f, False, nstat); ws = g.gen()
            if ws is None:
                g = Gen(P, f, True, nstat); ws = g.gen()
                if ws is None: raise Err(f"fn {f.name}: too large", f.line)
        except Err as e:
            if ERRORS is None: raise
            ERRORS.append(e); ws = [0xD4200020]; g.callfix, g.addrfix = [], []
        f.off = len(words)
        callfix += [(f.off + at, nm) for at, nm in g.callfix]
        addrfix += [(f.off + at, k, nm, ad) for at, k, nm, ad in g.addrfix]
        words += ws
    return words, callfix, addrfix


def patch_addr(words, at, v, nstat, what):
    if not 0 <= v < (1 << (16 * nstat)): raise Err(f"address {v:#x} of {what} does not fit in {16 * nstat} bits")
    for h in range(nstat):
        words[at + h] |= ((v >> (16 * h)) & 0xFFFF) << 5


def build(src, base=0x40080000, stack=0x40000):
    """-> (image bytes, map text)"""
    P = parse(src)
    if 'main' not in P.fns: raise Err("no fn main")
    m = P.fns['main']
    if m.params or not m.ret:
        if P.target != 'bare' or m.params: raise Err("main takes nothing and returns a number", m.line)
    if P.target is None: raise Err("the first line must be: target bare | target user  (Linux programs are x86-64 only: use pc)")
    user = P.target == 'user'
    # statics with contents lie behind all others, in one piece. Their bytes follow the code, and the start copies them over
    first, blob = P.dsize, bytearray()
    for nm, d in P.init:
        P.statics[nm] = ('static', first + len(blob), len(d)); blob += d + bytes(-len(d) % 16)
    P.dsize += len(blob)
    def copy_texts(a, src, dst):
        if not blob: return
        for r, v in ((1, src), (2, dst), (3, dst + len(blob))):         # always three words each: the length does not hang on the address
            for h in range(3): a.e((0xD2800000 if h == 0 else 0xF2800000) | (h << 21) | (((v >> (16 * h)) & 0xFFFF) << 5) | r)
        a.label('texts')
        a.e(0xA8C10000 | (5 << 10) | (1 << 5) | 4)                      # ldp x4, x5, [x1], #16
        a.e(0xA8810000 | (5 << 10) | (2 << 5) | 4)                      # stp x4, x5, [x2], #16
        a.e(0xEB000000 | (3 << 16) | (2 << 5) | 31)                     # cmp x2, x3
        a.bcond(3, 'texts')                                             # b.lo
    nstat = 3 if user else 2
    words, callfix, addrfix = compile_fns(P, nstat)
    if user:
        cbase = UBASE + 32
        if 4 * len(words) + 256 + len(blob) > 0xff000: raise Err("more than 1 MiB of code in a user program")
        dbase = UDATA + 16                # the first word of the data area is the stack limit, as with pc
        dend = dbase + P.dsize
        if dend - UDATA > 0x8000000: raise Err("more than 128 MiB of statics in a user program")
        def start(text):
            pre = Asm(cbase)
            pre.e(0x910003E0 | T0)                                      # mov x16, sp
            pre.e(0xD1400000 | ((USTK >> 12) << 10) | (T0 << 5) | T0)   # sub x16, x16, #USTK
            pre.mov_imm(T1, UDATA); pre.e(str_(T0, T1, 0))
            copy_texts(pre, text, dbase + first)
            pre.label('call'); pre.e(0x94000000)                        # bl main
            pre.e(0xAA0003E0 | SYSARGS[0]); pre.mov_imm(SYSNR, 0); pre.e(0xD4000001 | (0x80 << 5))   # exit(result)
            pre.label('spin'); pre.b('spin')
            return pre.labels['call'], pre.resolve()
        calli, stub = start(0)
        calli, stub = start(cbase + len(stub) + 4 * len(words))         # the text follows the code
        nstub = len(stub) // 4
        fbase = cbase + 4 * nstub
    else:
        cbase = base + CODE_OFF
        nstub = 0
        fbase = cbase
        dbase = (cbase + 4 * len(words) + len(blob) + 0xFFF) & ~0xFFF
        dend = (dbase + P.dsize + 15) & ~15
    faddr = {f.name: fbase + 4 * f.off for f in P.fnlist}
    saddr = {nm: (dbase + v[1] if v[0] == 'static' else v[1]) for nm, v in P.statics.items()}
    stack_top = dend + stack
    xstack_top = stack_top + XSTACK
    dataend = (xstack_top + 0xFFF) & ~0xFFF if not user else (dend + 0xFFF) & ~0xFFF
    cell = base + CELL_OFF
    apent = base + CELL_OFF + 16
    for at, nm in callfix:
        words[at] = 0x94000000 | ((P.fns[nm].off - at) & 0x3FFFFFF)
    for at, k, nm, ad in addrfix:
        if k == 'static': v = saddr[nm] + ad
        elif k == 'fn': v = faddr[nm]
        else: v = dict(dataend=dataend, codeend=dbase, bootarg=cell, cpuentry=apent)[k]
        patch_addr(words, at, v, nstat, nm or k)
    code = struct.pack(f'<{len(words)}I', *words)
    mp = [f"{a:016x} {n}" for n, a in sorted(faddr.items(), key=lambda x: x[1])]
    mp += [f"{a:016x} static {n} {P.statics[n][2]}" for n, a in sorted(saddr.items(), key=lambda x: x[1])]
    mp += [f"{dbase:016x} =data", f"{dend:016x} =dataend", f"{dataend:016x} =end"]
    if user:
        img = bytearray(32) + bytearray(stub) + code + blob
        w = 0x94000000 | (((faddr['main'] - (cbase + 4 * calli)) >> 2) & 0x3FFFFFF)
        img[32 + 4 * calli:36 + 4 * calli] = struct.pack('<I', w)
        ncode = len(img)
        struct.pack_into('<IIIIQQ', img, 0, 0x5253554e, 1 | (0xA64 << 16), ncode, dend - UDATA, UBASE, UDATA)
        return bytes(img), '\n'.join(mp) + '\n'
    # ---- boot stub
    a = Asm(base + STUB_OFF)
    a.labels['hdr'] = -(STUB_OFF // 4)
    a.e(0xAA0003E0 | 19)                                      # mov x19, x0 (device tree)
    a.mrs(1, 'currentel')
    a.e(0xF1000000 | (8 << 10) | (1 << 5) | 31)               # cmp x1, #8 (EL2?)
    a.bcond(1, 'el1')
    a.mov_imm(1, 1 << 31 | 1 << 29); a.msr('hcr_el2', 1)      # EL1 runs AArch64; nothing answers hvc, so it is undefined
    a.mov_imm(1, 3); a.msr('cnthctl_el2', 1)                  # EL1 may read the counters and use its timers
    a.e(0xD2800001); a.msr('cntvoff_el2', 1)
    a.mov_imm(1, 0x3C5); a.msr('spsr_el2', 1)                 # EL1h, DAIF masked
    a.adr(1, 'el1'); a.msr('elr_el2', 1)
    a.e(0xD69F03E0)                                           # eret
    a.label('el1')
    a.mov_imm(1, 3 << 20); a.msr('cpacr_el1', 1); a.e(0xD5033FDF)   # FP/SIMD on, isb
    a.mov_imm(1, xstack_top); a.e(0x9100003F)                  # mov sp, x1: exceptions get a stack of their own (SP_EL1)
    a.mov_imm(1, stack_top); a.msr('sp_el0', 1)
    a.e(0xD50040BF)                                           # msr spsel, #0: the kernel's threads run on SP_EL0
    a.mov_imm(1, base + VEC_OFF); a.msr('vbar_el1', 1); a.e(0xD5033FDF)
    a.adr(1, 'hdr'); a.e(ldr_(1, 1, 0x20)); a.mov_imm(2, dend)  # zero from the address in the header: a packer that
                                                              # appends data for the first static moves it up
    a.e(0xEB000000 | (2 << 16) | (1 << 5) | 31)               # cmp x1, x2
    a.bcond(2, 'zeroed')                                      # b.hs
    a.label('zero'); a.e(0xA8810000 | (31 << 10) | (1 << 5) | 31)   # stp xzr, xzr, [x1], #16
    a.e(0xEB000000 | (2 << 16) | (1 << 5) | 31)
    a.bcond(3, 'zero')                                        # b.lo zero
    a.label('zeroed')
    copy_texts(a, cbase + 4 * len(words), dbase + first)
    a.mov_imm(1, cell); a.e(str_(19, 1, 0))                   # remember the device tree address
    a.bl_abs(faddr['main'])
    a.label('hang'); a.e(0xD503207F); a.b('hang')             # wfi; b hang
    stub = a.resolve()
    assert len(stub) <= CELL_OFF - STUB_OFF, "boot stub too large"
    # ---- a second processor starts here (PSCI CPU_ON: entry = cpuentry, context = its stack top, in x0)
    s = Asm(apent)
    s.e(0xAA0003E0 | 19)                                      # mov x19, x0
    s.mrs(1, 'currentel')
    s.e(0xF1000000 | (8 << 10) | (1 << 5) | 31)
    s.bcond(1, 'el1')
    s.mov_imm(1, 1 << 31 | 1 << 29); s.msr('hcr_el2', 1)
    s.mov_imm(1, 3); s.msr('cnthctl_el2', 1)
    s.e(0xD2800001); s.msr('cntvoff_el2', 1)
    s.mov_imm(1, 0x3C5); s.msr('spsr_el2', 1)
    s.adr(1, 'el1'); s.msr('elr_el2', 1)
    s.e(0xD69F03E0)
    s.label('el1')
    s.mov_imm(1, 3 << 20); s.msr('cpacr_el1', 1); s.e(0xD5033FDF)
    s.e(0x9100001F | (19 << 5))                               # mov sp, x19: this processor's exception stack
    s.e(ldr_(1, 19, 0)); s.msr('sp_el0', 1)                    # its first word is the stack its idle thread runs on
    s.e(0xD50040BF)                                           # msr spsel, #0
    s.mov_imm(1, base + VEC_OFF); s.msr('vbar_el1', 1); s.e(0xD5033FDF)
    if 'ap_main' in faddr: s.bl_abs(faddr['ap_main'])
    s.label('hang'); s.e(0xD503207F); s.b('hang')
    apstub = s.resolve()
    assert apent + len(apstub) <= base + VEC_OFF
    # ---- common exception path. The frame (38 words): 0-14 x0-x14, 15 ESR, 16 ELR, 17 where it came from (3: a program),
    # 18 SPSR, 19 SP_EL0, 20 FAR, 21-36 x15-x30. Words 15 to 19 sit where the x86 kernel's frame has the error code, rip, cs,
    # rflags and rsp, and the system call's registers (x14, x8, x9, x12, x5, x7, x6) where it has rax, rdi, rsi, rdx, r10, r8, r9.
    c = Asm(base + COMMON_OFF)
    for r in range(2, 14, 2): c.e(stp(r, r + 1, 31, 8 * r))
    c.e(str_(14, 31, 112)); c.e(str_(15, 31, 168))
    for r in range(16, 30, 2): c.e(stp(r, r + 1, 31, 8 * (r + 6)))
    c.e(str_(30, 31, 288))
    c.mrs(2, 'esr_el1'); c.mrs(3, 'elr_el1'); c.e(stp(2, 3, 31, 120))
    c.mrs(3, 'spsr_el1')
    c.e(0xF27E047F)                                           # tst x3, #0xc      (exception level 0: a program)
    c.e(0x9A9F17E4)                                           # cset x4, eq
    c.e(0x8B040484)                                           # add x4, x4, x4, lsl #1
    c.e(stp(4, 3, 31, 136))
    c.mrs(2, 'sp_el0'); c.mrs(3, 'far_el1'); c.e(stp(2, 3, 31, 152))
    c.e(0x910003E0)                                           # mov x0, sp
    if 'exc_handler' in faddr:
        h = P.fns['exc_handler']
        if [ty for _, ty in h.params] != ['i', 'i'] or not h.ret: raise Err("fn exc_handler frame:i64 kind:i64 -> i64 !hw", h.line)
        c.bl_abs(faddr['exc_handler'])
    else: c.label('spin'); c.b('spin')
    c.e(0x9100001F)                                           # mov sp, x0
    c.e(ldr_(2, 31, 128)); c.msr('elr_el1', 2)
    c.e(ldr_(2, 31, 144)); c.msr('spsr_el1', 2)
    c.e(ldr_(2, 31, 152)); c.msr('sp_el0', 2)
    for r in range(2, 14, 2): c.e(ldp(r, r + 1, 31, 8 * r))
    c.e(ldr_(14, 31, 112)); c.e(ldr_(15, 31, 168))
    for r in range(16, 30, 2): c.e(ldp(r, r + 1, 31, 8 * (r + 6)))
    c.e(ldr_(30, 31, 288))
    c.e(ldp(0, 1, 31, 0))
    c.e(0x910003FF | (FRAME << 10))                           # add sp, sp, #FRAME
    c.e(0xD69F03E0)                                           # eret
    common = c.resolve()
    assert len(common) <= CODE_OFF - COMMON_OFF
    vec = bytearray()
    for k in range(16):
        v = Asm(base + VEC_OFF + 0x80 * k)
        v.e(0xD1000000 | (FRAME << 10) | (31 << 5) | 31)      # sub sp, sp, #FRAME
        v.e(stp(0, 1, 31, 0))
        v.e(0xD2800000 | (k << 5) | 1)                        # mov x1, #k
        v.e(0x14000000 | (((base + COMMON_OFF - v.pc()) >> 2) & 0x3FFFFFF))
        vec += v.resolve().ljust(0x80, b'\0')
    out = bytearray(CODE_OFF) + code + blob
    out[0:64] = struct.pack('<IIQQQQQQII', 0x14000000 | (STUB_OFF >> 2), 0xD503201F, base & 0x1FFFFF, dataend - base, 0, dbase, dend, 0, 0x644D5241, 0)
    out[STUB_OFF:STUB_OFF + len(stub)] = stub
    out[CELL_OFF + 16:CELL_OFF + 16 + len(apstub)] = apstub
    out[VEC_OFF:VEC_OFF + len(vec)] = vec
    out[COMMON_OFF:COMMON_OFF + len(common)] = common
    mp += [f"{stack_top:016x} =stacktop", f"{xstack_top:016x} =xstacktop"]
    return bytes(out), '\n'.join(mp) + '\n'


def main(argv):
    src_path = out_path = map_path = None
    base, stack = 0x40080000, 0x40000
    i = 1
    while i < len(argv):
        a = argv[i]
        if a == '-o': out_path = argv[i + 1]; i += 1
        elif a == '--map': map_path = argv[i + 1]; i += 1
        elif a == '--base': base = int(argv[i + 1], 0); i += 1
        elif a == '--stack': stack = int(argv[i + 1], 0); i += 1
        elif a == '--all-errors': globals()['ERRORS'] = []
        elif a in ('-h', '--help'): print(__doc__); return 0
        else: src_path = a
        i += 1
    src = open(src_path, encoding='utf-8', errors='replace').read() if src_path else sys.stdin.buffer.read().decode('utf-8', 'replace')
    try:
        img, mp = build(src, base, stack)
    except Err as e:
        sys.stderr.write(f"pca64: {e.msg} (line {e.line})\n")
        if e.line:
            ls = src.split('\n')
            if 0 < e.line <= len(ls): sys.stderr.write(f"  {e.line}: {ls[e.line - 1].strip()}\n")
        return 1
    if ERRORS:
        ls = src.split('\n')
        for e in ERRORS: sys.stderr.write(f"pca64: {e.msg} (line {e.line})    {ls[e.line - 1].strip() if 0 < e.line <= len(ls) else ''}\n")
        sys.stderr.write(f"pca64: {len(ERRORS)} functions with errors\n")
        return 1
    if out_path: open(out_path, 'wb').write(img)
    else: sys.stdout.buffer.write(img)
    if map_path: open(map_path, 'w').write(mp)
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
