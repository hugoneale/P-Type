#!/usr/bin/env python3
"""The self-hosted compiler against an earlier version of itself, and C. Same kernels, one interleaved session, the middle time of each.
  python3 tools/bench_pc_history.py [commit] [runs]      default: 965b03d (22 December 2026) and 7. Writes bench/pc_history.json"""
import json, math, os, re, statistics, subprocess, sys, tempfile, time
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); T = tempfile.mkdtemp()
OLD = sys.argv[1] if len(sys.argv) > 1 else '965b03d'; RUNS = int(sys.argv[2]) if len(sys.argv) > 2 else 7
subprocess.run(['gcc', '-O2', '-o', f'{T}/c', f'{ROOT}/bench/c/bench.c'], check=True)
open(f'{T}/pcold', 'wb').write(subprocess.run(['git', '-C', ROOT, 'show', f'{OLD}:bootstrap/pc-x86_64'], capture_output=True, check=True).stdout); os.chmod(f'{T}/pcold', 0o755)
c = open(f'{ROOT}/bench/c/bench.c').read()
k, h = (re.search(n + r'\[\d+\]=\{(.*?)\}', c).group(1).split(',') for n in ('K256', 'H256'))
con = 'fn constants c:buf\n' + ''.join(f'  st32 c {i} {v}\n' for i, v in list(enumerate(h)) + [(72 + i, v) for i, v in enumerate(k)]) + 'endfn\n'
rd = lambda f: open(f'{ROOT}/bench/ptype/{f}').read()
KS = ['hash', 'fib', 'sieve', 'sha', 'qsort', 'matmul']; ms = {}
for i, name in enumerate(KS):
    open(f'{T}/r.p', 'w').write(f'const RUN {i + 1}\n' + rd('kernels.p') + con + rd('main.p'))
    core = subprocess.run([sys.executable, f'{ROOT}/bin/p', 'op', f'{T}/r.p'], capture_output=True, check=True).stdout
    prog = {'C': [f'{T}/c', name]}
    for tag, pc in (('before', f'{T}/pcold'), ('after', f'{ROOT}/bootstrap/pc-x86_64')):
        open(f'{T}/{tag}', 'wb').write(subprocess.run([pc], input=core, capture_output=True, check=True).stdout); os.chmod(f'{T}/{tag}', 0o755); prog[tag] = [f'{T}/{tag}']
    times, sums = {t: [] for t in prog}, set()
    for _ in range(RUNS):
        for t, cmd in prog.items():
            o = subprocess.run(cmd, capture_output=True, text=True, check=True).stdout.split(); sums.add(o[1]); times[t].append(float(o[2]))
    assert len(sums) == 1, sums
    ms[name] = {t: round(statistics.median(v), 1) for t, v in times.items()}; print(name, ms[name], flush=True)
g = {t: round(math.exp(sum(math.log(ms[x][t] / ms[x]['C']) for x in KS) / len(KS)), 3) for t in ('before', 'after')}
now = subprocess.run(['git', '-C', ROOT, 'log', '-1', '--format=%h', '--', 'bootstrap'], capture_output=True, text=True).stdout.strip()
cpu = next(x.split(':')[1].strip() for x in open('/proc/cpuinfo') if 'model name' in x)
json.dump(dict(before=OLD, after=now, cpu=cpu, runs=RUNS, date=time.strftime('%Y-%m-%d'), geomean=g, ms=ms), open(f'{ROOT}/bench/pc_history.json', 'w'), indent=1); print(g)
