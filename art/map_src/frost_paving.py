"""The ground of Mount Kill-a-man-jaro, "Thin Ice". The numbers come from docs/plans/frost.svg (1 = one tile = 5 m).
  sh tools/bl.sh "<absolute path of this file>" [lake run small]     -> packs/frost/art/map/frost_pave_*.png and packs/frost/shape.lua
The lake and the run are ONE picture each, painted in place (it covers BIG tiles and repeats after that, far outside), so cracks, depth and grooves follow the real shape."""
import sys; from pathlib import Path; R = Path(__file__).resolve().parents[2]; sys.path.insert(0, str(R / "tools"))
import numpy as np, OpenImageIO as oiio, pavingart as P
from groundart import mix, smooth, layers, noise
PACK = R / "mods/ZombievillePlus/packs/frost"; OUT = PACK / "art/map"; BIG = 9.6
# ---------------------------------------------------------------- the shapes. shape.lua is written from these: change them HERE
SHAPE = dict(
    # where people can walk: the snow shore and the road below it
    shore=[(1.95, 5.5), (1.75, 3.9), (2.2, 2.6), (3.2, 1.75), (4.5, 1.35), (6.0, 1.65), (7.5, 1.95), (9.0, 1.6), (10.5, 1.4), (12.2, 1.45), (13.6, 1.75), (14.9, 2.6), (15.9, 4.0), (16.2, 5.9), (16.25, 8.0), (16.15, 10.2), (15.95, 12.0), (16.2, 13.2), (16.95, 14.0),
           (16.95, 15.1), (14, 15.62), (9, 15.9), (4, 15.62), (.95, 15.15), (.85, 14.3), (1.2, 13.7), (1.35, 12.9), (1.45, 11.6), (1.45, 10.0), (1.5, 8.6), (1.8, 7.0)],
    lake=[(5, 6.6), (6.6, 5), (9, 4.9), (10.8, 4.2), (12.6, 5.6), (12.4, 7.6), (13.6, 9.4), (12.2, 11.6), (9.8, 11.4), (8, 12.6), (5.4, 11.6), (4.6, 9.6), (5.4, 8.2)],
    island=[(9.6, 6.85), (10.35, 7.0), (11.0, 7.6), (10.85, 8.35), (10.2, 8.85), (9.6, 9.1), (8.9, 8.9), (8.35, 8.35), (7.75, 8.05), (7.5, 7.5), (7.95, 7.0), (8.8, 6.9)],
    run=[(3.0, -1.2), (3.2, .2), (3.6, 2.2), (5.6, 3.3), (5.2, 5.0), (3.6, 5.6), (4.0, 7.0), (6.0, 7.6)],
    path=[(5.6, 3.4), (7.4, 3.5), (9.6, 3.3), (11.6, 2.95), (13.55, 3.9), (14.35, 6.2), (14.8, 9.0), (14.0, 11.9), (11.4, 13.25), (8.4, 13.95), (5.4, 13.85), (3.4, 13.5), (2.3, 12.5), (2.5, 10.8), (3.0, 9.6), (3.0, 8.4)],
    road=[(-9, 12.6), (-3.5, 13.9), (.4, 14.65), (4, 15.1), (9, 15.38), (14, 15.1), (17.6, 14.75), (21.5, 14.1), (27, 12.7)])      # it runs on far beyond the picture
HOLES = [(7.2, 10.6, .62, .50), (11.7, 8.6, .56, .46), (7.5, 6.1, .50, .40)]; PAD = (13.4, 12.7)
CRACKS = [[(7.2, 9.8), (8.4, 9.2), (9.2, 10.0), (10.6, 9.4)], [(8.4, 9.2), (8.2, 8.0), (7.0, 7.4)], [(9.2, 10.0), (9.0, 11.2)], [(10.6, 9.4), (11.6, 10.2)], [(10.4, 6.0), (11.4, 6.6), (11.2, 7.6)]]
CLOSED = {"shore", "lake", "island"}
def curve(p, closed=False):                                         # the same as zcore.layout.curve
    n = len(p); at = (lambda i: p[i % n]) if closed else (lambda i: p[max(0, min(n - 1, i))]); out = []
    for i in range(n if closed else n - 1):
        a, b, c, d = (np.array(at(i + k), float) for k in (-1, 0, 1, 2)); steps = max(2, min(10, int(np.hypot(*(c - b)) * 3 + .5)))
        for k in range(steps): t = k / steps; out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(out + [out[0] if closed else np.array(p[-1], float)])
