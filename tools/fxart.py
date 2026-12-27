"""Particle shapes for zcore.fx, drawn as white cartoon sprites (the game tints them). Add shapes to SHAPES.
  sh tools/bl.sh fxart [name ...]      -> art/fx/<name>.png and a contact sheet art/previews/fx_shapes.png
Style: chunky, readable at 30 pixels, soft painted shading inside, a slightly darker lower side. Never thin outlines."""
import sys, math
from pathlib import Path
import numpy as np
import OpenImageIO as oiio
OUT = Path(__file__).resolve().parent.parent / "art/fx"; S = 256
Y, X = np.mgrid[0:S, 0:S]; X = (X + .5) / S * 2 - 1; Y = 1 - (Y + .5) / S * 2                 # -1..1, up is +
R, A = np.hypot(X, Y), np.arctan2(Y, X)
sm = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
inside = lambda d, soft=.025: sm(soft, -soft, d)                                               # from signed distance to coverage
disc = lambda x, y, r: np.hypot(X - x, Y - y) - r
def seg(x0, y0, x1, y1, r):                                                                    # a rounded bar
    dx, dy = x1 - x0, y1 - y0; t = np.clip(((X - x0) * dx + (Y - y0) * dy) / (dx * dx + dy * dy), 0, 1); return np.hypot(X - x0 - t * dx, Y - y0 - t * dy) - r
def melt(*d, k=.12):                                                                           # smooth union
    return -k * np.log(sum(np.exp(-q / k) for q in d))
def poly(points):
    d, s = np.full((S, S), 9.0), np.ones((S, S)); n = len(points)
    for i in range(n):
        (ax, ay), (bx, by) = points[i], points[i - 1]; ex, ey, wx, wy = bx - ax, by - ay, X - ax, Y - ay
        t = np.clip((wx * ex + wy * ey) / (ex * ex + ey * ey), 0, 1); d = np.minimum(d, np.hypot(wx - ex * t, wy - ey * t))
        c1, c2, c3 = Y >= ay, Y < by, ex * wy > ey * wx; s = np.where((c1 & c2 & c3) | (~c1 & ~c2 & ~c3), -s, s)
    return s * d
def lit(d, depth=.35, top=.30):                                                                # painted volume from the distance
    body = np.clip(-d / depth, 0, 1); return np.clip(.62 + .26 * body + top * Y * .6, .35, 1)
def star(n, r0, r1, turn=0): return poly([((r0 if i % 2 == 0 else r1) * math.sin(turn + i * math.pi / n), (r0 if i % 2 == 0 else r1) * math.cos(turn + i * math.pi / n)) for i in range(2 * n)])

def puff(): d = melt(disc(-.34, -.12, .40), disc(.32, -.16, .42), disc(.02, .28, .46), disc(-.02, -.30, .40), k=.05); return d, lit(d, .5)
def puff2(): d = melt(disc(-.40, .10, .34), disc(.10, -.22, .48), disc(.36, .26, .36), disc(-.10, .38, .34), disc(-.38, -.32, .26), k=.05); return d, lit(d, .5)
def star5(): d = star(5, .92, .44) - .05; return d, lit(d)
def spark(): d = R ** .62 * (np.abs(np.cos(A)) ** .62 + np.abs(np.sin(A)) ** .62) - .96; return d * .5, np.clip(1.15 - R * .5, 0, 1)
def ring(): d = np.abs(R - .74) - .12; return d, np.clip(.8 + .2 * Y, 0, 1)
def bubble():
    rim = inside(np.abs(R - .78) - .075, .05); shine = inside(np.hypot((X + .32) * 1.0, (Y - .36) * 1.5) - .16, .05); fill = inside(R - .78) * .28
    a = np.clip(np.maximum(np.maximum(rim, shine), fill), 0, 1); return a, np.clip(.75 + .4 * shine + .15 * Y, 0, 1), "alpha"
def drop(): d = melt(disc(0, -.28, .50), seg(0, -.1, 0, .72, .03), seg(0, -.1, 0, .30, .24), k=.10); return d, lit(d)
def splat():
    rng = np.random.default_rng(4); d = [disc(0, 0, .42)]
    for i in range(11): a = i * math.tau / 11 + rng.uniform(-.2, .2); r = rng.uniform(.55, .80); d += [seg(0, 0, r * math.cos(a), r * math.sin(a), .06), disc(r * math.cos(a), r * math.sin(a), rng.uniform(.08, .15))]
    d = melt(*d, k=.05); return d, lit(d)
