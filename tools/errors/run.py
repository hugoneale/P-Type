#!/usr/bin/env python3
"""The same four mistakes in every compiled language. Measures how much text the compiler prints, which is what an agent has to read
before it can try again, in model tokens (o200k_base, see tools/token_count.py) and bytes. Python and JavaScript have no compiler to
ask: they find these mistakes when the line runs, or never. python3 tools/errors/run.py"""
import glob, json, os, subprocess, sys, tempfile
H = os.path.dirname(os.path.abspath(__file__)); P = os.path.join(H, '..', '..', 'bin', 'p'); sys.path.insert(0, os.path.join(H, '..'))
from token_count import count
env = dict(os.environ, RUSTFLAGS='', NO_COLOR='1', GO111MODULE='off', DOTNET_CLI_UI_LANGUAGE='en')
for k in ('JAVA_TOOL_OPTIONS', '_JAVA_OPTIONS'): env.pop(k, None)
tmp = tempfile.mkdtemp(); csc = sorted(glob.glob('/usr/*/dotnet/sdk/*/Roslyn/bincore/csc.dll'))[-1]
ref = sorted(glob.glob('/usr/*/dotnet/shared/Microsoft.NETCore.App/*/System.Private.CoreLib.dll'))[-1]
def sh(*cmd):                                             # run beside the files, so no message carries a long path
    r = subprocess.run(cmd, capture_output=True, text=True, cwd=H, env=env); return (r.stdout + r.stderr).strip()
names = {1: 'undeclared name', 2: 'wrong argument count', 3: 'buffer used as a number', 4: 'missing return on a path'}
# as it comes, and in the tersest setting the compiler documents (go, javac and csc have only one)
def ask(i, short):
    gcc = ['-fdiagnostics-plain-output', '-fno-diagnostics-show-caret'] if short else []
    return {
        'C': sh('gcc', *gcc, '-c', '-o', '/dev/null', f'e{i}.c'),
        'C++': sh('g++', *gcc, '-x', 'c++', '-c', '-o', '/dev/null', f'e{i}.c'),
        'Rust': sh('rustc', *(['--error-format=short'] if short else []), '--crate-type', 'lib', '--emit', 'metadata', '-o', f'{tmp}/x', f'e{i}.rs'),
        'Go': sh('go', 'tool', 'compile', '-o', f'{tmp}/o', f'e{i}.go'),
        'Java': sh('javac', '-d', tmp, f'e{i}.java'),
        'C#': sh('dotnet', csc, '-nologo', '-t:library', '-nostdlib', f'-r:{ref}', f'-out:{tmp}/e.dll', f'e{i}.cs'),
        'P-Type': sh(P, 'check', f'e{i}.p', *(['--report', 'min'] if short else [])),
    }
T = {(i, m, l): t for i in names for m in ('default', 'short') for l, t in ask(i, m == 'short').items()}
n = count({'|'.join(map(str, k)): t or ' ' for k, t in T.items()})
langs = ['C', 'C++', 'Rust', 'Go', 'Java', 'C#', 'P-Type']
out = [dict(case=names[i], **{l: {m: dict(tokens=n[f'{i}|{m}|{l}']['o200k'] if T[i, m, l] else 0, bytes=len(T[i, m, l]), text=T[i, m, l]) for m in ('default', 'short')} for l in langs}) for i in names]
json.dump(out, open(os.path.join(H, 'results.json'), 'w'), indent=1)
for r in out: print(r['case'], {k: (v['default']['tokens'], v['short']['tokens']) for k, v in r.items() if k != 'case'})
