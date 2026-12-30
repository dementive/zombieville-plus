# The Gold-Dipped Satellite Finger 9000: a golden hand that points (that is the whole interface), with a red laser in
# the fingertip, a dish on the wrist and two solar panels, because it has to talk to the raccoon.
# A gun in the hand: barrel along +X, up +Z, the grip at 0,0,0.
#   sh tools/bl.sh art/model_src/dex_icons.py art/model_src/dex_satellite.py
from math import sin, cos, pi, tau
GOLD, DARK, WHITE, PANEL, NAVY = (.70, .48, .09), (.07, .07, .09), (.76, .76, .74), (.07, .15, .46), (.05, .07, .16)
RED, BLUE = (1.0, .07, .05), (.25, .65, 1.0)


def along(o, x, z=0, y=0):
    o.rotation_euler = (0, pi / 2, 0); o.location = (x, y, z); return o


def dex_satellite():
    paint(chunk((.14, .12, .30), (-.02, 0, -.04), (0, -.28, 0), bevel=.3), "leather", DARK)
    paint(along(lathe([(0, 0), (.10, 0), (.11, .10), (.095, .34), (0, .34)], 14), -.30, .17), "metal", NAVY)        # the sleeve
    paint(along(lathe([(0, 0), (.135, 0), (.14, .05), (.135, .10), (0, .10)], 16), .02, .17), "cloth", WHITE)      # the shirt cuff
    paint(blob(.16, (.27, 0, .17), (1.05, .95, .95), 3, .02), "gold", GOLD)                                        # the palm
    paint(tube([Vector((.30, 0, .26)), Vector((.50, 0, .275)), Vector((.70, 0, .27)), Vector((.82, 0, .265))], [.070, .064, .054, .046], 10), "gold", GOLD)     # the finger
    paint(blob(.050, (.83, 0, .265), (1.2, 1, 1), 2, 0), "gold", GOLD)
    lit(ball(.036, (.895, 0, .265), n=2), RED)
    for i, z in enumerate((.19, .11, .04)):                                                                        # the other three, curled
        paint(tube([Vector((.30, -.04, z + .02)), Vector((.43 - i * .015, -.02, z)), Vector((.40 - i * .015, .07, z - .01)), Vector((.30, .10, z))], [.050, .048, .045, .042], 8), "gold", GOLD)
    paint(tube([Vector((.24, .10, .22)), Vector((.33, .14, .27)), Vector((.44, .09, .31))], [.065, .050, .040], 8), "gold", GOLD)          # thumb
    # the dish on the back of the hand (not the wrist: the holder's head is there)
    paint(tube([Vector((.28, 0, .29)), Vector((.27, 0, .37))], [.022, .018], 8), "metal", WHITE)
    d = lathe([(0, 0), (.06, .008), (.12, .045), (.15, .085), (.135, .090), (.06, .035), (0, .025)], 18); paint(d, "metal", WHITE); d.location = (.27, 0, .36); d.rotation_euler = (0, .55, 0)
    paint(tube([Vector((.285, 0, .39)), Vector((.385, 0, .52))], [.008, .008], 5), "metal", DARK)
    lit(ball(.026, (.390, 0, .527), n=1), RED)
    # one solar wing, on the outer side (+Y is where the holder's chest is)
    paint(tube([Vector((-.14, -.08, .16)), Vector((-.15, -.19, .17))], [.020, .020], 6), "metal", WHITE)
    paint(chunk((.34, .30, .024), (-.13, -.33, .18), (-.22, 0, 0), bevel=.1, wonk=0), "silk", PANEL)
    for k in (-.09, .0, .09):
        paint(chunk((.012, .29, .030), (-.13 + k, -.33, .18), (-.22, 0, 0), bevel=0, wonk=0), "flat", WHITE)
    lit(chunk((.10, .012, .040), (-.15, -.110, .17), bevel=0, wonk=0), BLUE)


BUILDINGS = {"dex_satellite": dex_satellite}


