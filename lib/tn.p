; Tensor P-Type: tensors with automatic gradients, in the style of PyTorch.
;
; Everything lives in one buf, the arena, that the caller owns. A tensor is a number (its place in the
; arena's table), never a pointer, and every offset in the arena is counted from its start. So an arena can
; be saved, sent to another computer or handed to another device as it is, and it means the same there.
;
; The arena is 32-bit words:
;   words 0-15  header: 0 magic, 1 tensors in use, 2 next free word, 3 most tensors, 4 mark (tensors),
;               5 mark (free word), 6 words in all, 7 random state, 8 device (0 = the processor), 9 Adam steps taken
;   then 16 words a tensor: 0 op, 1 elements, 2-5 shape (0 = no such dimension), 6 data, 7 gradient
;               (0 = none), 8 first input, 9 second input, 10 Adam's two averages (weights only), 11 needs a gradient
;   then the numbers themselves, f32.
;
; Each operation makes a new tensor and remembers what it was made from. tn_backward walks that list
; backwards, as PyTorch's autograd does. Wrong shapes trap. docs/TENSOR.md has the table of functions.
const TN_MAGIC 0x314E5450
const TN_NONE 0xFFFFFFFF
const TN_ADD 1
const TN_SUB 2
const TN_MUL 3
const TN_MATMUL 4
const TN_RELU 5
const TN_TANH 6
const TN_SIGMOID 7
const TN_EXP 8
const TN_LOG 9
const TN_SUM 10
const TN_MEAN 11
const TN_XENT 12
const TN_T 13
const TN_SOFTMAX 14
const TN_EMBED 15
const TN_NORM 16
const TN_GELU 17
const TN_COLS 18
const TN_CATC 19
const TN_VIEW 20
const TN_SWAP 21
const TN_SILU 22
const TN_RMS 23
const TN_ROPE 24
const TN_REP 25

; ----- numbers: exp, log and tanh in f64, as the language has only + - * / and square root -----

fn tn_exp64 x:i64 -> i64
  c = feq x x
  if eq c 0
    ret x
  end
  c = flt 89.0 x
  if ne c 0
    r = 0x7FF0000000000000
    ret r
  end
  c = flt x -104.0
  if ne c 0
    r = 0
    ret r
  end
  t = fmul x 1.4426950408889634
  c = flt t 0.0
  if ne c 0
    t = fsub t 0.5
  else
    t = fadd t 0.5
  end
  k = ftoi t
  kf = itof k
  a = fmul kf 0.6931471803691238
  r = fsub x a
  a = fmul kf 0.00000000019082149292705877
  r = fsub r a
  p = 0.00000000016059043836821613
  p = fmul p r
  p = fadd p 0.00000000208767569878681
  p = fmul p r
  p = fadd p 0.00000002505210838544172
  p = fmul p r
  p = fadd p 0.0000002755731922398589
  p = fmul p r
  p = fadd p 0.0000027557319223985893
  p = fmul p r
  p = fadd p 0.0000248015873015873
  p = fmul p r
  p = fadd p 0.0001984126984126984
  p = fmul p r
  p = fadd p 0.001388888888888889
  p = fmul p r
  p = fadd p 0.008333333333333333
  p = fmul p r
  p = fadd p 0.041666666666666664
  p = fmul p r
  p = fadd p 0.16666666666666666
  p = fmul p r
  p = fadd p 0.5
  p = fmul p r
  p = fadd p 1.0
  p = fmul p r
  p = fadd p 1.0
  k = add k 1023
  k = shl k 52
  p = fmul p k
  ret p
endfn

fn tn_log64 x:i64 -> i64
  c = feq x x
  if eq c 0
    ret x
  end
  c = fle x 0.0
  if ne c 0
    r = 0x7FF8000000000000
    c = feq x 0.0
    if ne c 0
      r = 0xFFF0000000000000
    end
    ret r
  end
  e = shr x 52
  if eq e 2047
    ret x
  end
  e = sub e 1023
  mb = and x 0x000FFFFFFFFFFFFF
  mb = or mb 0x3FF0000000000000
  c = flt 1.4142135623730951 mb
  if ne c 0
    mb = fmul mb 0.5
    e = add e 1
  end
  s = fsub mb 1.0
  t = fadd mb 1.0
  s = fdiv s t
  z = fmul s s
  p = 0.047619047619047616
  p = fmul p z
  p = fadd p 0.05263157894736842
  p = fmul p z
  p = fadd p 0.058823529411764705
  p = fmul p z
  p = fadd p 0.06666666666666667
  p = fmul p z
  p = fadd p 0.07692307692307693
  p = fmul p z
  p = fadd p 0.09090909090909091
  p = fmul p z
  p = fadd p 0.1111111111111111
  p = fmul p z
  p = fadd p 0.14285714285714285
  p = fmul p z
  p = fadd p 0.2
  p = fmul p z
  p = fadd p 0.3333333333333333
  p = fmul p z
  p = fadd p 1.0
  p = fmul p s
  p = fmul p 2.0
  ef = itof e
  t = fmul ef 0.00000000019082149292705877
  p = fadd p t
  t = fmul ef 0.6931471803691238
  p = fadd p t
  ret p
endfn

fn tn_tanh64 x:i64 -> i64
  c = flt 20.0 x
  if ne c 0
    r = 1.0
    ret r
  end
  c = flt x -20.0
  if ne c 0
    r = -1.0
    ret r
  end
  a = and x 0x7FFFFFFFFFFFFFFF
  c = flt a 0.0001
  if ne c 0
    t = fmul x x
    t = fmul t x
    t = fdiv t 3.0
    r = fsub x t
    ret r
  end
  e = fadd x x
  e = call tn_exp64 e
  a = fsub e 1.0
  e = fadd e 1.0
  r = fdiv a e
  ret r
endfn

; the error function, by its series up to 4 and as 1 beyond (it is within 0.00000002 of 1 there)
fn tn_erf64 x:i64 -> i64
  a = and x 0x7FFFFFFFFFFFFFFF
  c = flt 4.0 a
  if ne c 0
    r = 1.0
    c = flt x 0.0
    if ne c 0
      r = -1.0
    end
    ret r
  end
  z = fmul x x
  t = x
  s = x
  for n 1 90
    nf = itof n
    t = fmul t z
    t = fdiv t nf
    t = fsub 0.0 t
    d = add n n
    d = add d 1
    d = itof d
    u = fdiv t d
    s = fadd s u
  end
  s = fmul s 1.1283791670955126
  ret s
endfn

; the sine of x + q quarter turns: q = 0 gives the sine and q = 1 the cosine. For x up to about a million.
fn tn_sin64 x:i64 q:i64 -> i64
  t = fmul x 0.6366197723675814
  c = flt t 0.0
  if ne c 0
    t = fsub t 0.5
  else
    t = fadd t 0.5
  end
  k = ftoi t
  t = itof k
  u = fmul t 1.5707963267341256
  r = fsub x u
  u = fmul t 0.00000000006077100506506192
  r = fsub r u
  z = fmul r r
  k = add k q
  q = and k 1
  p = 0
  if eq q 0
    p = 0.0000000000000028114572543455206
    p = fmul p z
    p = fadd p -0.0000000000007647163731819816
    p = fmul p z
    p = fadd p 0.00000000016059043836821613
    p = fmul p z
    p = fadd p -0.00000002505210838544172
    p = fmul p z
    p = fadd p 0.0000027557319223985893
    p = fmul p z
    p = fadd p -0.0001984126984126984
    p = fmul p z
    p = fadd p 0.008333333333333333
    p = fmul p z
    p = fadd p -0.16666666666666666
    p = fmul p z
    p = fadd p 1.0
    p = fmul p r
  else
    p = 0.00000000000004779477332387385
    p = fmul p z
    p = fadd p -0.000000000011470745597729725
    p = fmul p z
    p = fadd p 0.00000000208767569878681
    p = fmul p z
    p = fadd p -0.0000002755731922398589
    p = fmul p z
    p = fadd p 0.0000248015873015873
    p = fmul p z
    p = fadd p -0.001388888888888889
    p = fmul p z
    p = fadd p 0.041666666666666664
    p = fmul p z
    p = fadd p -0.5
    p = fmul p z
    p = fadd p 1.0
  end
  k = and k 2
  if ne k 0
    p = fsub 0.0 p
  end
  ret p
endfn

; one element of relu, tanh, sigmoid, exp or log; x and the result are f32
fn tn_un1 op:i64 x:i64 -> i64
  if eq op TN_RELU
    if uge x 0x80000000
      x = 0
    end
    ret x
  end
  d = f32tof x
  if eq op TN_TANH
    d = call tn_tanh64 d
  end
  if eq op TN_SIGMOID
    d = fsub 0.0 d
    d = call tn_exp64 d
    d = fadd d 1.0
    d = fdiv 1.0 d
  end
  if eq op TN_EXP
    d = call tn_exp64 d
  end
  if eq op TN_LOG
    d = call tn_log64 d
  end
  if eq op TN_SILU
    e = fsub 0.0 d
    e = call tn_exp64 e
    e = fadd e 1.0
    d = fdiv d e
  end
  if eq op TN_GELU
    e = fmul d 0.7071067811865476
    e = call tn_erf64 e
    e = fadd e 1.0
    e = fmul e 0.5
    d = fmul d e
  end
  r = ftof32 d
  ret r
endfn

; ----- the arena -----

fn tn_init m:buf maxn:i64
  w = len m
  w = shr w 2
  d = shl maxn 4
  d = add d 16
  assert ult d w
  for i 0 16
    st32 m i 0
  end
  st32 m 0 TN_MAGIC
  st32 m 2 d
  st32 m 3 maxn
  st32 m 5 d
  st32 m 6 w
  st32 m 7 0x9E3779B9
endfn

; n zeroed words; traps when the arena is full
fn tn_alloc m:buf n:i64 -> i64
  top = ld32 m 2
  e = add top n
  w = ld32 m 6
  assert ule e w
  for i top e
    st32 m i 0
  end
  st32 m 2 e
  ret top
endfn

fn tn_nb m:buf t:i64 -> i64
  n = ld32 m 1
  assert ult t n
  b = shl t 4
  b = add b 16
  ret b
endfn

fn tn_f m:buf t:i64 f:i64 -> i64
  b = call tn_nb m t
  b = add b f
  v = ld32 m b
  ret v
endfn

fn tn_put m:buf t:i64 f:i64 v:i64
  b = call tn_nb m t
  b = add b f
  st32 m b v
endfn

fn tn_node m:buf op:i64 size:i64 req:i64 -> i64
  n = ld32 m 1
  mx = ld32 m 3
  assert ult n mx
  assert ugt size 0
  d = call tn_alloc m size
  g = 0
  if ne req 0
    g = call tn_alloc m size
    req = 1
  end
  b = shl n 4
  b = add b 16
  for i 0 16
    k = add b i
    st32 m k 0
  end
  st32 m b op
  k = add b 1
  st32 m k size
  k = add b 6
  st32 m k d
  k = add b 7
  st32 m k g
  k = add b 8
  st32 m k TN_NONE
  k = add b 9
  st32 m k TN_NONE
  k = add b 11
  st32 m k req
  k = add n 1
  st32 m 1 k
  ret n
endfn

fn tn_shape m:buf t:i64 d0:i64 d1:i64
  call tn_put m t 2 d0
  call tn_put m t 3 d1
endfn

fn tn_same_shape m:buf t:i64 a:i64
  for i 2 6
    d = call tn_f m a i
    call tn_put m t i d
  end
endfn

; a new tensor of zeros with up to four dimensions; give 0 for the ones not wanted: tn_new m 3 4 0 0
fn tn_new m:buf d0:i64 d1:i64 d2:i64 d3:i64 -> i64
  assert ugt d0 0
  s = d0
  if ne d1 0
    s = mul s d1
  end
  if ne d2 0
    assert ne d1 0
    s = mul s d2
  end
  if ne d3 0
    assert ne d2 0
    s = mul s d3
  end
  t = call tn_node m 0 s 0
  call tn_shape m t d0 d1
  call tn_put m t 4 d2
  call tn_put m t 5 d3
  ret t
endfn

; like requires_grad_(): this tensor is a weight to be learned
fn tn_param m:buf t:i64
  op = call tn_f m t 0
  assert eq op 0
  g = call tn_f m t 7
  if eq g 0
    s = call tn_f m t 1
    g = call tn_alloc m s
    call tn_put m t 7 g
    call tn_put m t 11 1
    s = shl s 1
    g = call tn_alloc m s
    call tn_put m t 10 g
  end
endfn

fn tn_size m:buf t:i64 -> i64
  s = call tn_f m t 1
  ret s
endfn

fn tn_dim m:buf t:i64 k:i64 -> i64
  assert ult k 4
  k = add k 2
  d = call tn_f m t k
  ret d
endfn

fn tn_ndim m:buf t:i64 -> i64
  n = 0
  for i 2 6
    d = call tn_f m t i
    if ne d 0
      n = add n 1
    end
  end
  ret n
endfn

fn tn_get m:buf t:i64 i:i64 -> i64
  s = call tn_f m t 1
  assert ult i s
  d = call tn_f m t 6
  d = add d i
  v = ld32 m d
  ret v
endfn

fn tn_set m:buf t:i64 i:i64 v:i64
  s = call tn_f m t 1
  assert ult i s
  d = call tn_f m t 6
  d = add d i
  st32 m d v
endfn

; one element of the gradient; traps if the tensor has none
fn tn_grad m:buf t:i64 i:i64 -> i64
  s = call tn_f m t 1
  assert ult i s
  d = call tn_f m t 7
  assert ne d 0
  d = add d i
  v = ld32 m d
  ret v
endfn

; where a tensor's numbers and gradient start, in words from the start of the arena, to fill or read many at once
fn tn_data m:buf t:i64 -> i64
  d = call tn_f m t 6
  ret d
endfn

fn tn_gradat m:buf t:i64 -> i64
  d = call tn_f m t 7
  ret d
endfn

; everything made after tn_mark is thrown away by tn_reset: mark after the weights, reset after each step
fn tn_mark m:buf
  n = ld32 m 1
  st32 m 4 n
  n = ld32 m 2
  st32 m 5 n
endfn

fn tn_reset m:buf
  n = ld32 m 4
  st32 m 1 n
  n = ld32 m 5
  st32 m 2 n
endfn

; fill with evenly spread random numbers from lo to hi (both f32)
fn tn_uniform m:buf t:i64 lo:i64 hi:i64
  s = call tn_f m t 1
  d = call tn_f m t 6
  r = ld32 m 7
  w = f32sub hi lo
  e = add d s
  for i d e
    x = shl r 13
    r = xor r x
    r = and r 0xFFFFFFFF
    x = shr r 17
    r = xor r x
    x = shl r 5
    r = xor r x
    r = and r 0xFFFFFFFF
    u = shr r 8
    u = itof u
    u = fmul u 0.00000005960464477539063
    u = ftof32 u
    u = f32mul u w
    u = f32add u lo
    st32 m i u
  end
  st32 m 7 r
endfn

; ----- whole runs of numbers at once, with the processor's vector instructions -----
; d, a and b are words in the arena and n a count of numbers.

; d[i] = d[i] + x * a[i]
fn tn_axpy m:buf d:i64 a:i64 n:i64 x:i64
  d = shl d 2
  a = shl a 2
  n = shl n 2
  db = slice m d n
  ab = slice m a n
  vf32axpy db ab x
endfn

; the sum of a[i] * b[i]; header word 15 takes the result on its way out
fn tn_dotb m:buf ab:buf b:i64 -> i64
  n = len ab
  b = shl b 2
  bb = slice m b n
  rb = slice m 60 4
  vf32dot rb ab bb
  r = ld32 m 15
  ret r
endfn

fn tn_dot m:buf a:i64 b:i64 n:i64 -> i64
  a = shl a 2
  n = shl n 2
  ab = slice m a n
  r = call tn_dotb m ab b
  ret r
endfn

; ----- operations -----

; d[i] = d[i] op b[i] for add, subtract and multiply, a whole run at once
fn tn_vop m:buf op:i64 d:i64 b:i64 n:i64
  d = shl d 2
  b = shl b 2
  n = shl n 2
  db = slice m d n
  bb = slice m b n
  if eq op TN_ADD
    vf32add db db bb
  end
  if eq op TN_SUB
    vf32sub db db bb
  end
  if eq op TN_MUL
    vf32mul db db bb
  end
endfn

fn tn_vcopy m:buf d:i64 a:i64 n:i64
  d = shl d 2
  a = shl a 2
  n = shl n 2
  db = slice m d n
  ab = slice m a n
  vcopy db ab
endfn

; b may have a's shape, or the shape of a's last dimensions (a row added to every row), or one element
fn tn_bin m:buf op:i64 a:i64 b:i64 -> i64
  sa = call tn_f m a 1
  sb = call tn_f m b 1
  if ne sb 1
    na = call tn_ndim m a
    nb = call tn_ndim m b
    assert ule nb na
    na = sub na nb
    for k 0 nb
      i = add na k
      da = call tn_dim m a i
      db = call tn_dim m b k
      assert eq da db
    end
  end
  req = call tn_f m a 11
  r2 = call tn_f m b 11
  req = or req r2
  t = call tn_node m op sa req
  call tn_same_shape m t a
  call tn_put m t 8 a
  call tn_put m t 9 b
  pa = call tn_f m a 6
  pb = call tn_f m b 6
  po = call tn_f m t 6
  if eq sa sb
    call tn_vcopy m po pa sa
    call tn_vop m op po pb sa
    ret t
  end
  j = 0
  for i 0 sa
    k = add pa i
    x = ld32 m k
    k = add pb j
    y = ld32 m k
    if eq op TN_ADD
      x = f32add x y
    else
      if eq op TN_SUB
        x = f32sub x y
      else
        x = f32mul x y
      end
    end
    k = add po i
    st32 m k x
    j = add j 1
    if uge j sb
      j = 0
    end
  end
  ret t
endfn

fn tn_add m:buf a:i64 b:i64 -> i64
  t = call tn_bin m TN_ADD a b
  ret t
endfn

fn tn_sub m:buf a:i64 b:i64 -> i64
  t = call tn_bin m TN_SUB a b
  ret t
endfn

fn tn_mul m:buf a:i64 b:i64 -> i64
  t = call tn_bin m TN_MUL a b
  ret t
endfn

fn tn_bin_back m:buf t:i64
  op = call tn_f m t 0
  a = call tn_f m t 8
  b = call tn_f m t 9
  sa = call tn_f m a 1
  sb = call tn_f m b 1
  g = call tn_f m t 7
  pa = call tn_f m a 6
  pb = call tn_f m b 6
  ga = call tn_f m a 7
  gb = call tn_f m b 7
  j = 0
  for i 0 sa
    k = add g i
    gv = ld32 m k
    if ne ga 0
      u = gv
      if eq op TN_MUL
        k = add pb j
        y = ld32 m k
        u = f32mul gv y
      end
      k = add ga i
      v = ld32 m k
      v = f32add v u
      st32 m k v
    end
    if ne gb 0
      u = gv
      if eq op TN_MUL
        k = add pa i
        x = ld32 m k
        u = f32mul gv x
      end
      k = add gb j
      v = ld32 m k
      if eq op TN_SUB
        v = f32sub v u
      else
        v = f32add v u
      end
      st32 m k v
    end
    j = add j 1
    if uge j sb
      j = 0
    end
  end
endfn

fn tn_un m:buf op:i64 a:i64 -> i64
  s = call tn_f m a 1
  req = call tn_f m a 11
  t = call tn_node m op s req
  call tn_same_shape m t a
  call tn_put m t 8 a
  pa = call tn_f m a 6
  po = call tn_f m t 6
  for i 0 s
    k = add pa i
    x = ld32 m k
    x = call tn_un1 op x
    k = add po i
    st32 m k x
  end
  ret t
endfn

fn tn_relu m:buf a:i64 -> i64
  t = call tn_un m TN_RELU a
  ret t
endfn

fn tn_tanh m:buf a:i64 -> i64
  t = call tn_un m TN_TANH a
  ret t
endfn

fn tn_sigmoid m:buf a:i64 -> i64
  t = call tn_un m TN_SIGMOID a
  ret t
endfn

fn tn_exp m:buf a:i64 -> i64
  t = call tn_un m TN_EXP a
  ret t
endfn

fn tn_log m:buf a:i64 -> i64
  t = call tn_un m TN_LOG a
  ret t
endfn

; as torch.nn.functional.silu: x times its sigmoid
fn tn_silu m:buf a:i64 -> i64
  t = call tn_un m TN_SILU a
  ret t
endfn

; as torch.nn.functional.gelu
fn tn_gelu m:buf a:i64 -> i64
  t = call tn_un m TN_GELU a
  ret t
endfn

fn tn_un_back m:buf t:i64
  op = call tn_f m t 0
  a = call tn_f m t 8
  ga = call tn_f m a 7
  if ne ga 0
    s = call tn_f m t 1
    g = call tn_f m t 7
    pa = call tn_f m a 6
    po = call tn_f m t 6
    for i 0 s
      k = add g i
      gv = ld32 m k
      k = add po i
      o = ld32 m k
      if eq op TN_RELU
        if eq o 0
          gv = 0
        end
      end
      if eq op TN_TANH
        u = f32mul o o
        u = f32sub 1.0f32 u
        gv = f32mul gv u
      end
      if eq op TN_SIGMOID
        u = f32sub 1.0f32 o
        u = f32mul u o
        gv = f32mul gv u
      end
      if eq op TN_EXP
        gv = f32mul gv o
      end
      if eq op TN_LOG
        k = add pa i
        x = ld32 m k
        gv = f32div gv x
      end
      if eq op TN_SILU
        k = add pa i
        x = ld32 m k
        x = f32tof x
        u = fsub 0.0 x
        u = call tn_exp64 u
        u = fadd u 1.0
        u = fdiv 1.0 u
        e = fsub 1.0 u
        e = fmul e x
        e = fadd e 1.0
        u = fmul u e
        gv = f32tof gv
        gv = fmul gv u
        gv = ftof32 gv
      end
      if eq op TN_GELU
        k = add pa i
        x = ld32 m k
        x = f32tof x
        u = fmul x 0.7071067811865476
        u = call tn_erf64 u
        u = fadd u 1.0
        u = fmul u 0.5
        e = fmul x x
        e = fmul e -0.5
        e = call tn_exp64 e
        e = fmul e 0.3989422804014327
        e = fmul e x
        u = fadd u e
        gv = f32tof gv
        gv = fmul gv u
        gv = ftof32 gv
      end
      k = add ga i
      v = ld32 m k
      v = f32add v gv
      st32 m k v
    end
  end
endfn

; the sum (op TN_SUM) or the mean (op TN_MEAN) of every element, as a tensor of one element
fn tn_red m:buf op:i64 a:i64 -> i64
  s = call tn_f m a 1
  req = call tn_f m a 11
  t = call tn_node m op 1 req
  call tn_shape m t 1 0
  call tn_put m t 8 a
  pa = call tn_f m a 6
  acc = 0.0
  e = add pa s
  for i pa e
    x = ld32 m i
    x = f32tof x
    acc = fadd acc x
  end
  if eq op TN_MEAN
    n = itof s
    acc = fdiv acc n
  end
  acc = ftof32 acc
  po = call tn_f m t 6
  st32 m po acc
  ret t
endfn

fn tn_sum m:buf a:i64 -> i64
  t = call tn_red m TN_SUM a
  ret t
endfn

fn tn_mean m:buf a:i64 -> i64
  t = call tn_red m TN_MEAN a
  ret t
endfn

fn tn_red_back m:buf t:i64
  op = call tn_f m t 0
  a = call tn_f m t 8
  ga = call tn_f m a 7
  if ne ga 0
    s = call tn_f m a 1
    g = call tn_f m t 7
    gv = ld32 m g
    if eq op TN_MEAN
      n = itof s
      n = ftof32 n
      gv = f32div gv n
    end
    e = add ga s
    for i ga e
      v = ld32 m i
      v = f32add v gv
      st32 m i v
    end
  end
endfn

; how many r x k blocks a holds: 1 for two dimensions, the product of the dimensions before them for more
fn tn_blocks m:buf a:i64 -> i64
  n = call tn_ndim m a
  assert uge n 2
  n = sub n 2
  p = 1
  for i 0 n
    d = call tn_dim m a i
    p = mul p d
  end
  ret p
endfn

; dimension k counted from the end: 1 is the last
fn tn_dimr m:buf a:i64 k:i64 -> i64
  n = call tn_ndim m a
  assert ule k n
  n = sub n k
  d = call tn_dim m a n
  ret d
endfn

; block number bn of t = a @ b
fn tn_mm m:buf t:i64 bn:i64
  a = call tn_f m t 8
  b = call tn_f m t 9
  r = call tn_dimr m a 2
  kk = call tn_dimr m a 1
  c = call tn_dimr m b 1
  pa = call tn_f m a 6
  pb = call tn_f m b 6
  po = call tn_f m t 6
  x = mul r kk
  x = mul x bn
  pa = add pa x
  x = mul r c
  x = mul x bn
  po = add po x
  x = call tn_ndim m b
  if ne x 2
    x = mul kk c
    x = mul x bn
    pb = add pb x
  end
  for i 0 r
    orow = mul i c
    orow = add orow po
    for q 0 kk
      x = ld32 m pa
      pa = add pa 1
      bi = mul q c
      bi = add bi pb
      call tn_axpy m orow bi c x
    end
  end
endfn

; (r x k) times (k x c) gives (r x c). With more dimensions the ones before the last two count blocks: a and b have the
; same ones and block goes with block, or b has two dimensions and every block of a is multiplied by it.
fn tn_matmul m:buf a:i64 b:i64 -> i64
  bl = call tn_blocks m a
  n = call tn_ndim m b
  if ne n 2
    k = call tn_ndim m a
    assert eq n k
    n = sub n 2
    for i 0 n
      d = call tn_dim m a i
      k = call tn_dim m b i
      assert eq d k
    end
  end
  k = call tn_dimr m a 1
  n = call tn_dimr m b 2
  assert eq k n
  r = call tn_dimr m a 2
  c = call tn_dimr m b 1
  req = call tn_f m a 11
  n = call tn_f m b 11
  req = or req n
  n = mul r c
  n = mul n bl
  t = call tn_node m TN_MATMUL n req
  call tn_same_shape m t a
  n = call tn_ndim m a
  n = add n 1
  call tn_put m t n c
  call tn_put m t 8 a
  call tn_put m t 9 b
  for i 0 bl
    call tn_mm m t i
  end
  ret t
endfn

fn tn_mm_back m:buf t:i64 bn:i64
  a = call tn_f m t 8
  b = call tn_f m t 9
  r = call tn_dimr m a 2
  kk = call tn_dimr m a 1
  c = call tn_dimr m b 1
  g = call tn_f m t 7
  pa = call tn_f m a 6
  pb = call tn_f m b 6
  ga = call tn_f m a 7
  gb = call tn_f m b 7
  x = mul r c
  x = mul x bn
  g = add g x
  x = mul r kk
  x = mul x bn
  pa = add pa x
  if ne ga 0
    ga = add ga x
  end
  x = call tn_ndim m b
  if ne x 2
    x = mul kk c
    x = mul x bn
    pb = add pb x
    if ne gb 0
      gb = add gb x
    end
  end
  for i 0 r
    grow = mul i c
    grow = add grow g
    for q 0 kk
      a = mul i kk
      a = add a q
      b = mul q c
      if ne ga 0
        bi = add b pb
        x = call tn_dot m grow bi c
        o2 = add ga a
        v = ld32 m o2
        v = f32add v x
        st32 m o2 v
      end
      if ne gb 0
        o2 = add pa a
        x = ld32 m o2
        bi = add b gb
        call tn_axpy m bi grow c x
      end
    end
  end
endfn

fn tn_matmul_back m:buf t:i64
  a = call tn_f m t 8
  bl = call tn_blocks m a
  for i 0 bl
    call tn_mm_back m t i
  end
endfn

; the same numbers in another shape, as a.view(d0, d1, d2, -1): up to three dimensions, 0 for the ones not wanted,
; and the last one is worked out. tn_view m a 0 0 0 gives one long row.
fn tn_view m:buf a:i64 d0:i64 d1:i64 d2:i64 -> i64
  s = call tn_f m a 1
  p = 1
  n = 0
  if ne d0 0
    p = d0
    n = 1
  end
  if ne d1 0
    assert eq n 1
    p = mul p d1
    n = 2
  end
  if ne d2 0
    assert eq n 2
    p = mul p d2
    n = 3
  end
  assert ule p s
  d = urem s p
  assert eq d 0
  d = udiv s p
  req = call tn_f m a 11
  t = call tn_node m TN_VIEW s req
  call tn_shape m t d0 d1
  call tn_put m t 4 d2
  n = add n 2
  call tn_put m t n d
  call tn_put m t 8 a
  pa = call tn_f m a 6
  po = call tn_f m t 6
  call tn_vcopy m po pa s
  ret t
endfn

fn tn_view_back m:buf t:i64
  a = call tn_f m t 8
  ga = call tn_f m a 7
  if ne ga 0
    g = call tn_f m t 7
    s = call tn_f m t 1
    call tn_vop m TN_ADD ga g s
  end
endfn

; the product of the dimensions i to j - 1
fn tn_span m:buf a:i64 i:i64 j:i64 -> i64
  p = 1
  while ult i j
    d = call tn_dim m a i
    if ne d 0
      p = mul p d
    end
    i = add i 1
  end
  ret p
endfn

; moves the numbers of a swap: from a to t, or with back = 1 the gradient of t onto that of a
fn tn_swap_run m:buf t:i64 back:i64
  a = call tn_f m t 8
  k = call tn_f m t 10
  i = shr k 2
  j = and k 3
  no = call tn_span m a 0 i
  di = call tn_dim m a i
  k = add i 1
  md = call tn_span m a k j
  dj = call tn_dim m a j
  k = add j 1
  in = call tn_span m a k 4
  f = add 6 back
  a = call tn_f m a f
  t = call tn_f m t f
  for o 0 no
    for x 0 di
      for z 0 md
        for y 0 dj
          q = mul o dj
          q = add q y
          q = mul q md
          q = add q z
          q = mul q di
          q = add q x
          q = mul q in
          q = add q t
          if eq back 0
            call tn_vcopy m q a in
          else
            call tn_vop m TN_ADD a q in
          end
          a = add a in
        end
      end
    end
  end
endfn

; two dimensions changed over, as a.transpose(i, j) with i below j
fn tn_swap m:buf a:i64 i:i64 j:i64 -> i64
  n = call tn_ndim m a
  assert ult i j
  assert ult j n
  s = call tn_f m a 1
  req = call tn_f m a 11
  t = call tn_node m TN_SWAP s req
  call tn_same_shape m t a
  di = call tn_dim m a i
  dj = call tn_dim m a j
  k = add i 2
  call tn_put m t k dj
  k = add j 2
  call tn_put m t k di
  k = shl i 2
  k = or k j
  call tn_put m t 10 k
  call tn_put m t 8 a
  call tn_swap_run m t 0
  ret t
endfn

fn tn_swap_back m:buf t:i64
  a = call tn_f m t 8
  ga = call tn_f m a 7
  if ne ga 0
    call tn_swap_run m t 1
  end
endfn

; rows and columns swapped
fn tn_t m:buf a:i64 -> i64
  n = call tn_ndim m a
  assert eq n 2
  r = call tn_f m a 2
  c = call tn_f m a 3
  req = call tn_f m a 11
  s = mul r c
  t = call tn_node m TN_T s req
  call tn_shape m t c r
  call tn_put m t 8 a
  pa = call tn_f m a 6
  po = call tn_f m t 6
  for i 0 r
    for j 0 c
      x = ld32 m pa
      pa = add pa 1
      o = mul j r
      o = add o i
      o = add o po
      st32 m o x
    end
  end
  ret t
endfn

fn tn_t_back m:buf t:i64
  a = call tn_f m t 8
  ga = call tn_f m a 7
  if ne ga 0
    r = call tn_f m a 2
    c = call tn_f m a 3
    g = call tn_f m t 7
    for i 0 r
      for j 0 c
        o = mul j r
        o = add o i
        o = add o g
        gv = ld32 m o
        v = ld32 m ga
        v = f32add v gv
        st32 m ga v
        ga = add ga 1
      end
    end
  end
endfn

; log of the sum of exp over c numbers starting at word p, in f64
fn tn_lse m:buf p:i64 c:i64 -> i64
  mx = ld32 m p
  mx = f32tof mx
  e = add p c
  for i p e
    x = ld32 m i
    x = f32tof x
    q = flt mx x
    if ne q 0
      mx = x
    end
  end
  s = 0.0
  for i p e
    x = ld32 m i
    x = f32tof x
    x = fsub x mx
    x = call tn_exp64 x
    s = fadd s x
  end
  s = call tn_log64 s
  s = fadd s mx
  ret s
endfn

; cross entropy, as torch.nn.functional.cross_entropy: a is (rows x classes) of scores, b holds one class
; number per row, stored as plain integers with tn_set. The result is the mean over the rows.
fn tn_xent m:buf a:i64 b:i64 -> i64
  n = call tn_ndim m a
  assert eq n 2
  r = call tn_f m a 2
  c = call tn_f m a 3
  sb = call tn_f m b 1
  assert eq sb r
  req = call tn_f m a 11
  t = call tn_node m TN_XENT 1 req
  call tn_shape m t 1 0
  call tn_put m t 8 a
  call tn_put m t 9 b
  pa = call tn_f m a 6
  pb = call tn_f m b 6
  acc = 0.0
  for i 0 r
    p = mul i c
    p = add p pa
    l = call tn_lse m p c
    k = add pb i
    k = ld32 m k
    assert ult k c
    k = add k p
    x = ld32 m k
    x = f32tof x
    l = fsub l x
    acc = fadd acc l
  end
  n = itof r
  acc = fdiv acc n
  acc = ftof32 acc
  po = call tn_f m t 6
  st32 m po acc
  ret t
endfn

fn tn_xent_back m:buf t:i64
  a = call tn_f m t 8
  b = call tn_f m t 9
  ga = call tn_f m a 7
  if ne ga 0
    r = call tn_f m a 2
    c = call tn_f m a 3
    pa = call tn_f m a 6
    pb = call tn_f m b 6
    g = call tn_f m t 7
    gv = ld32 m g
    gv = f32tof gv
    n = itof r
    gv = fdiv gv n
    for i 0 r
      p = mul i c
      p = add p pa
      l = call tn_lse m p c
      k = add pb i
      tg = ld32 m k
      for j 0 c
        k = add p j
        x = ld32 m k
        x = f32tof x
        x = fsub x l
        x = call tn_exp64 x
        if eq j tg
          x = fsub x 1.0
        end
        x = fmul x gv
        x = ftof32 x
        v = ld32 m ga
        v = f32add v x
        st32 m ga v
        ga = add ga 1
      end
    end
  end
endfn

; softmax over the last dimension, as torch.softmax(a, dim=-1)
fn tn_softmax m:buf a:i64 -> i64
  s = call tn_f m a 1
  n = call tn_ndim m a
  n = sub n 1
  c = call tn_dim m a n
  req = call tn_f m a 11
  t = call tn_node m TN_SOFTMAX s req
  call tn_same_shape m t a
  call tn_put m t 8 a
  pa = call tn_f m a 6
  po = call tn_f m t 6
  i = 0
  while ult i s
    p = add pa i
    l = call tn_lse m p c
    for j 0 c
      k = add p j
      x = ld32 m k
      x = f32tof x
      x = fsub x l
      x = call tn_exp64 x
      x = ftof32 x
      k = add po i
      k = add k j
      st32 m k x
    end
    i = add i c
  end
  ret t
endfn

fn tn_softmax_back m:buf t:i64
  a = call tn_f m t 8
  ga = call tn_f m a 7
  if ne ga 0
    s = call tn_f m t 1
    n = call tn_ndim m t
    n = sub n 1
    c = call tn_dim m t n
    g = call tn_f m t 7
    po = call tn_f m t 6
    i = 0
    while ult i s
      d = 0.0
      for j 0 c
        k = add i j
        q = add g k
        gv = ld32 m q
        gv = f32tof gv
        q = add po k
        o = ld32 m q
        o = f32tof o
        gv = fmul gv o
        d = fadd d gv
      end
      for j 0 c
        k = add i j
        q = add g k
        gv = ld32 m q
        gv = f32tof gv
        gv = fsub gv d
        q = add po k
        o = ld32 m q
        o = f32tof o
        gv = fmul gv o
        gv = ftof32 gv
        q = add ga k
        v = ld32 m q
        v = f32add v gv
        st32 m q v
      end
      i = add i c
    end
  end
endfn

; rows of the table w picked by number, as torch.nn.functional.embedding(idx, w): w is (words x width),
; idx holds row numbers as plain integers, and the result is (numbers in idx x width)
fn tn_embed m:buf w:i64 idx:i64 -> i64
  n = call tn_ndim m w
  assert eq n 2
  rows = call tn_f m w 2
  d = call tn_f m w 3
  n = call tn_f m idx 1
  req = call tn_f m w 11
  s = mul n d
  t = call tn_node m TN_EMBED s req
  call tn_shape m t n d
  call tn_put m t 8 w
  call tn_put m t 9 idx
  pw = call tn_f m w 6
  pi = call tn_f m idx 6
  po = call tn_f m t 6
  for i 0 n
    k = add pi i
    r = ld32 m k
    assert ult r rows
    r = mul r d
    r = add r pw
    for j 0 d
      k = add r j
      x = ld32 m k
      st32 m po x
      po = add po 1
    end
  end
  ret t
endfn

fn tn_embed_back m:buf t:i64
  w = call tn_f m t 8
  idx = call tn_f m t 9
  gw = call tn_f m w 7
  if ne gw 0
    d = call tn_f m w 3
    n = call tn_f m idx 1
    pi = call tn_f m idx 6
    g = call tn_f m t 7
    for i 0 n
      k = add pi i
      r = ld32 m k
      r = mul r d
      r = add r gw
      for j 0 d
        gv = ld32 m g
        g = add g 1
        k = add r j
        v = ld32 m k
        v = f32add v gv
        st32 m k v
      end
    end
  end
endfn

; each run of the last dimension brought to mean 0 and spread 1, as torch.nn.functional.layer_norm(a, (c,))
; with eps 0.00001. Multiply by a weight and add a bias with tn_mul and tn_add. One over each run's spread is kept
; after the result's numbers, for the way back.
fn tn_nrm m:buf op:i64 a:i64 eps:i64 -> i64
  s = call tn_f m a 1
  n = call tn_ndim m a
  n = sub n 1
  c = call tn_dim m a n
  req = call tn_f m a 11
  t = call tn_node m op s req
  call tn_same_shape m t a
  call tn_put m t 8 a
  n = udiv s c
  k = call tn_alloc m n
  call tn_put m t 10 k
  pa = call tn_f m a 6
  po = call tn_f m t 6
  cf = itof c
  i = 0
  while ult i s
    mu = 0.0
    for j 0 c
      q = add pa i
      q = add q j
      x = ld32 m q
      x = f32tof x
      mu = fadd mu x
    end
    mu = fdiv mu cf
    if eq op TN_RMS
      mu = 0.0
    end
    va = 0.0
    for j 0 c
      q = add pa i
      q = add q j
      x = ld32 m q
      x = f32tof x
      x = fsub x mu
      x = fmul x x
      va = fadd va x
    end
    va = fdiv va cf
    va = fadd va eps
    va = fsqrt va
    va = fdiv 1.0 va
    x = ftof32 va
    st32 m k x
    k = add k 1
    for j 0 c
      q = add pa i
      q = add q j
      x = ld32 m q
      x = f32tof x
      x = fsub x mu
      x = fmul x va
      x = ftof32 x
      q = add po i
      q = add q j
      st32 m q x
    end
    i = add i c
  end
  ret t
endfn

fn tn_norm m:buf a:i64 -> i64
  t = call tn_nrm m TN_NORM a 0.00001
  ret t
endfn

; each run of the last dimension divided by the root of its mean square, as torch.nn.functional.rms_norm(a, (c,), eps=eps);
; eps is f64
fn tn_rms m:buf a:i64 eps:i64 -> i64
  t = call tn_nrm m TN_RMS a eps
  ret t
endfn

fn tn_norm_back m:buf t:i64
  op = call tn_f m t 0
  a = call tn_f m t 8
  ga = call tn_f m a 7
  if ne ga 0
    s = call tn_f m t 1
    n = call tn_ndim m t
    n = sub n 1
    c = call tn_dim m t n
    g = call tn_f m t 7
    po = call tn_f m t 6
    k = call tn_f m t 10
    cf = itof c
    i = 0
    while ult i s
      mg = 0.0
      my = 0.0
      for j 0 c
        q = add i j
        q = add q g
        gv = ld32 m q
        gv = f32tof gv
        mg = fadd mg gv
        q = add i j
        q = add q po
        y = ld32 m q
        y = f32tof y
        y = fmul y gv
        my = fadd my y
      end
      mg = fdiv mg cf
      if eq op TN_RMS
        mg = 0.0
      end
      my = fdiv my cf
      r = ld32 m k
      r = f32tof r
      k = add k 1
      for j 0 c
        q = add i j
        q = add q g
        gv = ld32 m q
        gv = f32tof gv
        gv = fsub gv mg
        q = add i j
        q = add q po
        y = ld32 m q
        y = f32tof y
        y = fmul y my
        gv = fsub gv y
        gv = fmul gv r
        gv = ftof32 gv
        q = add i j
        q = add q ga
        v = ld32 m q
        v = f32add v gv
        st32 m q v
      end
      i = add i c
    end
  end
endfn

; n columns of a starting at column c0, as a[:, c0:c0+n]
fn tn_cols m:buf a:i64 c0:i64 n:i64 -> i64
  k = call tn_ndim m a
  assert eq k 2
  r = call tn_f m a 2
  c = call tn_f m a 3
  assert ugt n 0
  k = add c0 n
  assert ule k c
  req = call tn_f m a 11
  k = mul r n
  t = call tn_node m TN_COLS k req
  call tn_shape m t r n
  call tn_put m t 8 a
  call tn_put m t 10 c0
  pa = call tn_f m a 6
  po = call tn_f m t 6
  for i 0 r
    q = mul i c
    q = add q c0
    q = add q pa
    for j 0 n
      x = ld32 m q
      q = add q 1
      st32 m po x
      po = add po 1
    end
  end
  ret t
endfn

fn tn_cols_back m:buf t:i64
  a = call tn_f m t 8
  ga = call tn_f m a 7
  if ne ga 0
    r = call tn_f m t 2
    n = call tn_f m t 3
    c = call tn_f m a 3
    c0 = call tn_f m t 10
    g = call tn_f m t 7
    for i 0 r
      q = mul i c
      q = add q c0
      q = add q ga
      for j 0 n
        gv = ld32 m g
        g = add g 1
        v = ld32 m q
        v = f32add v gv
        st32 m q v
        q = add q 1
      end
    end
  end
endfn

; a and b side by side, as torch.cat((a, b), dim=1)
fn tn_catc m:buf a:i64 b:i64 -> i64
  k = call tn_ndim m a
  assert eq k 2
  k = call tn_ndim m b
  assert eq k 2
  r = call tn_f m a 2
  k = call tn_f m b 2
  assert eq r k
  ca = call tn_f m a 3
  cb = call tn_f m b 3
  req = call tn_f m a 11
  k = call tn_f m b 11
  req = or req k
  c = add ca cb
  k = mul r c
  t = call tn_node m TN_CATC k req
  call tn_shape m t r c
  call tn_put m t 8 a
  call tn_put m t 9 b
  pa = call tn_f m a 6
  pb = call tn_f m b 6
  po = call tn_f m t 6
  for i 0 r
    for j 0 ca
      x = ld32 m pa
      pa = add pa 1
      st32 m po x
      po = add po 1
    end
    for j 0 cb
      x = ld32 m pb
      pb = add pb 1
      st32 m po x
      po = add po 1
    end
  end
  ret t
endfn

fn tn_catc_back m:buf t:i64
  a = call tn_f m t 8
  b = call tn_f m t 9
  r = call tn_f m a 2
  ca = call tn_f m a 3
  cb = call tn_f m b 3
  ga = call tn_f m a 7
  gb = call tn_f m b 7
  g = call tn_f m t 7
  for i 0 r
    for j 0 ca
      if ne ga 0
        gv = ld32 m g
        v = ld32 m ga
        v = f32add v gv
        st32 m ga v
        ga = add ga 1
      end
      g = add g 1
    end
    for j 0 cb
      if ne gb 0
        gv = ld32 m g
        v = ld32 m gb
        v = f32add v gv
        st32 m gb v
        gb = add gb 1
      end
      g = add g 1
    end
  end
endfn

; places in a sequence turned into angles (rotary positions, as Llama and Qwen models use them): a's last two dimensions
; are (places x width). Number i of the first half and number i of the second half of a row are turned together by
; (p0 + row) / theta ^ (2 i / width). p0 is the place of the first row; theta is f64, 10000.0 in the first such models.
fn tn_rope m:buf a:i64 p0:i64 theta:i64 -> i64
  s = call tn_f m a 1
  d = call tn_dimr m a 1
  k = and d 1
  assert eq k 0
  req = call tn_f m a 11
  t = call tn_node m TN_ROPE s req
  call tn_same_shape m t a
  call tn_put m t 8 a
  h = shr d 1
  r = call tn_dimr m a 2
  n = mul r d
  k = call tn_alloc m n
  call tn_put m t 10 k
  lt = call tn_log64 theta
  df = itof h
  lt = fdiv lt df
  for i 0 r
    pf = add p0 i
    pf = itof pf
    for j 0 h
      w = itof j
      w = fmul w lt
      w = fsub 0.0 w
      w = call tn_exp64 w
      w = fmul w pf
      c = call tn_sin64 w 1
      c = ftof32 c
      st32 m k c
      c = call tn_sin64 w 0
      c = ftof32 c
      q = add k h
      st32 m q c
      k = add k 1
    end
    k = add k h
  end
  call tn_rope_run m t 0
  ret t
endfn

; turns a into t, or with back = 1 turns the gradient of t back onto that of a
fn tn_rope_run m:buf t:i64 back:i64
  a = call tn_f m t 8
  s = call tn_f m t 1
  r = call tn_dimr m t 2
  d = call tn_dimr m t 1
  n = mul r d
  h = shr d 1
  cs = call tn_f m t 10
  f = add 6 back
  a = call tn_f m a f
  t = call tn_f m t f
  i = 0
  while ult i s
    k = urem i n
    k = add k cs
    for j 0 h
      c = ld32 m k
      q = add k h
      sn = ld32 m q
      k = add k 1
      p = add i j
      q = add p h
      if eq back 0
        o = add a p
        x = ld32 m o
        o = add a q
        y = ld32 m o
        u = f32mul x c
        v = f32mul y sn
        u = f32sub u v
        o = add t p
        st32 m o u
        u = f32mul y c
        v = f32mul x sn
        u = f32add u v
        o = add t q
        st32 m o u
      else
        o = add t p
        x = ld32 m o
        o = add t q
        y = ld32 m o
        u = f32mul x c
        v = f32mul y sn
        u = f32add u v
        o = add a p
        v = ld32 m o
        u = f32add u v
        st32 m o u
        u = f32mul y c
        v = f32mul x sn
        u = f32sub u v
        o = add a q
        v = ld32 m o
        u = f32add u v
        st32 m o u
      end
    end
    i = add i d
  end
endfn

fn tn_rope_back m:buf t:i64
  a = call tn_f m t 8
  ga = call tn_f m a 7
  if ne ga 0
    call tn_rope_run m t 1
  end
endfn

; every entry of the second dimension n times in a row, as a.repeat_interleave(n, dim=1): the shared key and value
; heads of newer language models
fn tn_rep m:buf a:i64 n:i64 -> i64
  k = call tn_ndim m a
  assert uge k 2
  assert ugt n 0
  s = call tn_f m a 1
  s = mul s n
  req = call tn_f m a 11
  t = call tn_node m TN_REP s req
  call tn_same_shape m t a
  k = call tn_f m a 3
  k = mul k n
  call tn_put m t 3 k
  call tn_put m t 8 a
  call tn_put m t 10 n
  call tn_rep_run m t 0
  ret t
endfn

fn tn_rep_run m:buf t:i64 back:i64
  a = call tn_f m t 8
  n = call tn_f m t 10
  w = call tn_span m a 2 4
  e = call tn_f m a 1
  f = add 6 back
  a = call tn_f m a f
  t = call tn_f m t f
  e = add e a
  while ult a e
    for i 0 n
      if eq back 0
        call tn_vcopy m t a w
      else
        call tn_vop m TN_ADD a t w
      end
      t = add t w
    end
    a = add a w
  end
endfn

fn tn_rep_back m:buf t:i64
  a = call tn_f m t 8
  ga = call tn_f m a 7
  if ne ga 0
    call tn_rep_run m t 1
  end
endfn

; ----- gradients and learning -----

; like loss.backward(): fills the gradient of everything the loss was made from. The loss has one element.
fn tn_backward m:buf loss:i64
  s = call tn_f m loss 1
  assert eq s 1
  g = call tn_f m loss 7
  assert ne g 0
  st32 m g 1.0f32
  i = loss
  loop
    op = call tn_f m i 0
    g = call tn_f m i 7
    if ne g 0
      if ne op 0
        if ule op TN_MUL
          call tn_bin_back m i
        end
        if eq op TN_MATMUL
          call tn_matmul_back m i
        end
        if uge op TN_RELU
          if ule op TN_LOG
            call tn_un_back m i
          end
        end
        if eq op TN_GELU
          call tn_un_back m i
        end
        if eq op TN_NORM
          call tn_norm_back m i
        end
        if eq op TN_SILU
          call tn_un_back m i
        end
        if eq op TN_RMS
          call tn_norm_back m i
        end
        if eq op TN_ROPE
          call tn_rope_back m i
        end
        if eq op TN_REP
          call tn_rep_back m i
        end
        if eq op TN_VIEW
          call tn_view_back m i
        end
        if eq op TN_SWAP
          call tn_swap_back m i
        end
        if eq op TN_COLS
          call tn_cols_back m i
        end
        if eq op TN_CATC
          call tn_catc_back m i
        end
        if eq op TN_SUM
          call tn_red_back m i
        end
        if eq op TN_MEAN
          call tn_red_back m i
        end
        if eq op TN_XENT
          call tn_xent_back m i
        end
        if eq op TN_T
          call tn_t_back m i
        end
        if eq op TN_SOFTMAX
          call tn_softmax_back m i
        end
        if eq op TN_EMBED
          call tn_embed_back m i
        end
      end
    end
    if eq i 0
      break
    end
    i = sub i 1
  end
endfn

; like optimizer.zero_grad(): the gradients of the weights back to zero
fn tn_zero_grad m:buf
  n = ld32 m 1
  for t 0 n
    op = call tn_f m t 0
    g = call tn_f m t 7
    if eq op 0
      if ne g 0
        s = call tn_f m t 1
        e = add g s
        for i g e
          st32 m i 0
        end
      end
    end
  end
endfn

; like torch.optim.SGD(lr).step(): every weight moves against its gradient; lr is f32
fn tn_sgd m:buf lr:i64
  n = ld32 m 1
  for t 0 n
    op = call tn_f m t 0
    g = call tn_f m t 7
    if eq op 0
      if ne g 0
        s = call tn_f m t 1
        d = call tn_f m t 6
        k = xor lr 0x80000000
        call tn_axpy m d g s k
      end
    end
  end
endfn

; like torch.optim.Adam(lr).step() with PyTorch's own settings (0.9, 0.999, 1e-8); lr is f32
fn tn_adam m:buf lr:i64
  n = ld32 m 1
  st = ld32 m 9
  st = add st 1
  st32 m 9 st
  c1 = 1.0
  c2 = 1.0
  for i 0 st
    c1 = fmul c1 0.9
    c2 = fmul c2 0.999
  end
  c1 = fsub 1.0 c1
  c2 = fsub 1.0 c2
  c2 = fsqrt c2
  lr = f32tof lr
  lr = fdiv lr c1
  for t 0 n
    op = call tn_f m t 0
    g = call tn_f m t 7
    av = call tn_f m t 10
    if eq op 0
      if ne av 0
        s = call tn_f m t 1
        d = call tn_f m t 6
        for i 0 s
          k = add g i
          gv = ld32 m k
          gv = f32tof gv
          k = add av i
          a = ld32 m k
          a = f32tof a
          a = fmul a 0.9
          x = fmul gv 0.1
          a = fadd a x
          x = ftof32 a
          st32 m k x
          k = add k s
          b = ld32 m k
          b = f32tof b
          b = fmul b 0.999
          x = fmul gv gv
          x = fmul x 0.001
          b = fadd b x
          x = ftof32 b
          st32 m k x
          b = fsqrt b
          b = fdiv b c2
          b = fadd b 0.00000001
          a = fdiv a b
          a = fmul a lr
          k = add d i
          v = ld32 m k
          v = f32tof v
          v = fsub v a
          v = ftof32 v
          st32 m k v
        end
      end
    end
  end
endfn

; ----- reading weight files (the safetensors format) -----
; A file is: 8 bytes with the length of a header, the header as JSON, then the numbers of every tensor.
; The header names each tensor: "name":{"dtype":"F32","shape":[2,3],"data_offsets":[0,24]}.

fn tn_js_ws f:buf i:i64 -> i64
  loop
    c = ld8 f i
    k = 0
    if eq c 32
      k = 1
    end
    if eq c 10
      k = 1
    end
    if eq c 13
      k = 1
    end
    if eq c 9
      k = 1
    end
    if eq k 0
      break
    end
    i = add i 1
  end
  ret i
endfn

; i is just after an opening quote; the result is where the closing quote stands
fn tn_js_str f:buf i:i64 -> i64
  loop
    c = ld8 f i
    if eq c 34
      break
    end
    if eq c 92
      i = add i 1
    end
    i = add i 1
  end
  ret i
endfn

fn tn_js_digits f:buf i:i64 -> i64
  loop
    c = ld8 f i
    c = sub c 48
    if uge c 10
      break
    end
    i = add i 1
  end
  ret i
endfn

fn tn_js_int f:buf i:i64 -> i64
  v = 0
  loop
    c = ld8 f i
    c = sub c 48
    if uge c 10
      break
    end
    v = mul v 10
    v = add v c
    i = add i 1
  end
  ret v
endfn

; the place just after the JSON value that starts at i
fn tn_js_skip f:buf i:i64 -> i64
  c = ld8 f i
  if eq c 34
    i = add i 1
    i = call tn_js_str f i
    i = add i 1
    ret i
  end
  d = 0
  loop
    c = ld8 f i
    if eq c 34
      i = add i 1
      i = call tn_js_str f i
    end
    if eq c 123
      d = add d 1
    end
    if eq c 91
      d = add d 1
    end
    if eq c 125
      if eq d 0
        break
      end
      d = sub d 1
    end
    if eq c 93
      if eq d 0
        break
      end
      d = sub d 1
    end
    if eq c 44
      if eq d 0
        break
      end
    end
    i = add i 1
    if eq d 0
      if ne c 44
        k = 0
        if eq c 125
          k = 1
        end
        if eq c 93
          k = 1
        end
        if eq c 34
          k = 1
        end
        if eq k 1
          break
        end
      end
    end
  end
  ret i
endfn

; a 16-bit float as f32
fn tn_h2f h:i64 -> i64
  s = shr h 15
  s = shl s 31
  e = shr h 10
  e = and e 31
  mt = and h 1023
  if eq e 0
    v = itof mt
    v = fmul v 0.000000059604644775390625
    v = ftof32 v
    v = or v s
    ret v
  end
  if eq e 31
    e = 143
  end
  e = add e 112
  e = shl e 23
  mt = shl mt 13
  v = or s e
  v = or v mt
  ret v
endfn

; one tensor's entry, starting at its {. Leaves the kind of number in header word 10 (1 = F32, 2 = F16, 3 = BF16) and the shape
; in words 11-14, and gives where its numbers start, or -22 when the entry is not one this library reads.
fn tn_st_entry m:buf f:buf i:i64 -> i64
  for k 10 15
    st32 m k 0
  end
  b = -1
  e = -1
  bad = 0
  i = add i 1
  loop
    i = call tn_js_ws f i
    c = ld8 f i
    if eq c 125
      break
    end
    if eq c 44
      i = add i 1
    else
      assert eq c 34
      ks = add i 1
      i = call tn_js_str f ks
      kl = sub i ks
      k0 = ld8 f ks
      i = add i 1
      i = call tn_js_ws f i
      c = ld8 f i
      assert eq c 58
      i = add i 1
      i = call tn_js_ws f i
      kind = 0
      if eq kl 5
        if eq k0 100
          kind = 1
        end
        if eq k0 115
          kind = 2
        end
      end
      if eq kl 12
        if eq k0 100
          kind = 3
        end
      end
      if eq kind 1
        q = add i 1
        c1 = ld8 f q
        q = add q 1
        c2 = ld8 f q
        q = add q 1
        c3 = ld8 f q
        q = add q 1
        c = ld8 f q
        code = 0
        if eq c1 70
          if eq c2 51
            if eq c3 50
              code = 1
            end
          end
          if eq c2 49
            if eq c3 54
              code = 2
            end
          end
        end
        if ne c 34
          code = 0
        end
        if eq c1 66
          if eq c2 70
            if eq c3 49
              code = 3
            end
          end
        end
        st32 m 10 code
      end
      if eq kind 2
        q = add i 1
        n = 0
        loop
          q = call tn_js_ws f q
          c = ld8 f q
          if eq c 93
            break
          end
          if eq c 44
            q = add q 1
          else
            v = call tn_js_int f q
            p = call tn_js_digits f q
            if eq p q
              bad = 1
              break
            end
            q = p
            if eq v 0
              bad = 1
            end
            if uge v 0x80000000
              bad = 1
            end
            if uge n 4
              bad = 1
            else
              p = add n 11
              st32 m p v
            end
            n = add n 1
          end
        end
      end
      if eq kind 3
        q = add i 1
        q = call tn_js_ws f q
        b = call tn_js_int f q
        q = call tn_js_digits f q
        q = call tn_js_ws f q
        c = ld8 f q
        if ne c 44
          bad = 1
        end
        q = add q 1
        q = call tn_js_ws f q
        e = call tn_js_int f q
      end
      i = call tn_js_skip f i
    end
  end
  code = ld32 m 10
  if eq code 0
    bad = 1
  end
  if lt b 0
    bad = 1
  end
  if eq bad 1
    r = -22
    ret r
  end
  s = ld32 m 11
  if eq s 0
    s = 1
    st32 m 11 1
  end
  for k 12 15
    d = ld32 m k
    if ne d 0
      s = mul s d
    end
  end
  s = shl s 1
  if eq code 1
    s = shl s 1
  end
  e = sub e b
  if ne e s
    b = -22
  end
  ret b
endfn

fn tn_st_copy m:buf f:buf off:i64 t:i64
  s = call tn_f m t 1
  n = ld32 m 10
  if eq n 1
    n = shl s 2
  else
    n = shl s 1
  end
  w = slice f off n
  code = ld32 m 10
  po = call tn_f m t 6
  for k 0 s
    v = 0
    if eq code 1
      v = ld32 w k
    else
      v = ld16 w k
      if eq code 2
        v = call tn_h2f v
      else
        v = shl v 16
      end
    end
    p = add po k
    st32 m p v
  end
endfn

; a new tensor from the entry tn_st_entry has just read; r is what it gave
fn tn_st_make m:buf f:buf r:i64 -> i64
  d0 = ld32 m 11
  d1 = ld32 m 12
  d2 = ld32 m 13
  d3 = ld32 m 14
  t = call tn_new m d0 d1 d2 d3
  d0 = ld64 f 0
  r = add r d0
  r = add r 8
  call tn_st_copy m f r t
  ret t
endfn

; a tensor read from the file f by its name: a new tensor with the file's shape and numbers (32-bit floats, or
; 16-bit floats of both kinds widened). Gives -2 when the file has no tensor of that name and -22 when it is of another kind
; or the entry is damaged.
fn tn_st_load m:buf f:buf name:buf -> i64
  nl = len name
  r = -2
  i = call tn_js_ws f 8
  c = ld8 f i
  if ne c 123
    r = -22
    ret r
  end
  i = add i 1
  loop
    i = call tn_js_ws f i
    c = ld8 f i
    if eq c 125
      break
    end
    if eq c 44
      i = add i 1
    else
      if ne c 34
        r = -22
        break
      end
      ks = add i 1
      i = call tn_js_str f ks
      kl = sub i ks
      i = add i 1
      i = call tn_js_ws f i
      c = ld8 f i
      if ne c 58
        r = -22
        break
      end
      i = add i 1
      i = call tn_js_ws f i
      same = 0
      if eq kl nl
        same = 1
        for k 0 nl
          p = add ks k
          a = ld8 f p
          b = ld8 name k
          if ne a b
            same = 0
          end
        end
      end
      if eq same 1
        r = -22
        c = ld8 f i
        if eq c 123
          r = call tn_st_entry m f i
        end
        break
      end
      i = call tn_js_skip f i
    end
  end
  if lt r 0
    ret r
  end
  t = call tn_st_make m f r
  ret t
endfn
