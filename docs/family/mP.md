<picture><source media="(prefers-color-scheme: dark)" srcset="../look/family/mP-dark.png"><img src="../look/family/mP-light.png" alt="Media P-Type: Sound synthesis, mixing and media files" width="100%"></picture>

<p align="center"><a href="cP.md">← Compute</a> &nbsp;·&nbsp; <a href="../FAMILY.md">All languages</a> &nbsp;·&nbsp; <a href="../../README.md">P-Type</a> &nbsp;·&nbsp; <a href="sP.md">System →</a></p>

Sound synthesis in integer arithmetic, so it runs before the FPU is set up.
[`lib/mp.p`](../../lib/mp.p) has a sine table, voices with an attack and an exponential decay, a
saturating mix, a feedback echo and a WAV writer.

```text
call mp_init 44100
call mpset MP_AMP 7000
call mp_voice acc 0 132300 52325     ; C5 for three seconds
call mp_echo acc 8820 90
```

<img src="../img/mp-chime.png" alt="Waveform of the NeOS boot chime" width="100%">

[`examples/family/chime.p`](../../examples/family/chime.p) builds the NeOS boot chime: a rising
major ninth with shimmer partials and an echo tail. Listen:
[neos-boot-chime.wav](../img/neos-boot-chime.wav). The two compilers produce the same file, byte for
byte.

## Use it

```sh
cat lib/mp.p examples/family/chime.p | bin/pc > chime
```

| | |
|---|---|
| Kind | Library |
| Lives in | [`lib/mp.p`](../../lib/mp.p) |
| Checked by | `tests/test_family.py` |
