"""Pack "jobs": the notice board in town, and everything jobs put on the streets. 1 unit = 100 game units, front = +X.
  sh tools/bl.sh modelkit art/map_src/jobs.py [name ...] --preview art/previews/jobs     then copy art/map/jobs_* into the pack"""
WOOD, PLANK, DARK, CORK = (.27, .17, .10), (.36, .25, .15), (.14, .095, .07), (.36, .245, .14)
PAPER, YELLOW, PINK, BLUE, GREEN, INK = (.52, .48, .38), (.55, .47, .20), (.52, .27, .30), (.25, .37, .46), (.30, .42, .24), (.13, .10, .09)
RED, CREAM, TEAL, STEEL, RUBBER = (.40, .08, .06), (.50, .46, .36), (.10, .28, .30), (.34, .36, .38), (.09, .085, .09)
WARM, HOT, CYAN = (1, .58, .20), (1, .10, .05), (.25, .85, 1)
V3 = lambda *p: Vector(p)
def text(s, size=1, depth=.12, at=(0, 0, 0), rot=(math.pi / 2, 0, math.pi / 2), lean=True):
    """modelkit's letters with a third of the triangles."""
    c = bpy.data.curves.new("t", "FONT"); c.body, c.size, c.extrude, c.bevel_depth, c.bevel_resolution, c.align_x, c.align_y, c.resolution_u, c.offset = s, size, depth / 2, 0 if lean else size * .03, 0, "CENTER", "CENTER", 1 if lean else 2, size * .02
    o = bpy.data.objects.new("t", c); bpy.context.scene.collection.objects.link(o); o.location, o.rotation_euler = at, rot
    bpy.context.view_layer.update(); m = bpy.data.objects.new("text", bpy.data.meshes.new_from_object(o)); m.matrix_world = o.matrix_world
    bpy.context.scene.collection.objects.link(m); bpy.data.objects.remove(o); bpy.context.view_layer.objects.active = m; return m
def pin(r, at, n=1): return ball(r, at, n=1)
def bend(o, fn):
    for v in o.data.vertices: v.co = fn(v.co.copy())
    o.data.update(); return o

