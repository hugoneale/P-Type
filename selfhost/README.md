# pc: the P-Type compiler, written in P-Type

`pc.p` is a complete compiler for P-Type, written in P-Type. Its source is the parts in `pc/`, joined in the order of
`pc/PARTS` by `join.sh`; `pc.p` is that joined file. It reads a program on
standard input and writes a ready-to-run x86-64 Linux ELF executable on standard output.
It has no runtime, no libc and no linker: the output is one file of machine code that talks
to the kernel with `syscall` and nothing else.

```sh
bootstrap/pc-x86_64 < hello.p > hello && chmod +x hello && ./hello
selfhost/bootstrap.sh      # join the parts, rebuild the compiler from them and check the fixpoint
selfhost/bootstrap.sh new  # the same after a change: the new compiler becomes the seed
```

## Trust chain

1. `bootstrap/pc-x86_64` (169 KB) is the seed. It is `pc.p` compiled by itself.
2. `pc-x86_64 < pc.p` gives back the same bytes, so the seed and the source agree
   (stage1 == stage2 == stage3).
3. The seed is not an unexplained blob: the Python reference toolchain can run `pc.p` itself
   (`bin/p run selfhost/pc.p main --target x86_64 < selfhost/pc.p`) and produces the identical
   bytes. Two independent paths, one answer.
4. Once you have the seed, nothing else is needed: no C compiler, assembler or Python.
   The language depends only on itself and machine code.

`tests/test_selfhost.py` checks all of this, then compares programs compiled by the seed against
the reference VM: hand-written programs, a random fuzz (150 cases by default; 3,000 passed with
`FUZZ=3000`), 16 programs that must be rejected and 6 that must trap at run time.

## What it compiles

Core P-Type: `fn`/`endfn` with `i64` and `buf` parameters, `const`, `static`, assignment,
the integer ALU (`add sub mul div rem udiv urem and or xor shl shr sar rotl rotr rotl32 rotr32
bswap32 bswap64 popcnt`), `ld8/16/32/64`, `st8/16/32/64`, `len`, `slice`, `call`, `syscall`,
`if/else/end`, `loop`, `while`, `for` (with a constant step), `break`, `cont`, `assert`,
`trap`, `ret`, capabilities (`!os` and any other `!name`).

The safety rules are the same as the reference: every load, store and slice is bounds-checked,
division by zero traps, `MIN / -1` is defined, the stack has a hard limit, a function may only
call functions whose capabilities it holds, and `syscall` needs `!os`. A violation is a
compile error (`pc: error E line N: words`, exit 1) or a run-time trap (`ud2`, SIGILL), never
undefined behaviour.

## Compact P-Type (Prism)

`pc` reads the compact form itself: `x = a + b * c`, `s[i]`, `s.u32[i] += 1`, `f(x, y)`, `if a < b`, `while`, `if COND break`,
`for i 0 len(s)`, `ret a + b`, and parameters with no type. A stage before pass 1 (`lowerall`, the section "compact P-Type" of
`pc.p`) writes each such line as the core lines it stands for and leaves every other line as it is, so core programs compile to
the bytes they always did. The rules are those of the reference front end (`compiler/pexpr.py`), and `tests/test_pc_compact.py`
compares the two on every example and library. An error names the line of the input.

## Floating point (Prism)

