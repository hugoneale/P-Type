; ---- statements. LWT holds the words of the line, split at blanks
fn lw_ws i:i64 -> i64
  t = static LWT
  ret t.u32[i * 2]
endfn

fn lw_wl i:i64 -> i64
  t = static LWT
  ret t.u32[i * 2 + 1]
endfn

fn lw_wv i:i64 -> i64
  ret lw_pack(lw_ws(i), lw_wl(i))
endfn

fn lw_words a:i64 e:i64 !os
  t = static LWT
  n = 0
  p = a
  loop
    while lw_space(lw_at(p, e)) != 0
      p += 1
    end
    if p u>= e break
    q = p
    while q u< e
      if lw_space(lw_raw(q)) != 0 break
      q += 1
    end
    if n u>= 1000
      die(101)
    end
    t.u32[n * 2] = p
    t.u32[n * 2 + 1] = q - p
    n += 1
    p = q
  end
  vset(VLWN, n)
endfn

; 1 when RAW[a .. e) has something only the compact form writes: one of + * / % & | ^ ~ ( ) [ ] < > !, a - that follows a name,
; a number or a bracket, or a - with a blank behind it
fn lw_opch a:i64 e:i64 -> i64
  p = a
  while p u< e
    c = lw_raw(p)
    ; a float literal is looked past: the sign of its exponent is no operation
    if lw_digit(c) != 0
      b = 32
      if p u> a
        b = lw_raw(p - 1)
      end
      if lw_namec(b) == 0
        if lw_word(b) == 0
          k = lw_fltlen(p, e)
          if k != 0
            p += k - 1
            c = 48
          end
        end
      end
    end
    if c == 45
      if p u> a
        b = lw_raw(p - 1)
        if lw_word(b) != 0
          ret 1
        end
        if b == 41
          ret 1
        end
        if b == 93
          ret 1
        end
      end
      if lw_space(lw_at(p + 1, e)) != 0
        ret 1
      end
    else
      if lw_opc(c, 1) != 0
        ret 1
      end
    end
    p += 1
  end
  ret 0
endfn

; one of + * / % & | ^ ~ ( ) [ ], and with wide set also < > !
fn lw_opc c:i64 wide:i64 -> i64
  if c == 45
    ret 0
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
  if wide != 0
    if (c | 2) == 62
      ret 1
    end
    if c == 33
      ret 1
    end
  end
  ret 0
endfn

; the word of a comparison the core form knows (eq ne lt le gt ge ult ule ugt uge): 1
fn lw_iscc v:i64 -> i64
  r = 0
  if v == 0x7165
    r = 1
  end
  if v == 0x656e
    r = 1
  end
  if v == 0x746c
    r = 1
  end
  if v == 0x656c
    r = 1
  end
  if v == 0x7467
    r = 1
  end
  if v == 0x6567
    r = 1
  end
  if v == 0x746c75
    r = 1
  end
  if v == 0x656c75
    r = 1
  end
  if v == 0x746775
    r = 1
  end
  if v == 0x656775
    r = 1
  end
  ret r
endfn

; for a token that is == != < <= > >= u< u<= u> u>=: the core word, and with inv set the word of the opposite; else 0
fn lw_cmp v:i64 inv:i64 -> i64
  r = 0
  if v == 0x3d3d
    r = 0x7165
    if inv != 0
      r = 0x656e
    end
  end
  if v == 0x3d21
    r = 0x656e
    if inv != 0
      r = 0x7165
    end
  end
  if v == 0x3c
    r = 0x746c
    if inv != 0
      r = 0x6567
    end
  end
  if v == 0x3d3c
    r = 0x656c
    if inv != 0
      r = 0x7467
    end
  end
  if v == 0x3e
    r = 0x7467
    if inv != 0
      r = 0x656c
    end
  end
  if v == 0x3d3e
    r = 0x6567
    if inv != 0
      r = 0x746c
    end
  end
  if v == 0x3c75
    r = 0x746c75
    if inv != 0
      r = 0x656775
    end
  end
  if v == 0x3d3c75
    r = 0x656c75
    if inv != 0
      r = 0x746775
    end
  end
  if v == 0x3e75
    r = 0x746775
    if inv != 0
      r = 0x656c75
    end
  end
  if v == 0x3d3e75
    r = 0x656775
    if inv != 0
      r = 0x746c75
    end
  end
  ret r
endfn

