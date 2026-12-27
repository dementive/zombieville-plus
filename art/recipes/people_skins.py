"""Everybody's clothes, skin and hair for the pack `people`, painted onto the game's own zombie textures in 3D (tools/peoplekit.py).
  sh tools/bl.sh art/recipes/people_skins.py [Basic_chef ...]      writes packs/people/art/<kind>_<name>.png (512) and art/previews/people/skins_<kind>.png
The painted folds, seams and torn edges of the original stay; colours come in blocks with their own details on top."""
import sys, math
from pathlib import Path
import numpy as np
ROOT = Path(__file__).resolve().parents[2] if "__file__" in globals() else Path.cwd(); sys.path.insert(0, str(ROOT / "tools"))
from peoplekit import *
from artkit import rgb2hsv, hsv2rgb, noise3, smooth, lerp, tones
OUT = ROOT / "mods/ZombievillePlus/packs/people/art"

# 7-row letters and digits for shirts
FONT = {"Q": "0110 1001 1001 1001 1001 1011 0111", "0": "0110 1001 1001 1001 1001 1001 0110", "1": "010 110 010 010 010 010 111", "2": "0110 1001 0001 0010 0100 1000 1111", "3": "1110 0001 0001 0110 0001 0001 1110", "4": "1001 1001 1001 1111 0001 0001 0001", "5": "1111 1000 1110 0001 0001 1001 0110",
        "7": "1111 0001 0010 0010 0100 0100 0100", "8": "0110 1001 1001 0110 1001 1001 0110", "9": "0110 1001 1001 0111 0001 0001 0110", "Z": "11111 00001 00010 00100 01000 10000 11111", "M": "10001 11011 10101 10101 10001 10001 10001", "O": "0110 1001 1001 1001 1001 1001 0110",
        "I": "111 010 010 010 010 010 111", "B": "1110 1001 1001 1110 1001 1001 1110", "S": "0111 1000 1000 0110 0001 0001 1110", "T": "11111 00100 00100 00100 00100 00100 00100", "F": "1111 1000 1000 1110 1000 1000 1000", "A": "0110 1001 1001 1111 1001 1001 1001", "U": "1001 1001 1001 1001 1001 1001 0110",
        "D": "1110 1001 1001 1001 1001 1001 1110", "E": "1111 1000 1000 1110 1000 1000 1111", "H": "1001 1001 1001 1111 1001 1001 1001", "P": "1110 1001 1001 1110 1000 1000 1000", "R": "1110 1001 1001 1110 1010 1001 1001", "L": "1000 1000 1000 1000 1000 1000 1111", "C": "0111 1000 1000 1000 1000 1000 0111",
        "N": "10001 11001 10101 10101 10011 10001 10001", "Y": "10001 10001 01010 00100 00100 00100 00100", "K": "1001 1010 1100 1100 1010 1001 1001", "G": "0111 1000 1000 1011 1001 1001 0111", " ": "00 00 00 00 00 00 00"}


