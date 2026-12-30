# The Grade-A Free-Range Poultry Converter: half hen, half blaster. An egg carton for a magazine, a beak for a muzzle with
# an egg in it, a comb on top. Also the egg it fires (a model that shines).
# A gun in the hand: barrel along +X, up +Z, the grip at 0,0,0. 1 unit = 100 game units.
#   sh tools/bl.sh art/model_src/dex_icons.py art/model_src/dex_chicken.py
from math import sin, cos, pi, tau
WHITE, RED, YEL, DARK = (.66, .64, .57), (.55, .045, .035), (.72, .36, .02), (.07, .06, .07)
CARD, EGG = (.30, .27, .22), (.72, .62, .44)


def dex_chicken():
    paint(chunk((.13, .11, .28), (-.02, 0, -.04), (0, -.28, 0), bevel=.3), "leather", (.45, .20, .02))               # grip: a drumstick's colour
    paint(blob(.20, (-.02, 0, .22), (1.55, .80, .95), 3, .04), "fur", WHITE)                                          # the hen
    paint(blob(.13, (.20, 0, .24), (1.15, .80, 1.0), 2, .04, 3), "fur", WHITE)
    for i, (dz, l) in enumerate(((.20, .25), (.12, .30), (.03, .27))):                                                # tail: the stock
        paint(tube([(-.26, 0, .24 + dz * .35), (-.26 - l * .65, 0, .26 + dz * .9), (-.26 - l, 0, .28 + dz * 1.35)], [.075, .055, .012], 8), "fur", (WHITE, (.55, .53, .47), WHITE)[i])
    for s in (1, -1):                                                                                                 # wings on the sides
        paint(blob(.13, (-.08, s * .155, .23), (1.35, .30, .72), 2, .05, 5), "fur", (.52, .50, .44))
        paint(tube([(-.20, s * .165, .22), (-.34, s * .15, .25), (-.42, s * .13, .31)], [.055, .04, .008], 6), "fur", (.52, .50, .44))
        paint(blob(.052, (.265, s * .103, .34), (.8, .7, 1), 2, 0), "bone", (.72, .71, .66))                          # wild eyes
        paint(blob(.024, (.292, s * .132, .345), n=1, wonk=0), "flat", DARK)
    for i, (x, r) in enumerate(((.12, .055), (.21, .072), (.29, .058))):                                              # the comb
        paint(blob(r, (x, 0, .405 + (.02 if i == 1 else 0)), (1, .5, 1.15), 2, 0), "skin", RED)
    paint(blob(.045, (.34, 0, .155), (.8, .7, 1.35), 2, 0), "skin", RED)                                              # wattle
    # the muzzle: an open beak with an egg in it
    paint(tube([(.30, 0, .30), (.46, 0, .305), (.64, 0, .285)], [.098, .068, .010], 10), "bone", YEL)
    paint(tube([(.30, 0, .175), (.45, 0, .14), (.57, 0, .14)], [.080, .052, .010], 10), "bone", (.60, .26, .01))
    lit(blob(.064, (.53, 0, .222), (1.25, 1, 1), 2, 0), (1.0, .86, .50))
    # the magazine: a carton of eggs
    paint(chunk((.30, .15, .10), (.17, 0, .025), bevel=.18), "cloth", CARD)
    for k in range(3):
        x = .075 + k * .095
        paint(blob(.047, (x, 0, -.045), (1, 1, 1.2), 2, 0), "bone", EGG)
        paint(lathe([(0, -.075), (.04, -.07), (.052, -.035), (.050, -.02), (0, -.02)], 10), "cloth", CARD).location = (x, 0, -.005)


def dex_chicken_egg():                                        # what flies out: as wide as a man's head, so that it reads
    lit(blob(.19, (0, 0, 0), (1.35, 1, 1), 3, 0), (1.0, .80, .42))
    lit(ring(.175, .020, (-.02, 0, 0), (0, pi / 2, 0), 16, 6), (1.0, .35, .10))


BUILDINGS = {"dex_chicken": dex_chicken}
MODELS = {"dex_chicken_egg": dex_chicken_egg}
