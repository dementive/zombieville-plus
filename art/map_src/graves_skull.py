"""The skull itself: one big painted picture of bone, 17 x 17 tiles, so that nothing repeats. Same numbers as docs/plans/graves.svg and packs/graves/pack.lua.
  sh tools/bl.sh ../art/map_src/graves_skull          writes packs/graves/art/map/graves_skull.png (the bone), graves_pave_gum.png, graves_pave_void.png"""
import numpy as np, OpenImageIO as oiio
from pathlib import Path
R = Path(__file__).resolve().parents[2]; OUT = R / "mods/ZombievillePlus/packs/graves/art/map"; TILES, N, n = 17, 3072, 768     # n: the soft shading is worked out small and blown up
SKULL = [(9,1.3),(12.4,1.9),(15,4.2),(15.6,7.2),(14.8,9.6),(14.3,11),(12.6,11.7),(12.5,13.4),(12,15.6),(9,16.3),(6,15.6),(5.5,13.4),(5.4,11.7),(3.7,11),(3.2,9.6),(2.4,7.2),(3,4.2),(5.6,1.9)]
EYE = [(4.5,7.55),(5.0,6.85),(6.0,6.80),(7.05,7.25),(7.52,7.95),(7.1,8.75),(6.05,9.12),(5.0,8.85)]; EYES = [EYE, [(18 - c, r) for c, r in EYE]]
NOSE = [(9,8.45),(9.5,9.25),(10.2,10.75),(9.95,11.0),(9,10.75),(8.05,11.0),(7.8,10.75),(8.5,9.25)]
CRACK = [(9.2,1.6),(8.5,2.7),(9.6,3.6),(8.7,4.7),(9.3,5.6),(8.2,6.6)]
WRINKLES = [[(6.45,5.45),(6.77,4.96),(7.35,4.45),(8.04,4.11)],[(9.95,4.12),(10.29,4.25),(10.94,4.67),(11.45,5.25),(11.7,5.75)],[(5.2,5.7),(5.45,5.17),(5.76,4.63),(6.16,4.16),(6.62,3.75),(7.15,3.41),(7.71,3.17)],
            [(10.15,3.12),(10.73,3.35),(11.27,3.66),(11.74,4.06),(12.15,4.52),(12.49,5.05),(12.7,5.6)],[(4.3,5.3),(4.55,4.73),(4.95,4.06),(5.44,3.46),(6.02,2.95),(6.68,2.53),(7.39,2.22)],[(11.17,2.45),(11.84,2.85),(12.44,3.34),(12.95,3.92),(13.37,4.58),(13.65,5.2)]]
def curve(p, closed=False, k=8):
    P = [np.array(q, float) for q in p]; m = len(P); at = (lambda i: P[i % m]) if closed else (lambda i: P[max(0, min(m - 1, i))]); out = []
    for i in range(m if closed else m - 1):
        a, b, c, d = at(i - 1), at(i), at(i + 1), at(i + 2)
        for t in np.arange(k) / k: out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(out + ([] if closed else [P[-1]]))
y, x = ((np.mgrid[0:n, 0:n] + .5) / n * TILES).astype(np.float32)
def dist(p, closed):                                                                                   # distance to a line in tiles; negative inside a closed one
    d = np.full((n, n), 99, np.float32); inside = np.zeros((n, n), bool); q = np.roll(p, -1, 0) if closed else p[1:]
    for (ax, ay), (bx, by) in zip(p if closed else p[:-1], q):
        dx, dy = bx - ax, by - ay; t = np.clip(((x - ax) * dx + (y - ay) * dy) / max(1e-9, dx * dx + dy * dy), 0, 1); d = np.minimum(d, np.hypot(x - ax - dx * t, y - ay - dy * t))
        if closed: inside ^= ((ay > y) != (by > y)) & (x < (bx - ax) * (y - ay) / (by - ay if by != ay else 1e-9) + ax)
    return np.where(inside, -d, d) if closed else d
def big(a): # soft enlargement
    g = (np.arange(N) + .5) / N * n - .5; i = np.clip(np.floor(g).astype(int), 0, n - 2); t = np.clip(g - i, 0, 1).astype(np.float32); rows = a[i] * (1 - t)[:, None] + a[i + 1] * t[:, None]; return rows[:, i] * (1 - t)[None] + rows[:, i + 1] * t[None]
def noise(f, seed, size=N):
    g = np.random.default_rng(seed).random((f + 1, f + 1)).astype(np.float32); q = np.arange(size) / size * f; i = q.astype(int); t = (q - i).astype(np.float32); t = t * t * (3 - 2 * t)
    a = g[i][:, i] * (1 - t)[None] + g[i][:, i + 1] * t[None]; b = g[i + 1][:, i] * (1 - t)[None] + g[i + 1][:, i + 1] * t[None]; return a * (1 - t)[:, None] + b * t[:, None]
