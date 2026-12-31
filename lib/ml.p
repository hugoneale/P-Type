; Model P-Type: writes text with a Llama or Qwen2 model as published: its config.json and its safetensors files.
; Compact P-Type. Needs lib/tn.p and lib/tk.p in front of it. No gradients here: this is for using a model, one token at a time,
; with the keys and values of earlier tokens kept.
;
;   r = ml_config(s, f, ctx)      ; f is config.json, ctx the most tokens to remember. 0, or -22 when it is not such a model
;   r = ml_weights(m, s, f)       ; one safetensors file; call it for each. m is an arena from tn_init. How many tensors it took
;   r = ml_ready(m, s)            ; 0, or -2 when a weight is missing, -22 when one has the wrong size
;   r = ml_feed(m, s, id)         ; one token goes in. 0, or -28 when ctx tokens are in, -22 when there is no such token
;   id = ml_best(m, s)            ; the likeliest next token
;   ml_again(s)                   ; a new text
;
; s in 64-bit words: 0 vocabulary, 1 width, 2 width of the inner layer, 3 layers, 4 heads, 5 key and value heads, 6 width of a head,
; 7 eps, 8 theta, 9 head shared with the embedding, 10 ctx, 11 tokens in, 12 embedding, 13 last norm, 14 head;
; 16-24 places in the arena: the token's row, a copy, queries, answers, two for the inner layer, attention, scores, angles;
; from 32 on 16 words a layer: 12 weights in the order of ml_kind, then the place of its keys and of its values.
const ML_NONE 0xFFFFFFFF
const ML_K_VOCAB 0x3420e95b03320a25
const ML_K_DIM 0x64b2b6b6084e5fae
const ML_K_FFN 0xff1ed3b97bf9175b
const ML_K_LAYERS 0x3d76c5f36f174c46
const ML_K_HEADS 0x96466ef40e73ce59
const ML_K_KV 0x24527876e0d29e7c
const ML_K_HD 0xf6727e011e817d
const ML_K_EPS 0xf098048b22e96a4c
const ML_K_THETA 0xbd8cb55f136561f5
const ML_K_TIE 0xca6081009fe75152
const ML_K_ROPEP 0x388c49969269d97b
const ML_K_ROPES 0x7d6a3da551a48662
const ML_K_TYPE 0xa910eb75ae27f8a4
const ML_K_ROPET 0x8a3da77dcb66f507
const ML_T_LLAMA 0x7765b4621
const ML_T_QWEN2 0x7cf9a37d7
const ML_T_DEFAULT 0x1cf38dc8b8bf9

; a JSON number at i as f64
fn ml_num f:buf i -> i64
  v = 0
  e = 0
  dot = 0
  loop
    c = f[i]
    d = c - 48
    if d u< 10
      v = v * 10 + d
      e = e - dot
    else
      if c != 46 break
      dot = 1
    end
    i += 1
  end
  c = f[i] | 32
  if c == 101
    i += 1
    neg = 0
    c = f[i]
    if c == 45
      neg = 1
      i += 1
    end
    if c == 43
      i += 1
    end
    x = tn_js_int(f, i)
    if neg == 1
      x = 0 - x
    end
    e += x
  end
  r = itof v
  p = 1.0
  n = e
  if n < 0
    n = 0 - n
  end
  for j 0 n
    p = fmul p 10.0
  end
  if e < 0
    r = fdiv r p
  else
    r = fmul r p
  end
  ret r
endfn

; a whole number from the settings, or other when it is not there
fn ml_get f:buf want other -> i64
  i = tk_key(f, 0, want)
  if i < 0
    ret other
  end
  c = f[i] - 48
  if c u>= 10
    ret other
  end
  v = tn_js_int(f, i)
  ret v
endfn