class Canvas:
    base = {}
    def __init__(s, kind):
        s.kind = kind
        if kind not in Canvas.base:
            z = Zed(kind); o = load(ROOT / f"art/original/{TEX[kind]}.png", True); P, N, k = z.map(1024); m = (o[..., :3].max(-1) > .02) | (o[..., 3] < .5); m &= k; i = np.nonzero(m)
            sleeve = z.pull("L_Shoulder", "R_Shoulder", "L_Elbow", "R_Elbow", "L_Wrist", "R_Wrist")[i]; head = z.pull("Head", "Jaw", "Head_Base", "Top")[i]; leg = z.pull("L_Hip", "R_Hip", "L_Knee", "R_Knee")[i]
            Canvas.base[kind] = dict(z=z, m=m, i=i, o=o[..., :3][i], a=o[..., 3], p=P[i], n=N[i], sleeve=sleeve, head=head, leg=leg, wrist=z.pull("L_Wrist", "R_Wrist")[i], top_=z.pull("Top")[i], lum=s.even(o[..., :3].mean(-1), m)[i])
        s.__dict__.update(Canvas.base[kind]); s.c = s.o.copy(); s.regions(); s.k = None
    @staticmethod
    def even(L, m, r=5):
        """Brightness without the finest scratches and checks, never mixed across islands."""
        return soften(np.where(m, L, 0)[..., None], m, r)[..., 0]
    def regions(s):
        h, sat, v = rgb2hsv(s.o); x, y, z = s.p.T; s.eye = s.a[s.i] < .5
        if s.kind == "Basic":
            blue = (h > .5) & (h < .68) & (sat > .3); s.pants = blue & (z < .45) | (s.leg > .5) & (z > .10) & ~s.eye & (h > .45) & (h < .7); s.spike = (h > .135) & (h < .19) & (sat > .68) & (v < .36) & (z > .7)
            s.shoe = (z < .13) & ~s.pants; green = (h > .19) & (h < .42) & (sat > .22); s.skin = (green | (s.head > .6) & (z > .95) & (h > .1) & (h < .45) & ~s.eye) & ~s.spike & ~s.shoe; mouth = (z > .66) & (x > .08); s.jacket = ~green & ~s.eye & ~s.shoe & ~s.pants & (h > .06) & (h < .17) & (sat > .36) & (s.head < .6) & ~s.spike & ~mouth
            s.tee = ~green & ~s.eye & ~s.shoe & ~s.pants & ~s.jacket & (s.head < .5) & (z < .72) & ~mouth; s.collar = s.jacket & (s.sleeve < .3) & (z > np.where(x > 0, .60, .665))
        none = np.zeros(len(x), bool); s.hat = s.band = s.tuft = s.cane = s.tie = none
        if s.kind == "Fast":
            blue = (h > .47) & (h < .68) & (sat > .22); pale = (sat < .40) & (v > .25) & (h > .08) & (h < .32); s.spike = (s.head > .6) & (z > .7) & (v < .42) & (sat > .2) & (h > .10) & (h < .24) & (z > .82) & (x < .28)
            s.shoe = (z < .14) & (h < .12) & (sat > .3) | (z < .05); s.pants = ((z < .36) & blue | (z < .17)) & (s.sleeve < .3) & ~s.shoe; trunk = (s.head < .5) & (s.sleeve < .5) & ~s.shoe & ~s.pants & (z > .17); mouth = (z > .66) & (x > .08); sl = blue & ~s.pants & ((s.sleeve > .25) | (np.abs(y) > .17) & (z > .40)) & (s.head < .5)
            s.skin = (pale & ((s.head > .5) | (s.sleeve > .5) | mouth) | (s.head > .6) & (z > .90) & (x < .24)) & ~s.spike & ~s.eye & ~sl; s.jacket = (trunk & ~s.skin & ~mouth | sl) & ~s.eye; s.tee = none; stripe = s.jacket & pale & (s.sleeve < .5) & (z < .58) & (z > .38); s.lum = s.lum.copy(); s.lum[stripe] *= np.median(s.lum[s.jacket & ~stripe & (s.sleeve < .4)]) / np.median(s.lum[stripe]); s.lum[s.jacket & (s.sleeve > .45)] *= 1.0
            s.collar = s.jacket & (s.sleeve < .3) & (z > np.where(x > 0, .60, .665)); s.az0 = 0
        if s.kind == "Slow":
            blue = (h > .50) & (h < .68) & (sat > .15); red = (h < .055) | (h > .85); s.skin = (h > .24) & (h < .50) & ~s.eye & ((s.head > .3) | (s.sleeve > .3)); s.shoe = (z < .16) & (h < .085) & (sat > .4) | (z < .04); mouth = (s.head > .4)
            s.spike = mouth & (z > 1.15) & (v < .40) & (h > .10) & (h < .22) & (sat > .3); s.skin |= mouth & (z > 1.2) & (h > .10) & (h < .5) & ~s.spike & ~s.eye & (x < .5); s.skin |= (s.wrist > .75) & (h < .5); s.skin &= ~s.spike
            front = (s.head < .4) & (s.sleeve < .35) & (x > .1) & (np.abs(y) < .24) & (z > .30); s.tie = front & (h < .07) & (sat > .6) & (np.abs(y) < .21) & (v > .28); s.tee = front & ~s.tie & (sat < .42) & (h < .30) & (v > .25); s.pants = (z < .42) & (h > .07) & (h < .22) & ~s.tee & ~s.shoe & ~s.tie & (sat < .60) & (s.sleeve < .3)
            s.jacket = ~s.skin & ~s.shoe & ~s.pants & ~s.tee & ~s.tie & ~s.eye & (s.head < .4) & (z > .14); s.collar = s.jacket & (s.sleeve < .3) & (z > np.where(x > 0, .98, 1.10))
        if s.kind == "Boomer":
            lil = (h > .56) & (h < .75); dark = (v < .36) & (z < .36); s.shoe = (z < .13) & (h < .12) & (sat > .25) | (z < .04); s.pants = (z < .36) & (h > .50) & (h < .66) & (sat > .3) & ~s.shoe & (s.sleeve < .3) & ((v < .42) | (sat > .55))
            s.skin = ((s.sleeve > .5) | (s.head > .5) & (sat < .6) & ~((h > .08) & (h < .2) & (sat > .5)) | lil) & ~s.pants & ~s.shoe & ~s.eye & ((h > .5) | (sat < .35)); s.jacket = ~s.skin & ~s.pants & ~s.shoe & ~s.eye & (s.head < .5) & (s.sleeve < .55) & (z > .15); s.spike = none; s.tee = none; s.hat = (s.top_ > .5) & (z > 1.665); s.band = s.hat & (h < .12) & (sat > .5); s.skin &= ~s.hat; s.jacket &= ~s.hat; s.collar = none
        if s.kind == "Spitter":
            s.hat = (s.top_ > .5) & (z > 1.05) | (z > 1.30); low_ = (z < .30) & (s.sleeve < .3) & (x < .4); s.band = s.hat & (h > .55) & (h < .75) & (sat > .3); s.cane = (s.wrist > .4) & ((h < .085) | (h > .9)) & (sat > .3) | (z < .50) & (x > .42); s.tuft = (s.head > .5) & ~s.hat & (h < .075) & (v < .36) & (np.abs(y) > .16) & (z > .84) & (x < .22)
            s.shoe = (z < .13) & (h < .10) & ~s.cane; s.pants = ((z < .34) & (h > .13) & (h < .45) | (z < .17)) & ~s.shoe & ~s.cane & (s.sleeve < .3); s.skin = (h > .13) & (h < .42) & (sat > .25) & ((s.head > .5) | (s.sleeve > .5)) & ~s.hat & ~s.eye & ~s.cane & ~s.tuft; mouth = (z > .66) & (x > .08)
            s.jacket = ~s.skin & ~s.hat & ~s.eye & ~s.cane & ~s.shoe & ~s.pants & ~s.tuft & (h > .055) & (h < .14) & (sat > .5) & (s.head < .5) & ~mouth & (z > .14); s.tee = ~s.jacket & (s.head < .5) & (s.sleeve < .4) & (z > .40) & (z < .72) & (sat < .45) & (v > .3) & (x > .05) & ~mouth & ~s.eye; s.spike = none; s.collar = s.jacket & (s.sleeve < .3) & (z > np.where(x > 0, .60, .665))
        s.arm = s.jacket & (s.sleeve > .45); s.body = s.jacket & ~s.arm; s.scalp = s.skin & (s.head > .6)
        s.medskin = np.median(s.lum[s.skin])
        s.az = np.degrees(np.arctan2(y, x + .02)); s.t = (x + .06) / .49; s.around = np.degrees(np.arctan2(z - .585, np.abs(y) - .28)); s.K = dict(Slow=1.75, Boomer=1.6).get(s.kind, 1.0); s.mid = dict(Slow=.70, Boomer=.66).get(s.kind, .46); s.hx, s.hz = dict(Slow=(.17, .34), Boomer=(.02, .50)).get(s.kind, (0, 0)); s.wide = .40 if s.K > 1 else .28
        if s.K > 1:
            A, E, W = (np.array(s.z.bone[k]) for k in ("L_Shoulder", "L_Elbow", "L_Wrist")); q = np.stack([x, np.abs(y), z], 1) - A; d = (W - A) / np.linalg.norm(W - A); s.t = q @ d / np.linalg.norm(W - A); e1 = np.cross(d, [0, 0, 1.0]); e1 /= np.linalg.norm(e1); e2 = np.cross(d, e1); s.around = np.degrees(np.arctan2(q @ e1, q @ e2))
    # ---------------------------------------------------------------- cloth
    def tone(s, m, soft=.5, folds=.22, seed=0):
        L = s.lum[m]; ref = np.median(L) if len(L) else 1; k = .5 + soft * np.log2(np.maximum(L, .01) / ref); p = s.p[m]
        f = noise3(p * [1.6, 1.6, .55], 9, seed + 5); k = k + folds * (smooth(.3, .75, f) - .5) + .12 * (noise3(p, 4, seed + 9) - .5); return np.clip(k, .02, 1.05)
    def cloth(s, m, rgb, seed=0, soft=.5, folds=.22): s.c[m] = tones(np.array(rgb), s.tone(m, soft, folds, seed)); return m
    def on(s, m, sel, rgb, seed=0, amount=1.0):
        """A second colour on part of a garment: sel = 0..1 for every pixel of the picture."""
        w = np.clip(sel[m], 0, 1) * amount; s.c[m] = lerp(s.c[m], tones(np.array(rgb), s.tone(m, .5, .2, seed)), w); return m
    def wob(s, scale=14, amp=.012, seed=3): return (noise3(s.p, scale, seed) - .5) * amp * 2
    def bands(s, v, w, duty=.5, soft=.06): q = (v / w) % 1; d = np.abs(q - .5) * 2; return smooth(duty + soft, duty - soft, d)
    def along(s):
        """One number that runs down a shirt and out along its sleeves, so stripes go around both."""
        return np.where(s.arm, .64 * (1 if s.K == 1 else 1.5) + s.t * .5 * (1 if s.K == 1 else 1.3), s.p[:, 2]) + s.wob()
    def across(s): return np.where(s.arm, s.around / 360 * .75 * s.K, s.az / 360 * 1.75 * s.K) + s.wob(12, .008, 7)
    # ---------------------------------------------------------------- pictures on the chest and back
    def flat(s, at, front=True, size=.1, tilt=0):
        """Picture coordinates u (to the viewer's right), v (up), -1..1 over `size`, on the front, the back or the crown."""
        sgn = 1 if front else -1; u = (s.p[:, 1] - at[0]) * sgn; u = u; v = s.p[:, 2] - at[1]; a = math.radians(tilt); u, v = u * math.cos(a) - v * math.sin(a), u * math.sin(a) + v * math.cos(a)
        return u / size, v / size, (s.n[:, 0] * sgn > .15)
    def top(s, at, size, turn=0):
        """Picture coordinates on top of the head, seen from the game's camera (up = towards the back of the head)."""
        u = s.p[:, 1] - at[1]; v = -(s.p[:, 0] - at[0]); a = math.radians(turn); return (u * math.cos(a) - v * math.sin(a)) / size, (u * math.sin(a) + v * math.cos(a)) / size, (s.n[:, 2] > .15) & (s.head > .5)
    def word(s, text, at, h, front=True, fat=.62, tilt=0):
        u, v, ok = s.flat(at, front, h, tilt); best = np.full(len(u), 9.0); w = sum(len(FONT[c].split()[0]) + 1 for c in text) - 1; x0 = -w / 2
        for c in text:
            for r, row in enumerate(FONT[c].split()):
                for k, b in enumerate(row):
                    if b == "1": cx, cy = (x0 + k + .5) / 7, (3 - r) / 7; best = np.minimum(best, np.maximum(np.abs(u - cx), np.abs(v - cy)) * 7)
            x0 += len(FONT[c].split()[0]) + 1
        return smooth(fat + .16, fat - .10, best + s.wob(30, .08)) * ok
    def disc(s, uv, r=1, soft=.12): u, v, ok = uv; return smooth(r + soft, r - soft, np.hypot(u, v)) * ok
    def stroke(s, uv, pts, w, soft=.35):
        u, v, ok = uv; d = np.full(len(u), 9.0)
        for (a, b), (c, e) in zip(pts[:-1], pts[1:]):
            q = np.clip(((u - a) * (c - a) + (v - b) * (e - b)) / max((c - a) ** 2 + (e - b) ** 2, 1e-9), 0, 1); d = np.minimum(d, np.hypot(u - a - q * (c - a), v - b - q * (e - b)))
        return smooth(w * (1 + soft), w * (1 - soft), d) * ok
    # ---------------------------------------------------------------- the person
    def tan(s, hue=0, sat=1, val=1, spots=.0, seed=0, mix=None):
        """Another rotten skin tone: the painted light, warm and cool patches of the original stay, only turned towards the new tone."""
        m = s.skin; h, q, v = rgb2hsv(s.o[m]); h0 = np.median(h); h = h0 + hue + (h - h0) * (.8 if abs(hue) < .1 else .5); s.c[m] = hsv2rgb(h, np.clip(q * sat, 0, .8), np.clip(v * val, 0, .85))
        if mix: s.c[m] = lerp(s.c[m], tones(np.array(mix), .5 + .5 * np.log2(np.maximum(s.lum[m], .01) / np.median(s.lum[m]))), np.full(m.sum(), .75))
        b = smooth(.60, .74, noise3(s.p[m], 5, seed + 40)); s.c[m] = lerp(s.c[m], s.c[m] * [.80, .74, .78], spots * b)
    def hair(s, rgb, line=1.13, back=.88, side=.93, seed=0, bald=None):
        """Short hair painted onto the skull: a hairline, strokes, thin edges. bald = radius of a bare patch on top."""
        x, y, z = s.p.T; x = x - s.hx; line, back, side = line + s.hz, back + s.hz, side + s.hz; e2 = np.interp(x, [-.3, -.12, .02, .12, .20], [back, back + .02, side, side + .10, line]); w = smooth(-.012, .014, z - e2 + s.wob(26, .035, seed + 2)) * (s.head > .5) * (s.n[:, 2] > -.55)
        if bald: w = w * smooth(bald - .02, bald + .03, np.hypot(x - .02, y) + s.wob(20, .03, seed + 4) + (z < 1.12 + s.hz) * 1)
        a = np.degrees(np.arctan2(y, x)); st = noise3(np.stack([a / 9, z * 5, x * 0], 1), 1.0, seed + 6); k = np.clip(.42 + .55 * s.n[:, 2] * .5 + .34 * (st - .5) + .35 * np.log2(np.maximum(s.lum, .01) / s.medskin), 0, 1.05)
        m = s.skin & (w > 0); s.c[m] = lerp(s.c[m], tones(np.array(rgb), k[m]), w[m] * .94); s.spikes(rgb)
    def spikes(s, rgb): s.c[s.spike] = tones(np.array(rgb), .3 + .3 * (s.n[s.spike, 2] > 0))
    def put(s, w, rgb, amount=1.0, m=None):
        """Lay paint on whatever is there; the light underneath stays."""
        L = np.clip(.5 + .45 * np.log2(np.maximum(s.lum, .01) / max(np.median(s.lum[s.skin | s.jacket]), .01)), .1, 1); w = np.clip(w, 0, 1) * amount
        if m is not None: w = w * m
        q = w > 0; s.c[q] = lerp(s.c[q], tones(np.array(rgb), L[q]), w[q])
    def plaster(s, at, size=.05, turn=30, rgb=(.52, .42, .30)):
        u, v, ok = s.top(at, size, turn); b = smooth(1.08, .95, np.maximum(np.abs(u) / 2.1, np.abs(v) / .75)) * ok; s.put(b, rgb); s.put(smooth(.62, .5, np.maximum(np.abs(u) / .9, np.abs(v) / .8)) * ok, (.60, .52, .40)); s.put(b * s.bands(u, .5, .25) * (np.abs(u) > 1.05) * (np.abs(v) < .45), (.36, .27, .18), .6)
    def stitches(s, a, b, n=6, rgb=(.10, .07, .08)):
        L = math.dist(a, b); t = math.degrees(math.atan2(-(b[0] - a[0]), b[1] - a[1])); c = [(a[0] + b[0]) / 2, (a[1] + b[1]) / 2]; uv = s.top(c, L / 2, 0); d = np.array([b[1] - a[1], -(b[0] - a[0])]) / L; q = np.array([-d[1], d[0]])
        s.put(s.stroke(uv, [tuple(-d), tuple(d)], .06), (.30, .10, .12), .9)
        for i in range(n): m = d * (-.85 + 1.7 * i / (n - 1)); s.put(s.stroke(uv, [tuple(m - q * .26), tuple(m + q * .26)], .05), rgb, .95)
    def face(s, at): return s.flat(at, True, .1)                                  # around (y, z)
    def lips(s, rgb):
        x, y, z = s.p.T; w = smooth(.03, .012, np.abs(z - .735)) * smooth(.15, .12, np.abs(y)) * (x > .14) + smooth(.022, .010, np.abs(z - .905)) * smooth(.12, .09, np.abs(y)) * (x > .22); s.put(w * s.skin, rgb, .9)
    def blush(s, rgb=(.42, .20, .17), a=.6):
        for q in (1, -1): s.put(smooth(.05, .015, np.hypot(s.p[:, 1] - q * .15, s.p[:, 2] - .92)) * (s.p[:, 0] > .1) * s.skin, rgb, a)
    def freckles(s, seed=0, n=26):
        r = np.random.default_rng(seed)
        for _ in range(n): y, z = r.uniform(-.17, .17), r.uniform(.89, .97); s.put(smooth(.009, .005, np.hypot(s.p[:, 1] - y, s.p[:, 2] - z)) * (s.p[:, 0] > .1) * s.skin, (.30, .17, .08), .8)
    def shiner(s, side=1): s.put(smooth(.115, .07, np.hypot(s.p[:, 1] - side * .10, s.p[:, 2] - 1.04)) * (s.p[:, 0] > .1) * s.skin, (.24, .13, .25), .85)
    def lids(s, rgb): s.put(smooth(.03, .012, np.abs(s.p[:, 2] - 1.135)) * (np.abs(s.p[:, 1]) < .19) * (s.p[:, 0] > .15) * s.skin, rgb, .85)
    # ---------------------------------------------------------------- for the other bodies
    def hatcol(s, rgb, band, seed=0): h = s.hat & ~s.band; s.cloth(h, rgb, seed, .5, .12); s.cloth(s.band, band, seed + 1, .4, .05); return h
    def shirt(s, rgb, seed=0, sleeves=None, long=.42):
        """A T-shirt out of the big one's undershirt: painted sleeves with a hem on its upper arms."""
        s.cloth(s.jacket, rgb, seed, .6); m = s.skin & (s.sleeve > .45) & (s.t < long + .02) if long else s.skin & False; s.c[m] = tones(np.array(sleeves or rgb), .52 + .5 * np.log2(np.maximum(s.lum[m], .01) / s.medskin) * .9 - .30 * smooth(.035, .0, np.abs(s.t[m] - long + s.wob(16, .02)[m]))); s.cloth_m = s.jacket | m; return s.cloth_m
    def seam(s, m, f, w=.006, k=.6): s.c[m] = lerp(s.c[m], s.c[m] * k, smooth(w * 1.5, w * .5, np.abs(f[m])))
    def star(s, uv, r=1, k=5, deep=.45): u, v, ok = uv; a = np.arctan2(u, v); q = np.abs(((a / math.tau * k) % 1) - .5) * 2; R = r * (deep + (1 - deep) * q ** 1.4); return smooth(1.08, .94, np.hypot(u, v) / np.maximum(R, .01)) * ok
    def heart(s, uv): u, v, ok = uv; v = v + .1; f = (u * u + (v - .62 * np.abs(u) ** .75) ** 2 * 1.15); return smooth(1.06, .92, f ** .5 / .85) * ok
    def argyle(s, m, a, b, w=.11, seed=0):
        u, v = s.across() / w, s.along() / (w * 1.35); d = np.abs((u % 1) - .5) + np.abs((v % 1) - .5); s.on(m, smooth(.46, .42, d) * ((np.floor(u) + 0) % 2), a, seed); l = np.minimum(np.abs(((u + v) % 1) - .5), np.abs(((u - v) % 1) - .5)); s.on(m, smooth(.05, .02, l), b, seed + 1, .8)
    def dots(s, m, rgb, w=.085, r=.30, seed=0): u, v = s.along() / w, s.across() / w; s.on(m, smooth(r, r - .08, np.hypot((u + .5 * (np.floor(v) % 2)) % 1 - .5, v % 1 - .5)), rgb, seed)
    def plaid(s, m, rgb, w=.115, seed=0, k=.5): a, b = s.bands(s.along(), w), s.bands(s.across(), w); s.on(m, np.maximum(a, b) * k + a * b * (1 - k), rgb, seed)
    def blooms(s, m, cols, n=60, seed=4, r=(.045, .062), leaf=(.12, .40, .16), eye=(.58, .42, .10)):
        g = np.random.default_rng(seed); sp = s.p[m]
        for k in range(n):
            d = s.p - sp[g.integers(len(sp))]; q = np.linalg.norm(d, axis=1); ang = np.arctan2(d[:, 2], d[:, 1] + d[:, 0] * .8) + g.uniform(0, 6); R = g.uniform(*r) * s.K ** .7; lf = k % 3 == 2; s.on(m, smooth(R * 1.08, R * .92, q / (.62 + .38 * np.abs(np.cos(ang * (1.0 if lf else 2.5))))), leaf if lf else cols[k % len(cols)], k)
            if not lf: s.on(m, smooth(R * .30, R * .22, q), eye, k)
    # ---------------------------------------------------------------- finishing
    def dirt(s, m, a=.35, seed=0):
        g = noise3(s.p[m], 7, seed + 21) - .45 * (s.p[m, 2] - .15); s.c[m] = lerp(s.c[m], s.c[m] * [.66, .56, .46], a * smooth(.34, .52, g))
    def hems(s, m, rgb=None, a=.55):
        """The pale painted strip on edges of the original clothes comes back in the new colour."""
        if s.kind == 'Fast': a = a * .5
        L = s.o[m].mean(1) / np.maximum(s.lum[m], .01); up = smooth(1.05, 1.35, L); dn = smooth(.93, .70, L); s.c[m] = lerp(s.c[m], np.minimum(s.c[m] * 1.45 + .02, 1), a * up); s.c[m] = lerp(s.c[m], s.c[m] * .62, a * dn)
    def picture(s, size=512):
        img = np.zeros((1024, 1024, 3)); img[s.i] = np.clip(s.c, 0, .9); img[~s.m] = 0; e = s.eye; img[s.i[0][e], s.i[1][e]] = s.o[e]; A, _ = spread(img, s.m, np.ones_like(s.m), 14); al = np.where(s.m, s.a, 1.0); al, _ = spread(al[..., None], s.m, np.ones_like(s.m), 14); return half(A), np.clip(half(al)[..., 0] + (half(s.m.astype(float)[..., None])[..., 0] < .01), 0, 1)


