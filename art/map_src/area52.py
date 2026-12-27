# Area 52: a secret desert base next to a roadside diner. 1 unit = 100 game units; a player is about 1.2 tall, a zombie about 1.4.
# sh tools/bl.sh modelkit art/map_src/area52.py [name ...] --preview art/previews/area52
# then: python art/map_src/area52_copy.py   (puts the finished files into the pack)
RED, CREAM, TEAL, YEL, WOOD, DARK = (.40, .08, .06), (.50, .45, .34), (.07, .27, .28), (.52, .36, .07), (.26, .16, .09), (.045, .04, .055)
OLIVE, OLIVE2, CONC, STEEL, IRON, CHROME = (.22, .25, .12), (.15, .175, .09), (.36, .34, .32), (.34, .37, .40), (.17, .18, .20), (.46, .50, .56)
ROCK, ROCK2, ROCK3, SAND, SOIL = (.44, .19, .11), (.52, .27, .15), (.31, .13, .10), (.50, .29, .17), (.20, .10, .075)
CACT, CACT2, SKINNY = (.14, .27, .13), (.10, .21, .12), (.36, .40, .36)
WARM, PINK, CYAN, GOO, VIOLET, HOT, ICE = (1, .62, .22), (1, .16, .42), (.20, .85, 1), (.32, 1, .16), (.62, .30, 1), (1, .10, .05), (.75, .92, 1)
sin, cos, pi, tau, V3 = math.sin, math.cos, math.pi, math.tau, lambda *a: Vector(a)
UP, FRONT = V3(0, 0, 1), (pi / 2, 0, pi / 2)
def P(r, a, z=0): return V3(r * cos(a), r * sin(a), z)
def text(s, size=1, depth=.12, at=(0, 0, 0), rot=(pi / 2, 0, pi / 2)):
    """Like the kit's letters, with a fifth of the triangles."""
    c = bpy.data.curves.new("t", "FONT"); c.body, c.size, c.extrude, c.align_x, c.align_y, c.resolution_u, c.offset = s, size, depth / 2, "CENTER", "CENTER", 2, size * .035
    o = bpy.data.objects.new("t", c); bpy.context.scene.collection.objects.link(o); o.location, o.rotation_euler = at, rot
    bpy.context.view_layer.update(); m = bpy.data.objects.new("text", bpy.data.meshes.new_from_object(o)); m.matrix_world = o.matrix_world
    bpy.context.scene.collection.objects.link(m); bpy.data.objects.remove(o); bpy.context.view_layer.objects.active = m; return m
def chunk(size, at=(0, 0, 0), rot=(0, 0, 0), bevel=.18, wonk=.05, seed=0):
    """The kit's wonky block; small ones get a single bevel."""
    bpy.ops.mesh.primitive_cube_add(size=1, location=at, rotation=rot); o = bpy.context.object; o.data.transform(Matrix.Diagonal((*size, 1)))
    bm = bmesh.new(); bm.from_mesh(o.data); r = random.Random(seed)
    for v in bm.verts: v.co *= 1 + r.uniform(-wonk, wonk)
    bmesh.ops.bevel(bm, geom=bm.edges[:], offset=min(size) * bevel, segments=2 if min(size) * bevel > .06 else 1, profile=.6, affect="EDGES"); bm.to_mesh(o.data); bm.free(); return o
def snap(): return set(bpy.context.scene.objects)
def since(b): return [o for o in bpy.context.scene.objects if o not in b]
def move(objs, at=(0, 0, 0), rot=(0, 0, 0), scale=1):
    """Move a finished group as one piece."""
    bpy.context.view_layer.update(); s = scale if isinstance(scale, tuple) else (scale,) * 3
    M = Matrix.LocRotScale(Vector(at), mathutils_euler(rot), Vector(s))
    for o in objs: o.matrix_world = M @ o.matrix_world
    bpy.context.view_layer.update(); return objs
def mathutils_euler(rot): from mathutils import Euler; return Euler(rot)
def block(size, at, kind, rgb, rot=(0, 0, 0), bevel=.10, wonk=.02, seed=0, **o): return paint(chunk(size, at, rot, bevel, wonk, seed), kind, rgb, **o)
def pipe(pts, r, kind, rgb, n=8, **o): return paint(tube(pts, [r] * len(pts) if isinstance(r, (int, float)) else r, n), kind, rgb, **o)
def bulbs(points, rgb, r=.07):
    for p in points: lit(ball(r, p, n=1), rgb)
def prism(out, z0, z1, top=1.0):
    """A solid from a flat outline [(x, y), ...]; top < 1 tapers it."""
    n = len(out); cx, cy = sum(p[0] for p in out) / n, sum(p[1] for p in out) / n
    V = [(x, y, z0) for x, y in out] + [(cx + (x - cx) * top, cy + (y - cy) * top, z1) for x, y in out]
    return mesh(V, [tuple(range(n - 1, -1, -1)), tuple(range(n, 2 * n))] + [(i, (i + 1) % n, (i + 1) % n + n, i + n) for i in range(n)])
def stadium(W, D, n=9, grow=0):
    """Outline of a streamlined building: long in Y, round ends."""
    r, h = D / 2 + grow, W / 2 - D / 2
    return [(r * cos(a), h + r * sin(a)) for a in [pi * k / n for k in range(n + 1)]] + [(r * cos(a), -h + r * sin(a)) for a in [pi + pi * k / n for k in range(n + 1)]]
def rounded(W, D, r, n=4, grow=0):
    """Outline of a box W (along Y) x D (along X) with round corners."""
    out, r = [], r + grow; a, b = D / 2 + grow - r, W / 2 + grow - r
    for sx, sy, a0 in ((1, 1, 0), (-1, 1, pi / 2), (-1, -1, pi), (1, -1, 1.5 * pi)): out += [(sx * a + r * cos(a0 + pi / 2 * k / n), sy * b + r * sin(a0 + pi / 2 * k / n)) for k in range(n + 1)]
    return out
def loop(out, z, r, kind, rgb, glow=False, n=6):
    """A tube running once around an outline: neon and chrome trim."""
    pts = [V3(x, y, z) for x, y in out]; pts.append(pts[0]); o = tube(pts, [r] * len(pts), n); return lit(o, rgb) if glow else paint(o, kind, rgb)
GROUND = (.53, .320, .215)                                                           # the desert itself (art/map/area52_ground_desert.png as it looks in the game)
def flatpatch(r, wob, seed, h=.03, n=26, sx=1, sy=1, inner=.93):
    """A thin irregular patch lying on the ground."""
    R = random.Random(seed); ph = [R.random() * tau for _ in range(4)]
    f = lambda a: 1 + wob * (.55 * sin(2 * a + ph[0]) + .5 * sin(3 * a + ph[1]) + .35 * sin(5 * a + ph[2]) + .22 * sin(9 * a + ph[3]))
    o = lathe([(0, h), (inner, h), (1, 0)], n)
    for v in o.data.vertices: a = math.atan2(v.co.y, v.co.x); k = f(a) * r; v.co.x *= k * sx; v.co.y *= k * sy
    return o
def bolts(points, rgb=STEEL, r=.045): return [paint(ball(r, p, n=1), "metal", rgb) for p in points]
def hazard(W, at, h=.2, t=.08, n=8, rot=(0, 0, 0)):
    """A striped yellow and black bar along Y."""
    b = snap()
    for i in range(n): block((t, W / n, h), (0, -W / 2 + (i + .5) * W / n, 0), "metal", YEL if i % 2 else HAZ, bevel=.05, wonk=0)
    return move(since(b), at, rot)
HAZ = (.07, .07, .08)
def alien(at=(0, 0, 0), s=1, rot=(0, 0, 0), col=(.30, .40, .28), body=True):
    """A little grey: big head, black almond eyes."""
    b = snap(); h = paint(blob(.30, (0, 0, .72), (.86, .95, 1.05), 3, .03), "skin", col, moles=2)
    for v in h.data.vertices:                                                      # pointed chin
        if v.co.z < 0: k = 1 + v.co.z * 1.5; v.co.x *= k; v.co.y *= k
    for s2 in (1, -1): e = paint(ball(.105, (.215, s2 * .125, .70), (.55, .85, 1.25), 2), "gel", (.05, .05, .07)); e.rotation_euler = (s2 * .5, 0, s2 * .35)
    if body:
        paint(blob(.17, (0, 0, .30), (.85, 1, 1.25), 2), "skin", col)
        for s2 in (1, -1): pipe([(0, s2 * .13, .40), (.05, s2 * .27, .28), (.12, s2 * .28, .14)], [.05, .045, .05], "skin", col, 6); pipe([(0, s2 * .08, .20), (.02, s2 * .10, 0)], [.065, .07], "skin", col, 6)
    return move(since(b), at, rot, s)

# ---------------------------------------------------------------- the roadside
def diner():
    W, D = 7.2, 2.9
    paint(prism(stadium(W, D, grow=.06), 0, .40), "metal", IRON)
    paint(prism(stadium(W, D), .38, 1.02), "metal", TEAL)
    for z in (.55, .72, .89): loop(stadium(W, D, grow=.01), z, .032, "silver", CHROME)
    lit(prism(stadium(W, D, grow=-.10), 1.0, 1.80), WARM)                           # the long warm window
    loop(stadium(W, D, grow=.03), 1.04, .07, "silver", CHROME)
    n = 13
    for s in (1, -1):
        for i in range(n): y = -(W - D) / 2 + i * (W - D) / (n - 1); block((.10, .10, .82), (s * (D / 2 - .03), y, 1.41), "silver", CHROME, bevel=.1, wonk=0)
        for k in range(1, 8): a = pi * k / 8 + (0 if s > 0 else pi); p = V3((D / 2 - .03) * cos(a), s * (W - D) / 2 + (D / 2 - .03) * sin(a), 1.41); block((.10, .10, .82), p, "silver", CHROME, (0, 0, a), bevel=.1, wonk=0)
    for i in range(5):                                                              # guests at the counter: nobody blinks
        y = -1.9 + i * .95 + (.12 if i > 1 else 0)
        if abs(y) > .55: paint(blob(.20, (D / 2 - .02, y, 1.36), (.35, 1, 1.15), 2), "flat", (.16, .07, .03)); paint(blob(.30, (D / 2 - .06, y, 1.02), (.3, 1, .6), 2), "flat", (.16, .07, .03))
    paint(prism(stadium(W, D, grow=.02), 1.78, 2.22), "metal", CREAM)
    for z in (1.90, 2.08): loop(stadium(W, D, grow=.03), z, .045, "metal", RED)
    paint(prism(stadium(W, D, grow=.20), 2.20, 2.34, .985), "silver", CHROME)
    loop(stadium(W, D, grow=.22), 2.26, .055, None, PINK, True)                      # neon all around
    paint(prism(stadium(W - .5, D - .5), 2.32, 2.42), "metal", (.24, .30, .31), stains=.6)
    paint(prism(stadium(W - 2.4, 1.2), 2.40, 2.80, .93), "metal", TEAL); paint(prism(stadium(W - 2.2, 1.35), 2.78, 2.90, .96), "silver", CHROME)
    for i in range(9): block((1.18, .10, .05), (0, -1.75 + i * .4375, 2.91), "metal", RED if i % 2 else CREAM, bevel=.05, wonk=0)
    block((.62, .72, .42), (-.35, 2.65, 2.62), "metal", STEEL, stains=.5); paint(lathe([(.0, .02), (.24, .02), (.26, .06), (0, .05)], 14), "metal", IRON).location = (-.35, 2.65, 2.82)
    pipe([(-.5, -2.6, 2.4), (-.5, -2.6, 2.95), (-.38, -2.6, 3.08)], .10, "metal", IRON); block((.5, .5, .3), (.35, -2.75, 2.52), "metal", STEEL, stains=.5)
    b = snap()                                                                       # the entrance
    block((.95, 1.35, 2.35), (0, 0, 1.17), "metal", CREAM, bevel=.08); lit(chunk((.05, .84, 1.62), (.48, 0, .98), bevel=.05, wonk=0), WARM)
    for y in (-.46, 0, .46): block((.09, .07, 1.70), (.50, y, 1.0), "silver", CHROME, bevel=.1, wonk=0)
    for z in (.18, 1.82): block((.09, .98, .09), (.50, 0, z), "silver", CHROME, bevel=.1, wonk=0)
    for s in (1, -1): loop([(.50, s * .56), (.52, s * .56), (.52, s * .60)], .2, .03, "silver", CHROME); lit(tube([(.50, s * .57, .25), (.50, s * .57, 2.1)], [.045, .045], 6), PINK)
    paint(prism(rounded(1.75, 1.35, .2), 2.32, 2.50), "silver", CHROME); loop(rounded(1.75, 1.35, .2, grow=.02), 2.41, .05, None, CYAN, True)
    move(since(b), (D / 2 + .30, 0, 0))
    block((.55, 1.7, .16), (D / 2 + 1.02, 0, .08), "stone", CONC); block((.30, 1.5, .02), (D / 2 + 1.0, 0, .17), "cloth", RED, bevel=.02)
    for s in (-1, 1):                                                               # the name, standing on the roof
        for k in (-1, 1): pipe([(.85, s * 1.95 + k * .9, 2.3), (1.02, s * 1.95 + k * .9, 3.0)], .05, "metal", IRON, 6)
        block((.12, 2.7, .82), (1.08, s * 1.98, 2.95), "metal", (.05, .12, .14), bevel=.2); lit(text(("CHOW", None, "COSMIC")[1 - s], .74 if s < 0 else .66, .08, (1.17, s * 1.98, 2.95)), CYAN if s < 0 else PINK)
    paint(lathe([(0, .08), (.55, .04), (.62, -.02), (.55, -.08), (0, -.12)], 20), "silver", CHROME).location = (1.05, 0, 3.15); lit(ball(.27, (1.05, 0, 3.22), (1, 1, .85), 2), GOO)
    bulbs([V3(1.05, 0, 3.13) + P(.60, i * tau / 10) for i in range(10)], WARM, .055); pipe([(.98, 0, 2.5), (1.05, 0, 3.05)], .05, "metal", IRON, 6)
    solid((D, W - 1.6, 2.4), (0, 0, 1.2)); solid((1.9, W - .5, 2.4), (0, 0, 1.2)); solid((1.4, 1.5, 2.4), (D / 2 + .1, 0, 1.2))
    lamp((D / 2 + 1.9, 1.9, 1.6), (1, .30, .40), 6, .9); lamp((D / 2 + 1.9, -1.9, 1.6), WARM, 6, .9)

def diner_sign():                                                                    # turns round its pole
    pipe([(0, 0, 0), (0, 0, .3)], [.42, .34], "stone", CONC, 12); pipe([(0, 0, .2), (0, 0, 6.2)], [.13, .10], "metal", RED, 10)
    for i in range(6): paint(ring(.135, .035, (0, 0, .7 + i * .42), n=12, m=5), "metal", CREAM)
    block((.44, 3.5, 1.85), (0, 0, 4.15), "metal", (.05, .13, .15), bevel=.25)
    for s in (1, -1):
        b = snap(); lit(text("ALL YOU CAN", .50, .07, (.25, 0, 4.62)), WARM); lit(text("BE EATEN", .68, .07, (.25, 0, 3.86)), PINK)
        bulbs([V3(.22, y, z) for z in (3.30, 5.0) for y in [-1.6 + i * .4 for i in range(9)]] + [V3(.22, y, z) for y in (-1.68, 1.68) for z in (3.75, 4.15, 4.55)], WARM, .06); move(since(b), rot=(0, 0, 0 if s > 0 else pi))
    paint(lathe([(0, .36), (.40, .34), (.86, .10), (1.04, 0), (.86, -.12), (.4, -.24), (0, -.26)], 24), "silver", CHROME).location = (0, 0, 5.62)
    lit(ball(.42, (0, 0, 5.90), (1, 1, .85), 2), GOO); bulbs([V3(0, 0, 5.62) + P(1.02, i * tau / 10) for i in range(10)], CYAN, .085)
    solid((.6, .6, 3), (0, 0, 1.5)); lamp((0, 0, 3.0), (.35, .9, 1), 6, .7)

def pump(x, y, col):
    b = snap(); block((.62, .80, .16), (0, 0, .08), "stone", CONC); block((.48, .62, 1.35), (0, 0, .80), "metal", col, bevel=.22)
    for s in (1, -1): lit(chunk((.04, .40, .26), (s * .24, 0, 1.18), bevel=.1, wonk=0), WARM); block((.05, .44, .40), (s * .235, 0, .66), "metal", CREAM, bevel=.15)
    paint(lathe([(.10, 0), (.12, .14), (0, .15)], 12), "silver", CHROME).location = (0, 0, 1.46); lit(ball(.24, (0, 0, 1.80), (.6, 1, 1), 2), HOT if col == TEAL else CYAN)
    pipe([(0, .32, 1.15), (0, .52, 1.0), (.03, .55, .55), (.05, .42, .40), (.05, .37, .85)], .035, "leather", (.09, .08, .08), 6); block((.10, .08, .24), (.05, .36, .96), "metal", IRON); move(since(b), (x, y, 0))
def station():
    D, W, x0 = 2.3, 4.4, -1.75                                                       # the shop
    block((D, W, 2.25), (x0, 0, 1.12), "metal", CREAM, bevel=.05, stains=.35); block((D + .04, W + .04, .34), (x0, 0, .17), "metal", TEAL, bevel=.05, wonk=0)
    for z, c in ((1.92, RED), (2.08, TEAL)): block((D + .06, W + .06, .10), (x0, 0, z), "metal", c, bevel=.1, wonk=0)
    f = x0 + D / 2
    lit(chunk((.06, 2.1, 1.05), (f + .01, -.85, 1.12), bevel=.05, wonk=0), WARM); lit(chunk((.06, .74, 1.55), (f + .01, 1.15, .86), bevel=.05, wonk=0), WARM)
    for y in (-1.92, -.85, .22): block((.12, .09, 1.15), (f + .02, y, 1.12), "metal", RED, bevel=.1, wonk=0)
    for z in (.58, 1.66): block((.12, 2.2, .09), (f + .02, -.85, z), "metal", RED, bevel=.1, wonk=0)
    for y in (.74, 1.56): block((.12, .10, 1.7), (f + .02, y, .86), "metal", TEAL, bevel=.1, wonk=0)
    block((.12, .9, .10), (f + .02, 1.15, 1.70), "metal", TEAL, bevel=.1, wonk=0)
    for i, (y, h) in enumerate(((-1.6, .25), (-1.3, .34), (-1.0, .2), (-.6, .32), (-.2, .28))): block((.05, .2, h), (f + .035, y, .66 + h / 2), "flat", (.22, .08, .04), bevel=.1)
    block((D + .30, W + .30, .16), (x0, 0, 2.32), "metal", (.24, .28, .29), stains=.6); block((D - .2, W - .2, .06), (x0, 0, 2.42), "metal", (.19, .20, .21), stains=.6)
    block((.7, .8, .36), (x0 - .3, -1.1, 2.6), "metal", STEEL, stains=.6); block((1.0, .10, .06), (x0 + .1, .9, 2.47), "metal", IRON)
    for r, w in ((.42, .09), ): pass
    c = V3(1.45, 0, 2.92)                                                            # the canopy over the pumps
    paint(prism(rounded(5.6, 2.7, .55, 5), c.z, c.z + .34), "metal", CREAM, stains=.3).location.x = c.x
    for z, k in ((c.z + .06, RED), (c.z + .28, TEAL)): loop(rounded(5.6, 2.7, .55, 5, .02), z, .06, "metal", k).location.x = c.x
    b = snap(); paint(prism(rounded(5.3, 2.4, .45, 5), c.z + .33, c.z + .38), "metal", (.36, .33, .26), stains=.7); paint(text("GAS", 1.75, .03, (.05, 0, c.z + .40), (0, 0, pi / 2)), "metal", RED); move(since(b), (c.x, 0, 0))
    for y in (-1.3, 1.3): lit(chunk((1.3, .5, .06), (c.x, y, c.z - .02), bevel=.1, wonk=0), ICE)
    for y in (-2.05, 2.05): pipe([(c.x, y, 0), (c.x, y, c.z + .05)], [.13, .13], "metal", RED, 10); pipe([(c.x, y, 0), (c.x, y, .34)], [.24, .20], "stone", CONC, 10)
    block((1.1, 4.8, .13), (c.x, 0, .065), "stone", CONC, bevel=.2); pump(c.x, -1.0, RED); pump(c.x, 1.0, TEAL)
    block((.14, 5.0, .80), (c.x + 1.36, 0, c.z + .62), "metal", (.05, .13, .15), bevel=.25); lit(text("LAST GAS BEFORE MARS", .44, .07, (c.x + 1.45, 0, c.z + .62)), WARM)
    for y in (-2.0, 0, 2.0): pipe([(c.x + 1.1, y, c.z + .3), (c.x + 1.3, y, c.z + .6)], .05, "metal", IRON, 6)
    paint(ball(.36, (c.x + 1.35, -2.75, c.z + 1.12), n=3), "stone", (.46, .17, .08), moles=5); paint(ring(.55, .05, (c.x + 1.35, -2.75, c.z + 1.12), (.5, .3, 0), 24, 5), "metal", YEL)   # little Mars
    for i in range(3): paint(ring(.30, .13, (f + .55, -2.35, .13 + i * .24), (.05 * i, 0, 0), 16, 7), "leather", (.085, .08, .085))
    block((.6, .7, .95), (f + .45, 2.05, .47), "metal", RED, bevel=.1); lit(chunk((.04, .5, .5), (f + .76, 2.05, .66), bevel=.1, wonk=0), CYAN); paint(text("ICE", .26, .04, (f + .77, 2.05, .25)), "metal", CREAM)
    solid((D + .1, W + .1, 2.4), (x0, 0, 1.2)); solid((.7, 2.9, 1.5), (c.x, 0, .75)); solid((.4, .4, 3), (c.x, -2.05, 1.5)); solid((.4, .4, 3), (c.x, 2.05, 1.5)); solid((.7, .8, 1), (f + .4, 2.05, .5)); solid((.8, .8, .8), (f + .55, -2.35, .4))
    lamp((c.x, 0, 2.3), (.85, .92, 1), 6.5, 1.1); lamp((f + .9, 0, 1.4), WARM, 4, .6)

