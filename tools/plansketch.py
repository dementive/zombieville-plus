"""Concept sketches of the maps, to scale: one SVG unit = one tile (5 m), x = column, y = row, as in a map's grid.   python tools/plansketch.py -> docs/plans/*.svg"""
import math, random
from pathlib import Path
OUT = Path(__file__).resolve().parent.parent / "docs/plans"
class Map:
    def __init__(s, id, title, line, w, h, ground, outside): s.id, s.title, s.line, s.w, s.h, s.o, s.t = id, title, line, w, h, [], []; s.bg, s.out = ground, outside
    def raw(s, x): s.o.append(x)
    def path(s, pts, fill="none", stroke="none", sw=0, closed=True, smooth=True, dash=None, op=1, cap="round"):
        n = len(pts); d = f"M{pts[0][0]:.2f},{pts[0][1]:.2f}"
        if smooth:
            for i in range(n if closed else n - 1):
                g = (lambda k: pts[k % n]) if closed else (lambda k: pts[max(0, min(n - 1, k))]); a, b, c, e = g(i - 1), g(i), g(i + 1), g(i + 2)
                d += f"C{b[0]+(c[0]-a[0])/6:.2f},{b[1]+(c[1]-a[1])/6:.2f} {c[0]-(e[0]-b[0])/6:.2f},{c[1]-(e[1]-b[1])/6:.2f} {c[0]:.2f},{c[1]:.2f}"
        else: d += "".join(f"L{x:.2f},{y:.2f}" for x, y in pts[1:])
        s.raw(f'<path d="{d}{"Z" if closed else ""}" fill="{fill}" stroke="{stroke}" stroke-width="{sw}" stroke-linejoin="round" stroke-linecap="{cap}" opacity="{op}"' + (f' stroke-dasharray="{dash}"' if dash else "") + "/>")
    def circle(s, x, y, r, fill="none", stroke="none", sw=0, dash=None, op=1): s.raw(f'<circle cx="{x:.2f}" cy="{y:.2f}" r="{r}" fill="{fill}" stroke="{stroke}" stroke-width="{sw}" opacity="{op}"' + (f' stroke-dasharray="{dash}"' if dash else "") + "/>")
    def box(s, x, y, w, h, a=0, fill="#777", stroke="#0006", sw=.05, r=.08, op=1): s.raw(f'<rect x="{-w/2}" y="{-h/2}" width="{w}" height="{h}" rx="{r}" transform="translate({x:.2f} {y:.2f}) rotate({a:.1f})" fill="{fill}" stroke="{stroke}" stroke-width="{sw}" opacity="{op}"/>')
    def text(s, x, y, t, size=.42, fill="#fff"):
        for i, l in enumerate(t.split("|")): s.t.append(f'<text x="{x}" y="{y + i * size * 1.15:.2f}" font-size="{size}" fill="{fill}" text-anchor="middle" font-family="Segoe UI, Arial" font-weight="700" stroke="#000c" stroke-width="{size*.24:.2f}" stroke-linejoin="round" paint-order="stroke">{l}</text>')
    def go(s, x, y): s.circle(x, y, .32, "#fff", "#222", .07); s.t.append(f'<text x="{x}" y="{y+.14}" font-size=".4" text-anchor="middle" font-family="Segoe UI" font-weight="800" fill="#222">H</text>')
    def save(s):
        k = 56; head = 1.75; import textwrap; lines = textwrap.wrap(s.line, 88)
        svg = f'<svg xmlns="http://www.w3.org/2000/svg" width="{s.w*k}" height="{(s.h+head)*k:.0f}" viewBox="0.5 {.5-head} {s.w} {s.h+head}"><rect x=".5" y="{.5-head}" width="{s.w}" height="{head}" fill="#17171c"/><text x="1" y="{.5-head+.52}" font-size=".5" font-weight="700" font-family="Segoe UI, Arial" fill="#fff">{s.title}</text>' + "".join(f'<text x="1" y="{.5-head+1.0+i*.42}" font-size=".32" font-family="Segoe UI, Arial" fill="#c9c9d2">{l}</text>' for i, l in enumerate(lines)) + f'<clipPath id="c"><rect x=".5" y=".5" width="{s.w}" height="{s.h}"/></clipPath><g clip-path="url(#c)"><rect x=".5" y=".5" width="{s.w}" height="{s.h}" fill="{s.out}"/>' + "\n".join(s.o + s.t) + "</g></svg>"
        OUT.mkdir(exist_ok=True); (OUT / f"{s.id}.svg").write_text(svg, encoding="utf-8")