def place(n, c0, r0):                                               # the plan position of every pixel, for a picture that repeats every BIG tiles
    u = (np.arange(n) + .5) / n * BIG; c = np.where(u < c0 % BIG, u + BIG, u) + (c0 // BIG) * BIG; r = np.where(u < r0 % BIG, u + BIG, u) + (r0 // BIG) * BIG
    return np.meshgrid(c.astype("float32"), r.astype("float32"))
def near(X, Y, line):                                               # distance to a line, signed side, length along it
    D = np.full(X.shape, 99., "float32"); S = np.zeros_like(D); A = np.zeros_like(D); L = 0
    for a, b in zip(line[:-1], line[1:]):
        d = b - a; l = np.hypot(*d)
        if l < 1e-6: continue
        k = np.clip(((X - a[0]) * d[0] + (Y - a[1]) * d[1]) / l ** 2, 0, 1); q = np.hypot(X - a[0] - d[0] * k, Y - a[1] - d[1] * k); m = q < D
        D = np.where(m, q, D); S = np.where(m, np.sign((X - a[0]) * d[1] - (Y - a[1]) * d[0]), S); A = np.where(m, L + k * l, A); L += l
    return D, S, A
def inside(X, Y, poly):
    f = np.zeros(X.shape, bool)
    for a, b in zip(poly[:-1], poly[1:]):
        m = (a[1] > Y) != (b[1] > Y)
        if a[1] != b[1]: f ^= m & (X < (b[0] - a[0]) * (Y - a[1]) / (b[1] - a[1]) + a[0])
    return f
def up(a, n):                                                       # small picture -> n x n, smooth
    m = a.shape[0]; t = (np.arange(n) + .5) / n * m - .5; i = np.clip(np.floor(t).astype(int), 0, m - 1); j = np.minimum(i + 1, m - 1); k = np.clip(t - i, 0, 1).astype("float32")
    b = a[i] * (1 - k)[:, None] + a[j] * k[:, None]; return b[:, i] * (1 - k)[None] + b[:, j] * k[None]
def soft(X, Y, f, seed):                                            # soft noise about f blobs per tile, by place
    g = np.random.default_rng(seed).random((64, 64)).astype("float32"); x, y = X * f, Y * f; i, j = np.floor(x).astype(int), np.floor(y).astype(int); s, t = x - i, y - j; s, t = s * s * (3 - 2 * s), t * t * (3 - 2 * t)
    return (g[j % 64, i % 64] * (1 - s) + g[j % 64, (i + 1) % 64] * s) * (1 - t) + (g[(j + 1) % 64, i % 64] * (1 - s) + g[(j + 1) % 64, (i + 1) % 64] * s) * t
def paint(px, a, col): a = np.clip(a, 0, 1)[..., None]; px *= 1 - a; px += np.array(col, "float32") * a
def write(px, name):
    b = oiio.ImageBuf(oiio.ImageSpec(px.shape[1], px.shape[0], 3, oiio.UINT8)); b.set_pixels(oiio.ROI(), np.ascontiguousarray(np.clip(px, 0, 1).astype("float32"))); b.write(str(OUT / f"frost_pave_{name}.png")); print("PAVED", name, px.shape[0])

def rough(line, seed, amp=.10, step=.16):                           # a crack does not run straight
    q = np.random.default_rng(seed); out = [np.array(line[0], float)]
    for a, b in zip(line[:-1], line[1:]):
        a, b = np.array(a, float), np.array(b, float); d = b - a; l = np.hypot(*d); n = np.array((-d[1], d[0])) / l; k = max(2, int(l / step))
        out += [a + d * i / k + n * q.normal(0, amp * .5) * (i < k) for i in range(1, k + 1)]
    return np.array(out)
def lake(n=3072):
    X, Y = place(n, 4.0, 3.6); q = np.random.default_rng(12); sx, sy = place(768, 4.0, 3.6)
    edge = np.where(inside(sx, sy, curve(SHAPE["lake"], True)), 1, -1) * near(sx, sy, curve(SHAPE["lake"], True))[0]; isl = near(sx, sy, curve(SHAPE["island"], True))[0]
    hole = np.min([np.hypot((sx - x) / (a / .5), (sy - y) / (b / .5)) for x, y, a, b in HOLES], 0)
    depth = up(np.minimum(np.maximum(edge, 0), isl * 1.1), n); hole = up(hole, n); n1, n2 = soft(X, Y, 1.1, 1), soft(X, Y, 3.7, 2); wob = depth + .30 * (n1 - .5) + .12 * (n2 - .5)
    px = np.empty((n, n, 3), "float32"); px[:] = (.60, .79, .88)      # shallow and pale at the shore, deep and dark in the middle
    paint(px, smooth(wob, .10, .55), (.32, .57, .71)); paint(px, smooth(wob, .45, 1.25), (.16, .37, .53)); paint(px, smooth(wob, 1.1, 2.0) * .8, (.085, .24, .40))
    for k, (a, col) in enumerate((((.42, .80), (.16, .74, .58)), ((.42, .80), (.42, .36, .80)), ((.42, .80), (.14, .62, .70)))):   # the northern lights lie in the ice like in a mirror
        w = X * .50 + Y * .86 + .55 * np.sin(X * .9 + k) + .25 * n1; band = np.abs((w - (7.9 + k * 1.75)) / .62); paint(px, .36 * np.exp(-band ** 2 * 1.6) * (.55 + .45 * np.sin(X * 9 + 5 * n1 + k * 2) ** 2) * smooth(depth, .15, .6), col)
    def body(cx, cy, turn, s, col, parts, a=.55):                    # somebody down there
        c, d = np.cos(turn), np.sin(turn); u, v = ((X - cx) * c + (Y - cy) * d) / s, (-(X - cx) * d + (Y - cy) * c) / s; paint(px, a * smooth(np.min([np.hypot((u - x) / rx, (v - y) / ry) for x, y, rx, ry in parts], 0), 1.25, .70), col)
    man = [(0, -1.05, .34, .36), (0, -.25, .40, .62), (.62, -.55, .46, .13), (-.62, -.62, .46, .13), (.22, .80, .15, .58), (-.24, .82, .15, .58)]; fish = [(0, 0, 1.6, .55), (1.75, 0, .22, .40), (2.05, .34, .30, .20), (2.05, -.34, .30, .20)]
    for x, y, t, s in ((11.9, 10.35, .5, .26), (6.15, 8.6, -2.2, .27), (9.5, 5.6, 1.9, .25)): body(x, y, t, s, (.03, .09, .15), man); body(x, y, t, s, (.45, .60, .22), [(.12, -1.08, .055, .05), (-.12, -1.08, .055, .05)], .8)
    body(8.3, 11.4, .35, .42, (.04, .13, .22), fish, .5); body(7.65, 11.27, .35, .42, (.70, .66, .25), [(0, 0, .09, .09)], .7)
    paint(px, .50 * smooth(.62 * n1 + .38 * soft(X * .7 + Y * .4, Y * 2.2 - X * .5, 1.6, 5), .60, .80), (.80, .90, .97))   # snow blown over it
    paint(px, .75 * smooth(hole, .98, .52), (.045, .13, .23))        # thin: you see the black water through it
    def crack(line, w, seed, a=1.):
        l = rough(line, seed); x0, x1, y0, y1 = l[:, 0].min() - .5, l[:, 0].max() + .5, l[:, 1].min() - .5, l[:, 1].max() + .5
        rr, cc = np.where((Y[:, 0] > y0) & (Y[:, 0] < y1))[0], np.where((X[0] > x0) & (X[0] < x1))[0]
        for ra in np.split(rr, np.where(np.diff(rr) > 1)[0] + 1):
            for ca in np.split(cc, np.where(np.diff(cc) > 1)[0] + 1):
                if not len(ra) or not len(ca): continue
                s = np.s_[ra[0]:ra[-1] + 1, ca[0]:ca[-1] + 1]; d, side, t = near(X[s], Y[s], l); T = max(1e-3, t.max()); taper = np.sqrt(np.clip(1.06 - t / T, 0, 1)); part = px[s]
                paint(part, a * .42 * smooth(d, .26 * taper + .02, 0) * (side > 0) * (.6 + .4 * n2[s]), (.74, .88, .96))        # the crack goes down slanting: a pale wall in the ice
                paint(part, a * .95 * smooth(np.abs(d - w * .75), w * .8 * taper + .004, .0), (.93, .98, 1)); paint(part, a * .95 * smooth(d, w * taper + .004, (w * taper + .004) * .35), (.045, .15, .25))
    k = 50
    for i, c in enumerate(CRACKS): crack(c, .042, i)
    for c in CRACKS:                                                 # twigs
        for a, b in zip(c[:-1], c[1:]):
            for _ in range(3):
                a_, b_ = np.array(a), np.array(b); p = a_ + (b_ - a_) * q.uniform(.15, .9); t = np.arctan2(*(b_ - a_)[::-1]) + q.choice((-1, 1)) * q.uniform(.6, 1.2); l = q.uniform(.4, 1.0); m = p + l * .5 * np.array((np.cos(t), np.sin(t))); t += q.uniform(-.5, .5); k += 1
                crack([p, m, m + l * .5 * np.array((np.cos(t), np.sin(t)))], .020, k, .8)
    for x, y, a, b in HOLES:                                         # stars of cracks around the thin places
        for i in range(8): t = i * np.pi / 4 + q.uniform(-.25, .25); l = q.uniform(.45, .85); d = np.array((np.cos(t) * a, np.sin(t) * b)) / .5; k += 1; crack([np.array((x, y)) + d * .50, np.array((x, y)) + d * (.50 + l)], .022, k, .85)
    for _ in range(46):                                              # skates
        x, y, r, a0, w = q.uniform(4, 14), q.uniform(3.6, 13), q.uniform(.5, 1.8), q.uniform(-3, 3), q.uniform(.3, .8); s = np.abs(np.hypot(X - x, Y - y) - r)
        if s.min() < .02: paint(px, .5 * smooth(s, .012, .003) * smooth(np.abs((np.arctan2(Y - y, X - x) - a0 + np.pi) % (2 * np.pi) - np.pi), w, w * .6), (.80, .92, .98))
    for _ in range(26):                                              # strings of frozen bubbles
        x, y = q.uniform(5, 13), q.uniform(4.8, 12)
        for j in range(q.integers(3, 8)): r = q.uniform(.012, .04); bx, by = x + q.normal(0, .12), y + q.normal(0, .12); d = np.hypot(X - bx, Y - by); paint(px, .55 * smooth(np.abs(d - r), .014, .004) + .18 * (d < r), (.86, .95, 1))
    for _ in range(60):                                              # glints
        x, y, r = q.uniform(4.5, 13.7), q.uniform(4.2, 12.6), q.uniform(.05, .13); u, v = np.abs(X - x), np.abs(Y - y); paint(px, .9 * np.clip(1 - (np.sqrt(u / r + 1e-9) + np.sqrt(v / r + 1e-9)), 0, 1) ** .7, (.97, 1, 1))
    write(px * (1 + .03 * (soft(X, Y, 14, 9)[..., None] - .5)), "lake")
def run(n=2048):                                                     # combed by the snow cat, along the slope
    X, Y = place(n, 1.8, -.9 + BIG); Y = Y - BIG * (Y > 9.0); d, s, a = near(X, Y, curve(SHAPE["run"])); w = d * s; n1 = soft(X, Y, 1.3, 3)
    g = .5 + .5 * np.sin(w * 2 * np.pi / .075); px = mix((.60, .72, .92), (.84, .92, 1.0), g * .75 + .25 * n1).astype("float32"); paint(px, .30 * smooth(np.abs((w / .5) % 1 - .5), .45, .49), (.44, .58, .82))   # lanes of the snow cat
    for i, (o, amp, f, ph) in enumerate(((-.12, .15, 2.6, 0), (.16, .13, 3.1, 2), (.02, .24, 2.1, 4))):                                                                       # and somebody was here before you
        for e in (-.028, .028): paint(px, .85 * smooth(np.abs(w - o - e - amp * np.sin(a * f + ph)), .020, .008), (.38, .52, .78))
    paint(px, smooth(d, .82, .98), (.93, .97, 1)); write(px, "run")
def small():
    SNOW = np.array((.66, .75, .90)); over = lambda px, t, col=SNOW: px * (1 - t[..., None]) + np.array(col) * t[..., None]
    P.save(over(P.gravel((.42, .35, .29)), .46 * smooth(layers((7, 2), (17, 2), (44, 1)), .56, .78)), "frost_pave_trod", OUT)                    # the trodden path: warm earth through the snow
    P.save(P.wear(mix((.115, .125, .155), (.165, .175, .21), layers((6, 1), (30, 1), (90, 1))), .08), "frost_pave_asphalt", OUT)                  # quiet: a pattern on a long road shows at once
    P.save(mix((.86, .92, .99), (.95, .98, 1), layers((8, 2), (24, 1))), "frost_pave_bank", OUT)                                                  # snow banks and edges: the brightest thing on the ground
    P.save(mix((.60, .69, .83), (.71, .79, .90), smooth(layers((3, 2), (8, 2), (22, 1)), .2, .8)) - .025 * P.spots(26, 9, 3)[..., None], "frost_pave_snow", OUT)   # the shore, a shade darker than its edges
    P.save(mix((.27, .35, .49), (.38, .47, .62), smooth(layers((3, 2), (7, 2), (20, 1)), .2, .8)), "frost_pave_forest", OUT)                     # snow in the shade of the trees
    P.save(over(P.planks((.33, .215, .13), (.10, .065, .05)), .8 * smooth(layers((3, 2), (9, 2), (30, 1)), .60, .74)), "frost_pave_deck", OUT)      # the terrace: planks, swept by somebody who gave up
    n = 768; u = (np.arange(n) + .5) / n * 2; X, Y = np.meshgrid(u + 2 * (PAD[0] // 2), u + 2 * (PAD[1] // 2)); x, y = X - PAD[0], Y - PAD[1]; r = np.hypot(x, y)       # the landing place
    px = mix((.62, .71, .86), (.80, .88, .97), soft(X, Y, 5, 3)).astype("float32"); worn = .72 + .28 * smooth(soft(X, Y, 9, 6), .3, .6); red = (.55, .10, .08)
    paint(px, worn * smooth(np.abs(r - .50), .045, .033), red); paint(px, worn * np.maximum(smooth(np.abs(np.abs(x) - .17), .055, .045) * smooth(np.abs(y), .29, .28), smooth(np.abs(y), .055, .045) * smooth(np.abs(x), .17, .16)), red); write(px, "pad")
def shape_lua():
    f = lambda p: "{" + ", ".join("{%g, %g}" % tuple(q) for q in p) + "}"
    t = ["-- written by art/map_src/frost_paving.py (the pictures are painted from the same numbers): change them there. 1 = one tile", "return {"] + [f"  {k} = {f(v)}," for k, v in SHAPE.items()]
    t += ["  holes = {" + ", ".join("{%g, %g, %g, %g}" % h for h in HOLES) + "},", "  pad = {%g, %g}, big = %g}" % (*PAD, BIG)]; (PACK / "shape.lua").write_text("\n".join(t) + "\n", encoding="utf-8")
if __name__ == "__main__":
    what = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []; shape_lua()
    for f in (small, run, lake):
        if not what or f.__name__ in what: f()
