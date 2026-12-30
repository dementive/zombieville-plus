# The Interdimensional Trapdoor Blunderbuss: a pirate's gun with a bell you could lose a cousin in, somewhere else at
# the bottom of the bell, and a little trapdoor on top that never quite shuts.
# A gun in the hand: barrel along +X, up +Z, the grip at 0,0,0.
#   sh tools/bl.sh art/model_src/dex_icons.py art/model_src/dex_trapdoor.py
from math import sin, cos, pi, tau
WOOD, BRASS, IRON, DARK, PLANK = (.34, .16, .06), (.62, .42, .10), (.20, .21, .25), (.05, .04, .08), (.50, .30, .11)
VOID, EDGE = (.55, .18, 1.0), (.85, .60, 1.0)


def along(o, x, z=0, y=0):
    o.rotation_euler = (0, pi / 2, 0); o.location = (x, y, z); return o


def dex_trapdoor():
    paint(chunk((.14, .11, .30), (-.02, 0, -.04), (0, -.34, 0), bevel=.35), "wood", WOOD)                          # grip
    paint(tube([Vector((.02, 0, .10)), Vector((-.20, 0, .09)), Vector((-.38, 0, .02)), Vector((-.56, 0, -.05))], [.075, .070, .085, .120], 10), "wood", WOOD)    # the stock
    paint(chunk((.05, .15, .25), (-.57, 0, -.055), (0, -.3, 0), bevel=.3), "gold", BRASS)
    paint(chunk((.62, .13, .12), (.20, 0, .10), bevel=.35), "wood", WOOD)                                          # forestock
    paint(along(lathe([(0, 0), (.11, 0), (.105, .40), (.115, .52), (.155, .68), (.245, .82), (.29, .86), (.25, .88), (.19, .80), (.12, .66), (0, .62)], 20), -.04, .22), "gold", BRASS)    # the bell
    for x, r in ((.04, .118), (.30, .115)):
        paint(ring(r, .022, (x, 0, .22), (0, pi / 2, 0), 18, 5), "metal", IRON)
    lit(along(lathe([(0, 0), (.165, 0), (.165, .012), (0, .012)], 20), .75, .22), VOID)                            # elsewhere
    lit(ring(.100, .014, (.768, 0, .22), (0, pi / 2, 0), 18, 4), EDGE)
    lit(ring(.050, .012, (.772, 0, .22), (0, pi / 2, 0), 14, 4), EDGE)
    paint(tube([Vector((.005, 0, .30)), Vector((-.075, 0, .40)), Vector((-.02, 0, .45)), Vector((.02, 0, .42))], [.028, .024, .022, .018], 8), "metal", IRON)   # flintlock
    # the little trapdoor on top
    for y in (-.085, .085):
        paint(chunk((.23, .030, .035), (.32, y, .345), bevel=.2, wonk=0), "metal", IRON)
    for x in (.205, .435):
        paint(chunk((.030, .20, .035), (x, 0, .345), bevel=.2, wonk=0), "metal", IRON)
    lit(chunk((.20, .14, .012), (.32, 0, .336), bevel=0, wonk=0), VOID)
    a = 1.05                                                                                                       # open, hinged at the back
    cx, cz = .205 + cos(a) * .105, .362 + sin(a) * .105
    for y in (-.052, 0, .052):
        paint(chunk((.215, .048, .028), (cx, y, cz), (0, -a, 0), bevel=.2, wonk=.02), "wood", PLANK)
    paint(chunk((.035, .165, .016), (cx + .032 * sin(a) * -1 + .03 * cos(a), 0, cz + .032 * cos(a) + .03 * sin(a)), (0, -a, 0), bevel=.1, wonk=0), "metal", IRON)
    paint(ring(.028, .008, (cx + .06 * cos(a) - .03 * sin(a), 0, cz + .06 * sin(a) + .03 * cos(a)), (0, -a, 0), 10, 4), "metal", IRON)


BUILDINGS = {"dex_trapdoor": dex_trapdoor}


# ---- what the gun does: the trapdoor itself (the black of the hole is drawn by the game). 1 = 100 game units
def dex_trapdoor_frame():                                    # an iron-cornered square of timber, inside 2 x 2
    for x, y, sx, sy in ((1.09, 0, .20, 2.38), (-1.09, 0, .20, 2.38), (0, 1.09, 1.98, .20), (0, -1.09, 1.98, .20)):
        paint(chunk((sx, sy, .12), (x, y, .02), bevel=.15, wonk=.02), "wood", WOOD)
    for x in (1.09, -1.09):
        for y in (1.09, -1.09):
            paint(chunk((.30, .30, .15), (x, y, .03), bevel=.2), "metal", IRON)


def dex_trapdoor_door():                                     # one half: hinged on the line x = 0, reaching to x = 1
    for k in range(4):
        paint(chunk((.98, .48, .09), (.50, -.75 + k * .50, 0), bevel=.14, wonk=.02, seed=k), "wood", PLANK)
    for y in (-.62, .62):
        paint(chunk((.82, .15, .12), (.42, y, 0), bevel=.2, wonk=0), "metal", IRON)
        paint(ring(.075, .032, (.04, y, 0), (pi / 2, 0, 0), 10, 5), "metal", IRON)
    o = ring(.13, .032, (.80, 0, .065), n=14, m=5); paint(o, "gold", BRASS)


MODELS = {"dex_trapdoor_frame": dex_trapdoor_frame, "dex_trapdoor_door": dex_trapdoor_door}
