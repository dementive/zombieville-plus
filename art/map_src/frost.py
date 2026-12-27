# Mount Kill-a-man-jaro: a snowed-in ski resort. 1 unit = 100 game units; a player is about 1.2 tall, a zombie about 1.3.
# The front of everything is +X. In the game's usual view (yaw 180) +Y here is right on the screen and -X is up on the screen.
import math
from math import sin, cos, pi, tau
WOOD, DARKWOOD, LOG, PLANK = (.27, .165, .09), (.15, .095, .065), (.33, .205, .11), (.38, .25, .14)
RED, CREAM, TEAL, NAVY, MUST = (.42, .075, .06), (.50, .45, .34), (.08, .25, .28), (.10, .16, .28), (.50, .33, .08)
PINE, SNOW, ICE, ROCK, IRON = (.10, .21, .15), (.62, .70, .82), (.36, .56, .68), (.25, .26, .31), (.17, .18, .20)
DARK, STONE, GINGER, ICING = (.05, .045, .07), (.29, .28, .30), (.42, .22, .09), (.66, .66, .66)
WARM, FIRE, PINK, COLD, LIME = (1, .50, .13), (1, .30, .05), (1, .16, .30), (.20, .60, 1), (.35, .95, .30)
rnd = random.Random
V3 = lambda *a: Vector(a)

# ---------------------------------------------------------------------------------------- materials of the mountain
def _snow(t, base, o):
    """Painted snow: blue in the hollows, almost white on top, soft."""
    k = t.light(.34, .05, .42, .12); b = np.array(base); lo, hi = b * [.44, .55, .76], np.minimum(b * [1.40, 1.32, 1.18], .97)
    return lerp(lerp(np.broadcast_to(lo, (len(k), 3)), b, smooth(.10, .52, k)), hi, smooth(.52, .92, k))
def _crag(t, base, o):
    """Rock with snow on everything flat enough to hold it."""
    k = t.light(.20, .10, .5, .14); s = 1 / 3.2
    band = noise3(t.p * [.25, .25, 1.6], .9, t.seed); c = tones(base, k + .30 * (smooth(.35, .65, band) - .5))
    w = noise3(t.p, .8, t.seed + 2) * .7 + noise3(t.p, 2.6, t.seed + 3) * .3
    return lerp(c, _snow(t, SNOW, o), smooth(o.get("line", .60), o.get("line", .60) + .14, t.n[:, 2] + .34 * (w - .5)))
def _pond(t, base, o):
    """Clear dark ice: frosty rim, skate scratches, bubbles, long cracks, and somebody down there."""
    p = t.p; r = np.hypot(p[:, 0] / 5.6, p[:, 1] / 7.6); n = noise3(p, .55, 3); m = noise3(p, 1.7, 5)
    c = lerp(np.broadcast_to(np.array([.10, .24, .34]), (len(p), 3)), np.array([.22, .42, .52]), smooth(.30, .75, n * .7 + m * .3)); c = lerp(c, np.array([.48, .62, .74]), smooth(.72, 1.0, r + .16 * (m - .5)))
    def body(q, scale, col, a):                                                # dark shapes frozen in: (x, y, rx, ry) ovals
        nonlocal c
        d = np.min([np.hypot((p[:, 0] - x * scale[0] - q[0]) / (rx * scale[0]), (p[:, 1] - y * scale[1] - q[1]) / (ry * scale[1])) for x, y, rx, ry in a], 0); c = lerp(c, np.array(col), .62 * smooth(1.12, .72, d))
    man = [(0, 0, .55, .5), (-.95, 0, .72, .46), (-.75, .72, .20, .52), (-.35, 1.10, .42, .16), (-.75, -.72, .2, .52), (-1.15, -1.1, .42, .16), (-2.0, .28, .60, .20), (-2.0, -.30, .62, .20)]
    body((2.2, -4.2), (1, 1), (.05, .13, .12), man); body((2.45, -4.05), (.34, .3), (.62, .58, .16), [(0, -.55, .42, .36), (0, .45, .42, .36)])
    fish = [(0, 0, .72, 2.1), (0, 2.15, .55, .35), (.45, 2.55, .34, .3), (-.45, 2.55, .34, .3), (0, -1.3, .85, .8)]
    body((-2.6, 2.6), (1, 1), (.05, .13, .20), fish); body((-2.35, 1.25), (.3, .3), (.60, .56, .20), [(0, 0, .5, .5)])
    q = np.random.default_rng(8)
    for k in range(34):                                                        # skate scratches: arcs
        x, y, R = q.uniform(-7, 7), q.uniform(-9, 9), q.uniform(2, 7); d = np.abs(np.hypot(p[:, 0] - x, p[:, 1] - y) - R); a = np.arctan2(p[:, 1] - y, p[:, 0] - x); a0 = q.uniform(-3, 3); w = smooth(.7, .3, np.abs((a - a0 + pi) % tau - pi))
        c = lerp(c, np.array([.62, .76, .86]), .55 * w * smooth(.035, .012, d))
    for k in range(9):                                                         # cracks
        x, y, a = q.uniform(-4, 4), q.uniform(-6, 6), q.uniform(0, pi); u = (p[:, 0] - x) * cos(a) + (p[:, 1] - y) * sin(a); v = -(p[:, 0] - x) * sin(a) + (p[:, 1] - y) * cos(a) + .5 * (noise3(p, 1.1, k + 20) - .5) + .16 * (noise3(p, 4, k + 40) - .5)
        c = lerp(c, np.array([.70, .84, .92]), .75 * smooth(3.2, 2.2, np.abs(u)) * smooth(.05, .015, np.abs(v)))
    for k in range(60):
        x, y, r2 = q.uniform(-5, 5), q.uniform(-7, 7), q.uniform(.03, .10); d = np.hypot(p[:, 0] - x, p[:, 1] - y); c = lerp(c, np.array([.55, .70, .78]), .6 * smooth(r2, r2 * .5, d))
    return c * (1 + .10 * (n - .5))[:, None]
def _cobble(t, base, o):
    """Round paving stones with snow left in the joints."""
    p = t.p[:, :2]; g = .62; i = np.floor(p / g).astype(int); best = np.full((len(p), 2), 9.0); who = np.zeros(len(p))
    for dx in (-1, 0, 1):
        for dy in (-1, 0, 1):
            j = i + [dx, dy]; h = (np.sin(j[:, 0] * 127.1 + j[:, 1] * 311.7) * 43758.5) % 1; h2 = (np.sin(j[:, 0] * 269.5 + j[:, 1] * 183.3) * 43758.5) % 1
            d = np.hypot(p[:, 0] - (j[:, 0] + .25 + .5 * h) * g, p[:, 1] - (j[:, 1] + .25 + .5 * h2) * g); new = d < best[:, 0]; best[:, 1] = np.where(new, best[:, 0], np.minimum(best[:, 1], d)); who = np.where(new, h, who); best[:, 0] = np.where(new, d, best[:, 0])
    e = best[:, 1] - best[:, 0]; c = tones(base, .34 + .30 * who + .20 * smooth(.02, .3, e)); w = noise3(t.p, .75, 4)
    c = lerp(c, np.array(SNOW) * .92, smooth(.10, .03, e)); r = np.hypot(p[:, 0], p[:, 1]) / o.get("r", 3.6)
    return lerp(c, np.array(SNOW), smooth(.45, .75, w * .55 + .62 * smooth(.62, 1.0, r)))
def _fir(t, base, o):
    """Needles in short brush strokes with snow lying on the outer half of every branch."""
    c = KINDS["fur"](t, base, o); k = t.light(); r = np.hypot(t.p[:, 0], t.p[:, 1]); R = max(r.max(), .1); w = noise3(t.p, 2.2 / t.size * 1.6, t.seed + 6) * .6 + noise3(t.p, 5 / t.size * 1.6, t.seed + 7) * .4
    return lerp(c, _snow(t, SNOW, o), smooth(.50, .62, w + .55 * (smooth(.35, .95, r / R) - .5) + o.get("more", 0)) * smooth(-.05, .25, t.n[:, 2]))
def _igloo(t, base, o):
    """Snow bricks in rings."""
    c = _snow(t, base, o); p = t.p; z = p[:, 2] / .42; row = np.floor(z); a = (np.arctan2(p[:, 1], p[:, 0]) / tau * np.maximum(4, 15 - row * 2.2) + .5 * (row % 2)) % 1; R = np.maximum(np.hypot(p[:, 0], p[:, 1]), .3) * tau / np.maximum(4, 15 - row * 2.2)
    d = np.minimum(np.minimum(z % 1, 1 - z % 1) * .42, np.minimum(a, 1 - a) * R); return lerp(c, np.array(base) * [.42, .54, .78], .55 * smooth(.045, .012, d))
def _cookie(t, base, o):
    """Baked dough: dark edges, crumbs, sugar."""
    c = tones(base, t.light(.24, .08, .5, .2)); c = lerp(c, np.array(base) * [.55, .45, .40], .6 * smooth(.10, .02, t.edge)); g = noise3(t.p, 14 / max(t.size, .5) * 1.5, t.seed); return lerp(c, tones(base, np.full(len(c), .95)), .35 * smooth(.70, .78, g))
KINDS.update(fir=_fir, igloo=_igloo, cookie=_cookie); ROUND.update(fir=60, igloo=180, cookie=50)
KINDS.update(snow=_snow, crag=_crag, pond=_pond, cobble=_cobble); ROUND.update(snow=85, pond=180, cobble=180, crag=28)

# ---------------------------------------------------------------------------------------- shapes
def grid(f, nu, nv, under):
    """A closed lump: the surface f(u, v) for u, v in 0..1 and a flat underside made from under(point) along its rim."""
    V = [f(i / nu, j / nv) for j in range(nv + 1) for i in range(nu + 1)]; w = nu + 1
    F = [(j * w + i, j * w + i + 1, (j + 1) * w + i + 1, (j + 1) * w + i) for j in range(nv) for i in range(nu)]
    rim = [i for i in range(w)] + [j * w + nu for j in range(1, nv + 1)] + [nv * w + i for i in range(nu - 1, -1, -1)] + [j * w for j in range(nv - 1, 0, -1)]
    b = len(V); V += [under(Vector(V[i])) for i in rim]; n = len(rim)
    F += [(rim[k], b + k, b + (k + 1) % n, rim[(k + 1) % n]) for k in range(n)] + [tuple(range(b + n - 1, b - 1, -1))]
    return mesh(V, F)
def slab(o, U, W, thick=.24, nu=12, nv=6, over=.16, seed=0, wavy=.5, col=SNOW, kind="snow"):
    """A fat blanket of snow on a roof: o = corner at the ridge, U along the ridge, W down the slope."""
    o, U, W = Vector(o), Vector(U), Vector(W); N = U.cross(W).normalized(); N = -N if N.z < 0 else N; lu, lw = U.length, W.length
    def f(u, v):
        e = min(u * lu, (1 - u) * lu, (1 - v) * lw) / (thick * 1.3); wob = mnoise.noise(Vector((u * lu * .8, v * lw * .8, seed * 3.7)))
        edge = 1 + (over / lw) * (1 + wavy * 2 * mnoise.noise(Vector((u * lu * .9, 7, seed)))) ; h = thick * min(1, max(0, e) ** .5) * (.92 + .5 * wob) + .02
        return o + U * u + W * (v * edge) + N * h - Vector((0, 0, .12 * max(0, v - .85) / .15))
    return paint(grid(f, nu, nv, lambda p: p - N * .05), kind, col)
def mound(rx, ry, h, at=(0, 0, 0), seed=0, n=22, rings=6, lumps=.35, col=SNOW, power=1.15, kind="snow", **opt):
    """A heap of snow lying on the ground."""
    V, F = [Vector(at) + V3(0, 0, h)], []; k0 = 1.0
    for j in range(1, rings + 1):
        for i in range(n):
            a = i * tau / n; r = j / rings; d = V3(cos(a), sin(a), 0); q = 1 + .45 * lumps * mnoise.noise(d * 1.3 + V3(seed * 5.3, 0, 0)); z = h * max(0, 1 - r ** 2) ** power * (1 + lumps * mnoise.noise(V3(d.x * r * 2.2, d.y * r * 2.2, seed * 3.1)))
            V.append(Vector(at) + V3(d.x * rx * r * q, d.y * ry * r * q, z if j < rings else -.06))
    F += [(0, 1 + i, 1 + (i + 1) % n) for i in range(n)]
    for j in range(rings - 1): F += [(1 + j * n + i, 1 + (j + 1) * n + i, 1 + (j + 1) * n + (i + 1) % n, 1 + j * n + (i + 1) % n) for i in range(n)]
    F.append(tuple(range(len(V) - 1, len(V) - n - 1, -1)))
    return paint(mesh(V, F), kind, col, **opt)
def icicles(a, b, n, size=.38, seed=0):
    r = rnd(seed); a, b = Vector(a), Vector(b)
    for i in range(n):
        l = size * r.uniform(.45, 1.25); p = a.lerp(b, (i + r.uniform(.2, .8)) / n); paint(tube([p + V3(0, 0, .06), p - V3(0, 0, l * .45), p - V3(0, 0, l)], [.055, .035, .006], 5), "gel", ICE)
def logs(a, b, h, r=.17, z0=0, over=.22, col=LOG, seed=0):
    """A wall of round logs from a to b."""
    a, b = V3(*a, 0), V3(*b, 0); d = (b - a).normalized(); n = max(1, round(h / (r * 1.8))); q = rnd(seed)
    for k in range(n):
        z = z0 + r * .9 + k * h / n; o = over * (1 if k % 2 else .55); c = tuple(x * q.uniform(.86, 1.12) for x in col)
        paint(tube([a - d * o + V3(0, 0, z), b + d * o + V3(0, 0, z)], [r * 1.04, r], 8), "wood", c)
def beam(a, b, r=.08, n=6, kind="wood", col=WOOD, r2=None): return paint(tube([a, b], [r, r2 or r], n), kind, col)
def window(at, w, h, yaw=0, col=WARM, bars=(1, 1), frame=CREAM, snow=True):
    """A warm window: glowing pane, chunky frame, a little snow on the sill."""
    M = Matrix.Translation(Vector(at)) @ Matrix.Rotation(yaw, 4, "Z"); parts = [lit(chunk((.05, w, h), (0, 0, 0), bevel=.1, wonk=0), col)]
    for s in (1, -1): parts += [paint(chunk((.12, .09, h + .16), (.02, s * (w / 2 + .02), 0), seed=s), "wood", frame), paint(chunk((.13, w + .22, .10), (.02, 0, s * (h / 2 + .03)), seed=s + 3), "wood", frame)]
    for i in range(bars[0]): parts.append(paint(chunk((.10, .05, h), (.02, -w / 2 + (i + 1) * w / (bars[0] + 1), 0), wonk=.02), "wood", frame))
    for i in range(bars[1]): parts.append(paint(chunk((.10, w, .05), (.02, 0, -h / 2 + (i + 1) * h / (bars[1] + 1)), wonk=.02), "wood", frame))
    if snow: parts.append(paint(blob(.12, (.08, 0, -h / 2 + .06), (.8, w * 3.6, .55), 2), "snow", SNOW))
    for o in parts: o.matrix_world = M @ o.matrix_world
def words(s, size, at, col=WARM, yaw=0, depth=.07, lean=0): return lit(text(s, size, depth, at, (pi / 2 - lean, 0, pi / 2 + yaw)), col)
def board(s, size, at, w, h, back=DARKWOOD, col=WARM, yaw=0, snow=True, posts=0):
    """A sign: thick plank, glowing letters, snow on top. posts = length of two legs."""
    M = Matrix.Translation(Vector(at)) @ Matrix.Rotation(yaw, 4, "Z"); out = [paint(chunk((.14, w, h), (0, 0, 0), seed=len(s)), "wood", back), paint(chunk((.18, w + .12, .08), (0, 0, -h / 2), seed=2), "wood", WOOD)]
    if snow: out.append(paint(blob(.13, (0, 0, h / 2 + .03), (1.0, w * 3.7, .8), 3, .12, len(s)), "snow", SNOW))
    if posts: out += [beam((-.02, s2 * w * .36, -h / 2 - posts), (-.02, s2 * w * .36, 0), .065) for s2 in (1, -1)]
    lines = s.split("\n")
    for i, l in enumerate(lines): out.append(words(l, size, (.10, 0, (len(lines) - 1) * size * .55 - i * size * 1.1)  , col))
    for o in out: o.matrix_world = M @ o.matrix_world
