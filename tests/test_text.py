"""Texts and characters: "abc", 'a', static NAME "..", static NAME embed "file", and their core form static NAME hex 616263.

1. The reference: VM, native code, the portable encoding, embed, and the errors.
2. pc reads texts itself: a Linux program and a program that has been through `p op` first give what the VM gives.
3. Kernels: the same program booted on x86-64 (pc) and AArch64 (pca64, and the reference's bare target) when QEMU is here.
"""
import os, re, shutil, struct, subprocess, sys, tempfile
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'compiler'))
import pcore, ppre, pcli, pca64
SEED = os.path.join(ROOT, 'bootstrap', 'pc-x86_64')
TMP = tempfile.mkdtemp()
M64 = 2**64 - 1
ok = 0


def check(cond, what, more=''):
    global ok
    if not cond:
        print('FAIL:', what, more); sys.exit(1)
    ok += 1


def pc(src):
    r = subprocess.run([SEED], input=src.encode(), capture_output=True)
    return r.returncode, r.stdout, r.stderr.decode()


def run(elf):
    path = os.path.join(TMP, 'a.out')
    with open(path, 'wb') as f: f.write(elf)
    os.chmod(path, 0o755)
    r = subprocess.run([path], capture_output=True, timeout=20)
    return r.returncode, r.stdout


BODY = r'''
static GREET "Hi; there, \x41\n"   ; a comment with "quotes" and 'one' more
static PLAIN 100
static RAW hex 00ff80
fn sum s:buf -> i64
  h = 7
  for i 0 len(s)
    h = h * 31 + s[i]
  end
  ret h
endfn
fn f -> i64
  g = static GREET
  r = static RAW
  p = static PLAIN
  h = sum(g) + sum(r)
  h = h * 3 + sum("a, b; c \"d\" \\ \t\r\0\'")
  h = h * 3 + sum("na\xefve é")
  if sum("abc") == sum("abc")
    h += 1
  end
  for i 0 4
    h = h * 5 + "wxyz"[i]
    if "wxyz"[i] == 'y'
      h += 'a' - ';'
    end
  end
  x = ld8 "core form" 3
  y = call sum "core, call"
  h = h ^ (x << 20) ^ y
  p[3] = '\n'
  h = h * 3 + sum(p)
  ret h * 2 + '\''
endfn
'''


def lowered(text, d=TMP, name='t.p'):
    path = os.path.join(d, name); open(path, 'w').write(text)
    r = subprocess.run([sys.executable, os.path.join(ROOT, 'bin', 'p'), 'op', path], capture_output=True, text=True)
    return r.returncode, r.stdout, r.stderr


# 1. the reference
rc, low, err = lowered(BODY)
check(rc == 0, 'p op takes texts', err or low)
check('"' not in low and "'" not in low, 'no quote is left in the core form')
check(len(re.findall(r'^static _T', low, re.M)) == len(set(re.findall(r'^static _T\S+', low, re.M))), 'a text used twice is one static')
mod = pcore.parse(low); pcore.verify(mod)
want = pcore.run_vm(mod, 'f', []) & M64


def h(b, x=7):
    for c in b: x = x * 31 + c
    return x


by_hand = h(b'Hi; there, A\n') + h(b'\x00\xff\x80')
by_hand = by_hand * 3 + h(b'a, b; c "d" \\ \t\r\0\'')
by_hand = by_hand * 3 + h(b'na\xefve ' + 'é'.encode()) + 1
for c in b'wxyz':
    by_hand = by_hand * 5 + c + (ord('a') - ord(';') if c == ord('y') else 0)
by_hand = ((by_hand & M64) ^ (ord('e') << 20) ^ (h(b'core, call') & M64))
by_hand = by_hand * 3 + h(bytes(3) + b'\n' + bytes(96))
check(want == (by_hand * 2 + 39) & M64, 'the VM gives what Python works out', (hex(want), hex((by_hand * 2 + 39) & M64)))
m2 = pcore.decode(pcore.encode(mod)); pcore.verify(m2)
check(pcore.run_vm(m2, 'f', []) & M64 == want and pcore.encode(m2) == pcore.encode(mod), 'the portable form carries the texts')
if pcli.host_has_native():
    check(pcli.Native(mod).call('f', []) & M64 == want, 'native code gives the same')
open(os.path.join(TMP, 'data.bin'), 'wb').write(bytes(range(256)))
rc, low2, err = lowered('static D embed "data.bin"\nfn f -> i64\n  d = static D\n  ret len(d) * 1000 + d[200]\nendfn\n')
check(rc == 0 and pcore.run_vm(pcore.parse(low2), 'f', []) == 256200, 'embed puts a file into a static', err)
for line, what in (('x = len("abc)', 'a text with no end'), ("x = 'ab'", 'two characters in one'), ("x = ''", 'no character'), ('x = len("a\\q")', 'an unknown \\'),
                   ('x = len("")', 'an empty text')):
    src = 'fn main -> i64\n  y = 1\n  %s\n  ret y\nendfn\n' % line
    rc, out, err = lowered(src)
    check(rc != 0 and 'line 3' in out + err, 'p refuses ' + what, out + err)
    rc, _, err = pc(src)
    check(rc == 1 and err.startswith('pc: error 109 line 3: '), 'pc refuses ' + what, err)