def dino():                                                                          # Rex. Fibreglass since 1962, hungry since the Cretaceous.
    G, G2, BELLY = (.26, .40, .20), (.17, .28, .14), (.52, .47, .31)
    paint(prism([(x * 1.0, y) for x, y in rounded(3.3, 2.9, .5, 5)], 0, .42, .95), "stone", CONC, stains=.5); block((.10, 2.5, .34), (1.42, 0, .22), "wood", RED, (0, -.05, 0), .15); lit(text("STILL HUNGRY", .30, .05, (1.49, 0, .23)), WARM)
    b = snap()
    paint(tube([(-3.3, .55, 1.55), (-2.7, .35, 1.42), (-1.9, .12, 1.72), (-1.0, 0, 2.15), (-.25, 0, 2.55), (.35, 0, 3.05), (.72, 0, 3.62), (.90, 0, 4.12)], [.07, .20, .42, .72, .92, .80, .54, .50], 16), "skin", G, moles=9, stains=.35)
    paint(tube([(-.75, 0, 1.75), (-.05, 0, 2.05), (.62, 0, 2.62), (.98, 0, 3.25), (1.10, 0, 3.85)], [.40, .66, .60, .42, .34], 12), "skin", BELLY, stains=.3)
    for i in range(8): x = -2.6 + i * .5; z = (1.62, 1.92, 2.32, 2.80, 3.30, 3.62, 3.92, 4.25)[i]; paint(spike((x if i < 6 else (.18, .35)[i - 6], .36 - i * .07 if i < 5 else 0, z), (-.35, 0, 1), .34, .17, n=6), "skin", G2)
    paint(chunk((1.55, 1.02, .62), (1.45, 0, 4.42), (0, .06, 0), .38, .06, 3), "skin", G, moles=5, stains=.25); paint(chunk((.62, 1.06, .62), (.86, 0, 4.50), (0, 0, 0), .4, .05), "skin", G)
    paint(chunk((1.30, .86, .28), (1.30, 0, 3.80), (0, .32, 0), .35, .05, 5), "skin", BELLY); paint(chunk((1.05, .70, .16), (1.30, 0, 3.96), (0, .30, 0), .3), "gel", (.34, .07, .07))
    for s in (1, -1):
        for i in range(5): paint(spike((2.10 - i * .27, s * .43, 4.16), (0, 0, -1), .26, .085, n=6), "bone", STUFF.tooth)
        for i in range(4): paint(spike((1.78 - i * .25, s * .33, 3.80 + .07 * i), (0, 0, 1), .20, .07, n=6), "bone", STUFF.tooth)
        eyeball(.21, (1.42, s * .42, 4.78), (1, s * .5, .3), EYE.yellow); paint(chunk((.52, .20, .13), (1.42, s * .45, 4.98), (s * .3, .28, 0), .4), "skin", G2)
        paint(ball(.05, (2.20, s * .20, 4.62), n=1), "skin", G2)
        paint(tube([(-.35, s * .62, 2.05), (-.10, s * .92, 1.55), (-.28, s * .98, 1.0), (-.42, s * .98, .62)], [.55, .50, .30, .26], 12), "skin", G, stains=.4)
        paint(chunk((.95, .58, .28), (-.12, s * .98, .54), (0, 0, s * .1), .4, .06, 2), "skin", G)
        for k in (-1, 0, 1): paint(spike((.30, s * .98 + k * .19, .50), (1, 0, -.12), .26, .10, n=6), "bone", STUFF.tooth)
        paint(tube([(.92, s * .46, 3.02), (1.30, s * .60, 2.80), (1.50, s * .58, 3.02)], [.17, .13, .10], 8), "skin", G)
    f = V3(1.52, .60, 3.05)                                                          # one tiny arm, one enormous fork
    pipe([f + V3(.05, .06, -2.15), f + V3(-.02, .22, 1.15)], [.13, .09], "silver", CHROME, 8); block((.20, 1.02, .30), f + V3(-.03, .24, 1.30), "silver", CHROME, bevel=.3)
    for k in range(4): pipe([f + V3(-.03, -.18 + k * .28, 1.38), f + V3(-.02, -.18 + k * .28, 2.10), f + V3(.02, -.18 + k * .28, 2.42)], [.085, .07, .03], "silver", CHROME, 7)
    bib = paint(tube([(1.20, 0, 3.62), (1.42, 0, 3.20), (1.36, 0, 2.70)], [.36, .42, .20], 10), "cloth", (.52, .48, .42), stains=.4); bib.scale = (.55, 1, 1); bib.location.x = .62
    paint(text("X", .5, .04, (1.52, 0, 3.12)), "cloth", RED)
    for p, r, sd in (((-1.1, .60, 2.35), .24, 3), ((-.45, -.86, 2.65), .22, 4)): paint(blob(r, p, (1, .35, .8), 2, .3, sd), "stone", CONC)    # where the paint has come off
    move(since(b), (-.05, 0, 0)); solid((2.6, 2.6, 3.5), (-.2, 0, 1.75)); lamp((2.3, 0, 1.2), (.55, 1, .45), 5, .9)

def tinfoil(at, r, tilt=(0, 0, 0)):
    """A crumpled cone of tin foil."""
    o = lathe([(1.12, 0), (.98, .10), (.80, .45), (.52, .95), (.28, 1.35), (.10, 1.62), (0, 1.66)], 14); R = random.Random(int(r * 100))
    for v in o.data.vertices:
        k = 1 + R.uniform(-.09, .09); v.co = (v.co.x * k * r, v.co.y * k * r, v.co.z * r * R.uniform(.95, 1.05))
    o.location, o.rotation_euler = at, tilt; return paint(o, "silver", (.52, .56, .62), sharp=12)
def souvenirs():
    a, bb = TEAL, YEL
    for s in (1, -1):
        block((1.5, .12, 1.0), (0, s * 1.25, .5), "wood", a)
        for x in (.68, -.68): pipe([(x, s * 1.25, .9), (x, s * 1.25, 2.05)], .065, "wood", WOOD, 6)
    block((.14, 2.6, 1.0), (.70, 0, .5), "wood", RED); block((.44, 2.85, .10), (.74, 0, 1.04), "wood", WOOD); block((.12, 2.6, 2.05), (-.72, 0, 1.02), "wood", a)
    for i in range(8):
        y0, y1 = -1.6 + i * .4, -1.6 + (i + 1) * .4; W = [(1.15, y0, 1.90), (1.15, y1, 1.90), (-.95, y1, 2.45), (-.95, y0, 2.45)]; W += [(x - .03, y, z - .07) for x, y, z in W] + [(1.17, y0, 1.62), (1.17, y1, 1.62), (1.14, y1, 1.62), (1.14, y0, 1.62)]
        paint(mesh(W, [(0, 1, 2, 3), (7, 6, 5, 4), (0, 3, 7, 4), (1, 5, 6, 2), (2, 6, 7, 3), (0, 8, 9, 1), (4, 5, 10, 11), (8, 11, 10, 9)]), "cloth", (.20, .34, .13) if i % 2 else CREAM)
    block((.12, 3.0, .62), (1.02, 0, 2.28), "wood", (.06, .05, .09), bevel=.2); lit(text("TIN FOIL HATS", .38, .06, (1.09, 0, 2.28)), GOO)
    tinfoil((-.15, 0, 2.42), .78, (0, .10, 0)); paint(ring(.90, .05, (-.13, 0, 2.52), (0, .10, 0), 22, 5), "silver", CHROME)
    for i in range(3): tinfoil((.72, -1.0 + i * .42, 1.09), .15 + .02 * (i % 2))
    for i in range(3): alien((.62, .28 + i * .38, 1.07), .42, (0, 0, .2 - .2 * i), ((.24, .38, .20), (.36, .22, .38), (.22, .34, .40))[i])
    for i in range(4): c = V3(-.52, -.9 + i * .6, 1.35); block((.06, .42, .52), c, "cloth", (RED, CREAM, OLIVE, YEL)[i], bevel=.1); paint(blob(.13, c + V3(.03, 0, .02), (.3, 1, 1.2), 2), "flat", (.10, .10, .09))
    solid((1.8, 2.8, 2.4), (.05, 0, 1.2)); lamp((1.3, 0, 1.5), (.55, 1, .40), 4.5, .8)

def billboard():
    for y in (-2.2, 0, 2.2): pipe([(-.12, y, 0), (-.12, y, 3.6)], .13, "wood", WOOD, 8)
    block((.16, 6.4, 2.9), (0, 0, 3.15), "wood", (.06, .20, .22), bevel=.15); block((.24, 6.7, .16), (0, 0, 4.64), "wood", WOOD); block((.24, 6.7, .16), (0, 0, 1.66), "wood", WOOD)
    paint(text("WELCOME TO", .44, .05, (.10, .95, 4.14)), "wood", CREAM); lit(text("AREA 52", .98, .06, (.10, .95, 3.38)), WARM)
    paint(text("YOU WERE", .46, .05, (.10, .95, 2.60)), "wood", CREAM); paint(text("NEVER HERE", .46, .05, (.10, .95, 2.10)), "wood", CREAM)
    b = snap(); h = paint(blob(1.0, (0, 0, 0), (.16, .80, 1.05), 3, .02), "skin", (.28, .42, .20))
    for v in h.data.vertices:
        if v.co.z < 0: v.co.y *= 1 + v.co.z * .55
    for s in (1, -1): e = paint(ball(.33, (.13, s * .33, .02), (.3, .75, 1.2), 2), "gel", (.04, .04, .06)); e.rotation_euler = (s * .5, 0, 0)
    pipe([(.16, -.12, -.55), (.17, 0, -.60), (.16, .12, -.55)], .03, "skin", (.10, .16, .08), 6); move(since(b), (.10, -2.15, 3.15))
    for y in (-2.4, -.8, .8, 2.4): pipe([(0, y, 1.70), (.75, y, 1.62)], .035, "metal", IRON, 5); paint(lathe([(0, .14), (.12, .10), (.17, 0), (0, .02)], 10), "metal", IRON).location = (.78, y, 1.58)
    solid((.5, 5.0, 3), (-.1, 0, 1.5)); lamp((1.5, 0, 1.9), (1, .75, .45), 6, .9)

# ---------------------------------------------------------------- the base
def hangar(closed=False):                                                                       # a half barrel of corrugated iron; one door stands open
    R, L, n = 2.75, 5.6, 22; f = L / 2
    arc = lambda r, x: [V3(x, r * cos(pi * k / n), max(0, r * sin(pi * k / n) * 1.12)) for k in range(n + 1)]
    m = 15                                                                           # corrugated shell
    rows = [arc(R + (.075 if i % 2 else 0), -f + L * i / (2 * m)) for i in range(2 * m + 1)]; q = n + 1
    V = [p for r in rows for p in r]; F = [(i * q + k, i * q + k + 1, (i + 1) * q + k + 1, (i + 1) * q + k) for i in range(2 * m) for k in range(n)]
    shell = mesh(V, F); paint(shell, "metal", (.27, .31, .27), stains=.7)
    if sum(p.normal.z for p in shell.data.polygons) < 0: shell.data.flip_normals()
    for x in (-f, -.95, .95, f): pipe(arc(R + .10, x), .10, "metal", OLIVE, 6)
    back = [V3(-f + .05, p.y, p.z) for p in arc(R, 0)]; paint(mesh(back + [p + V3(.08, 0, 0) for p in back], [tuple(range(q)), tuple(range(2 * q - 1, q - 1, -1))]), "metal", OLIVE2)
    w, h = 1.62, 2.25                                                                # front wall with a door hole on the +Y half
    top = [p for p in arc(R - .02, f - .12)]
    outer = [p for p in top if p.y >= w - .01 or p.z > h * 1.0]
    wall = [V3(f - .12, R - .02, 0)] + top[1:-1] + [V3(f - .12, -R + .02, 0), V3(f - .12, -w, 0), V3(f - .12, -w, h), V3(f - .12, w, h), V3(f - .12, w, 0)]
    k = len(wall); paint(mesh(wall + [p + V3(.10, 0, 0) for p in wall], [tuple(range(k)), tuple(range(2 * k - 1, k - 1, -1))] + [(i, (i + 1) % k, (i + 1) % k + k, i + k) for i in range(k)]), "metal", OLIVE, stains=.6)
    lit(chunk((.06, 3.2, 2.2), (f - .55, 0, 1.12), bevel=.02, wonk=0), (.10, .55, .34))   # what glows in there?
    for y, hh, a in () if closed else ((.35, 1.45, 0), (.95, 1.25, 1), (1.35, .8, 2)):                        # shapes in the glow
        paint(blob(.24, (f - .44, y, hh), (.5, 1, 1.1), 2), "flat", (.03, .06, .05)); block((.10, .34, hh - .1), (f - .44, y, (hh - .1) / 2), "flat", (.03, .06, .05), bevel=.3)
    for s in () if closed else (1, -1): eyesy = .35; lit(ball(.05, (f - .33, eyesy + s * .09, 1.47), n=1), WARM)
    def leaf(y, num, tilt=0):
        b = snap(); block((.12, 1.60, 2.20), (0, 0, 1.12), "metal", (.24, .26, .22), bevel=.08, stains=.5)
        for z in (.35, 1.12, 1.90): block((.16, 1.62, .10), (.03, 0, z), "metal", OLIVE2, bevel=.1)
        if num: paint(text(num, 1.35, .05, (.09, 0, 1.12)), "metal", CREAM)
        hazard(1.5, (.09, 0, .16), .16, .05, 6); move(since(b), (f + .10, y, 0), (tilt, 0, 0))
    leaf(-.80, "53" if closed else "52"); leaf(.82 if closed else 2.30, None, 0 if closed else .02)
    pipe([(f + .10, -1.8, 2.36), (f + .10, 3.0, 2.36)], .07, "metal", IRON, 6)
    block((.10, 3.3, .44), (f + .02, 0, 2.70), "metal", (.06, .06, .07), bevel=.2); lit(text("ALSO NOT A HANGAR" if closed else "NOT A HANGAR", .25 if closed else .32, .05, (f + .08, 0, 2.70)), WARM)
    b = snap(); s = 1.9                                                              # huge number on the roof, for the high camera
    for y, ch in ((-.72, "5"), (.72, "3" if closed else "2")):
        t = text(ch, s, .02, (0, 0, 0), (0, 0, pi / 2)); bpy.context.view_layer.update()
        for v in t.data.vertices: p = t.matrix_world @ v.co; a = (p.y + y) / R; v.co = (p.x, (R + .115 + p.z) * sin(a), (R + .115 + p.z) * cos(a) * 1.12)
        t.matrix_world = Matrix(); paint(t, "metal", (.52, .47, .36))
    move(since(b), (.0, 0, 0))
    for y in (-1.5, 1.5): pipe([(f, y, 3.0 if abs(y) < 1 else 2.62), (f + .35, y, 2.80)], .04, "metal", IRON, 6); paint(lathe([(0, .16), (.08, .14), (.22, 0), (0, .03)], 12), "metal", IRON).location = (f + .38, y, 2.68); lit(ball(.10, (f + .38, y, 2.67), n=1), WARM)
    for i, (x, y) in enumerate(() if closed else ((f + .55, -2.35), (f + .75, -1.85), (f + .5, -1.95))): block((.6, .6, .55), (x, y, .27 + (.55 if i == 2 else 0)), "wood", (.27, .26, .13), (0, 0, i * .3), .12, seed=i)
    solid((L, 2 * R, 3), (0, 0, 1.5))
    if not closed: lamp((f + 1.5, .6, 1.5), (.35, 1, .60), 6, 1.0)
    lamp((f + 1.6, -1.6, 2.3), WARM, 4.5, .7)

def tower():
    for x in (.95, -.95):
        for y in (.95, -.95): pipe([(x * 1.25, y * 1.25, 0), (x * .92, y * .92, 3.5)], [.13, .11], "wood", WOOD, 8); block((.45, .45, .22), (x * 1.25, y * 1.25, .11), "stone", CONC)
    for a in range(4):
        b = snap()
        for z in (.5, 1.9): k = 1.22 - z * .085; pipe([(k * .95, -k * .95, z), (k * .92, k * .92, z + 1.25)], .05, "wood", (.32, .21, .12), 6); pipe([(k * .95, k * .95, z), (k * .92, -k * .92, z + 1.25)], .05, "wood", (.32, .21, .12), 6)
        move(since(b), rot=(0, 0, a * pi / 2))
    block((2.6, 2.6, .18), (0, 0, 3.55), "wood", (.30, .20, .11)); 
    for i in range(6): block((.36, 2.62, .05), (-1.08 + i * .43, 0, 3.66), "wood", (.33, .22, .12) if i % 2 else (.27, .17, .10), bevel=.1, seed=i)
    for a in range(4):
        b = snap(); block((.10, 2.5, .62), (1.22, 0, 3.98), "metal", OLIVE, bevel=.12, seed=a, stains=.4); hazard(2.3, (1.29, 0, 3.82), .14, .03, 10); move(since(b), rot=(0, 0, a * pi / 2))
    for x in (1.05, -1.05):
        for y in (1.05, -1.05): pipe([(x, y, 3.6), (x, y, 5.25)], .07, "wood", WOOD, 6)
    paint(mesh([(1.55, -1.55, 5.15), (1.55, 1.55, 5.15), (-1.55, 1.55, 5.15), (-1.55, -1.55, 5.15), (0, 0, 5.95), (1.55, -1.55, 5.03), (1.55, 1.55, 5.03), (-1.55, 1.55, 5.03), (-1.55, -1.55, 5.03)], [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4), (5, 6, 1, 0), (6, 7, 2, 1), (7, 8, 3, 2), (8, 5, 0, 3), (8, 7, 6, 5)]), "metal", (.24, .28, .15), stains=.7)
    b = snap(); paint(text("52", .95, .03, (0, 0, .02), (0, 0, pi / 2)), "metal", CREAM); move(since(b), (.86, 0, 5.51), (0, .477, 0)); lit(ball(.12, (0, 0, 6.02), n=2), HOT)
    for s in (1, -1): pipe([(1.45, s * .24 - .2, 0), (1.22, s * .24 - .2, 3.6)], .045, "wood", WOOD, 6)
    for i in range(9): pipe([(1.44 - i * .025, -.46, .3 + i * .38), (1.44 - i * .025, .06, .3 + i * .38)], .035, "wood", WOOD, 5)
    r = random.Random(3)
    for a in range(7): t = -.9 + a * .5; p = P(1.95, t); paint(blob(.30, (p.x, p.y, .17), (1.0, .72, .55), 2, .1, a), "cloth", (.42, .34, .20)).rotation_euler = (0, 0, t + pi / 2)
    for a in range(5): t = -.65 + a * .5; p = P(1.92, t); paint(blob(.29, (p.x, p.y, .44), (1.0, .72, .55), 2, .1, a + 9), "cloth", (.38, .30, .18)).rotation_euler = (0, 0, t + pi / 2)
    solid((2.6, 2.6, 4), (0, 0, 2)); solid((.8, 2.6, .8), (1.75, .3, .4))
def searchlight():                                                                   # the head; shines along +X, turns around its own origin
    b = snap(); paint(lathe([(0, -.42), (.24, -.40), (.40, -.18), (.46, .16), (.50, .30), (.44, .32), (.42, .24), (0, .22)], 18), "metal", OLIVE2); lit(lathe([(0, .27), (.42, .26), (.42, .24), (0, .23)], 18), ICE); paint(ring(.47, .05, (0, 0, .31), n=20, m=6), "silver", CHROME)
    move(since(b), (0, 0, 0), (0, pi / 2, 0)); pipe([(0, -.55, 0), (0, .55, 0)], .06, "metal", IRON, 8); pipe([(0, -.55, 0), (0, -.55, -.45), (0, 0, -.62), (0, .55, -.45), (0, .55, 0)], .05, "metal", IRON, 6)

