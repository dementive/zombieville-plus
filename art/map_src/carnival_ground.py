"""The ground of the Carnevil as one big hand-painted picture, cut into sheets: worn paths, trampled straw, sawdust rings,
puddles with bulbs in them, wheel ruts, litter, cables, the bumper car floor, soft shadows around everything that stands there and
warm pools of light under the lamps. Reads the positions from packs/carnival/layout.lua, so run it again after moving things:
  sh tools/bl.sh art/map_src/carnival_ground.py [--quick]"""
import math, re, sys
import numpy as np, OpenImageIO as oiio
from pathlib import Path
ROOT = Path(__file__).resolve().parents[2]; PACK = ROOT / "mods/ZombievillePlus/packs/carnival"; OUT = PACK / "art/map"
QUICK = "--quick" in sys.argv
COLS, ROWS, PX = 7, 5, 256 if QUICK else 1024                    # sheets across and down, pixels per sheet
UW, UH = 8000, 5500                                             # game units covered: columns .5-16.5, rows .5-11.5
W, H = COLS * PX, ROWS * PX; SX, SY = W / UW, H / UH; S = SX    # pixels per unit
rng = np.random.default_rng(11)
F = np.float32
lay = (PACK / "layout.lua").read_text(encoding="utf-8")
props = [(n, float(c), float(r), float(y or 0)) for n, c, r, y in re.findall(r'\{"([\w/]+)", ([\d.]+), ([\d.]+)(?:, (-?[\d.]+))?', lay)]
lst = lambda name: [tuple(map(float, re.findall(r"-?\.?\d[\d.]*", q))) for q in re.findall(r"\{([^{}]*)\}", re.search(r"L\." + name + r"\s*=\s*\{(.*)\}", lay).group(1))]
U = lambda c, r: ((c - .5) * 500, (r - .5) * 500)               # tile -> units from the top left (right, down)

def smooth(x, lo, hi): t = np.clip((x - lo) / (hi - lo), 0, 1); return t * t * (3 - 2 * t)
def noise(cell, seed, sx=1.0):
    """Soft noise 0..1 over the whole picture; cell = blob size in units."""
    q = np.random.default_rng(seed); nx, ny = int(UW / cell / sx) + 3, int(UH / cell) + 3; g = q.random((ny, nx)).astype(F)
    x = (np.arange(W) / S / cell / sx).astype(F); y = (np.arange(H) / SY / cell).astype(F); i, j = x.astype(int), y.astype(int); t, u = x - i, y - j; t, u = t * t * (3 - 2 * t), u * u * (3 - 2 * u)
    a = g[j][:, i] * (1 - t) + g[j][:, i + 1] * t; b = g[j + 1][:, i] * (1 - t) + g[j + 1][:, i + 1] * t; return a * (1 - u)[:, None] + b * u[:, None]
def fbm(cell, seed, n=3): return sum(noise(cell / 2 ** k, seed + k) * .5 ** k for k in range(n)) / sum(.5 ** k for k in range(n))
K = 4                                                            # coarse grid for wide soft things
cw, ch = W // K, H // K; CX, CY = np.meshgrid((np.arange(cw) + .5) * K / S, (np.arange(ch) + .5) * K / SY); CX, CY = CX.astype(F), CY.astype(F)
def up(a):
    x = np.clip((np.arange(W) + .5) / K - .5, 0, cw - 1.001); y = np.clip((np.arange(H) + .5) / K - .5, 0, ch - 1.001); i, j = x.astype(int), y.astype(int); t, u = (x - i).astype(F), (y - j).astype(F)
    p = a[j][:, i] * (1 - t) + a[j][:, i + 1] * t; q = a[j + 1][:, i] * (1 - t) + a[j + 1][:, i + 1] * t; return p * (1 - u)[:, None] + q * u[:, None]
