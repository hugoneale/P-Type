<picture><source media="(prefers-color-scheme: dark)" srcset="../look/family/xP-dark.png"><img src="../look/family/xP-light.png" alt="Shell P-Type: Scripts and automation without the ceremony" width="100%"></picture>

<p align="center"><a href="tP.md">← Test</a> &nbsp;·&nbsp; <a href="../FAMILY.md">All languages</a> &nbsp;·&nbsp; <a href="../../README.md">P-Type</a> &nbsp;·&nbsp; <a href="wP.md">Web →</a></p>

Scripts without ceremony. Top-level statements run in order, `say` prints text and `print`
prints a number. Declarations work as usual.

```text
say "first ten Fibonacci numbers:"
for i 0 10
  f = call fib i
  print f
end
```

`bin/p x script.xp` wraps the statements in a `main` with `!os`, compiles them natively and
runs them. Example: [`examples/family/xp.xp`](../../examples/family/xp.xp).

## Use it

```sh
bin/p x examples/family/xp.xp
```

| | |
|---|---|
| Kind | Syntax |
| Lives in | [`examples/family/xp.xp`](../../examples/family/xp.xp) |
| Checked by | `tests/test_family.py` |