def smooth(v, lo, hi): t = np.clip((v - lo) / (hi - lo), 0, 1); return t * t * (3 - 2 * t)
def spot(cx, cy, rx, ry): return np.exp(-(((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2))
if __name__ == "__main__":
    rim = -dist(curve(SKULL, True), True); eyes = np.minimum(*[dist(curve(e, True), True) for e in EYES]); nose = dist(curve(NOSE, True), True); crack = dist(np.array(CRACK), False)
    dark = .80 * np.exp(-np.maximum(rim, 0) / .42)                                                       # the dome falls away towards the rim
    dark += .75 * np.exp(-np.maximum(eyes - .30, 0) / .22) + .55 * np.exp(-np.maximum(nose, 0) / .22) + .30 * np.exp(-np.maximum(crack - .2, 0) / .18)
    dark += .55 * (spot(3.0, 7.9, .9, 1.5) + spot(15.0, 7.9, .9, 1.5)) + .45 * (spot(5.6, 10.9, 1.1, .55) + spot(12.4, 10.9, 1.1, .55)) + .25 * spot(9, 15.7, 2.6, .45)          # temples, under the cheekbones, chin
    brow = np.exp(-((eyes - .72) / .20) ** 2) * smooth(8.2 - y, 0, 1.2); cheek = spot(4.55, 9.75, .85, .5) + spot(13.45, 9.75, .85, .5)
    lite = .85 * brow + .75 * cheek + .55 * spot(9, 7.6, .55, 1.0) + .40 * spot(6.4, 3.2, 2.2, 1.1) + .30 * spot(11.6, 3.2, 2.0, 1.1) + .35 * spot(9, 15.0, 1.5, .5)           # light on brows, cheeks, bridge of the nose, forehead
    for w in WRINKLES:                                                                                 # a groove with a lit lip below it: the graves stand in it
        d = dist(curve(w), False); dark += .50 * np.exp(-(d / .13) ** 2); c = np.array([9.0, 7.6]); w2 = curve([tuple(c + (np.array(q) - c) * .945) for q in w]); lite += .45 * np.exp(-(dist(w2, False) / .12) ** 2)
    q = np.random.default_rng(12); hair = np.full((n, n), 9, np.float32)                                # hairline cracks that run out of the big one and in from the rim
    for (cx, cy), a, L in [((8.5,2.7),2.9,7),((9.6,3.6),.3,8),((8.7,4.7),3.3,6),((9.3,5.6),.5,6),((8.2,6.6),2.3,5),((14.9,6.0),3.3,6),((3.1,8.8),.4,5),((12.1,14.6),3.6,5),((5.8,12.9),.2,4)]:
        p = [(cx, cy)]
        for _ in range(L): a += q.uniform(-.75, .75); p.append((p[-1][0] + .24 * np.cos(a), p[-1][1] + .24 * np.sin(a)))
        hair = np.minimum(hair, dist(np.array(p), False))
    spill = np.exp(-np.maximum(eyes - .3, 0) / .35) * .30 + np.exp(-np.maximum(crack - .2, 0) / .22) * .22                                                                      # green light on the bone
    dark, lite, spill, hair = big(np.clip(dark, 0, 1)), big(np.clip(lite, 0, 1)), big(np.clip(spill, 0, 1)), big(hair)
    k = smooth(.5 * noise(24, 1) + .3 * noise(60, 2) + .2 * noise(170, 3), .28, .72)
    px = np.array((.455, .405, .325), np.float32) * (1 - k[..., None]) + np.array((.535, .485, .395), np.float32) * k[..., None]                                                # old bone
    stain = smooth(.6 * noise(17, 5) + .4 * noise(44, 6), .60, .78)[..., None] * .5; px = px * (1 - stain) + np.array((.40, .325, .30), np.float32) * stain                       # and what it has soaked up
    px += (np.array((.665, .615, .50), np.float32) - px) * (lite * .75)[..., None]; px += (np.array((.215, .165, .225), np.float32) - px) * (dark * .85)[..., None]
    px += (np.array((.30, .48, .20), np.float32) - px) * spill[..., None]
    h = smooth(.030 + .012 * (noise(200, 8) - .5) - hair, 0, .012) * .75; px += (np.array((.17, .13, .17), np.float32) - px) * h[..., None]
    px *= (1 + .10 * (noise(420, 9) - .5) + .08 * (noise(1100, 10) - .5))[..., None]                                                                                            # grain
    r = np.random.default_rng(4)                                                                       # pores
    for _ in range(2600):
        cx, cy, s = r.integers(12, N - 12), r.integers(12, N - 12), r.uniform(1.5, 4.5); m = int(s + 3); yy, xx = np.mgrid[-m:m + 1, -m:m + 1]; a = np.clip(s - np.hypot(xx, yy * 1.2) + .5, 0, 1) * r.uniform(.25, .55); px[cy - m:cy + m + 1, cx - m:cx + m + 1] *= (1 - a * .6)[..., None]
    def save(p, name): b = oiio.ImageBuf(oiio.ImageSpec(p.shape[1], p.shape[0], 3, oiio.UINT8)); b.set_pixels(oiio.ROI(), np.ascontiguousarray(np.clip(p, 0, 1).astype("float32"))); b.write(str(name))
    save(px, OUT / "graves_skull.png"); save(px[::4, ::4], R / "art/previews/graves/graves_skull.png")
    import sys; sys.path.insert(0, str(R / "tools")); import groundart as T                              # small grounds without seams
    def ground(name, lo, hi, *f, amp=1): t = T.smooth(T.layers(*f), .25, .75); save(T.mix(lo, hi, t) * (1 + .05 * amp * (T.noise(120, 77) - .5))[..., None], OUT / f"graves_pave_{name}.png")
    ground("gum", (.165, .088, .130), (.225, .120, .160), (3, 3), (7, 2), (17, 1)); ground("void", (.062, .052, .088), (.105, .084, .130), (3, 3), (7, 2), (19, 1)); ground("rim", (.60, .55, .445), (.69, .64, .53), (4, 3), (11, 2), (30, 1))
    print("SKULL painted", px.mean((0, 1)))
