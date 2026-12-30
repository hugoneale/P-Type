<picture><source media="(prefers-color-scheme: dark)" srcset="../look/family/cP-dark.png"><img src="../look/family/cP-light.png" alt="Compute P-Type: Numeric kernels, SIMD and parallel work" width="100%"></picture>

<p align="center"><a href="oP.md">← Motion</a> &nbsp;·&nbsp; <a href="../FAMILY.md">All languages</a> &nbsp;·&nbsp; <a href="../../README.md">P-Type</a> &nbsp;·&nbsp; <a href="mP.md">Media →</a></p>

Dense numeric kernels: dot product, axpy, prefix sum, element-wise add and a three-tap stencil,
in [`lib/cp.p`](../../lib/cp.p). For more speed, the Python back ends offer the bulk SIMD forms
(`vadd32` and friends) and threads (`spawn`/`join`, see [`examples/p7.p`](../../examples/p7.p)).

```text
d = call cp_dot a b 16          ; dot product
call cp_axpy a b 32768 16       ; a = a + 0.5 * b
s = call cp_scan b 16           ; running sum, returns the total
call cp_smooth o a 8            ; three-tap smoothing
```

## Use it

```sh
cat lib/cp.p yours.p | bin/pc > yours
```

| | |
|---|---|
| Kind | Library |
| Lives in | [`lib/cp.p`](../../lib/cp.p) |
| Checked by | [`lib_tests.p`](../../examples/family/lib_tests.p) |
