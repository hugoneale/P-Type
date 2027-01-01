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
  low = call vget VLOW
  if ne low 0
    if ne ln 0
      m = static LMAP
      k = sub ln 1
      ln = ld32 m k
    end
  end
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

