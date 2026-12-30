<picture><source media="(prefers-color-scheme: dark)" srcset="../look/family/nP-dark.png"><img src="../look/family/nP-light.png" alt="Network P-Type: Packets, checksums and protocols" width="100%"></picture>

<p align="center"><a href="wP.md">← Web</a> &nbsp;·&nbsp; <a href="../FAMILY.md">All languages</a> &nbsp;·&nbsp; <a href="../../README.md">P-Type</a> &nbsp;·&nbsp; <a href="gP.md">General →</a></p>

Packets at the byte level, with no allocation. [`lib/np.p`](../../lib/np.p) has big-endian fields,
the internet checksum (RFC 1071), CRC-32, IPv4 header building and checking, and UDP with the
pseudo-header checksum. A short or corrupted packet is dropped; nothing reads past the buffer.
The test checks the output against Python's `zlib.crc32` and an independent checksum.

```text
call np_ipv4 p 0x0a000001 0x0a000002 17 20     ; from 10.0.0.1 to 10.0.0.2, UDP
call np_udp p 4000 53 20                       ; ports, payload
r = call np_ipv4_check q                       ; payload length, or -1 to drop it
c = call np_crc32 q 0 48
```

## Use it

```sh
cat lib/np.p examples/family/net.p | bin/pc > net
```

| | |
|---|---|
| Kind | Library |
| Lives in | [`lib/np.p`](../../lib/np.p) |
| Checked by | `tests/test_family.py` |
