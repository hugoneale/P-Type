<picture><source media="(prefers-color-scheme: dark)" srcset="../look/family/gP-dark.png"><img src="../look/family/gP-light.png" alt="General P-Type: General-purpose apps on the standard library" width="100%"></picture>

<p align="center"><a href="nP.md">← Network</a> &nbsp;·&nbsp; <a href="../FAMILY.md">All languages</a> &nbsp;·&nbsp; <a href="../../README.md">P-Type</a> &nbsp;·&nbsp; <a href="aP.md">AI →</a></p>

General-purpose apps on the standard library in [`std/`](../../std): strings, vectors, hash maps,
sorting, arenas, ring buffers and maths. See [STDLIB.md](../STDLIB.md).

```text
use std.hash
use std.math

fn checksum s:buf -> i64
  h = call hash.crc32 s
  ret h
endfn

fn shared_factor a b -> i64
  g = call math.gcd a b
  ret g
endfn
```

## Use it

```sh
bin/p run yours.p main
```

| | |
|---|---|
| Kind | Library |
| Lives in | [`std/`](../../std) |
| Checked by | `tests/test_std.py`, `tests/test_std2.py` |
