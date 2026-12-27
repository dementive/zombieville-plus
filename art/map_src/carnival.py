# The carnival: tents, rides and stands. 1 unit = 100 game units; a player is about 1.2 tall, a zombie about 1.3.
RED, CREAM, TEAL, GOLD, WOOD, DARK = (.37, .07, .055), (.47, .42, .30), (.08, .23, .26), (.43, .29, .08), (.25, .155, .085), (.05, .04, .06)
WARM, PINK, BLUE = (.5, .21, .045), (.5, .045, .16), (.05, .22, .5)      # brighter than this and the game burns them out to white
def text(s, size=1, depth=.12, at=(0, 0, 0), rot=(math.pi / 2, 0, math.pi / 2)):
    """modelkit's letters with a third of the triangles: a map full of signs needs that."""
    c = bpy.data.curves.new("t", "FONT"); c.body, c.size, c.extrude, c.bevel_depth, c.bevel_resolution, c.align_x, c.align_y, c.resolution_u, c.offset = s, size, depth / 2, size * .03, 0, "CENTER", "CENTER", 2, size * .02
    o = bpy.data.objects.new("t", c); bpy.context.scene.collection.objects.link(o); o.location, o.rotation_euler = at, rot
    bpy.context.view_layer.update(); m = bpy.data.objects.new("text", bpy.data.meshes.new_from_object(o)); m.matrix_world = o.matrix_world
    bpy.context.scene.collection.objects.link(m); bpy.data.objects.remove(o); bpy.context.view_layer.objects.active = m; return m
def P(r, a, z): return Vector((r * math.cos(a), r * math.sin(a), z))
def wedge(rows, a0, a1, thick=.05):
    """One stripe of a tent: a strip through (radius, height) rows between two angles, with a little thickness."""
    V = [P(r - k * thick, a, z - k * thick) for k in (0, 1) for r, z in rows for a in (a0, (a0 + a1) / 2, a1)]; n = len(rows); F = []
    for i in range(n - 1):
        for j in (0, 1): a = i * 3 + j; F += [(a, a + 1, a + 4, a + 3), tuple(x + 3 * n for x in (a + 3, a + 4, a + 1, a))]
    m = 3 * n
    for i in range(n - 1): F += [(i*3, i*3+3, i*3+3+m, i*3+m), (i*3+2, i*3+2+m, i*3+5+m, i*3+5)]
    F += [(0, 0 + m, 1 + m, 1), (1, 1 + m, 2 + m, 2)]; return mesh(V, F)
def bulbs(points, rgb, r=.07):
    for p in points: lit(ball(r, p, n=1), rgb)
def flag(at, rgb):
    paint(tube([at, Vector(at) + Vector((0, 0, .9))], [.035, .03], 6), "wood", WOOD); z = Vector(at) + Vector((0, 0, .72))
    paint(mesh([z + Vector(p) for p in ((0, .02, .17), (0, .02, -.17), (0, .75, .02), (.03, .02, .17), (.03, .02, -.17), (.03, .75, .02))], [(0, 1, 2), (5, 4, 3), (0, 3, 4, 1), (1, 4, 5, 2), (2, 5, 3, 0)]), "cloth", rgb)

def big_top():
    n, R = 20, 4.6; door = {0, n - 1}
    for i in range(n):
        a, b = i * math.tau / n, (i + 1) * math.tau / n; c = RED if i % 2 else CREAM
        if i not in door: paint(wedge([(R, 0), (R * 1.01, 1), (R, 2.05)], a, b), "cloth", c)
        paint(wedge([(R * 1.07, 2.0), (R * .74, 2.75), (R * .42, 3.75), (R * .16, 4.9), (.12, 5.5)], a, b), "cloth", c)
        m = (a + b) / 2                                                    # scalloped edge hanging off the roof
        s = R * 1.075; q = [P(s, a, 2.04), P(s, b, 2.04), P(s, b, 1.72), P(s, m, 1.5), P(s, a, 1.72)]; q += [p * .985 for p in q[:0]] + [Vector((p.x * .98, p.y * .98, p.z)) for p in q]
        paint(mesh(q, [(0, 1, 2, 3, 4), (9, 8, 7, 6, 5)] + [(k, k + 5, (k + 1) % 5 + 5, (k + 1) % 5) for k in range(5)]), "cloth", CREAM if i % 2 else RED)
    bulbs([P(R * 1.10, (i + .5) * math.tau / n, 2.12) for i in range(n)], WARM)
    for s in (1, -1):                                                      # the open door with curtains, dark inside
        paint(tube([P(R, s * math.tau / n, 0), P(R, s * math.tau / n, 2.1)], [.10, .09], 8), "wood", GOLD)
        paint(tube([P(R, s * .27, 2.0), P(R * .99, s * .25, 1.2), P(R * .99, s * .29, .9), P(R, s * .27, 0)], [.22, .20, .10, .2], 8), "cloth", TEAL)
    paint(wedge([(R * .93, 0), (R * .93, 2.1)], -math.tau / n * 1.1, math.tau / n * 1.1), "flat", DARK)
    flag((0, 0, 5.4), TEAL)
    for i in range(0, n, 4): a = (i + 2) * math.tau / n; paint(tube([P(R * 1.06, a, 2.0), P(R * 1.42, a, .05)], [.022, .022], 5), "cloth", CREAM); paint(tube([P(R * 1.42, a, -.05), P(R * 1.40, a, .22)], [.05, .05], 6), "wood", WOOD)
    for k in range(4): solid((R * 1.84, R * .80, 5), (0, 0, 2.5), k * 45)
    lamp((R * 1.35, 0, 1.7), WARM, 7, 1.2)

def carousel_base():
    paint(lathe([(0, 0), (2.7, 0), (2.75, .10), (2.7, .26), (0, .27)], 28), "wood", RED)
    paint(ring(2.72, .055, (0, 0, .24), n=32, m=6), "gold", GOLD)
    bulbs([P(2.79, i * math.tau / 24, .13) for i in range(24)], WARM, .05)
    solid((4.9, 2.1, 3), (0, 0, 1.5)); solid((4.9, 2.1, 3), (0, 0, 1.5), 90); solid((4.9, 2.1, 3), (0, 0, 1.5), 45); solid((4.9, 2.1, 3), (0, 0, 1.5), 135)
    lamp((0, 0, 3.6), PINK, 7, 1)
def ferris_frame():
    for x in (.62, -.62):
        for s in (1, -1): paint(tube([(x * 1.35, s * 1.75, 0), (x, 0, 3.75)], [.12, .09], 8), "metal", RED)
        paint(tube([(x * 1.2, -1.0, 1.6), (x * 1.2, 1.0, 1.6)], [.06, .06], 6), "metal", RED)
    paint(tube([(-.75, 0, 3.75), (.75, 0, 3.75)], [.15, .15], 12), "gold", GOLD)
    paint(chunk((1.9, 1.2, .22), (0, 0, .11)), "wood", WOOD)
    solid((1.9, 4.0, 3), (0, 0, 1.5)); lamp((1.6, 0, 3.6), BLUE, 9, 1)
def ferris_wheel():                                                         # turns around X through its middle
    R, n = 2.85, 12; Q = lambda r, a, x: Vector((x, r * math.cos(a), r * math.sin(a)))
    for x in (.40, -.40):
        paint(ring(R, .055, (x, 0, 0), (0, math.pi / 2, 0), 36, 6), "metal", TEAL); paint(ring(R * .55, .035, (x, 0, 0), (0, math.pi / 2, 0), 28, 5), "metal", TEAL)
        for i in range(n): paint(tube([Q(.1, i * math.tau / n, x), Q(R, i * math.tau / n, x)], [.032, .032], 5), "metal", CREAM)
        bulbs([Q(R, (i + .5) * math.tau / n / 2, x * 1.16) for i in range(2 * n)], WARM if x > 0 else BLUE, .06)
    for i in range(n):                                                      # round cabins look right at every angle
        c = Q(R, i * math.tau / n, 0); o = ball(.40, c, (.86, 1, 1)); paint(o, "wood", (RED, GOLD, TEAL)[i % 3])
        paint(ring(.385, .05, c, (0, math.pi / 2, 0), 18, 6), "gold", CREAM)
    lit(lathe([(0, .52), (.30, .50), (.30, -.50), (0, -.52)], 16), WARM).rotation_euler = (0, math.pi / 2, 0)

def booth(sign, a, b, inside):
    for s in (1, -1):
        paint(chunk((1.5, .12, 1.0), (0, s * 1.05, .5), seed=s), "wood", a)
        for x in (.68, -.68): paint(tube([(x, s * 1.05, .9), (x, s * 1.05, 2.0)], [.06, .06], 6), "wood", WOOD)
    paint(chunk((.14, 2.2, 1.0), (.70, 0, .5)), "wood", b); paint(chunk((.42, 2.45, .10), (.74, 0, 1.04)), "wood", WOOD); paint(chunk((.12, 2.2, 2.0), (-.72, 0, 1.0)), "wood", a)
    for i in range(8):
        y0, y1 = -1.36 + i * .34, -1.36 + (i + 1) * .34; V = [(1.15, y0, 1.86), (1.15, y1, 1.86), (-.95, y1, 2.55), (-.95, y0, 2.55)]; V += [(x - .03, y, z - .07) for x, y, z in V] + [(1.17, y0, 1.60), (1.17, y1, 1.60), (1.14, y1, 1.60), (1.14, y0, 1.60)]
        paint(mesh(V, [(0, 1, 2, 3), (7, 6, 5, 4), (0, 3, 7, 4), (1, 5, 6, 2), (2, 6, 7, 3), (0, 8, 9, 1), (4, 5, 10, 11), (8, 11, 10, 9)]), "cloth", RED if i % 2 else CREAM)
    paint(chunk((.12, 2.0, .50), (1.08, 0, 2.10)), "wood", TEAL)      # stands on the front edge of the roof
    lit(text(sign, .36, .06, (1.15, 0, 2.10)), WARM)
    inside(); solid((1.8, 2.4, 2.4), (.05, 0, 1.2)); lamp((1.2, 0, 1.5), WARM, 4, .8)
def tickets():
    def goods():
        paint(chunk((.22, .34, .20), (.70, .5, 1.19)), "metal", STUFF.iron)
        for k in range(3): paint(lathe([(.03, 0), (.13, 0), (.13, .12), (.03, .12)], 12), "cloth", (RED, GOLD, TEAL)[k]).location = (.74, -.7 + k * .30, 1.09)
    booth("TICKETS", RED, GOLD, goods)
def prizes():
    def goods():
        r = random.Random(4)
        for z in (1.12, 1.62):
            for k in range(5):                                              # teddy bears on the back wall
                c = Vector((-.45, -.84 + k * .42, z)); col = ((.30, .16, .08), (.46, .12, .22), (.12, .26, .36), (.44, .32, .10))[r.randrange(4)]
                paint(blob(.15, c, n=2, seed=k), "fur", col); paint(blob(.12, c + Vector((.02, 0, .22)), n=2, seed=k + 9), "fur", col)
                for s in (1, -1): paint(blob(.045, c + Vector((0, s * .09, .32)), n=1), "fur", col); paint(blob(.06, c + Vector((.10, s * .10, -.10)), n=1), "fur", col)
        for k in range(3): paint(lathe([(0, 0), (.09, 0), (.075, .2), (.05, .34), (0, .35)], 10), "bone", CREAM).location = (.72, -.5 + k * .28, 1.09)
    booth("PRIZES", TEAL, RED, goods)

def hotdogs():
    def goods():
        paint(chunk((.26, .8, .16), (.70, -.3, 1.17)), "metal", STUFF.steel)
        for k in range(4): paint(tube([(.64, -.55 + k * .17, 1.29), (.80, -.55 + k * .17, 1.29)], [.05, .05], 8), "gel", (.42, .12, .05))
        c = Vector((.05, 0, 2.95)); B, S = (.55, .36, .14), (.45, .13, .06)          # the giant one on the roof
        for s in (1, -1): paint(tube([c + Vector((s * .24, y, -.05)) for y in (-1.0, -.85, 0, .85, 1.0)], [.10, .26, .30, .26, .10], 12), "bone", B)
        paint(tube([c + Vector((0, y, .16)) for y in (-1.28, -1.12, 0, 1.12, 1.28)], [.06, .21, .23, .21, .06], 12), "gel", S)
        paint(tube([c + Vector((.10 * math.sin(k * 1.9), -1.0 + k * .143, .395)) for k in range(15)], [.045] * 15, 6), "gel", (.62, .42, .05))
        for y in (.6, -.6): paint(tube([c + Vector((0, y, -.85)), c + Vector((0, y, -.1))], [.06, .06], 6), "wood", WOOD)
    booth("HOT DOGS", GOLD, RED, goods)
def fortune():
    n = 10; PUR = (.24, .10, .30)
    for i in range(n):
        a, b = (i + .5) * math.tau / n, (i + 1.5) * math.tau / n
        if i not in (n - 1,): paint(wedge([(1.25, 0), (1.22, 1.55)], a, b), "cloth", PUR if i % 2 else GOLD)
        paint(wedge([(1.42, 1.5), (.8, 1.95), (.3, 2.65), (.05, 3.0)], a, b), "cloth", GOLD if i % 2 else PUR)
    paint(wedge([(1.0, 0), (1.0, 1.55)], -.45, .45), "flat", DARK); lit(ball(.13, (0, 0, 3.08)), PINK)
    paint(lathe([(0, 0), (.42, 0), (.36, .62), (.46, .70), (0, .71)], 14), "cloth", RED).location = (1.75, 0, 0); paint(lathe([(0, .70), (.16, .70), (.10, .80), (0, .81)], 12), "gold", GOLD).location = (1.75, 0, 0); lit(ball(.19, (1.75, 0, .96)), (.45, .25, 1))
    for s in (1, -1): paint(tube([P(1.3, s * .33, 1.5), P(1.27, s * .31, .9), P(1.27, s * .36, .7), P(1.3, s * .33, 0)], [.16, .15, .08, .15], 8), "cloth", TEAL)
    bulbs([P(1.45, (i + 1) * math.tau / n, 1.5) for i in range(n)], PINK, .055); solid((2.3, 1.6, 2.6), (0, 0, 1.3)); solid((2.3, 1.6, 2.6), (0, 0, 1.3), 90); solid((.8, .8, 1), (1.75, 0, .5)); lamp((1.75, 0, 1.4), (.55, .3, 1), 5, 1)