def hangar_b(): hangar(True)                                                           # the one next door, shut

def gate():                                                                          # the back faces the highway, the front the camera
    for s in (1, -1):
        block((.72, .72, .5), (0, s * 3.1, .25), "stone", CONC, bevel=.15); 
        for x in (.22, -.22):
            for y in (.22, -.22): pipe([(x, s * 3.1 + y, .4), (x, s * 3.1 + y, 3.9)], .055, "metal", OLIVE, 6)
        for i in range(6): z = .6 + i * .55; sgn = 1 if i % 2 else -1; pipe([(.22, s * 3.1 - .22 * sgn, z), (.22, s * 3.1 + .22 * sgn, z + .5)], .035, "metal", OLIVE2, 5); pipe([(-.22, s * 3.1 - .22 * sgn, z), (-.22, s * 3.1 + .22 * sgn, z + .5)], .035, "metal", OLIVE2, 5)
        lit(ball(.15, (0, s * 3.1, 4.12), n=2), HOT); paint(lathe([(.17, 0), (.17, .07), (0, .08)], 10), "metal", IRON).location = (0, s * 3.1, 3.93)
    for z in (3.12, 3.88):
        for x in (.18, -.18): pipe([(x, -3.1, z), (x, 3.1, z)], .055, "metal", OLIVE, 6)
    block((.18, 4.6, .98), (0, 0, 3.52), "metal", (.07, .09, .07), bevel=.15)
    for s in (1, -1): b = snap(); lit(text("AREA 52", .86, .07, (.10, 0, 3.53)), WARM); move(since(b), rot=(0, 0, 0 if s > 0 else pi))
    block((.07, 3.3, .42), (.02, 0, 2.82), "metal", CREAM, bevel=.15, stains=.4); paint(text("NOTHING TO SEE HERE", .26, .03, (.06, 0, 2.82)), "metal", RED)
    for y in (-1.3, 1.3): pipe([(0, y, 3.1), (0, y, 2.98)], .03, "metal", IRON, 5)
    b = snap()                                                                       # the barrier, up for good
    for i in range(7): pipe([(0, .1 + i * .55, 0), (0, .1 + (i + 1) * .55, 0)], .085, "metal", RED if i % 2 else CREAM, 8)
    lit(ball(.10, (0, 3.98, .0), n=1), HOT); block((.34, .5, .4), (0, -.1, 0), "metal", IRON); move(since(b), (.75, -3.3, 1.05), (1.86, 0, 0)); block((.4, .4, 1.0), (.75, -3.3, .5), "metal", YEL, bevel=.15)
    solid((.9, .9, 3), (0, 3.1, 1.5)); solid((.9, .9, 3), (0, -3.1, 1.5)); lamp((1.2, 0, 2.6), (1, .70, .35), 6, .9)
def booth():                                                                         # the guard's hut. The guard went for donuts.
    block((1.35, 1.35, .95), (0, 0, .48), "metal", OLIVE, bevel=.06, stains=.4); lit(chunk((1.24, 1.24, .72), (0, 0, 1.28), bevel=.02, wonk=0), WARM)
    for x in (.62, -.62):
        for y in (.62, -.62): block((.13, .13, .85), (x, y, 1.30), "metal", OLIVE2, bevel=.1)
    block((1.75, 1.75, .18), (0, 0, 1.76), "metal", OLIVE2, bevel=.2, stains=.5); block((1.1, 1.1, .12), (0, 0, 1.90), "metal", OLIVE)
    paint(text("STOP", .40, .03, (.69, 0, .55)), "metal", CREAM); hazard(1.3, (.69, 0, .14), .18, .04, 6)
    b = snap(); paint(ring(.36, .17, n=22, m=10), "bone", (.44, .26, .11)); i = paint(ring(.36, .172, (0, 0, .045), n=22, m=10), "gel", (.55, .22, .30)); i.scale = (1, 1, .85)
    for k in range(10): paint(chunk((.10, .035, .035), P(.36 + .08 * sin(k * 2.2), k * tau / 10, .20), (0, 0, k * 1.7), .3), "flat", (YEL, CREAM, TEAL)[k % 3])
    move(since(b), (.12, 0, 2.12), (0, .5, 0), 1.25)
    solid((1.5, 1.5, 2), (0, 0, 1)); lamp((1.2, 0, 1.3), WARM, 3.5, .5)
def fence():                                                                         # 2 units long, along Y; wire mesh as a few fat wires
    for y in (-1, 1): pipe([(0, y, 0), (0, y, 1.55), (.18, y, 1.78)], .055, "metal", OLIVE2, 6)
    pipe([(0, -1, 1.50), (0, 1, 1.50)], .035, "metal", OLIVE2, 5); pipe([(0, -1, .10), (0, 1, .10)], .035, "metal", OLIVE2, 5)
    for i in range(-3, 6): a = -1 + i * .36; q = lambda y: max(-1, min(1, y)); y0, y1 = a, a + 1.4; pipe([(0, q(y0), .10 + (q(y0) - y0)), (0, q(y1), 1.5 - (y1 - q(y1)))], .013, "metal", STEEL, 4); pipe([(0, -q(y0), .10 + (q(y0) - y0)), (0, -q(y1), 1.5 - (y1 - q(y1)))], .013, "metal", STEEL, 4)
    for i in range(3): x, z = .05 + i * .065, 1.60 + i * .085; pipe([(x, -1, z), (x, 1, z)], .014, "metal", IRON, 4)
    solid((.16, 2.0, 1.8), (0, 0, .9))
def fence_sign():
    fence(); k = snap(); block((.05, 1.0, .74), (.05, 0, .92), "metal", YEL, (0, 0, .05), .12, .03); paint(blob(.20, (.09, 0, 1.02), (.3, .85, 1.05), 2, .02), "flat", (.06, .07, .06))
    for s in (1, -1): paint(blob(.06, (.135, s * .07, 1.02), (.4, .7, 1.2), 1, 0), "flat", YEL)
    paint(text("NO ALIENS", .16, .02, (.09, 0, .68)), "flat", (.06, .06, .06))

def rail():                                                                          # ranch fence, 2 long, along Y. You can shoot over it, so its box is low
    for y, l in ((-1, .06), (0, -.05)): paint(prism(rounded(.17, .17, .04, 2), 0, 1.02, .86), "wood", (.23, .155, .10), stains=.4).location = (0, y, 0)
    for z, a, b in ((.40, .015, -.02), (.80, -.02, .03)): block((.07, 2.06, .15), (.09, 0, z), "wood", (.30, .205, .13), (a, 0, b * .5), .15, .05, seed=int(z * 10))
    solid((.16, 2.0, .48), (0, 0, .24))
def tape():                                                                          # DO NOT CROSS, 2 long, along Y: the science people closed this off
    paint(lathe([(.20, 0), (.19, .06), (.05, .09), (0, .09)], 12), "stone", (.10, .10, .11)).location = (0, -1, 0)
    for i in range(5): paint(lathe([(.045, 0), (.045, .19), (0, .19)], 8), "metal", (.08, .08, .085) if i % 2 else (.64, .44, .06)).location = (0, -1, .08 + i * .19)
    n = 10; q = lambda i: V3(0, -1 + 2 * i / n, .88 - .13 * sin(pi * i / n)); w = V3(0, 0, .11)
    for i in range(n):
        a, b = q(i), q(i + 1); o = mesh([a, b, b + w, a + w, a + V3(-.012, 0, 0), b + V3(-.012, 0, 0), b + w + V3(-.012, 0, 0), a + w + V3(-.012, 0, 0)], [(0, 1, 2, 3), (7, 6, 5, 4)]); paint(o, "flat", (.08, .08, .085) if i % 2 else (.64, .44, .06))

def ufo_body(broken=False):
    """The saucer: 5.8 across. broken = after the landing."""
    n = 30; hull = (.36, .40, .45)
    paint(lathe([(0, .62), (.95, .60), (1.25, .50), (2.45, .16), (2.78, .02), (2.82, -.07), (2.45, -.24), (1.35, -.52), (.8, -.60), (0, -.62)], n), "silver", hull, stains=.7 if broken else .2)
    paint(ring(1.30, .10, (0, 0, .50), n=28, m=6), "metal", IRON); paint(ring(2.80, .085, (0, 0, -.03), n=36, m=6), "metal", (.24, .27, .32))
    for i in range(10): a = (i + .5) * tau / 10; b = snap(); block((1.02, .07, .03), (1.92, 0, .355), "metal", IRON, (0, .30, 0), .1, 0); move(since(b), rot=(0, 0, a))
    for i in range(15):                                                              # three colours, so that they can chase each other round
        a = i * tau / 15; p = P(2.55, a, .20); o = ball(.145, p, (1, 1, .7), 2); lit(o, (CYAN, GOO, VIOLET)[i % 3]); paint(ring(.16, .035, P(2.55, a, .16), n=10, m=5), "metal", IRON)
    paint(lathe([(1.05, -.56), (1.15, -.66), (.6, -.70), (0, -.68)], 22), "metal", IRON); lit(lathe([(0, -.74), (.55, -.72), (.6, -.68), (0, -.66)], 18), CYAN if not broken else (.08, .30, .36))
def ufo_dome(broken=False):
    if broken:                                                                       # the lid is gone
        o = lathe([(1.0, .55), (.98, .80), (.86, 1.10), (.80, 1.08), (.92, .78), (.94, .56), (0, .60)], 20)
        for i, v in enumerate(o.data.vertices):
            if v.co.z > 1.0: v.co.z += (.22 * sin(i * 2.7) - .10)
        paint(o, "gel", (.12, .40, .36))
    else: paint(lathe([(1.0, .55), (.98, .80), (.84, 1.12), (.55, 1.38), (.25, 1.48), (0, 1.50)], 20), "gel", (.12, .40, .36)); paint(ring(1.0, .09, (0, 0, .60), n=26, m=6), "silver", CHROME)
    if not broken: lit(ball(.13, (0, 0, 1.55), n=2), GOO)
def ufo_wreck():                                                                     # nose down in the sand, at the end of its furrow
    b = snap(); ufo_body(True); ufo_dome(True)
    block((.85, .62, .06), (1.75, -.75, .44), "metal", (.08, .07, .07), (0, .30, -.40), .15, .2, 4)     # a missing panel with loose wires
    for k in range(4): c = V3(1.70 + .1 * k, -.70 - .05 * k, .44); pipe([c, c + V3(.05, -.03 * k, .28), c + V3(.22, .10 - .07 * k, .36 - .05 * k)], .028, "leather", (RED, YEL, TEAL, CREAM)[k], 5)
    for a, r in ((2.2, 2.0), (3.6, 1.9), (5.0, 2.1)): paint(blob(.34, P(r, a, .36), (1.2, .8, .10), 2, .5, int(a * 9)), "flat", (.07, .055, .05))
    alien((.05, .05, .58), 1.75, (0, -.12, .35))                              # the pilot is still waiting for the tow truck
    pipe([(-.95, 1.55, .3), (-1.25, 2.05, 1.05), (-1.35, 2.25, 1.35)], [.10, .08, .07], "metal", STEEL, 8); paint(lathe([(0, .08), (.32, .05), (.34, 0), (0, -.02)], 14), "metal", IRON).location = (-1.37, 2.28, 1.42)    # a landing leg in the air
    move(since(b), (0, 0, .72), (.10, .30, 0))
    for a in range(11):                                                              # the earth it pushed up
        t = -1.25 + a * .25; r = 2.55 + .15 * sin(a * 2.7); paint(blob(.62 + .16 * sin(a * 1.9), P(r, t, .02), (1, 1.2, .62), 2, .25, a), "stone", ROCK if a % 2 else SOIL)
    for a in range(9): t = -1.4 + a * .35; paint(blob(.22 + .08 * (a % 3), P(3.35 + .3 * (a % 2), t, .05), n=2, wonk=.3, seed=a), "stone", ROCK2 if a % 2 else ROCK3)
    b = snap(); pipe([(0, 0, 0), (0, 0, 1.5)], .05, "metal", STEEL, 6); block((.06, .74, .92), (.05, 0, 1.48), "metal", CREAM, bevel=.15); paint(text("NO", .30, .03, (.09, 0, 1.68)), "metal", RED); paint(text("PARKING", .155, .03, (.09, 0, 1.40)), "metal", RED); move(since(b), (1.6, -2.9, 0), (.38, .12, -.2))
    solid((4.6, 4.6, 2), (0, 0, 1)); solid((4.6, 4.6, 2), (0, 0, 1), 45); lamp((2.6, -1.4, 1.8), CYAN, 6, 1.0); lamp((-2.4, 1.6, 1.8), (.55, .35, 1), 6, .9)
def furrow():                                                                        # 9 long, runs along X; you can walk through it
    L = 9.0; R = random.Random(4); n = 26
    edge = [(-L / 2 + L * i / n) for i in range(n + 1)]; w = lambda x: 1.05 + .55 * (x + L / 2) / L + .12 * sin(x * 3.1)
    out = [(x, w(x)) for x in edge] + [(x, -w(x) - .1 * sin(x * 2.3)) for x in reversed(edge)]; paint(prism(out, 0, .025), "flat", (.085, .045, .04))
    out2 = [(x, w(x) * .55 + .06 * sin(x * 5)) for x in edge[2:]] + [(x, -w(x) * .5) for x in reversed(edge[2:])]; paint(prism(out2, 0, .035), "flat", (.045, .03, .035))
    for i in range(34):
        x = -L / 2 + .15 + L * R.random(); s = 1 if i % 2 else -1; k = .20 + .16 * R.random() * (1 + (x + L / 2) / L)
        paint(blob(k, (x, s * (w(x) + .10 * R.random()), .0), (1.5, .85, .62), 1, .3, i), "stone", (ROCK, SOIL, ROCK3)[i % 3], sharp=60)
    for i in range(9): x = -L / 2 + 1 + i * .85; pipe([(x, -.3 + .5 * R.random(), .035), (x + .5, -.3 + .5 * R.random(), .035)], .03, "flat", (.12, .06, .05), 4)
    for i in range(10): lit(ball(.045 + .03 * R.random(), (-L / 2 + 1.5 + i * .7, R.uniform(-.8, .8), .03), (1, 1, .5), 1), (1, .28, .06))
    for x, y, a in ((-2.2, 1.9, .4), (.6, -2.1, 1.1), (2.4, 2.2, 2.0)): o = paint(prism([(.5, 0), (.12, .34), (-.42, .20), (-.36, -.24), (.1, -.30)], 0, .06), "silver", (.34, .38, .43)); o.location = (x, y, .16); o.rotation_euler = (.35, .2, a)

def radar_base():
    paint(lathe([(1.25, 0), (1.25, .35), (1.05, .45), (.95, 1.35), (.72, 1.60), (0, 1.62)], 8), "stone", CONC, stains=.6); block((.10, .62, 1.0), (1.02, 0, .62), "metal", OLIVE, (0, -.08, 0), .1); hazard(.6, (1.10, 0, .22), .12, .03, 4)
    for i in range(4): a = i * pi / 2 + .5; lit(ball(.07, P(1.0, a, 1.50), n=1), HOT)
    block((.8, .7, .6), (-.4, 1.5, .3), "metal", STEEL, bevel=.12); pipe([(-.4, 1.2, .3), (-.3, .9, .2)], .06, "leather", IRON, 6); paint(text("52", .5, .03, (.0, 1.5, .32)), "metal", CREAM)
    solid((2.2, 2.2, 2), (0, 0, 1)); solid((.9, .8, .7), (-.4, 1.5, .35))
def radar_dish():                                                                    # turns; the dish looks along +X, a bit up
    paint(lathe([(.55, 1.60), (.60, 1.75), (.42, 1.85), (0, 1.86)], 14), "metal", IRON)
    for s in (1, -1): pipe([(-.1, s * .32, 1.8), (-.15, s * .42, 2.5)], [.12, .09], "metal", OLIVE, 8)
    b = snap(); R = 1.9; prof = [(0, .02), (.6, .08), (1.2, .30), (1.7, .62), (R, .80)]
    paint(lathe(prof + [(R + .05, .74), (1.7, .52), (1.2, .18), (.6, -.06), (0, -.12)], 26), "metal", (.44, .44, .40), stains=.4); paint(ring(R + .02, .06, (0, 0, .78), n=30, m=6), "metal", RED)
    for i in range(8): a = i * tau / 8; pipe([P(.45, a, .07), P(1.2, a, .33), P(1.82, a, .74)], .028, "metal", STEEL, 5)
    for i in range(3): a = i * tau / 3; pipe([P(1.55, a, .52), (0, 0, 1.75)], .035, "metal", IRON, 5)
    paint(lathe([(0, 1.60), (.16, 1.62), (.12, 1.90), (0, 1.92)], 10), "metal", IRON); lit(ball(.11, (0, 0, 1.98), n=2), GOO); block((.4, .4, .5), (0, 0, -.3), "metal", OLIVE2)
    move(since(b), (0, 0, 2.55), (0, .95, 0))

def trailer():                                                                       # a silver sausage on wheels; long in Y
    L, W, H = 4.4, 1.9, 1.75; n = 10; prof = [(-.0, .0), (.30, .55), (.75, .86), (1.3, .98), (2.2, 1.0)]; ys = [-L / 2 + .02] + [-L / 2 + .12, -L / 2 + .35, -L / 2 + .75, 0, L / 2 - .75, L / 2 - .35, L / 2 - .12, L / 2 - .02]; ks = [.55, .74, .89, 1, 1, 1, .89, .74, .55]
    sec = lambda k, y: [V3(W / 2 * k * (abs(cos(a)) ** .62) * (1 if cos(a) >= 0 else -1), y, .50 + H / 2 + H / 2 * k * (abs(sin(a)) ** .62) * (1 if sin(a) >= 0 else -1)) for a in [tau * i / 16 + pi / 16 for i in range(16)]]
    V = [p for y, k in zip(ys, ks) for p in sec(k, y)]; m = 16; F = [(i * m + j, i * m + (j + 1) % m, (i + 1) * m + (j + 1) % m, (i + 1) * m + j) for i in range(len(ys) - 1) for j in range(m)] + [tuple(range(m)), tuple(range(len(V) - 1, len(V) - m - 1, -1))]
    paint(mesh(V, F), "silver", (.44, .47, .50), stains=.35, sharp=50)
    for s in (1, -1): block((.05, 3.2, .20), (s * (W / 2 + .0), 0, .98), "metal", TEAL, bevel=.1, wonk=0); block((.05, 3.2, .07), (s * (W / 2), 0, .80), "metal", RED, bevel=.1, wonk=0)
    for y, w in ((-1.15, .75), (1.25, .62)): lit(chunk((.05, w, .48), (W / 2 + .01, y, 1.52), bevel=.15, wonk=0), WARM); loop([(W / 2 + .02, y - w / 2 - .03), (W / 2 + .05, y - w / 2 - .03)], 1.5, .02, "metal", IRON); block((.08, w + .12, .07), (W / 2 + .02, y, 1.26), "metal", CREAM); block((.08, w + .12, .07), (W / 2 + .02, y, 1.79), "metal", CREAM)
    block((.06, .66, 1.36), (W / 2 + .02, .22, 1.20), "metal", CREAM, bevel=.12); lit(chunk((.04, .34, .34), (W / 2 + .06, .22, 1.55), bevel=.2, wonk=0), CYAN); block((.45, .75, .14), (W / 2 + .32, .22, .20), "wood", WOOD); block((.07, .06, .05), (W / 2 + .07, -.02, 1.18), "metal", IRON)
    for y in (-.55, .15, .85): pass
    for s in (1, -1): paint(ring(.27, .13, (s * (W / 2 - .10), -.95, .36), (0, pi / 2, 0), 16, 7), "leather", (.085, .08, .085)); paint(ball(.16, (s * (W / 2 - .06), -.95, .36), (.5, 1, 1), 2), "silver", CHROME)
    pipe([(0, L / 2 - .2, .42), (0, L / 2 + .75, .40)], .06, "metal", IRON, 6); pipe([(0, L / 2 + .7, .40), (0, L / 2 + .7, 0)], .05, "metal", IRON, 6)
    for i in range(6):                                                               # striped awning
        y0, y1 = -1.95 + i * .30, -1.95 + (i + 1) * .30; W2 = [(W / 2, y0, 2.02), (W / 2, y1, 2.02), (W / 2 + 1.15, y1, 1.72), (W / 2 + 1.15, y0, 1.72)]; W2 += [(x, y, z - .05) for x, y, z in W2]; paint(mesh(W2, [(0, 1, 2, 3), (7, 6, 5, 4), (0, 3, 7, 4), (1, 5, 6, 2), (2, 6, 7, 3), (0, 4, 5, 1)]), "cloth", RED if i % 2 else CREAM)
    for y in (-1.93, -.17): pipe([(W / 2 + 1.12, y, 1.70), (W / 2 + 1.12, y, 0)], .03, "metal", STEEL, 5)
    paint(lathe([(0, .03), (.3, .10), (.44, .22), (.40, .20), (0, 0)], 14), "metal", CREAM).matrix_world = Matrix.Translation((-.3, 1.2, 2.40)) @ Matrix.Rotation(.8, 4, "Y"); pipe([(-.3, 1.2, 2.1), (-.3, 1.2, 2.45)], .04, "metal", IRON, 5)
    block((.62, .75, .22), (-.1, -.7, 2.32), "metal", CREAM, bevel=.2)
    solid((W, L, 2.4), (0, 0, 1.2)); lamp((W / 2 + 1.0, -.6, 1.4), WARM, 4.5, .7)

