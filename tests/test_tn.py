#!/usr/bin/env python3
"""lib/tn.p (tensors and automatic gradients) against PyTorch.
Every operation's result and gradients, a network trained for 200 steps, the traps for wrong shapes, and that the VM and
native x86-64 give the same bits. With PyTorch installed the comparison is live (and --record rewrites tests/data/tn_expect.json);
without it the recorded PyTorch numbers are used."""
import os, sys, struct, json, math, random, tempfile, time
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(HERE)
sys.path.insert(0, os.path.join(ROOT, 'compiler'))
import pcli
from pcore import run_vm, Buf, PTrap
try:
    import torch
    torch.set_num_threads(1)
except Exception:
    torch = None
RECORD = '--record' in sys.argv
EXPECT = os.path.join(HERE, 'data', 'tn_expect.json')
if RECORD and torch is None: sys.exit('--record needs PyTorch')
expect = {} if RECORD or not os.path.exists(EXPECT) else json.load(open(EXPECT))

src = open(os.path.join(ROOT, 'lib/tn.p')).read() + open(os.path.join(ROOT, 'examples/tn/mlp.p')).read()
with tempfile.NamedTemporaryFile('w', suffix='.p', delete=False) as f: f.write(src); tmp = f.name
mod, info = pcli.front(tmp, keep_all=True); os.unlink(tmp)
native = pcli.Native(mod, info['back']) if pcli.host_has_native() else None

f2b = lambda x: struct.unpack('<I', struct.pack('<f', x))[0]
b2f = lambda u: struct.unpack('<f', struct.pack('<I', u & 0xFFFFFFFF))[0]
d2b = lambda x: struct.unpack('<Q', struct.pack('<d', x))[0]
b2d = lambda u: struct.unpack('<d', struct.pack('<Q', u & (2**64 - 1)))[0]

class Arena:
    """an arena and the calls on it, on the VM or natively"""
    def __init__(self, size=1 << 16, nodes=64, vm=False):
        self.m, self.vm = bytearray(size), vm
        self('tn_init', nodes)
    def __call__(self, fn, *a):
        if self.vm: return run_vm(mod, fn, [Buf(self.m)] + [x & (2**64 - 1) for x in a], fuel=10**10)
        return native.call(fn, [self.m] + list(a))
    def tensor(self, rows, shape=None, ints=False):
        flat = rows if shape else [v for r in rows for v in (r if isinstance(r, list) else [r])]
        if shape is None: shape = [len(rows)] + ([len(rows[0])] if isinstance(rows[0], list) else [])
        t = self('tn_new', *(list(shape) + [0] * (4 - len(shape))))
        at = self('tn_data', t) * 4
        self.m[at:at + 4 * len(flat)] = struct.pack(f'<{len(flat)}I', *[(v if ints else f2b(v)) for v in flat])
        return t
    def read(self, t, grad=False):
        n, at = self('tn_size', t), self('tn_gradat' if grad else 'tn_data', t) * 4
        return list(struct.unpack(f'<{n}f', self.m[at:at + 4 * n]))

bad = checks = 0
def check(name, got, want, rtol=2e-5, atol=2e-6):
    global bad, checks
    checks += 1
    ok = len(got) == len(want) and all((g != g and w != w) or g == w or abs(g - w) <= atol + rtol * abs(w) for g, w in zip(got, want))
    if not ok:
        bad += 1; print('MISMATCH', name, got[:6], want[:6])

def wanted(name, compute):
    """the PyTorch answer: computed now if PyTorch is here, else the recorded one"""
    if torch is not None:
        v = compute(); expect[name] = v; return v
    return expect[name]

# 1. exp, log, tanh in f64 against the C library
R = random.Random(11)
for fn, ref, lo, hi in (('tn_exp64', math.exp, -100, 88), ('tn_log64', math.log, 1e-30, 1e30), ('tn_tanh64', math.tanh, -25, 25), ('tn_erf64', math.erf, -4, 4), ('tn_sin64', math.sin, -3000, 3000), ('tn_cos64', math.cos, -3000, 3000)):
    worst = 0
    for i in range(3000):
        x = R.uniform(lo, hi) if fn != 'tn_log64' else math.exp(R.uniform(-69, 69))
        if i < 200 and fn != 'tn_log64': x = R.uniform(-1e-3, 1e-3)
        fa = ('tn_sin64', [d2b(x), fn == 'tn_cos64']) if fn in ('tn_sin64', 'tn_cos64') else (fn, [d2b(x)])
        got = b2d(native.call(*fa) if native else run_vm(mod, *fa))
        w = ref(x); worst = max(worst, abs(got - w) / max(abs(w), 1e-300))
    checks += 1
    if worst > {'tn_sin64': 1e-9, 'tn_cos64': 1e-9, 'tn_tanh64': 2e-12, 'tn_erf64': 1e-8}.get(fn, 4e-15): bad += 1; print('MISMATCH', fn, 'relative error', worst)
    else: print(f'{fn}: worst relative error {worst:.1e} over 3000 values')

# 2. every operation: value and gradients
def rnd(shape, lo=-2.0, hi=2.0, seed=0):
    r = random.Random(seed); n = 1
    for d in shape: n *= d
    return [b2f(f2b(r.uniform(lo, hi))) for _ in range(n)]

