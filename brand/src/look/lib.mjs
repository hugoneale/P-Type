// Shared by every P-Type picture on GitHub: colours, the mark, and the page that turns HTML into a PNG for light and for dark mode.
import fs from 'node:fs'
import path from 'node:path'
import { fileURLToPath } from 'node:url'
import { createRequire } from 'node:module'
const require = createRequire(import.meta.url)
export const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../../..')
export const json = f => JSON.parse(fs.readFileSync(path.join(ROOT, f)))
export const FAMILY = json('brand/family.json')
export const esc = s => String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;')

export const THEMES = {
  dark: { page: '#0D1117', card: '#0B0E15', line: '#232A38', grid: '#1A202C', ink: '#F2F5FA', soft: '#A9B4C6', mute: '#8390A5', bar: '#465166', accent: '#7FDCFF', accent2: '#3B87A3', tint: '#10202B', good: '#5DD39E', bad: '#FF7A90', badTint: '#2A141C', warn: '#E9B44C', warnTint: '#2A2213', code: '#11151E' },
  light: { page: '#FFFFFF', card: '#FFFFFF', line: '#D8DEE8', grid: '#EDF0F5', ink: '#0E1420', soft: '#4A5568', mute: '#66728A', bar: '#B4BECd', accent: '#0B84AE', accent2: '#7DBFD6', tint: '#E9F6FB', good: '#147A4B', bad: '#C22F4B', badTint: '#FCEBEE', warn: '#8A5A00', warnTint: '#FBF3DF', code: '#F6F8FB' },
}

// The family colours are made for dark. On white the pale ones vanish, so each is stepped down in OKLCH lightness, same hue.
const lin = c => (c /= 255) <= 0.04045 ? c / 12.92 : ((c + 0.055) / 1.055) ** 2.4
const gam = c => Math.round(255 * Math.min(1, Math.max(0, c <= 0.0031308 ? 12.92 * c : 1.055 * c ** (1 / 2.4) - 0.055)))
export function onLight(hex, max = 0.66) {
  const [r, g, b] = [1, 3, 5].map(i => lin(parseInt(hex.slice(i, i + 2), 16)))
  const l = Math.cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b), m = Math.cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b), s = Math.cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b)
  const L = 0.2104542553 * l + 0.793617785 * m - 0.0040720468 * s
  if (L <= max) return hex
  const k = Math.min(1, max / L * 1.18), A = (1.9779984951 * l - 2.428592205 * m + 0.4505937099 * s) * k, B = (0.0259040371 * l + 0.7827717662 * m - 0.808675766 * s) * k
  const l2 = (max + 0.3963377774 * A + 0.2158037573 * B) ** 3, m2 = (max - 0.1055613458 * A - 0.0638541728 * B) ** 3, s2 = (max - 0.0894841775 * A - 1.291485548 * B) ** 3
  return '#' + [4.0767416621 * l2 - 3.3077115913 * m2 + 0.2309699292 * s2, -1.2684380046 * l2 + 2.6097574011 * m2 - 0.3413193965 * s2, -0.0041960863 * l2 - 0.7034186147 * m2 + 1.707614701 * s2].map(c => gam(c).toString(16).padStart(2, '0')).join('')
}
export const tone = (hex, mode) => mode === 'light' ? onLight(hex) : hex

// The mark: a stem, and a bowl of light. Alone, the bowl holds the thirteen colours of the family; in a sister's mark it holds hers.
const R = 26, BOWL = `M28 12H48A${R} ${R} 0 0 1 48 ${12 + 2 * R}H28`, LEN = 40 + Math.PI * R
export const MARK_W = 86, MARK_H = 120
export function markBody(ink, colours) {
  const n = colours.length, seg = LEN / n
  const bowl = n === 1 ? `<path d="${BOWL}" fill="none" stroke="${colours[0]}" stroke-width="24"/>`
    : colours.map((c, i) => `<path d="${BOWL}" fill="none" stroke="${c}" stroke-width="24" stroke-dasharray="0 ${(i * seg).toFixed(3)} ${(seg + (i < n - 1 ? 0.35 : 0)).toFixed(3)} 999"/>`).join('')
  return `<path d="M0 0H24V120H0Z" fill="${ink}"/>${bowl}`
}
export const spectrum = mode => FAMILY.primary.map(l => tone(l.colour, mode))
export const mark = (h, ink, colours, style = '') => `<svg width="${h * MARK_W / MARK_H}" height="${h}" viewBox="0 0 ${MARK_W} ${MARK_H}" style="display:block;flex:none;${style}">${markBody(ink, colours)}</svg>`
export const sister = (id, h, t, colour) => `<span style="display:flex;align-items:flex-end;gap:${h * 0.075}px;height:${h}px;flex:none"><span style="font:600 ${h * 1.12}px/1 'Inter Display';color:${colour};height:${h}px;display:flex;align-items:flex-end;letter-spacing:-.02em"><span style="line-height:${h * 1.12 * 0.727}px;height:${h * 1.12 * 0.727}px;display:block">${id[0]}</span></span>${mark(h, t.ink, [colour])}</span>`

export const CSS = t => `*{box-sizing:border-box;margin:0}body{background:transparent;font:400 14px/1.45 Inter;color:${t.ink};-webkit-font-smoothing:antialiased}
.card{background:${t.card};border:1px solid ${t.line};border-radius:14px;overflow:hidden;position:relative}
h1{font:600 23px/1.25 'Inter Display';letter-spacing:-.012em}h2{font:600 14px/1.3 Inter}.sub{color:${t.soft};font-size:14px;margin-top:5px;max-width:760px}.foot{color:${t.mute};font-size:12px;line-height:1.5;margin-top:20px;padding-top:14px;border-top:1px solid ${t.grid}}
code,.mono{font-family:'JetBrains Mono';font-variant-ligatures:none}.num{font-variant-numeric:tabular-nums}`

let browser
export async function render(jobs) {
  const { chromium } = require(process.env.PLAYWRIGHT || 'playwright')
  browser ??= await chromium.launch()
  for (const mode of ['light', 'dark']) {
    const page = await browser.newPage({ deviceScaleFactor: 2, viewport: { width: 1400, height: 1000 } })
    for (const { out, w, html, scale } of jobs) {
      const t = THEMES[mode]
      await page.setContent(`<style>${CSS(t)}</style><div id="x" style="width:${w}px">${html(t, mode)}</div>`)
      await page.evaluate(() => document.fonts.ready)
      const over = await page.evaluate(() => { // text that leaves the picture, or is cut by its own box
        const c = document.querySelector('#x').getBoundingClientRect()
        return [...document.querySelectorAll('#x *')].filter(e => e.childElementCount === 0 && e.textContent.trim() && (r => r.right > c.right - 12 || r.left < c.left || r.bottom > c.bottom)(e.getBoundingClientRect())).map(e => e.textContent.slice(0, 40)) })
      if (over.length) console.log(`  outside the edge in ${out} ${mode}:`, over.slice(0, 3))
      const f = path.join(ROOT, `${out}-${mode}.png`); fs.mkdirSync(path.dirname(f), { recursive: true })
      await page.locator('#x').screenshot({ path: f, omitBackground: true })
    }
    await page.close()
  }
  console.log(`${jobs.length} pictures, light and dark`)
}
export const done = () => browser?.close()
