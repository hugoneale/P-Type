; ---------------------------------------------------------------- texts and characters
; "abc" and 'a' are taken out of a line before anything else looks at it, so no later step meets a blank, a comma or a ; inside them.
; A character becomes its number. A text becomes the buf _qN, set on a line before from the static _TN, which starts with these
; bytes; the same text is the same static everywhere. TXL: where each text begins and ends in RAW, quotes included.
; The line without its texts is written behind the input in RAW (from VTXW on).
; The core form of such a static is `static NAME hex 616263`.

fn tx_put c !os
  r = static RAW
  p = vget(VTXW)
  if p u>= 16777215
    die(80)
  end
  r[p] = c
  vset(VTXW, p + 1)
endfn

fn tx_num n !os
  if n u>= 10
    tx_num(udiv(n, 10))
  end
  tx_put(48 + urem(n, 10))
endfn

; the byte a text means at p; what follows it goes to VTXP
fn tx_byte p e -> i64 !os
  c = lw_at(p, e)
  if c != 92
    vset(VTXP, p + 1)
    ret c
  end
  c = lw_at(p + 1, e)
  vset(VTXP, p + 2)
  if c == 'n'
    ret 10
  end
  if c == 't'
    ret 9
  end
  if c == 'r'
    ret 13
  end
  if c == '0'
    ret 0
  end
  if c == 92
    ret c
  end
  if c == 34
    ret c
  end
  if c == 39
    ret c
  end
  if c != 'x'
    die(109)
  end
  if lw_hex(lw_at(p + 2, e)) == 0
    die(109)
  end
  if lw_hex(lw_at(p + 3, e)) == 0
    die(109)
  end
  vset(VTXP, p + 4)
  ret tx_nib(lw_at(p + 2, e)) * 16 + tx_nib(lw_at(p + 3, e))
endfn

fn tx_nib c -> i64
  if c <= '9'
    ret c - '0'
  end
  ret (c | 32) - 'a' + 10
endfn

; where the text or character that begins at p ends (behind its closing quote)
fn tx_end p e -> i64 !os
  q = lw_raw(p)
  i = p + 1
  while i < e
    c = lw_raw(i)
    if c == q
      if i == p + 1
        die(109)
      end
      ret i + 1
    end
    if c == 92
      i += 1
    end
    i += 1
  end
  die(109)
  ret 0
endfn

; a digit pair for every byte of the text RAW[p .. e), quotes included, by way of the function's caller: mode 0 to the scratch line,
; mode 1 to SRC
fn tx_hex p e mode !os
  i = p + 1
  while i < e - 1
    b = tx_byte(i, e)
    i = vget(VTXP)
    j = 4
    while j >= 0
      d = (b >> j) & 15
      if d > 9
        d += 39
      end
      if mode == 0
        tx_put(48 + d)
      else
        lw_oc(48 + d)
      end
      j -= 4
    end
  end
endfn

; the number of the text RAW[p .. e)
fn tx_find p e -> i64 !os
  l = static TXL
  k = vget(VNTX)
  j = 0
  while j < k
    a = l.u64[j * 3]
    if l.u64[j * 3 + 1] - a == e - p
      i = 0
      while i < e - p
        if lw_raw(a + i) != lw_raw(p + i) break
        i += 1
      end
      if i == e - p
        ret j
      end
    end
    j += 1
  end
  if k >= 5000
    die(30)
  end
  l.u64[k * 3] = p
  l.u64[k * 3 + 1] = e
  l.u64[k * 3 + 2] = vget(VLLN)
  vset(VNTX, k + 1)
  ret k
endfn

; the word at token place p of RAW is the packed word w (n letters), with a blank behind it
fn tx_word p e w n -> i64
  if lw_space(lw_at(p + n, e)) == 0
    ret 0
  end
  if lw_pack(p, n) == w
    ret 1
  end
  ret 0
endfn

