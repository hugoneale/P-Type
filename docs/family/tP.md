<picture><source media="(prefers-color-scheme: dark)" srcset="../look/family/tP-dark.png"><img src="../look/family/tP-light.png" alt="Test P-Type: Tests, fuzzing and benchmarks next to the code" width="100%"></picture>

<p align="center"><a href="uP.md">← User</a> &nbsp;·&nbsp; <a href="../FAMILY.md">All languages</a> &nbsp;·&nbsp; <a href="../../README.md">P-Type</a> &nbsp;·&nbsp; <a href="xP.md">Shell →</a></p>

Tests, fuzz targets and benchmarks written next to the code they check.

```text
test gcd_known
  g = call gcd 48 18
  expect eq g 6
endtest

fuzz mix 2000          ; 2,000 inputs, VM and native code must agree on every one
bench mix_1m           ; timed natively, best of 5
  ...
endbench
```

`bin/p test FILE [--bench]` runs every test twice, in the VM and as native code, each in its own
process. A fuzz target is run with edge values and random values, and the VM and the native
code must give the same answer or trap the same way. A trap counts as a failure. The exit code
is 1 if anything failed, so it drops straight into CI. Example:
[`examples/family/tp.p`](../../examples/family/tp.p).

## Use it

```sh
bin/p test examples/family/tp.p --bench
```

| | |
|---|---|
| Kind | Syntax |
| Lives in | [`examples/family/tp.p`](../../examples/family/tp.p) |
| Checked by | `tests/test_family.py` |
