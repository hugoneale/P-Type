; ---------------------------------------------------------------- floating point
; A float is its bit pattern in an i64, as in the reference, so whole-number operations and float operations mix freely on one
; value. A literal becomes its bits here with whole numbers only (FBN is one long number, 32 bits to a cell, lowest first),
; rounded to the nearest and to even on a tie. The operations go through xmm0 and xmm1 and give one NaN, the same on every machine.

; 1 when the token SRC[a .. e) is a float literal: a decimal number with a point, an exponent or the mark f or f32
fn fl_is a e -> i64
  s = static SRC
  if a < e
    if s[a] == 45
      a += 1
    end
  end
  if a + 1 < e
    if s[a] == 48
      if s[a + 1] == 120
        ret 0
      end
    end
  end
  r = 0
  while a < e
    c = s[a] | 32
    if c == 46
      r = 1
    end
    if c == 101
      r = 1
    end
    if c == 102
      r = 1
    end
    a += 1
  end
  ret r
endfn

; FBN (n cells) times m plus c; gives the new n
fn fb_mul n m c -> i64 !os
  b = static FBN
  i = 0
  while i < n
    x = b.u64[i] * m + c
    b.u64[i] = x & 0xffffffff
    c = x >> 32
    i += 1
  end
  if c != 0
    if n u>= 1000
      die(106)
    end
    b.u64[n] = c
    n += 1
  end
  ret n
endfn

; FBN divided by m; gives the remainder
fn fb_div n m -> i64
  b = static FBN
  r = 0
  i = n
  while i > 0
    i -= 1
    x = (r << 32) | b.u64[i]
    b.u64[i] = udiv(x, m)
    r = urem(x, m)
  end
  ret r
endfn

; FBN times 2^k; gives the new n
fn fb_shl n k -> i64 !os
  b = static FBN
  n = fb_mul(n, 1 << (k & 31), 0)
  q = k >> 5
  if n + q u>= 1000
    die(106)
  end
  i = n
  while i > 0
    i -= 1
    b.u64[i + q] = b.u64[i]
  end
  i = 0
  while i < q
    b.u64[i] = 0
    i += 1
  end
  ret n + q
endfn

; bit i of FBN; 0 outside it
fn fb_bit n i -> i64
  b = static FBN
  if i < 0
    ret 0
  end
  if (i >> 5) >= n
    ret 0
  end
  ret (b.u64[i >> 5] >> (i & 31)) & 1
endfn

; the bits of an f64 as the bits of the nearest f32
fn fl_to32 x -> i64
  sg = (x >> 63) << 31
  ex = (x >> 52) & 2047
  if ex == 0
    ret sg
  end
  if ex == 2047
    ret sg | 0x7f800000
  end
  ex -= 1023
  if ex > 127
    ret sg | 0x7f800000
  end
  m = (x & 0xfffffffffffff) | (1 << 52)
  lsb = ex - 23
  if lsb < -149
    lsb = -149
  end
  sh = lsb - (ex - 52)
  if sh > 60
    ret sg
  end
  r = m >> sh
  half = (m >> (sh - 1)) & 1
  rest = m & ((1 << (sh - 1)) - 1)
  if half != 0
    if rest != 0
      r += 1
    else
      r += r & 1
    end
  end
  if ex >= -126
    r = ((ex + 127) << 23) + (r - (1 << 23))
  end
  ret sg | r
endfn

; the bits of the float literal SRC[a .. e)
fn fl_num a e -> i64 !os
  s = static SRC
  neg = 0
  if s[a] == 45
    neg = 1
    a += 1
  end
  is32 = 0
  if e - a > 3
    if s[e - 3] == 102
      if s[e - 2] == 51
        if s[e - 1] == 50
          is32 = 1
          e -= 3
        end
      end
    end
  end
  if is32 == 0
    if s[e - 1] == 102
      e -= 1
    end
  end
  ; the digits, as one whole number, and where the point was
  n = 0
  nd = 0
  e10 = 0
  pt = 0
  while a < e
    c = s[a]
    if c == 46
      if pt != 0
        die(106)
      end
      pt = 1
    else
      d = c - 48
      if d u> 9
        break
      end
      if nd u>= 800
        die(106)
      end
      n = fb_mul(n, 10, d)
      nd += 1
      e10 -= pt
    end
    a += 1
  end
  hasx = 0
  if a < e
    if (s[a] | 32) != 101
      die(106)
    end
    a += 1
    xs = 0
    if a < e
      if s[a] == 45
        xs = 1
        a += 1
      else
        if s[a] == 43
          a += 1
        end
      end
    end
    if a u>= e
      die(106)
    end
    x = 0
    while a < e
      d = s[a] - 48
      if d u> 9
        die(106)
      end
      if x < 100000
        x = x * 10 + d
      end
      a += 1
    end
    hasx = 1
    if xs != 0
      x = 0 - x
    end
    e10 += x
  end
  if is32 == 0
    if pt + hasx == 0
      die(106)
    end
  end
  r = 0
  if n != 0
    if e10 > 400
      r = 0x7ff0000000000000
    else
      if e10 + nd > -400
        r = fl_round(n, e10)
      end
    end
  end
  r = r | (neg << 63)
  if is32 != 0
    r = fl_to32(r)
  end
  ret r
