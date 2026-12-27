"""Ice growing in from the edges of the screen while you freeze. Writes packs/frost/art/ui/frost_edge.png (run with Blender's python: sh tools/bl.sh <this file>)."""
import numpy as np, OpenImageIO as oiio
from pathlib import Path
W, H = 960, 540; r = np.random.default_rng(3); y, x = np.mgrid[0:H, 0:W].astype("float32"); smooth = lambda v, a, b: (lambda t: t * t * (3 - 2 * t))(np.clip((v - a) / (b - a), 0, 1))
def noise(fx, fy, seed):
    g = np.random.default_rng(seed).random((fy + 1, fx + 1)); u, v = x / W * fx, y / H * fy; i, j = np.minimum(u.astype(int), fx - 1), np.minimum(v.astype(int), fy - 1); a, b = u - i, v - j; a, b = a * a * (3 - 2 * a), b * b * (3 - 2 * b)
    return (g[j, i] * (1 - a) + g[j, i + 1] * a) * (1 - b) + (g[j + 1, i] * (1 - a) + g[j + 1, i + 1] * a) * b
edge = np.minimum(np.minimum(x, W - x) / 230, np.minimum(y, H - y) / 165)                # 0 at the rim
pts = np.stack([r.uniform(0, W, 520), r.uniform(0, H, 520)], 1); d1 = np.full((H, W), 1e9, "float32"); d2 = d1.copy()   # ice crystals = cells
for px, py in pts: d = np.hypot(x - px, (y - py) * 1.1); d2 = np.where(d < d1, d1, np.minimum(d2, d)); d1 = np.minimum(d1, d)
vein = 1 - smooth(d2 - d1, 0, 3.2); cell = smooth(d2 - d1, 0, 26)
n = noise(9, 6, 1) * .6 + noise(22, 14, 2) * .4; k = 1 - smooth(edge + .55 * (n - .5), .10, .95); a = k * (.42 + .30 * cell + .55 * vein * smooth(k, .1, .5))
c = np.stack([.62 + .30 * vein, .80 + .16 * vein, .97 + .03 * vein], 2); out = np.dstack([np.clip(c, 0, 1), np.clip(a, 0, .92)]).astype("float32")
O = Path(__file__).resolve().parents[2] / "mods/ZombievillePlus/packs/frost/art/ui"; O.mkdir(parents=True, exist_ok=True); b = oiio.ImageBuf(oiio.ImageSpec(W, H, 4, oiio.UINT8)); b.set_pixels(oiio.ROI(), out); b.write(str(O / "frost_edge.png")); print("EDGE")