rc, _, err = pc('static D hex 123\nfn main -> i64\n  ret 0\nendfn\n')
check(rc == 1 and err.startswith('pc: error 109 line 1: '), 'pc refuses an odd number of digits', err)
rc, _, err = pc('fn main -> i64\n  x = len("a; b")\n  ret nope\nendfn\n')
check(rc == 1 and err.startswith('pc: error 4 line 3: '), 'a text on a line before does not shift the line of an error', err)

# 2. pc, a Linux program
MAIN = 'static OUTB 8\nfn main -> i64 !os\n  b = static OUTB\n  r = call f\n  st64 b 0 r\n  syscall 1 1 b\n  ret 0\nendfn\n'
for name, text in (('texts read by pc itself', BODY), ('texts taken out by p op', low)):
    rc, elf, err = pc(text + MAIN)
    check(rc == 0, 'pc builds: ' + name, err)
    rc, out = run(elf)
    check(rc == 0 and struct.unpack('<Q', out)[0] == want, name + ': the VM\'s value', (rc, out))
many = ''
for k in range(10):
    many += 'fn g%d h -> i64\n' % k + ''.join('  h = h * 7 + "text number %d"[%d]\n' % (i, 11 + len(str(i))) for i in range(300 * k, 300 * k + 300)) + '  ret h\nendfn\n'
many += 'fn f -> i64\n  h = 0\n' + ''.join('  h = g%d(h)\n' % k for k in range(10)) + '  ret h\nendfn\n'
rc, elf, err = pc(many + MAIN)
check(rc == 0, 'three thousand texts in one program', err)
v = 0
for i in range(3000): v = (v * 7 + ord(str(i)[-1])) & M64
check(run(elf) == (0, struct.pack('<Q', v)), 'and each is its own')

# 3. kernels
kern = 'no QEMU for kernels'
if shutil.which('qemu-system-x86_64'):
    K = BODY + r'''
fn say s:buf !hw
  for i 0 len(s)
    c = s[i]
    outb 0xe9 c
  end
endfn
fn main -> i64 !hw
  say("kernel says: ok\n")
  r = f()
  ok = 0
  if r == %d
    ok = 1
    say("value ok\n")
  end
  outb 0xf4 0x2a
  ret ok
endfn
''' % (want - 2**64 if want >> 63 else want)
    rc, img, err = pc('target bare\n' + K)
    check(rc == 0, 'a kernel with texts builds', err)
    path = os.path.join(TMP, 'k.bin'); open(path, 'wb').write(img)
    r = subprocess.run(['qemu-system-x86_64', '-kernel', path, '-debugcon', 'stdio', '-device', 'isa-debug-exit,iobase=0xf4,iosize=4', '-display', 'none',
                        '-no-reboot'], capture_output=True, timeout=60)
    check(r.stdout == b'kernel says: ok\nvalue ok\n', 'it boots and has its texts', r.stdout)
    kern = 'x86-64 kernel booted'
if shutil.which('qemu-system-aarch64'):
    A = low + '''
mmio UART 0x09000000 4096
static EXB 16
fn main -> i64 !hw
  u = mmio UART
  r = call f
  for i 0 16
    s = mul i 4
    s = sub 60 s
    d = shr r s
    d = and d 15
    d = add d 97
    st32 u 0 d
  end
  b = static EXB
  st64 b 0 0x20026
  st64 b 1 0
  a = addr b
  r = semihost 0x20 a
  ret 0
endfn
'''
    img, _ = pca64.build('target bare\n' + A)
    path = os.path.join(TMP, 'a.img'); open(path, 'wb').write(img)
    q = subprocess.run(['qemu-system-aarch64', '-M', 'virt', '-cpu', 'cortex-a72', '-m', '256M', '-nographic', '-semihosting-config', 'enable=on,target=native',
                        '-kernel', path], capture_output=True, text=True, timeout=60)
    check(q.stdout.strip() == ''.join(chr(97 + int(c, 16)) for c in '%016x' % want), 'the AArch64 kernel has its texts', q.stdout)
    kern += ', AArch64 kernel booted'
# a NeOS program for AArch64 cannot run here: the start must point at the bytes behind the code
img, _ = pca64.build('target user\nstatic Z 64\nstatic G hex 6f6b21\nfn main -> i64\n  g = static G\n  x = ld8 g 0\n  ret x\nendfn\n')
w = struct.unpack('<%dI' % ((len(img) - 32) // 4), img[32:32 + (len(img) - 32) // 4 * 4])
at = next(i for i in range(len(w)) if w[i] & 0xFFE0001F == 0xD2800001 and w[i + 1] & 0xFFE0001F == 0xF2A00001)
src = sum(((w[at + k] >> 5) & 0xFFFF) << (16 * k) for k in range(3))
check(img[src - pca64.UBASE:][:16] == b'ok!' + bytes(13), 'an AArch64 program\'s start copies from where its texts lie', (hex(src), len(img)))

print('text: %d checks ok (%s)' % (ok, kern))
