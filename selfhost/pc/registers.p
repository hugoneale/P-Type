; register j of the pool: six that a call may change, then the five a function must keep
fn poolreg j:i64 -> i64
  r = 10
  if eq j 1
    r = 11
  end
  if eq j 2
    r = 8
  end
  if eq j 3
    r = 9
  end
  if eq j 4
    r = 6
  end
  if eq j 5
    r = 7
  end
  if eq j 6
    r = 3
  end
  if ugt j 6
    r = add j 5
  end
  ret r
endfn

; Registers for the heaviest rows first. Two rows can share a register when their live ranges do not meet.
; PICK: the candidates (row * 8 + role, weight), and from word 16384 what was given out (register, first, last).
fn pickregs fk:i64
  l = static PICK
  k = call vget VNCAND
  nc = 0
  for j 0 k
    for f_ 0 6
      g = add f_ 8
      w = call cget j g
      if gt w 3
        bufp = 0
        if ne f_ 0
          bufp = 1
        end
        ; not a variable of this kind, or one that only ever holds one constant: no register
        g = add bufp 2
        y = call cget j g
        g = add bufp 6
        x = call cget j g
        if ne y 0
          if ne x 0
            if ult nc 8000
              g = mul nc 2
              x = mul j 8
              x = add x f_
              st64 l g x
              g = add g 1
              st64 l g w
              nc = add nc 1
            end
          end
        end
      end
    end
  end
  um = 0
  ng = 0
  while ult ng 2600
    ; the heaviest candidate left
    best = 0
    bi = 0
    for i 0 nc
      g = mul i 2
      g = add g 1
      w = ld64 l g
      if ugt w best
        best = w
        bi = g
      end
    end
    if eq best 0
      break
    end
    st64 l bi 0
    bi = sub bi 1
    x = ld64 l bi
    r = call pickreg x best um ng
    if ge r 0
      j = shr x 3
      f_ = and x 7
      g = add f_ 16
      y = add r 1
      call cset j g y
      g = mul ng 3
      g = add g 16384
      st64 l g r
      g = add g 1
      y = call cget j 24
      st64 l g y
      g = add g 1
      y = call cget j 25
      st64 l g y
      ng = add ng 1
      y = call keepsreg r
      if ne y 0
        y = shl 1 r
        um = or um y
      end
    end
  end
  if ne fk 0
    um = 0
  end
  call vset VUMASK um
endfn

; 1 when a function must hand register r back unchanged
fn keepsreg r:i64 -> i64
  x = 0
  if eq r 3
    x = 1
  end
  if ge r 12
    x = 1
  end
  ret x
endfn

; a register for candidate x (row * 8 + role) of weight w, or -1; um the callee-saved ones already in use, ng the number given out
fn pickreg x:i64 w:i64 um:i64 ng:i64 -> i64
  j = shr x 3
  f_ = and x 7
  a = call cget j 24
  b = call cget j 25
  leaf = call vget VLEAF
  if eq leaf 0
    ; between two calls a variable can use the registers a call may change, as in a function without calls
    leaf = call nocall a b
  end
  r = -1
  p = 6
  if eq leaf 1
    p = -1
  end
  if eq leaf 2
    p = 0
  end
  while lt p 11
    if eq leaf 2
      if eq p 2
        p = 6
      end
    end
    own = 0
    c = 0
    if lt p 0
      if le f_ 2
        g = add f_ 25
        if eq f_ 0
          g = 26
        end
        own = call cget j g
      end
      c = sub own 1
      if le c 2
        own = 0
      end
    else
      c = call poolreg p
      own = 1
    end
    if ne own 0
      y = call regfree c a b ng
      if ne y 0
        ; a register that has to be saved and restored must be worth it
        y = call keepsreg c
        z = shr um c
        z = and z 1
        z = xor z 1
        y = and y z
        if ne y 0
          if ugt w 11
            r = c
          end
        else
          r = c
        end
      end
    end
    if ge r 0
      break
    end
    p = add p 1
  end
  ret r
endfn

; 1 when register c is free from time a to time b
fn regfree c:i64 a:i64 b:i64 ng:i64 -> i64
  l = static PICK
  r = 1
  g = 16384
  for i 0 ng
    x = ld64 l g
    if eq x c
      f = add g 1
      y = ld64 l f
      f = add g 2
      z = ld64 l f
      if le y b
        if ge z a
          r = 0
          break
        end
      end
    end
    g = add g 3
  end
  ret r
endfn

fn stget j:i64 f_:i64 -> i64
  l = static STA
  b = mul j 4
  b = add b f_
  r = ld64 l b
  ret r
endfn

; a name was declared as slot s: note where it lives
fn home a:i64 n:i64 ty:i64 s:i64
  s1 = add s 1
  for i 0 4
    call sset s i 0
    if ne ty 0
      call sset s1 i 0
    end
  end
  j = call findcand a n
  if ge j 0
    g = add ty 6
    x = call cget j g
    if eq x 0
      g = add ty 4
      x = call cget j g
      call sset s 2 1
      if eq ty 0
        call sset s 3 x
      else
        y = call stget x 2
        call sset s 3 y
        y = call stget x 3
        call sset s1 2 1
        call sset s1 3 y
      end
    else
      g = add ty 16
      x = call cget j g
      call sset s 0 x
      if ne ty 0
        x = call cget j 18
        call sset s1 0 x
        x = call cget j 19
        y = call cget j 20
        y = shl y 8
        x = or x y
        y = call cget j 21
        y = shl y 16
        x = or x y
        call sset s1 1 x
      end
    end
  end
endfn

; REX opcode of a memory operand at address a: `abs32` (modrm 4, sib 37, disp32) normally; for target user, which
; lives above 4 GiB, rip-relative (modrm rm, disp32 from the end of the instruction).
fn abs32op rex:i64 op:i64 modrm:i64 sib:i64 rm:i64 a:i64
  u = call vget VUSER
  call e1 rex
  call e1 op
  if eq u 0
    call e1 modrm
    call e1 sib
    call e4 a
  else
    m = and modrm 56
    m = or m rm
    call e1 m
    h = call here
    cb = call vget VCBASE
    n = add cb h
    n = add n 4
    d = sub a n
    call e4 d
  end
endfn

