"""Ground, sky and light textures for Area 52.   sh tools/bl.sh art/map_src/area52_tex.py"""
import sys, math, numpy as np, OpenImageIO as oiio
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "tools"))
import groundart as G
OUT = G.OUT
def save(name, px):
    px = np.clip(px, 0, 1).astype("float32"); h, w, c = px.shape; b = oiio.ImageBuf(oiio.ImageSpec(w, h, c, oiio.UINT8)); b.set_pixels(oiio.ROI(), np.ascontiguousarray(px)); b.write(str(OUT / f"area52_{name}.png")); print("TEXTURE", name, w, h, c)
def desert():
    N = G.N; y, x = np.mgrid[0:N, 0:N] / N * 2 * np.pi
    base = G.mix((.60, .355, .225), (.76, .485, .32), G.smooth(G.layers((3, 3), (7, 2), (19, 1)), .25, .75))
    warp = G.noise(4, 77) * 5; ripple = np.sin(9 * y + 2 * np.sin(x) + warp) * G.smooth(G.noise(3, 31), .45, .75)          # wind ripples, here and there
    base *= (1 + .045 * ripple)[..., None]; base -= .075 * G.spots(26, 5, 4)[..., None]; base += .06 * G.spots(22, 4, 9)[..., None]; base *= (1 - .16 * G.smooth(G.noise(5, 12), .68, .9))[..., None]
    return base
def radial(n=512): y, x = (np.mgrid[0:n, 0:n] + .5) / n * 2 - 1; return np.hypot(x, y), np.arctan2(y, x)
def white(a): return np.dstack([a] * 4)
def soft(a): return np.dstack([np.ones_like(a)] * 3 + [a])                                                                    # white everywhere, only the opacity fades (for the soft material)
def pool(): r, a = radial(); return soft(G.smooth(1 - r, 0, .62) * .70)                      # what a searchlight leaves on the ground
def zone(): r, a = radial(); edge = np.exp(-((r - .93) / .028) ** 2); inner = .16 * (r < .93) + .22 * G.smooth(r, .55, .93) * (r < .93); return white(np.clip(edge + inner, 0, 1) * (r < .995))
def target():
    r, a = radial(); t = np.exp(-((r - .92) / .035) ** 2) + np.exp(-((r - .55) / .03) ** 2); cross = (np.minimum(abs(r * np.cos(a)), abs(r * np.sin(a))) < .022) & (r > .30) & (r < .98); saw = .30 * (((a / (2 * np.pi) * 24) % 1) < .5) * (r > .70) * (r < .84); return white(np.clip(t + cross * .9 + saw + .10 * (r < .92), 0, 1) * (r < .995))
def beam():                                                                                                                 # a cone of light: strong at the lamp (top), fading downwards, soft streaks
    h, w = 256, 512; v, u = np.mgrid[0:h, 0:w]; v = v / (h - 1); s = .5 + .5 * np.sin(u / w * 2 * np.pi * 9) * np.sin(u / w * 2 * np.pi * 4 + 1); return white((.66 * (1 - v) ** 1.1 + .10) * (.62 + .38 * s) * G.smooth(1 - v, 0, .5))
def shaft():                                                                                                                # the army's searchlights: gone before it reaches the ground
    h, w = 256, 512; v, u = np.mgrid[0:h, 0:w]; v = v / (h - 1); s = .5 + .5 * np.sin(u / w * 2 * np.pi * 9) * np.sin(u / w * 2 * np.pi * 4 + 1); return soft((.75 * (1 - v) ** 1.3 + .12) * (.70 + .30 * s) * G.smooth(1 - v, .02, .45))
def wave():                                                                                                                 # the shock wave: a sharp front, ragged light behind it, nothing in the middle
    r, a = radial(1024); rag = .5 + .5 * np.sin(a * 23 + 2 * np.sin(a * 5)) * np.sin(a * 9 + 1); front = np.exp(-((r - .955) / .014) ** 2); back = G.smooth(r, .70 + .08 * rag, .95) * (r < .955) * (.30 + .30 * rag); return soft(np.clip(front + back, 0, 1) * (r < .995))
def blast():                                                                                                                # soot thrown out by the crash: dark rays, long and short, none where the scar comes in
    r, a = radial(1024); out = np.zeros_like(r); R = np.random.default_rng(6); k = np.arctan2(np.sin(a), np.cos(a))
    for i in range(34):
        t = (i + R.uniform(-.34, .34)) / 34 * 2 * np.pi; d = np.abs(np.arctan2(np.sin(a - t), np.cos(a - t))); long = R.uniform(.52, .98); wide = R.uniform(.030, .085)
        out = np.maximum(out, np.exp(-(d / (wide * (1.15 - .75 * r / long))) ** 2 * 1.6) * G.smooth(long - r, 0, .30) * R.uniform(.55, 1))
    haze = .42 * G.smooth(.80 - r, 0, .42); return soft(np.clip((out * .85 + haze) * G.smooth(r, .30, .42), 0, .85))