def skis(at, h=1.55, col=RED, yaw=0, lean=.12, gap=.13):
    """A pair of skis stuck upright (tips up)."""
    M = Matrix.Translation(Vector(at)) @ Matrix.Rotation(yaw, 4, "Z") @ Matrix.Rotation(-lean, 4, "Y")
    for s in (1, -1):
        pts = [(0, 0), (0, h * .5), (0, h * .86), (.05, h * .95), (.15, h)]; V = [V3(x + t, s * gap / 2 + w * k, z) for x, z in pts for t, w in ((.018, -.05), (.018, .05), (-.018, .05), (-.018, -.05)) for k in [1 if z < h else .5]]
        F = [(i * 4 + a, i * 4 + (a + 1) % 4, i * 4 + 4 + (a + 1) % 4, i * 4 + 4 + a) for i in range(4) for a in range(4)] + [(3, 2, 1, 0), (16, 17, 18, 19)]
        o = paint(mesh(V, F), "wood", col); o.matrix_world = M; b = paint(chunk((.07, .10, .16), (.04, s * gap / 2, h * .42)), "metal", IRON); b.matrix_world = M @ b.matrix_world
def tri_prism(a, b, c, thick, col, kind="wood"):
    """A thick triangle standing across X (gable ends)."""
    V = [Vector(p) + V3(s * thick / 2, 0, 0) for s in (1, -1) for p in (a, b, c)]
    return paint(mesh(V, [(0, 1, 2), (5, 4, 3), (0, 3, 4, 1), (1, 4, 5, 2), (2, 5, 3, 0)]), kind, col)
def roof_x(x0, x1, y0, zr, half, ze, thick=.12, snow=.26, col=DARKWOOD, seed=0, nu=10, nv=6, cover=.97):
    """A gable roof whose ridge runs along X (front to back) at height zr; eaves at y0 +- half, height ze."""
    for s in (1, -1):
        W = V3(0, s * half, ze - zr); a = V3(x0, y0, zr); L = x1 - x0; n = V3(L, 0, 0).cross(W).normalized(); n = -n if n.z < 0 else n
        V = [a, a + V3(L, 0, 0), a + V3(L, 0, 0) + W, a + W]; V += [p - n * thick for p in V]; paint(mesh(V, [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)]), "wood", col)
        slab(a + V3(.08, 0, 0), (L - .16, 0, 0), W * cover, snow, nu, nv, seed=seed + s)
    paint(blob(snow * .8, (0, 0, 0), (1, 1, .9), 2), "snow", SNOW).matrix_world = Matrix.Translation(((x0 + x1) / 2, y0, zr + snow * .55)) @ Matrix.Diagonal((abs(x1 - x0) / (2 * snow * .8) * .94, 1.1, .8, 1))
def roof_y(y0, y1, xm, zr, front, zf, back, zb, thick=.12, snow=.30, col=DARKWOOD, seed=0, nu=16, nv=7, cover=.97):
    """A gable roof whose ridge runs along Y (left to right)."""
    for s, d, z in ((1, front, zf), (-1, back, zb)):
        W = V3(s * d, 0, z - zr); a = V3(xm, y0, zr); L = y1 - y0; n = V3(0, L, 0).cross(W).normalized(); n = -n if n.z < 0 else n
        V = [a, a + V3(0, L, 0), a + V3(0, L, 0) + W, a + W]; V += [p - n * thick for p in V]; paint(mesh(V, [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)]), "wood", col)
        slab(a + V3(0, .08, 0), (0, L - .16, 0), W * cover, snow, nu if s > 0 else 8, nv if s > 0 else 3, seed=seed + s)
    paint(blob(snow * .8, (0, 0, 0), (1, 1, .9), 2), "snow", SNOW).matrix_world = Matrix.Translation((xm, (y0 + y1) / 2, zr + snow * .55)) @ Matrix.Diagonal((1.1, abs(y1 - y0) / (2 * snow * .8) * .94, .8, 1))
def skull(at, r=.15, yaw=0, pitch=0, eyes=None, col=STUFF.bone):
    M = Matrix.Translation(Vector(at)) @ Matrix.Rotation(yaw, 4, "Z") @ Matrix.Rotation(pitch, 4, "Y")
    out = [paint(blob(r, (0, 0, r * .25), (1.0, .95, .92), 2, .05), "bone", col), paint(chunk((r * .95, r * 1.05, r * .62), (r * .30, 0, -r * .62), bevel=.25), "bone", col)]
    for s in (1, -1): e = ball(r * .27, (r * .80, s * r * .38, r * .16), (.6, 1, 1.1), 1); out.append(lit(e, eyes) if eyes else paint(e, "flat", (.05, .03, .04)))
    out += [paint(chunk((r * .1, r * .06, r * .34), (r * .80, y * r, -r * .70), bevel=.05), "flat", (.10, .07, .06)) for y in (-.3, 0, .3)]
    for o in out: o.matrix_world = M @ o.matrix_world
    return out

