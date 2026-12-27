"""The lawn of the graveyard: cold violet dead grass with moss, seamless, painted soft like the game's own lawn.
  sh tools/bl.sh ../art/map_src/graves_ground          writes packs/graves/art/map/ground_graves.png"""
import numpy as np, OpenImageIO as oiio
from pathlib import Path
OUT = Path(__file__).resolve().parents[2] / "mods/ZombievillePlus/packs/graves/art/map/ground_graves.png"; N = 1024
def noise(f, seed):
    g = np.random.default_rng(seed).random((f, f)); x = np.arange(N) / N * f; i = x.astype(int); t = x - i; t = t * t * (3 - 2 * t); j = (i + 1) % f
    a = g[np.ix_(i, i)] * (1 - t)[None] + g[np.ix_(i, j)] * t[None]; b = g[np.ix_(j, i)] * (1 - t)[None] + g[np.ix_(j, j)] * t[None]
    return a * (1 - t)[:, None] + b * t[:, None]
def layers(*fs): return sum(noise(f, f * 7 + k + 100) * w for k, (f, w) in enumerate(fs)) / sum(w for _, w in fs)
def smooth(x, lo, hi): t = np.clip((x - lo) / (hi - lo), 0, 1); return t * t * (3 - 2 * t)
def mix(a, b, t): return a * (1 - t[..., None]) + np.asarray(b)[None, None] * t[..., None]
px = mix(np.ones((N, N, 3)) * np.array((.235, .205, .295)), (.335, .295, .40), smooth(layers((3, 3), (7, 2), (18, 1)), .3, .7))     # violet earth and grass
px = mix(px, (.300, .345, .305), .60 * smooth(layers((4, 3), (9, 1.5), (24, .8)) , .40, .80))                                         # moss
px = mix(px, (.330, .275, .265), .6 * smooth(noise(7, 77) * .6 + noise(13, 78) * .4, .64, .80))                                      # bare earth
q = np.random.default_rng(9)
def stroke(cx, cy, dx, dy, w, rgb, k):                                                                                             # one soft blade of grass
    L = int(max(abs(dx), abs(dy)) + w * 2 + 2); ys, xs = np.mgrid[-L:L + 1, -L:L + 1]; t = np.clip((xs * dx + ys * dy) / (dx * dx + dy * dy), 0, 1); d = np.hypot(xs - dx * t, ys - dy * t)
    a = k * np.clip((w * (1 - .75 * t) - d) / 1.2 + .5, 0, 1); iy, ix = (int(cy) + ys) % N, (int(cx) + xs) % N; px[iy, ix] = px[iy, ix] * (1 - a[..., None]) + np.array(rgb) * a[..., None]
for _ in range(330):                                                                                                               # tufts: a few blades fanned out, light over dark
    x, y = q.random(2) * N; base = px[int(y), int(x)]; g = q.random() < .4
    for k in range(q.integers(3, 6)):
        a = -np.pi / 2 + q.uniform(-.9, .9); l = q.uniform(13, 26); c = base * q.uniform(.72, .85) if k < 2 else base * np.array((1.14, 1.30, 1.12) if g else (1.28, 1.24, 1.26))
        stroke(x + q.uniform(-7, 7), y, l * np.cos(a), l * np.sin(a), q.uniform(2.2, 3.4), c, .62)
for _ in range(34):                                                                                                                # dead leaves
    x, y = q.random(2) * N; a = q.random() * 6.28; l = q.uniform(8, 13); stroke(x, y, l * np.cos(a), l * np.sin(a), q.uniform(4, 6), ((.40, .22, .12), (.36, .27, .13), (.33, .16, .15))[q.integers(3)], .75)
for _ in range(26): x, y = q.random(2) * N; r = q.uniform(4, 8); stroke(x + 2, y + 3, .1, .1, r + 1, (.15, .13, .19), .5); stroke(x, y, .1, .1, r, (.40, .385, .45), .8)   # pebbles
OUT.parent.mkdir(parents=True, exist_ok=True); b = oiio.ImageBuf(oiio.ImageSpec(N, N, 3, oiio.UINT8)); b.set_pixels(oiio.ROI(), np.clip(px, 0, 1).astype("float32")); b.write(str(OUT)); print("GROUND", OUT, px.mean((0, 1)))
