# The Moon-Certified Anti-Gravity Uncle Persuader: a dusty violet cannon with a dish on the front, rings that float,
# the Moon riding on top (it certifies things personally) and the rosette it handed out.
# A gun in the hand: barrel along +X, up +Z, the grip at 0,0,0. 1 unit = 100 game units.
#   sh tools/bl.sh art/model_src/dex_icons.py art/model_src/dex_gravity.py
from math import sin, cos, pi, tau
BODY, SILVER, DARK, MOON, CRATER = (.17, .10, .30), (.56, .60, .68), (.07, .07, .09), (.58, .58, .54), (.33, .33, .32)
CYAN, VIOLET = (.25, .90, 1.0), (.60, .35, 1.0)


def along(o, x, z=0, y=0):                                   # a lathe stands upright: lay it along the barrel
    o.rotation_euler = (0, pi / 2, 0); o.location = (x, y, z); return o


def dex_gravity():
    paint(chunk((.14, .12, .30), (-.02, 0, -.04), (0, -.28, 0), bevel=.3), "leather", DARK)
    paint(chunk((.50, .22, .24), (.05, 0, .17), bevel=.35), "metal", BODY)                                         # body
    paint(chunk((.26, .14, .17), (-.30, 0, .12), (0, -.20, 0), bevel=.35), "metal", SILVER)                        # stock
    paint(along(lathe([(0, 0), (.09, 0), (.08, .22), (.11, .25), (.25, .42), (.27, .46), (.23, .47), (.09, .33), (0, .33)], 18), .28, .18), "silver", SILVER)   # the dish
    paint(along(lathe([(0, 0), (.022, 0), (.022, .28), (0, .28)], 8), .60, .18), "metal", DARK)                    # the needle in the middle of it
    lit(ball(.060, (.90, 0, .18), n=2), CYAN)
    for x, r in ((.80, .15), (.93, .105), (1.03, .065)):                                                          # rings that float in front, on nothing
        lit(ring(r, .019, (x, 0, .18), (0, pi / 2, 0), 16, 4), VIOLET if x == .93 else CYAN)
    # the Moon, in person (ahead of the grip and not too high: the holder's head is above the back of the gun)
    k = .82; old = Vector((-.08, 0, .44)); mid = Vector((.22, 0, .39))
    def at(x, y, z): return mid + (Vector((x, y, z)) - old) * k
    paint(blob(.17 * k, mid, (1, 1, 1), 3, .03, 2), "stone", MOON)
    for p, r in (((-.5, .7, .5), .060), ((.35, -.8, .4), .048), ((-.7, -.5, -.3), .042), ((-.2, .25, .95), .052)):    # craters, lying flat on it
        d = Vector(p).normalized(); o = paint(blob(r * k, (0, 0, 0), (1, 1, .28), 2, 0), "stone", CRATER); o.location = mid + d * .165 * k; o.rotation_euler = d.to_track_quat("Z", "Y").to_euler()
    for s in (1, -1):                                                                                             # it looks where you aim
        paint(ball(.040 * k, at(.068, s * .060, .47), n=2), "bone", (.80, .80, .76))
        paint(ball(.019 * k, at(.102, s * .058, .47), n=1), "flat", (.04, .04, .06))
    paint(tube([at(.072, -.05, .375), at(.092, 0, .362), at(.072, .05, .375)], [.011 * k, .012 * k, .011 * k], 6), "flat", DARK)
    lit(ring(.175 * k, .012, at(-.08, 0, .29), (0, 0, 0), 16, 4), CYAN)                                           # its seat
    for s in (1, -1):                                        # the certificate: a rosette on each side
        for k in range(8):
            a = k * tau / 8
            paint(blob(.036, (.04 + .072 * cos(a), s * .118, .17 + .072 * sin(a)), (1, .35, 1), 1, 0), "cloth", (.62, .07, .07))
        paint(ball(.060, (.04, s * .120, .17), (1, .4, 1), n=2), "gold", (.66, .46, .08))
        for dx, tilt in ((-.035, .25), (.04, -.25)):
            paint(chunk((.045, .012, .13), (.04 + dx, s * .122, .045), (0, tilt, 0), bevel=.1, wonk=0), "cloth", (.62, .07, .07))


BUILDINGS = {"dex_gravity": dex_gravity}


# ---- what the gun does: the ring under each lifted cousin, and the Moon itself coming to certify the landing
def dex_gravity_ring():                                      # radius 1 = 100 game units; shines with whatever colour the game gives it
    colour(ring(1.0, .070, (0, 0, 0), n=28, m=4), CYAN)
    for k in range(4):
        a = k * tau / 4 + pi / 4
        colour(mesh([(1.10 * cos(a - .16), 1.10 * sin(a - .16), 0), (1.34 * cos(a), 1.34 * sin(a), 0), (1.10 * cos(a + .16), 1.10 * sin(a + .16), 0)], [(0, 1, 2), (2, 1, 0)]), CYAN)


def dex_gravity_moon():                                      # middle of the ball at 0,0,0; looks along +X
    R = .72
    paint(blob(R, (0, 0, 0), (1, 1, 1), 3, .025, 2), "stone", (.66, .66, .60))
    for p, r in (((-.5, .7, .4), .22), ((.0, -.9, .35), .19), ((-.7, -.5, -.3), .17), ((-.2, .2, .95), .22), ((.3, .85, -.4), .15), ((-.9, .1, .3), .14), ((.55, -.25, .72), .11)):
        d = Vector(p).normalized(); o = paint(blob(r, (0, 0, 0), (1, 1, .24), 2, 0), "stone", (.42, .42, .40)); o.location = d * R * .985; o.rotation_euler = d.to_track_quat("Z", "Y").to_euler()
    for s in (1, -1):                                        # it is very serious about this
        paint(blob(.16, (R * .91, s * .24, .14), (.6, 1, 1), 2, 0), "bone", (.86, .86, .82))
        paint(ball(.070, (R * 1.06, s * .22, .13), n=2), "flat", (.04, .04, .06))
        paint(tube([Vector((R * .93, s * .42, .40)), Vector((R * 1.0, s * .26, .36)), Vector((R * 1.0, s * .10, .31))], [.040, .050, .035], 6), "hair", (.26, .26, .27))
    paint(tube([Vector((R * .93, -.26, -.27)), Vector((R * 1.0, -.09, -.20)), Vector((R * 1.0, .09, -.20)), Vector((R * .93, .26, -.27))], [.030, .045, .045, .030], 6), "flat", (.13, .10, .10))
    for k in range(10):                                      # its own rosette
        a = k * tau / 10
        paint(blob(.095, (R * .72 + .02 * cos(a), -.45 + .17 * cos(a), -.45 + .17 * sin(a)), (.5, 1, 1), 1, 0), "cloth", (.66, .07, .07))
    paint(ball(.14, (R * .79, -.45, -.45), (.55, 1, 1), n=2), "gold", (.72, .52, .10))


MODELS = {"dex_gravity_ring": dex_gravity_ring, "dex_gravity_moon": dex_gravity_moon}
