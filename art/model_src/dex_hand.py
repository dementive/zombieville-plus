# Heavyweight Cosmic Backhand Transmitter: a chunky purple transmitter with a dish, and a little open hand standing on it.
# And the actual hand of the universe: starry skin, a crisp shirt cuff, a gold watch, the sleeve of a navy suit.
#   dex_hand          in the hand (barrel +X, grip at 0,0,0)
#   dex_hand_slap     the giant hand, flat and palm down, fingers +X, thumb +Y; origin on the ground under its middle
#   dex_hand_thumb    the same hand with a thumb up, knuckles +X; origin in the middle of the fist
#   dex_hand_ring     the hole in the sky it comes out of, lying flat (drawn glowing)
#   art/models/dex_hand_print.png   the shape of the flat hand seen from above (its shadow and the print it leaves)
#   sh tools/bl.sh art/model_src/dex_icons.py art/model_src/dex_hand.py
from math import sin, cos, pi, tau
PURPLE, CHROME, DARK, WHITE = (.22, .08, .40), (.58, .62, .72), (.05, .05, .07), (.88, .88, .84)
GLOW, PINK, CYAN = (.55, .35, 1.0), (1.0, .35, .85), (.30, .85, 1.0)
SUIT, GOLD = (.07, .10, .24), (.66, .46, .08)


def _cosmos(t, base, o):
    """The skin of the universe: deep violet, clouds of pink and blue, white stars; lit from above like everything else."""
    s = 1.0 / max(t.size, 1.0)
    a = noise3(t.p, 6 * s, t.seed); b = noise3(t.p, 9 * s, t.seed + 4); k = t.light(.34, .10, .55, .05)
    c = np.broadcast_to(np.array((.22, .08, .46)), (len(a), 3)).copy()
    c = lerp(c, np.array((.12, .24, .74)), smooth(.40, .62, a))
    c = lerp(c, np.array((.82, .20, .68)), smooth(.56, .74, b) * .9)
    c = lerp(c, np.array((.20, .80, .95)), smooth(.70, .82, noise3(t.p, 13 * s, t.seed + 8)) * .75)
    c = c * np.clip(.35 + 1.45 * k, .35, 1.5)[:, None]
    stars = noise3(t.p, 7.0, t.seed + 12)
    c = lerp(c, np.array((.75, .72, 1.0)), smooth(.80, .86, stars))
    c = lerp(c, np.array((1.0, 1.0, .96)), smooth(.87, .92, stars))
    return np.clip(c, 0, 1)


artkit.KINDS["cosmos"] = _cosmos


def fused(objs, voxel, tris):
    """Join overlapping pieces into one smooth skin."""
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]; bpy.ops.object.join(); o = objs[0]
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    m = o.modifiers.new("r", "REMESH"); m.mode, m.voxel_size = "VOXEL", voxel; bpy.ops.object.modifier_apply(modifier="r")
    m = o.modifiers.new("s", "SMOOTH"); m.factor, m.iterations = .6, 4; bpy.ops.object.modifier_apply(modifier="s")
    n = sum(len(p.vertices) - 2 for p in o.data.polygons)
    m = o.modifiers.new("d", "DECIMATE"); m.ratio = min(1.0, tris / n); bpy.ops.object.modifier_apply(modifier="d")
    return o


def finger(points, radii):
    out = [tube(points, radii, 10)]
    out.append(ball(radii[-1] * 1.0, points[-1], n=2))
    for p, r in zip(points[1:-1], radii[1:-1]): out.append(ball(r * 1.10, p, n=2))           # knuckles
    return out


def flat_hand(k=1.0, tris=2400):
    """Palm down, fingers +X, thumb +Y, lowest point at z 0, about 5 long."""
    P = [chunk((2.1 * k, 2.35 * k, .78 * k), (-.15 * k, 0, .42 * k), bevel=.7, wonk=0), ball(1.0 * k, (-.85 * k, .05 * k, .45 * k), (1.0, 1.05, .44), n=3)]
    for y, turn, L, r in ((.86, .13, 2.25, .33), (.29, .03, 2.55, .34), (-.29, -.07, 2.35, .33), (-.84, -.20, 1.85, .28)):
        d = Vector((cos(turn), sin(turn), 0)); a = Vector((.55, y, .48))
        pts = [a * k, (a + d * L * .42 + Vector((0, 0, .08))) * k, (a + d * L * .74) * k, (a + d * L - Vector((0, 0, .13))) * k]
        P += finger(pts, [r * 1.10 * k, r * k, r * .93 * k, r * .84 * k])
    P += finger([Vector(p) * k for p in ((-.75, .75, .45), (.05, 1.65, .47), (.80, 2.02, .42), (1.45, 2.20, .34))], [.55 * k, .44 * k, .36 * k, .31 * k])
    return fused(P, .085 * k, tris)


