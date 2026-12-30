# The Family-Size Molecular Cousin Reducer: a fat green jug of shrink juice with a detergent handle, and rings that go from
# big to tiny along the barrel, so you know what it does before you pull the trigger.
# A gun in the hand: barrel along +X, up +Z, the grip at 0,0,0. 1 unit = 100 game units.
#   sh tools/bl.sh art/model_src/dex_icons.py art/model_src/dex_shrink.py
from math import sin, cos, pi, tau
CHROME, DARK, CREAM, PINK = (.55, .58, .64), (.07, .07, .09), (.66, .62, .50), (.55, .06, .30)
JUICE, HOT = (.25, 1.0, .12), (1.0, .18, .62)


def along(o, x, z=0, y=0):                                   # a lathe stands upright: lay it along the barrel
    o.rotation_euler = (0, pi / 2, 0); o.location = (x, y, z); return o


def dex_shrink():
    paint(chunk((.14, .12, .30), (-.02, 0, -.04), (0, -.28, 0), bevel=.3), "leather", DARK)                        # grip
    paint(chunk((.44, .18, .17), (.10, 0, .16), bevel=.3), "metal", CHROME)                                        # the frame
    # the jug: family size, at the back, with a white screw cap and a handle
    paint(along(lathe([(0, 0), (.14, .0), (.19, .05), (.19, .30), (.13, .37), (0, .38)], 16), -.50, .30), "gel", (.14, .50, .10))
    for x in (-.40, -.24): lit(ring(.192, .016, (x, 0, .30), (0, pi / 2, 0), 16, 6), JUICE)
    lit(ball(.07, (-.32, 0, .50), n=2), JUICE)                                                                     # a bubble of juice on top
    paint(tube([(-.44, 0, .44), (-.43, 0, .54), (-.33, 0, .57), (-.21, 0, .54), (-.16, 0, .42)], [.030] * 5, 8), "leather", PINK)
    paint(along(lathe([(0, 0), (.085, 0), (.085, .09), (0, .09)], 12), -.59, .30), "flat", CREAM)
    paint(chunk((.16, .19, .15), (-.02, 0, .29), bevel=.3), "metal", PINK)
    # the barrel: a chrome rod with rings, each smaller than the last
    paint(along(lathe([(0, 0), (.06, 0), (.045, .52), (0, .52)], 12), .12, .22), "metal", CHROME)
    for i, (x, R) in enumerate(((.24, .185), (.38, .140), (.49, .104), (.58, .075), (.65, .052))):
        o = ring(R, .024 - i * .0022, (x, 0, .22), (0, pi / 2, 0), 18, 6)
        lit(o, HOT) if i % 2 == 0 else paint(o, "metal", CHROME)
    lit(ball(.042, (.69, 0, .22), n=2), JUICE)
    # a dial that only goes down
    for s in (1, -1):
        lit(lathe([(0, 0), (.062, 0), (.062, .012), (0, .012)], 16), CREAM).rotation_euler = (-s * pi / 2, 0, 0); bpy.context.object.location = (.10, s * .091, .17)
        paint(chunk((.012, .010, .055), (.085, s * .108, .155), (0, -.9, 0), bevel=0, wonk=0), "flat", (.6, .05, .05))
    paint(chunk((.10, .06, .07), (.26, 0, .07), bevel=.3), "leather", PINK)


BUILDINGS = {"dex_shrink": dex_shrink}