A float is its bit pattern in an i64, as in the reference, so whole-number and float operations mix freely on one value and
f32 values are read and written with `ld32` and `st32`. `pc` has the reference's seventeen operations (`fadd fsub fmul fdiv fsqrt
itof ftoi feq flt fle`, `f32add f32sub f32mul f32div f32sqrt`, `ftof32 f32tof`) with the same results bit for bit: one NaN for
every NaN, `ftoi` traps on a NaN and on a number that does not fit. Literals are `0.5`, `-104.0`, `1.5e-10`, `2.5f` and, for f32,
`1.0f32`; `pc` turns the text into bits with whole numbers only, rounded to nearest and to even on a tie, as Python does. They
may stand inside a compact expression. The code uses SSE2 through xmm0 and xmm1: a kernel that runs it must have switched SSE on
and must save those registers when it changes task. `tests/test_pc_float.py`.

## Bulk vector operations (Prism)

All 26 of the reference: `vadd8 D A B` and its family, `vcopy`, `vfill8`, `x = vsum8 A`, `x = veq A B`, `x = vfind8 A V`, and
the f32 ones, `vf32add vf32sub vf32mul vf32div`, `vf32scal D A x`, `vf32axpy D A x`, `vf32dot R A B`, `vf32sum R A`
(`docs/LANGUAGE.md`, "SIMD"). The loops are the reference's own SSE2 helpers: `tools/gen_pcrt.py` writes their bytes into `pc.p`,
`pc` puts them behind the code of a program that uses one, and a program that uses none is byte for byte what it was. A use
compiles to a call, and a refusal (lengths that differ, half an overlap) to a trap. As with floats, a kernel must have SSE on
and save the xmm registers. `tests/test_pc_vec.py`.

`pc: error E line N: what it means`, then the line itself. The words live in `selfhost/errors.txt`; `tools/gen_pcerr.py`
writes them into `pc.p` and into this table.

<!-- errors-begin: written by tools/gen_pcerr.py -->
| Error | Meaning |
|---|---|
| 2 | more than 30 words on one line |
| 3 | a digit that does not belong in this number |
| 4 | a name that is not a number and not a constant |
| 5 | a capability pc does not know, or more than 63 of them |
| 6 | too many names in one function |
| 7 | this name already holds the other kind of value (number or buffer) |
| 8 | a buffer name that was never set |
| 9 | a number used where a buffer is needed |
| 10 | a buffer used where a number is needed |
| 11 | a word that is not a comparison (eq ne lt le gt ge ult ule ugt uge) |
| 12 | blocks nested more than 200 deep |
| 13 | too many break or ret jumps in one function |
| 14 | too many calls in the program |
| 20 | fn needs a name |
| 21 | more than 8000 functions |
| 22 | this name is defined twice |
| 23 | a result can only be i64 |
| 24 | a parameter needs a type: name:i64 or name:buf |
| 25 | a parameter type pc does not know (it has i64 and buf) |
| 26 | too many parameters: six registers, and a buffer takes two |
| 27 | const needs a name and a value |
| 28 | more than 16000 constants |
| 29 | static needs a name and a size (mmio also an address) |
| 30 | more than 8000 statics or 5000 texts |
| 31 | a static of size 0 or over 1 GiB |
| 32 | fn inside a function: an endfn is missing above |
| 33 | endfn with no function open |
| 34 | endfn while a block is still open: an end is missing |
| 35 | a function with a result must end in ret |
| 40 | more than six registers of arguments in a call |
| 41 | a function that does not exist |
| 42 | wrong number of arguments for this function |
| 43 | the function called needs a capability this function does not have |
| 44 | syscall needs !os on this function |
| 45 | this operation needs a capability this function does not have |
| 46 | in needs: x = in8 PORT (or in16, in32) |
| 47 | out needs: out8 PORT VALUE (or out16, out32) |
| 48 | no syscall in a bare program |
| 49 | rdtsc takes nothing: x = rdtsc |
| 50 | this function gives no result to assign |
| 51 | slice needs: w = slice BUF START LENGTH |
| 52 | no static or mmio of this name |
| 53 | a load needs: x = ld8 BUF INDEX |
| 54 | an operation pc does not know, or with the wrong number of values |
| 55 | an operation on one value that pc does not know |
| 56 | an assignment pc cannot read |
| 57 | a number assigned to a name that holds a buffer |
| 58 | a store needs: st8 BUF INDEX VALUE |
| 60 | end with no block open |
| 61 | ret needs a value in a function with a result |
| 62 | ret with a value in a function with no result |
| 63 | if needs: if CC A B |
| 64 | else with no if |
| 65 | while needs: while CC A B |
| 66 | for needs: for I FROM TO (and a step) |
| 67 | break outside a loop |
| 68 | continue outside a loop block |
| 69 | assert needs: assert CC A B |
| 70 | a statement pc does not know |
| 80 | the source is over 16 MiB |
| 81 | the source could not be read |
| 82 | import is not supported: join the files before compiling |
| 83 | a statement outside any function |
| 84 | the file ends inside a function: an endfn is missing |
| 85 | target needs one word: bare or user |
| 86 | target must come before every function and static |
| 87 | map needs one number from 3 to 9, and may have the word lines behind it |
| 90 | there is no function main |
| 91 | main takes nothing and gives an i64 |
| 92 | a function is called but was never written |
| 93 | the program could not be written out |
| 94 | the program is too large for its target |
| 95 | an interrupt function takes nothing and gives nothing |
| 96 | an interrupt function cannot be called |
| 97 | iframe only inside an interrupt function |
| 98 | a hardware operation with the wrong number of words |
| 100 | a sign the compact form does not know |
| 101 | a line too long or too deep for the compact form |
| 102 | an expression that needs more than 62 temporaries |
| 103 | an expression that stops short |
| 104 | a test with no comparison in it |
| 105 | words left over after an expression |
| 106 | a float literal pc cannot read, or one of over 800 digits |
| 107 | a vector operation with the wrong number of buffers or values |
| 108 | this name was set inside a block that has ended: set it before the block |
| 109 | a text or character that is empty, has no end, or has a \ that means nothing |
<!-- errors-end -->
That section of `pc.p` is itself written in the compact form.

## Bare-metal kernels (for NeOS)

Put `target bare` at the top of a program and `pc` writes a bootable kernel image instead of a
Linux program. The image carries a multiboot header, so QEMU (`-kernel`) or GRUB can load it. Its
first instructions are generated by `pc` itself: they build identity page tables for the first
4 GiB, switch the CPU from 32-bit protected mode into 64-bit long mode, load a GDT, set up a
256 KiB stack with a hard limit, and call `main`. There is no assembly file and no linker
script anywhere.

Hardware forms (all need `!hw`, as in the reference language):
`mmio NAME BASE SIZE` and `v = mmio NAME` (device memory as a bounds-checked buf),
`x = inb/inw/inl PORT`, `outb/outw/outl PORT VALUE`, `x = rdtsc`, `cli`, `sti`, `hlt`,
plus `pause` and `fence`. `syscall` is refused in a bare kernel.

```sh
bootstrap/pc-x86_64 < examples/bare/hello_kernel.p > hello.bin
qemu-system-x86_64 -kernel hello.bin -debugcon stdio -device isa-debug-exit,iobase=0xf4,iosize=4
```

![hello kernel booted in QEMU](../examples/bare/hello_kernel.png)

The test suite boots this kernel in QEMU and checks both its debug-console output and the exit
code it sends to the power-off port.

### Kernel forms (P-Type 1.1)

These are what the NeOS kernel is written with (all need `!hw`; see `examples/bare/interrupts.p`):

| form | meaning |
|---|---|
| `fn h isr !hw` / `fn h esr !hw` | interrupt function: saves all registers, returns with `iretq`; `esr` for vectors that push an error code. No parameters, no result, cannot be called. |
| `a = iframe` | address of the saved frame inside a handler: words 0-14 are r15..rax, 15 error code, 16 rip, 17 cs, 18 rflags, 19 rsp, 20 ss |
| `lidt b`, `lgdt b`, `ltr s`, `invlpg a`, `int3`, `int N` | descriptor tables and the task register take a buf (limit = its length - 1); `int` needs a constant |
| `x = cr0/cr2/cr3/cr4`, `setcr0/setcr3/setcr4 v` | control registers |
| `x = rdmsr n`, `wrmsr n v`, `x = cpuid leaf reg`, `x = rflags` | model-specific registers, cpuid (reg 0-3 = eax ebx ecx edx), flags |
| `w = phys addr len` | a bounds-checked buf over any address: frames above 4 GiB, page tables, the interrupt frame |
| `x = addr b`, `x = fnaddr f`, `x = dataend` | address of a buf, of a function, end of the statics |
| `x = mbinfo`, `x = mbmagic` | multiboot info pointer and magic from the boot loader |

### Atomics and `target user` (P-Type 1.2)

| form | meaning |
|---|---|
| `x = aload b i`, `astore b i v` | 8-byte atomic load and store of word `i` of a buf |
| `x = aadd b i v`, `x = axchg b i v` | fetch-and-add, exchange: the old value comes back |
| `x = acas b i expect new` | compare-and-swap: the old value comes back, `new` was stored if it equalled `expect` |
| `target user` | flat NeOS user image (see `docs/NEOS.md`); `syscall` is `int 0x80`, `main`'s result is the exit code |

Still to come: an AArch64 bare-metal target and a fast `syscall`/`sysret` entry form. A ring-3 return needs no form:
the kernel rewrites the saved interrupt frame (`iframe`, words 17 and 20) and `iretq` does the rest.

## A map of the functions (`map N`)

A line `map N` at the top level (N from 3 to 9) makes `pc` write, after the program, one line for each function to file
descriptor N: its address as 16 hex digits, a space, its name. The build opens the descriptor:

```sh
bootstrap/pc-x86_64 < kernel.p > kernel.bin 3> kernel.map
```

The program is the same bytes with and without the line, and when nothing is open at N the map is simply not written. NeOS
uses it to turn the addresses of a crash into function names. A function that was compiled in place in every caller still has
its own copy and its own line. Anything but a single number from 3 to 9 after `map`, and the word `lines`, is error 87.

`map N lines` also says which line of the input each place in the program comes from: after the functions, by rising address, an
address as 16 hex digits, a space, a colon and the line as 6 hex digits. A place is good for all bytes up to the next one. Every check
that can stop a program has an end of its own behind its function, and that has the line of the check, so the address of a stop
names one line; for a return address look up the byte before it. The bytes of a function compiled in place have the lines of that
function. The program is still the same bytes. To get from a line of a joined and lowered source back to the file somebody wrote, set
`P_LINES=FOLDER` for `p op`: it notes there which line each line of its output came from. NeOS puts both together in `tools/mklines.py`.

## What it does not do yet (honest list)

- `use`/`import`, `struct`, `enum`, `table`, macros and the sister languages still need the Python front end (`ppre.py`).
- No narrow types, threads, function pointers, regions or dP.
- x86-64 only (Linux programs or bare kernels). The AArch64 and RISC-V backends are still Python.
- Variables live in registers and loops are tight (see `docs/OPTIMISATION.md`), short functions are
  compiled in place, but nothing is vectorised (fib(38): 0.20 s, C 0.07 s).
- Error messages are numbers plus a line, to keep the compiler small.

The plan to close these gaps is to port `ppre`, `popt` and the backends to P-Type one at a
time, each checked against the Python version with the same differential tests used here.