def funhouse():                                                             # a giant clown head; the mouth is the door
    W, H = 4.4, 2.5
    paint(chunk((1.7, W, H), (-1.0, 0, H / 2), bevel=.08), "wood", TEAL); paint(chunk((1.95, W + .3, .22), (-1.0, 0, H + .08)), "wood", RED)
    for i in range(8): paint(chunk((.06, .26, H - .1), (-.12, -W / 2 + .3 + i * (W - .6) / 7, H / 2), bevel=.02), "wood", CREAM if i % 2 else RED)
    c = Vector((-.05, 0, 2.05)); SK = (.55, .47, .38)
    paint(ball(1, c, (.55, 1.42, 1.62), 4), "bone", SK)                     # face
    paint(chunk((.62, 1.02, 1.28), (.16, 0, .64), bevel=.3), "flat", DARK)  # mouth
    lip = [Vector((.50 - .16 * abs(math.cos(a)), .66 * math.cos(a), .66 + .74 * math.sin(a))) for a in [math.pi * (-.10 + 1.2 * k / 16) for k in range(17)]]; paint(tube(lip, [.12] * 17, 10), "gel", (.46, .05, .06))
    for k in range(5): y = -.40 + k * .20; paint(spike((.42, y, 1.30 - .10 * abs(k - 2)), (0, 0, -1), .26, .10), "bone", (.58, .54, .42))
    lit(ball(.27, (.62, 0, 1.92)), (1, .08, .05))                           # nose
    for s in (1, -1):
        paint(ball(1, (.36, s * .50, 2.42), (.20, .30, .44), 3), "bone", (.10, .25, .36)); paint(ball(1, (.44, s * .50, 2.38), (.18, .22, .30), 3), "bone", (.60, .56, .42)); lit(ball(.12, (.60, s * .46, 2.36)), (1, .75, .1))
        paint(tube([(.44, s * .22, 2.92), (.46, s * .52, 3.02), (.36, s * .84, 2.80)], [.05, .085, .04], 8), "hair", (.10, .08, .09))
        paint(ball(1, (.30, s * .92, 1.72), (.16, .24, .24), 2), "gel", (.48, .10, .10))
        for k, (y, z, r) in enumerate(((1.42, 2.75, .50), (1.68, 2.30, .46), (1.50, 1.88, .38), (1.12, 3.12, .42))): paint(blob(r, (-.12, s * y, z), n=2, wonk=.12, seed=k), "fur", (.50, .17, .04))
    paint(lathe([(.72, 0), (.70, .08), (.40, .12), (.34, .80), (0, .82)], 16), "cloth", RED).location = (.0, .25, 3.45); paint(lathe([(.42, .12), (.40, .30)], 16), "silk", GOLD).location = (.0, .25, 3.46)
    lit(text("FUN", .52, .08, (.02, -1.55, .52)), PINK); lit(text("HOUSE", .34, .08, (.02, 1.58, .52)), WARM)
    bulbs([(.02, y, H + .12) for y in (-2.2, -1.95, 1.95, 2.2)], WARM); solid((1.9, W, 4), (-.95, 0, 2)); solid((1.0, 2.6, 4), (.15, 0, 2)); lamp((1.5, 0, 1.6), (1, .35, .2), 7, 1.2)

def popcorn():
    paint(chunk((.8, 1.25, .62), (0, 0, .72)), "wood", RED); paint(chunk((.9, 1.35, .09), (0, 0, 1.05)), "gold", GOLD)
    for x in (.36, -.36):
        for y in (.58, -.58): paint(tube([(x, y, 1.05), (x, y, 1.75)], [.035, .035], 6), "gold", GOLD)
    r = random.Random(2)
    for k in range(40): paint(blob(.11 + r.random() * .05, (r.uniform(-.28, .28), r.uniform(-.5, .5), 1.12 + r.random() * .22), n=1, seed=k), "bone", (.60, .50, .24) if k % 3 else (.64, .60, .46))
    for i in range(6): y0 = -.72 + i * .24; paint(mesh([(-.5, y0, 1.74), (.5, y0, 1.74), (.5, y0 + .24, 1.74), (-.5, y0 + .24, 1.74), (-.05, y0, 2.05), (.05, y0, 2.05), (.05, y0 + .24, 2.05), (-.05, y0 + .24, 2.05)], [(3, 2, 1, 0), (4, 5, 6, 7), (1, 2, 6, 5), (3, 0, 4, 7), (0, 1, 5, 4), (2, 3, 7, 6)]), "cloth", RED if i % 2 else CREAM)
    for y in (.72, -.72): paint(ring(.36, .045, (0, y, .38), (math.pi / 2, 0, 0), 20, 6), "wood", WOOD); [paint(tube([(0, y, .38), (.34 * math.cos(k * .785), y, .38 + .34 * math.sin(k * .785))], [.025, .025], 5), "wood", GOLD) for k in range(8)]
    lit(ball(.07, (0, 0, 1.62)), WARM); solid((1, 1.7, 2), (0, 0, 1)); lamp((.8, 0, 1.6), WARM, 3.5, .7)

def arch():
    for s in (1, -1):
        paint(chunk((.62, .62, .5), (0, s * 2.6, .25)), "stone", STUFF.stone)
        for k in range(6): paint(chunk((.42, .42, .50), (0, s * 2.6, .72 + k * .48), seed=k), "wood", RED if k % 2 else CREAM)
        lit(ball(.24, (0, s * 2.6, 3.72)), PINK if s > 0 else BLUE); solid((.7, .7, 3.5), (0, s * 2.6, 1.75))
    n = 14; Y = [2.6 * math.cos(i * math.pi / n) for i in range(n + 1)]; Z = [3.15 + 1.15 * math.sin(i * math.pi / n) for i in range(n + 1)]
    V = [(x, y * k, 3.15 + (z - 3.15) * k - (1 - k) * .1) for x in (.14, -.14) for k in (1, .60) for y, z in zip(Y, Z)]; m = n + 1; F = []
    for i in range(n): F += [(i, i + 1, i + 1 + m, i + m), (i + 2*m + m, i + 1 + 3*m, i + 1 + 2*m, i + 2*m), (i + 2*m, i + 1 + 2*m, i + 1, i), (i + m, i + 1 + m, i + 1 + 3*m, i + 3*m)]
    paint(mesh(V, F), "wood", TEAL)
    for x in (1, -1):                                                       # letters on both sides, along the curve
        for i, ch in enumerate("CARNEVIL"):
            a = math.pi * (.5 + (i - 3.5) * .098) if x < 0 else math.pi * (.5 - (i - 3.5) * .098); r = .80
            lit(text(ch, .56, .08, (x * .19, 2.6 * r * math.cos(a), 3.15 + 1.15 * r * math.sin(a) - .02), (math.pi / 2, 0, x * math.pi / 2)), PINK if i > 3 else WARM)          # CARN is warm, EVIL is pink
    bulbs([(x * .16, y * 1.02, z + .03) for x in (1, -1) for y, z in list(zip(Y, Z))[1:-1]], WARM, .06); lamp((1.4, 0, 3.0), PINK, 7, 1)

def garland():                                                              # a string of bulbs, 5 units long, hung at both ends
    n = 16; pts = [Vector((0, -2.5 + 5 * i / n, 2.9 - .55 * (1 - ((i - n / 2) / (n / 2)) ** 2))) for i in range(n + 1)]
    paint(tube(pts, [.018] * len(pts), 4), "leather", DARK)
    for i, p in enumerate(pts[1:-1]): lit(ball(.075, p - Vector((0, 0, .09)), n=1), (WARM, PINK, BLUE)[i % 3])
def balloons():
    r = random.Random(7)
    for k in range(7): c = Vector((r.uniform(-.35, .35), r.uniform(-.4, .4), 1.6 + r.random() * .7)); paint(ball(.22, c, (1, 1, 1.18)), "gel", (RED, GOLD, TEAL, (.40, .10, .30))[k % 4]); paint(tube([(0, 0, .3), c - Vector((0, 0, .24))], [.008, .008], 4), "cloth", CREAM)
    paint(chunk((.3, .3, .3), (0, 0, .15)), "metal", STUFF.iron)
def hay():
    paint(chunk((.75, 1.25, .62), (0, 0, .31), bevel=.10, seed=3), "fur", (.46, .34, .12))
    for y in (.32, -.32): paint(chunk((.80, .05, .66), (0, y, .315), bevel=.02), "cloth", RED)
    solid((.8, 1.3, .7), (0, 0, .35))
def picket():                                                               # 2 units of striped fence along Y
    for i in range(5): h = 1.05 + .07 * (i % 2); y = -.8 + i * .4; paint(mesh([(x, y + a, z) for x in (.05, -.05) for a, z in ((-.16, 0), (.16, 0), (.16, h - .16), (0, h), (-.16, h - .16))], [(0, 1, 2, 3, 4), (9, 8, 7, 6, 5)] + [(k, k + 5, (k + 1) % 5 + 5, (k + 1) % 5) for k in range(5)]), "wood", RED if i % 2 else CREAM)
    for z in (.32, .78): paint(chunk((.06, 2.0, .10), (-.08, 0, z), bevel=.02), "wood", WOOD)
    solid((.2, 2.0, 1.2), (0, 0, .6))
# ------------------------------------------------------------------------------------------------ second round: the rides
PURPLE, BLACK, IRON, SKULL, GREEN = (.21, .10, .27), (.075, .065, .09), (.16, .165, .19), (.52, .48, .37), (.16, .25, .11)
def disc(r, h, at=(0, 0, 0), n=20): o = lathe([(0, 0), (r, 0), (r * 1.02, h * .5), (r * .97, h), (0, h)], n); o.location = at; return o
def board(size, at, rot=(0, 0, 0), rgb=WOOD, kind="wood", bevel=.10, seed=0): return paint(chunk(size, at, rot, bevel, .03, seed), kind, rgb)
def bullseye(at, r=.36, facing=(1, 0, 0)):
    """The one sign for "shoot me" everywhere on this map: red and cream rings with a glowing middle."""
    q = Vector(facing).to_track_quat("Z", "Y").to_euler()
    for k, (a, c) in enumerate(((1, CREAM), (.74, RED), (.48, CREAM))): o = disc(r * a, .07 + .03 * k, at, 22); o.rotation_euler = q; paint(o, "wood", c)
    o = ball(r * .21, Vector(at) + Vector(facing).normalized() * .13, n=2); lit(o, (1, .10, .04))
def star(r, at, rgb, thick=.06, rot=(0, 0, 0), inner=.45):
    V = [(r * (1 if i % 2 == 0 else inner) * math.cos(i * math.pi / 5), r * (1 if i % 2 == 0 else inner) * math.sin(i * math.pi / 5), z) for z in (0, thick) for i in range(10)]
    o = mesh(V, [tuple(range(9, -1, -1)), tuple(range(10, 20))] + [(i, (i + 1) % 10, (i + 1) % 10 + 10, i + 10) for i in range(10)]); o.location = at; o.rotation_euler = rot; return paint(o, "wood", rgb)
def pad():                                                                  # the one sign for "stand on me"
    paint(disc(.92, .07, n=28), "metal", IRON); paint(disc(.74, .10, n=28), "wood", RED); star(.60, (0, 0, .09), CREAM, .04)
def pad_glow(): lit(ring(.83, .045, (0, 0, .085), n=32, m=6), (1, .55, .12))
def target():                                                               # a lever box with a bullseye: shoot it
    board((.62, .72, .95), (0, 0, .48), rgb=TEAL); board((.70, .80, .10), (0, 0, .98), rgb=GOLD, kind="gold"); paint(tube([(0, 0, 1.0), (0, 0, 1.35)], [.07, .06], 8), "metal", IRON)
    for z in (.30, .62): board((.04, .50, .07), (.32, 0, z), rgb=CREAM)
    solid((.6, .7, 1.4), (0, 0, .7))
def target_disc(): bullseye((0, 0, 0), .44)

def horse_one(col, saddle):
    horse_at(col, saddle, (0, 0, 0))
def horse_at(col, saddle, at):                                              # faces +X; origin in the middle of the body
    c = Vector(at); f, up, out = Vector((1, 0, 0)), Vector((0, 0, 1)), Vector((0, 1, 0)); B = lambda o: paint(o, "bone", col); H = lambda o: paint(o, "hair", saddle)
    B(tube([c - f * .40, c - f * .24, c, c + f * .24, c + f * .38], [.12, .22, .20, .22, .12], 12)); B(tube([c + f * .25 + up * .05, c + f * .43 + up * .32, c + f * .47 + up * .50], [.16, .125, .11], 10))
    B(tube([c + f * .38 + up * .50, c + f * .58 + up * .43, c + f * .76 + up * .34], [.115, .10, .075], 10))
    for s in (1, -1): B(spike(c + f * .42 + up * .58 + out * s * .06, (0, s * .2, 1), .16, .045, n=6)); eyeball(.045, c + f * .53 + up * .50 + out * s * .085, (.4, s, .2), EYE.red)
    H(tube([c + f * .14 + up * .20, c + f * .27 + up * .42, c + f * .37 + up * .63, c + f * .50 + up * .62], [.05, .085, .08, .04], 7)); H(tube([c - f * .38 + up * .08, c - f * .58 + up * .06, c - f * .66 - up * .16, c - f * .62 - up * .34], [.05, .09, .08, .02], 7))
    for s, d, b in ((1, .25, .22), (-1, .23, -.10), (1, -.26, .12), (-1, -.28, -.20)):
        p = c + f * d + out * s * .11; B(tube([p, p - up * .22 + f * b, p - up * .44 + f * b * .6], [.095, .065, .055], 8)); paint(tube([p - up * .42 + f * b * .6, p - up * .54 + f * b * .62], [.07, .075], 8), "metal", BLACK)
    paint(tube([c - f * .15 + up * .04, c + f * .15 + up * .04], [.235, .235], 12), "cloth", saddle); paint(ring(.225, .03, c + f * .30, (0, math.pi / 2, 0), 14, 6), "gold", GOLD)
    board((.26, .22, .06), c + up * .25, rgb=STUFF.leather, kind="leather")
def horse_a(): horse_at((.50, .46, .36), RED, (0, 0, 0))
def horse_b(): horse_at((.17, .13, .13), TEAL, (0, 0, 0))
def horse_c(): horse_at((.33, .19, .10), PURPLE, (0, 0, 0))
def horse_pole(): paint(tube([(0, 0, -.72), (0, 0, 1.15)], [.034, .034], 7), "gold", GOLD)
def carousel_roof():                                                        # the horses are models of their own: they can break loose
    n = 16
    for i in range(n):
        a, b = i * math.tau / n, (i + 1) * math.tau / n
        paint(wedge([(2.85, 2.32), (1.9, 2.75), (.9, 3.15), (.1, 3.75)], a, b), "cloth", TEAL if i % 2 else CREAM); paint(wedge([(2.86, 2.02), (2.88, 2.34)], a, b), "wood", RED if i % 2 else GOLD)
    bulbs([P(2.93, (i + .5) * math.tau / n, 2.18) for i in range(n)], WARM); paint(lathe([(.62, .27), (.50, .5), (.44, 1.3), (.50, 2.1), (.75, 2.36)], 14), "wood", GOLD); lit(ball(.16, (0, 0, 3.85)), PINK)
    for k in range(6): a = k * math.tau / 6; board((.05, .30, .75), P(.50, a, 1.25), (0, 0, a), CREAM if k % 2 else RED)

def rail_r(c): return 6.3 + .3 * math.sin((c - 1) / 15 * math.tau)          # the same line as in layout.lua
def rail_at(c, side=0, z=0):
    x, y = (7.5 - rail_r(c)) * 5, -(c - 8.5) * 5; e = .01; d = Vector(((rail_r(c) - rail_r(c + e)) * 5, -e * 5, 0)).normalized(); return Vector((x, y, z)) + Vector((-d.y, d.x, 0)) * side, d