def seg(p, q):
    (ax, ay), (bx, by) = p, q; dx, dy = bx - ax, by - ay; t = np.clip(((CX - ax) * dx + (CY - ay) * dy) / max(dx * dx + dy * dy, 1), 0, 1); return np.hypot(CX - ax - t * dx, CY - ay - t * dy)
def lines(ps): d = np.full(CX.shape, 1e9, F); [np.minimum(d, seg(a, b), out=d) for a, b in zip(ps, ps[1:])]; return d
img = np.zeros((H, W, 3), F)
def lay_on(col, m):                                              # paint a colour (or two, mixed by a map) through a mask
    global img
    if isinstance(col[2], np.ndarray): a, b, t = col; c = np.array(a, F) + (np.array(b, F) - np.array(a, F)) * t[..., None]
    else: c = np.array(col, F)
    img += (c - img) * m[..., None]
def times(m): 
    global img
    img *= m[..., None] if m.ndim == 2 else m

# ------------------------------------------------------------------ earth and trampled grass
big, mid, fine = fbm(620, 1), fbm(170, 5), fbm(46, 9)
img[:] = (.315, .240, .165); lay_on((.375, .290, .195), smooth(mid, .42, .72)); lay_on((.235, .175, .125), .8 * smooth(1 - mid, .55, .80))
edge = up(np.minimum(np.minimum(CX, UW - CX), CY)); grass = smooth(big + .55 * (1 - np.clip(edge / 900, 0, 1)) + .25 * (fine - .5), .62, .80)
lay_on(((.165, .185, .095), (.245, .265, .130), smooth(fine, .3, .7)), grass * .88)
# ------------------------------------------------------------------ worn paths
C = {"gate": (8.5, 11.5), "mid": (8.5, 9), "cross": (8.5, 6.5), "plaza": (8.5, 4.75), "tent": (8.5, 3.0)}; T = lambda *p: [U(*(C[q] if isinstance(q, str) else q)) for q in p]
ring = lambda c, r, rad, n=28, sq=1: [(U(c, r)[0] + rad * math.cos(a), U(c, r)[1] + rad * sq * math.sin(a)) for a in [k * math.tau / n for k in range(n + 1)]]
car = (3.9, 3.65); pond = (4.4, 9.4)
paths = [(T("gate", "mid", "cross", "plaza", "tent"), 340), (ring(*car, 610), 210), (T((5.1, 4.4), (6.6, 4.9), "plaza"), 250), (T((10, 4.6), (12.6, 4.6), (14.1, 5.2)), 250), (T((8.5, 8.4), (6.2, 8.2), (3.6, 8.35), (1.9, 8.8)), 240), (ring(*pond, 480), 190),
         (T("gate", (7.2, 10.95), (5.2, 11.0), (3.2, 10.6), (2.2, 10.2)), 220), (T("mid", (10.5, 8.8), (11.5, 8.7)), 260), (T((8.7, 11), (10.8, 11), (13.2, 10.6), (15.4, 10.4)), 220), (T((11.5, 7.3), (13.5, 7.25), (15.7, 7.3), (15.8, 9), (15.5, 10.4)), 200),
         (T("plaza", (10, 3.8), (11.35, 3.7), (13.4, 3.6), (14.6, 4.9)), 220), (T((2.5, 5.55), (5.6, 5.5), "plaza"), 210), (T((2.7, 2.4), (5.2, 2.5), (6.6, 3.6)), 190), (T((11.4, 9.9), (11.3, 11)), 200)]