def heart(): d = melt(disc(-.32, .26, .38), disc(.32, .26, .38), k=.03); d = np.minimum(d, poly([(-.66, .08), (0, -.80), (.66, .08), (0, .40)]) - .03); return d, lit(d)
def skull():
    d = melt(disc(0, .18, .58), poly([(-.36, -.10), (.36, -.10), (.30, -.62), (-.30, -.62)]) - .06, k=.06); s = lit(d); hole = np.minimum(np.minimum(disc(-.25, .10, .19), disc(.25, .10, .19)), poly([(0, -.10), (-.10, -.28), (.10, -.28)]))
    teeth = np.minimum(np.abs(X - .11), np.abs(X + .11)) - .022; hole = np.minimum(hole, np.maximum(teeth, np.abs(Y + .58) - .12)); return np.maximum(d, -hole), s
def bone(): d = melt(seg(-.5, -.3, .5, .3, .15), disc(-.62, -.20, .19), disc(-.50, -.50, .19), disc(.62, .20, .19), disc(.50, .50, .19), k=.03); return d, lit(d)
def bolt(): d = poly([(.10, .92), (-.52, -.10), (-.08, -.06), (-.28, -.92), (.52, .20), (.06, .14), (.42, .92)]) - .03; return d, np.clip(1.05 - .3 * (Y < 0), 0, 1)
def flake():
    d = [disc(0, 0, .14)]
    for i in range(6):
        a = i * math.pi / 3; c, s = math.cos(a), math.sin(a); d.append(seg(0, 0, .82 * c, .82 * s, .065))
        for b in (.7, -.7): d.append(seg(.50 * c, .50 * s, .50 * c + .28 * math.cos(a + b), .50 * s + .28 * math.sin(a + b), .055))
    d = np.minimum.reduce(d); return d, np.clip(.9 + .1 * Y, 0, 1)
def leaf(): d = np.maximum(np.hypot(X - .42, Y) - .86, np.hypot(X + .42, Y) - .86); v = inside(np.maximum(np.abs(X) - .03, np.abs(Y) - .66)); return d, lit(d) * (1 - .35 * v)
def note(): d = np.minimum.reduce([np.hypot((X + .34) * .85, (Y + .50) * 1.15) - .26, seg(-.08, -.42, -.08, .70, .06), poly([(-.08, .76), (.52, .46), (.52, .16), (-.08, .42)]) - .02]); return d, lit(d)
def gear(): d = np.maximum(R - .62 - .16 * sm(-.25, .25, np.cos(A * 8)), .24 - R); return d, lit(d)
def glow(): a = np.clip(1 - R, 0, 1) ** 2.2; return a, np.ones((S, S)), "alpha"
def smoke(): d = melt(disc(-.2, .0, .5), disc(.26, .12, .44), disc(.02, -.28, .42), k=.08); return inside(d, .30) * .85, lit(d, .7), "alpha"
# ---- shapes added for packs/juice
def cloudy(points, r, k=.05): return melt(*[disc(x, y, r * q) for x, y, q in points], k=k)
def dustring():                                                                                # a rolling ring of dust: uneven, soft, thick
    rng = np.random.default_rng(8); d = []
    for i in range(22): a = i * math.tau / 22 + rng.uniform(-.09, .09); r = rng.uniform(.62, .74); d.append(disc(r * math.cos(a), r * math.sin(a), rng.uniform(.10, .20)))
    d = melt(*d, k=.06); return inside(d, .11) * sm(1.0, .88, R), lit(d, .25), "alpha"
def shock(): a = np.clip(1 - np.abs(R - .80) / .14, 0, 1) ** 1.6 + np.clip((R - .2) / .6, 0, 1) ** 3 * (R < .80) * .35; return np.clip(a, 0, 1), np.ones((S, S)), "alpha"
def ripple(): a = np.clip(1 - np.abs(R - .84) / .06, 0, 1) + .55 * np.clip(1 - np.abs(R - .52) / .05, 0, 1); return np.clip(a, 0, 1), np.ones((S, S)), "alpha"
def pow():                                                                                     # comic impact star
    rng = np.random.default_rng(8); n = 11; pts = []
    for i in range(2 * n): r = (rng.uniform(.78, .96) if i % 2 == 0 else rng.uniform(.42, .52)); a = i * math.pi / n; pts.append((r * math.sin(a), r * math.cos(a)))
    d = poly(pts) - .02; return d, np.clip(.70 + .30 * sm(-.05, -.32, d), 0, 1)