def track(a, b):
    n = max(2, int((b - a) * 6)); C = [a + (b - a) * i / n for i in range(n + 1)]; r = random.Random(int(a * 10))
    for s in (.48, -.48):
        V = []
        for c in C:
            for side, z in ((s - .055, .02), (s - .045, .15), (s + .045, .15), (s + .055, .02)): V.append(rail_at(c, side, z)[0])
        paint(mesh(V, [(i * 4 + k, i * 4 + k + 1, i * 4 + k + 5, i * 4 + k + 4) for i in range(n) for k in range(3)]), "metal", (.27, .23, .22))
    k = a + .06
    while k < b:                                                            # sleepers: plain boxes, there are many
        p, d = rail_at(k, 0, .035); o = box((.26, 1.45 + r.uniform(-.1, .12), .09), p, (0, r.uniform(-.02, .02), math.atan2(d.y, d.x) + r.uniform(-.05, .05))); bpy.context.view_layer.update(); o.data.transform(Matrix.Diagonal((*o.scale, 1))); o.scale = (1, 1, 1); paint(o, "wood", (.21, .135, .075) if r.random() < .7 else (.27, .18, .10)); k += .128
def track_1(): track(.55, 5.9)
def track_2(): track(5.9, 11.1)
def track_3(): track(11.1, 16.45)

def wheel(at, r=.32, w=.12, rgb=RED):
    x, y, z = at; s = 1 if y > 0 else -1
    paint(tube([(x, y - w / 2, z), (x, y + w / 2, z)], [r, r], 18), "metal", rgb); paint(ring(r, .04, (x, y + s * w * .4, z), (math.pi / 2, 0, 0), 20, 6), "metal", IRON); paint(ball(r * .30, (x, y + s * w * .6, z), (1, .6, 1), 1), "gold", GOLD)
def loco():
    board((2.5, 1.10, .26), (0, 0, .50), rgb=IRON, kind="metal"); board((2.62, 1.22, .10), (0, 0, .66), rgb=RED)
    for x in (.72, 0, -.78):
        for y in (.60, -.60): wheel((x, y, .36), .34, rgb=GOLD if x == 0 else RED)
    paint(tube([(-.40, 0, 1.12), (-.1, 0, 1.14), (.85, 0, 1.14), (1.0, 0, 1.14)], [.46, .50, .50, .46], 18), "metal", TEAL)
    for x in (.02, .42, .82): paint(ring(.505, .04, (x, 0, 1.14), (0, math.pi / 2, 0), 22, 6), "gold", GOLD)
    paint(ball(1, (1.12, 0, 1.18), (.34, .58, .60), 3), "bone", SKULL)      # the face: a grinning clown skull
    for s in (1, -1): paint(ball(1, (1.36, s * .22, 1.32), (.12, .17, .19), 2), "flat", BLACK); lit(ball(.085, (1.45, s * .22, 1.32)), (1, .72, .10)); paint(blob(.24, (.98, s * .56, 1.42), n=2, wonk=.14, seed=s), "fur", (.52, .19, .05)); paint(blob(.17, (1.02, s * .52, 1.68), n=2, wonk=.14, seed=s + 5), "fur", (.52, .19, .05))
    lit(ball(.12, (1.50, 0, 1.14)), (1, .09, .05)); board((.18, .74, .22), (1.34, 0, .88), rgb=BLACK, kind="flat")
    for k in range(6): board((.10, .10, .17), (1.43, -.29 + k * .116, .92 + .02 * abs(k - 2.5)), rgb=(.60, .55, .42), kind="bone", bevel=.2, seed=k)
    for k in range(5): y = -.44 + k * .22; paint(tube([(1.28, y, .62), (1.62, y * .8, .16)], [.05, .05], 6), "metal", RED)
    paint(tube([(1.63, -.44, .14), (1.63, .44, .14)], [.055, .055], 6), "metal", RED)
    paint(lathe([(.17, 0), (.15, .35), (.30, .62), (.33, .72), (.24, .74), (.12, .60)], 14), "metal", IRON).location = (.62, 0, 1.56); paint(ring(.31, .04, (.62, 0, 2.24), n=16, m=6), "gold", GOLD)
    paint(lathe([(0, .26), (.10, .24), (.16, .10), (.20, 0)], 12), "gold", GOLD).location = (.18, 0, 1.62)
    for x in (-.48, -1.16):
        for y in (.50, -.50): board((.12, .12, .95), (x, y, 1.62), rgb=RED)
    board((.85, 1.14, .70), (-.82, 0, 1.05), rgb=RED); board((.06, .80, .30), (-.38, 0, 1.12), rgb=GOLD)
    for i in range(5): y = -.60 + i * .30; paint(chunk((1.12, .30, .13), (-.82, y, 2.14 - .10 * abs(i - 2)), (.30 * (i - 2) * -.5, 0, 0), .12, .02), "wood", CREAM if i % 2 else RED)
    lit(text("GHOST", .30, .05, (-.82, -.60, 1.10), (math.pi / 2, 0, 0)), (.55, 1, .35)); lit(text("GHOST", .30, .05, (-.82, .60, 1.10), (math.pi / 2, 0, math.pi)), (.55, 1, .35))
def skeleton(at, wave=0):
    c = Vector(at); B = lambda o: paint(o, "bone", SKULL)
    B(tube([c, c + Vector((0, 0, .50))], [.045, .04], 6)); [B(ring(.13 - .015 * k, .028, c + Vector((0, 0, .22 + .10 * k)), (0, 0, 0), 12, 5)) for k in range(3)]
    h = c + Vector((.04, 0, .74)); B(ball(1, h, (.20, .19, .20), 2)); B(chunk((.18, .20, .12), h + Vector((.07, 0, -.17)), bevel=.25))
    for s in (1, -1):
        paint(ball(.06, h + Vector((.165, s * .075, .02)), n=1), "flat", BLACK); e = c + Vector((.10, s * .30, .62)); w = c + Vector((.02 + .10 * wave, s * (.36 + .05 * wave), .98))
        B(tube([c + Vector((0, s * .10, .46)), e, w], [.035, .035, .03], 6)); B(ball(.065, w, (1, 1, 1.2), 1))
def cart(rgb, trim, goods):
    board((1.62, 1.04, .20), (0, 0, .40), rgb=IRON, kind="metal")
    for x in (.50, -.50):
        for y in (.55, -.55): wheel((x, y, .28), .27, rgb=trim)
    for s in (1, -1):
        board((1.66, .12, .56), (0, s * .52, .76), rgb=rgb); paint(tube([(-.82, s * .52, 1.06), (0, s * .54, 1.02), (.82, s * .52, 1.10)], [.06, .06, .06], 8), "gold", GOLD); star(.20, (-.10, s * .585, .78), CREAM, .03, (math.pi / 2, 0, 0) if s < 0 else (-math.pi / 2, 0, 0))
    board((.14, 1.06, .62), (.80, 0, .80), rgb=rgb); board((.14, 1.06, 1.05), (-.80, 0, 1.0), rgb=rgb); board((.40, .92, .16), (-.52, 0, .66), rgb=STUFF.leather, kind="leather")
    for s in (1, -1): paint(spike((-.80, s * .40, 1.48), (0, s * .3, 1), .26, .10, n=7), "bone", SKULL)
    paint(tube([(.88, 0, .40), (1.12, 0, .40)], [.05, .05], 6), "metal", IRON); goods()
def cart_a(): cart(PURPLE, GOLD, lambda: (skeleton((-.45, .24, .72), 1), skeleton((-.42, -.24, .72), -.5)))
def cart_b(): cart(TEAL, RED, lambda: (skeleton((-.45, 0, .74), .6), paint(blob(.22, (.30, .1, .74), n=2), "fur", (.30, .16, .08)), paint(blob(.17, (.32, .1, 1.02), n=2), "fur", (.30, .16, .08)), [paint(blob(.06, (.32, .1 + s * .13, 1.17), n=1), "fur", (.30, .16, .08)) for s in (1, -1)]))
def cart_c(): cart(RED, GOLD, lambda: ([lit(ball(.20, (-.30 + .32 * (k % 3), -.22 + .44 * (k % 2), .98 + .05 * (k % 2)), n=2), (.30, .95, .30)) for k in range(5)], paint(blob(.45, (0, 0, .72), (1.3, .85, .5), 2), "gel", GREEN)))

def tunnel(front, side_words, trim, hill):
    """A hump with a mouth at +X; the camera sees it from the side and from above, so roof and sides carry the joke."""
    n = 10; A = [math.pi * i / n for i in range(n + 1)]; W, H = 1.95, 2.75
    def arc(k, x, dz=0): return [Vector((x, k * W * math.cos(a), max(0, k * H * math.sin(a) ** .8) + dz)) for a in A]
    for j in range(6):                                                      # roof boards, front to back
        x0, x1 = .55 - j * .56, .55 - (j + 1) * .56; V = arc(1, x0) + arc(1, x1) + arc(.86, x0) + arc(.86, x1); m = n + 1; F = []
        for i in range(n): F += [(i, i + 1, i + 1 + m, i + m), (i + 2 * m + m, i + 1 + 3 * m, i + 1 + 2 * m, i + 2 * m), (i, i + 2 * m, i + 1 + 2 * m, i + 1), (i + m, i + 1 + m, i + 1 + 3 * m, i + 3 * m)]
        paint(mesh(V, F), "wood", hill[j % 2])
    paint(mesh(arc(.86, -2.2), [tuple(range(n + 1))]), "flat", BLACK); paint(mesh([(.5, -1.6, .02), (.5, 1.6, .02), (-2.3, 1.6, .02), (-2.3, -1.6, .02)], [(0, 1, 2, 3)]), "flat", (.05, .04, .06))
    lipp = arc(1.0, .60); paint(tube(lipp, [.17] * len(lipp), 8), "wood", trim); bulbs([p + Vector((.17, 0, 0)) for p in lipp[1:-1]], PINK if trim == RED else (.45, 1, .35), .08)
    front()
    for s in (1, -1): solid((3.3, .55, 3), (-1.1, s * 1.75, 1.5))
    solid((.4, 3.4, 3), (-2.6, 0, 1.5)); lamp((1.3, 0, 1.6), PINK if trim == RED else (.35, 1, .30), 6, 1)
def heart(at, s, rgb, thick=.25, rot=(0, 0, 0), glow=False):
    q = [(16 * math.sin(t) ** 3 / 17, (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)) / 17) for t in [i * math.tau / 26 for i in range(26)]]; V = [(x, a * s * k, b * s * k) for x, k in ((-thick / 2, .92), (0, 1), (thick / 2, .86)) for a, b in q]; n = 26
    o = mesh(V, [tuple(range(n - 1, -1, -1)), tuple(range(2 * n, 3 * n))] + [(j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i) for j in (0, 1) for i in range(n)]); o.location = at; o.rotation_euler = rot
    return lit(o, rgb) if glow else paint(o, "gel", rgb)
def tunnel_love():
    def front():
        heart((-.55, 0, 3.55), .95, (.46, .07, .10), .55, (0, 0, -math.pi / 2)); heart((-.55, -.30, 3.62), .52, PINK, .12, (0, 0, -math.pi / 2), True)
        paint(tube([(-1.75, .42, 3.05), (.75, -.42, 4.05)], [.06, .06], 7), "wood", GOLD); paint(spike((.70, -.40, 4.03), (1, -.34, .4), .34, .15, n=6), "metal", STUFF.steel)
        for k in range(3): board((.06, .30, .20), (-1.70 + k * .13, .41 - .045 * k, 3.07 + .05 * k), (.8, 0, .2), RED, "cloth")
        board((2.5, .12, .62), (-.95, -2.06, 1.30), rgb=CREAM); lit(text("TUNNEL of LOVE", .37, .05, (-.95, -2.14, 1.30), (math.pi / 2, 0, 0)), PINK)          # the side that looks at the camera (this one is turned 90)
    tunnel(front, "", RED, ((.40, .16, .20), (.47, .38, .32)))
def tunnel_ghost():
    def front():
        c = Vector((-.75, 0, 3.25)); paint(ball(1, c, (.95, .92, .98), 3), "bone", SKULL); board((.7, 1.15, .42), c + Vector((.50, 0, -.80)), rgb=SKULL, kind="bone", bevel=.25)
        for k in range(5): board((.10, .16, .22), c + Vector((.86, -.40 + k * .20, -.68)), rgb=(.60, .55, .42), kind="bone", seed=k)
        for s in (1, -1): paint(ball(1, c + Vector((.76, s * .36, .10)), (.24, .27, .28), 2), "flat", BLACK); lit(ball(.13, c + Vector((.92, s * .36, .10))), (1, .20, .05)); paint(ball(1, c + Vector((.10, s * .86, .12)), (.26, .16, .28), 2), "flat", BLACK) if s > 0 else None; lit(ball(.12, c + Vector((.12, s * .98, .12))), (1, .20, .05)) if s > 0 else None
        paint(ball(1, c + Vector((.92, 0, -.24)), (.10, .11, .15), 1), "flat", BLACK)
        for s in (1, -1): paint(spike(c + Vector((-.05, s * .62, .62)), (0, s * .8, 1), .75, .22, (0, -s * .35, .2), 9), "bone", STUFF.horn)
        board((2.5, .12, .62), (-.95, 2.06, 1.30), rgb=PURPLE); lit(text("GHOST TRAIN", .42, .05, (-.95, 2.14, 1.30), (math.pi / 2, 0, math.pi)), (.55, 1, .35))
    tunnel(front, "", PURPLE, ((.13, .11, .17), (.19, .13, .24)))
def signal():                                                               # crossing sign: two red lamps take turns while the train is coming
    paint(tube([(0, 0, 0), (0, 0, 2.5)], [.075, .06], 8), "wood", CREAM); paint(disc(.24, .16), "stone", STUFF.stone)
    for a in (.55, -.55): board((.05, 1.35, .22), (.09, 0, 2.18), (a, 0, 0), CREAM if a > 0 else RED)
    board((.10, 1.02, .30), (.08, 0, 1.55), rgb=BLACK, kind="metal"); solid((.3, .3, 2.5), (0, 0, 1.25))
    for s in (1, -1): paint(ring(.13, .03, (.16, s * .33, 1.55), (0, math.pi / 2, 0), 14, 5), "metal", IRON)
def signal_l(): lit(ball(.125, (.17, .33, 1.55), (.6, 1, 1)), (1, .06, .03))
def signal_r(): lit(ball(.125, (.17, -.33, 1.55), (.6, 1, 1)), (1, .06, .03))

def cannon():                                                               # carriage only; the barrel is its own model so that it can kick
    for s in (1, -1):
        paint(ring(.72, .10, (.10, s * .82, .78), (math.pi / 2, 0, 0), 24, 7), "wood", RED); paint(tube([(.10, s * .70, .78), (.10, s * .98, .78)], [.20, .17], 12), "gold", GOLD)
        for k in range(8): a = k * math.pi / 4; paint(tube([(.10, s * .82, .78), (.10 + .70 * math.cos(a), s * .82, .78 + .70 * math.sin(a))], [.05, .045], 6), "wood", CREAM)
        board((2.3, .16, .34), (-.35, s * .52, .72), (0, .16, 0), WOOD, seed=s); board((.5, .16, .55), (.12, s * .52, 1.0), rgb=WOOD)
    for x in (-1.1, -.5): board((.16, 1.2, .16), (x, 0, .58), rgb=WOOD)
    solid((2.0, 1.9, 2), (.1, 0, 1))
    board((.10, 1.75, .62), (-.1, -1.55, 1.42), (0, 0, -math.pi / 2 + .25), CREAM); paint(tube([(-.75, -1.70, 0), (-.75, -1.70, 1.5)], [.05, .05], 6), "wood", WOOD); paint(tube([(.55, -1.38, 0), (.55, -1.38, 1.5)], [.05, .05], 6), "wood", WOOD)
    lamp((.4, -1.8, 2.2), WARM, 5, .9)
