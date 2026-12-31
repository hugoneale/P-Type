; ---------------------------------------------------------------- tokens
fn tstart i:i64 -> i64
  t = static TOK
  j = mul i 2
  r = ld32 t j
  ret r
endfn

fn tlen i:i64 -> i64
  t = static TOK
  j = mul i 2
  j = add j 1
  r = ld32 t j
  ret r
endfn

; the bytes of SRC[a .. a+n) packed little-endian into one integer (n <= 8), else -1
fn pack a:i64 n:i64 -> i64
  s = static SRC
  r = -1
  if ule n 8
    r = 0
    for j 0 n
      p = add a j
      c = ld8 s p
      h = mul j 8
      c = shl c h
      r = or r c
    end
  end
  ret r
endfn

fn tv i:i64 -> i64
  a = call tstart i
  n = call tlen i
  r = call pack a n
  ret r
endfn

fn issep c:i64 -> i64
  r = 0
  if eq c 32
    r = 1
  end
  if eq c 9
    r = 1
  end
  if eq c 44
    r = 1
  end
  if eq c 13
    r = 1
  end
  if eq c 10
    r = 1
  end
  if eq c 59
    r = 1
  end
  ret r
endfn

; split the next line into tokens; 0 at end of input
fn nextline -> i64 !os
  s = static SRC
  t = static TOK
  n = call vget VSRCLEN
  p = call vget VPOS
  if uge p n
    ret 0
  end
  ln = call vget VLINE
  ln = add ln 1
  call vset VLINE ln
  nt = 0
  cmt = 0
  loop
    if uge p n
      break
    end
    c = ld8 s p
    if eq c 10
      p = add p 1
      break
    end
    if eq c 59
      cmt = 1
    end
    q = call issep c
    if ne cmt 0
      q = 1
    end
    if eq q 0
      ts = p
      while ult p n
        c = ld8 s p
        q = call issep c
        if ne q 0
          break
        end
        p = add p 1
      end
      if uge nt 30
        call die 2
      end
      j = mul nt 2
      st32 t j ts
      j = add j 1
      tl = sub p ts
      st32 t j tl
      nt = add nt 1
    else
      p = add p 1
    end
  end
  call vset VNTOK nt
  call vset VPOS p
  ret 1
endfn

fn same a:i64 n:i64 b:i64 m:i64 -> i64
  r = 0
  if eq n m
    s = static SRC
    r = 1
    for j 0 n
      p = add a j
      q = add b j
      x = ld8 s p
      y = ld8 s q
      if ne x y
        r = 0
        break
      end
    end
  end
  ret r
endfn

; position of ':' inside token i, or -1
fn colon i:i64 -> i64
  s = static SRC
  a = call tstart i
  n = call tlen i
  r = -1
  for j 0 n
    p = add a j
    c = ld8 s p
    if eq c 58
      if lt r 0
        r = j
      end
    end
  end
  ret r
endfn

fn isnum i:i64 -> i64
  s = static SRC
  a = call tstart i
  n = call tlen i
  c = ld8 s a
  r = 0
  if eq c 45
    if ugt n 1
      a = add a 1
      c = ld8 s a
    end
  end
  if uge c 48
    if ule c 57
      r = 1
    end
  end
  ret r
endfn

fn num i:i64 -> i64 !os
  s = static SRC
  a = call tstart i
  n = call tlen i
  e = add a n
  fl = call fl_is a e
  if ne fl 0
    r = call fl_num a e
    ret r
  end
  neg = 0
  c = ld8 s a
  if eq c 45
    neg = 1
    a = add a 1
  end
  hx = 0
  p1 = add a 1
  if ult p1 e
    c = ld8 s a
    c2 = ld8 s p1
    if eq c 48
      if eq c2 120
        hx = 1
        a = add a 2
      end
    end
  end
  base = 10
  if ne hx 0
    base = 16
  end
  v = 0
  while ult a e
    c = ld8 s a
    d = 99
    if uge c 48
      if ule c 57
        d = sub c 48
      end
    end
    if ne hx 0
      if uge c 97
        if ule c 102
          d = sub c 87
        end
      end
      if uge c 65
        if ule c 70
          d = sub c 55
        end
      end
    end
    if uge d base
      call die 3
    end
    v = mul v base
    v = add v d
    a = add a 1
  end
  if ne neg 0
    v = sub 0 v
  end
  ret v
endfn

