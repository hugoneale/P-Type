# Changelog

## Unreleased

- **A stop names its line (Prism 2).** `map N lines` makes `pc` write which line of the source each place in the program comes from, every
  run-time check on its own, beside the program and without changing a byte of it. `p op` with `P_LINES=FOLDER` notes where the lines it
  writes came from. `tests/test_selfhost.py` stops programs under ptrace and compares the line with the mistake.

- **Rattle in the charts.** Anthropic's language for proved programs (research preview, 17 December 2026) joins the overview, token and speed
  charts. `bench/rattle/check.py` shows that it takes the six Rust programs unchanged and gets the right answers; its tokens, and the
  tokens of its proofs (`bench/rattle/proofs.json`), are counted. It has no compiler to download and the build needs 32 GB and hours, so
  its speed, memory and size say "not measured". The README's facts about `pc` (size, what it reads) are brought up to date.

- **Texts in the language (Prism).** `say("ready\n")`, `'a'`, `static NAME "text"`, and in the `p` front end `static NAME embed "file"`.
  A text is a `buf` over its UTF-8 bytes; equal texts are stored once. The core form is `static NAME hex 68656c6c6f`, a region that
  starts with contents, understood by the VM, the binary form, native code, bare AArch64, `pca64` and `pc`. `pc` reads texts
  itself and puts their bytes behind the code. `tests/test_text.py` boots an x86-64 and an AArch64 kernel that print one. A program
  without texts compiles to the bytes it did before.
- **A `buf` may be declared anywhere.** The reference refused a buf after ten live values, the rule that most often stopped `pc`'s own
  source; it now numbers such a function again with its bufs first. At most five bufs live at once, as before. Functions that were
  accepted before keep their numbering.
- **`pc` is cut into 27 parts.** `selfhost/pc/*.p`, in the order of `selfhost/pc/PARTS`; `selfhost/join.sh` joins them into `pc.p`, which
  stays in the repository because NeOS and the seed take one file. The seed is byte for byte what it was. A job on the compiler now
  reads the few hundred lines of one part. `selfhost/bootstrap.sh new` puts a changed compiler in place once it reproduces itself.
- **Bulk f32 operations (Prism), in the reference toolchain.** `vf32add vf32sub vf32mul vf32div` element by element, `vf32scal`,
  `vf32axpy` (D += x * A), `vf32dot` and `vf32sum`. They are checked once and run with SSE2 on x86-64 (no AVX, which NeOS does
  not switch on), NEON sums on AArch64 and scalar loops on RISC-V. The order of a sum is fixed by the language (eight running
  sums), so the VM and all three processors give the same bits: 357 cases in `tests/test_p7.py`, NaN, traps and overlap included.
  `pc` has them too, with the 18 older vector operations it never had: it carries the reference's SSE2 helpers and adds them only
  to a program that uses one. All 26 agree with the reference VM on 1,872 inputs (`tests/test_pc_vec.py`). A 256 x 256 matrix
  multiply written with `vf32axpy` runs in 3.5 ms where the scalar loop takes 28 ms, with the same bits.
- **Floating point in `pc` (Prism).** The seventeen float operations of the reference, f64 and f32, and float literals, with the same
  bits as the reference on 2,752 operations and 876 literals, NaN and traps included. A literal is read with whole numbers only and
  rounded correctly, so the compiler needs no floats to build itself. `lib/tn.p`, the tensor library, built by `pc`, trains its
  example network to the same bits as the reference after 200 steps. Float literals may now stand in a compact expression in both
  front ends (`fadd(x, 1.5e-10)`): the sign of an exponent was read as a subtraction. `tests/test_pc_float.py`.
