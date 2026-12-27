"""Dead Beach, the Bite: the ground itself. The sketch docs/plans/beach.svg turned into a real sea bed: dry sand, a wet rim with giant tooth
marks, three sandbars, an island, deep water. The game only raises and lowers a flat sheet of water; tide and shore line come out by themselves.
  sh tools/bl.sh <this file, absolute>      -> packs/beach/art/map/coast_*.lua (meshes) and packs/beach/coast.lua (heights for the code)
Units: tiles in the sketch (column to the right, row down), game units in the output (X up the map, Y right, 0 = the middle of the map)."""
import math, numpy as np
from pathlib import Path
PACK = Path(__file__).resolve().parents[2] / "mods/ZombievillePlus/packs/beach"
W, H, T, CELL = 17, 14, 500, .1                                  # map in tiles, units per tile, cell of the mesh in tiles
C0, C1, R0, R1 = -6, 24, -3, 23                                  # what is built, scenery included
LOWTIDE, HIGHTIDE, BAR, DEEP = -50, -10, -36, -108               # heights, 0 = dry sand
COAST = [(-7,9.4),(-1,9.4),(1.2,9.2),(2.2,8.0),(3.44,6.95),(4.63,6.47),(4.22,4.86),(5.95,5.44),(5.7,3.4),(7.4,4.81),(7.77,2.56),(8.96,4.35),(10.04,2.69),(10.53,4.81),(12.3,3.3),(12.04,5.43),(13.77,4.89),
         (13.39,6.5),(13.72,7.55),(13.75,8.75),(14.7,9.4),(16.6,9.65),(19,9.6),(25,9.6),(25,30),(-7,30)]          # the water is inside
ROUND = {(4.22,4.86):0.33, (5.7,3.4):0.29, (7.77,2.56):0.31, (10.04,2.69):0.29, (12.3,3.3):0.31, (13.77,4.89):0.33, (13.75,8.75):.5, (3.44,6.95):.35, (14.7,9.4):.4}   # where a tooth went in: nearly pointed, like a shark's. Between two teeth: a sharp tip of sand
ISLAND = [(9,7.54),(9.74,7.65),(10.41,8.15),(10.51,8.58),(10.61,9.18),(10.53,9.74),(9.82,10.11),(9,10.14),(8.22,10.22),(7.62,9.79),(7.22,9.17),(7.19,8.59),(7.7,8.15),(8.17,7.69)]
BARS = [[(4.17,6.18),(5.6,6.62),(7.08,7.24),(8.1,8.1),(9,8.9)], [(9.39,3.61),(9.62,4.7),(9.7,5.96),(9.4,7.5),(9,8.9)], [(14.03,6.52),(13.0,6.95),(12.02,7.41),(10.5,8.15),(9,8.9)]]
HALF = .475

def curve(p, closed=False, k=8):
    n, out = len(p), []; at = (lambda i: p[i % n]) if closed else (lambda i: p[max(0, min(n - 1, i))])
    for i in range(n if closed else n - 1):
        a, b, c, d = (np.array(at(i + j), float) for j in (-1, 0, 1, 2))
        for q in range(k): t = q / k; out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    if not closed: out.append(np.array(p[-1], float))
    return np.array(out)
def fillet(poly):
    out, n = [], len(poly)
    for i, q in enumerate(poly):
        R = ROUND.get(q)
        if not R: out.append(np.array(q, float)); continue
        v = np.array(q, float); a, b = np.array(poly[i - 1], float) - v, np.array(poly[(i + 1) % n], float) - v; a /= np.hypot(*a); b /= np.hypot(*b); half = math.acos(np.clip(a @ b, -1, 1)) / 2
        L = R / math.tan(half); m = (a + b) / np.hypot(*(a + b)); c = v + m * R / math.sin(half); p0, p1 = v + a * L - c, v + b * L - c; a0 = math.atan2(p0[1], p0[0]); da = (math.atan2(p1[1], p1[0]) - a0 + math.pi) % (2 * math.pi) - math.pi
        out += [c + R * np.array((math.cos(a0 + da * k / 10), math.sin(a0 + da * k / 10))) for k in range(11)]
    return np.array(out)
def dist(px, py, line, closed):                                  # distance to a line of points
    d = np.full(px.shape, 1e9); n = len(line)
    for i in range(n if closed else n - 1):
        a, b = line[i], line[(i + 1) % n]; dx, dy = b - a; k = dx * dx + dy * dy
        t = np.clip(((px - a[0]) * dx + (py - a[1]) * dy) / k, 0, 1) if k > 0 else 0; d = np.minimum(d, np.hypot(px - a[0] - dx * t, py - a[1] - dy * t))
    return d
