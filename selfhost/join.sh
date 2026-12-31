#!/bin/sh
# Join the parts of the compiler (selfhost/pc/PARTS) into selfhost/pc.p, the one file pc compiles and NeOS takes.
set -e
cd "$(dirname "$0")/pc"
while read -r part rest; do
  case "$part" in '#'*|'') ;; *) cat "$part" ;; esac
done < PARTS > ../pc.p.new
if cmp -s ../pc.p.new ../pc.p; then rm ../pc.p.new; else mv ../pc.p.new ../pc.p; fi