def comet():                                                                                                                # what runs down the scar: a round head on the right, a tail in streaks
    n = 512; y, x = (np.mgrid[0:n, 0:n] + .5) / n * 2 - 1; t = np.clip((x + 1) / 1.62, 0, 1); w = np.where(x < .62, .10 + .52 * t ** 1.2, .62 * np.sqrt(np.clip(1 - ((x - .62) / .36) ** 2, 1e-6, 1)))
    body = np.exp(-(y / w) ** 2 * 3.2) * t ** 1.7 * (x < .98); streak = .62 + .38 * np.sin(y * 34 + 2.5 * np.sin(x * 7)); return soft(np.clip(body * streak * 1.25 * G.smooth(1 - np.abs(y), .0, .35), 0, 1))
def rings():                                                                                                                # rising rings inside a tractor beam (scrolled by moving the mesh)
    h, w = 256, 64; v, u = np.mgrid[0:h, 0:w]; v = v / h; k = (v * 4) % 1; return white(np.exp(-((k - .5) / .10) ** 2) * .55 * np.sin(np.pi * v) ** .5)
def sky():
    w, h = 2048, 512; v, u = np.mgrid[0:h, 0:w]; v = v / (h - 1); u = u / w                                                    # v: 0 top, 1 horizon
    top, mid, low = np.array((.035, .03, .10)), np.array((.10, .06, .22)), np.array((.05, .26, .30)); k = G.smooth(v, .25, .80)[..., None]; k2 = G.smooth(v, .72, 1.0)[..., None]
    c = top * (1 - k) + mid * k; c = c * (1 - k2) + low * k2
    def wrap(fx, fy, seed): r = np.random.default_rng(seed); g = r.random((fy + 1, fx)); X = u * fx; Y = v * fy; i, j = X.astype(int) % fx, np.minimum(Y.astype(int), fy - 1); a, b = X % 1, Y - j; a, b = a * a * (3 - 2 * a), b * b * (3 - 2 * b); i2 = (i + 1) % fx; return (g[j, i] * (1 - a) + g[j, i2] * a) * (1 - b) + (g[j + 1, i] * (1 - a) + g[j + 1, i2] * a) * b
    cloud = .5 * wrap(9, 4, 1) + .3 * wrap(22, 9, 2) + .2 * wrap(50, 20, 3); band = np.exp(-((v - .42 - .20 * np.sin(u * 2 * np.pi + .6)) / .17) ** 2)                  # the milky way
    glow = band * G.smooth(cloud, .30, .78); c += glow[..., None] * np.array((.30, .20, .46)) + (glow * G.smooth(cloud, .55, .85))[..., None] * np.array((.10, .34, .36))
    r = np.random.default_rng(8)
    for i in range(2300):
        x, y = r.integers(w), int(r.random() ** .9 * h * .97); s = r.random(); b = .35 + .65 * s ** 3; col = np.array(((1, .95, .85), (.80, .92, 1), (.90, .80, 1))[i % 3]) * b
        q = 2 if s > .93 else 1 if s > .55 else 0
        for dy in range(-q, q + 1):
            for dx in range(-q, q + 1): d = math.hypot(dx, dy); f = max(0, 1 - d / (q + .8)) ** 1.5; yy = y + dy; 0 <= yy < h and c.__setitem__((yy, (x + dx) % w), np.minimum(c[yy, (x + dx) % w] + col * f, 1))
    for cx, cy, R, a, b, tilt in ((.27, .74, 66, (.62, .30, .42), (.32, .14, .32), .35), (.335, .60, 20, (.55, .78, .74), (.20, .36, .42), 0)):                         # a ringed planet and a small moon
        X, Y = (u - cx) * w, (v - cy) * h; d = np.hypot(X, Y); lit = np.clip(.5 + .62 * (-X * .6 - Y * .8) / R, 0, 1)[..., None]; body = np.array(b) * (1 - lit) + np.array(a) * lit; body = body * (1 + .10 * np.sin((Y * .92 + X * .38) / R * 9))[..., None]; m = np.clip(R - d, 0, 1)[..., None]
        if tilt:
            xr, yr = X * math.cos(tilt) + Y * math.sin(tilt), -X * math.sin(tilt) + Y * math.cos(tilt); e = np.hypot(xr, yr / .24) / R; ringm = np.clip((np.exp(-((e - 1.62) / .17) ** 2) + .6 * np.exp(-((e - 2.02) / .08) ** 2)), 0, 1)[..., None]; col = np.array((.70, .56, .52)); back = ringm * (yr < 0)[..., None]; c = c * (1 - back) + col * back; c = c * (1 - m) + body * m; front = ringm * (yr >= 0)[..., None]; c = c * (1 - front) + col * front
        else: c = c * (1 - m) + body * m
    return c
