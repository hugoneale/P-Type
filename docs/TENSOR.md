# Tensor P-Type: tensors with automatic gradients

[`lib/tn.p`](../lib/tn.p) is the start of a PyTorch for P-Type: tensors of 32-bit floats, operations that remember what
they were made from, `tn_backward` to get gradients, and a step of gradient descent. `tests/test_tn.py` compares every
operation, every gradient and a trained network with PyTorch itself.

```text
h = call tn_matmul m x w1          ; h = torch.tanh(x @ w1 + b1)
h = call tn_add m h b1
h = call tn_tanh m h
o = call tn_matmul m h w2          ; o = h @ w2 + b2
o = call tn_add m o b2
l = call tn_xent m o y             ; l = F.cross_entropy(o, y)
call tn_backward m l               ; l.backward()
call tn_sgd m lr                   ; opt.step()
```

[`examples/tn/mlp.p`](../examples/tn/mlp.p) is that network whole. Build with `cat lib/tn.p yours.p`.

## The arena

P-Type has no heap and no pointers, so a program hands the library one buf, the arena, and everything lives in it:
the table of tensors, their numbers and their gradients. A tensor is a number (its row in the table). Every position
is counted from the start of the arena, so an arena can be written to a file or sent to another computer as it is.
`tn_init m N` prepares an arena for up to N tensors. `tn_mark` after the weights are made and `tn_reset` before each
step throw the step's working tensors away and keep the weights.

## Functions

| PyTorch | Tensor P-Type | Notes |
|---|---|---|
| `torch.zeros(3, 4)` | `t = call tn_new m 3 4 0 0` | up to four dimensions; 0 for the ones not wanted |
| `t.requires_grad_()` | `call tn_param m t` | |
| `t[i]`, `t[i] = v`, `t.grad[i]` | `tn_get m t i`, `tn_set m t i v`, `tn_grad m t i` | values are f32 bits; `tn_data`, `tn_gradat` give the word where they start |
| `t.numel()`, `t.shape[k]`, `t.dim()` | `tn_size`, `tn_dim m t k`, `tn_ndim` | |
| `a + b`, `a - b`, `a * b` | `tn_add`, `tn_sub`, `tn_mul` | b may be a's shape, the shape of a's last dimensions, or one element |
| `a @ b` | `tn_matmul` | with more than two dimensions, block by block, or every block of a by one b |
| `a.t()` | `tn_t` | |
| `a[:, c0:c0+n]`, `torch.cat((a, b), dim=1)` | `tn_cols m a c0 n`, `tn_catc m a b` | columns cut out and joined, for the heads of attention |
| `relu tanh sigmoid exp log gelu` | `tn_relu tn_tanh tn_sigmoid tn_exp tn_log tn_gelu` | |
| `F.layer_norm(a, (c,))` | `tn_norm m a` | over the last dimension; the weight and bias are a `tn_mul` and a `tn_add` |
| `a.sum()`, `a.mean()` | `tn_sum`, `tn_mean` | over every element |
| `a.view(d0, d1, d2, -1)` | `tn_view m a d0 d1 d2` | the last dimension is worked out; 0 for the ones not wanted |
| `a.transpose(i, j)` | `tn_swap m a i j` | i below j |
| `a.repeat_interleave(n, dim=1)` | `tn_rep m a n` | the shared key and value heads of Llama and Qwen |
| `F.silu(a)`, `F.rms_norm(a, (c,), eps=e)` | `tn_silu`, `tn_rms m a e` | e is f64 |
| rotary positions | `tn_rope m a p0 theta` | as Llama and Qwen use them; p0 is the first place, theta f64 |
| `torch.softmax(a, dim=-1)` | `tn_softmax m a` | over the last dimension |
| `F.embedding(idx, w)` | `tn_embed m w idx` | idx holds row numbers as integers |
| `F.cross_entropy(a, y)` | `tn_xent m a y` | y holds class numbers as integers |
| `loss.backward()` | `call tn_backward m loss` | |
| `opt.zero_grad()`, `SGD.step()` | `tn_zero_grad m`, `tn_sgd m lr` | |
| `Adam.step()` | `tn_adam m lr` | PyTorch's own settings: 0.9, 0.999, 1e-8 |
| `safetensors.torch.load_file(f)[name]` | `t = call tn_st_load m f name` | f holds the file's bytes, name the tensor's name; 32-bit floats, and 16-bit floats widened; -2 no such name, -22 another kind |
| `torch.rand` scaled | `tn_uniform m t lo hi` | |

