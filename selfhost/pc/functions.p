; ---------------------------------------------------------------- pass 2: functions
; what token i is for `earlyexit`: 1 a number parameter (VOV its register), 0 a constant (VOV its value), -1 anything else
fn eopk i:i64 np:i64 -> i64 !os
  l = static EPAR
  a = call tstart i
  n = call tlen i
  r = -1
  for j 0 np
    g = mul j 3
    b = ld64 l g
    g = add g 1
    m = ld64 l g
    q = call same a n b m
    if ne q 0
      g = add g 1
      x = ld64 l g
      call vset VOV x
      r = 1
      break
    end
  end
  if lt r 0
    con = call isnum i
    if eq con 0
      c = call findcon i
      if ge c 0
        con = 1
      end
    end
    if ne con 0
      x = call cval i
      call vset VOV x
      r = 0
    end
  end
  ret r
endfn

; A function that begins `if CC a b` / `ret [v]` / `end`, with parameters and constants only, gets that test once more before anything
; else: when it holds the function returns without a frame, a stack check or a saved register. The three lines are compiled as usual
; after it. Called on the `fn` line, which is read again at the end.
fn earlyexit !os
  l = static EPAR
  nt = call vget VNTOK
  back = call tstart 0
  ln = call vget VLINE
  np = 0
  rg = 0
  for i 2 nt
    col = call colon i
    if ge col 0
      ta = call tstart i
      tn = call tlen i
      ca = add ta col
      ca = add ca 1
      cn = sub tn col
      cn = sub cn 1
      pv = call pack ca cn
      if eq pv K_BUF
        rg = add rg 2
      else
        if ult rg 6
          g = mul np 3
          st64 l g ta
          g = add g 1
          st64 l g col
          g = add g 1
          r = call argreg rg
          st64 l g r
          np = add np 1
        end
        rg = add rg 1
      end
    end
  end
  good = 0
  c = 0
  ra = 0
  kb = 0
  xb = 0
  kv = -1
  xv = 0
  ok = call nextline
  if ne ok 0
    nt = call vget VNTOK
    v = call tv 0
    if eq nt 4
      if eq v K_IF
        c = call ccode0 1
        ka = call eopk 2 np
        ra = call vget VOV
        kb = call eopk 3 np
        xb = call vget VOV
        if ne c 0
          if eq ka 1
            if ge kb 0
              good = 1
              if eq kb 0
                good = call fits32 xb
              end
            end
          end
        end
      end
    end
  end
  if ne good 0
    good = 0
    ok = call nextline
    if ne ok 0
      nt = call vget VNTOK
      v = call tv 0
      if eq v K_RET
        if eq nt 1
          good = 1
        end
        if eq nt 2
          kv = call eopk 1 np
          xv = call vget VOV
          if ge kv 0
            good = 1
          end
        end
      end
    end
  end
  if ne good 0
    good = 0
    ok = call nextline
    if ne ok 0
      nt = call vget VNTOK
      v = call tv 0
      if eq nt 1
        if eq v K_END
          good = 1
        end
      end
    end
  end
  if ne good 0
    ; cmp a, b ; jncc over ; [mov rax, v] ; ret ; over:
    call aluk 7 ra kb xb
    c = sub c 16
    c = xor c 1
    at = call jshort c
    if ge kv 0
      call ldopk kv xv 0
    end
    call e1 195
    call patch8 at
  end
  call vset VPOS back
  ln = sub ln 1
  call vset VLINE ln
  ok = call nextline
endfn

fn beginfn !os
  inf = call vget VINFN
  if ne inf 0
    call die 32
  end
  a = call tstart 1
  n = call tlen 1
  fi = call findfn a n
  call vset VCURFN fi
  h = call here
  call fset fi 2 h
  call ln_here
  call vset VNDEAD 0
  fk = call fget fi 8
  call prescan
  call pickregs fk
  if eq fk 0
    call earlyexit
  end
  um = call vget VUMASK
  ns = popcnt um
  call vset VNLOC 0
  call vset VNSLOT ns
  call vset VMAXS ns
  call vset VNTRP 0
  call vset VINST 0
  call vset VNBLK 0
  call vset VLAST 0
  call vset VINFN 1
  if ne fk 0
    if eq fk 1
      call e1 106
      call e1 0
    end
    call e1 80
    call e1 81
    call e1 82
    call e1 83
    call e1 85
    call e1 86
    call e1 87
    for j 0 8
      call e1 65
      x = add 80 j
      call e1 x
    end
  end
  call e1 85
  call e3 72 137 229
  call e3 72 129 236
  fp = call here
  call vset VFRAME fp
  call e4 0
  ; stack check: cmp rsp, [DATAVA] ; jae ok ; ud2
  db = call vget VDBASE
  call abs32op 72 59 36 37 5 db
  call skipud 131
  call saveregs 137
  call putargs
  st = call vget VASTA
  if eq st 4
    call accstart
  end
endfn

; the arguments go to their homes in three steps, because a home can be another argument's register
fn putargs !os
  nt = call vget VNTOK
  for step 0 3
    rg = 0
    n = 0
    sl = 0
    ty = 0
    for i 2 nt
      col = call colon i
      if ge col 0
        if eq step 0
          ta = call tstart i
          tn = call tlen i
          ca = add ta col
          ca = add ca 1
          cn = sub tn col
          cn = sub cn 1
          pv = call pack ca cn
          ty = 0
          if eq pv K_BUF
            ty = 1
          end
          sl = call declare ta col ty
        else
          sl = call lget n 2
          ty = call lget n 3
        end
        r = call argreg rg
        call putarg step r sl
        rg = add rg 1
        if ne ty 0
          r = call argreg rg
          sl = add sl 1
          call putarg step r sl
          rg = add rg 1
        end
        n = add n 1
      end
    end
  end
endfn

; argument register r to slot sl. Pass 0: into memory, or a register no argument arrives in, or in memory for now;
; pass 1: from memory into a register an argument arrived in; pass 2: the shifted lengths
fn putarg step:i64 r:i64 sl:i64
  h = call sget sl 0
  h = sub h 1
  late = 0
  if ge h 6
    if le h 9
      if ne h r
        late = 1
      end
    end
  end
  if eq step 0
    if lt h 0
      call slotop 137 r sl
    else
      if eq late 0
        call movrr h r
      else
        call slotop 137 r sl
      end
    end
  end
  if eq step 1
    if ne late 0
      call slotop 139 h sl
    end
  end
  if eq step 2
    d = call sget sl 1
    if ne d 0
      if lt h 0
        call slotop 139 0 sl
        h = 0
      end
      call derive h sl
    end
  end
endfn

; save (op 0x89) or restore (0x8B) the callee-saved registers this function uses: slots 0, 1, ...
fn saveregs op:i64
  m = call vget VUMASK
  n = 0
  for j 0 16
    x = shr m j
    x = and x 1
    if ne x 0
      call slotop op j n
      n = add n 1
    end
  end
endfn