def polar(c, r, a): a = math.radians(a); return c[0] + math.sin(a) * r, c[1] - math.cos(a) * r        # 0 = up, clockwise
def arc(c, r, a, b, step=8): n = max(2, int(abs(b - a) / step)); return [polar(c, r, a + (b - a) * i / n) for i in range(n + 1)]
def blob(c, rx, ry, seed, wob=.12, n=14): q = random.Random(seed); return [(c[0] + math.sin(i / n * 2 * math.pi) * rx * (1 + (q.random() - .5) * 2 * wob), c[1] - math.cos(i / n * 2 * math.pi) * ry * (1 + (q.random() - .5) * 2 * wob)) for i in range(n)]
def trees(m, inside, seed, col, n=170, r=(.32, .55)):
    q = random.Random(seed)
    for _ in range(n):
        x, y = .5 + q.random() * m.w, .5 + q.random() * m.h
        if not inside(x, y): m.circle(x, y, q.uniform(*r), q.choice(col), "#0004", .04)

# ------------------------------------------------------------------------------------------------ THE CARNEVIL: a giant wheel
C = (9, 8); m = Map("carnevil", "The Carnevil: the Wheel", "Everything turns around a giant merry-go-round. Five slices, five kinds of trouble, and a ghost train that circles the whole fair.", 17, 15, "", "#1d2a20")
trees(m, lambda x, y: math.hypot(x - C[0], y - C[1]) < 7.6, 3, ("#22382a", "#1b2e23", "#294332"))
m.circle(*C, 7.15, "#5b4632")
for i, col in enumerate(("#6b2f3a", "#3f3566", "#2d5560", "#7a5a2a", "#4a4a38")):
    a0 = i * 72 - 36; m.path([C] + arc(C, 6.05, a0 + 3, a0 + 69), col, smooth=False)
m.circle(*C, 6.62, "none", "#2a2320", .5); m.circle(*C, 6.62, "none", "#a89a88", .42, "0.06 0.16"); m.circle(*C, 6.8, "none", "#c9b9a0", .05); m.circle(*C, 6.44, "none", "#c9b9a0", .05)
m.circle(*C, 3.25, "#b08a52"); m.circle(*C, 3.25, "none", "#d9cbb4", .16); m.circle(*C, 3.25, "none", "#b5333a", .16, "0.5 0.5")
for i in range(16): m.path([C] + arc(C, 1.75, i * 22.5, i * 22.5 + 22.5), "#c8b89a" if i % 2 else "#2f6f8a", smooth=False)
m.circle(*C, 1.75, "none", "#7a2028", .14); m.circle(*C, .35, "#e0b04a")
for i in range(5):                                                                              # spokes: rows of stalls, each with gaps
    a = i * 72 - 36
    for r in (3.9, 4.6, 5.3):
        if (i, r) in ((0, 4.6), (2, 4.6), (3, 3.9), (3, 4.6), (3, 5.3), (1, 3.9), (4, 4.6)): continue
        p = polar(C, r, a); m.box(*p, .85, .55, a + 90, ("#c44", "#3d8b8f", "#d79a3a")[int(r * 10 + i) % 3]); m.box(*p, .85, .16, a + 90, "#eadfc8", sw=0)