# ---------------------------------------------------------------------------------------- landmarks
def lodge():
    """THE LAST RESORT. A log chalet with a tall glass front, an open fire behind it and a moose that watches you."""
    W, X = 4.5, 2.3; A = 1.7                                                    # half width, half depth, where the glass front stands (y)
    paint(chunk((2 * X + .5, 2 * W + .5, .55), (0, 0, .22), bevel=.12), "stone", STONE)
    logs((X, -W), (X, W), 1.75, z0=.45); logs((-X, W), (X, W), 1.75, z0=.45, seed=1); logs((-X, -W), (X, -W), 1.75, z0=.45, seed=2); paint(chunk((.2, 2 * W, 1.8), (-X, 0, 1.3)), "wood", DARKWOOD)
    for s in (1, -1): o = tri_prism((0, -X, 2.1), (0, X, 2.1), (0, 0, 4.7), .2, PLANK); o.matrix_world = Matrix.Translation((0, s * W, 0)) @ Matrix.Rotation(pi / 2, 4, "Z"); window((.0, s * (W + .12), 3.0), .7, .7, s * pi / 2)
    roof_y(-W - .65, W + .65, 0, 4.95, X + .95, 1.95, X + .8, 2.1, snow=.36, seed=3, nu=22, nv=8, col=(.26, .10, .06), cover=.76)
    icicles((X + 1.0, -W - .5, 1.86), (X + 1.0, A - 2.2, 1.86), 15, .55, 3); icicles((X + 1.0, A + 2.2, 1.86), (X + 1.0, W + .5, 1.86), 3, .5, 4)
    F = X + 1.15                                                                # the glass front
    tri_prism((F - .25, A - 2.05, .3), (F - .25, A + 2.05, .3), (F - .25, A, 5.0), .16, DARKWOOD)
    for i, (z0, z1) in enumerate(((.75, 2.0), (2.12, 3.25), (3.37, 4.15))):     # glowing panes, narrower towards the top
        a, b = 1.72 * (1 - (z0 - .3) / 4.45), 1.72 * (1 - (z1 - .3) / 4.45); V = [(F - .14, A + s * k, z) for s, k, z in ((-1, a, z0), (1, a, z0), (1, b, z1), (-1, b, z1))]; V += [(x - .06, y, z) for x, y, z in V]
        lit(mesh(V, [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)]), FIRE if i == 0 else WARM)
    for y, w, h, c in ((-.42, .34, .85, WARM), (0, .46, 1.15, (1, .72, .22)), (.40, .32, .75, WARM), (-.12, .26, .62, (1, .9, .45)), (.2, .2, .5, (1, .9, .45))):   # the fire
        x = F - .10 + (.02 if h < .7 else 0); V = [(x, A + y - w / 2, .86), (x, A + y + w / 2, .86), (x, A + y + w * .42, .86 + h * .42), (x, A + y + .05, .86 + h), (x, A + y - w * .5, .86 + h * .40)]; V += [(x - .03, b, c2) for _, b, c2 in V]
        lit(mesh(V, [(0, 1, 2, 3, 4), (9, 8, 7, 6, 5)] + [(k, k + 5, (k + 1) % 5 + 5, (k + 1) % 5) for k in range(5)]), c)
    for s in (1, -1): beam((F - .04, A - s * .62, .80), (F + .02, A + s * .55, .98), .10, 8, col=DARKWOOD)
    for s in (1, -1): beam((F, A + s * 2.1, .15), (F, A - s * .02, 5.05), .12, 8, col=LOG)
    for y in (-.85, 0, .85): beam((F - .05, A + y, .7), (F - .05, A + y, 4.25 - abs(y) * 2.0), .05)
    for z in (.68, 2.06, 3.31): beam((F - .04, A - 1.92 * (1 - (z - .3) / 4.75), z), (F - .04, A + 1.92 * (1 - (z - .3) / 4.75), z), .07)
    roof_x(-.2, F + .55, A, 5.15, 2.55, .75, snow=.32, seed=9, nv=8, col=(.26, .10, .06), cover=.74)
    paint(blob(.36, (.42, .56, 4.70), (1.3, 1.9, .5), 3, .1, 2), "snow", SNOW)
    h = V3(F + .35, A, 4.45)                                                    # the moose above the glass
    paint(chunk((.10, .62, .78), h + V3(-.16, 0, 0), bevel=.3), "wood", WOOD); paint(blob(.24, h, (1, .9, 1), 3), "fur", (.22, .13, .08)); paint(blob(.20, h + V3(.26, 0, -.16), (1.25, .95, .85), 3), "fur", (.27, .17, .11))
    for s in (1, -1):
        eyeball(.075, h + V3(.17, s * .13, .10), (1, s * .4, .2)); paint(tube([h + V3(0, s * .12, .18), h + V3(-.02, s * .55, .34), h + V3(0, s * .95, .72)], [.06, .075, .03], 7), "bone", STUFF.horn)
        for k in (.38, .62, .85): p = h + V3(0, s * k * .98, .22 + k * .42); paint(spike(p, (.1, s * .1, 1), .34, .05), "bone", STUFF.horn)
    paint(chunk((.9, 1.3, 1.35), (X + .15, -2.3, 1.05), bevel=.05), "wood", DARKWOOD); paint(chunk((.10, .85, 1.45), (X + .60, -2.3, 1.0)), "wood", RED); lit(ball(.05, (X + .68, -2.0, .95), n=1), WARM)  # door
    window((X + .19, -3.75, 1.35), .75, .75); window((X + .19, -1.05, 1.35), .6, .75)
    board("THE LAST RESORT", .50, (X + 1.02, -2.45, 2.72), 4.6, .72, NAVY, WARM)
    for s in (1, -1): beam((X + .75, -2.45 + s * 1.9, 2.1), (X + .95, -2.45 + s * 1.9, 2.5), .06)
    c = V3(-1.0, -3.0, 0)                                                       # chimney
    for k in range(5): paint(chunk((1.0, 1.1, .62), c + V3(0, 0, 3.6 + k * .56), bevel=.14, seed=k), "stone", STONE)
    paint(chunk((1.2, 1.3, .22), c + V3(0, 0, 6.3)), "stone", STONE); paint(chunk((.6, .7, .2), c + V3(0, 0, 6.36)), "flat", DARK); [paint(blob(.24, c + V3(x, y, 6.46), (1.2, 1.1, .6), 2, seed=k), "snow", SNOW) for k, (x, y) in enumerate(((.42, .4), (-.45, .1), (.3, -.45), (-.2, .5)))]
    for k in range(9): paint(tube([(X + .55, 3.75 + (k % 3) * .27 + .13 * (k // 3), .32 + .22 * (k // 3)), (X + 1.25, 3.75 + (k % 3) * .27 + .13 * (k // 3), .32 + .22 * (k // 3))], [.13, .13], 8), "wood", LOG)
    skis((X + .42, -4.25, .1), 1.8, TEAL, .1); skis((X + .42, -3.95, .1), 1.6, RED, -.1)
    mound(.7, 2.2, .42, (X + .9, -3.3, 0), 3); mound(.8, 1.0, .5, (X + 1.0, 4.4, 0), 5); mound(1.0, 3.5, .7, (0, W + .6, 0), 8); mound(1.0, 3.0, .6, (0, -W - .6, 0), 9)
    solid((2 * X + .5, 2 * W + .5, 5), (0, 0, 2.5)); solid((1.6, 3.9, 4), (X + .5, A, 2)); lamp((F + 1.1, A, 1.5), FIRE, 9, 1.5); lamp((X + 1.5, -2.4, 1.8), WARM, 5, .8)

def chalet_a():
    """DEAD + BREAKFAST. A red guest house with its gable to the lake and a balcony nobody comes down from."""
    W, X = 2.45, 1.85; paint(chunk((2 * X + .4, 2 * W + .4, .55), (0, 0, .2), bevel=.12), "stone", STONE); paint(chunk((2 * X, 2 * W, 2.1), (0, 0, 1.5), bevel=.03, wonk=.02), "wood", RED)
    for s in (1, -1): tri_prism((s * (X - .08), -W, 2.5), (s * (X - .08), W, 2.5), (s * (X - .08), 0, 4.55), .16, RED); [paint(chunk((.16, .16, 2.1), (s * X, y, 1.5)), "wood", CREAM) for y in (W, -W)]
    roof_x(-X - .45, X + .95, 0, 4.85, W + .7, 2.0, snow=.36, seed=11, nv=8, col=(.30, .07, .05), cover=.74); [icicles((-X - .3, s * (W + .68), 1.95), (X + .85, s * (W + .68), 1.95), 9, .45, 6 + s) for s in (1, -1)]
    for s in (1, -1): beam((X + .88, s * (W + .55), 2.02), (X + .88, 0, 4.68), .10, 8, col=CREAM)
    paint(chunk((.85, 3.9, .14), (X + .40, 0, 2.42)), "wood", PLANK); [beam((X + .74, y, 2.4), (X + .74, y, 3.05), .05, 6, col=CREAM) for y in np.linspace(-1.85, 1.85, 9)]; beam((X + .74, -1.95, 3.06), (X + .74, 1.95, 3.06), .07, 7, col=CREAM); paint(blob(.13, (X + .74, 0, 3.14), (1, 14, .8), 3, .15, 4), "snow", SNOW)
    for s in (1, -1): beam((X + .70, s * 1.8, .1), (X + .70, s * 1.8, 2.4), .09, 7, col=CREAM); window((X + .06, s * .62, 3.15), .62, .85)
    window((X + .06, 1.35, 1.45), 1.05, .85); paint(chunk((.10, .95, 1.6), (X + .05, -1.15, 1.25)), "wood", DARKWOOD); lit(chunk((.05, .5, .42), (X + .10, -1.15, 1.62), wonk=0), WARM); lit(ball(.05, (X + .13, -.82, 1.15), n=1), WARM); paint(chunk((.8, 1.3, .22), (X + .55, -1.15, .12)), "stone", STONE)
    board("DEAD + BREAKFAST", .30, (X + .90, 0, 2.18), 3.3, .46, DARKWOOD, WARM, snow=False)
    c = V3(-.7, 1.2, 0); [paint(chunk((.7, .75, .55), c + V3(0, 0, 3.6 + k * .5), bevel=.14, seed=k), "stone", STONE) for k in range(4)]; paint(chunk((.9, .95, .18), c + V3(0, 0, 5.5)), "stone", STONE); paint(blob(.36, c + V3(0, .1, 5.62), (1.1, 1.1, .5), 2), "snow", SNOW)
    mound(2.1, .75, .55, (-.1, W + .45, 0), 13); mound(2.1, .75, .5, (-.1, -W - .45, 0), 14); solid((2 * X + .4, 2 * W + .4, 4.5), (0, 0, 2.2)); lamp((X + 1.5, .2, 1.6), WARM, 6, 1)
def chalet_b():
    """COLD FEET INN. A long log house: stone below, logs above, a porch under the heavy snow."""
    W, X = 3.1, 1.7; paint(chunk((2 * X + .3, 2 * W + .3, 1.0), (0, 0, .45), bevel=.10), "stone", STONE); logs((X, -W), (X, W), 1.5, z0=.9, seed=5); [logs((-X, s * W), (X, s * W), 1.5, z0=.9, seed=6 + s) for s in (1, -1)]; paint(chunk((.2, 2 * W, 1.5), (-X, 0, 1.65)), "wood", DARKWOOD)
    for s in (1, -1): o = tri_prism((0, -X, 2.3), (0, X, 2.3), (0, 0, 3.9), .2, PLANK); o.matrix_world = Matrix.Translation((0, s * W, 0)) @ Matrix.Rotation(pi / 2, 4, "Z"); window((0, s * (W + .12), 2.85), .6, .6, s * pi / 2)
    roof_y(-W - .6, W + .6, -.1, 4.25, X + 1.35, 2.0, X + .7, 2.3, snow=.38, seed=21, nu=18, nv=8, col=(.07, .19, .21), cover=.76); icicles((X + 1.2, -W - .4, 1.92), (X + 1.2, W + .4, 1.92), 17, .42, 8)
    for y in (-W, -1.05, 1.05, W): beam((X + 1.0, y, 0), (X + 1.0, y, 2.15), .11, 8, col=LOG)
    paint(chunk((1.2, 2 * W + .4, .16), (X + .55, 0, .10)), "wood", PLANK)
    for s in (1, -1): beam((X + 1.0, s * 1.05, .72), (X + 1.0, s * W, .72), .06, 6, col=LOG); window((X + .20, s * 1.95, 1.6), 1.05, .75)
    paint(chunk((.12, .95, 1.55), (X + .20, 0, 1.0)), "wood", TEAL); lit(chunk((.05, .5, .45), (X + .27, 0, 1.35), wonk=0), WARM); lit(ball(.05, (X + .29, .32, .9), n=1), WARM)
    board("COLD FEET INN", .34, (X + 1.38, 0, 2.42), 3.3, .52, NAVY, WARM)
    c = V3(-.9, -1.9, 0); [paint(chunk((.75, .8, .55), c + V3(0, 0, 3.0 + k * .5), bevel=.14, seed=k + 9), "stone", STONE) for k in range(4)]; paint(blob(.40, c + V3(0, .1, 4.95), (1.1, 1.1, .5), 2), "snow", SNOW)
    mound(1.9, .75, .5, (0, W + .5, 0), 23); mound(1.9, .75, .55, (0, -W - .5, 0), 24); solid((2 * X + .4, 2 * W + .4, 4), (0, 0, 2)); [solid((.3, .3, 2), (X + 1.0, y, 1)) for y in (-W, W)]; lamp((X + 1.7, 0, 1.6), WARM, 6, 1)

def xmas_tree():
    """The village Christmas tree. The presents are not from Santa."""
    beam((0, 0, 0), (0, 0, 1.2), .34, 10, "wood", DARKWOOD); r = rnd(5); T = [(2.25, .75, 1.75), (1.95, 1.6, 1.6), (1.62, 2.45, 1.5), (1.28, 3.25, 1.4), (.92, 4.05, 1.25), (.55, 4.8, 1.1)]
    for k, (R, z, h) in enumerate(T):
        n = 18; V = [(0, 0, z + h)]; rows = [(.34, .74), (.68, .36), (1.0, .0)]
        for q, zz in rows:
            for i in range(n): a = (i + k * .5) * tau / n; w = (1.10 if i % 2 else .86) if q == 1 else (1.03 if i % 2 else .97); V.append((R * q * w * cos(a), R * q * w * sin(a), z + h * zz - (.16 if i % 2 and q == 1 else 0)))
        V.append((0, 0, z + .22)); F = [(0, 1 + i, 1 + (i + 1) % n) for i in range(n)]
        for j in range(2): F += [(1 + j * n + i, 1 + (j + 1) * n + i, 1 + (j + 1) * n + (i + 1) % n, 1 + j * n + (i + 1) % n) for i in range(n)]
        F += [(1 + 2 * n + (i + 1) % n, 1 + 2 * n + i, len(V) - 1) for i in range(n)]; paint(mesh(V, F), "fir", PINE)
        for i in range(0, n, 2):                                                # fat snow on some branch tips
            if r.random() < .55: a = (i + 1 + k * .5) * tau / n; q = .90; paint(blob(.24 - .02 * k, (0, 0, 0), (1.3, .95, .42), 2, .14, i), "snow", SNOW).matrix_world = Matrix.Translation((R * q * cos(a), R * q * sin(a), z + .04 + .06 * h)) @ Matrix.Rotation(a, 4, "Z") @ Matrix.Rotation(.52, 4, "Y")
    N = 62
    for i in range(N):                                                         # one long garland of lights, three colours
        u = i / N; z = 1.0 + 4.75 * u; R = 2.22 * (1 - u) ** .92 + .10; a = u * tau * 5.2; lit(ball(.085, (R * cos(a), R * sin(a), z), n=1), (WARM, PINK, COLD)[i % 3])
    for i in range(11):                                                         # ornaments: skulls, eyeballs and bows
        u = .06 + i * .078; z = .92 + 4.6 * u; R = 2.2 * (1 - u) + .12; a = i * 2.39 + .4; p = V3(R * cos(a), R * sin(a), z)
        if i % 3 == 0: skull(p, .15, a)
        elif i % 3 == 1: eyeball(.13, p, (cos(a), sin(a), .1))
        else: paint(ball(.14, p), "silver", (.52, .10, .10) if i % 2 else MUST)
    o = lit(mesh([(s * .06, (.44 if i % 2 == 0 else .19) * sin(i * pi / 5), (.44 if i % 2 == 0 else .19) * cos(i * pi / 5)) for s in (1, -1) for i in range(10)] + [(.14, 0, 0), (-.14, 0, 0)], [(20, i, (i + 1) % 10) for i in range(10)] + [(21, 10 + (i + 1) % 10, 10 + i) for i in range(10)] + [(i, 10 + i, 10 + (i + 1) % 10, (i + 1) % 10) for i in range(10)]), (1, .74, .18)); o.location = (0, 0, 6.15)
    for i, (x, y, s, c, b) in enumerate(((2.0, -1.0, .62, RED, CREAM), (2.35, -.25, .46, TEAL, RED), (1.9, 1.15, .70, CREAM, RED), (2.45, .62, .40, MUST, NAVY), (1.1, -2.0, .55, NAVY, MUST), (.9, 2.1, .5, RED, TEAL))):
        o = [paint(chunk((s, s * 1.1, s * .8), (0, 0, s * .4), seed=i), "cloth", c), paint(chunk((s * 1.04, s * .20, s * .84), (0, 0, s * .4), bevel=.03, wonk=0), "silk", b), paint(chunk((s * .20, s * 1.14, s * .84), (0, 0, s * .4), bevel=.03, wonk=0), "silk", b)] + [paint(blob(s * .17, (0, e * s * .17, s * .90), (.6, 1.2, .8), 2), "silk", b) for e in (1, -1)]
        for q in o: q.matrix_world = Matrix.Translation((x, y, 0)) @ Matrix.Rotation(i * .7, 4, "Z") @ q.matrix_world
    paint(tube([(1.9, 1.2, .5), (1.95, 1.2, .95), (2.05, 1.22, 1.12)], [.085, .075, .10], 8), "skin", SKIN.green); [paint(tube([(2.05, 1.22 + d, 1.14), (2.12 + .03 * k, 1.22 + d * 1.7, 1.34 - .03 * k)], [.038, .03], 6), "skin", SKIN.green) for k, d in enumerate((-.07, -.02, .04, .09))]
    mound(1.5, 1.5, .45, (0, 0, 0), 3); mound(.9, .8, .3, (-1.2, 1.4, 0), 4)
    solid((2.3, 2.3, 5), (0, 0, 2.5)); solid((2.3, 2.3, 5), (0, 0, 2.5), 45); lamp((2.3, 0, 2.6), WARM, 8, .9); lamp((0, 0, 6.6), (1, .7, .3), 6, .6)

def skullcave():
    """The mountain itself has a face, and the chair lift runs into its mouth."""
    def f(u, v):                                                                # a skull-shaped cliff, seen from the front (+X)
        a = pi * (v * .5); b = pi * (u - .5) * 1.02; R = 1 + .10 * mnoise.noise(V3(u * 5, v * 4, 2)); return V3(cos(a) * cos(b) * 3.4 * R - .4, sin(b) * cos(a) * 4.6 * R, sin(a) * 6.6 * R)
    paint(grid(f, 26, 14, lambda p: V3(p.x - .5, p.y, -.2)), "crag", (.60, .60, .70), line=.36)
    for s in (1, -1):
        paint(blob(1, (2.5, s * 1.75, 4.1), (.75, 1.12, .92), 3, .10, s + 2), "flat", (.045, .05, .08)); lit(ball(.30, (3.12, s * 1.55, 4.05), (.6, 1, 1.1), 2), (.25, .95, .85))
        paint(tube([(3.25, s * .45, 4.55), (3.30, s * 1.3, 4.98), (2.9, s * 2.3, 5.30), (2.2, s * 3.0, 5.2)], [.26, .40, .38, .2], 8), "crag", (.60, .60, .68), line=.42); paint(blob(.95, (2.2, s * 2.95, 2.75), (.8, .75, .7), 3, .15, s), "crag", (.60, .60, .70), line=.5)
    paint(mesh([(3.22, 0, 3.75), (3.35, .34, 3.05), (3.35, -.34, 3.05), (2.7, 0, 3.75), (2.7, .34, 3.05), (2.7, -.34, 3.05)], [(0, 2, 1), (3, 4, 5), (0, 1, 4, 3), (0, 3, 5, 2), (1, 2, 5, 4)]), "flat", (.045, .05, .08))
    paint(chunk((2.2, 4.4, 2.5), (2.3, 0, 1.15), bevel=.25), "flat", (.03, .03, .05))
    lip = [V3(3.30 - .5 * abs(cos(a)) ** 3, 2.35 * cos(a), 1.35 + 1.45 * sin(a)) for a in [pi * k / 14 for k in range(15)]]; paint(tube(lip, [.40] * 15, 8), "crag", (.60, .60, .68), line=.45)
    r = rnd(3)
    for k in range(7): y = -1.65 + k * .55; paint(chunk((.42, .48, .72 * r.uniform(.8, 1.15)), (3.30 - .04 * (k - 3) ** 2, y, 2.55 - .06 * (k - 3) ** 2), bevel=.22, wonk=.12, seed=k), "bone", (.58, .57, .52))
    for k in (0, 1, 5, 6): paint(chunk((.46, .5, .8), (3.30 - .04 * (k - 3) ** 2, -1.7 + k * .57, .28), bevel=.22, wonk=.12, seed=k + 9), "bone", (.56, .55, .50))
    mound(1.6, 3.0, 1.1, (2.4, 4.2, 0), 2); mound(1.6, 3.0, 1.2, (2.4, -4.2, 0), 4); mound(2.7, 3.7, 2.3, (-.2, 0, 4.95), 6, power=.8)
    solid((6.5, 9.4, 4), (-.9, 0, 2)); lamp((4.6, 0, 2.6), (.25, .8, .9), 8, .9)

# ---------------------------------------------------------------------------------------- the mountain
def _cliff(seed, w, d, h, peaks):
    def f(u, v):
        y, x = (u - .5) * w, (.5 - v) * d; e = max(0, 1 - abs(2 * u - 1) ** 3.0); q = v * d; n = lambda s, k=0: mnoise.noise(V3(y * s, q * s, seed * 9.1 + k))
        z = 0
        for i, (at, up) in enumerate(((.7, .24), (2.4, .30), (4.4, .27), (6.2, .19))): z += h * up * smooth(at, at + .8, q + 1.3 * n(.30, i) + .4 * n(1.1, i))
        z *= sum(math.exp(-((y - p) / (w * .20)) ** 2) * k for p, k in peaks) * .75 + .35; z *= e * float(smooth(1.0, .80, v)); return V3(x + .35 * n(.8, 7), y + .35 * n(.8, 8), float(z) + .22 * n(.9, 5) * e * min(1, q))
    paint(grid(f, 34, 18, lambda p: V3(p.x, p.y, -.4)), "crag", ROCK, line=.55)
def crag_a(): _cliff(1, 15, 8.4, 6.4, ((-3, 1.0), (4, .8))); solid((5.5, 13, 4), (-1.2, 0, 2))
def crag_b(): _cliff(4, 11, 8.0, 8.2, ((1.0, 1.15),)); solid((5.2, 9.4, 4), (-1.2, 0, 2))
def _ridge(seed, w, d, h):
    """The side of the mountain: snow fields between bands of rock, rising away from the camera."""
    def f(u, v):
        y, q = (u - .5) * w, v * d; n = lambda s, k=0: mnoise.noise(V3(y * s, q * s, seed * 7.7 + k)); z = .10 * h * v
        for i, (at, up) in enumerate(((.8, .13), (4.5, .19), (8.5, .24), (13, .24), (17.5, .20))): z += h * up * smooth(at, at + 1.3, q + 3.2 * n(.13, i) + .9 * n(.5, i))
        z *= (.80 + .55 * n(.06, 20)) * float(max(0, 1 - abs(2 * u - 1) ** 7)); return V3(d / 2 - q + .5 * n(.5, 7), y + .5 * n(.5, 8), float(z) + .30 * n(.45, 5) * min(1, q))
    paint(grid(f, 64, 30, lambda p: V3(p.x, p.y, -.5)), "crag", ROCK, line=.56)
def ridge_a(): _ridge(3, 44, 22, 17)
def ridge_b(): _ridge(8, 44, 22, 20)
def _woods(seed, side=10.0, k=3):
    """A piece of dense forest in one model (nine trees, no bodies: it stands behind the wall)."""
    r = rnd(seed)
    for i in range(k * k):
        old = set(bpy.data.objects); _pine(r.uniform(3.7, 5.9), r.uniform(1.25, 1.65), 3, seed * 10 + i, -.10); M = Matrix.Translation(((i // k - (k - 1) / 2) * side / k + r.uniform(-.8, .8), (i % k - (k - 1) / 2) * side / k + (.5 - i // k % 2) * 1.2 + r.uniform(-.7, .7), 0))
        for o in set(bpy.data.objects) - old: o.matrix_world = M @ o.matrix_world
def woods_a(): _woods(1)
def woods_b(): _woods(2)
def chute():
    """Where the avalanches come from: a steep white gully with a warning nobody reads."""
    def f(u, v):
        y, q = (u - .5) * 14, v * 9; n = lambda s, k=0: mnoise.noise(V3(y * s, q * s, 31 + k)); side = smooth(3.9, 5.6, abs(y) + .7 * n(.4)); z = .62 * q ** 1.18 * (1 - side) + side * (1.0 * q + 2.6 * smooth(.6, 2.2, q + n(.4, 3)) + 1.3 * smooth(4, 5, q + n(.4, 5)))
        return V3(4.5 - q, y, float(z) * float(smooth(1.0, .93, v)) * float(max(0, 1 - abs(2 * u - 1) ** 8)) + .14 * n(.9, 4) * min(1, q))
    paint(grid(f, 34, 16, lambda p: V3(p.x, p.y, -.4)), "crag", ROCK, line=.50)
    for s in (1, -1):
        for k in range(6): x = 4.0 - k * 1.3; z = .62 * max(0, 4.5 - x) ** 1.18; skis((x, s * 3.1, z - .05), .95, RED if s > 0 else MUST, 0, .15, .02)
    solid((6.5, 13, 5), (-1.8, 0, 2.5))

# ---------------------------------------------------------------------------------------- the village
def cocoa():
    """HOT COCOA. The cup on the roof is the size of a zombie."""
    logs((.75, -1.15), (.75, 1.15), .85, .13); logs((-.75, 1.15), (.75, 1.15), .85, .13, seed=1); logs((-.75, -1.15), (.75, -1.15), .85, .13, seed=2); paint(chunk((.14, 2.3, 2.0), (-.78, 0, 1.0)), "wood", PLANK)
    paint(chunk((.52, 2.65, .12), (.82, 0, .98)), "wood", PLANK); [beam((x, y, .9), (x, y, 2.05), .075, 7, col=LOG) for x in (.72, -.7) for y in (1.12, -1.12)]
    roof_y(-1.5, 1.5, -.1, 2.72, 1.2, 1.95, .95, 2.05, snow=.22, nu=10, nv=5, seed=2); icicles((1.12, -1.4, 1.86), (1.12, 1.4, 1.86), 9, .3, 1)
    lit(chunk((.05, 2.0, .9), (-.68, 0, 1.45), wonk=0), (.55, .22, .05))
    for k, y in enumerate((-.75, -.35, .8)): paint(lathe([(0, 0), (.11, 0), (.13, .22), (.10, .22), (.09, .06), (0, .06)], 10), "bone", (RED, CREAM, TEAL)[k]).location = (.86, y, 1.05)
    paint(lathe([(0, 0), (.26, .02), (.30, .3), (.22, .48), (.10, .54), (0, .55)], 12), "metal", STUFF.steel).location = (.70, .28, 1.04)
    c = V3(.15, 0, 2.95); o = paint(lathe([(0, 0), (.50, 0), (.58, .06), (.64, .60), (.66, 1.05), (.60, 1.08), (.56, .95), (0, .93)], 20), "silk", RED); o.location = c                 # the mug
    paint(lathe([(.655, .40), (.67, .42), (.675, .62), (.66, .64)], 20), "cloth", CREAM).location = c; paint(tube([c + V3(.0, .60, .85), c + V3(0, .95, .80), c + V3(0, 1.0, .45), c + V3(0, .60, .25)], [.075, .085, .085, .075], 8), "silk", RED)
    paint(lathe([(0, .96), (.55, .955), (.56, .90)], 18), "gel", (.24, .11, .05)).location = c
    for k, (x, y, z) in enumerate(((.18, -.2, 1.02), (-.2, .12, 1.03), (.16, .28, 1.0), (-.12, -.34, 1.0), (-.02, -.02, 1.16))): paint(chunk((.26, .26, .22), c + V3(x, y, z), (.2 * k, .3, k), .35, .1, k), "bone", (.62, .58, .55))
    board("HOT COCOA", .40, (1.22, 0, 2.22), 2.75, .56, NAVY); solid((1.8, 2.5, 2.4), (0, 0, 1.2)); lamp((1.5, 0, 1.7), WARM, 5, 1.1); mound(.6, .9, .3, (-.5, 1.6, 0), 2); mound(.5, .8, .28, (.2, -1.5, 0), 3)

def rental():
    """SKI RENTAL. No refunds, for obvious reasons."""
    paint(chunk((.14, 3.6, 2.1), (-.85, 0, 1.05)), "wood", PLANK); [paint(chunk((1.7, .14, 2.0), (0, s * 1.75, 1.0), seed=s), "wood", TEAL) for s in (1, -1)]; paint(chunk((1.8, 3.6, .12), (0, 0, .06)), "wood", DARKWOOD)
    paint(chunk((.5, 1.5, .95), (.62, -.95, .52)), "wood", TEAL); paint(chunk((.62, 1.7, .10), (.64, -.95, 1.03)), "wood", PLANK); [beam((.8, y, 0), (.8, y, 2.1), .08, 7, col=LOG) for y in (1.72, -1.72, .0)]
    lit(chunk((.05, 3.2, .5), (-.76, 0, 1.75), wonk=0), (.55, .22, .05)); beam((-.55, .1, 1.25), (-.55, 1.6, 1.25), .05)
    for k in range(5): skis((-.42, .25 + k * .30, .12), 1.45 + .1 * (k % 2), (RED, MUST, TEAL, CREAM, RED)[k], 0, .12, .12)
    for k, y in enumerate((-1.35, -.95, -.55)): paint(tube([(.60, y, 1.10), (.60, y, 1.42)], [.075, .085], 8), "leather", (RED, NAVY, MUST)[k]); paint(tube([(.52, y, 1.13), (.82, y, 1.13)], [.085, .07], 8), "leather", (RED, NAVY, MUST)[k])
    roof_y(-2.05, 2.05, -.35, 2.85, 1.45, 2.05, .75, 2.3, snow=.24, nu=12, nv=5, seed=5); icicles((1.05, -1.9, 1.94), (1.05, 1.9, 1.94), 12, .3, 2)
    board("SKI RENTAL", .44, (1.16, 0, 2.34), 3.4, .62, RED, WARM); board("NO REFUNDS", .19, (1.0, 1.15, 1.72), 1.5, .30, PLANK, (1, .75, .4), snow=False)
    for k, (y, c) in enumerate(((2.05, RED), (2.35, MUST))): skis((.75, y, .02), 1.5, c, .2 - .4 * k, .16)
    mound(.7, .7, .35, (.6, 2.25, 0), 3); mound(.8, .8, .4, (-.4, -2.1, 0), 5); solid((1.95, 3.8, 2.6), (-.05, 0, 1.3)); lamp((1.5, -.4, 1.6), WARM, 5, 1)

def igloo():
    """A cosy igloo. The neon is always on."""
    V = 14; f = lambda u, v: V3(cos(v * pi / 2) * cos(u * tau) * 1.7, cos(v * pi / 2) * sin(u * tau) * 1.7, sin(v * pi / 2) * 1.62)
    pts = [f(i / 20, j / 6) for j in range(6) for i in range(20)] + [V3(0, 0, 1.62)]; F = [(j * 20 + i, j * 20 + (i + 1) % 20, (j + 1) * 20 + (i + 1) % 20, (j + 1) * 20 + i) for j in range(5) for i in range(20)] + [(100 + i, 100 + (i + 1) % 20, 120) for i in range(20)] + [tuple(range(19, -1, -1))]
    paint(mesh(pts, F), "igloo", SNOW)
    A = [V3(0, .78 * cos(a), .92 * sin(a)) for a in [pi * k / 10 for k in range(11)]]; B = [V3(0, p.y * .72, p.z * .74) for p in A]; W = [V3(x, 0, 0) + p for x in (1.2, 2.25) for r in (A, B) for p in r]; m = 11; Q = []
    for i in range(10): Q += [(i, i + 1, 2 * m + i + 1, 2 * m + i), (m + i + 1, m + i, 3 * m + i, 3 * m + i + 1), (2 * m + i, 2 * m + i + 1, 3 * m + i + 1, 3 * m + i)]
    paint(mesh(W, Q), "igloo", SNOW); lit(chunk((.1, .95, .66), (1.62, 0, .30), bevel=.3, wonk=0), WARM)
    lit(tube([V3(2.28, .67 * cos(a), .79 * sin(a)) for a in [pi * k / 14 for k in range(15)]], [.035] * 15, 6), PINK); board("NO\nVACANCY", .22, (1.35, 0, 1.52), 1.35, .56, NAVY, PINK, snow=False)
    paint(tube([(-.5, .4, 1.4), (-.5, .4, 2.0)], [.12, .12], 8), "metal", IRON); mound(.7, 1.0, .35, (1.5, 1.4, 0), 2); mound(.7, .9, .3, (1.4, -1.35, 0), 7); mound(1.2, 2.1, .4, (-1.2, 0, 0), 4)
    solid((2.4, 2.4, 2), (0, 0, 1)); solid((2.4, 2.4, 2), (0, 0, 1), 45); solid((.9, 1.6, 1.3), (1.8, 0, .6)); lamp((2.7, 0, .8), WARM, 4.5, .9)

def sauna():
    """A barrel sauna. Someone stayed in too long."""
    R = 1.2; n = 16
    for k in range(n):
        a = k * tau / n; c = V3(0, cos(a) * R, 1.42 + sin(a) * R); o = paint(chunk((3.4, .50, .14), (0, 0, 0), bevel=.2, seed=k), "wood", tuple(x * (.86 + .28 * ((k * 7) % 5) / 5) for x in LOG)); o.matrix_world = Matrix.Translation(c) @ Matrix.Rotation(a - pi / 2, 4, "X")
    for x in (1.35, -1.35): paint(ring(R + .09, .055, (x, 0, 1.42), (0, pi / 2, 0), 26, 6), "metal", IRON)
    for s in (1, -1): paint(lathe([(0, 0), (R - .06, 0), (R - .06, .08), (0, .08)], 20), "wood", PLANK).matrix_world = Matrix.Translation((s * 1.52, 0, 1.42)) @ Matrix.Rotation(s * pi / 2, 4, "Y")
    paint(chunk((.10, .84, 1.62), (1.64, .1, 1.18)), "wood", DARKWOOD); lit(chunk((.08, .52, .62), (1.70, .1, 1.45), wonk=0), FIRE); [paint(chunk((.05, .05, .62), (1.75, .1, 1.45)), "wood", DARKWOOD)]; paint(blob(.06, (1.75, -.2, 1.0), n=1), "metal", MUST)
    skull((1.735, .1, 1.33), .13, 0)                                            # still waiting for a towel
    for x in (1.0, -1.0): paint(chunk((.35, 2.1, .42), (x, 0, .2), seed=3), "wood", DARKWOOD)
    paint(tube([(-.7, 0, 2.5), (-.7, 0, 3.5)], [.15, .15], 9), "metal", IRON); paint(cone(.27, .02, .22, (-.7, 0, 3.6), n=9), "metal", IRON)
    f = lambda u, v: V3((u - .5) * 3.3, (R + .12) * sin((v - .5) * 2.3) , 1.42 + (R + .08 + .20 * min(1, 5 * min(v, 1 - v, u, 1 - u)) ** .6 * (1 + .4 * mnoise.noise(V3(u * 5, v * 3, 2)))) * cos((v - .5) * 2.3)); paint(grid(f, 12, 8, lambda p: p - V3(0, 0, .15)), "snow", SNOW)
    board("SAUNA", .40, (1.72, 0, 2.86), 1.75, .56, DARKWOOD, FIRE); paint(lathe([(0, 0), (.24, 0), (.27, .34), (.22, .34), (.20, .06), (0, .06)], 12), "wood", PLANK).location = (2.0, 1.1, 0); beam((1.75, .8, .02), (1.62, .72, 1.4), .035)
    icicles((-1.6, 1.28, 1.6), (1.6, 1.28, 1.6), 8, .3, 5); mound(2.0, .8, .4, (0, 1.5, 0), 2); mound(2.0, .8, .4, (0, -1.5, 0), 3); solid((3.5, 2.6, 3), (0, 0, 1.5)); lamp((2.4, .2, 1.5), FIRE, 5, 1.2)

def candy(a, b, r=.10, n=9, hook=0):
    """A red and white candy cane."""
    a, b = V3(*a), V3(*b); d = b - a
    for k in range(n): paint(tube([a + d * (k / n), a + d * ((k + 1) / n)], [r, r], 8), "silk", RED if k % 2 else ICING)
    if hook: pts = [b + V3(0, hook * .28 * (1 - cos(t * pi)), .28 * sin(t * pi)) for t in [k / 6 for k in range(7)]]; [paint(tube([pts[k], pts[k + 1]], [r, r * .98], 8), "silk", ICING if k % 2 == (n % 2 == 0) else RED) for k in range(6)]
def gingerhouse():
    """A gingerbread house gone bad: somebody took a bite, and now it bites back."""
    paint(chunk((2.4, 2.8, 1.7), (0, 0, .85), bevel=.05, wonk=.02), "cookie", GINGER)
    for s in (1, -1): tri_prism((s * 1.12, -1.35, 1.65), (s * 1.12, 1.35, 1.65), (s * 1.12, 0, 3.05), .16, GINGER, "cookie")
    for s in (1, -1):                                                          # roof: icing over cookie tiles
        a = V3(-1.45, 0, 3.22); W = V3(0, s * 1.75, -1.75); V = [a, a + V3(2.9, 0, 0), a + V3(2.9, 0, 0) + W, a + W]; V += [p - V3(0, s * .1, .1) for p in V]; paint(mesh(V, [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)]), "cookie", (.34, .17, .07))
        slab(a + V3(.05, 0, .02), (2.8, 0, 0), W * .62, .16, 12, 5, .3, s + 4, .9, ICING, "snow")
        for i in range(3):
            for j in range(4): p = a + V3(.45 + j * .66 + .3 * (i % 2), 0, 0) + W * (.22 + i * .29); paint(blob(.13, p + V3(0, s * .05, .12), (1, 1, .8), 2), "gel", ((.45, .07, .06), (.12, .34, .12), (.50, .34, .06), (.30, .10, .36))[(i * 2 + j) % 4])
    paint(blob(.16, (0, 0, 3.30), (8.6, 1.3, .8), 3, .1), "snow", ICING)
    paint(tube([(1.46, -1.75, 1.42), (1.46, 0, 3.2), (1.46, 1.75, 1.42)], [.12] * 3, 8), "snow", ICING)
    for k in range(9): y = -1.5 + k * .375; paint(blob(.10, (1.46, y, 3.13 - abs(y) * 1.02 - .10), (.8, 1, 1.5), 2), "snow", ICING)
    for s in (1, -1):
        candy((1.35, s * 1.38, 0), (1.35, s * 1.38, 1.55), .12, 7); e = V3(1.26, s * .66, 1.38)                                                             # evil window eyes
        lit(ball(.27, e, (.35, 1, 1), 2), (1, .72, .08)); paint(ball(.09, e + V3(.09, -s * .06, -.02), (.5, .7, 1.4), 1), "flat", DARK); paint(tube([e + V3(.06, s * .36, .34), e + V3(.10, 0, .20), e + V3(.06, -s * .34, .02)], [.06, .075, .06], 7), "snow", ICING)
        paint(tube([e + V3(.04, .32 * cos(a), .32 * sin(a)) for a in [pi + pi * k / 6 for k in range(7)]], [.05] * 7, 6), "snow", ICING)
    paint(chunk((.10, 1.05, .82), (1.20, 0, .50), bevel=.4, wonk=.02), "flat", DARK); lit(chunk((.05, .8, .34), (1.235, 0, .34), bevel=.4), (.75, .10, .03))
    paint(tube([V3(1.25, .60 * cos(a), .48 + .52 * sin(a)) for a in [tau * k / 16 for k in range(17)]], [.075] * 17, 7), "gel", (.50, .06, .07))
    for k in range(5): y = -.36 + k * .18; paint(spike((1.28, y, .90 - .5 * y * y), (.05, 0, -1), .26, .085), "bone", (.60, .52, .26)); k % 2 and paint(spike((1.28, y, .08), (.05, 0, 1), .22, .08), "bone", (.60, .52, .26))
    for k, (y, z) in enumerate(((.0, .0), (.28, .12), (-.26, .16), (.12, .30))): paint(blob(.30, (-.35 + .3 * k, 1.45 + .02 * k, 2.0 + z * 1.6 - .2), n=2, seed=k), "cookie", (.20, .10, .05)) if k < 0 else None
    paint(chunk((.42, .42, .8), (-.6, .75, 2.85), seed=2), "cookie", (.34, .17, .07)); paint(blob(.27, (-.6, .75, 3.28), (1, 1, .6), 2), "snow", ICING)
    candy((1.9, 1.75, 0), (1.9, 1.75, .95), .09, 6, -1); candy((1.9, -1.75, 0), (1.9, -1.75, .95), .09, 6, 1)
    for k in range(6): a = -.8 + k * .32; paint(blob(.13, (2.1 + .35 * cos(a), -.9 + k * .36, .07), n=2), "gel", ((.45, .07, .06), (.12, .34, .12), (.50, .34, .06))[k % 3])
    mound(1.8, .7, .3, (0, 1.75, 0), 3); mound(1.8, .7, .3, (0, -1.75, 0), 4); solid((2.6, 3.0, 3), (0, 0, 1.5)); lamp((2.2, 0, 1.2), (1, .45, .10), 5, 1.1)

def station():
    """The bottom station of the chair lift: open hall, ticket hut, a lift operator who never goes home."""
    paint(chunk((3.6, 4.6, .14), (0, 0, .07)), "wood", PLANK); [beam((-1.3, s * .5, .1), (0, 0, 3.4), .16, 8, "metal", IRON) for s in (1, -1)]; beam((1.3, 0, .1), (0, 0, 3.4), .16, 8, "metal", IRON); beam((0, 0, 3.0), (0, 0, 4.1), .22, 10, "metal", IRON)
    paint(chunk((1.7, 2.9, .95), (.1, 0, 4.40), bevel=.10), "metal", RED); f = lambda u, v: V3((u - .5) * 1.72 + .08, (v - .5) * 3.0, 4.86 + .26 * min(1, 7 * min(u, 1 - u, v, 1 - v)) ** .5 * (1 + .5 * mnoise.noise(V3(u * 3, v * 4, 1)))); paint(grid(f, 7, 9, lambda p: p - V3(0, 0, .1)), "snow", SNOW)
    words("SKI LIFT", .52, (1.0, 0, 4.36), WARM)
    h = V3(.6, 2.0, 0); paint(chunk((1.5, 1.3, 1.9), h + V3(0, 0, 1.0), bevel=.05), "wood", TEAL); window(h + V3(.77, 0, 1.3), .85, .75); window(h + V3(0, .67, 1.3), .8, .7, pi / 2); f2 = lambda u, v: h + V3((u - .5) * 1.8, (v - .5) * 1.6, 2.0 + .28 * min(1, 7 * min(u, 1 - u, v, 1 - v)) ** .5); paint(grid(f2, 7, 7, lambda p: p - V3(0, 0, .12)), "snow", SNOW)
    q = h + V3(.83, .02, 1.22); paint(blob(.17, q, n=2), "skin", SKIN.green); [eyeball(.05, q + V3(.13, s * .07, .04)) for s in (1, -1)]; paint(chunk((.14, .46, .26), q + V3(-.02, 0, -.28)), "cloth", RED)
    board("KEEP LIMBS\nINSIDE", .22, (1.65, -1.4, 1.25), 1.75, .64, NAVY, (1, .85, .55), posts=.7); mound(.5, 1.4, .3, (1.9, 1.9, 0), 2); mound(1.6, .5, .35, (-.4, 2.6, 0), 6)
    solid((.9, .9, 4), (0, 0, 2)); solid((1.6, 1.4, 2.4), (.6, 2.0, 1.2)); lamp((1.9, .9, 2.6), WARM, 6, 1.1)
def bullwheel():
    paint(ring(1.1, .10, (0, 0, 0), n=26, m=7), "metal", MUST); paint(ring(1.0, .06, (0, 0, .10), n=26, m=6), "metal", IRON); [beam((0, 0, 0), (1.05 * cos(k * tau / 6), 1.05 * sin(k * tau / 6), 0), .06, 6, "metal", CREAM) for k in range(6)]; paint(lathe([(0, -.15), (.24, -.15), (.24, .15), (0, .15)], 10), "metal", IRON)
def pylon():
    """6 units tall (scaled by the map); carries both ropes."""
    beam((0, 0, 0), (0, 0, 6.0), .20, 10, "metal", IRON, .13); beam((0, -1.35, 6.0), (0, 1.35, 6.0), .11, 8, "metal", RED); paint(chunk((.8, .8, .3), (0, 0, .15)), "stone", STONE); paint(blob(.20, (0, 0, 6.12), (1, 6.5, .7), 3), "snow", SNOW)
    for s in (1, -1): [paint(ring(.13, .05, (x, s * 1.1, 6.18), (pi / 2, 0, 0), 12, 6), "metal", MUST) for x in (-.32, 0, .32)]; beam((-.36, s * 1.1, 6.0), (.36, s * 1.1, 6.0), .05, 6, "metal", IRON)
    for k in range(6): beam((.16, -.16, .9 + k * .8), (.16, .16, .9 + k * .8), .025, 5, "metal", IRON)
    mound(.8, .8, .35, (0, 0, 0), 3); solid((.5, .5, 4), (0, 0, 2))
def cable(): beam((0, 0, 0), (1, 0, 0), .035, 6, "flat", (.07, .07, .09))
def chair():
    """Hangs from the rope (origin = the rope). Riders sit at +-0.36."""
    paint(tube([(0, 0, .04), (-.02, 0, -.6), (-.26, 0, -.9), (-.26, 0, -1.35)], [.05, .05, .05, .05], 7), "metal", STUFF.steel); beam((-.26, -.78, -1.35), (-.26, .78, -1.35), .045, 6, "metal", STUFF.steel); paint(chunk((.2, .16, .14), (0, 0, .02)), "metal", IRON)
    for s in (1, -1): paint(tube([(-.26, s * .78, -1.35), (-.24, s * .78, -2.0), (.30, s * .78, -2.02)], [.045] * 3, 6), "metal", STUFF.steel)
    for k in range(3): paint(chunk((.17, 1.5, .06), (-.08 + k * .18, 0, -2.0), seed=k), "wood", RED); paint(chunk((.06, 1.5, .15), (-.27, 0, -1.86 + k * .19), seed=k + 3), "wood", RED)
    paint(blob(.09, (-.27, 0, -1.40), (1, 8, .8), 2), "snow", SNOW)
def bone_man(c, sit=True, hat=RED, legs=True):
    """A skeleton on holiday: bobble hat, goggles, scarf."""
    c = V3(*c); B = STUFF.bone; head = c + V3(.06, 0, .98)
    skull(head, .20, 0, .06, (1, .70, .10)); paint(lathe([(.205, .02), (.225, .05), (.21, .14), (.15, .24), (.05, .29), (0, .29)], 12), "cloth", hat).location = head + V3(-.03, 0, .10); paint(blob(.075, head + V3(-.03, 0, .43), n=2), "fur", CREAM); paint(ring(.215, .035, head + V3(-.03, 0, .13), n=14, m=6), "cloth", CREAM)
    paint(tube([c + V3(0, 0, .02), c + V3(-.02, 0, .40), c + V3(.02, 0, .74)], [.055, .045, .05], 7), "bone", B); [paint(ring(.15 - .015 * k, .030, c + V3(.02, 0, .62 - k * .12), n=12, m=5), "bone", B) for k in range(3)]; paint(chunk((.18, .30, .13), c + V3(0, 0, .04), bevel=.3), "bone", B)
    paint(ring(.12, .055, c + V3(.02, 0, .76), n=12, m=6), "cloth", hat); paint(tube([c + V3(.13, .05, .74), c + V3(.18, .08, .52), c + V3(.17, .07, .34)], [.05, .055, .06], 6), "cloth", hat)
    for s in (1, -1):
        paint(tube([c + V3(0, s * .17, .66), c + V3(.12, s * .24, .42), c + V3(.30, s * .16, .32)], [.040, .036, .040], 6), "bone", B); paint(blob(.055, c + V3(.33, s * .15, .32), n=1), "bone", B)
        if legs: paint(tube([c + V3(.02, s * .10, .02), c + V3(.38, s * .13, .05), c + V3(.42, s * .13, -.38)], [.05, .045, .045], 6), "bone", B); paint(tube([c + V3(.38, s * .13, -.40), c + V3(.54, s * .13, -.42)], [.085, .07], 7), "leather", NAVY); paint(chunk((1.25, .09, .035), c + V3(.52, s * .13, -.50), (0, -.06 * s, .05 * s)), "wood", (RED, MUST)[s > 0])
def rider(): bone_man((-.05, 0, -1.94))
def rider_b(): bone_man((-.05, 0, -1.94), hat=TEAL)

def arch():
    """The gate to the resort."""
    for s in (1, -1): beam((0, s * 3.0, 0), (0, s * 3.0, 3.7), .22, 9, col=LOG); beam((0, s * 3.0, 2.7), (0, s * 2.2, 3.4), .12, 8, col=LOG); paint(chunk((.8, .8, .4), (0, s * 3.0, .2)), "stone", STONE); mound(.8, .8, .4, (.1, s * 3.1, 0), s + 3); solid((.6, .6, 3.5), (0, s * 3.0, 1.7)); lit(ball(.17, (.32, s * 3.0, 2.35)), WARM); paint(chunk((.3, .3, .1), (.32, s * 3.0, 2.58)), "metal", IRON); beam((0, s * 3.0, 2.6), (.36, s * 3.0, 2.62), .04, 6, "metal", IRON)
    beam((0, -3.5, 3.45), (0, 3.5, 3.45), .15, 9, col=LOG); paint(chunk((.18, 6.1, 1.35), (.12, 0, 3.95), bevel=.1, seed=4), "wood", DARKWOOD); paint(blob(.18, (.08, 0, 4.66), (1.1, 16.5, .75), 3, .1), "snow", SNOW)
    words("MOUNT", .34, (.25, 0, 4.36), (1, .75, .4)); words("KILL-A-MAN-JARO", .58, (.25, 0, 3.80), WARM); words("STILL ALIVE?", .55, (-.0, 0, 3.95), PINK, pi)
    for s in (1, -1): o = paint(chunk((.05, .13, 2.2), (0, 0, 0)), "wood", RED if s > 0 else MUST); o.matrix_world = Matrix.Translation((.10 + .04 * s, 0, 5.2)) @ Matrix.Rotation(s * .75, 4, "X")
    skull((.22, 0, 5.15), .34, 0, .15, (1, .65, .1)); lamp((1.0, 0, 3.4), WARM, 7, 1.1)
def signpost():
    """Ski runs for every level of regret."""
    beam((0, 0, 0), (.02, 0, 2.6), .10, 8, col=LOG); paint(blob(.16, (0, 0, 2.64), (1, 1, .7), 2), "snow", SNOW); mound(.6, .6, .3, (0, 0, 0), 2)
    for k, (t2, c, z, y) in enumerate((("EASY", (.12, .34, .13), 2.25, .42), ("HARD", (.10, .22, .46), 1.72, -.40), ("DEAD", (.09, .08, .10), 1.18, .42))):
        s = 1 if y > 0 else -1; V = [(.12, y - .72, z - .20), (.12, y + .72, z - .20), (.12, y + .72, z + .20), (.12, y - .72, z + .20)]; V.insert(2 if s > 0 else 4, (.12, y + s * 1.0, z)); V += [(x - .10, yy, zz) for x, yy, zz in V]
        paint(mesh(V, [(0, 1, 2, 3, 4), (9, 8, 7, 6, 5)] + [(i, i + 5, (i + 1) % 5 + 5, (i + 1) % 5) for i in range(5)]), "wood", c); words(t2, .33, (.16, y + s * .05, z), (1, .80, .5) if k < 2 else (1, .16, .10)); paint(blob(.07, (.07, y, z + .21), (1, 9, .7), 2), "snow", SNOW)
    solid((.3, .3, 2.5), (0, 0, 1.2))
def horn():
    """An alpine horn, three and a half metres of bad ideas."""
    pts = [(0, 1.75, 1.42), (0, 1.0, 1.18), (0, .0, .84), (0, -.9, .52), (0, -1.45, .40), (.05, -1.85, .52), (.12, -2.05, .86)]; paint(tube(pts, [.045, .06, .085, .12, .16, .23, .36], 12), "wood", PLANK); paint(lathe([(.37, 0), (.40, .03), (.36, .06), (.27, -.02), (0, -.12)], 14), "flat", (.06, .04, .04)).matrix_world = Matrix.Translation((.12, -2.05, .85)) @ V3(.07, -.2, .34).to_track_quat("Z", "Y").to_matrix().to_4x4()
    for k, i in enumerate((1, 2, 3)): p = Vector(pts[i]); paint(ring((.075, .10, .135)[k], .03, p, (1.27, 0, 0), 12, 6), "cloth", RED)
    paint(ring(.05, .02, (0, 1.78, 1.43), (1.27, 0, 0), 10, 5), "metal", MUST)
    for y, z in ((.75, 1.02), (-.75, .46)): [beam((s * .32, y, 0), (-s * .05, y, z), .05) for s in (1, -1)]
    board("DO NOT\nBLOW", .30, (.25, .25, 1.95), 1.5, .82, RED, (1, .85, .5), posts=1.45); mound(.5, 1.3, .25, (-.3, -.3, 0), 3); solid((.7, 3.4, 1.4), (0, -.1, .7)); lamp((.9, .2, 2.0), (1, .5, .2), 3.5, .7)
def snowgun_base():
    for a in (0, 2.1, 4.2): beam((.62 * cos(a), .62 * sin(a), .1), (0, 0, .95), .07, 7, "metal", IRON); paint(ring(.17, .07, (.62 * cos(a), .62 * sin(a), .2), (pi / 2, 0, a), 12, 6), "leather", (.10, .10, .11))
    beam((0, 0, .7), (0, 0, 1.12), .12, 9, "metal", IRON); paint(chunk((.42, .42, .5), (-.62, .45, .32)), "metal", TEAL); lit(ball(.06, (-.40, .45, .5), n=1), LIME); mound(.9, .9, .22, (.2, 0, 0), 4); solid((1.0, 1.0, 1.6), (0, 0, .8))
def snowgun_head():
    """Pivot at the origin, blows towards +X."""
    o = paint(lathe([(0, -.85), (.36, -.85), (.52, -.78), (.55, -.3), (.46, .55), (.50, .72), (.44, .74), (.40, .60), (0, .55)], 18), "metal", MUST); o.rotation_euler = (0, pi / 2 - .16, 0); o.location = (0, 0, .42)
    M = Matrix.Translation((0, 0, .42)) @ Matrix.Rotation(pi / 2 - .16, 4, "Y")
    for z, r, c in ((.66, .50, IRON), (-.55, .565, NAVY)): q = paint(ring(r, .05, (0, 0, z), n=22, m=6), "metal", c); q.matrix_world = M @ q.matrix_world
    for k in range(6): q = paint(chunk((.38, .10, .05), (.2 * cos(k * tau / 6), .2 * sin(k * tau / 6), .62), (.5, 0, k * tau / 6)), "metal", STUFF.steel); q.matrix_world = M @ q.matrix_world
    q = lit(ball(.12, (0, 0, .68), n=2), COLD); q.matrix_world = M @ q.matrix_world; paint(blob(.16, (-.05, 0, .98), (3.4, 1.6, .7), 2), "snow", SNOW); beam((-.2, .5, .42), (-.2, -.5, .42), .09, 8, "metal", IRON)
def bonfire():
    for k in range(10): a = k * tau / 10; paint(blob(.18, (.72 * cos(a), .72 * sin(a), .08), (1, 1, .8), 2, .2, k), "stone", STONE)
    for k in range(6): a = k * tau / 6; beam((.55 * cos(a), .55 * sin(a), .02), (-.06 * cos(a), -.06 * sin(a), .85), .09, 7, col=DARKWOOD)
    for k in range(7): a = k * .9; lit(blob(.13, (.24 * cos(a), .24 * sin(a), .10 + .03 * k), n=1, seed=k), FIRE)
    for a, l in ((1.9, 1.2), (4.2, 1.3)): p = V3(1.75 * cos(a), 1.75 * sin(a), .24); d = V3(-sin(a), cos(a), 0) * l * .5; beam(p - d, p + d, .22, 9, col=LOG); paint(blob(.14, p + V3(0, 0, .20), (1, 1, .5), 2), "snow", SNOW)
    paint(mound(1.35, 1.35, .05, (0, 0, 0), 2, col=(.20, .21, .26)), "stone", (.20, .20, .24)); solid((.9, .9, .9), (0, 0, .45)); lamp((0, 0, 1.3), FIRE, 7, 1.7)
def snowman():
    """An honest snowman. Probably."""
    for z, r, k in ((.36, .46, 1), (.88, .33, 2)): paint(blob(r, (0, 0, z), (1, 1, .94), 3, .07, k), "snow", SNOW)
    paint(blob(.25, (.02, 0, 1.33), n=3, wonk=.05), "snow", SNOW); paint(spike((.22, 0, 1.32), (1, 0, -.1), .32, .06), "bone", (.52, .22, .05)); [paint(ball(.04, (.21, s * .10, 1.41), n=1), "flat", DARK) for s in (1, -1)]; [paint(ball(.028, (.235 - abs(k - 2) * .012, -.11 + k * .055, 1.22 + .02 * abs(k - 2)), n=1), "flat", DARK) for k in range(5)]; [paint(ball(.045, (.33 - .03 * k, 0, .98 - .17 * k), n=1), "flat", DARK) for k in range(2)]
    for o in hat(.30, (-.02, 0, 1.44), (0, -.12, .1), (.13, .12, .15), RED): pass
    paint(ring(.23, .065, (0, 0, 1.13), n=16, m=7), "cloth", RED); paint(tube([(.20, .10, 1.12), (.30, .14, .92), (.28, .13, .75)], [.06, .06, .07], 7), "cloth", RED)
    for s in (1, -1): paint(tube([(0, s * .28, .95), (.10, s * .58, 1.08), (.12, s * .85, 1.24)], [.035, .03, .02], 6), "wood", DARKWOOD); paint(tube([(.11, s * .68, 1.13), (.2, s * .80, 1.12)], [.02, .012], 5), "wood", DARKWOOD)
    mound(.75, .75, .16, (0, 0, 0), 5); solid((.7, .7, 1.4), (0, 0, .7))
def swan():
    """An ice sculpture for the gala dinner."""
    B = (.40, .62, .76); paint(chunk((1.5, 1.1, .5), (0, 0, .25), bevel=.12), "snow", SNOW); lit(chunk((1.1, .7, .08), (0, 0, .52), wonk=0), (.10, .42, .85))
    paint(blob(.52, (-.05, 0, .92), (1.35, .85, .72), 3, .04), "gel", B); paint(tube([(.45, 0, 1.0), (.82, 0, 1.3), (.72, 0, 1.75), (.52, 0, 2.02), (.66, 0, 2.22), (.88, 0, 2.16)], [.20, .15, .12, .11, .14, .09], 10), "gel", B); paint(spike((.90, 0, 2.15), (1, 0, -.3), .26, .07), "gel", (.55, .74, .84))
    for s in (1, -1):
        for k in range(4): o = paint(chunk((.95 - .12 * k, .07, .24), (0, 0, 0), bevel=.3), "gel", B); o.matrix_world = Matrix.Translation((-.28 - .05 * k, s * (.44 + .05 * k), 1.05 + .17 * k)) @ Matrix.Rotation(s * .35, 4, "X") @ Matrix.Rotation(.35 + .12 * k, 4, "Y")
    solid((1.5, 1.1, 1.6), (0, 0, .8)); lamp((.6, 0, 1.0), COLD, 4, .8)
def tower():
    """An ice sculpture of a zombie. It took the artist's whole arm."""
    B = (.40, .62, .76); paint(chunk((1.2, 1.2, .5), (0, 0, .25), bevel=.12), "snow", SNOW); lit(chunk((.8, .8, .08), (0, 0, .52), wonk=0), (.08, .55, .70)); paint(blob(.36, (.05, 0, 1.72), (1, 1.05, .95), 3, .05), "gel", B); paint(tube([(0, 0, .85), (0, 0, 1.1), (0, 0, 1.45)], [.26, .30, .20], 10), "gel", B)
    for s in (1, -1): paint(tube([(0, s * .24, 1.32), (.30, s * .32, 1.30), (.66, s * .26, 1.42)], [.10, .09, .08], 8), "gel", B); paint(tube([(0, s * .13, .95), (.02, s * .15, .56)], [.13, .12], 8), "gel", B); paint(ball(.10, (.33, s * .14, 1.78), (.5, 1, 1), 2), "gel", (.68, .84, .90))
    icicles((.62, -.3, 1.34), (.62, -.2, 1.34), 2, .25, 1); icicles((.62, .2, 1.34), (.62, .3, 1.34), 2, .22, 2); paint(chunk((.12, .30, .10), (.36, 0, 1.55), bevel=.3), "gel", (.20, .36, .48)); solid((1.2, 1.2, 1.8), (0, 0, .9)); lamp((.8, 0, 1.0), (.15, .75, .9), 4, .8)

def _pine(h, R, tiers, seed, more=0):
    beam((0, 0, 0), (0, 0, h * .3), .16, 7, "wood", DARKWOOD); n = 12
    for k in range(tiers):
        u = k / tiers; r = R * (1 - u * .78); z = h * (.16 + .70 * u); hh = h * .40 * (1 - u * .35); V = [(0, 0, z + hh)]
        for q, zz in ((.45, .55), (1.0, 0)):
            for i in range(n): a = (i + k * .5) * tau / n + seed; w = (1.10 if i % 2 else .84) if q == 1 else 1; V.append((r * q * w * cos(a), r * q * w * sin(a), z + hh * zz - (.10 * h / 3 if i % 2 and q == 1 else 0)))
        V.append((0, 0, z + hh * .15)); F = [(0, 1 + i, 1 + (i + 1) % n) for i in range(n)] + [(1 + i, 1 + n + i, 1 + n + (i + 1) % n, 1 + (i + 1) % n) for i in range(n)] + [(1 + n + (i + 1) % n, 1 + n + i, 2 * n + 1) for i in range(n)]; paint(mesh(V, F), "fir", PINE, more=more)
    u = (tiers - 1) / tiers; top = h * (.16 + .70 * u + .40 * (1 - u * .35))                       # the cap sits on the real tip, however many tiers
    paint(blob(.20, (0, 0, top - .05), (.8, .8, 1), 2), "snow", SNOW); mound(R * .62, R * .62, .28, (0, 0, 0), seed)
def pine(): _pine(4.2, 1.35, 4, 1, .06); solid((.7, .7, 3), (0, 0, 1.5))
def pine_b(): _pine(3.0, 1.05, 3, 4, .12); solid((.6, .6, 3), (0, 0, 1.5))
def pine_far(): _pine(4.6, 1.55, 3, 2, .06)
def snowcar():
    """A family car that came for the weekend. In November."""
    paint(chunk((3.4, 1.75, .62), (0, 0, .58), bevel=.22, seed=2), "metal", TEAL); paint(chunk((1.8, 1.5, .55), (-.15, 0, 1.08), bevel=.25), "metal", TEAL); [paint(chunk((1.3, 1.54, .34), (-.15, 0, 1.10), bevel=.2, wonk=0), "flat", (.05, .07, .10))]
    for x in (1.05, -1.1): [paint(ring(.22, .12, (x, s * .80, .33), (pi / 2, 0, 0), 14, 7), "leather", (.08, .08, .09)) for s in (1, -1)]
    [lit(ball(.12, (1.66, s * .58, .66), (.5, 1, 1), 1), (.75, .55, .25)) for s in (1, -1)]; f = lambda u, v: V3((u - .5) * 3.3, (v - .5) * 1.7, (.86 + .60 * smooth(.16, .30, u) * smooth(.84, .72, u)) + .30 * min(1, 6 * min(u, 1 - u, v, 1 - v)) ** .5 * (1 + .5 * mnoise.noise(V3(u * 5, v * 3, 4)))); paint(grid(f, 16, 8, lambda p: p - V3(0, 0, .22)), "snow", SNOW)
    skis((-.2, .0, 1.5), 1.6, RED, 0, 1.45); mound(1.2, .8, .5, (-1.2, .9, 0), 3); mound(1.4, .7, .45, (.8, -.95, 0), 6); solid((3.4, 1.8, 1.6), (0, 0, .8))
def lamppost():
    beam((0, 0, 0), (0, 0, 2.7), .075, 8, "metal", IRON); paint(lathe([(0, 0), (.22, 0), (.16, .22), (0, .24)], 10), "metal", IRON); lit(chunk((.26, .26, .34), (0, 0, 2.88), bevel=.15, wonk=0), WARM); [beam((x, y, 2.68), (x, y, 3.08), .03, 5, "metal", IRON) for x in (.15, -.15) for y in (.15, -.15)]
    paint(blob(.20, (0, 0, 3.12), (1.2, 1.2, .75), 2), "snow", SNOW); paint(ring(.20, .07, (.12, 0, 2.25), (0, pi / 2, 0), 16, 7), "fir", PINE); paint(blob(.07, (.20, 0, 2.05), (.7, 1.5, 1), 2), "silk", RED); mound(.42, .42, .2, (0, 0, 0), 4); solid((.3, .3, 3), (0, 0, 1.5)); lamp((0, 0, 2.7), WARM, 6, .9)
def sled():
    """Santa left in a hurry."""
    for s in (1, -1): paint(tube([(-.9, s * .36, .10), (.7, s * .36, .10), (1.0, s * .36, .26), (.95, s * .36, .52)], [.05] * 4, 7), "wood", MUST); [beam((x, s * .36, .1), (x, s * .32, .38), .04) for x in (-.6, .4)]
    [paint(chunk((1.6, .18, .07), (-.1, -.30 + k * .20, .40), seed=k), "wood", RED) for k in range(4)]; o = paint(blob(.48, (-.35, 0, .85), (1, .9, 1.05), 3, .1), "cloth", (.34, .20, .10)); paint(ring(.20, .05, (-.32, 0, 1.33), n=12, m=6), "cloth", CREAM); paint(blob(.24, (-.30, 0, 1.46), (1, 1, .6), 2, .2), "cloth", (.34, .20, .10))
    for k, (x, y, s, c, b) in enumerate(((.28, .1, .40, TEAL, RED), (.35, -.22, .28, CREAM, RED), (.30, .06, .24, RED, CREAM))): z = .44 + (.36 if k == 2 else 0); paint(chunk((s, s, s * .85), (x, y, z + s * .4), (0, 0, k), seed=k), "cloth", c); paint(chunk((s * 1.04, s * .2, s * .9), (x, y, z + s * .4), (0, 0, k), bevel=.03, wonk=0), "silk", b)
    mound(1.2, .7, .14, (0, 0, 0), 3); solid((1.8, .9, 1.2), (-.05, 0, .6))
def barrier():
    """Two units of orange safety net between poles."""
    for y in (-.95, .95): beam((0, y, 0), (.02, y, 1.05), .05, 6, "wood", DARKWOOD); paint(blob(.08, (.02, y, 1.08), n=1), "snow", SNOW)
    for k in range(5): paint(tube([(.02, -.95, .18 + k * .19), (.05, 0, .14 + k * .185), (.02, .95, .18 + k * .19)], [.024] * 3, 4), "cloth", (.55, .20, .04))
    for k in range(9): y = -.8 + k * .2; paint(tube([(.03, y, .16), (.03, y, .94)], [.020] * 2, 4), "cloth", (.55, .20, .04))
    mound(.35, 1.1, .16, (0, 0, 0), 2); solid((.16, 2.0, .44), (0, 0, .22))
def gate(c):
    for y in (-.42, .42): beam((0, y, 0), (0, y, 1.5), .035, 6, "wood", c)
    paint(chunk((.05, .80, .42), (.01, 0, 1.15), bevel=.06), "cloth", c); mound(.3, .7, .12, (0, 0, 0), 2)
def gate_red(): gate((.48, .07, .06))
def gate_blue(): gate((.08, .20, .48))
def siren():
    """Avalanche alarm: the lamp flashes red when the mountain moves."""
    beam((0, 0, 0), (0, 0, 2.5), .08, 8, "metal", STUFF.steel); lit(lathe([(0, .34), (.12, .32), (.17, .2), (.17, 0), (0, 0)], 12), (1, .06, .03)).location = (0, 0, 2.55); paint(chunk((.36, .36, .10), (0, 0, 2.52)), "metal", IRON); [paint(lathe([(.05, 0), (.10, .12), (.24, .34), (.20, .34), (0, .1)], 12), "metal", MUST).matrix_world for _ in ()]
    for s in (1, -1): o = paint(lathe([(.05, 0), (.09, .12), (.24, .34), (.19, .34), (0, .12)], 12), "metal", MUST); o.matrix_world = Matrix.Translation((.05, s * .10, 2.2)) @ Matrix.Rotation(s * -1.2, 4, "X")
    V = [(.10, 0, 1.92), (.10, .50, 1.08), (.10, -.50, 1.08)]; paint(mesh(V + [(x - .06, y, z) for x, y, z in V], [(0, 1, 2), (5, 4, 3), (0, 3, 4, 1), (1, 4, 5, 2), (2, 5, 3, 0)]), "metal", MUST); lit(text("!", .52, .05, (.12, 0, 1.36)), (1, .10, .04)); mound(.5, .5, .25, (0, 0, 0), 3); solid((.3, .3, 2.5), (0, 0, 1.2))

# ---------------------------------------------------------------------------------------- the ground
def pond():
    n = 44; V = [V3(0, 0, .035)]; Rr = lambda a: 1 + .07 * sin(3 * a + 1) + .05 * sin(5 * a)
    for q in (.5, 1.0): V += [V3(5.6 * q * Rr(a) * cos(a), 7.6 * q * Rr(a) * sin(a), .035) for a in [i * tau / n for i in range(n)]]
    V += [V3(5.6 * Rr(a) * cos(a), 7.6 * Rr(a) * sin(a), -.1) for a in [i * tau / n for i in range(n)]]; F = [(0, 1 + i, 1 + (i + 1) % n) for i in range(n)] + [(1 + j * n + i, 1 + (j + 1) * n + i, 1 + (j + 1) * n + (i + 1) % n, 1 + j * n + (i + 1) % n) for j in (0, 1) for i in range(n)] + [tuple(range(len(V) - 1, len(V) - n - 1, -1))]
    paint(mesh(V, F), "pond", (.2, .4, .5))
def pond_rim():
    n = 60; r = rnd(4); V, F = [], []; Rr = lambda a: 1 + .07 * sin(3 * a + 1) + .05 * sin(5 * a); m = 6
    for i in range(n):
        a = i * tau / n; h = .17 + .15 * mnoise.noise(V3(cos(a) * 3, sin(a) * 3, 5)); w = .75 + .45 * mnoise.noise(V3(cos(a) * 2.4, sin(a) * 2.4, 9)); d = V3(5.6 * Rr(a) * cos(a), 7.6 * Rr(a) * sin(a), 0); o = V3(cos(a) / 5.6, sin(a) / 7.6, 0).normalized()
        for k, (u, z) in enumerate(((-.45, -.02), (-.22, .55), (.12, 1.0), (.5, .75), (.85, .28), (1.25, -.06))): V.append(d + o * u * w + V3(0, 0, h * z + .02 + (.04 * mnoise.noise(d + V3(0, 0, k)) if 0 < k < 5 else 0)))
    for i in range(n):
        for k in range(m): F.append((i * m + k, ((i + 1) % n) * m + k, ((i + 1) % n) * m + (k + 1) % m, i * m + (k + 1) % m))
    paint(mesh(V, F), "snow", SNOW)
def pond_crack():
    r = rnd(6)
    def strip(p, a, l, w, deep):
        for k in range(4):
            q = p + V3(cos(a), sin(a), 0) * l / 4; s = V3(-sin(a), cos(a), 0) * w; lit(mesh([p + s, p - s, q - s * .8, q + s * .8, p + s - V3(0, 0, .02), p - s - V3(0, 0, .02), q - s * .8 - V3(0, 0, .02), q + s * .8 - V3(0, 0, .02)], [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)]), (.62, .86, 1)); p = q; a += r.uniform(-.5, .5); w *= .8
            if deep and r.random() < .6: strip(p, a + r.choice((-.9, .9)), l * .45, w * .8, False)
    for k in range(9): strip(V3(0, 0, .065), k * tau / 9 + r.uniform(-.2, .2), 2.3 * r.uniform(.8, 1.2), .045, True)
def pond_hole():
    n = 22; r = rnd(3); R = [2.25 * (1 + .16 * (1 if i % 2 else -1) * r.uniform(.3, 1)) for i in range(n)]
    def disc(k, z, kind, col, **o): V = [V3(0, 0, z)] + [V3(R[i] * k * cos(i * tau / n), R[i] * k * sin(i * tau / n), z) for i in range(n)] + [V3(R[i] * k * cos(i * tau / n), R[i] * k * sin(i * tau / n), -.05) for i in range(n)]; return paint(mesh(V, [(0, 1 + i, 1 + (i + 1) % n) for i in range(n)] + [(1 + i, 1 + n + i, 1 + n + (i + 1) % n, 1 + (i + 1) % n) for i in range(n)] + [tuple(range(2 * n, n, -1))]), kind, col, **o)
    disc(1.0, .062, "flat", (.56, .72, .82)); disc(.93, .072, "flat", (.045, .10, .16)); disc(.62, .078, "flat", (.03, .065, .11))
    for k in range(9): a = k * 2.4; d = r.uniform(.5, 1.7); paint(chunk((r.uniform(.5, .9), r.uniform(.4, .8), .10), (d * cos(a), d * sin(a), .11), (r.uniform(-.18, .18), r.uniform(-.18, .18), a), .2, .22, k), "gel", (.42, .60, .70))
def plaza(): 
    o = mound(3.7, 3.7, .03, (0, 0, 0), 2, 36, 5, .10, STONE, .25, "cobble", r=3.7); o["sharp"] = 180
def strips(path, w=.10, col=(.36, .46, .64)):
    """A flat ribbon pressed into the snow along a list of points."""
    P = [V3(x, y, 0) for x, y in path]; V, F = [], []
    for i, p in enumerate(P):
        d = (P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]).normalized(); s = V3(-d.y, d.x, 0) * w * (1 if 0 < i < len(P) - 1 else .3)
        V += [p + s + V3(0, 0, .018), p - s + V3(0, 0, .018), p - s - V3(0, 0, .05), p + s - V3(0, 0, .05)]
    for i in range(len(P) - 1): F += [(i * 4 + k, i * 4 + (k + 1) % 4, i * 4 + 4 + (k + 1) % 4, i * 4 + 4 + k) for k in range(4)]
    F += [(3, 2, 1, 0), (len(V) - 4, len(V) - 3, len(V) - 2, len(V) - 1)]; o = paint(mesh(V, F), "snow", col); o["sharp"] = 180; return o
def tracks():
    """Ski tracks with a slalom swing."""
    for s in (1, -1): strips([(-5 + i * .5, s * .17 + .55 * sin(i * .62)) for i in range(21)])
def tracks_split():
    """One skier. One tree. Two sides."""
    for s in (1, -1): strips([(-4 + i * .4, s * (.16 + .95 * math.exp(-((i - 10) / 3.0) ** 2))) for i in range(21)])
def ouch():
    """The hole somebody left when they fell, skis and all."""
    D = (.24, .33, .50)
    for x, y, rx, ry in ((0, 0, .42, .30), (.55, 0, .27, .25), (.12, .48, .12, .34), (.20, -.48, .12, .34), (-.62, .17, .36, .11), (-.62, -.17, .36, .11)): o = mound(rx, ry, .02, (x, y, 0), 1, 14, 2, .1, D, .3); o["sharp"] = 180
    for s in (1, -1): strips([(-1.25, s * .55 - .5 * s * 0), (-.75, s * .10), (-.35, -s * .30)], .07, D)
    skis((-1.5, .9, 0), 1.2, RED, .4, .3)
    paint(spike((1.15, .75, .02), (.1, .1, 1), .9, .025), "metal", STUFF.steel); mound(.5, .3, .10, (.1, .95, 0), 4); mound(.4, .3, .10, (.75, -.7, 0), 6)
def footprints():
    r = rnd(2)
    for k in range(9): o = mound(.17, .10, .014, (-2.6 + k * .62, (.17 if k % 2 else -.17) + .3 * sin(k * .5), 0), k, 10, 2, .05, (.36, .46, .64), .3); o["sharp"] = 180
def tyres():
    """Tyre marks and slush for the road, five units long."""
    for y in (-.8, .8): strips([(-2.5, y), (-1, y + .05), (1, y - .04), (2.5, y)], .20, (.40, .45, .54))
    for k in range(7): mound(.5 + .2 * (k % 3), .3 + .12 * (k % 2), .05, (-2.3 + k * .75, (-1.75, 1.8, .05, -1.6, 1.65, -.1, 1.9)[k], 0), k, 14, 3, .5, (.50, .57, .68))
def drift(): mound(1.5, .95, .62, (0, 0, 0), 3, 22, 6); mound(.9, .7, .42, (.6, .9, 0), 5)
def drift_long(): mound(.95, 2.6, .55, (0, 0, 0), 8, 24, 6, .5); mound(.7, 1.2, .5, (.2, 1.2, 0), 4)
def woodpile():
    r = rnd(1)
    for row in range(3):
        for k in range(5 - row): y = -.60 + k * .30 + row * .15; paint(tube([(-.55, y, .15 + row * .26), (.55 * r.uniform(.9, 1.1), y, .15 + row * .26)], [.145, .145], 8), "wood", tuple(c * r.uniform(.85, 1.15) for c in LOG))
    paint(blob(.22, (0, 0, .92), (2.6, 2.6, .6), 3, .12), "snow", SNOW); beam((.75, .85, .0), (.55, .80, .75), .035); solid((1.2, 1.6, .9), (0, 0, .45))

# ---------------------------------------------------------------------------------------- things that move
def plow():
    """The resort's snow plow. The driver has been on duty for three winters."""
    Y = (.52, .27, .05); paint(chunk((4.1, 1.7, .35), (-.2, 0, .72), bevel=.1), "metal", IRON); paint(chunk((1.5, 1.75, .85), (1.15, 0, 1.15), bevel=.18), "metal", Y); paint(chunk((1.25, 1.65, .95), (.25, 0, 1.95), bevel=.14), "metal", Y)
    for s in (1, -1): paint(chunk((.85, .05, .52), (.28, s * .83, 2.02), bevel=.05, wonk=0), "flat", (.07, .10, .14)); lit(ball(.13, (1.90, s * .58, 1.30), (.5, 1, 1), 1), (1, .85, .5))
    paint(chunk((.05, 1.3, .55), (.90, 0, 2.05), bevel=.05, wonk=0), "flat", (.07, .10, .14)); skull((.86, .32, 1.98), .19, 0, 0, (1, .7, .1)); paint(chunk((.10, .5, .14), (.88, .32, 2.22)), "cloth", RED)
    paint(chunk((2.1, 1.7, .8), (-1.45, 0, 1.28), bevel=.08), "metal", (.42, .09, .05)); mound(1.0, .8, .55, (-1.45, 0, 1.62), 4, 16, 4); [paint(chunk((.08, 1.72, .82), (x, 0, 1.28), bevel=.05), "metal", IRON) for x in (-2.3, -1.5, -.7)]
    for x in (1.15, -1.0, -1.85): [paint(ring(.36, .20, (x, s * .82, .52), (pi / 2, 0, 0), 16, 8), "leather", (.09, .09, .10)) for s in (1, -1)]; [paint(lathe([(0, 0), (.24, 0), (.2, .08), (0, .1)], 10), "metal", STUFF.steel).matrix_world for _ in ()]
    n = 7
    for k in range(n):                                                          # the curved blade in warning stripes
        y0, y1 = -1.5 + k * 3.0 / n, -1.5 + (k + 1) * 3.0 / n; prof = [(2.55, .12), (2.36, .38), (2.34, .75), (2.46, 1.12), (2.72, 1.38)]; V = [V3(x + dx + .10 * abs((y / 1.5)), y, z) for dx in (0, -.12) for x, z in prof for y in (y0, y1)]; m = 10
        F = [(i * 2, i * 2 + 1, i * 2 + 3, i * 2 + 2) for i in range(4)] + [(m + i * 2 + 2, m + i * 2 + 3, m + i * 2 + 1, m + i * 2) for i in range(4)] + [(0, m, m + 1, 1), (8, 9, m + 9, m + 8)] + [(i * 2, i * 2 + 2, m + i * 2 + 2, m + i * 2) for i in range(4)] + [(i * 2 + 1, m + i * 2 + 1, m + i * 2 + 3, i * 2 + 3) for i in range(4)]; paint(mesh(V, F), "metal", RED if k % 2 else CREAM)
    for s in (1, -1): beam((1.7, s * .5, .7), (2.3, s * .6, .65), .09, 7, "metal", IRON); paint(spike((2.62, s * .9, .8), (1, 0, .1), .30, .08), "metal", STUFF.steel)
    lit(lathe([(0, .26), (.10, .24), (.13, .1), (.13, 0), (0, 0)], 10), (1, .42, .04)).location = (.2, .45, 2.45); lit(lathe([(0, .26), (.10, .24), (.13, .1), (.13, 0), (0, 0)], 10), (1, .42, .04)).location = (.2, -.45, 2.45); paint(blob(.22, (.2, 0, 2.46), (2.4, 1.6, .7), 2), "snow", SNOW); paint(blob(.18, (1.3, .1, 1.60), (2.8, 3.8, .5), 3), "snow", SNOW)
    for s in (1, -1): words("SNOW BIZ", .36, (-1.45, s * .87, 1.28), (1, .8, .45), s * pi / 2, .05)
def limbs_out(r, n, seed):
    """Whoever was in the way: arms, legs, skis and hats sticking out of a snowball."""
    q = rnd(seed)
    for k in range(n):
        d = V3(q.gauss(0, 1), q.gauss(0, 1), q.gauss(0, 1)).normalized(); s = d.orthogonal().normalized(); p = d * r * .92
        if k % 4 == 0: paint(tube([p, p + d * .35, p + d * .62 + s * .12], [.11, .095, .085], 8), "skin", SKIN.green if k % 8 else SKIN.teal); [paint(tube([p + d * .60 + s * .12 + d.cross(s) * j * .05, p + d * .80 + s * (.16 + .04 * j) + d.cross(s) * j * .11], [.04, .03], 5), "skin", SKIN.green if k % 8 else SKIN.teal) for j in (-1, 0, 1)]
        elif k % 4 == 1: paint(tube([p, p + d * .50], [.13, .12], 8), "cloth", CLOTH.denim); paint(tube([p + d * .52, p + d * .56 + s * .30], [.12, .09], 8), "leather", (.20, .11, .07))
        elif k % 4 == 2: o = paint(chunk((.05, .14, 1.5), (0, 0, 0)), "wood", RED if k % 8 == 2 else MUST); o.matrix_world = Matrix.Translation(p + d * .35) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4()
        else: o = _cone_pine(.55, 1.1); o.matrix_world = Matrix.Translation(p) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4()
def _cone_pine(r, h): return paint(cone(r, .02, h, (0, 0, h * .45), n=9), "fir", PINE)
def roller():
    """A giant snowball with passengers."""
    paint(blob(1.25, n=3, wonk=.22, seed=4), "snow", SNOW); limbs_out(1.25, 11, 5)
def roller_b(): paint(blob(.85, n=3, wonk=.25, seed=9), "snow", SNOW); limbs_out(.85, 6, 12)
def wave():
    """The front of an avalanche, nine units wide, rolling towards +X."""
    for j, (x, h, w, sd) in enumerate(((0, 2.5, 9.2, 1), (1.3, 1.5, 9.0, 2))):
        def f(u, v):
            y = (u - .5) * w; n = lambda s, k=0: mnoise.noise(V3(y * s, v * 3 * s, sd * 7 + k)); e = (1 - abs(2 * u - 1) ** 5) ** .5; a = v * pi; b = 1 + .30 * n(.8) + .16 * n(2.1, 3); return V3(x - cos(a) * -1.5 * b + .5 * sin(a) ** 2, y + .2 * n(1, 5), h * sin(a) ** .8 * b * e - .05)
        paint(grid(f, 30, 9, lambda p: V3(p.x, p.y, -.15)), "snow", SNOW)
    q = rnd(2)
    for k in range(16): paint(blob(q.uniform(.22, .55), (1.9 + q.uniform(-.6, .7), -4.2 + k * .56, q.uniform(.2, .9)), n=2, wonk=.25, seed=k), "snow", SNOW)
    for y, z, t2 in ((-3.0, 1.9, .5), (.6, 2.3, -.3), (3.3, 1.7, .8)): o = _cone_pine(.6, 1.6); o.matrix_world = Matrix.Translation((.6, y, z - .3)) @ Matrix.Rotation(t2, 4, "X") @ Matrix.Rotation(.7, 4, "Y")
    for k, y in enumerate((-1.7, -.6, 1.9, 2.6)): paint(tube([(1.2, y, 1.6), (1.6, y + .05, 2.1), (1.75, y + .1, 2.45)], [.12, .10, .09], 8), "skin", SKIN.green if k % 2 else SKIN.pale); [paint(tube([(1.75, y + .1 + j * .05, 2.42), (1.85, y + .1 + j * .12, 2.66)], [.04, .03], 5), "skin", SKIN.green if k % 2 else SKIN.pale) for j in (-1, 0, 1)]
    skis((1.1, 1.2, 1.5), 1.7, RED, 0, -.5); skis((.9, -2.3, 1.6), 1.6, MUST, 0, -.3); board("SKI SCHOOL", .30, (1.75, -3.6, 1.7), 2.0, .45, NAVY, WARM, snow=False)
def snowhead():
    """A snowman's head, flying."""
    paint(blob(.25, n=3, wonk=.05), "snow", SNOW); paint(spike((.21, 0, -.01), (1, 0, -.1), .32, .06), "bone", (.52, .22, .05)); [eyeball(.065, (.20, s * .10, .07)) for s in (1, -1)]; paint(tube([(.20, -.13, -.09), (.23, 0, -.13), (.20, .13, -.09)], [.022] * 3, 5), "flat", DARK)
    for o in hat(.30, (-.04, 0, .11), (0, -.12, .1), (.13, .12, .15), RED): pass
def chunk_snow(): paint(blob(.5, n=2, wonk=.35, seed=3), "snow", SNOW)

def _limb(y1, z1, r0, r1, foot):
    """A gingerbread arm or leg that came off."""
    a = V3(0, -y1 / 2, 0); b = V3(0, y1 / 2, 0); paint(tube([a + (a - b).normalized() * r0 * .8, a, b, b + (b - a).normalized() * r1 * .8], [r0 * .5, r0, r1, r1 * .55], 12), "cookie", GINGER).scale = (.75, 1, 1)
    paint(blob(r0 * .8, a - V3(0, r0 * .45, 0), (.75, .6, 1), 2, .25), "cookie", (.27, .13, .055)); n = 5; paint(tube([V3(r1 * .74, b.y - .02 + (.03 if k % 2 else -.03), -r1 * .8 + k * r1 * 1.6 / n) for k in range(n + 1)], [.018] * (n + 1), 6), "snow", ICING)
def cookie_arm(): _limb(.30, 0, .09, .105, 0)
def cookie_leg(): _limb(.28, 0, .105, .122, 1)
def crumb(): paint(chunk((.16, .13, .11), bevel=.25, wonk=.25), "cookie", GINGER)

SIZE = dict(cookie_arm=128, cookie_leg=128, crumb=64, cable=64, chunk_snow=128, snowhead=256, gate_red=256, gate_blue=256, footprints=128, tracks=256, tracks_split=256, tyres=256, ouch=512, pond_crack=64, pond_hole=512, drift=256, drift_long=256, bullwheel=256, barrier=256, pine=512, pine_b=512, pine_far=512,
            chair=256, rider=512, rider_b=512, siren=512, lamppost=512, bonfire=512, pylon=512, woodpile=512, sled=512, snowman=512, swan=512, tower=512, snowgun_base=512, snowgun_head=512, horn=512, signpost=512, roller=512, roller_b=512, pond_rim=512)
# ---------------------------------------------------------------------------------------- to fill the square
def fort():
    """A snowball fort. The war is still on, the armies are not. Open to +X."""
    r = rnd(6); R = 1.75
    for row in range(3):
        n = 11 - row * 2; span = 2.35 - row * .30
        for k in range(n):
            a = pi - span / 2 * 1.35 + span * 1.35 * (k + .5) / n; o = paint(chunk((.40, span * 1.35 * R / n * .97, .30), (0, 0, 0), bevel=.24, wonk=.12, seed=row * 20 + k), "snow", tuple(c * r.uniform(.90, 1.0) for c in SNOW)); o.matrix_world = Matrix.Translation((cos(a) * R, sin(a) * R, .15 + row * .27)) @ Matrix.Rotation(a, 4, "Z")
    for k, (x, y, z) in enumerate([(-.75, -.45, .13), (-.50, -.52, .13), (-.62, -.24, .13), (-.38, -.29, .13), (-.62, -.42, .34), (-.46, -.37, .34), (-.55, -.39, .53)]): paint(blob(.145, (x, y, z), n=2, wonk=.08, seed=k), "snow", SNOW)
    beam((-1.72, .75, .3), (-1.82, .80, 2.15), .035); paint(slab_flag(), "cloth", RED); skull((-1.70, 1.10, 1.86), .13, 0)
    mound(.5, 1.5, .22, (-2.05, 0, 0), 4); mound(.6, .5, .2, (-.5, 1.25, 0), 6)
    for a in (-.95, -.48, 0, .48, .95): solid((.5, .95, .5), (cos(pi + a) * R, sin(pi + a) * R, .25), a * 180 / pi)
def flagpole():
    """The avalanche flag lies at the foot of its pole until the mountain moves."""
    beam((0, 0, 0), (0, 0, 3.3), .055, 8, "wood", PLANK); paint(blob(.10, (0, 0, 3.34), n=2), "metal", RED); mound(.42, .42, .24, (0, 0, 0), 5); solid((.2, .2, 2.6), (0, 0, 1.3))
def flag():
    """Black and yellow squares, origin at the pole, hangs at .7 to 1.4 m."""
    n, h = 6, 4; P = lambda i, j: V3(.03 + .10 * sin(i * 1.15) * i / n, .06 + i * .20, .62 + j * .20 - .015 * i * i * .5)
    for i in range(n):
        for j in range(h):
            q = [P(i, j), P(i + 1, j), P(i + 1, j + 1), P(i, j + 1)]; b = V3(-.03, 0, 0)
            paint(mesh(q + [a + b for a in q], [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)]), "cloth", (.03, .03, .04) if (i // 2 + j // 2) % 2 else (.78, .42, .04))
def gift():
    """Somebody's present, dropped from a great height."""
    paint(chunk((.52, .52, .44), (0, 0, 0), bevel=.16), "cloth", TEAL); paint(chunk((.54, .12, .46), (0, 0, 0), bevel=.2), "cloth", RED); paint(chunk((.12, .54, .46), (0, 0, 0), bevel=.2), "cloth", RED)
    for s in (1, -1): paint(ring(.10, .035, (0, s * .10, .30), (s * .9, 0, 0), 12, 6), "cloth", RED)
# ---------------------------------------------------------------------------------------- things that belong together
def _stall(name, a, b, seed, goods):
    """A market stall: counter, back wall, striped roof with snow on it, bulbs along the edge."""
    for y in (1.02, -1.02): [beam((x, y, 0), (x, y, h), .07, 7, col=LOG) for x, h in ((.50, 1.98), (-.55, 2.42))]
    paint(chunk((.10, 2.0, 1.95), (-.56, 0, 1.0), seed=seed), "wood", DARKWOOD); paint(chunk((.62, 2.16, .10), (.42, 0, .95), seed=seed), "wood", PLANK)
    for k in range(8): paint(chunk((.08, .26, .86), (.60, -.93 + k * .266, .46), seed=k), "wood", WOOD if k % 2 else PLANK)
    for s in (1, -1): paint(chunk((.95, .08, .86), (.05, s * 1.0, .46), seed=s), "wood", WOOD)
    A, B = V3(-.72, 0, 2.50), V3(1.05, 0, 1.92); n = 7; w = 2.5 / n                                              # the awning: stripes with a hanging edge
    for k in range(n):
        y = -1.25 + k * w; q = [A + V3(0, y, 0), A + V3(0, y + w, 0), B + V3(0, y + w, 0), B + V3(0, y, 0)]; d = V3(0, 0, -.07)
        paint(mesh(q + [p + d for p in q], [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]), "cloth", a if k % 2 == 0 else b)
        q = [B + V3(0, y, 0), B + V3(0, y + w, 0), B + V3(.03, y + w * .8, -.24), B + V3(.03, y + w * .2, -.24)]; d = V3(-.05, 0, 0)
        paint(mesh(q + [p + d for p in q], [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]), "cloth", a if k % 2 == 0 else b)
    slab((-.72, -1.22, 2.50), (0, 2.44, 0), (.95, 0, -.31), .20, 10, 5, .10, seed)
    lit(chunk((.04, 1.7, .55), (-.49, 0, 1.55), wonk=0), (.55, .22, .05))
    for k in range(9): lit(ball(.055, (1.09, -1.12 + k * .28, 1.62 - .05 * (k % 2)), n=1), WARM)
    goods(); board(name, .30, (1.02, 0, 2.28), 2.2, .44, NAVY if a == RED else DARKWOOD); mound(.45, .7, .24, (-.35, 1.35, 0), seed); solid((1.5, 2.3, 2.1), (0, 0, 1.05))
def stall_a():
    def goods():
        for k, y in enumerate((-.62, .30)): paint(lathe([(0, 0), (.30, .02), (.34, .24), (.30, .30), (.26, .24), (0, .22)], 14), "metal", IRON).location = (.42, y, 1.0); paint(lathe([(0, .245), (.27, .245)], 14), "gel", (.40, .05, .07)).location = (.42, y, 1.0)
        for k in range(4): paint(lathe([(0, 0), (.075, 0), (.085, .16), (.065, .16), (.06, .05), (0, .05)], 9), "silk", (RED, TEAL, CREAM, RED)[k]).location = (.60, -.22 + k * .16 + (.55 if k > 1 else 0), 1.0)
    _stall("HOT PUNCH", RED, CREAM, 3, goods)
def stall_b():
    def goods():
        for k in range(5): paint(blob(.13, (.42 + .10 * (k % 2), -.80 + k * .19, 1.08), (1, 1.1, .7), 2, .1, k), "bone", (.36, .20, .09))
        for k in range(4): candy((.40, .28 + k * .19, 1.0), (.40, .28 + k * .19, 1.42), .035, 6, .10)
    _stall("BRAIN CAKE", TEAL, CREAM, 6, goods)
def stall_c():
    def goods():
        for k, c in enumerate((RED, TEAL, MUST, NAVY)): paint(blob(.17, (.42, -.75 + k * .5, 1.12), (1, 1, .95), 3), "cloth", c); paint(ring(.16, .05, (.42, -.75 + k * .5, 1.04), n=14, m=6), "cloth", CREAM); paint(ball(.06, (.42, -.75 + k * .5, 1.31), n=1), "snow", SNOW)
    _stall("USED HATS", RED, TEAL, 9, goods)
def garland():
    """Bulbs between two poles, five metres apart along Y."""
    for s in (1, -1): beam((0, s * 2.5, 0), (0, s * 2.5, 3.2), .07, 8, "wood", LOG); paint(blob(.13, (0, s * 2.5, 3.22), (1, 1, .8), 2), "snow", SNOW); mound(.38, .38, .2, (0, s * 2.5, 0), 4 + s); solid((.24, .24, 2.6), (0, s * 2.5, 1.3))
    P = [V3(0, -2.5 + 5 * k / 12, 3.1 - .75 * (1 - ((k - 6) / 6) ** 2)) for k in range(13)]; paint(tube(P, [.018] * 13, 5), "flat", DARK)
    for k in range(1, 12): lit(blob(.085, P[k] - V3(0, 0, .10), (1, 1, 1.25), 2), WARM if k % 2 else PINK)
def terrace_table():
    """A table with a parasol, for people who eat ice cream in winter."""
    paint(lathe([(0, .72), (.62, .72), (.64, .76), (.62, .81), (0, .81)], 16), "wood", PLANK); beam((0, 0, 0), (0, 0, 2.55), .05, 8, "wood", LOG); mound(.4, .4, .12, (0, 0, 0), 2)
    n = 8; R = 1.25
    for k in range(n):
        a, b = k * tau / n, (k + 1) * tau / n; q = [V3(0, 0, 2.62), V3(R * cos(a), R * sin(a), 2.10), V3(R * cos(b), R * sin(b), 2.10)]; d = V3(0, 0, -.06)
        paint(mesh(q + [p + d for p in q], [(0, 1, 2), (5, 4, 3), (1, 4, 5, 2), (0, 3, 4, 1), (2, 5, 3, 0)]), "cloth", RED if k % 2 else CREAM)
    mound(.85, .85, .28, (0, 0, 2.36), 7, 16, 5)
    for k in range(3):
        a = k * tau / 3 + .4; c = V3(cos(a) * .98, sin(a) * .98, 0); paint(lathe([(0, 0), (.20, 0), (.17, .22), (.21, .44), (0, .46)], 10), "wood", WOOD).location = c; paint(blob(.17, c + V3(0, 0, .47), (1, 1, .4), 2), "cloth", RED if k else TEAL)
        paint(lathe([(0, 0), (.065, 0), (.075, .15), (.055, .15), (.05, .04), (0, .04)], 9), "silk", (TEAL, RED, CREAM)[k]).location = V3(cos(a) * .42, sin(a) * .42, .81)
    solid((1.5, 1.5, 1.1), (0, 0, .55))
def fishing():
    """A hole, a chair, a rod and a bucket. Whoever sat here went for a swim."""
    r = rnd(4); n = 14; R = [.52 * (1 + .14 * r.uniform(-1, 1)) for i in range(n)]
    for k, z, kind, c in ((1.0, .055, "flat", (.62, .78, .88)), (.80, .065, "flat", (.035, .08, .13))): paint(mesh([V3(R[i] * k * cos(i * tau / n), R[i] * k * sin(i * tau / n), z) for i in range(n)] + [V3(R[i] * k * cos(i * tau / n), R[i] * k * sin(i * tau / n), -.05) for i in range(n)], [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))] + [(i, n + i, n + (i + 1) % n, (i + 1) % n) for i in range(n)]), kind, c)
    for k in range(5): a = 1.9 + k * .55; paint(chunk((.24, .2, .14), (.68 * cos(a), .68 * sin(a), .08), (.1 * k, .2, a), .25, .2, k), "gel", (.50, .68, .80))
    for s in (1, -1): beam((-1.05, s * .28, .02), (-1.55, s * .28, .56), .035, 6, "metal", STUFF.steel); beam((-1.55, s * .28, .02), (-1.05, s * .28, .56), .035, 6, "metal", STUFF.steel); beam((-1.50, s * .28, .5), (-1.72, s * .28, 1.12), .035, 6, "metal", STUFF.steel)
    paint(chunk((.52, .56, .06), (-1.30, 0, .54), seed=2), "cloth", RED); paint(chunk((.06, .56, .42), (-1.68, 0, .94), (0, -.35, 0), seed=3), "cloth", RED); paint(blob(.16, (-1.30, 0, .59), (1.3, 1.4, .35), 2), "snow", SNOW)
    beam((-.62, .42, 0), (-.62, .42, .52), .035, 6); paint(tube([(-1.05, .50, .42), (-.62, .42, .56), (-.05, .30, 1.02), (.22, .24, 1.12)], [.035, .03, .02, .012], 6), "wood", LOG); beam((.22, .24, 1.12), (.12, .05, .07), .008, 4, "flat", CREAM); paint(ball(.05, (.12, .05, .10), n=1), "silk", RED)
    o = paint(lathe([(0, 0), (.19, 0), (.24, .40), (.21, .40), (.17, .08), (0, .08)], 12), "metal", TEAL); o.location = (-.95, -.72, 0)
    for k in range(3): paint(blob(.09, (-.95 + .06 * (k - 1), -.72 + .05 * k, .44), (.6, .6, 1.8), 2), "chitin", (.30, .40, .46)); paint(chunk((.02, .14, .10), (-.95 + .06 * (k - 1), -.72 + .05 * k, .62)), "chitin", (.24, .33, .40))
    lit(lathe([(0, .10), (.07, .10), (.09, .20), (.07, .30), (0, .30)], 8), WARM).location = (-.55, -.62, 0); paint(lathe([(0, 0), (.11, 0), (.11, .09), (0, .09)], 8), "metal", IRON).location = (-.55, -.62, 0); paint(lathe([(0, .30), (.11, .30), (.05, .40), (0, .42)], 8), "metal", IRON).location = (-.55, -.62, 0)
    solid((.7, .7, 1.0), (-1.4, 0, .5))
def icetent():
    """The ice fisher's tent. Something in there is still snoring."""
    h, a, b = 2.05, 1.05, .42; lo = [V3(a, a, 0), V3(-a, a, 0), V3(-a, -a, 0), V3(a, -a, 0)]; mid = [p * .93 + V3(0, 0, h * .62) for p in lo]; top = V3(0, 0, h)
    for i in range(4):
        j = (i + 1) % 4; c = RED if i % 2 else TEAL; q = [lo[i], lo[j], mid[j], mid[i]]; d = V3(*((lo[i] + lo[j]) * -.05))
        if i == 3: q1 = [lo[3], lo[3].lerp(lo[0], .28), mid[3].lerp(mid[0], .36), mid[3]]; q2 = [lo[3].lerp(lo[0], .72), lo[0], mid[0], mid[3].lerp(mid[0], .64)]; Q = [q1, q2]
        else: Q = [q]
        for q in Q: paint(mesh(q + [p + d for p in q], [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)]), "cloth", c)
        q = [mid[i], mid[j], top]; paint(mesh(q + [p - V3(0, 0, .08) for p in q], [(0, 1, 2), (5, 4, 3), (0, 3, 4, 1), (1, 4, 5, 2), (2, 5, 3, 0)]), "cloth", c)
    lit(chunk((.04, .9, 1.15), (.72, 0, .62), wonk=0), (.9, .36, .08)); ringp = []
    for i in range(4): j = (i + 1) % 4; ringp += [mid[i], mid[i].lerp(mid[j], .33), mid[i].lerp(mid[j], .67)]                 # a thick cap of snow on the point
    n = len(ringp); cap = [top + V3(0, 0, .13)] + [top.lerp(p, .34) + V3(0, 0, .13) for p in ringp] + [top.lerp(p, .60 + .10 * sin(k * 2.3)) + V3(0, 0, .09) for k, p in enumerate(ringp)] + [top.lerp(p, .64 + .10 * sin(k * 2.3)) - V3(0, 0, .03) for k, p in enumerate(ringp)]
    paint(mesh(cap, [(0, 1 + k, 1 + (k + 1) % n) for k in range(n)] + [(1 + r * n + k, 1 + (r + 1) * n + k, 1 + (r + 1) * n + (k + 1) % n, 1 + r * n + (k + 1) % n) for r in range(2) for k in range(n)] + [tuple(range(3 * n, 2 * n, -1))]), "snow", SNOW)
    paint(tube([(-.35, .35, 1.3), (-.35, .35, 2.25), (-.35, .35, 2.4)], [.07, .07, .09], 8), "metal", IRON)
    for s in (1, -1): mound(1.1, .30, .22, (0, s * 1.12, 0), 2 + s, 14, 4)
    solid((2.0, 2.0, 1.9), (-.05, 0, .95)); lamp((1.6, 0, 1.0), WARM, 4.2, .9)
def busstop():
    """The bus comes every ten thousand years."""
    beam((0, 0, 0), (0, 0, 2.5), .06, 8, "metal", STUFF.steel); paint(lathe([(0, -.05), (.40, -.05), (.42, 0), (.40, .05), (0, .05)], 18), "metal", NAVY).matrix_world = Matrix.Translation((.05, 0, 2.55)) @ Matrix.Rotation(pi / 2, 4, "Y"); words("BUS", .30, (.12, 0, 2.55)); paint(blob(.12, (.04, 0, 2.97), (.9, 2.6, .7), 2), "snow", SNOW)
    board("DELAYED", .17, (.06, 0, 1.75), .95, .30, CREAM, (1, .12, .05), snow=False); mound(.4, .4, .2, (0, 0, 0), 3); solid((.25, .25, 2.2), (0, 0, 1.1))

def slab_flag():
    pts = []; F = []
    for i in range(7):
        for z in (2.10, 1.62): pts.append(V3(-1.81 + .07 * sin(i * 1.3), .82 + i * .11, z - .02 * i * (1 if z > 2 else -1)))
    for i in range(6): F += [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2), (2 * i + 2, 2 * i + 3, 2 * i + 1, 2 * i)]
    return mesh(pts, F)
def skirack():
    """Skis nobody will pick up again."""
    for s in (1, -1): beam((-.30, s * 1.0, 0), (0, s * 1.0, 1.0), .05); beam((.30, s * 1.0, 0), (0, s * 1.0, 1.0), .05)
    beam((0, -1.15, .98), (0, 1.15, .98), .055)
    for k, (y, c) in enumerate([(-.78, RED), (-.36, TEAL), (.06, MUST), (.74, NAVY)]): skis((.12, y, .02), 1.65, c, 0, .16)
    paint(blob(.13, (0, .1, 1.05), (.8, 7.5, .45), 3, .12), "snow", SNOW); mound(.5, 1.3, .15, (0, 0, 0), 3); solid((.5, 2.2, 1.0), (0, 0, .5))
def bench():
    """Somebody waited here for the last bus."""
    for s in (1, -1): paint(chunk((.5, .09, .42), (0, s * .72, .21), bevel=.2), "metal", IRON); beam((-.22, s * .72, .4), (-.36, s * .72, .98), .04, col=IRON, kind="metal")
    for x, z in ((.16, .46), (-.04, .46), (-.24, .46)): paint(chunk((.17, 1.75, .07), (x, 0, z), bevel=.2), "wood", PLANK)
    for k in (0, 1): paint(chunk((.07, 1.75, .17), (-.29 - .05 * k, 0, .67 + .22 * k), bevel=.2), "wood", PLANK)
    paint(blob(.12, (-.03, -.42, .53), (1.7, 2.6, .6), 3, .1), "snow", SNOW); paint(blob(.09, (-.36, .2, .99), (.7, 6, .6), 3, .1), "snow", SNOW); skull((.02, .45, .63), .14, .3); mound(.55, 1.05, .12, (0, 0, 0), 9); solid((.6, 1.8, .8), (-.05, 0, .4))

BUILDINGS = dict(lodge=lodge, flagpole=flagpole, flag=flag, gift=gift, stall_a=stall_a, stall_b=stall_b, stall_c=stall_c, garland=garland, terrace_table=terrace_table, fishing=fishing, icetent=icetent, busstop=busstop, ridge_a=ridge_a, ridge_b=ridge_b, woods_a=woods_a, woods_b=woods_b, chalet_a=chalet_a, chalet_b=chalet_b, xmas_tree=xmas_tree, skullcave=skullcave, crag_a=crag_a, crag_b=crag_b, chute=chute, cocoa=cocoa, rental=rental, igloo=igloo, sauna=sauna, gingerhouse=gingerhouse, station=station, bullwheel=bullwheel, pylon=pylon, cable=cable,
                 chair=chair, rider=rider, rider_b=rider_b, arch=arch, signpost=signpost, horn=horn, snowgun_base=snowgun_base, snowgun_head=snowgun_head, bonfire=bonfire, snowman=snowman, swan=swan, tower=tower, pine=pine, pine_b=pine_b, pine_far=pine_far,
                 snowcar=snowcar, lamppost=lamppost, sled=sled, barrier=barrier, gate_red=gate_red, gate_blue=gate_blue, siren=siren, pond=pond, pond_rim=pond_rim, pond_crack=pond_crack, pond_hole=pond_hole, plaza=plaza, tracks=tracks, tracks_split=tracks_split,
                 ouch=ouch, footprints=footprints, tyres=tyres, drift=drift, drift_long=drift_long, woodpile=woodpile, plow=plow, roller=roller, roller_b=roller_b, wave=wave, snowhead=snowhead, chunk_snow=chunk_snow, cookie_arm=cookie_arm, cookie_leg=cookie_leg, crumb=crumb, fort=fort, skirack=skirack, bench=bench)
BUILDINGS = {"frost_" + k: f for k, f in BUILDINGS.items()}; SIZE = {"frost_" + k: v for k, v in SIZE.items()}
