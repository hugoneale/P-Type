#!/usr/bin/env python3
"""Every language on the same six kernels, plus memory, start-up, size and what happens on four mistakes.
  sh bench/build.sh /tmp/sb && python3 bench/run_shootout.py /tmp/sb [rounds] [slow rounds]
Rounds are interleaved: each one runs every language once per kernel, so all of them face the same machine load. The middle time counts,
because on a shared machine one lucky round can be 15 % faster than the rest.
Python takes minutes, so it gets fewer rounds (default 2). Checksums must be identical. Writes bench/results.json."""
import json, os, platform, re, signal, statistics, subprocess, sys, time
B = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else '/tmp/shootout-build')
ROUNDS = int(sys.argv[2]) if len(sys.argv) > 2 else 9
SLOW = int(sys.argv[3]) if len(sys.argv) > 3 else 2
H = os.path.dirname(os.path.abspath(__file__))
KERNELS = ['hash', 'fib', 'sieve', 'sha', 'qsort', 'matmul']
RUN = {k: i + 1 for i, k in enumerate(KERNELS)}
LANG = {
    'C': [f'{B}/c'], 'C++': [f'{B}/cpp'], 'Rust': [f'{B}/rust'], 'Go': [f'{B}/go'],
    'Java': ['java', '-cp', f'{B}/java', 'Bench'], 'C#': ['dotnet', f'{B}/cs/bench.dll'],
    'JavaScript': ['node', f'{B}/bench.js'], 'Python': ['python3', f'{B}/bench.py'],
    'P-Type': None, 'P-Type (p build)': [f'{B}/ref/loader'],
}
env = {k: v for k, v in os.environ.items() if k not in ('JAVA_TOOL_OPTIONS', '_JAVA_OPTIONS', 'NODE_OPTIONS')}
env.update(DOTNET_gcServer='0', DOTNET_TieredPGO='1')
def cmd(lang, args):
    if lang != 'P-Type': return LANG[lang] + args
    a = args[0] if args else ''
    return [f'{B}/pc' + str({**RUN, '': 0, 'rec': 9, 'div': 10}.get(a, 7 if args[1:] == ['40'] else 8))]
def run(lang, args, timeout=600):
    r, w = os.pipe(); cwd = f'{B}/ref' if 'build' in lang else B
    def fd3():
        if w != 3: os.dup2(w, 3)
        os.set_inheritable(3, True)
    p = subprocess.Popen([f'{B}/launch'] + cmd(lang, args), cwd=cwd, env=env, stdout=subprocess.PIPE, stderr=subprocess.PIPE, preexec_fn=fd3, close_fds=False)
    os.close(w); out, err = p.communicate(timeout=timeout); kb, us, st = map(int, os.read(r, 99).split()); os.close(r)
    return out.decode(errors='replace'), err.decode(errors='replace'), kb / 1024, us / 1000, st
R = {l: {k: dict(ms=0, best=0, mb=1e12) for k in KERNELS} for l in LANG}; sums = {}; T = {(l, k): [] for l in LANG for k in KERNELS}
t0 = time.time()
for rnd in range(ROUNDS):
    for k in KERNELS:
        for l in LANG:
            if l == 'Python' and rnd >= SLOW: continue
            out, err, mb, _, _ = run(l, [k]); m = re.search(r'RESULT (\d+) ([\d.]+)', out)
            if not m: sys.exit(f'no result: {l} {k} {out[:200]} {err[:300]}')
            if sums.setdefault(k, m.group(1)) != m.group(1): sys.exit(f'{l} {k}: checksum {m.group(1)}, expected {sums[k]}')
            c = R[l][k]; T[l, k].append(float(m.group(2))); c['mb'] = min(c['mb'], round(mb, 2))
    print(f'round {rnd + 1}/{ROUNDS}  {time.time() - t0:.0f} s', flush=True)
for (l, k), t in T.items(): R[l][k]['ms'] = round(statistics.median(t), 1); R[l][k]['best'] = min(t)
for l in LANG:
    if 'build' in l: continue
    s = [run(l, []) for _ in range(20)]
    R[l]['startup_ms'] = round(sorted(x[3] for x in s)[10], 2); R[l]['idle_mb'] = round(min(x[2] for x in s), 2)
    for tag, args in (('oob_near', ['oob', '40']), ('oob_far', ['oob', '300000000']), ('recursion', ['rec']), ('div_zero', ['div', '0'])):
        out, err, _, _, st = run(l, args)
        first = next((x.strip() for x in err.splitlines() if x.strip()), '').replace(os.path.dirname(H) + '/', '')
        if os.WIFSIGNALED(st): R[l][tag] = f'{signal.Signals(os.WTERMSIG(st)).name}' + (f': {first[:110]}' if first else '')
        else: R[l][tag] = f'exit {os.WEXITSTATUS(st)}' + (f', printed {out.strip()[:60]}' if out.strip() else '') + (f': {first[:110]}' if first else '')
sz = lambda f: os.path.getsize(f'{B}/{f}')
for l, f in (('C', 'c'), ('C++', 'cpp'), ('Rust', 'rust'), ('Go', 'go'), ('P-Type', 'pc1'), ('Java', 'java/Bench.class'), ('C#', 'cs/bench.dll'), ('JavaScript', 'bench.js'), ('Python', 'bench.py')): R[l]['bytes'] = sz(f)
R['C']['bytes_static'] = sz('c-static')
ver = lambda *c: next(x for x in subprocess.run(c, capture_output=True, text=True, env=env).stdout.splitlines() + ['?'] if x.strip())
meta = dict(date=time.strftime('%Y-%m-%d'), cpu=next(x.split(':')[1].strip() for x in open('/proc/cpuinfo') if 'model name' in x), cores=os.cpu_count(), kernel=platform.release(), rounds=ROUNDS, python_rounds=SLOW,
            commit=subprocess.run(['git', '-C', H + '/..', 'log', '-1', '--format=%h', '--', 'bootstrap', 'compiler'], capture_output=True, text=True).stdout.strip(), checksums=sums,
            versions={'C': ver('gcc', '--version') + ' -O2', 'C++': ver('g++', '--version') + ' -O2', 'Rust': ver('rustc', '--version') + ' -O', 'Go': ver('go', 'version'), 'Java': ver('java', '--version'), 'C#': '.NET ' + ver('dotnet', '--version') + ' Release', 'JavaScript': 'Node ' + ver('node', '--version'), 'Python': ver('python3', '--version'), 'P-Type': open(f'{H}/../VERSION').read().strip()})
json.dump(dict(meta=meta, results=R), open(f'{H}/results.json', 'w'), indent=1)
print(json.dumps(R, indent=1))
