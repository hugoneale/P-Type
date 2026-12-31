; Does the function end in `y = call itself ...`, `r = add x y`, `ret r`? Then the call becomes a jump to the start: x is added to a
; running value, which every other `ret` adds to its own. Also for mul, xor, and, or: any order of these gives the same bits.
; Not when that `ret` is the function's only one: such a function never ends, and has to run into the stack check.
; VASTA 1, 2, 3 after each of the lines, 4 when `endfn` follows. The running value's row is named by the text `y = call`, which no
; variable can have.
fn acclook v:i64 nt:i64
  lv = call vget VLVL
  if ne lv 0
    ret
  end
  st = call vget VASTA
  call vset VASTA 0
  if eq v K_RET
    x = call vget VARETS
    x = add x 1
    call vset VARETS x
  end
  x = call vget VLOOPS
  y = call vget VIFS
  x = or x y
  if ne x 0
    ret
  end
  if eq st 3
    if eq v K_ENDFN
      ; a function whose only `ret` is the last one never ends: it stays a call, so that it runs into the stack check
      x = call vget VARETS
      if uge x 2
        call vset VASTA 4
      end
      ret
    end
  end
  if ult nt 2
    ret
  end
  a = call tstart 1
  n = call tlen 1
  if eq st 2
    if eq v K_RET
      if eq nt 2
        b = call vget VARO
        m = call vget VARN
        q = call same a n b m
        if ne q 0
          call vset VASTA 3
        end
      end
      ret
    end
  end
  v = call tv 1
  if ne v K_ASSIGN
    ret
  end
  if ult nt 4
    ret
  end
  op = call tv 2
  if eq st 1
    if eq nt 5
      id = call accid op
      if le id 1
        o = call vget VAYO
        m = call vget VAYN
        a = call tstart 3
        n = call tlen 3
        x = call same a n o m
        a = call tstart 4
        n = call tlen 4
        y = call same a n o m
        q = xor x y
        if ne q 0
          x = add x 3
          call vset VATK x
          call vset VAOP op
          x = call tstart 0
          call vset VARO x
          x = call tlen 0
          call vset VARN x
          call vset VASTA 2
          ret
        end
      end
    end
  end
  if eq op K_CALL
    a = call tstart 3
    n = call tlen 3
    fi = call findfn a n
    cf = call vget VCURFN
    if eq fi cf
      np = call fget fi 3
      np = add np 4
      pt = call fget fi 4
      fk = call fget fi 8
      pt = or pt fk
      rt = call fget fi 5
      if ne rt 0
        if eq pt 0
          if eq np nt
            x = call vget VLINE
            call vset VALN x
            a = call tstart 0
            call vset VAYO a
            call vset VANO a
            n = call tlen 0
            call vset VAYN n
            n = call tstart 2
            n = add n 4
            n = sub n a
            call vset VANN n
            call vset VASTA 1
          end
        end
      end
    end
  end
endfn

; the value operation op starts from (x op it = x), 2 when the order of the operation matters
fn accid op:i64 -> i64
  r = 2
  if eq op K_ADD
    r = 0
  end
  if eq op K_XOR
    r = 0
  end
  if eq op K_OR
    r = 0
  end
  if eq op K_MUL
    r = 1
  end
  if eq op K_AND
    r = -1
  end
  ret r
endfn

; rax = rax op the running value
fn accadd
  op = call vget VAOP
  sl = call vget VASL
  h = call sget sl 0
  c = 3
  if eq op K_XOR
    c = 51
  end
  if eq op K_OR
    c = 11
  end
  if eq op K_AND
    c = 35
  end
  rx = 72
  if ugt h 8
    rx = 73
  end
  call e1 rx
  if eq op K_MUL
    call e1 15
    c = 175
  end
  call e1 c
  if ne h 0
    h = sub h 1
    call rrmod h 0
  else
    call slotrm 0 sl
  end
endfn

; the running value gets its home and its first value, and the loop starts here
fn accstart !os
  a = call vget VANO
  n = call vget VANN
  sl = call declare a n 0
  call vset VASL sl
  op = call vget VAOP
  id = call accid op
  call ldimm 0 id
  call stslot 0 sl
  h = call here
  call vset VATOP h
endfn

; the three last lines, one at a time: 1 when this one was one of them
fn acctail nt:i64 -> i64 !os
  st = call vget VASTA
  if ult st 4
    ret 0
  end
  lv = call vget VLVL
  if ne lv 0
    ret 0
  end
  if eq st 4
    ln = call vget VLINE
    x = call vget VALN
    if ne ln x
      ret 0
    end
    ; the arguments wait in their registers while x is added
    fi = call callee 3
    call loadargs 4 nt 0 0
    d = call target 0 0
  end
  if eq st 5
    x = call vget VATK
    call opnd x 0
    call accadd
    sl = call vget VASL
    call stslot 0 sl
    d = call target 0 0
    fi = call vget VCURFN
    np = call fget fi 3
    for p 0 np
      r = call argreg p
      sl = call lget p 2
      call putarg 0 r sl
    end
    a = call vget VATOP
    call e1 233
    h = call here
    h = add h 4
    d = sub a h
    call e4 d
  end
  if eq st 6
    call vset VLAST 1
  end
  st = add st 1
  call vset VASTA st
  ret 1
endfn