def cannon_sign():                                                          # letters that face the camera when the cannon points to the right
    lit(text("HUMAN", .27, .05, (-.055, -1.62, 1.56), (math.pi / 2, 0, .25)), WARM); lit(text("CANNONBALL", .23, .05, (-.055, -1.62, 1.28), (math.pi / 2, 0, .25)), PINK)
def cannon_barrel():                                                        # origin at the trunnion, pointing along +X; Lua tilts it
    n = 7
    for i in range(n): a, b = -.95 + i * .42, -.95 + (i + 1) * .42; r = lambda x: .52 - .035 * (x + .95); paint(tube([(a, 0, 0), (b, 0, 0)], [r(a), r(b)], 20, False), "metal", RED if i % 2 else CREAM)
    for x, r in ((-.95, .55), (.30, .52), (1.98, .47)): paint(ring(r, .075, (x, 0, 0), (0, math.pi / 2, 0), 24, 8), "gold", GOLD)
    paint(ball(1, (-1.0, 0, 0), (.30, .50, .50), 3), "metal", RED); paint(ball(.15, (-1.36, 0, 0)), "gold", GOLD); o = lathe([(0, 0), (.38, 0)], 20); o.location = (1.93, 0, 0); o.rotation_euler = (0, math.pi / 2, 0); paint(o, "flat", BLACK)
    for s in (1, -1): paint(tube([(0, s * .45, 0), (0, s * .72, 0)], [.13, .13], 10), "gold", GOLD); star(.24, (.62, s * .50, 0), GOLD, .05, (math.pi / 2, 0, 0) if s < 0 else (-math.pi / 2, 0, 0))
    paint(tube([(-.95, 0, .52), (-1.05, 0, .72), (-1.2, .05, .80)], [.025, .025, .02], 5), "cloth", CREAM)

def gallery():                                                              # shoot the ducks. The front is open to the high camera
    W = 5.0; board((1.75, W, .95), (-.10, 0, .48), rgb=RED); board((.36, W + .2, .10), (.86, 0, .98), rgb=WOOD)
    for i in range(7): board((.05, .34, .72), (.80, -2.16 + i * .72, .46), rgb=CREAM if i % 2 else TEAL)
    def waves(x, z, amp, rgb, phase):
        n = 40; V = []
        for i in range(n + 1): y = -W / 2 + .15 + (W - .3) * i / n; h = z + amp * abs(math.sin((y + phase) * 3.6)); V += [(x, y, z - .5), (x, y, h), (x - .10, y, h), (x - .10, y, z - .5)]
        paint(mesh(V, [(i * 4 + k, i * 4 + 4 + k, i * 4 + 5 + k, i * 4 + 1 + k) for i in range(n) for k in range(3)] + [(0, 1, 2, 3), (4 * n + 3, 4 * n + 2, 4 * n + 1, 4 * n)]), "wood", rgb)
    waves(.42, 1.16, .16, (.10, .27, .36), 0); waves(-.22, 1.62, .16, (.07, .19, .29), .4); board((.55, W - .2, .62), (-.62, 0, 1.22), rgb=(.06, .12, .18))
    board((.12, W, 2.6), (-.92, 0, 1.45), rgb=(.09, .10, .19)); [star(.13 + .05 * (k % 3), (-.85, -2.0 + k * .57, 2.05 + .20 * ((k * 5) % 3)), CREAM, .03, (0, math.pi / 2, 0)) for k in range(8)]
    for s in (1, -1): board((1.80, .16, 1.75), (-.08, s * (W / 2 + .02), 1.35), rgb=RED); paint(lathe([(0, .5), (.06, .4), (.16, .16), (.13, 0), (0, 0)], 12), "gold", GOLD).location = (.70, s * (W / 2), 2.22)
    board((.16, 3.5, .85), (-.80, 0, 3.05), rgb=TEAL); lit(text("DUCK HUNT", .56, .07, (-.68, 0, 3.05)), WARM); [paint(tube([(-.92, s * 1.6, 2.4), (-.92, s * 1.6, 3.3)], [.07, .07], 6), "wood", WOOD) for s in (1, -1)]
    board((.12, 3.5, .24), (.96, 0, .72), rgb=BLACK); [paint(ring(.105, .022, (1.02, -1.53 + k * .34, .72), (0, math.pi / 2, 0), 12, 5), "metal", IRON) for k in range(10)]
    for k in range(3): paint(tube([(.75, -1.3 + k * 1.3, 1.09), (1.22, -1.25 + k * 1.3, 1.13)], [.05, .035], 7), "metal", IRON); board((.34, .07, .15), (.60, -1.32 + k * 1.3, 1.07), rgb=WOOD)
    solid((2.1, W + .2, 3), (0, 0, 1.5)); lamp((1.7, 0, 2.5), WARM, 7, 1.2)
def duck():                                                                 # rubber duck, swims along +X
    Y = (.60, .43, .07); paint(blob(.27, (0, 0, .20), (1.25, .92, .80), 3, .03), "gel", Y); paint(spike((-.26, 0, .26), (-1, 0, .75), .24, .13, n=8), "gel", Y); paint(blob(.185, (.17, 0, .50), n=3, wonk=.02), "gel", Y)
    for s in (1, -1): paint(ball(1, (-.02, s * .235, .24), (.17, .06, .11), 2), "gel", (.50, .33, .05)); paint(ball(.045, (.29, s * .10, .56), n=1), "flat", BLACK)
    for z, k in ((.475, 1), (.435, .8)): paint(ball(1, (.375, 0, z), (.12 * k, .10, .032), 2), "gel", (.55, .17, .04))
def duck_target():                                                          # the duck in the gallery: a target on its side
    duck(); 
    for r, c, x in ((.16, CREAM, .255), (.10, RED, .272), (.045, CREAM, .288)): o = disc(r, .025, (0, -x, .22), 16); o.rotation_euler = (math.pi / 2, 0, 0); paint(o, "wood", c)
def bulb(): lit(ball(.095, (0, 0, 0), n=2), (1, .72, .12))

def pond():
    R = 1.75
    for i in range(20): a, b = i * math.tau / 20, (i + 1) * math.tau / 20; paint(wedge([(R, 0), (R * 1.02, .42), (R * .99, .52), (R * .90, .50), (R * .88, .30)], a, b, .06), "wood", RED if i % 2 else CREAM)
    paint(disc(R * .90, .30, (0, 0, .02), 32), "gel", (.055, .15, .20)); [paint(ring(r, .02, (x, y, .325), n=26, m=4), "gel", (.12, .28, .33)) for r, x, y in ((.40, .5, .3), (.62, .5, .3), (.35, -.7, -.5))]
    paint(spike((.45, .35, .28), (-.25, 0, 1), .62, .24, (-.55, 0, 0), 8), "skin", (.18, .21, .24)).scale = (1, .45, 1)          # that is not a duck
    paint(tube([(-1.2, 1.75, 0), (-1.2, 1.75, 1.35)], [.05, .05], 6), "wood", WOOD); board((.09, 1.25, .46), (-1.13, 1.75, 1.45), (0, 0, .15), TEAL); lit(text("DUCK POND", .20, .04, (-1.07, 1.75, 1.53), (math.pi / 2, 0, math.pi / 2 + .15)), WARM); paint(text("mostly ducks", .15, .03, (-1.07, 1.75, 1.34), (math.pi / 2, 0, math.pi / 2 + .15)), "flat", CREAM)
    solid((3.3, 1.45, 1), (0, 0, .5)); solid((3.3, 1.45, 1), (0, 0, .5), 90); solid((3.3, 1.45, 1), (0, 0, .5), 45); solid((3.3, 1.45, 1), (0, 0, .5), 135)
def pond_ducks():
    for k in range(5):
        before = set(bpy.context.scene.objects); duck(); a = k * math.tau / 5 + .2 * (k % 2); M = Matrix.Translation(P(1.12 + .12 * (k % 2), a, .24)) @ Matrix.Rotation(a + math.pi / 2, 4, "Z") @ Matrix.Scale(.86, 4)
        bpy.context.view_layer.update()
        for o in set(bpy.context.scene.objects) - before: o.matrix_world = M @ o.matrix_world

def stage():                                                                # the steam organ on its little stage
    board((2.3, 4.3, .46), (0, 0, .23), rgb=WOOD); [board((.06, .50, .36), (1.17, -1.85 + k * .616, .22), rgb=RED if k % 2 else CREAM) for k in range(7)]; board((.7, 1.1, .22), (1.35, 0, .11), rgb=WOOD)
    board((.16, 4.4, 2.9), (-1.0, 0, 1.45), rgb=PURPLE)
    for s in (1, -1):
        for k in range(3): paint(tube([(-.80, s * (1.45 + k * .27), 2.75), (-.78, s * (1.50 + k * .27), 1.6), (-.76, s * (1.42 + k * .27), .5)], [.16, .13, .17], 8), "cloth", RED)
    board((.95, 2.1, .85), (-.35, 0, .88), rgb=RED); board((.42, 1.75, .12), (.25, 0, 1.20), rgb=CREAM, kind="bone"); [board((.24, .055, .05), (.20, -.70 + k * .155, 1.28), rgb=BLACK, kind="flat") for k in range(10)]
    board((.12, 1.9, .55), (.10, 0, .75), rgb=GOLD)
    for k in range(9): h = 1.15 - .17 * abs(k - 4) + .1 * (k % 2); y = -.88 + k * .22; paint(tube([(-.42, y, 1.25), (-.42, y, 1.55), (-.42, y, 1.5 + h), (-.42, y, 1.56 + h)], [.05, .10, .10, .125], 10), "gold", (.42, .27, .07)); board((.04, .08, .12), (-.315, y, 1.72), rgb=BLACK, kind="flat")
    for s in (1, -1): paint(blob(.20, (-.30, s * 1.24, .72), (1, 1, 1.1), 2), "metal", TEAL); paint(tube([(-.30, s * 1.24, .9), (-.30, s * 1.24, 1.5), (-.15, s * 1.24, 1.75)], [.07, .07, .16], 10), "gold", GOLD)
    board((.18, 3.4, .80), (-.92, 0, 3.15), rgb=TEAL); lit(text("SHOWTIME", .58, .07, (-.79, 0, 3.15)), PINK); bulbs([(-.80, -1.66 + k * .3, z) for z in (2.78, 3.52) for k in range(12)], WARM, .06)
    solid((2.4, 4.3, 3), (0, 0, 1.5)); lamp((1.9, 1.3, 2.4), PINK, 6, 1); lamp((1.9, -1.3, 2.4), WARM, 6, 1)

def cage_wagon(sign, eyes, floor):
    board((3.0, 1.5, .22), (0, 0, .78), rgb=RED); board((3.1, 1.6, .20), (0, 0, 2.28), rgb=TEAL); board((3.3, 1.0, .14), (0, 0, 2.43), rgb=CREAM); board((3.0, .10, 1.4), (0, .70, 1.55), rgb=(.08, .07, .10))
    for x in (1.42, -1.42): board((.16, 1.5, 1.45), (x, 0, 1.56), rgb=RED)
    for k in range(11): paint(tube([(-1.28 + k * .256, -.70, .88), (-1.28 + k * .256, -.70, 2.2)], [.035, .035], 6), "metal", GOLD if k % 5 == 0 else IRON)
    for x in (.95, -.95):
        for y in (.72, -.72): paint(ring(.40, .08, (x, y, .45), (math.pi / 2, 0, 0), 20, 6), "wood", GOLD); [paint(tube([(x, y, .45), (x + .38 * math.cos(k * .785), y, .45 + .38 * math.sin(k * .785))], [.03, .03], 5), "wood", RED) for k in range(8)]
    board((2.2, .10, .42), (0, -.83, 2.42), rgb=PURPLE); lit(text(sign, .30, .05, (0, -.90, 2.42), (math.pi / 2, 0, 0)), WARM)
    for x, z, r, c in eyes: lit(ball(r, (x, .10, z), n=1), c)
    floor(); solid((3.1, 1.6, 2.6), (0, 0, 1.3))
def cage():
    def floor(): paint(blob(.42, (-.55, .25, 1.12), (1.5, .8, .8), 3, .1), "fur", (.20, .13, .07)); [paint(tube([(x, -.35, .93), (x + .28, -.2, .95)], [.035, .035], 6), "bone", SKULL) for x in (.2, .75, -.2)]; paint(blob(.14, (.55, -.25, .98), n=2), "bone", SKULL)
    cage_wagon("LION. SORT OF.", ((-.28, 1.38, .06, (1, .7, .1)), (-.08, 1.38, .06, (1, .7, .1))), floor)
def cage_b():
    def floor(): [paint(tube([(-.95 + k * .5, .5, 1.0), (-.95 + k * .5, .1, 1.55), (-.90 + k * .5, -.85, 1.42)], [.07, .06, .05], 7), "skin", SKIN.green) for k in range(4)]; [paint(blob(.09, (-.90 + k * .5, -.92, 1.42), n=2), "skin", SKIN.green) for k in range(4)]
    cage_wagon("PETTING ZOO", [(x + d, z, .055, (1, .75, .12)) for x, z in ((-.85, 1.7), (-.1, 1.85), (.65, 1.65)) for d in (0, .17)], floor)

def poster(words, art, rays=(RED, CREAM), w=2.9, h=2.5, lampc=WARM):
    for s in (1, -1): paint(tube([(-.08, s * (w / 2 - .2), 0), (-.08, s * (w / 2 - .2), .9 + h)], [.09, .08], 8), "wood", WOOD)
    z0 = .75; mid = Vector((.05, 0, z0 + h * .54)); n = 16; e = lambda a: min(w / 2 / max(abs(math.cos(a)), 1e-4), (h / 2) / max(abs(math.sin(a)), 1e-4))
    for i in range(n):
        a, b = i * math.tau / n, (i + 1) * math.tau / n; m = (a + b) / 2; c = Vector((.05, 0, z0 + h / 2)); K = [a, m, b]
        q = [c] + [c + Vector((0, e(k) * math.cos(k), e(k) * math.sin(k))) for k in K]; paint(mesh(q + [p - Vector((.09, 0, 0)) for p in q], [(0, 1, 2, 3), (7, 6, 5, 4), (1, 5, 6, 2), (2, 6, 7, 3)]), "wood", rays[i % 2])
    for s in (1, -1): board((.14, .14, h + .1), (.07, s * w / 2, z0 + h / 2), rgb=GOLD); board((.14, w + .2, .14), (.07, 0, z0 + h / 2 + s * h / 2), rgb=GOLD)
    art(mid); solid((.35, w, 3), (0, 0, 1.5)); lamp((1.5, 0, 3.0), lampc, 4.5, .9)
    for i, (t, y, z, s, c) in enumerate(words): board((.06, s * len(t) * .68 + .15, s * 1.12), (.12, y, z0 + z), rgb=BLACK if c != BLACK else CREAM, seed=i); lit(text(t, s, .05, (.17, y, z0 + z)), c) if c in (WARM, PINK, BLUE) else paint(text(t, s, .05, (.17, y, z0 + z)), "flat", c)
