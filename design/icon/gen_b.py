# Builds three variations of icon B, reusing the clip-art glasses from concept A.
BEER_DEFS = '''<linearGradient id="beer" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFCB3D"/><stop offset="1" stop-color="#F0921C"/></linearGradient>
<clipPath id="bowl"><path d="M0,0 L250,0 C258,170 205,300 125,305 C45,300 -8,170 0,0 Z"/></clipPath>'''

def mug(x, y, s, sw=30):
    return f'''<g transform="translate({x},{y}) scale({s})"><g transform="rotate(12 160 260)" stroke="#16161A" stroke-width="{sw}" stroke-linejoin="round" stroke-linecap="round">
    <path d="M10,150 C-95,150 -95,360 10,360" fill="none" stroke-width="{sw*2.6}"/>
    <path d="M10,150 C-95,150 -95,360 10,360" fill="none" stroke="#FFE39A" stroke-width="{sw*0.9}"/>
    <rect x="0" y="70" width="320" height="400" rx="36" fill="url(#beer)"/>
    <rect x="42" y="140" width="34" height="280" rx="17" fill="#FFFFFF" opacity="0.5" stroke="none"/>
    <circle cx="170" cy="300" r="14" fill="#FFF4C7" stroke="none"/><circle cx="230" cy="380" r="11" fill="#FFF4C7" stroke="none"/>
    <path d="M-12,95 C-32,35 38,-5 80,25 C100,-15 170,-15 190,20 C220,-12 300,-2 312,45 C352,55 347,115 302,120 C292,155 242,150 227,125 C207,150 162,150 152,120 C132,145 82,140 77,115 C42,135 -7,130 -12,95 Z" fill="#FFFFFF"/>
  </g></g>'''

def wine(x, y, s, sw=30):
    bowl = "M0,0 L250,0 C258,170 205,300 125,305 C45,300 -8,170 0,0 Z"
    return f'''<g transform="translate({x},{y}) scale({s})"><g transform="rotate(-12 125 280)" stroke="#16161A" stroke-width="{sw}" stroke-linejoin="round" stroke-linecap="round">
    <rect x="110" y="300" width="30" height="230" fill="#E6F3FF"/>
    <path d="M25,560 C25,515 225,515 225,560 Z" fill="#E6F3FF"/>
    <path d="{bowl}" fill="#E6F3FF"/>
    <g clip-path="url(#bowl)" stroke="none"><path d="M-20,125 C40,105 90,140 135,125 C185,108 230,135 280,120 L280,330 L-20,330 Z" fill="#C2185B"/></g>
    <path d="{bowl}" fill="none"/>
    <path d="M45,40 C40,110 55,170 85,215" fill="none" stroke="#FFFFFF" stroke-width="20" opacity="0.7"/>
  </g></g>'''

def sparkle(x, y, s):
    return f'<path fill="#FFE066" transform="translate({x},{y}) scale({s})" d="M0,-80 C12,-18 18,-12 80,0 C18,12 12,18 0,80 C-12,18 -18,12 -80,0 C-18,-12 -12,-18 0,-80 Z"/>'

COLORS = ["#34C759", "#34C759", "#FFCC00", "#34C759",
          "#FF9500", "#34C759", "#34C759", "#FF3B30",
          "#34C759", "#FFCC00", "#34C759", None]

