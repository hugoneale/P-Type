; ---- tokens of a compact expression: LT holds start and length of each
fn lw_tstart i:i64 -> i64
  t = static LT
  ret t.u32[i * 2]
endfn

fn lw_tlen i:i64 -> i64
  t = static LT
  ret t.u32[i * 2 + 1]
endfn

fn lw_tv i:i64 -> i64
  ret lw_pack(lw_tstart(i), lw_tlen(i))
endfn

; the length of the float literal that begins at the digit p (0.5  1e-3  2.5e+10f  1.0f32  3f32); 0 when it is a whole number
fn lw_fltlen p:i64 e:i64 -> i64
  q = p
  while lw_digit(lw_at(q, e)) != 0
    q += 1
  end
  isf = 0
  if lw_at(q, e) == 46
    isf = 1
    q += 1
    while lw_digit(lw_at(q, e)) != 0
      q += 1
    end
  end
  if (lw_at(q, e) | 32) == 101
    r = q + 1
    c = lw_at(r, e)
    if c == 43
      r += 1
    end
    if c == 45
      r += 1
    end
    if lw_digit(lw_at(r, e)) != 0
      isf = 1
      q = r
      while lw_digit(lw_at(q, e)) != 0
        q += 1
      end
    end
  end
  is32 = 0
  if lw_at(q, e) == 102
    if lw_at(q + 1, e) == 51
      if lw_at(q + 2, e) == 50
        is32 = 1
      end
    end
    if is32 != 0
      ret q + 3 - p
    end
    if isf != 0
      ret q + 1 - p
    end
  end
  if isf != 0
    ret q - p
  end
  ret 0
endfn

; the length of the token that begins at p (before e); 0 when nothing can begin there
fn lw_toklen p:i64 e:i64 -> i64
  c = lw_raw(p)
  c1 = lw_at(p + 1, e)
  c2 = lw_at(p + 2, e)
  q = p
  if c == 48
    if c1 == 120
      if lw_hex(c2) != 0
        q = p + 2
        while lw_hex(lw_at(q, e)) != 0
          q += 1
        end
        ret q - p
      end
    end
  end
  if lw_digit(c) != 0
    k = lw_fltlen(p, e)
    if k != 0
      ret k
    end
    while lw_digit(lw_at(q, e)) != 0
      q += 1
    end
    ret q - p
  end
  ; u< u<= u> u>=
  if c == 117
    if (c1 | 2) == 62
      if c2 == 61
        ret 3
      end
      ret 2
    end
  end
  ; <<= >>= << >>
  if (c | 2) == 62
    if c1 == c
      if c2 == 61
        ret 3
      end
      ret 2
    end
  end
  ; an operation with = behind it, and == != <= >=
  if c1 == 61
    if lw_binch(c) != 0
      ret 2
    end
    if c == 61
      ret 2
    end
    if c == 33
      ret 2
    end
    if (c | 2) == 62
      ret 2
    end
  end
  if lw_alpha(c) != 0
    while lw_namec(lw_at(q, e)) != 0
      q += 1
    end
    ret q - p
  end
  if lw_binch(c) != 0
    ret 1
  end
  if c == 126
    ret 1
  end
  if c == 40
    ret 1
  end
  if c == 41
    ret 1
  end
  if c == 91
    ret 1
  end
  if c == 93
    ret 1
  end
  if c == 44
    ret 1
  end
  if (c | 2) == 62
    ret 1
  end
  if c == 61
    ret 1
  end
  ret 0
endfn

; one of - + * / % & | ^
fn lw_binch c:i64 -> i64
  if c == 45
    ret 1
  end
  if c == 43
    ret 1
  end
  if c == 42
    ret 1
  end
  if c == 47
    ret 1
  end
  if c == 37
    ret 1
  end
  if c == 38
    ret 1
  end
  if c == 124
    ret 1
  end
  if c == 94
    ret 1
  end
  ret 0
endfn

; RAW[a .. e) as tokens after the ones there are; the parser is set to read exactly these
fn lw_lex a:i64 e:i64 !os
  t = static LT
  n = vget(VLNT)
  vset(VLTI, n)
  p = a
  loop
    while lw_space(lw_at(p, e)) != 0
      p += 1
    end
    if p u>= e break
    k = lw_toklen(p, e)
    if k == 0
      die(100)
    end
    if n u>= 2040
      die(101)
    end
    t.u32[n * 2] = p
    t.u32[n * 2 + 1] = k
    n += 1
    p += k
  end
  vset(VLNT, n)
  vset(VLTE, n)
endfn

; the next token, or -1
fn lw_peek -> i64
  i = vget(VLTI)
  if i u>= vget(VLTE)
    ret -1
  end
  ret i
endfn

fn lw_take -> i64 !os
  i = lw_peek()
  if i < 0
    die(103)
  end
  vset(VLTI, i + 1)
  ret i
endfn

; the next token must be the one-letter token c
fn lw_want c:i64 !os
  i = lw_take()
  if lw_tv(i) != c
    die(103)
  end
endfn

; 1 when token i is the one or two letter token w; -1 never matches
fn lw_tis i:i64 w:i64 -> i64
  if i < 0
    ret 0
  end
  if lw_tv(i) == w
    ret 1
  end
  ret 0
endfn

; the text of token i into the arena
fn lw_stok i:i64 !os
  lw_sraw(lw_tstart(i), lw_tlen(i))
endfn