pd = np.full(CX.shape, 9, F); 
for p, w in paths: np.minimum(pd, lines(p) / w, out=pd)
pd = up(pd); path = smooth(1.02 - pd + .55 * (mid - .5) + .22 * (fine - .5), 0, .38)
lay_on(((.425, .335, .225), (.525, .425, .285), smooth(.55 * mid + .45 * fine + .22 * (1 - pd), .42, .72)), path * .93)
for off in (): times(1 - .09 * path * smooth(.045, .018, np.abs(pd - off + .07 * (mid - .5))) * smooth(noise(260, 31 + int(off * 9)), .35, .6))   # wheel ruts
# ------------------------------------------------------------------ sawdust: the circus ring and the carousel
def round_(c, r): x, y = U(c, r); return up(np.hypot(CX - x, CY - y))
pl = round_(8.5, 4.75); disc = smooth(545 - pl + 60 * (fine - .5), 0, 60)
lay_on(((.50, .39, .235), (.60, .485, .30), smooth(fine, .3, .7)), .9 * disc)
yy, xx = np.mgrid[0:H, 0:W]; px, py = U(8.5, 4.75); ang = np.arctan2(yy / SY - py, xx / S - px).astype(F); seg24 = (np.floor((ang / math.tau + .5) * 28) % 2).astype(F); worn = smooth(fine + .5 * (mid - .5), .22, .42)
lay_on(((.33, .085, .065), (.50, .44, .32), seg24), .92 * worn * smooth(26 - np.abs(pl - 575), 0, 5)); times(1 - .38 * smooth(16, 4, np.abs(pl - 607)) * worn)
for a, b, c in ((0, 42, (.40, .08, .06)), (42, 84, (.55, .49, .36)), (84, 126, (.40, .08, .06)), (126, 150, (.55, .49, .36))): lay_on(c, .82 * worn * smooth(pl, a - 2, a + 2) * smooth(b - pl, -2, 2) if a else .82 * worn * smooth(b - pl, -2, 2))
cr = round_(*car); lay_on(((.47, .37, .22), (.57, .46, .285), smooth(fine, .3, .7)), .8 * smooth(430 - cr + 90 * (mid - .5), 0, 70))
# ------------------------------------------------------------------ gravel under the rails
tc = np.linspace(.4, 16.6, 90); rail = [U(c, 6.3 + .3 * math.sin((c - 1) / 15 * math.tau)) for c in tc]; rd = up(lines(rail)); bed = smooth(104 - rd + 34 * (fine - .5), 0, 22)
st = noise(17, 77) * .5 + noise(34, 78) * .5; lay_on(((.180, .160, .155), (.285, .260, .245), smooth(st, .32, .70)), .93 * bed); times(1 - .30 * smooth(30, 0, np.abs(rd - 112)))
# ------------------------------------------------------------------ bumper car floor
ax0, ay0 = U(12, 7.8); ax1, ay1 = U(15, 9.8); X, Y = (xx / S).astype(F), (yy / SY).astype(F); inside = (X > ax0) & (X < ax1) & (Y > ay0) & (Y < ay1)
u, v = (X - ax0) / 125, (Y - ay0) / 125; chk = ((np.floor(u) + np.floor(v)) % 2).astype(F); fu, fv = np.minimum(u % 1, 1 - u % 1), np.minimum(v % 1, 1 - v % 1)
fl = np.stack([.165 + .050 * chk, .170 + .055 * chk, .195 + .062 * chk], -1) * (1 + .45 * (mid - .5) + .25 * (fine - .5))[..., None]; seam = smooth(np.minimum(fu, fv), .05, .012); fl *= (1 - .45 * seam)[..., None]; fl += (.10 * smooth(np.minimum(fu, fv), .085, .05) * (1 - seam))[..., None]
m = np.minimum(np.minimum(X - ax0, ax1 - X), np.minimum(Y - ay0, ay1 - Y)); band = smooth(9 - np.abs(m - 78), 0, 4) * worn; fl += (np.array([.52, .40, .12]) - fl) * (.75 * band)[..., None]
sx, sy = (ax0 + ax1) / 2, (ay0 + ay1) / 2; ph = np.arctan2(Y - sy, X - sx) + math.pi / 2; rr = np.hypot(X - sx, Y - sy); q = np.abs(((ph / math.tau * 5) % 1) - .5) * 2; sr = 250 * (.42 + .58 * q ** 1.4); fl += (np.array([.46, .11, .085]) - fl) * (.8 * worn * smooth(sr - rr, 0, 5))[..., None]; fl += (np.array([.52, .46, .34]) - fl) * (.8 * worn * smooth(7 - np.abs(rr - 285), 0, 4))[..., None]
img[inside] = fl[inside]; del fl, u, v, fu, fv, chk
def stroke(x, y, a, L, w, col, k=1.0, bend=0.0):
    """One soft brush stroke in units."""
    r = (L / 2 + w + 3) * S; cx, cy = x * S, y * SY; x0, x1, y0, y1 = max(0, int(cx - r)), min(W, int(cx + r) + 1), max(0, int(cy - r)), min(H, int(cy + r) + 1)
    if x1 <= x0 or y1 <= y0: return
    gx, gy = np.meshgrid(np.arange(x0, x1) / S - x, np.arange(y0, y1) / SY - y); s_ = gx * math.cos(a) + gy * math.sin(a); t = -gx * math.sin(a) + gy * math.cos(a) + bend * (s_ / L) ** 2 * L
    m = np.clip((w / 2 - np.abs(t)) * S + .5, 0, 1) * np.clip((L / 2 - np.abs(s_)) * S + .5, 0, 1) * k; b = img[y0:y1, x0:x1]; b += (np.array(col, F) - b) * m[..., None].astype(F)
