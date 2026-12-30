# The Hyper-Elastic Meteor Pinball Howitzer: a candy-red cannon cut out of a pinball table. A wide mouth, the meteor under a
# glass hump, flippers on the sides, two bumpers, and the plunger spring at the back. Also the meteor it fires.
# A gun in the hand: barrel along +X, up +Z, the grip at 0,0,0. 1 unit = 100 game units.
#   sh tools/bl.sh art/model_src/dex_icons.py art/model_src/dex_pinball.py
from math import sin, cos, pi, tau
RED, BLUE, CHROME, DARK, YEL = (.55, .035, .03), (.035, .09, .36), (.56, .59, .66), (.06, .06, .08), (.74, .52, .03)
HOT, CYAN, AMBER = (1.0, .30, .05), (.20, .85, 1.0), (1.0, .72, .10)


def along(o, x, z=0, y=0):                                   # a lathe stands upright: lay it along the barrel
    o.rotation_euler = (0, pi / 2, 0); o.location = (x, y, z); return o


def meteor(r, at, glow=True):
    o = blob(r, at, n=2, wonk=.16, seed=4)
    paint(o, "stone", (.20, .13, .11))
    for k, (a, b) in enumerate(((0, .2), (2.1, -.3), (4.2, .5), (1.0, 1.2), (3.2, -1.1), (5.3, -.6))):
        lit(blob(r * .30, Vector(at) + Vector((cos(a) * cos(b), sin(a) * cos(b), sin(b))) * r * .80, n=1, wonk=0), HOT if k % 2 else AMBER)


def dex_pinball():
    paint(chunk((.14, .12, .30), (-.02, 0, -.04), (0, -.28, 0), bevel=.3), "leather", DARK)                       # grip
    paint(chunk((.50, .24, .22), (.0, 0, .18), bevel=.25), "metal", RED)                                           # the cabinet
    for s in (1, -1):
        paint(chunk((.46, .012, .055), (.0, s * .125, .13), bevel=.1, wonk=0), "metal", CHROME)
        for k in range(3): lit(ball(.026, (-.14 + k * .13, s * .126, .22), n=1), (AMBER, CYAN, AMBER)[k])
        # a flipper on each side
        paint(tube([(.02, s * .15, .06), (.30, s * .24, .04)], [.052, .026], 8), "bone", YEL)
        paint(ball(.033, (.02, s * .165, .06), n=1), "metal", CHROME)
    # the barrel: short, fat, flared
    paint(along(lathe([(0, 0), (.11, 0), (.11, .16), (.14, .28), (.21, .38), (.225, .40), (.20, .42), (.135, .34), (0, .34)], 18), .22, .20), "metal", BLUE)
    lit(ring(.213, .024, (.625, 0, .20), (0, pi / 2, 0), 20, 6), CYAN)
    paint(ring(.118, .022, (.32, 0, .20), (0, pi / 2, 0), 16, 6), "metal", CHROME)
    meteor(.092, (.60, 0, .20))                                                                                    # one up the spout
    meteor(.085, (-.03, 0, .37))                                                                                   # and one on show
    for y in (-1, 1): paint(tube([(.10, y * .085, .29), (.08, y * .062, .43), (-.03, 0, .475), (-.14, -y * .062, .43), (-.16, -y * .085, .29)], [.013] * 5, 6), "metal", CHROME)
    # two bumpers
    for x, z in ((.18, .31),):
        paint(lathe([(0, 0), (.055, 0), (.048, .05), (0, .05)], 12), "metal", CHROME).location = (x, 0, z - .02)
        lit(lathe([(0, .0), (.085, .005), (.072, .035), (0, .05)], 14), (1.0, .20, .35)).location = (x, 0, z + .03)
    # the plunger
    paint(tube([(-.25, 0, .19), (-.48, 0, .19)], [.026, .026], 8), "metal", CHROME)
    for k in range(5): paint(ring(.062, .015, (-.28 - k * .042, 0, .19), (0, pi / 2, 0), 14, 5), "metal", CHROME)
    paint(blob(.078, (-.52, 0, .19), (.8, 1, 1), 3, 0), "bone", RED)


def dex_pinball_ball():                                       # the shot: a real meteor, glowing through its cracks
    meteor(.34, (0, 0, 0))


BUILDINGS = {"dex_pinball": dex_pinball}
MODELS = {"dex_pinball_ball": dex_pinball_ball}
