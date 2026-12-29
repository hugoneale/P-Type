<picture><source media="(prefers-color-scheme: dark)" srcset="../look/family/sP-dark.png"><img src="../look/family/sP-light.png" alt="System P-Type: Kernels and drivers: typed device maps and registers" width="100%"></picture>

<p align="center"><a href="mP.md">← Media</a> &nbsp;·&nbsp; <a href="../FAMILY.md">All languages</a> &nbsp;·&nbsp; <a href="../../README.md">P-Type</a> &nbsp;·&nbsp; <a href="qP.md">Query →</a></p>

Describe a device once, and the compiler checks every register access against the map.

```text
device COM1 port 0x3f8
  reg DATA 0 1
  reg LSR 5 1 ro
end

device TIMER mmio 0xfee00000 0x400
  reg INITIAL 0x380 4
  reg EOI 0xb0 4 wo
end

fn uart_put c !hw
  loop
    s = rd COM1.LSR
    if s & 0x20 != 0 break
  end
  wr COM1.DATA c
endfn
```

The compiler refuses a register that is misaligned, runs past the device, or overlaps another;
a write to a read-only register; a read of a write-only one; and an unknown device or register.
Accesses lower to `mmio` loads and stores or to port I/O, so they still need `!hw`. Example:
[`examples/family/sp.p`](../../examples/family/sp.p).

## Use it

```sh
bin/p check examples/family/sp.p
```

| | |
|---|---|
| Kind | Syntax |
| Lives in | [`examples/family/sp.p`](../../examples/family/sp.p) |
| Checked by | `tests/test_family.py` |
