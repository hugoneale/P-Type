; ---------------------------------------------------------------- pass 2, the rest: operations and statements
fn divop v:i64 -> i64
  r = 1
  sg = 0
  if eq v K_DIV
    sg = 1
  end
  if eq v K_REM
    sg = 1
  end
  un = 0
  if eq v K_UDIV
    un = 1
  end
  if eq v K_UREM
    un = 1
  end
  if eq sg 0
    if eq un 0
      r = 0
    end
  end
  if ne r 0
    call e3 72 133 201
    call skipud 133
    ; both below 2^32: the short divide, several times faster on many processors
    call rrop 137 2 0
    call rrop 9 2 1
    call shiftimm 5 2 32
    slow = call jshort 117
    call e1 247
    call e1 241
    isrem = 0
    if eq v K_REM
      isrem = 1
    end
    if eq v K_UREM
      isrem = 1
    end
    if ne isrem 0
      call e1 137
      call e1 208
    end
    quick = call jshort 235
    call patch8 slow
    if ne sg 0
      ; cmp rcx, -1 ; jne gen ; (div: neg rax | rem: xor eax,eax) ; jmp done ; gen: cqo ; idiv rcx ; [rem: mov rax, rdx]
      call e3 72 131 249
      call e1 255
      call e1 117
      call e1 5
      if eq v K_DIV
        call e3 72 247 216
      else
        call e3 49 192 144
      end
      call e1 235
      if eq v K_DIV
        call e1 5
      else
        call e1 8
      end
      call e1 72
      call e1 153
      call e3 72 247 249
      if eq v K_REM
        call e3 72 137 208
      end
    else
      call e1 49
      call e1 210
      call e3 72 247 241
      if eq v K_UREM
        call e3 72 137 208
      end
    end
    call patch8 quick
  end
  ret r
endfn

fn unop v:i64 -> i64
  r = 1
  if eq v K_BSWAP32
    call e1 15
    call e1 200
  else
    if eq v K_BSWAP64
      call e3 72 15 200
    else
      if eq v K_POPCNT
        call e1 243
        call e1 72
        call e3 15 184 192
      else
        r = 0
      end
    end
  end
  ret r
endfn

; x = ...  statements
fn assign !os
  nt = call vget VNTOK
  v = call tv 2
  ; a vector operation that gives a value (done holds its code for a moment: one more name here is one too many for the reference)
  done = call vec_of v
  if ne done 0
    call vec_stmt done 3
    d = call target 0 0
    call stslot 0 d
    done = 1
  end
  if eq v K_CALL
    call docall 3 1
    done = 1
  end
  if eq v K_SYSCALL
    call dosys 3
    d = call target 0 0
    call stslot 0 d
    done = 1
  end
  if eq v K_LEN
    sl = call bufslot 3
    sl = add sl 1
    call ldslot 0 sl
    d = call target 0 0
    call stslot 0 d
    done = 1
  end
  if eq v K_SLICE
    if ne nt 6
      call die 51
    end
    sl = call bufslot 3
    call opnd 4 1
    call opnd 5 2
    l1 = add sl 1
    call ldslot 0 l1
    call e3 72 57 193
    call skipud 134
    call e3 72 41 200
    call e3 72 57 194
    call skipud 134
    call ldslot 0 sl
    call e3 72 1 200
    d = call target 0 1
    call stslot 0 d
    d = add d 1
    call stslot 2 d
    done = 1
  end
  isst = 0
  if eq v K_STATIC
    isst = 1
  end
  if eq v K_MMIO
    isst = 2
  end
  if ne isst 0
    j = call findsta 3
    if lt j 0
      call die 52
    end
    mk = static MKIND
    kind = ld8 mk j
    kind = add kind 1
    if ne kind isst
      call die 52
    end
    if eq isst 2
      call needcap K_HW
    end
    c = static STA
    b = mul j 4
    b = add b 2
    ad = ld64 c b
    b = add b 1
    sz = ld64 c b
    d = call target 0 1
    call setslot d 0 ad
    d = add d 1
    call setslot d 0 sz
    x = call sget d 1
    if ne x 0
      call ldslot 0 d
      call derive 0 d
    end
    done = 1
  end
  if eq v K_INB
    call portin v
    done = 1
  end
  if eq v K_INW
    call portin v
    done = 1
  end
  if eq v K_INL
    call portin v
    done = 1
  end
  if eq v K_RDTSC
    if ne nt 3
      call die 49
    end
    call needcap K_HW
    call e1 15
    call e1 49
    call e1 72
    call e3 193 226 32
    call e3 72 9 208
    d = call target 0 0
    call stslot 0 d
    done = 1
  end
  if eq done 0
    done = call hwval v nt
  end
  if eq done 0
    k = call wshift v
    isld = 0
    if eq v K_LD8
      isld = 1
    end
    if ne k 0
      if ne v K_ST16
        if ne v K_ST32
          if ne v K_ST64
            isld = 1
          end
        end
      end
    end
    if ne isld 0
      if ne nt 5
        call die 53
      end
      sl = call bufslot 3
      call access sl 4 k
      d = call target 0 0
      dr = call sget d 0
      if ne dr 0
        dr = sub dr 1
      end
      if eq k 0
        call memop 0 0 15 182 dr 0
      end
      if eq k 1
        call memop 0 0 15 183 dr 1
      end
      if eq k 2
        call memop 0 0 0 139 dr 2
      end
      if eq k 3
        call memop 0 8 0 139 dr 3
      end
      if eq dr 0
        call stslot 0 d
      end
      done = 1
    end
  end
  if eq done 0
    if eq nt 5
      done = call arith v
      if eq done 0
        call opnd 3 0
        call opnd 4 1
        ok = call binop v
        if eq ok 0
          ok = call fbinop v
        end
        if eq ok 0
          call die 54
        end
        d = call target 0 0
        call stslot 0 d
      end
      done = 1
    end
  end
  if eq done 0
    if eq nt 4
      call opnd 3 0
      ok = call unop v
      if eq ok 0
        ok = call funop v
      end
      if eq ok 0
        call die 55
      end
      d = call target 0 0
      call stslot 0 d
      done = 1
    end
  end
  if eq done 0
    if ne nt 3
      call die 56
    end
    j = call findloc 2
    if ge j 0
      t = call lget j 3
      if ne t 0
        call die 57
      end
    end
    k = call opk 2
    x = call vget VOV
    d = call target 0 0
    call setslot d k x
  end
