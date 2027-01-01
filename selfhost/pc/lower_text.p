; ---------------------------------------------------------------- compact P-Type: lowered to core lines before pass 1
; The source is read into RAW. `lowerall` copies it to SRC a line at a time; a line in the compact form (a + b * c, s[i], f(x),
; if a < b, x += 1, ret a + b, while, `if COND break`, `for i 0 len(s)`, untyped parameters) is written as the core lines it
; stands for, and every other line as it is. The two passes then read SRC and never see the compact form. The rules are those
; of the reference front end (compiler/pexpr.py), line for line, so the same file means the same in both compilers. LMAP keeps
; the input line of every output line, for error messages.
; This section is written in the compact form itself: the seed lowers it when it compiles pc.p. The rest of pc.p is still in the
; core form, and `p raise` can bring it over (tests/test_raise.py shows the raised compiler writes the same seed).
; A piece of text being built lives in the arena LS; a node is one integer: kind << 56 (0 a ready value, 1 an operation not yet
; placed anywhere) | start << 20 | length.
const VRAWLEN 61
const VLSP 62
const VLTN 63
const VLFREE 64
const VLTI 65
const VLTE 66
const VLOUT 67
const VLOW 68
const VLLN 69
const VLNBW 70
const VLNT 71
const VLAP 72
const VLWN 73
const VNVFX 74
const VNDEAD 75
; texts: how many, the next free place behind RAW's input, where tx_byte stopped; statics with contents: how many, where the first
; lies, bytes in all, the hole for the address of their bytes
const VNTX 76
const VTXW 77
const VTXP 78
const VNTXI 79
const VTXA 80
const VTXN 81
const VTXH 82
static RAW 16777216
static LMAP 16777216
static LS 262144
static LT 16384
static LWT 8192
static LBW 256
static LARG 2048

fn lw_raw i:i64 -> i64
  r = static RAW
  ret r[i]
endfn

; the byte at p, or 0 at or after e
fn lw_at p:i64 e:i64 -> i64
  if p u>= e
    ret 0
  end
  ret lw_raw(p)
endfn

; RAW[a .. a+n) packed little-endian into one integer (n <= 8), else -1
fn lw_pack a:i64 n:i64 -> i64
  r = static RAW
  x = -1
  if n u<= 8
    x = 0
    for j 0 n
      x = x | (r[a + j] << (j * 8))
    end
  end
  ret x
endfn

fn lw_digit c:i64 -> i64
  if c u< 48
    ret 0
  end
  if c u> 57
    ret 0
  end
  ret 1
endfn

fn lw_hex c:i64 -> i64
  if lw_digit(c) != 0
    ret 1
  end
  d = c | 32
  if d u< 97
    ret 0
  end
  if d u> 102
    ret 0
  end
  ret 1
endfn

; a letter, _ or $: what a name may begin with
fn lw_alpha c:i64 -> i64
  if c == 95
    ret 1
  end
  if c == 36
    ret 1
  end
  d = c | 32
  if d u< 97
    ret 0
  end
  if d u> 122
    ret 0
  end
  ret 1
endfn

; a letter, a digit or _ (the \w of the reference)
fn lw_word c:i64 -> i64
  if lw_digit(c) != 0
    ret 1
  end
  if c == 36
    ret 0
  end
  ret lw_alpha(c)
endfn

; what a name may go on with: \w . $
fn lw_namec c:i64 -> i64
  if c == 46
    ret 1
  end
  if c == 36
    ret 1
  end
  ret lw_word(c)
endfn

fn lw_space c:i64 -> i64
  if c == 32
    ret 1
  end
  if c == 9
    ret 1
  end
  if c == 13
    ret 1
  end
  if c == 12
    ret 1
  end
  if c == 11
    ret 1
  end
  ret 0
endfn

; ---- output: SRC and the line map
fn lw_oc c:i64 !os
  s = static SRC
  p = vget(VSRCLEN)
  if p u>= 16777216
    die(80)
  end
  s[p] = c
  vset(VSRCLEN, p + 1)
endfn

fn lw_onl !os
  m = static LMAP
  k = vget(VLOUT)
  if k u>= 4194304
    die(80)
  end
  m.u32[k] = vget(VLLN)
  vset(VLOUT, k + 1)
  lw_oc(10)
endfn

; the input line RAW[a .. e) as it is
fn lw_copy a:i64 e:i64 !os
  r = static RAW
  s = static SRC
  p = vget(VSRCLEN)
  if p + (e - a) u>= 16777216
    die(80)
  end
  i = a
  while i u< e
    s[p] = r[i]
    p += 1
    i += 1
  end
  vset(VSRCLEN, p)
  lw_onl()
endfn

; ---- the arena
fn lw_sc c:i64 !os
  l = static LS
  p = vget(VLSP)
  if p u>= 262144
    die(101)
  end
  l[p] = c
  vset(VLSP, p + 1)