p = polar(C, 4.75, 0); m.circle(*p, 1.28, "#b9382f", "#3a1512", .06)
for i in range(12): m.path([p] + arc(p, 1.28, i * 30, i * 30 + 15), "#e8dcc4", smooth=False)
m.circle(*p, .16, "#e0b04a")
p = polar(C, 4.9, 72); m.box(*p, 1.5, 1.1, 72, "#c9568a"); m.circle(*p, .42, "#1c0d14"); m.circle(*p, .42, "none", "#f0e6d8", .1, "0.16 0.1")
p = polar(C, 4.75, 144); m.box(*p, 2.1, 1.35, 54, "#26304e", "#d8c9a8", .1); [m.box(p[0] + x, p[1] + y, .34, .22, a, c) for x, y, a, c in ((-.5, .1, 20, "#d04848"), (.2, -.3, 80, "#e0b040"), (.5, .3, 140, "#4aa0a8"), (-.1, .4, 200, "#9a5ab8"))]
for a, r in ((204, 4.3), (216, 5.2), (228, 4.3), (216, 4.2)): m.circle(*polar(C, r, a), .3, "#d9b06a", "#0005", .05)
p = polar(C, 5.45, 203); m.box(*p, .9, .5, 23, "#d8763a"); p = polar(C, 5.45, 229); m.box(*p, .9, .5, 49, "#d8b03a")
for r, a in ((5.35, 272), (5.35, 288), (5.35, 304), (4.2, 296)): m.box(*polar(C, r, a), 1.0, .5, a, "#8a3b2c", "#e0b04a", .07)
m.box(*polar(C, 4.3, 276), .7, .32, 300, "#444"); m.path([polar(C, 6.1, 180), (9, 15.6)], "none", "#8a6a44", 1.3, False); m.box(9, 14.25, 2.6, .3, 0, "#c33"); m.go(9, 11.9)
p = polar(C, 6.62, 40); [m.box(*polar(C, 6.62, 40 + i * 7), .7, .42, 40 + i * 7 + 90 - 90, ("#5a2f7a", "#7a4a9a")[i % 2]) for i in range(4)]
m.text(9, 8.15, "Merry-go-round|of doom", .36); m.text(*[round(v, 2) for v in polar(C, 4.75, 0)], "Big top"); m.text(13.7, 6.4, "Funhouse|that eats", .4); m.text(11.8, 12.1, "Bumper cars", .4); m.text(6.15, 12.05, "Snack attack", .4); m.text(4.35, 6.3, "Freak wagons", .4); m.text(14.1, 2.75, "Ghost train", .4); m.save()

# ------------------------------------------------------------------------------------------------ FROST: thin ice
m = Map("frost", "Mount Kill-a-man-jaro: Thin Ice", "A frozen lake IS the map. Walk around it and you are slow and cornered. Cut across and the ice cracks behind you.", 17, 15, "", "#1f3a44")
L = (8.6, 8.6); land = [(2, 5.5), (2.2, 2.6), (4.5, 1.3), (7.5, 2.0), (10.5, 1.4), (13.8, 1.7), (16, 4), (16.2, 8), (15.8, 12), (13, 14.3), (9, 14.7), (5, 14.3), (2.2, 12.5), (1.5, 9)]
import itertools
def inside_poly(p, x, y):
    k = False; j = len(p) - 1
    for i in range(len(p)):
        if (p[i][1] > y) != (p[j][1] > y) and x < (p[j][0] - p[i][0]) * (y - p[i][1]) / (p[j][1] - p[i][1]) + p[i][0]: k = not k
        j = i
    return k