def arm(at, back):
    """A shirt cuff, a gold watch and a suit sleeve, going from the wrist at `at` in the direction `back`."""
    a, d = Vector(at), Vector(back).normalized(); up = Vector((0, 0, 1)); up = (up - d * up.dot(d)).normalized(); side = d.cross(up)
    def sleeve(t0, t1, r0, r1, kind, col, squash=.62, n=22):
        V, F = [], []
        rows = ((t0, r0 * .93), (t0 + .05, r0), (t1 - .05, r1), (t1, r1 * .93))
        for t, r in rows:
            c = a + d * t
            V += [tuple(c + side * cos(i * tau / n) * r + up * sin(i * tau / n) * r * squash) for i in range(n)]
        for j in range(len(rows) - 1):
            for i in range(n):
                q = j * n + i; w = j * n + (i + 1) % n
                F.append((q, w, w + n, q + n))
        F += [tuple(range(n))[::-1], tuple(range((len(rows) - 1) * n, len(rows) * n))]
        return paint(mesh(V, F), kind, col, sharp=50)
    sleeve(-.25, .45, .90, .93, "cosmos", PURPLE, .50)
    sleeve(.30, 1.05, 1.02, 1.06, "cloth", WHITE, .60)
    sleeve(.92, 2.3, 1.20, 1.28, "cloth", SUIT, .66)
    sleeve(2.3, 4.2, 1.28, 1.36, "cloth", SUIT, .68)
    paint(ball(.17, a + d * .75 + side * 1.04 + up * .05, n=2), "silver", CHROME)              # cufflink
    w = a + d * .14 + up * .46                                                                  # the watch, on the wrist
    for s in (-1, 1):
        paint(tube([w + up * .03, w + side * s * .55 - up * .06, w + side * s * .86 - up * .38], [.16, .16, .16], 4), "leather", (.20, .09, .04))
    paint(tube([w - up * .06, w + up * .14], [.55, .55], 18), "gold", GOLD)
    paint(tube([w + up * .13, w + up * .17], [.44, .44], 18), "flat", (.96, .95, .88))
    for ang, L, th in ((.4, .36, .045), (2.5, .26, .06)):
        paint(tube([w + up * .20, w + up * .20 + (side * cos(ang) + d * sin(ang)) * L], [th, th * .6], 6), "flat", DARK)


def hand_print(o):
    """The top view of the fingers and palm as a white shape with a soft rim: tinted, it is a shadow or a print."""
    bpy.context.view_layer.update(); o.data.calc_loop_triangles()
    P = np.array([o.matrix_world @ v.co for v in o.data.vertices]); size, half = 256, 3.4
    col = (-P[:, 1] + half) / (2 * half) * (size - 1); row = (P[:, 0] + half) / (2 * half) * (size - 1)          # as the game sees it (Y turned over); top of the picture = the wrist
    A = np.zeros((size, size))
    Y, X = np.mgrid[0:size, 0:size]
    for t in o.data.loop_triangles:
        x, y = col[list(t.vertices)], row[list(t.vertices)]
        x0, x1, y0, y1 = max(int(x.min()), 0), min(int(x.max()) + 2, size), max(int(y.min()), 0), min(int(y.max()) + 2, size)
        if x1 <= x0 or y1 <= y0: continue
        d = (y[1] - y[2]) * (x[0] - x[2]) + (x[2] - x[1]) * (y[0] - y[2])
        if abs(d) < 1e-9: continue
        gx, gy = X[y0:y1, x0:x1], Y[y0:y1, x0:x1]
        u = ((y[1] - y[2]) * (gx - x[2]) + (x[2] - x[1]) * (gy - y[2])) / d; v = ((y[2] - y[0]) * (gx - x[2]) + (x[0] - x[2]) * (gy - y[2])) / d
        A[y0:y1, x0:x1][(u >= -.02) & (v >= -.02) & (1 - u - v >= -.02)] = 1
    for _ in range(10): A = (A + np.roll(A, 1, 0) + np.roll(A, -1, 0) + np.roll(A, 1, 1) + np.roll(A, -1, 1)) / 5
    img = np.dstack([np.ones((size, size))] * 3 + [A]).astype(np.float32)
    where = OUT.parent / "models"; where.mkdir(parents=True, exist_ok=True)
    b = oiio.ImageBuf(oiio.ImageSpec(size, size, 4, oiio.UINT8)); b.set_pixels(oiio.ROI(), img); b.write(str(where / "dex_hand_print.png"))