endfn

; the bytes of w, lowest first, up to its first zero byte: a short word such as `add ` kept in a number
fn lw_sw w:i64 !os
  x = w
  while x != 0
    lw_sc(x & 255)
    x = x >> 8
  end
endfn

fn lw_sraw a:i64 n:i64 !os
  for i 0 n
    lw_sc(lw_raw(a + i))
  end
endfn

fn lw_sn n:i64 !os
  if n u>= 10
    lw_sn(udiv(n, 10))
  end
  lw_sc(48 + urem(n, 10))
endfn

fn lw_mk k:i64 a:i64 -> i64
  ret (k << 56) | (a << 20) | (vget(VLSP) - a)
endfn

fn lw_nstart x:i64 -> i64
  ret (x >> 20) & 0xfffffffff
endfn

fn lw_nlen x:i64 -> i64
  ret x & 0xfffff
endfn

; the text of node x once more, at the end of the arena
fn lw_snode x:i64 !os
  l = static LS
  a = lw_nstart(x)
  n = lw_nlen(x)
  for i 0 n
    lw_sc(l[a + i])
  end
endfn

; node x as one output line
fn lw_oline x:i64 !os
  l = static LS
  a = lw_nstart(x)
  n = lw_nlen(x)
  for i 0 n
    lw_oc(l[a + i])
  end
  lw_onl()
endfn

; a short word as one output line
fn lw_oword w:i64 !os
  s = vget(VLSP)
  lw_sw(w)
  lw_oline(lw_mk(0, s))
endfn

; ---- temporaries: _t0, _t1, ... A temporary whose value was consumed is free again, lowest number first
fn lw_treset
  vset(VLTN, 0)
  vset(VLFREE, 0)
endfn

fn lw_tmp -> i64 !os
  f = vget(VLFREE)
  k = 0
  if f != 0
    while ((f >> k) & 1) == 0
      k += 1
    end
    vset(VLFREE, f ^ (1 << k))
  else
    k = vget(VLTN)
    if k u>= 62
      die(102)
    end
    vset(VLTN, k + 1)
  end
  s = vget(VLSP)
  lw_sw(0x745f)
  lw_sn(k)
  ret lw_mk(0, s)
endfn

; the temporaries among the operands of the operation text x (every word after the first), as a set of bits
fn lw_tops x:i64 -> i64
  l = static LS
  a = lw_nstart(x)
  e = a + lw_nlen(x)
  m = 0
  p = a
  first = 1
  while p u< e
    while p u< e
      if l[p] != 32 break
      p += 1
    end
    q = p
    while q u< e
      if l[q] == 32 break
      q += 1
    end
    if first == 0
      if q - p u>= 3
        if l[p] == 95
          if l[p + 1] == 116
            k = 0
            ok = 1
            for j p+2 q
              d = l[j]
              if d u< 48
                ok = 0
              end
              if d u> 57
                ok = 0
              end
              k = k * 10 + (d - 48)
            end
            if ok != 0
              if k u< 62
                m = m | (1 << k)
              end
            end
          end
        end
      end
    end
    first = 0
    p = q
  end
  ret m
endfn

; 1 when the operation text x is a call
fn lw_iscall x:i64 -> i64
  l = static LS
  a = lw_nstart(x)
  if lw_nlen(x) u< 5
    ret 0
  end
  w = l[a] | (l[a + 1] << 8) | (l[a + 2] << 16) | (l[a + 3] << 24) | (l[a + 4] << 32)
  if w == 0x206c6c6163
    ret 1
  end
  ret 0
endfn

; `dest = operation` as an output line; dest 0 asks for a temporary. Returns the value node that now holds the result
fn lw_emit dest:i64 x:i64 -> i64 !os
  ops = lw_tops(x)
  d = dest
  if lw_iscall(x) != 0
    ; a call's result gets a fresh temporary: an argument's would look live across the call
    if d == 0
      d = lw_tmp()
    end
    vset(VLFREE, vget(VLFREE) | ops)
  else
    vset(VLFREE, vget(VLFREE) | ops)
    if d == 0
      d = lw_tmp()
    end
  end
  s = vget(VLSP)
  lw_snode(d)
  lw_sw(0x203d20)
  lw_snode(x)
  lw_oline(lw_mk(0, s))
  ret d
endfn

; a node as a ready value: an operation is placed in dest (or a temporary) first
fn lw_val x:i64 dest:i64 -> i64 !os
  if (x >> 56) != 0
    ret lw_emit(dest, x)
  end
  if dest == 0
    ret x
  end
  s = vget(VLSP)
  lw_snode(dest)
  lw_sw(0x203d20)
  lw_snode(x)
  lw_oline(lw_mk(0, s))
  ret dest
endfn

