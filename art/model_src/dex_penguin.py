# The Semi-Automatic Tactical Penguin Dispenser: an army-green ammunition drum of a gun, with one penguin in a helmet looking
# out of the hatch on top, a freezing muzzle and icicles, because they like it cold in there.
# A gun in the hand: barrel along +X, up +Z, the grip at 0,0,0. 1 unit = 100 game units.
#   sh tools/bl.sh art/model_src/dex_icons.py art/model_src/dex_penguin.py
from math import sin, cos, pi, tau, radians
from mathutils import Matrix
OLIVE, DRAB, DARK, ORANGE = (.25, .32, .10), (.15, .19, .07), (.06, .065, .08), (.72, .30, .02)
BLACK, WHITE, RED = (.035, .042, .065), (.70, .70, .68), (.50, .05, .03)
ICE = (.35, .80, 1.0)


def along(o, x, z=0, y=0):                                   # a lathe stands upright: lay it along the barrel
    o.rotation_euler = (0, pi / 2, 0); o.location = (x, y, z); return o


def dex_penguin():
    paint(chunk((.14, .12, .30), (-.02, 0, -.04), (0, -.28, 0), bevel=.3), "leather", DARK)                       # grip
    paint(along(lathe([(0, 0), (.13, 0), (.17, .05), (.17, .62), (.148, .66), (0, .66)], 18), -.36, .21), "metal", OLIVE)
    for x in (-.28, .20): paint(ring(.172, .020, (x, 0, .21), (0, pi / 2, 0), 18, 6), "metal", DRAB)
    paint(along(lathe([(.115, 0), (.19, 0), (.196, .11), (.135, .11), (.115, .05)], 18), .29, .21), "metal", DRAB)        # the mouth of the tube
    paint(along(lathe([(0, 0), (.12, 0), (.12, .02), (0, .02)], 18), .34, .21), "flat", (.02, .03, .05))
    lit(ring(.158, .024, (.405, 0, .21), (0, pi / 2, 0), 18, 6), ICE)
    for a, l in ((-pi / 2, .12), (-pi / 2 + .55, .08), (-pi / 2 - .55, .085)):                                     # icicles
        p = Vector((.36, .17 * cos(a), .21 + .17 * sin(a)))
        paint(tube([p, p + Vector((.01, 0, -l))], [.028, .004], 6), "gel", (.55, .78, .92))
    paint(along(lathe([(0, 0), (.12, .0), (.14, .06), (0, .06)], 14), -.43, .21), "metal", DRAB)
    paint(chunk((.10, .10, .09), (.22, 0, .00), bevel=.3), "leather", DARK)                                         # front grip
    for s in (1, -1):                                                                                             # a red star on each side
        V = []
        for k in range(10):
            a, r = pi / 2 + k * pi / 5, .076 if k % 2 == 0 else .032
            V.append((-.04 + r * cos(a), .21 + r * sin(a)))
        pts = [(x, s * .168, z) for x, z in V] + [(x, s * .183, z) for x, z in V]
        paint(mesh(pts, [tuple(range(10)), tuple(range(19, 9, -1))] + [(i, i + 10, (i + 1) % 10 + 10, (i + 1) % 10) for i in range(10)]), "flat", RED)
    # the hatch with a penguin in it, tipped out to the side: the carrier's big head takes up all the room above the gun
    before = set(bpy.context.scene.objects)
    paint(lathe([(.10, .0), (.135, .0), (.13, .055), (.10, .055)], 16), "metal", DRAB).location = (.14, 0, .35)
    paint(chunk((.04, .20, .19), (-.005, 0, .45), (0, -.42, 0), bevel=.2), "metal", OLIVE)                            # the lid, open
    paint(blob(.105, (.14, 0, .46), (1, 1, 1.1), 3, 0), "fur", BLACK)                                              # head
    paint(blob(.082, (.185, 0, .445), (.7, 1.05, .95), 2, 0), "fur", WHITE)
    for s in (1, -1): paint(blob(.020, (.244, s * .038, .48), n=1, wonk=0), "flat", (.01, .01, .02))
    paint(tube([(.23, 0, .442), (.315, 0, .428)], [.036, .006], 8), "bone", ORANGE)
    paint(lathe([(.108, 0), (.128, .006), (.118, .035), (.088, .082), (.045, .11), (0, .118)], 16), "metal", DRAB).location = (.14, 0, .515)
    bpy.context.view_layer.update()                                  # -Y here is the carrier's right: away from the face
    tip = Matrix.Translation((0, 0, .21)) @ Matrix.Rotation(radians(68), 4, "X") @ Matrix.Translation((0, 0, -.21))
    for o in set(bpy.context.scene.objects) - before: o.matrix_world = tip @ o.matrix_world


BUILDINGS = {"dex_penguin": dex_penguin}