def grid(x0, y0, cell, gap, glyphs=False):
    out = []
    for i, c in enumerate(COLORS):
        x = x0 + (i % 4) * (cell + gap); y = y0 + (i // 4) * (cell + gap)
        if c is None:
            out.append(f'<rect x="{x}" y="{y}" width="{cell}" height="{cell}" rx="{cell*0.21:.0f}" fill="#E9E9EE" stroke="#1E2A44" stroke-width="10"/>')
            continue
        out.append(f'<rect x="{x}" y="{y}" width="{cell}" height="{cell}" rx="{cell*0.21:.0f}" fill="{c}"/>')
        if glyphs and c != "#34C759":
            s = cell / 520  # white wine-glass glyph on drinking days
            out.append(f'''<g transform="translate({x + cell/2 - 125*s},{y + cell*0.14}) scale({s})" fill="#FFFFFF">
              <path d="M0,0 L250,0 C258,170 205,300 125,305 C45,300 -8,170 0,0 Z"/><rect x="108" y="290" width="34" height="110"/><path d="M40,425 C40,385 210,385 210,425 Z"/></g>''')
    return "\n".join(out)

def svg(bg, body):
    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024">
<defs><linearGradient id="bg" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFA94D"/><stop offset="1" stop-color="#F0602A"/></linearGradient>{BEER_DEFS}</defs>
<rect width="1024" height="1024" fill="url(#bg)"/>
{body}</svg>'''

def card(x, y, w, h, header):
    return f'''<rect x="{x}" y="{y+18}" width="{w}" height="{h}" rx="90" fill="#000" opacity="0.18"/>
<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="90" fill="#FFFFFF"/>
<path d="M{x},{y+90} A90,90 0 0 1 {x+90},{y} H{x+w-90} A90,90 0 0 1 {x+w},{y+90} V{y+header} H{x} Z" fill="#1E2A44"/>'''

# B1: clinking glasses rise out of a taller header
b1 = card(162, 290, 700, 620, 170) + grid(259, 492, 110, 22) + mug(292, 92, 0.6) + wine(560, 80, 0.56) + sparkle(522, 120, 0.6)
# B2: calendar up-left, big clinking glasses over the bottom-right corner
b2 = card(110, 120, 640, 620, 130) + grid(165, 290, 112, 22) + \
     '<rect x="320" y="100" width="40" height="90" rx="20" fill="#1E2A44" stroke="#FFF" stroke-width="11"/><rect x="500" y="100" width="40" height="90" rx="20" fill="#1E2A44" stroke="#FFF" stroke-width="11"/>' + \
     mug(500, 520, 0.68) + wine(735, 470, 0.66) + sparkle(745, 440, 0.55)
# B3: original layout, larger header glass, and glass glyphs on drinking days
b3 = card(162, 200, 700, 680, 175) + \
     '<rect x="318" y="150" width="44" height="110" rx="22" fill="#1E2A44" stroke="#FFF" stroke-width="12"/><rect x="662" y="150" width="44" height="110" rx="22" fill="#1E2A44" stroke="#FFF" stroke-width="12"/>' + \
     mug(400, 215, 0.3, 36) + wine(530, 212, 0.27, 36) + grid(223, 410, 125, 26, glyphs=True)
for name, body in [("b1", b1), ("b2", b2), ("b3", b3)]:
    open(f"{name}.svg", "w").write(svg("", body))

# Final: B3 with the white wine-glass silhouette in the header.
HEADER_GLASS = '''<g transform="translate(472,232) scale(0.32)" fill="#FFFFFF">
  <path d="M0,0 L250,0 C258,170 205,300 125,305 C45,300 -8,170 0,0 Z"/><rect x="110" y="290" width="30" height="110"/><path d="M40,420 C40,385 210,385 210,420 Z"/></g>'''
RINGS = '<rect x="318" y="150" width="44" height="110" rx="22" fill="#1E2A44" stroke="#FFF" stroke-width="12"/><rect x="662" y="150" width="44" height="110" rx="22" fill="#1E2A44" stroke="#FFF" stroke-width="12"/>'
final = card(162, 200, 700, 680, 175) + RINGS + HEADER_GLASS + grid(223, 410, 125, 26, glyphs=True)
open("final.svg", "w").write(svg("", final))
# Dark appearance: same art on a near-black background.
open("final-dark.svg", "w").write(svg("", final).replace('stop-color="#FFA94D"', 'stop-color="#3A3A3C"').replace('stop-color="#F0602A"', 'stop-color="#111113"'))
