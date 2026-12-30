# Industrial Black-Hole Trash Compactor Cannon: a dumpster-green cannon with hazard stripes, a funnel with a black hole in it,
# hydraulic rods, a red button and a zombie's hand still sticking out of the side hatch.
#   dex_compactor          in the hand (barrel +X, grip at 0,0,0)
#   dex_compactor_plate    one jaw of the press that slams shut in the street (its face looks +X, origin in the middle of the face)
#   dex_compactor_cube     five dudes, folded: what gets fired (origin in the middle, 1.6 across)
#   dex_compactor_swirl    the arms of the black hole, seen from the front (drawn glowing)
#   sh tools/bl.sh art/model_src/dex_icons.py art/model_src/dex_compactor.py
from math import sin, cos, pi, tau
GREEN, ORANGE, DARK, STEEL = (.10, .27, .13), (.86, .40, .04), (.06, .06, .07), (.48, .52, .58)
VOID, PURPLE, RED = (.015, .0, .03), (.62, .22, 1.0), (.66, .05, .04)
FLESH, FLESH2, SHIRT, JEANS = (.27, .36, .15), (.40, .45, .30), (.30, .20, .09), (.08, .16, .28)


def along(o, x, z=0, y=0):                                   # a lathe stands upright: lay it along the barrel
    o.rotation_euler = (0, pi / 2, 0); o.location = (x, y, z); return o


def hazard(o, n=4):
    return paint(o, "metal", ORANGE, stripes=(DARK, n))


def zhand(at, aim, s=1.0, skin=FLESH):
    """A zombie's hand poking out of something: a wrist and four stiff fingers."""
    a, d = Vector(at), Vector(aim).normalized(); side = d.orthogonal().normalized(); up = d.cross(side)
    paint(tube([a - d * .10 * s, a + d * .10 * s], [.042 * s, .038 * s], 8), "skin", skin)
    paint(chunk((.09 * s,) * 3, a + d * .13 * s, bevel=.35), "skin", skin)
    for k in (-1.5, -.5, .5, 1.5):
        b = a + d * .15 * s + side * k * .025 * s
        paint(tube([b, b + d * .08 * s + side * k * .018 * s, b + d * .12 * s + up * .03 * s + side * k * .025 * s], [.015 * s, .014 * s, .010 * s], 6), "skin", skin)


def dex_compactor():
    paint(chunk((.14, .12, .30), (-.02, 0, -.04), (0, -.28, 0), bevel=.3), "leather", DARK)                     # grip
    paint(chunk((.50, .30, .28), (.04, 0, .20), bevel=.16), "metal", GREEN)                                       # the dumpster
    paint(chunk((.54, .33, .05), (.04, 0, .355), bevel=.3), "metal", (.07, .18, .09))                             # its lid
    paint(tube([Vector((-.08, 0, .37)), Vector((-.08, 0, .42)), Vector((.10, 0, .42)), Vector((.10, 0, .37))], [.018] * 4, 8), "metal", STEEL)
    hazard(chunk((.13, .34, .31), (.29, 0, .19), bevel=.1), 2)
    funnel = [(0, 0), (.12, 0), (.13, .06), (.19, .18), (.27, .27), (.285, .31), (.255, .33), (.225, .29), (.15, .17), (0, .15)]
    paint(along(lathe(funnel, 18), .33, .19), "metal", ORANGE, stripes=(DARK, 3))
    lit(along(lathe([(0, 0), (.14, 0), (.12, .012), (0, .016)], 18), .495, .19), VOID)                            # the black hole
    for i, (r, x) in enumerate(((.252, .648), (.165, .575), (.085, .525))):
        lit(ring(r, .017 - i * .003, (x, 0, .19), (0, pi / 2, 0), 20, 6), PURPLE)
    lit(ball(.026, (.53, 0, .19), n=2), (.9, .75, 1.0))
    for s in (1, -1):                                        # hydraulic rods along the sides
        paint(along(lathe([(0, 0), (.042, 0), (.042, .22), (0, .22)], 10), -.14, .09, s * .185), "metal", STEEL)
        paint(along(lathe([(0, 0), (.022, 0), (.022, .26), (0, .26)], 8), .08, .09, s * .185), "silver", (.62, .66, .72))
        paint(ball(.04, (.34, s * .185, .09), n=2), "metal", DARK)
    lit(ball(.055, (-.14, .045, .39), (1, 1, .65), n=2), RED)                                                     # DO NOT PRESS
    paint(lathe([(0, 0), (.045, 0), (.035, .17), (.052, .18), (.052, .22), (0, .22)], 10), "metal", DARK).location = (-.18, -.07, .36)      # smokestack
    paint(chunk((.19, .03, .16), (.0, -.158, .19), bevel=.2), "metal", DARK)                                      # the side hatch
    zhand((.0, -.235, .21), (.35, -1, .45), 1.05)
    paint(tube([Vector((-.21, 0, .22)), Vector((-.34, 0, .24)), Vector((-.36, 0, .10)), Vector((-.20, 0, .08))], [.035] * 4, 8), "leather", DARK)


