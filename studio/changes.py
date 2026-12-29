"""Changes: one JSON file each in studio/changes/, committed with the change itself, so the record and the code
travel in the same pull request. The Studio never merges. Approval is the merge on GitHub.

    p studio change new "TITLE" --kind K --why "WHY"     looks up past experiments first
    p studio change say ID "what the change does"
    p studio change tried ID "WHAT" "RESULT"             something that did not make it into the change
    p studio change prove ID [--base REF] [--runs N]     runs every check and stores the result
    p studio change ready ID [--pr URL]                  only if the proof passed and nothing changed since
    p studio change drop ID "WHY NOT"                    and remember it in the experiments
    p studio change merged ID                            after the merge: remember it in the experiments
"""
import datetime, glob, json, os, re
from . import prove as P
from .facts import ROOT, load_jsonl

DIR = os.path.join(ROOT, 'studio', 'changes')
PR = re.compile(r'https://github\.com/[\w.-]+/[\w.-]+/pull/\d+')
SMALL = set('a an the of in on to for with and or that is are its by from into as at be one no not'.split())


def path(cid):
    p = glob.glob(os.path.join(DIR, f'{int(cid):04d}-*.json')) if str(cid).isdigit() else []
    if not p: raise SystemExit(f'studio: no change {cid}')
    return p[0]


def load(cid):
    with open(path(cid), encoding='utf-8') as f: return json.load(f)


def save(c):
    os.makedirs(DIR, exist_ok=True)
    slug = re.sub(r'[^a-z0-9]+', '-', c['title'].lower()).strip('-')[:48]
    with open(os.path.join(DIR, f"{c['id']}-{slug}.json"), 'w', encoding='utf-8') as f: f.write(json.dumps(c, indent=1) + '\n')


def words(t): return {re.sub(r'(ing|ed|es|s)$', '', w) for w in re.findall(r'[a-z0-9]+', t.lower())} - SMALL


def similar(text, top=5):
    q, out = words(text), []
    for e in load_jsonl('experiments.jsonl'):
        n = len(q & words(e['what'] + ' ' + e['result']))
        if n >= 2: out.append((n, e))
    return [e for _, e in sorted(out, key=lambda t: -t[0])[:top]]


def remember(c, kept, result):
    e = dict(what=c['title'], area=c.get('area', 'P-Type'), kept=kept, result=result, source=f"change {c['id']}")
    old = load_jsonl('experiments.jsonl')
    if any(x['source'] == e['source'] and x['what'] == e['what'] for x in old): return
    with open(os.path.join(ROOT, 'studio', 'data', 'experiments.jsonl'), 'a', encoding='utf-8') as f:
        f.write(json.dumps(e) + '\n')
        for t in c['tried']: f.write(json.dumps(dict(e, what=t['what'], kept=False, result=t['result'])) + '\n')


def fingerprint():
    """what the proof was about: every file except the Studio's own records"""
    import hashlib, tempfile
    with tempfile.TemporaryDirectory(prefix='pstudio-') as T:
        cand, _ = P.copies('HEAD', T)
        return P.content(cand)


def main(a):
    if len(a) < 2: print(__doc__); return 1
    cmd, x, rest = a[0], a[1], a[2:]
    opt = lambda n, d=None: a[a.index(n) + 1] if n in a else d
    if cmd == 'new':
        if opt('--kind') not in P.KINDS or not opt('--why'): raise SystemExit(f'studio: a change needs --kind ({", ".join(P.KINDS)}) and --why')
        ids = [int(os.path.basename(p)[:4]) for p in glob.glob(os.path.join(DIR, '*.json'))]
        c = dict(id=f'{max(ids, default=0) + 1:04d}', title=x, kind=opt('--kind'), area=opt('--area', 'P-Type'), why=opt('--why'), what='', state='idea',
                 started=datetime.date.today().isoformat(), tried=[], proof=None, pr=None)
        save(c); print(f"change {c['id']}: {x}")
        for e in similar(x + ' ' + c['why']): print(f"  tried before ({'kept' if e['kept'] else 'not kept'}): {e['what']}. {e['result']}")
        return 0
    c = load(x)
    if cmd == 'say': c['what'] = rest[0]; c['state'] = 'trying' if c['state'] == 'idea' else c['state']
    elif cmd == 'tried': c['tried'].append(dict(what=rest[0], result=rest[1])); c['state'] = 'trying' if c['state'] == 'idea' else c['state']
    elif cmd == 'prove':
        c['proof'] = P.prove(opt('--base'), c['kind'], int(opt('--runs', 9)), float(opt('--stress', 5)))
        c['state'] = 'trying'; save(c); print('PROVED' if c['proof']['ok'] else 'NOT PROVED'); return 0 if c['proof']['ok'] else 1
    elif cmd == 'ready':
        p = c['proof']
        if not p or not p['ok']: raise SystemExit('studio: not proved, so it cannot be put forward')
        missing = set(P.TITLES) - {k['id'] for k in p['checks']}
        if missing: raise SystemExit('studio: the proof left out: ' + ', '.join(sorted(missing)))
        if p['content'] != fingerprint(): raise SystemExit('studio: files changed after the proof. Prove it again')
        if opt('--pr'):
            if not PR.fullmatch(opt('--pr')): raise SystemExit('studio: --pr takes a GitHub pull request link')
            c['pr'] = opt('--pr')
        c['state'] = 'proved'
    elif cmd == 'drop': c['state'], c['dropped'] = 'dropped', rest[0]; remember(c, False, rest[0])
    elif cmd == 'merged':
        if c['state'] != 'proved': raise SystemExit('studio: only a proved change can be merged')
        c['state'] = 'merged'; remember(c, True, next(k['line'] for k in c['proof']['checks'] if k['id'] == 'speed'))
    else: print(__doc__); return 1
    save(c); print(f"change {c['id']} is now: {c['state']}")
    return 0