# the ground draws the plan: one paving for every kind of place (seamless, 5 x 5 m, made with tools/pavingart.py)
import pavingart as V
def pave_apron(): return V.concrete((.47, .44, .385), (.25, .235, .21))                                                        # pale, warm: where aeroplanes would stand, if there were any
def pave_launch(): return V.concrete((.275, .275, .285), (.13, .13, .135))                                                    # sooty
def pave_gravel(): return V.gravel((.47, .39, .295))
def pave_hazard():
    k = ((V.X + V.Y) / G.N * 8) % 1; t = (k < .5).astype(float)
    return V.wear(G.mix((.085, .085, .09), (.60, .42, .075), t), .22)
def pave_soil():                                                                                                             # ploughed: ten furrows, from left to right
    u = (V.Y / G.N * 10 + .10 * (G.noise(5, 41) - .5)) % 1; ridge = .5 + .5 * np.cos((u - .5) * 2 * np.pi)
    return V.wear(G.mix((.125, .075, .05), (.30, .19, .115), ridge), .18) - .03 * G.spots(60, 4, 43)[..., None]
def pave_pasture(): return V.wear(G.mix((.30, .275, .12), (.46, .39, .19), G.smooth(G.layers((4, 2), (12, 2), (46, 2)), .2, .8)), .14) - .05 * G.spots(50, 5, 45)[..., None]
def pave_scorched():                                                                                                         # where it came down: dark, churned, baked
    return V.wear(G.mix((.20, .095, .065), (.355, .175, .105), G.smooth(G.layers((3, 3), (9, 2), (26, 1.5)), .25, .75)), .2) - .05 * G.spots(44, 8, 47)[..., None] + .05 * G.spots(26, 4, 48)[..., None]
# the crash: rings of ground that get darker towards the saucer, the scar, the road
def ridge(f, seed, w=.035): return np.clip(1 - np.abs(G.noise(f, seed) - .5) / w, 0, 1)[..., None]                           # thin wandering cracks
def scorch(a, b, seed, crack): return V.wear(G.mix(a, b, G.smooth(G.layers((3, 3), (8, 2), (24, 1.2)), .22, .78)), .16) * (1 - crack * ridge(6, seed)) - .04 * G.spots(50, 6, seed + 1)[..., None] + .04 * G.spots(30, 4, seed + 2)[..., None]
def pave_basin(): return scorch((.50, .275, .175), (.60, .355, .23), 61, .10)
def pave_ring_a(): return scorch((.375, .195, .135), (.47, .26, .175), 64, .16)
def pave_ring_b(): return scorch((.265, .135, .105), (.345, .185, .135), 67, .24)
def pave_ring_c(): return scorch((.135, .080, .085), (.205, .120, .115), 70, .45)
def pave_burnt(): return scorch((.075, .045, .062), (.135, .080, .105), 73, .5)
def pave_violet():                                                                                                           # glassy, with light veins
    b = scorch((.17, .075, .27), (.30, .135, .44), 76, .0); return b + ridge(5, 77, .03) * np.array([.22, .12, .30]) + ridge(11, 78, .03) * np.array([.09, .04, .13])
def pave_road(): return V.wear(V.asphalt((.165, .165, .18)), .10) + .05 * G.spots(26, 3, 79)[..., None]
def pave_strata():                                                                                                           # kerb picture (repeats every metre): .1-.6 the top, .65-.95 the side in layers
    y = V.Y / G.N; soft = G.smooth(G.layers((2, 2), (5, 1)), .2, .8); k = np.where(y > .62, .58 + .20 * np.sin(y * 62), 1.0)[..., None]; return G.mix((.44, .225, .14), (.53, .29, .185), soft) * k
def pave_crumble():
    y = V.Y / G.N; soft = G.smooth(G.layers((2, 2), (6, 1)), .2, .8); k = np.where(y > .62, .60, 1.0)[..., None]; return G.mix((.18, .10, .092), (.25, .145, .125), soft) * k
for n in ("desert", "shaft", "pool", "zone", "wave", "comet", "blast", "target", "beam", "rings", "sky", "pave_apron", "pave_launch", "pave_gravel", "pave_hazard", "pave_soil", "pave_pasture", "pave_scorched", "pave_basin", "pave_ring_a", "pave_ring_b", "pave_ring_c", "pave_burnt", "pave_violet", "pave_road", "pave_strata", "pave_crumble"): save("ground_" + n if n == "desert" else n, globals()[n]())
