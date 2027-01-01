# Benchmarks

Six programs in nine languages, written to the same plan and checked to give **identical results**, and a tenth language,
[Rattle](#rattle), where it could be measured. Everything here comes from the files in [`bench/`](../bench) and can be run again. P-Type does not win everything, and the charts show where.

<picture><source media="(prefers-color-scheme: dark)" srcset="look/charts/overview-dark.png"><img src="look/charts/overview-light.png" alt="P-Type beside nine other languages on six measures" width="100%"></picture>

## Speed

<picture><source media="(prefers-color-scheme: dark)" srcset="look/charts/speed-overall-dark.png"><img src="look/charts/speed-overall-light.png" alt="Geometric mean run time relative to C" width="100%"></picture>

<picture><source media="(prefers-color-scheme: dark)" srcset="look/charts/speed-dark.png"><img src="look/charts/speed-light.png" alt="Run time relative to C on each of the six tasks" width="100%"></picture>

Milliseconds, the middle time of 15 rounds (Python: 2):

| language | hash | fib | sieve | SHA-256 | quicksort | matrix | mean, C = 1 |
|---|--:|--:|--:|--:|--:|--:|--:|
| C | 327 | 73 | 477 | 141 | 174 | 57 | 1.00× |
| C++ | 327 | 72 | 454 | 143 | 177 | 57 | 0.99× |
| Rust | 327 | 111 | 485 | 141 | 186 | 56 | 1.08× |
| Go | 328 | 215 | 494 | 189 | 192 | 89 | 1.38× |
| Java | 333 | 176 | 514 | 233 | 222 | 78 | 1.40× |
| C# | 330 | 228 | 529 | 182 | 273 | 94 | 1.51× |
| JavaScript | 1,899 | 422 | 568 | 680 | 298 | 280 | 3.43× |
| Python | 25,249 | 5,285 | 6,468 | 84,188 | 4,848 | 10,532 | 78.43× |
| **P-Type, `pc`** | 343 | 147 | 523 | 220 | 202 | 90 | 1.37× |
| **P-Type, `p build`** | 344 | 210 | 533 | 295 | 202 | 96 | 1.55× |

P-Type has two compilers. `pc` is written in P-Type and builds NeOS. `p build` is the optimising reference compiler,
written in Python. Both compile [the same source](../bench/ptype/kernels.p) here.

**Where P-Type is slower, and why**

| task | cause | what would fix it |
|---|---|---|
| recursion | a stack check and register saves on every call that calls again | check once per chain of calls, inline the recursion |
| SHA-256 | more live values than registers, so some go to memory | better spilling and rematerialisation |
| matrix | no unrolling or SIMD in ordinary loops | unroll, then vector operations |

What was tried, kept and rejected is in [OPTIMISATION.md](OPTIMISATION.md).

<picture><source media="(prefers-color-scheme: dark)" srcset="look/charts/progress-dark.png"><img src="look/charts/progress-light.png" alt="The self-hosted compiler since 22 December" width="100%"></picture>

## Tokens

<picture><source media="(prefers-color-scheme: dark)" srcset="look/charts/tokens-dark.png"><img src="look/charts/tokens-light.png" alt="Average model tokens for each language and each task" width="100%"></picture>

P-Type needs 16 % fewer tokens than C for the same work, and more than Python and Go.

<picture><source media="(prefers-color-scheme: dark)" srcset="look/charts/mistakes-dark.png"><img src="look/charts/mistakes-light.png" alt="Average tokens of compiler output for one mistake" width="100%"></picture>

## Memory

<picture><source media="(prefers-color-scheme: dark)" srcset="look/charts/memory-dark.png"><img src="look/charts/memory-light.png" alt="Memory at rest and while sorting two million numbers" width="100%"></picture>

A P-Type program has no runtime and no garbage collector, so its memory is its data. The other side of that: there is
no general heap either. A program reserves buffers and divides them with `std.arena` and `std.vec`.

## Start-up and size

<picture><source media="(prefers-color-scheme: dark)" srcset="look/charts/footprint-dark.png"><img src="look/charts/footprint-light.png" alt="Start-up time and program size" width="100%"></picture>

## Safety

<picture><source media="(prefers-color-scheme: dark)" srcset="look/charts/safety-dark.png"><img src="look/charts/safety-light.png" alt="What nine languages do on four mistakes" width="100%"></picture>

## Rattle

[Rattle](https://github.com/anthropics/rattle) is Anthropic's Rust-like language for programs with machine-checked proofs, published as a
research preview on 17 December 2026. It is in the charts where it could be measured.

| measure | Rattle |
|---|---|
| tokens, without proofs | 171 a task, the same as Rust: its Rust dialect takes the [Rust programs](../bench/rust/bench.rs) unchanged, and all six give the right answers ([check](../bench/rattle/check.py)) |
| tokens, with proofs | its own 156 proved test programs hold 5.3 tokens of specification and proof for each token of code; its zlib holds 4.2 and its ray tracer 9.3 ([count](../bench/rattle/proofs.json)) |
| run time, memory, start-up, program size, messages, mistakes | not measured |

**Why not.** There is no compiler to download. Building it takes four to six hours on 12 cores and 32 GB of memory, by its own
instructions, and the test machine has 4 cores and 16 GB. The small first compiler in its build does run here, and that is what checked the
six programs, but its code is not optimised, so its times would be unfair to Rattle. No number is estimated.

**What to keep in mind.** The two languages make a different promise. Rattle proves, before a program runs, that it keeps its contracts and
never misuses memory, and the proofs are most of the writing. P-Type checks while it runs and stops the program. Anthropic reports a proved zlib 1.5 times as
fast as libdeflate; that is another test than these six, so it has no bar here.

## Method

- **Tasks.** FNV-1a over 64 MiB, four times; recursive fib(38); primes below 50 million; SHA-256 over 32 MiB; quicksort of
  2 million 64-bit numbers; 384 × 384 matrix multiply in 64-bit integers. Only the task is timed, not filling the data.
- **Machine.** Intel(R) Xeon(R) Processor @ 2.60GHz, 4 cores, a shared cloud machine, 2026-12-31. Expect a few percent of noise.
  Absolute times differ from machine to machine; the ratios move less, but they do move.
- **Rounds.** Interleaved, so every language meets the same load. The middle time (the median) counts, because on a shared
  machine one lucky round can be 15 % faster than the rest. The best times are in `bench/results.json` too.
- **Compilers.** gcc (Ubuntu 13.3.0-6ubuntu2~24.04.2) 13.3.0 -O2; rustc 1.100.1 (20ddd0171 2026-11-25) -O; go1.27.5 linux/amd64; openjdk 21.0.13.1 2026-11-17; .NET 8.0.134 Release; Node v22.24.0; Python 3.13.18; P-Type 1.1.0, compiler commit 1841dd0. Today's `pc` compiles the six programs to the same bytes as that one.
- **Memory** is the peak the kernel records for the whole process, started from a tiny launcher so nothing is inherited.
- **Tokens** cover the timed code only, laid out by each language's usual formatter. The SHA-256 tables are left out everywhere.
- **Fairness.** Go, JavaScript, Python and P-Type keep one repeated SHA-256 term in a variable where the others write it out, worth
  about 1 % of a token count. These are plain versions, not expert tuning, and no language uses SIMD by hand or a library for the task. In
  Python, NumPy would be far faster on the matrix. JavaScript splits 64-bit numbers by hand, because BigInt is slower still.

```sh
sh bench/build.sh /tmp/sb                     # gcc, g++, rustc, go, javac, dotnet, node, python3
python3 bench/run_shootout.py /tmp/sb         # speed, memory, start-up, size, safety (15 minutes)
python3 tools/bench_pc_history.py             # pc since 22 December
python3 tools/token_count.py                  # tokens
python3 bench/rattle/check.py ../rattle       # the six programs in Rattle (needs its source, and AnTT built)
python3 tools/errors/run.py                   # compiler output for four mistakes
node brand/src/look/charts.mjs                # draw every chart again
```