for _ in range(26):                                              # skid marks
    x, y = rng.uniform(ax0 + 150, ax1 - 150), rng.uniform(ay0 + 120, ay1 - 120); a = rng.uniform(0, 6.3); [stroke(x - math.sin(a) * d, y + math.cos(a) * d, a, rng.uniform(130, 260), 11, (.055, .055, .065), .5, .5) for d in (-32, 32)]
# ------------------------------------------------------------------ puddles, with the lights of the fair in them
PUD = [(7.35, 6.0, 150, 62), (10.6, 5.7, 190, 80), (6.0, 6.75, 120, 55), (3.0, 5.6, 130, 50), (5.5, 9.95, 150, 66), (12.1, 6.75, 160, 62), (9.95, 9.35, 120, 60), (15.6, 5.8, 130, 60), (2.35, 8.1, 100, 45), (6.9, 2.95, 110, 50), (14.0, 10.7, 170, 62), (8.9, 10.2, 95, 45), (1.6, 6.95, 120, 48), (12.9, 2.95, 120, 52), (4.1, 1.95, 140, 55), (7.9, 8.7, 80, 36)]
warp = fbm(120, 60)
for i, (c, r, a, b) in enumerate(PUD):
    x, y = U(c, r); x0, x1, y0, y1 = [int(v) for v in (max(0, (x - 2 * a) * S), min(W, (x + 2 * a) * S), max(0, (y - 2.4 * b) * SY), min(H, (y + 2.4 * b) * SY))]; s_ = np.s_[y0:y1, x0:x1]; gx, gy = X[s_] - x, Y[s_] - y
    d = np.hypot(gx / a, gy / b) + 1.1 * (warp[s_] - .5) + .30 * (fine[s_] - .5); B = img[s_]; mud = smooth(1.55 - d, 0, .5); B += (np.array((.175, .130, .098), F) - B) * (.75 * mud)[..., None]
    w = smooth(1.0 - d, 0, .05); deep = smooth(1 - d, 0, .7); water = np.array((.112, .108, .118), F) + (np.array((.200, .190, .205), F) - np.array((.112, .108, .118), F)) * smooth(gy / b, .4, -.9)[..., None]; B += (water - B) * w[..., None]
    B += (np.array((.36, .35, .40), F) - B) * (.55 * smooth(.10 - np.abs(d - .93), 0, .07) * smooth(gy / b, .1, -.7))[..., None]                                   # sky along the far rim
    q = np.random.default_rng(i)
    for k in range(int(5 + a / 22)):                              # bulbs: a bright dot with a trembling tail towards the viewer
        bx, by = q.uniform(-.75, .75) * a, q.uniform(-.7, .2) * b; col = np.array(((1, .72, .34), (1, .72, .34), (1, .42, .56), (.45, .72, 1))[q.integers(4)], F)
        tail = np.exp(-((gx - bx + 2.5 * np.sin(gy * .35)) / 4.2) ** 2) * smooth(gy - by, -4, 2) * smooth(by + 46 - gy, 0, 44); B += (col - B) * (w * np.clip(.95 * np.exp(-((gx - bx) ** 2 + (gy - by) ** 2) / 34) + .55 * tail, 0, 1))[..., None]