def zface(c, r, rgb=SKIN.green):
    paint(ball(1, c, (.16, r, r * 1.08), 3), "skin", rgb)
    for s in (1, -1): paint(ball(1, c + Vector((.13, s * r * .40, r * .15)), (.07, r * .30, r * .32), 2), "eye", EYE.yellow[1], glow=EYE.yellow[0]); paint(ball(.05 * r / .5, c + Vector((.20, s * r * .34, r * .15)), n=1), "flat", BLACK)
    board((.08, r * .95, r * .34), c + Vector((.12, 0, -r * .52)), rgb=(.14, .03, .04), kind="flat", bevel=.3); [board((.05, r * .15, r * .17), c + Vector((.17, -r * .33 + k * r * .22, -r * (.42 if k % 2 else .60))), rgb=STUFF.tooth, kind="bone", seed=k) for k in range(4)]
def poster_a():
    def art(m): zface(m + Vector((.05, 0, -.05)), .55); paint(tube([m + Vector((.10, -.72, .42)), m + Vector((.10, .72, .42))], [.07, .07], 8), "silk", BLACK); board((.18, .85, .62), m + Vector((.10, 0, .74)), rgb=BLACK, kind="silk"); board((.20, .88, .14), m + Vector((.10, 0, .50)), rgb=RED); [paint(tube([m + Vector((.20, 0, -.16)), m + Vector((.22, s * .28, -.22)), m + Vector((.20, s * .48, -.05))], [.05, .06, .02], 7), "hair", (.10, .07, .06)) for s in (1, -1)]
    poster((("THE GREAT ZOMBINI", 0, .28, .215, WARM),), art, (PURPLE, (.42, .37, .27)))
def poster_b():
    def art(m):
        zface(m + Vector((.05, 0, .18)), .40, SKIN.teal); board((.14, 1.15, .62), m + Vector((.05, 0, -.52)), rgb=SKIN.teal, kind="skin", bevel=.3); board((.16, .42, .60), m + Vector((.08, 0, -.55)), rgb=(.12, .10, .13), kind="cloth", bevel=.2)
        for s in (1, -1): paint(tube([m + Vector((.08, s * .55, -.35)), m + Vector((.08, s * .92, .05)), m + Vector((.08, s * .85, .66))], [.17, .15, .11], 9), "skin", SKIN.teal); paint(ball(1, m + Vector((.10, s * 1.15, .72)), (.15, .24, .30), 3), "metal", IRON)
        paint(tube([m + Vector((.12, -1.2, .72)), m + Vector((.12, 1.2, .72))], [.05, .05], 8), "metal", STUFF.steel)
    poster((("STRONGEST CORPSE ALIVE", 0, .26, .165, WARM),), art, (RED, (.46, .40, .28)))
def poster_c():
    def art(m): board((.16, .80, .60), m + Vector((.05, 0, -.42)), rgb=(.13, .19, .24), kind="cloth", bevel=.3); paint(tube([m + Vector((.12, 0, -.15)), m + Vector((.12, 0, .02))], [.15, .13], 9), "skin", SKIN.pale); paint(ball(1, m + Vector((.12, 0, .04)), (.10, .12, .05), 2), "gel", (.40, .04, .05)); [paint(tube([m + Vector((.10, s * .38, -.25)), m + Vector((.12, s * .72, -.05)), m + Vector((.12, s * .62, .38))], [.12, .10, .08], 8), "cloth", (.13, .19, .24)) for s in (1, -1)]; [paint(blob(.11, m + Vector((.12, s * .62, .46)), n=2), "skin", SKIN.pale) for s in (1, -1)]
    poster((("THE HEADLESS MAN", 0, 2.22, .21, PINK), ("HE CAN'T SEE YOU", 0, .27, .21, WARM)), art, (TEAL, (.44, .40, .30)))
def poster_d():
    def art(m):
        paint(ball(1, m, (.16, .60, .66), 3), "bone", (.55, .47, .38)); lit(ball(.15, m + Vector((.18, 0, -.02))), (1, .08, .05)); [paint(blob(.30, m + Vector((.02, s * .66, .28)), n=2, wonk=.14, seed=s), "fur", (.50, .17, .04)) for s in (1, -1)]; [paint(ball(1, m + Vector((.13, s * .24, .22)), (.06, .13, .17), 2), "flat", BLACK) for s in (1, -1)]
        paint(tube([m + Vector((.15, .40 * math.cos(a), -.15 + .32 * math.sin(a))) for a in [math.pi * (1.08 + .84 * k / 10) for k in range(11)]], [.06] * 11, 8), "gel", (.46, .05, .06))
    poster((("SEND IN", 0, 2.22, .26, WARM), ("MORE CLOWNS", 0, .27, .26, PINK)), art, ((.40, .26, .07), (.10, .21, .25)))
def dead_sign():                                                            # YOU MUST BE THIS DEAD TO RIDE
    paint(tube([(0, 0, 0), (0, 0, 1.9)], [.07, .06], 8), "wood", WOOD); paint(disc(.28, .12), "stone", STUFF.stone); board((.09, 1.15, .92), (.06, 0, 1.62), rgb=CREAM)
    for k, (t, s) in enumerate((("YOU MUST BE", .17), ("THIS DEAD", .22), ("TO RIDE", .19))): paint(text(t, s, .03, (.125, 0, 1.88 - .26 * k)), "flat", RED if k == 1 else BLACK)
    paint(tube([(.10, .2, 1.08), (.12, .62, 1.05), (.12, .85, 1.12)], [.07, .06, .055], 7), "skin", SKIN.green); paint(blob(.12, (.12, .95, 1.13), (1, 1.2, .6), 2), "skin", SKIN.green); solid((.3, .5, 1.6), (0, 0, .8))

def rope():                                                                 # 2 units of velvet rope between two brass posts, along Y
    for s in (1, -1): paint(lathe([(0, 0), (.20, 0), (.18, .06), (.05, .10), (.045, .92), (.09, .96), (.07, 1.05), (0, 1.08)], 12), "gold", GOLD).location = (0, s * .95, 0)
    paint(tube([(0, -.93 + 1.86 * i / 10, .90 - .30 * (1 - ((i - 5) / 5) ** 2)) for i in range(11)], [.06] * 11, 8), "cloth", (.36, .05, .07)); solid((.18, 2.0, 1), (0, 0, .5))
def planks():
    r = random.Random(3)
    for k in range(5): board((2.1 + r.uniform(-.25, .25), .34, .07), (r.uniform(-.1, .1), -.76 + k * .38, .05 + .012 * (k % 2)), (0, r.uniform(-.015, .015), r.uniform(-.06, .06)), (.27, .18, .10) if k % 2 else (.21, .14, .08), bevel=.12, seed=k)
    for x in (.7, -.7): [paint(ball(.03, (x, -.76 + k * .38, .095), n=1), "metal", IRON) for k in range(5)]
def arena():                                                                # rim of the bumper car floor, 15 x 10 m; the floor itself is painted on the ground
    n = 40; X, Y = 5.0, 7.5; pts = []
    for k in range(48): a = k * math.tau / 48; c, s = math.cos(a), math.sin(a); e = .28; pts.append(Vector((X * math.copysign(abs(c) ** e, c), Y * math.copysign(abs(s) ** e, s), .17)))
    for k in range(48): paint(tube([pts[k], pts[(k + 1) % 48]], [.17, .17], 8), "metal", RED if k % 2 else CREAM)
    for x, y in ((X, Y), (X, -Y), (-X, Y), (-X, -Y)):
        for k in range(3): paint(ring(.36, .14, (x * .97, y * .97, .14 + k * .26), (0, 0, k), 16, 7), "leather", (.10, .095, .11))
    lamp((0, 3.6, 3.2), WARM, 8, .8); lamp((0, -3.6, 3.2), BLUE, 8, .8)
def arena_sign():
    board((.16, 4.6, .78), (0, 0, 3.55), rgb=PURPLE); lit(text("BUMPER CARS", .56, .07, (.12, 0, 3.55)), BLUE); bulbs([(.10, -2.2 + k * .4, z) for z in (3.20, 3.92) for k in range(12)], WARM, .055)
def bumper(rgb, trim, driver, num):
    """Bumper car, 1.6 long: fat rubber ring, tub, seat, pole with a flag."""
    pts = [Vector((.80 * math.copysign(abs(math.cos(a)) ** .75, math.cos(a)), .60 * math.copysign(abs(math.sin(a)) ** .75, math.sin(a)), .26)) for a in [k * math.tau / 24 for k in range(24)]]
    for k in range(24): paint(tube([pts[k], pts[(k + 1) % 24]], [.13, .13], 8, False), "leather", (.10, .095, .115))
    paint(chunk((1.42, 1.02, .40), (0, 0, .34), bevel=.35, wonk=.02), "metal", rgb); paint(ball(1, (.42, 0, .50), (.36, .46, .26), 3), "metal", rgb); paint(chunk((.52, .96, .44), (-.46, 0, .62), bevel=.3, wonk=.02), "metal", rgb); board((.40, .66, .14), (-.12, 0, .50), rgb=STUFF.leather, kind="leather")
    board((.18, .80, .10), (.66, 0, .40), rgb=trim, kind="gold" if trim == GOLD else "wood"); board((.50, .18, .04), (.44, 0, .755), (0, .10, 0), trim)
    for s in (1, -1): lit(ball(.10, (.72, s * .30, .50), (.7, 1, 1)), (1, .82, .45))
    paint(text(num, .34, .04, (-.725, 0, .66), (math.pi / 2, 0, -math.pi / 2)), "flat", CREAM)
    paint(tube([(-.62, 0, .80), (-.66, 0, 1.75)], [.035, .03], 6), "metal", IRON); lit(ball(.07, (-.66, 0, 1.80), n=1), (.45, .75, 1)); paint(ring(.15, .03, (.14, 0, .82), (0, -.7, 0), 14, 6), "leather", BLACK); driver()
def bumper_a(): bumper(RED, CREAM, lambda: skeleton((-.16, 0, .56), .8), "13")
def bumper_b(): bumper(TEAL, GOLD, lambda: (paint(blob(.24, (-.14, 0, .72), n=2), "fur", (.33, .18, .08)), paint(blob(.21, (-.12, 0, 1.06), n=2), "fur", (.33, .18, .08)), [paint(blob(.08, (-.14, s * .17, 1.23), n=1), "fur", (.33, .18, .08)) for s in (1, -1)], [paint(ball(.035, (.08, s * .08, 1.10), n=1), "flat", BLACK) for s in (1, -1)], paint(ball(1, (.09, 0, 1.0), (.05, .08, .06), 1), "fur", (.48, .34, .20))), "7")
def bumper_c(): bumper(PURPLE, CREAM, lambda: None, "0")
def bumper_d(): bumper((.40, .24, .06), RED, lambda: (paint(chunk((.34, .44, .42), (-.14, 0, .74), bevel=.3), "cloth", CLOTH.navy), paint(blob(.23, (-.12, 0, 1.12), (1, 1, 1.05), 3), "skin", SKIN.green), [eyeball(.075, (.06, s * .09, 1.16), (1, s * .1, .1)) for s in (1, -1)], [paint(tube([(-.12, s * .2, .85), (.12, s * .14, .84)], [.07, .055], 7), "skin", SKIN.green) for s in (1, -1)]), "666")

def strength():                                                             # the high striker, taller than before; bell and puck are their own models
    board((1.0, 1.1, .24), (0, 0, .12), rgb=RED); board((.30, .62, 4.3), (-.2, 0, 2.3), rgb=CREAM); board((.10, .16, 3.7), (-.03, 0, 2.15), rgb=BLACK, kind="metal")
    for k, c in enumerate((TEAL, TEAL, TEAL, GOLD, GOLD, RED, RED)): [board((.04, .17, .22), (-.05, s * .20, .75 + k * .47), rgb=c) for s in (1, -1)]
    board((.36, .95, .52), (-.2, 0, 4.60), rgb=TEAL); lit(text("STRONG?", .23, .05, (.0, 0, 4.60)), WARM); [paint(tube([(-.2, s * .30, .2), (-.55, s * .75, .06)], [.06, .05], 6), "wood", WOOD) for s in (1, -1)]
    bulbs([(-.03, s * .36, .8 + k * .6) for s in (1, -1) for k in range(6)], WARM, .055); solid((.9, 1.0, 4), (-.1, 0, 2)); lamp((.9, 0, 2.6), WARM, 5, 1)
def bell(): paint(lathe([(0, .34), (.12, .33), (.20, .22), (.30, .05), (.34, 0), (.28, .02), (0, .2)], 18), "gold", GOLD); paint(ball(.08, (0, 0, -.02)), "metal", IRON); lit(ball(.07, (0, 0, .40)), PINK)
def puck(): paint(chunk((.16, .34, .16), bevel=.3), "metal", RED)
def mallet():                                                               # swings around the end of its handle (origin), head at +X
    paint(tube([(0, 0, 0), (1.35, 0, 0)], [.055, .05], 8), "wood", WOOD); paint(tube([(1.35, 0, -.42), (1.35, 0, -.36), (1.35, 0, .36), (1.35, 0, .42)], [.25, .30, .30, .25], 14), "wood", (.42, .27, .08)); [paint(ring(.30, .035, (1.35, 0, s * .27), n=16, m=6), "metal", IRON) for s in (1, -1)]

def rocket_rack():                                                          # shoot the bullseye: the rockets go
    board((1.0, 1.5, .55), (0, 0, .28), rgb=(.30, .08, .06)); board((1.06, 1.56, .10), (0, 0, .56), rgb=WOOD); board((.05, 1.15, .34), (.53, 0, .29), rgb=CREAM); paint(text("DANGER", .24, .03, (.565, 0, .29)), "flat", RED)
    for y in (-.45, 0, .45): paint(tube([(-.10, y, .58), (-.10, y, .86)], [.17, .17], 12, True), "metal", IRON)
    solid((1.0, 1.5, 1.2), (0, 0, .6))
def rocket(rgb=RED, tip=CREAM):                                             # stands up; origin at its tail
    paint(tube([(0, 0, .02), (0, 0, .68)], [.125, .125], 12), "wood", rgb); paint(tube([(0, 0, .30), (0, 0, .42)], [.132, .132], 12), "wood", tip); paint(lathe([(.18, 0), (.10, .20), (0, .36)], 12), "wood", tip).location = (0, 0, .68)
    for k in range(3): a = k * math.tau / 3; board((.16, .035, .24), P(.17, a, .12), (0, 0, a), tip)
    paint(tube([(.10, .08, .3), (.10, .08, -.5)], [.02, .02], 5), "wood", WOOD)
def rocket_a(): rocket()
def rocket_b(): rocket(TEAL, GOLD)
def rocket_c(): rocket(PURPLE, CREAM)

def tongue():                                                               # the funhouse rolls it out: 1 unit long here, Lua stretches it along X
    n = 10; V = []
    for i in range(n + 1): x = i / n; w = .55 * (1 - .10 * x) * (1 if i < n - 1 else .75 if i == n - 1 else .35); V += [(x, -w, .10), (x, -w * .4, .17), (x, 0, .13), (x, w * .4, .17), (x, w, .10), (x, w * .9, .01), (x, -w * .9, .01)]
    m = 7; paint(mesh(V, [(i * m + k, i * m + (k + 1) % m, (i + 1) * m + (k + 1) % m, (i + 1) * m + k) for i in range(n) for k in range(m)] + [tuple(range(m)), tuple(n * m + k for k in range(m - 1, -1, -1))]), "gel", (.44, .10, .12), sharp=180)
