; Tokenizer P-Type: text to the numbers a language model reads, and back, from a published tokenizer.json.
; Compact P-Type. Needs lib/tn.p in front of it (its JSON functions). For byte-level BPE tokenizers: GPT-2, Qwen, Llama 3.
;
;   r = tk_load(k, f)          ; f is the file, k a buf that becomes the tokenizer. 0, or -22 (not such a file), -28 (k too small)
;   n = tk_encode(k, t, out)   ; the numbers of the text t into out (32-bit), and how many; -28 when out is full
;   n = tk_text(k, id, out)    ; the bytes of one token into out, and how many
;
; k in 32-bit words: 0 magic, 1 tokens, 2 token table (first byte, length), 3 places taken in the pool of bytes, 4 next free byte,
; 5 hash of tokens and 6 its mask, 7 hash of merges (left, right, rank, result) and 8 its mask, 9 the token of each byte,
; 10 work area, 11 added tokens (their numbers) and 12 how many, 13 how text is split (0 GPT-2, 1 Qwen, 2 Llama 3),
; 14 length of the last word read, 15 numbers written so far, 16 where the next added token starts, 17 the added token met.
const TK_MAGIC 0x314B5450
const TK_NONE 0xFFFFFFFF
const TK_WORK 8192
const TK_K_MODEL 0x78850aa51
const TK_K_VOCAB 0x8264bce0b
const TK_K_MERGES 0x3da139ec9b3
const TK_K_ADDED 0xe3d639684d8ecef1
const TK_K_ID 0x361f
const TK_K_CONTENT 0x1cafa89f9281d
const TK_K_PRE 0xf6e01ecba7afa537
const TK_K_TYPE 0xfab1332
const TK_K_BYTELEVEL 0x508f1f974565f3dc

; ----- reading the file -----

; a number for the JSON string whose text starts at i
fn tk_kh f:buf i -> i64
  h = 0
  loop
    c = f[i]
    if c == 34 break
    h = h * 131 + c
    i += 1
  end
  ret h
endfn

; where the value of one key of the JSON object at i starts, or -1; the key is given by its number
fn tk_key f:buf i want -> i64
  i = tn_js_ws(f, i)
  c = f[i]
  if c != 123
    ret -1
  end
  i += 1
  loop
    i = tn_js_ws(f, i)
    c = f[i]
    if c == 44
      i += 1
      cont
    end
    if c != 34 break
    i += 1
    h = tk_kh(f, i)
    i = tn_js_str(f, i)
    i += 1
    i = tn_js_ws(f, i)
    i += 1
    i = tn_js_ws(f, i)
    if h == want
      ret i
    end
    i = tn_js_skip(f, i)
  end
  ret -1
endfn

; the next entry of a JSON list or object: i is after the last one, the result is where it starts, or -1 at the end
fn tk_nxt f:buf i -> i64
  i = tn_js_ws(f, i)
  c = f[i]
  if c == 44
    i += 1
    i = tn_js_ws(f, i)
    c = f[i]
  end
  if c == 93
    ret -1
  end
  if c == 125
    ret -1
  end
  ret i
endfn

; from the start of a key to the start of its value
fn tk_val f:buf i -> i64
  i += 1
  i = tn_js_str(f, i)
  i += 1
  i = tn_js_ws(f, i)
  i += 1
  i = tn_js_ws(f, i)
  ret i
endfn

fn tk_byte k:buf c
  p = k.u32[4]
  st8 k p c
  p += 1
  st32 k 4 p
endfn

fn tk_utf8 k:buf c
  if c < 128
    tk_byte(k, c)
  else
    if c < 0x800
      a = (c >> 6) | 0xC0
      tk_byte(k, a)
    else
      if c < 0x10000
        a = (c >> 12) | 0xE0
        tk_byte(k, a)
      else
        a = (c >> 18) | 0xF0
        tk_byte(k, a)
        a = ((c >> 12) & 63) | 128
        tk_byte(k, a)
      end
      a = ((c >> 6) & 63) | 128
      tk_byte(k, a)
    end
    a = (c & 63) | 128
    tk_byte(k, a)
  end
endfn

; published files write the 256 bytes as 256 printable characters; this undoes it
fn tk_unmap k:buf c
  b = -1
  if c > 32
    if c < 127
      b = c
    end
  end
  if c > 160
    if c < 256
      b = c
    end
  end
  if c == 173
    b = -1
  end
  if c >= 256
    n = c - 256
    if n < 33
      b = n
    else
      if n < 67
        b = n + 94
      end
      if n == 67
        b = 173
      end
    end
  end
  if b < 0
    tk_utf8(k, c)
  else
    tk_byte(k, b)
  end
endfn

fn tk_hex f:buf i -> i64
  v = 0
  for n 0 4
    p = i + n
    c = f[p]
    d = c - 48
    if c >= 65
      d = (c | 32) - 87
    end
    v = v * 16 + d
  end
  ret v
endfn

; the character of the text t at i: its length in bytes | the character << 8. A byte that is no UTF-8 counts as one character.
fn tk_cp t:buf i -> i64
  c = t[i]
  n = 1
  if c >= 0xC2
    n = 2
    v = c & 31
    if c >= 0xE0
      n = 3
      v = c & 15
    end
    if c >= 0xF0
      n = 4
      v = c & 7
    end
    e = i + n
    m = len(t)
    if e > m
      n = 1
    else
      for j 1 n
        p = i + j
        b = t[p]
        q = b & 0xC0
        if q != 128
          v = -1
          break
        end
        v = (v << 6) | (b & 63)
      end
      if v < 0
        n = 1
      else
        c = v
      end
    end
  end
  r = n | (c << 8)
  ret r
endfn

; the JSON string at i (just after its quote) into the pool. raw = 0: characters stand for bytes; and a space ends the word.
; The result is where it ended, and word 14 holds the length.
fn tk_word k:buf f:buf i raw -> i64
  p0 = k.u32[4]
  loop
    c = f[i]
    if c == 34 break
    if c == 32
      if raw == 0 break
    end
    if c == 92
      i += 1
      e = f[i]
      i += 1
      c = e
      if e == 110
        c = 10
      end
      if e == 116
        c = 9
      end
      if e == 114
        c = 13
      end
      if e == 98
        c = 8
      end
      if e == 102
        c = 12
      end
      if e == 117
        c = tk_hex(f, i)
        i += 4
        h = c >> 10
        if h == 54
          i += 2
          lo = tk_hex(f, i)
          i += 4
          c = ((c & 1023) << 10) + (lo & 1023) + 0x10000
        end
      end
    else
      c = tk_cp(f, i)
      i += c & 255
      c = c >> 8
    end
    if raw == 0
      tk_unmap(k, c)
    else
      tk_utf8(k, c)
    end
  end
  n = k.u32[4] - p0
  st32 k 14 n
  ret i
endfn

; ----- tables -----

fn tk_hash k:buf p n -> i64
  h = 0xCBF29CE484222325
  e = p + n
  while p < e
    c = k.u8[p]
    h = (h ^ c) * 0x100000001B3
    p += 1
  end
  h = h ^ (h >> 29)
  ret h
endfn

; the place in the hash of tokens where these bytes are, or the empty one where they would go
fn tk_slot k:buf p n -> i64
  h = tk_hash(k, p, n)
  mk = k.u32[6]
  hb = k.u32[5]
  tb = k.u32[2]
  q = 0
  loop
    h = h & mk
    q = hb + h
    id = k.u32[q]
    if id == TK_NONE break
    a = tb + id * 2
    m = k.u32[a + 1]
    if m == n
      a = k.u32[a]
      same = 1
      for i 0 n
        x = k.u8[a + i]
        y = k.u8[p + i]
        if x != y
          same = 0
          break
        end
      end
      if same == 1 break
    end
    h += 1
  end
  ret q