; a test `A cmp B` in RAW[a .. e): the lines that work A and B out, then the line `HEAD cc a b`, where head is a short word
; with a blank behind it. inv: the opposite comparison (for `while`)
fn lw_cond a:i64 e:i64 head:i64 inv:i64 !os
  lw_lex(a, e)
  lo = vget(VLTI)
  hi = vget(VLTE)
  at = -1
  depth = 0
  for j lo hi
    v = lw_tv(j)
    if v == 40
      depth += 1
    end
    if v == 91
      depth += 1
    end
    if v == 41
      depth -= 1
    end
    if v == 93
      depth -= 1
    end
    if at < 0
      if depth == 0
        if lw_cmp(v, 0) != 0
          at = j
        end
      end
    end
  end
  if at < 0
    die(104)
  end
  vset(VLTI, lo)
  vset(VLTE, at)
  x = lw_val(lw_expr(1), 0)
  if lw_peek() >= 0
    die(105)
  end
  vset(VLTI, at + 1)
  vset(VLTE, hi)
  y = lw_val(lw_expr(1), 0)
  if lw_peek() >= 0
    die(105)
  end
  s = vget(VLSP)
  lw_sw(head)
  lw_sw(lw_cmp(lw_tv(at), inv))
  lw_sc(32)
  lw_snode(x)
  lw_sc(32)
  lw_snode(y)
  lw_oline(lw_mk(0, s))
endfn

; `if`, `while`, `assert`, `dassert`, `expect` with a compact test in the words from 1 up to (not with) word hi. 0: it is a core line
fn lw_test hi:i64 -> i64 !os
  k = lw_wv(0)
  head = 0
  if k == 0x6669
    head = 0x206669
  end
  if k == 0x656c696877
    head = 0x206669
  end
  if k == 0x747265737361
    head = 0x20747265737361
  end
  if k == 0x74726573736164
    head = 0x2074726573736164
  end
  if k == 0x746365707865
    head = 0x20746365707865
  end
  if head == 0
    ret 0
  end
  if hi u< 2
    ret 0
  end
  if lw_iscc(lw_wv(1)) != 0
    ret 0
  end
  a = lw_ws(0) + lw_wl(0)
  e = lw_ws(hi - 1) + lw_wl(hi - 1)
  lw_treset()
  if k == 0x656c696877
    lw_oword(0x706f6f6c)
    lw_cond(a, e, head, 1)
    lw_oword(0x6b61657262)
    lw_oword(0x646e65)
    ret 1
  end
  lw_cond(a, e, head, 0)
  ret 1
endfn

; `for i A B [STEP]` where a bound is an expression: each is worked out once into a name of its own
fn lw_for n:i64 -> i64 !os
  if lw_wv(0) != 0x726f66
    ret 0
  end
  if n u< 4
    ret 0
  end
  if n u> 5
    ret 0
  end
  any = 0
  for j 2 n
    if lw_opch(lw_ws(j), lw_ws(j) + lw_wl(j)) != 0
      any = 1
    end
  end
  if any == 0
    ret 0
  end
  for j 2 n
    if lw_opch(lw_ws(j), lw_ws(j) + lw_wl(j)) != 0
      lw_treset()
      lw_lex(lw_ws(j), lw_ws(j) + lw_wl(j))
      s = vget(VLSP)
      lw_fname(j - 2)
      d = lw_mk(0, s)
      x = lw_val(lw_expr(1), d)
    end
  end
  s = vget(VLSP)
  lw_sw(0x20726f66)
  lw_sraw(lw_ws(1), lw_wl(1))
  for j 2 n
    lw_sc(32)
    if lw_opch(lw_ws(j), lw_ws(j) + lw_wl(j)) != 0
      lw_fname(j - 2)
    else
      lw_sraw(lw_ws(j), lw_wl(j))
    end
  end
  lw_oline(lw_mk(0, s))
  ret 1
endfn

; _fLINE_J: the name of bound j of the `for` on this line
fn lw_fname j:i64 !os
  lw_sw(0x665f)
  lw_sn(vget(VLLN))
  lw_sc(95)
  lw_sn(j)
endfn

