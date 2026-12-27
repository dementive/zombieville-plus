"""The snow of Mount Kill-a-man-jaro: soft wind ripples, very low contrast, so that a 5 m tile does not show.
  python art/map_src/frost_ground.py      writes packs/frost/art/map/ground_frost.png (needs numpy and OpenImageIO: run it with Blender's python)"""
import numpy as np, OpenImageIO as oiio
from pathlib import Path
OUT = Path(__file__).resolve().parents[2] / "mods/ZombievillePlus/packs/frost/art/map"; N = 1024
def noise(fx, fy, seed):
    r = np.random.default_rng(seed); g = r.random((fy, fx)); x = np.arange(N) / N * fx; y = np.arange(N) / N * fy; i, j = x.astype(int), y.astype(int); t, u = x - i, y - j; t = t * t * (3 - 2 * t); u = u * u * (3 - 2 * u); k, l = (i + 1) % fx, (j + 1) % fy
    a = g[np.ix_(j, i)] * (1 - t)[None] + g[np.ix_(j, k)] * t[None]; b = g[np.ix_(l, i)] * (1 - t)[None] + g[np.ix_(l, k)] * t[None]; return a * (1 - u)[:, None] + b * u[:, None]
smooth = lambda x, a, b: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
big = noise(3, 3, 1) * .5 + noise(6, 5, 2) * .3 + noise(12, 11, 3) * .2
y = np.arange(N)[:, None] / N; bend = (noise(3, 4, 5) - .5) * .30 + (noise(7, 6, 6) - .5) * .10
rip = np.sin((y + bend) * 2 * np.pi * 9); rip = smooth(rip, .1, 1) * smooth(noise(4, 4, 8), .42, .72)          # wind ripples here and there
fine = noise(60, 44, 9) - .5
v = .5 + .55 * (big - .5) - .20 * rip + .05 * fine
c = np.array([.68, .765, .875])[None, None] * (1 - v[..., None]) + np.array([.86, .915, .965])[None, None] * v[..., None]
r = np.random.default_rng(4)
for _ in range(70):                                                         # a few glints
    a, b = r.integers(4, N - 4, 2); c[a - 1:a + 2, b - 1:b + 2] = c[a - 1:a + 2, b - 1:b + 2] * .5 + .5
OUT.mkdir(parents=True, exist_ok=True); b = oiio.ImageBuf(oiio.ImageSpec(N, N, 3, oiio.UINT8)); b.set_pixels(oiio.ROI(), np.clip(c, 0, 1).astype("float32")); b.write(str(OUT / "ground_frost.png")); print("GROUND frost")
