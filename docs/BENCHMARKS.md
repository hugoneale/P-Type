# Benchmarks

Six programs in nine languages, written to the same plan and checked to give **identical results**. Everything here
comes from the files in [`bench/`](../bench) and can be run again. P-Type does not win everything, and the charts show where.

<picture><source media="(prefers-color-scheme: dark)" srcset="look/charts/overview-dark.png"><img src="look/charts/overview-light.png" alt="P-Type beside eight major languages on six measures" width="100%"></picture>

## Speed

<picture><source media="(prefers-color-scheme: dark)" srcset="look/charts/speed-overall-dark.png"><img src="look/charts/speed-overall-light.png" alt="Geometric mean run time relative to C" width="100%"></picture>

<picture><source media="(prefers-color-scheme: dark)" srcset="look/charts/speed-dark.png"><img src="look/charts/speed-light.png" alt="Run time relative to C on each of the six tasks" width="100%"></picture>

Milliseconds, best of 15 rounds (Python: 2):

| language | hash | fib | sieve | SHA-256 | quicksort | matrix | mean, C = 1 |
|---|--:|--:|--:|--:|--:|--:|--:|
| C | 293 | 53 | 269 | 112 | 149 | 46 | 1.00× |
| C++ | 294 | 52 | 278 | 115 | 155 | 45 | 1.01× |
| Rust | 293 | 89 | 284 | 111 | 157 | 49 | 1.12× |
| Go | 295 | 152 | 314 | 125 | 157 | 58 | 1.31× |
| Java | 300 | 124 | 280 | 185 | 186 | 65 | 1.39× |
| C# | 297 | 177 | 320 | 139 | 238 | 64 | 1.50× |
| JavaScript | 1,508 | 298 | 350 | 457 | 246 | 180 | 3.16× |
| Python | 17,041 | 3,254 | 4,362 | 56,712 | 3,175 | 8,206 | 69.43× |
| **P-Type, `pc`** | 294 | 135 | 338 | 196 | 212 | 64 | 1.49× |
| **P-Type, `p build`** | 292 | 170 | 328 | 207 | 167 | 70 | 1.52× |

P-Type has two compilers. `pc` is written in P-Type and builds NeOS. `p build` is the optimising reference compiler,
written in Python. Both compile [the same source](../bench/ptype/kernels.p) here.

**Where P-Type is slower, and why**

| task | cause | what would fix it |
|---|---|---|
| recursion | a stack check and register saves on every call that is not the last one | check once per chain of calls, inline the recursion |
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

## Method

- **Tasks.** FNV-1a over 64 MiB, four times; recursive fib(38); primes below 50 million; SHA-256 over 32 MiB; quicksort of
  2 million 64-bit numbers; 384 × 384 matrix multiply in 64-bit integers. Only the task is timed, not filling the data.
- **Machine.** Intel(R) Xeon(R) Processor @ 2.30GHz, 4 cores, a shared cloud machine, 2026-12-29. Expect a few percent of noise.
  Absolute times differ from machine to machine; the ratios move less, but they do move.
- **Rounds.** Interleaved, so every language meets the same load. The best time counts.
- **Compilers.** gcc (Ubuntu 13.3.0-6ubuntu2~24.04.2) 13.3.0 -O2; rustc 1.100.1 (20ddd0171 2026-11-25) -O; go1.27.5 linux/amd64; openjdk 21.0.13.1 2026-11-17; .NET 8.0.134 Release; Node v22.24.0; Python 3.13.18; P-Type 1.1.0, compiler commit 5fcf88d.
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
python3 tools/errors/run.py                   # compiler output for four mistakes
node brand/src/look/charts.mjs                # draw every chart again
```