def dex_hand_slap():
    o = flat_hand()
    paint(o, "cosmos", PURPLE, sharp=180)
    bpy.context.view_layer.update()
    hand_print(o)
    arm((-1.45, .02, .62), (-1, 0, .42))


def dex_hand_thumb():
    P = [chunk((1.45, 1.9, 2.0), (-.25, 0, 0), bevel=.75, wonk=0)]
    for z, r in ((.62, .36), (.04, .37), (-.52, .35), (-1.02, .30)):                             # curled fingers
        P += finger([Vector(q) for q in ((-.30, -.80, z), (.55, -.62, z), (.72, .20, z), (.45, .72, z))], [r, r, r * .94, r * .86])
    P += finger([Vector(q) for q in ((-.35, .70, .45), (-.05, .62, 1.30), (.02, .50, 2.05), (-.05, .40, 2.75))], [.66, .48, .43, .40])
    o = fused(P, .085, 2200)
    paint(o, "cosmos", PURPLE, sharp=180)
    arm((-.90, -.05, -.20), (-1, 0, -.55))


def dex_hand_ring():
    for k, (r, th) in enumerate(((3.2, .17), (2.6, .10), (1.9, .07))):
        lit(ring(r, th, (0, 0, k * .04), n=36, m=6), GLOW)
    for k in range(9):
        a = k * tau / 9
        pts = [Vector((cos(a + t * 1.3) * (3.2 - t * 2.4), sin(a + t * 1.3) * (3.2 - t * 2.4), .02)) for t in (0, .3, .6, .9)]
        lit(tube(pts, [.16, .11, .06, .01], 5), GLOW)


def dex_hand():
    paint(chunk((.14, .12, .30), (-.02, 0, -.04), (0, -.28, 0), bevel=.3), "leather", DARK)                     # grip
    paint(chunk((.48, .24, .22), (.04, 0, .17), bevel=.26), "metal", PURPLE)
    paint(chunk((.10, .28, .26), (-.23, 0, .17), bevel=.3), "metal", DARK)
    paint(chunk((.14, .27, .25), (.30, 0, .17), bevel=.2), "metal", CHROME)
    dish = [(0, 0), (.06, 0), (.13, .03), (.22, .09), (.29, .17), (.265, .185), (.20, .12), (.11, .065), (0, .05)]
    o = paint(lathe(dish, 20), "silver", CHROME); o.rotation_euler = (0, pi / 2, 0); o.location = (.37, 0, .17)
    paint(tube([Vector((.40, 0, .17)), Vector((.66, 0, .17))], [.022, .016], 8), "metal", DARK)
    lit(ball(.050, (.68, 0, .17), n=2), PINK)
    for x, r in ((.47, .075), (.55, .055)):
        lit(ring(r, .013, (x, 0, .17), (0, pi / 2, 0), 16, 5), CYAN)
    for s in (1, -1):                                        # dials
        lit(ball(.042, (.02, s * .118, .19), (1, .5, 1), n=2), CYAN if s > 0 else PINK)
        lit(ball(.022, (.15, s * .12, .13), (1, .5, 1), n=1), GLOW)
    paint(tube([Vector((-.18, .07, .25)), Vector((-.30, .09, .55))], [.016, .010], 6), "silver", CHROME)
    lit(ball(.038, (-.305, .092, .57), n=2), PINK)
    # the little hand on top: an open white glove, palm to the front, ready
    paint(lathe([(0, 0), (.075, 0), (.072, .07), (0, .075)], 12), "cloth", SUIT).location = (-.03, 0, .27)
    lit(ring(.080, .014, (-.03, 0, .345), (0, 0, 0), 16, 5), GLOW)
    palm = [chunk((.09, .22, .18), (-.03, 0, .44), bevel=.45, wonk=0)]
    for y, L in ((-.078, .13), (-.026, .17), (.026, .18), (.078, .15)):
        palm += finger([Vector((-.03, y, .50)), Vector((-.03, y * 1.18, .52 + L * .6)), Vector((-.02, y * 1.32, .52 + L))], [.030, .028, .025])
    palm += finger([Vector((-.03, .08, .40)), Vector((-.02, .17, .46)), Vector((-.01, .20, .54))], [.040, .033, .028])
    paint(fused(palm, .014, 700), "cloth", WHITE, sharp=180)


BUILDINGS = {"dex_hand": dex_hand}
MODELS = {"dex_hand_slap": dex_hand_slap, "dex_hand_thumb": dex_hand_thumb, "dex_hand_ring": dex_hand_ring}
VIEW = {"dex_hand": (42, 22)}