A wrong shape, a full arena, an element past the end or a class number out of range trap. They never read other memory.

## How close to PyTorch

Measured by `tests/test_tn.py` against PyTorch 2.16 on this processor, single precision:

- Values and gradients of all 24 operation cases, softmax and embeddings agree to 2 parts in 100,000 or better.
- A two-layer network trained for 200 steps from the same start ends at the same loss (0.0230) and the same weights to
  within half a percent. The same holds for 100 steps of Adam.
- One transformer block (embedding, attention with a mask, normalisation, a GELU network, cross entropy) gives the same
  loss, output and all 13 gradients as PyTorch.
- PyTorch's own `TransformerEncoderLayer` (2 heads, GELU, a causal mask), rebuilt here from its saved weights, gives the same output.
- Whole Llama and Qwen2 models built by the `transformers` library (2 layers, random weights, shared key and value heads, two
  sequences at once), rebuilt here from their weight files, give the same output to 1 part in 100,000, the same loss and
  the same gradients. They are small models made for the test, not trained ones.
- A weight file written by the real safetensors library is read back bit for bit, 16-bit floats included.
- `exp`, `log`, `tanh` and `erf` are written in P-Type, as the language has only `+ - * /` and the square root. In double
  precision they are within one unit in the last place of the C library for `exp` and `log`.
- The VM and native x86-64 give the same bits.

## Text to numbers

[`lib/tk.p`](../lib/tk.p) reads the `tokenizer.json` that published models come with, and turns text into the model's numbers
and back: `tk_load k f`, `tk_encode k t out`, `tk_text k id out`. It knows byte-level BPE with the three ways of splitting text
that GPT-2, Qwen and Llama 3 use. `tests/test_tk.py` compares it with the `tokenizers` library on 326 texts for each, with
Unicode, spaces and added tokens such as `<|im_start|>`, on small tokenizers trained for the test. It does not put combined
characters into one form first (NFC, which Qwen's file asks for); most text already is.

## Writing text with a whole model

[`lib/ml.p`](../lib/ml.p) takes a Llama or Qwen2 model as published, its `config.json` and safetensors files (32-bit floats and both
kinds of 16-bit), and runs it one token at a time, keeping the keys and values of earlier tokens: `ml_config`, `ml_weights`,
`ml_ready`, `ml_feed`, `ml_best`. `tests/test_ml.py` compares four small models with random weights with the `transformers`
library: the same 24 tokens, and scores within 3 parts in 100,000.

A model of 104 million weights takes 38 ms a token here on one core and 31 ms in PyTorch on one thread. Weights are held as
32-bit floats, so a model needs 4 bytes a weight, and its file as well while it is being read.

`ml_small`, called after `ml_config`, keeps the weights in 8 bits: each row of a table has one scale and its numbers are bytes. The
file is read straight into them, so the 32-bit form never exists. The same model then takes 105 MB in place of 416 MB, and
66 ms a token in place of 39, because the bytes are turned back into floats on the way. The scores are those PyTorch gives when its weights are
rounded in the same way, within 3 parts in 100,000. What the rounding itself does to a trained model's text has not been measured:
on the small random models it moved scores of up to 9 by as much as 1.2.

It refuses what it would get wrong: other kinds of model, and Llama 3.1's way of stretching places (`rope_type` other than
`default`). Llama 3.0 and Qwen2 and 2.5 are the kinds it is meant for. No trained published model has been run yet.

## What it is not yet

- **Speed.** A 256 x 256 matrix multiply takes 4.3 ms here and a 512 x 512 one 30 ms; PyTorch on one thread takes
  0.6 ms and 1.8 ms. It was 41 ms before the language had vector operations on floats (`vf32axpy`, `vf32dot`). What is
  left is the wider vectors PyTorch uses (NeOS allows SSE2 only), working in blocks that fit the cache, and more cores.
- **Where it runs.** The reference toolchain (VM and x86-64), and `pc` since it has floating point. Inside NeOS it
  must be a ring 3 program: NeOS keeps the float registers for those and not for the kernel. Not yet run there.
- **Not there yet:** convolution, 4-bit weights, graphics cards.
