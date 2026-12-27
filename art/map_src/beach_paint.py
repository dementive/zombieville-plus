"""Painted pictures for Dead Beach: sand, sea, foam, wet sand, footprints, sky.   sh tools/bl.sh art/map_src/beach_paint.py [name ...]
Output goes straight into packs/beach/art/map. Sheets that let the ground show through are white or black with an alpha channel."""
import sys, math
import numpy as np, OpenImageIO as oiio
from pathlib import Path
OUT = Path(__file__).resolve().parents[2] / "mods/ZombievillePlus/packs/beach/art/map"
sm = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
mix = lambda a, b, t: np.asarray(a, float) * (1 - t[..., None]) + np.asarray(b, float) * t[..., None]
def noise(h, w, fy, fx, seed, wrapy=True):
    """Soft noise, fy x fx blobs, seamless left-right (and up-down)."""
    g = np.random.default_rng(seed).random((fy + 1, fx)); g[-1] = g[0] if wrapy else g[-1]
    y, x = np.arange(h) / h * fy, np.arange(w) / w * fx; i, j = y.astype(int), x.astype(int); u, v = y - i, x - j; u, v = (t * t * (3 - 2 * t) for t in (u, v)); k = (j + 1) % fx
    a, b = g[i][:, j] * (1 - v) + g[i][:, k] * v, g[i + 1][:, j] * (1 - v) + g[i + 1][:, k] * v; return a * (1 - u)[:, None] + b * u[:, None]
def fbm(h, w, fy, fx, seed, n=3, wrapy=True): return sum(noise(h, w, fy * 2 ** k, fx * 2 ** k, seed + k, wrapy) * .5 ** k for k in range(n)) / sum(.5 ** k for k in range(n))
def cells(h, w, n, seed, stretch=1.0):
    """Distance to the nearest cell wall (0 on the wall): foam lace. Seamless both ways."""
    q = np.random.default_rng(seed); ny = max(2, round(n * h / w * stretch)); P = np.stack([(np.repeat(np.arange(ny), n) + q.random(n * ny)) / ny, (np.tile(np.arange(n), ny) + q.random(n * ny)) / n], 1)
    y, x = np.mgrid[0:h, 0:w]; y = y / h + .02 * (noise(h, w, 9, 9, seed + 1) - .5); x = x / w + .02 * (noise(h, w, 9, 9, seed + 2) - .5); d1 = np.full((h, w), 9.0); d2 = d1.copy()
    for py, px in P:
        dy, dx = np.abs(y - py), np.abs(x - px); dy, dx = np.minimum(dy, 1 - dy) * h / w, np.minimum(dx, 1 - dx); d = np.hypot(dy, dx); d2 = np.where(d < d1, d1, np.minimum(d2, d)); d1 = np.minimum(d1, d)
    return (d2 - d1) * n
CUT = dict(prints=.22, foam=.42, wet=.2, drag=.4, shadow=.35)
def save(name, rgb, a=None):
    if a is not None: a = (a > CUT.get(name, .5)) * 1.0; rgb = np.dstack([a] * 3)   # stencils: the game cuts them out hard, by the RED channel; colour and how solid come from S.paint
    OUT.mkdir(parents=True, exist_ok=True); px = np.clip(rgb if a is None else np.dstack([rgb, np.clip(a, 0, 1)]), 0, 1).astype("float32"); b = oiio.ImageBuf(oiio.ImageSpec(px.shape[1], px.shape[0], px.shape[2], oiio.UINT8)); b.set_pixels(oiio.ROI(), px); b.write(str(OUT / f"{name}.png")); print("PAINT", name, px.shape)
def flat(h, w, c): return np.broadcast_to(np.array(c, float), (h, w, 3)).copy()

def ground_beach():
    """5 x 5 units of dry sand: soft dunes, wind ripples, a few pebbles and dents."""
    N = 1024; big, small = fbm(N, N, 3, 3, 3), fbm(N, N, 24, 24, 9, 2); y, x = np.mgrid[0:N, 0:N] / N; rip = np.sin((y * 26 + 1.6 * noise(N, N, 5, 5, 4) + .6 * noise(N, N, 11, 11, 8)) * 2 * math.pi)
    k = .5 + .55 * (big - .5) + .20 * (small - .5) + .10 * rip * sm(.42, .66, noise(N, N, 4, 4, 21)); c = mix((.375, .295, .205), (.575, .475, .345), sm(.12, .88, k)); q = np.random.default_rng(6)
    for i in range(150):
        cy, cx, r = q.random() * N, q.random() * N, q.uniform(2, 6 if i % 6 else 10); X, Y = np.arange(int(cx - r - 3), int(cx + r + 4)), np.arange(int(cy - r - 3), int(cy + r + 4)); d = np.hypot(*(np.meshgrid(X - cx, (Y - cy) * 1.25))); m = sm(r, r * .6, d); I = np.ix_(Y % N, X % N); col = ((.30, .225, .16), (.62, .54, .43), (.42, .28, .22))[i % 3]; c[I] = c[I] * (1 - m[..., None] * .75) + np.array(col) * m[..., None] * .75
    save("ground_beach", c)
