<picture><source media="(prefers-color-scheme: dark)" srcset="../look/family/dP-dark.png"><img src="../look/family/dP-light.png" alt="Design P-Type: Interfaces, glass, frost, Aero, liquid glass and light" width="100%"></picture>

<p align="center"><a href="aP.md">← AI</a> &nbsp;·&nbsp; <a href="../FAMILY.md">All languages</a> &nbsp;·&nbsp; <a href="../../README.md">P-Type</a> &nbsp;·&nbsp; <a href="oP.md">Motion →</a></p>

Interfaces, glass, frost, Aero, liquid glass and caustic light. dP pages compile to HTML and CSS
(`bin/p dp`), and the same materials are drawn natively by [`lib/fx.p`](../../lib/fx.p), the renderer
written in P-Type, from the first frame of boot. See [dP.md](../dP.md) and
[dP-effects.md](../dP-effects.md).

```text
state count = 0

.card { material: frost; radius: 16; padding: 20 }

view {
  col.card {
    text "Clicked {count} times"
    button "+1" on click { count += 1 }
  }
}
```

![Aero glass, frost, blur, liquid glass and caustic light, drawn by P-Type](../img/dp-effects.gif)

Every pixel above is computed by `lib/fx.p` on the processor, with no GPU and no floating point.

## Use it

```sh
bin/p dp examples/dp/counter.dp -o counter.html
```

| | |
|---|---|
| Kind | Syntax and library |
| Lives in | [`lib/fx.p`](../../lib/fx.p), [`compiler/dp.py`](../../compiler/dp.py) |
| Checked by | `tests/test_dp.py`, `tests/test_fx.py` |
