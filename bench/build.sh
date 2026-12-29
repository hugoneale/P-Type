#!/bin/sh
# usage: build.sh OUTDIR   (needs gcc g++ rustc go javac dotnet python3; node is used as it is)
set -e
H=$(cd "$(dirname "$0")" && pwd); O=${1:-/tmp/shootout-build}; mkdir -p "$O"
gcc -O2 -static -s -o "$O/launch" "$H/launch.c"
gcc -O2 -s -o "$O/c" "$H/c/bench.c"
gcc -O2 -s -static -o "$O/c-static" "$H/c/bench.c"
g++ -O2 -s -o "$O/cpp" "$H/cpp/bench.cpp"
rustc -O -C strip=symbols -o "$O/rust" "$H/rust/bench.rs" 2>/dev/null
(cd "$H/go" && GO111MODULE=off go build -ldflags='-s -w' -o "$O/go" bench.go)
javac -d "$O/java" "$H/java/Bench.java" 2>/dev/null
rm -rf "$O/cs-src"; cp -r "$H/cs" "$O/cs-src"; (cd "$O/cs-src" && dotnet build -c Release -o "$O/cs" >/dev/null 2>&1)
cp "$H/js/bench.js" "$H/py/bench.py" "$O/"
# P-Type, two ways from the same source: `pc`, the self-hosted compiler, makes stand-alone programs (one per task, picked by RUN) ...
python3 - "$H" "$O" <<'P'
import re, subprocess, sys
H, O = sys.argv[1:]; R = H + '/..'
c = open(f'{H}/c/bench.c').read()
k, h = (re.search(n + r'\[\d+\]=\{(.*?)\}', c).group(1).split(',') for n in ('K256', 'H256'))
con = 'fn constants c:buf\n' + ''.join(f'  st32 c {i} {v}\n' for i, v in list(enumerate(h)) + [(72 + i, v) for i, v in enumerate(k)]) + 'endfn\n'
for r in range(11):
    open(f'{O}/run.p', 'w').write(f'const RUN {r}\n' + open(f'{H}/ptype/kernels.p').read() + con + open(f'{H}/ptype/main.p').read())
    core = subprocess.run([sys.executable, f'{R}/bin/p', 'op', f'{O}/run.p'], capture_output=True, check=True).stdout
    open(f'{O}/pc{r}', 'wb').write(subprocess.run([f'{R}/bootstrap/pc-x86_64'], input=core, capture_output=True, check=True).stdout)
P
chmod +x "$O"/pc[0-9]*
# ... and `p build`, the optimising reference compiler, makes the functions, which a small C loader calls
mkdir -p "$O/ref"; python3 "$H/../bin/p" build "$H/ptype/kernels.p" --target x86_64 -o "$O/ref/bench.bin" >/dev/null
gcc -O2 -o "$O/ref/loader" "$H/pith/loader.c" 2>/dev/null