SKIN = {"green": {}, "deep": dict(hue=.02, sat=1.1, val=.78), "moss": dict(hue=-.03, sat=1.1, val=.95), "pale": dict(hue=-.03, sat=.52, val=1.22), "teal": dict(hue=.14, sat=.95, val=.92), "grey": dict(hue=.06, sat=.36, val=1.02), "blue": dict(hue=.30, sat=.42, val=1.12),
        "yellow": dict(hue=-.10, sat=.92, val=1.12), "tan": dict(hue=-.155, sat=.72, val=1.05), "plum": dict(hue=.0, sat=1, val=1, mix=(.36, .27, .33)), "rose": dict(hue=.0, sat=1, val=1, mix=(.45, .31, .25)), "brown": dict(mix=(.27, .20, .13))}
HAIR = dict(black=(.10, .09, .11), brown=(.20, .12, .07), ginger=(.42, .19, .06), blond=(.48, .37, .17), grey=(.40, .41, .42), white=(.55, .55, .52))

# ================================================================ the common body
def lumber(c):
    c.tan(**SKIN["pale"], seed=1, spots=.4); red, blk = (.40, .09, .07), (.10, .07, .08); m = c.cloth(c.jacket, red, 1); a, b = c.bands(c.along(), .115), c.bands(c.across(), .115); c.on(m, np.maximum(a, b) * .55 + (a * b) * .45, blk, 2); c.hems(m)
    c.cloth(c.tee, (.45, .43, .37), 3); c.cloth(c.pants, (.23, .19, .12), 4); c.cloth(c.shoe, (.30, .19, .09), 5); c.hair(HAIR["ginger"], seed=1); c.dirt(c.pants)
