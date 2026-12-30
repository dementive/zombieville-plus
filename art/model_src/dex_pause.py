# Grandma's Atomic Pause Button: a great big red button on grandma's knitted remote, with a pause sign at the front, electrons
# going round it, a lace doily under the button, her reading glasses and the ball of wool she was not done with.
# A gun in the hand: barrel along +X, up +Z, the grip at 0,0,0. 1 unit = 100 game units.
#   sh tools/bl.sh art/model_src/dex_icons.py art/model_src/dex_pause.py
from math import sin, cos, pi, tau
KNIT, ROSE, CREAM, DARK = (.30, .10, .40), (.60, .20, .36), (.72, .68, .56), (.07, .06, .08)
CHROME, BEIGE, MINT = (.55, .58, .64), (.52, .43, .28), (.10, .40, .34)
CYAN, REDLIT = (.25, .85, 1.0), (1.0, .05, .03)


def along(o, x, z=0, y=0):                                   # a lathe stands upright: lay it along the barrel
    o.rotation_euler = (0, pi / 2, 0); o.location = (x, y, z); return o


def dex_pause():
    paint(chunk((.14, .12, .30), (-.02, 0, -.04), (0, -.28, 0), bevel=.3), "cloth", ROSE)                          # grip, in a sock
    paint(chunk((.56, .22, .16), (.02, 0, .15), bevel=.3), "metal", BEIGE)                                          # the remote
    for k in range(4):                                                                                             # knitted cosy round the back half
        paint(chunk((.062, .250, .190), (-.21 + k * .068, 0, .15), bevel=.4), "cloth", KNIT if k % 2 == 0 else ROSE)
    # THE button
    paint(lathe([(0, 0), (.15, 0), (.162, .012), (.15, .024), (0, .024)], 24), "cloth", CREAM).location = (.08, 0, .225)          # the doily
    for k in range(10): a = k * tau / 10; paint(ball(.030, (.08 + .158 * cos(a), .158 * sin(a), .236), (1, 1, .45), n=1), "cloth", CREAM)
    paint(lathe([(0, 0), (.11, 0), (.10, .055), (0, .055)], 18), "metal", CHROME).location = (.08, 0, .245)
    lit(lathe([(0, .0), (.092, .0), (.098, .055), (.078, .11), (.045, .135), (0, .142)], 18), REDLIT).location = (.08, 0, .295)
    # the front: a pause sign in a chrome hoop, electrons going round
    paint(along(lathe([(0, 0), (.075, 0), (.065, .10), (0, .10)], 14), .28, .16), "metal", CHROME)
    for y in (-.052, .052): lit(chunk((.05, .052, .22), (.46, y, .16), bevel=.25, wonk=0), CYAN)
    paint(ring(.165, .022, (.44, 0, .16), (0, pi / 2, 0), 18, 5), "metal", CHROME)
    for tilt, spin in ((.75, 0), (-.75, 0)):
        o = ring(.215, .010, (.41, 0, .16), (tilt, pi / 2 - .25, spin), 20, 4); paint(o, "metal", (.62, .46, .12))
    bpy.context.view_layer.update()
    for o, a in zip([q for q in bpy.context.scene.objects if q.type == "MESH"][-2:], (.9, 3.9)):
        lit(ball(.038, o.matrix_world @ Vector((.215 * cos(a), .215 * sin(a), 0)), n=2), CYAN)
    # her glasses, folded on the side, and her wool with two needles
    for s in (1,):
        for x in (-.02, .14): paint(ring(.052, .010, (x, s * .122, .15), (pi / 2, 0, 0), 14, 5), "metal", (.62, .46, .12))
        paint(tube([(.03, s * .124, .15), (.09, s * .124, .15)], [.008, .008], 5), "metal", (.62, .46, .12))
    paint(blob(.105, (-.34, 0, .17), n=2, wonk=.05), "cloth", MINT)
    for k in range(3): paint(ring(.102, .012, (-.34, 0, .17), (k * 1.05 + .3, k * .7, 0), 12, 4), "cloth", (.14, .50, .42))
    for s in (1, -1):
        paint(tube([(-.30, s * .03, .20), (-.52, s * .14, .42)], [.011, .011], 6), "metal", CHROME)
        paint(ball(.026, (-.525, s * .143, .425), n=1), "bone", REDLIT if s > 0 else (.9, .7, .1))


BUILDINGS = {"dex_pause": dex_pause}