# ------------------------------------------------------------------------------------------------ the JOBS board
def jobs_board():
    for s in (1, -1):                                                     # two tree trunks instead of planks
        paint(tube([V3(0, s * 1.42, 0), V3(.02, s * 1.40, 1.0), V3(-.02, s * 1.44, 2.0), V3(0, s * 1.40, 2.72)], [.15, .125, .12, .11], 9), "wood", DARK)
        paint(tube([V3(-.45, s * 1.40, .04), V3(.05, s * 1.40, .62)], [.06, .05], 6), "wood", WOOD); paint(blob(.24, (0, s * 1.42, .02), (1.2, 1.1, .5), 2, .2, 3), "stone", STUFF.stone)
    for k, z in enumerate((.62, .98, 1.34, 1.70, 2.04)): paint(chunk((.09, 2.76, .345), (-.04, 0, z), (0, 0, 0), bevel=.10, wonk=.03, seed=k), "wood", PLANK, shift=(-.02, .02, -.01, .015, -.02)[k])
    paint(chunk((.05, 2.50, 1.50), (.03, 0, 1.33), bevel=.03, wonk=0), "cloth", CORK)
    for z in (.50, 2.16): paint(chunk((.15, 2.92, .12), (.03, 0, z), bevel=.12, seed=int(z)), "wood", WOOD)
    # a little shingle roof, and the sign: a crooked board on two chains in front of it
    for s in (1, -1):
        for r in range(3):
            for i in range(7): paint(chunk((.42, .50, .05), (s * (.16 + .24 * r), -1.50 + i * .50 + (.12 if r % 2 else 0), 3.05 - .15 * r), (0, s * .52, .03 * ((i * 7 + r) % 3 - 1)), bevel=.15 if s > 0 else 0, seed=i + r), "wood", (.26, .09, .07) if (i + r) % 3 else (.31, .12, .08))
    paint(tube([V3(0, -1.85, 3.12), V3(0, 1.82, 3.12)], [.07, .07], 7), "wood", DARK)
    paint(chunk((.11, 2.30, .74), (.92, -.02, 2.66), (-.045, 0, 0), bevel=.10, wonk=.05, seed=4), "wood", PLANK, shift=.05); paint(text("JOBS", .66, .05, (.985, -.02, 2.655), (math.pi / 2, .045, math.pi / 2), lean=False), "wood", (.42, .07, .05))
    for s in (1, -1): paint(tube([V3(.90, s * .95, 2.98), V3(.60, s * .95, 2.99)], [.022, .022], 5), "metal", STUFF.iron)
    X = .07
    def note(y, z, w, h, c, t=0, lines=3, pin=HOT, curl=.05):
        o = paint(bend(chunk((.012, w, h), (0, 0, 0), bevel=0, wonk=0), lambda v: v), "cloth", c, stains=.15); o.location, o.rotation_euler = (X, y, z), (t, -curl, 0)
        for k in range(lines): q = paint(chunk((.01, w * (.72 if k < lines - 1 else .42), .022), (0, 0, 0), bevel=0, wonk=0), "flat", INK); dz = h * (.18 - .2 * k); dy = 0 if k < lines - 1 else .15 * w; q.location, q.rotation_euler = (X + .012 - dz * curl, y + dy * math.cos(t) - dz * math.sin(t), z + dz * math.cos(t) + dy * math.sin(t)), (t, -curl, 0)
        lit(ball(.030, (X + .03, y - h * .40 * math.sin(t), z + h * .40), n=1), pin)
    def photo(y, z, t, c, f):
        o = paint(chunk((.014, .30, .35), bevel=0, wonk=0), "cloth", CREAM); o.location, o.rotation_euler = (X + .006, y, z), (t, 0, 0)
        o = paint(chunk((.014, .24, .235), bevel=0, wonk=0), "flat", c); o.location, o.rotation_euler = (X + .014, y - .03 * math.sin(t), z + .035), (t, 0, 0)
        paint(blob(.075, (X + .02, y, z + .02), (.25, 1, 1), 2, .05), "skin", f); paint(chunk((.02, .17, .07), (X + .02, y, z - .055), bevel=.2, wonk=0), "cloth", c, shift=.12)
        lit(ball(.026, (X + .035, y - .14 * math.sin(t), z + .155), n=1), CYAN)
    # the WANTED poster: big, old, in the middle of the left half
    o = paint(chunk((.02, .78, 1.10), bevel=0, wonk=0), "cloth", (.47, .38, .23), stains=.6); o.location, o.rotation_euler = (X, -.70, 1.36), (.03, 0, 0)
    paint(text("WANTED", .165, .012, (X + .02, -.71, 1.78), (math.pi / 2, -.03, math.pi / 2)), "flat", (.26, .05, .04)); paint(text("$5,000", .17, .012, (X + .02, -.69, .93), (math.pi / 2, -.03, math.pi / 2)), "flat", INK)
    paint(chunk((.012, .56, .58), (X + .014, -.70, 1.36), (.03, 0, 0), bevel=0, wonk=0), "flat", (.33, .25, .15))
    paint(blob(.20, (X + .02, -.70, 1.33), (.22, 1, 1.05), 2, .06), "skin", SKIN.olive)
    for s, r in ((1, .055), (-1, .045)): paint(blob(r, (X + .062, -.70 + s * .085, 1.37), (.4, 1, 1), 2, 0), "flat", (.62, .52, .12)); paint(blob(.018, (X + .085, -.70 + s * .085, 1.37), (.5, 1, 1), 1, 0), "flat", INK)
    paint(chunk((.03, .20, .045), (X + .055, -.70, 1.22), bevel=.3), "flat", (.10, .05, .05)); paint(chunk((.05, .46, .05), (X + .04, -.70, 1.50), bevel=.4), "cloth", (.24, .15, .09)); paint(chunk((.05, .27, .13), (X + .04, -.70, 1.565), bevel=.3), "cloth", (.24, .15, .09))
    for y, z in ((-1.04, 1.86), (-.36, 1.87)): lit(ball(.032, (X + .03, y, z), n=1), HOT)
    note(-.02, 1.72, .42, .44, YELLOW, .06); note(.52, 1.76, .38, .36, PINK, -.08, 2, CYAN); note(1.02, 1.62, .40, .52, PAPER, .05, 4); note(.02, 1.14, .36, .42, BLUE, -.06, 3); note(.62, 1.02, .46, .40, YELLOW, .10, 3, CYAN); note(1.04, .98, .32, .34, GREEN, -.12, 2); note(-.06, .74, .40, .26, PAPER, .02, 2)
    photo(.40, 1.36, .12, (.12, .19, .24), SKIN.pale); photo(.80, 1.40, -.10, (.30, .14, .10), (.40, .27, .18)); photo(-1.16, .84, .14, (.17, .22, .12), SKIN.lavender)
    paint(tube([V3(X + .03, .40, 1.52), V3(X + .035, .62, 1.48), V3(X + .03, .80, 1.55), V3(X + .03, 1.02, 1.84)], [.008] * 4, 4), "flat", (.45, .05, .05))   # red thread from photo to photo
    # an old oil lantern on a hook at the right post
    p = V3(.42, 1.44, 1.52); paint(tube([V3(.05, 1.42, 2.08), V3(.30, 1.44, 2.16), V3(.42, 1.44, 2.02)], [.03, .026, .02], 6), "metal", STUFF.iron); paint(ring(.13, .014, p + V3(0, 0, .35), (0, math.pi / 2, 0), 14, 5), "metal", STUFF.iron)
    paint(lathe([(0, -.20), (.15, -.20), (.16, -.13), (.11, -.09), (0, -.09)], 10), "metal", RED).location = p; paint(lathe([(.10, .16), (.13, .18), (.07, .27), (0, .29)], 10), "metal", RED).location = p
    lit(lathe([(.085, -.09), (.125, .02), (.09, .16)], 10), WARM).location = p
    for k in range(4): a = k * math.pi / 2 + .8; paint(tube([p + V3(.14 * math.cos(a), .14 * math.sin(a), -.13), p + V3(.12 * math.cos(a), .12 * math.sin(a), .18)], [.012, .012], 4), "metal", STUFF.iron)
    solid((.55, 3.1, 2.8), (0, 0, 1.4)); lamp((.95, .55, 1.75), WARM, 4.6, .6)

