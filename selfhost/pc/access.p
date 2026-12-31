; bounds check for an element access: rcx = index (from token ii), rax = ptr of buf slot sl; width shift k
fn bounds sl:i64 ii:i64 k:i64 !os
  call opnd ii 1
  l1 = add sl 1
  call ldslot 0 l1
  if ne k 0
    call e3 72 193 232
    call e1 k
  end
  call e3 72 57 193
  call skipud 130
  call ldslot 0 sl
endfn

fn wshift v:i64 -> i64
  r = 0
  if eq v K_LD16
    r = 1
  end
  if eq v K_LD32
    r = 2
  end
  if eq v K_LD64
    r = 3
  end
  if eq v K_ST16
    r = 1
  end
  if eq v K_ST32
    r = 2
  end
  if eq v K_ST64
    r = 3
  end
  ret r
endfn

; slot = operand (k, x)
fn setslot sl:i64 k:i64 x:i64
  c = call sget sl 2
  if eq c 0
    h = call sget sl 0
    if ne h 0
      h = sub h 1
      call ldopk k x h
    else
      if eq k 1
        call stslot x sl
      else
        call ldopk k x 0
        call stslot 0 sl
      end
    end
  end
endfn

; element access: check index token ii against buf slot sl (element size 1 << k) and leave the address in VBAS (register or -1),
; VIDX (register or -1, scaled) and VDSP. Uses rax and rcx.
fn access sl:i64 ii:i64 k:i64 !os
  ki = call opk ii
  xi = call vget VOV
  l1 = add sl 1
  lcon = call sget l1 2
  lval = call sget l1 3
  lreg = call sget l1 0
  lreg = sub lreg 1
  disp = 0
  ix = -1
  small = 0
  if eq ki 0
    if ult xi 0x4000000
      small = 1
    end
  end
  if ne small 0
    disp = shl xi k
    need = add xi 1
    need = shl need k
    if ne lcon 0
      if ugt need lval
        call ud2
      end
    else
      if ge lreg 0
        call riop 7 lreg need
      else
        ; cmp qword [slot], imm32
        call e1 72
        call e1 129
        call slotrm 7 l1
        call e4 need
      end
      call skipud 131
    end
  else
    ix = 1
    if eq ki 1
      ix = xi
    else
      call ldopk ki xi 1
    end
    if ne lcon 0
      lval = shr lval k
      call aluk 7 ix 0 lval
    else
      dr = 0
      if eq k 0
        if ge lreg 0
          call rrop 57 ix lreg
        else
          call slotop 59 ix l1
        end
      else
        dr = call sget l1 1
        n = sub k 1
        n = mul n 8
        dr = shr dr n
        dr = and dr 255
        if ne dr 0
          dr = sub dr 1
        else
          call ldslot 0 l1
          call shiftimm 5 0 k
        end
        call rrop 57 ix dr
      end
    end
    call skipud 130
  end
  bs = 0
  c = call sget sl 2
  if ne c 0
    x = call sget sl 3
    x = add x disp
    if ult x 0x7fffffff
      disp = x
      bs = -1
    else
      call ldslot 0 sl
    end
  else
    x = call sget sl 0
    if ne x 0
      bs = sub x 1
    else
      call ldslot 0 sl
    end
  end
  call vset VBAS bs
  call vset VIDX ix
  call vset VDSP disp
endfn

; the instruction for that address: rex bits rx (0 none, 8 wide), prefix byte p0 (0 none), opcode op0 (0 none) then op, register reg
fn memop p0:i64 rx:i64 op0:i64 op:i64 reg:i64 k:i64
  bs = call vget VBAS
  ix = call vget VIDX
  disp = call vget VDSP
  if ne p0 0
    call e1 p0
  end
  h = shr reg 3
  h = mul h 4
  rx = add rx h
  if ge ix 8
    rx = add rx 2
  end
  if ge bs 8
    rx = add rx 1
  end
  if eq op 136
    if ge reg 4
      rx = or rx 64
    end
  end
  if ne rx 0
    rx = or rx 64
    call e1 rx
  end
  if ne op0 0
    call e1 op0
  end
  call e1 op
  m = and reg 7
  m = mul m 8
  if lt bs 0
    ; [disp32] or [index * size + disp32]
    m = or m 4
    call e1 m
    sib = 37
    if ge ix 0
      sib = and ix 7
      sib = mul sib 8
      sib = or sib 5
      x = shl k 6
      sib = or sib x
    end
    call e1 sib
    call e4 disp
  else
    b7 = and bs 7
    wide = 0
    if ne disp 0
      wide = 2
      x = add disp 128
      if ult x 256
        wide = 1
      end
    else
      if eq b7 5
        wide = 1
      end
    end
    x = shl wide 6
    m = or m x
    sibq = 0
    if ge ix 0
      sibq = 1
    end
    if eq b7 4
      sibq = 1
    end
    if eq sibq 0
      m = or m b7
      call e1 m
    else
      m = or m 4
      call e1 m
      sib = 32
      if ge ix 0
        sib = and ix 7
        sib = mul sib 8
        x = shl k 6
        sib = or sib x
      end
      sib = or sib b7
      call e1 sib
    end
    if eq wide 1
      call e1 disp
    end
    if eq wide 2
      call e4 disp
    end
  end
endfn