def damp(name, lo, hi, seed, rip):
    """Wet sand: like the dry one, darker, with the ripples the water leaves."""
    N = 1024; big, small = fbm(N, N, 3, 3, seed), fbm(N, N, 24, 24, seed + 6, 2); y, x = np.mgrid[0:N, 0:N] / N; w = np.sin((y * 15 + 1.3 * noise(N, N, 5, 5, seed + 1) + .5 * noise(N, N, 12, 12, seed + 5)) * 2 * math.pi)
    save(name, mix(lo, hi, sm(.10, .90, .5 + .6 * (big - .5) + .2 * (small - .5) + rip * w * sm(.30, .60, noise(N, N, 4, 4, seed + 18)))))
def ground_rim(): damp("ground_rim", (.205, .135, .090), (.335, .235, .155), 41, .10)
def ground_bar(): damp("ground_bar", (.315, .235, .155), (.465, .365, .255), 44, .20)
def ground_shallow():
    """20 x 20 units of sea bed just below the low water line: green light over sand."""
    N = 1024; w = fbm(N, N, 12, 12, 71, 3); lace = cells(N, N, 22, 73); c = mix((.075, .185, .175), (.185, .335, .275), sm(.2, .8, w)); save("ground_shallow", mix(c, (.30, .44, .36), .5 * sm(.12, .02, lace) * sm(.45, .7, fbm(N, N, 6, 6, 75))))
def lace():
    """10 x 10 units of light lines on calm water. Stencil."""
    N = 1024; a = sm(.062, .036, cells(N, N, 9, 81)) * (fbm(N, N, 5, 5, 82) > .52); save("lace", flat(N, N, (1, 1, 1)), a)
def froth():
    """5 x 5 units of foam: bubbles with holes. Stencil."""
    N = 1024; d = cells(N, N, 11, 91); save("froth", flat(N, N, (1, 1, 1)), np.where(fbm(N, N, 6, 6, 92) > .47, d < .55, d < .20) * 1.0)
def surf():
    """The white head of a rolling wave, seen from above: v = .5 the crest, behind it a torn veil. 16 units along u. Stencil."""
    H, W = 256, 2048; v = (np.arange(H) / H)[:, None] * np.ones((1, W)); d = v - .47 - .10 * (fbm(1, W, 1, 11, 23, 3) - .5); l = cells(H, W, 34, 24); a = np.where(d < 0, 0, np.where(d < .055, 1, (l < .16) * (d < .12 + .34 * fbm(1, W, 1, 15, 25, 3)))) * 1.0; save("surf", flat(H, W, (1, 1, 1)), a)
def sea():
    """20 x 20 units of deep water: broad brush strokes, dark hollows, strokes of evening light."""
    N = 1024; w = fbm(N, N, 14, 4, 31, 3); lace = cells(N, N, 11, 5, .9); y, x = np.mgrid[0:N, 0:N] / N; k = sm(.15, .85, w); c = mix((.045, .125, .165), (.105, .265, .285), k); c = mix(c, (.20, .345, .335), .55 * sm(.10, .02, lace) * sm(.35, .7, noise(N, N, 6, 5, 40))); g = fbm(N, N, 30, 7, 77, 2); c = mix(c, (.66, .36, .235), .62 * sm(.655, .74, g) * sm(.35, .75, noise(N, N, 5, 4, 91))); save("sea", c)
def shore():
    """The last 8 units before the sand: v = 0 at the edge of the water, 1 out at sea. Murky, sandy, then green. 16 units along u."""
    H, W = 512, 1024; v = (np.arange(H) / H)[:, None] * np.ones((1, W)); w = fbm(H, W, 9, 6, 51, 3, False); c = mix((.30, .305, .235), (.115, .285, .285), sm(.02, .55, v + .25 * (w - .5))); c = mix(c, (.075, .195, .225), sm(.45, 1, v + .2 * (w - .5))); lace = cells(H, W, 15, 8); c = mix(c, (.55, .53, .45), .75 * sm(.13, .03, lace) * sm(.85, .15, v) * sm(.28, .6, noise(H, W, 4, 8, 60))); g = fbm(H, W, 18, 12, 71, 2, False); c = mix(c, (.68, .40, .27), .45 * sm(.66, .74, g) * sm(.1, .4, v)); save("shore", c)
