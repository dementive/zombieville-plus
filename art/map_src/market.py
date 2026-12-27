# The black market: the back half of a van (he could not afford the front half), opened up as a shop.
# The front of the shop (+X) faces the camera; the dealer himself is a puppet put there by the pack.
import os
exec(compile(open(os.path.join(os.getcwd(), "art/model_src/market.py"), encoding="utf-8").read(), "market.py", "exec"), globals())
def chunk(size, at=(0, 0, 0), rot=(0, 0, 0), bevel=.18, wonk=.05, seed=0):
    """artkit's chunk with a simpler bevel: there are a lot of them in here."""
    bpy.ops.mesh.primitive_cube_add(size=1, location=at, rotation=rot); o = bpy.context.object; o.data.transform(Matrix.Diagonal((*size, 1))); bm = bmesh.new(); bm.from_mesh(o.data); r = random.Random(seed)
    for v in bm.verts: v.co *= 1 + r.uniform(-wonk, wonk)
    if bevel: bmesh.ops.bevel(bm, geom=bm.edges[:], offset=min(size) * bevel, segments=1, affect="EDGES")
    bm.to_mesh(o.data); bm.free(); return o
def goods(fn, at, scale=1, yaw=0, ratio=.45, pitch=0, roll=0):
    """One of the gadgets, on display, with fewer triangles."""
    old = set(bpy.context.scene.objects); fn(); bpy.context.view_layer.update(); M = Matrix.Translation(at) @ Matrix.Rotation(yaw, 4, "Z") @ Matrix.Rotation(pitch, 4, "Y") @ Matrix.Rotation(roll, 4, "X") @ Matrix.Scale(scale, 4)
    for o in [o for o in bpy.context.scene.objects if o not in old]:
        o.matrix_world = M @ o.matrix_world
        if ratio < 1 and len(o.data.polygons) > 24: m = o.modifiers.new("d", "DECIMATE"); m.ratio = ratio; bpy.context.view_layer.objects.active = o; bpy.ops.object.modifier_apply(modifier="d")
