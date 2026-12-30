# Uncle Dex's table: a folding table with a purple cloth, humming merchandise, a neon sign and a crate that leaks light.
# A building: faces +X, stands on the ground, 1 unit = 100 game units; a player is about 1.4 tall.
#   sh tools/bl.sh art/model_src/dex_icons.py art/model_src/dex_stall.py
from math import sin, cos, pi, tau
BRASS, TEAL, DARK, STEEL = (.45, .30, .09), (.05, .22, .26), (.08, .08, .10), (.34, .36, .40)
CLOTH, WOOD, CARD = (.20, .08, .30), (.28, .17, .09), (.36, .26, .14)
GREEN, PURPLE, PINK, AMBER = (.30, 1.0, .45), (.55, .28, 1.0), (1.0, .25, .65), (1.0, .60, .12)


_text = text
def text(s, size=1, depth=.12, at=(0, 0, 0), rot=(pi / 2, 0, pi / 2)):
    """Raised letters with a third of the triangles."""
    o = _text(s, size, depth, at, rot); M = o.matrix_world.copy(); bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=size * .012); bm.to_mesh(o.data); bm.free(); m = o.modifiers.new("d", "DECIMATE"); m.ratio = .3; bpy.context.view_layer.objects.active = o; bpy.ops.object.modifier_apply(modifier="d"); return o


def dex_stall():
    # the table: a cloth to the ground on the front and sides, so the legs never show
    paint(chunk((.80, 2.10, .07), (0, 0, .72), bevel=.15), "wood", WOOD)
    paint(chunk((.04, 2.06, .66), (.40, 0, .36), bevel=.1, wonk=.02), "cloth", CLOTH)
    for s in (1, -1):
        paint(chunk((.74, .04, .66), (0, s * 1.02, .36), bevel=.1, wonk=.02), "cloth", CLOTH)
    lit(text("UNCLE DEX", .27, .03, (.43, 0, .44)), GREEN)
    lit(text("ANYTHING U NEED", .13, .02, (.43, 0, .20)), AMBER)
    # goods on the table: a ray gun on a stand, a jar with something alive, a glowing egg
    paint(chunk((.20, .42, .09), (.05, .62, .80), bevel=.2), "leather", DARK)
    paint(chunk((.14, .46, .14), (.05, .62, .93), bevel=.25), "metal", TEAL)
    for i, y in enumerate((.90, .97, 1.04)):
        lit(ring(.085 - i * .014, .018, (.05, y - .05, .93), (pi / 2, 0, 0), 16, 6), PURPLE)
    paint(lathe([(0, .75), (.17, .75), (.17, .80), (0, .80)], 16), "metal", BRASS).location = (0, -.10, 0)
    lit(ball(.12, (0, -.10, .98), n=3), GREEN)
    for k in range(4):
        a = k * tau / 4
        paint(tube([Vector((.14 * cos(a), -.10 + .14 * sin(a), .80)), Vector((.15 * cos(a), -.10 + .15 * sin(a), 1.02)), Vector((0, -.10, 1.17))], [.014] * 3, 6), "metal", STEEL)
    lit(blob(.13, (.02, -.72, .90), (1, 1, 1.35), 3, .04), PINK)
    paint(lathe([(0, .75), (.14, .75), (.10, .82), (0, .82)], 12), "metal", DARK).location = (.02, -.72, 0)
    # the sign on two poles behind the table
    for s in (1, -1):
        paint(tube([Vector((-.45, s * .95, 0)), Vector((-.45, s * .95, 2.05))], [.045, .04], 8), "metal", STEEL)
    paint(chunk((.09, 2.20, .46), (-.45, 0, 2.20), bevel=.15), "wood", DARK)
    lit(text("DEX'S", .34, .03, (-.39, -.55, 2.19)), PINK)
    lit(text("LASERS", .30, .03, (-.39, .40, 2.19)), GREEN)
    for y in (-1.02, 1.02):
        lit(ball(.075, (-.45, y, 2.50), n=2), AMBER)
    # crates: one is leaking
    paint(chunk((.52, .52, .46), (-.15, 1.40, .23), (0, 0, .25), bevel=.1), "wood", CARD)
    lit(chunk((.44, .06, .04), (-.15, 1.40, .47), (0, 0, .25), bevel=0, wonk=0), GREEN)
    paint(chunk((.46, .46, .40), (-.20, -1.40, .20), (0, 0, -.3), bevel=.1), "wood", WOOD)
    paint(chunk((.38, .38, .32), (-.20, -1.38, .56), (0, 0, .2), bevel=.1), "wood", CARD)
    solid((.90, 2.20, 1.0), (0, 0, .50))


BUILDINGS = {"dex_stall": dex_stall}
