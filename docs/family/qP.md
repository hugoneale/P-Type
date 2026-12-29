<picture><source media="(prefers-color-scheme: dark)" srcset="../look/family/qP-dark.png"><img src="../look/family/qP-light.png" alt="Query P-Type: Queries over structured data, compiled to one loop" width="100%"></picture>

<p align="center"><a href="sP.md">← System</a> &nbsp;·&nbsp; <a href="../FAMILY.md">All languages</a> &nbsp;·&nbsp; <a href="../../README.md">P-Type</a> &nbsp;·&nbsp; <a href="uP.md">User →</a></p>

Queries over arrays of structs, each compiled to one bounds-checked loop.

```text
x = query sum t App.ram_mb where App.cpu ge 50 and App.flags eq 1
x = query count t App where App.ram_mb gt 500
x = query first t App where App.cpu lt 5      ; index, or -1
```

Aggregates are `count`, `sum`, `min`, `max` and `first`. The test in
[`examples/family/qp.p`](../../examples/family/qp.p) checks every query against a hand-written loop.

## Use it

```sh
bin/p test examples/family/qp.p
```

| | |
|---|---|
| Kind | Syntax |
| Lives in | [`examples/family/qp.p`](../../examples/family/qp.p) |
| Checked by | [`qp.p`](../../examples/family/qp.p) |