CASES = [  # name, op, shape a, shape b (None = one input), range of a
    ('add', 'tn_add', (3, 4), (3, 4), (-2, 2)), ('add_row', 'tn_add', (3, 4), (4,), (-2, 2)), ('add_one', 'tn_add', (3, 4), (1,), (-2, 2)),
    ('sub', 'tn_sub', (5, 2), (5, 2), (-2, 2)), ('sub_row', 'tn_sub', (5, 2), (2,), (-2, 2)),
    ('mul', 'tn_mul', (2, 3, 4), (2, 3, 4), (-2, 2)), ('mul_row', 'tn_mul', (2, 3, 4), (3, 4), (-2, 2)), ('mul_4d', 'tn_mul', (2, 2, 3, 2), (2,), (-2, 2)),
    ('matmul', 'tn_matmul', (4, 5), (5, 3), (-2, 2)), ('matmul_1', 'tn_matmul', (1, 7), (7, 1), (-2, 2)), ('matmul_big', 'tn_matmul', (17, 9), (9, 13), (-1, 1)),
    ('relu', 'tn_relu', (4, 6), None, (-2, 2)), ('tanh', 'tn_tanh', (4, 6), None, (-4, 4)), ('tanh_small', 'tn_tanh', (10,), None, (-1e-3, 1e-3)),
    ('sigmoid', 'tn_sigmoid', (4, 6), None, (-8, 8)), ('exp', 'tn_exp', (4, 6), None, (-5, 5)), ('log', 'tn_log', (4, 6), None, (0.01, 9)),
    ('gelu', 'tn_gelu', (4, 6), None, (-4, 4)), ('gelu_far', 'tn_gelu', (8,), None, (-9, 9)), ('norm', 'tn_norm', (3, 5), None, (-2, 2)), ('norm_3d', 'tn_norm', (2, 3, 4), None, (-5, 5)),
    ('sum', 'tn_sum', (6, 7), None, (-2, 2)), ('mean', 'tn_mean', (6, 7), None, (-2, 2)), ('t', 'tn_t', (3, 5), None, (-2, 2)),
]
TORCH = dict(tn_add=lambda a, b: a + b, tn_sub=lambda a, b: a - b, tn_mul=lambda a, b: a * b, tn_matmul=lambda a, b: a @ b,
             tn_relu=lambda a: torch.relu(a), tn_tanh=lambda a: torch.tanh(a), tn_sigmoid=lambda a: torch.sigmoid(a), tn_exp=lambda a: torch.exp(a),
             tn_log=lambda a: torch.log(a), tn_sum=lambda a: a.sum(), tn_mean=lambda a: a.mean(), tn_t=lambda a: a.t(),
             tn_gelu=lambda a: torch.nn.functional.gelu(a), tn_norm=lambda a: torch.nn.functional.layer_norm(a, a.shape[-1:])) if torch else {}

def run_case(case, vm):
    name, op, sa, sb, (lo, hi) = case
    A = Arena(vm=vm)
    va = rnd(sa, lo, hi, 1); vb = rnd(sb, -2, 2, 2) if sb else None
    n = 1
    for d in sa: n *= d
    a = A.tensor(va, sa); A('tn_param', a)
    ins = [a]
    if sb: b = A.tensor(vb, sb); A('tn_param', b); ins.append(b)
    out = A(op, *ins)
    # a weighting makes every element's gradient different: loss = sum(out * w)
    k = A('tn_size', out); vw = rnd((k,), -1, 1, 3); w = A.tensor(vw, [A('tn_dim', out, i) for i in range(A('tn_ndim', out))])
    loss = A('tn_sum', A('tn_mul', out, w)); A('tn_backward', loss)
    return [A.read(out), A.read(a, True)] + ([A.read(b, True)] if sb else []) + [A.read(loss)], (va, vb, vw)

def torch_case(case, vals):
    name, op, sa, sb, _ = case; va, vb, vw = vals
    a = torch.tensor(va).reshape(sa).requires_grad_()
    ins = [a] + ([torch.tensor(vb).reshape(sb).requires_grad_()] if sb else [])
    out = TORCH[op](*ins); loss = (out * torch.tensor(vw).reshape(out.shape)).sum(); loss.backward()
    return [out.detach().flatten().tolist()] + [t.grad.flatten().tolist() for t in ins] + [[loss.item()]]

for case in CASES:
    got, vals = run_case(case, vm=native is None)
    want = wanted('op_' + case[0], lambda: torch_case(case, vals))
    for part, g, w in zip(('value', 'grad a', 'grad b' if case[3] else 'loss', 'loss'), got, want): check(f'{case[0]} {part}', g, w)
    if native:                                # the VM and the processor must agree to the bit
        vmgot, _ = run_case(case, vm=True); checks += 1
        if [[f2b(x) for x in p] for p in vmgot] != [[f2b(x) for x in p] for p in got]: bad += 1; print('VM and native differ:', case[0])
print(f'{len(CASES)} operations: values and gradients agree with PyTorch' + (' (recorded)' if torch is None else f' {torch.__version__}'))