endfn

; FBN (n cells, not zero) times 10^e10 as the bits of the nearest f64
fn fl_round n e10 -> i64 !os
  b = static FBN
  ; the value is FBN * 2^-k, and st says something was lost below it
  k = 0
  st = 0
  i = 0
  if e10 > 0
    while i < e10
      n = fb_mul(n, 10, 0)
      i += 1
    end
  else
    m = 0 - e10
    k = 64 + 4 * m
    n = fb_shl(n, k)
    while i < m
      if fb_div(n, 10) != 0
        st = 1
      end
      i += 1
    end
  end
  while b.u64[n - 1] == 0
    n -= 1
  end
  nb = (n - 1) * 32
  x = b.u64[n - 1]
  while x != 0
    nb += 1
    x = x >> 1
  end
  ; ex is the power of two of the top bit; 53 bits are kept, fewer below the smallest ordinary number
  ex = nb - 1 - k
  if ex > 1023
    ret 0x7ff0000000000000
  end
  lsb = ex - 52
  if lsb < -1074
    lsb = -1074
  end
  lo = lsb + k
  r = 0
  j = 53
  while j > 0
    j -= 1
    r = r * 2 + fb_bit(n, lo + j)
  end
  if fb_bit(n, lo - 1) != 0
    i = 0
    while i < lo - 1
      st = st | fb_bit(n, i)
      i += 1
    end
    if st != 0
      r += 1
    else
      r += r & 1
    end
  end
  if ex >= -1022
    r = ((ex + 1023) << 52) + (r - (1 << 52))
  end
  ret r
endfn

; n bytes of w into the code, lowest first
fn eb n w
  i = 0
  while i < n
    e1(w >> (i * 8))
    i += 1
  end
endfn

; xmm0 is an f64: any NaN becomes the one NaN, then its bits go to rax
fn fl_out64
  eb(8, 0xb8480f7bc02e0f66)
  e8(0x7ff8000000000000)
  eb(5, 0xc06e0f4866)
  eb(5, 0xc07e0f4866)
endfn

; the same for an f32 in xmm0; the top half of rax is cleared
fn fl_out32
  eb(8, 0x0000b8097bc02e0f)
  eb(6, 0xc06e0f667fc0)
  eb(4, 0xc07e0f66)
endfn

; a float operation on rax and rcx, result in rax; 0 when v is none
fn fbinop v -> i64
  op = 0
  if v == K_FADD
    op = 88
  end
  if v == K_FSUB
    op = 92
  end
  if v == K_FMUL
    op = 89
  end
  if v == K_FDIV
    op = 94
  end
  if op != 0
    eb(5, 0xc06e0f4866)
    eb(5, 0xc96e0f4866)
    e3(242, 15, op)
    e1(193)
    fl_out64()
    ret 1
  end
  if v == K_F32ADD
    op = 88
  end
  if v == K_F32SUB
    op = 92
  end
  if v == K_F32MUL
    op = 89
  end
  if v == K_F32DIV
    op = 94
  end
  if op != 0
    eb(4, 0xc06e0f66)
    eb(4, 0xc96e0f66)
    e3(243, 15, op)
    e1(193)
    fl_out32()
    ret 1
  end
  if v == K_FEQ
    ; equal and not unordered
    eb(5, 0xc06e0f4866)
    eb(5, 0xc96e0f4866)
    eb(4, 0xc12e0f66)
    eb(8, 0xc0940f00000000b8)
    eb(8, 0xc19b0f00000000b9)
    eb(2, 0xc821)
    ret 1
  end
  if v == K_FLT
    op = 151
  end
  if v == K_FLE
    op = 147
  end
  if op != 0
    ; b above a, or above or equal: false when either is a NaN
    eb(5, 0xc06e0f4866)
    eb(5, 0xc96e0f4866)
    eb(4, 0xc82e0f66)
    eb(5, 0xb8)
    e3(15, op, 192)
    ret 1
  end
  ret 0
endfn

; a float operation on rax, result in rax; 0 when v is none
fn funop v -> i64
  if v == K_ITOF
    eb(5, 0xc02a0f48f2)
    eb(5, 0xc07e0f4866)
    ret 1
  end
  if v == K_FTOI
    ; a NaN traps, and so does a number too large: the processor answers the lowest i64 for both
    eb(5, 0xc06e0f4866)
    eb(4, 0xc02e0f66)
    skipud(139)
    eb(5, 0xc02c0f48f2)
    eb(2, 0xb948)
    e8(1 << 63)
    e3(72, 57, 200)
    skipud(133)
    ret 1
  end
  if v == K_FSQRT
    eb(5, 0xc06e0f4866)
    eb(4, 0xc0510ff2)
    fl_out64()
    ret 1
  end
  if v == K_F32SQRT
    eb(4, 0xc06e0f66)
    eb(4, 0xc0510ff3)
    fl_out32()
    ret 1
  end
  if v == K_FTOF32
    eb(5, 0xc06e0f4866)
    eb(4, 0xc05a0ff2)
    fl_out32()
    ret 1
  end
  if v == K_F32TOF
    eb(4, 0xc06e0f66)
    eb(4, 0xc05a0ff3)
    fl_out64()
    ret 1
  end
  ret 0
endfn