def wheel(at, r=.42, w=.30, hub=CREAM):
    b = snap(); paint(lathe([(r * .55, -w / 2), (r * .92, -w / 2), (r, -w * .32), (r, w * .32), (r * .92, w / 2), (r * .55, w / 2)], 16), "leather", (.085, .08, .085)); paint(lathe([(0, w * .46), (r * .3, w * .46), (r * .56, w * .36), (r * .56, -w * .36), (r * .3, -w * .46), (0, -w * .46)], 12), "metal", hub)
    return move(since(b), at, (pi / 2, 0, 0))
def transporter():                                                                   # cab at +X, the missile lies on it with its nose over the cab
    for x in (-2.9, -2.0, -1.1, 1.5, 2.6):
        for s in (1, -1): wheel((x, s * .92, .44), .44, .34, OLIVE)
    block((7.0, 1.35, .34), (-.1, 0, .82), "metal", OLIVE2, bevel=.12); block((5.2, 1.95, .16), (-1.1, 0, 1.02), "metal", OLIVE, bevel=.15, stains=.5); hazard(1.9, (-3.68, 0, 1.0), .16, .06, 8)
    block((1.55, 2.0, 1.05), (2.62, 0, 1.32), "metal", OLIVE, bevel=.16, stains=.3); block((1.05, 1.86, .52), (2.40, 0, 2.02), "metal", OLIVE, bevel=.18)
    lit(chunk((.05, 1.5, .40), (2.90, 0, 2.02), (0, -.25, 0), .1, 0), (.55, .75, .85))
    for s in (1, -1): lit(chunk((.80, .05, .34), (2.40, s * .925, 2.02), bevel=.1, wonk=0), (.55, .75, .85)); lit(ball(.13, (3.38, s * .66, 1.12), (.5, 1, 1), 2), WARM)
    block((.18, 2.15, .30), (3.42, 0, .72), "metal", STEEL, bevel=.2); 
    for i in range(5): block((.05, .07, .42), (3.40, -.30 + i * .15, 1.18), "metal", IRON, bevel=.1)
    lit(ball(.12, (2.2, .6, 2.36), n=2), HOT)
    for x in (-3.0, -1.4, .5):                                                          # cradles
        block((.34, 1.25, .26), (x, 0, 1.20), "metal", YEL, bevel=.15)
        for s in (1, -1): block((.34, .18, .55), (x, s * .56, 1.44), "metal", YEL, (s * -.35, 0, 0), .2)
    for s in (1, -1): pipe([(-3.2, s * .75, 1.1), (-1.4, s * .72, 1.12)], .09, "silver", CHROME, 8); paint(chunk((.7, .06, .55), (.7, s * .96, 1.36), (0, 0, 0), .15), "metal", OLIVE2)
    paint(text("52", .62, .03, (.0, 0, 0))  , "metal", CREAM).matrix_world = Matrix.Translation((2.62, -1.02, 1.32)) @ Matrix.Rotation(-pi / 2, 4, "Z") @ Matrix.Rotation(pi / 2, 4, "Z") @ Matrix.Rotation(pi / 2, 4, "X")
    solid((7.2, 2.1, 2.2), (-.1, 0, 1.1)); lamp((3.9, 0, 1.0), WARM, 4, .6)
def missile():                                                                       # nose to +X; the origin is the tail, so it can tip up on it
    R, L = .54, 5.0
    b = snap(); paint(lathe([(0, 0), (.30, 0), (.42, .06), (R, .22), (R, 1.35)], 20), "metal", CREAM); paint(lathe([(R, 1.35), (R + .005, 1.36), (R + .005, 1.70), (R, 1.71)], 20), "metal", RED)
    paint(lathe([(R, 1.7), (R, 3.65)], 20), "metal", CREAM, stains=.25); paint(lathe([(R, 3.64), (R * .93, 4.05), (R * .72, 4.5), (R * .38, 4.85), (0, 5.0)], 20), "metal", RED); paint(ring(R + .01, .05, (0, 0, 3.64), n=22, m=6), "silver", CHROME)
    lit(lathe([(0, -.02), (.29, -.02), (.26, .02), (0, .02)], 14), (1, .35, .08))
    move(since(b), rot=(0, pi / 2, 0))
    for k in range(4):                                                                  # fins
        a = k * pi / 2 + pi / 4; b = snap(); paint(prism([(-.10, .42), (1.15, .50), (.45, 1.12), (-.22, 1.12)], -.05, .05), "metal", RED, stains=.3); move(since(b), rot=(a, 0, 0))
    for s in (1, -1):                                                                   # shark face: somebody was bored
        paint(ball(.19, (3.92, s * .33, .36), n=2), "bone", (.60, .57, .48)); paint(ball(.085, (4.03, s * .40, .46), n=2), "flat", (.05, .05, .06)); block((.46, .22, .10), (3.86, s * .35, .53), "metal", (.24, .05, .04), (s * -.55, .30, 0), .3)
        mouth = [(3.05, -.10), (3.55, -.20), (4.25, -.10), (4.0, -.34), (3.4, -.42)]; paint(mesh([V3(x, s * (max(.02, (R + .012) ** 2 - z * z)) ** .5 * (1 if x < 3.7 else .88), z) for x, z in mouth], [(0, 1, 2, 3, 4)]), "flat", (.12, .02, .03))
        for i in range(5): x = 3.22 + i * .19; paint(spike((x, s * ((R + .02) ** 2 - .035) ** .5 * (1 if x < 3.7 else .93), -.17), (0, 0, -1), .13, .05, n=5, rings=3), "bone", (.62, .58, .48))
    t = text("FREE HUGS", .42, .03, (0, 0, 0)); t.matrix_world = Matrix.Translation((2.42, 0, R + .015)) @ Matrix.Rotation(pi / 2, 4, "Z") @ Matrix.Rotation(-pi / 2, 4, "Z"); paint(t, "metal", (.06, .16, .18))
    bpy.context.view_layer.update()
    for v in t.data.vertices: p = v.co; a = p.y / R * 1.0; v.co = (p.x, R * sin(a), R * cos(a) - R + p.z)

def button_base():                                                                   # step on it. Everybody steps on it.
    paint(prism(rounded(2.7, 2.7, .3, 3), 0, .05), "metal", (.24, .24, .25), stains=.5)
    for i in range(4):
        b = snap(); hazard(2.3, (1.19, 0, .06), .05, .26, 10); move(since(b), rot=(0, 0, i * pi / 2))
    paint(lathe([(.78, .04), (.82, .16), (.74, .19), (.70, .05)], 24), "silver", CHROME)
    for i in range(3): a = i * pi / 2 + pi / 4; block((.5, .13, .02), P(1.04, a, .06), "metal", CREAM, (0, 0, a), .1, 0)
    b = snap(); block((.55, 1.9, .85), (0, 0, .42), "metal", OLIVE, bevel=.12, stains=.3); block((.62, 2.0, .10), (.05, 0, .92), "metal", OLIVE2, (0, .25, 0), .2)
    for i in range(6): lit(ball(.06, (.10 + .10 * (i % 2), -.75 + i * .30, 1.0 - .02 * (i % 2)), n=1), (HOT, GOO, WARM)[i % 3])
    for y in (-.8, .8): pipe([(-.12, y, .8), (-.12, y, 2.0)], .05, "metal", IRON, 6)
    block((.10, 2.3, .95), (-.12, 0, 1.95), "metal", (.42, .06, .05), bevel=.15); lit(text("DO NOT", .40, .05, (-.05, 0, 2.17)), WARM); lit(text("STEP ON", .40, .05, (-.05, 0, 1.77)), WARM)
    move(since(b), (-1.75, 0, 0)); solid((.7, 2.1, 1.6), (-1.75, 0, .8)); lamp((0, 0, 1.5), (1, .2, .1), 4, .8)
def button_dome():
    paint(lathe([(.68, -.04), (.68, .05), (.60, .16), (.40, .25), (0, .29)], 24), "flat", (.62, .025, .015)); lit(ring(.69, .035, (0, 0, .05), n=24, m=6), HOT)

def pumpjack():
    block((3.6, 1.0, .22), (0, 0, .11), "stone", CONC); block((1.0, .9, .8), (-1.35, 0, .60), "metal", TEAL, bevel=.12, stains=.5); block((.7, .5, .45), (-1.9, 0, .45), "metal", RED, bevel=.15)
    for s in (1, -1): pipe([(.75, s * .48, .2), (.10, s * .10, 2.35)], .09, "metal", RED, 6); pipe([(-.55, s * .48, .2), (.0, s * .10, 2.35)], .09, "metal", RED, 6); pipe([(.55, s * .36, .85), (-.36, s * .36, .85)], .05, "metal", RED, 6)
    pipe([(.05, -.22, 2.38), (.05, .22, 2.38)], .13, "silver", CHROME, 10)
    paint(lathe([(.22, 0), (.26, .5), (.12, .56), (.10, .9), (0, .91)], 10), "metal", IRON).location = (2.02, 0, .1); pipe([(2.0, 0, .2), (2.0, 0, 1.4)], .025, "silver", CHROME, 5); paint(flatpatch(1.1, .3, 5, .02), "gel", (.035, .03, .04)).location = (2.05, .2, .0)
    solid((3.0, 1.1, 2), (-.4, 0, 1))
def pumpjack_beam():                                                                 # nods round its own origin
    block((3.4, .28, .34), (-.05, 0, .12), "metal", YEL, bevel=.12, stains=.4)
    paint(prism([(1.62, -.92), (1.98, -.72), (2.12, -.18), (2.05, .34), (1.60, .52), (1.45, 0)], -.17, .17), "metal", YEL, stains=.3).rotation_euler = (pi / 2, 0, 0)
    for s in (1, -1): paint(ball(.13, (1.86, s * .18, .16), (1, .4, 1), 2), "bone", (.60, .57, .48)); paint(ball(.06, (1.90, s * .235, .14), (1, .4, 1), 1), "flat", (.05, .05, .06))      # it is a horse, more or less
    pipe([(2.0, 0, -.6), (2.0, 0, -1.15)], .025, "silver", CHROME, 5); block((.5, .62, .55), (-1.62, 0, -.02), "metal", RED, bevel=.2)
def crank():                                                                         # turns round X
    for s in (1, -1): block((.10, .24, 1.0), (s * .50, 0, -.22), "metal", RED, bevel=.2); paint(ring(.42, .10, (s * .5, -.0, -.42), (0, pi / 2, 0), 14, 6), "metal", IRON)
    pipe([(-.55, 0, 0), (.55, 0, 0)], .09, "silver", CHROME, 8)

