# GRANNY SMITHY: a forge the way a grandmother would set it up. Checked tablecloth for a roof, a pie cooling on the coals, and she knits chain mail.
#   sh tools/bl.sh modelkit art/map_src/armor.py --preview art/previews/armor
# The front (+X) faces the camera. Granny herself (the game's own character) and the dress form that wears the next set are put there by the pack:
# she stands at (.62, -.02), the form's foot is at (.52, 1.12).
WOOD, DARK, BRICK, IRON, CREAM = (.34, .235, .135), (.20, .13, .08), (.36, .15, .10), (.125, .13, .15), (.52, .47, .37)
CLOTH_RED, APPLE, LEAF = (.40, .055, .05), (.27, .46, .07), (.10, .26, .06)
def chunk(size, at=(0, 0, 0), rot=(0, 0, 0), bevel=.18, wonk=.05, seed=0):
    """artkit's chunk with a simpler bevel: there are a lot of them in here."""
    bpy.ops.mesh.primitive_cube_add(size=1, location=at, rotation=rot); o = bpy.context.object; o.data.transform(Matrix.Diagonal((*size, 1))); bm = bmesh.new(); bm.from_mesh(o.data); r = random.Random(seed)
    for v in bm.verts: v.co *= 1 + r.uniform(-wonk, wonk)
    if bevel: bmesh.ops.bevel(bm, geom=bm.edges[:], offset=min(size) * bevel, segments=1, affect="EDGES")
    bm.to_mesh(o.data); bm.free(); return o
def words(s, size, at):
    o = text(s, size, .05, at, (0, 0, math.pi / 2)); m = o.modifiers.new("d", "DECIMATE"); m.decimate_type = "DISSOLVE"; m.angle_limit = .2; bpy.context.view_layer.objects.active = o; bpy.ops.object.modifier_apply(modifier="d"); return o
def post(a, b, r=.05): return paint(tube([a, b], [r, r * .92], 7), "wood", DARK)
def moved(objs, M):
    bpy.context.view_layer.update()
    for o in objs: o.matrix_world = M @ o.matrix_world
def apple(at, r):
    b = paint(lathe([(0, -.80 * r), (.40 * r, -.88 * r), (.78 * r, -.55 * r), (r, .05 * r), (.88 * r, .60 * r), (.50 * r, .82 * r), (.14 * r, .68 * r), (0, .55 * r)], 18), "gel", APPLE); s = paint(tube([(0, 0, .55 * r), (.04 * r, 0, .95 * r), (.16 * r, 0, 1.22 * r)], [.07 * r, .06 * r, .08 * r], 6), "wood", DARK)
    l = paint(chunk((.10 * r, .62 * r, .30 * r), (.08 * r, .38 * r, 1.05 * r), (.5, 0, .3), bevel=.45, wonk=0), "cloth", LEAF); o = [b, s, l]; moved(o, Matrix.Translation(at)); return o