trees(m, lambda x, y: inside_poly(land, x, y), 5, ("#dfe9f2", "#c5d6e4", "#2f5a52", "#35645a")); m.path(land, "#c9d8e8")
run = [(3.2, 0.2), (3.6, 2.2), (5.6, 3.3), (5.2, 5.0), (3.6, 5.6), (4.0, 7.0), (6.0, 7.6)]
m.path(run, "none", "#eef5fb", 2.0, False); m.path(run, "none", "#9fb8cf", .05, False, dash="0.3 0.2")
lake = [(5.0, 6.6), (6.6, 5.0), (9.0, 4.9), (10.8, 4.2), (12.6, 5.6), (12.4, 7.6), (13.6, 9.4), (12.2, 11.6), (9.8, 11.4), (8.0, 12.6), (5.4, 11.6), (4.6, 9.6), (5.4, 8.2)]
m.path(lake, "#7fb2cf", "#f4f9fd", .3)
for c in ([(7.2, 9.8), (8.4, 9.2), (9.2, 10.0), (10.6, 9.4)], [(8.4, 9.2), (8.2, 8.0), (7.0, 7.4)], [(9.2, 10.0), (9.0, 11.2)], [(10.6, 9.4), (11.6, 10.2)], [(10.4, 6.0), (11.4, 6.6), (11.2, 7.6)]): m.path(c, "none", "#2d5f80", .09, False, False)
for x, y, r in ((7.2, 10.6, .55), (11.7, 8.6, .5), (7.5, 6.1, .42)): m.path(blob((x, y), r, r * .8, int(x * 9)), "#183d58", "#dceaf4", .08)
m.path(blob((9.6, 7.9), 1.25, 1.05, 4), "#e6eff7", "#fff", .08); [m.circle(9.6, 7.8, r, c) for r, c in ((.8, "#1f5a44"), (.55, "#2a7355"), (.28, "#378a66"), (.12, "#ffd95a"))]
m.path([(5.6, 3.4), (7.4, 3.5), (9.6, 3.3), (11.6, 2.9), (13.6, 3.9), (14.4, 6.2), (14.9, 9.0), (14.0, 11.9), (11.4, 13.2), (8.4, 13.9), (5.0, 13.2), (3.1, 11.2), (3.0, 8.4)], "none", "#a68f78", .75, False)
for x, y, a, c, w in ((7.6, 2.55, 4, "#8a4a34", 1.6), (10.0, 2.25, -8, "#7a5236", 1.4), (12.6, 2.35, 12, "#8a4a34", 1.3), (15.1, 5.0, 74, "#6a4a3a", 1.4), (15.7, 7.6, 84, "#7a3f34", 1.3), (15.5, 10.4, 104, "#8a5a3a", 1.4)): m.box(x, y, w, .95, a, c); m.box(x, y, w, .3, a, "#f2f7fb", sw=0)
m.box(3.2, 12.6, 1.6, 1.0, -28, "#a33a32"); m.path([(3.4, 12.2), (13.4, 2.0)], "none", "#20262c", .06, False, False); [m.box(3.4 + 10 * t, 12.2 - 10.2 * t, .42, .2, -46, "#b8433a") for t in (.18, .34, .5, .66, .82)]
m.path([(0.4, 14.3), (4, 14.9), (9, 15.2), (17.6, 14.6)], "none", "#4a525c", .7, False); m.box(12.4, 14.85, 1.1, .5, -3, "#e0a030"); m.box(7.4, 13.95, .9, .6, 8, "#6a4a34"); [m.circle(x, y, .22, "#e8884a", "#ffd08a", .07) for x, y in ((6.2, 13.5), (13.2, 7.1), (6.6, 4.2), (11.4, 12.4))]
m.go(13.4, 12.7)
m.text(3.75, 3.95, "Avalanche|run", .4); m.text(9.6, 9.35, "Christmas|island", .36); m.text(7.0, 10.75, "Thin ice", .38); m.text(10.2, 1.75, "Lodges on the shore", .4); m.text(3.4, 12.75, "Chair lift", .4); m.text(12.4, 14.6, "Snow plow", .36); m.text(11.4, 10.9, "The lake", .5, "#e8f6ff"); m.save()

# ------------------------------------------------------------------------------------------------ GRAVES: the skull
m = Map("graves", "Rest In Pieces: the Skull", "From above the whole graveyard is a grinning skull. You land between the teeth and fight your way up into its head.", 17, 17, "", "#1a1626")
sk = [(9, 1.3), (12.4, 1.9), (15.0, 4.2), (15.6, 7.2), (14.8, 9.6), (14.3, 11.0), (12.6, 11.7), (12.5, 13.4), (12.0, 15.6), (9, 16.3), (6.0, 15.6), (5.5, 13.4), (5.4, 11.7), (3.7, 11.0), (3.2, 9.6), (2.4, 7.2), (3.0, 4.2), (5.6, 1.9)]
trees(m, lambda x, y: inside_poly(sk, x, y), 8, ("#2a2140", "#231b36", "#34284e", "#1f2f2a")); m.path(sk, "#a59a86", "#d8ccb2", .22)
for r in (1.9, 2.9, 3.9):                                                                       # wrinkles of the brain: curved rows of graves
    for a in range(-64, 65, max(9, int(26 / r * 1.1))):
        p = polar((9, 6.9), r + 1.05, a)
        if abs(p[0] - 9) > .75 and p[1] < 5.6: m.box(*p, .5, .24, a, "#6d6a78", "#2b2936", .05); 