def van():
    PAINT, PAINT2, RUST, INSIDE, WARM = (.13, .19, .21), (.40, .38, .31), (.30, .15, .07), (.21, .15, .10), (1, .62, .22)
    W, L = .95, 1.55
    # the shell: a rounded box without a back, seen from above most of the time
    prof = [(-W, .34), (-W - .02, .85), (-W + .01, 1.45), (-W + .10, 1.86), (-W + .30, 2.04), (0, 2.09), (W - .30, 2.04), (W - .10, 1.86), (W - .01, 1.45), (W + .02, .85), (W, .34)]
    inn = [(y * .93, .42 if z < .4 else z - .06 if z > 1.8 else z) for y, z in prof]; xs = (0, -.5, -1.05, -L); V, F = [], []; n = len(prof)
    for x in xs: V += [(x, y, z) for y, z in prof]
    for k in range(len(xs) - 1): F += [(k * n + i, k * n + i + 1, (k + 1) * n + i + 1, (k + 1) * n + i) for i in range(n - 1)]
    shell = mesh(V, F); m = shell.modifiers.new("s", "SOLIDIFY"); m.thickness = .06; m.offset = -1 if shell.data.polygons[4].normal.z > 0 else 1; bpy.context.view_layer.objects.active = shell; bpy.ops.object.modifier_apply(modifier="s"); paint(shell, "metal", PAINT, stains=.55)
    for s in (1, -1): paint(chunk((L - .06, .03, .24), (-L / 2, s * (W + .022), .98), bevel=.2, wonk=.01), "metal", PAINT2, stains=.4)                                   # a cream stripe down each side
    paint(chunk((L + .04, 1.84, .12), (-L / 2 + .01, 0, .38), bevel=.1, wonk=0), "metal", (.12, .12, .13)); paint(chunk((.10, 2.02, .16), (.05, 0, .36), bevel=.3), "metal", (.33, .34, .35))
    for y in range(5): paint(chunk((.07, .40, 1.72), (-L + .02, -.76 + y * .38, 1.20), (.02 * (-1) ** y, 0, 0), bevel=.1, seed=y), "wood", (.27, .18, .10) if y % 2 else (.33, .22, .13))    # planks where the front half was
    r = random.Random(2)
    for i in range(9): a = i / 8; y, z = prof[1 + i]; paint(spike((-L, y * .99, z), (-1, r.uniform(-.4, .4), r.uniform(-.3, .3)), .10 + .16 * r.random(), .07, (0, 0, 0), 4, 3), "metal", RUST)
    # wheels: two on this side of the scrapyard, bricks elsewhere
    paint(lathe([(0, -.10), (.26, -.11), (.31, -.07), (.31, .07), (.26, .11), (0, .10)], 16), "leather", RUBBER).matrix_world = Matrix.Translation((-.92, W + .05, .30)) @ Matrix.Rotation(pi / 2, 4, "X"); paint(lathe([(0, -.13), (.15, -.12), (.15, .12), (0, .13)], 10), "metal", (.40, .38, .33)).matrix_world = Matrix.Translation((-.92, W + .05, .30)) @ Matrix.Rotation(pi / 2, 4, "X")
    for k in range(3): paint(chunk((.42 - .03 * k, .26, .115), (-.95 + .02 * k, -W + .04, .06 + .118 * k), (0, 0, .1 * (-1) ** k), bevel=.12, seed=k), "stone", (.35, .15, .10))
    # doors, folded wide open, with things hanging inside
    for s in (1, -1):
        H = Matrix.Translation((.02, s * W, 0)) @ Matrix.Rotation(s * -1.02, 4, "Z")
        def door(o): o.matrix_world = H @ o.matrix_world; return o
        d = paint(chunk((.07, .90, 1.56), (0, s * .47, 1.20), bevel=.25, wonk=.01), "metal", PAINT, stains=.5); w = paint(chunk((.075, .56, .42), (0, s * .47, 1.62), bevel=.15, wonk=.01), "flat", (.045, .06, .075)); fr = paint(chunk((.085, .74, .05), (0, s * .47, 1.36), bevel=.2), "metal", PAINT2); shelf = paint(chunk((.22, .78, .05), (.12, s * .47, .66), bevel=.15), "wood", WOOD)
        for o in (d, w, fr, shelf): bpy.context.view_layer.update(); door(o)
        if s > 0:
            for k in range(4):                                             # watches on nails
                y = .20 + k * .19; q = lathe([(0, 0), (.062, 0), (.068, .015), (.062, .03), (0, .03)], 12); q.location = (.045, s * y, 1.10 - .03 * (k % 2)); q.rotation_euler = (0, pi / 2, 0); paint(q, "gold" if k % 2 else "silver", (.50, .33, .09) if k % 2 else STUFF.silver); st = paint(tube([(.05, s * y, 1.16), (.055, s * y, 1.30)], [.022, .022], 5), "leather", STUFF.leather); bpy.context.view_layer.update(); door(q); door(st)
        else:
            c = [paint(chunk((.02, .66, .40), (.045, s * .47, 1.10), (.04, 0, 0), bevel=.05), "cloth", CREAM, stains=.4), paint(text("NOT", .17, .02, (.062, s * .47, 1.18)), "wood", (.36, .05, .04)), paint(text("STOLEN", .15, .02, (.062, s * .47, 1.01)), "wood", (.36, .05, .04))]; bpy.context.view_layer.update(); [door(o) for o in c]
    # inside: shelves and stock
    for z in (.96, 1.44): paint(chunk((.34, 1.66, .05), (-L + .30, 0, z), bevel=.1), "wood", WOOD)
    goods(gnome, (-L + .32, .52, .985), .30, 0, .30); goods(disco, (-L + .32, -.52, 1.12), .30, 0, .5); goods(jar, (-L + .32, .02, .985), .50, .1, .30); goods(bowling, (-L + .34, -.05, 1.60), .28, .4, .45); goods(t_bell, (-L + .32, .50, 1.465), .32, 0, .5); goods(t_teeth, (-L + .36, -.50, 1.465), .5, .1, .4)
    paint(chunk((.52, .46, .34), (-.72, .58, .59), (0, 0, .2), bevel=.06), "wood", (.36, .25, .14)); paint(chunk((.46, .50, .26), (-.62, -.60, .55), (0, 0, -.15), bevel=.06), "wood", (.30, .20, .11)); goods(boombox, (-.60, -.60, .69), .46, -.15, .30)
    # in front, left and right of the dealer
    paint(chunk((.50, .56, .46), (.50, -1.02, .23), (0, 0, -.25), bevel=.06), "wood", (.36, .25, .14)); [paint(chunk((.54, .60, .07), (.50, -1.02, z), (0, 0, -.25), bevel=.1), "wood", (.28, .19, .10)) for z in (.07, .43)]; goods(pinata, (.48, -1.02, .46), .52, -.5, .35)
    paint(lathe([(0, 0), (.27, 0), (.30, .06), (.29, .12), (.31, .34), (.29, .56), (.30, .62), (.27, .68), (0, .67)], 14), "metal", (.36, .13, .07), stains=.5).location = (.50, 1.05, 0); goods(blower_head, (.50, 1.05, .66), .62, .5, .40)
    # the sign lies on the roof, where the high camera reads it
    T = Matrix.Translation((-.60, 0, 2.42)) @ Matrix.Rotation(.62, 4, "Y")
    sg = [paint(chunk((1.16, 2.20, .10), bevel=.15, wonk=.02), "wood", (.37, .26, .15))]
    for x in (-.40, .0, .40): sg.append(paint(chunk((.02, 2.16, .02), (x - .19, 0, .05), bevel=0, wonk=0), "flat", (.13, .09, .06)))
    a = paint(text("TOTALLY", .47, .035, (-.27, 0, .06), (0, 0, pi / 2)), "wood", (.42, .06, .045)); b = paint(text("LEGAL", .54, .035, (.22, 0, .06), (0, 0, pi / 2)), "wood", (.42, .06, .045)); sg += [a, b]
    bpy.context.view_layer.update()
    for o in sg: o.matrix_world = T @ o.matrix_world
    for s in (1, -1): paint(rod((-.98, s * .85, 1.95), (-1.02, s * .85, 2.66), .045, 7), "wood", (.20, .13, .08)); paint(rod((-.22, s * .80, 1.98), (-.18, s * .80, 2.10), .05, 7), "wood", (.20, .13, .08))
    for i in range(7): y = -.96 + i * .32; lit(ball(.055, (.06, y, 1.98 - .10 * abs(y) ** 2 * .6 - .04 * (i % 2)), n=1), WARM)
    paint(tube([(.055, -.98, 1.96), (.055, -.5, 2.03), (.055, 0, 2.07), (.055, .5, 2.03), (.055, .98, 1.96)], [.014] * 5, 5), "flat", (.05, .05, .05))
    lit(chunk((.10, .34, .05), (-.75, 0, 1.94), bevel=.2), WARM)
    big = sorted(((len(o.data.polygons), o.name) for o in bpy.context.scene.objects if o.type == "MESH"), reverse=True)[:12]; print("BIGGEST", big)
    solid((L + .1, 2 * W, 2.4), (-L / 2, 0, 1.2)); solid((.55, .62, .9), (.50, -1.02, .45)); solid((.62, .62, .9), (.50, 1.05, .45)); solid((.55, .50, 1.6), (.36, 0, .8)); solid((.12, .9, 1.8), (.24, W + .40, .9), 32); solid((.12, .9, 1.8), (.24, -W - .40, .9), -32)
    lamp((-.45, 0, 1.6), WARM, 3.2, .55); lamp((.75, 0, 1.75), WARM, 3.6, .5)
MODELS, BUILDINGS = {}, dict(market_van=van)
