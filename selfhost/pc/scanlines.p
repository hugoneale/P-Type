; the lines up to `endfn`
fn scanbody !os
  t0 = call vget VTIME
  loop
    ok = call nextline
    if eq ok 0
      break
    end
    nt = call vget VNTOK
    if eq nt 0
      cont
    end
    t = call vget VTIME
    t = add t 1
    call vset VTIME t
    v = call tv 0
    call acclook v nt
    if eq v K_ENDFN
      break
    end
    if eq v K_FN
      break
    end
    if eq v K_END
      kd = call vget VKINDS
      x = and kd 1
      kd = shr kd 1
      call vset VKINDS kd
      if ne x 0
        x = call vget VLOOPS
        x = sub x 1
        call vset VLOOPS x
        break
      else
        x = call vget VIFS
        x = sub x 1
        call vset VIFS x
      end
      cont
    end
    lp = 0
    if eq v K_LOOP
      lp = 1
    end
    if eq v K_WHILE
      lp = 1
    end
    if eq v K_FOR
      lp = 1
    end
    if ne lp 0
      w = call useweight
      if eq v K_FOR
        if ge nt 4
          call cassign 1 v 0 w
          call cuse 2 -1 w
        end
      end
      x = call vget VKINDS
      x = shl x 1
      x = or x 1
      call vset VKINDS x
      x = call vget VLOOPS
      x = add x 1
      call vset VLOOPS x
      w = call useweight
      if eq v K_FOR
        if ge nt 4
          call cuse 1 -1 w
          call cuse 1 -1 w
          call cuse 3 -1 w
        end
      end
      if eq v K_WHILE
        if ge nt 4
          call cuse 2 -1 w
          call cuse 3 -1 w
        end
      end
      call scanbody
      call loopend t
      cont
    end
    if eq v K_IF
      x = call vget VKINDS
      x = shl x 1
      call vset VKINDS x
      x = call vget VIFS
      x = add x 1
      call vset VIFS x
    end
    call scanline v nt
  end
endfn

; the line being looked at calls out: the registers a call may change do not keep their values over it. sys 1: a system call or an
; interrupt, which takes its arguments in other registers than a call does
fn callnow sys:i64
  call vset VLEAF 0
  l = static CALLT
  n = call vget VNCALL
  if ult n 4096
    t = call vget VTIME
    t = shl t 1
    t = or t sys
    st64 l n t
  end
  if ule n 4096
    n = add n 1
    call vset VNCALL n
  end
endfn

; 1 when no call is made after time a and up to time b. A call at time a itself gives the variable its first value, which arrives after
; the call is over: nothing can use a variable on the line that first assigns it.
; 2 when the only one is a plain call at time b: the variable is last used as its argument, so it can live in a register that a call
; may change and that carries no argument (r10, r11).
fn nocall a:i64 b:i64 -> i64
  l = static CALLT
  n = call vget VNCALL
  r = 1
  if ugt n 4096
    r = 0
    n = 0
  end
  for i 0 n
    t = ld64 l i
    sys = and t 1
    t = shr t 1
    if gt t a
      if lt t b
        r = 0
        break
      end
      if eq t b
        r = 2
        if ne sys 0
          r = 0
          break
        end
      end
    end
  end
  ret r
endfn

; one statement that is not a loop
fn scanline v:i64 nt:i64 !os
  w = call useweight
  i = 1
  op = v
  asg = 0
  if ugt nt 2
    v1 = call tv 1
    if eq v1 K_ASSIGN
      asg = 1
      op = call tv 2
      i = 3
      if eq nt 3
        i = 2
      end
    end
  end
  if eq op K_CALL
    a = call tstart i
    n = call tlen i
    fi = call findfn a n
    if ge fi 0
      np = call fget fi 3
      x = add i np
      x = add x 1
      if eq x nt
        x = call inlines fi
        if ne x 0
          d = -1
          if ne asg 0
            call cassign 0 K_CALL nt w
            d = call candof 0
          end
          call scaninline i fi w
          t = call vget VTIME
          t = add t 1
          call vset VTIME t
          if ge d 0
            call ctouch d
          end
          ret
        end
      end
    end
    call callnow 0
    i = add i 1
  end
  if eq op K_SYSCALL
    call callnow 1
  end
  if eq op K_INT
    call callnow 1
  end
  x = call vec_of op
  if ne x 0
    call callnow 1
  end
  if eq op K_STATIC
    i = nt
  end
  if eq op K_MMIO
    i = nt
  end
  k = call wshift op
  acc = k
  if eq op K_LD8
    acc = 4
  end
  if eq op K_ST8
    acc = 4
  end
  if ne acc 0
    if ult i nt
      call cuse i k w
      i = add i 1
    end
  end
  while ult i nt
    call cuse i -1 w
    i = add i 1
  end
  if ne asg 0
    call cassign 0 op nt w
  end
endfn

fn useweight -> i64
  loops = call vget VLOOPS
  ifs = call vget VIFS
  if ugt loops 4
    loops = 4
  end
  if ugt ifs 14
    ifs = 14
  end
  h = mul loops 3
  w = shl 4 h
  w = shr w ifs
  if eq w 0
    w = 1
  end
  ret w
endfn

