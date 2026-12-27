"""Paint new character skins from the game's own texture layouts.
Runs inside Blender (it supplies numpy and image I/O):

  blender -b --factory-startup -P tools/skinkit.py -- art/recipes/file.py [name ...]

A recipe file is Python that defines SKINS = {"name": function}. Each function takes
nothing and returns an RGB float array (H, W, 3), usually built with the helpers below.
Output goes to art/skins/<name>.png.
"""
import sys
from pathlib import Path
import numpy as np
import OpenImageIO as oiio

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/skins"


def load(name):
    """An exported original, e.g. load("T_Zombie_MainTex"). RGB floats 0..1."""
    b = oiio.ImageBuf(str(ROOT / f"art/original/{name}.png"))
    if b.has_error:
        raise SystemExit(b.geterror())
    return b.get_pixels(oiio.FLOAT)[..., :3].copy()


def save(rgb, name):
    OUT.mkdir(parents=True, exist_ok=True)
    rgb = np.clip(rgb, 0, 1).astype(np.float32)
    rgba = np.dstack([rgb, np.ones(rgb.shape[:2], np.float32)])
    b = oiio.ImageBuf(oiio.ImageSpec(rgba.shape[1], rgba.shape[0], 4, oiio.UINT8))
    b.set_pixels(oiio.ROI(), rgba)
    p = OUT / f"{name}.png"
    if not b.write(str(p)):
        raise SystemExit(b.geterror())
    return p


def hsv(rgb):
    mx, mn = rgb.max(-1), rgb.min(-1)
    d = mx - mn
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    dd = np.where(d == 0, 1, d)
    h = np.where(mx == r, ((g - b) / dd) % 6, np.where(mx == g, (b - r) / dd + 2, (r - g) / dd + 4)) / 6
    return np.where(d == 0, 0, h), np.where(mx == 0, 0, d / np.where(mx == 0, 1, mx)), mx


def region(rgb, h0, h1, smin=0.15, vmin=0.03):
    """Soft-free mask of pixels in a hue range (0..1). Handy ranges: skin green 0.20-0.48,
    blue cloth 0.52-0.70, tan/brown cloth 0.08-0.17, red/orange eyes and blood 0.92-0.07."""
    h, s, v = hsv(rgb)
    inh = (h >= h0) & (h <= h1) if h0 <= h1 else (h >= h0) | (h <= h1)
    return inh & (s >= smin) & (v >= vmin)


def tint(rgb, mask, color, gain=2.2):
    """Recolour a region but keep the painted shading underneath."""
    out = rgb.copy()
    lum = rgb[mask].mean(-1, keepdims=True)
    out[mask] = np.clip(lum * gain, 0, 1.4) * np.asarray(color, np.float32)
    return out


def noise(shape, cells=8, seed=0, octaves=4):
    """Smooth 0..1 noise."""
    rng, out, amp, tot = np.random.default_rng(seed), 0, 1.0, 0
    H, W = shape[:2]
    for o in range(octaves):
        n = cells * 2 ** o
        g = rng.random((n + 1, n + 1))
        y, x = np.linspace(0, n, H, endpoint=False), np.linspace(0, n, W, endpoint=False)
        yi, xi = y.astype(int), x.astype(int)
        fy, fx = (y - yi)[:, None], (x - xi)[None]
        fy, fx = fy * fy * (3 - 2 * fy), fx * fx * (3 - 2 * fx)
        a, b = g[yi][:, xi], g[yi][:, xi + 1]
        c, d = g[yi + 1][:, xi], g[yi + 1][:, xi + 1]
        out = out + amp * ((a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy)
        tot += amp
        amp *= 0.5
    return out / tot


def cracks(shape, cells=9, width=0.05, seed=0):
    """0..1 glowing-crack mask (thin lines along Voronoi borders)."""
    rng, (H, W) = np.random.default_rng(seed), shape[:2]
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    y, x = y / H * cells, x / W * cells
    n = noise(shape, 10, seed + 1) - 0.5
    y, x = y + n * 0.7, x - n * 0.7
    d1, d2 = np.full((H, W), 9.0, np.float32), np.full((H, W), 9.0, np.float32)
    for cy in range(-1, cells + 1):
        for cx in range(-1, cells + 1):
            py, px = cy + rng.random(), cx + rng.random()
            d = np.hypot(y - py, x - px)
            d2 = np.where(d < d1, d1, np.minimum(d2, d))
            d1 = np.minimum(d1, d)
    return np.clip(1 - (d2 - d1) / width, 0, 1)


def stripes(shape, n=24, angle=0.6):
    H, W = shape[:2]
    y, x = np.mgrid[0:H, 0:W] / np.float32(max(H, W))
    return (np.sin((x * np.cos(angle) + y * np.sin(angle)) * n * 2 * np.pi) > 0).astype(np.float32)


def dots(shape, n=22, r=0.3):
    H, W = shape[:2]
    y, x = np.mgrid[0:H, 0:W] / np.float32(max(H, W)) * n
    x = x + (np.floor(y) % 2) * 0.5
    return (np.hypot(x % 1 - 0.5, y % 1 - 0.5) < r).astype(np.float32)


def mix(a, b, t):
    t = np.asarray(t, np.float32)
    return a * (1 - t[..., None]) + np.asarray(b, np.float32) * t[..., None]


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:]
    ns = dict(globals())
    exec(compile(Path(args[0]).read_text(encoding="utf-8"), args[0], "exec"), ns)
    for name, fn in ns["SKINS"].items():
        if len(args) == 1 or name in args[1:]:
            print("SKIN", save(fn(), name))
