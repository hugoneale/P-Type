; pc: the P-Type compiler, written in P-Type. Reads a program on stdin and writes an x86-64 Linux ELF executable
; on stdout. It compiles itself:  ./pc < pc.p > pc2 && chmod +x pc2   (see selfhost/README.md)
; Keyword names as packed little-endian integers (the language has no string literals).
const K_FN 0x6e66
const K_ENDFN 0x6e66646e65
const K_CONST 0x74736e6f63
const K_STATIC 0x636974617473
const K_RET 0x746572
const K_TRAP 0x70617274
const K_IF 0x6669
const K_ELSE 0x65736c65
const K_END 0x646e65
const K_LOOP 0x706f6f6c
const K_WHILE 0x656c696877
const K_FOR 0x726f66
const K_BREAK 0x6b61657262
const K_CONT 0x746e6f63
const K_ASSERT 0x747265737361
const K_ST8 0x387473
const K_ST16 0x36317473
const K_ST32 0x32337473
const K_ST64 0x34367473
const K_CALL 0x6c6c6163
const K_SYSCALL 0x6c6c6163737973
const K_LD8 0x38646c
const K_LD16 0x3631646c
const K_LD32 0x3233646c
const K_LD64 0x3436646c
const K_LEN 0x6e656c
const K_SLICE 0x6563696c73
const K_I64 0x343669
const K_BUF 0x667562
const K_VOID 0x64696f76
const K_ARROW 0x3e2d
const K_ASSIGN 0x3d
const K_ADD 0x646461
const K_SUB 0x627573
const K_MUL 0x6c756d
const K_AND 0x646e61
const K_OR 0x726f
const K_XOR 0x726f78
const K_SHL 0x6c6873
const K_SHR 0x726873
const K_SAR 0x726173
const K_ROTL 0x6c746f72
const K_ROTR 0x72746f72
const K_ROTL32 0x32336c746f72
const K_ROTR32 0x323372746f72
const K_DIV 0x766964
const K_REM 0x6d6572
const K_UDIV 0x76696475
const K_UREM 0x6d657275
const K_BSWAP32 0x32337061777362
const K_BSWAP64 0x34367061777362
const K_POPCNT 0x746e63706f70
const K_FADD 0x64646166
const K_FSUB 0x62757366
const K_FMUL 0x6c756d66
const K_FDIV 0x76696466
const K_FSQRT 0x7472717366
const K_ITOF 0x666f7469
const K_FTOI 0x696f7466
const K_FEQ 0x716566
const K_FLT 0x746c66
const K_FLE 0x656c66
const K_F32ADD 0x646461323366
const K_F32SUB 0x627573323366
const K_F32MUL 0x6c756d323366
const K_F32DIV 0x766964323366
const K_F32SQRT 0x74727173323366
const K_FTOF32 0x3233666f7466
const K_F32TOF 0x666f74323366
const K_EQ 0x7165
const K_NE 0x656e
const K_LT 0x746c
const K_LE 0x656c
const K_GT 0x7467
const K_GE 0x6567
const K_ULT 0x746c75
const K_ULE 0x656c75
const K_UGT 0x746775
const K_UGE 0x656775
const K_MAIN 0x6e69616d
const K_OS 0x736f
const K_MMIO 0x6f696d6d
const K_INB 0x626e69
const K_INW 0x776e69
const K_INL 0x6c6e69
const K_OUTB 0x6274756f
const K_OUTW 0x7774756f
const K_OUTL 0x6c74756f
const K_RDTSC 0x6373746472
const K_CLI 0x696c63
const K_STI 0x697473
const K_HLT 0x746c68
const K_PAUSE 0x6573756170
const K_FENCE 0x65636e6566
const K_HW 0x7768
const K_TARGET 0x746567726174
const K_BARE 0x65726162
const K_IMPORT 0x74726f706d69
; kernel hardware forms (P-Type 1.1)
const K_ISR 0x727369
const K_ESR 0x727365
const K_CR0 0x307263
const K_CR2 0x327263
const K_CR3 0x337263
const K_CR4 0x347263
const K_SETCR0 0x307263746573
const K_SETCR3 0x337263746573
const K_SETCR4 0x347263746573
const K_RDMSR 0x72736d6472
const K_WRMSR 0x72736d7277
const K_CPUID 0x6469757063
const K_FNADDR 0x726464616e66
const K_ADDR 0x72646461
const K_PHYS 0x73796870
const K_IFRAME 0x656d61726669
const K_LIDT 0x7464696c
const K_LGDT 0x7464676c
const K_LTR 0x72746c
const K_INVLPG 0x67706c766e69
const K_INT3 0x33746e69
const K_INT 0x746e69
const K_RFLAGS 0x7367616c6672
const K_MBINFO 0x6f666e69626d
const K_MBMAGIC 0x636967616d626d
const K_DATAEND 0x646e6561746164
; atomics (P-Type 1.2) and the user-mode target
const K_ALOAD 0x64616f6c61
const K_ASTORE 0x65726f747361
const K_AADD 0x64646161
const K_AXCHG 0x6768637861
const K_ACAS 0x73616361
const K_USER 0x72657375
const K_MAP 0x70616d
const K_LINES 0x73656e696c
const K_HEX 0x786568
; ---------------------------------------------------------------- layout
const CODEVA 0x400000
const DATAVA 0x10000000
const HDR 176
; target user: a flat image loaded at UBASE, statics 1 MiB above it, 56 KiB of the 64 KiB user stack usable
const UBASE 0x8000000000
const UDATA 0x8000100000
const USTK 0xe000
; scalar cells in V
const VSRCLEN 0
const VPOS 1
const VLINE 2
const VNTOK 3
const VCODE 4
const VNFN 5
const VNCON 6
const VNSTA 7
const VNLOC 8
const VNSLOT 9
const VNBLK 10
const VNBRK 11
const VNCFX 12
const VCURFN 13
const VDATA 14
const VLAST 15
const VFRAME 16
const VINFN 17
const VNCAP 18
const VBARE 19
const VCBASE 20
const VDBASE 21
const VUSER 22
; register allocation: callee-saved registers in use, candidate rows, pending traps, the last address (base, index, disp), 1 while the
; function makes no calls, value of the last classified operand
const VUMASK 23
const VNCAND 24
const VNTRP 25
const VBAS 26
const VIDX 27
const VDSP 28
const VLEAF 29
const VOV 30
; inlining: the instance being looked at or compiled (0 the function itself), instances so far, time (one a line) for live ranges,
; loops, ifs and block kinds around a line, first local a name may mean, depth, where `ret` puts its value, code position after a
; last `ret`, pending jumps to the end, blocks and largest frame at the start
const VCI 31
const VINST 32
const VTIME 33
const VLOOPS 34
const VIFS 35
const VKINDS 36
const VFLOOR 37
const VLVL 38
const VRETD 39
const VRETAT 40
const VNIRT 41
const VBLK0 42
const VMAXS 43
; a last self call turned into a loop (see `acclook`): how far the pattern is, its operation, line and variable token of the call, the
; result's name, the running value's name and slot, the token that is added, where the loop starts
const VASTA 44
const VAOP 45
const VALN 46
const VAYO 47
const VAYN 48
const VARO 49
const VARN 50
const VANO 51
const VANN 52
const VASL 53
const VATK 54
const VATOP 55
; `ret` lines of the function so far
const VARETS 56
; calls seen by `prescan` (their times are in CALLT; more than 4096 counts as a call on every line)
const VNCALL 57
; the file descriptor the map of functions goes to (`map N`), 0 for none
const VMAPFD 60
; a function of at most INLMAX statements (a call counts as three) is compiled into the loops that call it, up to three deep; outside
; loops only one of INLMIN statements, where a copy is about as long as a call
const INLMAX 24
const INLMIN 8
; capacities: 16 MiB of source, 16 MiB of code (a bare image may fill 15 of them), 8000 functions, 16000 constants, 8000 statics, 64000 call sites
static SRC 16777216
static OUT 16777216
static V 1024
static FBN 8192
static VFX 65536
static DEAD 65536
static TOK 256
static FNT 786432
static CON 262144
static STA 262144
static TXL 131072
static TXI 131072
static LOC 65536
static BLK 32768
static BRK 262144
static CFX 1048576
static CAP 1024
static NUMB 64
static MKIND 8192
; register candidates of the current function, 32 words a name (see `prescan`); 4 words a slot: register + 1, shifted-length registers,
; constant flag, constant value; code positions of the function's out-of-line traps
static CAND 524288
; the parameters' names of every function (offset and length, six a function), pending inline jumps, saved inline arguments, chosen registers
static PAR 768000
static IRT 65536
static IAR 2048
static PICK 196608
static SLT 131072
static TRP 131072
static CALLT 32768
static EPAR 256
static MAPB 65536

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

; ---- tokens of a compact expression: LT holds start and length of each
fn lw_tstart i:i64 -> i64
  t = static LT
  ret t.u32[i * 2]
endfn

fn lw_tlen i:i64 -> i64
  t = static LT
  ret t.u32[i * 2 + 1]
endfn

fn lw_tv i:i64 -> i64
  ret lw_pack(lw_tstart(i), lw_tlen(i))
endfn

; the length of the float literal that begins at the digit p (0.5  1e-3  2.5e+10f  1.0f32  3f32); 0 when it is a whole number
fn lw_fltlen p:i64 e:i64 -> i64
  q = p
  while lw_digit(lw_at(q, e)) != 0
    q += 1
  end
  isf = 0
  if lw_at(q, e) == 46
    isf = 1
    q += 1
    while lw_digit(lw_at(q, e)) != 0
      q += 1
    end
  end
  if (lw_at(q, e) | 32) == 101
    r = q + 1
    c = lw_at(r, e)
    if c == 43
      r += 1
    end
    if c == 45
      r += 1
    end
    if lw_digit(lw_at(r, e)) != 0
      isf = 1
      q = r
      while lw_digit(lw_at(q, e)) != 0
        q += 1
      end
    end
  end
  is32 = 0
  if lw_at(q, e) == 102
    if lw_at(q + 1, e) == 51
      if lw_at(q + 2, e) == 50
        is32 = 1
      end
    end
    if is32 != 0
      ret q + 3 - p
    end
    if isf != 0
      ret q + 1 - p
    end
  end
  if isf != 0
    ret q - p
  end
  ret 0
endfn

; the length of the token that begins at p (before e); 0 when nothing can begin there
fn lw_toklen p:i64 e:i64 -> i64
  c = lw_raw(p)
  c1 = lw_at(p + 1, e)
  c2 = lw_at(p + 2, e)
  q = p
  if c == 48
    if c1 == 120
      if lw_hex(c2) != 0
        q = p + 2
        while lw_hex(lw_at(q, e)) != 0
          q += 1
        end
        ret q - p
      end
    end
  end
  if lw_digit(c) != 0
    k = lw_fltlen(p, e)
    if k != 0
      ret k
    end
    while lw_digit(lw_at(q, e)) != 0
      q += 1
    end
    ret q - p
  end
  ; u< u<= u> u>=
  if c == 117
    if (c1 | 2) == 62
      if c2 == 61
        ret 3
      end
      ret 2
    end
  end
  ; <<= >>= << >>
  if (c | 2) == 62
    if c1 == c
      if c2 == 61
        ret 3
      end
      ret 2
    end
  end
  ; an operation with = behind it, and == != <= >=
  if c1 == 61
    if lw_binch(c) != 0
      ret 2
    end
    if c == 61
      ret 2
    end
    if c == 33
      ret 2
    end
    if (c | 2) == 62
      ret 2
    end
  end
  if lw_alpha(c) != 0
    while lw_namec(lw_at(q, e)) != 0
      q += 1
    end
    ret q - p
  end
  if lw_binch(c) != 0
    ret 1
  end
  if c == 126
    ret 1
  end
  if c == 40
    ret 1
  end
  if c == 41
    ret 1
  end
  if c == 91
    ret 1
  end
  if c == 93
    ret 1
  end
  if c == 44
    ret 1
  end
  if (c | 2) == 62
    ret 1
  end
  if c == 61
    ret 1
  end
  ret 0
endfn

; one of - + * / % & | ^
fn lw_binch c:i64 -> i64
  if c == 45
    ret 1
  end
  if c == 43
    ret 1
  end
  if c == 42
    ret 1
  end
  if c == 47
    ret 1
  end
  if c == 37
    ret 1
  end
  if c == 38
    ret 1
  end
  if c == 124
    ret 1
  end
  if c == 94
    ret 1
  end
  ret 0
endfn

; RAW[a .. e) as tokens after the ones there are; the parser is set to read exactly these
fn lw_lex a:i64 e:i64 !os
  t = static LT
  n = vget(VLNT)
  vset(VLTI, n)
  p = a
  loop
    while lw_space(lw_at(p, e)) != 0
      p += 1
    end
    if p u>= e break
    k = lw_toklen(p, e)
    if k == 0
      die(100)
    end
    if n u>= 2040
      die(101)
    end
    t.u32[n * 2] = p
    t.u32[n * 2 + 1] = k
    n += 1
    p += k
  end
  vset(VLNT, n)
  vset(VLTE, n)
endfn

; the next token, or -1
fn lw_peek -> i64
  i = vget(VLTI)
  if i u>= vget(VLTE)
    ret -1
  end
  ret i
endfn

fn lw_take -> i64 !os
  i = lw_peek()
  if i < 0
    die(103)
  end
  vset(VLTI, i + 1)
  ret i
endfn

; the next token must be the one-letter token c
fn lw_want c:i64 !os
  i = lw_take()
  if lw_tv(i) != c
    die(103)
  end
endfn

; 1 when token i is the one or two letter token w; -1 never matches
fn lw_tis i:i64 w:i64 -> i64
  if i < 0
    ret 0
  end
  if lw_tv(i) == w
    ret 1
  end
  ret 0
endfn

; the text of token i into the arena
fn lw_stok i:i64 !os
  lw_sraw(lw_tstart(i), lw_tlen(i))
endfn

; for a token that is one of | ^ & << >> + - * / %: its strength << 32 | the word of its operation with a space behind; else 0
fn lw_bin i:i64 -> i64
  v = lw_tv(i)
  if v == 124
    ret 0x100000000 | 0x20726f
  end
  if v == 94
    ret 0x200000000 | 0x20726f78
  end
  if v == 38
    ret 0x300000000 | 0x20646e61
  end
  if v == 0x3c3c
    ret 0x400000000 | 0x206c6873
  end
  if v == 0x3e3e
    ret 0x400000000 | 0x20726873
  end
  if v == 43
    ret 0x500000000 | 0x20646461
  end
  if v == 45
    ret 0x500000000 | 0x20627573
  end
  if v == 42
    ret 0x600000000 | 0x206c756d
  end
  if v == 47
    ret 0x600000000 | 0x20766964
  end
  if v == 37
    ret 0x600000000 | 0x206d6572
  end
  ret 0
endfn

; 2 for a name that is an operation of two operands when it is written as a call, 1 for one of one operand, else 0
fn lw_func v:i64 -> i64
  r = 0
  if v == 0x646461
    r = 2
  end
  if v == 0x627573
    r = 2
  end
  if v == 0x6c756d
    r = 2
  end
  if v == 0x646e61
    r = 2
  end
  if v == 0x726f
    r = 2
  end
  if v == 0x726f78
    r = 2
  end
  if v == 0x6c6873
    r = 2
  end
  if v == 0x726873
    r = 2
  end
  if v == 0x726173
    r = 2
  end
  if v == 0x766964
    r = 2
  end
  if v == 0x6d6572
    r = 2
  end
  if v == 0x76696475
    r = 2
  end
  if v == 0x6d657275
    r = 2
  end
  if v == 0x6c746f72
    r = 2
  end
  if v == 0x72746f72
    r = 2
  end
  if v == 0x32336c746f72
    r = 2
  end
  if v == 0x323372746f72
    r = 2
  end
  if v == 0x64646166
    r = 2
  end
  if v == 0x62757366
    r = 2
  end
  if v == 0x6c756d66
    r = 2
  end
  if v == 0x76696466
    r = 2
  end
  if v == 0x716566
    r = 2
  end
  if v == 0x746c66
    r = 2
  end
  if v == 0x656c66
    r = 2
  end
  if v == 0x646461323366
    r = 2
  end
  if v == 0x627573323366
    r = 2
  end
  if v == 0x6c756d323366
    r = 2
  end
  if v == 0x766964323366
    r = 2
  end
  if v == 0x6e696d
    r = 2
  end
  if v == 0x78616d
    r = 2
  end
  if v == 0x6e696d75
    r = 2
  end
  if v == 0x78616d75
    r = 2
  end
  if v == 0x32336c6873
    r = 2
  end
  if v == 0x3233726873
    r = 2
  end
  if v == 0x3233726173
    r = 2
  end
  if v == 0x637273
    r = 2
  end
  if v == 0x32337061777362
    r = 1
  end
  if v == 0x34367061777362
    r = 1
  end
  if v == 0x746e63706f70
    r = 1
  end
  if v == 0x7472717366
    r = 1
  end
  if v == 0x666f7469
    r = 1
  end
  if v == 0x696f7466
    r = 1
  end
  if v == 0x74727173323366
    r = 1
  end
  if v == 0x3233666f7466
    r = 1
  end
  if v == 0x666f74323366
    r = 1
  end
  if v == 0x736261
    r = 1
  end
  if v == 0x6e656c
    r = 1
  end
  if v == 0x3875
    r = 1
  end
  if v == 0x363175
    r = 1
  end
  if v == 0x323375
    r = 1
  end
  if v == 0x3869
    r = 1
  end
  if v == 0x363169
    r = 1
  end
  if v == 0x323369
    r = 1
  end
  if v == 0x656d6974
    r = 1
  end
  if v == 0x666e6f63
    r = 1
  end
  if v == 0x697065
    r = 1
  end
  if v == 0x776172
    r = 1
  end
  if v == 0x646e696b637273
    r = 1
  end
  if v == 0x666572637273
    r = 1
  end
  ret r
endfn

; the width a name ends in (`.u32`), as the text that follows `ld` or `st`; 0 for none. v: the letters after the last dot, packed
fn lw_width v:i64 -> i64
  r = 0
  if v == 0x3875
    r = 0x38
  end
  if v == 0x363175
    r = 0x3631
  end
  if v == 0x323375
    r = 0x3233
  end
  if v == 0x343675
    r = 0x3436
  end
  if v == 0x343669
    r = 0x3436
  end
  if v == 0x3869
    r = 0x7338
  end
  if v == 0x363169
    r = 0x733631
  end
  if v == 0x323369
    r = 0x733233
  end
  ret r
endfn