; `ret EXPR` and `return EXPR`
fn lw_ret n:i64 e:i64 -> i64 !os
  k = lw_wv(0)
  isret = 0
  if k == 0x746572
    isret = 1
  end
  if k == 0x6e7275746572
    isret = 2
  end
  if isret == 0
    ret 0
  end
  if n u< 2
    ret 0
  end
  a = lw_ws(1)
  if isret == 1
    if n == 2
      if lw_opch(a, e) == 0
        ret 0
      end
    end
  end
  lw_treset()
  lw_lex(a, e)
  x = lw_expr(1)
  if lw_peek() >= 0
    die(105)
  end
  if (x >> 56) != 0
    s = vget(VLSP)
    lw_sw(0x203d20725f)
    lw_snode(x)
    lw_oline(lw_mk(0, s))
    s = vget(VLSP)
    lw_sw(0x725f20746572)
    lw_oline(lw_mk(0, s))
    ret 1
  end
  s = vget(VLSP)
  lw_sw(0x20746572)
  lw_snode(x)
  lw_oline(lw_mk(0, s))
  ret 1
endfn

; the length of an assignment sign at p (= += -= *= /= %= &= |= ^= <<= >>=), or 0
fn lw_asg p:i64 e:i64 -> i64
  c = lw_at(p, e)
  c1 = lw_at(p + 1, e)
  if c == 61
    ret 1
  end
  if c1 == 61
    if lw_binch(c) != 0
      ret 2
    end
  end
  if (c | 2) == 62
    if c1 == c
      if lw_at(p + 2, e) == 61
        ret 3
      end
    end
  end
  ret 0
endfn

; 1 when the first word of RAW[a .. e) is one that begins a core line of its own kind (x = static NAME, x = call f a, ...)
fn lw_corehead a:i64 e:i64 -> i64
  q = a
  while q u< e
    if lw_space(lw_raw(q)) != 0 break
    q += 1
  end
  v = lw_pack(a, q - a)
  r = 0
  if v == 0x7972657571
    r = 1
  end
  if v == 0x636974617473
    r = 1
  end
  if v == 0x6563696c73
    r = 1
  end
  if v == 0x6c6c6163
    r = 1
  end
  if v == 0x6f696d6d
    r = 1
  end
  if v == 0x6472
    r = 1
  end
  if v == 0x797274
    r = 1
  end
  if v == 0x6665726e66
    r = 1
  end
  if v == 0x6e77617073
    r = 1
  end
  if v == 0x6e696f6a
    r = 1
  end
  if v == 0x6c6c616369
    r = 1
  end
  if v == 0x6c6c6163737973
    r = 1
  end
  ret r
endfn

; the digits of a width text: `16s` is 16 for a store
fn lw_wdig w:i64 -> i64
  if (w & 0xff0000) == 0x730000
    ret w & 0xffff
  end
  if (w & 0xff00) == 0x7300
    ret w & 0xff
  end
  ret w
endfn

