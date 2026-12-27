"""Seamless ground textures for maps, painted like the game's own lawn: soft, low contrast, big gentle patches.
  sh tools/bl.sh groundart            makes art/map/*.png    (add a recipe below for a new one)"""
import numpy as np, OpenImageIO as oiio
from pathlib import Path
OUT = Path(__file__).resolve().parent.parent / "art/map"; N = 512
rng = np.random.default_rng(5)
def noise(f, seed=0):
    """Seamless soft noise, about f blobs across, range 0-1."""
    r = np.random.default_rng(seed); g = r.random((f, f)); x = np.arange(N) / N * f; i = x.astype(int); t = x - i; t = t * t * (3 - 2 * t); j = (i + 1) % f
    a = g[np.ix_(i, i)] * (1 - t)[None] + g[np.ix_(i, j)] * t[None]; b = g[np.ix_(j, i)] * (1 - t)[None] + g[np.ix_(j, j)] * t[None]
    return a * (1 - t)[:, None] + b * t[:, None]
def layers(*fs): return sum(noise(f, f * 7 + k) * w for k, (f, w) in enumerate(fs)) / sum(w for _, w in fs)
def mix(a, b, t): return np.array(a)[None, None] * (1 - t[..., None]) + np.array(b)[None, None] * t[..., None]
def smooth(x, lo, hi): t = np.clip((x - lo) / (hi - lo), 0, 1); return t * t * (3 - 2 * t)
def spots(n, r, seed): 
    """n soft round dots, seamless."""
    q = np.random.default_rng(seed); y, x = np.mgrid[0:N, 0:N]; out = np.zeros((N, N))
    for _ in range(n):
        cx, cy, s = q.random() * N, q.random() * N, r * (.6 + q.random() * .8); dx = np.abs(x - cx); dy = np.abs(y - cy); dx = np.minimum(dx, N - dx); dy = np.minimum(dy, N - dy)
        out = np.maximum(out, 1 - smooth(np.hypot(dx, dy), s * .6, s))
    return out
def snow(): return mix((.76, .83, .92), (.88, .93, .98), smooth(layers((4, 3), (9, 2), (22, 1)), .2, .8)) - .03 * spots(26, 9, 3)[..., None]
def sand(): return mix((.52, .40, .24), (.68, .55, .34), smooth(layers((3, 3), (8, 2), (30, .8)), .3, .7)) - .06 * spots(40, 5, 4)[..., None]
def dirt(): return mix((.20, .135, .085), (.31, .22, .145), smooth(layers((4, 3), (11, 2), (28, 1)), .3, .7)) + .06 * spots(34, 7, 5)[..., None]
def ash(): return mix((.10, .10, .11), (.20, .19, .20), smooth(layers((4, 3), (12, 2), (26, 1)), .3, .7)) + .05 * spots(30, 6, 6)[..., None]
def straw(): return mix((.40, .30, .17), (.50, .39, .22), smooth(layers((4, 3), (13, 2), (40, 1)), .2, .8)) - .03 * spots(24, 8, 8)[..., None]
if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for f in (snow, sand, dirt, ash, straw):
        px = np.clip(f(), 0, 1).astype("float32"); b = oiio.ImageBuf(oiio.ImageSpec(N, N, 3, oiio.UINT8)); b.set_pixels(oiio.ROI(), px); b.write(str(OUT / f"ground_{f.__name__}.png")); print("GROUND", f.__name__)
