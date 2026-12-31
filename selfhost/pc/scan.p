; ---------------------------------------------------------------- which variables live in registers
; A first look over the function counts how often each name is used, loops counting eight times a level. A row of CAND:
; 0 name offset, 1 length, 2 assignments as a number, 3 assignments as a buf, 4 / 5 its value when it is one constant or one static,
; 6 / 7 set when it is not; 8..13 weight as number, pointer, length, length >> 1, 2, 3; 16..21 the register + 1 each of these got;
; 22 the inline instance the name belongs to, 23 the row + 1 of the caller's variable it stands for, 24 / 25 first and last line it is
; needed (its live range), 26 / 27 the register + 1 an argument (and a buf's length) arrives in.
fn cget j:i64 f_:i64 -> i64
  l = static CAND
  j = mul j 32
  j = add j f_
  r = ld64 l j
  ret r
endfn

fn cset j:i64 f_:i64 x:i64
  l = static CAND
  j = mul j 32
  j = add j f_
  st64 l j x
endfn

fn findcand a:i64 n:i64 -> i64
  l = static CAND
  k = call vget VNCAND
  ci = call vget VCI
  r = -1
  i = 0
  j = 0
  while ult j k
    i1 = add i 1
    m = ld64 l i1
    if eq m n
      i1 = add i 22
      m = ld64 l i1
      if eq m ci
        o = ld64 l i
        q = call same a n o n
        if ne q 0
          r = j
          break
        end
      end
    end
    i = add i 32
    j = add j 1
  end
  ret r
endfn

; row of a name that is being assigned; -1 when the table is full (that name then stays in memory)
fn newcand a:i64 n:i64 -> i64
  j = call findcand a n
  if lt j 0
    k = call vget VNCAND
    if ult k 2000
      j = k
      for i 0 32
        call cset j i 0
      end
      t = call vget VCI
      call cset j 22 t
      t = call vget VTIME
      call cset j 24 t
      call cset j 25 t
      call cset j 0 a
      call cset j 1 n
      k = add k 1
      call vset VNCAND k
    end
  end
  ret j
endfn

fn cadd j:i64 f_:i64 x:i64
  y = call cget j f_
  y = add y x
  call cset j f_ y
endfn

; row j is needed on the line being looked at
fn ctouch j:i64
  t = call vget VTIME
  call cset j 25 t
endfn

; row of the variable token i means, through inline parameters; -1 when there is none
fn candof i:i64 -> i64
  a = call tstart i
  n = call tlen i
  j = call findcand a n
  if ge j 0
    x = call cget j 23
    if ne x 0
      j = sub x 1
    end
  end
  ret j
endfn

; token i is used w times: as an element access's buf when k >= 0 (element size 1 << k, index token i + 1), else as any value
fn cuse i:i64 k:i64 w:i64 !os
  j = call candof i
  if ge j 0
    call ctouch j
    if lt k 0
      call cadd j 8 w
      call cadd j 9 w
      call cadd j 10 w
    else
      call cadd j 9 w
      plain = 0
      if ne k 0
        i1 = add i 1
        plain = call isnum i1
      end
      if eq k 0
        plain = 1
      end
      if ne plain 0
        call cadd j 10 w
      else
        f_ = add k 10
        call cadd j f_ w
        w = shr w 2
        call cadd j 10 w
      end
    end
  end
endfn

; name token i is assigned by a statement of nt tokens whose operation is v
fn cassign i:i64 v:i64 nt:i64 w:i64 !os
  a = call tstart i
  n = call tlen i
  isst = 0
  if eq v K_STATIC
    isst = 1
  end
  if eq v K_MMIO
    isst = 1
  end
  isbuf = isst
  if eq v K_SLICE
    isbuf = 1
  end
  if eq v K_PHYS
    isbuf = 1
  end
  ; a plain number or named constant on the right?
  con = 0
  x = 0
  if eq isbuf 0
    if eq nt 3
      con = call isnum 2
      if eq con 0
        b = call tstart 2
        m = call tlen 2
        q = call findcand b m
        if lt q 0
          q = call findcon 2
          if ge q 0
            con = 1
          end
        end
      end
      if ne con 0
        x = call cval 2
      end
    end
  end
  if ne isst 0
    x = call findsta 3
    if ge x 0
      con = 1
    end
  end
  j = call newcand a n
  if ge j 0
    call ctouch j
    f_ = add isbuf 2
    c = call cget j f_
    g = add isbuf 4
    if eq c 0
      call cset j g x
    end
    y = call cget j g
    keeps = 0
    if eq x y
      if ne con 0
        keeps = 1
      end
    end
    ; field 6 / 7: set once an assignment is not that one constant
    if eq keeps 0
      g = add isbuf 6
      call cset j g 1
    end
    c = add c 1
    call cset j f_ c
    if eq isbuf 0
      call cadd j 8 w
    else
      call cadd j 9 w
      call cadd j 10 w
    end
  end
endfn

; the parameters of function fi become rows; each notes the register it arrives in
fn scanparams fi:i64
  np = call fget fi 3
  pt = call fget fi 4
  rg = 0
  for p 0 np
    b = mul fi 6
    b = add b p
    a = call pget b 0
    n = call pget b 1
    ty = shr pt p
    ty = and ty 1
    j = call newcand a n
    if ge j 0
      f_ = add ty 2
      call cset j f_ 1
      f_ = add ty 6
      call cset j f_ 1
      r = call argreg rg
      r = add r 1
      call cset j 26 r
      if ne ty 0
        g = add rg 1
        r = call argreg g
        r = add r 1
        call cset j 27 r
      end
    end
    rg = add rg ty
    rg = add rg 1
  end
endfn

fn pget b:i64 f_:i64 -> i64
  l = static PAR
  b = mul b 2
  b = add b f_
  r = ld64 l b
  ret r
endfn

fn prescan !os
  ln = call vget VLINE
  back = call tstart 0
  call vset VNCAND 0
  call vset VCI 0
  call vset VINST 0
  call vset VTIME 0
  call vset VLOOPS 0
  call vset VIFS 0
  call vset VKINDS 0
  call vset VLVL 0
  call vset VLEAF 1
  call vset VNCALL 0
  call vset VASTA 0
  call vset VARETS 0
  fi = call vget VCURFN
  call scanparams fi
  call scanbody
  st = call vget VASTA
  if eq st 4
    ; the whole function is a loop now: parameters and the running value are needed until its end
    a = call vget VANO
    n = call vget VANN
    j = call newcand a n
    if ge j 0
      call cset j 2 1
      call cset j 6 1
      call cset j 8 32
      call cset j 24 0
    end
    call loopend 0
  end
  call vset VPOS back
  ln = sub ln 1
  call vset VLINE ln
  ok = call nextline
endfn

; 1 when a call of function fi is compiled in place
fn inlines fi:i64 -> i64
  r = 0
  lv = call vget VLVL
  if ult lv 3
    n = call fget fi 10
    m = INLMIN
    lp = call vget VLOOPS
    if ne lp 0
      m = INLMAX
    end
    if ne n 0
      if ule n m
        fk = call fget fi 8
        if eq fk 0
          r = 1
        end
      end
    end
  end
  ret r
endfn

; the call at token i of function fi, compiled in place: its names become rows of a new instance. An argument that is a variable
; and a parameter that is never assigned are the same thing.
fn scaninline i:i64 fi:i64 w:i64 !os
  np = call fget fi 3
  pt = call fget fi 4
  re = call fget fi 9
  me = call vget VCI
  new = call vget VINST
  new = add new 1
  call vset VINST new
  for p 0 np
    b = mul fi 6
    b = add b p
    a = call pget b 0
    n = call pget b 1
    ty = shr pt p
    ty = and ty 1
    x = shr re p
    x = and x 1
    t = add i p
    t = add t 1
    q = call candof t
    call cuse t -1 1
    if ne x 0
      call vset VCI new
      j = call newcand a n
      call vset VCI me
      if ge j 0
        f_ = add ty 2
        call cset j f_ 1
        f_ = add ty 6
        call cset j f_ 1
        call cadd j 8 w
        call cadd j 9 w
        call cadd j 10 w
      end
    else
      con = 0
      v = 0
      if lt q 0
        if eq ty 0
          con = call isnum t
          if eq con 0
            c = call findcon t
            if ge c 0
              con = 1
            end
          end
          if ne con 0
            v = call cval t
          end
        end
      end
      x = add q con
      if ge x 0
        call vset VCI new
        j = call newcand a n
        call vset VCI me
        if ge j 0
          if ne con 0
            call cset j 2 1
            call cset j 4 v
          else
            x = add q 1
            call cset j 23 x
          end
        end
      end
    end
  end
  ps = call vget VPOS
  ln = call vget VLINE
  lv = call vget VLVL
  x = add lv 1
  call vset VLVL x
  call vset VCI new
  x = call fget fi 11
  call vset VPOS x
  call scanbody
  call vset VPOS ps
  call vset VLINE ln
  call vset VLVL lv
  call vset VCI me
endfn

; a loop that began at time t0 ends now: what was there before it and is used in it is needed until here
fn loopend t0:i64
  k = call vget VNCAND
  t = call vget VTIME
  for j 0 k
    x = call cget j 24
    if le x t0
      x = call cget j 25
      if ge x t0
        call cset j 25 t
      end
    end
  end
endfn

