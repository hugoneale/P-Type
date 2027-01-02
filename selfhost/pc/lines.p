; `map N lines`: which line of the source each place in the program comes from. Nothing here runs without the word `lines`, and the
; program is the same bytes with it. LNS holds pairs of 32-bit numbers by rising place: where in the program, the line of the input
static LNS 8388608
static TRL 65536
const VMAPL 83
const VNLNS 84

; a line of SRC as the line of the input: after the compact form was lowered LMAP knows which it came from
fn srcline ln:i64 -> i64
  low = vget(VLOW)
  if low != 0
    if ln != 0
      m = static LMAP
      ln = m.u32[ln - 1]
    end
  end
  ret ln
endfn

; what is written from here on belongs to line ln of the input
fn ln_put ln:i64
  on = vget(VMAPL)
  if on == 0
    ret
  end
  t = static LNS
  h = here()
  n = vget(VNLNS)
  ; code that was taken back takes its lines with it
  while n > 0
    if t.u32[n * 2 - 2] < h break
    n -= 1
  end
  same = 0
  if n > 0
    if t.u32[n * 2 - 1] == ln
      same = 1
    end
  end
  if same == 0
    if n < len(t) / 8
      t.u32[n * 2] = h
      t.u32[n * 2 + 1] = ln
      n += 1
    end
  end
  vset(VNLNS, n)
endfn

fn ln_here
  on = vget(VMAPL)
  if on != 0
    l = vget(VLINE)
    ln_put(srcline(l))
  end
endfn

; the check whose ud2 will be number n behind the function belongs to this line
fn ln_trap n:i64
  on = vget(VMAPL)
  if on != 0
    t = static TRL
    l = vget(VLINE)
    t.u32[n] = srcline(l)
  end
endfn

; that ud2 is written next
fn ln_trapat n:i64
  on = vget(VMAPL)
  if on != 0
    t = static TRL
    ln_put(t.u32[n])
  end
endfn

; v as n hex digits at place p of the map's buffer; the place behind them
fn hexat p:i64 v:i64 n:i64 -> i64
  b = static MAPB
  for d 0 n
    c = (v >> ((n - 1 - d) * 4)) & 15
    if c < 10
      c += 48
    else
      c += 87
    end
    b[p] = c
    p += 1
  end
  ret p
endfn

; after the functions: one line for each place, its address, a space, a colon and the line in hex
fn writelines !os
  on = vget(VMAPL)
  if on == 0
    ret
  end
  t = static LNS
  b = static MAPB
  cb = vget(VCBASE)
  k = vget(VNLNS)
  n = 0
  for j 0 k
    n = hexat(n, cb + t.u32[j * 2], 16)
    b[n] = 32
    b[n + 1] = 58
    n = hexat(n + 2, t.u32[j * 2 + 1], 6)
    b[n] = 10
    n += 1
    if n u> 60000
      n = mapflush(n)
      fd = vget(VMAPFD)
      if fd == 0
        ret
      end
    end
  end
  n = mapflush(n)
endfn
