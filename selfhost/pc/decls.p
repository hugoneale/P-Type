; ---------------------------------------------------------------- pass 1: signatures, constants, statics
; `isr` / `esr` in a signature mark an interrupt function (field 8 of the function table): 1 if token i was one
fn sigqual k:i64 i:i64 -> i64
  v = call tv i
  q = 0
  if eq v K_ISR
    q = 1
  end
  if eq v K_ESR
    q = 2
  end
  if ne q 0
    call fset k 8 q
  end
  r = 0
  if ne q 0
    r = 1
  end
  ret r
endfn

; an interrupt function takes no arguments and returns nothing
fn sigqualchk k:i64 np:i64 rt:i64 !os
  q = call fget k 8
  if ne q 0
    if ne np 0
      call die 95
    end
    if ne rt 0
      call die 95
    end
  end
endfn

fn parset k:i64 np:i64 a:i64 n:i64
  l = static PAR
  b = mul k 6
  b = add b np
  b = mul b 2
  st64 l b a
  b = add b 1
  st64 l b n
endfn

; statement of the last function (pass 1): count it and note which parameters are assigned (fields 10 and 9)
fn body1 v:i64
  k = call vget VNFN
  k = sub k 1
  nt = call vget VNTOK
  c = call fget k 10
  c = add c 1
  op = v
  t = -1
  if ugt nt 2
    x = call tv 1
    if eq x K_ASSIGN
      t = 0
      op = call tv 2
    end
  end
  if eq v K_FOR
    t = 1
  end
  if eq op K_CALL
    c = add c 2
    ; a function that calls itself is never compiled in place
    i = 1
    if eq t 0
      i = 3
    end
    if ult i nt
      a = call tstart i
      n = call tlen i
      o = call fget k 0
      m = call fget k 1
      x = call same a n o m
      if ne x 0
        c = add c 1000
      end
    end
  end
  if eq v K_END
    c = sub c 1
  end
  if eq op K_STATIC
    c = sub c 1
  end
  if eq op K_IFRAME
    c = add c 1000
  end
  call fset k 10 c
  if ge t 0
    a = call tstart t
    n = call tlen t
    np = call fget k 3
    b = mul k 6
    for p 0 np
      o = call pget b 0
      m = call pget b 1
      x = call same a n o m
      if ne x 0
        y = shl 1 p
        z = call fget k 9
        z = or z y
        call fset k 9 z
      end
      b = add b 1
    end
  end
endfn

fn sig1 !os
  s = static SRC
  nt = call vget VNTOK
  if ult nt 2
    call die 20
  end
  k = call vget VNFN
  if uge k 8000
    call die 21
  end
  a = call tstart 1
  n = call tlen 1
  ex = call findfn a n
  if ge ex 0
    call die 22
  end
  call fset k 0 a
  call fset k 1 n
  call fset k 2 -1
  np = 0
  pt = 0
  rt = 0
  cp = 0
  sl = 0
  i = 2
  while ult i nt
    ta = call tstart i
    tn = call tlen i
    c0 = ld8 s ta
    ex = call sigqual k i
    if ne ex 0
      i = add i 1
      cont
    end
    if eq c0 33
      a1 = add ta 1
      n1 = sub tn 1
      pv = call pack a1 n1
      bt = call capbit pv
      cp = or cp bt
    else
      v = call tv i
      if eq v K_ARROW
        i = add i 1
        v = call tv i
        if eq v K_I64
          rt = 1
        else
          if ne v K_VOID
            call die 23
          end
        end
      else
        col = call colon i
        if lt col 0
          call die 24
        end
        ca = add ta col
        ca = add ca 1
        cn = sub tn col
        cn = sub cn 1
        pv = call pack ca cn
        if eq pv K_BUF
          bt = shl 1 np
          pt = or pt bt
          sl = add sl 2
        else
          if ne pv K_I64
            call die 25
          end
          sl = add sl 1
        end
        if ugt np 5
          call die 26
        end
        call parset k np ta col
        np = add np 1
      end
    end
    i = add i 1
  end
  if ugt sl 6
    call die 26
  end
  call sigqualchk k np rt
  call fset k 3 np
  call fset k 4 pt
  call fset k 5 rt
  call fset k 6 cp
  call fset k 7 sl
  call fset k 9 0
  call fset k 10 0
  ; where the body begins, and the number of the line before it
  x = call vget VPOS
  ln = call vget VLINE
  ln = shl ln 32
  x = or x ln
  call fset k 11 x
  k = add k 1
  call vset VNFN k
endfn

fn const1 !os
  nt = call vget VNTOK
  if ne nt 3
    call die 27
  end
  k = call vget VNCON
  if uge k 16000
    call die 28
  end
  x = call cval 2
  j = call findcon 1
  if ge j 0
    y = call cval 1
    if ne x y
      call die 22
    end
    ret
  end
  c = static CON
  b = mul k 3
  a = call tstart 1
  st64 c b a
  b = add b 1
  n = call tlen 1
  st64 c b n
  b = add b 1
  st64 c b x
  k = add k 1
  call vset VNCON k
endfn

fn static1 mm:i64 !os
  nt = call vget VNTOK
  if ne mm 0
    call mmio1
    ret
  end
  hx = 0
  if eq nt 4
    v = call tv 2
    if eq v K_HEX
      hx = 1
      nt = 3
    end
  end
  if ne nt 3
    call die 29
  end
  k = call vget VNSTA
  if uge k 8000
    call die 30
  end
  x = 0
  if ne hx 0
    x = call tx_static k
  else
    x = call cval 2
  end
  if eq x 0
    call die 31
  end
  if ugt x 0x40000000
    call die 31
  end
  ; a second definition would silently take the place of the first
  j = call findsta 1
  if ge j 0
    call die 22
  end
  ad = call vget VDATA
  c = static STA
  b = mul k 4
  a = call tstart 1
  st64 c b a
  b = add b 1
  n = call tlen 1
  st64 c b n
  b = add b 1
  st64 c b ad
  b = add b 1
  st64 c b x
  if eq hx 0
    ad = add ad x
    ad = add ad 15
    ad = and ad -16
    call vset VDATA ad
  end
  k = add k 1
  call vset VNSTA k
endfn

