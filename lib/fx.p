; fx.p: the dP effects library, written in core P-Type.
; Blur, frost, Aero glass, liquid glass with refraction and dispersion, water caustics, glows, shadows, text.
; Integer only (no FPU or GPU needed), so it runs from the first instruction of a kernel. Compiles with the
; self-hosted compiler (bootstrap/pc-x86_64) and with the optimising Python toolchain.
; ---------------------------------------------------------------- state
; pixels are 0x00RRGGBB in 32-bit words (the byte order of VGA, VBE and most framebuffers)
const FX_W 0
const FX_H 1
const FX_RAD 2
const FX_BLUR 3
const FX_TINT 4
const FX_ALPHA 5
const FX_KIND 6
const FX_T 7
const FX_PASSES 8
const FX_RX 9
const FX_RY 10
const FX_RW 11
const FX_RH 12
const FX_RR 13
const FX_STR 14
const FX_SCALE 15
const FX_LIGHT 16
const FX_INK 17
const FX_OX 18
const FX_OY 19
const KIND_BLUR 0
const KIND_FROST 1
const KIND_AERO 2
const KIND_LIQUID 3
; FXA and FXB hold the blurred backdrop of one panel including its blur margin: (w + 2m) * (h + 2m) * 4 bytes, so 10 MiB fits a 1920x1080 panel (a maximised window)
static FXV 512
static FXA 10485760
static FXB 10485760
static FXSIN 8192
static FXFONT 1024

fn fxget k:i64 -> i64
  v = static FXV
  r = ld64 v k
  ret r
endfn

fn fxset k:i64 x:i64
  v = static FXV
  st64 v k x
endfn

