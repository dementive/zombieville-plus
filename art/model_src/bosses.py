"""Pack "bosses": what the bosses throw, and what their helpers wear.
  sh tools/bl.sh modelkit art/model_src/bosses.py [name] --preview art/previews/bosses     then copy art/models/bosses_* into packs/bosses/art"""
from math import sin, cos, pi, radians, tau
from pathlib import Path as _P
exec(compile(_P("art/creature_src/bosses.py").read_text(encoding="utf-8").split("\nclass Clown")[0], "bosses", "exec"))     # the little helpers: block, dot, lettering, loft ...
RED, WHITE = (.44, .10, .07), (.55, .53, .46)

def bomb():                                                                      # the kind that only exists in cartoons
    paint(blob(.27, n=3, wonk=.02), "metal", (.17, .18, .25), detail=1.3)
    for a, z in ((0, .1), (1.6, -.3), (3.2, .15), (4.7, -.2), (.8, -.75)):
        d = V((cos(a), sin(a), z)).normalized(); paint(stuck(dot(.085, .015), d * .262, d), "metal", WHITE)
    paint(lathe([(.105, .22), (.10, .33), (.06, .345), (0, .345)], 10), "metal", (.30, .29, .30))
    paint(tube([(0, 0, .33), (.02, 0, .40), (.08, 0, .46), (.15, 0, .47)], [.022] * 4, 6), "cloth", (.46, .40, .27))
    paint(blob(.065, (.17, 0, .47), n=1, wonk=.5), "eye", (1, .45, .08), glow=(1, .85, .3))
def pie():
    paint(lathe([(0, -.09), (.22, -.09), (.31, .0), (.34, .01), (.33, .03)], 18), "silver", STUFF.silver)
    paint(ruffle(.10, .325, .035, 9, .025, .06), "bone", (.46, .29, .12))
    for r, z, k in ((.23, .06, 9), (.15, .13, 7), (.07, .19, 5)): paint(gores_(r, z, k), "cloth", (.62, .59, .50))
    paint(blob(.055, (0, 0, .27), n=2), "chitin", (.50, .06, .06))
def gores_(r, z, k):
    n = k * 3; P = [(0, 0, z + .09)] + [((r + .025 * cos(k * i * tau / n)) * cos(i * tau / n), (r + .025 * cos(k * i * tau / n)) * sin(i * tau / n), z - .03) for i in range(n)] + [(r * .72 * cos(i * tau / n), r * .72 * sin(i * tau / n), z + .06) for i in range(n)]
    F = [(1 + i, 1 + (i + 1) % n, 1 + n + (i + 1) % n, 1 + n + i) for i in range(n)] + [(1 + n + i, 1 + n + (i + 1) % n, 0) for i in range(n)]; return mesh(P, F)
def skier():                                                                     # frozen solid, still in racing position
    jacket, ice = (.46, .16, .08), (.42, .55, .60)
    for s in (1, -1):
        paint(tube([(-.85, s * .15, .02), (.62, s * .15, .02), (.86, s * .15, .09), (.98, s * .15, .20)], [.055, .06, .05, .025], 6), "wood", (.14, .30, .42) if s > 0 else (.42, .33, .10))
        paint(block((.24, .13, .15), (-.02, s * .15, .12), bevel=.3), "leather", (.20, .19, .22))
        paint(tube([(-.03, s * .15, .18), (.20, s * .16, .44), (-.16, s * .11, .60)], [.085, .10, .13], 8), "cloth", (.13, .17, .27))
        paint(tube([(.10, s * .20, .92), (.02, s * .36, .72), (.28, s * .33, .66)], [.10, .085, .07], 7), "cloth", jacket); paint(blob(.09, (.32, s * .32, .66), n=2), "leather", (.42, .37, .22))
        paint(tube([(.36, s * .32, .72), (-.10, s * .36, .62), (-.75, s * .40, .46)], [.018, .018, .014], 5), "metal", STUFF.steel)
    paint(tube([(-.18, 0, .58), (-.04, 0, .82), (.14, 0, 1.0)], [.18, .21, .15], 10), "cloth", jacket, stripes=((.50, .46, .36), 2.2))
    paint(blob(.20, (.24, 0, 1.12), (1, 1, 1), 3, .03), "skin", (.36, .45, .47)); paint(fuse(blob(.215, (.215, 0, 1.20), (1, 1.02, .70), 2, .02)), "cloth", (.16, .32, .30)); paint(blob(.07, (.16, 0, 1.38), n=1, wonk=.3), "fur", WHITE)
    paint(tube([(.36, .15, 1.13), (.435, 0, 1.13), (.36, -.15, 1.13)], [.06, .07, .06], 7), "eye", (.55, .30, .05), glow=(1, .75, .25))
    paint(fuse(blob(.055, (.42, 0, 1.0), (.6, 1.1, .9), 1)), "skin", (.10, .04, .04))
    for x, y, z, L in ((.36, .06, .95, .20), (.33, -.09, .97, .26), (-.12, .15, .60, .18), (-.14, -.12, .58, .2), (.24, .32, .60, .18)): paint(spike((x, y, z), (0, 0, -1), L, .035, n=5, rings=3), "gel", ice)
    paint(blob(.12, (-.30, 0, .84), (1.4, 1.3, .5), 2, .3), "bone", (.60, .64, .66))