endfn

fn tk_find k:buf p n -> i64
  q = tk_slot(k, p, n)
  id = k.u32[q]
  if id == TK_NONE
    id = -1
  end
  ret id
endfn

fn tk_settok k:buf id p n
  a = k.u32[2] + id * 2
  st32 k a p
  a += 1
  st32 k a n
endfn

; the place of the merge (a, b), or the empty one where it would go
fn tk_mslot k:buf a b -> i64
  h = (a * 0x9E3779B1) ^ (b * 0x85EBCA6B)
  h = h ^ (h >> 15)
  mk = k.u32[8]
  hb = k.u32[7]
  q = 0
  loop
    h = h & mk
    q = hb + h * 4
    x = k.u32[q]
    if x == TK_NONE break
    if x == a
      y = k.u32[q + 1]
      if y == b break
    end
    h += 1
  end
  ret q
endfn

fn tk_pow2 n -> i64
  p = 256
  while p < n
    p = p * 2
  end
  ret p
endfn

; one more than the highest number in the vocabulary
fn tk_vmax f:buf i -> i64
  v = 0
  i += 1
  loop
    i = tk_nxt(f, i)
    if i < 0 break
    i = tk_val(f, i)
    x = tn_js_int(f, i) + 1
    y = x
    if v < y
      v = y
    end
    i = tn_js_digits(f, i)
  end
  ret v
endfn

fn tk_vocab k:buf f:buf i
  i += 1
  loop
    i = tk_nxt(f, i)
    if i < 0 break
    j = i + 1
    p = k.u32[4]
    tk_word(k, f, j, 0)
    n = k.u32[14]
    i = tk_val(f, i)
    id = tn_js_int(f, i)
    i = tn_js_digits(f, i)
    tk_settok(k, id, p, n)
    q = tk_slot(k, p, n)
    st32 k q id
  end
endfn

; -22 when a merge names a token that does not exist
fn tk_merges k:buf f:buf i -> i64
  rank = 0
  i += 1
  loop
    i = tk_nxt(f, i)
    if i < 0 break
    j = i + 1
    c = f[i]
    p = k.u32[4]
    n = 0
    if c == 91
      j = tn_js_ws(f, j)
      j += 1
      j = tk_word(k, f, j, 0)
      n = k.u32[14]
      j += 1
      j = tk_nxt(f, j)
      j += 1
    else
      j = tk_word(k, f, j, 0)
      n = k.u32[14]
      j += 1
    end
    tk_word(k, f, j, 0)
    m = k.u32[14]
    a = tk_find(k, p, n)
    q = p + n
    b = tk_find(k, q, m)
    n += m
    r = tk_find(k, p, n)
    st32 k 4 p
    j = a | b | r
    if j < 0
      ret -22
    end
    q = tk_mslot(k, a, b)
    x = k.u32[q]
    if x == TK_NONE
      st32 k q a
      q += 1
      st32 k q b
      q += 1
      st32 k q rank
      q += 1
      st32 k q r
    end
    rank += 1
    i = tn_js_skip(f, i)
  end
  ret 0
endfn

; the added tokens, such as <|im_start|>: with store = 0 only one more than the highest number
fn tk_added k:buf f:buf i store -> i64
  v = 0
  if i < 0
    ret v
  end
  i += 1
  loop
    i = tk_nxt(f, i)
    if i < 0 break
    a = tk_key(f, i, TK_K_ID)
    c = tk_key(f, i, TK_K_CONTENT)
    i = tn_js_skip(f, i)
    if a >= 0
      if c >= 0
        id = tn_js_int(f, a)
        y = id + 1
        if v < y
          v = y
        end
        if store == 1
          p = k.u32[4]
          c += 1
          tk_word(k, f, c, 1)
          n = k.u32[14]
          tk_settok(k, id, p, n)
          x = k.u32[12]
          q = k.u32[11] + x
          st32 k q id
          x += 1
          st32 k 12 x
        end
      end
    end
  end
  ret v
endfn

fn tk_count f:buf i -> i64
  n = 0
  if i < 0
    ret n
  end
  i += 1
  loop
    i = tk_nxt(f, i)
    if i < 0 break
    n += 1
    i = tn_js_skip(f, i)
  end
  ret n
endfn

; which of the three ways of splitting text: by the file's own pattern, where Llama 3's has {1,3} in it
fn tk_kind f:buf i -> i64
  if i < 0
    ret 0
  end
  t = tk_key(f, i, TK_K_TYPE)
  if t >= 0
    t += 1
    h = tk_kh(f, t)
    if h == TK_K_BYTELEVEL
      ret 0
    end
  end
  e = tn_js_skip(f, i)
  r = 1
  e = e - 4
  while i < e
    x = f.u8[i]
    if x == 123
      j = i + 1
      a = f[j]
      j += 2
      b = f[j]
      if a == 49
        if b == 51
          r = 2
        end
      end
    end
    i += 1
  end
  ret r
endfn

fn tk_load k:buf f:buf -> i64
  mo = tk_key(f, 0, TK_K_MODEL)
  if mo < 0
    ret -22
  end
  vo = tk_key(f, mo, TK_K_VOCAB)
  me = tk_key(f, mo, TK_K_MERGES)
  c = vo | me
  if c < 0
    ret -22
  end
  c = f[vo]
  if c != 123
    ret -22
  end
  ad = tk_key(f, 0, TK_K_ADDED)
  v = tk_vmax(f, vo)
  c = tk_added(k, f, ad, 0)
  y = c
  if v < y
    v = y
  end
  hs = tk_pow2(v * 2)
  c = tk_count(f, me)
  ms = tk_pow2(c * 2)
  na = tk_count(f, ad)
  ; the tables one after the other, then the pool of bytes
  w = 24 + v * 2 + hs + ms * 4 + 256 + TK_WORK + na
  c = w * 4 + len(f)
  m = len(k)
  if c > m
    ret -28
  end
  st32 k 0 TK_MAGIC
  st32 k 1 v
  p = 24
  st32 k 2 p
  for i 16 w
    st32 k i 0
  end
  p += v * 2
  st32 k 5 p
  c = hs - 1
  st32 k 6 c
  c = p + hs
  st32 k 7 c
  c += ms * 4
  for i p c
    st32 k i TK_NONE
  end
  p = c
  c = ms - 1
  st32 k 8 c
  st32 k 9 p
  p += 256
  st32 k 10 p
  p += TK_WORK
  st32 k 11 p
  st32 k 12 0
  c = tk_key(f, 0, TK_K_PRE)
  c = tk_kind(f, c)
  st32 k 13 c
  c = w * 4
  st32 k 3 c
  st32 k 4 c
  st32 k 15 0
  tk_vocab(k, f, vo)
  c = tk_merges(k, f, me)
  if c < 0
    ret c
  end
  tk_added(k, f, ad, 1)
  ; the token of each single byte
  p = k.u32[4]
  for i 0 256
    st8 k p i
    c = tk_find(k, p, 1)
    q = k.u32[9] + i
    st32 k q c
  end
  ret 0
endfn

; ----- text to numbers -----