def foam():
    """The lip of the water as it runs up the sand: v = 0 the very edge, 1 = 3 units behind it. White, alpha. 16 units along u."""
    H, W = 384, 2048; v = (np.arange(H) / H)[:, None] * np.ones((1, W)); edge = .10 + .13 * fbm(1, W, 1, 9, 3, 3) + .03 * noise(1, W, 1, 60, 8); d = v - edge; lace = cells(H, W, 26, 14); a = sm(.0, .02, d) * (.95 * sm(.10, .03, d) + .80 * sm(.17, .05, lace + d * .22) * sm(.85, .12, d) + .10 * sm(.9, .05, d)); s = .80 + .20 * noise(H, W, 6, 40, 4); save("foam", flat(H, W, (1, 1, 1)) * s[..., None], a)
def crest():
    """The face of a rolling wave: v = 0 front foot, .5 the crest, 1 the back foot. 16 units along u."""
    H, W = 256, 2048; v = (np.arange(H) / H)[:, None] * np.ones((1, W)); w = fbm(H, W, 3, 14, 12, 3, False); c = mix((.13, .30, .295), (.075, .19, .22), sm(.45, 1, v)); c = mix(c, (.27, .42, .37), .8 * sm(.10, .42, v) * sm(.56, .46, v) * sm(.3, .7, w)); lace = cells(H, W, 40, 9); wob = .06 * (fbm(1, W, 1, 12, 5, 3) - .5); f = sm(.36, .44, v + wob) * sm(.60, .50, v + wob) + .85 * sm(.17, .04, lace) * sm(.18, .34, v) * sm(.85, .5, v); c = mix(c, (.60, .66, .68), np.clip(f, 0, 1)); save("crest", c)
def wet():
    """Dark damp sand: black with alpha. v = 0 dry side, 1 = the sea."""
    H, W = 256, 1024; v = (np.arange(H) / H)[:, None] * np.ones((1, W)); e = .16 + .20 * fbm(1, W, 1, 7, 6, 3); a = .42 * sm(e, e + .10, v) + .10 * sm(e - .03, e, v) * sm(e + .05, e, v); save("wet", flat(H, W, (.10, .055, .05)), a)
def prints():
    """A trail of footprints (somebody running, then somebody shuffling after). Black, alpha. 2 x 6 units."""
    H, W = 1024, 341; a = np.zeros((H, W)); y, x = np.mgrid[0:H, 0:W]; q = np.random.default_rng(3)
    def foot(cx, cy, s, t, k): X, Y = x - cx, y - cy; u, v = X * math.cos(t) + Y * math.sin(t), -X * math.sin(t) + Y * math.cos(t); return k * np.maximum(sm(1.0, .55, np.hypot(u / (13 * s), (v + 7 * s) / (15 * s))), sm(1.0, .55, np.hypot(u / (10 * s), (v - 12 * s) / (11 * s))))
    for i in range(9): a = np.maximum(a, foot(110 + (26 if i % 2 else -26) + q.uniform(-4, 4) + 24 * math.sin(i * .5), 60 + i * 112, 1.0, q.uniform(-.12, .12) + (.15 if i % 2 else -.15), .40))
    for i in range(12): cy = 40 + i * 84; a = np.maximum(a, foot(232 + (24 if i % 2 else -24) + 18 * math.sin(i * .4 + 1), cy, 1.1, q.uniform(-.2, .2), .34)); a = np.maximum(a, .20 * sm(9, 4, np.abs(x - 232 - (24 if i % 2 else -24) - 18 * math.sin(i * .4 + 1))) * sm(60, 30, np.abs(y - cy - 40)))
    save("prints", flat(H, W, (.13, .07, .05)), a)
def drag():
    """The track of somebody who was dragged away, with what leaked out. 2 x 6 units."""
    H, W = 1024, 341; y, x = np.mgrid[0:H, 0:W]; c = 170 + 40 * np.sin(y / H * 5) + 6 * np.sin(y / 23); a = .34 * sm(46, 26, np.abs(x - c)) * (.7 + .3 * noise(H, W, 40, 6, 5)); b = .75 * sm(30, 6, np.abs(x - c - 6 * np.sin(y / 60))) * sm(.45, .62, noise(H, W, 22, 7, 9)); rgb = mix((.13, .07, .05), (.25, .02, .02), sm(.1, .5, b)); f = sm(0, .06, y / H) * sm(1, .9, y / H); save("drag", rgb, np.maximum(a, b) * f)