# ------------------------------------------------------------------------------------------------ signs on the ground
def jobs_ring():
    for k in range(12):
        a, b = k * math.tau / 12 + .06, (k + 1) * math.tau / 12 - .06
        q = [V3(r * math.cos(x), r * math.sin(x), z) for z in (0, .02) for r in (.88, 1.0) for x in (a, (a + b) / 2, b)]
        lit(mesh(q, [(6, 7, 10, 9), (7, 8, 11, 10), (3, 4, 1, 0), (4, 5, 2, 1), (0, 1, 7, 6), (1, 2, 8, 7), (9, 10, 4, 3), (10, 11, 5, 4), (0, 6, 9, 3), (2, 5, 11, 8)]), (.30, .85, .25))
def jobs_arrow():
    lit(lathe([(0, -.42), (.30, .02), (.13, .02), (.13, .40), (0, .40)], 4), (.35, .95, .25))
def jobs_pointer():
    q = [(.30, 0), (-.14, .24), (-.04, 0), (-.14, -.24)]
    lit(mesh([V3(x, y, z) for z in (0, .03) for x, y in q], [(4, 5, 6, 7), (3, 2, 1, 0)] + [(k, (k + 1) % 4, (k + 1) % 4 + 4, k + 4) for k in range(4)]), (.35, .95, .25))
def jobs_rope():
    o = paint(tube([V3(k / 10, 0, 0) for k in range(11)], [.022] * 11, 6), "leather", (.40, .30, .17))