m.path([(9.2, 1.4), (8.5, 2.7), (9.6, 3.6), (8.7, 4.7), (9.3, 5.6), (8.2, 6.6)], "none", "#3a2f45", .5, False, False); m.path([(9.2, 1.4), (8.5, 2.7), (9.6, 3.6), (8.7, 4.7), (9.3, 5.6), (8.2, 6.6)], "none", "#7cff5a", .09, False, False)
for x, s in ((6.0, 1), (12.0, -1)): m.path(blob((x, 7.9), 1.75, 1.45, 5 + int(x)), "#2c2438"); m.path(blob((x, 7.95), 1.45, 1.15, 7 + int(x)), "#3f9a35", "#8cff6a", .1); m.circle(x + .3 * s, 7.8, .42, "#c8ff8a", op=.8)
m.path([(9, 9.0), (9.85, 10.7), (9, 10.35), (8.15, 10.7)], "#2c2438", smooth=False); m.box(9, 9.75, .7, .6, 0, "#6a6678")
for i in range(9):                                                                              # the teeth
    a = (i - 4) / 4; x = 9 + a * 2.75; up, lo = 12.35 - a * a * .5, 14.4 - a * a * .75
    if i not in (2, 7): m.box(x, up, .52, .95, a * 8, "#efe6cf", "#5a5266", .07, .16)
    if i not in (4,): m.box(x, lo, .52, .95, -a * 10, "#e4dac2", "#5a5266", .07, .16)
m.box(9.1, .95, 2.4, .95, -6, "#4a3f66", "#8a7ab0", .07); m.box(9.1, 1.45, 3.4, .24, -6, "#3a3052"); m.path([(0.4, 16.9), (9, 17.1), (17.6, 16.9)], "none", "#3d3a48", .8, False); m.box(9, 16.2, 1.4, .24, 0, "#d88a2a")
[m.circle(x, y, .3, "#d9762a", "#5a2a10", .06) for x, y in ((3.6, 10.2), (14.4, 10.2), (6.2, 15.9), (11.8, 15.9), (4.4, 3.6), (13.6, 3.6))]
m.go(9, 13.4)
m.text(9.1, .98, "Chapel, worn as a hat", .36); m.text(6.0, 9.75, "Swamp eye", .4); m.text(12.0, 9.75, "Swamp eye", .4); m.text(12.2, 4.0, "Graves like|brain wrinkles", .4); m.text(5.9, 4.7, "The crack", .4); m.text(9, 11.25, "Crypt nose", .36); m.text(9, 15.45, "Tombstone teeth", .42); m.save()

