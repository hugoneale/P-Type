<picture><source media="(prefers-color-scheme: dark)" srcset="docs/look/banner-dark.png"><img src="docs/look/banner-light.png" alt="P-Type: a systems language that checks every memory access and ships as one small program" width="100%"></picture>

<p align="center">
<a href="CHANGELOG.md"><img src="https://img.shields.io/badge/release-1.1.0-0B84AE?style=flat-square&labelColor=30363D" alt="release 1.1.0"></a>
<a href="tests/run_all.sh"><img src="https://img.shields.io/badge/test_suites-30-147A4B?style=flat-square&labelColor=30363D" alt="30 test suites"></a>
<img src="https://img.shields.io/badge/targets-x86--64_%C2%B7_AArch64_%C2%B7_RISC--V_%C2%B7_bare_metal-4A5568?style=flat-square&labelColor=30363D" alt="targets: x86-64, AArch64, RISC-V and bare metal">
<a href="LICENSE"><img src="https://img.shields.io/badge/licence-MIT-4A5568?style=flat-square&labelColor=30363D" alt="MIT licence"></a>
</p>

<p align="center">
<a href="#install">Install</a> &nbsp;·&nbsp;
<a href="#how-it-compares">How it compares</a> &nbsp;·&nbsp;
<a href="#a-quick-tour">Tour</a> &nbsp;·&nbsp;
<a href="#the-family">Family</a> &nbsp;·&nbsp;
<a href="#safety">Safety</a> &nbsp;·&nbsp;
<a href="#documentation">Docs</a>
</p>

P-Type compiles to native code for x86-64, AArch64 and RISC-V, and to kernels that boot. Every program passes a
**verifier** first: memory is bounds-checked, nothing is undefined, and a function reaches the outside world only
through the **capabilities** it declares. The compiler is written in P-Type and rebuilds itself byte for byte.

```text
fn fnv s:buf h -> i64
  for i 0 len(s)
    h = (h ^ s[i]) * 0x100000001b3
  end
  ret h
endfn
```

## How it compares

<picture><source media="(prefers-color-scheme: dark)" srcset="docs/look/charts/overview-dark.png"><img src="docs/look/charts/overview-light.png" alt="P-Type beside C, C++, Rust, Go, Java, C#, JavaScript, Python and Rattle: tokens, run time, memory, start-up, program size and compiler output" width="100%"></picture>

| | P-Type | in context |
|---|---|---|
| **Memory at rest** | 0.6 MB | C 1.2, Go 1.9, Python 12, Java 39 |
| **Program size** | 8 KB, stands alone | the same in static C is 711 KB, in Go 1.5 MB |
| **Start-up** | 0.2 ms | C 1.1, Python 18, Java 34 |
| **Tokens to write it** | 157 a task | 16 % fewer than C. Python (135) and Go (154) need fewer |
| **Tokens to read an error** | 22 with `--report min` | Go 19, C# 29, rustc 43, gcc 53, each in its shortest setting. In full, P-Type prints 103 |
| **Speed** | 1.37× the time of C | 1.55× with the reference compiler. C, C++ and Rust are faster, Go (1.38×) and Java (1.40×) are level |

**P-Type does not beat C on speed.** It comes closest on hashing (1.05×) and is furthest behind on deep recursion (2.01×). Every chart, the
method and the raw numbers are in [docs/BENCHMARKS.md](docs/BENCHMARKS.md).