# ------------------------------------------------------------------------------------------------ things to pull, guard and find
def wheel(y, x, r=.16, z=None):
    o = paint(lathe([(.03, -.05), (r * .62, -.05), (r, -.045), (r, .045), (r * .62, .05), (.03, .05)], 14), "leather", RUBBER); o.location, o.rotation_euler = (x, y, z or r), (math.pi / 2, 0, 0)
    o = paint(lathe([(0, -.062), (r * .55, -.055), (r * .55, .055), (0, .062)], 10), "metal", CREAM); o.location, o.rotation_euler = (x, y, z or r), (math.pi / 2, 0, 0)
def wagon():                                                              # the little red wagon every garden has
    paint(chunk((1.06, .66, .07), (0, 0, .30), bevel=.2), "metal", RED)
    for s in (1, -1): paint(chunk((1.06, .05, .20), (0, s * .325, .40), bevel=.2, seed=s), "metal", RED); paint(chunk((.05, .66, .20), (s * .52, 0, .40), bevel=.2, seed=s + 3), "metal", RED); paint(chunk((1.0, .012, .05), (0, s * .354, .41), bevel=0, wonk=0), "metal", CREAM)
    for x in (.34, -.34):
        paint(tube([V3(x, -.36, .16), V3(x, .36, .16)], [.022, .022], 6), "metal", STUFF.iron)
        for s in (1, -1): wheel(s * .39, x)
    paint(tube([V3(.50, 0, .24), V3(.64, 0, .34)], [.022, .020], 6), "metal", STUFF.iron); paint(ring(.045, .014, (.66, 0, .36), (math.pi / 2, 0, 0), 10, 5), "metal", STUFF.iron)
def jobs_generator():
    wagon()
    paint(chunk((.60, .46, .34), (-.05, 0, .55), bevel=.14), "metal", (.42, .30, .07)); paint(chunk((.34, .40, .16), (-.12, 0, .78), bevel=.25), "metal", RED); paint(blob(.055, (-.12, 0, .88), n=2), "metal", STUFF.iron)
    for x in (.30, -.40):
        for s in (1, -1): paint(tube([V3(x, s * .27, .34), V3(x, s * .27, .90)], [.024, .024], 6), "metal", STUFF.iron)
        paint(tube([V3(x, -.27, .90), V3(x, .27, .90)], [.024, .024], 6), "metal", STUFF.iron)
    for s in (1, -1): paint(tube([V3(.30, s * .27, .90), V3(-.40, s * .27, .90)], [.024, .024], 6), "metal", STUFF.iron)
    for k in range(4): paint(chunk((.02, .30, .025), (.258, 0, .46 + k * .055), bevel=0), "flat", RUBBER)
    lit(ball(.03, (.26, .15, .70), n=1), HOT); lit(ball(.03, (.26, .05, .70), n=1), (.3, 1, .3)); paint(tube([V3(-.30, -.24, .6), V3(-.36, -.30, .62), V3(-.44, -.30, .80)], [.035, .035, .03], 7), "metal", STUFF.iron)
def jobs_propane():                                                       # Gus' gas bottles and a crate of meat
    wagon()
    for x, y, c in ((-.24, .13, (.45, .45, .42)), (-.22, -.15, (.42, .20, .06))):
        o = paint(lathe([(0, 0), (.13, 0), (.15, .06), (.15, .34), (.11, .43), (.05, .46), (.05, .52), (0, .52)], 14), "metal", c); o.location = (x, y, .335)
        paint(ring(.075, .018, (x, y, .87), n=12, m=5), "metal", STUFF.iron)
    paint(chunk((.40, .44, .24), (.22, 0, .46), bevel=.1), "wood", PLANK)
    for k in range(5): paint(tube([V3(.10 + .06 * k, -.15, .60), V3(.09 + .06 * k, 0, .635 + .01 * (k % 2)), V3(.10 + .06 * k, .15, .60)], [.028, .034, .028], 7), "skin", (.36, .13, .09))
