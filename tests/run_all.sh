#!/bin/sh
# Runs every test. The AArch64 tests need qemu-user and gcc-aarch64-linux-gnu; dP browser tests need node and Chrome (skipped if absent).
# The stress test is separate (python3 tests/stress.py 60).
cd "$(dirname "$0")/.." || exit 1
fail=0
one() { printf '%-12s ' "$1"; if python3 tests/$1.py > /tmp/$1.log 2>&1; then tail -1 /tmp/$1.log; else echo FAILED; tail -5 /tmp/$1.log; fail=1; fi; }
for t in test_core test_float test_std test_docs test_dp test_ppm test_report test_std2 test_p7 test_selfhost test_fx test_family test_motion test_opt test_compact test_raise test_pc_compact test_pc_float test_pc_vec test_text test_kernel_hw test_kernel_smp test_aplm test_contracts test_studio; do
  one $t; listed="$listed $t "
done
# a test file that nobody listed above still runs
for f in tests/test_*.py; do t=$(basename "$f" .py); case "$listed test_a64  test_a64_bare " in *" $t "*) ;; *) one $t;; esac; done
if command -v qemu-aarch64 >/dev/null 2>&1; then one test_a64; else echo "test_a64     SKIPPED (no qemu-aarch64)"; fi
if command -v qemu-system-aarch64 >/dev/null 2>&1; then one test_a64_bare; else echo "test_a64_bare SKIPPED (no qemu-system-aarch64)"; fi
exit $fail