def ray(): d = np.abs(X) - .13 * np.clip(1 - np.abs(Y), 0, 1) ** .7; return d, np.clip(1.1 - .4 * np.abs(Y), 0, 1)     # a speed line, standing upright
def rays():                                                                                    # sunburst behind big moments
    w = np.abs(((A / math.tau * 12) % 1) - .5) * 2; a = sm(.42, .58, w) * np.clip(1 - R, 0, 1) ** .8 * sm(.05, .2, R); return a, np.ones((S, S)), "alpha"
def flame():
    d = melt(disc(0, -.34, .46), seg(0, -.2, .06, .34, .24), seg(.05, .3, -.06, .84, .05), seg(-.26, -.2, -.40, .22, .09), seg(.28, -.2, .44, .10, .08), k=.07)
    core = sm(-.02, -.30, np.maximum(d, Y - .25)); return d, np.clip(.62 + .38 * core, 0, 1)
def ember(): d = melt(disc(0, 0, .42), disc(.22, .18, .24), k=.05); return d, np.clip(.75 + .25 * sm(0, -.4, d), 0, 1)
def snow(): a = sm(1, .35, R); return a, np.clip(.9 + .1 * Y, 0, 1), "alpha"
def confetti(): c, s = math.cos(.35), math.sin(.35); u, v = X * c + Y * s, -X * s + Y * c; d = np.maximum(np.abs(u) - .44, np.abs(v + .10 * np.sin(u * 5)) - .24) - .05; return d, np.clip(.72 + .28 * np.sin(u * 5 + .8), .4, 1)
def coin():
    d = R - .80; inner = R - .60; bar = np.maximum(np.abs(X) - .055, np.abs(Y) - .44)
    s1 = np.maximum(np.abs(np.hypot(X, (Y - .17)) - .17) - .065, -np.maximum(X, .17 - Y)); s2 = np.maximum(np.abs(np.hypot(X, (Y + .17)) - .17) - .065, -np.maximum(-X, Y + .17))
    mark = inside(np.minimum(np.minimum(s1, s2), bar)); return d, np.clip(.70 + .25 * (inner > 0) + .14 * Y, 0, 1) * (1 - .55 * mark * (inner < 0))
def bill():
    c, s = math.cos(.2), math.sin(.2); u, v = X * c + Y * s, -X * s + Y * c; v = v + .12 * np.sin(u * 2.6); d = np.maximum(np.abs(u) - .86, np.abs(v) - .42)
    rim = np.maximum(np.abs(u) - .74, np.abs(v) - .31); o = np.hypot(u, v) - .20; return d, np.clip(.72 + .22 * (rim > 0) + .16 * np.sin(u * 2.6 + 1), .3, 1) * (1 - .35 * inside(o))
def tooth(): d = melt(disc(-.20, .28, .34), disc(.20, .28, .34), seg(-.24, .1, -.26, -.62, .13), seg(.24, .1, .26, -.62, .13), k=.05); return d, lit(d)
def eyeball():
    d = R - .80; iris = np.hypot(X - .14, Y + .05) - .40; pupil = np.hypot(X - .17, Y + .06) - .20; glint = np.hypot(X - .02, Y - .16) - .10
    v = np.clip(.86 + .16 * Y + .10 * sm(-.5, -.1, -d), 0, 1); v = v * (1 - .45 * inside(iris)) * (1 - .85 * inside(pupil)); return d, np.clip(np.maximum(v, inside(glint)), 0, 1)
def ghost():                                                                                   # a small funny soul
    top = np.maximum(np.hypot(X, Y - .22) - .56, -(Y - .1)); body = np.maximum(np.abs(X) - .56 - .04 * np.sin(Y * 8), np.maximum(Y - .3, -(Y + .62 + .14 * np.cos(X * 11)))); d = np.minimum(np.hypot(X, Y - .22) - .56, body)
    face = np.minimum(np.minimum(np.hypot((X + .20) * 1.2, (Y - .24)) - .12, np.hypot((X - .20) * 1.2, (Y - .24)) - .12), np.hypot(X, (Y + .06) * .8) - .11); return d, lit(d, .5) * (1 - .9 * inside(face))