endfn

fn store v:i64 !os
  nt = call vget VNTOK
  if ne nt 4
    call die 58
  end
  k = call wshift v
  kv = call opk 3
  r = call vget VOV
  imm = 0
  if eq kv 0
    ; a constant goes into the instruction (not for 16 bits, where that form is slow to decode)
    imm = 1
    if eq k 1
      imm = 0
    end
    if eq k 3
      imm = call fits32 r
    end
  end
  if ne imm 0
    sl = call bufslot 1
    call access sl 2 k
    if eq k 0
      call memop 0 0 0 198 0 0
      call e1 r
    end
    if eq k 2
      call memop 0 0 0 199 0 2
      call e4 r
    end
    if eq k 3
      call memop 0 8 0 199 0 3
      call e4 r
    end
    ret
  end
  if ne kv 1
    call ldopk kv r 2
    r = 2
  end
  sl = call bufslot 1
  call access sl 2 k
  if eq k 0
    call memop 0 0 0 136 r 0
  end
  if eq k 1
    call memop 102 0 0 137 r 1
  end
  if eq k 2
    call memop 0 0 0 137 r 2
  end
  if eq k 3
    call memop 0 8 0 137 r 3
  end
endfn

fn blockend !os
  k = call vget VNBLK
  if eq k 0
    call die 60
  end
  k = sub k 1
  kind = call bget k 0
  a = call bget k 2
  h = call here
  if ule kind 2
    call patch a h
  end
  if uge kind 3
    lp = call vget VLOOPS
    lp = sub lp 1
    call vset VLOOPS lp
    if eq kind 4
      sl = call bget k 3
      st_ = call bget k 4
      r = call sget sl 0
      if ne r 0
        r = sub r 1
        call aluk 0 r 0 st_
      else
        call ldslot 0 sl
        call aluk 0 0 0 st_
        call stslot 0 sl
      end
    end
    nl = call bget k 1
    call bury nl
    call vset VNLOC nl
    top = call bget k 5
    if eq top 0
      call e1 233
      h = call here
      h = add h 4
      d = sub a h
      call e4 d
    else
      call backcond k
      call cmpab 30 31
      c = 130
      if eq kind 3
        c = call ccode 29
        x = call bget k 4
        c = xor c x
      end
      call jccback c top
    end
    h = call here
    call patchbrk k h
  end
  nl = call bget k 1
  call bury nl
  call vset VNLOC nl
  ns = call bget k 12
  call vset VNSLOT ns
  call vset VNBLK k
endfn