def icicle():                                                                    # origin = the tip, it stands on its point
    for x, y, L, r in ((0, 0, 1.25, .20), (.13, .06, .82, .12), (-.12, .09, .72, .11), (-.03, -.15, .90, .12)): paint(spike((x, y, 1.3), (x * -.1, y * -.1, -1), L, r, n=7, rings=5), "gel", (.40, .56, .64), sharp=30)
    paint(blob(.25, (0, 0, 1.32), (1.1, 1.1, .5), 2, .3), "bone", (.62, .66, .68))
def snowball(): paint(blob(.33, n=3, wonk=.16), "bone", (.64, .68, .70)); [paint(blob(.09, (.26 * cos(a), .26 * sin(a), z), n=1, wonk=.3), "bone", (.52, .58, .64)) for a, z in ((0, .1), (2, -.14), (4, .12))]
def slab(top, words, col, seed):
    w, h = .40, 1.05
    o = loft([(-.13, w, -.25, h), (-.10, w * 1.06, -.25, h * 1.03), (.09, w * 1.06, -.25, h * 1.03), (.12, w, -.25, h)], 22, 3.4); o.data.transform(Matrix.Translation((0, 0, 0))); paint(o, "stone", col, moles=3)
    y = .74
    for t, size in words: paint(lettering(t, size, .03, (.135, 0, y)), "flat", (.075, .07, .085)); y -= size * .95
    for a in range(7): paint(blob(.13 + .03 * sin(a * 3), (.24 * cos(a * .9), .42 * sin(a * .9), .02), (1, 1, .7), 1, .3, a), "stone", (.24, .155, .09))
    if top: paint(tube([(0, -.42, .95), (.05, -.25, 1.10), (0, 0, 1.13), (-.05, .2, 1.10)], [.05, .06, .05, .03], 6), "fur", (.17, .26, .10))
def stone1(): slab(True, [("RIP", .30), ("YOU", .22), ("(SOON)", .15)], (.33, .34, .38), 1)
def stone2(): slab(False, [("OOPS", .27), ("1987-", .17), ("2 PM", .17)], (.38, .35, .32), 2)
def coffin():                                                                    # lies on its back, head end at +X
    o = tomb(1.0, .0, .42); paint(o, "wood", (.27, .15, .08), detail=1.3); o = tomb(1.05, .40, .50); paint(o, "wood", (.34, .19, .09), detail=1.3)
    paint(block((.62, .07, .04), (.12, 0, .52), bevel=.3), "gold", STUFF.gold); paint(block((.07, .32, .04), (.28, 0, .52), bevel=.3), "gold", STUFF.gold)
    for s in (1, -1):
        for x in (-.45, .35): paint(tube([(x - .12, s * (.36 if x < 0 else .43), .22), (x - .08, s * (.43 if x < 0 else .50), .20), (x + .08, s * (.43 if x < 0 else .50), .20), (x + .12, s * (.37 if x < 0 else .42), .22)], [.025] * 4, 5), "gold", (.42, .30, .10))