; NAME = EXPR, NAME op= EXPR, NAME[I] = EXPR, NAME[I] op= EXPR in RAW[a .. e)
fn lw_assign a:i64 e:i64 -> i64 !os
  t = static LT
  if lw_alpha(lw_raw(a)) == 0
    ret 0
  end
  ne = a
  while lw_namec(lw_at(ne, e)) != 0
    ne += 1
  end
  p = ne
  while lw_space(lw_at(p, e)) != 0
    p += 1
  end
  is = -1
  ie = -1
  op = 0
  ol = 0
  if lw_at(p, e) == 91
    ; the index ends at the last ] that has an assignment sign behind it
    q = e
    while q u> p + 1
      q -= 1
      if lw_raw(q) == 93
        r = q + 1
        while lw_space(lw_at(r, e)) != 0
          r += 1
        end
        if lw_asg(r, e) != 0
          is = p + 1
          ie = q
          op = r
          ol = lw_asg(r, e)
          q = p
        end
      end
    end
  end
  if is < 0
    op = p
    ol = lw_asg(p, e)
  end
  if ol == 0
    ret 0
  end
  rs = op + ol
  while lw_space(lw_at(rs, e)) != 0
    rs += 1
  end
  plain = 0
  if ol == 1
    if is < 0
      plain = 1
    end
  end
  if plain != 0
    if rs u>= e
      ret 0
    end
    if lw_raw(rs) == 34
      ret 0
    end
    if lw_opch(rs, e) == 0
      ret 0
    end
    if lw_corehead(rs, e) != 0
      narrow = 0
      for j rs e
        if lw_opc(lw_raw(j), 0) != 0
          narrow = 1
        end
      end
      if narrow == 0
        ret 0
      end
    end
  end
  lw_treset()
  s = vget(VLSP)
  lw_sraw(a, ne - a)
  name = lw_mk(0, s)
  ; the operation of `op=`, as the token before the =
  b = 0
  if ol u> 1
    k = vget(VLNT)
    t.u32[k * 2] = op
    t.u32[k * 2 + 1] = ol - 1
    b = lw_bin(k)
  end
  if is >= 0
    w = lw_index(a, ne - a)
    lw_lex(is, ie)
    ix = lw_val(lw_expr(1), 0)
    cur = 0
    if ol u> 1
      ; the value read gets a temporary of its own before the index's is given up
      cur = lw_tmp()
      s = vget(VLSP)
      lw_sw(0x646c)
      lw_sw(lw_wdig(w & 0xffffffff))
      lw_sc(32)
      lw_sraw(a, w >> 32)
      lw_sc(32)
      lw_snode(ix)
      cur = lw_emit(cur, lw_mk(1, s))
      ; the index is needed again by the store: its temporary is not free yet
      s = vget(VLSP)
      lw_sw(0x2078)
      lw_snode(ix)
      vset(VLFREE, vget(VLFREE) & ~lw_tops(lw_mk(1, s)))
    end
    lw_lex(rs, e)
    x = lw_expr(1)
    if lw_peek() >= 0
      die(105)
    end
    v = lw_val(x, 0)
    if ol u> 1
      s = vget(VLSP)
      lw_sw(b & 0xffffffff)
      lw_snode(cur)
      lw_sc(32)
      lw_snode(v)
      v = lw_emit(0, lw_mk(1, s))
    end
    s = vget(VLSP)
    lw_sw(0x7473)
    lw_sw(lw_wdig(w & 0xffffffff))
    lw_sc(32)
    lw_sraw(a, w >> 32)
    lw_sc(32)
    lw_snode(ix)
    lw_sc(32)
    lw_snode(v)
    lw_oline(lw_mk(0, s))
    ret 1
  end
  lw_lex(rs, e)
  x = lw_expr(1)
  if lw_peek() >= 0
    die(105)
  end
  if ol u> 1
    v = lw_val(x, 0)
    s = vget(VLSP)
    lw_sw(b & 0xffffffff)
    lw_snode(name)
    lw_sc(32)
    lw_snode(v)
    x = lw_mk(1, s)
  end
  v = lw_val(x, name)
  ret 1
endfn

; NAME(ARGS) alone on a line
fn lw_callst a:i64 e:i64 -> i64 !os
  if lw_alpha(lw_raw(a)) == 0
    ret 0
  end
  if lw_raw(e - 1) != 41
    ret 0
  end
  p = a
  while lw_namec(lw_at(p, e)) != 0
    p += 1
  end
  while lw_space(lw_at(p, e)) != 0
    p += 1
  end
  if lw_at(p, e) != 40
    ret 0
  end
  k = lw_wv(0)
  r = 1
  if k == 0x6e66
    r = 0
  end
  if k == 0x676973
    r = 0
  end
  if k == 0x74726f706d69
    r = 0
  end
  if k == 0x7365747962
    r = 0
  end
  if k == 0x656c626174
    r = 0
  end
  if k == 0x796173
    r = 0
  end
  if k == 0x746e697270
    r = 0
  end
  if r == 0
    ret 0
  end
  lw_treset()
  lw_lex(a, e)
  x = lw_atom()
  if lw_peek() >= 0
    die(105)
  end
  lw_oline(x)
  ret 1
endfn