def jobs_cake():                                                          # three floors, one zombie on top
    wagon(); z = .34
    for r, h, c in ((.29, .20, (.50, .30, .33)), (.21, .18, CREAM), (.13, .15, (.50, .30, .33))):
        paint(lathe([(0, 0), (r, 0), (r * 1.02, h * .5), (r, h), (0, h * 1.02)], 18), "cloth", c).location = (0, 0, z)
        for k in range(int(r * 40)): a = k * math.tau / int(r * 40); paint(blob(.032, (r * 1.0 * math.cos(a), r * 1.0 * math.sin(a), z + h), (1, 1, .9), 1), "cloth", CREAM if c != CREAM else (.45, .12, .14))
        z += h
    for k in range(5): a = k * math.tau / 5; p = V3(.075 * math.cos(a), .075 * math.sin(a), z); paint(tube([p, p + V3(0, 0, .10)], [.012, .012], 5), "cloth", (BLUE, YELLOW, PINK, GREEN, RED)[k]); lit(spike(p + V3(0, 0, .10), (0, 0, 1), .05, .015, n=5, rings=3), WARM)

def jobs_truck():                                                         # the ice cream truck, parked with its window to +X
    paint(chunk((1.55, 2.60, 1.30), (0, -.10, 1.10), bevel=.09, wonk=.02), "metal", CREAM); paint(chunk((1.57, 2.62, .34), (0, -.10, .60), bevel=.12, wonk=.02), "metal", (.52, .25, .30))
    paint(chunk((1.42, .85, .78), (0, 1.55, .80), bevel=.16, wonk=.02), "metal", (.52, .25, .30)); paint(chunk((1.36, .55, .62), (0, 1.30, 1.38), bevel=.20, wonk=.02), "metal", CREAM)
    o = paint(chunk((1.18, .03, .40), (0, 1.585, 1.42), (.10, 0, 0), bevel=.2), "flat", (.10, .15, .18)); paint(chunk((1.60, 2.66, .10), (0, -.10, 1.80), bevel=.2), "metal", TEAL)
    for s in (1, -1):
        for y, x in ((-.95, .70), (1.40, .64)): o = paint(lathe([(.03, -.09), (.20, -.09), (.31, -.08), (.31, .08), (.20, .09), (.03, .09)], 14), "leather", RUBBER); o.location, o.rotation_euler = (s * x, y, .31), (0, math.pi / 2, 0); o = paint(lathe([(0, -.11), (.17, -.10), (.17, .10), (0, .11)], 10), "metal", CREAM); o.location, o.rotation_euler = (s * x, y, .31), (0, math.pi / 2, 0)
        lit(ball(.10, (s * .46, 1.975, .80), (1, .4, 1), 2), (1, .85, .55)); paint(chunk((.03, .40, .30), (s * .69, 1.30, 1.40), bevel=.2), "flat", (.10, .15, .18))
    paint(chunk((1.44, .10, .12), (0, 2.0, .50), bevel=.2), "metal", STEEL)
    # the window, a counter and a striped awning
    lit(chunk((.03, 1.25, .52), (.775, -.25, 1.26), bevel=.05, wonk=0), (.85, .55, .25)); paint(chunk((.30, 1.45, .07), (.90, -.25, .97), bevel=.2), "wood", PLANK)
    for k in range(7): paint(chunk((.50, .215, .035), (1.00, -.90 + k * .217, 1.63), (0, .38, 0), bevel=.1, wonk=0), "cloth", RED if k % 2 == 0 else CREAM); paint(blob(.105, (1.225, -.90 + k * .217, 1.535), (.20, 1, .8), 1, 0), "cloth", RED if k % 2 == 0 else CREAM)
    paint(text("ICE CREAM", .30, .03, (.80, -.25, .62)), "metal", CREAM)
    for k, (y, c) in enumerate(((-.70, YELLOW), (-.42, PINK), (-.14, BLUE))): paint(spike((.93, y, 1.24), (0, 0, -1), .20, .055, n=8, rings=3), "cloth", (.40, .26, .12)); paint(blob(.075, (.93, y, 1.27), n=2), "cloth", c)
    # the giant cone on the roof
    c = V3(-.05, -.45, 1.84); o = paint(lathe([(.10, 0), (.17, .02), (.46, .80), (.49, .86), (.40, .88), (0, .88)], 14), "cloth", (.42, .27, .12), plaid=True); o.location = c
    for r, z, col, x, y in ((.46, 1.06, (.54, .30, .34), 0, 0), (.36, 1.52, CREAM, .05, .03), (.25, 1.88, (.30, .19, .11), .02, -.02)): paint(blob(r, c + V3(x, y, z), (1, 1, .84), 3, .05, int(z * 9)), "cloth", col, stains=0)
    paint(blob(.10, c + V3(.02, -.02, 2.14), n=2), "gel", (.45, .05, .06)); paint(tube([c + V3(.02, -.02, 2.2), c + V3(.05, .03, 2.34)], [.012, .01], 5), "wood", DARK)
    for k in range(9): a = k * 2.4; paint(chunk((.10, .03, .03), c + V3(.37 * math.cos(a), .37 * math.sin(a), 1.28 - .10 * (k % 3)), (0, .6, a), bevel=.2), "flat", (YELLOW, BLUE, GREEN)[k % 3])
    for k in range(5): lit(ball(.055, (.80, -1.28 + k * .55, 1.88), n=1), (WARM, (1, .2, .45), (.2, .7, 1))[k % 3])
    solid((1.65, 3.4, 2.6), (0, .28, 1.3)); lamp((1.6, -.25, 1.5), WARM, 5, .8)