; for a token that is one of | ^ & << >> + - * / %: its strength << 32 | the word of its operation with a space behind; else 0
fn lw_bin i:i64 -> i64
  v = lw_tv(i)
  if v == 124
    ret 0x100000000 | 0x20726f
  end
  if v == 94
    ret 0x200000000 | 0x20726f78
  end
  if v == 38
    ret 0x300000000 | 0x20646e61
  end
  if v == 0x3c3c
    ret 0x400000000 | 0x206c6873
  end
  if v == 0x3e3e
    ret 0x400000000 | 0x20726873
  end
  if v == 43
    ret 0x500000000 | 0x20646461
  end
  if v == 45
    ret 0x500000000 | 0x20627573
  end
  if v == 42
    ret 0x600000000 | 0x206c756d
  end
  if v == 47
    ret 0x600000000 | 0x20766964
  end
  if v == 37
    ret 0x600000000 | 0x206d6572
  end
  ret 0
endfn

; 2 for a name that is an operation of two operands when it is written as a call, 1 for one of one operand, else 0
fn lw_func v:i64 -> i64
  r = 0
  if v == 0x646461
    r = 2
  end
  if v == 0x627573
    r = 2
  end
  if v == 0x6c756d
    r = 2
  end
  if v == 0x646e61
    r = 2
  end
  if v == 0x726f
    r = 2
  end
  if v == 0x726f78
    r = 2
  end
  if v == 0x6c6873
    r = 2
  end
  if v == 0x726873
    r = 2
  end
  if v == 0x726173
    r = 2
  end
  if v == 0x766964
    r = 2
  end
  if v == 0x6d6572
    r = 2
  end
  if v == 0x76696475
    r = 2
  end
  if v == 0x6d657275
    r = 2
  end
  if v == 0x6c746f72
    r = 2
  end
  if v == 0x72746f72
    r = 2
  end
  if v == 0x32336c746f72
    r = 2
  end
  if v == 0x323372746f72
    r = 2
  end
  if v == 0x64646166
    r = 2
  end
  if v == 0x62757366
    r = 2
  end
  if v == 0x6c756d66
    r = 2
  end
  if v == 0x76696466
    r = 2
  end
  if v == 0x716566
    r = 2
  end
  if v == 0x746c66
    r = 2
  end
  if v == 0x656c66
    r = 2
  end
  if v == 0x646461323366
    r = 2
  end
  if v == 0x627573323366
    r = 2
  end
  if v == 0x6c756d323366
    r = 2
  end
  if v == 0x766964323366
    r = 2
  end
  if v == 0x6e696d
    r = 2
  end
  if v == 0x78616d
    r = 2
  end
  if v == 0x6e696d75
    r = 2
  end
  if v == 0x78616d75
    r = 2
  end
  if v == 0x32336c6873
    r = 2
  end
  if v == 0x3233726873
    r = 2
  end
  if v == 0x3233726173
    r = 2
  end
  if v == 0x637273
    r = 2
  end
  if v == 0x32337061777362
    r = 1
  end
  if v == 0x34367061777362
    r = 1
  end
  if v == 0x746e63706f70
    r = 1
  end
  if v == 0x7472717366
    r = 1
  end
  if v == 0x666f7469
    r = 1
  end
  if v == 0x696f7466
    r = 1
  end
  if v == 0x74727173323366
    r = 1
  end
  if v == 0x3233666f7466
    r = 1
  end
  if v == 0x666f74323366
    r = 1
  end
  if v == 0x736261
    r = 1
  end
  if v == 0x6e656c
    r = 1
  end
  if v == 0x3875
    r = 1
  end
  if v == 0x363175
    r = 1
  end
  if v == 0x323375
    r = 1
  end
  if v == 0x3869
    r = 1
  end
  if v == 0x363169
    r = 1
  end
  if v == 0x323369
    r = 1
  end
  if v == 0x656d6974
    r = 1
  end
  if v == 0x666e6f63
    r = 1
  end
  if v == 0x697065
    r = 1
  end
  if v == 0x776172
    r = 1
  end
  if v == 0x646e696b637273
    r = 1
  end
  if v == 0x666572637273
    r = 1
  end
  ret r
endfn

; the width a name ends in (`.u32`), as the text that follows `ld` or `st`; 0 for none. v: the letters after the last dot, packed
fn lw_width v:i64 -> i64
  r = 0
  if v == 0x3875
    r = 0x38
  end
  if v == 0x363175
    r = 0x3631
  end
  if v == 0x323375
    r = 0x3233
  end
  if v == 0x343675
    r = 0x3436
  end
  if v == 0x343669
    r = 0x3436
  end
  if v == 0x3869
    r = 0x7338
  end
  if v == 0x363169
    r = 0x733631
  end
  if v == 0x323369
    r = 0x733233
  end
  ret r
endfn

; the buf and the width of `name[`, where the name is RAW[a .. a+n): returns (length of the buf's name) << 32 | width text
fn lw_index a:i64 n:i64 -> i64
  b = static LBW
  d = -1
  for j 0 n
    if lw_raw(a + j) == 46
      d = j
    end
  end
  if d >= 0
    w = lw_width(lw_pack(a + d + 1, n - d - 1))
    if w != 0
      ret (d << 32) | w
    end
  end
  ; a parameter declared buf16, buf32 or buf64 reads at that width
  k = vget(VLNBW)
  w = 0x38
  for j 0 k
    if b.u32[j * 3 + 1] == n
      same = 1
      o = b.u32[j * 3]
      for i 0 n
        if lw_raw(o + i) != lw_raw(a + i)
          same = 0
        end
      end
      if same != 0
        w = b.u32[j * 3 + 2]
      end
    end
  end
  ret (n << 32) | w
endfn

