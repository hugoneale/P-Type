#!/usr/bin/env python3
"""lib/ml.p (a whole Llama or Qwen2 model, one token at a time) against the `transformers` library.
--record (needs torch and transformers) makes four small models with random weights, saves their config.json and weights in tests/data, and
writes text with the library's own generate(). Then: the same tokens, the same scores, a second text, refusals. And with weights in 8 bits:
the scores PyTorch gives when its weights are rounded in the same way."""
import os, sys, json, struct, tempfile
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(HERE)
sys.path.insert(0, os.path.join(ROOT, 'compiler'))
import pcli
from pcore import run_vm, Buf
DATA = os.path.join(HERE, 'data'); EXPECT = os.path.join(DATA, 'ml_expect.json')
MODELS = {  # name: class, settings, number format of the file
    'llama': ('Llama', dict(num_key_value_heads=2, head_dim=8, rms_norm_eps=1e-5, tie_word_embeddings=False), 'float32'),
    'llama_wide': ('Llama', dict(num_key_value_heads=4, head_dim=12, tie_word_embeddings=True), 'bfloat16'),
    'qwen2': ('Qwen2', dict(num_key_value_heads=1, tie_word_embeddings=True, rope_parameters=dict(rope_theta=1000000.0, rope_type='default')), 'float32'),
    'qwen2_half': ('Qwen2', dict(num_key_value_heads=2, tie_word_embeddings=False), 'float16')}
PROMPT, STEPS = [5, 1, 33, 7, 7, 20, 39, 58], 24
if '--record' in sys.argv:
    import torch, transformers
    from safetensors.torch import save_file, load_file
    exp = {'version': transformers.__version__}
    for name, (cls, extra, dt) in MODELS.items():
        torch.manual_seed(12)
        cfg = getattr(transformers, cls + 'Config')(vocab_size=60, hidden_size=32, intermediate_size=56, num_hidden_layers=2, num_attention_heads=4,
            max_position_embeddings=128, initializer_range=0.4, bos_token_id=None, eos_token_id=None, pad_token_id=None, **extra)
        net = getattr(transformers, cls + 'ForCausalLM')(cfg).to(getattr(torch, dt)).eval()
        save_file({k: v.contiguous() for k, v in net.state_dict().items() if not (cfg.tie_word_embeddings and k == 'lm_head.weight')}, os.path.join(DATA, f'ml_{name}.safetensors'))
        cfg.save_pretrained(tempfile.gettempdir()); open(os.path.join(DATA, f'ml_{name}.json'), 'w').write(open(os.path.join(tempfile.gettempdir(), 'config.json')).read())
        # a fresh model with the file's weights: net.float() would keep the rotary frequencies it rounded to 16 bits
        net = getattr(transformers, cls + 'ForCausalLM')(cfg).float().eval()
        left = net.load_state_dict({k: v.float() for k, v in load_file(os.path.join(DATA, f'ml_{name}.safetensors')).items()}, strict=False)
        assert not left.unexpected_keys and set(left.missing_keys) <= {'lm_head.weight'}, left
        net.tie_weights()
        out = net.generate(torch.tensor([PROMPT]), max_new_tokens=STEPS, do_sample=False)[0].tolist()
        full = net(torch.tensor([out])).logits[0].detach()
        with torch.no_grad():
            for k, p in net.named_parameters():
                if p.dim() == 2:
                    sc = (p.abs().amax(1, keepdim=True).double() / 127).float(); q = torch.floor(p.double() / sc.double() + 0.5).clamp(max=127); p.copy_((q * sc.double()).float())
        exp[name + '_8bit'] = net(torch.tensor([out])).logits[0].detach().tolist()
        exp[name] = dict(ids=out, scores=full.tolist())
    json.dump(exp, open(EXPECT, 'w'), separators=(',', ':'))
exp = json.load(open(EXPECT))

src = ''.join(open(os.path.join(ROOT, 'lib', f)).read() for f in ('tn.p', 'tk.p', 'ml.p'))
with tempfile.NamedTemporaryFile('w', suffix='.p', delete=False) as f: f.write(src); tmp = f.name
mod, info = pcli.front(tmp, keep_all=True); os.unlink(tmp)
native = pcli.Native(mod, info['back']) if pcli.host_has_native() else None
sgn = lambda v: v - (1 << 64) if v >= 1 << 63 else v
def call(fn, *a, vm=False):
    if vm or native is None: return sgn(run_vm(mod, fn, [Buf(x) if isinstance(x, bytearray) else x for x in a], fuel=10**11) or 0)
    return sgn(native.call(fn, list(a)) or 0)
