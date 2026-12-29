<picture><source media="(prefers-color-scheme: dark)" srcset="../look/family/oP-dark.png"><img src="../look/family/oP-light.png" alt="Motion P-Type: Fluid animation: easing, springs and choreographies that retarget smoothly" width="100%"></picture>

<p align="center"><a href="dP.md">← Design</a> &nbsp;·&nbsp; <a href="../FAMILY.md">All languages</a> &nbsp;·&nbsp; <a href="../../README.md">P-Type</a> &nbsp;·&nbsp; <a href="cP.md">Compute →</a></p>

Fluid animation: easing curves, springs and choreographies, all integer maths so they run in a kernel.

```text
use motion
spring snappy stiffness 220 damping 26
anim open_window y0
  track win_y from y0 to 0 spring snappy
  track win_a from 0 to 255 ease out_cubic 220
endanim
play open_window now 80
```

A track with no `from` starts from where the value is now, and a spring keeps its velocity when it is retargeted, so a
change of mind turns round smoothly. Time is passed in (`tick now`), so animations are deterministic and testable. Full
reference: [`MOTION.md`](../MOTION.md). Example: [`examples/family/op.p`](../../examples/family/op.p).

## Use it

```sh
bin/p test examples/family/op.p
```

| | |
|---|---|
| Kind | Syntax and library |
| Lives in | [`lib/op.p`](../../lib/op.p) |
| Checked by | `tests/test_motion.py` |