; the buf and the width of `name[`, where the name is RAW[a .. a+n): returns (length of the buf's name) << 32 | width text
fn lw_index a:i64 n:i64 -> i64
  b = static LBW
  d = -1
  for j 0 n
    if lw_raw(a + j) == 46
      d = j
    end
  end
  if d >= 0
    w = lw_width(lw_pack(a + d + 1, n - d - 1))
    if w != 0
      ret (d << 32) | w
    end
  end
  ; a parameter declared buf16, buf32 or buf64 reads at that width
  k = vget(VLNBW)
  w = 0x38
  for j 0 k
    if b.u32[j * 3 + 1] == n
      same = 1
      o = b.u32[j * 3]
      for i 0 n
        if lw_raw(o + i) != lw_raw(a + i)
          same = 0
        end
      end
      if same != 0
        w = b.u32[j * 3 + 2]
      end
    end
  end
  ret (n << 32) | w
endfn

; ---- the expression parser
fn lw_expr minp:i64 -> i64 !os
  lhs = lw_unary()
  loop
    i = lw_peek()
    if i < 0 break
    b = lw_bin(i)
    if (b >> 32) < minp break
    lw_take()
    ; left before right: a load or call on the left sees memory as it was before the right side runs
    a = lw_val(lhs, 0)
    rhs = lw_expr((b >> 32) + 1)
    v = lw_val(rhs, 0)
    s = vget(VLSP)
    lw_sw(b & 0xffffffff)
    lw_snode(a)
    lw_sc(32)
    lw_snode(v)
    lhs = lw_mk(1, s)
  end
  ret lhs
endfn

fn lw_unary -> i64 !os
  i = lw_peek()
  if lw_tis(i, 45) != 0
    lw_take()
    j = lw_peek()
    if j >= 0
      if lw_digit(lw_raw(lw_tstart(j))) != 0
        lw_take()
        s = vget(VLSP)
        lw_sc(45)
        lw_stok(j)
        ret lw_mk(0, s)
      end
    end
    v = lw_val(lw_unary(), 0)
    s = vget(VLSP)
    lw_sw(0x203020627573)
    lw_snode(v)
    ret lw_mk(1, s)
  end
  if lw_tis(i, 126) != 0
    lw_take()
    v = lw_val(lw_unary(), 0)
    s = vget(VLSP)
    lw_sw(0x20726f78)
    lw_snode(v)
    lw_sw(0x312d20)
    ret lw_mk(1, s)
  end
  if lw_tis(i, 40) != 0
    lw_take()
    e = lw_expr(1)
    lw_want(41)
    ret e
  end
  ret lw_atom()
endfn

fn lw_atom -> i64 !os
  g = static LARG
  i = lw_take()
  a = lw_tstart(i)
  n = lw_tlen(i)
  c = lw_raw(a)
  s = vget(VLSP)
  if lw_digit(c) != 0
    lw_stok(i)
    ret lw_mk(0, s)
  end
  if lw_alpha(c) == 0
    die(103)
  end
  j = lw_peek()
  if lw_tis(j, 40) != 0
    ; a call, or an operation written as one. The arguments wait in LARG, which nested calls share
    lw_take()
    base = vget(VLAP)
    top = base
    if lw_tis(lw_peek(), 41) == 0
      loop
        x = lw_val(lw_expr(1), 0)
        if top u>= 250
          die(101)
        end
        g.u64[top] = x
        top += 1
        vset(VLAP, top)
        if lw_tis(lw_peek(), 44) == 0 break
        lw_take()
      end
    end
    lw_want(41)
    vset(VLAP, base)
    f = lw_func(lw_pack(a, n))
    s = vget(VLSP)
    isop = 0
    if f != 0
      if f == top - base
        isop = 1
      end
    end
    if isop == 0
      lw_sw(0x206c6c6163)
    end
    lw_sraw(a, n)
    for k base top
      lw_sc(32)
      lw_snode(g.u64[k])
    end
    ret lw_mk(1, s)
  end
  if lw_tis(j, 91) != 0
    ; s[i] reads a byte, s.u32[i] at the width named
    w = lw_index(a, n)
    lw_take()
    x = lw_val(lw_expr(1), 0)
    lw_want(93)
    s = vget(VLSP)
    lw_sw(0x646c)
    lw_sw(w & 0xffffffff)
    lw_sc(32)
    lw_sraw(a, w >> 32)
    lw_sc(32)
    lw_snode(x)
    ret lw_mk(1, s)
  end
  lw_stok(i)
  ret lw_mk(0, s)
endfn

; ---- statements. LWT holds the words of the line, split at blanks
fn lw_ws i:i64 -> i64
  t = static LWT
  ret t.u32[i * 2]
endfn

fn lw_wl i:i64 -> i64
  t = static LWT
  ret t.u32[i * 2 + 1]
endfn

fn lw_wv i:i64 -> i64
  ret lw_pack(lw_ws(i), lw_wl(i))
endfn

fn lw_words a:i64 e:i64 !os
  t = static LWT
  n = 0
  p = a
  loop
    while lw_space(lw_at(p, e)) != 0
      p += 1
    end
    if p u>= e break
    q = p
    while q u< e
      if lw_space(lw_raw(q)) != 0 break
      q += 1
    end
    if n u>= 1000
      die(101)
    end
    t.u32[n * 2] = p
    t.u32[n * 2 + 1] = q - p
    n += 1
    p = q
  end
  vset(VLWN, n)
endfn

; 1 when RAW[a .. e) has something only the compact form writes: one of + * / % & | ^ ~ ( ) [ ] < > !, a - that follows a name,
; a number or a bracket, or a - with a blank behind it
fn lw_opch a:i64 e:i64 -> i64
  p = a
  while p u< e
    c = lw_raw(p)
    ; a float literal is looked past: the sign of its exponent is no operation
    if lw_digit(c) != 0
      b = 32
      if p u> a
        b = lw_raw(p - 1)
      end
      if lw_namec(b) == 0
        if lw_word(b) == 0
          k = lw_fltlen(p, e)
          if k != 0
            p += k - 1
            c = 48
          end
        end
      end
    end
    if c == 45
      if p u> a
        b = lw_raw(p - 1)
        if lw_word(b) != 0
          ret 1
        end
        if b == 41
          ret 1
        end
        if b == 93
          ret 1
        end
      end
      if lw_space(lw_at(p + 1, e)) != 0
        ret 1
      end
    else
      if lw_opc(c, 1) != 0
        ret 1
      end
    end
    p += 1
  end
  ret 0
endfn

; one of + * / % & | ^ ~ ( ) [ ], and with wide set also < > !
fn lw_opc c:i64 wide:i64 -> i64
  if c == 45
    ret 0
  end
  if lw_binch(c) != 0
    ret 1
  end
  if c == 126
    ret 1
  end
  if c == 40
    ret 1
  end
  if c == 41
    ret 1
  end
  if c == 91
    ret 1
  end
  if c == 93
    ret 1
  end
  if wide != 0
    if (c | 2) == 62
      ret 1
    end
    if c == 33
      ret 1
    end
  end
  ret 0
endfn

; the word of a comparison the core form knows (eq ne lt le gt ge ult ule ugt uge): 1
fn lw_iscc v:i64 -> i64
  r = 0
  if v == 0x7165
    r = 1
  end
  if v == 0x656e
    r = 1
  end
  if v == 0x746c
    r = 1
  end
  if v == 0x656c
    r = 1
  end
  if v == 0x7467
    r = 1
  end
  if v == 0x6567
    r = 1
  end
  if v == 0x746c75
    r = 1
  end
  if v == 0x656c75
    r = 1
  end
  if v == 0x746775
    r = 1
  end
  if v == 0x656775
    r = 1
  end
  ret r
endfn

; for a token that is == != < <= > >= u< u<= u> u>=: the core word, and with inv set the word of the opposite; else 0
fn lw_cmp v:i64 inv:i64 -> i64
  r = 0
  if v == 0x3d3d
    r = 0x7165
    if inv != 0
      r = 0x656e
    end
  end
  if v == 0x3d21
    r = 0x656e
    if inv != 0
      r = 0x7165
    end
  end
  if v == 0x3c
    r = 0x746c
    if inv != 0
      r = 0x6567
    end
  end
  if v == 0x3d3c
    r = 0x656c
    if inv != 0
      r = 0x7467
    end
  end
  if v == 0x3e
    r = 0x7467
    if inv != 0
      r = 0x656c
    end
  end
  if v == 0x3d3e
    r = 0x6567
    if inv != 0
      r = 0x746c
    end
  end
  if v == 0x3c75
    r = 0x746c75
    if inv != 0
      r = 0x656775
    end
  end
  if v == 0x3d3c75
    r = 0x656c75
    if inv != 0
      r = 0x746775
    end
  end
  if v == 0x3e75
    r = 0x746775
    if inv != 0
      r = 0x656c75
    end
  end
  if v == 0x3d3e75
    r = 0x656775
    if inv != 0
      r = 0x746c75
    end
  end
  ret r
endfn

; a test `A cmp B` in RAW[a .. e): the lines that work A and B out, then the line `HEAD cc a b`, where head is a short word
; with a blank behind it. inv: the opposite comparison (for `while`)
fn lw_cond a:i64 e:i64 head:i64 inv:i64 !os
  lw_lex(a, e)
  lo = vget(VLTI)
  hi = vget(VLTE)
  at = -1
  depth = 0
  for j lo hi
    v = lw_tv(j)
    if v == 40
      depth += 1
    end
    if v == 91
      depth += 1
    end
    if v == 41
      depth -= 1
    end
    if v == 93
      depth -= 1
    end
    if at < 0
      if depth == 0
        if lw_cmp(v, 0) != 0
          at = j
        end
      end
    end
  end
  if at < 0
    die(104)
  end
  vset(VLTI, lo)
  vset(VLTE, at)
  x = lw_val(lw_expr(1), 0)
  if lw_peek() >= 0
    die(105)
  end
  vset(VLTI, at + 1)
  vset(VLTE, hi)
  y = lw_val(lw_expr(1), 0)
  if lw_peek() >= 0
    die(105)
  end
  s = vget(VLSP)
  lw_sw(head)
  lw_sw(lw_cmp(lw_tv(at), inv))
  lw_sc(32)
  lw_snode(x)
  lw_sc(32)
  lw_snode(y)
  lw_oline(lw_mk(0, s))
endfn

; `if`, `while`, `assert`, `dassert`, `expect` with a compact test in the words from 1 up to (not with) word hi. 0: it is a core line
fn lw_test hi:i64 -> i64 !os
  k = lw_wv(0)
  head = 0
  if k == 0x6669
    head = 0x206669
  end
  if k == 0x656c696877
    head = 0x206669
  end
  if k == 0x747265737361
    head = 0x20747265737361
  end
  if k == 0x74726573736164
    head = 0x2074726573736164
  end
  if k == 0x746365707865
    head = 0x20746365707865
  end
  if head == 0
    ret 0
  end
  if hi u< 2
    ret 0
  end
  if lw_iscc(lw_wv(1)) != 0
    ret 0
  end
  a = lw_ws(0) + lw_wl(0)
  e = lw_ws(hi - 1) + lw_wl(hi - 1)
  lw_treset()
  if k == 0x656c696877
    lw_oword(0x706f6f6c)
    lw_cond(a, e, head, 1)
    lw_oword(0x6b61657262)
    lw_oword(0x646e65)
    ret 1
  end
  lw_cond(a, e, head, 0)
  ret 1
endfn

; `for i A B [STEP]` where a bound is an expression: each is worked out once into a name of its own
fn lw_for n:i64 -> i64 !os
  if lw_wv(0) != 0x726f66
    ret 0
  end
  if n u< 4
    ret 0
  end
  if n u> 5
    ret 0
  end
  any = 0
  for j 2 n
    if lw_opch(lw_ws(j), lw_ws(j) + lw_wl(j)) != 0
      any = 1
    end
  end
  if any == 0
    ret 0
  end
  for j 2 n
    if lw_opch(lw_ws(j), lw_ws(j) + lw_wl(j)) != 0
      lw_treset()
      lw_lex(lw_ws(j), lw_ws(j) + lw_wl(j))
      s = vget(VLSP)
      lw_fname(j - 2)
      d = lw_mk(0, s)
      x = lw_val(lw_expr(1), d)
    end
  end
  s = vget(VLSP)
  lw_sw(0x20726f66)
  lw_sraw(lw_ws(1), lw_wl(1))
  for j 2 n
    lw_sc(32)
    if lw_opch(lw_ws(j), lw_ws(j) + lw_wl(j)) != 0
      lw_fname(j - 2)
    else
      lw_sraw(lw_ws(j), lw_wl(j))
    end
  end
  lw_oline(lw_mk(0, s))
  ret 1
endfn

; _fLINE_J: the name of bound j of the `for` on this line
fn lw_fname j:i64 !os
  lw_sw(0x665f)
  lw_sn(vget(VLLN))
  lw_sc(95)
  lw_sn(j)
endfn

; `ret EXPR` and `return EXPR`
fn lw_ret n:i64 e:i64 -> i64 !os
  k = lw_wv(0)
  isret = 0
  if k == 0x746572
    isret = 1
  end
  if k == 0x6e7275746572
    isret = 2
  end
  if isret == 0
    ret 0
  end
  if n u< 2
    ret 0
  end
  a = lw_ws(1)
  if isret == 1
    if n == 2
      if lw_opch(a, e) == 0
        ret 0
      end
    end
  end
  lw_treset()
  lw_lex(a, e)
  x = lw_expr(1)
  if lw_peek() >= 0
    die(105)
  end
  if (x >> 56) != 0
    s = vget(VLSP)
    lw_sw(0x203d20725f)
    lw_snode(x)
    lw_oline(lw_mk(0, s))
    s = vget(VLSP)
    lw_sw(0x725f20746572)
    lw_oline(lw_mk(0, s))
    ret 1
  end
  s = vget(VLSP)
  lw_sw(0x20746572)
  lw_snode(x)
  lw_oline(lw_mk(0, s))
  ret 1
endfn

; the length of an assignment sign at p (= += -= *= /= %= &= |= ^= <<= >>=), or 0
fn lw_asg p:i64 e:i64 -> i64
  c = lw_at(p, e)
  c1 = lw_at(p + 1, e)
  if c == 61
    ret 1
  end
  if c1 == 61
    if lw_binch(c) != 0
      ret 2
    end
  end
  if (c | 2) == 62
    if c1 == c
      if lw_at(p + 2, e) == 61
        ret 3
      end
    end
  end
  ret 0
endfn

; 1 when the first word of RAW[a .. e) is one that begins a core line of its own kind (x = static NAME, x = call f a, ...)
fn lw_corehead a:i64 e:i64 -> i64
  q = a
  while q u< e
    if lw_space(lw_raw(q)) != 0 break
    q += 1
  end
  v = lw_pack(a, q - a)
  r = 0
  if v == 0x7972657571
    r = 1
  end
  if v == 0x636974617473
    r = 1
  end
  if v == 0x6563696c73
    r = 1
  end
  if v == 0x6c6c6163
    r = 1
  end
  if v == 0x6f696d6d
    r = 1
  end
  if v == 0x6472
    r = 1
  end
  if v == 0x797274
    r = 1
  end
  if v == 0x6665726e66
    r = 1
  end
  if v == 0x6e77617073
    r = 1
  end
  if v == 0x6e696f6a
    r = 1
  end
  if v == 0x6c6c616369
    r = 1
  end
  if v == 0x6c6c6163737973
    r = 1
  end
  ret r
endfn

; the digits of a width text: `16s` is 16 for a store
fn lw_wdig w:i64 -> i64
  if (w & 0xff0000) == 0x730000
    ret w & 0xffff
  end
  if (w & 0xff00) == 0x7300
    ret w & 0xff
  end
  ret w
endfn

; NAME = EXPR, NAME op= EXPR, NAME[I] = EXPR, NAME[I] op= EXPR in RAW[a .. e)
fn lw_assign a:i64 e:i64 -> i64 !os
  t = static LT
  if lw_alpha(lw_raw(a)) == 0
    ret 0
  end
  ne = a
  while lw_namec(lw_at(ne, e)) != 0
    ne += 1
  end
  p = ne
  while lw_space(lw_at(p, e)) != 0
    p += 1
  end
  is = -1
  ie = -1
  op = 0
  ol = 0
  if lw_at(p, e) == 91
    ; the index ends at the last ] that has an assignment sign behind it
    q = e
    while q u> p + 1
      q -= 1
      if lw_raw(q) == 93
        r = q + 1
        while lw_space(lw_at(r, e)) != 0
          r += 1
        end
        if lw_asg(r, e) != 0
          is = p + 1
          ie = q
          op = r
          ol = lw_asg(r, e)
          q = p
        end
      end
    end
  end
  if is < 0
    op = p
    ol = lw_asg(p, e)
  end
  if ol == 0
    ret 0
  end
  rs = op + ol
  while lw_space(lw_at(rs, e)) != 0
    rs += 1
  end
  plain = 0
  if ol == 1
    if is < 0
      plain = 1
    end
  end
  if plain != 0
    if rs u>= e
      ret 0
    end
    if lw_raw(rs) == 34
      ret 0
    end
    if lw_opch(rs, e) == 0
      ret 0
    end
    if lw_corehead(rs, e) != 0
      narrow = 0
      for j rs e
        if lw_opc(lw_raw(j), 0) != 0
          narrow = 1
        end
      end
      if narrow == 0
        ret 0
      end
    end
  end
  lw_treset()
  s = vget(VLSP)
  lw_sraw(a, ne - a)
  name = lw_mk(0, s)
  ; the operation of `op=`, as the token before the =
  b = 0
  if ol u> 1
    k = vget(VLNT)
    t.u32[k * 2] = op
    t.u32[k * 2 + 1] = ol - 1
    b = lw_bin(k)
  end
  if is >= 0
    w = lw_index(a, ne - a)
    lw_lex(is, ie)
    ix = lw_val(lw_expr(1), 0)
    cur = 0
    if ol u> 1
      ; the value read gets a temporary of its own before the index's is given up
      cur = lw_tmp()
      s = vget(VLSP)
      lw_sw(0x646c)
      lw_sw(lw_wdig(w & 0xffffffff))
      lw_sc(32)
      lw_sraw(a, w >> 32)
      lw_sc(32)
      lw_snode(ix)
      cur = lw_emit(cur, lw_mk(1, s))
      ; the index is needed again by the store: its temporary is not free yet
      s = vget(VLSP)
      lw_sw(0x2078)
      lw_snode(ix)
      vset(VLFREE, vget(VLFREE) & ~lw_tops(lw_mk(1, s)))
    end
    lw_lex(rs, e)
    x = lw_expr(1)
    if lw_peek() >= 0
      die(105)
    end
    v = lw_val(x, 0)
    if ol u> 1
      s = vget(VLSP)
      lw_sw(b & 0xffffffff)
      lw_snode(cur)
      lw_sc(32)
      lw_snode(v)
      v = lw_emit(0, lw_mk(1, s))
    end
    s = vget(VLSP)
    lw_sw(0x7473)
    lw_sw(lw_wdig(w & 0xffffffff))
    lw_sc(32)
    lw_sraw(a, w >> 32)
    lw_sc(32)
    lw_snode(ix)
    lw_sc(32)
    lw_snode(v)
    lw_oline(lw_mk(0, s))
    ret 1
  end
  lw_lex(rs, e)
  x = lw_expr(1)
  if lw_peek() >= 0
    die(105)
  end
  if ol u> 1
    v = lw_val(x, 0)
    s = vget(VLSP)
    lw_sw(b & 0xffffffff)
    lw_snode(name)
    lw_sc(32)
    lw_snode(v)
    x = lw_mk(1, s)
  end
  v = lw_val(x, name)
  ret 1
endfn

; NAME(ARGS) alone on a line
fn lw_callst a:i64 e:i64 -> i64 !os
  if lw_alpha(lw_raw(a)) == 0
    ret 0
  end
  if lw_raw(e - 1) != 41
    ret 0
  end
  p = a
  while lw_namec(lw_at(p, e)) != 0
    p += 1
  end
  while lw_space(lw_at(p, e)) != 0
    p += 1
  end
  if lw_at(p, e) != 40
    ret 0
  end
  k = lw_wv(0)
  r = 1
  if k == 0x6e66
    r = 0
  end
  if k == 0x676973
    r = 0
  end
  if k == 0x74726f706d69
    r = 0
  end
  if k == 0x7365747962
    r = 0
  end
  if k == 0x656c626174
    r = 0
  end
  if k == 0x796173
    r = 0
  end
  if k == 0x746e697270
    r = 0
  end
  if r == 0
    ret 0
  end
  lw_treset()
  lw_lex(a, e)
  x = lw_atom()
  if lw_peek() >= 0
    die(105)
  end
  lw_oline(x)
  ret 1
endfn

; `fn NAME a b:buf32 -> i64`: a parameter with no type is an i64; buf16, buf32, buf64 is a buf that NAME[i] reads at that width
fn lw_fn n:i64 -> i64 !os
  b = static LBW
  vset(VLNBW, 0)
  change = 0
  stop = n
  for j 2 n
    if j u< stop
      v = lw_wv(j)
      if v == 0x3e2d
        stop = j
      end
      mark = 0
      if v == 0x727369
        mark = 1
      end
      if v == 0x727365
        mark = 1
      end
      if v == 0x3e2d
        mark = 1
      end
      if lw_raw(lw_ws(j)) != 33
        if mark == 0
          colon = -1
          for i 0 lw_wl(j)
            if colon < 0
              if lw_raw(lw_ws(j) + i) == 58
                colon = i
              end
            end
          end
          if colon < 0
            change = 1
          else
            ty = lw_pack(lw_ws(j) + colon + 1, lw_wl(j) - colon - 1)
            w = 0
            if ty == 0x3631667562
              w = 0x3631
            end
            if ty == 0x3233667562
              w = 0x3233
            end
            if ty == 0x3436667562
              w = 0x3436
            end
            if w != 0
              change = 1
              k = vget(VLNBW)
              if k u< 20
                b.u32[k * 3] = lw_ws(j)
                b.u32[k * 3 + 1] = colon
                b.u32[k * 3 + 2] = w
                vset(VLNBW, k + 1)
              end
            end
          end
        end
      end
    end
  end
  if change == 0
    ret 0
  end
  s = vget(VLSP)
  for j 0 n
    if j != 0
      lw_sc(32)
    end
    done = 0
    if j u>= 2
      if j u< stop
        v = lw_wv(j)
        mark = 0
        if v == 0x727369
          mark = 1
        end
        if v == 0x727365
          mark = 1
        end
        if lw_raw(lw_ws(j)) == 33
          mark = 1
        end
        if mark == 0
          colon = -1
          for i 0 lw_wl(j)
            if colon < 0
              if lw_raw(lw_ws(j) + i) == 58
                colon = i
              end
            end
          end
          if colon < 0
            lw_sraw(lw_ws(j), lw_wl(j))
            lw_sw(0x3436693a)
            done = 1
          else
            ty = lw_pack(lw_ws(j) + colon + 1, lw_wl(j) - colon - 1)
            if (ty & 0xffffff) == 0x667562
              if lw_wl(j) - colon - 1 == 5
                lw_sraw(lw_ws(j), colon)
                lw_sw(0x6675623a)
                done = 1
              end
            end
          end
        end
      end
    end
    if done == 0
      lw_sraw(lw_ws(j), lw_wl(j))
    end
  end
  lw_oline(lw_mk(0, s))
  ret 1
endfn

; one line, RAW[a .. e) without blanks around it or a comment: 1 when its core lines were written
fn lw_line a:i64 e:i64 -> i64 !os
  vset(VLSP, 0)
  vset(VLNT, 0)
  vset(VLAP, 0)
  lw_words(a, e)
  n = vget(VLWN)
  k = lw_wv(0)
  if k == 0x6e66
    ret lw_fn(n)
  end
  ; if COND break, if COND cont
  if k == 0x6669
    if n u>= 3
      last = lw_wv(n - 1)
      tail = 0
      if last == 0x6b61657262
        tail = 1
      end
      if last == 0x746e6f63
        tail = 1
      end
      if tail != 0
        if lw_test(n - 1) == 0
          s = vget(VLSP)
          lw_sraw(a, lw_ws(n - 2) + lw_wl(n - 2) - a)
          lw_oline(lw_mk(0, s))
        end
        lw_oword(last)
        lw_oword(0x646e65)
        ret 1
      end
    end
  end
  if lw_test(n) != 0
    ret 1
  end
  if lw_for(n) != 0
    ret 1
  end
  if lw_ret(n, e) != 0
    ret 1
  end
  if lw_assign(a, e) != 0
    ret 1
  end
  ret lw_callst(a, e)
endfn

; RAW to SRC, line by line
fn lowerall !os
  r = static RAW
  s = static SRC
  ; readall leaves the input in SRC, as it always did (NeOS has a readall of its own): it moves to RAW, and SRC is written anew
  n = vget(VSRCLEN)
  vset(VRAWLEN, n)
  i = 0
  while i * 8 < n
    r.u64[i] = s.u64[i]
    i += 1
  end
  vset(VTXW, n + 1)
  p = 0
  ln = 0
  vset(VSRCLEN, 0)
  while p u< n
    ln += 1
    vset(VLLN, ln)
    vset(VLINE, ln)
    e = p
    while e u< n
      if lw_raw(e) == 10 break
      e += 1
    end
    nx = e + 1
    tx = tx_line(p, e)
    if tx != 0
      p = tx
      e = vget(VTXW)
    end
    se = p
    while se u< e
      if lw_raw(se) == 59 break
      se += 1
    end
    sa = p
    while lw_space(lw_at(sa, se)) != 0
      sa += 1
    end
    while se u> sa
      if lw_space(lw_raw(se - 1)) == 0 break
      se -= 1
    end
    h = 0
    if sa u< se
      h = lw_line(sa, se)
    end
    if h == 0
      lw_copy(p, e)
    end
    if tx != 0
      vset(VTXW, tx)
    end
    p = nx
  end
  tx_statics()
  vset(VLOW, 1)
  vset(VLINE, 0)
endfn

; ---------------------------------------------------------------- texts and characters
; "abc" and 'a' are taken out of a line before anything else looks at it, so no later step meets a blank, a comma or a ; inside them.
; A character becomes its number. A text becomes the buf _qN, set on a line before from the static _TN, which starts with these
; bytes; the same text is the same static everywhere. TXL: where each text begins and ends in RAW, quotes included.
; The line without its texts is written behind the input in RAW (from VTXW on).
; The core form of such a static is `static NAME hex 616263`.

fn tx_put c !os
  r = static RAW
  p = vget(VTXW)
  if p u>= 16777215
    die(80)
  end
  r[p] = c
  vset(VTXW, p + 1)
endfn

fn tx_num n !os
  if n u>= 10
    tx_num(udiv(n, 10))
  end
  tx_put(48 + urem(n, 10))
endfn

; the byte a text means at p; what follows it goes to VTXP
fn tx_byte p e -> i64 !os
  c = lw_at(p, e)
  if c != 92
    vset(VTXP, p + 1)
    ret c
  end
  c = lw_at(p + 1, e)
  vset(VTXP, p + 2)
  if c == 'n'
    ret 10
  end
  if c == 't'
    ret 9
  end
  if c == 'r'
    ret 13
  end
  if c == '0'
    ret 0
  end
  if c == 92
    ret c
  end
  if c == 34
    ret c
  end
  if c == 39
    ret c
  end
  if c != 'x'
    die(109)
  end
  if lw_hex(lw_at(p + 2, e)) == 0
    die(109)
  end
  if lw_hex(lw_at(p + 3, e)) == 0
    die(109)
  end
  vset(VTXP, p + 4)
  ret tx_nib(lw_at(p + 2, e)) * 16 + tx_nib(lw_at(p + 3, e))
endfn

fn tx_nib c -> i64
  if c <= '9'
    ret c - '0'
  end
  ret (c | 32) - 'a' + 10
endfn

; where the text or character that begins at p ends (behind its closing quote)
fn tx_end p e -> i64 !os
  q = lw_raw(p)
  i = p + 1
  while i < e
    c = lw_raw(i)
    if c == q
      if i == p + 1
        die(109)
      end
      ret i + 1
    end
    if c == 92
      i += 1
    end
    i += 1
  end
  die(109)
  ret 0
endfn