# ------------------------------------------------------------------------------------------------ BEACH: the bite
m = Map("beach", "Dead Beach: the Bite", "Something huge took a bite out of the coast. At low tide you can run out to the tiki island. At high tide you had better not be on it.", 17, 14, "", "#c98f5a")
sea = [(-1, 9.4), (1.2, 9.2), (2.2, 8.0)] + [q for i in range(8) for q in ((lambda a: [polar((9, 9.2), 6.0, a), polar((9, 9.2), 5.15, a + 10)])(-68 + i * 19.4))] + [(15.6, 8.2), (16.6, 9.3), (19, 9.5), (19, 17), (-1, 17)]
m.path(sea, "#a8683e", "#a8683e", 1.0, smooth=False); m.path(sea, "#2c6f80", "#f0dcc0", .16, smooth=False); m.path([(-1, 12.6), (4, 11.7), (9, 13.4), (14, 11.7), (19, 12.6), (19, 17), (-1, 17)], "#1b4c60")
m.path(arc((9, 9.4), 8.0, -78, 78, 6), "none", "#6a4a30", 1.35, False, cap="butt"); m.path(arc((9, 9.4), 8.0, -78, 78, 6), "none", "#8f6844", 1.15, False, cap="butt"); m.path(arc((9, 9.4), 8.0, -78, 78, 6), "none", "#6a4a30", 1.15, False, dash="0.04 0.22", cap="butt")
for a, c, w in ((-52, "#3f8f8a", 1.5), (-34, "#c8563f", 1.3), (-17, "#d9a03a", 1.4), (17, "#7a4f9a", 1.4), (34, "#3f7fa8", 1.3), (52, "#c8563f", 1.5)): m.box(*polar((9, 9.4), 9.05, a), w, .8, a, c)
isl = (9, 8.9); bars = ((-58, 5.7), (4, 5.6), (62, 5.7))
for a, r in bars: p = polar((9, 9.2), r, a); m.path([p, ((p[0] + isl[0]) / 2 + .5, (p[1] + isl[1]) / 2 - .3), isl], "none", "#b98a5a", .95, False, op=.8); m.path([p, ((p[0] + isl[0]) / 2 + .5, (p[1] + isl[1]) / 2 - .3), isl], "none", "#e6c896", .06, False, dash="0.2 0.2")
m.path(blob(isl, 1.75, 1.35, 3), "#e0b070", "#f6e2c0", .12); m.circle(9, 8.75, .8, "#8a5f34", "#4a3018", .07); [m.path([(9, 8.75)] + arc((9, 8.75), .8, i * 45, i * 45 + 20), "#a8783f", smooth=False) for i in range(8)]; [m.circle(*polar(isl, 1.25, a), .13, "#ff9a3a", "#ffe08a", .05) for a in range(20, 380, 60)]
m.path([(4.3, 7.0), (5.6, 8.6)], "none", "#7a5638", .5, False, False); m.path([(6.2, 9.4), (6.7, 10.1)], "none", "#7a5638", .5, False, False)
m.path([(11.4, 9.6), (12.5, 9.2), (12.1, 10.3)], "#4a5a66", smooth=False); m.path([(11.0, 10.2), (11.8, 10.6), (12.8, 10.3)], "none", "#cfe6ee", .08, False)
for x, y, a in ((1.6, 7.0, 62), (3.1, 8.6, 100)): m.box(x, y, 2.3, 1.15, a, "#e8e0d0", "#8a2f2a", .12, .5); m.box(x, y, .9, .55, a, "#c8563f")
for dx, dy, r in ((0, 0, .62), (-.75, .5, .36), (.75, .5, .36), (-.75, -.5, .36), (.75, -.5, .36)): m.circle(15.3 + dx, 7.7 + dy, r, "#d8a566", "#8a5f34", .08)
for a in (-62, -44, -26, -8, 12, 26, 44, 62): m.circle(*polar((9, 9.4), 6.95, a), .3, ("#d84a4a", "#e8e0d0", "#3f8f8a")[int(a) % 3], "#0004", .05)
m.go(9, 2.9)
m.text(9, 1.45, "Boardwalk bends around the bay", .42); m.text(9, 10.45, "Tiki island", .42); m.text(12.6, 7.35, "Sandbar:|low tide only", .36); m.text(2.6, 6.2, "Ship, bitten|in half", .4); m.text(15.2, 9.0, "Sand castle", .4); m.text(12.1, 11.05, "Hello", .36); m.text(5.0, 12.4, "The tide comes and goes", .46, "#cfeaf2"); m.save()