# ------------------------------------------------------------------ cables and their covers
def spline(ps, n=26): out = []; ps = [ps[0]] + ps + [ps[-1]]; [out.append(tuple(.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (-a + 3 * b - 3 * c + d) * t ** 3) for a, b, c, d in zip(*ps[i:i + 4]))) for i in range(len(ps) - 3) for t in [k / n for k in range(n)]]; return out + [ps[-1]]
for ps in ([(5.25, 4.4), (5.9, 4.15), (6.4, 3.2), (7.3, 3.1)], [(11.3, 2.2), (12.4, 2.3), (12.9, 2.2), (13.4, 2.3)], [(5.0, 7.5), (5.7, 7.35), (6.4, 7.9), (6.2, 8.8)], [(10.6, 7.6), (11.3, 7.65), (11.6, 7.5), (12, 7.8)], [(2.4, 4.6), (2.9, 4.45), (3.1, 4.2)], [(10.4, 10.0), (11.1, 9.95), (11.7, 10.1), (12.0, 9.8)], [(15.2, 4.9), (15.6, 5.3), (15.9, 5.8)]):
    P = spline([U(*p) for p in ps])
    for a, b in zip(P, P[1:]):
        L = math.dist(a, b) + 3; an = math.atan2(b[1] - a[1], b[0] - a[0]); x, y = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2; stroke(x + 3, y + 5, an, L, 12, (.10, .075, .06), .5)
    for a, b in zip(P, P[1:]): L = math.dist(a, b) + 3; an = math.atan2(b[1] - a[1], b[0] - a[0]); x, y = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2; stroke(x, y, an, L, 9, (.065, .06, .075)); stroke(x, y - 2, an, L, 2.4, (.20, .19, .22), .8)
for c, r, a in ((6.0, 4.03, 1.2), (5.75, 7.45, .9), (11.35, 7.62, 1.5), (11.1, 9.97, 1.5)):
    x, y = U(c, r); stroke(x + 4, y + 6, a, 150, 62, (.09, .07, .06), .55); stroke(x, y, a, 146, 58, (.40, .30, .07)); [stroke(x + math.cos(a) * d, y + math.sin(a) * d, a + 1.0, 70, 12, (.07, .065, .07)) for d in (-52, -26, 0, 26, 52)]; [stroke(x - math.sin(a) * e, y + math.cos(a) * e, a, 146, 5, (.085, .08, .085)) for e in (-28, 28)]
# ------------------------------------------------------------------ straw, popcorn, tickets, confetti, footprints
near = lambda x, y: (min(H - 1, max(0, int(y * SY))), min(W - 1, max(0, int(x * S))))
heaps = [U(c, r) for n, c, r, _ in props if n == "c/hay"] + [U(1.6, 1.9), U(5.4, 2.0), U(8.5, 3.2), U(9.2, 7.1)]
STRAW = [(.62, .50, .28), (.55, .43, .22), (.68, .57, .34), (.44, .33, .17)]
for k in range(1500 if QUICK else 15000):
    if k % 3: hx, hy = heaps[rng.integers(len(heaps))]; s_ = abs(rng.normal(0, 120)); a = rng.uniform(0, 6.3); x, y = hx + s_ * math.cos(a), hy + s_ * math.sin(a)
    else: x, y = rng.uniform(0, UW), rng.uniform(0, UH)
    if ax0 - 20 < x < ax1 + 20 and ay0 - 20 < y < ay1 + 20 or not (0 < x < UW and 0 < y < UH) or (k % 3 == 0 and path[near(x, y)] < .5 * rng.random()): continue
    a, L = rng.uniform(0, 3.2), rng.uniform(16, 40); stroke(x + 1.5, y + 2.5, a, L, 3.2, (.17, .12, .08), .45, .1); stroke(x, y, a, L, 2.7, STRAW[rng.integers(4)], .92, .1)