def jobs_camera():                                                        # the film set: camera on a tripod, chair, lamp, clapper
    for k in range(3): a = k * math.tau / 3 + .5; paint(tube([V3(.35 * math.cos(a) - .2, .35 * math.sin(a), 0), V3(-.2, 0, .85)], [.035, .03], 6), "wood", WOOD)
    paint(chunk((.60, .26, .34), (-.18, 0, 1.04), bevel=.14), "metal", (.15, .15, .17)); paint(lathe([(0, 0), (.09, 0), (.09, .14), (.13, .22), (.11, .22), (0, .16)], 12), "metal", STUFF.iron).matrix_world = Matrix.Translation((.10, 0, 1.04)) @ Matrix.Rotation(math.pi / 2, 4, "Y")
    for x, r in ((-.30, .17), (-.02, .15)): o = paint(lathe([(0, -.05), (r, -.05), (r, .05), (0, .05)], 16), "metal", (.22, .22, .25)); o.location, o.rotation_euler = (x, 0, 1.36), (math.pi / 2, 0, 0)
    lit(ball(.03, (.13, .11, 1.18), n=1), HOT)
    for s in (1, -1):                                                     # the director's chair
        paint(tube([V3(-.45, .75 + s * .22, .02), V3(-.05, .75 + s * .22, .42)], [.022, .022], 6), "wood", PLANK); paint(tube([V3(-.05, .75 + s * .22, .02), V3(-.45, .75 + s * .22, .42)], [.022, .022], 6), "wood", PLANK); paint(tube([V3(-.42, .75 + s * .23, .40), V3(-.46, .75 + s * .23, .92)], [.022, .022], 6), "wood", PLANK)
    paint(chunk((.42, .46, .035), (-.25, .75, .44), bevel=.2), "cloth", CLOTH.black); paint(chunk((.035, .48, .20), (-.45, .75, .82), bevel=.2), "cloth", CLOTH.black); paint(text("REX", .15, .015, (-.425, .75, .82)), "flat", CREAM)
    paint(tube([V3(-.1, -.80, 0), V3(-.1, -.80, 1.55)], [.03, .025], 6), "metal", STUFF.iron)
    for k in range(3): a = k * math.tau / 3; paint(tube([V3(-.1 + .25 * math.cos(a), -.8 + .25 * math.sin(a), 0), V3(-.1, -.8, .25)], [.02, .02], 5), "metal", STUFF.iron)
    paint(chunk((.22, .34, .30), (-.10, -.80, 1.62), (0, .3, 0), bevel=.15), "metal", (.15, .15, .17)); lit(chunk((.02, .28, .24), (.02, -.80, 1.585), (0, .3, 0), bevel=.1), (1, .9, .65)); solid((.8, 2.0, 1.4), (-.2, 0, .7)); lamp((.7, -.6, 1.3), (1, .85, .6), 5, .9)
