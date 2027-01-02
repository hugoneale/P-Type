; ---------------------------------------------------------------- tables
fn findcon i:i64 -> i64
  c = static CON
  a = call tstart i
  n = call tlen i
  k = call vget VNCON
  r = -1
  for j 0 k
    b = mul j 3
    o = ld64 c b
    b = add b 1
    m = ld64 c b
    q = call same a n o m
    if ne q 0
      r = j
    end
  end
  ret r
endfn

; value of a number or constant token
fn cval i:i64 -> i64 !os
  r = 0
  q = call isnum i
  if ne q 0
    r = call num i
  else
    j = call findcon i
    if lt j 0
      call noname i 4
    end
    c = static CON
    b = mul j 3
    b = add b 2
    r = ld64 c b
  end
  ret r
endfn

fn findfn a:i64 n:i64 -> i64
  f = static FNT
  k = call vget VNFN
  r = -1
  for j 0 k
    b = mul j 12
    o = ld64 f b
    b = add b 1
    m = ld64 f b
    q = call same a n o m
    if ne q 0
      r = j
    end
  end
  ret r
endfn

fn fget j:i64 f_:i64 -> i64
  f = static FNT
  b = mul j 12
  b = add b f_
  r = ld64 f b
  ret r
endfn

fn fset j:i64 f_:i64 x:i64
  f = static FNT
  b = mul j 12
  b = add b f_
  st64 f b x
endfn

; the next line read is the first of function fi's body
fn gobody fi:i64
  x = call fget fi 11
  ln = shr x 32
  call vset VLINE ln
  x = and x 0xffffffff
  call vset VPOS x
endfn

fn findsta i:i64 -> i64
  c = static STA
  a = call tstart i
  n = call tlen i
  k = call vget VNSTA
  r = -1
  for j 0 k
    b = mul j 4
    o = ld64 c b
    b = add b 1
    m = ld64 c b
    q = call same a n o m
    if ne q 0
      r = j
    end
  end
  ret r
endfn

; capability name (packed) -> its bit
fn capbit pv:i64 -> i64 !os
  if lt pv 0
    call die 5
  end
  c = static CAP
  k = call vget VNCAP
  r = -1
  for j 0 k
    x = ld64 c j
    if eq x pv
      r = j
    end
  end
  if lt r 0
    if uge k 63
      call die 5
    end
    st64 c k pv
    r = k
    k = add k 1
    call vset VNCAP k
  end
  r = shl 1 r
  ret r
endfn

; ---------------------------------------------------------------- locals: [name off, name len, slot, type]
; the names nl .. VNLOC - 1 end here with their block. They are remembered, so that a later use can be told why it fails.
; Not inside a function compiled in place: its names are not the ones the caller wrote.
fn bury nl
  l = static LOC
  g = static DEAD
  k = vget(VNDEAD)
  e = vget(VNLOC)
  if vget(VFLOOR) != 0
    ret
  end
  j = nl
  while j < e
    if k < 4096
      g.u64[k * 2] = l.u64[j * 4]
      g.u64[k * 2 + 1] = l.u64[j * 4 + 1]
      k += 1
    end
    j += 1
  end
  vset(VNDEAD, k)
endfn

; error e for the unknown name at token i; error 108 when the name was set in a block of this function that has ended
fn noname i e !os
  g = static DEAD
  a = tstart(i)
  n = tlen(i)
  k = vget(VNDEAD)
  while k > 0
    k -= 1
    if same(a, n, g.u64[k * 2], g.u64[k * 2 + 1]) != 0
      die(108)
    end
  end
  die(e)
endfn

fn findloc i:i64 -> i64
  l = static LOC
  a = call tstart i
  n = call tlen i
  j = call vget VNLOC
  lo = call vget VFLOOR
  r = -1
  while ugt j lo
    j = sub j 1
    b = mul j 4
    o = ld64 l b
    b = add b 1
    m = ld64 l b
    q = call same a n o m
    if ne q 0
      r = j
      break
    end
  end
  ret r
endfn

fn lget j:i64 f_:i64 -> i64
  l = static LOC
  b = mul j 4
  b = add b f_
  r = ld64 l b
  ret r
endfn

fn addloc a:i64 n:i64 s:i64 ty:i64 !os
  k = call vget VNLOC
  if uge k 2000
    call die 6
  end
  l = static LOC
  b = mul k 4
  st64 l b a
  b = add b 1
  st64 l b n
  b = add b 1
  st64 l b s
  b = add b 1
  st64 l b ty
  k = add k 1
  call vset VNLOC k
endfn

fn declare a:i64 n:i64 ty:i64 -> i64 !os
  s = call vget VNSLOT
  call addloc a n s ty
  ns = add s 1
  if ne ty 0
    ns = add s 2
  end
  call vset VNSLOT ns
  m = call vget VMAXS
  if ugt ns m
    if uge ns 4000
      call die 6
    end
    call vset VMAXS ns
  end
  call home a n ty s
  ret s
endfn

; slot of name token i as type ty (0 int, 1 buf), declaring it when new
fn target i:i64 ty:i64 -> i64 !os
  j = call findloc i
  r = 0
  if lt j 0
    a = call tstart i
    n = call tlen i
    r = call declare a n ty
  else
    t = call lget j 3
    if ne t ty
      call die 7
    end
    r = call lget j 2
  end
  ret r
endfn

fn bufslot i:i64 -> i64 !os
  j = call findloc i
  if lt j 0
    call noname i 8
  end
  t = call lget j 3
  if eq t 0
    call die 9
  end
  r = call lget j 2
  ret r
endfn