; 0 other, 1 letter, 2 number, 3 space
fn tk_cls c -> i64
  if c < 128
    if c == 32
      ret 3
    end
    d = c - 9
    if d u< 5
      ret 3
    end
    d = c - 48
    if d u< 10
      ret 2
    end
    d = (c | 32) - 97
    if d u< 26
      ret 1
    end
    ret 0
  end
  u = static TKU
  lo = 0
  hi = len(u) >> 3
  while lo < hi
    m = (lo + hi) >> 1
    x = u.u64[m]
    a = x & 0xFFFFFF
    b = (x >> 24) & 0xFFFFFF
    if c < a
      hi = m
    else
      if c < b
        r = x >> 48
        ret r
      end
      lo = m + 1
    end
  end
  ret 0
endfn

; what stands at i: length in bytes | kind << 4 | character << 8; kind 4 and length 0 at the end of the text
fn tk_at t:buf i -> i64
  n = len(t)
  if i >= n
    ret 64
  end
  c = tk_cp(t, i)
  k = tk_cls(c >> 8)
  c = c | (k << 4)
  ret c
endfn

; the end of the run of one kind that starts at i, at most mx characters
fn tk_run t:buf i kind mx -> i64
  while mx > 0
    c = tk_at(t, i)
    k = (c >> 4) & 15
    if k != kind break
    i += c & 15
    mx = mx - 1
  end
  ret i
endfn

; the length of 's 't 'm 'd 're 've 'll at i, or 0; fold = 1 takes capitals too
fn tk_contr t:buf i fold -> i64
  n = len(t) - i
  if n < 2
    ret 0
  end
  c = t[i]
  if c != 39
    ret 0
  end
  a = t[i + 1]
  b = 0
  if n > 2
    b = t[i + 2]
  end
  if fold == 1
    a = a | 32
    b = b | 32
  end
  r = 0
  if a == 115
    r = 2
  end
  if a == 116
    r = 2
  end
  if a == 109
    r = 2
  end
  if a == 100
    r = 2
  end
  if a == 108
    if b == 108
      r = 3
    end
  end
  if b == 101
    if a == 114
      r = 3
    end
    if a == 118
      r = 3
    end
  end
  ret r
endfn

; the end of the piece of text that starts at i, by the patterns the published tokenizers use
fn tk_piece t:buf i kind -> i64
  fold = kind
  if fold > 1
    fold = 1
  end
  n = tk_contr(t, i, fold)
  if n > 0
    n += i
    ret n
  end
  many = 0x7FFFFFFF
  c = tk_at(t, i)
  ck = (c >> 4) & 15
  ch = c >> 8
  j = i
  if ch == 32
    j = i + 1
  end
  d = tk_at(t, j)
  dk = (d >> 4) & 15
  if kind == 0
    if dk < 3
      e = tk_run(t, j, dk, many)
      ret e
    end
  else
    if ck == 1
      e = tk_run(t, i, 1, many)
      ret e
    end
    if ck == 2
      n = kind * 2 - 1
      e = tk_run(t, i, 2, n)
      ret e
    end
    ok = 1
    if ch == 10
      ok = 0
    end
    if ch == 13
      ok = 0
    end
    if ok == 1
      e = i + (c & 15)
      x = tk_at(t, e)
      x = (x >> 4) & 15
      if x == 1
        e = tk_run(t, e, 1, many)
        ret e
      end
    end
    if dk == 0
      e = tk_run(t, j, 0, many)
      loop
        x = tk_at(t, e)
        x = x >> 8
        if x != 10
          if x != 13 break
        end
        e += 1
      end
      ret e
    end
  end
  ; a run of spaces: up to its last new line, or all but the last space when a word follows
  e = i
  last = i
  nl = -1
  loop
    x = tk_at(t, e)
    y = (x >> 4) & 15
    if y != 3
      if y != 4
        if last > i
          e = last
        end
      end
      break
    end
    last = e
    e += x & 15
    x = x >> 8
    if x == 10
      nl = e
    end
    if x == 13
      nl = e
    end
  end
  if kind > 0
    if nl > 0
      e = nl
    end
  end
  ret e
endfn

; joins the numbers of one piece, the earliest merge of the file first
fn tk_join k:buf w n -> i64
  loop
    best = TK_NONE
    at = 0
    res = 0
    m = n - 1
    i = 0
    while i < m
      p = w + i
      a = k.u32[p]
      b = k.u32[p + 1]
      q = tk_mslot(k, a, b)
      x = k.u32[q]
      if x != TK_NONE
        x = k.u32[q + 2]
        if x < best
          best = x
          at = i
          res = k.u32[q + 3]
        end
      end
      i += 1
    end
    if best == TK_NONE break
    ; every place this pair stands, from the left
    fa = k.u32[w + at]
    fb = k.u32[w + at + 1]
    o = at
    i = at
    while i < n
      a = k.u32[w + i]
      p = w + o
      i += 1
      if a == fa
        if i < n
          b = k.u32[w + i]
          if b == fb
            a = res
            i += 1
          end
        end
      end
      st32 k p a
      o += 1
    end
    n = o
  end
  ret n
endfn

; the numbers of one piece into the work area
fn tk_byteids k:buf p:buf -> i64
  n = len(p)
  w = k.u32[10]
  bm = k.u32[9]
  for i 0 n
    c = p[i]
    c = k.u32[bm + c]
    q = w + i
    st32 k q c
  end
  n = tk_join(k, w, n)
  ret n
endfn

; one piece p of the text (or the added token in word 17); its numbers go to out. 0, or -28 (out full, or a piece of more than 8192 bytes)
fn tk_put k:buf p:buf out:buf -> i64
  n = len(p)
  w = k.u32[10]
  id = k.u32[17]
  if id != TK_NONE
    st32 k w id
    n = 1
  else
    if n > TK_WORK
      ret -28
    end
    n = tk_byteids(k, p)
  end
  o = k.u32[15]
  m = len(out) >> 2
  e = o + n
  if e > m
    ret -28
  end
  for i 0 n
    c = k.u32[w + i]
    q = o + i
    st32 out q c
  end
  st32 k 15 e
  ret 0
endfn

; the number of the longest added token that stands at i in the text, or -1
fn tk_special k:buf t:buf i -> i64
  best = -1
  bl = 0
  na = k.u32[12]
  ab = k.u32[11]
  tb = k.u32[2]
  n = len(t) - i
  for j 0 na
    id = k.u32[ab + j]
    p = tb + id * 2
    m = k.u32[p + 1]
    p = k.u32[p]
    if m > bl
      if m <= n
        same = 1
        for z 0 m
          x = k.u8[p + z]
          y = t[i + z]
          if x != y
            same = 0
            break
          end
        end
        if same == 1
          best = id
          bl = m
        end
      end
    end
  end
  ret best
endfn

; where the next added token starts in t, from i on, or the end of the text
fn tk_stop k:buf t:buf i -> i64
  n = len(t)
  if i >= n
    ret n
  end
  na = k.u32[12]
  if na == 0
    ret n
  end
  while i < n
    s = tk_special(k, t, i)
    if s >= 0 break
    i += 1
  end
  ret i
endfn

; the end of the piece that starts at i; for an added token its number is left in word 17
fn tk_end k:buf t:buf i -> i64
  n = len(t)
  if i >= n
    ret i
  end
  s = k.u32[16]
  if i > s
    s = tk_stop(k, t, i)
    st32 k 16 s
  end
  if i == s
    id = tk_special(k, t, i)
    st32 k 17 id
    a = k.u32[2] + id * 2 + 1
    e = k.u32[a] + i
    s = tk_stop(k, t, e)
    st32 k 16 s
    ret e
  end
  w = slice t 0 s
  kd = k.u32[13]
  e = tk_piece(w, i, kd)
  ret e