def fun_eyes(): [lit(ball(.20, (.60, s * .47, 2.37), (.6, 1, 1)), (1, .12, .04)) for s in (1, -1)]
def barbell():
    paint(tube([(0, -.75, 0), (0, .75, 0)], [.05, .05], 8), "metal", STUFF.steel); [paint(ball(.30, (0, s * .72, 0), n=3), "metal", IRON) for s in (1, -1)]; [paint(text("1 TON", .17, .02, (.29, s * .72, 0)), "flat", CREAM) for s in (1, -1)]
def pole(): _pole(False)
def pole_lit(): _pole(True)
def _pole(real):
    for k in range(6): paint(tube([(0, 0, k * .52), (0, 0, (k + 1) * .52)], [.09, .09], 10), "wood", RED if k % 2 else CREAM)
    lit(ball(.17, (0, 0, 3.22)), WARM); paint(lathe([(0, 0), (.26, 0), (.22, .16), (0, .17)], 12), "stone", STUFF.stone); solid((.3, .3, 3), (0, 0, 1.5))
    if real: lamp((0, 0, 3.0), WARM, 7.5, 1.1)
# ------------------------------------------------------------------------------------------------ the Wheel: rails that go round
RAIL_R, RAIL_N = 33.1, 24                                                   # radius of the ring in units (6.62 tiles), pieces in a full circle; the same in layout.lua
def rail_arc():
    """One of 24 pieces of the round track. Origin in the middle of the piece, +X points away from the middle of the wheel."""
    r = random.Random(5); half = math.pi / RAIL_N; at = lambda a, side, z: (RAIL_R * math.cos(a) - RAIL_R + side * math.cos(a), (RAIL_R + side) * math.sin(a), z)
    for s in (.48, -.48):
        n = 8; V = [at(-half * 1.004 + 2.008 * half * i / n, s + d, z) for i in range(n + 1) for d, z in ((-.055, .02), (-.045, .15), (.045, .15), (.055, .02))]
        paint(mesh(V, [(i * 4 + k, i * 4 + k + 1, i * 4 + k + 5, i * 4 + k + 4) for i in range(n) for k in range(3)]), "metal", (.27, .23, .22))
    for k in range(14): a = -half + (k + .5) * 2 * half / 14; board((1.45 + r.uniform(-.1, .12), .27, .09), at(a, 0, .035), (0, 0, a + r.uniform(-.03, .03)), (.21, .135, .075) if r.random() < .7 else (.27, .18, .10), bevel=.02, seed=k)
# ------------------------------------------------------------------------------------------------ the Wheel: what turns, bites and pops
def disc_rim():                                                             # brass cups around the turning disc; the bulbs are two models that take turns
    paint(ring(8.68, .085, (0, 0, .05), n=72, m=6), "gold", (.34, .22, .07))
    for k in range(32): paint(lathe([(0, 0), (.20, 0), (.16, .08), (0, .09)], 8), "gold", GOLD).location = P(8.38, k * math.tau / 32, .01)
def _lamps(odd, rgb): [lit(ball(.135, P(8.38, (2 * k + odd) * math.tau / 32, .13), n=2), rgb) for k in range(16)]
def disc_lamps_a(): _lamps(0, WARM)
def disc_lamps_b(): _lamps(1, PINK)
def paw():                                                                  # the thing in the cage: one arm, shoulder at the origin, reaching along +X
    fur = (.22, .14, .075); paint(tube([(-.3, 0, 0), (.4, .02, .05), (1.0, -.02, .06), (1.5, 0, 0)], [.20, .24, .22, .26], 10), "fur", fur); paint(blob(.36, (1.75, 0, -.02), (1.1, 1.15, .8), 3, .06), "fur", fur)
    for y in (-.28, -.10, .10, .28): paint(blob(.13, (2.04, y, -.02), n=2), "fur", (.26, .17, .09)); paint(spike((2.12, y * 1.1, .02), (1, y * .3, -.35), .40, .085), "bone", SKULL)
    paint(ring(.25, .05, (.35, .02, .05), (0, math.pi / 2, 0), 14, 6), "metal", IRON); paint(blob(.16, (1.72, 0, .24), (1, 1, .4), 2), "fur", (.30, .20, .11))
def grab():                                                                 # the petting zoo pets back
    sk = SKIN.green; paint(tube([(-.3, 0, 0), (.5, .05, .08), (1.1, -.03, .10), (1.6, 0, 0)], [.15, .15, .12, .14], 9), "skin", sk); paint(blob(.27, (1.78, 0, 0), (1.1, 1.1, .55), 3, .04), "skin", sk)
    for k, y in enumerate((-.24, -.09, .08, .23)): paint(tube([(1.92, y, .02), (2.20, y * 1.35, .04), (2.42, y * 1.4, -.10)], [.085, .075, .05], 7), "skin", sk); paint(spike((2.40, y * 1.4, -.10), (.8, 0, -.6), .12, .04), "bone", SKULL)
    paint(tube([(1.72, .22, 0), (1.86, .46, .02), (2.02, .52, -.04)], [.09, .08, .05], 7), "skin", sk); paint(tube([(-.28, 0, 0), (.30, .03, .05)], [.21, .19], 9), "cloth", CLOTH.navy)
def popper():                                                               # the giant popcorn machine: shoot it
    paint(chunk((1.7, 2.2, 1.15), (0, 0, .62), bevel=.06), "wood", RED); paint(chunk((1.85, 2.35, .14), (0, 0, 1.24)), "gold", GOLD); paint(chunk((.05, 1.5, .62), (.87, 0, .66), bevel=.02), "wood", CREAM); lit(text("POPCORN", .36, .05, (.92, 0, .66)), WARM)
    for x in (.76, -.76):
        for y in (1.0, -1.0): paint(tube([(x, y, 1.28), (x, y, 2.75)], [.06, .06], 6), "gold", GOLD)
    r = random.Random(12)
    for k in range(70): a, q = r.random() * math.tau, r.random() ** .5; paint(blob(.15 + r.random() * .08, (.62 * q * math.cos(a), .86 * q * math.sin(a), 1.36 + (1 - q) * .62), n=1, seed=k), "bone", (.60, .50, .24) if k % 3 else (.64, .60, .46))
    paint(lathe([(0, -.02), (.34, 0), (.42, .22), (.40, .36), (0, .36)], 14), "metal", STUFF.steel).location = (0, 0, 2.22); paint(tube([(0, 0, 2.55), (0, 0, 2.8)], [.05, .05], 6), "metal", IRON)
    for i in range(8): a, b = i * math.tau / 8, (i + 1) * math.tau / 8; paint(wedge([(1.52, 2.70), (1.0, 3.05), (.42, 3.30), (.06, 3.42)], a, b), "cloth", RED if i % 2 else CREAM)
    for k in range(9): a = k * 2.4; paint(blob(.20, (.30 * math.cos(a) * (k > 0), .30 * math.sin(a) * (k > 0), 3.46 + .12 * (k % 3)), n=1, seed=k), "bone", (.64, .60, .46) if k % 2 else (.60, .50, .24))
    bulbs([P(1.50, k * math.tau / 12, 2.70) for k in range(12)], WARM, .07); solid((1.8, 2.3, 3.2), (0, 0, 1.6)); lamp((1.6, 0, 2.2), WARM, 6, 1.1)
def popped():                                                               # a mouthful on the ground
    r = random.Random(5); [paint(blob(.10 + r.random() * .06, (.42 * math.cos(k * 2.4) * (k / 11) ** .5, .42 * math.sin(k * 2.4) * (k / 11) ** .5, .06 + .05 * (k < 4)), n=1, seed=k), "bone", (.60, .50, .24) if k % 3 else (.64, .60, .46)) for k in range(12)]
def jack_box():                                                             # stand too close and the lid flies open
    for k, (a, rgb) in enumerate(((0, PURPLE), (math.pi / 2, TEAL), (math.pi, PURPLE), (-math.pi / 2, TEAL))): board((.10, 1.16, 1.06), (.55 * math.cos(a), .55 * math.sin(a), .55), (0, 0, a), rgb, seed=k)
    for s, (x, y) in enumerate(((.62, 0), (0, -.62))): lit(text("?", .62, .05, (x, y, .54), (math.pi / 2, 0, math.atan2(y, x) + math.pi / 2)), (WARM, PINK, PINK)[s])
    paint(chunk((1.0, 1.0, .06), (0, 0, .86)), "flat", DARK); [board((.14, .14, 1.14), (x * .57, y * .57, .57), rgb=GOLD, seed=x + y) for x in (1, -1) for y in (1, -1)]
    paint(tube([(0, .62, .5), (0, .86, .5), (.0, .86, .78)], [.04, .04, .04], 6), "metal", IRON); solid((1.2, 1.2, 1.1), (0, 0, .55))
def jack_lid(): board((1.22, 1.22, .10), (.61, 0, .05), rgb=RED); paint(ring(.13, .035, (1.0, 0, .11), n=12, m=5), "gold", GOLD)   # hinge at the origin, opens around Y
def jack_pop():                                                             # origin at the bottom of the spring
    n = 40; paint(tube([(.24 * math.cos(k * .95), .24 * math.sin(k * .95), k * .034) for k in range(n)], [.045] * n, 5), "metal", STUFF.steel)
    c = Vector((0, 0, 1.75)); paint(ball(.46, c, (1, 1, 1.05), 3), "bone", (.55, .47, .38)); lit(ball(.14, c + Vector((.47, 0, -.02))), (1, .08, .05)); paint(tube([c + Vector((.40 - abs(k) * .03, k * .08, -.24 + .02 * k * k)) for k in range(-3, 4)], [.045] * 7, 6), "gel", (.46, .05, .06))
    for s in (1, -1): paint(ball(.11, c + Vector((.38, s * .17, .16)), (.6, 1, 1.3)), "flat", (.62, .58, .45)); paint(ball(.055, c + Vector((.45, s * .16, .15))), "flat", DARK); [paint(blob(.20, c + Vector((-.05 - .1 * k, s * (.44 - .06 * k), .10 + .24 * k)), n=2, wonk=.12, seed=k), "fur", (.50, .17, .04)) for k in (0, 1)]
    for k in range(9): a = k * math.tau / 9; paint(blob(.17, c + Vector((.36 * math.cos(a), .36 * math.sin(a), -.48)), (1, 1, .5), 2), "cloth", CREAM if k % 2 else RED)
    paint(lathe([(.30, 0), (.18, .32), (.04, .68), (0, .70)], 12), "cloth", PURPLE).location = c + Vector((-.02, 0, .40)); lit(ball(.10, c + Vector((-.02, 0, 1.12))), WARM)
# ------------------------------------------------------------------------------------------------ groups for the slices
def _table(stools=4):
    paint(lathe([(0, .70), (1.02, .70), (1.06, .75), (1.02, .80), (0, .80)], 22), "cloth", CREAM); paint(lathe([(1.03, .46), (1.05, .78)], 22), "cloth", RED); paint(lathe([(0, 0), (.42, 0), (.36, .08), (.10, .14), (.10, .70), (0, .70)], 12), "wood", WOOD)
    for k in range(stools): a = math.pi / 4 + k * math.tau / stools; q = P(1.48, a, 0); paint(lathe([(0, .40), (.27, .40), (.29, .46), (.25, .52), (0, .53)], 12), "cloth", TEAL if k % 2 else GOLD).location = q; paint(lathe([(0, 0), (.20, 0), (.07, .08), (.07, .40)], 8), "metal", IRON).location = q
    solid((2.5, 2.5, 1.0), (0, 0, .5)); solid((2.5, 2.5, 1.0), (0, 0, .5), 45)
def table_shade():
    _table(); paint(tube([(0, 0, .7), (0, 0, 2.95)], [.06, .06], 7), "wood", WOOD); n = 8
    for i in range(n): paint(wedge([(1.62, 2.18), (1.62, 2.36), (1.05, 2.66), (.45, 2.86), (.04, 2.98)], i * math.tau / n, (i + 1) * math.tau / n), "cloth", RED if i % 2 else CREAM)
    lit(ball(.10, (0, 0, 3.02)), WARM); paint(lathe([(0, 0), (.13, 0), (.17, .36), (0, .36)], 10), "wood", RED).location = (.6, .15, .80); paint(lathe([(0, 0), (.26, 0), (.30, .05), (0, .05)], 14), "bone", CREAM).location = (.45, -.45, .80); paint(tube([(.35, -.6, .93), (.55, -.3, .93)], [.07, .07], 8), "gel", (.42, .12, .05))
def table_burger():                                                         # somebody ordered the big one
    _table(); B = (.44, .25, .085); z = .80
    paint(lathe([(0, 0), (.78, 0), (.86, .10), (.80, .24), (0, .24)], 22), "bone", B).location = (0, 0, z); n = 26
    paint(mesh([P(.98 + .07 * (k % 2), k * math.tau / n, z + .30 + .05 * math.sin(k * 2.1)) for k in range(n)] + [(0, 0, z + .32)], [(k, (k + 1) % n, n) for k in range(n)] + [((k + 1) % n, k, n) for k in range(n)]), "cloth", (.20, .32, .09))
    paint(lathe([(0, .30), (.84, .30), (.90, .40), (.84, .52), (0, .52)], 22), "fur", (.20, .10, .055)).location = (0, 0, z); paint(chunk((1.36, 1.36, .05), (0, 0, z + .55), (0, 0, .4), .02), "gel", (.55, .36, .05)); paint(lathe([(0, .58), (.80, .58), (.84, .64), (.80, .70), (0, .70)], 20), "gel", (.42, .08, .05)).location = (0, 0, z)
    paint(lathe([(0, .70), (.86, .70), (.90, .84), (.76, 1.10), (.42, 1.30), (0, 1.36)], 22), "bone", B).location = (0, 0, z); r = random.Random(3)
    for k in range(22): a, q = k * 2.4, .16 + .56 * (k / 22) ** .5; paint(ball(.045, P(q, a, z + 1.36 - .52 * q ** 2.2), (1.6, .8, .6), 1), "bone", (.60, .54, .38))
    paint(tube([(0, 0, z + 1.3), (0, 0, z + 2.0)], [.03, .03], 5), "wood", WOOD); paint(mesh([(0, .02, z + 1.98), (0, .02, z + 1.62), (0, .62, z + 1.80), (.03, .02, z + 1.98), (.03, .02, z + 1.62), (.03, .62, z + 1.80)], [(0, 1, 2), (5, 4, 3), (0, 3, 4, 1), (1, 4, 5, 2), (2, 5, 3, 0)]), "cloth", RED)
def table_cola():                                                           # a bucket of soda for one
    _table(); n = 10
    for i in range(n): paint(wedge([(.50, .80), (.70, 2.20)], i * math.tau / n, (i + 1) * math.tau / n), "cloth", RED if i % 2 else CREAM)
    paint(lathe([(.0, 0), (.76, 0), (.80, .07), (.74, .16), (.0, .20)], 20), "bone", (.52, .48, .38)).location = (0, 0, 2.18); paint(tube([(.12, 0, 2.3), (.16, .02, 2.95), (.42, .10, 3.30)], [.075, .075, .075], 8), "gel", TEAL); paint(lathe([(0, 0), (.54, 0)], 18), "flat", DARK).location = (0, 0, .81)
    for k in range(3): paint(chunk((.26, .26, .26), (.62 * math.cos(k * 2), .62 * math.sin(k * 2), .92), (0, 0, k), .2), "silk", (.36, .46, .50))
