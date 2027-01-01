#!/bin/sh
# Join the parts of the P-Type compiler (selfhost/pc/) and rebuild it from them with nothing but the committed seed binary.
# Needs: an x86-64 Linux kernel and a shell. No C compiler, no assembler, no Python.
# With "new" behind it, the compiler built from the parts becomes the seed, once it has reproduced itself.
set -e
cd "$(dirname "$0")/.."
selfhost/join.sh
SEED=bootstrap/pc-x86_64
./$SEED < selfhost/pc.p > /tmp/pc-stage2 && chmod +x /tmp/pc-stage2
/tmp/pc-stage2 < selfhost/pc.p > /tmp/pc-stage3
if [ "$1" = new ] && ! cmp -s $SEED /tmp/pc-stage3; then
  # a change to how code is written shows only in what the new compiler makes: go one stage further
  chmod +x /tmp/pc-stage3
  /tmp/pc-stage3 < selfhost/pc.p > /tmp/pc-stage4
  cmp /tmp/pc-stage3 /tmp/pc-stage4
  cp /tmp/pc-stage3 $SEED.new && chmod +x $SEED.new && mv $SEED.new $SEED
  mv /tmp/pc-stage3 /tmp/pc-stage2 && mv /tmp/pc-stage4 /tmp/pc-stage3
fi
cmp /tmp/pc-stage2 /tmp/pc-stage3
cmp $SEED /tmp/pc-stage2
echo "fixpoint: seed == stage2 == stage3 ($(wc -c < /tmp/pc-stage3) bytes)"
