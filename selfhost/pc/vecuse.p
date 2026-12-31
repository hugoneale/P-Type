; ---------------------------------------------------------------- bulk vector operations
; vadd8 D A B, x = vsum8 A, vf32dot R A B and the rest: one check, then a loop over whole buffers with SSE2. The loops are the
; reference's own helpers (compiler/rt/x86_64.asm). They are put behind the code once, and only when a program uses one, so a program
; without them compiles to the bytes it always did. A use is a call: the buffers go in as an address and a length each.

; the operation code (from vec_of) with its operands from token i on; i is 3 behind "x =" and 1 in a statement of its own
fn vec_stmt code i !os
  l = static VFX
  nt = vget(VNTOK)
  nb = (code >> 8) & 255
  hasx = (code >> 16) & 1
  want = 0
  if i == 3
    want = 1
  end
  if (code >> 17) != want
    die(107)
  end
  if nt != i + nb + hasx
    die(107)
  end
  loadargs(i, nt, 0, (1 << nb) - 1)
  n = vget(VNVFX)
  if n u>= 8192
    die(14)
  end
  e1(232)
  l.u64[n] = here() | (((code & 255) - 1) << 32)
  vset(VNVFX, n + 1)
  e4(0)
  if want == 0
    ; a helper that gives no value says 1 when it refuses: lengths that differ, or buffers that half overlap
    e1(133)
    e1(192)
    skipud(132)
  end
endfn

; the helpers go behind the code, and every call is pointed at its one
fn vec_fix
  l = static VFX
  o = static OUT
  w = slice o 0 4
  n = vget(VNVFX)
  if n == 0
    ret
  end
  base = here()
  vec_blob()
  i = 0
  while i < n
    x = l.u64[i]
    p = base + (x >> 32) * 4
    w = slice o p 4
    off = ld32 w 0
    patch(x & 0xffffffff, base + off)
    i += 1
  end
endfn