def jobs_fridge():                                                        # Granny Mabel's fridge; do not open it
    paint(chunk((.62, .74, 1.42), (0, 0, .76), bevel=.10, wonk=.02), "metal", (.25, .40, .40)); paint(chunk((.07, .70, .92), (.335, 0, .54), bevel=.12, wonk=.02), "metal", (.28, .44, .43)); paint(chunk((.07, .70, .38), (.335, 0, 1.24), bevel=.15, wonk=.02), "metal", (.28, .44, .43))
    for z, h in ((.80, .26), (1.20, .18)): paint(tube([V3(.40, .26, z - h / 2), V3(.43, .26, z), V3(.40, .26, z + h / 2)], [.018, .022, .018], 6), "silver", STUFF.silver)
    for y, z, c, t in ((-.12, .72, YELLOW, .1), (.05, .46, PAPER, -.1), (-.15, 1.25, PINK, .05)): o = paint(chunk((.01, .19, .22), bevel=0, wonk=0), "cloth", c); o.location, o.rotation_euler = (.377, y, z), (t, 0, 0); lit(ball(.02, (.385, y, z + .08), n=1), HOT)
    for s in (1, -1): paint(blob(.05, (.38, -.15 + s * .045, 1.30), (.3, 1, 1), 1), "flat", CREAM)
    solid((.8, .8, 1.5), (0, 0, .75))

def jobs_brain():
    o = paint(blob(.20, (0, 0, .20), (1.15, .95, .80), 4, .03), "gel", (.48, .24, .25))
    for v in o.data.vertices:
        d = v.co - V3(0, 0, .20); g = abs(math.sin(d.x * 34 + 2.2 * math.sin(d.z * 26)) * math.sin(d.z * 30 + 2.0 * math.sin(d.y * 22 + d.x * 9))); k = 1 - .11 * (1 - min(1, g * 2.2)) - .16 * math.exp(-(d.y / .018) ** 2) * (d.z > -.05)
        v.co = V3(0, 0, .20) + d * k
    paint(tube([V3(-.10, 0, .10), V3(-.15, 0, .02)], [.055, .035], 7), "gel", (.40, .18, .20))
def jobs_cone():
    paint(spike((0, 0, .46), (.03, 0, -1), .46, .125, n=10, rings=4), "cloth", (.42, .27, .12), plaid=True)
    paint(blob(.165, (0, 0, .52), (1, 1, .85), 3, .06), "cloth", (.54, .30, .34), stains=0); paint(blob(.125, (.01, .01, .70), (1, 1, .85), 3, .06, 2), "cloth", CREAM, stains=0); paint(blob(.045, (.01, .01, .82), n=2), "gel", (.45, .05, .06))
    for k in range(6): a = k * 1.05; paint(blob(.035, (.15 * math.cos(a), .15 * math.sin(a), .44 - .03 * (k % 2)), (1, 1, 1.5), 1), "cloth", (.54, .30, .34), stains=0)
def jobs_chest():                                                         # open, full of coins
    paint(chunk((.52, .82, .36), (0, 0, .20), bevel=.10), "wood", WOOD)
    for y in (-.32, .32): paint(chunk((.55, .08, .39), (0, y, .20), bevel=.10), "metal", STUFF.iron)
    o = paint(mesh([V3(.27 * math.cos(a), y, .27 * math.sin(a)) for y in (-.42, .42) for a in [k * math.pi / 6 for k in range(7)]], [(k, k + 1, k + 8, k + 7) for k in range(6)] + [(6, 0, 7, 13), tuple(range(6, -1, -1)), tuple(range(7, 14))]), "wood", WOOD); o.location, o.rotation_euler = (-.30, 0, .52), (0, -1.15, 0)
    paint(blob(.33, (0, 0, .36), (.70, 1.12, .34), 3, .16, 5), "gold", STUFF.gold)
    r = random.Random(2)
    for k in range(14): o = paint(lathe([(0, -.014), (.06, -.014), (.06, .014), (0, .014)], 10), "gold", STUFF.gold, shift=.05); a = r.random() * 6.28; q = r.random(); o.location, o.rotation_euler = (.20 * q * math.cos(a), .32 * q * math.sin(a), .48 - .08 * q * q), (r.random() - .5, r.random() - .5, 0)
    for y, c in ((.12, (.50, .05, .09)), (-.16, (.08, .25, .55))): paint(blob(.055, (.06, y, .50), n=1), "gel", c)
