"""The grounds of the graveyard, one per zone, painted with the recipes of tools/pavingart.py in this map's own colours.
  sh tools/bl.sh ../art/map_src/graves_paving          writes packs/graves/art/map/graves_pave_*.png and a sheet into art/previews/graves"""
import sys; from pathlib import Path; R = Path(__file__).resolve().parents[2]; sys.path.insert(0, str(R / "tools"))
import numpy as np, OpenImageIO as oiio
import pavingart as P, groundart as G
from groundart import N, layers, smooth, noise, spots
OUT = R / "mods/ZombievillePlus/packs/graves/art/map"; Y, X = P.Y / N, P.X / N                     # 0..1: X = to the right, Y = down on the plan
def over(px, rgb, a): return px * (1 - a[..., None]) + np.array(rgb) * a[..., None]
def worn(k=.35, seed=40): return 1 - k * smooth(noise(26, seed) * .6 + noise(60, seed + 1) * .4, .5, .8)     # paint that has seen many hearses
def edge(d, w): return np.clip((w - d) * N / 1.5 + .5, 0, 1)                                           # a line of half width w around d = 0
def tar(): return P.asphalt((.175, .165, .205))
def cobble(): return P.cobble((.375, .345, .445), (.150, .130, .185))
def slabs(): return P.slabs((.50, .475, .535), (.265, .24, .30))
def kerb(): return P.kerb((.53, .505, .56), (.27, .25, .31))
def street(): d = np.minimum(Y, 1 - Y); return over(tar(), (.66, .45, .12), edge(d, .014) * edge(np.abs(X - .5), .22) * worn())   # the dashed line lies on the row itself
def zebra(): d = np.abs((Y * 5) % 1 - .5) / 5; return over(tar(), (.62, .60, .64), edge(d, .052) * worn(.3, 50))
def bays(): d = np.minimum(np.abs((X * 2 + .5) % 1 - .5) / 2, np.minimum(Y, 1 - Y)); return over(tar(), (.60, .58, .62), edge(d, .011) * worn(.3, 60))
def lawn():                                                                                             # mown in stripes by somebody who takes his time
    k = smooth(layers((4, 3), (9, 2), (26, 1)), .25, .75); px = G.mix((.145, .235, .175), (.200, .300, .215), k); s = smooth(np.abs((X * 4) % 1 - .5), .20, .30)
    return px * (.95 + .10 * s)[..., None] * (1 + .10 * (noise(90, 71) - .5))[..., None]
def soil():                                                                                             # furrows from left to right, four to a tile
    f = (Y * 4 + .10 * (noise(5, 80) - .5)) % 1; h = .5 + .5 * np.cos((f - .5) * 2 * np.pi)
    return G.mix((.165, .105, .095), (.345, .225, .165), smooth(h * .8 + .2 * layers((12, 2), (40, 1)), .15, .85)) + .05 * spots(40, 4, 82)[..., None]
def earth(): return G.mix((.265, .205, .195), (.355, .285, .255), smooth(layers((4, 3), (11, 2), (28, 1)), .3, .7)) + .06 * spots(44, 5, 91)[..., None] - .05 * spots(40, 5, 92)[..., None]
if __name__ == "__main__":
    sheet = []
    for f in (cobble, slabs, street, zebra, bays, tar, lawn, soil, earth, kerb): px = f(); P.save(px, f"graves_pave_{f.__name__}", OUT); sheet.append(px[::2, ::2])
    s = np.vstack([np.hstack(sheet[:5]), np.hstack(sheet[5:])]); b = oiio.ImageBuf(oiio.ImageSpec(s.shape[1], s.shape[0], 3, oiio.UINT8)); b.set_pixels(oiio.ROI(), np.clip(s, 0, 1).astype("float32")); b.write(str(R / "art/previews/graves/graves_paving.png")); print("PAVED")