; `fn NAME a b:buf32 -> i64`: a parameter with no type is an i64; buf16, buf32, buf64 is a buf that NAME[i] reads at that width
fn lw_fn n:i64 -> i64 !os
  b = static LBW
  vset(VLNBW, 0)
  change = 0
  stop = n
  for j 2 n
    if j u< stop
      v = lw_wv(j)
      if v == 0x3e2d
        stop = j
      end
      mark = 0
      if v == 0x727369
        mark = 1
      end
      if v == 0x727365
        mark = 1
      end
      if v == 0x3e2d
        mark = 1
      end
      if lw_raw(lw_ws(j)) != 33
        if mark == 0
          colon = -1
          for i 0 lw_wl(j)
            if colon < 0
              if lw_raw(lw_ws(j) + i) == 58
                colon = i
              end
            end
          end
          if colon < 0
            change = 1
          else
            ty = lw_pack(lw_ws(j) + colon + 1, lw_wl(j) - colon - 1)
            w = 0
            if ty == 0x3631667562
              w = 0x3631
            end
            if ty == 0x3233667562
              w = 0x3233
            end
            if ty == 0x3436667562
              w = 0x3436
            end
            if w != 0
              change = 1
              k = vget(VLNBW)
              if k u< 20
                b.u32[k * 3] = lw_ws(j)
                b.u32[k * 3 + 1] = colon
                b.u32[k * 3 + 2] = w
                vset(VLNBW, k + 1)
              end
            end
          end
        end
      end
    end
  end
  if change == 0
    ret 0
  end
  s = vget(VLSP)
  for j 0 n
    if j != 0
      lw_sc(32)
    end
    done = 0
    if j u>= 2
      if j u< stop
        v = lw_wv(j)
        mark = 0
        if v == 0x727369
          mark = 1
        end
        if v == 0x727365
          mark = 1
        end
        if lw_raw(lw_ws(j)) == 33
          mark = 1
        end
        if mark == 0
          colon = -1
          for i 0 lw_wl(j)
            if colon < 0
              if lw_raw(lw_ws(j) + i) == 58
                colon = i
              end
            end
          end
          if colon < 0
            lw_sraw(lw_ws(j), lw_wl(j))
            lw_sw(0x3436693a)
            done = 1
          else
            ty = lw_pack(lw_ws(j) + colon + 1, lw_wl(j) - colon - 1)
            if (ty & 0xffffff) == 0x667562
              if lw_wl(j) - colon - 1 == 5
                lw_sraw(lw_ws(j), colon)
                lw_sw(0x6675623a)
                done = 1
              end
            end
          end
        end
      end
    end
    if done == 0
      lw_sraw(lw_ws(j), lw_wl(j))
    end
  end
  lw_oline(lw_mk(0, s))
  ret 1
endfn

; one line, RAW[a .. e) without blanks around it or a comment: 1 when its core lines were written
fn lw_line a:i64 e:i64 -> i64 !os
  vset(VLSP, 0)
  vset(VLNT, 0)
  vset(VLAP, 0)
  lw_words(a, e)
  n = vget(VLWN)
  k = lw_wv(0)
  if k == 0x6e66
    ret lw_fn(n)
  end
  ; if COND break, if COND cont
  if k == 0x6669
    if n u>= 3
      last = lw_wv(n - 1)
      tail = 0
      if last == 0x6b61657262
        tail = 1
      end
      if last == 0x746e6f63
        tail = 1
      end
      if tail != 0
        if lw_test(n - 1) == 0
          s = vget(VLSP)
          lw_sraw(a, lw_ws(n - 2) + lw_wl(n - 2) - a)
          lw_oline(lw_mk(0, s))
        end
        lw_oword(last)
        lw_oword(0x646e65)
        ret 1
      end
    end
  end
  if lw_test(n) != 0
    ret 1
  end
  if lw_for(n) != 0
    ret 1
  end
  if lw_ret(n, e) != 0
    ret 1
  end
  if lw_assign(a, e) != 0
    ret 1
  end
  ret lw_callst(a, e)
endfn

; RAW to SRC, line by line
fn lowerall !os
  r = static RAW
  s = static SRC
  ; readall leaves the input in SRC, as it always did (NeOS has a readall of its own): it moves to RAW, and SRC is written anew
  n = vget(VSRCLEN)
  vset(VRAWLEN, n)
  i = 0
  while i * 8 < n
    r.u64[i] = s.u64[i]
    i += 1
  end
  vset(VTXW, n + 1)
  p = 0
  ln = 0
  vset(VSRCLEN, 0)
  while p u< n
    ln += 1
    vset(VLLN, ln)
    vset(VLINE, ln)
    e = p
    while e u< n
      if lw_raw(e) == 10 break
      e += 1
    end
    nx = e + 1
    tx = tx_line(p, e)
    if tx != 0
      p = tx
      e = vget(VTXW)
    end
    se = p
    while se u< e
      if lw_raw(se) == 59 break
      se += 1
    end
    sa = p
    while lw_space(lw_at(sa, se)) != 0
      sa += 1
    end
    while se u> sa
      if lw_space(lw_raw(se - 1)) == 0 break
      se -= 1
    end
    h = 0
    if sa u< se
      h = lw_line(sa, se)
    end
    if h == 0
      lw_copy(p, e)
    end
    if tx != 0
      vset(VTXW, tx)
    end
    p = nx
  end
  tx_statics()
  vset(VLOW, 1)
  vset(VLINE, 0)
endfn