def tomb(k, z0, z1):
    q = [(-.95, .24), (.40, .43), (.95, .27), (.95, -.27), (.40, -.43), (-.95, -.24)]; b = .025
    P = [(x * k * f, y * k * f, z) for z, f in ((z0, .97), (z0 + b, 1), (z1 - b, 1), (z1, .965)) for x, y in q]; n = 6
    return mesh(P, [(i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j) for i in range(3) for j in range(n)] + [tuple(range(5, -1, -1)), tuple(range(18, 24))])
def scoop(col, bits):
    paint(blob(.30, (0, 0, .06), (1, 1, .92), 3, .07, 3), "cloth", col, detail=1.4); paint(ruffle(.10, .36, -.10, 8, .04, .09, .02), "cloth", tuple(c * .9 for c in col), detail=1.4)
    for i in range(14):
        z = .15 + .8 * ((i * .37) % 1); a = i * 2.4; d = V((cos(a) * (1 - z * z) ** .5, sin(a) * (1 - z * z) ** .5, z)); paint(place_(block((.075, .025, .025), bevel=.3), d * .295 + V((0, 0, .055)), d), "flat", bits[i % len(bits)])
def place_(o, p, n): stuck(o, p, n); return o
def scoop1(): scoop((.55, .27, .30), ((.60, .56, .44), (.36, .10, .08)))
def scoop2(): scoop((.30, .50, .38), ((.17, .09, .05), (.12, .07, .04)))
def scoop3(): scoop((.60, .53, .36), ((.50, .12, .10), (.13, .32, .45), (.20, .40, .15)))
def rocket():
    paint(lathe([(0, -.36), (.09, -.36), (.105, -.28), (.13, .10), (.115, .20)], 12), "metal", (.36, .37, .31)); paint(lathe([(.13, .16), (.10, .32), (.05, .42), (0, .45)], 12), "metal", RED); paint(lathe([(.135, .02), (.137, .10), (.132, .13)], 12), "metal", (.48, .43, .24))
    for i in range(4): a = i * pi / 2; o = block((.17, .025, .20), (.17 * cos(a), .17 * sin(a), -.26), (0, 0, a), .25); paint(o, "metal", RED)
    paint(blob(.09, (0, 0, -.40), (1, 1, 1.4), 1, .3), "eye", (1, .4, .06), glow=(1, .85, .35))
    for s in (1, -1): paint(blob(.042, (.105, s * .055, .22), n=1), "eye", (.9, .85, .7), glow=(1, 1, .9), facing=(1, 0, 0))
    for o in list(bpy.context.scene.objects): fuse(o); o.data.transform(Matrix.Rotation(pi / 2, 4, "Y"))
def pump():                                                                      # a small angry pumpkin
    for i in range(8): a = i * tau / 8; paint(fuse(blob(.17, (.13 * cos(a), .13 * sin(a), .02), (1, 1, 1.25), 2, .03, i)), "skin", (.50, .24, .06), detail=1.2)
    paint(tube([(0, 0, .18), (.02, 0, .30), (.09, .03, .37)], [.05, .04, .045], 6), "wood", (.22, .25, .10))
    glow = dict(glow=(1, .85, .3))
    for s in (1, -1): paint(mesh([(.285, s * .05, .06), (.265, s * .17, .13), (.275, s * .05, .15), (.20, s * .05, .06), (.20, s * .17, .13), (.20, s * .05, .15)], [(0, 1, 2)[::s], (3, 5, 4)[::s], (0, 3, 4, 1)[::s], (1, 4, 5, 2)[::s], (2, 5, 3, 0)[::s]]), "eye", (.95, .45, .08), **glow)
    paint(tube([(.25, .17, .02), (.30, .06, -.06), (.305, 0, -.03), (.30, -.06, -.06), (.25, -.17, .02)], [.012, .036, .026, .036, .012], 5), "eye", (.95, .45, .08), **glow)
def seed():
    o = blob(.17, n=2, wonk=.02)
    for v in o.data.vertices: v.co = (v.co.x * (1.45 - .35 * (v.co.x > 0)), v.co.y * (.95 - v.co.x * 1.8), v.co.z * .42)
    paint(o, "bone", (.60, .53, .33)); o = ring(.10, .014, n=12, m=4); o.data.transform(Matrix.Diagonal((1.35, .8, 1, 1))); o.location = (-.02, 0, .062); paint(o, "bone", (.40, .30, .14))