[Rattle](https://github.com/anthropics/rattle), Anthropic's new language for proved programs, is in the charts too. Its source could be
counted but not timed: [what was measured and what was not](docs/BENCHMARKS.md#rattle).

## Install

P-Type needs Linux on x86-64 for native code, and Python 3.11 or later for the reference toolchain. There is nothing to build.

```sh
git clone https://github.com/hugoneale/P-Type.git && cd P-Type
bin/p version                        # P-Type 1.1.0
bin/p run examples/core.p fib 30     # compile and run
tests/run_all.sh                     # every test
```

Optional: `qemu-user` and a cross gcc for the AArch64 and RISC-V tests, `qemu-system-x86_64` for the boot tests, node
and Chromium for the dP browser tests.

## A quick tour

**Functions and expressions.** Parameters without a type are 64-bit integers. Arithmetic wraps;
division by zero traps.

```text
fn gcd a b -> i64
  while b != 0
    t = urem(a, b)
    a = b
    b = t
  end
  ret a
endfn
```

**Buffers.** A `buf` is a pointer and a length that cannot be separated. `s[i]` reads a byte;
`buf16`, `buf32` and `buf64` set the element width. Every access is checked, and the optimiser
removes the checks it can prove.

```text
fn sum t:buf64 -> i64
  s = 0
  for i 0 len(t)>>3
    s += t[i]
  end
  ret s
endfn
```

**Capabilities and hardware.** A function that touches the outside world says so, and its callers
must too. Device registers are declared once and every access is checked against the map.

```text
device COM1 port 0x3f8
  reg DATA 0 1
  reg LSR 5 1 ro
end

fn uart_put c !hw
  loop
    s = rd COM1.LSR
    if s & 0x20 != 0 break
  end
  wr COM1.DATA c
endfn
```

**Tests next to the code.** `bin/p test` runs each test in the VM and as native code, and fuzz
targets must agree on every input.

```text
test gcd_known
  expect gcd(48, 18) == 6
endtest
fuzz gcd 500
```

Every compact line lowers to the one-operation-per-line core form that the verifier reads, so
both forms mix freely. The full grammar is in [docs/LANGUAGE.md](docs/LANGUAGE.md), and
[docs/AI-PROMPT.md](docs/AI-PROMPT.md) is the one-page brief for a model.

## The family

Thirteen sister languages share one compiler, one verifier and one binary format, so a driver in sP, a test in tP and
a model in aP link together with no glue. Pick one to see what it does.

<p align="center">
<a href="docs/LANGUAGE.md"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/look/family/tile-P-dark.png"><img src="docs/look/family/tile-P-light.png" alt="P-Type Core" width="19%"></picture></a>
<a href="docs/family/cP.md"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/look/family/tile-cP-dark.png"><img src="docs/look/family/tile-cP-light.png" alt="Compute P-Type" width="19%"></picture></a>
<a href="docs/family/mP.md"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/look/family/tile-mP-dark.png"><img src="docs/look/family/tile-mP-light.png" alt="Media P-Type" width="19%"></picture></a>
<a href="docs/family/sP.md"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/look/family/tile-sP-dark.png"><img src="docs/look/family/tile-sP-light.png" alt="System P-Type" width="19%"></picture></a>
<a href="docs/family/qP.md"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/look/family/tile-qP-dark.png"><img src="docs/look/family/tile-qP-light.png" alt="Query P-Type" width="19%"></picture></a>
</p>
<p align="center">
<a href="docs/family/uP.md"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/look/family/tile-uP-dark.png"><img src="docs/look/family/tile-uP-light.png" alt="User P-Type" width="19%"></picture></a>
<a href="docs/family/tP.md"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/look/family/tile-tP-dark.png"><img src="docs/look/family/tile-tP-light.png" alt="Test P-Type" width="19%"></picture></a>
<a href="docs/family/xP.md"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/look/family/tile-xP-dark.png"><img src="docs/look/family/tile-xP-light.png" alt="Shell P-Type" width="19%"></picture></a>
<a href="docs/family/wP.md"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/look/family/tile-wP-dark.png"><img src="docs/look/family/tile-wP-light.png" alt="Web P-Type" width="19%"></picture></a>
<a href="docs/family/nP.md"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/look/family/tile-nP-dark.png"><img src="docs/look/family/tile-nP-light.png" alt="Network P-Type" width="19%"></picture></a>
</p>
<p align="center">
<a href="docs/family/gP.md"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/look/family/tile-gP-dark.png"><img src="docs/look/family/tile-gP-light.png" alt="General P-Type" width="19%"></picture></a>
<a href="docs/family/aP.md"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/look/family/tile-aP-dark.png"><img src="docs/look/family/tile-aP-light.png" alt="AI P-Type" width="19%"></picture></a>
<a href="docs/family/dP.md"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/look/family/tile-dP-dark.png"><img src="docs/look/family/tile-dP-light.png" alt="Design P-Type" width="19%"></picture></a>
<a href="docs/family/oP.md"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/look/family/tile-oP-dark.png"><img src="docs/look/family/tile-oP-light.png" alt="Motion P-Type" width="19%"></picture></a>
<a href="docs/FAMILY.md#planned-not-built"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/look/family/tile-planned-dark.png"><img src="docs/look/family/tile-planned-light.png" alt="Eight more languages, planned" width="19%"></picture></a>
</p>

## Safety

<picture><source media="(prefers-color-scheme: dark)" srcset="docs/look/charts/safety-dark.png"><img src="docs/look/charts/safety-light.png" alt="What nine languages do on an out-of-bounds read, endless recursion and a division by zero" width="100%"></picture>

- **One trust gate.** The verifier checks types, bounds, scopes and capabilities, and runs again when a binary loads.
- **Nothing undefined.** Out-of-bounds access, division by zero and stack exhaustion trap. Arithmetic wraps.
- **Capabilities.** `!os`, `!hw` and `!thread` are declared, and a caller must hold every capability of its callees.
- **Typed hardware and tensors.** sP refuses a write to a read-only register at compile time; aP traps on a mismatched matrix shape.
- **Tested hard.** 30 suites, differential tests between the VM and the native back ends, and a stress run with
  millions of hostile inputs. See [docs/SECURITY.md](docs/SECURITY.md).

## Self-hosting

```sh
bin/pc < selfhost/pc.p > pc2       # the compiler, written in P-Type, compiling itself
cmp bootstrap/pc-x86_64 pc2        # identical
bin/pc < examples/bare/hello_kernel.p > hello.bin
qemu-system-x86_64 -kernel hello.bin
```

[`selfhost/pc.p`](selfhost/) turns core and compact P-Type straight into x86-64 machine code: a Linux program, or a kernel that
builds its own page tables and enters long mode. It is 169 KB, and there is no C, assembler, linker or Python in its
path. The Python reference toolchain produces the same compiler, byte for byte, so each checks the other.

<picture><source media="(prefers-color-scheme: dark)" srcset="docs/look/charts/progress-dark.png"><img src="docs/look/charts/progress-light.png" alt="The self-hosted compiler since 22 December, relative to C" width="100%"></picture>

## Two compilers

| | `bin/pc`, self-hosted | `bin/p`, reference |
|---|---|---|
| Written in | P-Type | Python |
| Reads | core and compact P-Type, texts, floats, bulk vectors | everything: structs, modules, macros and every sister too |
| Targets | x86-64 Linux, bare metal, NeOS programs | x86-64, AArch64, RISC-V, portable |
| Speed of its output | 1.37× the time of C | 1.55× the time of C |
| Used for | NeOS | development, tests, other processors |

Both compile the same source for the results above. The Python front end lowers structs, modules and the sisters to core
P-Type with `bin/p op FILE`, so `pc` can build those too.

## Toolchain

| command | does |
|---|---|
| `bin/p check FILE [--json]` | preprocess and verify; `--json` gives machine-readable diagnostics |
| `bin/p run FILE FN ARGS` | run natively (VM elsewhere) |
| `bin/p build FILE -o OUT --target T` | `x86_64`, `aarch64`, `riscv64` or `portable` |
| `bin/p test FILE [--bench]` | tP tests, fuzz targets and benchmarks |
| `bin/p x SCRIPT.xp` | run an xP script |
| `bin/p dp FILE.dp -o page.html` | render a dP design |
| `bin/p tune FILE FN SPEC` | evolve per-function compiler settings against measured time |
| `bin/p studio` | see P-Type, change it and prove the change, in the browser |
| `bin/p explain CODE` | explain an error code and its usual fixes |
| `bin/pc` | the self-hosted compiler (core and compact P-Type, x86-64) |

## Documentation

| | |
|---|---|
| [Language reference](docs/LANGUAGE.md) | the core form, compact P-Type and every construct |
| [Guide](docs/GUIDE.md) | writing your first programs |
| [The family](docs/FAMILY.md) | a page for each of the thirteen sister languages |
| [AI brief](docs/AI-PROMPT.md) | the one page a model needs |
| [Standard library](docs/STDLIB.md) | `std/` |
| [dP](docs/dP.md) and [effects](docs/dP-effects.md) | the design language |
| [Self-hosting](selfhost/README.md) | the compiler written in P-Type |
| [Security](docs/SECURITY.md) | the safety model and how it is tested |
| [Benchmarks](docs/BENCHMARKS.md) and [optimisation](docs/OPTIMISATION.md) | every measurement, and what was tried |
| [P-Type Studio](docs/STUDIO.md) | the map, the functions, the proof and the scoreboard |
| [Errors](docs/ERRORS.md) | diagnostics and error codes |
| [Brand](brand/BRAND.md) | the mark, the colours and the charts |

## Not yet

- The self-hosted compiler has no structs, modules, macros or sister languages yet. The Python toolchain handles those.
- Eight specialist extensions are planned, not built.
- No GPU back end, heap allocator or raw pointers, and no formal proof of the verifier.
- Not measured: how often a model writes correct P-Type the first time.

## Built for NeOS

P-Type is the language of **NeOS**, an operating system written from the boot loader up in P-Type and its sister
languages. Its needs set the roadmap: [docs/NEOS.md](docs/NEOS.md).

## Licence

MIT. See [LICENSE](LICENSE).