def cactus_parts(seed=0, arms=((.62, 1, .30), (.86, -1, .42)), h=1.55, r=.27):
    """The same painted saguaro as the man-eating one (art/creature_src/area52.py)."""
    def trunk(pts, rr): 
        n = 14; o = tube(pts, rr, n)
        for i, v in enumerate(o.data.vertices):
            c = V3(*pts[i // n]) if i < n * len(pts) else None
            if c is not None and i % 2: v.co = c + (v.co - c) * .84
        return paint(o, "skin", CACT, stains=.25, sharp=75)
    trunk([(0, 0, -.05), (0, 0, .25), (0, 0, h * .55), (0, 0, h * .85), (0, 0, h * .96), (0, 0, h)], [r * .92, r, r * 1.06, r * .92, r * .62, r * .2])
    for z, s, up in arms: trunk([(0, s * r * .6, z), (0, s * (r + .16), z), (0, s * (r + .27), z + .10), (0, s * (r + .29), z + up), (0, s * (r + .29), z + up + .10), (0, s * (r + .29), z + up + .14)], [.12, .13, .145, .14, .10, .04])
    R = random.Random(seed)
    for i in range(26): a, z = R.random() * tau, .15 + R.random() * (h * .8); paint(spike(P(r * .92, a, z), P(1, a, .3), .11, .016, n=4, rings=3), "bone", (.50, .46, .33))
def cactus_a(): cactus_parts(1); blossom((0, 0, 1.55)); solid((.6, .6, 1.5), (0, 0, .75))
def blossom(at, s=1):
    b = snap()
    for i in range(6): a = i * tau / 6; paint(blob(.085, P(.085, a, .03), (1, .6, .45), 2), "skin", (.52, .14, .26)).rotation_euler = (0, -.5, a)
    paint(ball(.05, (0, 0, .06), n=1), "skin", YEL); return move(since(b), at, scale=s)
def cactus_b():
    for x, y, r in ((0, 0, .42), (.55, .35, .30), (.25, -.55, .26), (-.45, .42, .22)):
        o = lathe([(0, -.05), (r * .8, 0), (r, r * .7), (r * .85, r * 1.3), (r * .4, r * 1.62), (0, r * 1.65)], 20)
        for i, v in enumerate(o.data.vertices):
            if (round(math.atan2(v.co.y, v.co.x) / tau * 20)) % 2: v.co.x *= .86; v.co.y *= .86
        o.location = (x, y, 0); paint(o, "skin", CACT2, sharp=75, stains=.2); blossom((x, y, r * 1.62), .8 + r)
        for k in range(12): a, t = k * 2.4, .3 + (k % 4) * .28; paint(spike(V3(x, y, r * 1.6 * t) + P(r * .88, a), P(1, a, .35), .12, .016, n=4, rings=3), "bone", (.50, .46, .33))
    solid((.9, .9, .8), (.05, 0, .4))
def cactus_c(): cactus_parts(5, ((.95, 1, .55), (1.35, -1, .38), (.60, -1, .22)), 2.45, .30); solid((.6, .6, 2), (0, 0, 1))

def barrel(at, rgb=OLIVE, lie=False, seed=0, glow=True):
    b = snap(); paint(lathe([(0, 0), (.36, 0), (.38, .04), (.36, .08), (.36, .38), (.385, .42), (.36, .46), (.36, .80), (.38, .84), (.36, .88), (.30, .88), (.29, .84), (0, .84)], 18), "metal", rgb, stains=.4)
    if glow: paint(lathe([(0, .855), (.28, .855), (.27, .83), (0, .83)], 14), "flat", (.22, .72, .06))
    s = block((.03, .34, .34), (.365, 0, .62), "metal", YEL, (pi / 4 * 0, 0, 0), .1, 0)
    for k in range(3): a = k * tau / 3 + pi / 2; paint(mesh([V3(.385, .02 * cos(a), .62 + .02 * sin(a)), V3(.385, .13 * cos(a - .45), .62 + .13 * sin(a - .45)), V3(.385, .13 * cos(a + .45), .62 + .13 * sin(a + .45))], [(0, 1, 2)]), "flat", (.06, .06, .05))
    return move(since(b), at, (0, pi / 2, seed) if lie else (0, 0, seed))
def barrels():
    barrel((0, 0, 0), OLIVE, seed=.4); barrel((.1, .82, 0), (.40, .30, .07), seed=-.5); barrel((-.70, .38, 0), OLIVE, seed=1.2); barrel((-.25, .42, .88), (.40, .30, .07), seed=.1)
    barrel((.55, -.55, .37), OLIVE, True, .35); paint(flatpatch(.52, .35, 8, .03), "flat", (.20, .66, .05)).location = (1.65, -.15, 0)
    solid((1.5, 1.7, 1.6), (-.2, .35, .8)); solid((1.0, .8, .8), (.9, -.4, .4)); lamp((1.4, 0, .9), GOO, 3, .8)
def puddle():                                                                        # knee-deep trouble
    paint(flatpatch(1.62, .22, 3, .02), "flat", (.10, .13, .035)); paint(flatpatch(1.36, .22, 3, .045), "flat", (.10, .40, .03)); paint(flatpatch(.92, .30, 6, .055), "flat", (.22, .72, .06))
    R = random.Random(2)
    for i in range(9): a, r = i * 2.4, .35 + .1 * i; lit(ball(.07 + .06 * R.random(), P(r, a, .05), (1, 1, .7), 2), (.26, .62, .14))
    for i in range(7): a = i * .9 + .3; paint(blob(.13 + .05 * (i % 3), P(1.62, a, .02), (1, 1, .7), 1, .3, i), "stone", ROCK3)
    b = snap(); paint(tube([(-.35, 0, 0), (.35, 0, 0)], [.05, .05], 6), "bone", STUFF.bone)
    for e in (1, -1):
        for d in (1, -1): paint(ball(.07, (e * .37, d * .05, 0), n=1), "bone", STUFF.bone)
    move(since(b), (.5, -.6, .10), (0, -.3, .7)); lamp((0, 0, .9), GOO, 3, 1.0)

def tube_thing(k):
    """What is in the jar: 0 a little grey, 1 a brain, 2 a pickled dinosaur"""
    if k == 0: alien((0, 0, -.38), 1.05, col=(.20, .32, .20))
    if k == 1:
        for s in (1, -1): o = paint(blob(.27, (0, s * .12, .12), (1.15, .75, .95), 3, .22, 5 + s), "skin", (.50, .24, .28))
        pipe([(-.05, 0, -.05), (-.08, .03, -.30), (.02, 0, -.52)], [.09, .06, .03], "skin", (.44, .22, .24), 7)
        for s in (1, -1): eyeball(.10, (.26, s * .13, .0), (1, s * .2, 0), EYE.yellow); pipe([(.16, s * .12, 0), (.05, s * .05, -.05)], .03, "skin", (.44, .10, .10), 5)
    if k == 2: 
        pipe([(-.02, .30, -.45), (0, .10, -.40), (0, -.02, -.10), (.03, .02, .22), (.12, .02, .34)], [.04, .11, .19, .10, .09], "skin", (.24, .38, .16), 10); paint(blob(.16, (.16, .02, .40), (1.3, .85, .8), 2), "skin", (.24, .38, .16))
        for s in (1, -1): eyeball(.06, (.24, .02 + s * .10, .46), (1, s * .6, .2), EYE.yellow); pipe([(.10, s * .13, .02), (.24, s * .16, .08)], [.04, .03], "skin", (.24, .38, .16), 5); pipe([(.02, s * .12, -.25), (.16, s * .15, -.45)], [.07, .05], "skin", (.24, .38, .16), 6)
def tubes():
    block((1.35, 4.5, .20), (0, 0, .10), "metal", (.24, .25, .26), bevel=.15, stains=.5)
    for i in range(3):
        y = -1.45 + i * 1.45; b = snap(); r = .56
        paint(lathe([(0, .1), (.70, .1), (.70, .34), (.62, .44), (.60, .50), (0, .50)], 18), "metal", STEEL); paint(lathe([(0, 1.96), (.60, 1.96), (.62, 2.02), (.70, 2.10), (.66, 2.30), (.40, 2.40), (0, 2.42)], 18), "metal", STEEL)
        back = [P(r, a, z) for z in (.48, 2.0) for a in [pi / 2 + pi * k / 9 for k in range(10)]]; lit(mesh(back + [p * .97 + V3(0, 0, p.z * .03) for p in back], [(k, k + 1, k + 11, k + 10) for k in range(9)] + [(k + 20, k + 30, k + 31, k + 21) for k in range(9)]), (GOO, (.30, .75, 1), (1, .55, .15))[i])
        for a in (-1.45, -.95, .95, 1.45): pipe([P(r, a, .46), P(r, a, 2.0)], .025 if abs(a) < 1 else .045, "silver", (.55, .66, .66), 5)
        bb = snap(); tube_thing((0, 1, 2)[i]); move(since(bb), (-.02, 0, 1.22))
        for k in range(5): lit(ball(.035 + .012 * (k % 3), (.25 * sin(k * 2.1), .33 * cos(k * 1.7), .7 + k * .25), n=1), ICE)
        lit(ball(.06, (.66, .18, .28), n=1), (GOO, HOT, WARM)[i]); lit(ball(.06, (.66, 0, .28), n=1), HOT); block((.03, .5, .16), (.70, 0, .24) if False else (.69, -.22, .27), "metal", CREAM, bevel=.1)
        pipe([P(.45, 2.6, 2.3), P(.75, 2.8, 2.55), V3(-.72, .72, 2.2), V3(-.72, .72, .2)], .055, "leather", (.10, .10, .11), 6); move(since(b), (0, y, 0))
    solid((1.4, 4.6, 2.3), (0, 0, 1.15)); lamp((1.2, -1.45, 1.3), GOO, 4, .8); lamp((1.2, 1.2, 1.3), (1, .6, .3), 4, .6)

def cow_body(sad=True):
    H, B = (.52, .48, .42), (.10, .085, .085)
    paint(tube([(-.88, 0, .02), (-.75, 0, .04), (-.35, 0, .05), (.25, 0, .04), (.55, 0, .08), (.72, 0, .10)], [.18, .37, .45, .43, .36, .22], 14), "skin", H, stains=.2)
    for p, r, sc, sd in (((-.35, .30, .22), .26, (1.1, .75, .9), 1), ((.20, -.32, .18), .24, (1, .7, 1), 2), ((-.62, -.20, .22), .20, (1, .9, .8), 3), ((.10, .16, .38), .22, (1.2, 1, .55), 4)): paint(blob(r, p, sc, 2, .2, sd), "skin", B)
    for x in (-.60, .42):
        for s in (1, -1): pipe([(x, s * .24, -.18), (x + .10, s * .30, -.52), (x + (.24 if x > 0 else -.08), s * .28, -.80)], [.15, .11, .10], "skin", H, 8); block((.20, .19, .14), (x + (.26 if x > 0 else -.08), s * .28, -.86), "leather", (.10, .08, .07), bevel=.25)
    paint(blob(.20, (-.42, 0, -.36), (1.1, 1, .8), 2), "skin", (.52, .30, .30))
    for i in range(4): pipe([(-.42 + (i % 2 - .5) * .16, (i // 2 - .5) * .16, -.46), (-.42 + (i % 2 - .5) * .19, (i // 2 - .5) * .19, -.60)], [.045, .03], "skin", (.50, .26, .28), 5)
    paint(chunk((.52, .40, .42), (.98, 0, .34), (0, .15, 0), .38, .04), "skin", H); paint(chunk((.26, .44, .30), (1.24, 0, .22), (0, .15, 0), .42), "skin", (.54, .32, .32)); paint(chunk((.30, .20, .06), (.98, .08, .56), (0, .1, .2), .4), "skin", B)
    for s in (1, -1): paint(ball(.04, (1.37, s * .10, .26), n=1), "flat", (.14, .05, .06)); eyeball(.115, (1.10, s * .20, .52), (1, s * .5, .2), ((.92, .90, .80), (.55, .52, .44))); paint(ball(.05, (1.195, s * .235, .53), n=1), "flat", (.05, .04, .05)); pipe([(.82, s * .18, .50), (.76, s * .42, .52), (.76, s * .52, .44)], [.05, .09, .03], "skin", H, 6); pipe([(.90, s * .12, .56), (.88, s * .22, .72), (.92, s * .24, .82)], [.055, .045, .015], "bone", STUFF.horn, 6)
    pipe([(-.90, 0, .10), (-1.12, .06, .05), (-1.18, .16, -.18), (-1.12, .20, -.38)], [.04, .035, .03, .03], "skin", H, 5); paint(blob(.08, (-1.10, .21, -.44), n=1), "hair", B)
def cow(): cow_body()
def mini_ufo():
    n = 22; paint(lathe([(0, .34), (.5, .32), (1.25, .06), (1.38, -.04), (1.2, -.14), (.55, -.28), (0, -.32)], n), "silver", (.40, .43, .48)); paint(ring(1.37, .05, (0, 0, -.04), n=26, m=5), "metal", IRON)
    for i in range(9): lit(ball(.09, P(1.08, i * tau / 9, .13), (1, 1, .7), 1), (CYAN, GOO, VIOLET)[i % 3])
    lit(lathe([(0, -.36), (.38, -.35), (.42, -.28), (0, -.28)], 16), CYAN); cockpit(.50, .28, .78)

def crop():                                                                          # flattened dry grass; from above: a grey's face with a halo of dots
    R = random.Random(9); ST, ST2, FLAT = (.56, .44, .20), (.46, .35, .15), (.42, .30, .14)
    paint(flatpatch(4.3, .05, 2, .02, 44), "flat", (.36, .25, .12))
    def strip(pts, w):                                                                 # one flattened lane
        out = [V3(p[0], p[1], 0) for p in pts]; q = []; m = len(out)
        for i, p in enumerate(out): d = (out[min(i + 1, m - 1)] - out[max(i - 1, 0)]).normalized(); nn = V3(-d.y, d.x, 0) * w / 2; q.append((p + nn, p - nn))
        paint(prism([(a.x, a.y) for a, _ in q] + [(b.x, b.y) for _, b in reversed(q)], 0, .035), "flat", (.66, .52, .28))
    circ = lambda r, k=40, cx=0, cy=0, a0=0, a1=tau: [(cx + r * cos(a0 + (a1 - a0) * i / k), cy + r * sin(a0 + (a1 - a0) * i / k)) for i in range(k + 1)]
    head = [((1.0 if cos(a) > 0 else 1.18) * 1.75 * cos(a), 1.42 * sin(a) * (1 if cos(a) > -.1 else 1 + .42 * cos(a))) for a in [tau * i / 40 for i in range(41)]]
    strip(circ(3.55), .42); strip(head, .34); strip([(-.95, -.38), (-1.02, 0), (-.95, .38)], .20)
    for s in (1, -1):
        o = [(.10 + .62 * cos(a) * .95, s * .62 + .34 * sin(a)) for a in [tau * i / 18 for i in range(18)]]; c, si = cos(s * .5), sin(s * .5); paint(prism([((x - .1) * c - (y - s * .62) * si + .1, (x - .1) * si + (y - s * .62) * c + s * .62) for x, y in o], 0, .036), "flat", (.66, .52, .28))
    dots = [P(2.55, i * tau / 8 + .39) for i in range(8)]
    for p in dots: paint(lathe([(0, .036), (.26, .036), (.30, 0)], 14), "flat", (.66, .52, .28)).location = p
    def lane(x, y):                                                                      # is this spot flattened?
        r = math.hypot(x, y); a = math.atan2(y, x)
        if abs(r - 3.55) < .34 or any((V3(x, y, 0) - p).length < .38 for p in dots): return True
        if min(math.hypot(x - hx, y - hy) for hx, hy in head) < .30: return True
        return any(math.hypot(x - .1, (y - s * .62) * 1.4) < .72 for s in (1, -1)) or (abs(x + .98) < .22 and abs(y) < .5)
    V, F = {0: [], 1: []}, {0: [], 1: []}; k = 0
    for i in range(2600):                                                                # standing stalks, in tufts of three blades
        r, a = 4.15 * math.sqrt(R.random()), R.random() * tau; x, y = r * cos(a), r * sin(a)
        if lane(x, y): continue
        h = .26 + .16 * R.random(); g = i % 2
        for j in range(2): t = R.random() * tau; dx, dy = .055 * cos(t), .055 * sin(t); lx, ly = .12 * (R.random() - .5), .12 * (R.random() - .5); n = len(V[g]); V[g] += [(x - dx, y - dy, 0), (x + dx, y + dy, 0), (x + lx, y + ly, h)]; F[g] += [(n, n + 1, n + 2)]
        k += 1
        if k > 1100: break
    for g in (0, 1):
        me = bpy.data.meshes.new("stalks"); me.from_pydata(V[g] + V[g], [], F[g] + [tuple(len(V[g]) + q for q in reversed(f)) for f in F[g]]); o = bpy.data.objects.new("stalks", me); bpy.context.scene.collection.objects.link(o); paint(o, "flat", (ST, ST2)[g])
    lamp((0, 0, 2.0), VIOLET, 7, .8)

# ---------------------------------------------------------------- the desert
def mesa(seed, W, D, H, steps=6):
    """A layered red table mountain, for the horizon. W along Y."""
    R = random.Random(seed); n = 30; ph = [R.random() * tau for _ in range(5)]
    f = lambda a, z: 1 + .10 * sin(3 * a + ph[0]) + .08 * sin(5 * a + ph[1]) + .05 * sin(9 * a + ph[2]) + .03 * sin(14 * a + ph[3])
    z, k = -.1, 1.0; cols = (ROCK3, ROCK, ROCK2, ROCK, (.38, .16, .11), ROCK2)
    for i in range(steps):
        h = H / steps * (.75 + .5 * R.random()); k2 = k * (.93 if i else .80); rows = [(k, z), (k * .985, z + h * .55), (k2 * 1.03, z + h)]
        V = [(D / 2 * q * f(tau * j / n, zz) * cos(tau * j / n), W / 2 * q * f(tau * j / n, zz) * sin(tau * j / n), zz) for q, zz in rows for j in range(n)]
        F = [(a * n + j, a * n + (j + 1) % n, (a + 1) * n + (j + 1) % n, (a + 1) * n + j) for a in range(2) for j in range(n)] + [tuple(range(2 * n, 3 * n))]
        paint(mesh(V, F), "stone", cols[i % 6], sharp=35); z += h; k = k2 * .94
    for i in range(16): a = tau * i / 16 + R.random() * .3; s = .35 + .5 * R.random(); paint(blob(s, (D / 2 * 1.10 * f(a, 0) * cos(a), W / 2 * 1.10 * f(a, 0) * sin(a), s * .2), (1, 1, .8), 1, .3, i), "stone", cols[i % 3], sharp=45)
def mesa_a(): mesa(3, 9, 5, 5.2)
def mesa_b(): mesa(8, 5.5, 4, 3.6, 5)
def arch_rock():                                                                     # a natural stone arch
    for (a, b, c) in (((0, -2.2, -.2), (0, -2.0, 1.6), (0, -1.35, 2.7)), ((0, 2.2, -.2), (0, 2.1, 1.5), (0, 1.4, 2.7))): paint(tube([a, V3(*a).lerp(V3(*b), .5), b, c], [1.05, .85, .72, .70], 10), "stone", ROCK, sharp=30)
    paint(tube([(0, -1.6, 2.5), (0, -.8, 3.05), (0, .1, 3.2), (0, .9, 3.0), (0, 1.7, 2.5)], [.62, .60, .50, .58, .62], 9), "stone", ROCK2, sharp=30); paint(blob(.8, (0, -2.1, .1), (1.2, 1.2, .7), 2, .3), "stone", ROCK3, sharp=40); paint(blob(.8, (.1, 2.2, .1), (1.2, 1.2, .7), 2, .3, 3), "stone", ROCK3, sharp=40)
def rocks():
    for i, (x, y, r) in enumerate(((0, 0, .55), (.62, .42, .34), (-.42, .60, .30), (.35, -.60, .26), (-.62, -.30, .22))): paint(blob(r, (x, y, r * .35), (1.1, 1, .8), 2, .35, i), "stone", (ROCK, ROCK2, ROCK3)[i % 3], sharp=32)
    solid((1.1, 1.1, .8), (0, .1, .4))
def scrub():                                                                         # dry bushes, pebbles, a tuft or two
    R = random.Random(6)
    for i in range(34): a, t = R.random() * tau, .3 + R.random() * .9; q = P(.10 * R.random(), a, 0); paint(tube([q, q + P(.20 * t, a, .25), q + P(.42 * t, a + .3, .40 + .15 * R.random())], [.022, .018, .006], 4), "hair", ((.30, .24, .12), (.24, .20, .11), (.34, .28, .13))[i % 3])
    for i in range(9): a = i * 2.4; paint(blob(.05 + .05 * (i % 3) * .7, P(.4 + .09 * i, a, .02), (1.2, 1, .7), 1, .3, i), "stone", (ROCK2, ROCK3, SOIL)[i % 3])
def skull():                                                                         # the last cow that asked questions
    c = (.52, .48, .38); paint(chunk((.62, .40, .30), (.02, 0, .18), (0, .22, 0), .35, .06), "bone", c); paint(chunk((.40, .26, .20), (.42, 0, .10), (0, .22, 0), .35), "bone", c)
    for s in (1, -1): paint(ball(.10, (.12, s * .17, .26), (1, .5, .9), 1), "flat", (.07, .04, .04)); pipe([(-.18, s * .14, .28), (-.22, s * .42, .38), (-.10, s * .62, .56), (.02, s * .66, .70)], [.09, .075, .05, .012], "bone", STUFF.horn, 7); paint(ball(.035, (.60, s * .06, .11), n=1), "flat", (.07, .04, .04))
    for i in range(5): b = snap(); pipe([(-.7 - i * .24, 0, .03), (-.7 - i * .24, .28, .30), (-.66 - i * .24, .42, .16)], [.035, .035, .012], "bone", c, 5); pipe([(-.7 - i * .24, 0, .03), (-.7 - i * .24, -.28, .30), (-.66 - i * .24, -.42, .16)], [.035, .035, .012], "bone", c, 5)
    pipe([(-.45, 0, .05), (-1.75, .04, .04)], [.06, .04], "bone", c, 6)
def weed():                                                                          # rolls by when it gets quiet
    R = random.Random(12)
    for i in range(26):
        u = V3(R.gauss(0, 1), R.gauss(0, 1), R.gauss(0, 1)).normalized(); w = u.orthogonal().normalized(); q = u.cross(w); r = .34 + .12 * R.random(); a0 = R.random() * tau; paint(tube([(w * cos(a0 + k * .55) + q * sin(a0 + k * .55)) * r + u * .12 for k in range(7)], [.018] * 7, 4), "hair", ((.36, .27, .13), (.28, .21, .11))[i % 2])
def crossing():                                                                      # alien crossing
    pipe([(0, 0, 0), (0, 0, 2.3)], .055, "metal", STEEL, 7); b = snap(); block((.06, .98, .98), (0, 0, 0), "metal", (.54, .36, .05), bevel=.12, wonk=.01); move(since(b), (.06, 0, 1.95), (pi / 4, 0, 0))
    K = (.06, .06, .06); paint(blob(.20, (.10, .04, 2.16), (.2, .85, 1.05), 2, 0), "flat", K); block((.03, .20, .34), (.10, 0, 1.80), "flat", K, (.15, 0, 0), .3)
    for (a, c) in (((0, 1.90), (.28, 1.98)), ((0, 1.90), (-.24, 1.72)), ((.02, 1.68), (.20, 1.45)), ((-.02, 1.68), (-.16, 1.44))): pipe([(.10, a[0], a[1]), (.10, c[0], c[1])], .035, "flat", K, 5)
    solid((.3, .3, 2), (0, 0, 1))
def crates():
    for i, (x, y, z, s) in enumerate(((0, 0, 0, .95), (.05, 1.05, 0, .90), (-.95, .45, 0, .85), (-.10, .50, .95, .80))):
        b = snap(); block((s, s, s), (0, 0, s / 2), "wood", (.27, .27, .14), bevel=.06, seed=i, stains=.3)
        for q in (1, -1):
            for t in (1, -1): block((s * 1.05, .10, .12), (0, q * s * .5, s / 2 + t * s * .42), "wood", (.20, .20, .10), bevel=.15); block((.10, s * 1.05, .12), (q * s * .5, 0, s / 2 + t * s * .42), "wood", (.20, .20, .10), bevel=.15)
        paint(text(("TOP SECRET", "LUNCH", "TOP SECRET", "PROBES")[i], (.13, .20, .13, .17)[i], .02, (s * .53, 0, s * .52)), "wood", RED if i % 2 == 0 else CREAM); move(since(b), (x, y, z), (0, 0, (.05, -.12, .2, .35)[i]))
    solid((1.0, 2.1, 1.0), (0, .5, .5)); solid((.9, .9, 1.7), (-.5, .45, .85))
def picnic():
    block((1.9, .86, .09), (0, 0, .80), "wood", (.32, .21, .12))
    for s in (1, -1): block((1.9, .34, .08), (0, s * .82, .46), "wood", (.30, .19, .11)); block((.10, 1.7, .08), (s * .65, 0, .42), "wood", WOOD); pipe([(s * .65, .60, 0), (s * .65, .25, .80)], .05, "wood", WOOD, 5); pipe([(s * .65, -.60, 0), (s * .65, -.25, .80)], .05, "wood", WOOD, 5)
    pipe([(0, 0, .8), (0, 0, 2.15)], .035, "metal", STEEL, 6)
    for i in range(8): a, b2 = i * tau / 8, (i + 1) * tau / 8; paint(mesh([P(1.25, a, 1.85), P(1.25, b2, 1.85), (0, 0, 2.32), P(1.25, a, 1.79), P(1.25, b2, 1.79), (0, 0, 2.26)], [(0, 1, 2), (5, 4, 3), (0, 3, 4, 1)]), "cloth", TEAL if i % 2 else CREAM)
    for x, y in ((.5, .2), (-.45, -.15)): paint(lathe([(0, 0), (.16, .01), (.19, .04), (0, .03)], 12), "bone", CREAM).location = (x, y, .85); paint(blob(.09, (x, y, .92), (1.2, 1, .6), 1), "skin", (.36, .12, .08))
    solid((1.9, 1.9, .8), (0, 0, .4))
def telephone():
    pipe([(0, 0, 0), (0, 0, 5.4)], [.14, .10], "wood", WOOD, 8)
    for z, w in ((5.0, 2.0), (4.5, 1.6)):
        block((.14, w, .14), (.06, 0, z), "wood", (.30, .19, .11))
        for y in (-w * .42, -w * .15, w * .15, w * .42): paint(lathe([(.05, 0), (.06, .08), (.03, .16), (0, .17)], 8), "gel", TEAL).location = (.06, y, z + .07)
    solid((.35, .35, 3), (0, 0, 1.5))
def wire():                                                                          # hangs between two telephone poles that stand 12.5 apart, along Y. The ends lie on the insulators: place it at scale 1, the poles turned by 90
    for x, z in ((-.84, 5.21), (.84, 5.21), (.67, 4.71), (-.24, 4.71)): pipe([(x, -6.25 + 12.5 * i / 14, z - 4 * (i / 14) * (1 - i / 14) * .7) for i in range(15)], .02, "flat", (.05, .05, .06), 4)
def pad():                                                                           # helicopter pad
    paint(lathe([(0, .02), (2.1, .02), (2.2, 0)], 32), "flat", (.115, .10, .105)); paint(ring(1.85, .09, (0, 0, .0), n=36, m=4), "metal", YEL).scale = (1, 1, .35)
    for y in (-.52, .52): block((1.7, .26, .05), (0, y, .015), "metal", CREAM, bevel=.05, wonk=0, stains=.6)
    block((.26, 1.0, .05), (0, 0, .015), "metal", CREAM, bevel=.05, wonk=0, stains=.6); bulbs([P(2.15, i * tau / 8 + .39, .05) for i in range(8)], CYAN, .09)
def cracks():
    R = random.Random(21)
    for k in range(5):
        p, a = V3(R.uniform(-.4, .4), R.uniform(-.4, .4), 0), k * tau / 5 + R.random(); pts = [p]
        for i in range(6): a += R.uniform(-.6, .6); p = p + P(.34, a); pts.append(p)
        w = [.040, .044, .036, .028, .020, .012, .0]; L2 = [(q + P(ww, a + pi / 2)) for q, ww in zip(pts, w)]; R2 = [(q - P(ww, a + pi / 2)) for q, ww in zip(pts, w)]; paint(prism([(q.x, q.y) for q in L2] + [(q.x, q.y) for q in reversed(R2)][1:], 0, .018), "flat", (.24, .12, .085))
    for i in range(6): a = i * 1.9; paint(blob(.06 + .03 * (i % 3), P(.5 + .25 * i, a, .01), (1.2, 1, .6), 1, .3, i), "stone", (ROCK2, ROCK3)[i % 2])
def tracks():                                                                        # tyre marks in the sand, 5 long along X
    for y in (-.62, .62):
        for i in range(17): paint(prism([(-.12, -.17), (.05, -.17), (.12, 0), (.05, .17), (-.12, .17), (-.03, 0)], 0, .016), "flat", (.27, .135, .09)).location = (-2.4 + i * .30, y + .10 * sin(i * .35), 0)
def dune():                                                                          # wind ripples: a few pale crescents of sand
    for k, (x, y, L, a) in enumerate(((-.95, .1, 1.0, .1), (-.42, -.25, 1.35, .0), (.12, .15, 1.6, -.05), (.66, -.1, 1.25, .08), (1.12, .3, .8, .0))):
        V, n = [], 12
        for i in range(n + 1): u = i / n * 2 - 1; w = max(0, 1 - u * u) ** .7; c = V3(x + .30 * u * u + .05 * sin(u * 4 + k), y + u * L, 0); V += [(c.x - .15 * w - .01, c.y, .002), (c.x + .02, c.y, .012 + .085 * w), (c.x + .19 * w + .01, c.y, .002)]
        paint(mesh(V, [q for i in range(n) for q in ((i * 3, i * 3 + 1, i * 3 + 4, i * 3 + 3), (i * 3 + 1, i * 3 + 2, i * 3 + 5, i * 3 + 4))]), "flat", (GROUND[0] * 1.12, GROUND[1] * 1.14, GROUND[2] * 1.16), sharp=85)
def slab_base(seed, joints=True):                                                    # old concrete, 5 x 5: put them side by side for a road or an apron
    R = random.Random(seed); H = (.285, .265, .245); N = 5
    for i in range(2):
        for j in range(2):
            c = V3(-1.25 + 2.5 * i, -1.25 + 2.5 * j, 0); k = 1.225; q = [(c.x - k, c.y - k), (c.x + k, c.y - k), (c.x + k, c.y + k), (c.x - k, c.y + k)]
            if R.random() < .5: b = R.randrange(4); q[b] = (q[b][0] * .93 + c.x * .07, q[b][1] * .93 + c.y * .07)
            paint(prism(q, 0, .045 + .008 * R.random()), "stone", tuple(v * (.93 + .14 * R.random()) for v in H), stains=.55, sharp=50)
    for a, b in (((-2.45, 0), (2.45, 0)), ((0, -2.45), (0, 2.45))): t = V3(*a, 0), V3(*b, 0); d = (t[1] - t[0]).normalized(); m = V3(-d.y, d.x, 0) * .06; paint(prism([(v.x, v.y) for v in (t[0] - m, t[1] - m, t[1] + m, t[0] + m)], 0, .03), "flat", (.16, .10, .08))
    for k in range(2):                                                               # a crack that wanders over it
        q, a = V3(R.uniform(-1.6, 1.6), R.uniform(-1.6, 1.6), 0), R.random() * tau
        for i in range(5): a += R.uniform(-.7, .7); e = q + P(.32, a); m = P(.022 * (1 - i / 6), a + pi / 2); paint(prism([(v.x, v.y) for v in (q - m, e - m * .8, e + m * .8, q + m)], .04, .060), "flat", (.15, .115, .10)); q = e
    for k in range(5):                                                               # weeds in the joints
        y = R.uniform(-2.2, 2.2); at = V3(y, R.uniform(-.05, .05), .03) if k % 2 else V3(R.uniform(-.05, .05), y, .03)
        for i in range(5): paint(spike(at, (cos(i * 1.3) * .6, sin(i * 1.3) * .6, 1), .16 + .05 * (i % 3), .022, n=3, rings=2), "hair", (.20, .19, .07))
    for k in range(4):                                                               # sand blown over the rim
        a = k * pi / 2 + .0; o = paint(flatpatch(.75, .3, seed * 7 + k, .062, 18, .55, 1.25), "flat", GROUND); o.location = P(2.42, a) + P(R.uniform(-1.3, 1.3), a + pi / 2); o.rotation_euler = (0, 0, a)
def slab(): slab_base(1)
def slab_b(): slab_base(9)
def slab_line():                                                                     # with a worn yellow line along X
    slab_base(4)
    for x in (-1.75, -.55, .65, 1.85): paint(prism([(x - .42, -.62), (x + .40, -.60), (x + .42, -.46), (x - .40, -.45)], .04, .066), "flat", (.50, .37, .10))
    for x in (-1.75, -.55, .65, 1.85): paint(prism([(x - .42, .46), (x + .40, .45), (x + .42, .61), (x - .40, .62)], .04, .066), "flat", (.50, .37, .10))

# ---------------------------------------------------------------- things that move
def truck():                                                                         # does not brake. Front is +X, 8.6 long
    for x in (-3.6, -2.75, -1.2 + .5, 1.75, 3.0):
        for s in (1, -1): wheel((x, s * 1.02, .50), .50, .36, CHROME)
    block((8.0, 1.5, .28), (-.3, 0, .78), "metal", IRON, bevel=.1)
    block((5.6, 2.35, 2.35), (-1.6, 0, 2.15), "metal", CREAM, bevel=.05, wonk=.005, stains=.3); block((5.62, 2.40, .28), (-1.6, 0, 1.12), "metal", RED, bevel=.1, wonk=0); block((5.62, 2.40, .14), (-1.6, 0, 3.20), "metal", TEAL, bevel=.1, wonk=0)
    for s in (1, -1): b = snap(); lit(text("MOON PIES", .82, .05, (0, 0, 0)), PINK); paint(text("NOW WITH 10% LESS MOON", .30, .04, (0, 0, -.68)), "metal", TEAL); move(since(b), (-1.6, s * 1.20, 2.35), (0, 0, s * pi / 2))
    b = snap(); paint(text("MOON PIES", 1.15, .03, (0, 0, 0), (0, 0, pi)), "metal", RED); move(since(b), (-1.6, 0, 3.35), (0, 0, 0))
    block((1.9, 2.15, 1.75), (2.35, 0, 1.75), "metal", RED, bevel=.14); block((1.35, 2.05, .75), (2.05, 0, 2.95), "metal", RED, bevel=.22); block((1.45, 1.75, .95), (3.45, 0, 1.40), "metal", RED, bevel=.18)
    lit(chunk((.06, 1.65, .58), (2.76, 0, 2.86), (0, -.30, 0), .12, 0), (.45, .65, .75))
    for i in range(6): block((.08, .12, .78), (4.20, -.50 + i * .20, 1.36), "silver", CHROME, bevel=.2)
    block((.22, 2.35, .42), (4.22, 0, .66), "silver", CHROME, bevel=.25)
    for s in (1, -1): lit(ball(.21, (4.16, s * .74, 1.32), (.5, 1, 1), 2), (1, .93, .70)); paint(ring(.23, .05, (4.18, s * .74, 1.32), (0, pi / 2, 0), 16, 6), "silver", CHROME); pipe([(1.35, s * .98, 1.2), (1.35, s * .98, 3.95), (1.22, s * .98, 4.12)], .10, "silver", CHROME, 8)
    for i in range(5): lit(ball(.075, (2.45, -.8 + i * .4, 3.36), n=1), WARM)
    for s in (1, -1): paint(spike((4.0, s * .45, 1.86), (.3, s * .9, .35), .75, .10, (0, 0, .55), 7), "bone", STUFF.horn)
    for i, y in enumerate((-.35, .45)): b = snap(); paint(blob(.17, (0, 0, 0), (1.2, 1, .7), 1), "skin", SKIN.green); move(since(b), (4.35, y, .88))
def cockpit(R, z, s):
    """An open-top cockpit with the driver in it."""
    paint(lathe([(R, z), (R * 1.0, z + R * .34), (R * .90, z + R * .62), (R * .84, z + R * .60), (R * .93, z + R * .32), (R * .93, z + .03), (0, z + .04)], 22), "gel", (.12, .40, .36))
    paint(ring(R * .87, R * .045, (0, 0, z + R * .61), n=24, m=6), "silver", CHROME); alien((-.02, 0, z), s)
    paint(ring(R * .26, R * .045, (R * .55, 0, z + R * .42), (0, -.5, 0), 14, 5), "leather", (.10, .09, .10))
def visitor(): ufo_body(); paint(ring(1.0, .09, (0, 0, .60), n=26, m=6), "silver", CHROME); cockpit(1.0, .56, 1.55)
def shoulder():                                                                      # sand blown over the edge of the highway, one tile long (along Y); the road is at -X... +X
    R = random.Random(5); n = 14; V = []
    for i in range(n + 1): y = -2.52 + 5.04 * i / n; w = .16 * sin(i * 1.3) + .10 * sin(i * 2.9); w = 0 if i in (0, n) else w; V += [(-.55, y, .125), (-.05 + w * .3, y, .13), (.32 + w, y, .035), (.52 + w * 1.2, y, .004)]
    paint(mesh(V, [(i * 4 + k, i * 4 + k + 1, i * 4 + k + 5, i * 4 + k + 4) for i in range(n) for k in range(3)]), "flat", GROUND, sharp=60)
    for i in range(8): paint(blob(.06 + .05 * (i % 3), (.1 + .2 * R.random(), -2.3 + i * .62, .05), (1.2, 1, .7), 1, .3, i), "stone", (ROCK2, ROCK3, ROCK)[i % 3])
def warn():                                                                          # flashing light at the roadside
    pipe([(0, 0, 0), (0, 0, 1.75)], .07, "metal", STEEL, 7); block((.16, .95, .46), (0, 0, 1.95), "metal", HAZ, bevel=.2); hazard(.9, (.02, 0, 1.52), .16, .06, 6); paint(lathe([(.22, 0), (.20, .12), (0, .13)], 10), "stone", CONC); solid((.3, .3, 2), (0, 0, 1))
def warn_lamp(): lit(ball(.16, (.09, 0, 0), (.6, 1, 1), 2), HOT)
def sky():                                                                           # stars, a ringed planet and the milky way; far behind the hills
    n, R = 40, 120.0; rows = [(R * cos(e), R * sin(e) - 6) for e in [math.radians(d) for d in (0, 6, 13, 21, 30, 42, 56)]]
    V = [(r * cos(tau * j / n), r * sin(tau * j / n), z) for r, z in rows for j in range(n + 1)]; m = n + 1
    me = bpy.data.meshes.new("sky"); me.from_pydata(V, [], [(i * m + j, (i + 1) * m + j, (i + 1) * m + j + 1, i * m + j + 1) for i in range(len(rows) - 1) for j in range(n)]); o = bpy.data.objects.new("sky", me); bpy.context.scene.collection.objects.link(o); paint(o, "flat", (.1, .1, .2))

# ---------------------------------------------------------------- THE CRASH (docs/plans/area52.svg). Real size: these are placed with scale 1
SCAR = [(18.2, .6), (15, 2.6), (12.2, 4.7), (9.6, 6.4), (7.2, 7.9)]                    # columns and rows of the sketch; pack.lua uses the same points
ROAD = [(18, 11.2), (14.6, 11.5), (12.2, 11.2)]
def smooth(q, n=10):
    """The same curve as layout.curve."""
    at = lambda i: q[max(0, min(len(q) - 1, i))]; out = []
    for i in range(len(q) - 1):
        a, b, c, d = at(i - 1), at(i), at(i + 1), at(i + 2)
        for k in range(n): t = k / n; out.append(tuple(.5 * (2 * b[j] + (c[j] - a[j]) * t + (2 * a[j] - 5 * b[j] + 4 * c[j] - d[j]) * t * t + (3 * b[j] - a[j] - 3 * c[j] + d[j]) * t ** 3) for j in (0, 1)))
    return out + [q[-1]]
def ground_line(q, c0, r0): return [V3((r - r0) * 5, (c - c0) * 5, 0) for c, r in q]  # plan -> piece that is put down at (c0, r0) with yaw 180
def walk_line(L, step, start=0):
    """Points every `step` metres along a line, with the direction."""
    out, left = [], start
    for a, b in zip(L, L[1:]):
        d = (b - a).length
        while left <= d: out.append((a + (b - a) * (left / d), (b - a).normalized())); left += step
        left -= d
    return out
def ribbon(q, w, z=.03):
    """A flat strip through the points, w[i] wide."""
    V, n = [], len(q)
    for i, p in enumerate(q): d = (q[min(n - 1, i + 1)] - q[max(0, i - 1)]).normalized(); m = V3(-d.y, d.x, 0) * w[i] / 2; V += [p + m + V3(0, 0, z), p - m + V3(0, 0, z)]
    return mesh(V, [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(n - 1)])
def up_side(o):
    if sum(p.normal.z for p in o.data.polygons) < 0: o.data.flip_normals()
    return o
def scar_glow():                                                                     # what still burns at the bottom of the scar. Middle at (12.2, 4.7)
    R = random.Random(12); L = walk_line(ground_line(smooth(SCAR), 12.2, 4.7), 1.15, 1.0); q = []
    for i, (p, d) in enumerate(L): q.append(p + V3(-d.y, d.x, 0) * (.62 if i % 2 else -.5) * (.4 + R.random()))
    g = (.06, .80, .16)
    w = [.16 + .30 * R.random() for _ in q]; lit(up_side(ribbon(q, w)), g); paint(up_side(ribbon(q, [v + .42 for v in w], .018)), "flat", (.10, .62, .17)); paint(up_side(ribbon(q, [v + 1.0 for v in w], .008)), "flat", (.13, .30, .28))
    for i in range(2, len(q) - 2, 2):                                                # side cracks
        s = 1 if i % 4 else -1; d = L[i][1]; a = q[i].copy(); b = [a]; m = V3(-d.y, d.x, 0) * s
        for k in range(3): a = a + (m * (.62 + .3 * R.random()) + d * R.uniform(-.55, .75)); b.append(a)
        lit(up_side(ribbon(b, [.15, .11, .07, .02], .034)), g)
    for i, (p, d) in enumerate(walk_line(ground_line(smooth(SCAR), 12.2, 4.7), 8.6, 5)): lamp((p.x, p.y, 1.5), VIOLET if i % 2 else (.30, 1, .42), 10, 1.5)
def crystal_cluster(seed, H, n, lean):
    R = random.Random(seed)
    def shard(at, d, L, r, glow=False):
        o = lathe([(r * .72, -.3), (r, L * .62), (0, L)], 6); d = V3(*d).normalized(); o.matrix_world = Matrix.Translation(at) @ UP.rotation_difference(d).to_matrix().to_4x4() @ Matrix.Rotation(R.random() * tau, 4, "Z")
        return lit(o, (.66, .34, 1)) if glow else paint(o, "gel", tuple(v * (.75 + .5 * R.random()) for v in (.30, .13, .47)), sharp=20)
    shard(V3(0, 0, 0), (lean, .10, 1), H, H * .135)
    for i in range(n):
        a = i * tau / n + R.uniform(-.3, .3); k = .45 + .35 * R.random(); r = .10 * H + .25
        shard(P(r, a), (cos(a) * .55 + lean, sin(a) * .55, 1), H * k, H * .095)
    for i in range(n): a = i * tau / n + .5; shard(P(.14 * H + .45, a), (cos(a) * 1.0, sin(a) * 1.0, 1), H * (.18 + .12 * R.random()), H * .05, i % 2 == 0)
    for i in range(n + 3): a = i * tau / (n + 3); paint(blob(.34 + .2 * R.random(), P(.20 * H + .45, a, .02), (1.2, 1, .6), 1, .3, i + seed), "stone", (.13, .075, .09), sharp=60)
    solid((H * .36 + .5, H * .36 + .5, 2), (0, 0, 1)); lamp((1.3, 0, 1.3), VIOLET, 6.5, 1.3)
def crystal_a(): crystal_cluster(3, 4.6, 6, .22)
def crystal_b(): crystal_cluster(8, 3.4, 5, -.18)
def crystal_c(): crystal_cluster(21, 2.6, 6, .05)
def saucer():                                                                        # 15 across. Nose (+X) down in the crater
    n, k = 56, 2.62; hull = (.36, .40, .45); b = snap()
    paint(lathe([(r * k, z * k) for r, z in ((0, .62), (.95, .60), (1.25, .50), (1.85, .345), (2.45, .16), (2.78, .02), (2.82, -.07), (2.45, -.24), (1.35, -.52), (.8, -.60), (0, -.62))], n), "silver", hull, stains=.7)
    for r, z, w in ((1.30, .49, .20), (1.86, .345, .05), (2.80, -.03, .19)): paint(ring(r * k, w, (0, 0, z * k), n=n, m=7), "metal", IRON if w > .1 else (.17, .19, .22))
    top = lambda r: .50 - (r - 1.25) * .283                                           # height of the upper side there
    for i in range(20): a = (i + .5) * tau / 20; c = snap(); block((2.75, .09, .05), (1.90 * k, 0, top(1.90) * k + .02), "metal", IRON, (0, .28, 0), .1, 0); move(since(c), rot=(0, 0, a))
    for i in range(18):                                                              # three colours that chase each other round
        a = i * tau / 18; q = ((.03, .42, .62), (.13, .52, .05), (.34, .10, .72))[i % 3]; paint(ball(.38, P(2.52 * k, a, .185 * k), (1, 1, .62), 2), "gel", q); lit(ball(.20, P(2.52 * k, a, .185 * k + .13), (1, 1, .62), 1), (CYAN, GOO, VIOLET)[i % 3]); paint(ring(.40, .085, P(2.52 * k, a, .165 * k), n=14, m=6), "metal", IRON)
    for i in range(10):                                                              # hatches and vents between the ribs
        a = (i * 2 + 1) * tau / 20 + .16; c = snap(); block((.95, .75, .07), (1.62 * k, 0, top(1.62) * k + .03), "metal", (.27, .30, .345), (0, .28, 0), .2, 0)
        for j in range(3): block((.08, .52, .05), (1.62 * k - .25 + j * .25, 0, top(1.62) * k + .10 - (j - 1) * .07), "metal", IRON, (0, .28, 0), .1, 0)
        move(since(c), rot=(0, 0, a))
    lid = lathe([(1.0 * k, .55 * k), (.98 * k, .80 * k), (.86 * k, 1.02 * k), (.81 * k, 1.00 * k), (.92 * k, .78 * k), (.94 * k, .56 * k), (0, .58 * k)], 34)   # broken glass round the cockpit
    for i, v in enumerate(lid.data.vertices):
        if v.co.z > .95 * k: v.co.z += .42 * sin(i * 2.7) - .2
    paint(lid, "gel", (.12, .40, .36)); paint(ring(.99 * k, .12, (0, 0, .57 * k), n=40, m=6), "silver", CHROME)
    block((.8, 2.6, .55), (1.35, 0, .58 * k + .25), "metal", (.20, .22, .26), (0, .3, 0), .2); lit(chunk((.06, 1.9, .30), (1.02, 0, .58 * k + .46), (0, -.5, 0), .1, 0), (.12, .55, .40))
    alien((-.15, .55, .58 * k), 2.5, (0, -.10, .25)); alien((-.2, -.95, .58 * k), 2.3, (.5, .25, -.4), (.33, .37, .27))     # pilot, and the one who said "turn left"
    c = snap(); hole = [P(.95 + .38 * sin(i * 2.4) + .15 * sin(i * 5.1), i * tau / 13) for i in range(13)]                      # torn open; something in there still sparks
    paint(prism([(p.x, p.y) for p in hole], 0, .05), "flat", (.04, .035, .045)); lit(ball(.20, (.2, -.2, .05), (1, 1, .4), 1), (1, .45, .10))
    for i in range(7): a = i * .9; p = P(1.0 + .2 * sin(i * 2), a, .03); o = paint(prism([(-.32, 0), (.34, -.05), (.10, .62)], 0, .05), "silver", (.42, .46, .50)); o.location = p; o.rotation_euler = (.75, 0, a - pi / 2)
    for i in range(5): p = P(.3 * i * .4, i * 1.3, .04); pipe([p, p + V3(.10, -.1, .55), p + V3(.6, .28 - .18 * i, .75 - .12 * i)], .05, "leather", (RED, YEL, TEAL, CREAM, RED)[i], 6)
    move(since(c), (1.72 * k * cos(2.0), 1.72 * k * sin(2.0), top(1.72) * k + .03), (0, .28, 2.0))
    c = snap(); block((1.05, 4.3, .06), (0, 0, 0), "metal", (.66, .46, .07), bevel=.15, stains=.5); paint(text("STUDENT DRIVER", .50, .03, (.02, 0, .045), (0, 0, pi / 2)), "metal", (.05, .05, .055))
    move(since(c), (2.12 * k * cos(1.01), 2.12 * k * sin(1.01), top(2.12) * k + .06), (0, 0, 0)); o = since(c)
    bpy.context.view_layer.update(); at = V3(2.12 * k * cos(1.01), 2.12 * k * sin(1.01), top(2.12) * k + .10); M = Matrix.Translation(at) @ Matrix.Rotation(1.01, 4, "Z") @ Matrix.Rotation(.28, 4, "Y") @ Matrix.Translation(-V3(2.12 * k * cos(1.01), 2.12 * k * sin(1.01), top(2.12) * k + .06))
    for q in o: q.matrix_world = M @ q.matrix_world
    move(since(b), (0, 0, 1.25), (.05, .13, 0))
    R = random.Random(6)
    for i in range(24):                                                              # the bow wave: earth it pushed up in front, less towards the back
        a = -1.75 + i * 3.5 / 23; big = cos(a * .75); r = 7.45 + .5 * R.random(); paint(blob(.62 + .85 * big * (.7 + .4 * R.random()), P(r, a, .0), (1, 1.25, .72), 2, .24, i), "stone", ((.17, .095, .085), (.21, .115, .095), (.14, .08, .08))[i % 3])
    for i in range(16): a = -2.0 + i * 4.0 / 15; paint(blob(.24 + .28 * R.random(), P(8.7 + .7 * R.random(), a, .02), (1, 1.2, .7), 1, .3, i + 40), "stone", (.24, .13, .10), sharp=60)
    for i in range(4): solid((15.2, 6.3, 3), (0, 0, 1.5), i * 45)
    lamp((8.4, -3, 2.2), CYAN, 9, 1.3); lamp((1.5, 8.6, 2.2), VIOLET, 9, 1.2); lamp((5.5, -7.5, 2.2), (.35, 1, .45), 8, 1.0)
def half_hangar(front):
    """One half of the hangar the saucer went through. front: doors at +X, torn at -X; else: torn at +X. The roof says 52, one digit for each half."""
    R, L, n, H = 3.9, 11.0, 28, 1.08; f = L / 2; s = -1 if front else 1; Q = random.Random(4 if front else 9)
    arc = lambda r, x: [V3(x, r * cos(pi * k / n), max(0, r * sin(pi * k / n) * H)) for k in range(n + 1)]
    tear = [s * (f - (.15 + 1.1 * Q.random() if k % 3 else 1.1 + 1.3 * Q.random())) for k in range(n + 1)]; m = 42; q = n + 1
    def shell(r, inner):
        V = []
        for i in range(m + 1):
            for k, p in enumerate(arc(r + (.085 if i % 2 and not inner else 0), 0)): V.append(V3(-s * f + (tear[k] + s * f) * i / m, p.y * (1 + .02 * sin(k + i * .5) * i / m), p.z))
        o = mesh(V, [(i * q + k, i * q + k + 1, (i + 1) * q + k + 1, (i + 1) * q + k) for i in range(m) for k in range(n)])
        z = sum(p.normal.z for p in o.data.polygons)
        if (z < 0) != inner: o.data.flip_normals()
        return o
    paint(shell(R, False), "metal", (.27, .31, .27), stains=.7); paint(shell(R - .10, True), "metal", (.10, .115, .10), stains=.5)
    for x in (-s * f, -s * f * .45, s * f * .12): pipe(arc(R + .12, x), .13, "metal", OLIVE, 6)
    for j, (x, a, b) in enumerate(((s * (f - 1.9), 0, n), (s * (f - .5), 0, 11), (s * (f - .3), 19, n), (s * (f + .5), 0, 6))):       # ribs that stick out of the tear, bent
        pts = arc(R - .02, x)[a:b + 1]
        if j: pts = [p + V3(s * .35 * sin(i * .8) * (i if a == 0 else len(pts) - i) / len(pts), 0, 0) for i, p in enumerate(pts)]
        pipe(pts, .10, "metal", (.20, .19, .15), 6)
    block((L - .9, 2 * R + .5, .16), (-s * .45, 0, .06), "stone", (.30, .285, .265), bevel=.1, stains=.6)
    x = -s * f; wall = arc(R, x); w = [p + V3(s * .14, 0, 0) for p in wall]; paint(mesh(wall + w, [tuple(range(q)), tuple(range(2 * q - 1, q - 1, -1))] + [(i, (i + 1) % q, (i + 1) % q + q, i + q) for i in range(q)]), "metal", OLIVE if front else OLIVE2, stains=.6)
    t = text("2" if front else "5", 3.6, .02, (0, 0, 0), (0, 0, pi / 2)); bpy.context.view_layer.update()
    for v in t.data.vertices: p = t.matrix_world @ v.co; a = p.y / R; v.co = (p.x - s * 1.3, (R + .13 + p.z) * sin(a), (R + .13 + p.z) * cos(a) * H)
    t.matrix_world = Matrix(); paint(t, "metal", (.52, .47, .36))
    if front:
        for y, rx in ((-1.28, 0), (1.32, .07)):                                       # two big doors, one off its rail
            b = snap(); block((.16, 2.45, 3.0), (0, 0, 1.55), "metal", (.24, .26, .22), bevel=.06, stains=.5)
            for z in (.45, 1.55, 2.65): block((.20, 2.5, .14), (.04, 0, z), "metal", OLIVE2, bevel=.1)
            hazard(2.3, (.12, 0, .22), .22, .06, 8); move(since(b), (f + .16, y, .02), (rx, 0, 0))
        paint(text("52", 1.5, .05, (f + .29, -1.28, 2.1)), "metal", CREAM); pipe([(f + .2, -3.0, 3.18), (f + .2, 3.0, 3.18)], .09, "metal", IRON, 6)
        block((.12, 4.1, .56), (f + .20, 0, 3.62), "metal", (.06, .06, .07), bevel=.2); lit(text("NOT A HANGAR", .42, .05, (f + .28, 0, 3.62)), WARM)
        b = snap(); paint(text("ANYMORE", .62, .04), "metal", (.58, .09, .06)); move(since(b), (f + .32, 1.25, 1.95), (.16, 0, 0)); lamp((f + 2.0, 0, 2.6), WARM, 7, 1.0)
    else:
        b = snap(); block((.12, 4.4, 1.5), (0, 0, 0), "metal", (.50, .46, .36), bevel=.1, stains=.4); paint(text("DAYS WITHOUT ALIENS", .33, .04, (.08, 0, .44)), "metal", (.06, .06, .07)); block((.06, .9, .84), (.05, 0, -.20), "metal", (.05, .05, .055), bevel=.1); lit(text("0", .80, .04, (.10, 0, -.20)), HOT)
        move(since(b), (f - 1.9, 0, 2.75), (.09, .10, 0))
        for y in (-1.9, 1.7): pipe([(f - 1.9, y, 3.5), (f - 1.9, y, 3.95)], .03, "metal", IRON, 5)
    for x in (.9, 3.6): pipe([(s * (f - x), 0, R * H), (s * (f - x), 0, R * H - .5)], .03, "metal", IRON, 5); lit(ball(.17, (s * (f - x), 0, R * H - .62), n=1), WARM)
    lamp((s * (f - .8), 0, 2.4), WARM, 7.5, 1.3); solid((L - 2.3, 2 * R, 3), (-s * 1.15, 0, 1.5))
def hangar_front(): half_hangar(True)
def hangar_back(): half_hangar(False)
def sandbags():                                                                      # 2.1 long, along Y. The box is low: bullets go over it, feet do not
    R = random.Random(2)
    for row, (n, z) in enumerate(((3, .15), (3, .40), (3, .65), (2, .88))):
        for i in range(n):
            y = -1.05 + (i + .5) * 2.1 / n + (.18 if row == 1 else 0) - (.09 if row == 3 else 0)
            if y > 1.0: y -= .1
            paint(blob(.40, (R.uniform(-.05, .05), y, z), (.66 - row * .03, .98, .40), 2, .10, row * 5 + i), "cloth", tuple(v * R.uniform(.86, 1.12) for v in (.43, .35, .225)), stains=.4)
    solid((.55, 2.1, .5), (0, 0, .25))
def tent_shape(W, D, h, top, col):
    """A ridge tent along Y; the walls bulge and the ridge hangs through a little."""
    n = 8; V = []
    for i in range(n + 1):
        y = -W / 2 + W * i / n; k = sin(pi * i / n); s = [(-D / 2 - .06 * k, 0), (-D / 2 - .10 * k, h), (0, top - .16 * k), (D / 2 + .10 * k, h), (D / 2 + .06 * k, 0)]; V += [V3(x, y, z) for x, z in s]
    paint(mesh(V, [(i * 5 + j, i * 5 + j + 1, i * 5 + j + 6, i * 5 + j + 5) for i in range(n) for j in range(4)] + [(0, 1, 2, 3, 4)[::-1], tuple(n * 5 + j for j in range(5))]), "cloth", col, stains=.5, sharp=35)
    for s in (1, -1): pipe([(s * (D / 2 + .12), -W / 2 - .05, h - .02), (s * (D / 2 + .14), 0, h - .05), (s * (D / 2 + .12), W / 2 + .05, h - .02)], .05, "cloth", tuple(v * .7 for v in col), 5)
    for s in (1, -1):
        for y in (-W / 2, -W / 6, W / 6, W / 2): pipe([(s * D / 2, y, h - .02), (s * (D / 2 + 1.0), y * 1.06, .02)], .018, "leather", (.40, .34, .24), 4); block((.07, .07, .22), (s * (D / 2 + 1.0), y * 1.06, .08), "wood", WOOD, bevel=.1)
    pipe([(0, -W / 2 - .1, top), (0, -W / 2 - .1, 0)], .05, "wood", WOOD, 6); pipe([(0, W / 2 + .1, top), (0, W / 2 + .1, 0)], .05, "wood", WOOD, 6)
CANVAS = (.235, .255, .135)
def tent():                                                                          # the generals: open side towards the saucer (+X)
    W, D, h, top = 5.8, 3.3, 1.65, 2.85; tent_shape(W, D, h, top, CANVAS)
    block((.06, 3.6, 1.35), (D / 2 + .13, 0, .72), "flat", (.035, .035, .03), bevel=.05); a = V3(D / 2 + .12, 0, h - .04)
    fl = mesh([a + V3(0, -1.9, 0), a + V3(0, 1.9, 0), a + V3(1.55, 1.9, .22), a + V3(1.55, -1.9, .22)] + [a + V3(0, -1.9, .05), a + V3(0, 1.9, .05), a + V3(1.55, 1.9, .27), a + V3(1.55, -1.9, .27)], [(0, 1, 2, 3), (7, 6, 5, 4), (3, 2, 6, 7), (0, 3, 7, 4), (2, 1, 5, 6)]); paint(fl, "cloth", tuple(v * .85 for v in CANVAS))
    for y in (-1.85, 1.85): pipe([(D / 2 + 1.62, y, 0), (D / 2 + 1.62, y, h + .22)], .045, "wood", WOOD, 6)
    block((.7, 1.5, .08), (D / 2 + .75, -.6, .78), "wood", (.30, .22, .13), bevel=.15)
    for y in (-1.2, 0): pipe([(D / 2 + .75, y, .76), (D / 2 + .75, y, 0)], .05, "wood", WOOD, 5)
    block((.28, .42, .30), (D / 2 + .70, -.85, .97), "metal", OLIVE, bevel=.15); lit(ball(.05, (D / 2 + .86, -.95, 1.02), n=1), HOT); lit(ball(.12, (D / 2 + .75, -.25, .95), n=1), WARM)
    paint(text("52", 1.25, .03, (D / 4 + .16, 0, (h + top) / 2 + .09), (0, math.atan2(top - h, D / 2), pi / 2)), "cloth", (.52, .48, .37)); solid((D, W, 2.4), (0, 0, 1.2)); lamp((D / 2 + 1.1, 0, 1.3), WARM, 5.5, 1.0)
def tent_b():                                                                        # the kitchen. It is one, too
    W, D, h, top = 4.8, 3.1, 1.6, 2.7; col = (.31, .285, .175); tent_shape(W, D, h, top, col)
    block((.06, 1.2, 1.45), (D / 2 + .11, .7, .73), "flat", (.045, .04, .03), bevel=.05); block((.08, 1.7, .62), (D / 2 + .16, -1.1, 1.05), "wood", (.50, .45, .34), bevel=.12); paint(text("MESS", .52, .03, (D / 2 + .22, -1.1, 1.05)), "metal", (.50, .09, .06))
    pipe([(-.5, 1.3, 2.2), (-.5, 1.3, 3.2)], .14, "metal", IRON, 8); paint(lathe([(.24, 0), (.02, .16), (0, .16)], 10), "metal", IRON).location = (-.5, 1.3, 3.26); lit(ball(.12, (D / 2 + .25, 1.45, 1.45), n=1), WARM)
    solid((D, W, 2.4), (0, 0, 1.2)); lamp((D / 2 + .9, .6, 1.3), WARM, 4.5, .8)
def floodlight():                                                                    # the stand of the army searchlight; the head sits at height 2.9
    for s in (1, -1): wheel((-.25, s * .72, .36), .36, .24, OLIVE)
    block((1.7, 1.15, .22), (0, 0, .50), "metal", OLIVE2, bevel=.2); block((1.0, .95, .75), (-.30, 0, .98), "metal", OLIVE, bevel=.14, stains=.5); hazard(1.0, (.86, 0, .50), .16, .05, 6); pipe([(.8, 0, .46), (1.5, 0, .30)], .06, "metal", IRON, 6); pipe([(1.5, 0, .32), (1.5, 0, 0)], .05, "metal", IRON, 6)
    for i in range(4): block((.05, .60, .07), (.21, 0, .80 + i * .12), "metal", IRON, bevel=.1, wonk=0)
    pipe([(-.2, 0, 1.3), (-.2, 0, 2.0), (0, 0, 2.2)], [.14, .11, .10], "metal", IRON, 8); lit(ball(.07, (.2, .32, 1.28), n=1), GOO); solid((1.6, 1.3, 2), (0, 0, 1))
def road_dashes():                                                                   # middle line of the road that ends in the air. Middle at (15, 11.4)
    L = walk_line(ground_line(smooth(ROAD), 15, 11.4), 2.2, .6)
    for i in range(len(L) - 1):
        if i % 2 == 0: a, b = L[i][0], L[i + 1][0]; paint(up_side(ribbon([a, (a + b) / 2, b], [.30, .30, .30], .02)), "flat", (.55, .39, .08))
def road_chunk(seed, dash):
    """A plate of the road, thrown up by the crash. It lies low: you run over it."""
    R = random.Random(seed); b = snap(); out = [(x + R.uniform(-.35, .35), y + R.uniform(-.35, .35)) for x, y in ((2.2, -1.5), (2.3, .3), (1.5, 1.7), (-.4, 1.75), (-2.1, 1.5), (-2.25, -.4), (-1.6, -1.7), (.6, -1.8))]
    paint(prism(out, -.16, .05, .97), "stone", (.30, .25, .215), sharp=50); paint(prism([(x * .985, y * .985) for x, y in out], .03, .10, .985), "stone", (.115, .115, .125), stains=.6, sharp=50)
    if dash: block((1.9, .30, .02), (.1, .05, .108), "flat", (.55, .39, .08), (0, 0, .06), .05, .04)
    for i in range(3): q = V3(R.uniform(-1.4, 1.4), R.uniform(-1, 1), .108); e = q + P(.8, R.random() * tau); m = P(.04, R.random() * tau); paint(prism([((q - m).x, (q - m).y), (e.x, e.y), ((q + m).x, (q + m).y)], .10, .118), "flat", (.05, .05, .055))
    move(since(b), (0, 0, .14), (R.uniform(.03, .06), R.uniform(-.06, -.03), 0))
def road_chunk_a(): road_chunk(3, True)
def road_chunk_b(): road_chunk(7, False)
def diner_crash():                                                                   # still open. One end has gone down into the ground
    b = snap(); diner(); move(since(b), (0, 0, -.16), (.085, .02, 0)); R = random.Random(3)
    for i in range(13): a = i / 12; paint(blob(.30 + .24 * R.random(), (-1.6 + 3.5 * a, -3.75 - .55 * sin(pi * a) + .2 * R.random(), 0), (1.1, 1, .55), 2 if i % 2 else 1, .28, i), "stone", ((.24, .13, .10), (.31, .17, .12), (.20, .11, .09))[i % 3], sharp=60)
    for i in range(6): a = i / 5; paint(blob(.22 + .16 * R.random(), (1.75 + .3 * R.random(), -3.2 + 2.2 * a, 0), (1, 1.1, .5), 1, .3, i + 30), "stone", (.27, .15, .11), sharp=60)
def sign_down():                                                                     # the diner's sign, flat on its back, still lit
    b = snap(); diner_sign(); o = since(b); SOLIDS.clear(); LAMPS.clear(); move(o, (2.6, 0, .30), (0, -pi / 2 + .03, 0)); solid((2.6, 3.4, .5), (-1.6, 0, .25)); lamp((-1.4, 0, 1.6), (1, .45, .5), 6, .9)

# ---------------------------------------------------------------- what circles the saucer. Every piece is held at its own middle
PORC, PORC2, SKINTAN = (.56, .55, .50), (.42, .41, .38), (.50, .31, .20)
def junk_barrel(): barrel((0, 0, -.44), (.42, .13, .07), seed=.3)
def junk_jeep():                                                                     # nose to +X. The keys are still in it
    b = snap(); C1, C2 = OLIVE, OLIVE2
    paint(prism([(1.42, .50), (1.42, -.50), (1.20, -.62), (-1.20, -.64), (-1.34, -.52), (-1.34, .52), (-1.20, .64), (1.20, .62)], .36, .74), "metal", C1, stains=.5, sharp=50)
    paint(chunk((.98, 1.02, .30), (.88, 0, .84), (0, .06, 0), .2, .02), "metal", C1, stains=.5)
    for i in range(6): block((.04, .07, .26), (1.43, -.25 + i * .10, .60), "metal", (.06, .06, .05), bevel=.1, wonk=0)
    for s in (1, -1):
        lit(ball(.12, (1.42, s * .41, .62), (.45, 1, 1), 2), WARM); block((.80, .30, .10), (.95, s * .72, .74), "metal", C2, (0, .12, 0), .25); block((.72, .30, .10), (-.92, s * .72, .76), "metal", C2, bevel=.25)
        for x in (.92, -.88): wheel((x, s * .72, .36), .36, .26, C2)
        block((.46, .44, .14), (-.16, s * .30, .80), "leather", (.24, .17, .10), bevel=.3); block((.13, .44, .46), (-.42, s * .30, 1.05), "leather", (.24, .17, .10), (0, -.15, 0), .3)
    block((.05, 1.06, .07), (.33, 0, 1.52), "metal", C2, bevel=.1); block((.05, 1.06, .07), (.38, 0, 1.02), "metal", C2, bevel=.1)
    for s in (1, 0, -1): block((.05, .06, .52), (.355, s * .50, 1.27), "metal", C2, (0, -.09, 0), .1)
    paint(ring(.17, .028, (.18, .30, 1.03), n=14, m=5), "leather", (.07, .06, .06)).rotation_euler = (0, 0, 0)
    block((.16, 1.3, .16), (1.50, 0, .40), "metal", IRON, bevel=.2); wh = snap(); wheel((0, 0, 0), .34, .22, C2); move(since(wh), (-1.46, 0, .72), (0, 0, pi / 2))
    star = [(.17 * cos(a) if i % 2 == 0 else .07 * cos(a), .17 * sin(a) if i % 2 == 0 else .07 * sin(a)) for i in range(10) for a in [i * tau / 10]]
    paint(prism(star, 0, .015), "metal", CREAM).location = (.90, 0, 1.005); move(since(b), (0, 0, -.72))
def junk_sign():                                                                     # hung in the diner's window until the window left
    b = snap(); paint(prism(rounded(2.1, .16, .07), -.52, .52), "metal", (.09, .29, .30), stains=.4)
    for s in (1, -1):
        rot = (pi / 2, 0, s * pi / 2); paint(text("SORRY", .30, .04, (s * .10, 0, .25), rot), "metal", CREAM); paint(text("WE'RE OPEN", .30, .04, (s * .10, 0, -.17), rot), "metal", CREAM)
    for i in range(16):
        t = i / 16 * 6.0; y, z = (-1 + t, .52) if t < 2 else (1, .52 - (t - 2) * 1.04) if t < 3 else (1 - (t - 3), -.52) if t < 5 else (-1, -.52 + (t - 5) * 1.04); lit(ball(.065, (0, y * 1.05, z * 1.05), n=1), WARM if i % 2 else PINK)
    for y in (-.6, .6): pipe([(0, y, .5), (.05, y * .9, .72), (-.03, y * .5, .90)], .025, "metal", IRON, 5)
def junk_toilet():                                                                   # front to +X. Somebody was reading on it
    b = snap(); o = paint(lathe([(0, -.62), (.27, -.62), (.27, -.54), (.17, -.40), (.16, -.24), (.30, -.04), (.37, .08), (.385, .13), (.33, .15), (.29, .11), (.16, -.06), (0, -.10)], 22), "silver", PORC, stains=.25); o.scale = (1.22, 1, 1)
    r = paint(ring(.335, .055, (0, 0, .165), n=24, m=6), "wood", (.34, .19, .09)); r.scale = (1.2, 1, .7); w = paint(lathe([(0, 0), (.24, 0), (0, -.02)], 16), "gel", (.12, .36, .42)); w.location = (.02, 0, .03); w.scale = (1.2, 1, 1)
    lid = paint(lathe([(0, .045), (.33, .045), (.36, .02), (.33, 0), (0, 0)], 22), "wood", (.34, .19, .09)); lid.scale = (1.18, 1, 1); lid.location = (-.36, 0, .57); lid.rotation_euler = (0, -pi / 2 - .06, 0)
    block((.30, .86, .56), (-.66, 0, .40), "silver", PORC, bevel=.18, stains=.25); block((.36, .92, .09), (-.66, 0, .72), "silver", PORC, bevel=.3); pipe([(-.50, .40, .60), (-.46, .40, .60), (-.45, .28, .57)], .03, "metal", CHROME, 6)
    pipe([(-.55, 0, -.45), (-.66, 0, -.62), (-.62, .05, -.86)], [.10, .10, .09], "metal", (.30, .20, .13), 8)
    paint(lathe([(.05, -.11), (.13, -.11), (.13, .11), (.05, .11)], 14), "cloth", CREAM).location = (-.25, .55, .30); q = [V3(-.12, .55, .30), V3(-.10, .60, .05), V3(-.22, .66, -.22), V3(-.10, .74, -.48), V3(-.26, .80, -.74)]
    paint(mesh([p + V3(0, d, 0) for p in q for d in (-.10, .10)] + [p + V3(.012, d, 0) for p in q for d in (-.10, .10)], [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(4)] + [(10 + 2 * i, 12 + 2 * i, 13 + 2 * i, 11 + 2 * i) for i in range(4)]), "cloth", CREAM)
def junk_cot():                                                                      # Private Snooze. Has not noticed. Head at -X
    for s in (1, -1): pipe([(-1.12, s * .46, 0), (1.12, s * .46, 0)], .05, "wood", WOOD, 6)
    paint(chunk((2.16, .90, .09), (0, 0, -.02), bevel=.4), "cloth", (.26, .27, .15), stains=.5)
    for x in (-.8, .8):
        for s in (1, -1): pipe([(x, s * .48, .02), (x, -s * .48, -.48)], .04, "wood", WOOD, 5)
    paint(chunk((.50, .74, .20), (-.86, 0, .12), (0, .12, 0), .45, .06), "cloth", CREAM); paint(blob(.31, (-.76, 0, .40), (1, 1, 1), 3, .02), "skin", SKINTAN)
    for s in (1, -1): pipe([(-.57, s * .13 - .06, .53), (-.535, s * .13, .505), (-.57, s * .13 + .06, .53)], .018, "flat", (.07, .04, .04), 4)
    paint(ball(.07, (-.48, 0, .42), n=1), "skin", (.52, .27, .19)); paint(blob(.055, (-.52, 0, .28), (.6, 1.2, 1), 1), "flat", (.10, .03, .03)); lit(ball(.13, (-.40, .10, .55), n=2), ICE)
    paint(lathe([(.325, 0), (.30, .12), (.20, .26), (.09, .42), (0, .46)], 16), "cloth", (.36, .09, .08)).location = (-.86, 0, .50); paint(ball(.09, (-.90, 0, 1.00), n=1), "cloth", CREAM)
    paint(ring(.32, .055, (-.86, 0, .52), n=16, m=6), "cloth", CREAM); paint(blob(.46, (.18, 0, .13), (1.75, 1.0, .72), 3, .06, 4), "cloth", (.17, .22, .25), stains=.3)
    for s in (1, -1): paint(blob(.13, (1.02, s * .15, .20), (.7, .8, 1.35), 2), "cloth", (.44, .40, .31)); paint(ball(.045, (1.09, s * .15, .32), n=1), "skin", SKINTAN)
    pipe([(-.30, .42, .12), (-.12, .60, -.10), (-.16, .62, -.42)], [.075, .06, .055], "skin", SKINTAN, 6); paint(blob(.08, (-.16, .62, -.50), n=1), "skin", SKINTAN)
# ---------------------------------------------------------------- the army has moved in. Front = +X
def camp_board():                                                                    # the plan
    for s in (1, -1): pipe([(0, s * 1.15, 0), (0, s * 1.10, 2.3)], .06, "wood", WOOD, 6); pipe([(-.7, s * 1.05, 0), (0, s * 1.05, 1.9)], .045, "wood", WOOD, 5)
    block((.10, 2.5, 1.45), (.02, 0, 1.45), "wood", (.055, .12, .085), bevel=.1, stains=.5); 
    for z in (.70, 2.20): block((.16, 2.66, .11), (.03, 0, z), "wood", (.30, .19, .10), bevel=.2)
    paint(text("PLAN A: LOOK", .285, .02, (.085, 0, 1.92)), "flat", (.66, .62, .50)); paint(text("PLAN B: RUN", .285, .02, (.085, 0, 1.58)), "flat", (.66, .62, .50))
    for q in ([V3(.09, .50 + .46 * cos(a), 1.06 + .13 * sin(a)) for a in [k * tau / 18 for k in range(19)]], [V3(.09, .50 + .20 * cos(a), 1.13 + .20 * sin(a)) for a in [pi * k / 8 for k in range(9)]]): pipe(q, .024, "flat", (.66, .62, .50), 4)
    pipe([(.09, -.95, 1.02), (.09, -.18, 1.10)], .022, "flat", (.52, .12, .08), 4); pipe([(.09, -.36, 1.22), (.09, -.18, 1.10), (.09, -.34, .97)], .022, "flat", (.52, .12, .08), 4); solid((.5, 2.4, 2), (-.1, 0, 1)); 
def camp_fire():                                                                     # beans, three seats, one helmet
    R = random.Random(8)
    paint(flatpatch(1.0, .12, 5, .02), "flat", (.075, .06, .055))
    for i in range(9): a = i * tau / 9; paint(blob(.17 + .05 * R.random(), P(.62, a, .05), (1, 1, .8), 1, .3, i), "stone", (.30, .27, .25), sharp=60)
    for i in range(5): a = i * tau / 5 + .3; pipe([P(.48, a, .06), P(.05, a, .34)], .07, "wood", (.12, .075, .05), 6)
    for i in range(5): a = i * tau / 5; lit(blob(.17, P(.14, a, .30 + .05 * (i % 2)), (.7, .7, 1.7), 1, .2, i), (1, .42, .08) if i % 2 else (1, .66, .20))
    for i in range(3): a = i * tau / 3 + .5; pipe([P(.72, a, 0), P(.03, a, 1.45)], .035, "metal", IRON, 5)
    pipe([(0, 0, 1.42), (0, 0, 1.12)], .02, "metal", IRON, 4); paint(lathe([(0, 0), (.20, .02), (.30, .16), (.30, .36), (.33, .38), (.27, .39), (.26, .32), (0, .32)], 16), "metal", (.13, .13, .14)).location = (0, 0, .74); paint(lathe([(0, .02), (.26, .02), (0, 0)], 14), "flat", (.36, .13, .05)).location = (0, 0, 1.08)
    for i, a in enumerate((.55, 2.35, 4.3)):
        c = P(1.38, a); paint(chunk((.62, .62, .46), (c.x, c.y, .23), (0, 0, a), .1, .03, i), "wood", (.27, .27, .14), stains=.4); block((.66, .10, .50), (c.x, c.y, .23), "wood", (.19, .19, .10), (0, 0, a), .1)
        if i == 1: paint(lathe([(.30, 0), (.27, .03), (.25, .14), (.15, .24), (0, .27)], 16), "metal", OLIVE).location = (c.x, c.y, .47)
        else: paint(lathe([(0, 0), (.12, 0), (.15, .10), (.13, .10), (.11, .03), (0, .03)], 12), "metal", STEEL).location = (c.x, c.y, .47)
    solid((1.1, 1.1, .9), (0, 0, .45)); lamp((0, 0, 1.0), (1, .5, .16), 6, 1.5)
def camp_gun():                                                                      # the biggest gun they have. +X = towards the enemy
    for s in (1, -1): wheel((-.1, s * .80, .52), .52, .24, OLIVE2)
    pipe([(-.1, -.85, .52), (-.1, .85, .52)], .09, "metal", IRON, 6)
    for s in (1, -1): pipe([(-.1, s * .30, .50), (-1.9, s * .62, .10)], [.11, .08], "metal", OLIVE, 6); block((.16, .30, .30), (-1.95, s * .63, .12), "metal", OLIVE2, bevel=.2)
    block((.09, 1.9, .95), (.42, 0, 1.02), "metal", OLIVE, (0, -.22, 0), .12, stains=.5); block((.95, .46, .42), (-.15, 0, .95), "metal", OLIVE2, (0, -.20, 0), .2)
    b = snap(); paint(lathe([(0, 0), (.20, 0), (.20, .5), (.15, .6), (.14, 1.9), (.21, 1.95), (.21, 2.2), (.13, 2.2), (.13, 2.1), (0, 2.1)], 14), "metal", (.20, .22, .13), stains=.3); paint(lathe([(0, 2.05), (.12, 2.05), (.165, 2.42), (.15, 2.48), (0, 2.48)], 12), "wood", (.47, .31, .17))
    pipe([(0, 0, 2.48), (.10, .05, 2.56), (.32, .10, 2.3), (.42, .05, 1.9), (.30, 0, 1.62), (.16, 0, 1.7)], .018, "leather", CREAM, 4); move(since(b), (-.35, 0, 1.0), (0, pi / 2 - .24, 0))
    solid((1.7, 1.9, 1.5), (0, 0, .75))
def camp_kitchen():                                                                  # beside the mess tent
    for s in (1, -1): wheel((-.1, s * .72, .34), .34, .20, OLIVE2)
    block((1.0, 1.25, .62), (0, 0, .78), "metal", OLIVE, bevel=.12, stains=.6); block((.05, .42, .30), (.52, -.28, .74), "metal", IRON, bevel=.15); lit(block((.03, .30, .16), (.545, -.28, .74), "metal", IRON), (1, .42, .08))
    pipe([(-.32, .46, 1.05), (-.32, .46, 2.15), (-.32, .46, 2.3)], .10, "metal", IRON, 8); paint(lathe([(.18, 0), (0, .14)], 10), "metal", IRON).location = (-.32, .46, 2.36)
    paint(lathe([(0, 0), (.40, 0), (.42, .46), (.46, .50), (.38, .52), (.37, .42), (0, .42)], 18), "metal", STEEL, stains=.4).location = (.06, -.20, 1.10); paint(lathe([(0, .03), (.37, .03), (0, 0)], 16), "flat", (.36, .13, .05)).location = (.06, -.20, 1.50)
    for i in range(6): a = i * 2.2; paint(blob(.07, (.06 + .22 * cos(a), -.20 + .22 * sin(a), 1.54), (1.3, .9, .6), 1), "skin", (.44, .17, .07))
    pipe([(.12, -.10, 1.45), (.30, .20, 2.0)], .03, "wood", WOOD, 5); b = snap()
    for i, (y, z) in enumerate(((0, 0), (.34, 0), (.68, 0), (.17, .36), (.51, .36), (.34, .72))): paint(lathe([(0, 0), (.15, 0), (.15, .34), (0, .34)], 12), "silver", STEEL).location = (0, y, z); paint(lathe([(.155, .07), (.155, .27)], 12), "flat", (.44, .10, .07) if i % 2 else (.10, .29, .29)).location = (0, y, z)
    move(since(b), (.25, .95, 0)); block((.08, 1.35, .46), (.60, 0, 1.28) if False else (-.45, -.48, 2.0), "wood", CREAM, bevel=.12); paint(text("BEANS. AGAIN.", .185, .02, (-.40, -.48, 2.0)), "flat", (.36, .07, .05)); pipe([(-.47, -.70, 1.05), (-.47, -.70, 1.85)], .035, "wood", WOOD, 5); solid((1.2, 1.5, 1.4), (0, 0, .7)); lamp((.9, -.3, 1.0), (1, .5, .16), 3.5, .7)
def camp_loo():                                                                      # something is missing in here
    W = (.31, .20, .11)
    block((1.36, 1.36, .10), (0, 0, .05), "wood", (.24, .15, .09), bevel=.2)
    for i in range(5): y = -.56 + i * .28; block((.07, .26, 2.15), (-.62, y, 1.15), "wood", tuple(v * (.88 + .08 * (i % 3)) for v in W), bevel=.15, seed=i); 
    for s in (1, -1):
        for i in range(4): block((.29, .07, 2.15), (-.44 + i * .30, s * .66, 1.15), "wood", tuple(v * (.88 + .08 * ((i + 1) % 3)) for v in W), bevel=.15, seed=i + 5)
    paint(mesh([(-.86, -.86, 2.14), (-.86, .86, 2.14), (.88, .86, 2.46), (.88, -.86, 2.46), (-.86, -.86, 2.24), (-.86, .86, 2.24), (.88, .86, 2.56), (.88, -.86, 2.56)], [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]), "metal", (.24, .29, .28), stains=.8)
    b = snap()
    for i in range(4): block((.07, .29, 1.95), (0, .15 + i * .29, 1.05), "wood", tuple(v * (.95 + .08 * (i % 2)) for v in W), bevel=.15, seed=i + 11)
    for z in (.4, 1.7): block((.06, 1.10, .13), (.05, .58, z), "wood", (.22, .13, .08), bevel=.15)
    block((.05, .92, .34), (.075, .58, 1.18), "wood", CREAM, bevel=.12); paint(text("OCCUPIED", .185, .02, (.11, .58, 1.18)), "flat", (.42, .07, .05)); move(since(b), (.64, .60, 0), (0, 0, -.60))
    paint(lathe([(.30, 0), (.36, .02), (.36, .05), (.26, .05), (.24, 0)], 18), "stone", (.33, .32, .30)).location = (-.08, 0, .10); paint(lathe([(0, .01), (.26, .01), (0, 0)], 16), "flat", (.02, .02, .025)).location = (-.08, 0, .11)
    pipe([(-.44, .20, .1), (-.44, .20, .72), (-.36, .14, .86)], .05, "metal", (.34, .21, .13), 6)
    for i in range(4): lit(ball(.045, (-.33 + .05 * i, .12 - .03 * i, .98 + .05 * (i % 2) - .12 * i), n=1), ICE)
    lit(ball(.11, (.70, -.52, 2.18), n=1), WARM); solid((1.35, 1.35, 2.3), (0, 0, 1.15)); lamp((1.0, -.3, 1.7), WARM, 3.5, .7)
# ---------------------------------------------------------------- what stood too close. It leans towards +X, away from the saucer
SOOT, SOOT2 = (.125, .098, .088), (.15, .105, .085)
def burnt_stem(pts, r, seed=0):
    n = 12; o = tube(pts, r, n)
    for i, v in enumerate(o.data.vertices):
        c = V3(*pts[i // n]) if i < n * len(pts) else None
        if c is not None and i % 2: v.co = c + (v.co - c) * .82
    return paint(o, "chitin", SOOT, stains=.5, sharp=75)
def burnt_a():
    paint(flatpatch(.85, .22, 3, .02, sx=1.35), "flat", SOOT2); burnt_stem([(-.1, 0, -.05), (0, 0, .30), (.22, .02, .80), (.58, .02, 1.25), (.98, 0, 1.55), (1.22, 0, 1.64)], [.28, .27, .26, .24, .17, .05])
    burnt_stem([(.15, .10, .62), (.32, .40, .70), (.62, .54, .92), (1.02, .56, 1.12), (1.16, .56, 1.16)], [.12, .13, .13, .10, .03]); burnt_stem([(.36, -.10, .95), (.55, -.38, 1.0), (.88, -.48, 1.16), (1.10, -.48, 1.22)], [.11, .12, .10, .03])
    for p, r in (((1.24, 0, 1.64), .06), ((1.17, .56, 1.16), .045), ((1.11, -.48, 1.22), .045), ((.30, .22, .98), .04), ((.02, .24, .42), .04)): paint(ball(r, p, n=1), "flat", (.80, .20, .03))
    solid((.8, .7, 1.4), (.25, .05, .7))
def burnt_b():
    paint(flatpatch(.75, .22, 8, .02, sx=1.4), "flat", SOOT2)
    for y, l, r in ((-.32, .8, .20), (.10, 1.15, .24), (.46, .65, .17)): burnt_stem([(-.05, y, -.05), (.05, y, .25 * l), (.28 * l, y * 1.1, .72 * l), (.70 * l, y * 1.2, 1.05 * l), (.92 * l, y * 1.25, 1.14 * l)], [r, r * 1.05, r, r * .7, r * .2]); paint(ball(.045, (.93 * l, y * 1.25, 1.14 * l), n=1), "flat", (.80, .20, .03))
    solid((.7, 1.1, 1.0), (.2, .05, .5))
def pole_lean():                                                                     # the last telephone pole of the line. No more calls
    b = snap(); telephone(); SOLIDS.clear(); move(since(b), (0, 0, -.1), (.06, .34, 0)); paint(flatpatch(.7, .25, 4, .10, sx=1.2), "stone", (.27, .15, .11)); s = snap()
    for y, l in ((-.7, 1.6), (.3, 1.1), (.8, 2.0)): pipe([(1.85, y, 4.72), (2.1, y * 1.05, 4.72 - l * .5), (2.05, y * 1.15, 4.72 - l)], .02, "flat", (.05, .05, .06), 4); lit(ball(.05, (2.05, y * 1.15, 4.70 - l), n=1), ICE)
    solid((.5, .5, 3), (.3, 0, 1.5))
# ---------------------------------------------------------------- inside the torn hangar. Same middle as the halves, so they are placed at the same spot
def guts_back():                                                                     # the laboratory. Seen from the scar (+X)
    f = 5.5; b = snap(); tubes(); SOLIDS.clear(); LAMPS.clear(); move(since(b), (f - 3.05, 1.25, .14), (0, 0, 0), .86)
    b = snap(); block((.95, 2.3, .12), (0, 0, .92), "metal", STEEL, bevel=.15, stains=.5)
    for y in (-1, 1): block((.80, .12, .90), (0, y, .45), "metal", IRON, bevel=.1)
    mm = snap(); mini_ufo(); move(since(mm), (0, -.20, 1.32), (.22, -.16, .4), .62); pipe([(.25, .78, .98), (.25, .62, 1.42), (.10, .40, 1.62)], .035, "metal", IRON, 5); lit(ball(.09, (.10, .40, 1.60), n=1), ICE)
    block((.34, .50, .24), (.20, .92, 1.10), "metal", (.38, .10, .07), bevel=.15); pipe([(.40, .86, 1.02), (.46, .60, 1.02)], .03, "metal", CHROME, 5); move(since(b), (f - 2.75, -2.35, .14), (0, 0, .10))
    solid((1.4, 4.4, 2), (f - 3.0, 1.1, 1)); lamp((f - 1.9, 1.2, 1.5), GOO, 4.5, 1.0); lamp((f - 1.8, -2.3, 2.0), ICE, 4, .9)
def guts_front():                                                                    # the paperwork. Torn side = -X
    f = 5.5; R = random.Random(5)
    for i, y in enumerate((-2.2, -1.45, -.70)):
        b = snap(); block((.70, .66, 1.42), (0, 0, .71), "metal", (.24, .27, .20), bevel=.08, stains=.5)
        for k in range(3):
            o = .34 if (i + k) % 3 == 0 else 0; block((.10 + o, .56, .38), (-.36 - o / 2, 0, .30 + k * .44), "metal", (.29, .32, .24), bevel=.1); block((.04, .20, .05), (-.43 - o, 0, .33 + k * .44), "metal", CHROME, bevel=.1)
            if o: [block((.03, .42, .34), (-.42 - j * .09, .02 * j, .36 + k * .44), "cloth", CREAM if j % 2 else (.47, .36, .20), (0, .1 * j, 0), .1) for j in range(3)]
        move(since(b), (-f + 3.0, y, .14), (0, 0, (.05, -.08, .12)[i]))
    b = snap(); crates(); SOLIDS.clear(); move(since(b), (-f + 3.0, 1.35, .14), (0, 0, pi - .1), .92)
    for i in range(16): p = V3(-f + 1.0 + R.random() * 1.6, R.uniform(-2.8, 2.8), .165 + .004 * i); paint(chunk((.30, .22, .012), tuple(p), (R.uniform(-.1, .1), R.uniform(-.1, .1), R.random() * 3), .1, 0), "cloth", CREAM if i % 3 else (.47, .36, .20))
    solid((1.4, 5, 1.6), (-f + 3.0, 0, .8)); lamp((-f + 1.9, 0, 2.2), WARM, 5, 1.0)
# ---------------------------------------------------------------- the terrace of the diner
def terrace():                                                                       # the umbrella went inside out. Leans towards +X
    b = snap(); picnic(); SOLIDS.clear(); o = since(b); bpy.context.view_layer.update()
    for q in o:
        z = max((q.matrix_world @ v.co).z for v in q.data.vertices)
        if z > 1.6:                                                                  # pole and cloth
            for v in q.data.vertices:
                w = q.matrix_world @ v.co
                if w.z > 1.7: rr = math.hypot(w.x, w.y); w.z = 2.05 + rr * .62
                if w.z > .85: w.x += (w.z - .85) * .42
                v.co = q.matrix_world.inverted() @ w
    solid((1.9, 1.9, .8), (0, 0, .4))
def menu_board():                                                                    # sandwich board in front of the diner
    for s in (1, -1):
        b = snap(); block((.07, .95, 1.30), (0, 0, .66), "wood", (.30, .19, .10), bevel=.15); block((.05, .80, 1.10), (.03, 0, .68), "wood", (.05, .055, .06), bevel=.08)
        paint(text("TODAY:", .19, .02, (.062, 0, 1.03)), "flat", CREAM); paint(text("SAME AS", .165, .02, (.062, 0, .70)), "flat", (.50, .24, .20)); paint(text("YESTERDAY", .145, .02, (.062, 0, .46)), "flat", (.50, .24, .20)); move(since(b), (s * .22, 0, 0), (0, -.17, 0 if s > 0 else pi))
    solid((.6, .9, 1.1), (0, 0, .55))

BUILDINGS = {"area52_" + k: globals()[k] for k in ("diner diner_sign station dino souvenirs billboard hangar tower searchlight gate booth fence fence_sign ufo_wreck furrow radar_base radar_dish trailer transporter missile "
    "button_base button_dome pumpjack pumpjack_beam crank cactus_a cactus_b cactus_c barrels puddle tubes cow mini_ufo crop mesa_a mesa_b arch_rock rocks scrub skull weed crossing crates picnic telephone wire pad cracks tracks dune "
    "scar_glow crystal_a crystal_b crystal_c saucer hangar_front hangar_back sandbags tent tent_b floodlight road_dashes road_chunk_a road_chunk_b diner_crash sign_down hangar_b rail tape truck visitor warn warn_lamp shoulder slab slab_b slab_line junk_barrel junk_jeep junk_sign junk_toilet junk_cot camp_board camp_fire camp_gun camp_kitchen camp_loo burnt_a burnt_b pole_lean guts_back guts_front terrace menu_board").split()}
