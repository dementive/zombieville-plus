"""The picture of the bubble gum shield: a see-through pink bubble with a painted rim and highlights. sh tools/bl.sh art/model_src/market_bubble.py out.png"""
import sys, numpy as np, OpenImageIO as oiio
N = 512; y, x = np.mgrid[0:N, 0:N]; x = (x + .5) / N * 2 - 1; y = 1 - (y + .5) / N * 2; r = np.hypot(x, y); S = lambda a, b, v: np.clip((v - a) / (b - a), 0, 1) ** 2 * (3 - 2 * np.clip((v - a) / (b - a), 0, 1))
rim = S(.55, .97, r); a = .20 + .62 * rim ** 1.6; base = np.array([.92, .34, .54]); dark = np.array([.62, .12, .32]); c = base[None, None] * (1 - rim[..., None] * .55) + dark[None, None] * rim[..., None] * .55
low = S(.2, .95, r) * S(-.1, -.8, y); c = c * (1 - .3 * low[..., None]); a = np.maximum(a, .55 * low)
def blot(cx, cy, w, h, ang, k, soft=.35):
    global a, c
    u, v = (x - cx) * np.cos(ang) + (y - cy) * np.sin(ang), -(x - cx) * np.sin(ang) + (y - cy) * np.cos(ang); m = 1 - S(1 - soft, 1, np.hypot(u / w, v / h)); m = m * k; c = c * (1 - m[..., None]) + np.array([1, .93, .95]) * m[..., None]; a = np.maximum(a, m * .95)
blot(-.40, .50, .30, .15, .75, .95); blot(-.64, .14, .07, .11, .2, .8); arc = (1 - S(.025, .05, abs(r - .84))) * S(-.2, .5, x * .7 - y * .7); c = c * (1 - .55 * arc[..., None]) + np.array([1, .75, .85]) * .55 * arc[..., None]; a = np.maximum(a, arc * .7)
a = a * (1 - S(.975, 1.0, r)); out = np.dstack([np.clip(c, 0, 1), a]).astype(np.float32); s = oiio.ImageSpec(N, N, 4, oiio.UINT8); s.attribute("oiio:UnassociatedAlpha", 1); b = oiio.ImageBuf(s); b.set_pixels(oiio.ROI(), out); b.write(sys.argv[sys.argv.index("--") + 1])
