; class of a binary operation: ext | 16 for add or and sub xor, 32 for mul, ext | 64 for shifts, 128 udiv, 129 urem, 130 div, 131 rem; 0 none
fn opclass v:i64 -> i64
  r = 0
  if eq v K_ADD
    r = 16
  end
  if eq v K_OR
    r = 17
  end
  if eq v K_AND
    r = 20
  end
  if eq v K_SUB
    r = 21
  end
  if eq v K_XOR
    r = 22
  end
  if eq v K_MUL
    r = 32
  end
  if eq v K_ROTL
    r = 64
  end
  if eq v K_ROTR
    r = 65
  end
  if eq v K_ROTL32
    r = 72
  end
  if eq v K_ROTR32
    r = 73
  end
  if eq v K_SHL
    r = 68
  end
  if eq v K_SHR
    r = 69
  end
  if eq v K_SAR
    r = 71
  end
  if eq v K_UDIV
    r = 128
  end
  if eq v K_UREM
    r = 129
  end
  if eq v K_DIV
    r = 130
  end
  if eq v K_REM
    r = 131
  end
  ret r
endfn

fn log2 x:i64 -> i64
  r = -1
  p = popcnt x
  if eq p 1
    y = sub x 1
    r = popcnt y
  end
  ret r
endfn

; x = OP a b with the result made in x's own register when it has one; 0 when v is left to `binop`
fn arith v:i64 -> i64 !os
  cl = call opclass v
  if eq cl 0
    ret 0
  end
  ka = call opk 3
  xa = call vget VOV
  kb = call opk 4
  xb = call vget VOV
  ext = and cl 7
  if uge cl 128
    if ne kb 0
      ret 0
    end
    if le xb 1
      ret 0
    end
    lg = call log2 xb
    if ge lg 0
      if eq cl 128
        cl = 69
        ext = 5
        xb = lg
      end
      if eq cl 129
        if le lg 31
          cl = 20
          ext = 4
          xb = sub xb 1
        end
      end
    end
  end
  if uge cl 128
    if ugt xb 0x7fffffff
      ret 0
    end
    call ldopk ka xa 0
    call divconst v cl xb
    d = call target 0 0
    call stslot 0 d
    ret 1
  end
  comm = 0
  if le cl 32
    comm = 1
    if eq cl 21
      comm = 0
    end
  end
  d = call target 0 0
  dr = call sget d 0
  dr = sub dr 1
  if lt dr 0
    dr = 0
  end
  if ne comm 0
    swap = 0
    if eq ka 0
      swap = 1
    end
    if eq kb 1
      if eq xb dr
        swap = 1
      end
    end
    if ne swap 0
      t = ka
      ka = kb
      kb = t
      t = xa
      xa = xb
      xb = t
    end
  end
  w = dr
  if uge cl 64
    ; shifts: a variable count goes through cl. The 32-bit rotations work on the low half and clear the high one.
    wide = 8
    if uge cl 72
      wide = 0
    end
    if ne kb 0
      call ldopk kb xb 1
    end
    call ldopk ka xa w
    if eq kb 0
      call shiftimm2 ext w xb wide
    else
      rx = shr w 3
      rx = add rx 64
      rx = add rx wide
      call e1 rx
      call e1 211
      call rrmod w ext
    end
  else
    if eq kb 1
      if eq xb w
        ; the second operand is the target itself and the order matters (or both are)
        w = 0
      end
    end
    if eq cl 32
      call mulk w ka xa kb xb
    else
      x = call lea3 cl w ka xa kb xb
      if eq x 0
        call ldopk ka xa w
        call aluk ext w kb xb
      end
    end
  end
  if ne w dr
    call movrr dr w
  end
  if eq dr 0
    call stslot 0 d
  end
  ret 1
endfn

