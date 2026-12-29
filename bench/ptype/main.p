; The harness for the self-hosted compiler: a stand-alone program with no C loader and no libc.
; bench/build.sh puts the kernels of bench/ptype/kernels.p, the SHA-256 constants and one RUN constant in front of it.
static MEM 67108864
static CTX 544
static LINE 128
static TS 16

fn now -> i64 !os
  b = static TS
  r = syscall 228 1 b
  s = ld64 b 0
  n = ld64 b 1
  s = mul s 1000000000
  s = add s n
  ret s
endfn

fn putn o:buf at:i64 v:i64 -> i64
  d = 1
  loop
    q = udiv v d
    if ult q 10
      break
    end
    d = mul d 10
  end
  loop
    q = udiv v d
    q = urem q 10
    q = add q 48
    st8 o at q
    at = add at 1
    d = udiv d 10
    if eq d 0
      break
    end
  end
  ret at
endfn

fn result r:i64 ns:i64 !os
  o = static LINE
  st64 o 0 0x20544c55534552   ; "RESULT "
  p = call putn o 7 r
  st8 o p 32
  p = add p 1
  us = udiv ns 1000
  ms = udiv us 1000
  p = call putn o p ms
  st8 o p 46
  p = add p 1
  f = urem us 1000
  f = udiv f 100
  p = call putn o p f
  st8 o p 10
  p = add p 1
  s = slice o 0 p
  x = syscall 1 1 s
endfn

fn main -> i64 !os
  m = static MEM
  t = 0
  r = 0
  if eq RUN 1
    call fill m
    t = call now
    r = 0xcbf29ce484222325
    for k 0 4
      r = call fnv m r
    end
    u = call now
    t = sub u t
  end
  if eq RUN 2
    t = call now
    r = call fib 38
    u = call now
    t = sub u t
  end
  if eq RUN 3
    b = slice m 0 50000000
    t = call now
    r = call sieve b
    u = call now
    t = sub u t
  end
  if eq RUN 4
    b = slice m 0 33554432
    call fill b
    c = static CTX
    call constants c
    t = call now
    call sha256 c b
    u = call now
    t = sub u t
    r = ld32 c 0
    r = shl r 32
    x = ld32 c 1
    r = or r x
  end
  if eq RUN 5
    b = slice m 0 16000000
    call fill64 b
    t = call now
    call qsort b 0 1999999
    u = call now
    t = sub u t
    r = ld64 b 0
    x = ld64 b 500000
    x = mul x 3
    r = add r x
    x = ld64 b 1000000
    x = mul x 5
    r = add r x
    x = ld64 b 1999999
    x = mul x 7
    r = add r x
    for i 1 2000000
      j = sub i 1
      x = ld64 b j
      y = ld64 b i
      if ugt x y
        r = xor r 1
      end
    end
  end
  if eq RUN 6
    b = slice m 0 3538944
    a = slice m 0 2359296
    call fill64 a
    t = call now
    call matmul b 384
    u = call now
    t = sub u t
    for i 294912 442368
      x = ld64 b i
      r = add r x
    end
  end
  if eq RUN 7                    ; out-of-bounds read, 24 bytes past the end
    b = slice m 0 16
    call fill b
    k = len b
    k = add k 24
    x = call get b k
    call result x 0
    ret 0
  end
  if eq RUN 8                    ; the same, 300 MB past the end
    b = slice m 0 16
    x = call get b 300000000
    call result x 0
    ret 0
  end
  if eq RUN 9                    ; recursion that never ends
    x = call rec 0
    call result x 0
    ret 0
  end
  if eq RUN 10                   ; divide by a zero the compiler cannot see
    x = ld8 m 0
    x = udiv 7 x
    call result x 0
    ret 0
  end
  if gt RUN 0
    call result r t
  end
  ret 0
endfn
