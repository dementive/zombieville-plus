# The Reverse-Tuesday Chrono Rifle: brass and teal, a clock on each side, rings that glow, and it is also a toaster.
# A gun in the hand: barrel along +X, up +Z, the grip at 0,0,0. 1 unit = 100 game units.
#   sh tools/bl.sh art/model_src/dex_icons.py art/model_src/dex_chrono.py
from math import sin, cos, pi, tau
BRASS, TEAL, DARK, CREAM = (.55, .36, .08), (.04, .24, .27), (.07, .07, .09), (.62, .58, .46)
GLOW, AMBER = (.45, .25, 1.0), (1.0, .55, .10)


def along(o, x, z=0, y=0):                                   # a lathe stands upright: lay it along the barrel
    o.rotation_euler = (0, pi / 2, 0); o.location = (x, y, z); return o


def dex_chrono():
    paint(chunk((.14, .12, .30), (-.02, 0, -.04), (0, -.28, 0), bevel=.3), "leather", DARK)                     # grip
    paint(chunk((.56, .19, .23), (.10, 0, .17), bevel=.22), "metal", TEAL)                                        # body
    paint(chunk((.34, .15, .19), (-.34, 0, .13), (0, -.16, 0), bevel=.3), "wood", (.30, .13, .05))                # stock
    paint(chunk((.08, .17, .27), (-.52, 0, .10), bevel=.25), "metal", BRASS)
    paint(along(lathe([(0, 0), (.075, 0), (.070, .44), (.10, .46), (.11, .56), (.062, .56), (.05, .50), (0, .50)], 16), .36, .18), "metal", BRASS)
    for i, x in enumerate((.45, .57, .69)):
        lit(ring(.115 - i * .006, .020, (x, 0, .18), (0, pi / 2, 0), 18, 6), GLOW)
    lit(ball(.055, (.91, 0, .18), n=2), GLOW)
    for s in (1, -1):                                        # a clock on each side
        paint(ring(.108, .022, (.08, s * .105, .17), (pi / 2, 0, 0), 20, 6), "metal", BRASS)
        lit(lathe([(0, 0), (.095, 0), (.095, .012), (0, .012)], 20), CREAM).rotation_euler = (-s * pi / 2, 0, 0); bpy.context.object.location = (.08, s * .096, .17)
        paint(chunk((.014, .012, .078), (.08, s * .113, .20), bevel=0, wonk=0), "flat", DARK)
        paint(chunk((.058, .012, .014), (.105, s * .114, .17), bevel=0, wonk=0), "flat", DARK)
    paint(chunk((.36, .16, .11), (.05, 0, .32), bevel=.3), "metal", (.62, .63, .66))                              # the toaster
    for s in (1, -1):
        paint(chunk((.27, .030, .016), (.05, s * .036, .376), bevel=0, wonk=0), "flat", DARK)
    paint(chunk((.21, .034, .16), (.04, .036, .41), bevel=.28), "cloth", (.62, .34, .10))                         # toast, popping
    lit(chunk((.13, .040, .09), (.04, .036, .42), bevel=.2), (.95, .72, .30))
    lit(ball(.030, (.25, 0, .385), n=2), AMBER)
    paint(tube([Vector((-.16, 0, .28)), Vector((-.28, 0, .36)), Vector((-.36, 0, .28)), Vector((-.33, 0, .19))], [.022] * 4, 8), "leather", DARK)


def dex_chrono_toast():
    """A slice that comes flying out of the rifle: crust around, soft middle, a pat of butter."""
    crust, crumb, butter = (.42, .21, .07), (.52, .42, .22), (.55, .50, .16)
    for s, z in ((1, 0.0),):
        paint(chunk((.07, .34, .30), (0, 0, z), bevel=.25), "wood", crust)
        for x in (.038, -.038):
            paint(chunk((.012, .27, .23), (x, 0, z), bevel=.2), "flat", crumb)
        for y in (-.08, .08):
            paint(blob(.095, (0, y, z + .15), (.36, 1, .8), 2, .02), "wood", crust)
        paint(chunk((.02, .09, .08), (.05, .02, z + .02), (.4, 0, 0), bevel=.3), "cloth", butter)


BUILDINGS = {"dex_chrono": dex_chrono}
MODELS = {"dex_chrono_toast": dex_chrono_toast}