def puddle():
    N = 512; y, x = np.mgrid[0:N, 0:N] / N * 2 - 1; r = np.hypot(x, y) + .34 * (fbm(N, N, 4, 4, 14) - .5); c = mix((.105, .235, .25), (.55, .33, .24), .6 * sm(.62, .72, fbm(N, N, 14, 4, 5))); c = mix(c, (.66, .58, .48), sm(.60, .66, r) * sm(.76, .70, r)); save("puddle", c, .92 * sm(.78, .70, r))
def gullshade():
    """The shadow of a gull, beak towards the top of the picture: the bird itself flies above the camera."""
    N = 128; y, x = np.mgrid[0:N, 0:N] / N * 2 - 1; v = np.abs(x); c = -.12 + .75 * (v - .38) ** 2
    a = (np.abs(y - c) < .15 * np.clip(1 - v, 0, 1) ** .7 + .012) & (v < .96) | ((x / .11) ** 2 + ((y - .02) / .36) ** 2 < 1) | ((np.abs(y - .42) < .10) & (v < .02 + .5 * np.clip(y - .30, 0, 1)))
    save("gullshade", flat(N, N, (0, 0, 0)), a * 1.0)
def shadow():
    """A soft dark spot to ground things that stand in the water or hang in the air."""
    N = 128; y, x = np.mgrid[0:N, 0:N] / N * 2 - 1; save("shadow", flat(N, N, (0, 0, 0)), sm(1, .15, np.hypot(x, y)))
def ringfoam():
    """Foam around a leg or a hull: a broken ring."""
    N = 512; y, x = np.mgrid[0:N, 0:N] / N * 2 - 1; r = np.hypot(x, y) + .10 * (fbm(N, N, 9, 9, 24) - .5); lace = cells(N, N, 13, 6); a = sm(.60, .66, r) * sm(.76, .70, r) * .95 + .7 * sm(.18, .05, lace) * sm(.50, .7, r) * sm(1, .75, r); save("ringfoam", flat(N, N, (1, 1, 1)), a)
def sky():
    """All the way round, 4096 x 512: the sun going down over the sea in the middle, night coming up over the town at both ends."""
    H, W = 512, 4096; v = 1 - (np.arange(H) / H)[:, None] * np.ones((1, W)); u = np.abs((np.arange(W) + .5) / W * 2 - 1)[None] * np.ones((H, 1)); near = sm(.75, 0, u)
    low, mid, top = mix((.36, .15, .24), (1.0, .46, .16), near), mix((.23, .115, .24), (.80, .28, .23), near), mix((.085, .06, .16), (.33, .15, .29), near); c = mix(low, mid, sm(.02, .38, v)); c = c * (1 - sm(.32, .95, v))[..., None] + top * sm(.32, .95, v)[..., None]
    cl = fbm(H, W, 7, 14, 5, 4, False); cl = sm(.50, .66, cl + .10 * np.sin(v * 40)) * sm(.05, .2, v) * sm(1, .6, v); under = mix((.50, .20, .27), (1.0, .56, .28), near); c = c * (1 - .75 * cl[..., None]) + under * (.75 * cl)[..., None]; x = (np.arange(W)[None] - W / 2) / H; sun = np.hypot(x, (v - .10) * 1.0); c = mix(c, (1.0, .62, .28), .8 * sm(.55, .0, sun)); c = mix(c, (1.0, .86, .55), sm(.115, .100, sun)); save("sky", c)
def white(): save("white", flat(8, 8, (1, 1, 1)))
def unlit(): save("unlit", flat(8, 8, (.02, .015, .02)))      # under everything that glows, or the sun washes the neon out
# ---- the ground of the plan (zcore.layout surfaces; 1 picture = 5 x 5 units). Brighter than they look: the evening sun is low and orange.
def paving():
    sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "tools")); import pavingart; return pavingart
def pave(name, px): save("pave_" + name, np.clip(px, 0, 1))
def boards():
    """The plank walk down to the pier: broad boards, sun-bleached, one or two replaced."""
    P = paving(); pave("boards", P.planks((.66, .54, .46), (.17, .13, .12)))
def slats():
    """Duckboards of the narrow side paths and under the sunbeds: thin slats with sand between them."""
    P = paving(); n = P.N; i, v, u = P.stones(17, 1, 0, 5, .6, 41, .30); edge = np.abs(P.X / n - .5); px = P.lay((.76, .65, .55), (.40, .29, .23), i, v * (.93 + .10 * P.noise(5, 4)), u, .10); pave("slats", px)