def suit(c):
    c.tan(**SKIN["grey"], spots=.4, seed=2); m = c.cloth(c.jacket, (.13, .15, .21), 1); c.on(m, c.bands(c.across(), .05, .12, .10), (.26, .29, .36), 2, .55); c.hems(m); L_ = np.abs(c.p[:, 1]) - (.10 + .16 * np.clip(c.p[:, 2] - .40, 0, 1)); fr = c.body * (c.p[:, 0] > .02) * (c.p[:, 2] > .38); c.on(m, smooth(.045, .036, L_) * fr, (.07, .08, .12), 9); c.on(m, smooth(.010, .004, np.abs(L_ - .042)) * fr, (.34, .37, .44), 9, .8); c.cloth(c.tee, (.55, .55, .52), 3); x, y, z = c.p.T
    tie = smooth(.034, .026, np.abs(y) - .10 * (.60 - z)) * (z > .32); c.on(c.tee, tie, (.46, .07, .08), 5); c.on(c.tee, tie * c.bands(z + y * .8, .07, .32), (.55, .44, .30), 6); c.on(c.jacket, c.disc(c.flat((-.155, .52), True, .024)), (.52, .50, .46)); c.cloth(c.pants, (.12, .14, .20), 7); c.cloth(c.shoe, (.09, .07, .07), 8); c.hair(HAIR["grey"], bald=.13, seed=2, side=.96)
def varsity(c):
    c.tan(**SKIN["yellow"], seed=3); m = c.cloth(c.jacket, (.10, .17, .38), 1); c.on(m, c.arm.astype(float), (.52, .49, .40), 2); c.on(m, c.bands(np.where(c.arm, c.t - .60, 9), .11, .45) * c.arm * (c.t > .52) * (c.t < .80), (.10, .17, .38), 3); c.on(m, c.body * smooth(.33, .30, c.p[:, 2] + c.wob()), (.50, .46, .36), 3); c.on(m, c.body * c.bands(c.p[:, 2] - .27, .05, .5) * (c.p[:, 2] < .32), (.10, .17, .38), 4)
    c.on(m, c.word("Z", (.0, .47), .24, False, .95), (.52, .42, .16), 5); c.on(m, c.word("Z", (.155, .50), .085, True, .8), (.54, .47, .24), 5); c.hems(m); c.cloth(c.tee, (.46, .14, .10), 6); c.cloth(c.pants, (.17, .23, .30), 7); c.cloth(c.shoe, (.50, .48, .43), 8); c.hair(HAIR["blond"], seed=3); c.freckles(3)
def hivis(c):
    c.tan(**SKIN["tan"], seed=4, spots=.5); m = c.cloth(c.jacket, (.58, .24, .05), 1); c.on(m, c.arm.astype(float), (.20, .24, .30), 2); z = c.p[:, 2] + c.wob(); b = c.body * np.maximum(smooth(.045, .036, np.abs(z - .40)), smooth(.045, .036, np.abs(np.abs(c.p[:, 1]) - .135)) * (z > .40)); c.on(m, b, (.52, .58, .16), 3); c.on(m, c.body * np.maximum(smooth(.020, .013, np.abs(z - .40)), smooth(.018, .012, np.abs(np.abs(c.p[:, 1]) - .135)) * (z > .40)), (.60, .62, .60), 4)
    c.hems(m); c.cloth(c.tee, (.22, .25, .30), 5); c.cloth(c.pants, (.25, .22, .16), 6); c.cloth(c.shoe, (.38, .25, .10), 7); c.dirt(m, .5, 4); c.dirt(c.pants, .6, 5); c.hair(HAIR["brown"], seed=4)
def pyjamas(c):
    c.tan(**SKIN["blue"], seed=5); m = c.cloth(c.jacket, (.50, .54, .60), 1, .4); c.on(m, c.bands(c.across(), .088, .40), (.25, .34, .52), 2); c.hems(m); c.cloth(c.tee, (.48, .52, .58), 3); c.on(c.tee, c.bands(c.p[:, 1], .05, .4), (.25, .34, .52), 3); [c.on(c.tee, c.disc(c.flat((0, q), True, .017)), (.60, .57, .48)) for q in (.38, .46, .54)]
    q = c.cloth(c.pants, (.50, .54, .60), 4, .4); c.on(q, c.bands(c.az / 360 * 1.6, .088, .40), (.25, .34, .52), 5); c.cloth(c.shoe, (.46, .22, .24), 6); c.hair(HAIR["black"], seed=5, line=1.17)
def scrubs(c):
    c.tan(**SKIN["moss"], seed=6); m = c.cloth(c.jacket, (.17, .42, .40), 1); c.hems(m); c.cloth(c.tee, (.17, .42, .40), 1); y, z = c.p[:, 1], c.p[:, 2]; c.on(c.tee, smooth(.0, .012, z - .50 - np.abs(y) * 1.5) * 1.0, (.55, .55, .50), 2); c.on(c.jacket, c.disc(c.flat((.165, .50), True, .045)), (.12, .32, .31), 3); u, v, ok = c.flat((-.16, .50), True, .045); b = smooth(1.1, .95, np.maximum(np.abs(u) * .8, np.abs(v) * 1.5)) * ok; c.on(m, b, (.58, .57, .52)); c.on(m, b * (v > .15), (.48, .12, .12))
    c.on(m, c.arm * smooth(.03, .02, np.abs(c.t - .55)), (.11, .30, .29)); c.cloth(c.pants, (.17, .40, .39), 4); c.cloth(c.shoe, (.54, .54, .50), 5); c.hair(HAIR["brown"], seed=6, back=.84); c.lips((.45, .12, .14)); c.lids((.20, .30, .42))
def hawaiian(c):
    c.tan(**SKIN["rose"], seed=7, spots=.4); m = c.cloth(c.jacket, (.10, .34, .40), 1); r = np.random.default_rng(4); sp = c.p[c.jacket]
    for k in range(64):
        a = sp[r.integers(len(sp))]; d = c.p - a; n = c.n[c.jacket][0]; q = np.linalg.norm(d, axis=1); ang = np.arctan2(d[:, 2], d[:, 1] + d[:, 0] * .8) + r.uniform(0, 6); R = r.uniform(.042, .060); leaf = k % 3 == 2
        w = smooth(R * 1.08, R * .92, q / (.62 + .38 * np.abs(np.cos(ang * (1.0 if leaf else 2.5))))) ; c.on(m, w, (.12, .40, .16) if leaf else [(.60, .22, .12), (.58, .48, .30)][k % 2], k); 
        if not leaf: c.on(m, smooth(R * .30, R * .22, q), (.58, .42, .10), k)
    c.hems(m); c.cloth(c.tee, (.52, .50, .43), 3); s_ = c.cloth(c.pants, (.46, .39, .25), 4); leg = c.pants & (c.p[:, 2] < .17); c.cloth(c.shoe, (.26, .15, .08), 5); c.hair(HAIR["white"], bald=.15, seed=7, side=.95); c.put(smooth(1.10, 1.16, c.p[:, 2]) * c.skin * (c.p[:, 0] > -.05), (.55, .24, .18), .45)
def granny(c):
    c.tan(**SKIN["plum"], seed=8); m = c.cloth(c.jacket, (.36, .22, .42), 1); y, z = c.p[:, 1], c.p[:, 2]; u, v = c.along() / .085, c.across() / .085; q = np.hypot((u + .5 * (np.floor(v) % 2)) % 1 - .5, v % 1 - .5); c.on(m, smooth(.30, .22, q), (.52, .42, .54), 2); c.on(m, smooth(.13, .08, q), (.52, .40, .20), 3); c.hems(m); c.on(m, c.collar * 1.0, (.55, .52, .50), 4)
    c.cloth(c.tee, (.54, .51, .49), 5); [c.on(c.tee, c.disc(c.flat((0, k), True, .016)), (.36, .22, .42)) for k in (.36, .44, .52)]; q = c.cloth(c.pants, (.30, .19, .36), 6); c.cloth(c.shoe, (.50, .30, .34), 7); c.hair(HAIR["grey"], seed=8, line=1.15, back=.84); c.lips((.50, .12, .18)); c.blush((.46, .20, .24)); c.lids((.30, .36, .55))
