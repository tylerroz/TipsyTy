# Final icon: calendar with beer-mug silhouettes (header and drinking days).
exec(open("gen_b.py").read().split("# B1:")[0])  # reuse svg(), card(), COLORS

def beer(x, y, s, cut):
    """White beer-mug silhouette, about 285 x 300 before scaling. `cut` is the color behind it,
    used for the glass ridges so the mug reads as glass rather than a blob."""
    return f'''<g transform="translate({x:.1f},{y:.1f}) scale({s})">
  <path d="M190,105 H215 A45,45 0 0 1 260,150 V215 A45,45 0 0 1 215,260 H190" fill="none" stroke="#FFFFFF" stroke-width="34"/>
  <rect x="10" y="55" width="180" height="245" rx="26" fill="#FFFFFF"/>
  <circle cx="42" cy="52" r="42" fill="#FFFFFF"/><circle cx="100" cy="40" r="46" fill="#FFFFFF"/><circle cx="158" cy="52" r="42" fill="#FFFFFF"/>
  <rect x="60" y="125" width="18" height="140" rx="9" fill="{cut}"/><rect x="122" y="125" width="18" height="140" rx="9" fill="{cut}"/>
</g>'''

def grid_beer(x0, y0, cell, gap):
    out = []
    for i, c in enumerate(COLORS):
        x = x0 + (i % 4) * (cell + gap); y = y0 + (i // 4) * (cell + gap)
        if c is None:
            out.append(f'<rect x="{x}" y="{y}" width="{cell}" height="{cell}" rx="{cell*0.21:.0f}" fill="#E9E9EE" stroke="#1E2A44" stroke-width="10"/>')
            continue
        out.append(f'<rect x="{x}" y="{y}" width="{cell}" height="{cell}" rx="{cell*0.21:.0f}" fill="{c}"/>')
        if c != "#34C759":
            s = 0.26
            out.append(beer(x + (cell - 270 * s) / 2, y + (cell - 300 * s) / 2, s, c))
    return "\n".join(out)

RINGS = '<rect x="318" y="150" width="44" height="110" rx="22" fill="#1E2A44" stroke="#FFF" stroke-width="12"/><rect x="662" y="150" width="44" height="110" rx="22" fill="#1E2A44" stroke="#FFF" stroke-width="12"/>'
body = card(162, 200, 700, 680, 175) + RINGS + beer(512 - 135 * 0.42, 287 - 150 * 0.42 + 4, 0.42, "#1E2A44") + grid_beer(223, 410, 125, 26)
# The page (y 200-880) is centered on 512; the binder rings stick up above it.
body = f'<g transform="translate(0,{512 - (200 + 880) / 2})">{body}</g>'
open("final.svg", "w").write(svg("", body))

def dark(header):
    """Dark-mode icon: near-black background, with the navy swapped for `header`."""
    return (svg("", body).replace('stop-color="#FFA94D"', 'stop-color="#3A3A3C"')
            .replace('stop-color="#F0602A"', 'stop-color="#111113"').replace("#1E2A44", header))
open("final-dark-orange.svg", "w").write(dark("#F2742E"))
open("final-dark-charcoal.svg", "w").write(dark("#56565C"))