def dex_compactor_plate():
    hazard(chunk((.30, 1.9, 1.7), (-.15, 0, 0), bevel=.14, wonk=.02), 3)
    paint(chunk((.10, 1.55, 1.35), (.0, 0, 0), bevel=.2, wonk=0), "metal", STEEL)
    for y in (-.6, -.2, .2, .6):
        for z in (-.5, 0, .5):
            paint(spike((.04, y + (.2 if z == 0 else 0), z), (1, 0, 0), .20, .08, n=6, rings=3), "metal", (.62, .66, .72))
    for z in (-.45, .45):
        paint(tube([Vector((-.3, 0, z)), Vector((-1.15, 0, z))], [.17, .17], 10), "metal", DARK)
        paint(tube([Vector((-1.1, 0, z)), Vector((-1.9, 0, z))], [.10, .10], 10), "silver", (.62, .66, .72))
    paint(chunk((.26, .5, 1.45), (-1.95, 0, 0), bevel=.2), "metal", GREEN)


def dex_compactor_cube():
    r = random.Random(7)
    cols = [("skin", FLESH), ("cloth", SHIRT), ("cloth", JEANS), ("skin", FLESH2), ("cloth", (.34, .09, .07)), ("cloth", (.45, .45, .38)), ("skin", FLESH), ("cloth", (.20, .12, .28))]
    k = 0
    for x in (-.38, .38):                                     # eight squashed lumps, packed tight
        for y in (-.38, .38):
            for z in (-.38, .38):
                kind, c = cols[k]; k += 1
                paint(chunk((.80, .80, .80), (x, y, z), (r.uniform(-.07, .07), r.uniform(-.07, .07), r.uniform(-.07, .07)), bevel=.22, wonk=.07, seed=k), kind, c)
    for axis in (0, 1):                                       # steel straps all the way round
        for off in (-.34, .34):
            size = (.11, 1.62, 1.62) if axis == 0 else (1.62, .11, 1.62)
            for face in range(4):
                if face < 2:
                    at = [0, 0, (1 if face else -1) * .815]; s = [1.66, 1.66, .06]; s[axis] = .12; at[axis] = off
                else:
                    other = 1 - axis; at = [0, 0, 0]; at[axis] = off; at[other] = (1 if face == 3 else -1) * .815
                    s = [0, 0, 1.66]; s[axis] = .12; s[other] = .06
                paint(chunk(tuple(s), tuple(at), bevel=.1, wonk=0), "metal", STEEL)
    # a face pressed flat against two sides
    for sign, axis in ((1, 0), (-1, 1)):
        def p(a, b, d=.80):
            return (sign * d, a, b) if axis == 0 else (a, sign * d, b)
        for a in (-.20, .20):
            lit_eye = ball(.13, p(a, .12, .79), n=2); paint(lit_eye, "eye", (.62, .45, .06), glow=(1, .9, .3), facing=p(0, 0, 1))
            paint(ball(.045, p(a * .8, .12, .93), n=1), "flat", DARK)
        paint(blob(.20, p(.02, -.22, .76), (.55, 1.25, .55) if axis == 0 else (1.25, .55, .55), 2), "flat", (.10, .02, .02))
        for a in (-.12, .10):
            paint(chunk((.07, .07, .09), p(a, -.17, .88), bevel=.2), "bone", (.62, .58, .44))
    zhand((.10, .25, .92), (.2, .3, 1), 3.0)
    zhand((-.20, .92, -.10), (-.3, 1, .25), 2.8, FLESH2)
    zhand((-.92, -.20, .30), (-1, -.3, .35), 2.6)
    paint(tube([Vector((.30, -.35, .72)), Vector((.36, -.42, 1.02))], [.13, .12], 10), "cloth", JEANS)          # a leg and its sneaker
    paint(chunk((.42, .22, .20), (.45, -.42, 1.10), (0, -.25, .1), bevel=.35), "leather", (.62, .60, .55))
    paint(chunk((.44, .23, .06), (.47, -.42, 1.00), (0, -.25, .1), bevel=.3), "flat", (.60, .08, .05))


def dex_compactor_hole():
    paint(ball(1.0, n=3), "flat", VOID, sharp=180)


def dex_compactor_swirl():
    for k in range(5):
        pts, rad = [], []
        for i in range(9):
            t = i / 8; a = k * tau / 5 + t * 2.4; r = .18 + t * 1.05
            pts.append(Vector((t * .25, cos(a) * r, sin(a) * r))); rad.append(.015 + .10 * (1 - t) ** .8)
        lit(tube(pts, rad, 6), PURPLE)


BUILDINGS = {"dex_compactor": dex_compactor}
MODELS = {"dex_compactor_plate": dex_compactor_plate, "dex_compactor_cube": dex_compactor_cube, "dex_compactor_hole": dex_compactor_hole, "dex_compactor_swirl": dex_compactor_swirl}