def scatter(c, r, n, spread, fn): 
    x, y = U(c, r); [fn(x + rng.normal(0, spread), y + rng.normal(0, spread * .7)) for _ in range(n)]
def dot(x, y, r, col, k=1.0): stroke(x, y, 0, 2 * r, 2 * r, col, k)
def blob_(x, y, r, col):
    x0, x1, y0, y1 = int((x - r - 2) * S), int((x + r + 2) * S) + 1, int((y - r - 2) * SY), int((y + r + 2) * SY) + 1
    if x0 < 0 or y0 < 0 or x1 >= W or y1 >= H: return
    gx, gy = np.meshgrid(np.arange(x0, x1) / S - x, np.arange(y0, y1) / SY - y); m = np.clip((r - np.hypot(gx, gy)) * S + .5, 0, 1); b = img[y0:y1, x0:x1]; b += (np.array(col, F) - b) * m[..., None].astype(F)
def popcorn(x, y): blob_(x + 1.5, y + 2.5, 6, (.15, .11, .08)); [blob_(x + rng.normal(0, 2.6), y + rng.normal(0, 2.6), rng.uniform(3, 4.6), c) for c in ((.55, .46, .27), (.68, .60, .42), (.74, .68, .52))]
def ticket(x, y): a = rng.uniform(0, 3.2); c = ((.45, .10, .08), (.56, .50, .37), (.12, .28, .31), (.52, .37, .12))[rng.integers(4)]; stroke(x + 2, y + 3, a, 27, 14, (.13, .10, .08), .5); stroke(x, y, a, 26, 13, c); [stroke(x - math.sin(a) * e, y + math.cos(a) * e, a, 15, 1.6, tuple(v * .55 for v in c), .8) for e in (-2.5, 2.5)]
def confetti(x, y): stroke(x, y, rng.uniform(0, 3.2), rng.uniform(7, 11), 5, ((.50, .10, .10), (.12, .33, .38), (.55, .41, .10), (.42, .13, .34), (.55, .50, .40))[rng.integers(5)], .95)
def paper(x, y): a = rng.uniform(0, 3.2); stroke(x + 3, y + 4, a, 44, 32, (.13, .10, .08), .5); stroke(x, y, a, 42, 30, (.56, .52, .41)); [stroke(x - math.sin(a) * e, y + math.cos(a) * e, a, 28 - 8 * (j == 3), 2, (.27, .22, .19), .8) for j, e in enumerate((-8, -3, 2, 7))]; stroke(x - math.sin(a) * -12, y + math.cos(a) * -12, a, 24, 5, (.42, .10, .08), .9)
def foot(x, y, a, s_): [stroke(x + math.cos(a) * d, y + math.sin(a) * d, a, L, w, (.26, .20, .14), .30) for d, L, w in ((7, 20, 13), (-9, 10, 11))]
for c, r, n, sp in ((6.55, 7.95, 90, 80), (6.8, 8.4, 50, 130), (8.3, 7.7, 30, 160), (8.5, 5.4, 26, 260), (3.6, 7.95, 30, 150), (11.5, 3.6, 24, 140)): scatter(c, r, n, sp, popcorn)
for c, r, n, sp in ((6.85, 10.85, 26, 90), (8.5, 11.1, 34, 170), (8.5, 9.6, 22, 220), (5.0, 4.7, 16, 150), (8.5, 3.4, 20, 170), (13.5, 7.45, 16, 260), (10.6, 8.6, 14, 110), (3.6, 8.1, 14, 160)): scatter(c, r, n, sp, ticket)
for c, r, n, sp in ((11.35, 3.6, 150, 130), (8.5, 4.75, 170, 260), (2.2, 5.3, 50, 100), (15.0, 5.1, 60, 120), (10.45, 8.5, 60, 80)): scatter(c, r, n, sp, confetti)
for c, r, n, sp in ((8.5, 10.6, 5, 260), (4.4, 10.7, 3, 180), (12.6, 11, 3, 160), (9.6, 6.9, 3, 200), (5.9, 5.2, 3, 200), (14.4, 4.8, 3, 200), (8.0, 3.5, 2, 150)): scatter(c, r, n, sp, paper)
for p, w in ():                                                  # footprints (left out: they looked like tiles) wandering along the paths
    for a, b in zip(p, p[1:]):
        L = math.dist(a, b); an = math.atan2(b[1] - a[1], b[0] - a[0])
        for t in range(int(L / 150) * 2): k = rng.random(); o = rng.uniform(-.55, .55) * w; d = an + rng.normal(0, .35) + math.pi * (rng.random() < .5); foot(a[0] + (b[0] - a[0]) * k - math.sin(an) * o, a[1] + (b[1] - a[1]) * k + math.cos(an) * o, d, 1)
