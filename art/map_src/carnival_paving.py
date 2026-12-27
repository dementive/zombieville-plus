"""The floors of the Wheel: every slice has its own, so that you know where you are without looking up. One picture = 5 x 5 m.
  sh tools/bl.sh "$(pwd -W)/art/map_src/carnival_paving.py"       -> packs/carnival/art/map/pave_*.jpg, disc.jpg, and a sheet in art/previews/carnival_paving.png"""
import sys; from pathlib import Path
ROOT = Path(__file__).resolve().parents[2]; sys.path.insert(0, str(ROOT / "tools"))
import numpy as np, OpenImageIO as oiio
import groundart as G, pavingart as A
from groundart import N, layers, mix, smooth, noise, spots
OUT = ROOT / "mods/ZombievillePlus/packs/carnival/art/map"; X, Y = A.X, A.Y; TAU = np.pi * 2
def star(cx, cy, r, turn=0):
    """How far inside a five-pointed star every pixel lies: 1 inside, 0 outside, soft edge. Wraps around the picture."""
    dx = (X - cx + N / 2) % N - N / 2; dy = (Y - cy + N / 2) % N - N / 2; a = (np.arctan2(dx, dy) + turn) % (TAU / 5) - TAU / 10
    return smooth(r * .52 / np.maximum(np.cos(a) + .62 * np.abs(np.sin(a)) * 1.9, .2) * 1.35 - np.hypot(dx, dy), -3, 3)
def stars():                                                                # the big top: wine-red carpet with worn gold stars
    px = mix((.235, .075, .095), (.315, .105, .125), smooth(layers((4, 3), (14, 2), (50, 1)), .25, .75)); k = np.zeros((N, N))
    for j in range(4):
        for i in range(4): k = np.maximum(k, star((i + .25 + .5 * (j % 2)) * N / 4, (j + .5) * N / 4, N / 18, .2 * ((i + j) % 3)))
    k *= .35 + .65 * smooth(layers((7, 2), (24, 1)), .3, .6); return A.wear(px * (1 - .85 * k[..., None]) + np.array((.43, .29, .12)) * .85 * k[..., None], .2)
def swirl():                                                                # the funhouse: a chessboard that is not feeling well
    q = N / 6; x = X + 34 * np.sin(Y / N * TAU * 2); y = Y + 34 * np.sin(X / N * TAU * 2); c = np.sin(x / q * np.pi) * np.sin(y / q * np.pi)
    return A.wear(mix((.085, .06, .13), (.285, .175, .42), smooth(c, -.10, .10)), .24)
def plates():                                                               # the bumper cars: blue steel, bolted down
    i, v, u = A.stones(4, 4, 0, 4, 0, 31, .16); px = np.array((.05, .075, .09)) * (1 - i[..., None]) + np.array((.125, .275, .325)) * (v * (.95 + .08 * u) * i)[..., None]
    q = N / 4; bx = np.minimum(X % q, q - X % q) - q * .11; by = np.minimum(Y % q, q - Y % q) - q * .11; b = smooth(8 - np.hypot(bx, by), -2, 2)[..., None]
    t = smooth(np.abs(np.sin((X + Y) / N * TAU * 16) * np.sin((X - Y) / N * TAU * 16)), .80, .95)[..., None]; return A.wear(px * (1 + .16 * t) * (1 - b) + np.array((.23, .33, .36)) * b, .26)