def fries():                                                                # a statue of a snack
    for s in (1, -1): paint(mesh([(s * .45, -.85, .1), (s * .45, .85, .1), (s * .62, 1.15, 1.75), (s * .62, .55, 1.50), (s * .62, 0, 1.42), (s * .62, -.55, 1.50), (s * .62, -1.15, 1.75)], [(0, 1, 2, 3, 4, 5, 6) if s > 0 else (6, 5, 4, 3, 2, 1, 0)]), "cloth", RED); paint(mesh([(-.45, s * .85, .1), (.45, s * .85, .1), (.62, s * 1.15, 1.75), (-.62, s * 1.15, 1.75)], [(0, 1, 2, 3), (3, 2, 1, 0)]), "cloth", RED)
    r = random.Random(8)
    for k in range(24): x, y = -.30 + .20 * (k % 4), -.78 + 1.56 * (k // 4) / 5; h = 1.35 + r.random() * .75; board((.19, .19, h), (x, y * 1.05, 1.18 + h / 2), (r.uniform(-.05, .05) - y * .10, r.uniform(-.03, .03) + x * .10, r.uniform(-.2, .2)), (.54, .38, .09) if k % 3 else (.48, .30, .07), bevel=.03, seed=k)
    lit(text("FRIES", .40, .05, (.60, 0, .82)), WARM); board((1.5, 2.3, .16), (0, 0, .06), rgb=WOOD); solid((1.3, 2.2, 3), (0, 0, 1.5))
def icecream():
    paint(lathe([(.10, .12), (.62, 1.85), (.66, 1.95), (0, 1.95)], 16), "bone", (.44, .28, .12)); [paint(tube([P(.12 + .52 * t / 6, a + d * t * .16, .15 + 1.72 * t / 6) for t in range(7)], [.022] * 7, 4), "wood", (.30, .18, .07)) for a in [k * math.tau / 8 for k in range(8)] for d in (1, -1)]
    for c, r, rgb in (((0, .30, 2.22), .52, (.46, .22, .26)), ((0, -.32, 2.20), .50, (.50, .46, .34)), ((.05, 0, 2.86), .48, (.22, .40, .34))): paint(blob(r, c, n=3, wonk=.05), "cloth", rgb); paint(lathe([(r * .95, 0), (r * 1.10, .05), (r * .9, .14)], 14), "cloth", rgb).location = (c[0], c[1], c[2] - r * .55)
    lit(ball(.17, (.05, 0, 3.42)), (1, .10, .06)); paint(tube([(.05, 0, 3.5), (.12, .08, 3.78)], [.02, .02], 4), "wood", WOOD); paint(lathe([(0, 0), (.62, 0), (.55, .16), (.20, .26), (0, .26)], 14), "stone", STUFF.stone); solid((1.1, 1.1, 3), (0, 0, 1.5))
def _pyramid(r0, h, rgb):
    for z, row in enumerate((3, 2, 1)):
        for k in range(row): q = lathe([(0, 0), (r0, 0), (r0 * 1.05, .04), (r0, .08), (r0, h - .08), (r0 * 1.05, h - .04), (r0, h), (0, h)], 14); paint(q, "metal", STUFF.steel).location = (0, (k - (row - 1) / 2) * r0 * 2.15, 2.62 + z * h); paint(lathe([(r0 * 1.02, h * .22), (r0 * 1.02, h * .78)], 14), "cloth", rgb[(z + k) % 3]).location = (0, (k - (row - 1) / 2) * r0 * 2.15, 2.62 + z * h)
def _shelf(rgb): board((1.0, 1.9, .10), (.05, 0, 2.56), rgb=WOOD); [paint(tube([(x, y, 1.9), (x, y, 2.56)], [.05, .05], 5), "wood", rgb) for x in (.42, -.34) for y in (.8, -.8)]
def cans():
    def goods(): _shelf(RED); _pyramid(.30, .48, (RED, TEAL, GOLD)); [paint(ball(.10, (.72, -.6 + k * .3, 1.18)), "cloth", CREAM) for k in range(4)]
    booth("CAN SMASH", TEAL, GOLD, goods)
def hoops():
    def goods():
        _shelf(TEAL); paint(lathe([(0, 0), (.36, 0), (.38, .06), (.38, .66), (.16, .96), (.13, 1.30), (.17, 1.36), (0, 1.38)], 16), "gel", (.12, .28, .14)).location = (.05, 0, 2.60); paint(lathe([(.392, .22), (.392, .54)], 16), "cloth", CREAM).location = (.05, 0, 2.60)
        for k, (z, t, rgb) in enumerate(((2.98, .10, RED), (3.16, -.16, GOLD), (3.62, .22, PURPLE))): paint(ring(.50 if k < 2 else .42, .065, (.05, 0, z), (t, t, 0), 22, 7), "cloth", rgb)
        [paint(ring(.15, .03, (.72, -.6 + k * .36, 1.12), n=12, m=5), "cloth", (RED, GOLD, PURPLE)[k]) for k in range(3)]
    booth("RING TOSS", RED, TEAL, goods)
def candy():
    def goods():
        _shelf(GOLD)
        for y, z, r, a, b in ((-.42, 3.55, .52, RED, CREAM), (.50, 3.20, .40, TEAL, CREAM)):
            paint(tube([(.05, y, 2.58), (.05, y, z)], [.05, .05], 6), "bone", CREAM); paint(ball(r, (.05, y, z), (.28, 1, 1), 3), "gel", a); paint(tube([(.20, y + r * .92 * (k / 26) * math.cos(k * .62), z + r * .92 * (k / 26) * math.sin(k * .62)) for k in range(26)], [.055] * 26, 5), "gel", b)
        for k in range(4): paint(tube([(.66, -.7 + k * .42, 1.10), (.80, -.7 + k * .42, 1.42)], [.02, .02], 4), "bone", CREAM); paint(ball(.11, (.82, -.7 + k * .42, 1.48)), "gel", (RED, TEAL, GOLD, PURPLE)[k])
    booth("CANDY", PURPLE, RED, goods)
def lemonade():
    def goods():
        _shelf(TEAL); Y = (.52, .40, .06); paint(blob(.50, (.05, -.30, 3.02), (.9, 1.30, .92), 3, .02), "gel", Y); [paint(blob(.12, (.05, -.30 + s * .66, 3.02), n=2), "gel", Y) for s in (1, -1)]; paint(mesh([(.05, .34, 3.25), (.2, .50, 3.50), (.05, .84, 3.56), (-.10, .52, 3.44)], [(0, 1, 2, 3), (3, 2, 1, 0)]), "cloth", (.18, .30, .10))
        paint(lathe([(0, 0), (.44, 0), (.44, .12), (0, .12)], 20), "gel", Y).location = (.05, .62, 2.62); paint(lathe([(0, .125), (.36, .125)], 20), "bone", (.60, .54, .34)).location = (.05, .62, 2.62)
        for k in range(3): paint(lathe([(0, 0), (.09, 0), (.12, .26), (0, .26)], 10), "gel", (.50, .44, .16)).location = (.72, -.5 + k * .34, 1.09)
    booth("LEMONADE", GOLD, TEAL, goods)
def masks():
    def goods():
        _shelf(PURPLE); c = Vector((.10, 0, 3.22)); paint(ball(.66, c, (.42, 1, 1.05), 3), "bone", (.55, .47, .38)); lit(ball(.15, c + Vector((.34, 0, -.02))), (1, .08, .05)); paint(tube([c + Vector((.24 - abs(k) * .02, k * .12, -.34 + .025 * k * k)) for k in range(-3, 4)], [.055] * 7, 6), "gel", (.46, .05, .06))
        for s in (1, -1): paint(ball(.15, c + Vector((.20, s * .26, .18)), (.6, .8, 1.3)), "flat", DARK); paint(blob(.30, c + Vector((-.05, s * .68, .28)), n=2, wonk=.12), "fur", (.12, .26, .28)); paint(blob(.22, c + Vector((-.05, s * .60, .62)), n=2, wonk=.12), "fur", (.12, .26, .28))
        for k in range(4): m = Vector((-.62, -.75 + k * .5, 1.52)); paint(ball(.19, m, (.4, 1, 1.15)), "bone", (CREAM, SKIN.green, (.46, .22, .20), GOLD)[k]); [paint(ball(.04, m + Vector((.08, s * .07, .04))), "flat", DARK) for s in (1, -1)]
    booth("SCARY MASKS", RED, PURPLE, goods)
def darts():
    def goods():
        _shelf(RED); c = Vector((.10, 0, 3.26))
        for k, (r, rgb) in enumerate(((.72, BLACK), (.62, CREAM), (.46, RED), (.30, CREAM), (.14, RED))): o = lathe([(0, 0), (r, 0), (r, .06), (0, .06)], 24); o.location = c + Vector((.045 * k, 0, 0)); o.rotation_euler = (0, math.pi / 2, 0); paint(o, "flat", rgb)
        a, b = c + Vector((.26, .08, .05)), c + Vector((1.05, .24, .42)); paint(tube([a, a.lerp(b, .4)], [.02, .05], 6), "metal", STUFF.steel); paint(tube([a.lerp(b, .4), b], [.06, .035], 7), "wood", TEAL); [paint(mesh([b, b + Vector((.24, .04 + .18 * math.cos(q), .10 + .18 * math.sin(q))), a.lerp(b, .72)], [(0, 1, 2), (2, 1, 0)]), "cloth", RED) for q in (.5, 2.6, 4.7)]
        for k in range(8): paint(ball(.13, (-.60, -.84 + k * .24, 1.42 + .30 * (k % 2)), (1, 1, 1.2)), "gel", (RED, GOLD, TEAL, PURPLE)[k % 4])
    booth("DARTS", GOLD, PURPLE, goods)
def washline():                                                             # 4 units long, along Y: the clowns' laundry
    top = lambda y: 2.36 - .26 * (1 - (y / 2.0) ** 2)
    for s in (1, -1): paint(tube([(0, s * 2.0, 0), (0, s * 2.0, 2.5)], [.075, .06], 7), "wood", WOOD); paint(tube([(0, s * 1.70, 2.36), (0, s * 2.26, 2.40)], [.05, .05], 6), "wood", WOOD); solid((.3, .3, 2), (0, s * 2, 1))
    paint(tube([(0, -2.0 + .25 * k, top(-2.0 + .25 * k)) for k in range(17)], [.018] * 17, 4), "leather", DARK)
    def cloth(y, pts, kind, rgb): z = top(y); V = [(x + .05 * math.sin(a * 5 + b * 3), y + a, z + b) for x in (.03, -.03) for a, b in pts]; n = len(pts); paint(mesh(V, [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))] + [(k, k + n, (k + 1) % n + n, (k + 1) % n) for k in range(n)]), kind, rgb)
    cloth(-1.35, [(-.42, 0), (-.46, -1.25), (-.08, -1.30), (0, -.55), (.08, -1.30), (.46, -1.25), (.42, 0)], "cloth", GOLD); [cloth(-1.35 + d, [(-.03, 0), (-.03, -1.2), (.05, -1.2), (.05, 0)], "cloth", RED) for d in (-.30, .28)]
    cloth(-.25, [(-.30, 0), (-.72, -.30), (-.60, -.54), (-.34, -.38), (-.36, -1.05), (.36, -1.05), (.34, -.38), (.60, -.54), (.72, -.30), (.30, 0)], "cloth", CREAM); [paint(ball(.075, (.05, -.25 + a, top(-.25) + b), (.4, 1, 1)), "cloth", (RED, TEAL)[k % 2]) for k, (a, b) in enumerate(((-.15, -.3), (.18, -.5), (-.2, -.75), (.12, -.88), (.02, -.12)))]
    cloth(.72, [(-.13, 0), (-.15, -.62), (-.40, -.70), (-.40, -.92), (.10, -.90), (.13, 0)], "cloth", TEAL); cloth(1.30, [(-.32, 0), (-.34, -.80), (.34, -.80), (.32, 0)], "cloth", PURPLE)
def campfire():
    r = random.Random(2); [paint(blob(.17, P(.62, k * math.tau / 10, .08), (1, 1, .8), 2, .12, k), "stone", STUFF.stone) for k in range(10)]; [paint(tube([P(.50, a, .06), P(.10, a + math.pi, .34)], [.085, .07], 7), "wood", (.17, .10, .06)) for a in (.3, 1.6, 2.8, 4.1, 5.2)]
    for k in range(7): a = k * 2.4; q = P(.16 * (k > 0), a, .18); lit(spike(tuple(q), (.1 * math.cos(a), .1 * math.sin(a), 1), .55 + .25 * (k % 3 == 0) + .1 * r.random(), .13), (1, .36, .05) if k % 2 else (1, .62, .10))
    for k in range(3): a = .5 + k * math.tau / 3; paint(tube([P(.80, a, 0), (0, 0, 1.72)], [.035, .03], 5), "wood", WOOD)
    paint(tube([(0, 0, 1.70), (0, 0, 1.36)], [.012, .012], 4), "metal", IRON); paint(lathe([(0, 0), (.22, .03), (.29, .18), (.24, .34), (.28, .38), (0, .36)], 14), "metal", BLACK).location = (0, 0, 1.0); paint(tube([(0, -.05, 1.38), (.10, .16, 1.62)], [.05, .06], 6), "bone", SKULL)
    for k in range(3): a = 1.5 + k * 2.1; q = P(1.62, a, 0); paint(tube([q, q + Vector((0, 0, .46))], [.31, .28], 12), "wood", (.24, .15, .09)); paint(lathe([(0, 0), (.27, 0)], 12), "wood", (.36, .25, .14)).location = q + Vector((0, 0, .465))
    solid((1.2, 1.2, 1.2), (0, 0, .6)); lamp((0, 0, .9), (1, .45, .12), 5.5, 1.3)
def cage_small():
    board((1.2, 1.2, .12), (0, 0, .06), rgb=WOOD); board((1.2, 1.2, .12), (0, 0, 1.22), rgb=RED); [paint(tube([(x * .54, y * .54, .1), (x * .54, y * .54, 1.2)], [.03, .03], 5), "metal", IRON) for k in range(5) for x, y in ((1, -1 + k * .5), (-1, -1 + k * .5), (-1 + k * .5, 1), (-1 + k * .5, -1))]
    Y = (.50, .37, .08); paint(blob(.23, (0, 0, .42), (1.1, .9, 1.2), 3), "gel", Y); paint(tube([(.05, 0, .60), (.16, 0, .92)], [.09, .07], 7), "gel", Y); paint(blob(.12, (.20, 0, .98), n=2), "gel", Y); paint(spike((.30, 0, .97), (1, 0, -.2), .16, .05), "gel", (.50, .20, .05)); paint(blob(.06, (.18, 0, 1.10), n=1), "gel", RED); paint(ring(.14, .04, (0, 0, 1.33), n=12, m=5), "metal", IRON); solid((1.3, 1.3, 1.3), (0, 0, .65))