# ------------------------------------------------------------------ shadows where things stand, pools of light under the lamps
SIZE = {"c/big_top": (520, 520), "c/carousel_base": (275, 275), "c/ferris_frame": (95, 190), "c/funhouse": (120, 225), "c/stage": (125, 215), "c/cannon": (110, 100), "c/gallery": (100, 260), "c/pond": (178, 178), "c/tunnel_love": (170, 200), "c/tunnel_ghost": (170, 200), "c/tickets": (90, 120), "c/hotdogs": (90, 120),
        "c/popcorn": (50, 85), "c/prizes": (90, 120), "c/strength": (55, 60), "c/fortune": (125, 125), "c/cage": (150, 80), "c/cage_b": (150, 80), "c/poster_a": (20, 145), "c/poster_b": (20, 145), "c/poster_c": (20, 145), "c/poster_d": (20, 145), "c/hay": (40, 65), "c/balloons": (18, 18), "ExplosiveBarrel": (30, 30), "BurningTrashcan": (32, 32), "MallTrashcan": (36, 36), "Bench": (80, 35)}
sh = np.ones(CX.shape, F)
for n, c, r, y in props:
    if n in SIZE:
        a = math.radians(y); x, z = U(c, r); dx, dy = CX - x, CY - z; f, g = np.abs(-dy * math.cos(a) + dx * math.sin(a)), np.abs(dy * math.sin(a) + dx * math.cos(a)); hx, hy = SIZE[n]; rnd = min(hx, hy) * (.95 if hx == hy else .35)
        d = np.hypot(np.maximum(f - hx + rnd, 0), np.maximum(g - hy + rnd, 0)) - rnd; np.multiply(sh, 1 - .40 * smooth(d, 65 + .25 * min(hx, hy), -10), out=sh)