# 3. cross entropy
def xent(vm):
    A = Arena(vm=vm); lg = rnd((6, 5), -3, 3, 4); y = [0, 4, 2, 2, 1, 3]
    a = A.tensor(lg, (6, 5)); A('tn_param', a); b = A.tensor(y, (6,), ints=True)
    l = A('tn_xent', a, b); A('tn_backward', l)
    return [A.read(l), A.read(a, True)], (lg, y)
got, (lg, y) = xent(native is None)
def torch_xent():
    a = torch.tensor(lg).reshape(6, 5).requires_grad_(); l = torch.nn.functional.cross_entropy(a, torch.tensor(y)); l.backward()
    return [[l.item()], a.grad.flatten().tolist()]
want = wanted('xent', torch_xent)
check('cross entropy', got[0], want[0]); check('cross entropy grad', got[1], want[1])

# 3b. softmax and embeddings
def soft(vm):
    A = Arena(vm=vm); va = rnd((2, 3, 4), -3, 3, 5); vw = rnd((24,), -1, 1, 6)
    a = A.tensor(va, (2, 3, 4)); A('tn_param', a); o = A('tn_softmax', a)
    l = A('tn_sum', A('tn_mul', o, A.tensor(vw, (2, 3, 4)))); A('tn_backward', l)
    return [A.read(o), A.read(a, True)], (va, vw)
got, (va, vw) = soft(native is None)
def torch_soft():
    a = torch.tensor(va).reshape(2, 3, 4).requires_grad_(); o = torch.softmax(a, dim=-1)
    (o * torch.tensor(vw).reshape(2, 3, 4)).sum().backward(); return [o.detach().flatten().tolist(), a.grad.flatten().tolist()]
want = wanted('softmax', torch_soft)
check('softmax', got[0], want[0]); check('softmax grad', got[1], want[1])
def emb(vm):
    A = Arena(vm=vm); vt = rnd((7, 3), -2, 2, 8); ix = [6, 0, 3, 3, 1]; vw = rnd((15,), -1, 1, 9)
    w = A.tensor(vt, (7, 3)); A('tn_param', w); o = A('tn_embed', w, A.tensor(ix, (5,), ints=True))
    l = A('tn_sum', A('tn_mul', o, A.tensor(vw, (5, 3)))); A('tn_backward', l)
    return [A.read(o), A.read(w, True)], (vt, ix, vw)
got, (vt, ix, vw) = emb(native is None)
def torch_emb():
    w = torch.tensor(vt).reshape(7, 3).requires_grad_(); o = torch.nn.functional.embedding(torch.tensor(ix), w)
    (o * torch.tensor(vw).reshape(5, 3)).sum().backward(); return [o.detach().flatten().tolist(), w.grad.flatten().tolist()]
want = wanted('embed', torch_emb)
check('embedding', got[0], want[0]); check('embedding grad', got[1], want[1])
if native:
    for nm, f in (('softmax', soft), ('embedding', emb)):
        checks += 1
        if f(True)[0] != f(False)[0]: bad += 1; print('VM and native differ:', nm)

# 3c. one transformer block on a sequence of 6 tokens, width 8: attention with a mask, then a small network, each after a norm
T, D = 6, 8
names = ['emb', 'wq', 'wk', 'wv', 'wo', 'g1', 'b1', 'g2', 'b2', 'f1', 'c1', 'f2', 'c2']
shapes = dict(emb=(11, D), wq=(D, D), wk=(D, D), wv=(D, D), wo=(D, D), g1=(D,), b1=(D,), g2=(D,), b2=(D,), f1=(D, 16), c1=(16,), f2=(16, D), c2=(D,))
tw = {n: rnd(shapes[n], -0.6, 0.6, 40 + i) for i, n in enumerate(names)}
toks, tgt = [3, 10, 0, 7, 7, 2], [10, 0, 7, 7, 2, 5]
mask = [0.0 if j <= i else -1e9 for i in range(T) for j in range(T)]
def block(vm):
    A = Arena(size=1 << 18, nodes=128, vm=vm)
    P = {n: A.tensor(tw[n], shapes[n]) for n in names}
    for p in P.values(): A('tn_param', p)
    x = A('tn_embed', P['emb'], A.tensor(toks, (T,), ints=True))
    h = A('tn_add', A('tn_mul', A('tn_norm', x), P['g1']), P['b1'])
    q, k, v = (A('tn_matmul', h, P[n]) for n in ('wq', 'wk', 'wv'))
    att = A('tn_mul', A('tn_matmul', q, A('tn_t', k)), A.tensor([D ** -0.5], (1,)))
    att = A('tn_softmax', A('tn_add', att, A.tensor(mask, (T, T))))
    x = A('tn_add', x, A('tn_matmul', A('tn_matmul', att, v), P['wo']))
    h = A('tn_add', A('tn_mul', A('tn_norm', x), P['g2']), P['b2'])
    h = A('tn_add', A('tn_matmul', A('tn_gelu', A('tn_add', A('tn_matmul', h, P['f1']), P['c1'])), P['f2']), P['c2'])
    x = A('tn_add', x, h)
    loss = A('tn_xent', A('tn_matmul', x, A('tn_t', P['emb'])), A.tensor(tgt, (T,), ints=True))
    A('tn_backward', loss)
    return [A.read(loss), A.read(x)] + [A.read(P[n], True) for n in names]
