// The page headers: the P-Type banner, one header for each family language, and the tiles that link to them.
import fs from 'node:fs'
import path from 'node:path'
import { ROOT, FAMILY, render, done, mark, markBody, sister, spectrum, tone, onLight, esc } from './lib.mjs'
const SHORT = { cP: 'Numeric kernels', mP: 'Sound and media', sP: 'Kernels, drivers', qP: 'Typed queries', uP: 'App lifecycle', tP: 'Tests, fuzzing', xP: 'Scripts', wP: 'HTTP', nP: 'Packets', gP: 'Everyday apps', aP: 'Inference', dP: 'Interfaces', oP: 'Animation' }
const word = l => l.name.replace(' P-Type', '')

// big mark: the letters of the thirteen languages stand round the bowl, each beside its own colour
function hero(t, mode) {
  const S = 2.05, R = 26, seg = (40 + Math.PI * R) / 13, c = spectrum(mode); let s = ''
  FAMILY.primary.forEach((l, i) => {
    const d = (i + 0.5) * seg; let x, y, nx, ny
    if (d < 20) [x, y, nx, ny] = [28 + d, 12, 0, -1]
    else if (d < 20 + Math.PI * R) { const a = (d - 20) / R - Math.PI / 2;[x, y, nx, ny] = [48 + R * Math.cos(a), 12 + R + R * Math.sin(a), Math.cos(a), Math.sin(a)] }
    else[x, y, nx, ny] = [48 - (d - 20 - Math.PI * R), 12 + 2 * R, 0, 1]
    s += `<text x="${x + nx * 19.5}" y="${y + ny * 19.5 + 2.7}" text-anchor="middle" font-family="Inter Display" font-weight="600" font-size="8.4" fill="${c[i]}">${l.id[0]}</text>`
  })
  return `<svg width="${112 * S}" height="${134 * S}" viewBox="-2 -12 112 134" style="position:absolute;right:52px;top:20px">${markBody(t.ink, c)}${s}</svg>`
}
const strip = mode => `<div style="display:flex;height:4px;position:absolute;left:0;right:0;bottom:0">${spectrum(mode).map(c => `<i style="flex:1;background:${c}"></i>`).join('')}</div>`
const jobs = [{
  out: 'docs/look/banner', w: 880, html: (t, mode) => `<div class="card" style="height:316px;padding:52px 48px">
    <div style="font:600 74px/1 'Inter Display';letter-spacing:-.035em;margin-left:-4px">P-Type</div>
    <div style="font:500 23px/1.35 'Inter Display';color:${t.ink};margin-top:24px;width:500px;letter-spacing:-.008em">A systems language that checks every memory access and ships as one small program.</div>
    <div style="color:${t.soft};font-size:15px;margin-top:14px;width:470px">One core, thirteen sister languages, one compiler written in itself. The language NeOS is built in.</div>
    ${hero(t, mode)}${strip(mode)}</div>`,
}]
for (const l of FAMILY.primary) jobs.push({
  out: `docs/look/family/${l.id}`, w: 880, html: (t, mode) => { const c = tone(l.colour, mode); return `<div class="card" style="height:184px;padding:0 44px;display:flex;align-items:center">
    <div style="width:200px;display:flex;justify-content:center;flex:none">${sister(l.id, 92, t, c)}</div>
    <div style="margin-left:36px"><div style="font:600 36px/1.15 'Inter Display';letter-spacing:-.02em">${esc(l.name)}</div>
    <div style="font-size:17px;color:${t.soft};margin-top:8px;max-width:540px">${esc(l.purpose)}</div></div>
    <i style="position:absolute;left:0;right:0;bottom:0;height:4px;background:${c}"></i></div>` },
})
const tile = (body, name, sub, t) => `<div class="card" style="height:122px;border-radius:10px;display:flex;flex-direction:column;align-items:center;padding-top:19px">${body}<div style="font:600 13.5px/1.2 Inter;margin-top:14px">${name}</div><div style="font-size:11.5px;color:${t.soft};margin-top:2px">${sub}</div></div>`
jobs.push({ out: 'docs/look/family/tile-P', w: 164, html: (t, m) => tile(mark(42, t.ink, spectrum(m)), 'Core', 'The language', t) })
for (const l of FAMILY.primary) jobs.push({ out: `docs/look/family/tile-${l.id}`, w: 164, html: (t, m) => tile(sister(l.id, 42, t, tone(l.colour, m)), word(l), SHORT[l.id], t) })
jobs.push({ out: 'docs/look/family/tile-planned', w: 164, html: t => tile(`<div style="height:42px;display:grid;grid-template-columns:repeat(4,20px);gap:0 5px;font:600 18px/21px 'Inter Display';color:${t.mute};text-align:center">${FAMILY.specialist.map(l => `<span>${l.id[0]}</span>`).join('')}</div>`, `${FAMILY.specialist.length} more`, 'Planned, not built', t) })
jobs.push({
  out: 'docs/look/family/planned', w: 880, html: t => `<div class="card" style="padding:24px 28px 26px"><h1 style="font-size:19px">Planned, not built</h1><div class="sub">Specified as optional modules. They stay grey until the code exists and is tested.</div>
  <div style="display:grid;grid-template-columns:repeat(4,1fr);gap:20px 18px;margin-top:22px">${FAMILY.specialist.map(l => `<div style="display:flex;gap:14px;align-items:center">${sister(l.id, 30, { ink: t.mute }, t.mute)}<div><div style="font-weight:600;font-size:13px">${word(l)}</div><div style="font-size:12px;line-height:1.35;color:${t.soft}">${esc(l.purpose)}</div></div></div>`).join('')}</div></div>`,
})
await render(jobs); await done()
// the mark itself, as vector files
const D = path.join(ROOT, 'brand/mark'); fs.mkdirSync(D, { recursive: true })
const svg = (ink, c) => `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 86 120" role="img" aria-label="P-Type">${markBody(ink, c)}</svg>\n`
fs.writeFileSync(`${D}/p-type-on-dark.svg`, svg('#F2F5FA', spectrum('dark'))); fs.writeFileSync(`${D}/p-type-on-light.svg`, svg('#0E1420', spectrum('light')))
for (const l of FAMILY.primary) { fs.writeFileSync(`${D}/${l.id}-on-dark.svg`, svg('#F2F5FA', [l.colour])); fs.writeFileSync(`${D}/${l.id}-on-light.svg`, svg('#0E1420', [onLight(l.colour)])) }