# ------------------------------------------------------------------------------------------------ AREA 52: the crash
m = Map("area52", "Area 52: the Crash", "The saucer did not land here. It plowed through the whole base. Everything it tore loose now circles above the crater.", 17, 14, "", "#8a4a32")
S = (6.6, 8.3); q = random.Random(4)
for _ in range(46): x, y = .5 + q.random() * 17, .5 + q.random() * 14; m.path(blob((x, y), .5, .3, int(x * 50), .2, 8), "#95543a", op=.6)
for r, c in ((5.9, "#7c4230"), (4.3, "#6a382c"), (2.9, "#4c2a2a")): m.path(blob(S, r, r * .92, int(r * 10), .06, 18), c)
scar = [(18.2, .6), (15.0, 2.6), (12.2, 4.7), (9.6, 6.4), (7.2, 7.9)]; m.path(scar, "none", "#2a1a20", 1.9, False); m.path(scar, "none", "#5a2f7a", 1.1, False); m.path(scar, "none", "#7dff8a", .16, False, dash="0.5 0.35")
[m.path(blob((x, y), .3, .5, int(x * 7), .3, 7), "#8a4ad0", "#d8a0ff", .06) for x, y in ((13.6, 4.7), (11.6, 3.9), (10.6, 6.9), (14.9, 3.7), (9.0, 5.5))]
m.path([(18, 11.2), (14.6, 11.5), (12.2, 11.2)], "none", "#34343c", 1.35, False, cap="butt"); m.path([(18, 11.2), (14.6, 11.5), (12.2, 11.2)], "none", "#e0b040", .07, False, dash="0.35 0.3", cap="butt"); [m.box(x, y, .9, .7, a, "#34343c") for x, y, a in ((11.5, 11.6, 24), (10.8, 10.9, -30), (11.1, 12.4, 60))]
for a in range(-10, 330, 24):
    if a in (38, 62, 134, 230): continue
    m.path(arc(S, 5.35, a - 9, a + 9), "none", "#b8a076", .26, False); m.path(arc(S, 5.35, a - 9, a + 9), "none", "#7a6848", .05, False, dash="0.2 0.08")
for a in (20, 110, 190, 285): p = polar(S, 5.0, a); m.path([p, polar(S, 1.9, a - 9), polar(S, 1.9, a + 9)], "#fff2b0", op=.22, smooth=False); m.circle(*p, .26, "#3a4436", "#fff2b0", .08)
for a, r, w in ((150, 4.35, 1.2), (172, 4.35, 1.0), (208, 4.35, 1.2), (254, 4.3, 1.2), (276, 4.3, 1.0), (305, 4.35, 1.2)): m.box(*polar(S, r, a), w, .7, a + 180, "#5a6a48", "#2a3424", .07)
m.box(11.2, 2.5, 2.4, 1.7, 26, "#5d6b62", "#2a322e", .09, .3); m.box(13.6, 6.6, 2.4, 1.7, 40, "#5d6b62", "#2a322e", .09, .3)
m.circle(*S, 2.3, "none", "#7dffd0", .05, "0.3 0.25"); [m.box(*polar(S, 2.3, a), w, h, a + t, c) for a, w, h, t, c in ((15, .75, .4, 20, "#8a3b3b"), (75, .5, .32, 70, "#eee"), (130, .8, .4, 10, "#48607a"), (190, .5, .5, 45, "#7a6a4a"), (240, .7, .25, 0, "#d9a03a"), (300, .45, .3, 60, "#5a7a4a"))]
m.circle(*S, 1.5, "#8a97a8", "#39424f", .1); m.circle(*S, 1.0, "#a8b6c6", "#5a6675", .06); m.circle(*S, .5, "#4fd8c0", "#1f6f66", .08); [m.circle(*polar(S, 1.25, a), .1, "#d8ff7a") for a in range(0, 360, 30)]
m.box(14.6, 9.7, 2.3, 1.05, 4, "#c9c4bc", "#a83a4a", .12, .45); m.box(16.4, 12.9, 1.3, .8, -8, "#c8563f"); m.box(13.9, 13.0, .5, 1.1, 14, "#d9d2c4", "#a33", .08, .25)
[m.circle(x, y, .22, "#4a7a3a", "#223a1a", .06) for x, y in ((1.3, 1.6), (3.4, 1.2), (6.4, 1.4), (1.1, 13.2), (8.9, 13.6), (16.8, 6.6), (16.5, 8.2))]; m.path(blob((15.9, 5.0), .01, .01, 1), "#000")
m.go(14.8, 11.45)
m.text(6.6, 10.3, "Orbiting junk", .38); m.text(6.6, 8.45, "Saucer", .4); m.text(12.6, 4.0, "The glowing scar", .44); m.text(10.6, 1.75, "Hangar, one half", .36); m.text(14.4, 7.6, "Hangar, other half", .36); m.text(14.5, 9.2, "Diner at the end|of the road", .36); m.text(3.6, 13.3, "Army ring, all guns facing in", .4); m.save()
print("sketches:", *sorted(p.name for p in OUT.glob("*.svg")))
