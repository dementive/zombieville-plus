# The Genuine Saturn-Ring Hula Defense System: Saturn itself (a small one) on the end of a wine-red gun, ring and all,
# a hula hoop of its own round the middle, and a thermometer that stops at nine hundred.
# A gun in the hand: barrel along +X, up +Z, the grip at 0,0,0.
#   sh tools/bl.sh art/model_src/dex_icons.py art/model_src/dex_saturn.py
from math import sin, cos, pi, tau
WINE, CREAM, DARK, STEEL, ORANGE = (.30, .05, .09), (.68, .58, .40), (.07, .07, .09), (.46, .48, .53), (.72, .34, .08)
HOT, PINK, AMBER = (1.0, .48, .10), (1.0, .28, .55), (1.0, .72, .22)


def along(o, x, z=0, y=0):
    o.rotation_euler = (0, pi / 2, 0); o.location = (x, y, z); return o


def dex_saturn():
    paint(chunk((.14, .12, .30), (-.02, 0, -.04), (0, -.28, 0), bevel=.3), "leather", DARK)
    paint(chunk((.46, .18, .22), (.05, 0, .17), bevel=.35), "metal", WINE)
    paint(chunk((.30, .12, .16), (-.30, 0, .12), (0, -.18, 0), bevel=.35), "metal", CREAM)
    paint(chunk((.07, .15, .24), (-.47, 0, .09), bevel=.3), "leather", DARK)
    paint(along(lathe([(0, 0), (.075, 0), (.065, .26), (0, .26)], 12), .26, .18), "metal", STEEL)
    # Saturn
    paint(blob(.19, (.66, 0, .19), (1, 1, .94), 3, 0), "silk", ORANGE, stripes=(CREAM, 4))
    tilt = (.42, .22, 0)
    for r, th, c in ((.262, .024, HOT), (.312, .022, AMBER), (.356, .015, PINK)):
        o = ring(r, th, (.66, 0, .19), tilt, 28, 5); o.scale = (1, 1, .35); lit(o, c)
    lit(ring(.155, .018, (.05, 0, .17), (0, pi / 2 + .30, 0), 24, 5), PINK)                                        # the hula hoop
    for s in (1, -1):                                        # the gauge
        paint(ring(.074, .016, (-.10, s * .102, .18), (pi / 2, 0, 0), 18, 5), "metal", STEEL)
        o = lathe([(0, 0), (.066, 0), (.066, .010), (0, .010)], 16); paint(o, "flat", (.80, .77, .68)); o.rotation_euler = (-s * pi / 2, 0, 0); o.location = (-.10, s * .093, .18)
        paint(chunk((.070, .010, .014), (-.078, s * .108, .198), (0, -.62, 0), bevel=0, wonk=0), "flat", (.70, .05, .03))
    paint(tube([Vector((-.18, 0, .27)), Vector((-.12, 0, .36)), Vector((.06, 0, .37)), Vector((.18, 0, .28))], [.022] * 4, 8), "metal", STEEL)
    lit(ball(.045, (-.02, 0, .385), n=2), HOT)


BUILDINGS = {"dex_saturn": dex_saturn}


# ---- what the gun does: the ring round the owner (radius 1 = 100 game units, lying flat) and what flies on it
def annulus(r0, r1, z=0, n=48):
    V = [(r * cos(i * tau / n), r * sin(i * tau / n), z) for r in (r0, r1) for i in range(n)]
    F = [(i, i + n, (i + 1) % n + n, (i + 1) % n) for i in range(n)]
    return mesh(V, F + [f[::-1] for f in F])


def dex_saturn_band():                                       # a thin flat band: drawn three times, three sizes, three colours
    colour(annulus(.95, 1.0), HOT)


def dex_saturn_teeth():                                      # the edge that does the cutting: swept blades, so the spin shows
    n = 12
    for k in range(n):
        a = k * tau / n
        P = lambda r, t: (r * cos(a + t), r * sin(a + t), 0)
        pts = [P(.99, 0), P(1.04, .07), P(1.16, .24), P(1.01, .28), P(.99, .30)]
        o = mesh(pts, [(0, 1, 2, 3, 4), (4, 3, 2, 1, 0)]); colour(o, AMBER)
    colour(annulus(.985, 1.02), AMBER)


def dex_saturn_planet():                                     # the rest of Saturn, very small and very upset
    paint(blob(.30, (0, 0, 0), (1, 1, .92), 3, 0), "silk", ORANGE, stripes=(CREAM, 4))
    for r, c in ((.42, CREAM), (.50, (.55, .24, .12))):
        o = ring(r, .030, (0, 0, 0), (.40, .25, 0), 30, 5); o.scale = (1, 1, .30); paint(o, "silk", c)
    for s in (1, -1):
        paint(blob(.075, (.275, s * .105, .09), (.6, 1, 1), 2, 0), "bone", (.90, .88, .80))
        paint(ball(.034, (.325, s * .097, .085), n=1), "flat", (.04, .03, .05))
        paint(tube([Vector((.29, s * .19, .20)), Vector((.325, s * .05, .15))], [.022, .022], 5), "flat", (.20, .07, .03))
    paint(blob(.052, (.285, 0, -.085), (.5, 1, .8), 2, 0), "flat", (.20, .05, .04))


def dex_saturn_rock():
    paint(blob(.16, (0, 0, 0), (1.2, 1, .8), 1, .35, 4), "stone", (.66, .60, .50))


MODELS = {"dex_saturn_band": dex_saturn_band, "dex_saturn_teeth": dex_saturn_teeth, "dex_saturn_planet": dex_saturn_planet, "dex_saturn_rock": dex_saturn_rock}
