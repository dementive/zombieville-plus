# Flat pictures for Grandma's Atomic Pause Button: the pause sign that hangs over every frozen head, and the clock face on the floor.
#   sh tools/bl.sh art/model_src/dex_pause_art.py
# (bl.sh runs it inside Blender, which brings numpy and OpenImageIO.) Pictures go to art/models/; copy them to the pack's art/models.
import numpy as np, OpenImageIO as oiio
from pathlib import Path
OUT = Path(__file__).resolve().parent.parent / "models"
N = 512
y, x = np.mgrid[0:N, 0:N]; x = (x + .5) / N * 2 - 1; y = 1 - (y + .5) / N * 2; r = np.hypot(x, y); a = np.arctan2(y, x)
S = lambda lo, hi, v: np.clip((v - lo) / (hi - lo), 0, 1) ** 2 * (3 - 2 * np.clip((v - lo) / (hi - lo), 0, 1))


def save(name, rgb, alpha):
    out = np.dstack([np.clip(rgb, 0, 1), np.clip(alpha, 0, 1)]).astype(np.float32)
    spec = oiio.ImageSpec(N, N, 4, oiio.UINT8); spec.attribute("oiio:UnassociatedAlpha", 1)
    b = oiio.ImageBuf(spec); b.set_pixels(oiio.ROI(), out); b.write(str(OUT / name)); print("PICTURE", name)


# the sign: a dark disc with a white rim and two fat bars
rgb = np.zeros((N, N, 3)) + np.array([.16, .05, .30])
al = 1 - S(.90, .93, r)
rim = S(.76, .79, r) * (1 - S(.90, .93, r))
rgb = rgb * (1 - rim[..., None]) + np.array([.75, .95, 1.0]) * rim[..., None]
bar = lambda cx: (1 - S(.125, .145, np.abs(x - cx))) * (1 - S(.44, .46, np.abs(y)))
bars = np.maximum(bar(-.22), bar(.22))
rgb = rgb * (1 - bars[..., None]) + np.array([1, 1, 1]) * bars[..., None]
save("dex_pause_sign.png", rgb, al)

# the clock face: two rings, twelve ticks, a faint wash inside
al = (1 - S(.012, .018, np.abs(r - .975))) * .95 + (1 - S(.006, .010, np.abs(r - .915))) * .8
for k in range(60):
    big = k % 5 == 0
    ang = k * np.pi / 30
    u = x * np.cos(ang) + y * np.sin(ang); v = -x * np.sin(ang) + y * np.cos(ang)
    al = np.maximum(al, (1 - S(.012 if big else .004, .017 if big else .007, np.abs(v))) * S(.80 if big else .87, .81 if big else .875, u) * (1 - S(.905, .91, u)) * (.95 if big else .6))
al = np.maximum(al, (1 - S(.90, .93, r)) * (.05 + .10 * S(.45, .92, r)))
save("dex_pause_dial.png", np.ones((N, N, 3)), al)