- **`pc` says what is wrong, in words (Prism).** `pc: error 4 line 8` is now `pc: error 4 line 8: a name that is not a number and not a
  constant`, followed by the line itself as it was written. Errors about the whole program (no `main`, too large) name no line. The
  words for all 82 errors live in `selfhost/errors.txt`, which had never been written down; `tools/gen_pcerr.py` writes them into
  `pc.p` and into the table in `selfhost/README.md`, and refuses an error that has no words. The seed grows by 7 KB.
  A name first set inside an `if` or a loop and used after it, the mistake NeOS's notes name as the one that cost most time, is now
  error 108, "this name was set inside a block that has ended: set it before the block", in place of the unknown-name error.
- **`pc` reads compact P-Type itself (the first piece of Prism).** `x = a + b * c`, `s.u32[i] += 1`, `f(x, y)`, `if a < b`, `while`,
  `if COND break`, `ret a + b` and untyped parameters no longer need `p op` and Python between a source file and its image. A new
  stage before pass 1 lowers such lines by the rules of the reference front end and leaves core lines alone: the NeOS image is byte for
  byte what it was, and both front ends lower 280 NeOS files and every example here to the same lines. An error names the input line.
  The stage is 1,900 lines of `pc.p`, written in the compact form and compiled by the compiler it is part of. The seed grows from
  91 KB to 122 KB; the fixpoint holds. `tests/test_pc_compact.py`.