def torch_block():
    F = torch.nn.functional
    P = {n: torch.tensor(tw[n]).reshape(shapes[n]).requires_grad_() for n in names}
    x = F.embedding(torch.tensor(toks), P['emb'])
    h = F.layer_norm(x, (D,)) * P['g1'] + P['b1']
    att = torch.softmax((h @ P['wq']) @ (h @ P['wk']).t() * torch.tensor(D ** -0.5) + torch.tensor(mask).reshape(T, T), dim=-1)
    x = x + att @ (h @ P['wv']) @ P['wo']
    h = F.layer_norm(x, (D,)) * P['g2'] + P['b2']
    x = x + F.gelu(h @ P['f1'] + P['c1']) @ P['f2'] + P['c2']
    loss = F.cross_entropy(x @ P['emb'].t(), torch.tensor(tgt)); loss.backward()
    return [[loss.item()], x.detach().flatten().tolist()] + [P[n].grad.flatten().tolist() for n in names]
got = block(native is None); want = wanted('block', torch_block)
for nm, g, w in zip(['loss', 'output'] + ['grad ' + n for n in names], got, want): check('transformer block ' + nm, g, w, rtol=1e-4, atol=5e-6)
print(f'transformer block: loss {got[0][0]:.5f}; PyTorch {want[0][0]:.5f}; output and all {len(names)} gradients agree')
if native:
    checks += 1
    if block(True) != got: bad += 1; print('VM and native differ: transformer block')

# 3d. a weight file written by the real safetensors library, read tensor by tensor
WFILE = os.path.join(HERE, 'data', 'tn_weights.safetensors')
if RECORD:
    from safetensors.torch import save_file
    g = torch.Generator().manual_seed(3)
    save_file({'model.embed.weight': torch.randn(5, 4, generator=g), 'layers.0.bias': torch.randn(7, generator=g),
               'half': torch.randn(3, 2, 2, generator=g).half(), 'one': torch.tensor(2.5), 'four.d': torch.randn(2, 1, 3, 2, generator=g),
               'ids': torch.arange(6), 'edge': torch.tensor([0.0, -0.0, 6e-8, -3e-5, 65504.0, float('inf'), float('-inf')]).half()},
              WFILE, metadata={'format': 'pt', 'note': 'a "quoted" {brace} [bracket], comma'})
    from safetensors.torch import load_file
    expect['weights'] = {k: [list(v.shape), v.float().flatten().tolist()] for k, v in load_file(WFILE).items() if k != 'ids'}
wfile = bytearray(open(WFILE, 'rb').read())
def load(name, vm=False, data=None):
    A = Arena(vm=vm); f = data if data is not None else wfile
    t = run_vm(mod, 'tn_st_load', [Buf(A.m), Buf(bytearray(f)), Buf(bytearray(name.encode()))], fuel=10**9) if vm else native.call('tn_st_load', [A.m, bytearray(f), bytearray(name.encode())])
    t = t - (1 << 64) if t >= 1 << 63 else t
    if t < 0: return t
    return [[A('tn_dim', t, i) for i in range(A('tn_ndim', t))], A.read(t)]
for name, (shape, vals) in expect['weights'].items():
    got = load(name, vm=native is None); checks += 1
    if got in (-2, -22) or got[0] != (shape or [1]) or [f2b(v) for v in got[1]] != [f2b(v) for v in vals]: bad += 1; print('MISMATCH weight file', name, got)
    if native:
        checks += 1
        if load(name, vm=True) != got: bad += 1; print('VM and native differ: weight file', name)
for name, want in (('ids', -22), ('nothing', -2), ('__metadata__', -22), ('model.embed', -2)):
    checks += 1
    if load(name, vm=native is None) != want: bad += 1; print('MISMATCH weight file', name, load(name, vm=native is None))
print(f"weight file: {len(expect['weights'])} tensors read as the safetensors library wrote them (32-bit and 16-bit floats)")

# 3e. PyTorch's own transformer layer (torch.nn.TransformerEncoderLayer: 2 heads, norm first, GELU, a causal mask):
#     its weights are saved by safetensors, read back by name with tn_st_load, and the layer is rebuilt from the operations here
LFILE = os.path.join(HERE, 'data', 'tn_layer.safetensors'); LT, LD, LH = 5, 8, 2
lx = rnd((LT, LD), -1, 1, 60)
if RECORD:
    torch.manual_seed(5)
    layer = torch.nn.TransformerEncoderLayer(LD, LH, dim_feedforward=16, dropout=0.0, activation='gelu', norm_first=True).eval()
    save_file(layer.state_dict(), LFILE)
    cm = torch.triu(torch.full((LT, LT), float('-inf')), diagonal=1)
    expect['layer'] = layer(torch.tensor(lx).reshape(LT, LD), src_mask=cm).detach().flatten().tolist()