; a digit pair for every byte of the text RAW[p .. e), quotes included, by way of the function's caller: mode 0 to the scratch line,
; mode 1 to SRC
fn tx_hex p e mode !os
  i = p + 1
  while i < e - 1
    b = tx_byte(i, e)
    i = vget(VTXP)
    j = 4
    while j >= 0
      d = (b >> j) & 15
      if d > 9
        d += 39
      end
      if mode == 0
        tx_put(48 + d)
      else
        lw_oc(48 + d)
      end
      j -= 4
    end
  end
endfn

; the number of the text RAW[p .. e)
fn tx_find p e -> i64 !os
  l = static TXL
  k = vget(VNTX)
  j = 0
  while j < k
    a = l.u64[j * 3]
    if l.u64[j * 3 + 1] - a == e - p
      i = 0
      while i < e - p
        if lw_raw(a + i) != lw_raw(p + i) break
        i += 1
      end
      if i == e - p
        ret j
      end
    end
    j += 1
  end
  if k >= 5000
    die(30)
  end
  l.u64[k * 3] = p
  l.u64[k * 3 + 1] = e
  l.u64[k * 3 + 2] = vget(VLLN)
  vset(VNTX, k + 1)
  ret k
endfn

; the word at token place p of RAW is the packed word w (n letters), with a blank behind it
fn tx_word p e w n -> i64
  if lw_space(lw_at(p + n, e)) == 0
    ret 0
  end
  if lw_pack(p, n) == w
    ret 1
  end
  ret 0
endfn

; the line RAW[a .. e): without a text 0. Else its texts are taken out, the line is written to the scratch, the lines that set the _qN
; go to SRC, and the scratch's start is the result (its end is VTXW)
fn tx_line a e -> i64 !os
  r = static RAW
  i = a
  while i < e
    c = r[i]
    if c == ';'
      ret 0
    end
    if c == 34 break
    if c == 39 break
    i += 1
  end
  if i >= e
    ret 0
  end
  w0 = vget(VTXW)
  while lw_space(r[a]) != 0
    a += 1
  end
  own = tx_word(a, e, K_STATIC, 6)
  i = a
  while i < e
    c = r[i]
    if c == ';' break
    if c == 39
      z = tx_end(i, e)
      b = tx_byte(i + 1, e)
      if vget(VTXP) != z - 1
        die(109)
      end
      tx_num(b)
      i = z
    else
    if c == 34
      z = tx_end(i, e)
      if own != 0
        tx_put('h')
        tx_put('e')
        tx_put('x')
        tx_put(' ')
        tx_hex(i, z, 0)
      else
        k = tx_find(i, z)
        tx_put('_')
        tx_put('q')
        tx_num(k)
        tx_set(k)
      end
      i = z
    else
      tx_put(c)
      i += 1
    end
    end
  end
  ret w0
endfn

; the line `_qK = static _TK`
fn tx_set k !os
  vset(VLSP, 0)
  tx_name('q', k)
  tx_src(0x203d20, 3)
  tx_src(K_STATIC, 6)
  lw_oc(' ')
  tx_name('T', k)
  lw_onl()
endfn

fn tx_src w n !os
  i = 0
  while i < n
    lw_oc((w >> (i * 8)) & 255)
    i += 1
  end
endfn

fn tx_name c k !os
  lw_oc('_')
  lw_oc(c)
  tx_dec(k)
endfn

fn tx_dec n !os
  if n u>= 10
    tx_dec(udiv(n, 10))
  end
  lw_oc(48 + urem(n, 10))
endfn

; behind the last line of the program: the statics that hold the texts
fn tx_statics !os
  l = static TXL
  k = vget(VNTX)
  j = 0
  while j < k
    vset(VLLN, l.u64[j * 3 + 2])
    vset(VLINE, l.u64[j * 3 + 2])
    tx_src(K_STATIC, 6)
    lw_oc(' ')
    tx_name('T', j)
    tx_src(0x20786568 << 8 | 32, 5)
    tx_hex(l.u64[j * 3], l.u64[j * 3 + 1], 1)
    lw_onl()
    j += 1
  end
endfn

; ---- statics with contents. They lie behind all others, in one piece, eight bytes aligned; their bytes follow the code, and the start of
; the program copies them over. TXI: for each its row in STA and where its digits begin and end in SRC

; `static NAME hex 6162`: the size in bytes, noted as entry of TXI. It gets its address in tx_place
fn tx_static k -> i64 !os
  l = static TXI
  n = tlen(3)
  if n & 1 != 0
    die(109)
  end
  j = vget(VNTXI)
  l.u64[j * 2] = k
  l.u64[j * 2 + 1] = tstart(3) | (n << 32)
  vset(VNTXI, j + 1)
  ret n >> 1
endfn

fn tx_place
  l = static TXI
  s = static STA
  k = vget(VNTXI)
  ad = vget(VDATA)
  vset(VTXA, ad)
  j = 0
  while j < k
    i = l.u64[j * 2]
    s.u64[i * 4 + 2] = ad
    ad = (ad + s.u64[i * 4 + 3] + 7) & -8
    j += 1
  end
  vset(VTXN, ad - vget(VTXA))
  vset(VDATA, (ad + 15) & -16)
endfn

; in the start of the program: cld ; lea rsi, the bytes ; mov rdi, the statics ; mov ecx, length ; rep movsb
fn tx_start
  if vget(VNTXI) == 0
    ret
  end
  e1(252)
  e3(72, 141, 53)
  vset(VTXH, here())
  e4(0)
  e3(72, 191, vget(VTXA))
  eb(7, vget(VTXA) >> 8)
  e1(185)
  e4(vget(VTXN))
  e3(243, 164, 144)
endfn

; the bytes, behind the code
fn tx_bytes
  l = static TXI
  s = static SRC
  k = vget(VNTXI)
  if k == 0
    ret
  end
  patch(vget(VTXH), here())
  j = 0
  while j < k
    x = l.u64[j * 2 + 1]
    p = x & 0xffffffff
    e = p + (x >> 32)
    n = 0
    while p < e
      e1(tx_nib(s[p]) * 16 + tx_nib(s[p + 1]))
      p += 2
      n += 1
    end
    while n & 7 != 0
      e1(0)
      n += 1
    end
    j += 1
  end
endfn

; ---------------------------------------------------------------- cells, errors
fn vget k:i64 -> i64
  v = static V
  r = ld64 v k
  ret r
endfn

fn vset k:i64 x:i64
  v = static V
  st64 v k x
endfn

fn outc c:i64 !os
  b = static NUMB
  st8 b 0 c
  w = slice b 0 1
  syscall 1 2 w
endfn

fn outn n:i64 !os
  b = static NUMB
  i = 40
  x = n
  loop
    d = urem x 10
    d = add d 48
    st8 b i d
    x = udiv x 10
    if eq x 0
      break
    end
    i = sub i 1
  end
  k = sub 41 i
  w = slice b i k
  syscall 1 2 w
endfn

; up to eight letters packed in one number, lowest byte first
fn errw w:i64 !os
  x = w
  loop
    if eq x 0
      break
    end
    c = and x 255
    call outc c
    x = shr x 8
  end
endfn

; errors-begin: written by tools/gen_pcerr.py from selfhost/errors.txt, do not edit
fn errtext e:i64 !os
  if eq e 2
    ; more than 30 words on one line
    call errw 0x6168742065726f6d
    call errw 0x726f77203033206e
    call errw 0x6e6f206e6f207364
    call errw 0x656e696c2065
  end
  if eq e 3
    ; a digit that does not belong in this number
    call errw 0x2074696769642061
    call errw 0x656f642074616874
    call errw 0x656220746f6e2073
    call errw 0x206e6920676e6f6c
    call errw 0x6d756e2073696874
    call errw 0x726562
  end
  if eq e 4
    ; a name that is not a number and not a constant
    call errw 0x7420656d616e2061
    call errw 0x6e20736920746168
    call errw 0x6d756e206120746f
    call errw 0x20646e6120726562
    call errw 0x6f63206120746f6e
    call errw 0x746e6174736e
  end
  if eq e 5
    ; a capability pc does not know, or more than 63 of them
    call errw 0x6962617061632061
    call errw 0x206370207974696c
    call errw 0x746f6e2073656f64
    call errw 0x6f202c776f6e6b20
    call errw 0x742065726f6d2072
    call errw 0x6f203336206e6168
    call errw 0x6d6568742066
  end
  if eq e 6
    ; too many names in one function
    call errw 0x796e616d206f6f74
    call errw 0x692073656d616e20
    call errw 0x756620656e6f206e
    call errw 0x6e6f6974636e
  end
  if eq e 7
    ; this name already holds the other kind of value (number or buffer)
    call errw 0x6d616e2073696874
    call errw 0x646165726c612065
    call errw 0x2073646c6f682079
    call errw 0x6568746f20656874
    call errw 0x6f20646e696b2072
    call errw 0x2065756c61762066
    call errw 0x207265626d756e28
    call errw 0x656666756220726f
    call errw 0x2972
  end
  if eq e 8
    ; a buffer name that was never set
    call errw 0x7265666675622061
    call errw 0x687420656d616e20
    call errw 0x6e20736177207461
    call errw 0x7465732072657665
  end
  if eq e 9
    ; a number used where a buffer is needed
    call errw 0x7265626d756e2061
    call errw 0x6877206465737520
    call errw 0x7562206120657265
    call errw 0x2073692072656666
    call errw 0x64656465656e
  end
  if eq e 10
    ; a buffer used where a number is needed
    call errw 0x7265666675622061
    call errw 0x6877206465737520
    call errw 0x756e206120657265
    call errw 0x207369207265626d
    call errw 0x64656465656e
  end
  if eq e 11
    ; a word that is not a comparison (eq ne lt le gt ge ult ule ugt uge)
    call errw 0x742064726f772061
    call errw 0x6e20736920746168
    call errw 0x6d6f63206120746f
    call errw 0x206e6f7369726170
    call errw 0x6c20656e20716528
    call errw 0x20746720656c2074
    call errw 0x7520746c75206567
    call errw 0x752074677520656c
    call errw 0x296567
  end
  if eq e 12
    ; blocks nested more than 200 deep
    call errw 0x6e20736b636f6c62
    call errw 0x6f6d206465747365
    call errw 0x206e616874206572
    call errw 0x7065656420303032
  end
  if eq e 13
    ; too many break or ret jumps in one function
    call errw 0x796e616d206f6f74
    call errw 0x6f206b6165726220
    call errw 0x756a207465722072
    call errw 0x6f206e692073706d
    call errw 0x74636e756620656e
    call errw 0x6e6f69
  end
  if eq e 14
    ; too many calls in the program
    call errw 0x796e616d206f6f74
    call errw 0x6920736c6c616320
    call errw 0x727020656874206e
    call errw 0x6d6172676f
  end
  if eq e 20
    ; fn needs a name
    call errw 0x736465656e206e66
    call errw 0x656d616e206120
  end
  if eq e 21
    ; more than 8000 functions
    call errw 0x6168742065726f6d
    call errw 0x662030303038206e
    call errw 0x736e6f6974636e75
  end
  if eq e 22
    ; this name is defined twice
    call errw 0x6d616e2073696874
    call errw 0x6665642073692065
    call errw 0x6977742064656e69
    call errw 0x6563
  end
  if eq e 23
    ; a result can only be i64
    call errw 0x746c757365722061
    call errw 0x6c6e6f206e616320
    call errw 0x3436692065622079
  end
  if eq e 24
    ; a parameter needs a type: name:i64 or name:buf
    call errw 0x656d617261702061
    call errw 0x6465656e20726574
    call errw 0x6570797420612073
    call errw 0x693a656d616e203a
    call errw 0x616e20726f203436
    call errw 0x6675623a656d
  end
  if eq e 25
    ; a parameter type pc does not know (it has i64 and buf)
    call errw 0x656d617261702061
    call errw 0x6570797420726574
    call errw 0x73656f6420637020
    call errw 0x6f6e6b20746f6e20
    call errw 0x6168207469282077
    call errw 0x6e61203436692073
    call errw 0x296675622064
  end
  if eq e 26
    ; too many parameters: six registers, and a buffer takes two
    call errw 0x796e616d206f6f74
    call errw 0x74656d6172617020
    call errw 0x786973203a737265
    call errw 0x6574736967657220
    call errw 0x20646e61202c7372
    call errw 0x7265666675622061
    call errw 0x742073656b617420
    call errw 0x6f77
  end
  if eq e 27
    ; const needs a name and a value
    call errw 0x656e2074736e6f63
    call errw 0x616e206120736465
    call errw 0x6120646e6120656d
    call errw 0x65756c617620
  end
  if eq e 28
    ; more than 16000 constants
    call errw 0x6168742065726f6d
    call errw 0x203030303631206e
    call errw 0x746e6174736e6f63
    call errw 0x73
  end
  if eq e 29
    ; static needs a name and a size (mmio also an address)
    call errw 0x6e20636974617473
    call errw 0x6e20612073646565
    call errw 0x20646e6120656d61
    call errw 0x2820657a69732061
    call errw 0x736c61206f696d6d
    call errw 0x646461206e61206f
    call errw 0x2973736572
  end
  if eq e 30
    ; more than 8000 statics or 5000 texts
    call errw 0x6168742065726f6d
    call errw 0x732030303038206e
    call errw 0x6f20736369746174
    call errw 0x7420303030352072
    call errw 0x73747865
  end
  if eq e 31
    ; a static of size 0 or over 1 GiB
    call errw 0x6369746174732061
    call errw 0x657a697320666f20
    call errw 0x766f20726f203020
    call errw 0x4269472031207265
  end
  if eq e 32
    ; fn inside a function: an endfn is missing above
    call errw 0x6469736e69206e66
    call errw 0x636e756620612065
    call errw 0x6e61203a6e6f6974
    call errw 0x69206e66646e6520
    call errw 0x6e697373696d2073
    call errw 0x65766f62612067
  end
  if eq e 33
    ; endfn with no function open
    call errw 0x6977206e66646e65
    call errw 0x7566206f6e206874
    call errw 0x6f206e6f6974636e
    call errw 0x6e6570
  end
  if eq e 34
    ; endfn while a block is still open: an end is missing
    call errw 0x6877206e66646e65
    call errw 0x6c62206120656c69
    call errw 0x73207369206b636f
    call errw 0x65706f206c6c6974
    call errw 0x6e65206e61203a6e
    call errw 0x73696d2073692064
    call errw 0x676e6973
  end
  if eq e 35
    ; a function with a result must end in ret
    call errw 0x6974636e75662061
    call errw 0x2068746977206e6f
    call errw 0x746c757365722061
    call errw 0x6e65207473756d20
    call errw 0x746572206e692064
  end
  if eq e 40
    ; more than six registers of arguments in a call
    call errw 0x6168742065726f6d
    call errw 0x657220786973206e
    call errw 0x2073726574736967
    call errw 0x6d7567726120666f
    call errw 0x206e692073746e65
    call errw 0x6c6c61632061
  end
  if eq e 41
    ; a function that does not exist
    call errw 0x6974636e75662061
    call errw 0x2074616874206e6f
    call errw 0x746f6e2073656f64
    call errw 0x747369786520
  end
  if eq e 42
    ; wrong number of arguments for this function
    call errw 0x756e20676e6f7277
    call errw 0x20666f207265626d
    call errw 0x746e656d75677261
    call errw 0x687420726f662073
    call errw 0x74636e7566207369
    call errw 0x6e6f69
  end
  if eq e 43
    ; the function called needs a capability this function does not have
    call errw 0x636e756620656874
    call errw 0x6c6163206e6f6974
    call errw 0x6465656e2064656c
    call errw 0x6170616320612073
    call errw 0x74207974696c6962
    call errw 0x636e756620736968
    call errw 0x656f64206e6f6974
    call errw 0x616820746f6e2073
    call errw 0x6576
  end
  if eq e 44
    ; syscall needs !os on this function
    call errw 0x206c6c6163737973
    call errw 0x6f2120736465656e
    call errw 0x696874206e6f2073
    call errw 0x6974636e75662073
    call errw 0x6e6f
  end
  if eq e 45
    ; this operation needs a capability this function does not have
    call errw 0x65706f2073696874
    call errw 0x6e206e6f69746172
    call errw 0x6320612073646565
    call errw 0x74696c6962617061
    call errw 0x6620736968742079
    call errw 0x206e6f6974636e75
    call errw 0x746f6e2073656f64
    call errw 0x6576616820
  end
  if eq e 46
    ; in needs: x = in8 PORT (or in16, in32)
    call errw 0x736465656e206e69
    call errw 0x6e69203d2078203a
    call errw 0x282054524f502038
    call errw 0x2c36316e6920726f
    call errw 0x2932336e6920
  end
  if eq e 47
    ; out needs: out8 PORT VALUE (or out16, out32)
    call errw 0x6465656e2074756f
    call errw 0x203874756f203a73
    call errw 0x4c41562054524f50
    call errw 0x6f20726f28204555
    call errw 0x756f202c36317475
    call errw 0x29323374
  end
  if eq e 48
    ; no syscall in a bare program
    call errw 0x6163737973206f6e
    call errw 0x2061206e69206c6c
    call errw 0x6f72702065726162
    call errw 0x6d617267
  end
  if eq e 49
    ; rdtsc takes nothing: x = rdtsc
    call errw 0x6174206373746472
    call errw 0x68746f6e2073656b
    call errw 0x3d2078203a676e69
    call errw 0x637374647220
  end
  if eq e 50
    ; this function gives no result to assign
    call errw 0x6e75662073696874
    call errw 0x6967206e6f697463
    call errw 0x72206f6e20736576
    call errw 0x6f7420746c757365
    call errw 0x6e676973736120
  end
  if eq e 51
    ; slice needs: w = slice BUF START LENGTH
    call errw 0x656e206563696c73
    call errw 0x3d2077203a736465
    call errw 0x42206563696c7320
    call errw 0x5452415453204655
    call errw 0x4854474e454c20
  end
  if eq e 52
    ; no static or mmio of this name
    call errw 0x6974617473206f6e
    call errw 0x696d6d20726f2063
    call errw 0x69687420666f206f
    call errw 0x656d616e2073
  end
  if eq e 53
    ; a load needs: x = ld8 BUF INDEX
    call errw 0x6e2064616f6c2061
    call errw 0x2078203a73646565
    call errw 0x55422038646c203d
    call errw 0x5845444e492046
  end
  if eq e 54
    ; an operation pc does not know, or with the wrong number of values
    call errw 0x617265706f206e61
    call errw 0x206370206e6f6974
    call errw 0x746f6e2073656f64
    call errw 0x6f202c776f6e6b20
    call errw 0x7420687469772072
    call errw 0x676e6f7277206568
    call errw 0x207265626d756e20
    call errw 0x65756c617620666f
    call errw 0x73
  end
  if eq e 55
    ; an operation on one value that pc does not know
    call errw 0x617265706f206e61
    call errw 0x206e6f206e6f6974
    call errw 0x756c617620656e6f
    call errw 0x7020746168742065
    call errw 0x6e2073656f642063
    call errw 0x776f6e6b20746f
  end
  if eq e 56
    ; an assignment pc cannot read
    call errw 0x6769737361206e61
    call errw 0x637020746e656d6e
    call errw 0x20746f6e6e616320
    call errw 0x64616572
  end
  if eq e 57
    ; a number assigned to a name that holds a buffer
    call errw 0x7265626d756e2061
    call errw 0x656e676973736120
    call errw 0x6e2061206f742064
    call errw 0x7461687420656d61
    call errw 0x612073646c6f6820
    call errw 0x72656666756220
  end
  if eq e 58
    ; a store needs: st8 BUF INDEX VALUE
    call errw 0x2065726f74732061
    call errw 0x73203a736465656e
    call errw 0x4920465542203874
    call errw 0x4c4156205845444e
    call errw 0x4555
  end
  if eq e 60
    ; end with no block open
    call errw 0x6874697720646e65
    call errw 0x636f6c62206f6e20
    call errw 0x6e65706f206b
  end
  if eq e 61
    ; ret needs a value in a function with a result
    call errw 0x6465656e20746572
    call errw 0x756c617620612073
    call errw 0x662061206e692065
    call errw 0x206e6f6974636e75
    call errw 0x7220612068746977
    call errw 0x746c757365
  end
  if eq e 62
    ; ret with a value in a function with no result
    call errw 0x6874697720746572
    call errw 0x65756c6176206120
    call errw 0x75662061206e6920
    call errw 0x77206e6f6974636e
    call errw 0x72206f6e20687469
    call errw 0x746c757365
  end
  if eq e 63
    ; if needs: if CC A B
    call errw 0x736465656e206669
    call errw 0x204343206669203a
    call errw 0x422041
  end
  if eq e 64
    ; else with no if
    call errw 0x7469772065736c65
    call errw 0x6669206f6e2068
  end
  if eq e 65
    ; while needs: while CC A B
    call errw 0x656e20656c696877
    call errw 0x696877203a736465
    call errw 0x204120434320656c
    call errw 0x42
  end
  if eq e 66
    ; for needs: for I FROM TO (and a step)
    call errw 0x6465656e20726f66
    call errw 0x4920726f66203a73
    call errw 0x4f54204d4f524620
    call errw 0x206120646e612820
    call errw 0x2970657473
  end
  if eq e 67
    ; break outside a loop
    call errw 0x756f206b61657262
    call errw 0x2061206564697374
    call errw 0x706f6f6c
  end
  if eq e 68
    ; continue outside a loop block
    call errw 0x65756e69746e6f63
    call errw 0x6564697374756f20
    call errw 0x20706f6f6c206120
    call errw 0x6b636f6c62
  end
  if eq e 69
    ; assert needs: assert CC A B
    call errw 0x6e20747265737361
    call errw 0x7361203a73646565
    call errw 0x2043432074726573
    call errw 0x422041
  end
  if eq e 70
    ; a statement pc does not know
    call errw 0x6d65746174732061
    call errw 0x6420637020746e65
    call errw 0x20746f6e2073656f
    call errw 0x776f6e6b
  end
  if eq e 80
    ; the source is over 16 MiB
    call errw 0x72756f7320656874
    call errw 0x766f207369206563
    call errw 0x694d203631207265
    call errw 0x42
  end
  if eq e 81
    ; the source could not be read
    call errw 0x72756f7320656874
    call errw 0x646c756f63206563
    call errw 0x20656220746f6e20
    call errw 0x64616572
  end
  if eq e 82
    ; import is not supported: join the files before compiling
    call errw 0x692074726f706d69
    call errw 0x757320746f6e2073
    call errw 0x3a646574726f7070
    call errw 0x6874206e696f6a20
    call errw 0x2073656c69662065
    call errw 0x632065726f666562
    call errw 0x676e696c69706d6f
  end
  if eq e 83
    ; a statement outside any function
    call errw 0x6d65746174732061
    call errw 0x7374756f20746e65
    call errw 0x20796e6120656469
    call errw 0x6e6f6974636e7566
  end
  if eq e 84
    ; the file ends inside a function: an endfn is missing
    call errw 0x656c696620656874
    call errw 0x6e692073646e6520
    call errw 0x6620612065646973
    call errw 0x3a6e6f6974636e75
    call errw 0x66646e65206e6120
    call errw 0x73696d207369206e
    call errw 0x676e6973
  end
  if eq e 85
    ; target needs one word: bare or user
    call errw 0x6e20746567726174
    call errw 0x656e6f2073646565
    call errw 0x62203a64726f7720
    call errw 0x7520726f20657261
    call errw 0x726573
  end
  if eq e 86
    ; target must come before every function and static
    call errw 0x6d20746567726174
    call errw 0x656d6f6320747375
    call errw 0x2065726f66656220
    call errw 0x7566207972657665
    call errw 0x61206e6f6974636e
    call errw 0x697461747320646e
    call errw 0x63
  end
  if eq e 87
    ; map needs one number from 3 to 9, and may have the word lines behind it
    call errw 0x6465656e2070616d
    call errw 0x756e20656e6f2073
    call errw 0x6f7266207265626d
    call errw 0x39206f742033206d
    call errw 0x616d20646e61202c
    call errw 0x7420657661682079
    call errw 0x2064726f77206568
    call errw 0x65622073656e696c
    call errw 0x746920646e6968
  end
  if eq e 90
    ; there is no function main
    call errw 0x7369206572656874
    call errw 0x636e7566206f6e20
    call errw 0x69616d206e6f6974
    call errw 0x6e
  end
  if eq e 91
    ; main takes nothing and gives an i64
    call errw 0x6b6174206e69616d
    call errw 0x6968746f6e207365
    call errw 0x6720646e6120676e
    call errw 0x206e612073657669
    call errw 0x343669
  end
  if eq e 92
    ; a function is called but was never written
    call errw 0x6974636e75662061
    call errw 0x6163207369206e6f
    call errw 0x7475622064656c6c
    call errw 0x76656e2073617720
    call errw 0x7474697277207265
    call errw 0x6e65
  end
  if eq e 93
    ; the program could not be written out
    call errw 0x676f727020656874
    call errw 0x6c756f63206d6172
    call errw 0x656220746f6e2064
    call errw 0x6e65747469727720
    call errw 0x74756f20
  end
  if eq e 94
    ; the program is too large for its target
    call errw 0x676f727020656874
    call errw 0x74207369206d6172
    call errw 0x656772616c206f6f
    call errw 0x73746920726f6620
    call errw 0x74656772617420
  end
  if eq e 95
    ; an interrupt function takes nothing and gives nothing
    call errw 0x7265746e69206e61
    call errw 0x6e75662074707572
    call errw 0x6174206e6f697463
    call errw 0x68746f6e2073656b
    call errw 0x20646e6120676e69
    call errw 0x6f6e207365766967
    call errw 0x676e696874
  end
  if eq e 96
    ; an interrupt function cannot be called
    call errw 0x7265746e69206e61
    call errw 0x6e75662074707572
    call errw 0x6163206e6f697463
    call errw 0x20656220746f6e6e
    call errw 0x64656c6c6163
  end
  if eq e 97
    ; iframe only inside an interrupt function
    call errw 0x6f20656d61726669
    call errw 0x69736e6920796c6e
    call errw 0x6e69206e61206564
    call errw 0x2074707572726574
    call errw 0x6e6f6974636e7566
  end
  if eq e 98
    ; a hardware operation with the wrong number of words
    call errw 0x6177647261682061
    call errw 0x617265706f206572
    call errw 0x746977206e6f6974
    call errw 0x7277206568742068
    call errw 0x626d756e20676e6f
    call errw 0x6f7720666f207265
    call errw 0x736472
  end
  if eq e 100
    ; a sign the compact form does not know
    call errw 0x74206e6769732061
    call errw 0x61706d6f63206568
    call errw 0x206d726f66207463
    call errw 0x746f6e2073656f64
    call errw 0x776f6e6b20
  end
  if eq e 101
    ; a line too long or too deep for the compact form
    call errw 0x7420656e696c2061
    call errw 0x20676e6f6c206f6f
    call errw 0x64206f6f7420726f
    call errw 0x20726f6620706565
    call errw 0x706d6f6320656874
    call errw 0x6d726f6620746361
  end
  if eq e 102
    ; an expression that needs more than 62 temporaries
    call errw 0x6572707865206e61
    call errw 0x6874206e6f697373
    call errw 0x736465656e207461
    call errw 0x68742065726f6d20
    call errw 0x6574203236206e61
    call errw 0x65697261726f706d
    call errw 0x73
  end
  if eq e 103
    ; an expression that stops short
    call errw 0x6572707865206e61
    call errw 0x6874206e6f697373
    call errw 0x73706f7473207461
    call errw 0x74726f687320
  end
  if eq e 104
    ; a test with no comparison in it
    call errw 0x7720747365742061
    call errw 0x63206f6e20687469
    call errw 0x6f73697261706d6f
    call errw 0x7469206e69206e
  end
  if eq e 105
    ; words left over after an expression
    call errw 0x656c207364726f77
    call errw 0x207265766f207466
    call errw 0x6e61207265746661
    call errw 0x7373657270786520
    call errw 0x6e6f69
  end
  if eq e 106
    ; a float literal pc cannot read, or one of over 800 digits
    call errw 0x2074616f6c662061
    call errw 0x206c61726574696c
    call errw 0x6f6e6e6163206370
    call errw 0x202c646165722074
    call errw 0x6f20656e6f20726f
    call errw 0x38207265766f2066
    call errw 0x7469676964203030
    call errw 0x73
  end
  if eq e 107
    ; a vector operation with the wrong number of buffers or values
    call errw 0x726f746365762061
    call errw 0x6974617265706f20
    call errw 0x2068746977206e6f
    call errw 0x6e6f727720656874
    call errw 0x7265626d756e2067
    call errw 0x6666756220666f20
    call errw 0x7620726f20737265
    call errw 0x7365756c61
  end
  if eq e 108
    ; this name was set inside a block that has ended: set it before the block
    call errw 0x6d616e2073696874
    call errw 0x6573207361772065
    call errw 0x656469736e692074
    call errw 0x6b636f6c62206120
    call errw 0x6168207461687420
    call errw 0x3a6465646e652073
    call errw 0x2074692074657320
    call errw 0x742065726f666562
    call errw 0x6b636f6c62206568
  end
  if eq e 109
    ; a text or character that is empty, has no end, or has a \ that means nothing
    call errw 0x6f20747865742061
    call errw 0x6361726168632072
    call errw 0x7461687420726574
    call errw 0x74706d6520736920
    call errw 0x6e20736168202c79
    call errw 0x6f202c646e65206f
    call errw 0x2061207361682072
    call errw 0x6d2074616874205c
    call errw 0x746f6e20736e6165
    call errw 0x676e6968
  end
