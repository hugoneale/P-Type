#!/usr/bin/env python3
"""Do the Rust kernels run unchanged in Rattle, Anthropic's verified language (github.com/anthropics/rattle)?
  python3 bench/rattle/check.py RATTLE_CHECKOUT [WORK]
Takes the kernels from bench/rust/bench.rs, puts `#![dialect(Rust)]` above them and a small main below, compiles them with Rattle's first-stage
compiler (the one that runs inside its proof assistant, AnTT) and only its `core` library, and compares all six answers with rustc's.
The sizes are small, because that compiler's code is not optimised: this checks the source, never the speed.
Needs rustc, and AnTT built first (in RATTLE_CHECKOUT/rattle: source bootstrap/steps.sh, then build_antt and generate_sources)."""
import os, pathlib, subprocess, sys, tempfile
H = pathlib.Path(__file__).resolve().parent; R = pathlib.Path(sys.argv[1]).resolve() / 'rattle'
W = pathlib.Path(sys.argv[2] if len(sys.argv) > 2 else tempfile.mkdtemp()).resolve(); (W / 'app').mkdir(parents=True, exist_ok=True)
s = (H.parent / 'rust' / 'bench.rs').read_text(); kernels = s[s.index('fn fill'):s.index('fn rec')]
values = '''fn values() -> [u64; 6] {
    let mut b = [0u8; 4096];
    fill(&mut b);
    let mut h = 0xcbf29ce484222325u64;
    for _ in 0..4 { h = fnv(&b, h); }
    let mut s = [0u8; 5000];
    let primes = sieve(&mut s) as u64;
    let mut d = H256;
    sha256(&mut d, &b);
    let mut a = [0u64; 400];
    fill64(&mut a);
    qs(&mut a, 0, 399);
    let mut r = a[0].wrapping_add(a[100].wrapping_mul(3)).wrapping_add(a[200].wrapping_mul(5)).wrapping_add(a[399].wrapping_mul(7));
    for i in 1..400 { if a[i - 1] > a[i] { r ^= 1; } }
    let mut m = [0u64; 432];
    fill64(&mut m[..288]);
    matmul(&mut m, 12);
    let mut t = 0u64;
    for i in 288..432 { t = t.wrapping_add(m[i]); }
    [h, fib(15) as u64, primes, ((d[0] as u64) << 32) | d[1] as u64, r, t]
}
'''
(W / 'ref.rs').write_text(kernels + values + 'fn main() { for v in values() { println!("{}", v); } }\n')
subprocess.run(['rustc', '-O', '-A', 'warnings', '-o', W / 'ref', W / 'ref.rs'], check=True)
want = subprocess.run([W / 'ref'], capture_output=True, text=True, check=True).stdout.split()
(W / 'app' / 'main.rt').write_text('#![dialect(Rust)]\n' + kernels + values + f'''const EXPECT: [u64; 6] = [{', '.join(w + 'u64' for w in want)}];
// 0 when all six agree with rustc's build, else the number of the first that does not
fn main() -> u8 {{
    let v = values();
    let mut i = 0usize;
    while i < 6 {{ if v[i] != EXPECT[i] {{ return i as u8 + 1; }} i += 1; }}
    0
}}
''')
(W / 'crates').write_text(f"core {os.path.relpath(R / 'library/core/src/lib.rt', W)}\napp app/main.rt\n")
env = dict(os.environ, PATH=f"{R / 'build/cargo/release'}:{os.environ['PATH']}", ANTT='antt', ANTT_CACHE_DIR=str(W / 'cache'), WORK=str(W / 'work'), LC_ALL='C')
env.setdefault('JOBS', '3'); (W / 'cache').mkdir(exist_ok=True)
subprocess.run([R / 'reference/stage0/stage0.sh', '--unproved', 'crates', './check'], cwd=W, env=env, check=True)
code = subprocess.run([W / 'check']).returncode
print('all six programs give the right answers' if code == 0 else f'program {code} differs'); sys.exit(code != 0)
