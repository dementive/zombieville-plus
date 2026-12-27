"""Seamless paving for zcore.layout surfaces, painted like the game's own sidewalk: soft light, worn, muted. One picture = 5 x 5 m.
  sh tools/bl.sh pavingart            makes art/map/pave_*.png and copies them into the mod     (add a recipe below for a new one)
Kinds: cobble, slabs, brick, planks, gravel, asphalt, concrete, packed_snow, checker, kerb. Recolour one: slabs(tone=(r,g,b))."""
import sys; from pathlib import Path; sys.path.insert(0, str(Path(__file__).resolve().parent))
import shutil, numpy as np, OpenImageIO as oiio
import groundart as G
from groundart import N, layers, mix, smooth, noise, spots
OUT = Path(__file__).resolve().parent.parent / "art/map"; MOD = OUT.parent.parent / "mods/ZombievillePlus/art/map"
Y, X = np.mgrid[0:N, 0:N].astype(float)
def tones(k, seed, amount): return 1 + (np.random.default_rng(seed).random(k) - .5) * amount
def stones(rows, cols, shift=.5, gap=5, wonk=0, seed=1, amount=.25):
    """Blocks in rows: returns (inside 0..1 with soft edges, tone per block, height towards the lit upper edge)."""
    y = Y + wonk * (noise(6, seed) - .5) * 2; x = X + wonk * (noise(6, seed + 1) - .5) * 2
    h, w = N / rows, N / cols; r = np.floor(y / h).astype(int); x = x + (r % 2) * shift * w; c = np.floor(x / w).astype(int)
    fy, fx = y / h % 1 * h, x / w % 1 * w; edge = np.minimum(np.minimum(fy, h - fy), np.minimum(fx, w - fx))
    return smooth(edge, gap * .4, gap * 1.6), tones((rows, cols), seed + 2, amount)[r % rows, c % cols], 1 - fy / h
def cells(k, seed=3, jitter=.42):
    q = np.random.default_rng(seed); px = (np.arange(k)[None] + .5 + (np.arange(k)[:, None] % 2) * .5 + (q.random((k, k)) - .5) * jitter) / k * N; py = (np.arange(k)[:, None] + .5 + (q.random((k, k)) - .5) * jitter) / k * N
    d1 = np.full((N, N), 1e9); d2 = d1.copy(); idx = np.zeros((N, N), int); up = np.zeros((N, N))
    for i, (cx, cy) in enumerate(zip(px.ravel(), py.ravel())):
        dx = (X - cx + N / 2) % N - N / 2; dy = (Y - cy + N / 2) % N - N / 2; d = np.hypot(dx, dy); near = d < d1
        d2 = np.where(near, d1, np.minimum(d2, d)); idx = np.where(near, i, idx); up = np.where(near, -dy / (N / k), up); d1 = np.where(near, d, d1)
    return smooth(d2 - d1, 3, 11), tones(k * k, seed + 1, .34)[idx], up + .5
def wear(px, k=.16): return px * (1 - k / 2 + k * layers((3, 3), (8, 2), (24, 1)))[..., None]
def lay(tone, dark, inside, vary, up, light=.16): return wear(mix(dark, (1, 1, 1), inside) * np.where(inside[..., None] > .5, 1, 1) * 0 + np.array(dark) * (1 - inside[..., None]) + np.array(tone) * (vary * (1 - light / 2 + light * up))[..., None] * inside[..., None])
def cobble(tone=(.35, .34, .37), dark=(.13, .125, .14)): return lay(tone, dark, *cells(9))
def slabs(tone=(.47, .46, .45), dark=(.24, .235, .235)): return lay(tone, dark, *stones(5, 5, 0, 4, 1, 5, .14), light=.08)
def brick(tone=(.40, .215, .165), dark=(.20, .15, .13)): return lay(tone, dark, *stones(16, 8, .5, 3, 1.5, 7, .34), light=.12)
def planks(tone=(.36, .245, .155), dark=(.09, .06, .045)):
    i, v, u = stones(9, 2, .37, 3, 0, 9, .34); grain = noise(4, 11) * .5 + .5 * np.repeat(np.random.default_rng(4).random(N)[:, None], N, 1); return lay(tone, dark, i, v * (.88 + .2 * grain), u, .14)
def gravel(tone=(.40, .36, .31)): return wear(mix(np.array(tone) * .86, np.array(tone) * 1.08, smooth(layers((5, 2), (16, 2), (60, 2)), .25, .75)), .1) + .06 * spots(90, 4, 12)[..., None] - .05 * spots(90, 4, 13)[..., None]
def asphalt(tone=(.155, .155, .165)): return wear(mix(np.array(tone) * .9, np.array(tone) * 1.1, layers((6, 2), (30, 1), (90, 1))), .14)
def concrete(tone=(.41, .405, .39), dark=(.22, .215, .21)): return lay(tone, dark, *stones(2, 2, 0, 4, 0, 15, .08), light=.05)
def packed_snow(tone=(.60, .67, .78)): return wear(mix(np.array(tone) * .93, np.array(tone) * 1.05, smooth(layers((4, 2), (14, 2), (40, 1)), .2, .8)), .06) - .04 * spots(60, 7, 17)[..., None]
def checker(a=(.50, .47, .42), b=(.17, .16, .17)):
    i, v, u = stones(8, 8, 0, 2, 0, 19, .1); k = ((X // (N / 8) + Y // (N / 8)) % 2)[..., None]; return wear((np.array(a) * k + np.array(b) * (1 - k)) * v[..., None] * (.6 + .4 * i[..., None]))
def kerb(tone=(.50, .49, .47), dark=(.25, .245, .24)): return lay(tone, dark, *stones(1, 4, 0, 5, 0, 21, .12), light=.0)
def save(px, name, folder=OUT):
    b = oiio.ImageBuf(oiio.ImageSpec(N, N, 3, oiio.UINT8)); b.set_pixels(oiio.ROI(), np.clip(px, 0, 1).astype("float32")); b.write(str(Path(folder) / f"{name}.png"))
if __name__ == "__main__":
    sheet = []
    for f in (cobble, slabs, brick, planks, gravel, asphalt, concrete, packed_snow, checker, kerb):
        px = f(); save(px, f"pave_{f.__name__}"); shutil.copy(OUT / f"pave_{f.__name__}.png", MOD); sheet.append(px[::2, ::2])
    s = np.vstack([np.hstack(sheet[:5]), np.hstack(sheet[5:])]); b = oiio.ImageBuf(oiio.ImageSpec(s.shape[1], s.shape[0], 3, oiio.UINT8)); b.set_pixels(oiio.ROI(), np.clip(s, 0, 1).astype("float32")); b.write(str(OUT.parent / "previews/paving.png")); print("PAVING", OUT.parent / "previews/paving.png")