def biker(c):
    c.tan(**SKIN["brown"], seed=9, spots=.3); m = c.cloth(c.jacket, (.10, .095, .105), 1, .8, .34); c.on(m, c.arm * c.bands(c.t, .16, .16), (.24, .23, .25), 2); u, v, ok = c.flat((0, .46), False, .12); sk = np.maximum(smooth(1.05, .9, np.hypot(u * 1.0, (v - .15) * 1.15)), smooth(1.05, .9, np.maximum(np.abs(u) * 1.7, np.abs(v + .75) * 2.4))) * ok
    c.on(m, sk, (.56, .54, .47), 3); [c.on(m, smooth(1.1, .8, np.hypot((u - e) / .30, (v - .15) / .34)) * ok, (.08, .06, .07)) for e in (-.42, .42)]; c.on(m, smooth(1, .7, np.hypot(u / .12, (v + .32) / .16)) * ok, (.08, .06, .07)); [c.on(m, smooth(.07, .03, np.abs(u - e)) * (v < -.55) * ok, (.12, .09, .09)) for e in (-.22, 0, .22)]
    c.hems(m, a=.8); c.cloth(c.tee, (.42, .40, .36), 4); c.cloth(c.pants, (.12, .16, .22), 5); c.cloth(c.shoe, (.09, .08, .08), 6); c.hair(HAIR["black"], seed=9, bald=.20, side=.90); c.stitches((.16, -.10), (.02, -.14))
def teamshirt(c):
    c.tan(**SKIN["deep"], seed=10); m = c.cloth(c.jacket, (.42, .08, .09), 1); c.on(m, c.arm * (np.abs(c.t - .42) < .075) * 1.0, (.55, .52, .44), 2); c.on(m, c.word("13", (0, .46), .27, False, .92), (.57, .54, .46), 3); c.on(m, c.body * (c.p[:, 2] < .28) * 1.0, (.55, .52, .44), 4); c.hems(m); c.cloth(c.tee, (.55, .52, .44), 5); c.on(c.tee, c.bands(c.p[:, 2], .09, .42), (.42, .08, .09), 5)
    c.cloth(c.pants, (.46, .44, .38), 6); c.on(c.pants, smooth(.035, .025, np.abs(np.abs(c.az) - 90) / 360 * 1.6), (.42, .08, .09), 6); c.cloth(c.shoe, (.12, .11, .12), 7); c.hair(HAIR["black"], seed=10, side=.99, back=.95); [c.put(smooth(1.2, .9, np.maximum(np.abs(c.p[:, 1] - q * .125) / .045, np.abs(c.p[:, 2] - .955) / .014)) * c.skin * (c.p[:, 0] > .1), (.08, .07, .08)) for q in (1, -1)]
def mailman(c):
    c.tan(**SKIN["teal"], seed=11); m = c.cloth(c.jacket, (.34, .43, .55), 1); y, z = c.p[:, 1], c.p[:, 2]; c.on(m, c.collar * 1.0, (.10, .14, .26), 2); c.on(m, c.arm * smooth(.05, .04, np.abs(c.t - .75)), (.10, .14, .26), 2); u, v, ok = c.flat((.155, .50), True, .05); c.on(m, smooth(1.1, .95, np.maximum(np.abs(u), np.abs(v) * 1.6)) * ok, (.58, .56, .50)); c.on(m, c.stroke((u, v, ok), [(-1, .5), (0, -.1), (1, .5)], .10), (.44, .10, .10))
    e = c.flat((0, .47), False, .15); b = smooth(1.05, .97, np.maximum(np.abs(e[0]), np.abs(e[1]) * 1.55)) * e[2]; c.on(m, b, (.58, .56, .50), 3); c.on(m, c.stroke(e, [(-.95, .6), (0, -.12), (.95, .6)], .055) * b, (.12, .17, .32)); c.hems(m); c.cloth(c.tee, (.35, .44, .56), 4); c.on(c.tee, smooth(.03, .02, np.abs(y)) * 1.0, (.10, .14, .26)); c.cloth(c.pants, (.13, .17, .28), 5); c.on(c.pants, smooth(.030, .020, np.abs(np.abs(c.az) - 90) / 360 * 1.6), (.44, .12, .10)); c.cloth(c.shoe, (.10, .08, .08), 6); c.hair(HAIR["brown"], seed=11, bald=.09)
def chef(c):
    c.tan(**SKIN["green"], seed=12); m = c.cloth(c.jacket, (.53, .52, .47), 1, .6, .30); c.hems(m); c.cloth(c.tee, (.55, .54, .49), 2); [c.on(c.tee, c.disc(c.flat((q, k), True, .015)), (.12, .11, .13)) for k in (.36, .43, .50, .57) for q in (-.045, .045)]; c.on(m, c.collar * 1.0, (.46, .09, .08), 3); c.dirt(m, .5, 3)
    c.put(smooth(.60, .66, noise3(c.p, 13, 71) - .25 * (c.p[:, 2] - .3)) * (c.jacket | c.tee) * (c.p[:, 0] > 0), (.36, .10, .06), .8); q = c.cloth(c.pants, (.50, .50, .48), 4); u, v = c.az / 360 * 1.6 / .05, c.p[:, 2] / .05; c.on(q, ((np.floor(u) + np.floor(v)) % 2), (.11, .11, .13), 5); c.cloth(c.shoe, (.10, .09, .09), 6); c.hair(HAIR["black"], seed=12)

# ================================================================ the fast one: thin, pale, angry. Always pale, so that you know who comes running.
PALE = dict(bone=(.50, .47, .39), ice=(.38, .46, .52), rose=(.52, .40, .38), sick=(.44, .50, .34), lilac=(.43, .39, .50), old=(.50, .45, .31), ash=(.42, .43, .42), mint=(.36, .49, .42))
def _pale(c, k, seed=0, spots=.3): c.tan(mix=PALE[k], seed=seed, spots=spots)
def f_jogger(c):
    _pale(c, "rose", 1); m = c.cloth(c.jacket, (.40, .52, .10), 1); c.on(m, c.arm * 1.0, (.13, .14, .17), 2); c.on(m, smooth(.05, .04, np.abs(np.abs(c.az) - 90) / 360 * 1.75) * c.body, (.13, .14, .17), 2); b = c.flat((0, .44), True, .115); w = smooth(1.05, .97, np.maximum(np.abs(b[0]), np.abs(b[1]) * 1.25)) * b[2]; c.on(m, w, (.57, .56, .52), 3); c.on(m, c.word("207", (0, .44), .105, True, .8), (.12, .12, .15), 4)
    c.on(m, c.word("207", (0, .47), .15, False, .85), (.12, .12, .15), 4); c.hems(m); c.cloth(c.pants, (.13, .14, .18), 5); c.on(c.pants, smooth(.03, .02, np.abs(np.abs(c.az) - 90) / 360 * 1.6), (.40, .52, .10), 6); c.cloth(c.shoe, (.52, .20, .10), 7); c.hair(HAIR["brown"], seed=1, side=.98, back=.94)
def f_skater(c):
    _pale(c, "bone", 2); m = c.cloth(c.jacket, (.12, .115, .13), 1, .7); c.on(m, c.arm * c.bands(c.t, .20, .5), (.44, .43, .40), 2); c.on(m, c.stroke(c.flat((0, .45), True, .10), [(-.9, -.6), (-.1, .8), (.1, -.7), (.9, .7)], .17), (.50, .18, .34), 3); u, v, ok = c.flat((0, .46), False, .14); c.on(m, smooth(1.0, .92, np.hypot(u, v)) * ok, (.50, .18, .34), 4); c.on(m, np.maximum(smooth(.18, .1, np.abs(u - v)), smooth(.18, .1, np.abs(u + v))) * (np.hypot(u, v) < .7) * ok, (.10, .10, .12), 4)
    c.hems(m, a=.8); c.cloth(c.pants, (.36, .30, .18), 5); c.cloth(c.shoe, (.45, .10, .10), 6); c.hair(HAIR["black"], seed=2, line=1.10, side=.88); c.shiner(1)
def f_pizza(c):
    _pale(c, "old", 3); m = c.cloth(c.jacket, (.44, .08, .07), 1); c.on(m, c.collar * 1.0, (.14, .34, .18), 2); c.on(m, c.arm * (c.t > .40) * 1.0, (.55, .53, .46), 2); c.on(m, c.body * smooth(.05, .035, np.abs(np.abs(c.p[:, 1]) - .20)) * (c.p[:, 0] > 0) * .0, (.5, .5, .5))
    for fr, at_, k in ((True, (0, .44), .115), (False, (0, .47), .17)):
        u, v, ok = c.flat(at_, fr, k); t = smooth(.05, -.05, np.maximum(np.abs(u) * 1.55 + v * .75 - .62, -v - .95 + 0 * u)) * (v < .80) * ok; t = smooth(.06, -.04, np.maximum(np.abs(u) - (v + .95) * .42, v - .62)) * ok; c.on(m, t, (.55, .40, .13), 3); c.on(m, t * smooth(.42, .50, v), (.40, .22, .09), 3); [c.on(m, smooth(.17, .12, np.hypot(u - a, v - b)) * ok, (.42, .08, .05), 4) for a, b in ((-.2, .2), (.22, .12), (0, -.28))]
    c.hems(m); c.cloth(c.pants, (.14, .14, .16), 5); c.cloth(c.shoe, (.52, .50, .46), 6); c.hair(HAIR["ginger"], seed=3); c.freckles(5)