def inside(px, py, poly):
    c = np.zeros(px.shape, bool); n = len(poly)
    for i in range(n):
        a, b = poly[i], poly[i - 1]
        if a[1] == b[1]: continue
        c ^= ((a[1] > py) != (b[1] > py)) & (px < (b[0] - a[0]) * (py - a[1]) / (b[1] - a[1]) + a[0])
    return c
def signed(px, py, poly): return np.where(inside(px, py, poly), 1, -1) * dist(px, py, poly, True)      # plus inside
_g = np.random.default_rng(12).random((64, 64))
def noise(x, y):
    x, y = np.asarray(x) % 64, np.asarray(y) % 64; i, j = np.floor(y).astype(int) % 64, np.floor(x).astype(int) % 64; u, v = x - np.floor(x), y - np.floor(y); u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v); i1, j1 = (i + 1) % 64, (j + 1) % 64
    return (_g[i, j] * (1 - u) + _g[i, j1] * u) * (1 - v) + (_g[i1, j] * (1 - u) + _g[i1, j1] * u) * v
def ramp(x, *pts):
    xs, ys = zip(*pts); return np.interp(x, xs, ys)
coast, island, bars = fillet(COAST), curve(ISLAND, True), [curve(b) for b in BARS]
def fields(c, r):
    """Everything about a place: z = height, and three functions that are positive on dry sand / on a sandbar / ..."""
    wob = .07 * (noise(c * 1.7 + 3, r * 1.7) - .5) + .03 * (noise(c * 5, r * 5 + 9) - .5)
    d = signed(c, r, coast) + wob; i = -signed(c, r, island) + wob; e = np.minimum.reduce([dist(c, r, b, False) for b in bars]) + wob * .8
    main = ramp(d, (-.40, 0), (-.375, -6), (0, LOWTIDE), (.55, DEEP)); isle = ramp(i, (0, 0), (.03, -6), (.36, LOWTIDE), (.85, DEEP)); bar = ramp(e, (.20, BAR + 3), (.36, BAR), (HALF, LOWTIDE), (.90, DEEP))
    land = np.maximum(main, isle); return dict(z=np.maximum(land, bar), dry=np.maximum(-.388 - d, .015 - i), bar=bar - land, wob=noise(c * 2.3, r * 2.3 + 20) - .5, sea=np.minimum(np.minimum(d, i - .36), e - HALF))    # sea: tiles from the low water line
KEYS = ("z", "dry", "bar", "wob", "sea")

def clip(p, f):                                                  # p = list of (c, r, z, dry, bar, wob); splits by the sign of f(p) -> (plus, minus)
    a, b, n = [], [], len(p); v = [f(q) for q in p]
    for i in range(n):
        j = (i + 1) % n; (a if v[i] >= 0 else b).append(p[i])
        if (v[i] >= 0) != (v[j] >= 0): t = v[i] / (v[i] - v[j]); q = tuple(x + (y - x) * t for x, y in zip(p[i], p[j])); a.append(q); b.append(q)
    return a if len(a) > 2 else [], b if len(b) > 2 else []
