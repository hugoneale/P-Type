// How many model tokens Rattle's own proved programs spend on proofs, for each token of code. Writes bench/rattle/proofs.json.
//   NODE_PATH=... node bench/rattle/proof_tokens.mjs RATTLE_CHECKOUT      needs: gpt-tokenizer
// A program is a folder with src/ (code and its contracts) and specs/, proofs/ or lemmas/ (AnTT). Comment lines are left out.
import { createRequire } from 'module'; import fs from 'fs'; import path from 'path'; import { execFileSync } from 'child_process'
const o = createRequire((process.env.NODE_PATH || '').split(':')[0] + '/x')('gpt-tokenizer/encoding/o200k_base')
const top = path.resolve(process.argv[2]), walk = d => fs.existsSync(d) ? fs.readdirSync(d, { withFileTypes: true }).flatMap(e => e.isDirectory() ? walk(path.join(d, e.name)) : [path.join(d, e.name)]) : []
const text = f => fs.readFileSync(f, 'utf8').replace(f.endsWith('.antt') ? /^\s*--.*$/gm : /^\s*\/\/.*$/gm, '').replace(/\n\s*\n+/g, '\n')
const tokens = fs_ => fs_.reduce((n, f) => n + o.encode(text(f)).length, 0), out = { commit: execFileSync('git', ['-C', top, 'rev-parse', '--short', 'HEAD']).toString().trim() }
for (const [name, dir] of [['test programs', 'tests/programs'], ['zlib', 'examples/zlib'], ['ray tracer', 'examples/ray_tracer']]) {
  const r = { crates: 0, code: 0, proofs: 0 }, each = []
  for (const d of walk(path.join(top, 'rattle', dir)).filter(f => f.endsWith('BUILD.bazel')).map(path.dirname)) {
    const code = walk(d + '/src').filter(f => /\.r[ts]$/.test(f)), proofs = ['specs', 'proofs', 'lemmas'].flatMap(x => walk(`${d}/${x}`)).filter(f => f.endsWith('.antt'))
    if (!code.length || !proofs.length) continue
    const a = tokens(code), b = tokens(proofs); r.crates++; r.code += a; r.proofs += b; each.push(b / a)
  }
  each.sort((a, b) => a - b); out[name] = { ...r, per_code_token: +(r.proofs / r.code).toFixed(2), median: +each[each.length >> 1].toFixed(2) }
}
fs.writeFileSync(new URL('proofs.json', import.meta.url), JSON.stringify(out, null, 1) + '\n'); console.log(out)