def bubble(word, col, w):                                                        # a speech bubble you can be hit with
    o = loft([(-.06, w * .94, -.19, .19), (-.045, w, -.23, .23), (.045, w, -.23, .23), (.06, w * .94, -.19, .19)], 20, 3.6); paint(o, "bone", (.60, .57, .47))
    paint(mesh([(.04, -.02, -.20), (.04, .16, -.20), (.0, .20, -.40), (-.04, -.02, -.20), (-.04, .16, -.20)], [(0, 2, 1), (3, 4, 2), (0, 3, 2), (1, 2, 4), (0, 1, 4, 3)]), "bone", (.60, .57, .47)); paint(lettering(word, .30, .04, (.07, 0, .0)), "flat", col)
def bla(): bubble("BLAH", (.12, .11, .16), .44)
def tax(): bubble("TAXES", (.42, .06, .04), .50)
def vote(): bubble("VOTE", (.08, .16, .38), .45)
def moneybag():
    paint(lathe([(0, -.24), (.17, -.24), (.27, -.12), (.28, .02), (.20, .17), (.09, .25), (.075, .28), (.15, .38), (.10, .36), (0, .30)], 14), "cloth", (.36, .33, .20), stains=.5, sharp=80); paint(ring(.09, .028, (0, 0, .27), n=12, m=5), "cloth", RED)
    for s in (0, pi): paint(lettering("$", .30, .03, (.275 * cos(s), 0, -.03), (pi / 2, 0, pi / 2 + s)), "flat", (.10, .26, .09))
    paint(tube([(0, .02, .34), (.02, .03, .44), (.09, .04, .48)], [.018] * 3, 5), "cloth", (.20, .16, .12)); paint(blob(.055, (.11, .04, .49), n=1, wonk=.5), "eye", (1, .45, .08), glow=(1, .85, .3))
def ppie():                                                                      # what is left of the Great Gourdon
    paint(lathe([(0, -.02), (.42, -.02), (.58, .15), (.63, .16), (.62, .20)], 22), "silver", STUFF.silver); paint(lathe([(.60, .17), (.59, .25), (.52, .26), (.50, .22)], 22), "bone", (.46, .28, .11), detail=1.4); paint(lathe([(.53, .20), (.30, .225), (0, .23)], 20), "skin", (.48, .24, .07), detail=1.4)
    for r, z, k in ((.17, .27, 8), (.09, .34, 6)): paint(gores_(r, z, k), "cloth", (.62, .59, .50))
def root():                                                                      # comes out of the ground, thorns first
    q = [(0, 0, -.45), (.03, .02, .0), (-.05, .05, .45), (.02, -.04, .85), (.20, -.05, 1.12), (.36, .0, 1.12), (.38, .03, .96)]; paint(tube(q, [.20, .19, .16, .125, .09, .06, .02], 9), "skin", (.20, .27, .10), detail=1.3)
    for i in range(11): k = i / 10 * 3.6 + .9; j = int(k); f = k - j; c = V(q[j]).lerp(V(q[j + 1]), f); a = i * 2.2; r0 = .15 - .017 * k; paint(spike(c + V((cos(a), sin(a), 0)) * r0 * .7, (cos(a), sin(a), .45), .17, .05, n=5, rings=3), "bone", (.44, .42, .24))
    for a in (.6, 2.8, 4.7): paint(tube([(.10 * cos(a), .10 * sin(a), -.1), (.27 * cos(a), .27 * sin(a), .16), (.40 * cos(a + .3), .40 * sin(a + .3), -.02)], [.08, .06, .03], 6), "skin", (.20, .27, .10))
MODELS = {"bosses_" + f.__name__: f for f in (root, bomb, pie, skier, icicle, snowball, stone1, stone2, coffin, scoop1, scoop2, scoop3, rocket, pump, seed, bla, tax, vote, moneybag, ppie)}

def clownnose(b):                                                                # the passengers of a very small car
    p, n = b.surface(0, b.eyes() - .07); o = paint(blob(.105, p + n * .04, n=2, wonk=.02), "chitin", (.50, .08, .06), detail=1.3); o["stuck"] = True
FITTED = {"bosses_nose": clownnose}