class Mesh:
    def __init__(s, name, uv=1): s.name, s.chunks, s.uv = name, {}, uv
    def add(s, p, up=0, out=False):
        key = (int((p[0][0] - C0) // 6), int((p[0][1] - R0) // 5), out); v, t, seen = s.chunks.setdefault(key, ([], [], {})); idx = []
        for q in p:
            k = (round(q[0], 4), round(q[1], 4))
            if k not in seen: seen[k] = len(v); v.append((q[0], q[1], q[2] + up))
            if not idx or idx[-1] != seen[k]: idx.append(seen[k])
        for i in range(1, len(idx) - 1): t += [idx[0], idx[i + 1], idx[i]]
    def write(s):
        out, tris, vs = [], 0, 0
        for (_, _, far), (v, t, _) in s.chunks.items():
            c, r, z = (np.array(x) for x in zip(*v)); e = .04; gx = (fields(c + e, r)["z"] - fields(c - e, r)["z"]) / (2 * e * T); gy = (fields(c, r + e)["z"] - fields(c, r - e)["z"]) / (2 * e * T); l = np.sqrt(1 + gx * gx + gy * gy)
            num = lambda x, n=1: f"{x:.{n}f}".rstrip("0").rstrip(".") if "." in f"{x:.{n}f}" else str(int(x))
            V = ",".join("{%s,%s,%s}" % (num((7.5 - b) * T), num((a - 9) * T), num(h)) for a, b, h in zip(c, r, z)); N = ",".join("{%s,%s,%s}" % (num(b / k, 3), num(-a / k, 3), num(1 / k, 3)) for a, b, k in zip(gx, gy, l)); U = ",".join("{%s,%s}" % (num(a * s.uv, 3), num(b * s.uv, 3)) for a, b in zip(c, r))
            out.append("{name='beach_coast_%s_%d',v={%s},n={%s},uv={%s},t={%s}%s}" % (s.name, len(out), V, N, U, ",".join(map(str, t)), ",out=true" if far else "")); tris += len(t) // 3; vs += len(v)
        (PACK / f"art/map/coast_{s.name}.lua").write_text("return {" + ",\n".join(out) + "}\n"); print("COAST", s.name, len(out), "pieces", vs, "points", tris, "triangles")

nc, nr = round((C1 - C0) / CELL), round((R1 - R0) / CELL); cs, rs = C0 + np.arange(nc + 1) * CELL, R0 + np.arange(nr + 1) * CELL; G = fields(*np.meshgrid(cs, rs)); A = np.stack([G[k] for k in KEYS], -1)
dry, bar, rim, shallow, deep = Mesh("dry"), Mesh("bar"), Mesh("rim"), Mesh("shallow", .25), Mesh("deep", .25); LEVELS = [-50, -40, -30, -20, -10]; foam = [Mesh(f"foam{i}") for i in range(len(LEVELS))]
# beyond the walls of pack.lua (the back of the boardwalk, the capes, the rope of buoys): this ground carries things but no zombie climbs out of it
EDGE = [(9 + math.sin(math.radians(a)) * 9.40, 9.4 - math.cos(math.radians(a)) * 9.40) for a in range(-64, 77, 5)] + [(17.4, 7.7), (17.35, 9.6), (17.2, 10.6), (15.6, 11.9), (12.6, 12.8), (9, 13.1), (5.4, 12.8), (2.4, 11.9), (.8, 10.5), (.65, 9.4), (.85, 8.1), (1.0, 7.2), (.82, 5.9)]
def beyond(c, r):
    c, r = np.asarray(c), np.asarray(r); odd = np.zeros(c.shape, bool)
    for (a, b), (d, e) in zip(EDGE, EDGE[1:] + EDGE[:1]): odd ^= ((b > r) != (e > r)) & (c < (d - a) * (r - b) / ((e - b) or 1e-9) + a)
    return ~odd
OUTSIDE = beyond(*np.meshgrid(cs[:-1] + CELL / 2, rs[:-1] + CELL / 2))
flat = np.zeros((nr, nc), int); quad = lambda k: np.stack([A[:-1, :-1, k], A[:-1, 1:, k], A[1:, 1:, k], A[1:, :-1, k]]); z4, d4 = quad(0), quad(1)
flat[(z4.min(0) > -.01) & (d4.min(0) > 0)] = 1; flat[z4.max(0) < DEEP + .01] = 2; flat[(flat > 0) & OUTSIDE] += 2; used = np.zeros_like(flat, bool)
P = lambda i, j: (cs[i], rs[j], *A[j, i])
for j in range(nr):
    for i in range(nc):
        k = flat[j, i]
        if used[j, i]: continue
        if k:                                                    # big plain rectangles where nothing happens
            w = 1
            while w < 20 and i + w < nc and flat[j, i + w] == k and not used[j, i + w]: w += 1
            h = 1
            while h < 20 and j + h < nr and (flat[j + h, i:i + w] == k).all() and not used[j + h, i:i + w].any(): h += 1
            used[j:j + h, i:i + w] = True; (dry if k in (1, 3) else deep).add([P(i, j), P(i + w, j), P(i + w, j + h), P(i, j + h)], out=k > 2); continue
        p = [P(i, j), P(i + 1, j), P(i + 1, j + 1), P(i, j + 1)]
        o = bool(OUTSIDE[j, i]); a, q = clip(p, lambda q: q[3]);  a and dry.add(a, out=o)
        if q:
            a, u = clip(q, lambda q: q[2] - LOWTIDE + 2)
            if a: b, c = clip(a, lambda q: q[4]); b and bar.add(b, out=o); c and rim.add(c, out=o)
            if u: b, c = clip(u, lambda q: q[2] - (DEEP + 22) + 26 * q[5]); b and shallow.add(b, out=o); c and deep.add(c, out=o)
        for f, L in zip(foam, LEVELS):
            if min(x[2] for x in p) < L + 14 and max(x[2] for x in p) > L - 10:
                a, _ = clip(p, lambda q: q[2] + 7 * q[5] - (L - 5)); b, _ = clip(a, lambda q: (L + 7) - q[2] - 7 * q[5]) if a else ([], 0)
                if b and L == LOWTIDE: b, _ = clip(b, lambda q: .13 - q[6]); b, _ = clip(b, lambda q: q[6] + .13) if b else ([], 0)      # no puddle of foam where a sandbar sinks slowly
                b and f.add(b, 1.6)
def area(m, *F):                                                 # a flat sheet over every place where all of F are positive; whole cells become big rectangles
    F = np.stack(F, -1); c4 = np.stack([F[:-1, :-1], F[:-1, 1:], F[1:, 1:], F[1:, :-1]]).min(-1); full, some = c4.min(0) >= 0, c4.max(0) > -9; done = np.zeros_like(full)
    Q = lambda i, j: (cs[i], rs[j], 0, *F[j, i])
    for j in range(nr):
        for i in range(nc):
            if done[j, i]: continue
            if full[j, i]:
                w = h = 1
                while w < 20 and i + w < nc and full[j, i + w] and not done[j, i + w]: w += 1
                while h < 20 and j + h < nr and full[j + h, i:i + w].all() and not done[j + h, i:i + w].any(): h += 1
                done[j:j + h, i:i + w] = True; m.add([Q(i, j), Q(i + w, j), Q(i + w, j + h), Q(i, j + h)]); continue
            p = [Q(i, j), Q(i + 1, j), Q(i + 1, j + 1), Q(i, j + 1)]
            for k in range(F.shape[-1]): p = clip(p, lambda q: q[3 + k])[0] if p else p
            if p: m.add(p)
CC, RR = np.meshgrid(cs, rs); far = G["sea"]; soft = .30 * (noise(CC * .9, RR * .9 + 31) - .5) + .10 * (noise(CC * 2.7 + 8, RR * 2.7) - .5)
dusk = [Mesh("dusk0"), Mesh("dusk1")]                            # the water gets darker in two steps further out
for m, L in zip(dusk, (.62, 1.35)): area(m, far + soft - L)
gy, gx = np.gradient(far, CELL); slope = np.hypot(gx, gy)       # below 1 where two shores are equally near: no stroke there, it would fold
for _ in range(2): slope[1:-1, 1:-1] = np.minimum.reduce([slope[1:-1, 1:-1], slope[:-2, 1:-1], slope[2:, 1:-1], slope[1:-1, :-2], slope[1:-1, 2:]])
strokes = [Mesh(f"stroke{i}") for i in range(3)]                 # light on the water: a few brush strokes along the shore, fewer the further out
for i, (m, L, wide, gate) in enumerate(zip(strokes, (.27, .58, 1.02), (.036, .030, .024), (.50, .60, .69))):
    w = wide * np.clip((noise(CC * 1.15 + 17 * i, RR * 1.15 + 5 * i) - gate) / .10, -1, 1); w = np.minimum(w, (slope - .72) * .2); q = far + .5 * soft; area(m, q - L + w, L + w - q)
for m in (dry, bar, rim, shallow, deep, *foam, *dusk, *strokes): m.write()
q = np.arange(-2, 21.01, .2); y = np.arange(-1, 19.01, .2); z = fields(*np.meshgrid(q, y))["z"]
(PACK / "coast.lua").write_text("-- made by art/map_src/beach_coast.py: height of the ground every .2 tiles, rows from the top; dry sand = 0\nreturn {c0=-2,r0=-1,step=.2,w=%d,h=%d,low=%d,high=%d,levels={%s},z={%s}}\n" % (len(q), len(y), LOWTIDE, HIGHTIDE, ",".join(map(str, LEVELS)), ",".join(str(int(round(v))) for v in z.ravel())))
import OpenImageIO as oiio                                        # a picture to compare with the sketch
q, y = np.meshgrid(np.linspace(.5, 17.5, 952), np.linspace(.5, 14.5, 784)); f = fields(q, y); c = np.zeros((*q.shape, 3)); c[:] = (.79, .56, .35); m = f["dry"] < 0; c[m] = (.66, .41, .24); m2 = m & (f["bar"] > 0); c[m2] = (.72, .54, .35); c[f["z"] < LOWTIDE] = (.17, .43, .5); c[f["z"] < DEEP + 1] = (.11, .30, .38); c *= (1 + .5 * np.gradient(f["z"], axis=1) / 10)[..., None]
b = oiio.ImageBuf(oiio.ImageSpec(952, 784, 3, oiio.UINT8)); b.set_pixels(oiio.ROI(), np.clip(c, 0, 1).astype("float32")); b.write(str(Path(__file__).resolve().parents[2] / "art/previews/beach_coast.png"))