lfile = bytearray(open(LFILE, 'rb').read())
def layer_run(vm):
    A = Arena(size=1 << 18, nodes=160, vm=vm)
    def W(name):
        t = run_vm(mod, 'tn_st_load', [Buf(A.m), Buf(bytearray(lfile)), Buf(bytearray(name.encode()))], fuel=10**9) if vm else native.call('tn_st_load', [A.m, bytearray(lfile), bytearray(name.encode())])
        assert t < 1 << 63, name
        return t
    lin = lambda h, w, b: A('tn_add', A('tn_matmul', h, A('tn_t', W(w))), W(b))            # PyTorch keeps a weight as (out x in)
    x = A.tensor(lx, (LT, LD))
    h = A('tn_add', A('tn_mul', A('tn_norm', x), W('norm1.weight')), W('norm1.bias'))
    qkv = lin(h, 'self_attn.in_proj_weight', 'self_attn.in_proj_bias'); dh = LD // LH
    scale = A.tensor([dh ** -0.5], (1,)); mask = A.tensor([0.0 if j <= i else -1e9 for i in range(LT) for j in range(LT)], (LT, LT))
    heads = None
    for hd in range(LH):
        q, k, v = (A('tn_cols', qkv, part * LD + hd * dh, dh) for part in range(3))
        att = A('tn_softmax', A('tn_add', A('tn_mul', A('tn_matmul', q, A('tn_t', k)), scale), mask))
        o = A('tn_matmul', att, v); heads = o if heads is None else A('tn_catc', heads, o)
    x = A('tn_add', x, lin(heads, 'self_attn.out_proj.weight', 'self_attn.out_proj.bias'))
    h = A('tn_add', A('tn_mul', A('tn_norm', x), W('norm2.weight')), W('norm2.bias'))
    x = A('tn_add', x, lin(A('tn_gelu', lin(h, 'linear1.weight', 'linear1.bias')), 'linear2.weight', 'linear2.bias'))
    return A.read(x)
got = layer_run(native is None)
check("PyTorch's transformer layer rebuilt from its weight file", got, expect['layer'], rtol=1e-4, atol=5e-6)
print(f"PyTorch's own transformer layer, weights read from its file: the output agrees ({LT} tokens, {LH} heads)")
if native:
    checks += 1
    if layer_run(True) != got: bad += 1; print('VM and native differ: transformer layer')
# columns cut and joined: gradients
def colcat(vm):
    A = Arena(vm=vm); va, vb, vw = rnd((3, 5), -2, 2, 70), rnd((3, 2), -2, 2, 71), rnd((12,), -1, 1, 72)
    a = A.tensor(va, (3, 5)); b = A.tensor(vb, (3, 2)); A('tn_param', a); A('tn_param', b)
    o = A('tn_catc', A('tn_cols', a, 1, 2), A('tn_cols', A('tn_catc', b, a), 1, 2))
    l = A('tn_sum', A('tn_mul', o, A.tensor(vw, (3, 4)))); A('tn_backward', l)
    return [A.read(o), A.read(a, True), A.read(b, True)], (va, vb, vw)
got, (va, vb, vw) = colcat(native is None)
def torch_colcat():
    a = torch.tensor(va).reshape(3, 5).requires_grad_(); b = torch.tensor(vb).reshape(3, 2).requires_grad_()
    o = torch.cat((a[:, 1:3], torch.cat((b, a), dim=1)[:, 1:3]), dim=1); (o * torch.tensor(vw).reshape(3, 4)).sum().backward()
    return [o.detach().flatten().tolist(), a.grad.flatten().tolist(), b.grad.flatten().tolist()]
want = wanted('colcat', torch_colcat)
for nm, g, w in zip(('value', 'grad a', 'grad b'), got, want): check('columns ' + nm, g, w)