def strand():
    """The concrete path along the tide line."""
    P = paving(); pave("strand", P.concrete((.80, .76, .75), (.44, .40, .40)))
def patio():
    """Beach club: big tiles, cream and faded teal."""
    P = paving(); i, v, u = P.stones(6, 6, 0, 3, 0, 19, .10); n = P.N; k = ((P.X // (n / 6) + P.Y // (n / 6)) % 2)[..., None]; pave("patio", P.wear((np.array((.88, .84, .84)) * k + np.array((.34, .56, .62)) * (1 - k)) * v[..., None] * (.62 + .38 * i[..., None])))
def raked():
    """Combed sand: pale, straight lines from the tractor. Court and sunbeds."""
    P = paving(); n = P.N; r = .5 + .5 * np.sin(P.X / n * 2 * math.pi * 20 + .8 * (P.noise(4, 7) - .5)); pave("raked", P.wear(mix((.88, .76, .63), (1.0, .89, .76), r), .10))
def shellgravel():
    """Crushed shells around the old shark."""
    P = paving(); px = P.gravel((.72, .66, .70)); px = px + .16 * P.spots(160, 4, 31)[..., None] - .10 * P.spots(120, 3, 32)[..., None]; pave("shells", px)
def garden():
    """The planted strip below the boardwalk: tough grey-green carpet, sand showing through."""
    P = paving(); k = sm(.36, .62, P.layers((6, 3), (22, 2), (70, 1))); px = mix((.70, .60, .46), (.30, .44, .30), k); pave("garden", px * (.86 + .28 * P.noise(80, 71))[..., None])
def moat():
    """Dark wet sand around the castle, dug by hand."""
    P = paving(); pave("moat", mix((.36, .27, .24), (.52, .40, .34), sm(.25, .75, P.layers((5, 3), (18, 2), (50, 1)))))
def plaza():
    """Where the plank walk meets the strand: small warm bricks."""
    P = paving(); pave("plaza", P.brick((.78, .50, .44), (.36, .26, .26)))
def sleeper():
    """Old timber around the zones (kerb)."""
    P = paving(); pave("sleeper", P.kerb((.60, .46, .36), (.20, .14, .12)))
def curb(): P = paving(); pave("curb", P.kerb((.84, .86, .92), (.42, .42, .46)))
# lines on the ground: stencils, up on the picture = up on the map
def court():
    """9 x 16 units: the lines of the volleyball court, half trodden away."""
    H, W = 2048, 1152; y, x = np.mgrid[0:H, 0:W]; d = np.minimum(np.minimum(x, W - 1 - x), np.minimum(y, H - 1 - y)); a = (np.abs(d - 14) < 9) | (np.abs(np.abs(y - H / 2) - 340) < 9) & (d > 14); a = a * (fbm(H, W, 40, 24, 61) > .30); save("court", flat(H, W, (1, 1, 1)), a * 1.0)
def dashes():
    """6 x 1 units of the middle line on the strand."""
    H, W = 96, 768; y, x = np.mgrid[0:H, 0:W]; a = (np.abs(y - H / 2) < 13) & (np.abs(x % 384 - 192) < 104); save("dashes", flat(H, W, (1, 1, 1)), a * (fbm(H, W, 6, 40, 62) > .27))
def compass():
    """A big star in the bricks: this way to the bar."""
    N = 1024; y, x = np.mgrid[0:N, 0:N] / N * 2 - 1; r, t = np.hypot(x, y), np.arctan2(y, x)
    def star(k, off, R, inner): q = np.abs(((t + off) / (2 * math.pi / k)) % 1 - .5) * 2; return r < inner + (R - inner) * np.clip(1 - (1 - q) * 1.9, 0, 1) ** 1.35 * 1.0
    a = star(4, 0, .74, .13) | star(4, math.pi / 4, .50, .13); a = (a & (r > .055)) | (np.abs(r - .86) < .022) | (np.abs(r - .80) < .008); save("compass", flat(N, N, (1, 1, 1)), a * (fbm(N, N, 40, 40, 63) > .26))
PLAN = [garden, moat, boards, slats, strand, patio, raked, shellgravel, plaza, sleeper, curb, court, dashes, compass]
ALL = [ground_beach, ground_rim, ground_bar, ground_shallow, lace, froth, surf, sea, shore, foam, crest, wet, prints, drag, puddle, shadow, gullshade, ringfoam, sky, white, unlit] + PLAN
if __name__ == "__main__":
    want = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for f in ALL:
        if not want or f.__name__ in want: f()