for q in lst("lit") + lst("poles"): x, y = U(*q[:2]); sh *= 1 - .4 * smooth(np.hypot(CX - x, CY - y), 60, 15)
times(up(sh))
WARM, PINK, BLUE, GREEN = (1, .70, .36), (1, .42, .55), (.45, .68, 1), (.45, 1, .5); pools = [(c, r, 330, WARM, .75) for c, r in lst("lit")] + [(c, r, 260, WARM, .50) for c, r in lst("poles")]
pools += [(8.5, 3.5, 420, WARM, .9), (3.9, 3.65, 560, PINK, .55), (4.9, 4.5, 260, WARM, .6), (3.6, 8.05, 420, WARM, .85), (11.35, 3.6, 380, PINK, .8), (6.75, 10.85, 260, WARM, .7), (6.75, 9.3, 270, WARM, .7), (6.8, 7.9, 230, WARM, .6), (10.1, 10.55, 270, WARM, .7), (10.4, 8.4, 260, WARM, .75), (14.5, 4.95, 360, (1, .40, .28), .8),
          (13.5, 8.3, 520, WARM, .5), (13.5, 9.4, 460, BLUE, .4), (1.6, 6.3, 330, PINK, .7), (15.4, 6.35, 330, GREEN, .6), (13.55, 2.6, 420, BLUE, .6), (8.5, 10.9, 420, PINK, .6), (1.9, 10.1, 270, (.62, .42, 1), .7), (4.6, 9.4, 330, BLUE, .35), (2.2, 5.6, 280, WARM, .6), (3.5, 1.5, 280, WARM, .6), (15.5, 1.95, 270, WARM, .55), (6.6, 2.55, 260, WARM, .5), (1.5, 8.5, 260, WARM, .6), (8.5, 4.75, 640, WARM, .35)]
pools += [(c, r, 300, (1, .50, .18), .9) for n, c, r, _ in props if n == "BurningTrashcan"]
light = np.zeros((*CX.shape, 3), F)
for c, r, rad, col, k in pools: x, y = U(c, r); f = np.clip(1 - np.hypot(CX - x, (CY - y) * 1.12) / (rad * 1.25), 0, 1) ** 1.6 * k; light += f[..., None] * np.array(col, F)
L3 = np.stack([up(light[..., i]) for i in range(3)], -1); img *= (.84 + .10 * (big - .5))[..., None] + 1.15 * L3 / (1 + .40 * L3); img += .045 * L3
fade = smooth(np.minimum(np.minimum(X, UW - X), np.minimum(Y, UH - Y)), 0, 190)[..., None]      # meet the plain tiles outside
plain = np.array((.205, .168, .112), F) * (1 + .5 * (mid - .5) + .3 * (fine - .5))[..., None]; img = np.clip(plain + (img - plain) * fade, 0, 1)

# ------------------------------------------------------------------ out: the sheets, and the plain tile for the ground outside
def save(a, p, q=94): b = oiio.ImageBuf(oiio.ImageSpec(a.shape[1], a.shape[0], 3, oiio.UINT8)); b.specmod().attribute("CompressionQuality", q); b.set_pixels(oiio.ROI(), np.ascontiguousarray(a, F)); b.write(str(p))
for f in OUT.glob("ground_sheet_*"): f.unlink()
for r in range(ROWS):
    for c in range(COLS): save(img[r * PX:(r + 1) * PX, c * PX:(c + 1) * PX], OUT / f"ground_sheet_{r + 1}_{c + 1}.jpg")
(OUT / "ground_sheets.lua").write_text(f"return {{cols = {COLS}, rows = {ROWS}, width = {UW}, height = {UH}, px = {PX}}}\n")
prev = ROOT / "art/previews/carnival"; prev.mkdir(parents=True, exist_ok=True); save(img[::max(1, W // 1800), ::max(1, W // 1800)], prev / "ground.png")
N = 512; g = np.random.default_rng(5)
def tile(f, s): r = np.random.default_rng(s).random((f, f)); x = np.arange(N) / N * f; i = x.astype(int); t = x - i; t = t * t * (3 - 2 * t); j = (i + 1) % f; a = r[np.ix_(i, i)] * (1 - t)[None] + r[np.ix_(i, j)] * t[None]; b = r[np.ix_(j, i)] * (1 - t)[None] + r[np.ix_(j, j)] * t[None]; return a * (1 - t)[:, None] + b * t[:, None]
k = 1 + .5 * ((tile(3, 1) * .5 + tile(6, 2) * .3 + tile(12, 3) * .2) - .5) + .3 * (tile(11, 4) - .5); save(np.array((.205, .168, .112))[None, None] * k[..., None], OUT / "ground_fair.png")
print("GROUND", W, "x", H, "->", ROWS * COLS, "sheets")