- **Two faults of the reference lowering, found on the way.** `s[i + 1] += 2` with an index that is worked out stored to the wrong
  place (the value read took the index's temporary); no file here or in NeOS had such a line. And `fn h isr !hw` came out of
  `p op` as `isr:i64`.

- **`p raise`: core P-Type to the compact form.** A value made on one line and used once on the next moves into that line, `x = add x e`
  becomes `x += e`, an exit on one line, a loop that opens with an exit a `while`. The order of every load, call and store stays. `pc.p`
  raised is 13 % shorter (6,104 to 5,336 lines), and the compiler built from it writes the seed byte for byte. `tools/raise_check.py`
  raises a whole program and compares the image function by function, putting back any function whose machine code would differ.
  `compiler/praise.py`, `tests/test_raise.py`. Nothing in the repository is rewritten by it yet.

- **The charts show the faster `pc`.** All nine languages were measured again with the compiler of 31 December. The benchmarks now take
  the middle time of the rounds instead of the best, so one lucky round on a shared machine no longer moves a bar.

- **Bare-metal images up to 15 MiB of code, and 16 MiB of source.** The `target bare` layout of `pc` moved the boot tables, the stack
  and the statics from 6 MiB to 16 MiB (`0x1000000`, first static at `0x1048000`), so code may fill `0x100000`-`0xffffff`; NeOS was
  40 KB short of the old 5 MiB. `pc` now reads 16 MiB of source (it was 8), and says error 94 as soon as the code outgrows its room
  instead of at the end. An image says where its statics begin: its entry code starts with `cli` and a store to that place + 8, which
  is what NeOS reads (kernel/vm.p, tools/mkiso_image.py), so NeOS builds with this compiler and the one before. A machine needs
  10 MiB more memory for the same image.

- **A new look on GitHub.** A flat mark whose bowl holds the thirteen family colours, a header and a page for each sister language
  (`docs/family/`), and nine charts, all in light and dark. `brand/src/look/` draws every picture from `brand/family.json` and the
  measured files, so no number in a chart is typed by hand. See `brand/BRAND.md`.

- **Benchmarks against eight languages.** Go, JavaScript and Python join C, C++, Rust, Java and C#. Both compilers are measured and
  labelled: `pc` (self-hosted) and `p build` (reference). New measures: memory without the harness's own share, start-up, program size
  and a division by zero. Results in `bench/results.json`, `bench/tokens.json`, `bench/pc_history.json`.

- **Correction: tokens.** This file and the README said the compact form is a third fewer tokens than C. That counted every name, number
  and symbol as one token. With a model tokenizer (o200k_base) and each language's usual formatter it is 16 % fewer than C; Python and Go
  are shorter still. The compiler's default error messages have also grown since they were last measured: `--report min` is the short form.

- **A `target user` program may have 128 MiB of statics** (was 16). NeOS moves its apps out of the kernel (roadmap 3.3), and the Image
  Viewer, which works a photo out in its own process, needs 80 MiB. One number in `selfhost/pc.p`; the seed is rebuilt and the fixpoint
  holds. A program with more is still refused with error 94 (`tests/test_kernel_smp.py`).

- **`pc` makes faster and smaller code in six places.** A variable whose life holds no call uses the registers a call may change, also in
  a function that calls elsewhere; `if` / `break` / `end` is one jump; a function that begins with a test of its parameters returns before
  it makes a frame; sums, 32-bit rotations, the mask `0xffffffff` and stores of constants take one instruction each. Against C over the six
  programs: 1.50 to 1.40 times (SHA-256 1.81 to 1.31, sorting 1.28 to 1.15, recursion 2.96 to 2.51). `pc` itself is 7 % smaller
  (97,325 to 90,028 bytes) and the NeOS image 5.6 % smaller. The seed is rebuilt and the fixpoint holds. Change 0002 in the Studio, with its
  own test, `tests/test_pc_fast.py`.

- **`pc` turns the last self call into a loop** when its result is only added to something (also `mul`, `xor`, `or`, `and`), as the reference
  compiler already did. Recursion is 40 % faster: fib(38) takes 200 ms instead of 331. A recursion of this shape that used to run out of stack
  and trap now runs to its end; one with no other `ret`, which can never end, still traps (the NeOS kernel tests its stack check that way). The seed is rebuilt and the fixpoint holds. The first change made and proved with the Studio
  (`studio/changes/0001-*.json`), with its own test, `tests/test_pc_accum.py`.

- **P-Type Studio: see P-Type, change it and prove the change.** `p studio` opens five screens in the browser: a map of every part of both
  compilers, any function from source to machine code, the changes in progress, the speed of every version against C, and everything that was
  tried before. Agents use the same facts as JSON. `p studio prove` runs every check in one go on a private copy: protected parts, all test
  suites, the self-hosted compiler rebuilding itself, compiled programs compared byte for byte, broken and random programs, and speed.
  `p studio change` keeps the record of a change beside its code. The Studio never merges. See `docs/STUDIO.md` and `tests/test_studio.py`.
  A test file that `tests/run_all.sh` does not name now runs too.
- **`pc`: `map N` writes a map of the functions.** A top-level line `map 3` makes the self-hosted compiler write one line for each
  function, address then name, to file descriptor 3 (`pc < in.p > out.bin 3> out.map`). The compiled program is byte for byte the same
  with and without the line, and with nothing open at that descriptor no map is written. For NeOS (roadmap 5.3): the addresses of a
  kernel crash become function names. Error 87 for anything but one number from 3 to 9. Seed rebuilt, fixpoint holds; seven new
  checks in `tests/test_selfhost.py`.

- **Contract types: `time`, `conf`, `src`, `epi`, and `claim` records.** A value of one of the four can only be made by its own form
  (`time(s)`, `conf(n)`, `src(Src.told, ref)`, `epi(Epi.stated)`), is carried by typed parameters, results and struct fields, and is refused
  wherever a plain number is expected, and the other way round. A `claim` is a struct that always starts with a time, a source, a confidence
  and an epistemic status and is written only by `know`, which refuses to leave any of them out. For NeOS Engram (roadmap E.1): a value
  without a source or a confidence does not compile. The check is in the preprocessor (`compiler/pcon.py`); its output is core P-Type, so
  the verifier and the self-hosted compiler are unchanged, and every existing source lowers to the same text as before. New error code
  `E-CONTRACT`. `time`, `conf`, `epi`, `raw`, `src`, `srckind`, `srcref` can no longer be function names. See `docs/LANGUAGE.md`,
  `examples/contracts.p` and `tests/test_contracts.py` (88 checks).

- **`pc` keeps variables in registers.** The self-hosted compiler counts how often each name is used, puts the heaviest in registers, treats
  names that hold one number or one static as constants, tests loop conditions at the bottom, moves traps out of the way, divides by
  constants with a multiply and compiles short functions into the loops that call them. NeOS draws a full frame in 38 ms instead of 137 ms,
  with identical pictures, and its image is 30 % smaller. `fx.p`'s `isqrt` starts at the number's highest digit and has no digit-dependent jump.
  See `docs/OPTIMISATION.md`. The seed is rebuilt, the fixpoint holds and the reference toolchain gives the same bytes. New random tests for it
  are in `tests/test_selfhost.py`. Code that waits for a device by counting rounds of a loop now waits a third as long: measure time instead.

- **`pc`: a second static, mmio or different constant with the same name is error 22.** The later one silently took the place of the first,
  for the code before it too. NeOS had six such pairs. The same constant twice with the same value is still fine.

- **`pc`: programs with more than 512 statics.** The table of 2048 statics had a second one beside it (their kind) with 512 entries, so the
  513th stopped the compiler with an illegal instruction and no message. Both hold 2048 now; seed rebuilt, fixpoint holds.

- **Bare-metal images up to 5 MiB, and bigger compiler tables.** The x86-64 `target bare` layout moved the boot tables, the 256 KiB stack
  and the statics from 2 MiB to 6 MiB (`0x600000`, first static at `0x648000`), so code may now fill `0x100000`-`0x5fffff`
  (error 94 was at 1 MiB). The self-hosted compiler's own tables grew: 8 MiB of source and of output, 8000 functions (was 3000),
  16000 constants (4000), 2000 statics (500; the table was really 384 and overflowed silently into the next one), 64000 call sites (16000).
  Kernels must map the whole code area read-only and executable (NeOS `kernel/vm.p` does); seed rebuilt, fixpoint holds.

- **P-Type 1.2 (self-hosted `pc`): atomics and a user-mode target**, for NeOS SMP and ring-3 programs.
  - Atomics: `x = aload B I`, `astore B I V`, `x = aadd B I V`, `x = axchg B I V`, `x = acas B I EXPECT NEW`
    (8-byte words, sequentially consistent, bounds-checked, trap on a misaligned address), as in the reference language.
    They need no capability. Spinlocks and per-CPU counters in the NeOS kernel are built on them.
  - `target user` (first line of a program): writes a flat NeOS user image instead of a Linux ELF. 32-byte header
    (`NUSR`, version, code bytes, data bytes, code base `0x80_0000_0000`, data base `0x80_0010_0000`), entry at the
    code base + 32. `syscall NR a b c d e f` is `int 0x80` (same registers as Linux), `main` returning `x` is `exit(x)`,
    the stack check is rip-relative (the image lives above 4 GiB) and the limit is 56 KiB below the entry `rsp`.
  - `tests/test_kernel_smp.py`; the seed is rebuilt (fixpoint and the Python reference still agree).

- **aP-LM and aP-RX**: integer-only model runtimes in P-Type. `lib/lm.p` runs a Qwen2-architecture language model (BPE tokenizer, 4-bit weights, KV cache)
  under the self-hosted `pc`; `lib/rx.p` runs the NeOS Reflex Engine's JEPA-style model. Tools in `tools/aplm/`, tests in `tests/test_aplm.py`,
  documented in [docs/AP-LM.md](docs/AP-LM.md).
- **oP, Motion P-Type** (the thirteenth sister). Easing curves, springs and choreographies (`anim`, `track`, `play`) that compile to
  integer-only core P on `lib/op.p`. Retargeting a moving value is smooth and springs keep their velocity. `p op FILE` expands the
  sugar for the self-hosted compiler. See [docs/MOTION.md](docs/MOTION.md).
## 1.1.0 (2026-12-16)

The kernel release: what the self-hosted compiler `pc` needed so that NeOS's kernel, interrupts, memory manager,
scheduler, capabilities and IPC could all be written in P-Type (NeOS 0.2). Details in `selfhost/README.md`.

**Self-hosted compiler (`pc`, target bare)**
- **Interrupt functions.** `fn name isr !hw` and `fn name esr !hw` (the second for vectors where the CPU pushes an
  error code). The function saves every register, runs its body, restores them and returns with `iretq`;
  `ret` inside it does the same. `x = iframe` gives the address of the saved frame (r15..rax, error code, rip,
  cs, rflags, rsp, ss), so a scheduler can read and rewrite the interrupted context. Handlers cannot be called.
- **Descriptor tables and CPU state.** `lidt buf`, `lgdt buf`, `ltr sel`, `invlpg a`, `int3`, `int N`,
  `x = cr0|cr2|cr3|cr4`, `setcr0|setcr3|setcr4 v`, `x = rdmsr n`, `wrmsr n v`, `x = cpuid leaf reg`,
  `x = rflags`. All need `!hw`.
- **Memory above 4 GiB and raw frames.** `w = phys addr len` makes a bounds-checked buf over any address
  (page tables, frames above 4 GiB, interrupt frames); `x = addr buf` is the address of a buf; `x = fnaddr name`
  is a function's address (IDT gates, thread entry points); `x = dataend` is the end of the image's statics.
- **Boot information.** `x = mbinfo` and `x = mbmagic` give what the multiboot loader passed in ebx and eax.
- The function table holds 3000 functions (was 1000); signature slots unchanged.
- Four new error codes: 95 (an interrupt function takes no arguments and returns nothing), 96 (calling an interrupt
  function), 97 (`iframe` outside one), 98 (wrong arity for a hardware form).

**Seed and tests**
- `bootstrap/pc-x86_64` rebuilt; it is still a fixpoint and the Python reference running `pc.p` still reproduces it
  byte for byte. New suite `tests/test_kernel_hw.py` (boots `examples/bare/interrupts.p` in QEMU, checks the
  machine code patterns and ten rejections). 16 suites in `tests/run_all.sh`.

## 1.0.0 (2026-12-16)

The first numbered release of P-Type and its twelve sister languages.

**Language**
- **Compact P-Type.** Infix expressions (`x = a + b * c`), calls (`f(a, b)`), indexing (`s[i]`,
  `s.u32[i]`), typed buffer parameters (`t:buf64`), compound assignment (`+=` and friends),
  compact conditions (`if i * i u> n`, `while i < n`), one-line exits (`if i >= n break`), untyped
  parameters default to i64. Lowered by the preprocessor to the core form, so the verifier and
  every safety rule are unchanged. Old and new forms mix freely.
- The benchmark kernels in compact form are **33 % fewer tokens than C** and 12 % fewer characters
  (`tools/token_count.py`).
- `p version`.

**Sister languages** (from 0.9): tP, sP, xP, qP, dP, mP, nP, aP, cP, wP, uP, gP, each with its own
spectral colour. See [docs/FAMILY.md](docs/FAMILY.md).

**Compiler**
- Call-aware register split is now on by default; the accumulator rewrite assigns parameters
  directly; constant stores go straight to memory.
- New options, measured and left off: loop rotation, loop alignment, 32-byte branch padding.
- Geometric-mean gap to gcc -O2 on the six benchmark kernels: 1.44x in 0.9, **1.39x** now.

**Tests**: new `tests/test_compact.py` (860 randomised checks against an independent model of the
arithmetic). 15 suites in `tests/run_all.sh`.

## 0.9 (merged 2026-12-16)

The P-Type family: tP, sP, qP, xP syntax; mP, nP, aP, cP, wP, uP libraries; spectral marks;
accumulator recursion, fused loop exits, register sharing.

## Unreleased
- `lib/fx.p`: the FXA and FXB scratch buffers grow from 4 MiB to 9 MiB so a panel can cover a full 1920x1080 frame (needed by the NeOS shell, which blurs maximised windows). Golden frame unchanged.
