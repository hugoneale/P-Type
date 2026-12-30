<picture><source media="(prefers-color-scheme: dark)" srcset="../look/family/uP-dark.png"><img src="../look/family/uP-light.png" alt="User P-Type: App lifecycle and user-facing workflow" width="100%"></picture>

<p align="center"><a href="qP.md">← Query</a> &nbsp;·&nbsp; <a href="../FAMILY.md">All languages</a> &nbsp;·&nbsp; <a href="../../README.md">P-Type</a> &nbsp;·&nbsp; <a href="tP.md">Test →</a></p>

The life of a NeOS app as a checked state machine: NEW, READY, RUNNING, PAUSED, STOPPED.
[`lib/up.p`](../../lib/up.p) traps on a transition the lifecycle does not allow, so a bad move shows
up as a crash in testing instead of a half-started app in front of the user. It also counts
launches.

```text
call up_move t 0 UP_READY
call up_move t 0 UP_RUNNING
call up_move t 0 UP_PAUSED
call up_move t 0 UP_RUNNING
n = call up_launches t 0         ; 1
```

## uW, the widget logic of uP

uW ([`lib/uw.p`](../../lib/uw.p)): everything an app window needs that is not
pixels. Apps register hit regions while they draw (`uw_hit_add`) and a click asks which one is on top
(`uw_hit_at`); a bounds-checked line editor (`uw_edit`); list selection and scroll (`uw_list_key`,
`uw_scroll_to`); decimal and fixed-point number text (`uw_utoa`, `uw_itoa`, `uw_qtoa`, `uw_atoi`); and
byte-string helpers (`uw_eq`, `uw_copy`, `uw_find`). NeOS builds its apps on it
([`docs/APPS.md`](https://github.com/hugoneale/NeOS/blob/main/docs/APPS.md) there).

## Use it

```sh
cat lib/up.p yours.p | bin/pc > yours
```

| | |
|---|---|
| Kind | Library |
| Lives in | [`lib/up.p`](../../lib/up.p), [`lib/uw.p`](../../lib/uw.p) |
| Checked by | [`lib_tests.p`](../../examples/family/lib_tests.p), [`uw_tests.p`](../../examples/family/uw_tests.p) |