def gingham():                                                              # the snacks: a table cloth the size of a football field
    q = N / 8; a = smooth(np.sin(X / q * np.pi), -.08, .08); b = smooth(np.sin(Y / q * np.pi), -.08, .08); k = (a + b) / 2
    return A.wear(mix((.50, .43, .30), (.42, .265, .065), k) * (1 - .05 * ((X // 6 + Y // 6) % 2))[..., None], .2)
def mud():                                                                  # the wagons: wet, dark, and you do not ask what the straw is for
    px = mix((.115, .12, .075), (.215, .205, .125), smooth(layers((3, 3), (9, 2), (26, 1)), .3, .7)); r = np.random.default_rng(8)
    for _ in range(420):
        x, y, a, n = r.random() * N, r.random() * N, r.random() * TAU, int(r.integers(18, 52)); t = np.arange(n); s = .75 + r.random() * .5
        for w in (0, 1): px[((y + np.sin(a) * t + w) % N).astype(int), ((x + np.cos(a) * t) % N).astype(int)] = np.array((.40, .325, .15)) * s
    return A.wear(px, .2)
def sawdust(): return mix((.40, .285, .155), (.51, .385, .225), smooth(layers((4, 3), (13, 2), (44, 1.4)), .2, .8)) - .05 * spots(60, 4, 8)[..., None] + .05 * spots(60, 4, 9)[..., None]
def trodden(): return A.wear(mix((.185, .125, .085), (.275, .195, .13), smooth(layers((4, 3), (11, 2), (30, 1)), .3, .7)), .12)
def railbed(): return A.gravel((.165, .155, .155))
def boards(): return A.planks((.30, .205, .13), (.075, .05, .04))
def edge_candy(): return A.wear(np.where(((X // (N / 2)) % 2 == 0)[..., None], np.array((.42, .075, .07)), np.array((.52, .47, .37))) * (1 - .55 * smooth(8 - np.minimum(X % (N / 2), N / 2 - X % (N / 2)), -3, 5))[..., None], .12)
def edge_wood(): return A.lay((.235, .155, .095), (.06, .04, .03), *A.stones(1, 2, 0, 5, 1, 27, .2), light=.05)
def disc(S=2048):
    """The merry-go-round from above, once and large: sixteen painted wedges of curved boards, a red rim with bulbs, a brass ring in the middle."""
    y, x = np.mgrid[0:S, 0:S].astype(float); y, x = (S / 2 - y) / (S / 2), (x - S / 2) / (S / 2); r = np.hypot(x, y); a = np.arctan2(x, y) % TAU; big = lambda q: np.kron(q, np.ones((S // N, S // N)))
    w = a / TAU * 16; near = np.minimum(w % 1, 1 - w % 1) / 16 * TAU * r; k = (w.astype(int) % 2)[..., None]; px = np.array((.085, .235, .30)) * (1 - k) + np.array((.49, .43, .32)) * k
    b = r / .062; board = b.astype(int); tone = 1 + (np.random.default_rng(3).random((40, 16)) - .5) * .30; px = px * tone[np.minimum(board, 39), w.astype(int) % 16][..., None]
    seam = smooth(np.minimum(b % 1, 1 - b % 1) * .062, .0008, .0040); px *= (.35 + .65 * seam)[..., None]; px *= (.45 + .55 * smooth(near, .001, .006))[..., None]
    grain = big(noise(5, 41)) * .5 + .5 * np.random.default_rng(6).random(4096)[np.minimum((r * 1400).astype(int), 4095)]; px *= (.90 + .18 * grain)[..., None]
    worn = smooth(big(layers((5, 2), (17, 2), (45, 1))), .52, .74)[..., None] * smooth(np.abs(r - .62), .45, .1)[..., None]; px = px * (1 - .45 * worn) + np.array((.27, .20, .135)) * .45 * worn
    rim = smooth(r, .925, .929)[..., None]; px = px * (1 - rim) + np.array((.315, .055, .055)) * (1 - .35 * smooth(np.abs(r - .962), .022, .036))[..., None] * rim
    for n in range(48): t = n / 48 * TAU; d = np.hypot(x - np.sin(t) * .962, y - np.cos(t) * .962); g = smooth(.013 - d, -.002, .002)[..., None]; px = px * (1 - g) + np.array((.60, .44, .17)) * g
    m = smooth(.365 - r, -.003, .003)[..., None]; px = px * (1 - m) + np.array((.36, .245, .075)) * (.8 + .3 * big(noise(12, 5)))[..., None] * m
    return px * (1 - .16 * smooth(r, .75, 1))[..., None]
def save(px, path):
    h, w = px.shape[:2]; b = oiio.ImageBuf(oiio.ImageSpec(w, h, 3, oiio.UINT8)); b.set_pixels(oiio.ROI(), np.clip(px, 0, 1).astype("float32")); b.specmod().attribute("CompressionQuality", 92); b.write(str(path))
sheet = []
for f in (stars, swirl, plates, gingham, mud, sawdust, trodden, railbed, boards, edge_candy, edge_wood): p = f(); save(p, OUT / f"pave_{f.__name__}.jpg"); sheet.append(p[::2, ::2])
d = disc(); save(d, OUT / "disc.jpg"); sheet.append(d[::2048 // (N // 2), ::2048 // (N // 2)])
save(np.vstack([np.hstack(sheet[i:i + 4]) for i in (0, 4, 8)]), ROOT / "art/previews/carnival_paving.png"); print("PAVING ok")