# 3f. more than two dimensions, and the pieces of Llama and Qwen models
def rope_ref(a, p0, theta):
    T, D = a.shape[-2:]; f = 1.0 / theta ** (torch.arange(0, D, 2, dtype=torch.float64) / D)
    g = (torch.arange(p0, p0 + T, dtype=torch.float64)[:, None] * f); c, s = torch.cat((g, g), -1).cos().float(), torch.cat((g, g), -1).sin().float()
    h = torch.cat((-a[..., D // 2:], a[..., :D // 2]), -1); return a * c + h * s
MORE = [  # name, shape a, shape b, here, in PyTorch
    ('bmm3', (3, 4, 5), (3, 5, 2), lambda A, a, b: A('tn_matmul', a, b), lambda a, b: a @ b),
    ('bmm4', (2, 3, 4, 5), (2, 3, 5, 6), lambda A, a, b: A('tn_matmul', a, b), lambda a, b: a @ b),
    ('bmm_shared', (2, 3, 4, 5), (5, 6), lambda A, a, b: A('tn_matmul', a, b), lambda a, b: a @ b),
    ('view', (4, 6), None, lambda A, a: A('tn_view', a, 2, 3, 2), lambda a: a.view(2, 3, 2, -1)),
    ('view_flat', (2, 3, 4), None, lambda A, a: A('tn_view', a, 0, 0, 0), lambda a: a.view(-1)),
    ('swap_12', (2, 3, 4, 5), None, lambda A, a: A('tn_swap', a, 1, 2), lambda a: a.transpose(1, 2)),
    ('swap_23', (2, 3, 4, 5), None, lambda A, a: A('tn_swap', a, 2, 3), lambda a: a.transpose(2, 3)),
    ('swap_03', (2, 3, 4, 5), None, lambda A, a: A('tn_swap', a, 0, 3), lambda a: a.transpose(0, 3)),
    ('swap_02', (2, 3, 4), None, lambda A, a: A('tn_swap', a, 0, 2), lambda a: a.transpose(0, 2)),
    ('silu', (4, 6), None, lambda A, a: A('tn_silu', a), lambda a: torch.nn.functional.silu(a)),
    ('rms', (2, 3, 8), None, lambda A, a: A('tn_rms', a, d2b(1e-6)), lambda a: a * torch.rsqrt(a.pow(2).mean(-1, keepdim=True) + 1e-6)),
    ('rope', (2, 2, 5, 8), None, lambda A, a: A('tn_rope', a, 0, d2b(10000.0)), lambda a: rope_ref(a, 0, 10000.0)),
    ('rope_far', (3, 6), None, lambda A, a: A('tn_rope', a, 4000, d2b(1e6)), lambda a: rope_ref(a, 4000, 1e6)),
    ('rep', (2, 2, 3, 4), None, lambda A, a: A('tn_rep', a, 3), lambda a: a.repeat_interleave(3, dim=1)),
]
def more(c, vm):
    A = Arena(size=1 << 17, vm=vm); ins = []
    for k, sh in enumerate(c[1:3]):
        if sh: t = A.tensor(rnd(sh, -2, 2, 80 + k), sh); A('tn_param', t); ins.append(t)
    o = c[3](A, *ins); sh = [A('tn_dim', o, i) for i in range(A('tn_ndim', o))]
    l = A('tn_sum', A('tn_mul', o, A.tensor(rnd(sh, -1, 1, 82), sh))); A('tn_backward', l)
    return [sh, A.read(o)] + [A.read(t, True) for t in ins]
def torch_more(c):
    ins = [torch.tensor(rnd(sh, -2, 2, 80 + k)).reshape(sh).requires_grad_() for k, sh in enumerate(c[1:3]) if sh]
    o = c[4](*ins); (o * torch.tensor(rnd(o.shape, -1, 1, 82)).reshape(o.shape)).sum().backward()
    return [list(o.shape), o.detach().flatten().tolist()] + [t.grad.flatten().tolist() for t in ins]
for c in MORE:
    got = more(c, native is None); want = wanted('more_' + c[0], lambda: torch_more(c))
    for nm, g, w in zip(('shape', 'value', 'grad a', 'grad b'), got, want): check(f'{c[0]} {nm}', g, w)
    if native:
        checks += 1
        if more(c, True) != got: bad += 1; print('VM and native differ:', c[0])
print(f'{len(MORE)} operations on blocks and for Llama and Qwen models: values and gradients agree')

# 3g. whole models: Llama and Qwen2 as the transformers library builds them (random weights, 2 layers, shared key and value
#     heads), saved by it, read back here by name and rebuilt from the operations; two sequences at once
MV, MD, MF, MH, MK, ML = 40, 24, 48, 4, 2, 2
ids = [[5, 1, 33, 7, 7, 20, 39], [0, 12, 3, 3, 28, 9, 14]]
if RECORD:
    import transformers
    for kind in ('Llama', 'Qwen2'):
        torch.manual_seed(9)
        cfg = getattr(transformers, kind + 'Config')(vocab_size=MV, hidden_size=MD, intermediate_size=MF, num_hidden_layers=ML, num_attention_heads=MH,
            num_key_value_heads=MK, max_position_embeddings=64, initializer_range=0.4, rms_norm_eps=1e-6, tie_word_embeddings=kind == 'Qwen2',
            **({'head_dim': MD // MH} if kind == 'Llama' else {}))
        net = getattr(transformers, kind + 'ForCausalLM')(cfg).eval(); it = torch.tensor(ids)
        sd = {k: v.contiguous() for k, v in net.state_dict().items() if not (kind == 'Qwen2' and k == 'lm_head.weight')}
        save_file(sd, os.path.join(HERE, 'data', f'tn_{kind.lower()}.safetensors'))
        out = net(it).logits; loss = torch.nn.functional.cross_entropy(out[:, :-1].reshape(-1, MV), it[:, 1:].reshape(-1)); loss.backward()
        th = (getattr(cfg, 'rope_parameters', None) or {}).get('rope_theta', getattr(cfg, 'rope_theta', None))
        expect[kind] = dict(logits=out.detach().flatten().tolist(), loss=loss.item(), theta=th,
                            grads={k: p.grad.flatten().tolist() for k, p in net.named_parameters() if 'embed' in k or 'layers.0' in k})
def whole(kind, vm):
    data = bytearray(open(os.path.join(HERE, 'data', f'tn_{kind.lower()}.safetensors'), 'rb').read())
    A = Arena(size=1 << 20, nodes=300, vm=vm); P = {}; B, T, dh = len(ids), len(ids[0]), MD // MH
    def W(name):
        if name not in P:
            nm = bytearray(name.encode())
            t = run_vm(mod, 'tn_st_load', [Buf(A.m), Buf(data), Buf(nm)], fuel=10**9) if vm else native.call('tn_st_load', [A.m, data, nm])
            assert t < 1 << 63, name
            A('tn_param', t); P[name] = t
        return P[name]
    lin = lambda h, w: A('tn_matmul', h, A('tn_t', W(w)))
    qlin = lambda h, w: A('tn_add', lin(h, w + '.weight'), W(w + '.bias')) if kind == 'Qwen2' else lin(h, w + '.weight')
    rms = lambda h, w: A('tn_mul', A('tn_rms', h, d2b(1e-6)), W(w))
    heads = lambda h, n: A('tn_rope', A('tn_swap', A('tn_view', h, B, T, n), 1, 2), 0, d2b(float(expect[kind]['theta'])))
    mask = A.tensor([0.0 if j <= i else -1e9 for i in range(T) for j in range(T)], (T, T)); scale = A.tensor([dh ** -0.5], (1,))
    x = A('tn_view', A('tn_embed', W('model.embed_tokens.weight'), A.tensor([i for r in ids for i in r], (B * T,), ints=True)), B, T, 0)
    for l in range(ML):
        p = f'model.layers.{l}.'; h = rms(x, p + 'input_layernorm.weight')
        q, k = heads(qlin(h, p + 'self_attn.q_proj'), MH), A('tn_rep', heads(qlin(h, p + 'self_attn.k_proj'), MK), MH // MK)
        v = A('tn_rep', A('tn_swap', A('tn_view', qlin(h, p + 'self_attn.v_proj'), B, T, MK), 1, 2), MH // MK)
        att = A('tn_softmax', A('tn_add', A('tn_mul', A('tn_matmul', q, A('tn_swap', k, 2, 3)), scale), mask))
        o = A('tn_view', A('tn_swap', A('tn_matmul', att, v), 1, 2), B, T, 0)
        x = A('tn_add', x, lin(o, p + 'self_attn.o_proj.weight')); h = rms(x, p + 'post_attention_layernorm.weight')
        x = A('tn_add', x, lin(A('tn_mul', A('tn_silu', lin(h, p + 'mlp.gate_proj.weight')), lin(h, p + 'mlp.up_proj.weight')), p + 'mlp.down_proj.weight'))
    out = lin(rms(x, 'model.norm.weight'), 'model.embed_tokens.weight' if kind == 'Qwen2' else 'lm_head.weight')
    # the loss: every place but the last guesses the next token; the last one's row is left out by cutting columns of the turned table
    ot = A('tn_swap', A('tn_view', A('tn_swap', out, 1, 2), B * MV, 0, 0), 0, 1)                                     # (T x B*MV)
    cut = A('tn_t', A('tn_cols', A('tn_t', ot), 0, T - 1)); rows = A('tn_view', cut, (T - 1) * B, 0, 0)              # T-1 places, both sequences
    loss = A('tn_xent', rows, A.tensor([ids[b][t + 1] for t in range(T - 1) for b in range(B)], ((T - 1) * B,), ints=True))
    A('tn_backward', loss)
    return A.read(out), A.read(loss), {k: A.read(t, True) for k, t in P.items()}
for kind in ('Llama', 'Qwen2'):
    got = whole(kind, native is None); want = expect[kind]
    check(f'{kind}: output', got[0], want['logits'], rtol=2e-4, atol=2e-4); check(f'{kind}: loss', got[1], [want['loss']], rtol=2e-5)
    for k, w in want['grads'].items(): check(f'{kind}: gradient of {k}', got[2][k], w, rtol=1e-3, atol=2e-5)
    err = max(abs(g - w) for g, w in zip(got[0], want['logits']))
    print(f"{kind} model from the transformers library: loss {got[1][0]:.5f} against {want['loss']:.5f}, largest difference in the output {err:.1e}, {len(want['grads'])} gradients agree")
if native:
    checks += 1
    if whole('Qwen2', True)[0] != whole('Qwen2', False)[0]: bad += 1; print('VM and native differ: Qwen2')

# 4. a network trained for 200 steps: the same start, the same data, the same learning rate as PyTorch
N, H, STEPS, LR = 90, 16, 200, 0.5
r = random.Random(7); xs, ys = [], []
for i in range(N):
    c = i % 3; ang = c * 2.094 + r.uniform(-0.9, 0.9); rad = r.uniform(0.3, 1.5)
    xs += [b2f(f2b(rad * math.cos(ang))), b2f(f2b(rad * math.sin(ang)))]; ys.append(c)
w1, b1, w2, b2 = rnd((2, H), -0.7, 0.7, 20), rnd((H,), -0.1, 0.1, 21), rnd((H, 3), -0.25, 0.25, 22), rnd((3,), -0.1, 0.1, 23)
def train(vm, steps):
    A = Arena(size=1 << 18, vm=vm)
    A.tensor(xs, (N, 2)); A.tensor(ys, (N,), ints=True)
    ps = [A.tensor(w1, (2, H)), A.tensor(b1, (H,)), A.tensor(w2, (H, 3)), A.tensor(b2, (3,))]
    for p in ps: A('tn_param', p)
    A('tn_mark')
    first = b2f(A('mlp_step', f2b(LR))); t0 = time.time()
    last = b2f(A('mlp_train', steps - 1, f2b(LR)))
    return [[first, last]] + [A.read(p) for p in ps], time.time() - t0
def torch_train():
    x = torch.tensor(xs).reshape(N, 2); y = torch.tensor(ys)
    ps = [torch.tensor(v).reshape(s).requires_grad_() for v, s in ((w1, (2, H)), (b1, (H,)), (w2, (H, 3)), (b2, (3,)))]
    opt = torch.optim.SGD(ps, lr=LR); losses = []; t0 = time.time()
    for _ in range(STEPS):
        loss = torch.nn.functional.cross_entropy(torch.tanh(x @ ps[0] + ps[1]) @ ps[2] + ps[3], y)
        opt.zero_grad(); loss.backward(); opt.step(); losses.append(loss.item())
    return [[losses[0], losses[-1]]] + [p.detach().flatten().tolist() for p in ps], time.time() - t0
got, secs = train(native is None, STEPS if native else 3)
if native:
    want = wanted('train', lambda: torch_train()[0])
    check('training: first and last loss', got[0], want[0], rtol=2e-3)
    for i, nm in enumerate(('w1', 'b1', 'w2', 'b2')): check(f'training: {nm} after {STEPS} steps', got[i + 1], want[i + 1], rtol=5e-3, atol=5e-4)
    print(f'training: loss {got[0][0]:.4f} -> {got[0][1]:.4f} in {STEPS} steps ({secs * 1000:.0f} ms); PyTorch {want[0][0]:.4f} -> {want[0][1]:.4f}')
    checks += 1
    if not got[0][1] < 0.5 * got[0][0]: bad += 1; print('MISMATCH: the network did not learn')
    # the same network with Adam
    def adam():
        A = Arena(size=1 << 18)
        A.tensor(xs, (N, 2)); A.tensor(ys, (N,), ints=True)
        ps = [A.tensor(w1, (2, H)), A.tensor(b1, (H,)), A.tensor(w2, (H, 3)), A.tensor(b2, (3,))]
        for p in ps: A('tn_param', p)
        A('tn_mark')
        return [[b2f(A('mlp_adam', 100, f2b(0.01)))]] + [A.read(p) for p in ps]
    def torch_adam():
        x = torch.tensor(xs).reshape(N, 2); y = torch.tensor(ys)
        ps = [torch.tensor(v).reshape(s).requires_grad_() for v, s in ((w1, (2, H)), (b1, (H,)), (w2, (H, 3)), (b2, (3,)))]
        opt = torch.optim.Adam(ps, lr=0.01)
        for _ in range(100):
            loss = torch.nn.functional.cross_entropy(torch.tanh(x @ ps[0] + ps[1]) @ ps[2] + ps[3], y)
            opt.zero_grad(); loss.backward(); opt.step()
        return [[loss.item()]] + [p.detach().flatten().tolist() for p in ps]
    ag = adam(); aw = wanted('adam', torch_adam)
    check('Adam: loss after 100 steps', ag[0], aw[0], rtol=2e-3)
    for i, nm in enumerate(('w1', 'b1', 'w2', 'b2')): check(f'Adam: {nm} after 100 steps', ag[i + 1], aw[i + 1], rtol=5e-3, atol=5e-4)
    print(f'Adam: loss {ag[0][0]:.4f} after 100 steps; PyTorch {aw[0][0]:.4f}')
    vmgot, _ = train(True, 3); ngot, _ = train(False, 3); checks += 1
    if vmgot != ngot: bad += 1; print('VM and native differ after 3 training steps')

# 5. wrong shapes and a full arena trap, they do not read the wrong memory
def traps(build):
    try: build(Arena(vm=True)); return False
    except PTrap: return True
def shape_trap(op, sa, sb):
    def go(A): A(op, A.tensor(rnd(sa), sa), A.tensor(rnd(sb), sb))
    return go
def full(A):
    for _ in range(100): A('tn_new', 64, 64, 0, 0)
def no_grad(A): A('tn_backward', A('tn_sum', A.tensor(rnd((3,)), (3,))))
for nm, b in (('add shapes', shape_trap('tn_add', (3, 4), (3,))), ('matmul shapes', shape_trap('tn_matmul', (3, 4), (3, 4))), ('arena full', full),
              ('backward without a weight', no_grad), ('element past the end', lambda A: A('tn_get', A.tensor(rnd((3,)), (3,)), 3)),
              ('embedding row out of range', lambda A: A('tn_embed', A.tensor(rnd((4, 2)), (4, 2)), A.tensor([4], (1,), ints=True))),
              ('class out of range', lambda A: A('tn_xent', A.tensor(rnd((2, 3)), (2, 3)), A.tensor([1, 3], (2,), ints=True)))):
    checks += 1
    if not traps(b): bad += 1; print('NO TRAP:', nm)

if RECORD:
    os.makedirs(os.path.dirname(EXPECT), exist_ok=True); json.dump(expect, open(EXPECT, 'w')); print('recorded', EXPECT)
print(f'test_tn: {checks} checks, {bad} failed' + ('' if native else ' (VM only: no native x86-64 here)'))
sys.exit(1 if bad else 0)
