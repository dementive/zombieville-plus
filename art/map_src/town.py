# Stands for the town, in the look of the game's own: weathered wood, corrugated iron, painted letters, warm bulbs.
WOOD, PLANK, DARKWOOD, IRON, CORK = (.30, .20, .12), (.40, .29, .18), (.15, .10, .07), (.33, .33, .34), (.33, .22, .12)
WARM, RED = (1, .62, .22), (1, .10, .06)
def corrugated(w, d, at, rot, n=22):
    V, F = [], []
    for x in (0, 1):
        for k in range(n + 1): V.append((-d / 2 + d * x, -w / 2 + w * k / n, .035 * math.sin(k * math.pi)+ (.03 if k % 2 else -.03)))
    m = len(V); V += [(x, y, z - .03) for x, y, z in V]; q = n + 1
    for k in range(n): F += [(k, k + q, k + 1 + q, k + 1), (k + m, k + 1 + m, k + 1 + q + m, k + q + m)]
    F += [(k, k + 1, k + 1 + m, k + m) for k in range(n)] + [(k + q, k + q + m, k + 1 + q + m, k + 1 + q) for k in range(n)] + [(0, m, q + m, q), (n, n + q, n + q + m, n + m)]
    o = paint(mesh(V, F), "metal", IRON); o.location, o.rotation_euler = at, rot; return o
def map_board():
    for s in (1, -1): paint(chunk((.16, .16, 2.75), (0, s * 1.35, 1.37), bevel=.03, seed=s), "wood", DARKWOOD); paint(chunk((.55, .16, .14), (.05, s * 1.35, .07), bevel=.03), "wood", DARKWOOD)
    paint(chunk((.10, 2.66, 1.42), (0, 0, 1.28), bevel=.03), "cloth", CORK)
    for z in (.55, 2.01): paint(chunk((.17, 2.86, .11), (.01, 0, z), bevel=.02), "wood", WOOD)
    # the sign hangs in front of the roof's edge, so the roof never covers the letters from the game's high camera
    paint(chunk((.12, 3.05, .74), (.56, 0, 2.62), bevel=.04), "wood", PLANK); paint(text("PLAY", .66, .03, (.63, 0, 2.62)), "wood", (.03, .16, .08))
    for s in (1, -1): paint(chunk((.56, .10, .10), (.28, s * 1.35, 2.62), bevel=.02), "wood", DARKWOOD)
    corrugated(3.3, 1.0, (.02, 0, 2.84), (0, -.20, 0))
    # the map itself: paper, grass, roads, houses
    X = .06; sheet = lambda y, z, w, h, c, d=.012, r=0: paint(chunk((d, w, h), (X, y, z), (r, 0, 0), bevel=.0, wonk=0), "cloth", c)
    sheet(-.30, 1.28, 1.74, 1.22, (.50, .45, .33), .02, .015); sheet(-.30, 1.28, 1.60, 1.08, (.20, .27, .13), .03, .015)
    for y, z, w, h in ((-.30, 1.42, 1.60, .09), (-.62, 1.28, .09, 1.08), (.14, 1.10, .09, .72), (-.24, .98, .80, .08)): sheet(y, z, w, h, (.16, .17, .19), .042)
    r = random.Random(3)
    for y, z in ((-.92, 1.62), (-.90, 1.15), (-.42, 1.65), (-.10, 1.62), (.30, 1.62), (-.40, 1.20), (-.10, 1.22), (.34, 1.20), (.34, .90), (-.92, .86), (-.35, .84)): paint(chunk((.05, .13 + r.random() * .06, .11), (X + .012, y, z), bevel=.01), "wood", ((.42, .14, .08), (.16, .26, .33), (.38, .30, .18))[r.randrange(3)])
    for y, z, w, h, t in ((.84, 1.62, .52, .40, .06), (.82, 1.10, .46, .52, -.05), (1.06, .80, .30, .26, .10)): sheet(y, z, w, h, (.50, .47, .38), .02, t); paint(chunk((.024, w * .7, .03), (X + .004, y, z + h * .2), (t, 0, 0), bevel=0, wonk=0), "flat", (.2, .17, .14)); paint(chunk((.024, w * .5, .03), (X + .004, y - w * .1, z), (t, 0, 0), bevel=0, wonk=0), "flat", (.2, .17, .14))
    for y, z in ((-.10, 1.45), (.84, 1.78), (.82, 1.32), (-.95, .72)): lit(ball(.035, (X + .035, y, z), n=1), RED)
    for y in (-1.1, -.37, .37, 1.1): lit(ball(.055, (.50, y, 2.18), n=1), WARM)
    solid((.5, 2.9, 2.8), (0, 0, 1.4)); lamp((.95, 0, 1.9), WARM, 4.2, .45)
BUILDINGS = dict(map_board=map_board)
