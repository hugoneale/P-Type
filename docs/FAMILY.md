# The P-Type family

P-Type is one language with thirteen sisters. Each sister is a front end for one kind of work, and all of them
compile to the same verified P-Type binary. A test in tP, a driver in sP and a model in aP link together, run
under the same verifier and the same capability rules, and need no glue code between them.

<p align="center">
<a href="LANGUAGE.md"><picture><source media="(prefers-color-scheme: dark)" srcset="look/family/tile-P-dark.png"><img src="look/family/tile-P-light.png" alt="P-Type Core" width="19%"></picture></a>
<a href="family/cP.md"><picture><source media="(prefers-color-scheme: dark)" srcset="look/family/tile-cP-dark.png"><img src="look/family/tile-cP-light.png" alt="Compute P-Type" width="19%"></picture></a>
<a href="family/mP.md"><picture><source media="(prefers-color-scheme: dark)" srcset="look/family/tile-mP-dark.png"><img src="look/family/tile-mP-light.png" alt="Media P-Type" width="19%"></picture></a>
<a href="family/sP.md"><picture><source media="(prefers-color-scheme: dark)" srcset="look/family/tile-sP-dark.png"><img src="look/family/tile-sP-light.png" alt="System P-Type" width="19%"></picture></a>
<a href="family/qP.md"><picture><source media="(prefers-color-scheme: dark)" srcset="look/family/tile-qP-dark.png"><img src="look/family/tile-qP-light.png" alt="Query P-Type" width="19%"></picture></a>
</p>
<p align="center">
<a href="family/uP.md"><picture><source media="(prefers-color-scheme: dark)" srcset="look/family/tile-uP-dark.png"><img src="look/family/tile-uP-light.png" alt="User P-Type" width="19%"></picture></a>
<a href="family/tP.md"><picture><source media="(prefers-color-scheme: dark)" srcset="look/family/tile-tP-dark.png"><img src="look/family/tile-tP-light.png" alt="Test P-Type" width="19%"></picture></a>
<a href="family/xP.md"><picture><source media="(prefers-color-scheme: dark)" srcset="look/family/tile-xP-dark.png"><img src="look/family/tile-xP-light.png" alt="Shell P-Type" width="19%"></picture></a>
<a href="family/wP.md"><picture><source media="(prefers-color-scheme: dark)" srcset="look/family/tile-wP-dark.png"><img src="look/family/tile-wP-light.png" alt="Web P-Type" width="19%"></picture></a>
<a href="family/nP.md"><picture><source media="(prefers-color-scheme: dark)" srcset="look/family/tile-nP-dark.png"><img src="look/family/tile-nP-light.png" alt="Network P-Type" width="19%"></picture></a>
</p>
<p align="center">
<a href="family/gP.md"><picture><source media="(prefers-color-scheme: dark)" srcset="look/family/tile-gP-dark.png"><img src="look/family/tile-gP-light.png" alt="General P-Type" width="19%"></picture></a>
<a href="family/aP.md"><picture><source media="(prefers-color-scheme: dark)" srcset="look/family/tile-aP-dark.png"><img src="look/family/tile-aP-light.png" alt="AI P-Type" width="19%"></picture></a>
<a href="family/dP.md"><picture><source media="(prefers-color-scheme: dark)" srcset="look/family/tile-dP-dark.png"><img src="look/family/tile-dP-light.png" alt="Design P-Type" width="19%"></picture></a>
<a href="family/oP.md"><picture><source media="(prefers-color-scheme: dark)" srcset="look/family/tile-oP-dark.png"><img src="look/family/tile-oP-light.png" alt="Motion P-Type" width="19%"></picture></a>
<a href="#planned-not-built"><picture><source media="(prefers-color-scheme: dark)" srcset="look/family/tile-planned-dark.png"><img src="look/family/tile-planned-light.png" alt="Eight more languages, planned" width="19%"></picture></a>
</p>

| | language | for | kind |
|---|---|---|---|
| [cP](family/cP.md) | Compute | Numeric kernels, SIMD and parallel work | Library |
| [mP](family/mP.md) | Media | Sound synthesis, mixing and media files | Library |
| [sP](family/sP.md) | System | Kernels and drivers: typed device maps and registers | Syntax |
| [qP](family/qP.md) | Query | Queries over structured data, compiled to one loop | Syntax |
| [uP](family/uP.md) | User | App lifecycle and user-facing workflow | Library |
| [tP](family/tP.md) | Test | Tests, fuzzing and benchmarks next to the code | Syntax |
| [xP](family/xP.md) | Shell | Scripts and automation without the ceremony | Syntax |
| [wP](family/wP.md) | Web | HTTP and the web: parse, respond, publish dP pages | Library |
| [nP](family/nP.md) | Network | Packets, checksums and protocols | Library |
| [gP](family/gP.md) | General | General-purpose apps on the standard library | Library |
| [aP](family/aP.md) | AI | Inference with shape-checked fixed-point tensors | Library |
| [dP](family/dP.md) | Design | Interfaces, glass, frost, Aero, liquid glass and light | Syntax and library |
| [oP](family/oP.md) | Motion | Fluid animation: easing, springs and choreographies that retarget smoothly | Syntax and library |

## Two kinds of sister

- **Syntax.** The preprocessor turns it into plain P-Type before the verifier sees it, so it cannot weaken a safety rule.
- **Library.** Written in core P-Type and built by the self-hosted compiler, so it runs in a kernel as easily as in an app.

All of it is checked by `tests/test_family.py`, `tests/test_motion.py` and the tP tests in
[`examples/family/lib_tests.p`](../examples/family/lib_tests.p).

## The colour rule

The bowl of the P is a band of thirteen colours, one for each sister. In a sister's own mark the bowl and the small
letter take her colour and the stem stays plain. Names, colours and status come from
[`brand/family.json`](../brand/family.json), and the marks are drawn from it (see [the brand page](../brand/BRAND.md)).

## Planned, not built

<picture><source media="(prefers-color-scheme: dark)" srcset="look/family/planned-dark.png"><img src="look/family/planned-light.png" alt="Hardware, Robotics, Visual, Functional, Embedded, Physics, Crypto and Logic P-Type: planned, not built" width="100%"></picture>

They will be optional modules, never part of a standard install.

## How this relates to the PLS 1.0 draft

Hugo's draft specification ("P-Type Family Specification, Version 1.0") was the input for this
page. Where the repository differs, it is on purpose:

- **gP is General, as in the draft.** The roadmap had used gP for the graphics layer. That layer
  is now part of dP (the renderer in `lib/fx.p`), and 3D will be vP when it is built.
- **One verifier, no separate IR yet.** The draft describes a typed intermediate representation
  shared by every front end. Today the shared form is verified P-Type itself: every sister
  lowers to it, and the verifier is the one gate. A richer IR is only worth adding when a sister
  needs something P-Type cannot express.
- **No GPU back end yet.** The draft lists one. Glass is rendered on the CPU; the GPU design is in
  [dP-effects.md](dP-effects.md).
- **Compatibility levels.** PLS-Core maps to what the verifier enforces now (types, bounds,
  capabilities, defined behaviour). PLS-Extended maps to `!hw`, `!thread` and `!os`.
  PLS-Specialist (tensor shapes, register maps) is enforced by aP and sP as described above.