; the line RAW[a .. e): without a text 0. Else its texts are taken out, the line is written to the scratch, the lines that set the _qN
; go to SRC, and the scratch's start is the result (its end is VTXW)
fn tx_line a e -> i64 !os
  r = static RAW
  i = a
  while i < e
    c = r[i]
    if c == ';'
      ret 0
    end
    if c == 34 break
    if c == 39 break
    i += 1
  end
  if i >= e
    ret 0
  end
  w0 = vget(VTXW)
  while lw_space(r[a]) != 0
    a += 1
  end
  own = tx_word(a, e, K_STATIC, 6)
  i = a
  while i < e
    c = r[i]
    if c == ';' break
    if c == 39
      z = tx_end(i, e)
      b = tx_byte(i + 1, e)
      if vget(VTXP) != z - 1
        die(109)
      end
      tx_num(b)
      i = z
    else
    if c == 34
      z = tx_end(i, e)
      if own != 0
        tx_put('h')
        tx_put('e')
        tx_put('x')
        tx_put(' ')
        tx_hex(i, z, 0)
      else
        k = tx_find(i, z)
        tx_put('_')
        tx_put('q')
        tx_num(k)
        tx_set(k)
      end
      i = z
    else
      tx_put(c)
      i += 1
    end
    end
  end
  ret w0
endfn

; the line `_qK = static _TK`
fn tx_set k !os
  vset(VLSP, 0)
  tx_name('q', k)
  tx_src(0x203d20, 3)
  tx_src(K_STATIC, 6)
  lw_oc(' ')
  tx_name('T', k)
  lw_onl()
endfn

fn tx_src w n !os
  i = 0
  while i < n
    lw_oc((w >> (i * 8)) & 255)
    i += 1
  end
endfn

fn tx_name c k !os
  lw_oc('_')
  lw_oc(c)
  tx_dec(k)
endfn

fn tx_dec n !os
  if n u>= 10
    tx_dec(udiv(n, 10))
  end
  lw_oc(48 + urem(n, 10))
endfn

; behind the last line of the program: the statics that hold the texts
fn tx_statics !os
  l = static TXL
  k = vget(VNTX)
  j = 0
  while j < k
    vset(VLLN, l.u64[j * 3 + 2])
    vset(VLINE, l.u64[j * 3 + 2])
    tx_src(K_STATIC, 6)
    lw_oc(' ')
    tx_name('T', j)
    tx_src(0x20786568 << 8 | 32, 5)
    tx_hex(l.u64[j * 3], l.u64[j * 3 + 1], 1)
    lw_onl()
    j += 1
  end
endfn

; ---- statics with contents. They lie behind all others, in one piece, eight bytes aligned; their bytes follow the code, and the start of
; the program copies them over. TXI: for each its row in STA and where its digits begin and end in SRC

; `static NAME hex 6162`: the size in bytes, noted as entry of TXI. It gets its address in tx_place
fn tx_static k -> i64 !os
  l = static TXI
  n = tlen(3)
  if n & 1 != 0
    die(109)
  end
  j = vget(VNTXI)
  l.u64[j * 2] = k
  l.u64[j * 2 + 1] = tstart(3) | (n << 32)
  vset(VNTXI, j + 1)
  ret n >> 1
endfn

fn tx_place
  l = static TXI
  s = static STA
  k = vget(VNTXI)
  ad = vget(VDATA)
  vset(VTXA, ad)
  j = 0
  while j < k
    i = l.u64[j * 2]
    s.u64[i * 4 + 2] = ad
    ad = (ad + s.u64[i * 4 + 3] + 7) & -8
    j += 1
  end
  vset(VTXN, ad - vget(VTXA))
  vset(VDATA, (ad + 15) & -16)
endfn

; in the start of the program: cld ; lea rsi, the bytes ; mov rdi, the statics ; mov ecx, length ; rep movsb
fn tx_start
  if vget(VNTXI) == 0
    ret
  end
  e1(252)
  e3(72, 141, 53)
  vset(VTXH, here())
  e4(0)
  e3(72, 191, vget(VTXA))
  eb(7, vget(VTXA) >> 8)
  e1(185)
  e4(vget(VTXN))
  e3(243, 164, 144)
endfn

; the bytes, behind the code
fn tx_bytes
  l = static TXI
  s = static SRC
  k = vget(VNTXI)
  if k == 0
    ret
  end
  patch(vget(VTXH), here())
  j = 0
  while j < k
    x = l.u64[j * 2 + 1]
    p = x & 0xffffffff
    e = p + (x >> 32)
    n = 0
    while p < e
      e1(tx_nib(s[p]) * 16 + tx_nib(s[p + 1]))
      p += 2
      n += 1
    end
    while n & 7 != 0
      e1(0)
      n += 1
    end
    j += 1
  end
endfn