def f_scout(c):
    _pale(c, "sick", 4); m = c.cloth(c.jacket, (.36, .31, .17), 1); s_ = c.p; c.on(m, smooth(.035, .025, np.abs(s_[:, 1] * .75 + s_[:, 2] - .47)) * c.body, (.13, .26, .14), 2); r = np.random.default_rng(1)
    for k in range(7): t = -.15 + .05 * k; c.on(m, c.disc(c.flat((t, .47 - t * .75), True, .019)), [(.52, .20, .10), (.50, .44, .30), (.16, .28, .48)][k % 3], 3 + k)
    q = c.p[:, 2] - .60 + np.abs(c.p[:, 1]) * .55; c.on(m, (c.p[:, 0] > 0) * c.body * smooth(-.02, .0, q), (.52, .22, .07), 4); c.on(m, c.collar * (c.p[:, 0] <= 0) * 1.0, (.52, .22, .07), 4); c.on(m, c.arm * smooth(.05, .04, np.abs(c.t - .42)), (.13, .26, .14), 5); [c.on(m, c.disc(c.flat((q_ * .125, .44), True, .033)), (.28, .24, .12), 5) for q_ in (1, -1)]
    c.hems(m); c.cloth(c.pants, (.16, .24, .14), 6); c.cloth(c.shoe, (.28, .17, .09), 7); c.hair(HAIR["blond"], seed=4); c.freckles(8)
def f_soccer(c):
    _pale(c, "ice", 5); m = c.cloth(c.jacket, (.12, .26, .46), 1); c.on(m, c.bands(c.across(), .13, .5) * c.body, (.55, .54, .49), 2); c.on(m, c.arm * (c.t > .44) * 1.0, (.55, .54, .49), 2); b = c.flat((0, .47), False, .135); c.on(m, smooth(1.05, .97, np.maximum(np.abs(b[0]) * .95, np.abs(b[1]))) * b[2], (.07, .12, .25), 3); c.on(m, c.word("10", (0, .47), .23, False, .95), (.57, .54, .44), 4)
    c.hems(m); c.cloth(c.pants, (.52, .51, .47), 5); c.cloth(c.shoe, (.12, .12, .13), 6); c.on(c.pants, smooth(.15, .14, c.p[:, 2]), (.12, .26, .46), 7); c.hair(HAIR["black"], seed=5, side=1.0, back=.98); c.dirt(c.pants, .7, 3)
def f_waiter(c):
    _pale(c, "ash", 6); m = c.cloth(c.jacket, (.11, .10, .12), 1); c.on(m, c.arm * 1.0, (.55, .54, .50), 2); y, z = c.p[:, 1], c.p[:, 2]; v = smooth(.0, .012, z - .40 - np.abs(y) * 1.35) * (c.p[:, 0] > 0) * c.body; c.on(m, v, (.55, .54, .50), 3); b = c.flat((0, .575), True, .055); c.on(m, smooth(.10, .0, np.abs(b[1]) - .15 - .5 * np.minimum(np.abs(b[0]), 1.1)) * (np.abs(b[0]) < 1.1) * b[2], (.44, .07, .09), 4)
    [c.on(m, c.disc(c.flat((q * .035, k), True, .013)), (.50, .46, .34)) for k in (.38, .33) for q in (1, -1)]; c.seam(m, (y) * (c.p[:, 0] > 0) + (c.p[:, 0] <= 0)); c.hems(m); c.cloth(c.pants, (.11, .11, .13), 5); c.cloth(c.shoe, (.10, .09, .09), 6); c.hair(HAIR["black"], seed=6, line=1.16)
def f_punk(c):
    _pale(c, "lilac", 7); m = c.cloth(c.jacket, (.46, .43, .38), 1); c.plaid(m, (.44, .09, .08), .10, 2, .6); c.on(m, c.arm * 1.0, (.13, .12, .13), 3); c.on(m, c.star(c.flat((0, .46), False, .14)), (.10, .09, .10), 4); c.on(m, c.word("NO", (0, .45), .12, True, .95), (.10, .09, .10), 4); c.hems(m, a=.9); c.cloth(c.pants, (.12, .12, .14), 5); c.plaid(c.pants, (.40, .09, .09), .12, 5, .35); c.cloth(c.shoe, (.10, .09, .09), 6); c.spikes((.44, .13, .32)); c.lids((.12, .10, .14)); c.stitches((.10, -.10), (.0, -.12)); c.lips((.16, .10, .16))
def f_nerd(c):
    _pale(c, "mint", 8); m = c.cloth(c.jacket, (.36, .14, .13), 1); c.on(m, c.arm * 1.0, (.46, .50, .54), 2); c.argyle(c.body, (.46, .40, .26), (.54, .52, .46), .105, 3); y, z = c.p[:, 1], c.p[:, 2]; v = smooth(.0, .012, z - .47 - np.abs(y) * 1.25) * (c.p[:, 0] > 0) * c.body; c.on(m, v, (.46, .50, .54), 4); c.on(m, smooth(.026, .018, np.abs(y)) * v, (.13, .20, .36), 5); c.on(m, c.collar * (c.p[:, 0] <= 0), (.46, .50, .54), 4)
    c.hems(m); c.cloth(c.pants, (.32, .27, .18), 5); c.cloth(c.shoe, (.24, .14, .09), 6); c.hair(HAIR["brown"], seed=8, line=1.09, side=.95)

# ================================================================ the brute: a wardrobe with legs. Skin stays in the cold greens and blues.
def s_boss(c):
    c.tan(hue=.09, sat=.75, val=1.0, seed=1); m = c.cloth(c.jacket, (.15, .15, .18), 1, .6); c.on(m, c.bands(c.across(), .075, .10, .08), (.30, .30, .34), 2, .6); c.hems(m); c.cloth(c.tee, (.52, .50, .47), 3); c.cloth(c.tie, (.36, .10, .32), 4); c.cloth(c.pants, (.14, .14, .17), 5); c.cloth(c.shoe, (.09, .08, .08), 6); c.hair(HAIR["black"], seed=1, line=1.17, side=1.08, back=1.0); c.stitches((.36, -.13), (.16, -.10), 7)
def s_trucker(c):
    c.tan(hue=-.06, sat=.9, seed=2); m = c.cloth(c.jacket, (.40, .11, .08), 1); c.plaid(m, (.12, .10, .11), .19, 2, .55); c.hems(m); c.cloth(c.tee | c.tie, (.46, .45, .41), 3); c.cloth(c.pants, (.16, .22, .32), 4); c.cloth(c.shoe, (.32, .20, .10), 5); c.hair(HAIR["ginger"], seed=2, bald=.17, side=1.02); c.dirt(m, .3, 2); c.dirt(c.pants, .5, 3)
def s_coach(c):
    c.tan(hue=.0, sat=.95, val=.95, seed=3); m = c.cloth(c.jacket, (.12, .30, .22), 1); c.on(m, c.arm * smooth(.17, .15, np.abs(np.abs(c.around) - 0) / 100 * .5) * c.bands(c.around, 14, .5) * (np.abs(c.around) < 28), (.55, .53, .46), 2); c.on(m, c.body * smooth(.20, .17, c.p[:, 2]) + c.collar * 1.0, (.55, .53, .46), 2); c.on(m, c.word("COACH", (0, .78), .17, False, .85), (.56, .54, .46), 3); c.hems(m)
    c.cloth(c.tee | c.tie, (.54, .53, .48), 4); y, z = c.p[:, 1], c.p[:, 2]; c.on(c.tee | c.tie, smooth(.016, .010, np.abs(np.abs(y) - .16 * np.clip((z - .52) / .4, 0, 1))) * (z > .52), (.44, .09, .08), 5); c.on(c.tee | c.tie, c.disc(c.flat((0, .50), True, .045)), (.42, .42, .44), 6); c.cloth(c.pants, (.12, .30, .22), 6); c.on(c.pants, c.bands(np.abs(np.abs(c.az) - 90), 9, .5) * (np.abs(np.abs(c.az) - 90) < 16), (.55, .53, .46), 7); c.cloth(c.shoe, (.50, .49, .46), 8); c.hair(HAIR["grey"], seed=3, side=1.06, back=1.0)
def s_butcher(c):
    c.tan(hue=.05, sat=.45, val=1.12, seed=4); m = c.cloth(c.jacket, (.52, .51, .48), 1, .65); c.on(m, c.arm * (c.t > .62) * 1.0, (.34, .40, .48), 2); c.hems(m); t = c.tee | c.tie; c.cloth(t, (.44, .43, .41), 3); c.on(t, c.bands(c.p[:, 1], .085, .32), (.40, .10, .09), 3); g = noise3(c.p, 6, 77); c.put(smooth(.60, .66, g - .20 * np.abs(c.p[:, 2] - .45)) * (c.jacket | t) * (c.p[:, 0] > -.1), (.34, .05, .05), .85); c.cloth(c.pants, (.20, .23, .28), 4); c.cloth(c.shoe, (.12, .11, .11), 5); c.hair(HAIR["black"], seed=4, bald=.12, side=1.04)