fn ml_config s:buf64 f:buf ctx -> i64
  n = len(s) >> 3
  if n < 32
    ret -28
  end
  for i 0 n
    s[i] = ML_NONE
  end
  i = tk_key(f, 0, ML_K_TYPE)
  if i < 0
    ret -22
  end
  i += 1
  c = tk_kh(f, i)
  if c != ML_T_LLAMA
    if c != ML_T_QWEN2
      ret -22
    end
  end
  s[0] = ml_get(f, ML_K_VOCAB, 0)
  s[1] = ml_get(f, ML_K_DIM, 0)
  s[2] = ml_get(f, ML_K_FFN, 0)
  s[3] = ml_get(f, ML_K_LAYERS, 0)
  h = ml_get(f, ML_K_HEADS, 0)
  s[4] = h
  bad = 0
  for i 0 5
    c = s[i]
    if c == 0
      bad = 1
    end
  end
  if bad == 1
    ret -22
  end
  k = ml_get(f, ML_K_KV, h)
  s[5] = k
  c = s[1] / h
  d = ml_get(f, ML_K_HD, c)
  s[6] = d
  if k == 0
    ret -22
  end
  c = h % k
  c = c | (d & 1)
  if c != 0
    ret -22
  end
  s[7] = 0.000001
  i = tk_key(f, 0, ML_K_EPS)
  if i >= 0
    s[7] = ml_num(f, i)
  end
  s[8] = 10000.0
  i = tk_key(f, 0, ML_K_THETA)
  if i >= 0
    s[8] = ml_num(f, i)
  end
  ; newer files keep theta in a group of its own; ways of stretching the places are not done here
  for j 0 2
    c = ML_K_ROPEP
    if j == 1
      c = ML_K_ROPES
    end
    i = tk_key(f, 0, c)
    if i >= 0
      c = f[i]
      if c == 123
        a = tk_key(f, i, ML_K_THETA)
        if a >= 0
          s[8] = ml_num(f, a)
        end
        a = tk_key(f, i, ML_K_ROPET)
        if a >= 0
          a += 1
          c = tk_kh(f, a)
          if c != ML_T_DEFAULT
            bad = 1
          end
        end
      end
    end
  end
  if bad == 1
    ret -22
  end
  s[9] = 0
  i = tk_key(f, 0, ML_K_TIE)
  if i >= 0
    c = f[i]
    if c == 116
      s[9] = 1
    end
  end
  s[10] = ctx
  s[11] = 0
  c = s[3] * 16 + 32
  if c > n
    ret -28
  end
  ret 0
endfn

; which weight a name is, by its number without the layer's digits: 0-11 of a layer, 20 embedding, 21 last norm, 22 head, or -1
fn ml_kind h -> i64
  if h == 0x87d8eb380366df85   ; input_layernorm.weight
    ret 0
  end
  if h == 0xcd141fd13dbbec66   ; self_attn.q_proj.weight
    ret 1
  end
  if h == 0xa8dd1817f94537cb   ; self_attn.q_proj.bias
    ret 2
  end
  if h == 0xd9ff170bb9e0f8c0   ; self_attn.k_proj.weight
    ret 3
  end
  if h == 0x8c94ab0f9049b5d5   ; self_attn.k_proj.bias
    ret 4
  end
  if h == 0x17a5a72080f2621b   ; self_attn.v_proj.weight
    ret 5
  end
  if h == 0x15c41d9efb6c2418   ; self_attn.v_proj.bias
    ret 6
  end
  if h == 0x7c0d1ce4bc72f084   ; self_attn.o_proj.weight
    ret 7
  end
  if h == 0xfbd503c54d9cb7f6   ; post_attention_layernorm.weight
    ret 8
  end
  if h == 0x61c378de864ab115   ; mlp.gate_proj.weight
    ret 9
  end
  if h == 0x200746892c23e3dd   ; mlp.up_proj.weight
    ret 10
  end
  if h == 0x738c27f488904264   ; mlp.down_proj.weight
    ret 11
  end
  if h == 0xc57031e0311a7ad9   ; model.embed_tokens.weight
    ret 20
  end
  if h == 0x402354340221d28d   ; model.norm.weight
    ret 21
  end
  if h == 0x80442667d03b3690   ; lm_head.weight
    ret 22
  end
  ret -1
endfn

; s[at] is where the weight's number goes: -1 for a name this model does not use
fn ml_place s:buf64 f:buf i -> i64
  h = 0
  l = 0
  loop
    c = f[i]
    if c == 34 break
    d = c - 48
    if d u< 10
      l = l * 10 + d
    else
      h = h * 131 + c
    end
    i += 1
  end
  k = ml_kind(h)
  if k >= 20
    k = k - 8
    ret k
  end
  if k >= 0
    n = s[3]
    if l < n
      k = k + l * 16 + 32
      ret k
    end
  end
  ret -1
endfn

fn ml_weights m:buf s:buf64 f:buf -> i64
  i = tn_js_ws(f, 8)
  c = f[i]
  if c != 123
    ret -22
  end
  i += 1
  took = 0
  loop
    i = tk_nxt(f, i)
    if i < 0 break
    a = i + 1
    a = ml_place(s, f, a)
    i = tk_val(f, i)
    if a >= 0
      r = tn_st_entry(m, f, i)
      if r < 0
        ret -22
      end
      s[a] = tn_st_make(m, f, r)
      took += 1
    end
    i = tn_js_skip(f, i)
  end
  ret took
endfn

