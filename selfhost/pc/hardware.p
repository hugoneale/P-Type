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