def jobs_box():                                                           # a lost parcel with holes in it (something moves inside)
    paint(chunk((.42, .52, .34), (0, 0, .18), bevel=.05, wonk=.04), "cloth", (.38, .27, .15), stains=.4); paint(chunk((.43, .10, .345), (0, 0, .18), bevel=.03), "cloth", (.46, .37, .22)); paint(text("FRAGILE", .10, .01, (.216, 0, .10)), "flat", (.40, .07, .05))
    for y in (-.17, .17): paint(blob(.03, (.212, y, .25), (.3, 1, 1), 1), "flat", INK)
def jobs_lava():                                                          # a puddle of it; radius 1
    n, r = 22, random.Random(5); R = [1 + .10 * math.sin(k * 3 * math.tau / n) + .07 * r.random() for k in range(n)]; P = lambda q, k, z: V3(q * R[k % n] * math.cos(k * math.tau / n), q * R[k % n] * math.sin(k * math.tau / n), z)
    paint(mesh([P(1.0, k, 0) for k in range(n)] + [P(.97, k, .05) for k in range(n)] + [P(.84, k, .035) for k in range(n)], [(k, (k + 1) % n, (k + 1) % n + n, k + n) for k in range(n)] + [(k + n, (k + 1) % n + n, (k + 1) % n + 2 * n, k + 2 * n) for k in range(n)]), "stone", (.10, .06, .05))
    paint(mesh([V3(0, 0, .03)] + [P(.86, k, .03) for k in range(n)], [(0, k + 1, (k + 1) % n + 1) for k in range(n)]), "lava", (.60, .09, .01)); paint(mesh([V3(.05, 0, .037)] + [P(.55, k, .037) + V3(.05 * math.sin(k * 5), 0, 0) for k in range(n)], [(0, k + 1, (k + 1) % n + 1) for k in range(n)]), "lava", (.90, .30, .02))
    for x, y, q in ((.35, .30, .10), (-.40, -.15, .13), (.05, -.50, .08), (-.2, .5, .07)): paint(ball(q, (x, y, .03), (1, 1, .55), 2), "lava", (.95, .42, .04))
    lamp((0, 0, .7), (1, .30, .04), 4, 1.1)
def jobs_dish():                                                          # Bob's listening dish
    for k in range(3): a = k * math.tau / 3; paint(tube([V3(.40 * math.cos(a), .40 * math.sin(a), 0), V3(0, 0, .60)], [.035, .03], 6), "metal", STUFF.iron)
    M = Matrix.Translation((0, 0, .98)) @ Matrix.Rotation(.75, 4, "Y"); o = paint(lathe([(0, 0), (.30, .06), (.56, .24), (.58, .23), (.31, .03), (.08, -.05), (0, -.05)], 18), "metal", (.42, .44, .42)); o.matrix_world = M
    o = paint(tube([V3(0, 0, .02), V3(0, 0, .42)], [.02, .015], 6), "metal", STUFF.iron); o.matrix_world = M; o = lit(ball(.05, n=2), HOT); o.matrix_world = M @ Matrix.Translation((0, 0, .44)); paint(chunk((.30, .36, .30), (-.02, 0, .60), bevel=.15), "metal", (.20, .25, .15)); solid((.7, .7, 1.2), (0, 0, .6))
def jobs_xmark():                                                         # X marks the spot
    for s in (1, -1): paint(chunk((1.0, .17, .02), (0, 0, .015), (0, 0, s * .8), bevel=.3, wonk=.08, seed=s), "flat", (.38, .05, .04))

BUILDINGS = {k: v for k, v in globals().items() if k.startswith("jobs_") and callable(v)}