fn stmt !os
  nt = call vget VNTOK
  x = call acctail nt
  if ne x 0
    ret
  end
  v = call tv 0
  last = 0
  h = 0
  if ugt nt 1
    v1 = call tv 1
    if eq v1 K_ASSIGN
      call assign
      h = 1
    end
  end
  if eq h 0
    if eq v K_RET
      fi = call vget VCURFN
      rt = call fget fi 5
      if eq nt 2
        if eq rt 0
          call die 61
        end
      else
        if ne rt 0
          call die 62
        end
      end
      lv = call vget VLVL
      if ne lv 0
        call inlineret nt
      else
        if eq nt 2
          call opnd 1 0
        end
        st = call vget VASTA
        if eq st 4
          call accadd
        end
        call emitret
      end
      last = 1
      h = 1
    end
  end
  if eq h 0
    if eq v K_TRAP
      call ud2
      last = 1
      h = 1
    end
  end
  if eq h 0
    if eq v K_IF
      if ne nt 4
        call die 63
      end
      b = call innerloop
      top = 0
      if ge b 0
        ; the first thing in a plain `loop`?
        x = call vget VNBLK
        x = sub x 1
        if eq x b
          kind = call bget b 0
          if eq kind 3
            x = call bget b 5
            if eq x 0
              x = call bget b 2
              hh = call here
              if eq x hh
                top = 1
              end
            end
          end
        end
      end
      call cmpab 2 3
      c = call ccode 1
      p = call jccnear c
      brk = 0
      if ge b 0
        brk = call onlybreak
      end
      if ne brk 0
        ; if ... / break / end: one jump out of the loop. At the top of a `loop` this is a `while` the other way round
        call addbrk b p
        if ne top 0
          call backcond2 b
        end
      else
        ; the jump was written for `break`; turn it round
        c = xor c 1
        call setcc p c
        x = call bpush 1 p
      end
      h = 1
    end
  end
  if eq h 0
    if eq v K_ELSE
      k = call vget VNBLK
      if eq k 0
        call die 64
      end
      k = sub k 1
      kind = call bget k 0
      if ne kind 1
        call die 64
      end
      p = call jmpnear
      a = call bget k 2
      hh = call here
      call patch a hh
      call bset k 0 2
      call bset k 2 p
      nl = call bget k 1
      call vset VNLOC nl
      ns = call bget k 12
      call vset VNSLOT ns
      h = 1
    end
  end
  if eq h 0
    if eq v K_END
      call blockend
      h = 1
    end
  end
  if eq h 0
    if eq v K_LOOP
      hh = call here
      x = call bpush 3 hh
      h = 1
    end
  end
  if eq h 0
    if eq v K_WHILE
      if ne nt 4
        call die 65
      end
      hh = call here
      b = call bpush 3 hh
      call cmpab 2 3
      c = call ccode 1
      c = xor c 1
      p = call jccnear c
      call addbrk b p
      call keepcond b 1 2
      h = 1
    end
  end
  if eq h 0
    if eq v K_FOR
      if ult nt 4
        call die 66
      end
      if ugt nt 5
        call die 66
      end
      k = call opk 2
      x = call vget VOV
      sl = call target 1 0
      call setslot sl k x
      stp = 1
      if eq nt 5
        stp = call cval 4
      end
      hh = call here
      b = call bpush 4 hh
      call bset b 3 sl
      call bset b 4 stp
      call cmpab 1 3
      p = call jccnear 131
      call addbrk b p
      call keepcond b 0 1
      a = call tstart 3
      call bset b 10 a
      a = call tlen 3
      call bset b 11 a
      h = 1
    end
  end
  if eq h 0
    if eq v K_BREAK
      b = call innerloop
      if lt b 0
        call die 67
      end
      p = call jmpnear
      call addbrk b p
      h = 1
    end
  end
  if eq h 0
    if eq v K_CONT
      b = call innerloop
      if lt b 0
        call die 68
      end
      kind = call bget b 0
      if ne kind 3
        call die 68
      end
      a = call bget b 2
      call e1 233
      hh = call here
      hh = add hh 4
      d = sub a hh
      call e4 d
      h = 1
    end
  end
  if eq h 0
    if eq v K_ASSERT
      if ne nt 4
        call die 69
      end
      call cmpab 2 3
      c = call ccode 1
      call skipin c
      h = 1
    end
  end
  if eq h 0
    if eq v K_CALL
      call docall 1 0
      h = 1
    end
  end
  if eq h 0
    vc = call vec_of v
    if ne vc 0
      call vec_stmt vc 1
      h = 1
    end
  end
  if eq h 0
    if eq v K_SYSCALL
      call dosys 1
      h = 1
    end
  end
  if eq h 0
    if eq v K_OUTB
      call portout v
      h = 1
    end
    if eq v K_OUTW
      call portout v
      h = 1
    end
    if eq v K_OUTL
      call portout v
      h = 1
    end
  end
  if eq h 0
    if eq nt 1
      h = call sysop v
    end
  end
  if eq h 0
    h = call hwstmt v nt
  end
  if eq h 0
    if eq v K_ST8
      call store v
      h = 1
    end
  end
  if eq h 0
    k = call wshift v
    if ne k 0
      call store v
      h = 1
    end
  end
  if eq h 0
    call die 70
  end
  nb = call vget VNBLK
  if ne nb 0
    last = 0
  end
  call vset VLAST last
endfn