def smithy():
    # floor of planks and four posts
    for i in range(6): paint(chunk((.30, 2.36, .07), (-1.42 + i * .31, 0, .035), (0, 0, .008 * (-1) ** i), bevel=.12, wonk=.01, seed=i), "wood", WOOD if i % 2 else (.29, .195, .11))
    for s in (1, -1): post((-.02, s * 1.10, 0), (-.02, s * 1.08, 1.62)); post((-1.46, s * 1.10, 0), (-1.46, s * 1.08, 2.16))
    for i in range(4): paint(chunk((.06, 2.24, .40), (-1.46, 0, .28 + i * .43), (.01 * (-1) ** i, 0, 0), bevel=.1, wonk=.01, seed=i + 9), "wood", (.27, .185, .11) if i % 2 else WOOD)
    # the roof: her good tablecloth over two beams, with a scalloped hem
    A, B, n, m = Vector((-1.62, 0, 2.24)), Vector((.16, 0, 1.60)), 8, 12; red, white = [], []
    def cloth(u, v): p = A.lerp(B, u); return Vector((p.x, (v - .5) * 2.50, p.z - .07 * math.sin(u * math.pi) - .02 * math.cos(v * math.pi * 4)))
    for k, bag, col in ((0, white, CREAM), (1, red, CLOTH_RED)):
        V, F = [], []
        for i in range(n):
            for j in range(m):
                if (i + j) % 2 == k: q = [cloth(a / n, b / m) for a, b in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))]; b0 = len(V); V += [tuple(x) for x in q] + [tuple(x - Vector((0, 0, .035))) for x in q]; F += [(b0, b0 + 1, b0 + 2, b0 + 3), (b0 + 7, b0 + 6, b0 + 5, b0 + 4)] + [(b0 + (e + 1) % 4, b0 + e, b0 + 4 + e, b0 + 4 + (e + 1) % 4) for e in range(4)]
        paint(mesh(V, F), "cloth", col, stains=.15)
    for j in range(m): y = (j + .5) / m * 2.50 - 1.25; e = cloth(1, (j + .5) / m); paint(lathe([(0, -.018), (.105, -.018), (.105, .018), (0, .018)], 12), "cloth", CREAM if j % 2 else CLOTH_RED).matrix_world = Matrix.Translation(e + Vector((.02, 0, -.045))) @ Matrix.Rotation(math.pi / 2, 4, "Y")
    paint(tube([(-.02, -1.22, 1.62), (-.02, 1.22, 1.62)], [.05, .05], 7), "wood", DARK); paint(tube([(-1.46, -1.22, 2.14), (-1.46, 1.22, 2.14)], [.05, .05], 7), "wood", DARK)
    # the sign, tilted towards the camera, with an apple instead of a dot
    sg = [paint(chunk((.98, 2.24, .10), bevel=.18, wonk=.015), "wood", CREAM, stains=.25)]
    for s in (1, -1): sg.append(paint(chunk((.07, 2.30, .13), (s * .49, 0, .01), bevel=.25, wonk=.01), "metal", IRON)); sg.append(paint(chunk((1.05, .07, .13), (0, s * 1.12, .01), bevel=.25, wonk=.01), "metal", IRON))
    sg += [paint(words("GRANNY", .42, (-.20, -.17, .065)), "metal", (.30, .045, .04)), paint(words("SMITHY", .42, (.22, 0, .065)), "metal", IRON)] + apple((-.20, .87, .15), .155)
    moved(sg, Matrix.Translation((-.62, 0, 2.32)) @ Matrix.Rotation(.66, 4, "Y"))
    for s in (1, -1): post((-1.00, s * .92, 1.95), (-1.00, s * .92, 2.62), .042); post((-.26, s * .92, 1.70), (-.26, s * .92, 2.06), .042)
    # the forge: bricks, coals, a hood with a chimney, and the pie
    fx, fy = -.80, -.62
    for i in range(4):
        for j in range(3): paint(chunk((.68 / 2.02, .29, .155), (fx + .17, fy - .30 + j * .30 + .02 * (-1) ** i, .15 + i * .165), bevel=.14, wonk=.03, seed=i * 5 + j), "stone", BRICK if (i + j) % 3 else (.30, .12, .085))
    paint(chunk((.70, .94, .62), (fx - .02, fy, .38), bevel=.05, wonk=0), "stone", (.24, .11, .085)); paint(chunk((.80, 1.04, .10), (fx + .02, fy, .80), bevel=.2, wonk=.01), "stone", (.33, .31, .29))
    r = random.Random(4)
    for i in range(15): lit(paint(blob(.062 + .03 * r.random(), (fx + r.uniform(-.24, .16), fy + r.uniform(-.32, .32), .87 + .03 * r.random()), n=1, seed=i), "flat", (1, .34, .05) if i % 3 else (1, .62, .15)), (1, .34, .05) if i % 3 else (1, .62, .15))
    paint(lathe([(.46, 0), (.50, .02), (.47, .10), (.17, .52), (.15, .56), (.15, .72), (0, .72)], 4), "metal", (.30, .155, .09), stains=.4).matrix_world = Matrix.Translation((fx - .16, fy, 1.24)) @ Matrix.Rotation(math.pi / 4, 4, "Z"); paint(lathe([(0, 0), (.13, 0), (.13, .62), (.17, .64), (.17, .72), (0, .72)], 12), "metal", IRON).location = (-1.30, fy, 1.90); paint(lathe([(0, .10), (.20, 0), (.21, .02), (0, .18)], 10), "metal", (.30, .155, .09)).location = (-1.30, fy, 2.68)
    p = [paint(lathe([(0, 0), (.17, 0), (.215, .075), (.225, .080), (.205, .085), (0, .11)], 18), "bone", (.46, .28, .10)), paint(ring(.205, .022, (0, 0, .085), n=18, m=6), "bone", (.40, .22, .07))]
    for a in range(3): p += [paint(chunk((.40, .030, .020), (0, -.10 + .10 * a, .108), bevel=.3, wonk=0), "bone", (.52, .33, .13)), paint(chunk((.030, .40, .020), (-.10 + .10 * a, 0, .110), bevel=.3, wonk=0), "bone", (.52, .33, .13))]
    moved(p, Matrix.Translation((fx + .26, fy + .30, .855)) @ Matrix.Scale(.95, 4))
    # shelf with pots and a helmet that is a colander
    paint(chunk((.34, 1.02, .05), (-1.26, .56, 1.16), bevel=.15), "wood", WOOD); paint(chunk((.34, 1.02, .05), (-1.26, .56, .66), bevel=.15), "wood", WOOD)
    paint(lathe([(0, .20), (.10, .19), (.17, .11), (.20, 0), (.24, -.01), (.24, .02), (.21, .03)], 16), "metal", (.36, .39, .42)).location = (-1.24, .28, 1.20)
    for y, c, h in ((.62, (.10, .24, .29), .22), (.90, (.42, .31, .12), .16)): paint(lathe([(0, 0), (.12, 0), (.135, .02), (.135, h), (.15, h + .015), (.13, h + .02), (.12, .04), (0, .04)], 14), "metal", c).location = (-1.24, y, 1.185)
    for k, (y, c) in enumerate(((.30, CLOTH_RED), (.52, (.10, .24, .29)), (.76, (.36, .39, .42)))): paint(blob(.105, (-1.22, y, .79), n=2, wonk=.02, seed=k), "hair", c)                # yarn; the grey ball is chain
    # front left: the anvil on a stump, a cushion under it, and the apple she named the shop after
    paint(lathe([(0, 0), (.27, 0), (.30, .05), (.25, .12), (.24, .36), (.255, .40), (0, .41)], 13), "wood", (.31, .21, .12)).location = (.50, -.86, 0); paint(chunk((.42, .42, .09), (.50, -.86, .45), bevel=.48, wonk=.02), "cloth", (.50, .27, .30))
    paint(chunk((.24, .30, .08), (.50, -.86, .52), bevel=.2), "metal", IRON); paint(chunk((.16, .18, .12), (.50, -.86, .61), bevel=.1), "metal", IRON); paint(chunk((.21, .46, .12), (.50, -.88, .72), bevel=.18, wonk=.01), "metal", (.20, .21, .24)); paint(tube([(.50, -.66, .725), (.50, -.52, .735), (.50, -.42, .75)], [.085, .055, .012], 9), "metal", (.20, .21, .24))
    apple((.50, -.93, .88), .125); paint(tube([(.62, -.62, .055), (.80, -.30, .055)], [.024, .024], 7), "wood", (.36, .25, .14)); paint(chunk((.13, .22, .13), (.60, -.65, .07), (0, 0, .5), bevel=.2), "metal", (.25, .26, .29))
    # front right: the dress form; its chest is .95 above the ground and it turns its back to the street, for that is where the armor is
    f = [paint(lathe([(0, 0), (.25, 0), (.25, .05), (.07, .10), (.05, .16), (.045, .66), (0, .66)], 14), "wood", (.30, .20, .115))]
    f.append(paint(lathe([(0, .60), (.17, .61), (.20, .66), (.19, .76), (.205, .90), (.215, .99), (.17, 1.07), (.075, 1.10), (.065, 1.17), (0, 1.18)], 18), "cloth", (.44, .37, .28))); f[1].scale = (.92, 1.12, 1)
    f.append(paint(lathe([(0, 1.17), (.075, 1.17), (.08, 1.20), (.03, 1.24), (.045, 1.29), (0, 1.33)], 12), "wood", (.30, .20, .115))); moved(f, Matrix.Translation((.52, 1.12, 0)))
    # bulbs along the hem
    paint(tube([(.14, y, 1.56 - .05 * abs(math.sin(y * 3))) for y in (-1.2, -.8, -.4, 0, .4, .8, 1.2)], [.012] * 7, 5), "flat", (.05, .05, .05))
    for y in (-1.0, -.5, 0, .5, 1.0): lit(ball(.05, (.15, y, 1.47), n=1), (1, .62, .22))
    solid((1.55, 2.3, 2.2), (-.72, 0, 1.1)); solid((.55, .55, .9), (.50, -.86, .45)); solid((.5, .5, 1.6), (.62, -.02, .8)); solid((.4, .5, 1.3), (.52, 1.12, .65))
    lamp((-.62, -.45, 1.15), (1, .42, .12), 3.4, .7); lamp((.80, .15, 1.75), (1, .62, .22), 3.8, .55)
MODELS, BUILDINGS = {}, dict(armor_smithy=smithy)