def moth(): d = melt(np.hypot((X + .40) * .9, (Y - .16) * 1.15) - .36, np.hypot((X - .40) * .9, (Y - .16) * 1.15) - .36, np.hypot((X + .30), (Y + .34)) - .22, np.hypot((X - .30), (Y + .34)) - .22, k=.04); body = seg(0, .3, 0, -.4, .08); return np.minimum(d, body), np.clip(lit(d) - .3 * inside(body), 0, 1)
def feather():                                                                                 # a black bird's feather: quill, two halves, a notch
    u = X + .10 * Y * Y - .04; body = np.hypot(u * np.where(u < 0, 3.6, 2.5), Y - .10) - .80; notch = poly([(.10, -.02), (.60, .10), (.60, -.06)]); q = np.minimum(np.abs(u) - .035, 1)
    d = np.minimum(np.maximum(body, -notch), seg(.02, -.95, .0, -.55, .035)); return d, lit(d) * (1 - .3 * inside(q)) * (.88 + .12 * np.sin(Y * 24 + np.abs(u) * 26))
def paper():
    c, s = math.cos(-.25), math.sin(-.25); u, v = X * c + Y * s, -X * s + Y * c; v = v + .08 * np.sin(u * 4); d = np.maximum(np.abs(u) - .60, np.abs(v) - .74)
    line = (np.abs(((v + .10) * 9) % 1 - .5) < .20) & (np.abs(u) < .46) & (v < .28); head = np.maximum(np.abs(u) - .46, np.abs(v - .50) - .10); return d, np.clip((.84 + .12 * np.sin(u * 4)) * (1 - .35 * line) * (1 - .55 * inside(head)), 0, 1)
def shard(): d = poly([(-.16, .90), (.22, .62), (.42, -.30), (.06, -.90), (-.36, -.42), (-.40, .30)]) - .02; f = X + .25 * Y; return d, np.clip(.72 + .28 * (f > .02) - .14 * (f < -.2) + .08 * Y, 0, 1)
def flakes(): d = np.minimum.reduce([disc(-.5, .3, .2), disc(.3, .5, .26), disc(.1, -.3, .22), disc(-.35, -.55, .15), disc(.62, -.2, .15)]); return d, lit(d)
def splat2():
    rng = np.random.default_rng(12); d = [disc(-.05, .05, .38), disc(.18, -.10, .30)]
    for i in range(9): a = rng.uniform(0, math.tau); r = rng.uniform(.5, .84); d += [seg(0, 0, r * .8 * math.cos(a), r * .8 * math.sin(a), .035), disc(r * math.cos(a), r * math.sin(a), rng.uniform(.05, .13))]
    d = melt(*d, k=.05); return d, lit(d)
def splat3():                                                                                  # a long one, thrown towards the top
    rng = np.random.default_rng(5); d = [disc(0, -.42, .30), disc(.06, -.05, .20)]
    for i in range(10): x, y = rng.uniform(-.34, .34), rng.uniform(-.2, .86); d.append(np.hypot((X - x) * 1.7, Y - y) - rng.uniform(.05, .13))
    d = melt(*d, k=.05); return d, lit(d)
def scorch():
    rng = np.random.default_rng(6); w = sum(np.sin(A * n + rng.uniform(0, 7)) * q for n, q in ((5, .06), (9, .05), (14, .035), (23, .02))); return np.clip(1.12 - (R + w) / .78, 0, 1) ** .7 * .95 * sm(.99, .86, R), np.clip(.4 + R * .6, 0, 1), "alpha"
def cracks():
    rng = np.random.default_rng(21); d = [disc(0, 0, .10)]
    for i in range(7):
        a = i * math.tau / 7 + rng.uniform(-.25, .25); x = y = 0; w = .055
        for k in range(4): r = rng.uniform(.17, .26); a2 = a + rng.uniform(-.55, .55); nx, ny = x + r * math.cos(a2), y + r * math.sin(a2); d.append(seg(x, y, nx, ny, w)); (k == 1) and d.append(seg(nx, ny, nx + .22 * math.cos(a2 + 1), ny + .22 * math.sin(a2 + 1), w * .55)); x, y, w = nx, ny, w * .72
    d = np.minimum.reduce(d); return d, np.full((S, S), .8)
def cloud():                                                                                   # soft but painted: thick smoke and fog
    d = melt(disc(-.36, -.10, .34), disc(.30, -.16, .38), disc(.02, .22, .42), disc(-.1, -.34, .30), k=.09); return inside(d + .06, .20), np.clip(lit(d, .55, .45), 0, 1), "alpha"
def duck():
    d = melt(disc(.0, -.30, .46), disc(.26, .30, .34), k=.04); d = np.minimum(d, melt(disc(-.42, -.12, .16), disc(-.62, .08, .07), k=.06)); beak = np.hypot((X - .66) * .8, (Y - .22) * 1.7) - .16; eye = np.hypot(X - .34, Y - .40) - .075
    return np.minimum(d, beak), np.clip(lit(d) * (1 - .45 * inside(beak)) * (1 - .9 * inside(eye)), 0, 1)
