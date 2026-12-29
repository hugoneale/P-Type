<picture><source media="(prefers-color-scheme: dark)" srcset="../look/family/aP-dark.png"><img src="../look/family/aP-light.png" alt="AI P-Type: Inference with shape-checked fixed-point tensors" width="100%"></picture>

<p align="center"><a href="gP.md">← General</a> &nbsp;·&nbsp; <a href="../FAMILY.md">All languages</a> &nbsp;·&nbsp; <a href="../../README.md">P-Type</a> &nbsp;·&nbsp; <a href="dP.md">Design →</a></p>

Inference with fixed-point tensors (Q16.16) whose shapes are checked on every operation.
[`lib/ap.p`](../../lib/ap.p) has `ap_matmul`, `ap_bias`, `ap_relu` and `ap_argmax`. A matrix
multiply with mismatched shapes traps, in the VM and natively, instead of reading the wrong
memory. [`examples/family/xor.p`](../../examples/family/xor.p) is a two-layer network that computes
XOR exactly.

```text
call ap_matmul x w1 h      ; shapes are checked: a mismatch traps
call ap_bias h b1
call ap_relu h
call ap_matmul h w2 y
```

## Language models

[`lib/lm.p`](../../lib/lm.p) runs a Qwen2-architecture language model with 4-bit weights, and [`lib/rx.p`](../../lib/rx.p) runs the NeOS Reflex
Engine's JEPA-style model. Both use integers only, so the self-hosted compiler builds them. See [AP-LM.md](../AP-LM.md).

## Use it

```sh
cat lib/ap.p examples/family/xor.p | bin/pc > xor
```

| | |
|---|---|
| Kind | Library |
| Lives in | [`lib/ap.p`](../../lib/ap.p) |
| Checked by | `tests/test_family.py`, `tests/test_aplm.py` |
