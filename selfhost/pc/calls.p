; function epilogue: leave; ret, or for an interrupt function restore every register and iretq
fn emitret
  fi = call vget VCURFN
  fk = call fget fi 8
  call saveregs 139
  call e1 201
  if eq fk 0
    call e1 195
  else
    for j 0 8
      call e1 65
      x = sub 95 j
      call e1 x
    end
    call e1 95
    call e1 94
    call e1 93
    call e1 91
    call e1 90
    call e1 89
    call e1 88
    call e1 72
    call e3 131 196 8
    call e1 72
    call e1 207
  end
endfn

fn endfn_ !os
  inf = call vget VINFN
  if eq inf 0
    call die 33
  end
  nb = call vget VNBLK
  if ne nb 0
    call die 34
  end
  ; the code so far must leave room in OUT for one more function, whatever the target allows in the end
  n = call vget VCODE
  if ugt n 0xf00000
    call die 94
  end
  fi = call vget VCURFN
  rt = call fget fi 5
  la = call vget VLAST
  if ne rt 0
    if eq la 0
      call die 35
    end
  end
  if eq la 0
    call emitret
  end
  call traps
  ns = call vget VMAXS
  sz = mul ns 8
  sz = add sz 15
  sz = and sz -16
  fp = call vget VFRAME
  call put32 fp sz
  call vset VINFN 0
endfn

; load the call or syscall arguments starting at token i into the argument registers; sys: syscall registers
fn loadargs i:i64 nt:i64 sys:i64 pt:i64 !os
  rg = 0
  aj = 0
  for k i nt
    isbit = 0
    if eq sys 0
      x = shr pt aj
      isbit = and x 1
    else
      j = call findloc k
      if ge j 0
        isbit = call lget j 3
      end
    end
    if ugt rg 5
      call die 40
    end
    r = call argreg rg
    if ne sys 0
      r = call sysreg rg
    end
    if ne isbit 0
      sl = call bufslot k
      call ldslot r sl
      rg = add rg 1
      if ugt rg 5
        call die 40
      end
      r = call argreg rg
      if ne sys 0
        r = call sysreg rg
      end
      sl = add sl 1
      call ldslot r sl
    else
      call opnd k r
    end
    rg = add rg 1
    aj = add aj 1
  end
endfn