def covered():                                                              # do not ask what is under the cloth
    n = 28; rows = [(1.28, 0), (1.12, .30), (1.04, 1.0), (1.00, 1.9), (.70, 2.18), (0, 2.26)]; V = [P(r * (1 + (.07 if j < 2 else .025) * math.sin(k * math.tau / n * 7)) * (1 / max(abs(math.cos((k * math.tau / n + math.pi / 4) % (math.pi / 2) - math.pi / 4)), .80)) ** .8, k * math.tau / n, z) for j, (r, z) in enumerate(rows) for k in range(n)]
    paint(mesh(V, [(j * n + k, j * n + (k + 1) % n, (j + 1) * n + (k + 1) % n, (j + 1) * n + k) for j in range(len(rows) - 1) for k in range(n)]), "cloth", (.15, .09, .17), sharp=180)
    for z in (.72, 1.62): paint(tube([P(1.17 / max(abs(math.cos((k * math.tau / 24 + math.pi / 4) % (math.pi / 2) - math.pi / 4)), .80) ** .8, k * math.tau / 24, z + .05 * math.sin(k)) for k in range(25)], [.045] * 25, 5), "wood", (.33, .24, .13))
    paint(mesh([(1.10, -.42, 1.30), (1.12, .42, 1.30), (1.13, .30, 1.02), (1.13, -.30, 1.02)], [(0, 3, 2, 1), (0, 1, 2, 3)]), "flat", DARK); [lit(ball(.075, (1.13, y, 1.17), (.5, 1, 1), 1), (.65, 1, .12)) for y in (-.16, .16)]
    board((.05, .95, .46), (1.24, 0, .42), (0, -.08, .05), CREAM); paint(text("DO NOT", .17, .02, (1.285, 0, .50)), "flat", RED); paint(text("FEED", .17, .02, (1.285, 0, .31)), "flat", RED); solid((2.1, 2.1, 2.2), (0, 0, 1.1))
def caravan():                                                              # where the clowns sleep; the door looks along -Y, like the cages
    L, W = 3.4, 1.7; n = 10
    for x in (1.15, -1.15): [(paint(ring(.42, .08, (x, s * .84, .46), (math.pi / 2, 0, 0), 20, 6), "wood", RED), [paint(tube([(x, s * .84, .46), (x + .40 * math.cos(k * .785), s * .84, .46 + .40 * math.sin(k * .785))], [.03, .03], 5), "wood", GOLD) for k in range(8)]) for s in (1, -1)]
    board((L, W, .18), (0, 0, .80), rgb=WOOD); board((L - .1, W - .1, 1.45), (0, 0, 1.58), rgb=(.10, .24, .20), bevel=.03); arc = [(W * .58 * math.cos(a), 2.26 + .56 * math.sin(a)) for a in [math.pi * k / n for k in range(n + 1)]]
    V = [(x, y, z) for x in (L / 2 + .15, -L / 2 - .15) for y, z in arc]; m = n + 1; paint(mesh(V, [(k, k + 1, k + 1 + m, k + m) for k in range(n)] + [tuple(range(m - 1, -1, -1)), tuple(range(m, 2 * m))] + [(0, m, 2 * m - 1, m - 1)]), "cloth", RED)
    for x in (1.45, .5, -.5, -1.45): paint(tube([(x, y * 1.01, z + .015) for y, z in arc], [.045] * m, 5), "wood", GOLD)
    board((.66, .08, 1.22), (.75, -.83, 1.48), rgb=(.40, .24, .08)); paint(ball(.05, (.98, -.90, 1.42)), "gold", GOLD); lit(chunk((.58, .05, .46), (-.55, -.83, 1.72), bevel=.02), (1, .55, .16)); board((.72, .08, .08), (-.55, -.86, 1.46), rgb=CREAM); board((.06, .07, .50), (-.55, -.87, 1.72), rgb=CREAM); [board((.20, .06, .56), (-.55 + s * .46, -.86, 1.72), rgb=RED) for s in (1, -1)]
    for k in range(3): board((.7, .24, .08), (.75, -.98 - k * .22, .66 - k * .22), rgb=WOOD, seed=k)
    paint(tube([(-1.1, .3, 2.6), (-1.1, .3, 3.2)], [.10, .10], 8), "metal", IRON); paint(lathe([(0, .16), (.20, 0), (.18, -.03)], 10), "metal", IRON).location = (-1.1, .3, 3.24); solid((L, 1.9, 2.7), (0, -.08, 1.35))
def mirror():                                                               # makes you look fat, thin, or dead
    n = 14; Z = [.35 + 2.15 * k / n for k in range(n + 1)]; w = [.50 + .06 * math.sin(k * 1.1) for k in range(n + 1)]; V = [(.05 + .05 * math.sin(k * 1.3), y * w[k], z) for k, z in enumerate(Z) for y in (-1, -.33, .33, 1)]
    m = len(V); V += [(-.04, y, z) for _, y, z in V]; edge = [j for j in range(4)] + [k * 4 + 3 for k in range(1, n + 1)] + [n * 4 + j for j in (2, 1, 0)] + [k * 4 for k in range(n - 1, 0, -1)]; paint(mesh(V, [(k * 4 + j, k * 4 + j + 1, k * 4 + j + 5, k * 4 + j + 4) for k in range(n) for j in range(3)] + [(k * 4 + j + 4 + m, k * 4 + j + 5 + m, k * 4 + j + 1 + m, k * 4 + j + m) for k in range(n) for j in range(3)] + [(edge[i], edge[i] + m, edge[(i + 1) % len(edge)] + m, edge[(i + 1) % len(edge)]) for i in range(len(edge))]), "silk", (.36, .43, .50), sharp=40); board((.06, 1.1, 2.3), (-.06, 0, 1.42), rgb=PURPLE)
    pts = [(.06, s * (w[k] + .07), Z[k]) for s, ks in ((1, range(n + 1)), (-1, range(n, -1, -1))) for k in ks]; pts = pts[:n + 1] + [(.06, .36 * math.cos(a) * 1.5, 2.55 + .24 * math.sin(a)) for a in (.5, 1.0, 1.57, 2.1, 2.6)] + pts[n + 1:] + [pts[0]]
    paint(tube(pts, [.085] * len(pts), 7), "gold", GOLD); lit(ball(.11, (.10, 0, 2.86)), PINK); [paint(chunk((.03, .07, .66), (.11, y, z), (-.32, 0, 0), .01), "flat", (.60, .64, .64)) for y, z in ((-.18, 1.80), (.0, 1.72))]
    board((.62, 1.4, .16), (0, 0, .08), rgb=PURPLE); [paint(tube([(-.10, s * .4, .1), (-.10, s * .4, 1.4)], [.05, .05], 5), "wood", WOOD) for s in (1, -1)]; solid((.5, 1.3, 2.6), (0, 0, 1.3))
def blocks():                                                               # a giant baby was here
    for k, (at, yaw, rgb, ch) in enumerate((((0, -.56, .5), .12, TEAL, "B"), ((.04, .56, .5), -.10, RED, "O"), ((-.02, .02, 1.5), .22, PURPLE, "O"))):
        board((1, 1, 1), at, (0, 0, yaw), rgb, bevel=.07, seed=k); c = Vector(at); f = Vector((math.cos(yaw), math.sin(yaw), 0)); lit(text(ch, .74, .05, tuple(c + f * .51 + Vector((0, 0, 0))), (math.pi / 2, 0, math.pi / 2 + yaw)), (WARM, PINK, WARM)[k])
        for s in (.42, -.42): board((1.03, 1.03, .09), c + Vector((0, 0, s)), (0, 0, yaw), CREAM, bevel=.05, seed=k)
    solid((1.1, 2.2, 2), (0, 0, 1))
def podium():                                                               # something heavy used to stand on this
    paint(lathe([(0, 0), (.80, 0), (.80, .10), (.70, .16), (.60, .62), (.66, .68), (.66, .78), (0, .78)], 20), "wood", RED); paint(lathe([(.815, .02), (.815, .09)], 20), "gold", GOLD); paint(lathe([(.675, .69), (.675, .77)], 20), "gold", GOLD); paint(lathe([(0, .785), (.56, .785)], 20), "cloth", TEAL)
    for k in range(6): a = k * math.tau / 6 + .26; o = star(.20, tuple(P(.665, a, .39)), GOLD, .03, (0, math.pi / 2 - .2, a))
    solid((1.4, 1.4, .8), (0, 0, .4))
def tent_small():
    n = 8
    for i in range(n):
        a, b = (i + .5) * math.tau / n, (i + 1.5) * math.tau / n
        if i != n - 1: paint(wedge([(1.02, 0), (1.0, 1.25)], a, b), "cloth", CREAM if i % 2 else RED)
        paint(wedge([(1.18, 1.18), (.70, 1.62), (.26, 2.20), (.04, 2.55)], a, b), "cloth", RED if i % 2 else CREAM)
    paint(wedge([(.84, 0), (.84, 1.25)], -.5, .5), "flat", DARK); flag((0, 0, 2.4), TEAL); [paint(tube([P(1.06, s * .36, 1.2), P(1.03, s * .36, .7), P(1.05, s * .42, .5), P(1.06, s * .38, 0)], [.13, .12, .07, .12], 7), "cloth", TEAL) for s in (1, -1)]
    lit(ball(.09, (1.12, 0, 1.42)), WARM); solid((1.9, 1.3, 2.2), (0, 0, 1.1)); solid((1.9, 1.3, 2.2), (0, 0, 1.1), 90)
def trunk():                                                                # juggling pins, balls, one hand
    board((.95, 1.5, .62), (0, 0, .33), rgb=PURPLE); board((.10, 1.5, .70), (-.46, 0, .92), (0, -.22, 0), PURPLE); [board((1.0, .10, .66), (0, y, .34), rgb=GOLD) for y in (.72, -.72, 0)]; paint(chunk((.80, 1.35, .06), (0, 0, .60)), "flat", DARK)
    for k, y in enumerate((-.45, -.22, .02)): o = lathe([(0, 0), (.10, .02), (.15, .28), (.06, .58), (.08, .74), (0, .78)], 10); o.location, o.rotation_euler = (.05 * k, y, .50), (.15 * (k - 1), .25, 0); paint(o, "wood", (RED, CREAM, TEAL)[k])
    [paint(ball(.14, (.12 - .2 * (k % 2), .30 + .2 * (k // 2), .72)), "cloth", (GOLD, RED, TEAL, CREAM)[k]) for k in range(4)]; solid((1, 1.5, .8), (0, 0, .4))
def shots():                                                                # cannonballs, neatly stacked
    [paint(ball(.24, (x, y, z), n=2), "metal", IRON) for z, pts in ((.24, [(-.44 + .44 * i, -.44 + .44 * j) for i in range(3) for j in range(3)]), (.56, [(-.22 + .44 * i, -.22 + .44 * j) for i in range(2) for j in range(2)]), (.88, [(0, 0)])) for x, y in pts]; [board((1.5, .10, .16), (0, s * .72, .08), rgb=RED) for s in (1, -1)]; [board((.10, 1.5, .16), (s * .72, 0, .08), rgb=RED) for s in (1, -1)]; solid((1.4, 1.4, .9), (0, 0, .45))
def tires():                                                                # 3 stacks along Y, the wall that is allowed to be hit
    for k, y in enumerate((-.86, 0, .86)):
        for z in range(3): paint(ring(.29, .145, (.03 * math.sin(k * 3 + z), y + .02 * math.cos(z * 2 + k), .15 + z * .285), n=16, m=8), "leather", (RED if (k + z) % 2 else CREAM) if z == 2 else (.10, .09, .11))
    solid((.9, 2.6, .9), (0, 0, .45))
def cabin():                                                                # who runs this thing? Nobody any more
    board((1.3, 1.3, 1.0), (0, 0, .50), rgb=TEAL); [board((.12, .12, 1.2), (x * .56, y * .56, 1.6), rgb=CREAM, seed=x) for x in (1, -1) for y in (1, -1)]; board((1.36, 1.36, .10), (0, 0, 1.03), rgb=WOOD)
    for i in range(4): a = i * math.pi / 2; paint(mesh([P(1.12, a - math.pi / 4, 2.2), P(1.12, a + math.pi / 4, 2.2), (0, 0, 2.86), P(1.12, a - math.pi / 4, 2.12), P(1.12, a + math.pi / 4, 2.12)], [(0, 1, 2), (1, 0, 3, 4)]), "cloth", RED if i % 2 else CREAM)
    lit(ball(.13, (0, 0, 2.94)), BLUE); skeleton((-.10, 0, 1.12), .7); paint(tube([(.38, .25, 1.05), (.46, .32, 1.42)], [.03, .03], 5), "metal", IRON); lit(ball(.075, (.47, .33, 1.47)), (1, .08, .05)); lit(text("RIDE", .30, .05, (.67, 0, .56)), WARM); solid((1.4, 1.4, 2.6), (0, 0, 1.3)); lamp((.2, 0, 1.9), (.45, .8, 1), 4, .8)
def mast():                                                                 # carries the light chain of a spoke
    for k in range(9): paint(tube([(0, 0, k * .58), (0, 0, (k + 1) * .58)], [.11 - .003 * k, .108 - .003 * k], 9), "wood", RED if k % 2 else CREAM)
    paint(lathe([(0, 0), (.32, 0), (.26, .20), (.13, .26), (0, .26)], 12), "stone", STUFF.stone); paint(lathe([(0, 0), (.16, 0), (.10, .12), (0, .14)], 10), "gold", GOLD).location = (0, 0, 5.22); paint(ball(.19, (0, 0, 5.49)), "silk", (.55, .30, .09)); lit(ball(.075, (0, 0, 5.72)), WARM); solid((.34, .34, 4), (0, 0, 2))      # a painted globe: a glowing one this big burns out to white
def chain():                                                                # 12.6 units of bulbs along Y, between two masts
    n = 42; S = 12.6; z = lambda t: 5.20 - .85 * (1 - (2 * t - 1) ** 2); paint(tube([(0, -S / 2 + S * k / n, z(k / n)) for k in range(n + 1)], [.022] * (n + 1), 4), "leather", DARK); [lit(ball(.095, (0, -S / 2 + S * k / n, z(k / n) - .11), n=1), (WARM, PINK, BLUE)[k // 2 % 3]) for k in range(2, n - 1, 2)]
# exported to art/map/carnival_<name>, then copied to packs/carnival/art/map/<name>
BUILDINGS = {"carnival_" + n: globals()[n] for n in """big_top carousel_base ferris_frame ferris_wheel tickets prizes popcorn arch hotdogs fortune funhouse garland pole pole_lit balloons hay picket strength
 pad pad_glow target target_disc horse_a horse_b horse_c horse_pole carousel_roof track_1 track_2 track_3 loco cart_a cart_b cart_c tunnel_love tunnel_ghost signal signal_l signal_r
 cannon cannon_sign cannon_barrel gallery duck_target bulb pond pond_ducks stage cage cage_b poster_a poster_b poster_c poster_d dead_sign rope planks arena arena_sign
 bumper_a bumper_b bumper_c bumper_d bell puck mallet rocket_rack rocket_a rocket_b rocket_c tongue fun_eyes barbell rail_arc
 disc_rim disc_lamps_a disc_lamps_b paw grab popper popped jack_box jack_lid jack_pop table_shade table_burger table_cola fries icecream cans hoops candy lemonade masks darts
 washline campfire cage_small covered caravan mirror blocks podium tent_small trunk shots tires cabin mast chain""".split()}