endfn
; errors-end

; line ln of the text t (n bytes), indented by two spaces; nothing when there is no such line
fn errline t:buf n:i64 ln:i64 !os
  i = 0
  k = 1
  loop
    if uge i n
      break
    end
    if eq k ln
      break
    end
    c = ld8 t i
    if eq c 10
      k = add k 1
    end
    i = add i 1
  end
  if ult i n
    call outc 32
    call outc 32
    m = 0
    loop
      if uge i n
        break
      end
      c = ld8 t i
      if eq c 10
        break
      end
      if uge m 200
        break
      end
      if ult c 32
        c = 32
      end
      call outc c
      i = add i 1
      m = add m 1
    end
    call outc 10
  end
endfn

; "pc: error E line N: what it means" on stderr, then the line itself, exit status 1.
; Errors 90 to 94 are about the whole program and name no line.
fn die e:i64 !os
  t = static RAW
  call errw 0x6f727265203a6370
  call outc 114
  call outc 32
  call outn e
  ln = call vget VLINE
  ; after the compact form was lowered a line of SRC is not a line of the input: LMAP knows which it came from
  ln = call srcline ln
  if uge e 90
    if ule e 94
      ln = 0
    end
  end
  if ne ln 0
    call errw 0x20656e696c20
    call outn ln
  end
  call outc 58
  call outc 32
  call errtext e
  call outc 10
  if ne ln 0
    n = call vget VRAWLEN
    call errline t n ln
  end
  syscall 60 1
endfn

; ---------------------------------------------------------------- tokens
fn tstart i:i64 -> i64
  t = static TOK
  j = mul i 2
  r = ld32 t j
  ret r
endfn

fn tlen i:i64 -> i64
  t = static TOK
  j = mul i 2
  j = add j 1
  r = ld32 t j
  ret r
endfn

; the bytes of SRC[a .. a+n) packed little-endian into one integer (n <= 8), else -1
fn pack a:i64 n:i64 -> i64
  s = static SRC
  r = -1
  if ule n 8
    r = 0
    for j 0 n
      p = add a j
      c = ld8 s p
      h = mul j 8
      c = shl c h
      r = or r c
    end
  end
  ret r
endfn

fn tv i:i64 -> i64
  a = call tstart i
  n = call tlen i
  r = call pack a n
  ret r
endfn

fn issep c:i64 -> i64
  r = 0
  if eq c 32
    r = 1
  end
  if eq c 9
    r = 1
  end
  if eq c 44
    r = 1
  end
  if eq c 13
    r = 1
  end
  if eq c 10
    r = 1
  end
  if eq c 59
    r = 1
  end
  ret r
endfn

; split the next line into tokens; 0 at end of input
fn nextline -> i64 !os
  s = static SRC
  t = static TOK
  n = call vget VSRCLEN
  p = call vget VPOS
  if uge p n
    ret 0
  end
  ln = call vget VLINE
  ln = add ln 1
  call vset VLINE ln
  nt = 0
  cmt = 0
  loop
    if uge p n
      break
    end
    c = ld8 s p
    if eq c 10
      p = add p 1
      break
    end
    if eq c 59
      cmt = 1
    end
    q = call issep c
    if ne cmt 0
      q = 1
    end
    if eq q 0
      ts = p
      while ult p n
        c = ld8 s p
        q = call issep c
        if ne q 0
          break
        end
        p = add p 1
      end
      if uge nt 30
        call die 2
      end
      j = mul nt 2
      st32 t j ts
      j = add j 1
      tl = sub p ts
      st32 t j tl
      nt = add nt 1
    else
      p = add p 1
    end
  end
  call vset VNTOK nt
  call vset VPOS p
  ret 1
endfn

fn same a:i64 n:i64 b:i64 m:i64 -> i64
  r = 0
  if eq n m
    s = static SRC
    r = 1
    for j 0 n
      p = add a j
      q = add b j
      x = ld8 s p
      y = ld8 s q
      if ne x y
        r = 0
        break
      end
    end
  end
  ret r
endfn

; position of ':' inside token i, or -1
fn colon i:i64 -> i64
  s = static SRC
  a = call tstart i
  n = call tlen i
  r = -1
  for j 0 n
    p = add a j
    c = ld8 s p
    if eq c 58
      if lt r 0
        r = j
      end
    end
  end
  ret r
endfn

fn isnum i:i64 -> i64
  s = static SRC
  a = call tstart i
  n = call tlen i
  c = ld8 s a
  r = 0
  if eq c 45
    if ugt n 1
      a = add a 1
      c = ld8 s a
    end
  end
  if uge c 48
    if ule c 57
      r = 1
    end
  end
  ret r
endfn

fn num i:i64 -> i64 !os
  s = static SRC
  a = call tstart i
  n = call tlen i
  e = add a n
  fl = call fl_is a e
  if ne fl 0
    r = call fl_num a e
    ret r
  end
  neg = 0
  c = ld8 s a
  if eq c 45
    neg = 1
    a = add a 1
  end
  hx = 0
  p1 = add a 1
  if ult p1 e
    c = ld8 s a
    c2 = ld8 s p1
    if eq c 48
      if eq c2 120
        hx = 1
        a = add a 2
      end
    end
  end
  base = 10
  if ne hx 0
    base = 16
  end
  v = 0
  while ult a e
    c = ld8 s a
    d = 99
    if uge c 48
      if ule c 57
        d = sub c 48
      end
    end
    if ne hx 0
      if uge c 97
        if ule c 102
          d = sub c 87
        end
      end
      if uge c 65
        if ule c 70
          d = sub c 55
        end
      end
    end
    if uge d base
      call die 3
    end
    v = mul v base
    v = add v d
    a = add a 1
  end
  if ne neg 0
    v = sub 0 v
  end
  ret v
endfn

; ---------------------------------------------------------------- tables
fn findcon i:i64 -> i64
  c = static CON
  a = call tstart i
  n = call tlen i
  k = call vget VNCON
  r = -1
  for j 0 k
    b = mul j 3
    o = ld64 c b
    b = add b 1
    m = ld64 c b
    q = call same a n o m
    if ne q 0
      r = j
    end
  end
  ret r
endfn

; value of a number or constant token
fn cval i:i64 -> i64 !os
  r = 0
  q = call isnum i
  if ne q 0
    r = call num i
  else
    j = call findcon i
    if lt j 0
      call noname i 4
    end
    c = static CON
    b = mul j 3
    b = add b 2
    r = ld64 c b
  end
  ret r
endfn

fn findfn a:i64 n:i64 -> i64
  f = static FNT
  k = call vget VNFN
  r = -1
  for j 0 k
    b = mul j 12
    o = ld64 f b
    b = add b 1
    m = ld64 f b
    q = call same a n o m
    if ne q 0
      r = j
    end
  end
  ret r
endfn

fn fget j:i64 f_:i64 -> i64
  f = static FNT
  b = mul j 12
  b = add b f_
  r = ld64 f b
  ret r
endfn

fn fset j:i64 f_:i64 x:i64
  f = static FNT
  b = mul j 12
  b = add b f_
  st64 f b x
endfn

; the next line read is the first of function fi's body
fn gobody fi:i64
  x = call fget fi 11
  ln = shr x 32
  call vset VLINE ln
  x = and x 0xffffffff
  call vset VPOS x
endfn

fn findsta i:i64 -> i64
  c = static STA
  a = call tstart i
  n = call tlen i
  k = call vget VNSTA
  r = -1
  for j 0 k
    b = mul j 4
    o = ld64 c b
    b = add b 1
    m = ld64 c b
    q = call same a n o m
    if ne q 0
      r = j
    end
  end
  ret r
endfn

; capability name (packed) -> its bit
fn capbit pv:i64 -> i64 !os
  if lt pv 0
    call die 5
  end
  c = static CAP
  k = call vget VNCAP
  r = -1
  for j 0 k
    x = ld64 c j
    if eq x pv
      r = j
    end
  end
  if lt r 0
    if uge k 63
      call die 5
    end
    st64 c k pv
    r = k
    k = add k 1
    call vset VNCAP k
  end
  r = shl 1 r
  ret r
endfn

; ---------------------------------------------------------------- locals: [name off, name len, slot, type]
; the names nl .. VNLOC - 1 end here with their block. They are remembered, so that a later use can be told why it fails.
; Not inside a function compiled in place: its names are not the ones the caller wrote.
fn bury nl
  l = static LOC
  g = static DEAD
  k = vget(VNDEAD)
  e = vget(VNLOC)
  if vget(VFLOOR) != 0
    ret
  end
  j = nl
  while j < e
    if k < 4096
      g.u64[k * 2] = l.u64[j * 4]
      g.u64[k * 2 + 1] = l.u64[j * 4 + 1]
      k += 1
    end
    j += 1
  end
  vset(VNDEAD, k)
endfn

; error e for the unknown name at token i; error 108 when the name was set in a block of this function that has ended
fn noname i e !os
  g = static DEAD
  a = tstart(i)
  n = tlen(i)
  k = vget(VNDEAD)
  while k > 0
    k -= 1
    if same(a, n, g.u64[k * 2], g.u64[k * 2 + 1]) != 0
      die(108)
    end
  end
  die(e)
endfn

fn findloc i:i64 -> i64
  l = static LOC
  a = call tstart i
  n = call tlen i
  j = call vget VNLOC
  lo = call vget VFLOOR
  r = -1
  while ugt j lo
    j = sub j 1
    b = mul j 4
    o = ld64 l b
    b = add b 1
    m = ld64 l b
    q = call same a n o m
    if ne q 0
      r = j
      break
    end
  end
  ret r
endfn

fn lget j:i64 f_:i64 -> i64
  l = static LOC
  b = mul j 4
  b = add b f_
  r = ld64 l b
  ret r
endfn

fn addloc a:i64 n:i64 s:i64 ty:i64 !os
  k = call vget VNLOC
  if uge k 2000
    call die 6
  end
  l = static LOC
  b = mul k 4
  st64 l b a
  b = add b 1
  st64 l b n
  b = add b 1
  st64 l b s
  b = add b 1
  st64 l b ty
  k = add k 1
  call vset VNLOC k
endfn

fn declare a:i64 n:i64 ty:i64 -> i64 !os
  s = call vget VNSLOT
  call addloc a n s ty
  ns = add s 1
  if ne ty 0
    ns = add s 2
  end
  call vset VNSLOT ns
  m = call vget VMAXS
  if ugt ns m
    if uge ns 4000
      call die 6
    end
    call vset VMAXS ns
  end
  call home a n ty s
  ret s
endfn

; slot of name token i as type ty (0 int, 1 buf), declaring it when new
fn target i:i64 ty:i64 -> i64 !os
  j = call findloc i
  r = 0
  if lt j 0
    a = call tstart i
    n = call tlen i
    r = call declare a n ty
  else
    t = call lget j 3
    if ne t ty
      call die 7
    end
    r = call lget j 2
  end
  ret r
endfn

fn bufslot i:i64 -> i64 !os
  j = call findloc i
  if lt j 0
    call noname i 8
  end
  t = call lget j 3
  if eq t 0
    call die 9
  end
  r = call lget j 2
  ret r
endfn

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
; ---------------------------------------------------------------- blocks: [kind, nloc, a, b, c, body, 3 tokens]  kinds 1 if 2 else 3 loop 4 for
fn bget j:i64 f_:i64 -> i64
  l = static BLK
  b = mul j 16
  b = add b f_
  r = ld64 l b
  ret r
endfn

fn bset j:i64 f_:i64 x:i64
  l = static BLK
  b = mul j 16
  b = add b f_
  st64 l b x
endfn

fn bpush kind:i64 a:i64 -> i64 !os
  k = call vget VNBLK
  if uge k 200
    call die 12
  end
  call bset k 0 kind
  nl = call vget VNLOC
  call bset k 1 nl
  call bset k 2 a
  call bset k 3 0
  call bset k 4 0
  call bset k 5 0
  ns = call vget VNSLOT
  call bset k 12 ns
  k1 = add k 1
  call vset VNBLK k1
  if uge kind 3
    lp = call vget VLOOPS
    lp = add lp 1
    call vset VLOOPS lp
  end
  ret k
endfn

; keep the condition (token i, then operands j and j+1) of loop block k: `end` tests it again, so a round has one jump
fn keepcond k:i64 i:i64 j:i64
  h = call here
  call bset k 5 h
  t = i
  for n 0 3
    a = call tstart t
    f = add n n
    f = add f 6
    call bset k f a
    a = call tlen t
    f = add f 1
    call bset k f a
    t = add j n
  end
endfn

; put the kept tokens back as tokens 29, 30, 31
fn backcond k:i64
  t = static TOK
  for n 0 3
    f = add n n
    g = add f 58
    f = add f 6
    a = call bget k f
    st32 t g a
    g = add g 1
    f = add f 1
    a = call bget k f
    st32 t g a
  end
endfn

; the condition last compared (kept as tokens 26, 27, 28 by `onlybreak`) ends loop block k: `end` tests it again and jumps back when
; it does not hold
fn backcond2 k:i64
  t = static TOK
  h = call here
  call bset k 5 h
  call bset k 4 1
  for n 0 3
    g = add n n
    g = add g 52
    f = add n n
    f = add f 6
    a = ld32 t g
    call bset k f a
    g = add g 1
    f = add f 1
    a = ld32 t g
    call bset k f a
  end
endfn

; Are the next two lines `break` and `end`? Then they are taken (1). Otherwise nothing is read (0). The `if` line's tokens 1, 2, 3 are
; kept as tokens 26, 27, 28.
fn onlybreak -> i64 !os
  t = static TOK
  for n 2 8
    g = add n 50
    a = ld32 t n
    st32 t g a
  end
  ps = call vget VPOS
  ln = call vget VLINE
  r = 0
  ok = call nextline
  if ne ok 0
    nt = call vget VNTOK
    v = call tv 0
    if eq nt 1
      if eq v K_BREAK
        ok = call nextline
        if ne ok 0
          nt = call vget VNTOK
          v = call tv 0
          if eq nt 1
            if eq v K_END
              r = 1
            end
          end
        end
      end
    end
  end
  if eq r 0
    call vset VPOS ps
    call vset VLINE ln
  end
  ret r
endfn

; the near jcc whose hole is at p gets condition c
fn setcc p:i64 c:i64
  o = static OUT
  p = sub p 1
  st8 o p c
endfn

fn jccback c:i64 to:i64
  p = call jccnear c
  call patch p to
endfn

; innermost loop block, or -1
fn innerloop -> i64
  j = call vget VNBLK
  r = -1
  while ugt j 0
    j = sub j 1
    k = call bget j 0
    if uge k 3
      r = j
      break
    end
  end
  ret r
endfn

fn addbrk blk:i64 at:i64 !os
  l = static BRK
  k = call vget VNBRK
  if uge k 16000
    call die 13
  end
  b = mul k 2
  st64 l b blk
  b = add b 1
  st64 l b at
  k = add k 1
  call vset VNBRK k
endfn

fn patchbrk blk:i64 to:i64
  l = static BRK
  k = call vget VNBRK
  while ugt k 0
    j = sub k 1
    b = mul j 2
    x = ld64 l b
    if ne x blk
      break
    end
    b = add b 1
    at = ld64 l b
    call patch at to
    k = j
  end
  call vset VNBRK k
endfn

fn addcfx at:i64 fi:i64 !os
  l = static CFX
  k = call vget VNCFX
  if uge k 64000
    call die 14
  end
  b = mul k 2
  st64 l b at
  b = add b 1
  st64 l b fi
  k = add k 1
  call vset VNCFX k
endfn

fn argreg j:i64 -> i64
  r = 9
  if eq j 0
    r = 7
  end
  if eq j 1
    r = 6
  end
  if eq j 2
    r = 2
  end
  if eq j 3
    r = 1
  end
  if eq j 4
    r = 8
  end
  ret r
endfn

fn sysreg j:i64 -> i64
  r = call argreg j
  if eq j 3
    r = 10
  end
  ret r
endfn

; ---------------------------------------------------------------- pass 1: signatures, constants, statics
; `isr` / `esr` in a signature mark an interrupt function (field 8 of the function table): 1 if token i was one
fn sigqual k:i64 i:i64 -> i64
  v = call tv i
  q = 0
  if eq v K_ISR
    q = 1
  end
  if eq v K_ESR
    q = 2
  end
  if ne q 0
    call fset k 8 q
  end
  r = 0
  if ne q 0
    r = 1
  end
  ret r
endfn

; an interrupt function takes no arguments and returns nothing
fn sigqualchk k:i64 np:i64 rt:i64 !os
  q = call fget k 8
  if ne q 0
    if ne np 0
      call die 95
    end
    if ne rt 0
      call die 95
    end
  end
endfn

fn parset k:i64 np:i64 a:i64 n:i64
  l = static PAR
  b = mul k 6
  b = add b np
  b = mul b 2
  st64 l b a
  b = add b 1
  st64 l b n
endfn

; statement of the last function (pass 1): count it and note which parameters are assigned (fields 10 and 9)
fn body1 v:i64
  k = call vget VNFN
  k = sub k 1
  nt = call vget VNTOK
  c = call fget k 10
  c = add c 1
  op = v
  t = -1
  if ugt nt 2
    x = call tv 1
    if eq x K_ASSIGN
      t = 0
      op = call tv 2
    end
  end
  if eq v K_FOR
    t = 1
  end
  if eq op K_CALL
    c = add c 2
    ; a function that calls itself is never compiled in place
    i = 1
    if eq t 0
      i = 3
    end
    if ult i nt
      a = call tstart i
      n = call tlen i
      o = call fget k 0
      m = call fget k 1
      x = call same a n o m
      if ne x 0
        c = add c 1000
      end
    end
  end
  if eq v K_END
    c = sub c 1
  end
  if eq op K_STATIC
    c = sub c 1
  end
  if eq op K_IFRAME
    c = add c 1000
  end
  call fset k 10 c
  if ge t 0
    a = call tstart t
    n = call tlen t
    np = call fget k 3
    b = mul k 6
    for p 0 np
      o = call pget b 0
      m = call pget b 1
      x = call same a n o m
      if ne x 0
        y = shl 1 p
        z = call fget k 9
        z = or z y
        call fset k 9 z
      end
      b = add b 1
    end
  end
