; ---------------------------------------------------------------- machine code
fn e1 x:i64
  o = static OUT
  n = call vget VCODE
  st8 o n x
  n = add n 1
  call vset VCODE n
endfn

fn e4 x:i64
  call e1 x
  y = shr x 8
  call e1 y
  y = shr x 16
  call e1 y
  y = shr x 24
  call e1 y
endfn

fn e8 x:i64
  call e4 x
  y = shr x 32
  call e4 y
endfn

fn e3 a:i64 b:i64 c:i64
  call e1 a
  call e1 b
  call e1 c
endfn

fn put16 at:i64 x:i64
  o = static OUT
  w = slice o at 2
  st16 w 0 x
endfn

fn put32 at:i64 x:i64
  o = static OUT
  w = slice o at 4
  st32 w 0 x
endfn

fn put64 at:i64 x:i64
  o = static OUT
  w = slice o at 8
  st64 w 0 x
endfn

fn here -> i64
  r = call vget VCODE
  ret r
endfn

; OP reg, [rbp - 8*(slot+1)]   (op 0x8B load, 0x89 store, 0x03 add ...)
fn slotop op:i64 reg:i64 slot:i64
  rx = 72
  if uge reg 8
    rx = 76
  end
  call e1 rx
  call e1 op
  call slotrm reg slot
endfn

fn slotrm reg:i64 slot:i64
  r7 = and reg 7
  m = shl r7 3
  d = add slot 1
  d = mul d -8
  if lt slot 16
    m = or m 69
    call e1 m
    call e1 d
  else
    m = or m 133
    call e1 m
    call e4 d
  end
endfn

; OP rm, reg   both registers (op 0x01 add, 0x29 sub, 0x39 cmp, 0x85 test, 0x89 mov ...)
fn rrop op:i64 rm:i64 reg:i64
  rx = shr reg 3
  rx = mul rx 4
  h = shr rm 3
  rx = add rx h
  rx = add rx 72
  call e1 rx
  call e1 op
  call rrmod rm reg
endfn

fn rrmod rm:i64 reg:i64
  m = and reg 7
  m = mul m 8
  h = and rm 7
  m = add m h
  m = add m 192
  call e1 m
endfn

fn movrr d:i64 a:i64
  if ne d a
    call rrop 137 d a
  end
endfn

; 1 when x is a sign-extended 32-bit value
fn fits32 x:i64 -> i64
  y = shl x 32
  y = sar y 32
  r = 0
  if eq x y
    r = 1
  end
  ret r
endfn

; OP reg, imm   (ext 0 add, 1 or, 4 and, 5 sub, 6 xor, 7 cmp); x fits in 32 bits
fn riop ext:i64 reg:i64 x:i64
  rx = shr reg 3
  rx = add rx 72
  call e1 rx
  y = add x 128
  if ult y 256
    call e1 131
    call rrmod reg ext
    call e1 x
  else
    call e1 129
    call rrmod reg ext
    call e4 x
  end
endfn

; shift or rotate reg by a constant   (ext 0 rol, 1 ror, 4 shl, 5 shr, 7 sar)
fn shiftimm ext:i64 reg:i64 n:i64
  n = and n 63
  if ne n 0
    rx = shr reg 3
    rx = add rx 72
    call e1 rx
    call e1 193
    call rrmod reg ext
    call e1 n
  end
endfn

; mov reg32, reg32: keeps the low half, clears the high one
fn low32 reg:i64
  if uge reg 8
    call e1 69
  end
  call e1 137
  call rrmod reg reg
endfn

; the same for 64 bits (wide 8) or for the low 32 bits (wide 0), where a count of 0 still clears the high half
fn shiftimm2 ext:i64 reg:i64 n:i64 wide:i64
  if ne wide 0
    call shiftimm ext reg n
  else
    n = and n 31
    if eq n 0
      call low32 reg
    else
      rx = shr reg 3
      rx = add rx 64
      call e1 rx
      call e1 193
      call rrmod reg ext
      call e1 n
    end
  end
endfn

; what a slot is: f_ 0 its register + 1, 1 registers + 1 holding length >> 1, 2, 3 (one byte each), 2 constant flag, 3 constant value
fn sget slot:i64 f_:i64 -> i64
  l = static SLT
  i = mul slot 4
  i = add i f_
  r = ld64 l i
  ret r
endfn

fn sset slot:i64 f_:i64 x:i64
  l = static SLT
  i = mul slot 4
  i = add i f_
  st64 l i x
endfn

fn ldslot reg:i64 slot:i64
  c = call sget slot 2
  if ne c 0
    x = call sget slot 3
    call ldimm reg x
  else
    h = call sget slot 0
    if ne h 0
      h = sub h 1
      call movrr reg h
    else
      call slotop 139 reg slot
    end
  end
endfn

fn stslot reg:i64 slot:i64
  c = call sget slot 2
  if eq c 0
    h = call sget slot 0
    if ne h 0
      h = sub h 1
      call movrr h reg
    else
      call slotop 137 reg slot
    end
    call derive reg slot
  end
endfn