; the size weight k of a layer must have
fn ml_want s:buf64 k -> i64
  d = s[1]
  f = s[2]
  q = s[4] * s[6]
  v = s[5] * s[6]
  r = d
  if k == 1
    r = q * d
  end
  if k == 2
    r = q
  end
  if k == 3
    r = v * d
  end
  if k == 4
    r = v
  end
  if k == 5
    r = v * d
  end
  if k == 6
    r = v
  end
  if k == 7
    r = q * d
  end
  if k > 8
    r = f * d
  end
  ret r
endfn

; 0, -2 missing, -22 wrong size
fn ml_check m:buf t want -> i64
  if t == ML_NONE
    ret -2
  end
  n = tn_size(m, t)
  if n != want
    ret -22
  end
  ret 0
endfn

fn ml_ready m:buf s:buf64 -> i64
  d = s[1]
  v = s[0]
  t = s[12]
  r = ml_check(m, t, v * d)
  if r < 0
    ret r
  end
  t = s[14]
  if t == ML_NONE
    t = s[9]
    if t == 0
      ret -2
    end
    t = s[12]
    s[14] = t
  end
  r = ml_check(m, t, v * d)
  if r < 0
    ret r
  end
  t = s[13]
  r = ml_check(m, t, d)
  if r < 0
    ret r
  end
  n = s[3]
  ctx = s[10]
  c = s[5] * s[6] * ctx
  for l 0 n
    b = l * 16 + 32
    for k 0 12
      t = s[b + k]
      w = ml_want(s, k)
      r = ml_check(m, t, w)
      if r == -2
        ; only the biases of queries, keys and values may be missing
        if k == 2
          r = 0
        end
        if k == 4
          r = 0
        end
        if k == 6
          r = 0
        end
      end
      if r < 0
        ret r
      end
    end
    t = tn_alloc(m, c)
    s[b + 12] = t
    t = tn_alloc(m, c)
    s[b + 13] = t
  end
  c = s[4] * s[6]
  f = s[2]
  s[16] = tn_alloc(m, d)
  s[17] = tn_alloc(m, d)
  s[18] = tn_alloc(m, c)
  s[19] = tn_alloc(m, c)
  s[20] = tn_alloc(m, f)
  s[21] = tn_alloc(m, f)
  s[22] = tn_alloc(m, ctx)
  s[23] = tn_alloc(m, v)
  c = s[6]
  s[24] = tn_alloc(m, c)
  s[11] = 0
  tn_mark(m)
  ret 0
endfn

fn ml_again s:buf64
  s[11] = 0
endfn

; row r of the output at out is row r of the weight w times the numbers at in, plus the bias b if there is one
fn ml_lin m:buf w b out in
  r = tn_dimr(m, w, 2)
  c = tn_dimr(m, w, 1)
  w = tn_data(m, w)
  for i 0 r
    x = tn_dot(m, w, in, c)
    w += c
    o = out + i
    st32 m o x
  end
  if b != ML_NONE
    b = tn_data(m, b)
    x = 1.0f32
    tn_axpy(m, out, b, r, x)
  end
endfn

fn ml_norm m:buf w out in eps
  n = tn_size(m, w)
  w = tn_data(m, w)
  z = 0.0
  for i 0 n
    x = m.u32[in + i]
    x = f32tof x
    x = fmul x x
    z = fadd z x
  end
  x = itof n
  z = fdiv z x
  z = fadd z eps
  z = fsqrt z
  for i 0 n
    x = m.u32[in + i]
    x = f32tof x
    x = fdiv x z
    x = ftof32 x
    y = m.u32[w + i]
    x = f32mul x y
    o = out + i
    st32 m o x
  end
endfn

; cosines then sines for the place p
fn ml_angles m:buf at hd p theta
  h = hd >> 1
  lt = tn_log64(theta)
  x = itof h
  lt = fdiv lt x
  p = itof p
  for i 0 h
    w = itof i
    w = fmul w lt
    w = fsub 0.0 w
    w = tn_exp64(w)
    w = fmul w p
    x = tn_sin64(w, 1)
    x = ftof32 x
    o = at + i
    st32 m o x
    x = tn_sin64(w, 0)
    x = ftof32 x
    o += h
    st32 m o x
  end
endfn

; turns the row at a, one head wide, by those angles
fn ml_turn m:buf a hd cs
  h = hd >> 1
  for i 0 h
    c = m.u32[cs + i]
    z = m.u32[cs + i + h]
    p = a + i
    q = p + h
    x = m.u32[p]
    y = m.u32[q]
    u = f32mul x c
    v = f32mul y z
    u = f32sub u v
    st32 m p u
    u = f32mul y c
    v = f32mul x z
    u = f32add u v
    st32 m q u
  end
endfn

; the numbers at p, n of them, to shares that add up to 1
fn ml_soft m:buf p n
  l = tn_lse(m, p, n)
  for i 0 n
    o = p + i
    x = m.u32[o]
    x = f32tof x
    x = fsub x l
    x = tn_exp64(x)
    x = ftof32 x
    st32 m o x
  end
