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