; sine of a in 1/1024 turns, scaled to +-4096 (Bhaskara's approximation, all integer: no FPU needed at boot)
fn fx_init w:i64 h:i64
  call fxset FX_W w
  call fxset FX_H h
  call fxset FX_PASSES 3
  call fxset FX_SCALE 2
  call fxset FX_LIGHT 256
  s = static FXSIN
  for i 0 513
    a = sub 512 i
    a = mul a i
    n = mul a 65536
    d = mul a 4
    d = sub 1310720 d
    v = div n d
    st64 s i v
    j = add i 512
    j = and j 1023
    m = sub 0 v
    if ne i 512
      if ne i 0
        st64 s j m
      end
    end
  end
  call fx_font
endfn

fn fx_sin a:i64 -> i64
  s = static FXSIN
  i = and a 1023
  r = ld64 s i
  ret r
endfn

fn clamp x:i64 lo:i64 hi:i64 -> i64
  r = x
  if lt r lo
    r = lo
  end
  if gt r hi
    r = hi
  end
  ret r
endfn

fn iabs x:i64 -> i64
  r = x
  if lt r 0
    r = sub 0 r
  end
  ret r
endfn

; floor of the square root, one binary digit a round: starts at n's highest digit and has no jump that depends on a digit
fn isqrt n:i64 -> i64
  r = 0
  if le n 0
    ret 0
  end
  t = shr n 1
  y = or n t
  t = shr y 2
  y = or y t
  t = shr y 4
  y = or y t
  t = shr y 8
  y = or y t
  t = shr y 16
  y = or y t
  t = shr y 32
  y = or y t
  t = shr y 1
  b = sub y t
  t = and b 0x5555555555555555
  if eq t 0
    b = shr b 1
  end
  x = n
  while ne b 0
    t = add r b
    y = sub x t
    m = sar y 63
    r = shr r 1
    ; the digit is 1 (m = 0): take t away and set it; else (m = -1) leave both
    t = and t m
    x = add y t
    m = xor m -1
    t = and b m
    r = add r t
    b = shr b 2
  end
  ret r
endfn

; c1 + (c2 - c1) * a / 256 per channel, a in 0..256
fn mix c1:i64 c2:i64 a:i64 -> i64
  na = sub 256 a
  rb1 = and c1 0xff00ff
  rb2 = and c2 0xff00ff
  g1 = and c1 0xff00
  g2 = and c2 0xff00
  rb = mul rb1 na
  t = mul rb2 a
  rb = add rb t
  rb = shr rb 8
  rb = and rb 0xff00ff
  g = mul g1 na
  t = mul g2 a
  g = add g t
  g = shr g 8
  g = and g 0xff00
  r = or rb g
  ret r
endfn

; add v (may be negative) to every channel, saturating
fn addsat c:i64 v:i64 -> i64
  r = shr c 16
  r = and r 255
  r = add r v
  r = call clamp r 0 255
  g = shr c 8
  g = and g 255
  g = add g v
  g = call clamp g 0 255
  b = and c 255
  b = add b v
  b = call clamp b 0 255
  r = shl r 16
  g = shl g 8
  r = or r g
  r = or r b
  ret r
endfn

; add colour k scaled by a/256 to c, saturating per channel
fn addcol c:i64 k:i64 a:i64 -> i64
  r = shr c 16
  r = and r 255
  x = shr k 16
  x = and x 255
  x = mul x a
  x = shr x 8
  r = add r x
  if gt r 255
    r = 255
  end
  g = shr c 8
  g = and g 255
  x = shr k 8
  x = and x 255
  x = mul x a
  x = shr x 8
  g = add g x
  if gt g 255
    g = 255
  end
  b = and c 255
  x = and k 255
  x = mul x a
  x = shr x 8
  b = add b x
  if gt b 255
    b = 255
  end
  r = shl r 16
  g = shl g 8
  r = or r g
  r = or r b
  ret r
endfn

fn hash x:i64 y:i64 -> i64
  h = mul x 374761393
  t = mul y 668265263
  h = add h t
  t = shr h 13
  h = xor h t
  h = mul h 1274126177
  t = shr h 16
  h = xor h t
  h = and h 0xffff
  ret h
endfn

; ---------------------------------------------------------------- rounded rectangles
fn fx_rect x:i64 y:i64 w:i64 h:i64 rad:i64
  call fxset FX_RX x
  call fxset FX_RY y
  call fxset FX_RW w
  call fxset FX_RH h
  m = shr w 1
  n = shr h 1
  if gt rad m
    rad = m
  end
  if gt rad n
    rad = n
  end
  call fxset FX_RR rad
endfn

; signed distance from pixel centre (px,py) to the current rounded rect, in 1/16 px (negative inside)
; the distance from the middle of a round corner to the middle of the pixel m to the side and n down, in 1/16 px: it is the same for
; every box, so the roots are taken once. 96 x 96, 16 bits each
static FXSDT 18432
fn fx_sdt
  t = static FXSDT
  for n 0 96
    y = mul n 16
    y = add y 8
    y = mul y y
    row = mul n 96
    for m 0 96
      x = mul m 16
      x = add x 8
      x = mul x x
      x = add x y
      x = call isqrt x
      i = add row m
      st16 t i x
    end
  end
endfn
; the distance for m and n pixels beyond the middle of the nearest corner (negative: before it, where the edge is straight)
fn fx_sdmn m:i64 n:i64 r16:i64 -> i64
  a = or m n
  if ult a 96
    t = static FXSDT
    d = ld16 t 0
    if eq d 0
      call fx_sdt
    end
    a = mul n 96
    a = add a m
    d = ld16 t a
    d = sub d r16
    ret d
  end
  if ge m 0
    if ge n 0
      a = mul m 16
      a = add a 8
      a = mul a a
      b = mul n 16
      b = add b 8
      b = mul b b
      a = add a b
      d = call isqrt a
      d = sub d r16
      ret d
    end
  end
  d = m
  if gt n d
    d = n
  end
  d = mul d 16
  d = add d 8
  d = sub d r16
  ret d
endfn
fn sdf px:i64 py:i64 -> i64
  v = static FXV
  rr = ld64 v FX_RR
  rx = ld64 v FX_RX
  rw = ld64 v FX_RW
  m = sub px rx
  n = sub m rw
  n = add n rr
  m = sub rr m
  m = sub m 1
  if gt n m
    m = n
  end
  ry = ld64 v FX_RY
  rh = ld64 v FX_RH
  n = sub py ry
  t = sub n rh
  t = add t rr
  n = sub rr n
  n = sub n 1
  if gt t n
    n = t
  end
  r16 = mul rr 16
  d = call fx_sdmn m n r16
  ret d
endfn

; coverage 0..256 from a distance in 1/16 px (one pixel of anti-aliasing)
fn cover d:i64 -> i64
  c = sub 8 d
  c = call clamp c 0 16
  c = mul c 16
  ret c
endfn

; n pixels from pixel i on, all with colour col at opacity a (0..256). Two at a time: each channel has 16 bits to itself, so the
; products cannot carry into a neighbour, and the result is mix's to the bit
fn fx_blend fb:buf i:i64 n:i64 col:i64 a:i64
  if le n 0
    ret
  end
  if le a 0
    ret
  end
  e = add i n
  t = and i 1
  if ne t 0
    p = ld32 fb i
    p = call mix p col a
    st32 fb i p
    i = add i 1
  end
  na = sub 256 a
  rb = and col 0xff00ff
  t = shl rb 32
  rb = or rb t
  rb = mul rb a
  g = shr col 8
  g = and g 255
  t = shl g 32
  g = or g t
  g = mul g a
  i2 = shr i 1
  e2 = shr e 1
  if ge a 256
    rb = shr rb 8
    rb = or rb g
    for k i2 e2
      st64 fb k rb
    end
  else
    for k i2 e2
      p = ld64 fb k
      q = and p 0x00ff00ff00ff00ff
      q = mul q na
      q = add q rb
      q = shr q 8
      q = and q 0x00ff00ff00ff00ff
      p = shr p 8
      p = and p 0x000000ff000000ff
      p = mul p na
      p = add p g
      p = and p 0x0000ff000000ff00
      p = or p q
      st64 fb k p
    end
  end
  t = and e 1
  if ne t 0
    if ge e i
      e = sub e 1
      if ge e i
        p = ld32 fb e
        p = call mix p col a
        st32 fb e p
      end
    end
  end
endfn

; the pixels of row y where a corner of the current rect is, n rows beyond its middle; span = last + 1 << 16 | first,
; ca = opacity << 24 | colour
fn fx_arc fb:buf y:i64 n:i64 span:i64 ca:i64
  v = static FXV
  t = ld64 v FX_W
  y = mul y t
  t = ld64 v FX_RR
  r16 = mul t 16
  l = ld64 v FX_RX
  r = ld64 v FX_RW
  r = add r l
  r = sub r t
  l = add l t
  l = sub l 1
  col = and ca 0xffffff
  ca = shr ca 24
  xa = and span 65535
  span = shr span 16
  for x xa span
    m = sub l x
    t = sub x r
    if gt t m
      m = t
    end
    t = call fx_sdmn m n r16
    t = call cover t
    if gt t 0
      t = mul t ca
      t = shr t 8
      m = add y x
      p = ld32 fb m
      p = call mix p col t
      st32 fb m p
    end
  end
endfn

; solid rounded rect, colour col at opacity a (0..256)
fn fx_fill fb:buf col:i64 a:i64
  v = static FXV
  W = ld64 v FX_W
  rx = ld64 v FX_RX
  x0 = call clamp rx 0 W
  rw = ld64 v FX_RW
  t = add rx rw
  x1 = call clamp t 0 W
  rr = ld64 v FX_RR
  ; between the corners a row has one strength
  t = sub t rr
  lo = add rx rr
  lo = call clamp lo x0 x1
  hi = call clamp t lo x1
  ry = ld64 v FX_RY
  rh = ld64 v FX_RH
  t = ld64 v FX_H
  y0 = call clamp ry 0 t
  n = add ry rh
  y1 = call clamp n 0 t
  ca = shl a 24
  col = and col 0xffffff
  ca = or ca col
  for y y0 y1
    i = mul y W
    n = sub y ry
    t = sub n rh
    t = add t rr
    n = sub rr n
    n = sub n 1
    if gt t n
      n = t
    end
    if lt n 0
      ; the sides are straight here
      i = add i x0
      t = sub x1 x0
      call fx_blend fb i t col a
    else
      t = shl lo 16
      t = or t x0
      call fx_arc fb y n t ca
      t = shl x1 16
      t = or t hi
      call fx_arc fb y n t ca
      i = add i lo
      t = mul n 16
      t = add t 8
      n = mul rr 16
      t = sub t n
      n = call cover t
      n = mul n a
      n = shr n 8
      t = sub hi lo
      call fx_blend fb i t col n
    end
  end
endfn

; soft drop shadow under the current rect: offset dy, spread s px, darkness a
fn fx_shadow fb:buf dy:i64 s:i64 a:i64
  v = static FXV
  W = ld64 v FX_W
  H = ld64 v FX_H
  t = ld64 v FX_RX
  x0 = sub t s
  x0 = call clamp x0 0 W
  u = ld64 v FX_RW
  x1 = add t u
  x1 = add x1 s
  x1 = call clamp x1 0 W
  t = ld64 v FX_RY
  y0 = sub t s
  y0 = add y0 dy
  y0 = call clamp y0 0 H
  u = ld64 v FX_RH
  y1 = add t u
  y1 = add y1 s
  y1 = add y1 dy
  y1 = call clamp y1 0 H
  s16 = mul s 16
  for y y0 y1
    row = mul y W
    sy = sub y dy
    for x x0 x1
      d = call sdf x sy
      if lt d s16
        k = sub s16 d
        if gt k s16
          k = s16
        end
        k = mul k 256
        k = div k s16
        k = mul k k
        k = shr k 8
        k = mul k a
        k = shr k 8
        i = add row x
        p = ld32 fb i
        p = call mix p 0 k
        st32 fb i p
      end
    end
  end
endfn

; ---------------------------------------------------------------- blur: separable box blur with running sums, O(1) per pixel whatever the radius
fn blur_h src:buf dst:buf w:i64 -> i64
  v = static FXV
  r = ld64 v FX_BLUR
  h = len src
  h = shr h 2
  h = div h w
  win = mul r 2
  win = add win 1
  inv = div 65536 win
  wm = sub w 1
  for y 0 h
    row = mul y w
    sr = 0
    sg = 0
    sb = 0
    for x 0 win
      o = sub x r
      o = call clamp o 0 wm
      i = add row o
      c = ld32 src i
      t = shr c 16
      t = and t 255
      sr = add sr t
      t = shr c 8
      t = and t 255
      sg = add sg t
      t = and c 255
      sb = add sb t
    end
    for x 0 w
      t = mul sr inv
      t = shr t 16
      o = shl t 16
      t = mul sg inv
      t = shr t 16
      t = shl t 8
      o = or o t
      t = mul sb inv
      t = shr t 16
      o = or o t
      i = add row x
      st32 dst i o
      o = sub x r
      if lt o 0
        o = 0
      end
      i = add row o
      c = ld32 src i
      o = add x r
      o = add o 1
      if gt o wm
        o = wm
      end
      i = add row o
      e = ld32 src i
      t = shr c 16
      t = and t 255
      sr = sub sr t
      t = shr e 16
      t = and t 255
      sr = add sr t
      t = shr c 8
      t = and t 255
      sg = sub sg t
      t = shr e 8
      t = and t 255
      sg = add sg t
      t = and c 255
      sb = sub sb t
      t = and e 255
      sb = add sb t
    end
  end
  ret h
endfn

fn blur_v src:buf dst:buf w:i64
  v = static FXV
  r = ld64 v FX_BLUR
  h = len src
  h = shr h 2
  h = div h w
  win = mul r 2
  win = add win 1
  inv = div 65536 win
  hm = sub h 1
  for x 0 w
    sr = 0
    sg = 0
    sb = 0
    for y 0 win
      o = sub y r
      o = call clamp o 0 hm
      i = mul o w
      i = add i x
      c = ld32 src i
      t = shr c 16
      t = and t 255
      sr = add sr t
      t = shr c 8
      t = and t 255
      sg = add sg t
      t = and c 255
      sb = add sb t
    end
    for y 0 h
      t = mul sr inv
      t = shr t 16
      o = shl t 16
      t = mul sg inv
      t = shr t 16
      t = shl t 8
      o = or o t
      t = mul sb inv
      t = shr t 16
      o = or o t
      i = mul y w
      i = add i x
      st32 dst i o
      o = sub y r
      if lt o 0
        o = 0
      end
      i = mul o w
      i = add i x
      c = ld32 src i
      o = add y r
      o = add o 1
      if gt o hm
        o = hm
      end
      i = mul o w
      i = add i x
      e = ld32 src i
      t = shr c 16
      t = and t 255
      sr = sub sr t
      t = shr e 16
      t = and t 255
      sr = add sr t
      t = shr c 8
      t = and t 255
      sg = sub sg t
      t = shr e 8
      t = and t 255
      sg = add sg t
      t = and c 255
      sb = sub sb t
      t = and e 255
      sb = add sb t
    end
  end
endfn

; ---------------------------------------------------------------- materials
; copy the backdrop around the current rect (with margin m) into FXA, blur it in place; returns the margin used
fn backdrop fb:buf m:i64
  v = static FXV
  aa = static FXA
  bb = static FXB
  W = ld64 v FX_W
  rx = ld64 v FX_RX
  rx = sub rx m
  ry = ld64 v FX_RY
  ry = sub ry m
  ew = ld64 v FX_RW
  t = mul m 2
  ew = add ew t
  eh = ld64 v FX_RH
  eh = add eh t
  t = mul ew eh
  t = mul t 4
  aa = slice aa 0 t
  bb = slice bb 0 t
  wm = sub W 1
  hm = ld64 v FX_H
  hm = sub hm 1
  for j 0 eh
    t = add ry j
    t = call clamp t 0 hm
    srow = mul t W
    drow = mul j ew
    for i 0 ew
      t = add rx i
      t = call clamp t 0 wm
      t = add srow t
      c = ld32 fb t
      t = add drow i
      st32 aa t c
    end
  end
  np = ld64 v FX_PASSES
  for p 0 np
    t = call blur_h aa bb ew
    call blur_v bb aa ew
  end
endfn

; the material pass: kind blur / frost / aero / liquid, tint FX_TINT at FX_ALPHA, corner FX_RAD, blur FX_BLUR
fn fx_panel fb:buf x:i64 y:i64 w:i64 h:i64
  v = static FXV
  rad = ld64 v FX_RAD
  call fx_rect x y w h rad
  kind = ld64 v FX_KIND
  br = ld64 v FX_BLUR
  np = ld64 v FX_PASSES
  m = mul br np
  m = add m 2
  if eq kind KIND_LIQUID
    m = add m 40
  end
  call backdrop fb m
  call composite fb m
endfn

fn composite fb:buf m:i64
  v = static FXV
  W = ld64 v FX_W
  H = ld64 v FX_H
  rx = ld64 v FX_RX
  ry = ld64 v FX_RY
  x0 = call clamp rx 0 W
  y0 = call clamp ry 0 H
  x1 = ld64 v FX_RW
  x1 = add rx x1
  x1 = call clamp x1 0 W
  y1 = ld64 v FX_RH
  y1 = add ry y1
  y1 = call clamp y1 0 H
  for py y0 y1
    row = mul py W
    for px x0 x1
      d = call sdf px py
      cov = call cover d
      if gt cov 0
        c = call shade px py d m
        i = add row px
        p = ld32 fb i
        p = call mix p c cov
        st32 fb i p
      end
    end
  end
endfn

; one pixel of a material: backdrop sample, tint, then the material's own light
fn shade px:i64 py:i64 d:i64 m:i64 -> i64
  v = static FXV
  a = static FXA
  rx = ld64 v FX_RX
  ry = ld64 v FX_RY
  kind = ld64 v FX_KIND
  ew = ld64 v FX_RW
  t = mul m 2
  ew = add ew t
  lx = sub px rx
  ly = sub py ry
  sx = add lx m
  sy = add ly m
  c = 0
  if eq kind KIND_LIQUID
    c = call refract sx sy d px py ew
  else
    k = mul sy ew
    k = add k sx
    c = ld32 a k
  end
  t = ld64 v FX_TINT
  k = ld64 v FX_ALPHA
  c = call mix c t k
  if eq kind KIND_FROST
    n = call hash px py
    n = and n 31
    n = sub n 16
    c = call addsat c n
    c = call mix c 0xffffff 40
  end
  if eq kind KIND_AERO
    sh = ld64 v FX_RH
    sh = mul sh 45
    sh = div sh 100
    if lt sh 1
      sh = 1
    end
    if lt ly sh
      s = sub sh ly
      s = mul s 90
      s = div s sh
      c = call addcol c 0xffffff s
    end
    dg = add lx ly
    dg = and dg 63
    if lt dg 6
      c = call addcol c 0xffffff 10
    end
  end
  e = sub 0 d
  if ne kind KIND_LIQUID
    if lt e 16
      if ge e 0
        c = call addcol c 0xffffff 70
      end
    end
  end
  ret c
endfn

; liquid glass: how far the lens bends the backdrop at (px,py), into FX_OX / FX_OY. The bend grows
; with the square of the depth into the rim band (28 px), toward the panel centre, like a thick glass edge.
fn bend px:i64 py:i64 d:i64
  v = static FXV
  e = sub 0 d
  ox = 0
  oy = 0
  if lt e 448
    t = sub 448 e
    t = mul t t
    t = div t 448
    k = ld64 v FX_STR
    t = mul t k
    t = shr t 8
    h = ld64 v FX_RW
    h = shr h 1
    c = ld64 v FX_RX
    c = add c h
    ox = sub px c
    ox = mul ox 256
    ox = div ox h
    ox = mul ox t
    ox = div ox 4096
    h = ld64 v FX_RH
    h = shr h 1
    c = ld64 v FX_RY
    c = add c h
    oy = sub py c
    oy = mul oy 256
    oy = div oy h
    oy = mul oy t
    oy = div oy 4096
  end
  call fxset FX_OX ox
  call fxset FX_OY oy
endfn

; sample the blurred backdrop at (sx - ox*f/8, sy - oy*f/8), clamped
fn sample sx:i64 sy:i64 f:i64 ew:i64 -> i64
  v = static FXV
  a = static FXA
  n = len a
  n = shr n 2
  eh = div n ew
  eh = sub eh 1
  wm = sub ew 1
  ox = ld64 v FX_OX
  ox = mul ox f
  ox = sar ox 3
  oy = ld64 v FX_OY
  oy = mul oy f
  oy = sar oy 3
  x = sub sx ox
  x = call clamp x 0 wm
  y = sub sy oy
  y = call clamp y 0 eh
  k = mul y ew
  k = add k x
  r = ld32 a k
  ret r
endfn

; liquid glass pixel: three samples (red bends most, blue least: dispersion), then a specular rim
fn refract sx:i64 sy:i64 d:i64 px:i64 py:i64 ew:i64 -> i64
  v = static FXV
  call bend px py d
  cr = call sample sx sy 9 ew
  cg = call sample sx sy 8 ew
  cb = call sample sx sy 7 ew
  cr = and cr 0xff0000
  cg = and cg 0xff00
  cb = and cb 0xff
  c = or cr cg
  c = or c cb
  e = sub 0 d
  if lt e 48
    s = sub 48 e
    s = mul s 4
    mid = ld64 v FX_RH
    mid = shr mid 1
    t = ld64 v FX_RY
    mid = add mid t
    if gt py mid
      s = shr s 1
    end
    c = call addcol c 0xffffff s
  end
  ret c
endfn

; ---------------------------------------------------------------- light
; water caustics: the bright web of light that waves focus onto the floor of a pool.
; Two warped interference fields; light is brightest where each crosses zero. Hue drifts like refracted light.
fn fx_caustic fb:buf x:i64 y:i64 w:i64 h:i64
  v = static FXV
  W = ld64 v FX_W
  H = ld64 v FX_H
  t = ld64 v FX_T
  sc = ld64 v FX_SCALE
  w = add x w
  w = call clamp w 0 W
  h = add y h
  h = call clamp h 0 H
  x = call clamp x 0 W
  y = call clamp y 0 H
  for py y h
    row = mul py W
    yy = div py sc
    p = mul yy 3
    k = mul t 5
    p = add p k
    p = call fx_sin p
    for px x w
      xx = div px sc
      l = call caustic xx yy p t
      if gt l 0
        c = call caustic_hue px py t
        i = add row px
        k = ld32 fb i
        k = call addcol k c l
        st32 fb i k
      end
    end
  end
endfn

; light 0..256 at (xx,yy): two warped interference fields, bright where each crosses zero
fn caustic xx:i64 yy:i64 p:i64 t:i64 -> i64
  v = static FXV
  a = mul xx 3
  k = mul t 4
  a = sub a k
  q = call fx_sin a
  u = mul xx 5
  k = sar p 4
  u = add u k
  s1 = call fx_sin u
  u = mul yy 5
  k = sar q 4
  u = add u k
  s2 = call fx_sin u
  c1 = add s1 s2
  t3 = mul t 3
  u = add xx yy
  u = mul u 4
  u = add u t3
  k = sar q 3
  u = add u k
  s1 = call fx_sin u
  u = sub xx yy
  u = mul u 4
  u = sub u t3
  k = sar p 3
  u = add u k
  s2 = call fx_sin u
  c2 = add s1 s2
  c1 = call iabs c1
  c2 = call iabs c2
  b1 = add c1 160
  b1 = div 163840 b1
  b2 = add c2 160
  b2 = div 163840 b2
  if lt b1 b2
    b1 = b2
  end
  l = sub b1 200
  if le l 0
    ret 0
  end
  l = mul l l
  l = shr l 10
  k = ld64 v FX_LIGHT
  l = mul l k
  l = shr l 8
  if gt l 256
    l = 256
  end
  ret l
endfn

; cyan-white light whose hue drifts slowly across the spectrum, like light split by moving water
fn caustic_hue px:i64 py:i64 t:i64 -> i64
  hh = add px py
  hh = shr hh 1
  k = mul t 5
  hh = add hh k
  r = call fx_sin hh
  hh = add hh 341
  g = call fx_sin hh
  hh = add hh 341
  b = call fx_sin hh
  r = sar r 6
  r = add r 150
  g = sar g 6
  g = add g 200
  g = call clamp g 0 255
  b = sar b 6
  b = add b 230
  b = call clamp b 0 255
  r = shl r 16
  g = shl g 8
  r = or r g
  r = or r b
  ret r
endfn

; vertical gradient c1 -> c2 over the whole frame, with soft coloured glows
fn fx_wall fb:buf c1:i64 c2:i64
  v = static FXV
  W = ld64 v FX_W
  H = ld64 v FX_H
  for y 0 H
    a = mul y 256
    a = div a H
    c = call mix c1 c2 a
    row = mul y W
    for x 0 W
      i = add row x
      st32 fb i c
    end
  end
endfn

; radial glow of colour col at (cx,cy), radius r, strength a
fn fx_glow fb:buf cx:i64 cy:i64 r:i64 col:i64
  v = static FXV
  W = ld64 v FX_W
  H = ld64 v FX_H
  a = ld64 v FX_ALPHA
  x0 = sub cx r
  x0 = call clamp x0 0 W
  x1 = add cx r
  x1 = call clamp x1 0 W
  y0 = sub cy r
  y0 = call clamp y0 0 H
  y1 = add cy r
  y1 = call clamp y1 0 H
  rr = mul r r
  for y y0 y1
    row = mul y W
    dy = sub y cy
    dy = mul dy dy
    for x x0 x1
      dx = sub x cx
      dx = mul dx dx
      dx = add dx dy
      if lt dx rr
        k = sub rr dx
        k = mul k 256
        k = div k rr
        k = mul k k
        k = shr k 8
        k = mul k a
        k = shr k 8
        i = add row x
        dx = ld32 fb i
        dx = call addcol dx col k
        st32 fb i dx
      end
    end
  end
endfn

; ---------------------------------------------------------------- text
; one font pixel: an FX_SCALE square of colour FX_INK at (x,y), clipped to the frame
fn fx_dot fb:buf x:i64 y:i64
  v = static FXV
  W = ld64 v FX_W
  H = ld64 v FX_H
  sc = ld64 v FX_SCALE
  col = ld64 v FX_INK
  for dy 0 sc
    yy = add y dy
    if ult yy H
      row = mul yy W
      for dx 0 sc
        xx = add x dx
        if ult xx W
          i = add row xx
          st32 fb i col
        end
      end
    end
  end
endfn

; draw the characters of s at (x,y) in colour FX_INK, each font pixel an FX_SCALE square
fn fx_text fb:buf x:i64 y:i64 s:buf
  f = static FXFONT
  n = len s
  sc = call fxget FX_SCALE
  for ci 0 n
    ch = ld8 s ci
    if ge ch 97
      if le ch 122
        if ne ch 120
          ch = sub ch 32
        end
      end
    end
    g = ld64 f ch
    gx = mul ci 6
    gx = mul gx sc
    gx = add gx x
    for r 0 7
      for c 0 5
        bit = mul r 5
        bit = add bit 4
        bit = sub bit c
        b = shr g bit
        b = and b 1
        if ne b 0
          xx = mul c sc
          xx = add xx gx
          yy = mul r sc
          yy = add yy y
          call fx_dot fb xx yy
        end
      end
    end
  end
endfn
; 5x7 font: bit (row*5 + 4 - col) of FONT[ascii]
fn fx_font
  f = static FXFONT
  st64 f 32 0x0
  st64 f 33 0x100421084
  st64 f 37 0x4e6820b39
  st64 f 39 0x84
  st64 f 40 0x88842082
  st64 f 41 0x208210888
  st64 f 43 0x84f9080
  st64 f 44 0x208c00000
  st64 f 45 0x70000
  st64 f 46 0x318000000
  st64 f 47 0x420820821
  st64 f 48 0x3a39ace2e
  st64 f 49 0x388421184
  st64 f 50 0x7d041062e
  st64 f 51 0x78217043e
  st64 f 52 0x85f928c2
  st64 f 53 0x3a210fa1f
  st64 f 54 0x3a31f420e
  st64 f 55 0x21082083f
  st64 f 56 0x3a317462e
  st64 f 57 0x38217c62e
  st64 f 58 0x18c03180
  st64 f 60 0x88882082
  st64 f 61 0x1f07c00
  st64 f 62 0x208208888
  st64 f 63 0x10041062e
  st64 f 65 0x4631fc62e
  st64 f 66 0x7a31f463e
  st64 f 67 0x3e108420f
  st64 f 68 0x7a318c63e
  st64 f 69 0x7e10f421f
  st64 f 70 0x4210f421f
  st64 f 71 0x3a319c20f
  st64 f 72 0x4631fc631
  st64 f 73 0x7c842109f
  st64 f 74 0x325210847
  st64 f 75 0x4654c5251
  st64 f 76 0x7e1084210
  st64 f 77 0x4631ad771
  st64 f 78 0x46319d731
  st64 f 79 0x3a318c62e
  st64 f 80 0x4210f463e
  st64 f 81 0x36558c62e
  st64 f 82 0x4654f463e
  st64 f 83 0x78217420f
  st64 f 84 0x10842109f
  st64 f 85 0x3a318c631
  st64 f 86 0x11518c631
  st64 f 87 0x2ab5ac631
  st64 f 88 0x462a22a31
  st64 f 89 0x108422a31
  st64 f 90 0x7e082083f
  st64 f 120 0x454454400
  st64 f 124 0x108421084
endfn
