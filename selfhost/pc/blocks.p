; ---------------------------------------------------------------- blocks: [kind, nloc, a, b, c, body, 3 tokens]  kinds 1 if 2 else 3 loop 4 for
fn bget j:i64 f_:i64 -> i64
  l = static BLK
  b = mul j 16
  b = add b f_
  r = ld64 l b
  ret r
endfn

fn bset j:i64 f_:i64 x:i64
  l = static BLK
  b = mul j 16
  b = add b f_
  st64 l b x
endfn

fn bpush kind:i64 a:i64 -> i64 !os
  k = call vget VNBLK
  if uge k 200
    call die 12
  end
  call bset k 0 kind
  nl = call vget VNLOC
  call bset k 1 nl
  call bset k 2 a
  call bset k 3 0
  call bset k 4 0
  call bset k 5 0
  ns = call vget VNSLOT
  call bset k 12 ns
  k1 = add k 1
  call vset VNBLK k1
  if uge kind 3
    lp = call vget VLOOPS
    lp = add lp 1
    call vset VLOOPS lp
  end
  ret k
endfn

; keep the condition (token i, then operands j and j+1) of loop block k: `end` tests it again, so a round has one jump
fn keepcond k:i64 i:i64 j:i64
  h = call here
  call bset k 5 h
  t = i
  for n 0 3
    a = call tstart t
    f = add n n
    f = add f 6
    call bset k f a
    a = call tlen t
    f = add f 1
    call bset k f a
    t = add j n
  end
endfn

; put the kept tokens back as tokens 29, 30, 31
fn backcond k:i64
  t = static TOK
  for n 0 3
    f = add n n
    g = add f 58
    f = add f 6
    a = call bget k f
    st32 t g a
    g = add g 1
    f = add f 1
    a = call bget k f
    st32 t g a
  end
endfn

; the condition last compared (kept as tokens 26, 27, 28 by `onlybreak`) ends loop block k: `end` tests it again and jumps back when
; it does not hold
fn backcond2 k:i64
  t = static TOK
  h = call here
  call bset k 5 h
  call bset k 4 1
  for n 0 3
    g = add n n
    g = add g 52
    f = add n n
    f = add f 6
    a = ld32 t g
    call bset k f a
    g = add g 1
    f = add f 1
    a = ld32 t g
    call bset k f a
  end
endfn

; Are the next two lines `break` and `end`? Then they are taken (1). Otherwise nothing is read (0). The `if` line's tokens 1, 2, 3 are
; kept as tokens 26, 27, 28.
fn onlybreak -> i64 !os
  t = static TOK
  for n 2 8
    g = add n 50
    a = ld32 t n
    st32 t g a
  end
  ps = call vget VPOS
  ln = call vget VLINE
  r = 0
  ok = call nextline
  if ne ok 0
    nt = call vget VNTOK
    v = call tv 0
    if eq nt 1
      if eq v K_BREAK
        ok = call nextline
        if ne ok 0
          nt = call vget VNTOK
          v = call tv 0
          if eq nt 1
            if eq v K_END
              r = 1
            end
          end
        end
      end
    end
  end
  if eq r 0
    call vset VPOS ps
    call vset VLINE ln
  end
  ret r
endfn

; the near jcc whose hole is at p gets condition c
fn setcc p:i64 c:i64
  o = static OUT
  p = sub p 1
  st8 o p c
endfn

fn jccback c:i64 to:i64
  p = call jccnear c
  call patch p to
endfn

; innermost loop block, or -1
fn innerloop -> i64
  j = call vget VNBLK
  r = -1
  while ugt j 0
    j = sub j 1
    k = call bget j 0
    if uge k 3
      r = j
      break
    end
  end
  ret r
endfn

fn addbrk blk:i64 at:i64 !os
  l = static BRK
  k = call vget VNBRK
  if uge k 16000
    call die 13
  end
  b = mul k 2
  st64 l b blk
  b = add b 1
  st64 l b at
  k = add k 1
  call vset VNBRK k
endfn

fn patchbrk blk:i64 to:i64
  l = static BRK
  k = call vget VNBRK
  while ugt k 0
    j = sub k 1
    b = mul j 2
    x = ld64 l b
    if ne x blk
      break
    end
    b = add b 1
    at = ld64 l b
    call patch at to
    k = j
  end
  call vset VNBRK k
endfn

fn addcfx at:i64 fi:i64 !os
  l = static CFX
  k = call vget VNCFX
  if uge k 64000
    call die 14
  end
  b = mul k 2
  st64 l b at
  b = add b 1
  st64 l b fi
  k = add k 1
  call vset VNCFX k
endfn

fn argreg j:i64 -> i64
  r = 9
  if eq j 0
    r = 7
  end
  if eq j 1
    r = 6
  end
  if eq j 2
    r = 2
  end
  if eq j 3
    r = 1
  end
  if eq j 4
    r = 8
  end
  ret r
endfn

fn sysreg j:i64 -> i64
  r = call argreg j
  if eq j 3
    r = 10
  end
  ret r
endfn