def s_fisher(c):
    c.tan(hue=.14, sat=.7, val=.95, seed=5); m = c.cloth(c.jacket, (.54, .37, .05), 1, .7, .3); c.on(m, c.arm * smooth(.04, .03, np.abs(c.t - .80)), (.42, .42, .42), 2); c.on(m, c.body * smooth(.03, .02, np.abs(c.p[:, 2] - .30 + c.wob())), (.42, .27, .04), 2); c.on(m, c.collar * 1.0, (.20, .13, .06), 3); c.hems(m, a=.35); t = c.tee | c.tie; c.cloth(t, (.12, .20, .34), 4); c.on(t, c.bands(c.p[:, 2], .10, .45), (.54, .53, .50), 4); c.cloth(c.pants, (.16, .27, .20), 5); c.cloth(c.shoe, (.17, .20, .14), 6); c.hair(HAIR["white"], seed=5, side=1.03); c.dirt(m, .3, 4)
def s_mechanic(c):
    c.tan(hue=-.12, sat=.8, val=1.0, seed=6); m = c.cloth(c.jacket, (.24, .30, .38), 1, .7); b = c.flat((.30, .86), True, .085); w = smooth(1.05, .95, np.hypot(b[0], b[1] * 1.7)) * b[2]; c.on(m, w, (.54, .52, .46), 2); c.on(m, c.word("BOB", (.30, .86), .07, True, .8) * w, (.42, .09, .08), 3); u = c.flat((0, .78), False, .24); c.on(m, smooth(1.05, .97, np.hypot(u[0], u[1] * 1.9)) * u[2], (.42, .09, .08), 3); c.on(m, c.word("AUTO", (0, .78), .15, False, .85), (.56, .54, .48), 4); c.hems(m)
    t = c.tee | c.tie; c.cloth(t, (.50, .49, .46), 4); c.cloth(c.pants, (.22, .27, .34), 5); c.cloth(c.shoe, (.18, .13, .10), 6); g = noise3(c.p, 11, 31); c.put(smooth(.69, .74, g) * (m | t | c.pants) * (c.p[:, 0] > -.2), (.09, .08, .08), .6); c.hair(HAIR["brown"], seed=6, side=1.0, back=.94)
def s_uncle(c):
    c.tan(hue=.0, sat=1, val=1, mix=(.38, .30, .42), seed=7); m = c.cloth(c.jacket, (.46, .20, .10), 1); c.blooms(m, [(.56, .50, .38), (.56, .34, .12)], 90, 6, (.055, .078), (.12, .34, .24), (.40, .10, .10)); c.hems(m, a=.4); t = c.tee | c.tie; c.cloth(t, (.55, .53, .47), 3); c.cloth(c.pants, (.44, .38, .25), 4); c.cloth(c.shoe, (.26, .16, .09), 5); c.hair(HAIR["white"], bald=.22, seed=7, side=1.0, back=.94)

# ================================================================ the balloon: one enormous belly, one tiny cap. Skin lilac, pink, grey.
def b_bbq(c):
    c.tan(seed=1); m = c.shirt((.42, .10, .08), 1); f = c.body * (c.p[:, 0] > -.02); w = f * smooth(.36, .345, np.abs(c.p[:, 1]) - .0) * smooth(.96, .95, c.p[:, 2]); c.on(m, w, (.52, .50, .45), 2); c.on(m, c.word("BBQ" if "Q" in FONT else "BBQ", (0, .70), .20, True, .95), (.13, .11, .12), 3); b = c.flat((0, .44), True, .19); q = np.maximum(np.abs(b[0]), np.abs(b[1]) * 1.6); c.on(m, smooth(.05, .03, np.abs(q - .95)) * b[2], (.36, .33, .28), 3)
    c.dirt(m, .5, 2); c.cloth(c.pants, (.16, .22, .32), 4); c.cloth(c.shoe, (.24, .15, .09), 5); c.hatcol((.44, .10, .08), (.52, .50, .44)); c.hair(HAIR["brown"], seed=1, line=1.6, side=.90, back=.76)
def b_wrestler(c):
    c.tan(mix=(.52, .37, .36), seed=2); m = c.cloth(c.jacket, (.38, .07, .10), 1, .7); c.on(m, c.star(c.flat((0, .66), True, .24)), (.56, .52, .42), 2); c.on(m, c.star(c.flat((0, .72), False, .22)), (.56, .52, .42), 2); c.on(m, smooth(.045, .035, np.abs(c.p[:, 2] - .30 + c.wob())), (.56, .52, .42), 3); c.hems(m); c.cloth(c.pants, (.38, .07, .10), 4); c.cloth(c.shoe, (.52, .50, .44), 5); c.hatcol((.10, .10, .12), (.42, .08, .10)); c.hair(HAIR["blond"], seed=2, line=1.6, side=.88, back=.62)
    a = c.skin & (c.sleeve > .5); c.put(smooth(.05, .04, np.abs(c.t - .93)) * a, (.54, .52, .47), .95)
def b_sailor(c):
    c.tan(hue=.0, sat=.8, val=1.05, seed=3); m = c.shirt((.54, .53, .49), 1); c.on(m, c.bands(np.where(c.jacket, c.p[:, 2] + c.wob(), c.t * .62 + .02), .13, .42), (.12, .18, .34), 2); c.hems(c.jacket); c.cloth(c.pants, (.14, .18, .30), 4); c.cloth(c.shoe, (.12, .10, .10), 5); c.hatcol((.55, .54, .51), (.12, .18, .34)); c.hair(HAIR["black"], seed=3, line=1.6, side=.96, back=.86)
def b_bowler(c):
    c.tan(mix=(.36, .42, .33), seed=4); m = c.shirt((.12, .33, .36), 1); y, z = c.p[:, 1], c.p[:, 2]; c.on(m, c.body * smooth(.105, .095, np.abs(y)) * (c.p[:, 0] > 0), (.55, .52, .44), 2); [c.on(m, c.disc(c.flat((0, k), True, .022)), (.12, .33, .36), 3) for k in (.34, .50, .66, .82)]; u, v, ok = c.flat((0, .66), False, .20)
    c.on(m, smooth(1.03, .96, np.hypot(u, v)) * ok, (.12, .10, .13), 3); [c.on(m, smooth(.13, .09, np.hypot(u - a, v - b)) * ok, (.50, .48, .44), 4) for a, b in ((-.1, .45), (.22, .5), (.10, .12))]; c.hems(c.jacket); c.cloth(c.pants, (.36, .31, .20), 4); c.cloth(c.shoe, (.46, .12, .10), 5); c.hatcol((.12, .33, .36), (.55, .40, .20)); c.hair(HAIR["grey"], seed=4, line=1.6, side=.94, back=.80)
def b_patient(c):
    c.tan(mix=(.44, .47, .40), seed=5, spots=.8); m = c.shirt((.42, .50, .54), 1, long=.5); u, v = np.where(c.jacket, c.p[:, 2], c.t * .62) / .13, c.az / 360 * 2.8 / .13; c.on(m, smooth(.20, .13, np.hypot((u + .5 * (np.floor(v) % 2)) % 1 - .5, v % 1 - .5)), (.20, .32, .46), 2); y = c.p[:, 1]; c.on(m, smooth(.022, .014, np.abs(y)) * (c.p[:, 0] < 0) * c.body, (.26, .33, .37), 3); c.hems(c.jacket, a=.4); c.cloth(c.pants, (.42, .50, .54), 4); c.cloth(c.shoe, (.50, .34, .38), 5); c.hatcol((.40, .48, .52), (.54, .53, .50)); c.hair(HAIR["black"], seed=5, line=1.6, side=1.0, back=.90)
def b_fan(c):
    c.tan(mix=(.50, .41, .30), seed=6); m = c.shirt((.12, .20, .44), 1, sleeves=(.54, .36, .10)); c.on(m, c.word("1", (0, .62), .40, True, 1.0), (.55, .53, .46), 2); c.on(m, c.word("FAN", (0, .72), .26, False, .95), (.55, .53, .46), 2); c.on(m, c.body * smooth(.05, .04, np.abs(c.p[:, 2] - .33 + c.wob())), (.54, .36, .10), 3); c.hems(c.jacket); c.cloth(c.pants, (.30, .30, .33), 4); c.cloth(c.shoe, (.52, .50, .46), 5); c.hatcol((.12, .20, .44), (.54, .36, .10)); c.hair(HAIR["ginger"], seed=6, line=1.6, side=.92, back=.80)
def b_love(c):
    c.tan(hue=.05, sat=1.1, val=.95, seed=7); m = c.cloth(c.jacket, (.52, .34, .38), 1, .7); c.on(m, c.heart(c.flat((0, .64), True, .24)), (.46, .08, .10), 2); c.on(m, c.word("MOM", (0, .65), .13, True, .95), (.57, .54, .49), 3); c.hems(m); c.dirt(m, .4, 6); c.cloth(c.pants, (.20, .20, .24), 4); c.cloth(c.shoe, (.24, .16, .12), 5); c.hatcol((.52, .34, .38), (.46, .08, .10)); c.hair(HAIR["white"], seed=7, line=1.6, side=.92, back=.78)

# ================================================================ the spitter: grandpa with hat, wild side hair and a cane. Hat and cane always stay.
def _old(c, tuft, cane=(.26, .13, .07)): c.cloth(c.tuft, tuft, 21, .7, .1); c.cloth(c.cane, cane, 22, .5, .1)
def p_professor(c):
    c.tan(hue=.03, sat=.75, val=1.0, seed=1); m = c.cloth(c.jacket, (.30, .24, .17), 1); u = c.across() / .05 + np.abs(((c.along() / .055) % 1) - .5) * 1.0; c.on(m, smooth(.55, .40, np.abs((u % 1) - .5) * 2), (.42, .35, .25), 2, .7); c.on(m, c.arm * smooth(.105, .095, np.hypot((c.t - .50) * .5, (np.abs(c.around + 90) % 360) / 360 * .6)), (.22, .12, .07), 3); c.hems(m); c.cloth(c.tee, (.46, .12, .12), 4); c.cloth(c.pants, (.24, .23, .22), 5); c.cloth(c.shoe, (.24, .13, .08), 6); c.hatcol((.30, .24, .17), (.36, .10, .10)); _old(c, (.42, .42, .43))
