"""P-Type Studio: see how P-Type and its compilers fit together, change them, and prove each change.

    p studio                          open the Studio in your browser (it re-reads P-Type when a file changes)
    p studio facts [--full] [-o F]    everything the screens show, as JSON
    p studio fn FILE NAME             one function from source to machine code, as JSON
    p studio export OUT.html          the whole Studio as one file you can send or publish
    p studio prove ...                every check on this checkout against a base (see studio/prove.py)
    p studio score [--save]           time both compilers against C (see studio/score.py)
    p studio past WORDS               what was tried before
    p studio change ...               start, prove and hand over a change (see studio/changes.py)
"""
import base64, hashlib, http.server, json, os, sys, threading, urllib.parse, webbrowser
from .facts import ROOT
from . import facts as F

UI = os.path.join(ROOT, 'studio', 'ui')
STATIC = {'/': ('index.html', 'text/html; charset=utf-8'), '/app.js': ('app.js', 'text/javascript; charset=utf-8'), '/style.css': ('style.css', 'text/css; charset=utf-8')}


def ui(n):
    with open(os.path.join(UI, n), encoding='utf-8') as f: return f.read()


def mark():
    with open(os.path.join(ROOT, 'brand', 'p-type-mark-256.png'), 'rb') as f: return f.read()


def export(out):
    data = json.dumps(F.facts(True), separators=(',', ':')).replace('<', '\\u003c')
    page = (ui('index.html').replace('<link rel="stylesheet" href="style.css">', '<style>' + ui('style.css') + '</style>')
            .replace('src="mark.png"', 'src="data:image/png;base64,' + base64.b64encode(mark()).decode() + '"')
            .replace('<script src="app.js"></script>', '<script>window.FACTS=' + data + '</script><script>' + ui('app.js') + '</script>'))
    with open(out, 'w', encoding='utf-8') as f: f.write(page)
    print(f'wrote {out}: {len(page) / 1e6:.1f} MB')


def stamp():
    h = hashlib.sha256()
    for d in ('compiler', 'selfhost', 'std', 'lib', 'bootstrap', 'examples', 'studio', 'brand'):
        for r, ds, fs in os.walk(os.path.join(ROOT, d)):
            ds[:] = sorted(x for x in ds if x != '__pycache__')
            for f in sorted(fs):
                try: st = os.stat(os.path.join(r, f)); h.update(f'{f}{st.st_mtime_ns}{st.st_size}'.encode())
                except OSError: pass
    return h.hexdigest()[:16]


# A fresh process per answer, so an edit to the compiler itself shows too.
def fresh(*args):
    import subprocess
    r = subprocess.run([sys.executable, os.path.join(ROOT, 'bin', 'p'), 'studio', *args], capture_output=True, text=True)
    if r.returncode: raise RuntimeError((r.stderr or r.stdout).strip().splitlines()[-1][:300])
    return r.stdout


class Handler(http.server.BaseHTTPRequestHandler):
    """read-only, and only for this computer: a page on another site cannot read it through a renamed host"""
    def do_GET(self):
        if self.headers.get('Host', '').rsplit(':', 1)[0] not in ('127.0.0.1', 'localhost'): return self.send(403, 'text/plain', b'local use only')
        u = urllib.parse.urlsplit(self.path); q = dict(urllib.parse.parse_qsl(u.query))
        try:
            if u.path in STATIC: f, t = STATIC[u.path]; return self.send(200, t, ui(f).encode())
            if u.path == '/mark.png': return self.send(200, 'image/png', mark())
            if u.path == '/api/stamp': return self.send(200, 'text/plain', stamp().encode())
            if u.path == '/api/facts': return self.send(200, 'application/json', fresh('facts').encode())
            if u.path == '/api/fn':
                if q.get('file') not in F.program_files(): return self.send(404, 'text/plain', b'no such file')
                return self.send(200, 'application/json', fresh('fn', q['file'], q.get('name', '')).encode())
            self.send(404, 'text/plain', b'not here')
        except (RuntimeError, OSError) as e: self.send(500, 'text/plain; charset=utf-8', str(e).encode())

    def send(self, code, t, body):
        self.send_response(code)
        for k, v in (('Content-Type', t), ('Content-Length', str(len(body))), ('Cache-Control', 'no-store'), ('X-Content-Type-Options', 'nosniff')): self.send_header(k, v)
        self.end_headers(); self.wfile.write(body)

    def log_message(self, *a): pass


def serve(port=8420, browser=True):
    for p in range(port, port + 20):
        try: srv = http.server.ThreadingHTTPServer(('127.0.0.1', p), Handler); break
        except OSError: continue
    else: raise SystemExit('studio: no free port')
    url = f'http://127.0.0.1:{srv.server_port}/'
    print(f'P-Type Studio is at {url}  (Ctrl+C stops it)', flush=True)
    if browser: threading.Timer(.4, webbrowser.open, [url]).start()
    try: srv.serve_forever()
    except KeyboardInterrupt: print()
    return 0


def main(a):
    cmd, rest = (a[0], a[1:]) if a and not a[0].startswith('--') else ('open', a)
    if cmd == 'open': return serve(int(rest[rest.index('--port') + 1]) if '--port' in rest else 8420, '--no-browser' not in rest)
    if cmd == 'facts':
        t = json.dumps(F.facts('--full' in rest))
        if '-o' in rest:
            with open(rest[rest.index('-o') + 1], 'w', encoding='utf-8') as f: f.write(t)
        else: print(t)
        return 0
    if cmd == 'fn' and len(rest) == 2:
        try: print(json.dumps(F.lens(*rest)))
        except KeyError as e: print(e.args[0], file=sys.stderr); return 1
        except Exception as e:            # compiles only inside a larger program: the source is still worth showing
            s = next(f for f in F.scan_p(rest[0])['functions'] if f['name'] == rest[1])
            print(json.dumps(dict(s, file=rest[0], source=F.read(rest[0]).splitlines()[s['line'] - 1:s['line'] - 1 + s['lines']], why=str(e))))
        return 0
    if cmd == 'export' and rest: export(rest[0]); return 0
    if cmd == 'prove':
        from . import prove; return prove.main(rest)
    if cmd == 'score':
        from . import score; return score.main(rest)
    if cmd == 'change':
        from . import changes; return changes.main(rest)
    if cmd == 'past' and rest:
        from . import changes
        for e in changes.similar(' '.join(rest), 20) or [None]: print('nothing like it on record' if e is None else f"{'kept    ' if e['kept'] else 'not kept'}  {e['what']}. {e['result']}")
        return 0
    print(__doc__); return 0 if cmd in ('help', '-h') else 1