; the function a call at token i (the callee's name) means, with its arguments and rights checked
fn callee i:i64 -> i64 !os
  nt = call vget VNTOK
  a = call tstart i
  n = call tlen i
  fi = call findfn a n
  if lt fi 0
    call die 41
  end
  fk = call fget fi 8
  if ne fk 0
    call die 96
  end
  np = call fget fi 3
  i1 = add i 1
  na = sub nt i1
  if ne na np
    call die 42
  end
  cf = call vget VCURFN
  mycap = call fget cf 6
  ccap = call fget fi 6
  x = and ccap mycap
  if ne x ccap
    call die 43
  end
  ret fi
endfn

; call at token i; its value goes to token 0's variable when asg is 1
fn docall i:i64 asg:i64 !os
  fi = call callee i
  if ne asg 0
    rt = call fget fi 5
    if eq rt 0
      call die 50
    end
  end
  x = call inlines fi
  if ne x 0
    call inline i fi asg
  else
    nt = call vget VNTOK
    pt = call fget fi 4
    i1 = add i 1
    call loadargs i1 nt 0 pt
    call e1 232
    h = call here
    call addcfx h fi
    call e4 0
    if ne asg 0
      d = call target 0 0
      call stslot 0 d
    end
  end
endfn

; the pending jumps nr .. k - 1 go to h
fn patchir nr:i64 k:i64 h:i64
  l = static IRT
  while ugt k nr
    k = sub k 1
    at = ld64 l k
    call patch at h
  end
endfn

fn iaget k:i64 -> i64
  l = static IAR
  r = ld64 l k
  ret r
endfn

fn iaset k:i64 x:i64
  l = static IAR
  st64 l k x
endfn

; compile the call in place: the arguments (kind, value, slot) are looked up first, then the body is read again from the source with
; the parameters as names of its own; `ret` stores the value and jumps to the end
fn inline i:i64 fi:i64 asg:i64 !os
  np = call fget fi 3
  pt = call fget fi 4
  re = call fget fi 9
  lv = call vget VLVL
  ab = mul lv 32
  for p 0 np
    t = add i p
    t = add t 1
    ty = shr pt p
    ty = and ty 1
    k = 3
    x = -1
    sl = -1
    if ne ty 0
      sl = call bufslot t
    else
      k = call opk t
      x = call vget VOV
      j = call findloc t
      if ge j 0
        sl = call lget j 2
      end
    end
    b = mul p 3
    b = add b ab
    call iaset b k
    b = add b 1
    call iaset b x
    b = add b 1
    call iaset b sl
  end
  d = -1
  if ne asg 0
    d = call target 0 0
  end
  b = add ab 18
  for c 0 9
    x = call inlcell c
    y = call vget x
    call iaset b y
    b = add b 1
  end
  new = call vget VINST
  new = add new 1
  call vset VINST new
  call vset VCI new
  nl = call vget VNLOC
  ns = call vget VNSLOT
  nr = call vget VNIRT
  for p 0 np
    b = mul fi 6
    b = add b p
    a = call pget b 0
    n = call pget b 1
    ty = shr pt p
    ty = and ty 1
    b = mul p 3
    b = add b ab
    k = call iaget b
    b = add b 1
    x = call iaget b
    b = add b 1
    sl = call iaget b
    c = shr re p
    c = and c 1
    if lt sl 0
      c = 1
    end
    if eq c 0
      call addloc a n sl ty
    else
      s = call declare a n ty
      if eq ty 0
        call setslot s k x
      else
        call ldslot 0 sl
        call stslot 0 s
        s = add s 1
        sl = add sl 1
        call ldslot 0 sl
        call stslot 0 s
      end
    end
  end
  lv = add lv 1
  call vset VLVL lv
  call vset VFLOOR nl
  call vset VRETD d
  call vset VCURFN fi
  call vset VRETAT -1
  x = call vget VNBLK
  call vset VBLK0 x
  x = call fget fi 11
  call vset VPOS x
  loop
    ok = call nextline
    if eq ok 0
      break
    end
    nt = call vget VNTOK
    if eq nt 0
      cont
    end
    v = call tv 0
    if eq v K_ENDFN
      break
    end
    call ln_here
    call stmt
  end
  ; the last `ret` needs no jump
  h = call here
  x = call vget VRETAT
  k = call vget VNIRT
  if eq x h
    h = sub h 5
    call vset VCODE h
    k = sub k 1
  end
  call patchir nr k h
  call vset VNIRT nr
  b = add ab 18
  for c 0 9
    x = call inlcell c
    y = call iaget b
    call vset x y
    b = add b 1
  end
  call vset VNLOC nl
  call vset VNSLOT ns
  call ln_here
endfn

; the cells an inline call puts back
fn inlcell c:i64 -> i64
  r = VPOS
  if eq c 1
    r = VLINE
  end
  if eq c 2
    r = VFLOOR
  end
  if eq c 3
    r = VCI
  end
  if eq c 4
    r = VRETD
  end
  if eq c 5
    r = VRETAT
  end
  if eq c 6
    r = VCURFN
  end
  if eq c 7
    r = VBLK0
  end
  if eq c 8
    r = VLVL
  end
  ret r
endfn

; `ret` inside a call compiled in place
fn inlineret nt:i64 !os
  if eq nt 2
    k = call opk 1
    x = call vget VOV
    d = call vget VRETD
    if ge d 0
      call setslot d k x
    end
  end
  p = call jmpnear
  k = call vget VNIRT
  if uge k 8000
    call die 13
  end
  l = static IRT
  st64 l k p
  k = add k 1
  call vset VNIRT k
  a = call vget VBLK0
  b = call vget VNBLK
  if eq a b
    h = call here
    call vset VRETAT h
  end
endfn