; w = a + b or a - constant in one instruction (lea) when a is a register other than w; 0 when it is not done
fn lea3 cl:i64 w:i64 ka:i64 xa:i64 kb:i64 xb:i64 -> i64
  if ne ka 1
    ret 0
  end
  if eq xa w
    ret 0
  end
  if eq kb 2
    ret 0
  end
  ix = -1
  d = 0
  if eq kb 1
    if ne cl 16
      ret 0
    end
    ix = xb
    ; r13 as the base would need a displacement
    x = and xa 7
    if eq x 5
      ix = xa
      xa = xb
    end
  else
    d = xb
    if eq cl 21
      d = sub 0 xb
    else
      if ne cl 16
        ret 0
      end
    end
    x = call fits32 d
    if eq x 0
      ret 0
    end
    if eq d 0
      ret 0
    end
  end
  call vset VBAS xa
  call vset VIDX ix
  call vset VDSP d
  call memop 0 8 0 141 w 0
  ret 1
endfn

; w = (ka, xa) * (kb, xb); w is not the second operand
fn mulk w:i64 ka:i64 xa:i64 kb:i64 xb:i64
  lg = -1
  f = 0
  if eq kb 0
    lg = call log2 xb
    f = call fits32 xb
  end
  if ge lg 0
    call ldopk ka xa w
    call shiftimm 4 w lg
  else
    if ne f 0
      if ne ka 1
        call ldopk ka xa w
        xa = w
      end
      ; imul w, xa, imm32
      rx = shr w 3
      rx = mul rx 4
      h = shr xa 3
      rx = add rx h
      rx = add rx 72
      call e1 rx
      call e1 105
      call rrmod xa w
      call e4 xb
    else
      call ldopk ka xa w
      if ne kb 1
        call ldopk kb xb 1
        xb = 1
      end
      rx = shr w 3
      rx = mul rx 4
      h = shr xb 3
      rx = add rx h
      rx = add rx 72
      call e1 rx
      call e1 15
      call e1 175
      call rrmod xb w
    end
  end
endfn

fn patch8 at:i64
  o = static OUT
  h = call here
  d = sub h at
  d = sub d 1
  st8 o at d
endfn

; jump with an 8-bit distance (op 0x75 jne, 0xEB jmp); its hole
fn jshort op:i64 -> i64
  call e1 op
  p = call here
  call e1 0
  ret p
endfn

; rax = rax / d or rax % d for a constant 1 < d < 2^31. A number below 2^32 takes a multiply by 2^64 / d rounded up (exact there,
; because x * d < 2^64), anything else the divide instruction.
fn divconst v:i64 cl:i64 d:i64
  isrem = and cl 1
  call rrop 137 2 0
  call shiftimm 5 2 32
  slow = call jshort 117
  if ne isrem 0
    call rrop 137 1 0
  end
  m = udiv -1 d
  m = add m 1
  call ldimm 2 m
  call e3 72 247 226
  if eq isrem 0
    call rrop 137 0 2
  else
    call e3 72 105 210
    call e4 d
    call rrop 41 1 2
    call rrop 137 0 1
  end
  done = call jshort 235
  call patch8 slow
  call ldimm 1 d
  ok = call divop v
  call patch8 done
endfn

; rax = rax OP rcx for binary ALU keyword v; 0 if v is not one
fn binop v:i64 -> i64
  r = 1
  if eq v K_ADD
    call e3 72 1 200
  else
  if eq v K_SUB
    call e3 72 41 200
  else
  if eq v K_AND
    call e3 72 33 200
  else
  if eq v K_OR
    call e3 72 9 200
  else
  if eq v K_XOR
    call e3 72 49 200
  else
  if eq v K_MUL
    call e1 72
    call e3 15 175 193
  else
  if eq v K_SHL
    call e3 72 211 224
  else
  if eq v K_SHR
    call e3 72 211 232
  else
  if eq v K_SAR
    call e3 72 211 248
  else
  if eq v K_ROTL
    call e3 72 211 192
  else
  if eq v K_ROTR
    call e3 72 211 200
  else
  if eq v K_ROTL32
    call e1 211
    call e1 192
  else
  if eq v K_ROTR32
    call e1 211
    call e1 200
  else
    r = call divop v
  end
  end
  end
  end
  end
  end
  end
  end
  end
  end
  end
  end
  end
  ret r
endfn

