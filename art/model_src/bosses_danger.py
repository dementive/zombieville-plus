"""Pictures for zcore.danger (warnings on the ground). White, the game tints them.
  sh tools/bl.sh art/model_src/bosses_danger.py     -> mods/ZombievillePlus/art/danger/*.png"""
import sys
from pathlib import Path
import numpy as np
ROOT = Path(__file__).resolve().parent.parent.parent if "__file__" in globals() else Path.cwd()
sys.path.insert(0, str(ROOT / "tools"))
import fxart as F
from fxart import sm, save
OUT = ROOT / "mods/ZombievillePlus/art/danger"; OUT.mkdir(parents=True, exist_ok=True)
def put(name, a, v=None): # M_BasicParticle: red channel = opacity AND brightness; the alpha channel must be 1 (a PNG with alpha gets its colours divided by it)
    a = np.clip(a, 0, 1) if v is None else np.clip(a, 0, 1) * np.clip(v, 0, 1); save(OUT / f"{name}.png", np.dstack([a, a, a, np.ones_like(a)]))
S = 512; Y, X = np.mgrid[0:S, 0:S]; X = (X + .5) / S * 2 - 1; Y = 1 - (Y + .5) / S * 2; R, A = np.hypot(X, Y), np.arctan2(Y, X)
band = lambda x, c, w, soft=.012: sm(w + soft, w - soft, np.abs(x - c))
# disc: a chunky painted rim with gaps like warning tape, a thin inner ring and a see-through middle
dash = sm(-.75, -.55, np.cos(A * 12))
put("disc", np.maximum.reduce([band(R, .925, .050) * (.55 + .45 * dash), band(R, .81, .012) * .55, sm(.97, .95, R) * (.30 + .22 * R ** 2)]))
put("fill", sm(.97, .94, R) * (.55 + .30 * R ** 3))
put("wave", band(R, .93, .035, .03) + sm(.55, .93, R) * sm(.95, .92, R) * .45)
# wedge: U = distance from the middle (0..1), V = across the opening
U, V = (X + 1) / 2, (Y + 1) / 2
edge = np.minimum(V, 1 - V) * np.maximum(U, .05)
put("wedge", np.maximum.reduce([band(U, .95, .035), sm(.022, .012, edge), (.32 + .22 * U ** 2) * sm(1, .985, U)]))
put("wedgefill", sm(.985, .975, U) * (.55 + .30 * U ** 3))
# lane: repeats along V; arrows point to +V. U across.
arrow = np.mod(V * 1.0 - np.abs(U - .5) * .9 + .5, 1.0)
put("lane", np.maximum.reduce([sm(.045, .030, np.minimum(U, 1 - U)), sm(.30, .27, np.abs(arrow - .5) * 1.7) * sm(.40, .36, np.abs(U - .5)) * .55, np.full_like(U, .34)]))
put("lanefill", np.full((64, 64), .62))
# puddle: a lumpy blot with a pale shine near the edge
rr = .72 + .10 * np.sin(A * 5 + 1) + .06 * np.sin(A * 9) + .05 * np.sin(A * 3 + 2)
put("puddle", sm(rr + .02, rr - .02, R) * .92, .62 + .30 * band(R, rr * .80, .05, .05) + .10 * Y)
print("DANGER pictures in", OUT)