endfn

fn sig1 !os
  s = static SRC
  nt = call vget VNTOK
  if ult nt 2
    call die 20
  end
  k = call vget VNFN
  if uge k 8000
    call die 21
  end
  a = call tstart 1
  n = call tlen 1
  ex = call findfn a n
  if ge ex 0
    call die 22
  end
  call fset k 0 a
  call fset k 1 n
  call fset k 2 -1
  np = 0
  pt = 0
  rt = 0
  cp = 0
  sl = 0
  i = 2
  while ult i nt
    ta = call tstart i
    tn = call tlen i
    c0 = ld8 s ta
    ex = call sigqual k i
    if ne ex 0
      i = add i 1
      cont
    end
    if eq c0 33
      a1 = add ta 1
      n1 = sub tn 1
      pv = call pack a1 n1
      bt = call capbit pv
      cp = or cp bt
    else
      v = call tv i
      if eq v K_ARROW
        i = add i 1
        v = call tv i
        if eq v K_I64
          rt = 1
        else
          if ne v K_VOID
            call die 23
          end
        end
      else
        col = call colon i
        if lt col 0
          call die 24
        end
        ca = add ta col
        ca = add ca 1
        cn = sub tn col
        cn = sub cn 1
        pv = call pack ca cn
        if eq pv K_BUF
          bt = shl 1 np
          pt = or pt bt
          sl = add sl 2
        else
          if ne pv K_I64
            call die 25
          end
          sl = add sl 1
        end
        if ugt np 5
          call die 26
        end
        call parset k np ta col
        np = add np 1
      end
    end
    i = add i 1
  end
  if ugt sl 6
    call die 26
  end
  call sigqualchk k np rt
  call fset k 3 np
  call fset k 4 pt
  call fset k 5 rt
  call fset k 6 cp
  call fset k 7 sl
  call fset k 9 0
  call fset k 10 0
  ; where the body begins, and the number of the line before it
  x = call vget VPOS
  ln = call vget VLINE
  ln = shl ln 32
  x = or x ln
  call fset k 11 x
  k = add k 1
  call vset VNFN k
endfn

fn const1 !os
  nt = call vget VNTOK
  if ne nt 3
    call die 27
  end
  k = call vget VNCON
  if uge k 16000
    call die 28
  end
  x = call cval 2
  j = call findcon 1
  if ge j 0
    y = call cval 1
    if ne x y
      call die 22
    end
    ret
  end
  c = static CON
  b = mul k 3
  a = call tstart 1
  st64 c b a
  b = add b 1
  n = call tlen 1
  st64 c b n
  b = add b 1
  st64 c b x
  k = add k 1
  call vset VNCON k
endfn

fn static1 mm:i64 !os
  nt = call vget VNTOK
  if ne mm 0
    call mmio1
    ret
  end
  hx = 0
  if eq nt 4
    v = call tv 2
    if eq v K_HEX
      hx = 1
      nt = 3
    end
  end
  if ne nt 3
    call die 29
  end
  k = call vget VNSTA
  if uge k 8000
    call die 30
  end
  x = 0
  if ne hx 0
    x = call tx_static k
  else
    x = call cval 2
  end
  if eq x 0
    call die 31
  end
  if ugt x 0x40000000
    call die 31
  end
  ; a second definition would silently take the place of the first
  j = call findsta 1
  if ge j 0
    call die 22
  end
  ad = call vget VDATA
  c = static STA
  b = mul k 4
  a = call tstart 1
  st64 c b a
  b = add b 1
  n = call tlen 1
  st64 c b n
  b = add b 1
  st64 c b ad
  b = add b 1
  st64 c b x
  if eq hx 0
    ad = add ad x
    ad = add ad 15
    ad = and ad -16
    call vset VDATA ad
  end
  k = add k 1
  call vset VNSTA k
endfn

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

