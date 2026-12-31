#!/usr/bin/env python3
"""lib/tk.p (the tokenizer) against the published `tokenizers` library, for the three ways of splitting text it knows: GPT-2, Qwen, Llama 3.
--record (needs `tokenizers`) trains three small tokenizers on the docs of this repository, saves their tokenizer.json files in tests/data and
the library's own numbers for many texts. Without --record the saved ones are used."""
import os, sys, json, random, tempfile, struct
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(HERE)
sys.path.insert(0, os.path.join(ROOT, 'compiler'))
import pcli
from pcore import run_vm, Buf
DATA = os.path.join(HERE, 'data'); EXPECT = os.path.join(DATA, 'tk_expect.json')
KINDS = {'gpt2': None,
    'qwen': r"(?i:'s|'t|'re|'ve|'m|'ll|'d)|[^\r\n\p{L}\p{N}]?\p{L}+|\p{N}| ?[^\s\p{L}\p{N}]+[\r\n]*|\s*[\r\n]+|\s+(?!\S)|\s+",
    'llama3': r"(?i:'s|'t|'re|'ve|'m|'ll|'d)|[^\r\n\p{L}\p{N}]?\p{L}+|\p{N}{1,3}| ?[^\s\p{L}\p{N}]+[\r\n]*|\s*[\r\n]+|\s+(?!\S)|\s+"}
SPECIAL = ['<|endoftext|>', '<|im_start|>', '<|im_end|>', '<|im|>']
FIXED = ['', ' ', '  ', '\n', '\n\n  x', 'Hello world', "I'll say it's DON'T we've I'M 'x '", 'a  b   c\t\td \n e\r\n\r\nf  ', '1234567 12 3.14 x86-64',
    'if (a[i] != 0) { return -1; }\n\n\n    }', 'naïve café Übung Straße', '日本語のテキスト、中文 한국어', 'Привет, мир! Ελληνικά', '١٢٣ ½ Ⅷ ²', '👍🏽 ok 👩‍👩‍👧 \u200b|', 'a\u00a0b\u2003c\u3000d',
    '<|im_start|>user\nHi<|im_end|>\n<|im_start|>assistant\n', '<|im<|im|>|><|endoftext|>', '\x00\x01\x7f', '"quotes" \\ back\\slash /', ' lead', 'trail ', '...!!!\n\n?', "'S 'LL 'rE 'q", '_under_score __x__', 'e\u0301 combining']
def texts():
    r = random.Random(4); out = list(FIXED)
    al = list(" abetnois  \n\r\t'.,!?-_()0123456789<|>") + ['é', 'ß', '中', '文', 'д', '😀', '\u00a0', '\u2028', '²', "'s", "'LL", ' the', '<|im|>', '<|im_end|>', '\r\n', '   ']
    for _ in range(300): out.append(''.join(r.choice(al) for _ in range(r.randrange(1, 40))))
    return out
def corpus():
    c = [open(os.path.join(ROOT, 'docs', f), encoding='utf8').read() for f in ('LANGUAGE.md', 'GUIDE.md', 'SECURITY.md', 'TENSOR.md')]
    return c + [t for t in FIXED for _ in range(4)]
if '--record' in sys.argv:
    import tokenizers
    from tokenizers import Tokenizer, models, pre_tokenizers, decoders, trainers, Regex
    exp = {'version': tokenizers.__version__}
    for kind, pat in KINDS.items():
        t = Tokenizer(models.BPE()); bl = pre_tokenizers.ByteLevel
        t.pre_tokenizer = bl(add_prefix_space=False) if pat is None else pre_tokenizers.Sequence([pre_tokenizers.Split(Regex(pat), 'isolated'), bl(add_prefix_space=False, use_regex=False)])
        t.decoder = decoders.ByteLevel()
        t.train_from_iterator(corpus(), trainers.BpeTrainer(vocab_size=1500, special_tokens=[], initial_alphabet=bl.alphabet(), show_progress=False))
        t.add_special_tokens(SPECIAL)
        t.save(os.path.join(DATA, f'tk_{kind}.json'), pretty=kind == 'qwen')
        exp[kind] = [t.encode(x).ids for x in texts()]
    json.dump(exp, open(EXPECT, 'w'), separators=(',', ':'))
exp = json.load(open(EXPECT))

src = open(os.path.join(ROOT, 'lib/tn.p')).read() + open(os.path.join(ROOT, 'lib/tk.p')).read()
with tempfile.NamedTemporaryFile('w', suffix='.p', delete=False) as f: f.write(src); tmp = f.name
mod, info = pcli.front(tmp, keep_all=True); os.unlink(tmp)
native = pcli.Native(mod, info['back']) if pcli.host_has_native() else None
sgn = lambda v: v - (1 << 64) if v >= 1 << 63 else v
def call(fn, *a, vm=False):
    if vm or native is None: return sgn(run_vm(mod, fn, [Buf(x) if isinstance(x, bytearray) else x for x in a], fuel=10**11) or 0)
    return sgn(native.call(fn, list(a)))
bad = checks = 0
def ok(c, *what):
    global bad, checks
    checks += 1
    if not c: bad += 1; print('MISMATCH', *what)
for kind in KINDS:
    f = bytearray(open(os.path.join(DATA, f'tk_{kind}.json'), 'rb').read()); k = bytearray(1 << 20)
    r = call('tk_load', k, f); ok(r == 0, kind, 'tk_load', r)
    if r: continue
    ok(struct.unpack_from('<I', k, 52)[0] == list(KINDS).index(kind), kind, 'the way of splitting')
    wrong = 0; want_all = exp[kind]
    for t, want in zip(texts(), want_all):
        b = bytearray(t.encode()); out = bytearray(4 * (len(b) + 4)); n = call('tk_encode', k, b, out)
        got = list(struct.unpack_from(f'<{n}I', out)) if n >= 0 else n
        ok(got == want, kind, repr(t), got, want)
        if n > 0:                                  # and back: the bytes of the tokens are the text again
            back = b''
            for i in got: o = bytearray(64); m = call('tk_text', k, i, o); back += bytes(o[:m])
            ok(back == bytes(b), kind, 'back to text', repr(t), back)
    if native and kind == 'qwen':                  # the VM gives the same numbers
        for t, want in list(zip(texts(), want_all))[:40]:
            b = bytearray(t.encode()); out = bytearray(4 * (len(b) + 4)); n = call('tk_encode', k, b, out, vm=True)
            ok(n >= 0 and list(struct.unpack_from(f'<{n}I', out)) == want, 'VM', repr(t))
    b = bytearray(b'Hello world, hello'); ok(call('tk_encode', k, b, bytearray(4)) == -28, kind, 'a full out is refused')
    ok(call('tk_text', k, 99999, bytearray(64)) == -22, kind, 'no such token')
    print(f'{kind}: {len(want_all)} texts give the numbers of the tokenizers library {exp["version"]}')
ok(call('tk_load', bytearray(1000), f) == -28, 'a small k is refused'); ok(call('tk_load', bytearray(1 << 16), bytearray(b'{"model":{"type":"WordPiece"}}')) == -22, 'another kind of file is refused')
print(f'test_tk: {checks} checks, {bad} failed'); sys.exit(1 if bad else 0)