def p_golfer(c):
    c.tan(hue=-.05, sat=.8, val=1.08, seed=2); m = c.cloth(c.jacket, (.40, .52, .38), 1); c.argyle(m, (.54, .52, .44), (.48, .20, .28), .12, 2); c.hems(m); c.cloth(c.tee, (.54, .53, .48), 3); c.cloth(c.pants, (.46, .20, .26), 4); c.plaid(c.pants, (.54, .50, .42), .11, 4, .5); c.cloth(c.shoe, (.54, .52, .48), 5); c.hatcol((.55, .53, .48), (.46, .20, .26)); _old(c, (.55, .54, .50), (.36, .36, .38))
def p_gent(c):
    c.tan(hue=.08, sat=.55, val=1.0, seed=3); m = c.cloth(c.jacket, (.13, .17, .28), 1); c.on(m, c.bands(c.across(), .06, .10, .08), (.32, .36, .44), 2, .7); c.on(m, c.disc(c.flat((.13, .50), True, .032)), (.48, .10, .12), 3); c.hems(m); c.cloth(c.tee, (.55, .54, .50), 3); c.cloth(c.pants, (.13, .16, .25), 4); c.cloth(c.shoe, (.09, .08, .08), 5); c.hatcol((.14, .17, .27), (.46, .44, .40)); _old(c, (.52, .52, .52), (.10, .09, .09))
def p_cardigan(c):
    c.tan(hue=-.02, sat=.9, val=.9, mix=(.44, .37, .33), seed=4); m = c.cloth(c.jacket, (.36, .11, .15), 1); k = np.abs(((c.along() / .030) % 1) - .5); c.on(m, smooth(.30, .16, k), (.26, .07, .10), 2, .55); y = c.p[:, 1]; [c.on(m, c.disc(c.flat((.02, q), True, .017)), (.50, .42, .28), 3) for q in (.26, .34, .42)]; [c.seam(m, np.where((c.p[:, 0] > 0) & (np.abs(np.abs(y) - .13) < .06), c.p[:, 2] - .33, 1)) for _ in (0,)]; c.hems(m); c.cloth(c.tee, (.48, .47, .42), 4); c.cloth(c.pants, (.32, .30, .25), 5); c.cloth(c.shoe, (.44, .30, .22), 6); c.hatcol((.38, .36, .33), (.36, .11, .15)); _old(c, (.40, .40, .41))
def p_gambler(c):
    c.tan(hue=.14, sat=.7, val=.95, seed=5); m = c.cloth(c.jacket, (.50, .49, .46), 1); c.on(m, c.collar * 1.0, (.30, .12, .36), 2); c.hems(m)
    for f, a in ((True, (.13, .42)), (True, (-.13, .36)), (False, (0, .46))): u, v, ok = c.flat(a, f, .05 if f else .12); c.on(m, smooth(1.05, .92, np.abs(u) * 1.35 + np.abs(v)) * ok, (.44, .08, .10) if f else (.30, .12, .36), 3)
    c.cloth(c.tee, (.30, .12, .36), 4); c.cloth(c.pants, (.48, .47, .44), 5); c.cloth(c.shoe, (.30, .12, .36), 6); c.hatcol((.52, .51, .48), (.30, .12, .36)); _old(c, (.10, .09, .11), (.44, .43, .42))
def p_angler(c):
    c.tan(hue=.02, sat=1.0, val=.95, seed=6); m = c.cloth(c.jacket, (.28, .32, .18), 1); c.on(m, c.arm * 1.0, (.40, .12, .10), 2); a, b = c.bands(c.along(), .11), c.bands(c.across(), .11); c.on(m, c.arm * np.maximum(a, b) * .7, (.10, .10, .11), 2)
    for y in (.13, -.13):
        for k in (.32, .46): u, v, ok = c.flat((y, k), True, .055); q = np.maximum(np.abs(u), np.abs(v)); c.on(m, smooth(1.05, .97, q) * ok, (.34, .38, .22), 3); c.on(m, smooth(.14, .06, np.abs(q - .98)) * ok, (.17, .20, .11), 3); c.on(m, smooth(.14, .06, np.abs(v - .45)) * (q < 1) * ok, (.17, .20, .11), 3)
    c.hems(m); c.cloth(c.tee, (.42, .12, .10), 4); c.cloth(c.pants, (.33, .29, .19), 5); c.cloth(c.shoe, (.17, .22, .15), 6); c.hatcol((.31, .34, .20), (.42, .32, .18)); _old(c, (.42, .19, .06))
def p_tropic(c):
    c.tan(hue=-.09, sat=.8, val=1.1, seed=7); m = c.cloth(c.jacket, (.50, .26, .28), 1); c.blooms(m, [(.56, .52, .42), (.16, .38, .42)], 64, 9, (.042, .058), (.14, .36, .22), (.54, .36, .12)); c.hems(m, a=.4); c.cloth(c.tee, (.54, .53, .48), 3); c.cloth(c.pants, (.50, .46, .36), 4); c.cloth(c.shoe, (.28, .17, .09), 5); c.hatcol((.50, .42, .26), (.16, .38, .42)); _old(c, (.55, .54, .50))

SKINS = {"Fast": dict(jogger=f_jogger, skater=f_skater, pizza=f_pizza, scout=f_scout, soccer=f_soccer, waiter=f_waiter, punk=f_punk, nerd=f_nerd), "Slow": dict(boss=s_boss, trucker=s_trucker, coach=s_coach, butcher=s_butcher, fisher=s_fisher, mechanic=s_mechanic, uncle=s_uncle),
         "Boomer": dict(bbq=b_bbq, wrestler=b_wrestler, sailor=b_sailor, bowler=b_bowler, patient=b_patient, fan=b_fan, love=b_love), "Spitter": dict(professor=p_professor, golfer=p_golfer, gent=p_gent, cardigan=p_cardigan, gambler=p_gambler, angler=p_angler, tropic=p_tropic),
         "Basic": dict(lumber=lumber, suit=suit, varsity=varsity, hivis=hivis, pyjamas=pyjamas, scrubs=scrubs, hawaiian=hawaiian, granny=granny, biker=biker, team=teamshirt, mail=mailman, chef=chef)}


def sheet(kind, names, path):
    z = Zed(kind); rows = []; sp, mid = {"Slow": (2.0, (.1, 0, .85)), "Boomer": (2.15, (.05, 0, .9)), "Spitter": (1.6, (.1, 0, .78))}.get(kind, (1.45, (.1, 0, .72)))
    for g in range(0, len(names), 4):
        row = []
        for n in names[g:g + 4]:
            t = load(OUT / f"{kind.lower()}_{n}.png"); col = t[z.uv[:, 1], z.uv[:, 0]] * 1.6; row += [splat(z.p, z.n, col, 25, 12, 330, sp, mid), splat(z.p, z.n, col, 180, 40, 330, sp, mid)]
        while len(row) < 8: row.append(np.zeros((330, 330, 3)))
        rows.append(np.concatenate(row, 1))
    save(np.concatenate(rows, 0), path)

def areas(kind):
    """Which part of the picture counts as what: a bright colour each, for checking."""
    c = Canvas(kind); c.c[:] = (.5, .5, .5); [c.c.__setitem__(getattr(c, k), v) for k, v in dict(skin=(.2, .6, .2), spike=(1, 0, 1), jacket=(.1, .2, .7), arm=(.1, .5, .8), tee=(.8, .8, .8), collar=(.7, .1, .5), pants=(.5, .3, .1), shoe=(.1, .1, .1), hat=(.8, .5, .1), band=(.1, .1, .9), tuft=(.5, 0, 0), cane=(.9, .2, .2), tie=(1, .1, .1), eye=(1, 1, 0)).items()]
    z = Zed(kind); img = np.full((1024, 1024, 3), .3); img[c.i] = c.c; t = half(img); col = t[z.uv[:, 1], z.uv[:, 0]]; big = kind in ("Slow", "Boomer"); return np.concatenate([splat(z.p, z.n, col, y, p_, 420, 2.3 if big else 1.6, (.1, 0, .85 if big else .75)) for y, p_ in ((20, 10), (110, 10), (180, 25), (0, 60))], 1)

if __name__ == "__main__":
    if "areas" in sys.argv: save(np.concatenate([areas(k) for k in ("Fast", "Slow", "Boomer", "Spitter")], 0), ROOT / "art/previews/people/areas.png"); sys.exit()
    want = sys.argv[sys.argv.index("--") + 1:]
    for kind, S in SKINS.items():
        done = False
        for n, fn in S.items():
            if want and f"{kind}_{n}" not in want and kind not in want: continue
            c = Canvas(kind); fn(c); img, al = c.picture(); save(img, OUT / f"{kind.lower()}_{n}.png", al); done = True; print("SKIN", kind, n)
        if done: sheet(kind, list(S), ROOT / f"art/previews/people/skins_{kind}.png")
