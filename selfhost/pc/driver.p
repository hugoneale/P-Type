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