; a buf's length was just written from reg: refresh the registers that hold it shifted (element counts)
fn derive reg:i64 slot:i64
  d = call sget slot 1
  if ne d 0
    for k 1 4
      n = sub k 1
      n = mul n 8
      p = shr d n
      p = and p 255
      if ne p 0
        p = sub p 1
        call movrr p reg
        call shiftimm 5 p k
      end
    end
  end
endfn

fn ldimm reg:i64 x:i64
  h = shr reg 3
  r7 = and reg 7
  hi = shr x 32
  if eq x 0
    if ne h 0
      call e1 69
    end
    call e1 49
    call rrmod reg reg
  else
    if eq hi 0
      if ne h 0
        call e1 65
      end
      op = add r7 184
      call e1 op
      call e4 x
    else
      rx = add h 72
      call e1 rx
      f = call fits32 x
      if ne f 0
        call e1 199
        call rrmod reg 0
        call e4 x
      else
        op = add r7 184
        call e1 op
        call e8 x
      end
    end
  end
endfn

; integer operand token i: 0 a constant, 1 in a register, 2 in a slot; VOV holds the value, register or slot
fn opk i:i64 -> i64 !os
  j = call findloc i
  r = 0
  x = 0
  if ge j 0
    t = call lget j 3
    if ne t 0
      call die 10
    end
    s = call lget j 2
    c = call sget s 2
    if ne c 0
      x = call sget s 3
    else
      x = call sget s 0
      r = 1
      if eq x 0
        r = 2
        x = s
      else
        x = sub x 1
      end
    end
    call vset VOV x
  else
    x = call cval i
    call vset VOV x
  end
  ret r
endfn

fn ldopk k:i64 x:i64 reg:i64
  if eq k 0
    call ldimm reg x
  end
  if eq k 1
    call movrr reg x
  end
  if eq k 2
    call slotop 139 reg x
  end
endfn

; reg = reg OP operand (k, x); uses rcx for a wide constant
fn aluk ext:i64 reg:i64 k:i64 x:i64
  o8 = mul ext 8
  if eq k 0
    f = call fits32 x
    if ne f 0
      z = or ext x
      if eq ext 7
        z = x
      end
      if eq ext 4
        z = 1
      end
      if eq z 0
        ; add 0 (nothing to do), or for cmp: test reg, reg
        if eq ext 7
          call rrop 133 reg reg
        end
      else
        call riop ext reg x
      end
    else
      z = 0
      if eq ext 4
        if eq x 0xffffffff
          z = 1
        end
      end
      if ne z 0
        call low32 reg
      else
        call ldimm 1 x
        o8 = add o8 1
        call rrop o8 reg 1
      end
    end
  end
  if eq k 1
    o8 = add o8 1
    call rrop o8 reg x
  end
  if eq k 2
    o8 = add o8 3
    call slotop o8 reg x
  end
endfn

; integer operand token i -> register
fn opnd i:i64 reg:i64 !os
  k = call opk i
  x = call vget VOV
  call ldopk k x reg
endfn

; condition token -> second byte of the near jcc (0x80 | cc)
fn ccode i:i64 -> i64 !os
  r = call ccode0 i
  if eq r 0
    call die 11
  end
  ret r
endfn

; the same, 0 when token i is no comparison
fn ccode0 i:i64 -> i64
  v = call tv i
  r = 0
  if eq v K_EQ
    r = 132
  end
  if eq v K_NE
    r = 133
  end
  if eq v K_LT
    r = 140
  end
  if eq v K_GE
    r = 141
  end
  if eq v K_LE
    r = 142
  end
  if eq v K_GT
    r = 143
  end
  if eq v K_ULT
    r = 130
  end
  if eq v K_UGE
    r = 131
  end
  if eq v K_ULE
    r = 134
  end
  if eq v K_UGT
    r = 135
  end
  ret r
endfn

; cmp a, b   (tokens) -> flags
fn cmpab ia:i64 ib:i64 !os
  k = call opk ia
  x = call vget VOV
  r = 0
  if eq k 1
    r = x
  else
    call ldopk k x 0
  end
  k = call opk ib
  x = call vget VOV
  call aluk 7 r k x
endfn

; near jcc with a 32-bit hole; returns the hole's position
fn jccnear c:i64 -> i64
  call e1 15
  call e1 c
  p = call here
  call e4 0
  ret p
endfn

fn jmpnear -> i64
  call e1 233
  p = call here
  call e4 0
  ret p
endfn

fn patch at:i64 to:i64
  d = add at 4
  d = sub to d
  call put32 at d
endfn

; trap unless near-cc c holds: the ud2 sits after the function's code, one for each check, so the usual path has no taken jump
fn skipud c:i64
  n = call vget VNTRP
  if uge n 16384
    call skipin c
  else
    c = xor c 1
    p = call jccnear c
    l = static TRP
    st64 l n p
    call ln_trap n
    n = add n 1
    call vset VNTRP n
  end
endfn

fn traps
  l = static TRP
  k = call vget VNTRP
  for j 0 k
    p = ld64 l j
    h = call here
    call patch p h
    call ln_trapat j
    call ud2
  end
  call vset VNTRP 0
endfn

; the same with the ud2 in place
fn skipin c:i64
  s = and c 15
  s = or s 112
  call e1 s
  call e1 2
  call e1 15
  call e1 11
endfn

fn ud2
  call e1 15
  call e1 11
endfn