def cone():                                                                                    # light falling from a street lamp: point at the top middle
    v = (1 - Y) / 2; half = .05 + .90 * v; a = sm(1.0, .25, np.abs(X) / half) * (1 - v) ** 1.1 * sm(0, .05, v) * sm(1, .8, v)
    return np.clip(a, 0, 1), np.ones((S, S)), "alpha"
def slash():                                                                                   # the swoosh of a blade
    r = np.hypot(X, Y + .55); a = np.arctan2(X, Y + .55); w = .20 * np.clip(1 - np.abs(a) / 1.15, 0, 1) ** .7; d = np.abs(r - 1.05 + .10 * np.abs(a)) - w
    return inside(d, .05) * sm(1.15, .7, np.abs(a)), np.clip(.75 + .5 * (r - .95), .5, 1), "alpha"
def strike():                                                                                  # a tall lightning bolt with two arms
    rng = np.random.default_rng(11); pts = [(.05, 1.0)]
    for i in range(1, 9): pts.append((rng.uniform(-.17, .17) + (.05 if i % 2 else -.05), 1 - i * .25))
    d = [seg(*pts[i], *pts[i + 1], .026 - i * .0018) for i in range(8)]
    for k, s in ((2, 1), (4, -1), (5, 1)): x, y = pts[k]; q = [(x, y), (x + s * .20, y - .14), (x + s * .30, y - .36)]; d += [seg(*q[0], *q[1], .017), seg(*q[1], *q[2], .010)]
    d = np.minimum.reduce(d); return np.clip(inside(d, .02) + .20 * np.clip(1 - np.maximum(d, 0) / .13, 0, 1) ** 2, 0, 1), np.ones((S, S)), "alpha"
def streak(): a = np.clip(1 - np.abs(Y) / (.13 * np.clip(1 - np.abs(X), 0, 1) ** .6 + 1e-3), 0, 1) ** .7; return a, np.ones((S, S)), "alpha"
def bank():                                                                                    # one drifting bank of ground fog, no edge anywhere
    a = sum(k * np.clip(1 - np.hypot((X - x) / rx, (Y - y) / ry), 0, 1) ** 1.6 for x, y, rx, ry, k in ((-.30, -.05, .66, .44, .8), (.28, .04, .68, .50, .8), (0, -.12, .9, .36, .7), (.05, .22, .5, .40, .4)))
    return np.clip(a, 0, 1) * sm(1, .8, R), np.clip(.85 + .15 * Y, 0, 1), "alpha"
def step(): d = np.minimum(np.hypot(X * 1.5, (Y - .25)) - .55, np.hypot(X * 1.7, (Y + .55)) - .33); return inside(d, .10), np.ones((S, S)), "alpha"

SHAPES = {f.__name__: f for f in (cone, slash, strike, streak, bank, step, puff, puff2, star5, spark, ring, bubble, drop, splat, heart, skull, bone, bolt, flake, leaf, note, gear, glow, smoke,
    dustring, shock, ripple, pow, ray, rays, flame, ember, snow, confetti, coin, bill, tooth, eyeball, ghost, moth, feather, paper, shard, flakes, splat2, splat3, scorch, cracks, cloud, duck)}

def save(path, px):
    h, w, c = px.shape; b = oiio.ImageBuf(oiio.ImageSpec(w, h, c, oiio.UINT8)); b.set_pixels(oiio.ROI(), np.ascontiguousarray(px, np.float32)); b.write(str(path))
if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:]; OUT.mkdir(parents=True, exist_ok=True); tiles = []
    for name, fn in SHAPES.items():
        r = fn(); a = np.clip(r[0], 0, 1) if len(r) == 3 else inside(r[0]); v = np.clip(r[1], 0, 1)
        if not args or name in args: save(OUT / f"{name}.png", np.dstack([v * a, v * a, v * a, a]))
        tiles.append((np.dstack([v, v * .92, v * .8]) * a[..., None] + np.array([.10, .11, .16]) * (1 - a[..., None]))[::2, ::2])
    while len(tiles) % 6: tiles.append(np.zeros((S // 2, S // 2, 3)))
    sheet = np.concatenate([np.concatenate(tiles[i:i + 6], 1) for i in range(0, len(tiles), 6)]); p = OUT.parent / "previews/fx_shapes.png"; save(p, sheet); print("SHAPES", len(SHAPES), p)