; ---------------------------------------------------------------- which variables live in registers
; A first look over the function counts how often each name is used, loops counting eight times a level. A row of CAND:
; 0 name offset, 1 length, 2 assignments as a number, 3 assignments as a buf, 4 / 5 its value when it is one constant or one static,
; 6 / 7 set when it is not; 8..13 weight as number, pointer, length, length >> 1, 2, 3; 16..21 the register + 1 each of these got;
; 22 the inline instance the name belongs to, 23 the row + 1 of the caller's variable it stands for, 24 / 25 first and last line it is
; needed (its live range), 26 / 27 the register + 1 an argument (and a buf's length) arrives in.
fn cget j:i64 f_:i64 -> i64
  l = static CAND
  j = mul j 32
  j = add j f_
  r = ld64 l j
  ret r
endfn

fn cset j:i64 f_:i64 x:i64
  l = static CAND
  j = mul j 32
  j = add j f_
  st64 l j x
endfn

fn findcand a:i64 n:i64 -> i64
  l = static CAND
  k = call vget VNCAND
  ci = call vget VCI
  r = -1
  i = 0
  j = 0
  while ult j k
    i1 = add i 1
    m = ld64 l i1
    if eq m n
      i1 = add i 22
      m = ld64 l i1
      if eq m ci
        o = ld64 l i
        q = call same a n o n
        if ne q 0
          r = j
          break
        end
      end
    end
    i = add i 32
    j = add j 1
  end
  ret r
endfn

; row of a name that is being assigned; -1 when the table is full (that name then stays in memory)
fn newcand a:i64 n:i64 -> i64
  j = call findcand a n
  if lt j 0
    k = call vget VNCAND
    if ult k 2000
      j = k
      for i 0 32
        call cset j i 0
      end
      t = call vget VCI
      call cset j 22 t
      t = call vget VTIME
      call cset j 24 t
      call cset j 25 t
      call cset j 0 a
      call cset j 1 n
      k = add k 1
      call vset VNCAND k
    end
  end
  ret j
endfn

fn cadd j:i64 f_:i64 x:i64
  y = call cget j f_
  y = add y x
  call cset j f_ y
endfn

; row j is needed on the line being looked at
fn ctouch j:i64
  t = call vget VTIME
  call cset j 25 t
endfn

; row of the variable token i means, through inline parameters; -1 when there is none
fn candof i:i64 -> i64
  a = call tstart i
  n = call tlen i
  j = call findcand a n
  if ge j 0
    x = call cget j 23
    if ne x 0
      j = sub x 1
    end
  end
  ret j
endfn

; token i is used w times: as an element access's buf when k >= 0 (element size 1 << k, index token i + 1), else as any value
fn cuse i:i64 k:i64 w:i64 !os
  j = call candof i
  if ge j 0
    call ctouch j
    if lt k 0
      call cadd j 8 w
      call cadd j 9 w
      call cadd j 10 w
    else
      call cadd j 9 w
      plain = 0
      if ne k 0
        i1 = add i 1
        plain = call isnum i1
      end
      if eq k 0
        plain = 1
      end
      if ne plain 0
        call cadd j 10 w
      else
        f_ = add k 10
        call cadd j f_ w
        w = shr w 2
        call cadd j 10 w
      end
    end
  end
endfn

; name token i is assigned by a statement of nt tokens whose operation is v
fn cassign i:i64 v:i64 nt:i64 w:i64 !os
  a = call tstart i
  n = call tlen i
  isst = 0
  if eq v K_STATIC
    isst = 1
  end
  if eq v K_MMIO
    isst = 1
  end
  isbuf = isst
  if eq v K_SLICE
    isbuf = 1
  end
  if eq v K_PHYS
    isbuf = 1
  end
  ; a plain number or named constant on the right?
  con = 0
  x = 0
  if eq isbuf 0
    if eq nt 3
      con = call isnum 2
      if eq con 0
        b = call tstart 2
        m = call tlen 2
        q = call findcand b m
        if lt q 0
          q = call findcon 2
          if ge q 0
            con = 1
          end
        end
      end
      if ne con 0
        x = call cval 2
      end
    end
  end
  if ne isst 0
    x = call findsta 3
    if ge x 0
      con = 1
    end
  end
  j = call newcand a n
  if ge j 0
    call ctouch j
    f_ = add isbuf 2
    c = call cget j f_
    g = add isbuf 4
    if eq c 0
      call cset j g x
    end
    y = call cget j g
    keeps = 0
    if eq x y
      if ne con 0
        keeps = 1
      end
    end
    ; field 6 / 7: set once an assignment is not that one constant
    if eq keeps 0
      g = add isbuf 6
      call cset j g 1
    end
    c = add c 1
    call cset j f_ c
    if eq isbuf 0
      call cadd j 8 w
    else
      call cadd j 9 w
      call cadd j 10 w
    end
  end
endfn

; the parameters of function fi become rows; each notes the register it arrives in
fn scanparams fi:i64
  np = call fget fi 3
  pt = call fget fi 4
  rg = 0
  for p 0 np
    b = mul fi 6
    b = add b p
    a = call pget b 0
    n = call pget b 1
    ty = shr pt p
    ty = and ty 1
    j = call newcand a n
    if ge j 0
      f_ = add ty 2
      call cset j f_ 1
      f_ = add ty 6
      call cset j f_ 1
      r = call argreg rg
      r = add r 1
      call cset j 26 r
      if ne ty 0
        g = add rg 1
        r = call argreg g
        r = add r 1
        call cset j 27 r
      end
    end
    rg = add rg ty
    rg = add rg 1
  end
endfn

fn pget b:i64 f_:i64 -> i64
  l = static PAR
  b = mul b 2
  b = add b f_
  r = ld64 l b
  ret r
endfn

fn prescan !os
  ln = call vget VLINE
  back = call tstart 0
  call vset VNCAND 0
  call vset VCI 0
  call vset VINST 0
  call vset VTIME 0
  call vset VLOOPS 0
  call vset VIFS 0
  call vset VKINDS 0
  call vset VLVL 0
  call vset VLEAF 1
  call vset VNCALL 0
  call vset VASTA 0
  call vset VARETS 0
  fi = call vget VCURFN
  call scanparams fi
  call scanbody
  st = call vget VASTA
  if eq st 4
    ; the whole function is a loop now: parameters and the running value are needed until its end
    a = call vget VANO
    n = call vget VANN
    j = call newcand a n
    if ge j 0
      call cset j 2 1
      call cset j 6 1
      call cset j 8 32
      call cset j 24 0
    end
    call loopend 0
  end
  call vset VPOS back
  ln = sub ln 1
  call vset VLINE ln
  ok = call nextline
endfn

; 1 when a call of function fi is compiled in place
fn inlines fi:i64 -> i64
  r = 0
  lv = call vget VLVL
  if ult lv 3
    n = call fget fi 10
    m = INLMIN
    lp = call vget VLOOPS
    if ne lp 0
      m = INLMAX
    end
    if ne n 0
      if ule n m
        fk = call fget fi 8
        if eq fk 0
          r = 1
        end
      end
    end
  end
  ret r
endfn

; the call at token i of function fi, compiled in place: its names become rows of a new instance. An argument that is a variable
; and a parameter that is never assigned are the same thing.
fn scaninline i:i64 fi:i64 w:i64 !os
  np = call fget fi 3
  pt = call fget fi 4
  re = call fget fi 9
  me = call vget VCI
  new = call vget VINST
  new = add new 1
  call vset VINST new
  for p 0 np
    b = mul fi 6
    b = add b p
    a = call pget b 0
    n = call pget b 1
    ty = shr pt p
    ty = and ty 1
    x = shr re p
    x = and x 1
    t = add i p
    t = add t 1
    q = call candof t
    call cuse t -1 1
    if ne x 0
      call vset VCI new
      j = call newcand a n
      call vset VCI me
      if ge j 0
        f_ = add ty 2
        call cset j f_ 1
        f_ = add ty 6
        call cset j f_ 1
        call cadd j 8 w
        call cadd j 9 w
        call cadd j 10 w
      end
    else
      con = 0
      v = 0
      if lt q 0
        if eq ty 0
          con = call isnum t
          if eq con 0
            c = call findcon t
            if ge c 0
              con = 1
            end
          end
          if ne con 0
            v = call cval t
          end
        end
      end
      x = add q con
      if ge x 0
        call vset VCI new
        j = call newcand a n
        call vset VCI me
        if ge j 0
          if ne con 0
            call cset j 2 1
            call cset j 4 v
          else
            x = add q 1
            call cset j 23 x
          end
        end
      end
    end
  end
  ps = call vget VPOS
  ln = call vget VLINE
  lv = call vget VLVL
  x = add lv 1
  call vset VLVL x
  call vset VCI new
  call gobody fi
  call scanbody
  call vset VPOS ps
  call vset VLINE ln
  call vset VLVL lv
  call vset VCI me
endfn

; a loop that began at time t0 ends now: what was there before it and is used in it is needed until here
fn loopend t0:i64
  k = call vget VNCAND
  t = call vget VTIME
  for j 0 k
    x = call cget j 24
    if le x t0
      x = call cget j 25
      if ge x t0
        call cset j 25 t
      end
    end
  end
endfn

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

; the lines up to `endfn`
fn scanbody !os
  t0 = call vget VTIME
  loop
    ok = call nextline
    if eq ok 0
      break
    end
    nt = call vget VNTOK
    if eq nt 0
      cont
    end
    t = call vget VTIME
    t = add t 1
    call vset VTIME t
    v = call tv 0
    call acclook v nt
    if eq v K_ENDFN
      break
    end
    if eq v K_FN
      break
    end
    if eq v K_END
      kd = call vget VKINDS
      x = and kd 1
      kd = shr kd 1
      call vset VKINDS kd
      if ne x 0
        x = call vget VLOOPS
        x = sub x 1
        call vset VLOOPS x
        break
      else
        x = call vget VIFS
        x = sub x 1
        call vset VIFS x
      end
      cont
    end
    lp = 0
    if eq v K_LOOP
      lp = 1
    end
    if eq v K_WHILE
      lp = 1
    end
    if eq v K_FOR
      lp = 1
    end
    if ne lp 0
      w = call useweight
      if eq v K_FOR
        if ge nt 4
          call cassign 1 v 0 w
          call cuse 2 -1 w
        end
      end
      x = call vget VKINDS
      x = shl x 1
      x = or x 1
      call vset VKINDS x
      x = call vget VLOOPS
      x = add x 1
      call vset VLOOPS x
      w = call useweight
      if eq v K_FOR
        if ge nt 4
          call cuse 1 -1 w
          call cuse 1 -1 w
          call cuse 3 -1 w
        end
      end
      if eq v K_WHILE
        if ge nt 4
          call cuse 2 -1 w
          call cuse 3 -1 w
        end
      end
      call scanbody
      call loopend t
      cont
    end
    if eq v K_IF
      x = call vget VKINDS
      x = shl x 1
      call vset VKINDS x
      x = call vget VIFS
      x = add x 1
      call vset VIFS x
    end
    call scanline v nt
  end
endfn

; the line being looked at calls out: the registers a call may change do not keep their values over it. sys 1: a system call or an
; interrupt, which takes its arguments in other registers than a call does
fn callnow sys:i64
  call vset VLEAF 0
  l = static CALLT
  n = call vget VNCALL
  if ult n 4096
    t = call vget VTIME
    t = shl t 1
    t = or t sys
    st64 l n t
  end
  if ule n 4096
    n = add n 1
    call vset VNCALL n
  end
endfn

; 1 when no call is made after time a and up to time b. A call at time a itself gives the variable its first value, which arrives after
; the call is over: nothing can use a variable on the line that first assigns it.
; 2 when the only one is a plain call at time b: the variable is last used as its argument, so it can live in a register that a call
; may change and that carries no argument (r10, r11).
fn nocall a:i64 b:i64 -> i64
  l = static CALLT
  n = call vget VNCALL
  r = 1
  if ugt n 4096
    r = 0
    n = 0
  end
  for i 0 n
    t = ld64 l i
    sys = and t 1
    t = shr t 1
    if gt t a
      if lt t b
        r = 0
        break
      end
      if eq t b
        r = 2
        if ne sys 0
          r = 0
          break
        end
      end
    end
  end
  ret r
endfn

; one statement that is not a loop
fn scanline v:i64 nt:i64 !os
  w = call useweight
  i = 1
  op = v
  asg = 0
  if ugt nt 2
    v1 = call tv 1
    if eq v1 K_ASSIGN
      asg = 1
      op = call tv 2
      i = 3
      if eq nt 3
        i = 2
      end
    end
  end
  if eq op K_CALL
    a = call tstart i
    n = call tlen i
    fi = call findfn a n
    if ge fi 0
      np = call fget fi 3
      x = add i np
      x = add x 1
      if eq x nt
        x = call inlines fi
        if ne x 0
          d = -1
          if ne asg 0
            call cassign 0 K_CALL nt w
            d = call candof 0
          end
          call scaninline i fi w
          t = call vget VTIME
          t = add t 1
          call vset VTIME t
          if ge d 0
            call ctouch d
          end
          ret
        end
      end
    end
    call callnow 0
    i = add i 1
  end
  if eq op K_SYSCALL
    call callnow 1
  end
  if eq op K_INT
    call callnow 1
  end
  x = call vec_of op
  if ne x 0
    call callnow 1
  end
  if eq op K_STATIC
    i = nt
  end
  if eq op K_MMIO
    i = nt
  end
  k = call wshift op
  acc = k
  if eq op K_LD8
    acc = 4
  end
  if eq op K_ST8
    acc = 4
  end
  if ne acc 0
    if ult i nt
      call cuse i k w
      i = add i 1
    end
  end
  while ult i nt
    call cuse i -1 w
    i = add i 1
  end
  if ne asg 0
    call cassign 0 op nt w
  end
endfn

fn useweight -> i64
  loops = call vget VLOOPS
  ifs = call vget VIFS
  if ugt loops 4
    loops = 4
  end
  if ugt ifs 14
    ifs = 14
  end
  h = mul loops 3
  w = shl 4 h
  w = shr w ifs
  if eq w 0
    w = 1
  end
  ret w
endfn

; register j of the pool: six that a call may change, then the five a function must keep
fn poolreg j:i64 -> i64
  r = 10
  if eq j 1
    r = 11
  end
  if eq j 2
    r = 8
  end
  if eq j 3
    r = 9
  end
  if eq j 4
    r = 6
  end
  if eq j 5
    r = 7
  end
  if eq j 6
    r = 3
  end
  if ugt j 6
    r = add j 5
  end
  ret r
endfn

; Registers for the heaviest rows first. Two rows can share a register when their live ranges do not meet.
; PICK: the candidates (row * 8 + role, weight), and from word 16384 what was given out (register, first, last).
fn pickregs fk:i64
  l = static PICK
  k = call vget VNCAND
  nc = 0
  for j 0 k
    for f_ 0 6
      g = add f_ 8
      w = call cget j g
      if gt w 3
        bufp = 0
        if ne f_ 0
          bufp = 1
        end
        ; not a variable of this kind, or one that only ever holds one constant: no register
        g = add bufp 2
        y = call cget j g
        g = add bufp 6
        x = call cget j g
        if ne y 0
          if ne x 0
            if ult nc 8000
              g = mul nc 2
              x = mul j 8
              x = add x f_
              st64 l g x
              g = add g 1
              st64 l g w
              nc = add nc 1
            end
          end
        end
      end
    end
  end
  um = 0
  ng = 0
  while ult ng 2600
    ; the heaviest candidate left
    best = 0
    bi = 0
    for i 0 nc
      g = mul i 2
      g = add g 1
      w = ld64 l g
      if ugt w best
        best = w
        bi = g
      end
    end
    if eq best 0
      break
    end
    st64 l bi 0
    bi = sub bi 1
    x = ld64 l bi
    r = call pickreg x best um ng
    if ge r 0
      j = shr x 3
      f_ = and x 7
      g = add f_ 16
      y = add r 1
      call cset j g y
      g = mul ng 3
      g = add g 16384
      st64 l g r
      g = add g 1
      y = call cget j 24
      st64 l g y
      g = add g 1
      y = call cget j 25
      st64 l g y
      ng = add ng 1
      y = call keepsreg r
      if ne y 0
        y = shl 1 r
        um = or um y
      end
    end
  end
  if ne fk 0
    um = 0
  end
  call vset VUMASK um
endfn

; 1 when a function must hand register r back unchanged
fn keepsreg r:i64 -> i64
  x = 0
  if eq r 3
    x = 1
  end
  if ge r 12
    x = 1
  end
  ret x
endfn

; a register for candidate x (row * 8 + role) of weight w, or -1; um the callee-saved ones already in use, ng the number given out
fn pickreg x:i64 w:i64 um:i64 ng:i64 -> i64
  j = shr x 3
  f_ = and x 7
  a = call cget j 24
  b = call cget j 25
  leaf = call vget VLEAF
  if eq leaf 0
    ; between two calls a variable can use the registers a call may change, as in a function without calls
    leaf = call nocall a b
  end
  r = -1
  p = 6
  if eq leaf 1
    p = -1
  end
  if eq leaf 2
    p = 0
  end
  while lt p 11
    if eq leaf 2
      if eq p 2
        p = 6
      end
    end
    own = 0
    c = 0
    if lt p 0
      if le f_ 2
        g = add f_ 25
        if eq f_ 0
          g = 26
        end
        own = call cget j g
      end
      c = sub own 1
      if le c 2
        own = 0
      end
    else
      c = call poolreg p
      own = 1
    end
    if ne own 0
      y = call regfree c a b ng
      if ne y 0
        ; a register that has to be saved and restored must be worth it
        y = call keepsreg c
        z = shr um c
        z = and z 1
        z = xor z 1
        y = and y z
        if ne y 0
          if ugt w 11
            r = c
          end
        else
          r = c
        end
      end
    end
    if ge r 0
      break
    end
    p = add p 1
  end
  ret r
endfn

; 1 when register c is free from time a to time b
fn regfree c:i64 a:i64 b:i64 ng:i64 -> i64
  l = static PICK
  r = 1
  g = 16384
  for i 0 ng
    x = ld64 l g
    if eq x c
      f = add g 1
      y = ld64 l f
      f = add g 2
      z = ld64 l f
      if le y b
        if ge z a
          r = 0
          break
        end
      end
    end
    g = add g 3
  end
  ret r
endfn

fn stget j:i64 f_:i64 -> i64
  l = static STA
  b = mul j 4
  b = add b f_
  r = ld64 l b
  ret r
endfn

; a name was declared as slot s: note where it lives
fn home a:i64 n:i64 ty:i64 s:i64
  s1 = add s 1
  for i 0 4
    call sset s i 0
    if ne ty 0
      call sset s1 i 0
    end
  end
  j = call findcand a n
  if ge j 0
    g = add ty 6
    x = call cget j g
    if eq x 0
      g = add ty 4
      x = call cget j g
      call sset s 2 1
      if eq ty 0
        call sset s 3 x
      else
        y = call stget x 2
        call sset s 3 y
        y = call stget x 3
        call sset s1 2 1
        call sset s1 3 y
      end
    else
      g = add ty 16
      x = call cget j g
      call sset s 0 x
      if ne ty 0
        x = call cget j 18
        call sset s1 0 x
        x = call cget j 19
        y = call cget j 20
        y = shl y 8
        x = or x y
        y = call cget j 21
        y = shl y 16
        x = or x y
        call sset s1 1 x
      end
    end
  end
endfn

; REX opcode of a memory operand at address a: `abs32` (modrm 4, sib 37, disp32) normally; for target user, which
; lives above 4 GiB, rip-relative (modrm rm, disp32 from the end of the instruction).
fn abs32op rex:i64 op:i64 modrm:i64 sib:i64 rm:i64 a:i64
  u = call vget VUSER
  call e1 rex
  call e1 op
  if eq u 0
    call e1 modrm
    call e1 sib
    call e4 a
  else
    m = and modrm 56
    m = or m rm
    call e1 m
    h = call here
    cb = call vget VCBASE
    n = add cb h
    n = add n 4
    d = sub a n
    call e4 d
  end
endfn

; function epilogue: leave; ret, or for an interrupt function restore every register and iretq
fn emitret
  fi = call vget VCURFN
  fk = call fget fi 8
  call saveregs 139
  call e1 201
  if eq fk 0
    call e1 195
  else
    for j 0 8
      call e1 65
      x = sub 95 j
      call e1 x
    end
    call e1 95
    call e1 94
    call e1 93
    call e1 91
    call e1 90
    call e1 89
    call e1 88
    call e1 72
    call e3 131 196 8
    call e1 72
    call e1 207
  end
endfn

fn endfn_ !os
  inf = call vget VINFN
  if eq inf 0
    call die 33
  end
  nb = call vget VNBLK
  if ne nb 0
    call die 34
  end
  ; the code so far must leave room in OUT for one more function, whatever the target allows in the end
  n = call vget VCODE
  if ugt n 0xf00000
    call die 94
  end
  fi = call vget VCURFN
  rt = call fget fi 5
  la = call vget VLAST
  if ne rt 0
    if eq la 0
      call die 35
    end
  end
  if eq la 0
    call emitret
  end
  call traps
  ns = call vget VMAXS
  sz = mul ns 8
  sz = add sz 15
  sz = and sz -16
  fp = call vget VFRAME
  call put32 fp sz
  call vset VINFN 0
endfn

; load the call or syscall arguments starting at token i into the argument registers; sys: syscall registers
fn loadargs i:i64 nt:i64 sys:i64 pt:i64 !os
  rg = 0
  aj = 0
  for k i nt
    isbit = 0
    if eq sys 0
      x = shr pt aj
      isbit = and x 1
    else
      j = call findloc k
      if ge j 0
        isbit = call lget j 3
      end
    end
    if ugt rg 5
      call die 40
    end
    r = call argreg rg
    if ne sys 0
      r = call sysreg rg
    end
    if ne isbit 0
      sl = call bufslot k
      call ldslot r sl
      rg = add rg 1
      if ugt rg 5
        call die 40
      end
      r = call argreg rg
      if ne sys 0
        r = call sysreg rg
      end
      sl = add sl 1
      call ldslot r sl
    else
      call opnd k r
    end
    rg = add rg 1
    aj = add aj 1
  end
endfn

; the function a call at token i (the callee's name) means, with its arguments and rights checked
fn callee i:i64 -> i64 !os
  nt = call vget VNTOK
  a = call tstart i
  n = call tlen i
  fi = call findfn a n
  if lt fi 0
    call die 41
  end
  fk = call fget fi 8
  if ne fk 0
    call die 96
  end
  np = call fget fi 3
  i1 = add i 1
  na = sub nt i1
  if ne na np
    call die 42
  end
  cf = call vget VCURFN
  mycap = call fget cf 6
  ccap = call fget fi 6
  x = and ccap mycap
  if ne x ccap
    call die 43
  end
  ret fi
endfn

; call at token i; its value goes to token 0's variable when asg is 1
fn docall i:i64 asg:i64 !os
  fi = call callee i
  if ne asg 0
    rt = call fget fi 5
    if eq rt 0
      call die 50
    end
  end
  x = call inlines fi
  if ne x 0
    call inline i fi asg
  else
    nt = call vget VNTOK
    pt = call fget fi 4
    i1 = add i 1
    call loadargs i1 nt 0 pt
    call e1 232
    h = call here
    call addcfx h fi
    call e4 0
    if ne asg 0
      d = call target 0 0
      call stslot 0 d
    end
  end
endfn

; the pending jumps nr .. k - 1 go to h
fn patchir nr:i64 k:i64 h:i64
  l = static IRT
  while ugt k nr
    k = sub k 1
    at = ld64 l k
    call patch at h
  end
endfn

fn iaget k:i64 -> i64
  l = static IAR
  r = ld64 l k
  ret r
endfn

fn iaset k:i64 x:i64
  l = static IAR
  st64 l k x
endfn

; compile the call in place: the arguments (kind, value, slot) are looked up first, then the body is read again from the source with
; the parameters as names of its own; `ret` stores the value and jumps to the end
fn inline i:i64 fi:i64 asg:i64 !os
  np = call fget fi 3
  pt = call fget fi 4
  re = call fget fi 9
  lv = call vget VLVL
  ab = mul lv 32
  for p 0 np
    t = add i p
    t = add t 1
    ty = shr pt p
    ty = and ty 1
    k = 3
    x = -1
    sl = -1
    if ne ty 0
      sl = call bufslot t
    else
      k = call opk t
      x = call vget VOV
      j = call findloc t
      if ge j 0
        sl = call lget j 2
      end
    end
    b = mul p 3
    b = add b ab
    call iaset b k
    b = add b 1
    call iaset b x
    b = add b 1
    call iaset b sl
  end
  d = -1
  if ne asg 0
    d = call target 0 0
  end
  b = add ab 18
  for c 0 9
    x = call inlcell c
    y = call vget x
    call iaset b y
    b = add b 1
  end
  new = call vget VINST
  new = add new 1
  call vset VINST new
  call vset VCI new
  nl = call vget VNLOC
  ns = call vget VNSLOT
  nr = call vget VNIRT
  for p 0 np
    b = mul fi 6
    b = add b p
    a = call pget b 0
    n = call pget b 1
    ty = shr pt p
    ty = and ty 1
    b = mul p 3
    b = add b ab
    k = call iaget b
    b = add b 1
    x = call iaget b
    b = add b 1
    sl = call iaget b
    c = shr re p
    c = and c 1
    if lt sl 0
      c = 1
    end
    if eq c 0
      call addloc a n sl ty
    else
      s = call declare a n ty
      if eq ty 0
        call setslot s k x
      else
        call ldslot 0 sl
        call stslot 0 s
        s = add s 1
        sl = add sl 1
        call ldslot 0 sl
        call stslot 0 s
      end
    end
  end
  lv = add lv 1
  call vset VLVL lv
  call vset VFLOOR nl
  call vset VRETD d
  call vset VCURFN fi
  call vset VRETAT -1
  x = call vget VNBLK
  call vset VBLK0 x
  call gobody fi
  loop
    ok = call nextline
    if eq ok 0
      break
    end
    nt = call vget VNTOK
    if eq nt 0
      cont
    end
    v = call tv 0
    if eq v K_ENDFN
      break
    end
    call ln_here
    call stmt
  end
  ; the last `ret` needs no jump
  h = call here
  x = call vget VRETAT
  k = call vget VNIRT
  if eq x h
    h = sub h 5
    call vset VCODE h
    k = sub k 1
  end
  call patchir nr k h
  call vset VNIRT nr
  b = add ab 18
  for c 0 9
    x = call inlcell c
    y = call iaget b
    call vset x y
    b = add b 1
  end
  call vset VNLOC nl
  call vset VNSLOT ns
  call ln_here
endfn

; the cells an inline call puts back
fn inlcell c:i64 -> i64
  r = VPOS
  if eq c 1
    r = VLINE
  end
  if eq c 2
    r = VFLOOR
  end
  if eq c 3
    r = VCI
  end
  if eq c 4
    r = VRETD
  end
  if eq c 5
    r = VRETAT
  end
  if eq c 6
    r = VCURFN
  end
  if eq c 7
    r = VBLK0
  end
  if eq c 8
    r = VLVL
  end
  ret r
endfn

; `ret` inside a call compiled in place
fn inlineret nt:i64 !os
  if eq nt 2
    k = call opk 1
    x = call vget VOV
    d = call vget VRETD
    if ge d 0
      call setslot d k x
    end
  end
  p = call jmpnear
  k = call vget VNIRT
  if uge k 8000
    call die 13
  end
  l = static IRT
  st64 l k p
  k = add k 1
  call vset VNIRT k
  a = call vget VBLK0
  b = call vget VNBLK
  if eq a b
    h = call here
    call vset VRETAT h
  end
endfn

fn needcap pv:i64 !os
  cf = call vget VCURFN
  mycap = call fget cf 6
  ob = call capbit pv
  x = and mycap ob
  if eq x 0
    call die 45
  end
endfn

; x = inb|inw|inl PORT   (needs !hw)
fn portin v:i64 !os
  nt = call vget VNTOK
  if ne nt 4
    call die 46
  end
  call needcap K_HW
  call opnd 3 2
  if eq v K_INB
    call e1 236
    call e3 15 182 192
  end
  if eq v K_INW
    call e1 102
    call e1 237
    call e3 15 183 192
  end
  if eq v K_INL
    call e1 237
  end
  d = call target 0 0
  call stslot 0 d
endfn

; outb|outw|outl PORT VALUE   (needs !hw)
fn portout v:i64 !os
  nt = call vget VNTOK
  if ne nt 3
    call die 47
  end
  call needcap K_HW
  call opnd 1 2
  call opnd 2 0
  if eq v K_OUTB
    call e1 238
  end
  if eq v K_OUTW
    call e1 102
    call e1 239
  end
  if eq v K_OUTL
    call e1 239
  end
endfn

; cli sti hlt (need !hw), pause fence; 1 if v was one of them
fn sysop v:i64 -> i64 !os
  r = 1
  if eq v K_CLI
    call needcap K_HW
    call e1 250
  else
    if eq v K_STI
      call needcap K_HW
      call e1 251
    else
      if eq v K_HLT
        call needcap K_HW
        call e1 244
      else
        if eq v K_PAUSE
          call e1 243
          call e1 144
        else
          if eq v K_FENCE
            call e3 15 174 240
          else
            r = 0
          end
        end
      end
    end
  end
  ret r
endfn

fn dosys i:i64 !os
  bare = call vget VBARE
  if ne bare 0
    call die 48
  end
  cf = call vget VCURFN
  mycap = call fget cf 6
  ob = call capbit K_OS
  x = and mycap ob
  if eq x 0
    call die 44
  end
  nt = call vget VNTOK
  call opnd i 0
  i1 = add i 1
  call loadargs i1 nt 1 0
  u = call vget VUSER
  if eq u 0
    call e1 15
    call e1 5
  else
    ; NeOS user programs enter the kernel with int 0x80 (same registers as the Linux syscall form)
    call e1 205
    call e1 128
  end
endfn

; x = OP ...  kernel hardware value forms (all need !hw); 1 if v was one of them
fn hwval v:i64 nt:i64 -> i64 !os
  r = 0
  crn = -1
  if eq v K_CR0
    crn = 0xc0
  end
  if eq v K_CR2
    crn = 0xd0
  end
  if eq v K_CR3
    crn = 0xd8
  end
  if eq v K_CR4
    crn = 0xe0
  end
  if ne crn -1
    if ne nt 3
      call die 98
    end
    call needcap K_HW
    call e3 15 32 crn
    d = call target 0 0
    call stslot 0 d
    r = 1
  end
  if eq v K_RDMSR
    if ne nt 4
      call die 98
    end
    call needcap K_HW
    call opnd 3 1
    call e1 15
    call e1 50
    call e1 72
    call e3 193 226 32
    call e3 72 9 208
    d = call target 0 0
    call stslot 0 d
    r = 1
  end
  if eq v K_CPUID
    if ne nt 5
      call die 98
    end
    call needcap K_HW
    call opnd 3 0
    ; rbx may hold a variable: keep it across cpuid
    call e1 83
    call e1 49
    call e1 201
    call e1 15
    call e1 162
    call e1 82
    call e1 81
    call e1 83
    call e1 80
    call e1 72
    call e3 139 92 36
    call e1 32
    call opnd 4 1
    call e3 131 225 3
    call e1 72
    call e3 139 4 204
    call e1 72
    call e3 131 196 40
    d = call target 0 0
    call stslot 0 d
    r = 1
  end
  if eq v K_FNADDR
    if ne nt 4
      call die 98
    end
    call needcap K_HW
    a = call tstart 3
    n = call tlen 3
    fi = call findfn a n
    if lt fi 0
      call die 41
    end
    call e3 72 141 5
    h = call here
    call addcfx h fi
    call e4 0
    d = call target 0 0
    call stslot 0 d
    r = 1
  end
  if eq v K_ADDR
    if ne nt 4
      call die 98
    end
    call needcap K_HW
    sl = call bufslot 3
    call ldslot 0 sl
    d = call target 0 0
    call stslot 0 d
    r = 1
  end
  if eq v K_PHYS
    if ne nt 5
      call die 98
    end
    call needcap K_HW
    call opnd 3 0
    call opnd 4 1
    d = call target 0 1
    call stslot 0 d
    d = add d 1
    call stslot 1 d
    r = 1
  end
  if eq v K_IFRAME
    if ne nt 3
      call die 98
    end
    call needcap K_HW
    cf = call vget VCURFN
    fk = call fget cf 8
    if eq fk 0
      call die 97
    end
    call e1 72
    call e3 141 69 8
    d = call target 0 0
    call stslot 0 d
    r = 1
  end
  if eq v K_RFLAGS
    if ne nt 3
      call die 98
    end
    call needcap K_HW
    call e1 156
    call e1 88
    d = call target 0 0
    call stslot 0 d
    r = 1
  end
  if eq v K_MBINFO
    call mbread v nt 8
    r = 1
  end
  if eq v K_MBMAGIC
    call mbread v nt 16
    r = 1
  end
  if eq v K_DATAEND
    if ne nt 3
      call die 98
    end
    call needcap K_HW
    x = call vget VDATA
    call ldimm 0 x
    d = call target 0 0
    call stslot 0 d
    r = 1
  end
  if eq v K_ALOAD
    call atomic v nt 3
    r = 1
  end
  if eq v K_AADD
    call atomic v nt 3
    r = 1
  end
  if eq v K_AXCHG
    call atomic v nt 3
    r = 1
  end
  if eq v K_ACAS
    call atomic v nt 3
    r = 1
  end
  ret r
endfn

; atomics on 8-byte words of a buf (no capability needed, like the reference language): bounds-checked, trap unless
; the address is 8-byte aligned.  x = aload B I | x = aadd B I V | x = axchg B I V | x = acas B I EXPECT NEW
; and the statement astore B I V.  b is the token of B (3 for the value forms, 1 for astore).
fn atomic v:i64 nt:i64 b:i64 !os
  want = 5
  if eq v K_AADD
    want = 6
  end
  if eq v K_AXCHG
    want = 6
  end
  if eq v K_ACAS
    want = 7
  end
  if eq v K_ASTORE
    want = 4
  end
  if ne nt want
    call die 98
  end
  sl = call bufslot b
  i = add b 1
  call bounds sl i 3
  ; lea rdx, [rax+rcx*8] ; test dl, 7 ; trap unless aligned
  call e1 72
  call e3 141 20 200
  call e3 246 194 7
  call skipud 132
  vt = add b 2
  if eq v K_ALOAD
    call e3 72 139 2
  end
  if eq v K_ASTORE
    call opnd vt 0
    call e3 72 135 2
  end
  if eq v K_AXCHG
    call opnd vt 0
    call e3 72 135 2
  end
  if eq v K_AADD
    call opnd vt 0
    call e1 240
    call e3 72 15 193
    call e1 2
  end
  if eq v K_ACAS
    call opnd vt 0
    nw = add vt 1
    call opnd nw 1
    call e1 240
    call e3 72 15 177
    call e1 10
  end
  if ne v K_ASTORE
    d = call target 0 0
    call stslot 0 d
  end
endfn

; x = mbinfo | mbmagic: what the multiboot loader passed in ebx and eax (saved by the boot code)
fn mbread v:i64 nt:i64 off:i64 !os
  if ne nt 3
    call die 98
  end
  call needcap K_HW
  bare = call vget VBARE
  if eq bare 0
    call die 98
  end
  d = call vget VDBASE
  x = add d off
  call e1 72
  call e3 139 4 37
  call e4 x
  d2 = call target 0 0
  call stslot 0 d2
endfn

; statements: control registers, MSRs, descriptor tables, software interrupts (all need !hw); 1 if v was one
fn hwstmt v:i64 nt:i64 -> i64 !os
  r = 0
  crn = -1
  if eq v K_SETCR0
    crn = 0xc0
  end
  if eq v K_SETCR3
    crn = 0xd8
  end
  if eq v K_SETCR4
    crn = 0xe0
  end
  if ne crn -1
    if ne nt 2
      call die 98
    end
    call needcap K_HW
    call opnd 1 0
    call e3 15 34 crn
    r = 1
  end
  if eq v K_WRMSR
    if ne nt 3
      call die 98
    end
    call needcap K_HW
    call opnd 1 1
    call opnd 2 0
    call e3 72 137 194
    call e3 72 193 234
    call e1 32
    call e1 15
    call e1 48
    r = 1
  end
  ld = 0
  if eq v K_LIDT
    ld = 28
  end
  if eq v K_LGDT
    ld = 20
  end
  if ne ld 0
    if ne nt 2
      call die 98
    end
    call needcap K_HW
    sl = call bufslot 1
    call ldslot 0 sl
    l1 = add sl 1
    call ldslot 1 l1
    call e3 72 255 201
    call e1 72
    call e3 131 236 16
    call e1 72
    call e3 137 68 36
    call e1 2
    call e1 102
    call e3 137 12 36
    call e1 15
    call e3 1 ld 36
    call e1 72
    call e3 131 196 16
    r = 1
  end
  if eq v K_LTR
    if ne nt 2
      call die 98
    end
    call needcap K_HW
    call opnd 1 0
    call e3 15 0 216
    r = 1
  end
  if eq v K_INVLPG
    if ne nt 2
      call die 98
    end
    call needcap K_HW
    call opnd 1 0
    call e3 15 1 56
    r = 1
  end
  if eq v K_INT3
    if ne nt 1
      call die 98
    end
    call needcap K_HW
    call e1 204
    r = 1
  end
  if eq v K_INT
    if ne nt 2
      call die 98
    end
    call needcap K_HW
    x = call cval 1
    call e1 205
    call e1 x
    r = 1
  end
  if eq v K_ASTORE
    call atomic v nt 1
    r = 1
  end
  ret r
endfn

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

; ---------------------------------------------------------------- floating point
; A float is its bit pattern in an i64, as in the reference, so whole-number operations and float operations mix freely on one
; value. A literal becomes its bits here with whole numbers only (FBN is one long number, 32 bits to a cell, lowest first),
; rounded to the nearest and to even on a tie. The operations go through xmm0 and xmm1 and give one NaN, the same on every machine.

; 1 when the token SRC[a .. e) is a float literal: a decimal number with a point, an exponent or the mark f or f32
fn fl_is a e -> i64
  s = static SRC
  if a < e
    if s[a] == 45
      a += 1
    end
  end
  if a + 1 < e
    if s[a] == 48
      if s[a + 1] == 120
        ret 0
      end
    end
  end
  r = 0
  while a < e
    c = s[a] | 32
    if c == 46
      r = 1
    end
    if c == 101
      r = 1
    end
    if c == 102
      r = 1
    end
    a += 1
  end
  ret r
endfn

; FBN (n cells) times m plus c; gives the new n
fn fb_mul n m c -> i64 !os
  b = static FBN
  i = 0
  while i < n
    x = b.u64[i] * m + c
    b.u64[i] = x & 0xffffffff
    c = x >> 32
    i += 1
  end
  if c != 0
    if n u>= 1000
      die(106)
    end
    b.u64[n] = c
    n += 1
  end
  ret n
endfn

; FBN divided by m; gives the remainder
fn fb_div n m -> i64
  b = static FBN
  r = 0
  i = n
  while i > 0
    i -= 1
    x = (r << 32) | b.u64[i]
    b.u64[i] = udiv(x, m)
    r = urem(x, m)
  end
  ret r
endfn

; FBN times 2^k; gives the new n
fn fb_shl n k -> i64 !os
  b = static FBN
  n = fb_mul(n, 1 << (k & 31), 0)
  q = k >> 5
  if n + q u>= 1000
    die(106)
  end
  i = n
  while i > 0
    i -= 1
    b.u64[i + q] = b.u64[i]
  end
  i = 0
  while i < q
    b.u64[i] = 0
    i += 1
  end
  ret n + q
endfn

; bit i of FBN; 0 outside it
fn fb_bit n i -> i64
  b = static FBN
  if i < 0
    ret 0
  end
  if (i >> 5) >= n
    ret 0
  end
  ret (b.u64[i >> 5] >> (i & 31)) & 1
endfn

; the bits of an f64 as the bits of the nearest f32
fn fl_to32 x -> i64
  sg = (x >> 63) << 31
  ex = (x >> 52) & 2047
  if ex == 0
    ret sg
  end
  if ex == 2047
    ret sg | 0x7f800000
  end
  ex -= 1023
  if ex > 127
    ret sg | 0x7f800000
  end
  m = (x & 0xfffffffffffff) | (1 << 52)
  lsb = ex - 23
  if lsb < -149
    lsb = -149
  end
  sh = lsb - (ex - 52)
  if sh > 60
    ret sg
  end
  r = m >> sh
  half = (m >> (sh - 1)) & 1
  rest = m & ((1 << (sh - 1)) - 1)
  if half != 0
    if rest != 0
      r += 1
    else
      r += r & 1
    end
  end
  if ex >= -126
    r = ((ex + 127) << 23) + (r - (1 << 23))
  end
  ret sg | r
endfn

; the bits of the float literal SRC[a .. e)
fn fl_num a e -> i64 !os
  s = static SRC
  neg = 0
  if s[a] == 45
    neg = 1
    a += 1
  end
  is32 = 0
  if e - a > 3
    if s[e - 3] == 102
      if s[e - 2] == 51
        if s[e - 1] == 50
          is32 = 1
          e -= 3
        end
      end
    end
  end
  if is32 == 0
    if s[e - 1] == 102
      e -= 1
    end
  end
  ; the digits, as one whole number, and where the point was
  n = 0
  nd = 0
  e10 = 0
  pt = 0
  while a < e
    c = s[a]
    if c == 46
      if pt != 0
        die(106)
      end
      pt = 1
    else
      d = c - 48
      if d u> 9
        break
      end
      if nd u>= 800
        die(106)
      end
      n = fb_mul(n, 10, d)
      nd += 1
      e10 -= pt
    end
    a += 1
  end
  hasx = 0
  if a < e
    if (s[a] | 32) != 101
      die(106)
    end
    a += 1
    xs = 0
    if a < e
      if s[a] == 45
        xs = 1
        a += 1
      else
        if s[a] == 43
          a += 1
        end
      end
    end
    if a u>= e
      die(106)
    end
    x = 0
    while a < e
      d = s[a] - 48
      if d u> 9
        die(106)
      end
      if x < 100000
        x = x * 10 + d
      end
      a += 1
    end
    hasx = 1
    if xs != 0
      x = 0 - x
    end
    e10 += x
  end
  if is32 == 0
    if pt + hasx == 0
      die(106)
    end
  end
  r = 0
  if n != 0
    if e10 > 400
      r = 0x7ff0000000000000
    else
      if e10 + nd > -400
        r = fl_round(n, e10)
      end
    end
  end
  r = r | (neg << 63)
  if is32 != 0
    r = fl_to32(r)
  end
  ret r
endfn

; FBN (n cells, not zero) times 10^e10 as the bits of the nearest f64
fn fl_round n e10 -> i64 !os
  b = static FBN
  ; the value is FBN * 2^-k, and st says something was lost below it
  k = 0
  st = 0
  i = 0
  if e10 > 0
    while i < e10
      n = fb_mul(n, 10, 0)
      i += 1
    end
  else
    m = 0 - e10
    k = 64 + 4 * m
    n = fb_shl(n, k)
    while i < m
      if fb_div(n, 10) != 0
        st = 1
      end
      i += 1
    end
  end
  while b.u64[n - 1] == 0
    n -= 1
  end
  nb = (n - 1) * 32
  x = b.u64[n - 1]
  while x != 0
    nb += 1
    x = x >> 1
  end
  ; ex is the power of two of the top bit; 53 bits are kept, fewer below the smallest ordinary number
  ex = nb - 1 - k
  if ex > 1023
    ret 0x7ff0000000000000
  end
  lsb = ex - 52
  if lsb < -1074
    lsb = -1074
  end
  lo = lsb + k
  r = 0
  j = 53
  while j > 0
    j -= 1
    r = r * 2 + fb_bit(n, lo + j)
  end
  if fb_bit(n, lo - 1) != 0
    i = 0
    while i < lo - 1
      st = st | fb_bit(n, i)
      i += 1
    end
    if st != 0
      r += 1
    else
      r += r & 1
    end
  end
  if ex >= -1022
    r = ((ex + 1023) << 52) + (r - (1 << 52))
  end
  ret r
endfn

; n bytes of w into the code, lowest first
fn eb n w
  i = 0
  while i < n
    e1(w >> (i * 8))
    i += 1
  end
endfn

; xmm0 is an f64: any NaN becomes the one NaN, then its bits go to rax
fn fl_out64
  eb(8, 0xb8480f7bc02e0f66)
  e8(0x7ff8000000000000)
  eb(5, 0xc06e0f4866)
  eb(5, 0xc07e0f4866)
endfn

; the same for an f32 in xmm0; the top half of rax is cleared
fn fl_out32
  eb(8, 0x0000b8097bc02e0f)
  eb(6, 0xc06e0f667fc0)
  eb(4, 0xc07e0f66)
endfn

; a float operation on rax and rcx, result in rax; 0 when v is none
fn fbinop v -> i64
  op = 0
  if v == K_FADD
    op = 88
  end
  if v == K_FSUB
    op = 92
  end
  if v == K_FMUL
    op = 89
  end
  if v == K_FDIV
    op = 94
  end
  if op != 0
    eb(5, 0xc06e0f4866)
    eb(5, 0xc96e0f4866)
    e3(242, 15, op)
    e1(193)
    fl_out64()
    ret 1
  end
  if v == K_F32ADD
    op = 88
  end
  if v == K_F32SUB
    op = 92
  end
  if v == K_F32MUL
    op = 89
  end
  if v == K_F32DIV
    op = 94
  end
  if op != 0
    eb(4, 0xc06e0f66)
    eb(4, 0xc96e0f66)
    e3(243, 15, op)
    e1(193)
    fl_out32()
    ret 1
  end
  if v == K_FEQ
    ; equal and not unordered
    eb(5, 0xc06e0f4866)
    eb(5, 0xc96e0f4866)
    eb(4, 0xc12e0f66)
    eb(8, 0xc0940f00000000b8)
    eb(8, 0xc19b0f00000000b9)
    eb(2, 0xc821)
    ret 1
  end
  if v == K_FLT
    op = 151
  end
  if v == K_FLE
    op = 147
  end
  if op != 0
    ; b above a, or above or equal: false when either is a NaN
    eb(5, 0xc06e0f4866)
    eb(5, 0xc96e0f4866)
    eb(4, 0xc82e0f66)
    eb(5, 0xb8)
    e3(15, op, 192)
    ret 1
  end
  ret 0
endfn

; a float operation on rax, result in rax; 0 when v is none
fn funop v -> i64
  if v == K_ITOF
    eb(5, 0xc02a0f48f2)
    eb(5, 0xc07e0f4866)
    ret 1
  end
  if v == K_FTOI
    ; a NaN traps, and so does a number too large: the processor answers the lowest i64 for both
    eb(5, 0xc06e0f4866)
    eb(4, 0xc02e0f66)
    skipud(139)
    eb(5, 0xc02c0f48f2)
    eb(2, 0xb948)
    e8(1 << 63)
    e3(72, 57, 200)
    skipud(133)
    ret 1
  end
  if v == K_FSQRT
    eb(5, 0xc06e0f4866)
    eb(4, 0xc0510ff2)
    fl_out64()
    ret 1
  end
  if v == K_F32SQRT
    eb(4, 0xc06e0f66)
    eb(4, 0xc0510ff3)
    fl_out32()
    ret 1
  end
  if v == K_FTOF32
    eb(5, 0xc06e0f4866)
    eb(4, 0xc05a0ff2)
    fl_out32()
    ret 1
  end
  if v == K_F32TOF
    eb(4, 0xc06e0f66)
    eb(4, 0xc05a0ff3)
    fl_out64()
    ret 1
  end
  ret 0
endfn

; vec-begin: written by tools/gen_pcrt.py from compiler/pcore.py and compiler/rt/x86_64.asm, do not edit
; what the word v is as a vector operation: 0 none, else 1 + its number | bufs << 8 | takes a value << 16 | gives one << 17
fn vec_of v:i64 -> i64
  r = 0
  if eq v 0x3864646176
    ; vadd8
    r = 769
  end
  if eq v 0x363164646176
    ; vadd16
    r = 770
  end
  if eq v 0x323364646176
    ; vadd32
    r = 771
  end
  if eq v 0x343664646176
    ; vadd64
    r = 772
  end
  if eq v 0x3862757376
    ; vsub8
    r = 773
  end
  if eq v 0x363162757376
    ; vsub16
    r = 774
  end
  if eq v 0x323362757376
    ; vsub32
    r = 775
  end
  if eq v 0x343662757376
    ; vsub64
    r = 776
  end
  if eq v 0x646e6176
    ; vand
    r = 777
  end
  if eq v 0x726f76
    ; vor
    r = 778
  end
  if eq v 0x726f7876
    ; vxor
    r = 779
  end
  if eq v 0x38756e696d76
    ; vminu8
    r = 780
  end
  if eq v 0x387578616d76
    ; vmaxu8
    r = 781
  end
  if eq v 0x79706f6376
    ; vcopy
    r = 526
  end
  if eq v 0x386c6c696676
    ; vfill8
    r = 65807
  end
  if eq v 0x386d757376
    ; vsum8
    r = 131344
  end
  if eq v 0x716576
    ; veq
    r = 131601
  end
  if eq v 0x38646e696676
    ; vfind8
    r = 196882
  end
  if eq v 0x64646132336676
    ; vf32add
    r = 787
  end
  if eq v 0x62757332336676
    ; vf32sub
    r = 788
  end
  if eq v 0x6c756d32336676
    ; vf32mul
    r = 789
  end
  if eq v 0x76696432336676
    ; vf32div
    r = 790
  end
  if eq v 0x6c61637332336676
    ; vf32scal
    r = 66071
  end
  if eq v 0x7970786132336676
    ; vf32axpy
    r = 66072
  end
  if eq v 0x746f6432336676
    ; vf32dot
    r = 793
  end
  if eq v 0x6d757332336676
    ; vf32sum
    r = 538
  end
  ret r
endfn

; the helpers: a table of 26 offsets, then the code (4760 bytes)
fn vec_blob
  call e8 0x10e0000006e
  call e8 0x283000001ca
  call e8 0x3ea0000033c
  call e8 0x55f000004a6
  call e8 0x6c600000618
  call e8 0x82200000774
  call e8 0x986000008d4
  call e8 0xa3d000009f6
  call e8 0xae300000a8e
  call e8 0xc4c00000b4d
  call e8 0xe4a00000d4b
  call e8 0x101b00000f49
  call e8 0x11e800001105
  call e8 0x3948c300000001b8
  call e8 0xf075f13949f575f1
  call e8 0x148d4c1474fa3948
  call e8 0x8d4c0b73d2394c37
  call e8 0xeb0273d7394c3214
  call e8 0x8d4c1474f83949d7
  call e8 0x4d0b73d0394d3714
  call e8 0x273d7394c30148d
  call e8 0x10fe8348c031beeb
  call e8 0xf032546f0ff33d72
  call e8 0x66f0305c6f0f41f3
  call e8 0x4cf0568d4cd3fc0f
  call e8 0x46f0ff31a77d039
  call e8 0x66000c6f0f41f302
  call e8 0x7047f0ff3c1fc0f
  call e8 0xff3e1eb10c08348
  call e8 0x48c3c031f037547f
  call e8 0x14b60f441773f039
  call e8 0x14d001cb60f4502
  call e8 0xc0834807148844da
  call e8 0x3948c3c031e4eb01
  call e8 0x49ffffff51850ff1
  call e8 0xffffff48850ff139
  call e8 0xf00000001c6f748
  call e8 0xfa3948ffffff3b85
  call e8 0x394c37148d4c1774
  call e8 0x4c32148d4c0e73d2
  call e8 0xffff1fe90573d739
  call e8 0x8d4c1774f83949ff
  call e8 0x4d0e73d0394d3714
  call e8 0x573d7394c30148d
  call e8 0x48c031ffffff03e9
  call e8 0x6f0ff33d7210fe83
  call e8 0x5c6f0f41f3f03254
  call e8 0x8d4cd3fd0f66f030
  call e8 0xf31a77d0394cf056
  call e8 0x6f0f41f302046f0f
  call e8 0xff3c1fd0f66000c
  call e8 0xeb10c0834807047f
  call e8 0x31f037547f0ff3e1
  call e8 0x441873f03948c3c0
  call e8 0x1cb70f450214b70f
  call e8 0x14894466da014d00
  call e8 0x31e3eb02c0834807
  call e8 0x95850ff13948c3c0
  call e8 0x850ff13949fffffe
  call e8 0x3c6f748fffffe8c
  call e8 0xfffe7f850f000000
  call e8 0x8d4c1774fa3948ff
  call e8 0x4c0e73d2394c3714
  call e8 0x573d7394c32148d
  call e8 0xf83949fffffe63e9
  call e8 0x394d37148d4c1774
  call e8 0x4c30148d4d0e73d0
  call e8 0xfffe47e90573d739
  call e8 0x7210fe8348c031ff
  call e8 0xf3f032546f0ff33d
  call e8 0xf66f0305c6f0f41
  call e8 0x394cf0568d4cd3fe
  call e8 0x2046f0ff31a77d0
  call e8 0xf66000c6f0f41f3
  call e8 0x4807047f0ff3c1fe
  call e8 0x7f0ff3e1eb10c083
  call e8 0x3948c3c031f03754
  call e8 0x4502148b441573f0
  call e8 0x8944da014d001c8b
  call e8 0xe6eb04c083480714
  call e8 0x850ff13948c3c031
  call e8 0xff13949fffffddc
  call e8 0xc6f748fffffdd385
  call e8 0xfdc6850f00000007
  call e8 0x4c1774fa3948ffff
  call e8 0xe73d2394c37148d
  call e8 0x73d7394c32148d4c
  call e8 0x3949fffffdaae905
  call e8 0x4d37148d4c1774f8
  call e8 0x30148d4d0e73d039
  call e8 0xfd8ee90573d7394c
  call e8 0x10fe8348c031ffff
  call e8 0xf032546f0ff33d72
  call e8 0x66f0305c6f0f41f3
  call e8 0x4cf0568d4cd3d40f
  call e8 0x46f0ff31a77d039
  call e8 0x66000c6f0f41f302
  call e8 0x7047f0ff3c1d40f
  call e8 0xff3e1eb10c08348
  call e8 0x48c3c031f037547f
  call e8 0x2148b4c1573f039
  call e8 0x4cda014d001c8b4d
  call e8 0xeb08c08348071489
  call e8 0xff13948c3c031e6
  call e8 0xf13949fffffd2385
  call e8 0x3948fffffd1a850f
  call e8 0x4c37148d4c1774fa
  call e8 0x32148d4c0e73d239
  call e8 0xfcfee90573d7394c
  call e8 0x4c1774f83949ffff
  call e8 0xe73d0394d37148d
  call e8 0x73d7394c30148d4d
  call e8 0xc031fffffce2e905
  call e8 0xff33d7210fe8348
  call e8 0x6f0f41f3f032546f
  call e8 0x4cd3f80f66f0305c
  call e8 0x1a77d0394cf0568d
  call e8 0xf41f302046f0ff3
  call e8 0xf3c1f80f66000c6f
  call e8 0x10c0834807047f0f
  call e8 0xf037547f0ff3e1eb
  call e8 0x1773f03948c3c031
  call e8 0xb60f450214b60f44
  call e8 0x148844da294d001c
  call e8 0x31e4eb01c0834807
  call e8 0x75850ff13948c3c0
  call e8 0x850ff13949fffffc
  call e8 0x1c6f748fffffc6c
  call e8 0xfffc5f850f000000
  call e8 0x8d4c1774fa3948ff
  call e8 0x4c0e73d2394c3714
  call e8 0x573d7394c32148d
  call e8 0xf83949fffffc43e9
  call e8 0x394d37148d4c1774
  call e8 0x4c30148d4d0e73d0
  call e8 0xfffc27e90573d739
  call e8 0x7210fe8348c031ff
  call e8 0xf3f032546f0ff33d
  call e8 0xf66f0305c6f0f41
  call e8 0x394cf0568d4cd3f9
  call e8 0x2046f0ff31a77d0
  call e8 0xf66000c6f0f41f3
  call e8 0x4807047f0ff3c1f9
  call e8 0x7f0ff3e1eb10c083
  call e8 0x3948c3c031f03754
  call e8 0x214b70f441873f0
  call e8 0xda294d001cb70f45
  call e8 0xc083480714894466
  call e8 0x3948c3c031e3eb02
  call e8 0x49fffffbb9850ff1
  call e8 0xfffffbb0850ff139
  call e8 0xf00000003c6f748
  call e8 0xfa3948fffffba385
  call e8 0x394c37148d4c1774
  call e8 0x4c32148d4c0e73d2
  call e8 0xfffb87e90573d739
  call e8 0x8d4c1774f83949ff
  call e8 0x4d0e73d0394d3714
  call e8 0x573d7394c30148d
  call e8 0x48c031fffffb6be9
  call e8 0x6f0ff33d7210fe83
  call e8 0x5c6f0f41f3f03254
  call e8 0x8d4cd3fa0f66f030
  call e8 0xf31a77d0394cf056
  call e8 0x6f0f41f302046f0f
  call e8 0xff3c1fa0f66000c
  call e8 0xeb10c0834807047f
  call e8 0x31f037547f0ff3e1
  call e8 0x441573f03948c3c0
  call e8 0x4d001c8b4502148b
  call e8 0x834807148944da29
  call e8 0x48c3c031e6eb04c0
  call e8 0xfffffb00850ff139
  call e8 0xfffaf7850ff13949
  call e8 0x7c6f748ff
  call e8 0x3948fffffaea850f
  call e8 0x4c37148d4c1774fa
  call e8 0x32148d4c0e73d239
  call e8 0xfacee90573d7394c
  call e8 0x4c1774f83949ffff
  call e8 0xe73d0394d37148d
  call e8 0x73d7394c30148d4d
  call e8 0xc031fffffab2e905
  call e8 0xff33d7210fe8348
  call e8 0x6f0f41f3f032546f
  call e8 0x4cd3fb0f66f0305c
  call e8 0x1a77d0394cf0568d
  call e8 0xf41f302046f0ff3
  call e8 0xf3c1fb0f66000c6f
  call e8 0x10c0834807047f0f
  call e8 0xf037547f0ff3e1eb
  call e8 0x1573f03948c3c031
  call e8 0x1c8b4d02148b4c
  call e8 0x480714894cda294d
  call e8 0xc3c031e6eb08c083
  call e8 0xfffa47850ff13948
  call e8 0xfa3e850ff13949ff
  call e8 0x4c1774fa3948ffff
  call e8 0xe73d2394c37148d
  call e8 0x73d7394c32148d4c
  call e8 0x3949fffffa22e905
  call e8 0x4d37148d4c1774f8
  call e8 0x30148d4d0e73d039
  call e8 0xfa06e90573d7394c
  call e8 0x10fe8348c031ffff
  call e8 0xf032546f0ff33d72
  call e8 0x66f0305c6f0f41f3
  call e8 0x4cf0568d4cd3db0f
  call e8 0x46f0ff31a77d039
  call e8 0x66000c6f0f41f302
  call e8 0x7047f0ff3c1db0f
  call e8 0xff3e1eb10c08348
  call e8 0x48c3c031f037547f
  call e8 0x14b60f441773f039
  call e8 0x214d001cb60f4502
  call e8 0xc0834807148844da
  call e8 0x3948c3c031e4eb01
  call e8 0x49fffff999850ff1
  call e8 0xfffff990850ff139
  call e8 0x148d4c1774fa3948
  call e8 0x8d4c0e73d2394c37
  call e8 0xe90573d7394c3214
  call e8 0x74f83949fffff974
  call e8 0xd0394d37148d4c17
  call e8 0x394c30148d4d0e73
  call e8 0xfffff958e90573d7
  call e8 0x3d7210fe8348c031
  call e8 0x41f3f032546f0ff3
  call e8 0xeb0f66f0305c6f0f
  call e8 0xd0394cf0568d4cd3
  call e8 0xf302046f0ff31a77
  call e8 0xeb0f66000c6f0f41
  call e8 0x834807047f0ff3c1
  call e8 0x547f0ff3e1eb10c0
  call e8 0xf03948c3c031f037
  call e8 0x450214b60f441773
  call e8 0x44da094d001cb60f
  call e8 0xeb01c08348071488
  call e8 0xff13948c3c031e4
  call e8 0xf13949fffff8eb85
  call e8 0x3948fffff8e2850f
  call e8 0x4c37148d4c1774fa
  call e8 0x32148d4c0e73d239
  call e8 0xf8c6e90573d7394c
  call e8 0x4c1774f83949ffff
  call e8 0xe73d0394d37148d
  call e8 0x73d7394c30148d4d
  call e8 0xc031fffff8aae905
  call e8 0xff33d7210fe8348
  call e8 0x6f0f41f3f032546f
  call e8 0x4cd3ef0f66f0305c
  call e8 0x1a77d0394cf0568d
  call e8 0xf41f302046f0ff3
  call e8 0xf3c1ef0f66000c6f
  call e8 0x10c0834807047f0f
  call e8 0xf037547f0ff3e1eb
  call e8 0x1773f03948c3c031
  call e8 0xb60f450214b60f44
  call e8 0x148844da314d001c
  call e8 0x31e4eb01c0834807
  call e8 0x3d850ff13948c3c0
  call e8 0x850ff13949fffff8
  call e8 0x74fa3948fffff834
  call e8 0xd2394c37148d4c17
  call e8 0x394c32148d4c0e73
  call e8 0xfffff818e90573d7
  call e8 0x148d4c1774f83949
  call e8 0x8d4d0e73d0394d37
  call e8 0xe90573d7394c3014
  call e8 0x8348c031fffff7fc
  call e8 0x546f0ff33d7210fe
  call e8 0x305c6f0f41f3f032
  call e8 0x568d4cd3da0f66f0
  call e8 0xff31a77d0394cf0
  call e8 0xc6f0f41f302046f
  call e8 0x7f0ff3c1da0f6600
  call e8 0xe1eb10c083480704
  call e8 0xc031f037547f0ff3
  call e8 0xf441b73f03948c3
  call e8 0x1cb60f450214b6
  call e8 0x44d3470f4dda394d
  call e8 0xeb01c08348071488
  call e8 0xff13948c3c031e0
  call e8 0xf13949fffff78b85
  call e8 0x3948fffff782850f
  call e8 0x4c37148d4c1774fa
  call e8 0x32148d4c0e73d239
  call e8 0xf766e90573d7394c
  call e8 0x4c1774f83949ffff
  call e8 0xe73d0394d37148d
  call e8 0x73d7394c30148d4d
  call e8 0xc031fffff74ae905
  call e8 0xff33d7210fe8348
  call e8 0x6f0f41f3f032546f
  call e8 0x4cd3de0f66f0305c
  call e8 0x1a77d0394cf0568d
  call e8 0xf41f302046f0ff3
  call e8 0xf3c1de0f66000c6f
  call e8 0x10c0834807047f0f
  call e8 0xf037547f0ff3e1eb
  call e8 0x1b73f03948c3c031
  call e8 0xb60f450214b60f44
  call e8 0x420f4dda394d001c
  call e8 0xc0834807148844d3
  call e8 0x3948c3c031e0eb01
  call e8 0x48fffff6d9850ff1
  call e8 0x37148d4c1774fa39
  call e8 0x148d4c0e73d2394c
  call e8 0xbde90573d7394c32
  call e8 0xfa3948c031fffff6
  call e8 0x287210fe83484174
  call e8 0x8d4cf032546f0ff3
  call e8 0xf31077d0394cf056
  call e8 0x47f0ff302046f0f
  call e8 0xf3ebeb10c0834807
  call e8 0xc3c031f037547f0f
  call e8 0xb60f440e73f03948
  call e8 0xff48071488440214
  call e8 0xb60fc3c031edebc0
  call e8 0x6601010101d269d2
  call e8 0xc0700f66c26e0f
  call e8 0x1d7210fe8348c031
  call e8 0x77d0394cf0568d4c
  call e8 0x834807047f0ff30b
  call e8 0x447f0ff3f0eb10c0
  call e8 0xf03948c3c031f037
  call e8 0xc0ff480714880873
  call e8 0xef0f66c3c031f3eb
  call e8 0x4cc931d2ef0f66c9
  call e8 0x7210fe8348f0568d
  call e8 0xff31377d1394c18
  call e8 0x66c2f60f660f046f
  call e8 0xeb10c18348c8d40f
  call e8 0x730f66c16f0f66e8
  call e8 0x4866c8d40f6608d8
  call e8 0xd73f13948c87e0f
  call e8 0xd8014c0f1cb60f44
  call e8 0xc031c3eeebc1ff48
  call e8 0x4cc9314d75ce3948
  call e8 0x7210fe8348f0568d
  call e8 0xff32277d1394c27
  call e8 0xa0c6f0ff30f046f
  call e8 0xd70f4466c1740f66
  call e8 0xfffffb8141d8
  call e8 0xd9eb10c183482075
  call e8 0xb60f441073f13948
  call e8 0xa750a1c3a440f1c
  call e8 0x1b8ebebc1ff48
  call e8 0x6944d2b60fc30000
  call e8 0xf416601010101da
  call e8 0x3100c9700f66cb6e
  call e8 0xfe8348f0568d4cc0
  call e8 0x2177d0394c267210
  call e8 0x740f6607046f0ff3
  call e8 0x8545d8d70f4466c1
  call e8 0xeb10c083480675db
  call e8 0xd8014cdbbc0f45e2
  call e8 0x14380b73f03948c3
  call e8 0xf1ebc0ff48057407
  call e8 0xc00000c3f08948c3
  call e8 0xc000007fc000007f
  call e8 0xf139487fc000007f
  call e8 0x3949fffff512850f
  call e8 0x48fffff509850ff1
  call e8 0x850f00000003c6f7
  call e8 0x74fa3948fffff4fc
  call e8 0xd2394c37148d4c17
  call e8 0x394c32148d4c0e73
  call e8 0xfffff4e0e90573d7
  call e8 0x148d4c1774f83949
  call e8 0x8d4d0e73d0394d37
  call e8 0xe90573d7394c3014
  call e8 0x923d100ffffff4c4
  call e8 0xfe8348c031ffffff
  call e8 0xf03254100f617210
  call e8 0x580ff0305c100f41
  call e8 0x3edc20fea280fd3
  call e8 0x540ff2550ff5280f
  call e8 0x4cd6280ff5560fef
  call e8 0x2c77d0394cf0568d
  call e8 0xc100f410204100f
  call e8 0xfe8280fc1580f00
  call e8 0x550ff5280f03edc2
  call e8 0xff5560fef540ff0
  call e8 0x83480704110fc628
  call e8 0x3754110fcfeb10c0
  call e8 0x73f03948c3c031f0
  call e8 0x41f30204100ff330
  call e8 0xc1580ff3000c100f
  call e8 0xf03edc20fe8280f
  call e8 0xef540ff0550ff528
  call e8 0xff3c6280ff5560f
  call e8 0xeb04c08348070411
  call e8 0xff13948c3c031cb
  call e8 0xf13949fffff41385
  call e8 0xf748fffff40a850f
  call e8 0xfd850f00000003c6
  call e8 0x1774fa3948fffff3
  call e8 0x73d2394c37148d4c
  call e8 0xd7394c32148d4c0e
  call e8 0x49fffff3e1e90573
  call e8 0x37148d4c1774f839
  call e8 0x148d4d0e73d0394d
  call e8 0xc5e90573d7394c30
  call e8 0xfe933d100ffffff3
  call e8 0x10fe8348c031ffff
  call e8 0x41f03254100f6172
  call e8 0xd35c0ff0305c100f
  call e8 0xf03edc20fea280f
  call e8 0xef540ff2550ff528
  call e8 0x8d4cd6280ff5560f
  call e8 0xf2c77d0394cf056
  call e8 0xc100f41020410
  call e8 0xc20fe8280fc15c0f
  call e8 0xf0550ff5280f03ed
  call e8 0x280ff5560fef540f
  call e8 0xc083480704110fc6
  call e8 0xf03754110fcfeb10
  call e8 0x3073f03948c3c031
  call e8 0xf41f30204100ff3
  call e8 0xfc15c0ff3000c10
  call e8 0x280f03edc20fe828
  call e8 0xfef540ff0550ff5
  call e8 0x110ff3c6280ff556
  call e8 0xcbeb04c083480704
  call e8 0x850ff13948c3c031
  call e8 0xff13949fffff314
  call e8 0xc6f748fffff30b85
  call e8 0xf2fe850f00000003
  call e8 0x4c1774fa3948ffff
  call e8 0xe73d2394c37148d
  call e8 0x73d7394c32148d4c
  call e8 0x3949fffff2e2e905
  call e8 0x4d37148d4c1774f8
  call e8 0x30148d4d0e73d039
  call e8 0xf2c6e90573d7394c
  call e8 0xfffd943d100fffff
  call e8 0x7210fe8348c031ff
  call e8 0xf41f03254100f61
  call e8 0xfd3590ff0305c10
  call e8 0x280f03edc20fea28
  call e8 0xfef540ff2550ff5
  call e8 0x568d4cd6280ff556
  call e8 0x100f2c77d0394cf0
  call e8 0xf000c100f410204
  call e8 0xedc20fe8280fc159
  call e8 0xff0550ff5280f03
  call e8 0xc6280ff5560fef54
  call e8 0x10c083480704110f
  call e8 0x31f03754110fcfeb
  call e8 0xf33073f03948c3c0
  call e8 0x100f41f30204100f
  call e8 0x280fc1590ff3000c
  call e8 0xf5280f03edc20fe8
  call e8 0x560fef540ff0550f
  call e8 0x4110ff3c6280ff5
  call e8 0x31cbeb04c0834807
  call e8 0x15850ff13948c3c0
  call e8 0x850ff13949fffff2
  call e8 0x3c6f748fffff20c
  call e8 0xfff1ff850f000000
  call e8 0x8d4c1774fa3948ff
  call e8 0x4c0e73d2394c3714
  call e8 0x573d7394c32148d
  call e8 0xf83949fffff1e3e9
  call e8 0x394d37148d4c1774
  call e8 0x4c30148d4d0e73d0
  call e8 0xfff1c7e90573d739
  call e8 0xfffffc953d100fff
  call e8 0x617210fe8348c031
  call e8 0x100f41f03254100f
  call e8 0x280fd35e0ff0305c
  call e8 0xf5280f03edc20fea
  call e8 0x560fef540ff2550f
  call e8 0xf0568d4cd6280ff5
  call e8 0x4100f2c77d0394c
  call e8 0x5e0f000c100f4102
  call e8 0x3edc20fe8280fc1
  call e8 0x540ff0550ff5280f
  call e8 0xfc6280ff5560fef
  call e8 0xeb10c08348070411
  call e8 0xc031f03754110fcf
  call e8 0xff33073f03948c3
  call e8 0xc100f41f3020410
  call e8 0xe8280fc15e0ff300
  call e8 0xff5280f03edc20f
  call e8 0xf5560fef540ff055
  call e8 0x704110ff3c6280f
  call e8 0xc031cbeb04c08348
  call e8 0xf116850ff13948c3
  call e8 0x3c6f748ffff
  call e8 0x48fffff109850f00
  call e8 0x37148d4c1774fa39
  call e8 0x148d4c0e73d2394c
  call e8 0xede90573d7394c32
  call e8 0xfbbb3d100ffffff0
  call e8 0xfe06e0f4166ffff
  call e8 0xfe8348c03100e4c6
  call e8 0xf03254100f567210
  call e8 0xc20fea280fd4590f
  call e8 0xf2550ff5280f03ed
  call e8 0x280ff5560fef540f
  call e8 0xd0394cf0568d4cd6
  call e8 0x590f0204100f2777
  call e8 0x3edc20fe8280fc4
  call e8 0x540ff0550ff5280f
  call e8 0xfc6280ff5560fef
  call e8 0xeb10c08348070411
  call e8 0xc031f03754110fd4
  call e8 0xff32a73f03948c3
  call e8 0xfc4590ff3020410
  call e8 0x280f03edc20fe828
  call e8 0xfef540ff0550ff5
  call e8 0x110ff3c6280ff556
  call e8 0xd1eb04c083480704
  call e8 0x850ff13948c3c031
  call e8 0x3c6f748fffff044
  call e8 0xfff037850f000000
  call e8 0x8d4c1774fa3948ff
  call e8 0x4c0e73d2394c3714
  call e8 0x573d7394c32148d
  call e8 0x3d100ffffff01be9
  call e8 0x6e0f4166fffffae9
  call e8 0x48c03100e4c60fe0
  call e8 0x54100f657210fe83
  call e8 0x5c100fd4590ff032
  call e8 0xea280fd3580ff037
  call e8 0xff5280f03edc20f
  call e8 0xf5560fef540ff255
  call e8 0x4cf0568d4cd6280f
  call e8 0x204100f2e77d039
  call e8 0xf070c100fc4590f
  call e8 0xedc20fe8280fc158
  call e8 0xff0550ff5280f03
  call e8 0xc6280ff5560fef54
  call e8 0x10c083480704110f
  call e8 0x31f03754110fcdeb
  call e8 0xf33373f03948c3c0
  call e8 0xc4590ff30204100f
  call e8 0x580ff3070c100ff3
  call e8 0x3edc20fe8280fc1
  call e8 0x540ff0550ff5280f
  call e8 0xf3c6280ff5560fef
  call e8 0x4c083480704110f
  call e8 0xfe8348c3c031c8eb
  call e8 0x49ffffef59850f04
  call e8 0xffffef50850fc939
  call e8 0xf00000003c1f748
  call e8 0xe4570fffffef4385
  call e8 0x508d4cc031ed570f
  call e8 0x100f2677ca394920
  call e8 0x41100254100f0204
  call e8 0x5c100f41000c100f
  call e8 0xd3590fc1590f1000
  call e8 0x8348ea580fe0580f
  call e8 0x73c83948d1eb20c0
  call e8 0xc0570f40ec83485e
  call e8 0x2444110f2404110f
  call e8 0x110f202444110f10
  call e8 0x8b44d23145302444
  call e8 0x8b45141c8946021c
  call e8 0x4820145c8946001c
  call e8 0x4804c2834904c083
  call e8 0x2404100fe272c839
  call e8 0x4c100f102454100f
  call e8 0xf30245c100f2024
  call e8 0xe0580fd3590fc159
  call e8 0xf40c48348ea580f
  call e8 0xe0580fc4120fe558
  call e8 0xf301c0c60fc4280f
  call e8 0x97be42e0fe0580f
  call e8 0x6e0f667fc00000b8
  call e8 0xc3c03127110ff3e0
  call e8 0xee76850f04fe8348
  call e8 0x3c1f748ffff
  call e8 0xfffffee69850f00
  call e8 0x4cc031ed570fe457
  call e8 0x1577ca394920508d
  call e8 0x254100f0204100f
  call e8 0x48ea580fe0580f10
  call e8 0xc83948e2eb20c083
  call e8 0x570f40ec83484573
  call e8 0x44110f2404110fc0
  call e8 0xf202444110f1024
  call e8 0x44d2314530244411
  call e8 0x48141c8946021c8b
  call e8 0x4804c2834904c083
  call e8 0x2404100feb72c839
  call e8 0xe0580f102454100f
  call e8 0xf40c48348ea580f
  call e8 0xe0580fc4120fe558
  call e8 0xf301c0c60fc4280f
  call e8 0x97be42e0fe0580f
  call e8 0x6e0f667fc00000b8
  call e8 0xc3c03127110ff3e0
endfn
; vec-end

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

; ---------------------------------------------------------------- driver
fn readall !os
  s = static SRC
  p = 0
  loop
    room = sub 16777216 p
    if eq room 0
      call die 80
    end
    w = slice s p room
    r = syscall 0 0 w
    if lt r 0
      call die 81
    end
    if eq r 0
      break
    end
    p = add p r
  end
  call vset VSRCLEN p
endfn

fn rewind
  call vset VPOS 0
  call vset VLINE 0
endfn

; mmio NAME BASE SIZE: a buf over device memory at a fixed physical address
fn mmio1 !os
  mk = static MKIND
  c = static STA
  nt = call vget VNTOK
  if ne nt 4
    call die 29
  end
  k = call vget VNSTA
  if uge k 8000
    call die 30
  end
  j = call findsta 1
  if ge j 0
    call die 22
  end
  ba = call cval 2
  x = call cval 3
  if eq x 0
    call die 31
  end
  if ugt x 0x40000000
    call die 31
  end
  b = mul k 4
  a = call tstart 1
  st64 c b a
  b = add b 1
  n = call tlen 1
  st64 c b n
  b = add b 1
  st64 c b ba
  b = add b 1
  st64 c b x
  st8 mk k 1
  k = add k 1
  call vset VNSTA k
endfn

; target bare: a bootable kernel image instead of a Linux program
fn target1 !os
  nt = call vget VNTOK
  if ne nt 2
    call die 85
  end
  v = call tv 1
  isu = 0
  if eq v K_USER
    isu = 1
    v = K_BARE
  end
  if ne v K_BARE
    call die 85
  end
  k = call vget VNSTA
  f = call vget VNFN
  k = or k f
  if ne k 0
    call die 86
  end
  if ne isu 0
    call vset VUSER 1
    call vset VCBASE UBASE
    call vset VDBASE UDATA
    x = add UDATA 16
    call vset VDATA x
    ret
  end
  call vset VBARE 1
  call vset VCBASE 0x100000
  ; bare image layout: code from 1 MiB (up to 15 MiB of it), then the boot tables, a 256 KiB stack and the statics from 16 MiB.
  ; What is loaded can find the place by itself: the first instruction after cli stores to DBASE + 8 (startbare)
  call vset VDBASE 0x1000000
  call vset VDATA 0x1048000
endfn

; `map N` at the top level: when the program is compiled, write one line for each function, its address as 16 hex digits and its
; name, to file descriptor N (3 to 9). `map N lines` adds which line of the input each place comes from (lines.p). The build opens it (`pc < in.p > out 3> out.map`); with nothing open there the map is
; simply not written. The compiled program is byte for byte the same with and without the line.
fn map1 !os
  nt = call vget VNTOK
  if eq nt 3
    v = call tv 2
    if ne v K_LINES
      call die 87
    end
    call vset VMAPL 1
  else
    if ne nt 2
      call die 87
    end
  end
  ok = call isnum 1
  if eq ok 0
    call die 87
  end
  n = call num 1
  if lt n 3
    call die 87
  end
  if gt n 9
    call die 87
  end
  call vset VMAPFD n
endfn

fn mapflush n:i64 -> i64 !os
  fd = call vget VMAPFD
  b = static MAPB
  p = 0
  while ult p n
    m = sub n p
    w = slice b p m
    r = syscall 1 fd w
    if le r 0
      ; nobody opened it, or it is full: the map is given up, the program is not
      call vset VMAPFD 0
      break
    end
    p = add p r
  end
  ret 0
endfn

fn writemap !os
  fd = call vget VMAPFD
  if eq fd 0
    ret
  end
  s = static SRC
  b = static MAPB
  cb = call vget VCBASE
  k = call vget VNFN
  n = 0
  for j 0 k
    at = call fget j 2
    if ge at 0
      a = call fget j 0
      l = call fget j 1
      if ugt l 200
        l = 200
      end
      x = add cb at
      for d 0 16
        sh = sub 15 d
        sh = mul sh 4
        c = shr x sh
        c = and c 15
        if ult c 10
          c = add c 48
        else
          c = add c 87
        end
        st8 b n c
        n = add n 1
      end
      st8 b n 32
      n = add n 1
      for i 0 l
        q = add a i
        c = ld8 s q
        st8 b n c
        n = add n 1
      end
      st8 b n 10
      n = add n 1
      if ugt n 60000
        n = call mapflush n
        fd = call vget VMAPFD
        if eq fd 0
          ret
        end
      end
    end
  end
  n = call mapflush n
  call writelines
endfn

fn pass1 !os
  call rewind
  infn = 0
  loop
    ok = call nextline
    if eq ok 0
      break
    end
    nt = call vget VNTOK
    if eq nt 0
      cont
    end
    v = call tv 0
    if eq infn 1
      if ne v K_ENDFN
        call body1 v
      end
    end
    if eq v K_FN
      call sig1
      infn = 1
    end
    if eq v K_ENDFN
      infn = 0
    end
    if eq v K_CONST
      call const1
    end
    if eq v K_STATIC
      call static1 0
    end
    if eq v K_MMIO
      call static1 1
    end
    if eq v K_TARGET
      call target1
    end
    if eq v K_MAP
      if eq infn 0
        call map1
      end
    end
    if eq v K_IMPORT
      call die 82
    end
  end
endfn

fn pass2 !os
  call rewind
  loop
    ok = call nextline
    if eq ok 0
      break
    end
    nt = call vget VNTOK
    if eq nt 0
      cont
    end
    v = call tv 0
    h = 0
    if eq v K_FN
      call beginfn
      h = 1
    end
    if eq v K_ENDFN
      call endfn_
      h = 1
    end
    if eq v K_CONST
      h = 1
    end
    if eq v K_STATIC
      h = 1
    end
    if eq v K_MMIO
      h = 1
    end
    if eq v K_TARGET
      h = 1
    end
    if eq v K_MAP
      inf = call vget VINFN
      if eq inf 0
        h = 1
      end
    end
    if eq h 0
      inf = call vget VINFN
      if eq inf 0
        call die 83
      end
      call ln_here
      call stmt
    end
  end
  inf = call vget VINFN
  if ne inf 0
    call die 84
  end
endfn

; _start: limit = rsp - 7 MiB; exit(main())
; bare machine entry, after the 32-byte multiboot header. The loader leaves us in 32-bit protected mode:
; build identity page tables for the first 4 GiB (2 MiB pages), enable long mode, load a 64-bit GDT,
; then set the stack and its limit and call main. Memory at DATA: [0] stack limit, +0x1000 PML4,
; +0x2000 PDPT, +0x3000..+0x6fff four page directories, +0x8000..+0x48000 the 256 KiB stack, then statics.
fn startbare
  d = call vget VDBASE
  cb = call vget VCBASE
  call e1 250
  call e1 137
  call e1 29
  x = add d 8
  call e4 x
  call e1 163
  x = add d 16
  call e4 x
  call e1 188
  x = add d 0x48000
  call e4 x
  call e1 191
  x = add d 0x1000
  call e4 x
  call e1 199
  call e1 7
  x = add d 0x2003
  call e4 x
  call e1 191
  x = add d 0x2000
  call e4 x
  call e1 199
  call e1 7
  x = add d 0x3003
  call e4 x
  call e3 199 71 8
  x = add d 0x4003
  call e4 x
  call e3 199 71 16
  x = add d 0x5003
  call e4 x
  call e3 199 71 24
  x = add d 0x6003
  call e4 x
  call e1 191
  x = add d 0x3000
  call e4 x
  call e1 184
  call e4 0x83
  call e1 185
  call e4 2048
  call e1 137
  call e1 7
  call e1 5
  call e4 0x200000
  call e3 131 199 8
  call e1 73
  call e1 117
  call e1 243
  call e3 15 32 224
  call e3 131 200 32
  call e3 15 34 224
  call e1 184
  x = add d 0x1000
  call e4 x
  call e3 15 34 216
  call e1 185
  call e4 0xc0000080
  call e1 15
  call e1 50
  call e1 13
  call e4 0x100
  call e1 15
  call e1 48
  call e3 15 32 192
  call e1 13
  call e4 0x80000001
  call e3 15 34 192
  call e3 15 1 21
  pg = call here
  call e4 0
  call e1 234
  pj = call here
  call e4 0
  call e1 8
  call e1 0
  gdt = call here
  call e8 0
  call e8 0x00af9a000000ffff
  call e8 0x00cf92000000ffff
  gr = call here
  call e1 23
  call e1 0
  x = add cb gdt
  call e4 x
  x = add cb gr
  call put32 pg x
  lm = call here
  x = add cb lm
  call put32 pj x
  call e1 102
  call e3 184 16 0
  call e1 142
  call e1 216
  call e1 142
  call e1 192
  call e1 142
  call e1 208
  call e1 142
  call e1 224
  call e1 142
  call e1 232
  call e3 72 199 196
  x = add d 0x48000
  call e4 x
  call e1 72
  call e3 199 4 37
  call e4 d
  x = add d 0x9000
  call e4 x
endfn

fn start !os
  bare = call vget VBARE
  usr = call vget VUSER
  if ne usr 0
    ; user entry: limit = rsp - USTK, kept in the first word of the data area
    call e3 72 137 224
    call e1 72
    call e1 45
    call e4 USTK
    db = call vget VDBASE
    call abs32op 72 137 4 37 5 db
  else
  if ne bare 0
    call startbare
  else
    call e3 72 137 224
    call e1 72
    call e1 45
    call e4 0x700000
    call e1 72
    call e3 137 4 37
    db = call vget VDBASE
    call e4 db
  end
  end
  call tx_start
  call e1 232
  h = call here
  call e4 0
  f = static FNT
  k = call vget VNFN
  mi = -1
  for j 0 k
    a = call fget j 0
    n = call fget j 1
    pv = call pack a n
    if eq pv K_MAIN
      if eq n 4
        mi = j
      end
    end
  end
  if lt mi 0
    call die 90
  end
  np = call fget mi 3
  rt = call fget mi 5
  if ne np 0
    call die 91
  end
  if eq rt 0
    call die 91
  end
  call addcfx h mi
  if ne usr 0
    ; main returned its result in rax: exit(result) is syscall 0 through int 0x80, then spin
    call e3 72 137 199
    call e3 49 192 205
    call e1 128
    call e1 235
    call e1 254
  else
  if ne bare 0
    ; main returned: interrupts off, halt forever
    call e1 250
    call e1 244
    call e1 235
    call e1 252
  else
    call e1 137
    call e1 199
    call e1 184
    call e4 60
    call e1 15
    call e1 5
  end
  end
endfn

fn fixcalls !os
  l = static CFX
  k = call vget VNCFX
  for j 0 k
    b = mul j 2
    at = ld64 l b
    b = add b 1
    fi = ld64 l b
    to = call fget fi 2
    if lt to 0
      call die 92
    end
    call patch at to
  end
endfn

; multiboot (a.out kludge) header: the loader copies the file to CBASE, zeroes up to the end of the statics, jumps to CBASE+32
fn mbhdr !os
  n = call vget VCODE
  if ugt n 0xeff000
    call die 94
  end
  cb = call vget VCBASE
  data = call vget VDATA
  call put32 0 0x1badb002
  call put32 4 0x00010000
  call put32 8 0xe4514ffe
  call put32 12 cb
  call put32 16 cb
  x = add cb n
  call put32 20 x
  call put32 24 data
  x = add cb 32
  call put32 28 x
endfn

; NeOS user image header: magic NUSR, version, code bytes, data bytes, code base, data base; entry = code base + 32
fn userhdr !os
  n = call vget VCODE
  if ugt n 0xff000
    call die 94
  end
  data = call vget VDATA
  dsz = sub data UDATA
  if ugt dsz 0x8000000
    call die 94
  end
  call put32 0 0x5253554e
  call put32 4 1
  call put32 8 n
  call put32 12 dsz
  call put64 16 UBASE
  call put64 24 UDATA
endfn

fn elfhdr !os
  bare = call vget VBARE
  if ne bare 0
    call mbhdr
    ret
  end
  usr = call vget VUSER
  if ne usr 0
    call userhdr
    ret
  end
  n = call vget VCODE
  data = call vget VDATA
  dsz = sub data DATAVA
  call put32 0 0x464c457f
  call put32 4 0x00010102
  call put64 8 0
  call put16 16 2
  call put16 18 62
  call put32 20 1
  e = add CODEVA HDR
  call put64 24 e
  call put64 32 64
  call put64 40 0
  call put32 48 0
  call put16 52 64
  call put16 54 56
  call put16 56 2
  call put16 58 64
  call put16 60 0
  call put16 62 0
  call put32 64 1
  call put32 68 5
  call put64 72 0
  call put64 80 CODEVA
  call put64 88 CODEVA
  call put64 96 n
  call put64 104 n
  call put64 112 0x1000
  call put32 120 1
  call put32 124 6
  call put64 128 0
  call put64 136 DATAVA
  call put64 144 DATAVA
  call put64 152 0
  call put64 160 dsz
  call put64 168 0x1000
endfn

fn writeout !os
  o = static OUT
  n = call vget VCODE
  p = 0
  while ult p n
    m = sub n p
    w = slice o p m
    r = syscall 1 1 w
    if le r 0
      call die 93
    end
    p = add p r
  end
endfn

fn main -> i64 !os
  call vset VDATA 0x10000010
  call vset VCBASE CODEVA
  call vset VDBASE DATAVA
  call readall
  call lowerall
  call pass1
  call tx_place
  call vset VCODE HDR
  bare = call vget VBARE
  if ne bare 0
    call vset VCODE 32
  end
  usr = call vget VUSER
  if ne usr 0
    call vset VCODE 32
  end
  call start
  call pass2
  call vec_fix
  call tx_bytes
  call fixcalls
  call elfhdr
  call writeout
  call writemap
  ret 0
endfn
