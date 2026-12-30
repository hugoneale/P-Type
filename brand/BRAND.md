# P-Type brand

<picture><source media="(prefers-color-scheme: dark)" srcset="../docs/look/banner-dark.png"><img src="../docs/look/banner-light.png" alt="P-Type banner" width="100%"></picture>

## The mark

A stem and a bowl. The stem is plain. The bowl is light, split into thirteen colours, one for each sister language, in
the order of [`family.json`](family.json). A sister's own mark is her letter and the same P, with letter and bowl in her colour.

| rule | |
|---|---|
| Proportions | 86 wide, 120 high; stem and bowl both 24 thick; a gap of 4 between them |
| On dark | stem `#F2F5FA`, family colours as listed |
| On light | stem `#0E1420`, the same hues stepped darker so that the pale ones stay visible |
| Smallest size | 16 px high |
| Never | outlines, glows, shadows or gradients on the mark; a stem in a colour; a new colour for a planned language |

Vector files: [`mark/`](mark). Planned languages stay grey until they are built.

## Colours

| role | dark | light |
|---|---|---|
| Page | `#0D1117` | `#FFFFFF` |
| Card | `#0B0E15` | `#FFFFFF` |
| Line | `#232A38` | `#D8DEE8` |
| Text | `#F2F5FA` | `#0E1420` |
| Second text | `#A9B4C6` | `#4A5568` |
| P-Type in a chart | `#7FDCFF` | `#0B84AE` |
| Everyone else in a chart | `#465166` | `#B4BECD` |

| | | | |
|---|---|---|---|
| cP `#FF4D6D` | mP `#FF7A45` | sP `#FFA62B` | qP `#FFD23F` |
| uP `#C6F432` | tP `#5DFF9B` | xP `#2EF2C4` | wP `#7FDCFF` |
| nP `#4D9BFF` | gP `#6F6BFF` | aP `#A86BFF` | dP `#E86BFF` |
| oP `#FF6BB5` | | | |

## Type

Inter Display for names and titles, Inter for text, JetBrains Mono for code. All are open source (SIL OFL).

## Charts

- One colour means P-Type; everything else is grey. When both compilers are shown, `pc` is the strong one and `p build` the pale one.
- Rows are sorted by the result, so P-Type sits where it really comes.
- Every value is printed at the end of its bar. A bar too long to fit is cut with a visible break.
- The note under a chart names the compiler, the machine and the date.
- Numbers come from `bench/` and `tools/errors/`. None is typed into a chart.

## Drawing it all again

```sh
node brand/src/look/headers.mjs     # banner, family headers, tiles, vector marks
node brand/src/look/charts.mjs      # charts
```

They need Playwright with Chromium, and the fonts above installed.

## The glass P

![The glass P](p-type-mark-256.png)

The first mark, a glass P full of caustic light, stays as artwork. It is drawn by P-Type itself:
[`src/logo.p`](src/logo.p) uses the same effects library as NeOS ([`lib/fx.p`](../lib/fx.p)). `src/make_brand.py` and
`src/make_family.py` rebuild it.