endfn

; head h of the layer whose words start at b: looks back over all tokens so far
fn ml_head m:buf s:buf64 b h
  hd = s[6]
  n = s[11] + 1
  g = h / (s[4] / s[5])
  g = g * s[10] * hd
  k = s[b + 12] + g
  v = s[b + 13] + g
  q = s[18] + h * hd
  o = s[19] + h * hd
  sc = s[22]
  z = itof hd
  z = fsqrt z
  z = fdiv 1.0 z
  z = ftof32 z
  for j 0 n
    x = tn_dot(m, q, k, hd)
    k += hd
    x = f32mul x z
    p = sc + j
    st32 m p x
  end
  ml_soft(m, sc, n)
  e = o + hd
  for i o e
    st32 m i 0
  end
  for j 0 n
    x = m.u32[sc + j]
    tn_axpy(m, o, v, hd, x)
    v += hd
  end
endfn

; the new token's keys or values (weight w, bias c) to their places in the store at a
fn ml_keep m:buf s:buf64 w a
  c = s[w + 1]
  w = s[w]
  h = s[17]
  o = s[19]
  ml_lin(m, w, c, o, h)
  n = s[5]
  hd = s[6]
  step = s[10] * hd
  a = a + s[11] * hd
  for i 0 n
    tn_vcopy(m, a, o, hd)
    a += step
    o += hd
  end
endfn

; attention, added to the row
fn ml_layer m:buf s:buf64 l
  b = l * 16 + 32
  x = s[16]
  h = s[17]
  w = s[b]
  e = s[7]
  ml_norm(m, w, h, x, e)
  a = b + 3
  c = s[b + 12]
  ml_keep(m, s, a, c)
  a = b + 5
  c = s[b + 13]
  ml_keep(m, s, a, c)
  w = s[b + 1]
  c = s[b + 2]
  q = s[18]
  ml_lin(m, w, c, q, h)
  ; places: the new key of every head, and the queries
  hd = s[6]
  cs = s[24]
  n = s[5]
  a = s[b + 12] + s[11] * hd
  for i 0 n
    ml_turn(m, a, hd, cs)
    a += s[10] * hd
  end
  n = s[4]
  for i 0 n
    ml_turn(m, q, hd, cs)
    q += hd
  end
  for i 0 n
    ml_head(m, s, b, i)
  end
  w = s[b + 7]
  o = s[19]
  ml_lin(m, w, ML_NONE, h, o)
  d = s[1]
  n = 1.0f32
  tn_axpy(m, x, h, d, n)
endfn

; the inner layer: down(silu(gate(x)) * up(x)), added to the row
fn ml_inner m:buf s:buf64 b
  x = s[16]
  h = s[17]
  e = s[7]
  w = s[b + 8]
  ml_norm(m, w, h, x, e)
  g = s[20]
  u = s[21]
  w = s[b + 9]
  ml_lin(m, w, ML_NONE, g, h)
  w = s[b + 10]
  ml_lin(m, w, ML_NONE, u, h)
  c = s[2]
  for i 0 c
    p = g + i
    y = m.u32[p]
    y = tn_un1(TN_SILU, y)
    st32 m p y
  end
  tn_vop(m, TN_MUL, g, u, c)
  w = s[b + 11]
  ml_lin(m, w, ML_NONE, h, g)
  d = s[1]
  n = 1.0f32
  tn_axpy(m, x, h, d, n)
endfn

fn ml_feed m:buf s:buf64 id -> i64
  v = s[0]
  if id u>= v
    ret -22
  end
  p = s[11]
  c = s[10]
  if p >= c
    ret -28
  end
  t = s[12]
  d = s[1]
  a = tn_data(m, t) + id * d
  x = s[16]
  tn_vcopy(m, x, a, d)
  a = s[24]
  c = s[6]
  e = s[8]
  ml_angles(m, a, c, p, e)
  n = s[3]
  for l 0 n
    ml_layer(m, s, l)
    b = l * 16 + 32
    ml_inner(m, s, b)
  end
  t = s[13]
  h = s[17]
  e = s[7]
  ml_norm(m, t, h, x, e)
  t = s[14]
  o = s[23]
  ml_lin(m, t, ML_NONE, o, h)
  p += 1
  s[11] = p
  ret 0
endfn

fn ml_best m:buf s:buf64 -> i64
  n = s[0]
  o = s[23]
  r = 0
  b = m.u32[o]
  b = f32tof b
  for i 1 n
    x = m.u32[o + i]
    x = f32tof x
    c = flt b x
    if c != 0
      b = x
      r = i
    end
  end
  ret r
endfn