# ---- what the gun does: the satellite that comes down to do it (with its third astronaut's replacement on board),
# the column of light, the red sight on the ground and the dashes of the line
def dex_satellite_sat():                                     # middle at 0,0,0, the dish looks down
    paint(chunk((.72, .62, .50), (0, 0, 0), bevel=.2), "gold", GOLD)
    paint(chunk((.76, .66, .09), (0, 0, .06), bevel=.1, wonk=0), "metal", (.45, .46, .50))
    d = lathe([(0, .02), (.10, .0), (.26, -.09), (.36, -.22), (.32, -.23), (.14, -.12), (0, -.09)], 20); paint(d, "metal", WHITE); d.location = (0, 0, -.30)
    paint(tube([Vector((0, 0, -.30)), Vector((0, 0, -.62))], [.025, .018], 6), "metal", DARK)
    lit(ball(.055, (0, 0, -.63), n=2), RED)
    for s in (1, -1):
        paint(tube([Vector((0, s * .30, 0)), Vector((0, s * .52, 0))], [.040, .040], 8), "metal", WHITE)
        paint(chunk((.56, .80, .045), (0, s * .92, 0), (0, -.18, 0), bevel=.08, wonk=0), "silk", PANEL)
        for k in (-.14, 0, .14):
            paint(chunk((.020, .79, .058), (k, s * .92, .18 * k), (0, -.18, 0), bevel=0, wonk=0), "flat", WHITE)
    # the raccoon
    fur, mask, pale = (.34, .32, .31), (.08, .07, .08), (.72, .70, .66)
    paint(blob(.20, (-.05, 0, .42), (1, .95, 1.15), 3, .06), "fur", fur)
    paint(blob(.13, (.06, 0, .40), (.6, .8, 1.0), 2, .04), "fur", pale)
    paint(blob(.19, (.05, 0, .72), (1, 1.12, .92), 3, .04), "fur", fur)
    paint(blob(.085, (.22, 0, .66), (1.15, 1, .75), 2, .03), "fur", pale); paint(ball(.035, (.315, 0, .675), n=1), "flat", mask)
    for s in (1, -1):
        paint(blob(.075, (.185, s * .095, .755), (.55, 1.25, .85), 2, 0), "fur", mask)
        paint(ball(.032, (.232, s * .085, .765), n=2), "bone", (.90, .90, .84)); paint(ball(.016, (.260, s * .082, .765), n=1), "flat", mask)
        paint(spike((.0, s * .14, .86), (0, s * .35, 1), .14, .065, n=6, rings=3), "fur", fur)
        paint(blob(.075, (.07, s * .14, .255), (1.5, .9, .7), 2), "fur", mask)                                    # feet
    paint(tube([Vector((.02, .17, .52)), Vector((.14, .27, .62)), Vector((.17, .31, .80))], [.065, .055, .045], 7), "fur", fur); paint(ball(.062, (.18, .315, .84), n=2), "fur", mask)     # waving
    paint(tube([Vector((.0, -.17, .52)), Vector((.14, -.22, .40)), Vector((.24, -.17, .34))], [.065, .055, .045], 7), "fur", fur); paint(ball(.055, (.26, -.16, .33), n=2), "fur", mask)
    pts = [Vector((-.18, 0, .34)), Vector((-.34, .02, .36)), Vector((-.46, .05, .46)), Vector((-.50, .07, .62)), Vector((-.47, .08, .78))]
    for i in range(4):
        paint(tube([pts[i], pts[i + 1]], [(.075, .095, .100, .085, .02)[i], (.095, .100, .085, .02)[i]], 8), "fur", mask if i % 2 else fur)


def dex_satellite_beam():                                    # a column 1 unit wide and 10 tall standing on 0,0,0
    colour(mesh([(.5 * cos(i * tau / 14), .5 * sin(i * tau / 14), z) for z in (0, 10) for i in range(14)], [(i, (i + 1) % 14, (i + 1) % 14 + 14, i + 14) for i in range(14)]), (1.0, .85, .5))


def dex_satellite_mark():                                    # the sight: two thin rings and four ticks, radius 1
    for r, t in ((1.0, .065), (.55, .05)):
        o = ring(r, t, (0, 0, 0), n=32, m=4); o.scale = (1, 1, .4); colour(o, RED)
    for k in range(4):
        a = k * tau / 4
        colour(box((.55, .11, .03), (1.0 * cos(a), 1.0 * sin(a), 0), (0, 0, a)), RED)
    colour(ball(.14, (0, 0, 0), (1, 1, .3), n=1), RED)


def dex_satellite_dash():                                    # from 0 to 1 along +X: stretched between two points of the line
    colour(mesh([(0, -.09, 0), (1, -.09, 0), (1, .09, 0), (0, .09, 0)], [(0, 1, 2, 3)]), RED)


MODELS = {"dex_satellite_sat": dex_satellite_sat, "dex_satellite_beam": dex_satellite_beam, "dex_satellite_mark": dex_satellite_mark, "dex_satellite_dash": dex_satellite_dash}