endfn

; the table of Unicode is the program's and not k's, so that k can be sent to another computer: filled on first use
fn tk_ready
  u = static TKU
  x = u.u64[0]
  if x == 0
    tk_uni()
  end
endfn

fn tk_encode k:buf t:buf out:buf -> i64
  tk_ready()
  st32 k 15 0
  i = tk_stop(k, t, 0)
  st32 k 16 i
  i = 0
  loop
    st32 k 17 TK_NONE
    e = tk_end(k, t, i)
    e = e - i
    if e <= 0 break
    p = slice t i e
    i += e
    e = tk_put(k, p, out)
    if e < 0
      ret e
    end
  end
  i = k.u32[15]
  ret i
endfn

; the bytes of one token into out, and how many; -28 when out is too small, -22 when there is no such token
fn tk_text k:buf id out:buf -> i64
  v = k.u32[1]
  if id u>= v
    ret -22
  end
  p = k.u32[2] + id * 2
  n = k.u32[p + 1]
  p = k.u32[p]
  m = len(out)
  if n > m
    ret -28
  end
  for i 0 n
    c = k.u8[p + i]
    st8 out i c
  end
  ret n
endfn

; ----- generated by tools/gen_tkuni.py from here on -----
; 802 runs of Unicode 15.1.0: first | end << 24 | kind << 48 (1 letter, 2 number, 3 space)
static TKU 6416
fn tk_uni
  u = static TKU
  st64 u 0 0x3000086000085
  st64 u 1 0x30000a10000a0
  st64 u 2 0x10000ab0000aa
  st64 u 3 0x20000b40000b2
  st64 u 4 0x10000b60000b5
  st64 u 5 0x20000ba0000b9
  st64 u 6 0x10000bb0000ba
  st64 u 7 0x20000bf0000bc
  st64 u 8 0x10000d70000c0
  st64 u 9 0x10000f70000d8
  st64 u 10 0x10002c20000f8
  st64 u 11 0x10002d20002c6
  st64 u 12 0x10002e50002e0
  st64 u 13 0x10002ed0002ec
  st64 u 14 0x10002ef0002ee
  st64 u 15 0x1000375000370
  st64 u 16 0x1000378000376
  st64 u 17 0x100037e00037a
  st64 u 18 0x100038000037f
  st64 u 19 0x1000387000386
  st64 u 20 0x100038b000388
  st64 u 21 0x100038d00038c
  st64 u 22 0x10003a200038e
  st64 u 23 0x10003f60003a3
  st64 u 24 0x10004820003f7
  st64 u 25 0x100053000048a
  st64 u 26 0x1000557000531
  st64 u 27 0x100055a000559
  st64 u 28 0x1000589000560
  st64 u 29 0x10005eb0005d0
  st64 u 30 0x10005f30005ef
  st64 u 31 0x100064b000620
  st64 u 32 0x200066a000660
  st64 u 33 0x100067000066e
  st64 u 34 0x10006d4000671
  st64 u 35 0x10006d60006d5
  st64 u 36 0x10006e70006e5
  st64 u 37 0x10006f00006ee
  st64 u 38 0x20006fa0006f0
  st64 u 39 0x10006fd0006fa
  st64 u 40 0x10007000006ff
  st64 u 41 0x1000711000710
  st64 u 42 0x1000730000712
  st64 u 43 0x10007a600074d
  st64 u 44 0x10007b20007b1
  st64 u 45 0x20007ca0007c0
  st64 u 46 0x10007eb0007ca
  st64 u 47 0x10007f60007f4
  st64 u 48 0x10007fb0007fa
  st64 u 49 0x1000816000800
  st64 u 50 0x100081b00081a
  st64 u 51 0x1000825000824
  st64 u 52 0x1000829000828
  st64 u 53 0x1000859000840
  st64 u 54 0x100086b000860
  st64 u 55 0x1000888000870
  st64 u 56 0x100088f000889
  st64 u 57 0x10008ca0008a0
  st64 u 58 0x100093a000904
  st64 u 59 0x100093e00093d
  st64 u 60 0x1000951000950
  st64 u 61 0x1000962000958
  st64 u 62 0x2000970000966
  st64 u 63 0x1000981000971
  st64 u 64 0x100098d000985
  st64 u 65 0x100099100098f
  st64 u 66 0x10009a9000993
  st64 u 67 0x10009b10009aa
  st64 u 68 0x10009b30009b2
  st64 u 69 0x10009ba0009b6
  st64 u 70 0x10009be0009bd
  st64 u 71 0x10009cf0009ce
  st64 u 72 0x10009de0009dc
  st64 u 73 0x10009e20009df
  st64 u 74 0x20009f00009e6
  st64 u 75 0x10009f20009f0
  st64 u 76 0x20009fa0009f4
  st64 u 77 0x10009fd0009fc
  st64 u 78 0x1000a0b000a05
  st64 u 79 0x1000a11000a0f
  st64 u 80 0x1000a29000a13
  st64 u 81 0x1000a31000a2a
  st64 u 82 0x1000a34000a32
  st64 u 83 0x1000a37000a35
  st64 u 84 0x1000a3a000a38
  st64 u 85 0x1000a5d000a59
  st64 u 86 0x1000a5f000a5e
  st64 u 87 0x2000a70000a66
  st64 u 88 0x1000a75000a72
  st64 u 89 0x1000a8e000a85
  st64 u 90 0x1000a92000a8f
  st64 u 91 0x1000aa9000a93
  st64 u 92 0x1000ab1000aaa
  st64 u 93 0x1000ab4000ab2
  st64 u 94 0x1000aba000ab5
  st64 u 95 0x1000abe000abd
  st64 u 96 0x1000ad1000ad0
  st64 u 97 0x1000ae2000ae0
  st64 u 98 0x2000af0000ae6
  st64 u 99 0x1000afa000af9
  st64 u 100 0x1000b0d000b05
  st64 u 101 0x1000b11000b0f
  st64 u 102 0x1000b29000b13
  st64 u 103 0x1000b31000b2a
  st64 u 104 0x1000b34000b32
  st64 u 105 0x1000b3a000b35
  st64 u 106 0x1000b3e000b3d
  st64 u 107 0x1000b5e000b5c
  st64 u 108 0x1000b62000b5f
  st64 u 109 0x2000b70000b66
  st64 u 110 0x1000b72000b71
  st64 u 111 0x2000b78000b72
  st64 u 112 0x1000b84000b83
  st64 u 113 0x1000b8b000b85
  st64 u 114 0x1000b91000b8e
  st64 u 115 0x1000b96000b92
  st64 u 116 0x1000b9b000b99
  st64 u 117 0x1000b9d000b9c
  st64 u 118 0x1000ba0000b9e
  st64 u 119 0x1000ba5000ba3
  st64 u 120 0x1000bab000ba8
  st64 u 121 0x1000bba000bae
  st64 u 122 0x1000bd1000bd0
  st64 u 123 0x2000bf3000be6
  st64 u 124 0x1000c0d000c05
  st64 u 125 0x1000c11000c0e
  st64 u 126 0x1000c29000c12
  st64 u 127 0x1000c3a000c2a
  st64 u 128 0x1000c3e000c3d
  st64 u 129 0x1000c5b000c58
  st64 u 130 0x1000c5e000c5d
  st64 u 131 0x1000c62000c60
  st64 u 132 0x2000c70000c66
  st64 u 133 0x2000c7f000c78
  st64 u 134 0x1000c81000c80
  st64 u 135 0x1000c8d000c85
  st64 u 136 0x1000c91000c8e
  st64 u 137 0x1000ca9000c92
  st64 u 138 0x1000cb4000caa
  st64 u 139 0x1000cba000cb5
  st64 u 140 0x1000cbe000cbd
  st64 u 141 0x1000cdf000cdd
  st64 u 142 0x1000ce2000ce0
  st64 u 143 0x2000cf0000ce6
  st64 u 144 0x1000cf3000cf1
  st64 u 145 0x1000d0d000d04
  st64 u 146 0x1000d11000d0e
  st64 u 147 0x1000d3b000d12
  st64 u 148 0x1000d3e000d3d
  st64 u 149 0x1000d4f000d4e
  st64 u 150 0x1000d57000d54
  st64 u 151 0x2000d5f000d58
  st64 u 152 0x1000d62000d5f
  st64 u 153 0x2000d79000d66
  st64 u 154 0x1000d80000d7a
  st64 u 155 0x1000d97000d85
  st64 u 156 0x1000db2000d9a
  st64 u 157 0x1000dbc000db3
  st64 u 158 0x1000dbe000dbd
  st64 u 159 0x1000dc7000dc0
  st64 u 160 0x2000df0000de6
  st64 u 161 0x1000e31000e01
  st64 u 162 0x1000e34000e32
  st64 u 163 0x1000e47000e40
  st64 u 164 0x2000e5a000e50
  st64 u 165 0x1000e83000e81
  st64 u 166 0x1000e85000e84
  st64 u 167 0x1000e8b000e86
  st64 u 168 0x1000ea4000e8c
  st64 u 169 0x1000ea6000ea5
  st64 u 170 0x1000eb1000ea7
  st64 u 171 0x1000eb4000eb2
  st64 u 172 0x1000ebe000ebd
  st64 u 173 0x1000ec5000ec0
  st64 u 174 0x1000ec7000ec6
  st64 u 175 0x2000eda000ed0
  st64 u 176 0x1000ee0000edc
  st64 u 177 0x1000f01000f00
  st64 u 178 0x2000f34000f20
  st64 u 179 0x1000f48000f40
  st64 u 180 0x1000f6d000f49
  st64 u 181 0x1000f8d000f88
  st64 u 182 0x100102b001000
  st64 u 183 0x100104000103f
  st64 u 184 0x200104a001040
  st64 u 185 0x1001056001050
  st64 u 186 0x100105e00105a
  st64 u 187 0x1001062001061
  st64 u 188 0x1001067001065
  st64 u 189 0x100107100106e
  st64 u 190 0x1001082001075
  st64 u 191 0x100108f00108e
  st64 u 192 0x200109a001090
  st64 u 193 0x10010c60010a0
  st64 u 194 0x10010c80010c7
  st64 u 195 0x10010ce0010cd
  st64 u 196 0x10010fb0010d0
  st64 u 197 0x10012490010fc
  st64 u 198 0x100124e00124a
  st64 u 199 0x1001257001250
  st64 u 200 0x1001259001258
  st64 u 201 0x100125e00125a
  st64 u 202 0x1001289001260
  st64 u 203 0x100128e00128a
  st64 u 204 0x10012b1001290
  st64 u 205 0x10012b60012b2
  st64 u 206 0x10012bf0012b8
  st64 u 207 0x10012c10012c0
  st64 u 208 0x10012c60012c2
  st64 u 209 0x10012d70012c8
  st64 u 210 0x10013110012d8
  st64 u 211 0x1001316001312
  st64 u 212 0x100135b001318
  st64 u 213 0x200137d001369
  st64 u 214 0x1001390001380
  st64 u 215 0x10013f60013a0
  st64 u 216 0x10013fe0013f8
  st64 u 217 0x100166d001401
  st64 u 218 0x100168000166f
  st64 u 219 0x3001681001680
  st64 u 220 0x100169b001681
  st64 u 221 0x10016eb0016a0
  st64 u 222 0x20016f10016ee
  st64 u 223 0x10016f90016f1
  st64 u 224 0x1001712001700
  st64 u 225 0x100173200171f
  st64 u 226 0x1001752001740
  st64 u 227 0x100176d001760
  st64 u 228 0x100177100176e
  st64 u 229 0x10017b4001780
  st64 u 230 0x10017d80017d7
  st64 u 231 0x10017dd0017dc
  st64 u 232 0x20017ea0017e0
  st64 u 233 0x20017fa0017f0
  st64 u 234 0x200181a001810
  st64 u 235 0x1001879001820
  st64 u 236 0x1001885001880
  st64 u 237 0x10018a9001887
  st64 u 238 0x10018ab0018aa
  st64 u 239 0x10018f60018b0
  st64 u 240 0x100191f001900
  st64 u 241 0x2001950001946
  st64 u 242 0x100196e001950
  st64 u 243 0x1001975001970
  st64 u 244 0x10019ac001980
  st64 u 245 0x10019ca0019b0
  st64 u 246 0x20019db0019d0
  st64 u 247 0x1001a17001a00
  st64 u 248 0x1001a55001a20
  st64 u 249 0x2001a8a001a80
  st64 u 250 0x2001a9a001a90
  st64 u 251 0x1001aa8001aa7
  st64 u 252 0x1001b34001b05
  st64 u 253 0x1001b4d001b45
  st64 u 254 0x2001b5a001b50
  st64 u 255 0x1001ba1001b83
  st64 u 256 0x1001bb0001bae
  st64 u 257 0x2001bba001bb0
  st64 u 258 0x1001be6001bba
  st64 u 259 0x1001c24001c00
  st64 u 260 0x2001c4a001c40
  st64 u 261 0x1001c50001c4d
  st64 u 262 0x2001c5a001c50
  st64 u 263 0x1001c7e001c5a
  st64 u 264 0x1001c89001c80
  st64 u 265 0x1001cbb001c90
  st64 u 266 0x1001cc0001cbd
  st64 u 267 0x1001ced001ce9
  st64 u 268 0x1001cf4001cee
  st64 u 269 0x1001cf7001cf5
  st64 u 270 0x1001cfb001cfa
  st64 u 271 0x1001dc0001d00
  st64 u 272 0x1001f16001e00
  st64 u 273 0x1001f1e001f18
  st64 u 274 0x1001f46001f20
  st64 u 275 0x1001f4e001f48
  st64 u 276 0x1001f58001f50
  st64 u 277 0x1001f5a001f59
  st64 u 278 0x1001f5c001f5b
  st64 u 279 0x1001f5e001f5d
  st64 u 280 0x1001f7e001f5f
  st64 u 281 0x1001fb5001f80
  st64 u 282 0x1001fbd001fb6
  st64 u 283 0x1001fbf001fbe
  st64 u 284 0x1001fc5001fc2
  st64 u 285 0x1001fcd001fc6
  st64 u 286 0x1001fd4001fd0
  st64 u 287 0x1001fdc001fd6
  st64 u 288 0x1001fed001fe0
  st64 u 289 0x1001ff5001ff2
  st64 u 290 0x1001ffd001ff6
  st64 u 291 0x300200b002000
  st64 u 292 0x300202a002028
  st64 u 293 0x300203000202f
  st64 u 294 0x300206000205f
  st64 u 295 0x2002071002070
  st64 u 296 0x1002072002071
  st64 u 297 0x200207a002074
  st64 u 298 0x100208000207f
  st64 u 299 0x200208a002080
  st64 u 300 0x100209d002090
  st64 u 301 0x1002103002102
  st64 u 302 0x1002108002107
  st64 u 303 0x100211400210a
  st64 u 304 0x1002116002115
  st64 u 305 0x100211e002119
  st64 u 306 0x1002125002124
  st64 u 307 0x1002127002126
  st64 u 308 0x1002129002128
  st64 u 309 0x100212e00212a
  st64 u 310 0x100213a00212f
  st64 u 311 0x100214000213c
  st64 u 312 0x100214a002145
  st64 u 313 0x100214f00214e
  st64 u 314 0x2002183002150
  st64 u 315 0x1002185002183
  st64 u 316 0x200218a002185
  st64 u 317 0x200249c002460
  st64 u 318 0x20025000024ea
  st64 u 319 0x2002794002776
  st64 u 320 0x1002ce5002c00
  st64 u 321 0x1002cef002ceb
  st64 u 322 0x1002cf4002cf2
  st64 u 323 0x2002cfe002cfd
  st64 u 324 0x1002d26002d00
  st64 u 325 0x1002d28002d27
  st64 u 326 0x1002d2e002d2d
  st64 u 327 0x1002d68002d30
  st64 u 328 0x1002d70002d6f
  st64 u 329 0x1002d97002d80
  st64 u 330 0x1002da7002da0
  st64 u 331 0x1002daf002da8
  st64 u 332 0x1002db7002db0
  st64 u 333 0x1002dbf002db8
  st64 u 334 0x1002dc7002dc0
  st64 u 335 0x1002dcf002dc8
  st64 u 336 0x1002dd7002dd0
  st64 u 337 0x1002ddf002dd8
  st64 u 338 0x1002e30002e2f
  st64 u 339 0x3003001003000
  st64 u 340 0x1003007003005
  st64 u 341 0x2003008003007
  st64 u 342 0x200302a003021
  st64 u 343 0x1003036003031
  st64 u 344 0x200303b003038
  st64 u 345 0x100303d00303b
  st64 u 346 0x1003097003041
  st64 u 347 0x10030a000309d
  st64 u 348 0x10030fb0030a1
  st64 u 349 0x10031000030fc
  st64 u 350 0x1003130003105
  st64 u 351 0x100318f003131
  st64 u 352 0x2003196003192
  st64 u 353 0x10031c00031a0
  st64 u 354 0x10032000031f0
  st64 u 355 0x200322a003220
  st64 u 356 0x2003250003248
  st64 u 357 0x2003260003251
  st64 u 358 0x200328a003280
  st64 u 359 0x20032c00032b1
  st64 u 360 0x1004dc0003400
  st64 u 361 0x100a48d004e00
  st64 u 362 0x100a4fe00a4d0
  st64 u 363 0x100a60d00a500
  st64 u 364 0x100a62000a610
  st64 u 365 0x200a62a00a620
  st64 u 366 0x100a62c00a62a
  st64 u 367 0x100a66f00a640
  st64 u 368 0x100a69e00a67f
  st64 u 369 0x100a6e600a6a0
  st64 u 370 0x200a6f000a6e6
  st64 u 371 0x100a72000a717
  st64 u 372 0x100a78900a722
  st64 u 373 0x100a7cb00a78b
  st64 u 374 0x100a7d200a7d0
  st64 u 375 0x100a7d400a7d3
  st64 u 376 0x100a7da00a7d5
  st64 u 377 0x100a80200a7f2
  st64 u 378 0x100a80600a803
  st64 u 379 0x100a80b00a807
  st64 u 380 0x100a82300a80c
  st64 u 381 0x200a83600a830
  st64 u 382 0x100a87400a840
  st64 u 383 0x100a8b400a882
  st64 u 384 0x200a8da00a8d0
  st64 u 385 0x100a8f800a8f2
  st64 u 386 0x100a8fc00a8fb
  st64 u 387 0x100a8ff00a8fd
  st64 u 388 0x200a90a00a900
  st64 u 389 0x100a92600a90a
  st64 u 390 0x100a94700a930
  st64 u 391 0x100a97d00a960
  st64 u 392 0x100a9b300a984
  st64 u 393 0x100a9d000a9cf
  st64 u 394 0x200a9da00a9d0
  st64 u 395 0x100a9e500a9e0
  st64 u 396 0x100a9f000a9e6
  st64 u 397 0x200a9fa00a9f0
  st64 u 398 0x100a9ff00a9fa
  st64 u 399 0x100aa2900aa00
  st64 u 400 0x100aa4300aa40
  st64 u 401 0x100aa4c00aa44
  st64 u 402 0x200aa5a00aa50
  st64 u 403 0x100aa7700aa60
  st64 u 404 0x100aa7b00aa7a
  st64 u 405 0x100aab000aa7e
  st64 u 406 0x100aab200aab1
  st64 u 407 0x100aab700aab5
  st64 u 408 0x100aabe00aab9
  st64 u 409 0x100aac100aac0
  st64 u 410 0x100aac300aac2
  st64 u 411 0x100aade00aadb
  st64 u 412 0x100aaeb00aae0
  st64 u 413 0x100aaf500aaf2
  st64 u 414 0x100ab0700ab01
  st64 u 415 0x100ab0f00ab09
  st64 u 416 0x100ab1700ab11
  st64 u 417 0x100ab2700ab20
  st64 u 418 0x100ab2f00ab28
  st64 u 419 0x100ab5b00ab30
  st64 u 420 0x100ab6a00ab5c
  st64 u 421 0x100abe300ab70
  st64 u 422 0x200abfa00abf0
  st64 u 423 0x100d7a400ac00
  st64 u 424 0x100d7c700d7b0
  st64 u 425 0x100d7fc00d7cb
  st64 u 426 0x100fa6e00f900
  st64 u 427 0x100fada00fa70
  st64 u 428 0x100fb0700fb00
  st64 u 429 0x100fb1800fb13
  st64 u 430 0x100fb1e00fb1d
  st64 u 431 0x100fb2900fb1f
  st64 u 432 0x100fb3700fb2a
  st64 u 433 0x100fb3d00fb38
  st64 u 434 0x100fb3f00fb3e
  st64 u 435 0x100fb4200fb40
  st64 u 436 0x100fb4500fb43
  st64 u 437 0x100fbb200fb46
  st64 u 438 0x100fd3e00fbd3
  st64 u 439 0x100fd9000fd50
  st64 u 440 0x100fdc800fd92
  st64 u 441 0x100fdfc00fdf0
  st64 u 442 0x100fe7500fe70
  st64 u 443 0x100fefd00fe76
  st64 u 444 0x200ff1a00ff10
  st64 u 445 0x100ff3b00ff21
  st64 u 446 0x100ff5b00ff41
  st64 u 447 0x100ffbf00ff66
  st64 u 448 0x100ffc800ffc2
  st64 u 449 0x100ffd000ffca
  st64 u 450 0x100ffd800ffd2
  st64 u 451 0x100ffdd00ffda
  st64 u 452 0x101000c010000
  st64 u 453 0x101002701000d
  st64 u 454 0x101003b010028
  st64 u 455 0x101003e01003c
  st64 u 456 0x101004e01003f
  st64 u 457 0x101005e010050
  st64 u 458 0x10100fb010080
  st64 u 459 0x2010134010107
  st64 u 460 0x2010179010140
  st64 u 461 0x201018c01018a
  st64 u 462 0x101029d010280
  st64 u 463 0x10102d10102a0
  st64 u 464 0x20102fc0102e1
  st64 u 465 0x1010320010300
  st64 u 466 0x2010324010320
  st64 u 467 0x101034101032d
  st64 u 468 0x2010342010341
  st64 u 469 0x101034a010342
  st64 u 470 0x201034b01034a
  st64 u 471 0x1010376010350
  st64 u 472 0x101039e010380
  st64 u 473 0x10103c40103a0
  st64 u 474 0x10103d00103c8
  st64 u 475 0x20103d60103d1
  st64 u 476 0x101049e010400
  st64 u 477 0x20104aa0104a0
  st64 u 478 0x10104d40104b0
  st64 u 479 0x10104fc0104d8
  st64 u 480 0x1010528010500
  st64 u 481 0x1010564010530
  st64 u 482 0x101057b010570
  st64 u 483 0x101058b01057c
  st64 u 484 0x101059301058c
  st64 u 485 0x1010596010594
  st64 u 486 0x10105a2010597
  st64 u 487 0x10105b20105a3
  st64 u 488 0x10105ba0105b3
  st64 u 489 0x10105bd0105bb
  st64 u 490 0x1010737010600
  st64 u 491 0x1010756010740
  st64 u 492 0x1010768010760
  st64 u 493 0x1010786010780
  st64 u 494 0x10107b1010787
  st64 u 495 0x10107bb0107b2
  st64 u 496 0x1010806010800
  st64 u 497 0x1010809010808
  st64 u 498 0x101083601080a
  st64 u 499 0x1010839010837
  st64 u 500 0x101083d01083c
  st64 u 501 0x101085601083f
  st64 u 502 0x2010860010858
  st64 u 503 0x1010877010860
  st64 u 504 0x2010880010879
  st64 u 505 0x101089f010880
  st64 u 506 0x20108b00108a7
  st64 u 507 0x10108f30108e0
  st64 u 508 0x10108f60108f4
  st64 u 509 0x20109000108fb
  st64 u 510 0x1010916010900
  st64 u 511 0x201091c010916
  st64 u 512 0x101093a010920
  st64 u 513 0x10109b8010980
  st64 u 514 0x20109be0109bc
  st64 u 515 0x10109c00109be
  st64 u 516 0x20109d00109c0
  st64 u 517 0x2010a000109d2
  st64 u 518 0x1010a01010a00
  st64 u 519 0x1010a14010a10
  st64 u 520 0x1010a18010a15
  st64 u 521 0x1010a36010a19
  st64 u 522 0x2010a49010a40
  st64 u 523 0x1010a7d010a60
  st64 u 524 0x2010a7f010a7d
  st64 u 525 0x1010a9d010a80
  st64 u 526 0x2010aa0010a9d
  st64 u 527 0x1010ac8010ac0
  st64 u 528 0x1010ae5010ac9
  st64 u 529 0x2010af0010aeb
  st64 u 530 0x1010b36010b00
  st64 u 531 0x1010b56010b40
  st64 u 532 0x2010b60010b58
  st64 u 533 0x1010b73010b60
  st64 u 534 0x2010b80010b78
  st64 u 535 0x1010b92010b80
  st64 u 536 0x2010bb0010ba9
  st64 u 537 0x1010c49010c00
  st64 u 538 0x1010cb3010c80
  st64 u 539 0x1010cf3010cc0
  st64 u 540 0x2010d00010cfa
  st64 u 541 0x1010d24010d00
  st64 u 542 0x2010d3a010d30
  st64 u 543 0x2010e7f010e60
  st64 u 544 0x1010eaa010e80
  st64 u 545 0x1010eb2010eb0
  st64 u 546 0x1010f1d010f00
  st64 u 547 0x2010f27010f1d
  st64 u 548 0x1010f28010f27
  st64 u 549 0x1010f46010f30
  st64 u 550 0x2010f55010f51
  st64 u 551 0x1010f82010f70
  st64 u 552 0x1010fc5010fb0
  st64 u 553 0x2010fcc010fc5
  st64 u 554 0x1010ff7010fe0
  st64 u 555 0x1011038011003
  st64 u 556 0x2011070011052
  st64 u 557 0x1011073011071
  st64 u 558 0x1011076011075
  st64 u 559 0x10110b0011083
  st64 u 560 0x10110e90110d0
  st64 u 561 0x20110fa0110f0
  st64 u 562 0x1011127011103
  st64 u 563 0x2011140011136
  st64 u 564 0x1011145011144
  st64 u 565 0x1011148011147
  st64 u 566 0x1011173011150
  st64 u 567 0x1011177011176
  st64 u 568 0x10111b3011183
  st64 u 569 0x10111c50111c1
  st64 u 570 0x20111da0111d0
  st64 u 571 0x10111db0111da
  st64 u 572 0x10111dd0111dc
  st64 u 573 0x20111f50111e1
  st64 u 574 0x1011212011200
  st64 u 575 0x101122c011213
  st64 u 576 0x101124101123f
  st64 u 577 0x1011287011280
  st64 u 578 0x1011289011288
  st64 u 579 0x101128e01128a
  st64 u 580 0x101129e01128f
  st64 u 581 0x10112a901129f
  st64 u 582 0x10112df0112b0
  st64 u 583 0x20112fa0112f0
  st64 u 584 0x101130d011305
  st64 u 585 0x101131101130f
  st64 u 586 0x1011329011313
  st64 u 587 0x101133101132a
  st64 u 588 0x1011334011332
  st64 u 589 0x101133a011335
  st64 u 590 0x101133e01133d
  st64 u 591 0x1011351011350
  st64 u 592 0x101136201135d
  st64 u 593 0x1011435011400
  st64 u 594 0x101144b011447
  st64 u 595 0x201145a011450
  st64 u 596 0x101146201145f
  st64 u 597 0x10114b0011480
  st64 u 598 0x10114c60114c4
  st64 u 599 0x10114c80114c7
  st64 u 600 0x20114da0114d0
  st64 u 601 0x10115af011580
  st64 u 602 0x10115dc0115d8
  st64 u 603 0x1011630011600
  st64 u 604 0x1011645011644
  st64 u 605 0x201165a011650
  st64 u 606 0x10116ab011680
  st64 u 607 0x10116b90116b8
  st64 u 608 0x20116ca0116c0
  st64 u 609 0x101171b011700
  st64 u 610 0x201173c011730
  st64 u 611 0x1011747011740
  st64 u 612 0x101182c011800
  st64 u 613 0x10118e00118a0
  st64 u 614 0x20118f30118e0
  st64 u 615 0x10119070118ff
  st64 u 616 0x101190a011909
  st64 u 617 0x101191401190c
  st64 u 618 0x1011917011915
  st64 u 619 0x1011930011918
  st64 u 620 0x101194001193f
  st64 u 621 0x1011942011941
  st64 u 622 0x201195a011950
  st64 u 623 0x10119a80119a0
  st64 u 624 0x10119d10119aa
  st64 u 625 0x10119e20119e1
  st64 u 626 0x10119e40119e3
  st64 u 627 0x1011a01011a00
  st64 u 628 0x1011a33011a0b
  st64 u 629 0x1011a3b011a3a
  st64 u 630 0x1011a51011a50
  st64 u 631 0x1011a8a011a5c
  st64 u 632 0x1011a9e011a9d
  st64 u 633 0x1011af9011ab0
  st64 u 634 0x1011c09011c00
  st64 u 635 0x1011c2f011c0a
  st64 u 636 0x1011c41011c40
  st64 u 637 0x2011c6d011c50
  st64 u 638 0x1011c90011c72
  st64 u 639 0x1011d07011d00
  st64 u 640 0x1011d0a011d08
  st64 u 641 0x1011d31011d0b
  st64 u 642 0x1011d47011d46
  st64 u 643 0x2011d5a011d50
  st64 u 644 0x1011d66011d60
  st64 u 645 0x1011d69011d67
  st64 u 646 0x1011d8a011d6a
  st64 u 647 0x1011d99011d98
  st64 u 648 0x2011daa011da0
  st64 u 649 0x1011ef3011ee0
  st64 u 650 0x1011f03011f02
  st64 u 651 0x1011f11011f04
  st64 u 652 0x1011f34011f12
  st64 u 653 0x2011f5a011f50
  st64 u 654 0x1011fb1011fb0
  st64 u 655 0x2011fd5011fc0
  st64 u 656 0x101239a012000
  st64 u 657 0x201246f012400
  st64 u 658 0x1012544012480
  st64 u 659 0x1012ff1012f90
  st64 u 660 0x1013430013000
  st64 u 661 0x1013447013441
  st64 u 662 0x1014647014400
  st64 u 663 0x1016a39016800
  st64 u 664 0x1016a5f016a40
  st64 u 665 0x2016a6a016a60
  st64 u 666 0x1016abf016a70
  st64 u 667 0x2016aca016ac0
  st64 u 668 0x1016aee016ad0
  st64 u 669 0x1016b30016b00
  st64 u 670 0x1016b44016b40
  st64 u 671 0x2016b5a016b50
  st64 u 672 0x2016b62016b5b
  st64 u 673 0x1016b78016b63
  st64 u 674 0x1016b90016b7d
  st64 u 675 0x1016e80016e40
  st64 u 676 0x2016e97016e80
  st64 u 677 0x1016f4b016f00
  st64 u 678 0x1016f51016f50
  st64 u 679 0x1016fa0016f93
  st64 u 680 0x1016fe2016fe0
  st64 u 681 0x1016fe4016fe3
  st64 u 682 0x10187f8017000
  st64 u 683 0x1018cd6018800
  st64 u 684 0x1018d09018d00
  st64 u 685 0x101aff401aff0
  st64 u 686 0x101affc01aff5
  st64 u 687 0x101afff01affd
  st64 u 688 0x101b12301b000
  st64 u 689 0x101b13301b132
  st64 u 690 0x101b15301b150
  st64 u 691 0x101b15601b155
  st64 u 692 0x101b16801b164
  st64 u 693 0x101b2fc01b170
  st64 u 694 0x101bc6b01bc00
  st64 u 695 0x101bc7d01bc70
  st64 u 696 0x101bc8901bc80
  st64 u 697 0x101bc9a01bc90
  st64 u 698 0x201d2d401d2c0
  st64 u 699 0x201d2f401d2e0
  st64 u 700 0x201d37901d360
  st64 u 701 0x101d45501d400
  st64 u 702 0x101d49d01d456
  st64 u 703 0x101d4a001d49e
  st64 u 704 0x101d4a301d4a2
  st64 u 705 0x101d4a701d4a5
  st64 u 706 0x101d4ad01d4a9
  st64 u 707 0x101d4ba01d4ae
  st64 u 708 0x101d4bc01d4bb
  st64 u 709 0x101d4c401d4bd
  st64 u 710 0x101d50601d4c5
  st64 u 711 0x101d50b01d507
  st64 u 712 0x101d51501d50d
  st64 u 713 0x101d51d01d516
  st64 u 714 0x101d53a01d51e
  st64 u 715 0x101d53f01d53b
  st64 u 716 0x101d54501d540
  st64 u 717 0x101d54701d546
  st64 u 718 0x101d55101d54a
  st64 u 719 0x101d6a601d552
  st64 u 720 0x101d6c101d6a8
  st64 u 721 0x101d6db01d6c2
  st64 u 722 0x101d6fb01d6dc
  st64 u 723 0x101d71501d6fc
  st64 u 724 0x101d73501d716
  st64 u 725 0x101d74f01d736
  st64 u 726 0x101d76f01d750
  st64 u 727 0x101d78901d770
  st64 u 728 0x101d7a901d78a
  st64 u 729 0x101d7c301d7aa
  st64 u 730 0x101d7cc01d7c4
  st64 u 731 0x201d80001d7ce
  st64 u 732 0x101df1f01df00
  st64 u 733 0x101df2b01df25
  st64 u 734 0x101e06e01e030
  st64 u 735 0x101e12d01e100
  st64 u 736 0x101e13e01e137
  st64 u 737 0x201e14a01e140
  st64 u 738 0x101e14f01e14e
  st64 u 739 0x101e2ae01e290
  st64 u 740 0x101e2ec01e2c0
  st64 u 741 0x201e2fa01e2f0
  st64 u 742 0x101e4ec01e4d0
  st64 u 743 0x201e4fa01e4f0
  st64 u 744 0x101e7e701e7e0
  st64 u 745 0x101e7ec01e7e8
  st64 u 746 0x101e7ef01e7ed
  st64 u 747 0x101e7ff01e7f0
  st64 u 748 0x101e8c501e800
  st64 u 749 0x201e8d001e8c7
  st64 u 750 0x101e94401e900
  st64 u 751 0x101e94c01e94b
  st64 u 752 0x201e95a01e950
  st64 u 753 0x201ecac01ec71
  st64 u 754 0x201ecb001ecad
  st64 u 755 0x201ecb501ecb1
  st64 u 756 0x201ed2e01ed01
  st64 u 757 0x201ed3e01ed2f
  st64 u 758 0x101ee0401ee00
  st64 u 759 0x101ee2001ee05
  st64 u 760 0x101ee2301ee21
  st64 u 761 0x101ee2501ee24
  st64 u 762 0x101ee2801ee27
  st64 u 763 0x101ee3301ee29
  st64 u 764 0x101ee3801ee34
  st64 u 765 0x101ee3a01ee39
  st64 u 766 0x101ee3c01ee3b
  st64 u 767 0x101ee4301ee42
  st64 u 768 0x101ee4801ee47
  st64 u 769 0x101ee4a01ee49
  st64 u 770 0x101ee4c01ee4b
  st64 u 771 0x101ee5001ee4d
  st64 u 772 0x101ee5301ee51
  st64 u 773 0x101ee5501ee54
  st64 u 774 0x101ee5801ee57
  st64 u 775 0x101ee5a01ee59
  st64 u 776 0x101ee5c01ee5b
  st64 u 777 0x101ee5e01ee5d
  st64 u 778 0x101ee6001ee5f
  st64 u 779 0x101ee6301ee61
  st64 u 780 0x101ee6501ee64
  st64 u 781 0x101ee6b01ee67
  st64 u 782 0x101ee7301ee6c
  st64 u 783 0x101ee7801ee74
  st64 u 784 0x101ee7d01ee79
  st64 u 785 0x101ee7f01ee7e
  st64 u 786 0x101ee8a01ee80
  st64 u 787 0x101ee9c01ee8b
  st64 u 788 0x101eea401eea1
  st64 u 789 0x101eeaa01eea5
  st64 u 790 0x101eebc01eeab
  st64 u 791 0x201f10d01f100
  st64 u 792 0x201fbfa01fbf0
  st64 u 793 0x102a6e0020000
  st64 u 794 0x102b73a02a700
  st64 u 795 0x102b81e02b740
  st64 u 796 0x102cea202b820
  st64 u 797 0x102ebe102ceb0
  st64 u 798 0x102ee5e02ebf0
  st64 u 799 0x102fa1e02f800
  st64 u 800 0x103134b030000
  st64 u 801 0x10323b0031350
endfn