bad = checks = 0
def ok(c, *what):
    global bad, checks
    checks += 1
    if not c: bad += 1; print('MISMATCH', *what)
rd = lambda f: bytearray(open(os.path.join(DATA, f), 'rb').read())
def ready(name, ctx=64, size=1 << 19, small=False):
    m, s = bytearray(size), bytearray(8 * 64); call('tn_init', m, 64)
    r = call('ml_config', s, rd(f'ml_{name}.json'), ctx); ok(r == 0, name, 'ml_config', r)
    if small: call('ml_small', s)
    n = call('ml_weights', m, s, rd(f'ml_{name}.safetensors')); ok(n > 0, name, 'ml_weights', n)
    r = call('ml_ready', m, s); ok(r == 0, name, 'ml_ready', r); return m, s
def scores(m, s): v, at = struct.unpack_from('<Q', s, 0)[0], struct.unpack_from('<Q', s, 23 * 8)[0]; return struct.unpack_from(f'<{v}f', m, at * 4)
def write(m, s, ids, total, vm=False):
    ids = list(ids); sc = []; i = 0
    while i < total:
        if i == len(ids): ids.append(call('ml_best', m, s, vm=vm))
        r = call('ml_feed', m, s, ids[i], vm=vm); ok(r == 0, 'ml_feed', r); sc.append(scores(m, s)); i += 1
    return ids, sc
for name in MODELS:
    m, s = ready(name); want = exp[name]; ids, sc = write(m, s, PROMPT, len(want['ids']))
    ok(ids == want['ids'], name, 'the text written', ids, want['ids'])
    err = max(abs(a - b) for x, y in zip(sc, want['scores']) for a, b in zip(x, y)); big = max(abs(b) for y in want['scores'] for b in y)
    ok(err < 1e-5 * max(big, 1) * 3, name, 'scores', err, big)
    call('ml_again', s); again, _ = write(m, s, PROMPT, len(want['ids'])); ok(again == ids, name, 'a second text after ml_again')
    if ids == want['ids']: print(f"{name}: the {STEPS} tokens transformers {exp['version']} writes; largest difference in a score {err:.1e} of {big:.0f}")
for name in MODELS:
    m, s = ready(name, small=True); want = exp[name + '_8bit']; ids = exp[name]['ids']; sc = write(m, s, ids, len(ids))[1]
    err = max(abs(a - b) for x, y in zip(sc, want) for a, b in zip(x, y)); off = max(abs(a - b) for x, y in zip(exp[name]['scores'], want) for a, b in zip(x, y))
    ok(err < 2e-4, name, '8-bit scores', err); print(f'{name} in 8 bits: scores within {err:.1e} of PyTorch with the same rounded weights (rounding itself moves them by up to {off:.2f})')
if native:
    m, s = ready('qwen2', small=True); a = write(m, s, PROMPT, 5)[1]; m, s = ready('qwen2', small=True); ok(a == write(m, s, PROMPT, 5, vm=True)[1], 'VM and native differ in 8 bits')
    m, s = ready('qwen2'); a = write(m, s, PROMPT, 5)[1]; m, s = ready('qwen2'); ok(a == write(m, s, PROMPT, 5, vm=True)[1], 'VM and native differ')
m, s = ready('llama', ctx=3); write(m, s, PROMPT, 3); ok(call('ml_feed', m, s, 1) == -28, 'a full memory is refused'); call('ml_again', s); ok(call('ml_feed', m, s, 60) == -22, 'no such token')
m, s = bytearray(1 << 19), bytearray(512); call('tn_init', m, 64); call('ml_config', s, rd('ml_llama.json'), 8); ok(call('ml_ready', m, s) == -2, 'missing weights are noticed')
call('ml_weights', m, s, rd('ml_llama_wide.safetensors')); ok(call('ml_ready', m, s) in (-2, -22), 'the weights of another model are noticed')
for text in (b'{"model_type":"mamba","vocab_size":5}', json.dumps({**json.loads(rd('ml_llama.json')), 'rope_scaling': {'rope_type': 'llama3', 'factor': 8.0}}).encode()):
    ok(call('ml_config', bytearray(512), bytearray(text), 8) == -22, 'refused:', text[:40])
print(f'test_ml: {checks} checks, {bad} failed'); sys.exit(1 if bad else 0)
