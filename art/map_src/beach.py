# Dead Beach: Spring Break Forever. Everything on the beach and the boardwalk. 1 unit = 100 game units; a player is about 1.2 tall.
#   sh tools/bl.sh modelkit art/map_src/beach.py [beach_surf ...] --preview art/previews/beach
# Colours are chosen for a low orange sun: greyer and a little cooler than they should look in the game.
SAND, SAND2, WET = (.47, .385, .275), (.40, .32, .22), (.29, .235, .175)
PLANK, PLANK2, WOOD, DARKWOOD = (.335, .27, .20), (.285, .225, .165), (.27, .185, .105), (.17, .115, .075)
CREAM, TEAL, CORAL, MUST, PINK, NAVY, PLUM = (.48, .43, .33), (.085, .25, .26), (.45, .15, .105), (.46, .31, .085), (.50, .215, .24), (.075, .12, .19), (.20, .10, .20)
LEAF, LEAF2, THATCH, THATCH2, BONE, DARK, ROPE = (.165, .235, .085), (.24, .28, .10), (.42, .315, .15), (.33, .235, .11), (.50, .455, .35), (.05, .04, .05), (.40, .315, .19)
WARM, HOT, AQUA, LIME, VIOLET = (.62, .22, .045), (.60, .018, .10), (.012, .27, .31), (.12, .50, .03), (.17, .035, .60)      # light, not paint: brighter ones burn out to white
V3, PI, TAU = Vector, math.pi, math.tau
def P(r, a, z=0): return Vector((r * math.cos(a), r * math.sin(a), z))
def shade(c, k): return tuple(max(0, min(1, x * k)) for x in c)
def rnd(seed): return random.Random(seed)

# ---------------------------------------------------------------------------------------------- small helpers
def chunk(size, at=(0, 0, 0), rot=(0, 0, 0), bevel=.18, wonk=.05, seed=0):
    """artkit's chunk with a single cut per edge: half the triangles, and there are thousands of planks here."""
    bpy.ops.mesh.primitive_cube_add(size=1, location=at, rotation=rot); o = bpy.context.object; o.data.transform(Matrix.Diagonal((*size, 1))); bm = bmesh.new(); bm.from_mesh(o.data); r = random.Random(seed)
    for v in bm.verts: v.co *= 1 + r.uniform(-wonk, wonk)
    bmesh.ops.bevel(bm, geom=bm.edges[:], offset=min(size) * bevel, segments=1, affect="EDGES"); bm.to_mesh(o.data); bm.free(); return o
def group(fn, at=(0, 0, 0), rot=(0, 0, 0), s=1):
    """Build something at the origin, then put all of it somewhere: turned, moved, resized. Its solids stay where they are."""
    old = set(bpy.context.scene.objects); fn(); bpy.context.view_layer.update()
    M = Matrix.Translation(Vector(at)) @ Euler(rot).to_matrix().to_4x4() @ Matrix.Scale(s, 4)
    new = [o for o in bpy.context.scene.objects if o not in old]
    for o in new: o.matrix_world = M @ o.matrix_world
    return new
from mathutils import Euler
def text(s, size=1, depth=.12, at=(0, 0, 0), rot=(math.pi / 2, 0, math.pi / 2)):
    """Raised letters like modelkit.text, with a third of the triangles (small ones have no soft edge at all)."""
    c = bpy.data.curves.new("t", "FONT"); c.body, c.size, c.extrude, c.bevel_depth, c.bevel_resolution, c.align_x, c.align_y, c.resolution_u, c.offset = s, size, depth / 2, size * .03 if size > .4 else 0, 0, "CENTER", "CENTER", 2 if size > .4 else 1, size * .02
    o = bpy.data.objects.new("t", c); bpy.context.scene.collection.objects.link(o); o.location, o.rotation_euler = at, rot
    bpy.context.view_layer.update(); m = bpy.data.objects.new("text", bpy.data.meshes.new_from_object(o)); m.matrix_world = o.matrix_world
    bpy.context.scene.collection.objects.link(m); bpy.data.objects.remove(o); bpy.context.view_layer.objects.active = m; return m
def slab(line, thick, at=(0, 0, 0), rot=(0, 0, 0), bevel=.03):
    """A flat cut-out: `line` = (y, z) points of the outline; it faces +X. Its edges are softly rounded."""
    q = [Vector((0, y, z)) for y, z in line]; n = len(q); area = sum(q[i].y * q[(i + 1) % n].z - q[(i + 1) % n].y * q[i].z for i in range(n)); sg = 1 if area > 0 else -1; inn = []
    for i in range(n):
        a, b = q[i] - q[i - 1], q[(i + 1) % n] - q[i]; m = lambda d: Vector((0, -d.z, d.y)).normalized() * sg if d.length > 1e-6 else Vector(); w = (m(a) + m(b)); inn.append(q[i] + (w.normalized() if w.length > 1e-6 else w) * bevel)
    h = thick / 2; X = lambda ps, x: [Vector((x, p.y, p.z)) for p in ps]; b = min(bevel, h * .8)
    V = X(inn, h) + X(q, h - b) + X(q, b - h) + X(inn, -h); F = [tuple(range(n)), tuple(range(4 * n - 1, 3 * n - 1, -1))]
    for k in range(3): F += [(k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i) for i in range(n)]
    o = mesh(V, F); o.location, o.rotation_euler = at, rot; return o
def loft(rings, caps=True):
    """Skin over rings of points (all the same count)."""
    n = len(rings[0]); V = [p for r in rings for p in r]; F = [(k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i) for k in range(len(rings) - 1) for i in range(n)]
    if caps: F += [tuple(reversed(range(n))), tuple(range(len(V) - n, len(V)))]
    return mesh(V, F)
def panel(rows, a0, a1, thick=.05):
    """One stripe of a tent or an umbrella: a strip through (radius, height) rows between two angles."""
    A = (a0, (a0 + a1) / 2, a1); V = [P(max(r - k * thick * .6, 0), a, z - k * thick) for k in (0, 1) for r, z in rows for a in A]; n = len(rows); m = 3 * n; F = []
    for i in range(n - 1):
        for j in (0, 1): a = i * 3 + j; F += [(a, a + 1, a + 4, a + 3), tuple(x + m for x in (a + 3, a + 4, a + 1, a))]
        F += [(i*3, i*3+3, i*3+3+m, i*3+m), (i*3+2, i*3+2+m, i*3+5+m, i*3+5)]
    e = 3 * (n - 1); F += [(0, m, 1 + m, 1), (1, 1 + m, 2 + m, 2), (e + 1, e + 1 + m, e + m, e), (e + 2, e + 2 + m, e + 1 + m, e + 1)]; return mesh(V, F)
def planks(y0, y1, z0, z1, x, cols, n, thick=.10, seed=0):
    """A wall of upright boards facing +X."""
    r = rnd(seed); w = (y1 - y0) / n
    for i in range(n): paint(chunk((thick, w * .95, z1 - z0 + r.uniform(-.03, .05)), (x + r.uniform(-.015, .015), y0 + (i + .5) * w, (z0 + z1) / 2), (r.uniform(-.012, .012), 0, 0), bevel=.16, wonk=.03, seed=seed * 50 + i), "wood", shade(cols[i % len(cols)], r.uniform(.88, 1.1)))
def side(x0, x1, z0, z1, y, cols, n, thick=.10, seed=0):
    r = rnd(seed + 7); w = (x1 - x0) / n
    for i in range(n): paint(chunk((w * .95, thick, z1 - z0), (x0 + (i + .5) * w, y, (z0 + z1) / 2), bevel=.16, wonk=.03, seed=seed * 50 + i), "wood", shade(cols[i % len(cols)], r.uniform(.88, 1.1)))
def sheets(W, x0, z0, x1, z1, cols, n, seed=0):
    """A roof of boards or iron sheets, W wide, running from the low front edge (x0, z0) to (x1, z1)."""
    r = rnd(seed + 3); w = W / n; L = math.hypot(x1 - x0, z1 - z0); a = math.atan2(z1 - z0, x0 - x1)
    for i in range(n):
        k = r.uniform(-.06, .06); paint(chunk((L + abs(k), w * 1.0, .07), ((x0 + x1) / 2 + k, -W / 2 + (i + .5) * w, (z0 + z1) / 2 + .025 * (i % 2)), (r.uniform(-.015, .015), a, 0), bevel=.3, wonk=.02, seed=i), "metal", shade(cols[i % len(cols)], r.uniform(.88, 1.12)))
def bone(a, b, r=.045, col=BONE):
    a, b = Vector(a), Vector(b); d = (b - a).normalized(); s = d.orthogonal().normalized()
    paint(tube([a, a.lerp(b, .15), a.lerp(b, .5), a.lerp(b, .85), b], [r * 1.25, r * .85, r * .75, r * .85, r * 1.25], 7), "bone", col)
    for p in (a, b):
        for k in (1, -1): paint(blob(r * 1.25, p + s * r * .75 * k, n=1), "bone", col)
def skull(s=.2, col=BONE, glasses=False):
    """A skull looking along +X, its middle at the origin."""
    paint(blob(s, (0, 0, s * .12), (1.02, .92, .96), 3, .05), "bone", col); paint(chunk((s * .95, s * 1.12, s * .62), (s * .34, 0, -s * .72), bevel=.3), "bone", col); paint(chunk((s * .75, s * 1.0, s * .28), (s * .36, 0, -s * 1.16), (0, .14, 0), bevel=.35), "bone", shade(col, .92))
    paint(chunk((s * .2, s * .86, s * .14), (s * .78, 0, -s * .96), bevel=.2), "flat", DARK)
    for k in range(5): paint(chunk((s * .16, s * .15, s * .2), (s * .82, (k - 2) * s * .18, -s * .90), bevel=.2, seed=k), "bone", STUFF.tooth)
    paint(chunk((s * .2, s * .2, s * .24), (s * .90, 0, -s * .36), (0, 0, .78), bevel=.3), "flat", DARK)
    if glasses:
        for y in (1, -1): paint(ball(s * .36, (s * .84, y * s * .42, s * .06), (.35, 1.05, .82), 2), "chitin", (.07, .06, .09)); paint(tube([(s * .80, y * s * .75, s * .10), (s * .1, y * s * .98, s * .14)], [s * .06] * 2, 5), "metal", CORAL)
        paint(tube([(s * 1.0, s * .15, s * .12), (s * 1.0, -s * .15, s * .12)], [s * .07] * 2, 5), "metal", CORAL)
    else:
        for y in (1, -1): paint(ball(s * .27, (s * .80, y * s * .40, s * .02), (.6, 1, 1.05), 2), "flat", DARK)
def ribs(length=.42, w=.17, n=4):
    """A ribcage lying on its back along -X (neck at the origin), belly up."""
    for i in range(n):
        x = -.06 - i * length / n; k = w * (1 - .12 * abs(i - 1)); pts = [(x, k * math.cos(a), .10 + k * .72 * math.sin(a)) for a in [-.5 + (PI + 1) * j / 8 for j in range(9)]]; paint(tube(pts, [.030] * 9, 6), "bone", BONE)
    paint(chunk((length * .8, .07, .04), (-length * .45, 0, .235), bevel=.3), "bone", BONE); paint(tube([(0, 0, .03), (-length - .22, 0, .03)], [.045, .045], 7), "bone", shade(BONE, .9))
    paint(blob(.13, (-length - .26, 0, .07), (.8, 1.25, .7), 2), "bone", BONE)
def glass(at, col=CORAL, umb=MUST):
    """A coconut with a straw and a paper umbrella."""
    at = Vector(at); paint(blob(.105, at, (1, 1, .92), 2), "fur", (.20, .125, .075)); paint(lathe([(0, .0), (.085, 0), (.08, .02), (0, .02)], 12), "bone", CREAM).location = at + V3((0, 0, .075)); paint(tube([at + V3((0, .03, .06)), at + V3((.05, .06, .26))], [.013, .013], 5), "gel", col)
    paint(tube([at + V3((0, -.03, .06)), at + V3((-.02, -.09, .24))], [.008] * 2, 4), "wood", WOOD); o = paint(lathe([(.13, 0), (.07, .045), (0, .065), (0, .05), (.13, -.012)], 8), "cloth", umb); o.location = at + V3((-.02, -.09, .20)); o.rotation_euler = (.35, 0, 0)
def boardline(L, W, n=40, tail=.25):
    """The outline of a surfboard standing up, the nose at the top."""
    out = []
    for i in range(n):
        a = i * TAU / n; z = -math.cos(a); w = W / 2 * (1 - abs(z) ** 2.6) ** .62 if abs(z) < 1 else 0; w *= 1.05 - .10 * z
        if z < -.86: w = max(w, W * tail * (1 - (abs(z) - .86) * 1.5))
        out.append((w * (1 if a < PI else -1), z * L / 2))
    return out
def bitten(line, y, z, r):
    """Take a round bite out of an outline."""
    out = []
    for p in line:
        d = Vector((p[0] - y, p[1] - z)); L = d.length
        if L < r: k = r * (.86 + .14 * abs(math.sin(math.atan2(d.y, d.x) * 6))) / max(L, 1e-4); p = (y + d.x * k, z + d.y * k)
        out.append(p)
    return out
def surfboard(L, W, col, stripe, at, rot, bite=None, fins=True):
    def go():
        line = boardline(L, W)
        if bite: line = bitten(line, *bite)
        paint(slab(line, .085, bevel=.04), "gel", col, sharp=50)
        paint(slab([(-.035, -L * .47), (.035, -L * .47), (.035, L * .47), (-.035, L * .47)], .02, (.045, 0, 0), bevel=.004), "cloth", stripe)
        for z in (.20, .27): paint(slab([(-W * .44, L * z), (W * .44, L * z), (W * .42, L * (z + .045)), (-W * .42, L * (z + .045))], .02, (.043, 0, 0), bevel=.004), "cloth", stripe)
        if fins:
            for y in (0, .12, -.12): paint(slab([(-.09, 0), (.08, 0), (.12, .15), (.05, .13)], .03, (-.05, y, -L * .40 + (0 if y else -.04)), (0, 0, PI / 2), .008), "chitin", DARK)
    return group(go, at, rot)
def nails(pts, r=.02): [paint(ball(r, p, n=1), "metal", STUFF.iron) for p in pts]
def rope(a, b, sag=.2, r=.03, n=8, col=ROPE):
    a, b = Vector(a), Vector(b); paint(tube([a.lerp(b, i / n) - V3((0, 0, 4 * sag * i / n * (1 - i / n))) for i in range(n + 1)], [r] * (n + 1), 6), "fur", col)
def octasolid(r, h, z=None, n=2):
    for k in range(n * 2): solid((r * 1.92, r * .80, h), (0, 0, h / 2 if z is None else z), k * 90 / n)
def star(r, at, rot=(0, 0, 0), col=CORAL, s=5):
    """A starfish."""
    q = [((r if i % 2 == 0 else r * .42) * math.cos(i * PI / s), (r if i % 2 == 0 else r * .42) * math.sin(i * PI / s)) for i in range(2 * s)]; V = [(x, y, 0) for x, y in q] + [(0, 0, r * .30)]; o = paint(mesh(V, [(i, (i + 1) % (2 * s), 2 * s) for i in range(2 * s)] + [tuple(range(2 * s - 1, -1, -1))]), "skin", col, moles=5); o.location, o.rotation_euler = at, rot
def shell(r, at, rot=(0, 0, 0), col=PINK):
    """A scallop, lying open side down."""
    n = 9; V, F = [(0, 0, 0), (0, 0, r * .12)], []
    for i in range(n):
        a = -1.15 + 2.3 * i / (n - 1); k = r * (1 + .05 * (i % 2)); V += [(k * math.cos(a), k * math.sin(a), 0), (k * .55 * math.cos(a), k * .55 * math.sin(a), r * (.42 + .08 * (i % 2)))]
    for i in range(n - 1): a = 2 + 2 * i; F += [(a, a + 2, a + 3, a + 1), (a + 1, a + 3, 1), (a, 0, a + 2)]
    F += [(0, 2, 3, 1), (0, 1, 2 * n + 1, 2 * n)]; o = paint(mesh(V, F), "bone", col); o.location, o.rotation_euler = at, rot

# ---------------------------------------------------------------------------------------------- the boardwalk
def deck_(seed, broken=False):
    r = rnd(seed); n = 12; w = 5 / n; paint(chunk((4.98, 4.98, .12), (0, 0, .07), bevel=.02), "flat", (.055, .042, .036))
    for i in range(n):
        y = -2.5 + (i + .5) * w; cuts = sorted(r.sample([-1.6, -.8, 0, .7, 1.5], 1)); xs = [-2.5] + cuts + [2.5]
        for a, b in zip(xs, xs[1:]):
            c = shade((PLANK, PLANK2, (.31, .265, .215))[r.randrange(3)], r.uniform(.86, 1.12))
            if broken and abs(y) < .7 and a < .2 < b:                                                # a hole, with somebody in it
                for p, q in ((a, -.55 + r.uniform(-.2, .1)), (.75 + r.uniform(-.1, .2), b)): paint(chunk((q - p, w * .93, .10), ((p + q) / 2, y, .185), (0, r.uniform(-.03, .03), 0), bevel=.14, wonk=.04, seed=i), "wood", c)
                continue
            paint(chunk((b - a - .02, w * .93, .10), ((a + b) / 2, y, .185 + r.uniform(-.008, .012)), (r.uniform(-.012, .012), r.uniform(-.004, .004), 0), bevel=.14, wonk=.025, seed=seed * 9 + i), "wood", c, shift=0)
        nails([(x, y + s * w * .28, .238) for x in (-2.3, 2.3) for s in (1, -1)], .016)
    for s in (1, -1): paint(chunk((.10, 5, .20), (s * 2.46, 0, .10), bevel=.12), "wood", DARKWOOD)
    solid((5, 5, .24), (0, 0, .12))
def deck_a(): deck_(1)
def deck_b(): deck_(2)
def deck_c():
    deck_(3, True)
    for k, (y, x) in enumerate(((-.18, .1), (.20, -.02))):                                             # two hands reach out of the hole
        paint(tube([(x, y, -.1), (x + .02, y, .30), (x + .05, y * 1.1, .46)], [.075, .062, .075], 8), "skin", SKIN.green, moles=2)
        for f in range(4): a = (f - 1.5) * .35; paint(tube([(x + .05, y * 1.1 + a * .12, .48), (x + .12, y * 1.1 + a * .28, .60), (x + .20, y * 1.1 + a * .30, .56)], [.030, .028, .020], 6), "skin", SKIN.green)
def ramp():                                                                                           # broad steps from the boards down to the sand
    for k in range(2): paint(chunk((.52, 2.9, .13), (.24 + k * .42, 0, .15 - k * .085), bevel=.15, seed=k), "wood", (PLANK, PLANK2)[k])
    for s in (1, -1): paint(tube([(0, s * 1.55, 0), (0, s * 1.55, .85)], [.09, .075], 9), "wood", WOOD); lit(ball(.085, (0, s * 1.55, .92)), WARM)
def tape():                                                                                           # 2.5 units of stakes and red-and-cream tape along Y: do not touch the monster
    for s in (1, -1): paint(tube([(0, s * 1.22, -.2), (.02 * s, s * 1.22, .98)], [.055, .045], 7), "wood", WOOD)
    for z, sag in ((.84, .10), (.50, .15)):
        n = 14
        for i in range(n):
            t0, t1 = i / n, (i + 1) / n; p = lambda t: Vector((.05 + .03 * math.sin(t * 9), -1.22 + 2.44 * t, z - sag * 4 * t * (1 - t))); a, b = p(t0), p(t1); d = b - a
            paint(chunk((.022, d.length * 1.04, .105), (a + b) / 2, (math.atan2(d.z, d.y), .18 * math.sin(t0 * 7), 0), bevel=.1, wonk=0), "cloth", CORAL if i % 2 else CREAM)
    solid((.2, 2.5, 1.1), (0, 0, .5))
def rail():                                                                                           # 5 units of posts and rope along Y
    for y in (-2.45, 0): paint(tube([(0, y, -.2), (0, y, .70), (.01, y, .92)], [.10, .095, .085], 9), "wood", shade(WOOD, .9)); paint(ring(.10, .032, (0, y, .74), n=12, m=6), "fur", ROPE); solid((.24, .24, 1.2), (0, y, .5))
    rope((0, -2.45, .74), (0, 0, .74), .16, .034); rope((0, 0, .74), (0, 2.55, .74), .16, .034)
def pile():                                                                                           # a pier post standing in the water
    paint(tube([(0, 0, -.6), (0, 0, .5), (.02, .01, 1.25)], [.17, .165, .15], 11), "wood", DARKWOOD); paint(lathe([(0, 0), (.17, 0), (.15, .06), (0, .08)], 11), "wood", PLANK).location = (.02, .01, 1.23)
    for z in (.30, .37, .44): paint(ring(.175, .028, (0, 0, z), n=14, m=6), "fur", ROPE)
    r = rnd(3)
    for k in range(9): a = r.uniform(0, TAU); paint(lathe([(.045, 0), (.03, .035), (.015, .035)], 7), "bone", (.38, .36, .32)).matrix_world = Matrix.Translation(P(.165, a, r.uniform(-.05, .25))) @ P(1, a).to_track_quat("Z", "Y").to_matrix().to_4x4()
    solid((.32, .32, 1.6), (0, 0, .5))

def surf():
    W, D, H = 5.2, 2.8, 2.45
    planks(-W / 2, -.62, .0, H, D / 2, [TEAL], 6, seed=1); planks(.62, W / 2, .0, H, D / 2, [TEAL], 6, seed=2); planks(-.62, .62, 1.85, H, D / 2, [TEAL], 3, seed=3)
    side(-D / 2, D / 2, 0, H, W / 2, [TEAL], 6, seed=4); side(-D / 2, D / 2, 0, H, -W / 2, [TEAL], 6, seed=5); paint(chunk((.1, W, H), (-D / 2, 0, H / 2)), "wood", TEAL)
    paint(chunk((.2, 1.2, 1.85), (D / 2 - .35, 0, .92)), "flat", DARK)
    for s in (1, -1): paint(chunk((.14, .13, 1.95), (D / 2 + .05, s * .66, .97)), "wood", CREAM)
    paint(chunk((.14, 1.5, .15), (D / 2 + .05, 0, 1.95)), "wood", CREAM)
    for k in range(9): paint(tube([(D / 2 + .03, -.56 + k * .14, 1.86), (D / 2 + .05, -.56 + k * .14 + .03 * math.sin(k), .75 + .16 * (k % 3))], [.022, .026], 5), "bone", (CORAL, CREAM, MUST)[k % 3])  # bead curtain
    sheets(W + .7, D / 2 + .75, H - .10, -D / 2 - .2, H + 1.05, [CORAL, shade(CORAL, .82), (.40, .19, .11)], 14)
    for s in (1, -1): paint(slab([(-D / 2, H - .1), (D / 2, H - .1), (D / 2, H + .02), (-D / 2, H + .95)], .10, (0, s * W / 2, 0), (0, 0, PI / 2), .01), "wood", TEAL)
    # the sign: one enormous board, bitten
    line = bitten([(-z, y) for y, z in boardline(6.0, 1.25)], 2.55, .72, .62); paint(slab(line, .16, (D / 2 + .35, 0, H + .72), (0, -.12, 0), .06), "gel", CREAM, sharp=50)
    paint(slab([(-z, y) for y, z in boardline(5.3, .98)], .04, (D / 2 + .43, -.12, H + .71), (0, -.12, 0), .01), "gel", NAVY, sharp=50)
    lit(text("SURF'S DEAD", .66, .08, (D / 2 + .48, -.12, H + .71)), HOT)
    for s in (1, -1): paint(tube([(D / 2 + .1, s * 1.7, H - .1), (D / 2 + .28, s * 1.7, H + .45)], [.06, .06], 7), "wood", WOOD)
    for k, (y, c, st, L) in enumerate(((-2.25, MUST, CORAL, 2.25), (-1.62, CREAM, TEAL, 2.05), (-1.02, CORAL, CREAM, 2.15), (1.05, PINK, NAVY, 2.1), (1.68, CREAM, CORAL, 2.3), (2.28, MUST, NAVY, 1.95))):
        surfboard(L, .52, c, st, (D / 2 + .36, y, L / 2 + .03), (.03 * (k % 3 - 1), -.13, 0), (.30, .35, .26) if k == 4 else None, False)
    group(lambda: skull(.19), (D / 2 + .16, -.05, H - .14 + .02), (0, .1, 0)); bone((D / 2 + .12, -.42, H - .30), (D / 2 + .12, .36, H - .02), .035); bone((D / 2 + .12, .36, H - .30), (D / 2 + .12, -.42, H - .02), .035)
    solid((D + .7, W + .1, 3.4), (.15, 0, 1.7)); lamp((D / 2 + 1.1, 0, 1.7), WARM, 6, .9); lamp((D / 2 + 1.0, 0, H + 1.0), HOT, 5, .7)

def tikiface(w, h, col, eyes=LIME, hat=True, seed=0):
    """A carved totem of two faces, looking along +X. Stands on the ground."""
    r = rnd(seed); n = 2; f = h / n
    paint(tube([(0, 0, 0), (0, 0, h * .5), (0, 0, h)], [w * .52, w * .47, w * .50], 10), "wood", shade(col, .8))
    for i in range(n):
        z = i * f; c = (col, shade(CORAL, .9), shade(TEAL, 1.0))[(i + seed) % 3]
        paint(chunk((w * 1.02, w * 1.08, f * .92), (0, 0, z + f * .48), bevel=.22, wonk=.03, seed=i + seed), "wood", c)
        paint(chunk((w * .3, w * 1.16, f * .15), (w * .48, 0, z + f * .80), (0, .25, 0), bevel=.25), "wood", shade(col, .62))     # brow
        paint(chunk((w * .34, w * .24, f * .34), (w * .56, 0, z + f * .55), (0, .18, 0), bevel=.3), "wood", shade(col, 1.15))      # nose
        for s in (1, -1): lit(ball(w * .13, (w * .53, s * w * .28, z + f * .62), (.5, 1.2, .75)), eyes); paint(ring(w * .17, w * .045, (w * .52, s * w * .28, z + f * .62), (0, PI / 2, 0), 14, 6), "bone", CREAM); paint(chunk((w * .22, w * .22, f * .42), (0, s * w * .60, z + f * .55), bevel=.3), "wood", shade(c, .85))
        paint(chunk((w * .12, w * .82, f * .26), (w * .50, 0, z + f * .22), bevel=.35), "flat", DARK)
        for k in range(6): paint(chunk((w * .11, w * .11, f * (.12 if (k + i) % 2 else .16)), (w * .55, (k - 2.5) * w * .135, z + f * (.29 if k % 2 else .15)), bevel=.2, seed=k), "bone", STUFF.tooth)
    if hat:
        for k in range(11): a = k * TAU / 11; paint(spike(P(w * .30, a, h - .02), P(.55, a, 1), .34 + .1 * (k % 2), .06, (0, 0, -.05), 6, 4), "fur", (LEAF, LEAF2, THATCH)[k % 3])
def thatch(rows, n=26, cols=(THATCH, THATCH2), seed=0):
    """Layers of straw: rows of (radius x, radius y, height, drop)."""
    for i, (rx, ry, z, drop) in enumerate(rows):
        pts = [Vector((rx * math.cos(a) * (1 if abs(math.cos(a)) < .8 else .97), ry * math.sin(a), z)) for a in [k * TAU / n for k in range(n)]]
        paint(cloth_ring(pts, drop, 1.42, .06, .55, seed + i), "fur", cols[i % len(cols)])
def tiki():
    for y in (-2.1, -.7, .7, 2.1): paint(chunk((.16, 1.36, .95), (1.02, y, .5), bevel=.1), "wood", shade(WOOD, 1.0 if y * y < 1 else .9))
    for i in range(23): paint(tube([(1.13, -2.75 + i * .25, .03), (1.13, -2.75 + i * .25, .98)], [.085, .08], 8), "bone", (MUST if i % 2 else (.40, .32, .13)))                                                             # bamboo front
    for z in (.18, .82): paint(tube([(1.2, -2.85, z), (1.2, 2.85, z)], [.05, .05], 7), "fur", ROPE)
    paint(chunk((.78, 6.0, .13), (1.05, 0, 1.06), bevel=.25, seed=2), "wood", shade(WOOD, 1.25)); paint(chunk((.14, 5.2, 2.2), (-1.2, 0, 1.1)), "wood", DARKWOOD)
    for s in (1, -1): paint(chunk((2.2, .14, 1.0), (0, s * 2.75, .5)), "wood", WOOD); paint(tube([(-1.1, s * 2.7, 0), (-1.1, s * 2.7, 2.6)], [.11, .10], 9), "wood", WOOD); group(lambda: tikiface(.62, 2.45, (.30, .20, .11), LIME if s > 0 else HOT, True, 1 if s > 0 else 0), (1.15, s * 3.2, 0))
    r = rnd(5)
    for z in (1.25, 1.72):                                                                             # the shelf with bottles
        paint(chunk((.34, 4.6, .07), (-1.0, 0, z)), "wood", WOOD)
        for k in range(15): y = -2.1 + k * .30; h = r.uniform(.8, 1.15); paint(lathe([(0, 0), (.075, 0), (.08, .17 * h), (.028, .26 * h), (.030, .34 * h), (0, .345 * h)], 9), "gel", (TEAL, CORAL, MUST, (.14, .26, .10), PLUM)[r.randrange(5)]).location = (-.98, y, z + .035)
    for k, y in enumerate((-1.9, -.5, 1.25)): glass((1.15, y, 1.22), (CORAL, HOT, TEAL)[k], (MUST, PINK, CREAM)[k])
    group(lambda: skull(.17), (1.05, .45, 1.32), (0, 0, .4)); paint(lathe([(.10, .10), (.13, .14), (.0, .17)], 10), "gel", (.30, .42, .10)).location = (1.05, .45, 1.32)
    for y in (-2.0, -.7, .7, 2.0): paint(lathe([(0, .62), (.23, .62), (.25, .68), (.20, .74), (0, .75)], 12), "leather", CORAL).location = (1.85, y, 0); paint(tube([(1.85, y, 0), (1.85, y, .64)], [.10, .06], 8), "wood", WOOD); paint(lathe([(0, 0), (.20, 0), (.16, .06), (0, .07)], 12), "wood", DARKWOOD).location = (1.85, y, 0)
    thatch([(1.72, 3.35, 2.72, .62), (1.42, 2.90, 3.06, .62), (1.10, 2.42, 3.40, .60), (.76, 1.88, 3.74, .58), (.42, 1.25, 4.04, .52), (.10, .55, 4.26, .42)])
    paint(loft([[Vector((k * 1.72 * math.cos(a), k * 3.4 * math.sin(a) if k > .3 else .9 * math.sin(a), z)) for a in [j * TAU / 20 for j in range(20)]] for k, z in ((.98, 2.5), (.60, 3.2), (.06, 3.95))]), "fur", THATCH2)
    paint(chunk((.14, 3.5, .74), (2.10, 0, 2.72), (0, -.14, 0), bevel=.16, seed=8), "wood", DARKWOOD)
    for s in (1, -1): rope((1.5, s * 1.4, 3.2), (2.08, s * 1.4, 3.05), 0, .03)
    lit(text("TIKI TOMB", .60, .08, (2.20, 0, 2.72), (PI / 2 - .0, -.0, PI / 2)), WARM)
    solid((3.3, 6.0, 3.5), (.15, 0, 1.75)); [solid((.7, .7, 3), (1.15, s * 3.2, 1.5)) for s in (1, -1)]; lamp((1.9, 0, 1.75), WARM, 6, 1.1); lamp((1.9, 3.2, 1.6), LIME, 3.5, .5)

def cabinet(col, screen, seed=0):                                                                       # an arcade machine
    side_ = [(-.42, 0), (.36, 0), (.36, .80), (.52, .92), (.50, 1.02), (.26, 1.12), (.12, 1.62), (.36, 1.80), (.36, 2.0), (-.42, 2.0)]
    for s in (1, -1): paint(slab(side_, .07, (0, s * .37, 0), (0, 0, -PI / 2), .02), "wood", col)
    paint(chunk((.70, .70, .86), (-.05, 0, .43)), "wood", shade(col, .7)); paint(chunk((.6, .70, 1.1), (-.12, 0, 1.4)), "flat", DARK); lit(chunk((.04, .58, .44), (.20, 0, 1.37), (0, -.27, 0), bevel=.1), screen)
    lit(chunk((.10, .66, .17), (.33, 0, 1.90), bevel=.15), WARM); paint(chunk((.34, .68, .06), (.38, 0, .98), (0, .2, 0)), "metal", STUFF.iron)
    paint(tube([(.42, .16, .98), (.42, .16, 1.14)], [.016] * 2, 5), "metal", STUFF.steel); paint(ball(.05, (.42, .16, 1.16), n=2), "gel", CORAL); [paint(ball(.034, (.44, -.06 - .1 * k, 1.01), n=1), "gel", (MUST, TEAL)[k]) for k in (0, 1)]
def arcade():
    W, D, H = 5.2, 2.7, 2.6
    planks(-W / 2, -W / 2 + .55, 0, H, D / 2, [PLUM, NAVY], 2, seed=1); planks(W / 2 - .55, W / 2, 0, H, D / 2, [NAVY, PLUM], 2, seed=2)
    side(-D / 2, D / 2, 0, H, W / 2, [PLUM, NAVY], 6, seed=4); side(-D / 2, D / 2, 0, H, -W / 2, [PLUM, NAVY], 6, seed=5); paint(chunk((.1, W, H), (-D / 2, 0, H / 2)), "flat", (.07, .045, .09)); paint(chunk((D, W, .06), (0, 0, .03)), "wood", PLUM)
    for k, (c, sc) in enumerate(((CORAL, AQUA), (TEAL, HOT), (MUST, LIME), (PINK, VIOLET))): group(lambda: cabinet(c, sc, k), (.35 + .06 * (k % 2), -1.56 + k * 1.04, .05), (0, 0, .05 * (k - 1.5)))
    paint(chunk((.35, W + .25, .95), (D / 2 + .06, 0, H + .1), bevel=.12), "wood", NAVY); lit(text("ARCADE", .92, .10, (D / 2 + .27, 0, H + .10)), HOT)
    for k in range(17): y = -W / 2 + .05 + k * (W - .1) / 16; [lit(ball(.055, (D / 2 + .25, y, z), n=1), WARM) for z in (H + .54, H - .34)]
    paint(chunk((D + .2, W + .2, .14), (-.05, 0, H + .5), bevel=.2), "metal", shade(NAVY, 1.15))
    # the biggest joystick in the state
    paint(lathe([(0, 0), (1.05, 0), (.95, .22), (.42, .40), (0, .42)], 20), "leather", (.09, .08, .10)).location = (-.1, -.75, H + .55); paint(tube([(-.1, -.75, H + .9), (.12, -.62, H + 1.75)], [.13, .11], 10), "metal", STUFF.steel); paint(ball(.50, (.18, -.58, H + 2.05), n=3), "gel", CORAL)
    for k, c in enumerate((MUST, TEAL)): x, y = .35 - k * .75, 1.15 + k * .55; paint(lathe([(0, 0), (.50, 0), (.50, .10), (0, .11)], 18), "metal", STUFF.iron).location = (x, y, H + .56); paint(lathe([(0, .26), (.24, .25), (.38, .18), (.40, 0), (0, 0)], 18), "gel", c).location = (x, y, H + .62)
    solid((D + .5, W + .1, 4.4), (.1, 0, 2.2)); lamp((D / 2 + .7, 0, 1.4), VIOLET, 5, .9); lamp((D / 2 + 1.0, 0, H + .1), HOT, 5, .8)

def freeze():
    """BRAIN FREEZE: a round kiosk under an enormous scoop of brain ice cream with an eyeball for a cherry."""
    n = 14; WAF, WAF2, BR = (.42, .275, .115), (.33, .20, .08), (.50, .255, .27)
    for i in range(n):
        a = i * TAU / n
        if i in (0, 1, n - 1): continue
        paint(chunk((.12, .62, 1.02), P(1.42, a, .51), (0, 0, a), bevel=.12, seed=i), "wood", CREAM if i % 2 else PINK)
    for i in (0, 1, n - 1): a = i * TAU / n; paint(chunk((.12, .62, 1.02), P(1.42, a, .51), (0, 0, a), bevel=.12, seed=i), "wood", CREAM if i % 2 else PINK)
    paint(lathe([(1.18, 1.0), (1.72, 1.0), (1.76, 1.06), (1.72, 1.13), (1.18, 1.13)], 24), "wood", WOOD); paint(tube([(0, 0, 0), (0, 0, 2.2)], [.75, .75], 14), "flat", DARK)
    for i in range(4): a = PI / 4 + i * PI / 2; paint(tube([P(1.35, a, 1.1), P(1.35, a, 2.15)], [.085, .075], 8), "wood", CREAM)
    # waffle cone rim: a ring of crossing ridges
    paint(lathe([(1.30, 2.0), (1.95, 2.02), (2.02, 2.32), (1.90, 2.55), (1.2, 2.5)], 28), "bone", WAF)
    for i in range(28): a = i * TAU / 28; [paint(tube([P(1.99, a, 2.04), P(2.05, a + k * .11, 2.30), P(1.93, a + k * .2, 2.54)], [.035] * 3, 5), "bone", WAF2) for k in (1, -1)]
    # the scoop: a brain
    paint(blob(1.72, (0, 0, 2.75), (1.05, 1, .86), 4, .05), "gel", BR); r = rnd(4)
    for s in (1, -1):
        for j in range(9):
            pts, a, b = [], r.uniform(.2, 1.3) + j * .26 - .8, r.uniform(-.1, .25); ph = r.uniform(0, 6)
            for k in range(11):
                u = k / 10; th = .12 + u * 1.45; az = (.35 + j * .31) + .20 * math.sin(k * 1.9 + ph); q = Vector((math.cos(az) * math.sin(th), s * math.sin(az) * math.sin(th) * .92 + s * .07, math.cos(th))); d = .20 * (1 if 0 < k < 10 else .6); pts.append(Vector((q.x * 1.80, q.y * 1.71, 2.75 + q.z * 1.48)))
            paint(tube(pts, [.17] + [.185] * 9 + [.14], 8), "gel", shade(BR, r.uniform(.93, 1.10)))
    for i in range(11): a = i * TAU / 11 + .1; L = (.42, .75, .30, .58)[i % 4]; paint(tube([P(1.78, a, 2.75), P(2.02, a, 2.50), P(2.06, a, 2.45 - L), P(2.05, a, 2.38 - L)], [.20, .20, .13, .08], 8), "gel", BR)                                   # drips
    o = paint(ball(1, (.1, .1, 4.42), (.44, .44, .42), 3), "bone", (.56, .53, .45)); lit(ball(.13, (.52, .06, 4.50), (.4, 1, 1)), (1, .75, .15)); paint(ring(.19, .06, (.47, .07, 4.49), (0, PI / 2 - .15, 0), 16, 6), "gel", TEAL); paint(tube([(0, .1, 4.8), (-.12, .12, 5.05), (-.4, .1, 5.2)], [.05, .04, .03], 6), "gel", CORAL)
    o = paint(chunk((.16, .5, 1.5), (-.55, -1.05, 4.25), (.42, -.1, 0), bevel=.2), "bone", WAF); paint(chunk((.18, .52, .06), (-.55, -1.05, 4.25), (.42, -.1, 0)), "bone", WAF2)
    paint(chunk((.12, 2.9, .56), (2.02, 0, 1.76), (0, -.05, 0), bevel=.18), "wood", TEAL); lit(text("BRAIN FREEZE", .41, .07, (2.11, 0, 1.76)), AQUA)
    for k in range(3): o = paint(lathe([(0, 0), (.10, .26), (.085, .27), (0, .2)], 10), "bone", WAF); o.location = (1.5, .75 - k * .5, 1.13); paint(blob(.105, (1.5, .75 - k * .5, 1.45), n=2, seed=k), "gel", (BR, (.36, .40, .18), CREAM)[k])
    octasolid(1.75, 3.2); lamp((2.4, 0, 1.6), AQUA, 5, .9)

def cabins(cols=((TEAL, CREAM), (CORAL, CREAM), (MUST, NAVY)), taken=1):                                # three changing huts; one is taken
    for k, (a, b) in enumerate(cols):
        y, W, D, H = (k - 1) * 1.62, 1.36, 1.4, 2.0; planks(y - W / 2, y + W / 2, 0, H, D / 2, [a, b], 6, seed=k + 1); side(-D / 2, D / 2, 0, H, y + W / 2, [a, b], 5, seed=k + 3); side(-D / 2, D / 2, 0, H, y - W / 2, [a, b], 5, seed=k + 6)
        for x in (D / 2, -D / 2): paint(slab([(-W / 2, 0), (W / 2, 0), (0, .62)], .10, (x, y, H), bevel=.02), "wood", a)
        for s in (1, -1): paint(chunk((D + .34, 1.02, .09), (0, y + s * .37, H + .34), (-s * .74, 0, 0), bevel=.2), "wood", b)
        paint(chunk((.10, .82, 1.58), (D / 2 + .05, y, .80), bevel=.12), "wood", shade(b, .92)); paint(chunk((.06, .5, .40), (D / 2 + .10, y, 1.24), bevel=.1), "flat", DARK) if k == taken else [paint(ball(.055, (D / 2 + .09, y + .12 * j, 1.2), (.5, 1, 1.5), n=1), "flat", DARK) for j in (-1, 1)]
        paint(ball(.05, (D / 2 + .13, y - .30, .82), n=1), "gold", (.42, .30, .12)); star(.17, (D / 2 + .10, y, H + .24), (0, PI / 2, 0), CREAM if k == 0 else MUST if k == 1 else CORAL)
        if k == taken: [lit(ball(.075, (D / 2 + .12, y + s * .12, 1.27), (.5, 1, 1)), (1, .75, .1)) for s in (1, -1)]; [paint(tube([(D / 2 + .11, y + s * .19, 1.04), (D / 2 + .18, y + s * .19, 1.00)], [.05, .04], 6), "skin", SKIN.green) for s in (1, -1)]
    solid((1.6, 4.9, 2.8), (0, 0, 1.4))
def cabins_b(): cabins(((CORAL, CREAM), (NAVY, CREAM), (TEAL, MUST)), 9)                                # the free ones, so that a row is not three times the same joke
def boombox():
    """The DJ booth: a boom box as big as a van. Speakers and lights are extra pieces, so they can move to the music."""
    W, D, H = 4.4, 1.2, 2.1; paint(chunk((D, W, H), (0, 0, H / 2 + .12), bevel=.10, wonk=.015), "metal", (.21, .19, .23)); paint(chunk((D * .7, W * .97, .2), (0, 0, .1)), "flat", DARK)
    paint(chunk((.08, W * .95, .36), (D / 2, 0, H - .12), bevel=.2), "metal", CORAL); paint(chunk((.10, 1.34, .96), (D / 2, 0, .92), bevel=.12), "metal", (.31, .29, .32)); paint(chunk((.10, 1.0, .52), (D / 2 + .04, 0, 1.02), bevel=.1), "flat", (.045, .035, .055))
    for s in (1, -1):
        y = s * 1.42; paint(ring(.70, .075, (D / 2 + .02, y, .98), (0, PI / 2, 0), 28, 8), "silver", (.40, .41, .44)); paint(lathe([(0, .0), (.66, 0), (.66, .03), (0, .03)], 24), "flat", (.045, .04, .05)).matrix_world = Matrix.Translation((D / 2 + .0, y, .98)) @ Euler((0, PI / 2, 0)).to_matrix().to_4x4()
        paint(ring(.12, .05, (D / 2 + .05, s * .24, 1.04), (0, PI / 2, 0), 14, 6), "bone", CREAM)                                                                              # the tape turns
    for k in range(5): paint(chunk((.12, .17, .12), (D / 2 + .05, -.42 + k * .21, .56), bevel=.25), "metal", (CREAM, CREAM, CORAL, CREAM, TEAL)[k])
    for k in range(3): paint(lathe([(0, 0), (.11, 0), (.10, .09), (0, .10)], 14), "silver", (.42, .42, .45)).matrix_world = Matrix.Translation((D / 2 + .03, .92 - k * .30 - .02, H - .12)) @ Euler((0, PI / 2, 0)).to_matrix().to_4x4()
    for s in (1, -1): paint(chunk((.22, .22, .62), (-.05, s * 1.75, H + .36), bevel=.2), "metal", STUFF.iron)
    paint(tube([(-.05, -1.9, H + .68), (-.05, 1.9, H + .68)], [.13, .13], 12), "leather", (.12, .10, .11)); paint(tube([(-.4, -1.6, H + .1), (-.55, -2.6, H + 1.9)], [.035, .02], 6), "silver", (.42, .43, .46)); lit(ball(.07, (-.55, -2.62, H + 1.94)), HOT)
    for k, (y, z, c, ro) in enumerate(((-2.0, .45, MUST, .3), (.62, 1.75, TEAL, -.2), (2.0, 1.75, PINK, .2))): star(.18, (D / 2 + .02, y, z), (0, PI / 2, ro), c)        # stickers
    lit(text("DJ RIP", .30, .06, (D / 2 + .07, -.62, H - .12)), WARM); solid((D + .1, W + .1, 2.9), (0, 0, 1.45))
def woofer():                                                                                          # one speaker cone, middle at the origin, facing +X
    paint(lathe([(.62, .02), (.56, .07), (.50, .03), (.24, -.10), (.0, -.10)], 24), "leather", (.13, .11, .13)).rotation_euler = (0, PI / 2, 0); paint(ball(.22, (-.06, 0, 0), (.6, 1, 1), 3), "metal", CORAL)
def dj():                                                                                              # half a skeleton with headphones, stands behind the box
    group(lambda: skull(.30, glasses=True), (.05, 0, 1.25), (0, .05, 0)); group(lambda: ribs(.55, .26, 4), (-.12, 0, .95), (0, -PI / 2 + .1, 0))
    for s in (1, -1): paint(lathe([(0, 0), (.15, 0), (.15, .10), (.09, .13), (0, .13)], 14), "leather", (HOT[0] * .5, .09, .16)).matrix_world = Matrix.Translation((.03, s * .26, 1.27)) @ Euler((-s * PI / 2, 0, 0)).to_matrix().to_4x4(); bone((-.1, s * .26, .88), (.12, s * .56, .58), .04); bone((.12, s * .56, .58), (.46, s * .42, .50 if s > 0 else .95), .035); paint(blob(.08, (.50, s * .42, .50 if s > 0 else 1.0), n=2), "bone", BONE)
    paint(tube([(.02, .32 * math.cos(a), 1.30 + .34 * math.sin(a)) for a in [PI * k / 10 for k in range(11)]], [.035] * 11, 6), "leather", (.10, .09, .11)); paint(tube([P(.20, a, .93) for a in [k * TAU / 14 for k in range(15)]], [.03] * 15, 6), "gold", (.44, .30, .10)); star(.10, (.24, 0, .78), (0, PI / 2, 0), MUST)
def floor_(which):                                                                                       # a quarter of the lights in the dance floor, plus its frame for the first
    n = 6; w = .95
    if which == 0: paint(chunk((n * w + .25, n * w + .25, .10), (0, 0, .05), bevel=.2), "metal", (.10, .085, .11)); [lit(ball(.05, (s * (n * w / 2 + .10) if t else x, x if t else s * (n * w / 2 + .10), .10), n=1), WARM) for s in (1, -1) for t in (0, 1) for x in [-2.7 + k * .9 for k in range(7)]]; solid((n * w + .2, n * w + .2, .10), (0, 0, .05))
    for i in range(n):
        for j in range(n):
            if (i * 2 + j * 3 + (i * j) % 3) % 4 == which: lit(chunk((w * .90, w * .90, .06), ((i - 2.5) * w, (j - 2.5) * w, .10), bevel=.2, wonk=0), (HOT, AQUA, WARM, VIOLET)[which])
def floor0(): floor_(0)
def floor1(): floor_(1)
def floor2(): floor_(2)
def floor3(): floor_(3)

# ---------------------------------------------------------------------------------------------- the big ones
def yacht():
    """The SEAS THE DAY, run aground at full speed. Lies along X, the bow towards +X, leaning to its left (+Y is up)."""
    HULL, KEEL, DECKC = (.50, .47, .40), CORAL, (.36, .26, .165)
    def boat():
        S = []                                                                                         # sections from stern to bow: x, half width, deck height, keel height
        for x, w, top, low in ((-5.6, 1.75, 1.62, .30), (-5.3, 1.88, 1.64, .05), (-3.0, 2.02, 1.66, -.12), (0, 2.02, 1.74, -.15), (2.4, 1.75, 1.88, -.05), (4.2, 1.20, 2.06, .25), (5.5, .55, 2.26, .80), (6.2, .06, 2.40, 1.45)): S.append([Vector((x, k * w, low + (top - low) * h)) for k, h in ((-1, 1), (-.97, .62), (-.82, .28), (-.42, .05), (0, 0), (.42, .05), (.82, .28), (.97, .62), (1, 1))])
        mid = lambda s, f0, f1: [[p for p in r[f0:f1]] for r in s]
        up = loft([r[:3] + [r[2] + V3((0, .12, 0)), r[0] + V3((0, .12, 0))] for r in S]); paint(up, "gel", HULL, sharp=35, stains=.4); up2 = loft([r[-3:] + [r[-1] - V3((0, .12, 0)), r[-3] - V3((0, .12, 0))] for r in S]); paint(up2, "gel", HULL, sharp=35, stains=.4)
        paint(loft([[r[2] + V3((0, .02, .02)), r[2], r[3], r[4], r[5], r[6], r[6] + V3((0, -.02, .02))] for r in S]), "cloth", KEEL, sharp=50, stains=.6)
        paint(loft([[r[0] + V3((0, .06, -.10)), r[-1] + V3((0, -.06, -.10)), r[-1] + V3((0, -.06, -.20)), r[0] + V3((0, .06, -.20))] for r in S[:-1]]), "wood", DECKC)
        for k, col in ((0, NAVY), (1, NAVY)):                                                           # a stripe and a rail on each side
            q = [r[0 if k == 0 else -1] for r in S]; sg = -1 if k == 0 else 1; paint(tube([p + V3((0, sg * .03, -.26)) for p in q], [.075] * len(q), 7), "gel", col); paint(tube([p + V3((0, 0, .02)) for p in q], [.09] * len(q), 8), "wood", (.30, .20, .11))
            R = [q[i].lerp(q[i + 1], .5) for i in range(2, 6)] + [q[6]]; paint(tube([p + V3((0, -sg * .1, .62)) for p in R], [.035] * len(R), 6), "silver", (.44, .45, .47)); [paint(tube([p + V3((0, -sg * .1, 0)), p + V3((0, -sg * .1, .62))], [.03, .03], 5), "silver", (.44, .45, .47)) for p in R]
        cab = lambda x0, x1, w, z0, z1, rake, col: paint(loft([[Vector((x0, -w, z0)), Vector((x1, -w * .84, z0)), Vector((x1, w * .84, z0)), Vector((x0, w, z0))], [Vector((x0 + rake * .15, -w * .88, z1)), Vector((x1 - rake, -w * .70, z1)), Vector((x1 - rake, w * .70, z1)), Vector((x0 + rake * .15, w * .88, z1))]]), "gel", col, sharp=30)
        cab(-3.6, 2.6, 1.48, 1.52, 2.62, 1.0, HULL); cab(-3.4, 1.0, 1.25, 2.60, 3.34, .8, shade(HULL, .94)); paint(chunk((4.9, 2.9, .12), (-1.35, 0, 2.66), bevel=.25), "gel", (.30, .20, .11)); paint(chunk((3.5, 2.3, .11), (-1.45, 0, 3.40), bevel=.25), "gel", HULL)
        for k in range(5): [lit(chunk((.62, .05, .40), (-2.75 + k * .92, s * (1.44 - .035 * k), 2.10), (s * .15, 0, -s * .045), bevel=.2), WARM) if (k + s) % 3 else paint(chunk((.62, .05, .40), (-2.75 + k * .92, s * (1.44 - .035 * k), 2.10), (s * .15, 0, -s * .045), bevel=.2), "flat", (.04, .06, .08)) for s in (1, -1)]
        paint(chunk((.06, 1.9, .46), (2.02, 0, 2.14), (0, -.74, 0), bevel=.15), "chitin", (.05, .10, .13)); paint(chunk((.06, 1.5, .34), (.62, 0, 3.0), (0, -.82, 0), bevel=.15), "chitin", (.05, .10, .13))
        paint(tube([(-2.2, 0, 3.4), (-2.6, 0, 4.7)], [.10, .05], 8), "silver", (.44, .45, .47)); paint(chunk((.12, 1.2, .14), (-2.42, 0, 4.15), bevel=.3), "gel", HULL); paint(ball(.24, (-2.25, 0, 3.72), (1, 1, .8), 2), "gel", HULL); lit(ball(.09, (-2.62, 0, 4.76)), HOT)
        paint(slab([(-.8, 0), (.05, .06), (.0, .62), (-.35, .52), (-.85, .66)], .03, (-2.64, .05, 3.95), (0, 0, PI / 2 + .3), .01), "cloth", DARK)                                                          # black flag
        lit(text("SEAS THE DAY", .56, .05, (-1.6, 2.06, 1.24), (PI / 2 - .10, 0, PI)), AQUA); lit(text("SEAS THE DAY", .56, .05, (-1.6, -2.06, 1.24), (PI / 2 - .10, 0, 0)), AQUA)
        for s in (1, -1): paint(blob(.62, (3.05, s * 1.60, .72), (1.1, .22, .72), 3, .25, 4), "flat", DARK); [paint(chunk((.42, .09, .16), (3.05 + .66 * math.cos(a), s * (1.67 - .10 * math.cos(a)), .72 + .46 * math.sin(a)), (0, -a, .1 * k), bevel=.15, seed=k), "gel", HULL) for k, a in enumerate((.3, 1.4, 2.5, 3.6, 4.8, 5.6))]      # the hole
        paint(ring(.40, .11, (-4.3, 1.92, 1.95), (PI / 2, 0, 0), 18, 8), "gel", CORAL); paint(ring(.40, .11, (-4.3, -1.92, 1.95), (PI / 2, 0, 0), 18, 8), "gel", CORAL)
        group(lambda: (group(lambda: skull(.24), (.05, 0, 1.0), (0, .25, 0)), group(lambda: ribs(.42, .2, 4), (-.10, 0, .72), (0, -PI / 2 + .2, 0)), bone((-.05, .2, .65), (.42, .34, .42)), bone((.42, .34, .42), (.62, .3, .02), .035), bone((-.05, -.2, .65), (-.1, -.62, .9)), bone((-.1, -.62, .9), (.0, -.75, 1.35), .035), paint(lathe([(.26, .0), (.27, .05), (.20, .06), (.24, .22), (0, .25)], 14), "cloth", CREAM)), (4.15, .55, 1.86), (0, 0, .75))
        for o in list(bpy.context.scene.objects)[-1:]: o.location = Vector((4.15, .55, 1.86)) + V3((.05, 0, 1.22))
    group(boat, (0, 0, -.18), (.24, -.07, 0))
    r = rnd(8)
    for k in range(16): a = k * TAU / 16; q = Vector((6.0 * math.cos(a), 2.1 * math.sin(a) - .25, -.06)); paint(blob(r.uniform(.7, 1.1), q, (1.3, .9, .30), 2, .15, k), "cloth", SAND, sharp=80)                                              # sand pushed up around the hull
    for k, x in enumerate((-4.2, -1.4, 1.4)): solid((2.8, 4.1, 4), (x, -.1, 2))
    solid((2.0, 2.9, 3), (3.8, 0, 1.5)); solid((1.3, 1.3, 3), (5.3, .1, 1.5)); lamp((-1.4, 3.0, 1.5), WARM, 6, .8); lamp((-1.4, -3.0, 1.5), WARM, 6, .8)

def jaws():
    """The mouth of a shark so big it needs no introduction: walk right through. The opening faces +X."""
    J, IN = (.46, .42, .32), (.36, .17, .14)
    def arc(R, H, a0, a1, n, z0=0): return [Vector((0, R * math.cos(a), z0 + H * math.sin(a))) for a in [a0 + (a1 - a0) * i / (n - 1) for i in range(n)]]
    up = arc(2.45, 3.35, -.12, PI + .12, 21); fw = lambda p, k=1: p + V3((.55 * k * max(0, p.z / 3.35) ** 1.5, 0, 0))
    paint(tube([fw(p) for p in up], [.30 + .16 * math.sin(PI * i / 20) for i in range(21)], 12), "bone", J, sharp=80); paint(tube([fw(p * .90) + V3((-.12, 0, .02)) for p in up], [.20 + .10 * math.sin(PI * i / 20) for i in range(21)], 10), "gel", IN)
    for row, (k, L, x) in enumerate(((.86, .62, .10), (.90, .42, -.22))):                               # two rows of teeth
        for i, p in enumerate(arc(2.45, 3.35, .10, PI - .10, 19 - row * 2)):
            d = (Vector((0, 0, 1.25)) - p); d = d.normalized(); q = fw(p * k) + V3((x, 0, 0)); l = L * (.75 + .45 * math.sin(PI * i / 18)); s = Vector((0, d.z, -d.y)) * l * .36; t = Vector((.07, 0, 0)); tip = q + d * l + V3((.06, 0, 0)); paint(mesh([q - s - t, q + s - t, q + s + t, q - s + t, tip], [(0, 1, 2, 3), (0, 4, 1), (1, 4, 2), (2, 4, 3), (3, 4, 0)]), "bone", STUFF.tooth)
    # the snout and what is left of the head, behind and above the opening
    H = []
    for x, w, z, h in ((1.35, .55, 3.62, .26), (.85, 1.35, 3.62, .55), (-.2, 2.02, 3.42, .86), (-1.4, 2.12, 3.08, .98), (-2.6, 1.62, 2.62, .86), (-3.5, .9, 2.25, .5)): H.append([Vector((x, w * math.cos(a), z + h * math.sin(a) * (1 if math.sin(a) > 0 else .45))) for a in [j * TAU / 16 for j in range(16)]])
    paint(loft(H), "bone", shade(J, .96), sharp=80, moles=6)
    for s in (1, -1):
        paint(ball(.44, (-.10, s * 1.62, 3.86), (1.15, .70, .85), 3), "flat", DARK); paint(ring(.47, .12, (-.08, s * 1.68, 3.92), (PI / 2 - s * .95, 0, 0), 18, 8), "bone", J); lit(ball(.15, (-.04, s * 1.80, 4.0)), HOT); paint(ball(.12, (1.05, s * .45, 3.98), (1.4, .7, .5), 2), "flat", DARK)
        paint(tube([(0, s * 2.42, .15), (-.9, s * 2.15, 1.7), (-2.6, s * 1.5, 2.45)], [.36, .27, .22], 10), "bone", shade(J, .92))
        for k, (x, z) in enumerate(((.35, .12), (.9, -.02), (1.35, -.12))): paint(spike((x, s * (2.05 - k * .52), z - .15), (.15, -s * .12, 1), .62 - .08 * k, .19, (0, 0, 0), 7, 4), "bone", STUFF.tooth)        # lower teeth in the sand
        paint(blob(.95, (.1, s * 2.55, -.12), (1.3, 1, .42), 3, .14, 5), "cloth", SAND, sharp=80); solid((1.1, .95, 4), (.05, s * 2.5, 2))
        solid((1.6, .6, 4), (-1.2, s * 2.15, 2), -s * 12)
    for k in range(4): paint(tube([(-.6 - k * .35, 1.2 - k * .8, 4.05 - k * .14), (-.75 - k * .35, 1.15 - k * .8, 4.12 - k * .14)], [.05, .05], 6), "skin", LEAF)
    for k in range(5): a = -.9 + k * .45; paint(tube([V3((-.5 + .1 * k, a * 1.5, 4.30 - .34 * a * a)), V3((.1 + .1 * k, a * 1.6, 4.20 - .36 * a * a)), V3((.8 + .05 * k, a * 1.3, 4.02 - .5 * a * a)), V3((1.15 + .05 * k, a * 1.25, 3.45 - .3 * (k % 2)))], [.05, .07, .06, .02], 6), "skin", LEAF, shift=-.2)      # weed draped over the snout
    lamp((-.4, 0, 2.6), HOT, 5.5, .8)
def rib_(R, H, seed):
    J = (.47, .43, .33); A = [PI * (-.10 + .60 * k / 11) for k in range(12)]
    for s in (1, -1):
        paint(tube([(.10 * math.sin(k * .5), s * R * (1.06 * math.cos(a) if a > 0 else 1.06 - .5 * abs(a)), H * math.sin(a) if a > 0 else H * a) for k, a in enumerate(A)], [.27 - .11 * k / 11 for k in range(12)], 10), "bone", J, sharp=80); paint(blob(.66, (0, s * R * 1.04, -.12), (1.2, 1, .45), 2, .12, seed), "cloth", SAND, sharp=80); solid((.5, .5, 3), (0, s * R * 1.04, 1.5))
    paint(blob(.34, (0, 0, H), (1.45, 1.1, .85), 2, .1, seed), "bone", J); paint(chunk((.26, .16, .62), (-.10, 0, H + .36), (0, -.45, 0), bevel=.3), "bone", J); [paint(chunk((.30, .50, .13), (0, s * .34, H + .10), (s * .5, 0, 0), bevel=.3), "bone", J) for s in (1, -1)]
def ribs_a(): rib_(1.95, 2.55, 1)
def ribs_b(): rib_(1.55, 1.95, 2)
def sharktail():
    J = (.46, .42, .32); fin = [(0, 0), (.55, .5), (1.0, 1.5), (1.25, 2.6), (.75, 2.1), (.25, 1.35), (-.15, .95), (-.45, 1.2), (-.95, 1.45), (-.75, .85), (-.35, .2)]; paint(slab(fin, .26, (0, 0, .15), (0, 0, .1), .07), "bone", J, sharp=60)
    for k in range(4): paint(blob(.24 - .02 * k, (0, -.35 - k * .52, .12 - .05 * k), (.9, 1.1, .9), 2, .1, k), "bone", shade(J, .95)); paint(blob(.75, (0, 0, -.12), (.9, 1.5, .42), 2, .12, 3), "cloth", SAND, sharp=80)
    solid((.6, 1.4, 2.2), (0, .3, 1.1))

def flamingo():
    """An inflatable flamingo the size of a house. It has seen things."""
    PK, PK2, SEAM = (.66, .33, .42), (.55, .24, .33), (.46, .18, .26); n = 14
    for i in range(n):                                                                                  # fat ring of welded segments
        a0, a1 = i * TAU / n, (i + 1) * TAU / n; rows = []
        for j, k in ((0, .90), (.12, .98), (.5, 1.03), (.88, .98), (1, .90)):
            a = a0 + (a1 - a0) * j; rows.append([Vector(((1.72 + .74 * k * math.cos(b)) * math.cos(a) * 1.08, (1.72 + .74 * k * math.cos(b)) * math.sin(a), .62 + .60 * k * math.sin(b))) for b in [q * TAU / 14 for q in range(14)]])
        paint(loft(rows), "gel", PK if i % 2 else shade(PK, .93), sharp=70)
    paint(lathe([(0, .30), (1.2, .34), (1.4, .5)], 20), "gel", PK2)
    for s in (1, -1):                                                                                   # wings and tail
        for k in range(4): paint(blob(.52 - .06 * k, (-.35 - .42 * k, s * (2.1 - .06 * k), 1.18 + .16 * k), (1.25, .42, .72), 3, .04, k), "gel", (PK, PK2)[k % 2], sharp=90)
    for k in range(3): paint(blob(.42, (-2.35 - .12 * k, (k - 1) * .5, 1.35 + .22 * (k == 1)), (.9, .7, 1.05), 3, .05, k), "gel", (PK2, PK)[k % 2], sharp=90)
    pts = [V3((1.75, 0, .9)), V3((2.25, 0, 1.6)), V3((2.12, .02, 2.4)), V3((1.62, .06, 3.05)), V3((1.42, .10, 3.75)), V3((1.80, .12, 4.35)), V3((2.35, .12, 4.45))]
    dense = []
    for i in range(len(pts) - 1):
        p0, p1, p2, p3 = pts[max(i - 1, 0)], pts[i], pts[i + 1], pts[min(i + 2, len(pts) - 1)]
        for j in range(4): t = j / 4; dense.append(.5 * ((2 * p1) + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3))
    dense.append(pts[-1]); m = len(dense); paint(tube(dense, [(.66 - .30 * min(1, i / (m * .55))) * (.94 if i % 4 == 0 else 1.03) for i in range(m)], 14), "gel", PK, sharp=80)
    paint(blob(.60, (2.32, .12, 4.45), (1.12, .92, .95), 3, .03), "gel", PK, sharp=90); paint(tube([(2.70, .12, 4.46), (3.15, .12, 4.38), (3.42, .12, 4.02), (3.40, .12, 3.72)], [.34, .30, .20, .06], 10), "gel", CREAM, sharp=80); paint(tube([(3.30, .12, 4.24), (3.43, .12, 4.0), (3.41, .12, 3.68)], [.27, .215, .07], 10), "chitin", DARK)
    for s in (1, -1): paint(ball(.27, (2.52, .12 + s * .50, 4.60), (1.05, .35, 1.0), 2), "chitin", (.07, .06, .09)); paint(ring(.28, .06, (2.52, .12 + s * .545, 4.60), (PI / 2, 0, 0), 16, 6), "gel", MUST)
    paint(tube([(2.80, .12 - .5, 4.64), (2.95, .12, 4.68), (2.80, .12 + .5, 4.64)], [.055] * 3, 6), "gel", MUST)
    for k, (a, h, t) in enumerate(((.5, 1.12, .3), (2.2, 1.0, -.4), (4.4, 1.05, .2))): [paint(chunk((.46, .13, .05), P(2.25, a, h), (0, .45, a + t + j), bevel=.3), "cloth", CREAM) for j in (0, PI / 2)]                                         # sticking plaster
    paint(tube([(-1.8, -1.9, .95), (-1.95, -2.1, 1.05)], [.09, .07], 8), "gel", CREAM); octasolid(2.35, 2.6); solid((1.2, 1.2, 4), (2.1, 0, 2))

def tower(r, h, at, seed=0, roof=False):
    at = Vector(at); paint(lathe([(r * 1.25, -.1), (r * 1.12, .12), (r, .3), (r * .93, h * .55), (r * .90, h), (r * 1.10, h + .10), (r * 1.10, h + .32), (r * .86, h + .32), (r * .86, h + .12), (0, h + .12)], 18), "stone", SAND, sharp=50).location = at
    n = 7
    for k in range(n): a = k * TAU / n + seed; paint(chunk((r * .26, r * .50, .28), at + P(r * .99, a, h + .42), (0, 0, a), bevel=.2, wonk=.10, seed=k + seed), "stone", SAND)
    if roof: paint(lathe([(r * .84, h + .15), (r * .55, h + .62), (0, h + 1.35)], 14), "stone", SAND2).location = at
def castle():
    """A sand castle somebody spent the whole apocalypse on."""
    L = 2.45
    for i, (x, y) in enumerate(((L, L), (L, -L), (-L, L), (-L, -L))): tower(.82, 2.0 + .35 * (x < 0), (x, y, 0), i, x < 0)
    for (x, y, a, w) in ((-L, 0, 0, 3.6), (0, L, PI / 2, 3.6), (0, -L, PI / 2, 3.6)):
        paint(chunk((.62, w, 1.5), (x, y, .72), (0, 0, a), bevel=.10, wonk=.02, seed=int(x + y * 3)), "stone", SAND); [paint(chunk((.64, .36, .26), Vector((x, y, 1.56)) + Matrix.Rotation(a, 3, "Z") @ V3((0, -1.35 + .54 * k, 0)), (0, 0, a), bevel=.2, wonk=.08, seed=k), "stone", SAND) for k in range(6)]
    for s in (1, -1): paint(chunk((.62, 1.05, 1.5), (L, s * 1.22, .72), bevel=.10, wonk=.02, seed=s + 4), "stone", SAND)
    paint(chunk((.60, 1.7, .55), (L, 0, 1.42), bevel=.15), "stone", SAND); paint(chunk((.3, 1.5, 1.3), (L - .25, 0, .6), bevel=.1), "flat", (.13, .095, .07))
    for k in range(6): paint(chunk((1.35, .20, .06), (L + 1.05, -.56 + k * .225, .10 + .012 * (k % 2)), (0, .10, .015 * (k - 3)), bevel=.4), "wood", (.42, .33, .20) if k % 2 else (.45, .36, .23))              # drawbridge of ice lolly sticks
    paint(chunk((3.3, 3.3, 1.7), (-.1, 0, .85), bevel=.12, wonk=.02), "stone", SAND2); tower(1.32, 3.35, (-.15, 0, 0), 9); tower(.70, 4.75, (-.35, .15, 0), 5, True)
    paint(tube([(-.35, .15, 5.6), (-.35, .15, 7.25)], [.045, .035], 6), "wood", WOOD); paint(slab([(0, 0), (1.25, .10), (1.10, .42), (1.30, .78), (0, .80)], .05, (-.35, .17, 6.4), (0, 0, .15), .015), "cloth", CORAL); group(lambda: skull(.17), (-.30, .66, 6.86), (0, 0, .15), 1)
    for s, z in ((.45, 1.9), (-.45, 1.9), (0, 2.75)): lit(slab([(-.17, 0), (.17, 0), (.17, .32), (0, .50), (-.17, .32)], .08, (1.12 - (.03 if z > 2 else 0), s, z), bevel=.02), WARM)
    r = rnd(2)
    for k in range(9): a = -1.2 + 2.4 * k / 8; q = P(1.34, a, .95 + .1 * (k % 2)); (shell if k % 2 else star)(.20, q + V3((-.12, 0, .85)), (0, PI / 2, a), (PINK, CREAM, CORAL, MUST)[k % 4])
    for k in range(7): shell(.2, (L + .34, -1.6 + k * .53 if k not in (2, 3, 4) else -1.6 - (k - 2) * .2, 1.15), (0, PI / 2, 0), (CREAM, PINK, MUST)[k % 3])
    for k in range(26): a = k * TAU / 26; paint(blob(r.uniform(.5, .85), P(3.55, a, -.12), (1.1, 1, .34), 2, .16, k), "cloth", SAND, sharp=80) if abs(a) > .35 and abs(a - TAU) > .35 else None
    group(lambda: (paint(lathe([(0, 0), (.62, 0), (.86, 1.15), (.92, 1.17), (.92, 1.27), (.80, 1.27), (.60, .1), (0, .1)], 20), "gel", CORAL), paint(tube([(0, .86 * math.cos(a), 1.2 + .75 * math.sin(a)) for a in [PI * j / 10 for j in range(11)]], [.045] * 11, 6), "gel", CREAM), paint(ball(.30, (.72, 0, .62), (.15, 1, 1), 2), "gel", MUST)), (2.2, -4.3, .52), (0, PI / 2 + .2, .5))
    group(lambda: (paint(tube([(0, 0, .5), (0, 0, 2.3)], [.09, .08], 8), "wood", (.40, .30, .17)), paint(tube([(0, -.3, 2.3), (0, .3, 2.3)], [.09, .09], 8), "gel", TEAL), paint(slab([(-.42, .05), (0, -.5), (.42, .05), (.40, .75), (-.40, .75)], .10, bevel=.05), "gel", TEAL)), (3.6, 3.3, .3), (.28, -.15, .6))
    for k in range(4): solid((6.6, 2.6, 5), (0, 0, 2.5), k * 45)
    solid((1.6, 1.6, 5), (L, L, 2.5)); solid((1.6, 1.6, 5), (L, -L, 2.5)); solid((1.6, 1.6, 5), (-L, L, 2.5)); solid((1.6, 1.6, 5), (-L, -L, 2.5)); solid((1.5, 1.3, 1.6), (2.7, -4.05, .8), 30); lamp((2.6, 0, 2.2), WARM, 5.5, .7)

def pierarch():
    """DEAD BEACH, in lights, over the way to the water. Readable from both sides."""
    for s in (1, -1):
        paint(chunk((.70, .70, .7), (0, s * 2.75, .35), bevel=.15), "stone", (.30, .29, .27)); paint(tube([(0, s * 2.75, .6), (0, s * 2.75, 3.3)], [.21, .18], 11), "wood", CREAM); [paint(ring(.205, .055, (0, s * 2.75, 1.0 + k * .55), n=16, m=6), "gel", TEAL) for k in range(5)]; lit(ball(.20, (0, s * 2.75, 4.02)), HOT if s > 0 else AQUA); solid((.65, .65, 3.6), (0, s * 2.75, 1.8))
    n = 16; A = [PI * .06 + PI * .88 * i / n for i in range(n + 1)]; out = [(3.05 * math.cos(a), 3.02 + 1.85 * math.sin(a)) for a in A]; inn = [(2.72 * math.cos(a), 2.72 + .50 * math.sin(a)) for a in reversed(A)]; paint(slab(out + inn, .30, bevel=.06), "wood", NAVY)
    for x in (1, -1):
        for word, rad, size, cols in (("DEAD BEACH", (2.70, 1.42), .62, (HOT, WARM)),):
            m = len(word)
            for i, ch in enumerate(word):
                if ch == " ": continue
                a = PI / 2 - (i - (m - 1) / 2) * .206 * (1 if x > 0 else -1); y, z = rad[0] * math.cos(a), 2.98 + rad[1] * math.sin(a); tilt = (a - PI / 2) * .48; o = lit(text(ch, size, .08, (x * .19, y, z), (PI / 2, 0, x * PI / 2)), cols[0 if i < 4 else 1]); o.matrix_world = Matrix.Translation((x * .19, y, z)) @ Euler((tilt, 0, 0)).to_matrix().to_4x4() @ Matrix.Translation((-x * .19, -y, -z)) @ o.matrix_world
        lit(text("SPRING BREAK FOREVER", .25, .05, (x * .18, 0, 3.02 + .50), (PI / 2, 0, x * PI / 2)), AQUA)
        [lit(ball(.06, (x * .15, y * 1.0, z - .02), n=1), WARM) for y, z in out[1:-1]]
    lamp((1.4, 0, 3.0), HOT, 6, .8); lamp((-1.4, 0, 3.0), WARM, 6, .8)

# ---------------------------------------------------------------------------------------------- things people left on the beach
def palm(H=5.4, bend=1.0, seed=0):
    n = 12; pts = [V3((bend * (i / n) ** 1.8, .12 * math.sin(i * .8 + seed), H * i / n)) for i in range(n + 1)]; R = [.27 - .12 * (i / n) ** .7 for i in range(n + 1)]
    for i in range(n): a, b = pts[i], pts[i + 1]; paint(tube([a, a.lerp(b, .85), b + (b - a) * .06], [R[i] * .92, R[i] * 1.08, R[i] * .9], 10), "wood", ((.30, .225, .15), (.26, .19, .125))[i % 2], sharp=60)
    paint(blob(.75, (0, 0, -.12), (1.1, 1, .36), 2, .15, seed), "cloth", SAND, sharp=80)
    for k in range(5): a = k * 1.3 + seed; paint(tube([P(.2, a, .25), P(.45, a, .05), P(.62, a, -.1)], [.08, .06, .04], 6), "wood", (.27, .20, .13))
    solid((.5, .5, 4), (.05, 0, 2)); return pts[-1]
def crown(seed=0, L=2.5, n=9):
    """The top of a palm, its middle at the origin (hung on a trunk of its own, so that the wind can move it)."""
    r = rnd(seed)
    for k in range(n):
        yaw = k * TAU / n + r.uniform(-.15, .15); d = P(1, yaw); s = P(1, yaw + PI / 2); l = L * r.uniform(.86, 1.12); rise, drop = r.uniform(.35, .75), r.uniform(1.25, 1.75); m = 13; T, B = [], []
        for i in range(m + 1):
            t = i / m; c = d * l * (t - .16 * t * t) + V3((0, 0, rise * math.sin(t * PI * .62) * 1.2 - drop * t ** 2.2)); w = .40 * math.sin(PI * (.10 + .86 * t)) ** .8 * (1.18 if i % 2 else .62); sag = w * .60
            T.append((c - s * w - V3((0, 0, sag)), c + V3((0, 0, .03)), c + s * w - V3((0, 0, sag)))); B.append(tuple(p - V3((0, 0, .055)) for p in T[-1]))
        V = [p for t in T for p in t] + [p for t in B for p in t]; o = 3 * (m + 1); F = []
        for i in range(m):
            for j in (0, 1): a = i * 3 + j; F += [(a, a + 1, a + 4, a + 3), (a + o + 3, a + o + 4, a + o + 1, a + o)]
            F += [(i*3, i*3+3, i*3+3+o, i*3+o), (i*3+2, i*3+2+o, i*3+5+o, i*3+5)]
        F += [(0, o, o + 1, 1), (1, o + 1, o + 2, 2), (3*m, 3*m+1, 3*m+1+o, 3*m+o), (3*m+1, 3*m+2, 3*m+2+o, 3*m+1+o)]; paint(mesh(V, F), "fur", (LEAF, LEAF2, (.20, .27, .10))[k % 3] if k % 7 != 6 else (.33, .25, .11), sharp=60)
    for k in range(4): paint(blob(.17, P(.2, k * 1.7 + seed, -.12), n=2, seed=k), "fur", (.23, .15, .085))
    paint(blob(.22, (0, 0, -.02), n=2), "wood", (.27, .20, .12))
def palm_a(): palm(5.2, 1.0, 1)
def palm_b(): palm(4.2, 1.7, 2)
def palm_full():                                                                                        # for the far background, in one piece
    top = palm(5.6, .8, 4); group(lambda: crown(4, 2.6, 8), top)
def crown_a(): crown(1)
def crown_b(): crown(2, 2.35)
def umbrella(a, b, seed=0):
    n = 10; t = (.20, .12, 0)
    def go():
        paint(tube([(0, 0, -.2), (0, 0, 2.05)], [.045, .04], 8), "wood", CREAM)
        for i in range(n):
            u, v = i * TAU / n, (i + 1) * TAU / n; paint(panel([(1.38, 1.56), (1.12, 1.80), (.62, 2.02), (0, 2.12)], u, v, .035), "cloth", a if i % 2 else b); m = (u + v) / 2; q = [P(1.38, u, 1.57), P(1.38, v, 1.57), P(1.37, v, 1.45), P(1.37, m, 1.36), P(1.37, u, 1.45)]; paint(mesh(q + [Vector((p.x * .975, p.y * .975, p.z)) for p in q], [(0, 1, 2, 3, 4), (9, 8, 7, 6, 5)] + [(k, k + 5, (k + 1) % 5 + 5, (k + 1) % 5) for k in range(5)]), "cloth", b if i % 2 else a)
        paint(ball(.075, (0, 0, 2.16), n=2), "gel", MUST)
    group(go, (0, 0, 0), t); paint(blob(.36, (0, 0, -.06), (1, 1, .45), 2, .15, seed), "cloth", SAND, sharp=80); solid((.2, .2, 2), (0, 0, 1))
def umb_a(): umbrella(CORAL, CREAM, 1)
def umb_b(): umbrella(TEAL, MUST, 2)
def umb_c(): umbrella(PINK, NAVY, 3)
def towel(a, b, W=.95, L=2.0, seed=0):
    r = rnd(seed); n = 9
    for k in range(n): paint(chunk((L / n * 1.01, W, .035), (-L / 2 + (k + .5) * L / n, .012 * math.sin(k * 1.7), .022 + .010 * math.sin(k * 2.1 + seed)), (0, .02 * math.cos(k * 2.1 + seed), 0), bevel=.2, wonk=.012, seed=k), "cloth", (a, b)[k % 2])
    paint(tube([(L / 2 - .02, -W / 2 + .06, .06), (L / 2 + .02, W / 2 - .3, .07)], [.05, .06], 7), "cloth", b)
def sun_a():                                                                                             # flat on the back, still holding the drink
    towel(CORAL, CREAM, seed=1); group(lambda: skull(.19, glasses=True), (.78, 0, .20), (0, -1.25, 0)); group(lambda: ribs(.46, .19, 4), (.52, 0, .04))
    bone((.42, .24, .12), (.10, .42, .10)); bone((.10, .42, .10), (.18, .62, .48), .036); paint(blob(.065, (.19, .64, .52), n=2), "bone", BONE); glass((.22, .66, .64), HOT, MUST); bone((.42, -.24, .12), (.62, -.55, .10)); bone((.62, -.55, .10), (.86, -.22, .13), .036)
    for s in (1, -1): bone((-.24, s * .10, .10), (-.55, s * .17, .34 if s > 0 else .08), .05); bone((-.55, s * .17, .34 if s > 0 else .08), (-.92, s * .12, .08), .042); paint(chunk((.12, .10, .22), (-.96, s * .12, .13), bevel=.3), "bone", BONE)
    paint(tube([(-.18, -.17, .11), (-.22, 0, .16), (-.18, .17, .11)], [.09, .11, .09], 8), "cloth", TEAL)
def sun_b():                                                                                             # face down; the sun won
    towel(TEAL, MUST, seed=2); o = group(lambda: skull(.19), (.72, .02, .17), (0, .9, .5)); group(lambda: ribs(.46, .19, 4), (.5, 0, .30), (PI, 0, 0))
    for s in (1, -1): bone((.42, s * .23, .14), (.66, s * .46, .07)); bone((.66, s * .46, .07), (.92, s * .30, .07), .036); bone((-.24, s * .10, .12), (-.60, s * .14, .08), .05)
    bone((-.60, .14, .08), (-.70, .16, .46), .042); bone((-.60, -.14, .08), (-1.0, -.18, .07), .042); paint(chunk((.22, .10, .10), (-.66, .16, .52), bevel=.3), "bone", BONE); paint(tube([(-.16, -.17, .14), (-.18, 0, .20), (-.16, .17, .14)], [.09, .12, .09], 8), "cloth", HOT and PINK)
    paint(lathe([(0, 0), (.055, 0), (.06, .20), (.03, .24), (.03, .28), (0, .28)], 10), "gel", MUST).location = (.35, .68, .02); paint(tube([(-.2, .62, .05), (.12, .72, .05)], [.06, .06], 8), "gel", CORAL)
def lounger():                                                                                            # a deck chair and its faithful guest with a newspaper
    fr = shade(WOOD, 1.3)
    for s in (1, -1): paint(tube([(-1.05, s * .40, .34), (.30, s * .40, .36)], [.05, .05], 7), "wood", fr); paint(tube([(.30, s * .40, .36), (.95, s * .40, 1.02)], [.05, .05], 7), "wood", fr); [paint(tube([(x, s * .40, 0), (x + .06, s * .40, .36)], [.05, .05], 7), "wood", fr) for x in (-.9, .2)]; paint(tube([(.75, s * .40, .82), (.95, s * .40, .02)], [.04, .04], 6), "wood", fr)
    for k in range(7): paint(chunk((.17, .78, .045), (-.95 + k * .19, 0, .39), bevel=.3, seed=k), "cloth", (TEAL, CREAM)[k % 2])
    for k in range(5): paint(chunk((.17, .78, .045), (.36 + k * .125, 0, .46 + k * .128), (0, -.79, 0), bevel=.3, seed=k), "cloth", (TEAL, CREAM)[(k + 1) % 2])
    group(lambda: skull(.19, glasses=True), (.72, 0, 1.12), (0, .15, 0)); group(lambda: ribs(.46, .19, 4), (.58, 0, .92), (0, -.85, 0)); paint(lathe([(.40, .02), (.42, .05), (.19, .07), (.16, .22), (0, .24)], 16), "fur", MUST).matrix_world = Matrix.Translation((.68, 0, 1.24)) @ Euler((0, -.15, 0)).to_matrix().to_4x4()
    for s in (1, -1): bone((.38, s * .24, .82), (.05, s * .38, .60)); bone((.05, s * .38, .60), (-.12, s * .28, .92), .036)
    bone((.12, .1, .52), (-.35, .14, .72), .05); bone((-.35, .14, .72), (-.62, -.05, .48), .042); bone((.12, -.1, .52), (-.40, -.12, .48), .05); bone((-.40, -.12, .48), (-.92, -.12, .50), .042); paint(chunk((.1, .1, .22), (-.98, -.12, .56), bevel=.3), "bone", BONE); paint(chunk((.24, .1, .09), (-.68, -.09, .44), bevel=.3), "bone", BONE)
    for s in (1, -1): paint(chunk((.02, .40, .52), (-.16 - .03, s * .20, .98), (0, .25, s * .18), bevel=.1, wonk=.02), "bone", (.46, .44, .38)); paint(chunk((.012, .30, .10), (-.18 - .03, s * .20, 1.12), (0, .25, s * .18), bevel=.1), "flat", DARK); [paint(chunk((.012, .28, .025), (-.165 - .03, s * .20, 1.02 - j * .06), (0, .25, s * .18), bevel=.1), "flat", (.2, .19, .18)) for j in range(4)]
    solid((2.0, .9, 1.0), (0, 0, .5))
def mermaid():                                                                                            # somebody was buried in the sand as a joke, and nobody came back
    G = SKIN.green; paint(loft([[Vector((x, w * math.cos(a), h * math.sin(a) - .04)) for a in [j * PI / 12 for j in range(13)]] for x, w, h in ((.55, .30, .20), (.3, .50, .38), (-.1, .46, .36), (-.5, .42, .34), (-1.0, .32, .28), (-1.5, .20, .20), (-1.85, .12, .14))]), "cloth", SAND, sharp=80)
    for s in (1, -1): shell(.20, (.22, s * .20, .34), (0, 0, s * .4), PINK); paint(slab([(0, 0), (.55, .30), (.80, .12), (.62, -.12), (.18, -.10)], .10, (-1.95, 0, .10), (PI * (s < 0), PI / 2, 0), .04), "cloth", SAND2, sharp=80)
    for k in range(5):
        for j in range(3 - k % 2): paint(blob(.085, (-.35 - .25 * k, (j - (1 - (k % 2) * .5)) * .22, .33 - .03 * k - .10 * abs(j - (1 - (k % 2) * .5))), (1, 1, .4), 2, 0), "cloth", SAND2, sharp=80)
    paint(blob(.27, (.82, 0, .20), (1.0, .95, 1.02), 3, .05), "skin", G, moles=5); paint(chunk((.24, .34, .20), (.92, 0, .02), bevel=.3), "skin", G); paint(ball(.11, (1.02, 0, .04), (.6, 1.1, .75), 2), "flat", (.10, .03, .03)); paint(chunk((.05, .06, .07), (1.07, .05, .10), bevel=.2), "bone", STUFF.tooth)
    for s in (1, -1): paint(ball(.105, (1.04, s * .11, .29), (.35, 1.1, .85), 2), "chitin", (.06, .05, .08)); paint(tube([(1.04, s * .20, .30), (.86, s * .27, .31)], [.02, .02], 5), "gel", CORAL); paint(chunk((.10, .05, .12), (.80, s * .26, .22), bevel=.3), "skin", G)
    paint(tube([(1.08, .04, .31), (1.08, -.04, .31)], [.022] * 2, 5), "gel", CORAL); paint(ring(.18, .09, (.62, 0, .02), n=16, m=6), "cloth", SAND, sharp=80); star(.16, (.82, .05, .475), (0, .1, .3), CORAL)
    for k in range(4): a = 1.1 + k * .5; paint(spike((.80, .05 - .03 * k, .45), (-.3, .3 * (k - 1.5), 1), .14, .022, (0, 0, 0), 5, 3), "hair", (.10, .08, .06))
    solid((1.6, .8, .7), (-.1, 0, .35))
def net():
    N = 3.6
    for s in (1, -1): paint(tube([(0, s * N, -.2), (0, s * (N + .04), 2.35)], [.10, .085], 10), "wood", CREAM); paint(chunk((.34, .34, .9), (0, s * N, .45), bevel=.25), "leather", TEAL if s > 0 else CORAL); rope((0, s * N, 2.2), (0, s * (N + 1.3), .02), 0, .022, 3); paint(blob(.45, (0, s * N, -.05), (1, 1, .4), 2, .15, s + 3), "cloth", SAND, sharp=80); solid((.4, .4, 2.4), (0, s * N, 1.2))
    sag = lambda y: .10 * (1 - (y / N) ** 2); top = [(0, y, 2.18 - sag(y)) for y in [-N + k * N / 6 for k in range(13)]]
    paint(tube(top, [.055] * 13, 6), "cloth", CREAM); paint(tube([(0, y, z - .98) for _, y, z in top], [.035] * 13, 6), "cloth", CREAM)
    for k in range(1, 5): paint(tube([(0, y, z - .98 * k / 5) for _, y, z in top], [.016] * 13, 4), "fur", ROPE)
    for k in range(1, 24): y = -N + k * N / 12; paint(tube([(0, y, 2.18 - sag(y)), (0, y, 1.20 - sag(y))], [.016] * 2, 4), "fur", ROPE)
    paint(slab([(-.30, 0), (.30, 0), (.38, .55), (.52, .52), (.55, .72), (.30, .82), (-.30, .82), (-.55, .72), (-.52, .52), (-.38, .55)], .05, (.05, 1.2, 1.32), (0, 0, 0), .02), "cloth", PINK)                          # a shirt left on the net
    solid((.16, 2 * N, 2.0), (0, 0, 1.1))
def ball_():                                                                                               # a beach ball twice as tall as you; rolls (middle at the origin)
    n = 6; cols = (CORAL, CREAM, TEAL, MUST, CREAM, NAVY)
    for i in range(n):
        a0, a1 = i * TAU / n, (i + 1) * TAU / n; rows = [[P(.80 * math.sin(t) * 1.0, a0 + (a1 - a0) * j / 6, .80 * math.cos(t)) for j in range(7)] for t in [.16 + (PI - .32) * k / 12 for k in range(13)]]; V = [p for r in rows for p in r] + [p * .94 for r in rows for p in r]; o = 91; F = []
        for k in range(12):
            for j in range(6): a = k * 7 + j; F += [(a, a + 1, a + 8, a + 7), (a + o + 7, a + o + 8, a + o + 1, a + o)]
            F += [(k * 7, k * 7 + 7, k * 7 + 7 + o, k * 7 + o), (k * 7 + 6, k * 7 + 6 + o, k * 7 + 13 + o, k * 7 + 13)]
        F += [(j, j + o, j + 1 + o, j + 1) for j in range(6)] + [(84 + j, 85 + j, 85 + j + o, 84 + j + o) for j in range(6)]; paint(mesh(V, F), "gel", cols[i], sharp=70)
    for s in (1, -1): paint(lathe([(0, .81), (.10, .80), (.145, .78), (.13, .74), (0, .74)], 14), "gel", CREAM).rotation_euler = (0 if s > 0 else PI, 0, 0)
def torch():
    paint(tube([(0, 0, 0), (0, 0, 1.55)], [.065, .058], 8), "bone", (.38, .30, .14)); [paint(ring(.066, .016, (0, 0, .3 + k * .36), n=10, m=5), "bone", (.30, .23, .10)) for k in range(4)]
    paint(chunk((.26, .26, .44), (0, 0, 1.38), bevel=.25), "wood", DARKWOOD); [lit(ball(.04, (.13, s * .065, 1.46), (.6, 1, .8)), (1, .5, .1)) for s in (1, -1)]; paint(chunk((.05, .17, .08), (.13, 0, 1.28), bevel=.3), "flat", DARK); [paint(chunk((.05, .03, .07), (.14, (k - 1) * .05, 1.29), bevel=.2), "bone", STUFF.tooth) for k in range(3)]
    paint(lathe([(.10, 1.58), (.20, 1.74), (.23, 1.86), (.17, 1.86), (0, 1.74)], 12), "fur", THATCH); [paint(spike(P(.16, k * TAU / 9, 1.78), P(.7, k * TAU / 9, 1), .20, .035, (0, 0, 0), 5, 3), "fur", (THATCH, THATCH2)[k % 2]) for k in range(9)]; lit(ball(.12, (0, 0, 1.86), (1, 1, .7)), (1, .45, .08))
def oil():                                                                                                 # the line of oily sand and rum barrels where the fire will run: 6 units along Y
    r = rnd(4); [paint(blob(r.uniform(.26, .5), (r.uniform(-.12, .12), -2.9 + k * .42, -.02), (1.2, 1, .12), 2, .2, k), "gel", (.17, .085, .04)) for k in range(15)]
def barrelsign():
    paint(lathe([(0, 0), (.30, 0), (.37, .25), (.38, .42), (.37, .60), (.30, .86), (0, .86)], 14), "wood", WOOD); [paint(ring(k, .025, (0, 0, z), n=16, m=5), "metal", STUFF.iron) for k, z in ((.36, .20), (.365, .66))]; paint(chunk((.05, .50, .26), (.37, 0, .44), (0, 0, 0), bevel=.2), "wood", CREAM); lit(text("RUM", .24, .04, (.41, 0, .44)), WARM); solid((.7, .7, .9), (0, 0, .45))
def hottub():
    n = 18; R = 1.72
    for i in range(n): a = i * TAU / n; paint(chunk((.14, TAU * R / n * .98, .42), P(R, a, .20), (0, 0, a), bevel=.15, wonk=.02, seed=i), "wood", shade((.33, .215, .115), 1 + .12 * (i % 3 - 1))); paint(chunk((.40, TAU * R / n * .99, .07), P(R - .04, a, .43), (0, 0, a), bevel=.3, seed=i), "wood", shade((.38, .27, .155), 1 + .10 * (i % 2)))
    for z in (.12, .32): paint(ring(R + .08, .035, (0, 0, z), n=36, m=6), "metal", STUFF.iron)
    paint(lathe([(0, .05), (R - .1, .05), (R - .1, .40), (R - .06, .40), (R - .06, .02), (0, .02)], 28), "wood", (.16, .12, .09))
    for k in range(2): paint(chunk((.42, 1.3, .14 + .14 * k), (R + .56 - .36 * k, 0, .07 + .07 * k), bevel=.12, seed=k), "wood", PLANK)
    for k in range(5): paint(chunk((.5, .17, .035), (R - .05 - .02 * k, -.95 + .165 * k - .3, .485), (0, .02, .1), bevel=.2, seed=k), "cloth", (PINK, CREAM)[k % 2])
    for k in range(12): a = (k + .5) * TAU / 12; solid((.36, .92, .46), P(R - .03, a, .23), math.degrees(a))
    solid((.8, 1.3, .24), (R + .4, 0, .12)); lamp((.2, 0, 1.0), AQUA, 5, 1.0)
def tubsign():                                                                                             # its own piece: the see-through roofs would take the whole tub along
    R = 1.72
    for s in (1, -1): paint(tube([(-R - .1, s * 1.05, 0), (-R - .1, s * 1.05, 2.35)], [.08, .07], 8), "wood", WOOD)
    paint(chunk((.14, 2.7, .72), (-R - .02, 0, 2.05), bevel=.15), "wood", DARKWOOD); lit(text("HOT TUB", .58, .07, (-R + .08, 0, 2.05)), AQUA); paint(chunk((.08, 1.25, .5), (-R - .02, 0, 1.35), bevel=.15), "wood", CREAM)
    group(lambda: (paint(blob(.17, (0, 0, 0), (.4, 1.35, .9), 2, .02), "skin", TEAL), paint(slab([(0, 0), (.20, .15), (.20, -.15)], .06, (0, .18, 0), bevel=.01), "skin", TEAL), paint(ring(.29, .05, (.03, 0, 0), (0, PI / 2, 0), 18, 6), "gel", CORAL), paint(tube([(.05, .2, .2), (.05, -.2, -.2)], [.045, .045], 6), "gel", CORAL)), (-R + .06, 0, 1.35), (0, 0, 0), .78)              # no piranhas, honest
    solid((.3, 2.6, 2.4), (-R - .1, 0, 1.2))
def duck():                                                                                                # rubber, evil; swims in the tub
    paint(blob(.17, (0, 0, .10), (1.25, .95, .72), 3, .02), "gel", (.50, .34, .07)); paint(blob(.115, (.10, 0, .28), n=3, wonk=.02), "gel", (.50, .34, .07)); paint(chunk((.10, .11, .04), (.22, 0, .27), bevel=.35), "gel", CORAL); [lit(ball(.026, (.185, s * .055, .32), n=1), (1, .1, .05)) for s in (1, -1)]; paint(spike((-.17, 0, .14), (-1, 0, .8), .12, .06, (0, 0, .03), 6, 3), "gel", (.50, .34, .07))
def tubwater(): paint(lathe([(0, .0), (.8, .0), (1.56, .0), (1.56, -.02), (0, -.02)], 32), "gel", (.10, .30, .32), moles=0)

def guard():
    """The lifeguard's post: a low stage with the seat behind it. The harpoon gun is an extra piece, so it can turn."""
    n = 7; [paint(chunk((2.6, .38, .10), (0, -1.3 + (k + .5) * 2.6 / n, .20), bevel=.15, seed=k), "wood", (PLANK, PLANK2)[k % 2]) for k in range(n)]; paint(chunk((2.45, 2.5, .18), (0, 0, .09), bevel=.05), "wood", DARKWOOD); solid((2.6, 2.6, .25), (0, 0, .125))
def guardseat():                                                                                          # the seat is a piece of its own: it may turn to glass, the stage stays
    W = (.47, .43, .35)
    for s in (1, -1): paint(tube([(-1.0, s * .72, .1), (-1.35, s * .56, 2.1)], [.085, .075], 8), "wood", W); paint(tube([(-2.35, s * .78, 0), (-1.75, s * .56, 2.9)], [.085, .07], 8), "wood", W); paint(tube([(-1.0, s * .66, 2.02), (-1.95, s * .66, 2.05)], [.06, .06], 7), "wood", W)
    for k in range(5): paint(chunk((.10, 1.36 - .05 * k, .09), (-1.03 - .07 * k, 0, .42 + .36 * k), bevel=.25), "wood", W)
    paint(chunk((.80, 1.15, .10), (-1.55, 0, 1.92), bevel=.25), "wood", CORAL); paint(chunk((.10, 1.15, .85), (-1.93, 0, 2.42), (0, -.18, 0), bevel=.2), "wood", CORAL)
    lit(text("LIFE GUARD", .185, .04, (-1.84, 0, 2.55), (PI / 2 - .0, 0, PI / 2)), WARM); paint(ring(.34, .10, (-1.02, -.02, 1.32), (0, PI / 2 - .17, 0), 18, 8), "gel", CREAM); [paint(tube([Vector((-1.02, .34 * math.cos(a + d), 1.32 + .34 * math.sin(a + d))) for d in (-.22, 0, .22)], [.112] * 3, 8), "gel", CORAL) for a in (.78, 2.36, 3.93, 5.5)]
    group(lambda: (group(lambda: skull(.20, glasses=True), (0, 0, .78), (0, .1, .3)), group(lambda: ribs(.42, .18, 4), (-.08, 0, .52), (0, -PI / 2 + .12, 0)), bone((.02, .10, .06), (.45, .16, .10), .05), bone((.45, .16, .10), (.50, .18, -.42), .042), bone((.02, -.10, .06), (.45, -.14, .12), .05), bone((.45, -.14, .12), (.62, -.12, -.36), .042), bone((-.05, .2, .46), (.2, .42, .2)), bone((.2, .42, .2), (.36, .5, .05), .035), bone((-.05, -.2, .46), (.1, -.46, .7)), bone((.1, -.46, .7), (.12, -.2, .98), .035)), (-1.52, 0, 2.0))
    paint(tube([(-1.75, .35, 2.0), (-1.95, .42, 4.1)], [.045, .04], 7), "wood", CREAM); m = 10
    def top():
        for i in range(m): paint(panel([(1.15, -.42), (.92, -.20), (.5, -.03), (0, .05)], i * TAU / m, (i + 1) * TAU / m, .035), "cloth", CORAL if i % 2 else CREAM)
    group(top, (-1.95, .42, 4.08), (.05, -.12, 0)); solid((1.3, 1.7, 3), (-1.7, 0, 1.5)); lamp((.2, 0, 2.2), WARM, 5, .7)
def harpoon():                                                                                             # turns around its middle; the muzzle points along +X
    paint(tube([(0, 0, 0), (0, 0, .62)], [.13, .10], 10), "metal", STUFF.iron); paint(lathe([(0, 0), (.42, 0), (.36, .08), (0, .09)], 14), "metal", STUFF.iron); paint(chunk((.28, .30, .26), (0, 0, .72), bevel=.25), "metal", TEAL)
    paint(tube([(-.35, 0, .86), (.75, 0, .90), (.80, 0, .90)], [.13, .11, .14], 12), "metal", STUFF.steel); paint(ring(.13, .035, (.30, 0, .88), (0, PI / 2, 0), 14, 6), "gold", (.42, .30, .11)); paint(tube([(-.35, -.28, .72), (-.35, .28, .72)], [.045, .045], 7), "wood", WOOD); paint(tube([(-.30, 0, .84), (-.35, 0, .72)], [.05, .05], 6), "metal", STUFF.iron)
    for s in (1, -1): paint(lathe([(0, 0), (.22, 0), (.22, .05), (.12, .06), (.12, .16), (0, .16)], 14), "wood", WOOD).matrix_world = Matrix.Translation((0, s * .15, .66)) @ Euler((-s * PI / 2, 0, 0)).to_matrix().to_4x4()
    [paint(ring(.14, .03, (.0, s * (.20 + .04 * j), .66), (PI / 2, 0, 0), 14, 5), "fur", ROPE) for s in (1, -1) for j in range(2)]
def spear():                                                                                               # points along +X
    paint(tube([(-.75, 0, 0), (.55, 0, 0)], [.035, .035], 7), "wood", CREAM); paint(spike((.5, 0, 0), (1, 0, 0), .34, .10, (0, 0, 0), 6, 4), "silver", STUFF.silver); [paint(spike((.66, 0, 0), (-.9, .55 * math.cos(a), .55 * math.sin(a)), .26, .035, (0, 0, 0), 5, 3), "silver", STUFF.silver) for a in (0, PI / 2, PI, PI * 1.5)]; paint(ring(.05, .02, (-.72, 0, 0), (0, PI / 2, 0), 10, 5), "fur", ROPE); lit(ball(.05, (-.80, 0, 0), n=1), HOT)

def rocks():
    r = rnd(6); C = (.27, .245, .23)
    for k, (x, y, s) in enumerate(((0, 0, 1.55), (.9, 1.7, 1.15), (-.5, -1.8, 1.25), (1.5, -.9, .75), (-1.0, 1.4, 1.2), (1.4, .7, .55), (.6, -2.6, .7))): o = paint(blob(s, (x, y, s * .22), (1.05, 1, .92), 2, .34, k + 2), "stone", shade(C, r.uniform(.85, 1.15)), sharp=25); o.rotation_euler = (0, 0, r.uniform(0, 6))
    for k in range(9): a = k * .7; paint(tube([V3((1.55, 1.2 - k * .42, .55 - .05 * (k % 3))), V3((1.80, 1.15 - k * .42, .2)), V3((2.0, 1.2 - k * .42, -.05))], [.07, .10, .04], 6), "skin", LEAF, shift=-.25)
    star(.26, (1.15, .2, 1.05), (0, .9, .2), CORAL); star(.18, (.75, 2.55, .9), (-.7, .5, .2), MUST); [solid((2.4, 2.2, 3), (0, 0, 1.5), 20), solid((1.8, 1.8, 2.5), (.6, 1.7, 1.2)), solid((1.9, 1.9, 2.5), (-.3, -1.9, 1.2)), solid((1.0, 1.0, 1.5), (1.4, -.8, .7))]
def rock_s():
    for k, (x, y, s) in enumerate(((0, 0, .62), (.55, .5, .40), (-.3, -.62, .45))): paint(blob(s, (x, y, s * .2), (1.05, 1, .85), 2, .34, k + 5), "stone", shade((.24, .23, .225), 1 + .1 * (k - 1)), sharp=25)
    star(.15, (.42, -.1, .42), (0, .8, 0), CORAL); solid((1.3, 1.3, 1.0), (0, 0, .5))
def grass():                                                                                                # dune grass
    r = rnd(1)
    for k in range(46): a, d = r.uniform(0, TAU), r.uniform(0, .75); L = r.uniform(.45, .95); paint(spike(P(d, a, -.05), P(.45 * r.random(), a + r.uniform(-.8, .8), 1), L, .040, (.30 * math.cos(a), .30 * math.sin(a), -.12), 4, 4), "hair", ((.30, .285, .125), (.24, .245, .10), (.38, .32, .165))[k % 3])
    paint(blob(1.0, (0, 0, -.18), (1.15, 1, .34), 3, .15, 3), "cloth", SAND, sharp=80)
def dune():                                                                                                 # a low hill with grass that closes the beach off
    o = paint(blob(3.0, (0, 0, -.55), (1.0, 1.25, .48), 3, .30, 2), "cloth", SAND, sharp=90); r = rnd(9)
    for k in range(85): a, d = r.uniform(0, TAU), 2.4 * r.random() ** .6; x, y = d * math.cos(a), d * 1.2 * math.sin(a); z = -.55 + 1.42 * max(0, 1 - (x / 3.05) ** 2 - (y / 3.8) ** 2) ** .5; L = r.uniform(.6, 1.25); paint(spike((x, y, z - .1), (.3 * r.uniform(-1, 1), .3 * r.uniform(-1, 1), 1), L, .055, (.4 * r.uniform(-1, 1), .4 * r.uniform(-1, 1), -.15), 4, 4), "hair", ((.30, .285, .125), (.24, .245, .10), (.38, .32, .165))[k % 3])
    solid((4.6, 6, 2), (0, 0, .6))
def fence_():                                                                                               # sand fence: 2 units of thin slats held by wire
    r = rnd(3)
    for k in range(11): paint(chunk((.05, .11, 1.05 + r.uniform(-.12, .1)), (r.uniform(-.03, .03), -.92 + k * .185, .48), (r.uniform(-.08, .08), r.uniform(-.06, .06), 0), bevel=.2, seed=k), "wood", (.36, .30, .23) if k % 3 else (.30, .24, .18))
    for z in (.3, .8): paint(tube([(.05, -1, z), (.05, 0, z - .03), (.05, 1, z)], [.018] * 3, 4), "metal", STUFF.iron)
    paint(tube([(-.05, 0, -.1), (-.05, 0, 1.2)], [.055, .05], 7), "wood", WOOD); solid((.2, 2.0, 1.2), (0, 0, .6))
def campfire():
    [paint(blob(.21, P(.78, k * TAU / 10, .06), n=2, wonk=.25, seed=k), "stone", (.25, .24, .235), sharp=30) for k in range(10)]; [paint(tube([P(.55, k * TAU / 5, .02), P(.10, k * TAU / 5 + .3, .52)], [.085, .06], 7), "wood", DARKWOOD) for k in range(5)]; lit(blob(.38, (0, 0, .02), (1, 1, .35), 2, .3, 4), (1, .28, .05))
    for k, (a, L) in enumerate(((.7, 1.7), (2.8, 1.9), (4.75, 1.6))): c = P(1.95, a, .17); t = P(L / 2, a + PI / 2); paint(tube([c - t, c + t], [.21, .19], 10), "wood", (.30, .225, .15)); paint(lathe([(0, 0), (.17, .0), (0, .02)], 10), "wood", (.42, .33, .22)).matrix_world = Matrix.Translation(c + t) @ t.to_track_quat("Z", "Y").to_matrix().to_4x4(); solid((.45, L, .5), P(1.95, a, .25), math.degrees(a))
    c = P(1.85, 2.8, .38); group(lambda: (group(lambda: skull(.19), (0, 0, .72), (0, .2, 0)), group(lambda: ribs(.42, .18, 4), (-.08, 0, .48), (0, -PI / 2 + .25, 0)), bone((-.02, .2, .44), (.30, .30, .26)), bone((.30, .30, .26), (.62, .16, .30), .035), bone((-.02, -.2, .44), (.16, -.36, .2)), bone((.16, -.36, .2), (.42, -.2, .12), .035), [bone((0, s * .1, .04), (.42, s * .2, .22), .05) for s in (1, -1)], [bone((.42, s * .2, .22), (.55, s * .2, -.28), .042) for s in (1, -1)], paint(tube([(.60, .16, .30), (1.42, .04, .34)], [.018, .014], 5), "wood", WOOD), paint(chunk((.13, .10, .10), (1.42, .04, .34), bevel=.35), "bone", (.52, .48, .40))), c, (0, 0, 2.8 + PI))
    lamp((0, 0, .8), (1, .45, .12), 7, 1.3); solid((1.4, 1.4, .5), (0, 0, .25))
def cooler():
    paint(chunk((.58, .92, .50), (0, 0, .27), bevel=.12), "gel", CORAL); paint(chunk((.62, .96, .16), (-.12, 0, .62), (0, -.42, 0), bevel=.2), "gel", CREAM); paint(chunk((.48, .80, .06), (.0, 0, .52)), "gel", (.38, .47, .50)); r = rnd(3)
    [paint(chunk((.13, .13, .12), (r.uniform(-.15, .2), r.uniform(-.3, .3), .56), (r.random(), r.random(), r.random()), bevel=.2), "gel", (.42, .52, .55)) for _ in range(9)]; [paint(tube([(x, y, .5), (x + .02, y, .74)], [.05, .045], 9), "gel", c) for x, y, c in ((.10, .22, TEAL), (-.02, .05, MUST), (.12, -.10, TEAL))]
    paint(tube([(.12, -.30, .50), (.30, -.34, .66), (.40, -.34, .52)], [.06, .055, .05], 8), "skin", SKIN.teal); paint(blob(.075, (.42, -.34, .47), n=2), "skin", SKIN.teal); [paint(tube([(.44, -.34 + f * .04, .46), (.48, -.34 + f * .05, .36)], [.022, .018], 5), "skin", SKIN.teal) for f in (-1, 0, 1)]; solid((.7, 1, .7), (0, 0, .35))
def rowboat():
    S = [[Vector((x, k * w, h * t)) for k, t in ((-1, .62), (-.86, .28), (-.42, .03), (0, 0), (.42, .03), (.86, .28), (1, .62))] for x, w, h in ((-1.7, .55, .9), (-1.2, .74, .92), (0, .85, 1.0), (1.0, .66, 1.1), (1.7, .26, 1.3), (1.95, .05, 1.5))]
    def go():
        paint(loft([r + [p * 1 + V3((0, -.07 * (1 if p.y > 0 else -1 if p.y < 0 else 0), .06)) for p in reversed(r)] for r in S]), "wood", TEAL, sharp=40, stains=.5); [paint(tube([r[i] for r in S], [.055] * len(S), 7), "wood", CREAM) for i in (0, -1)]; [paint(chunk((.26, 1.4 - .25 * abs(x), .06), (x, 0, .40), bevel=.2), "wood", WOOD) for x in (-.85, .15)]
        paint(tube([(-1.5, .3, .55), (1.4, .75, .62)], [.035, .035], 6), "wood", WOOD); paint(chunk((.5, .2, .04), (1.6, .78, .62), bevel=.3), "wood", CORAL)
    group(go, (0, 0, .02), (.24, -.03, 0)); group(lambda: skull(.2), (-.3, .1, .62), (.3, .1, .5)); bone((.1, -.3, .42), (.6, -.1, .5)); paint(blob(1.0, (0, .3, -.18), (1.9, .9, .30), 2, .15), "cloth", SAND, sharp=80); solid((3.4, 1.7, 1.2), (0, 0, .5))
def drift():
    paint(tube([(-1.6, .1, .12), (-.6, -.05, .20), (.5, .05, .20), (1.5, -.1, .30)], [.12, .22, .20, .10], 9), "wood", (.38, .33, .27)); paint(tube([(.2, .05, .28), (.5, .4, .62), (.62, .75, .72)], [.10, .07, .03], 7), "wood", (.38, .33, .27)); paint(tube([(-.8, -.05, .28), (-1.0, -.45, .52)], [.09, .04], 7), "wood", (.36, .31, .25)); [paint(tube([(.9 + .1 * k, -.3 + .1 * k, .06), (.75 + .15 * k, .05, .40), (.95 + .1 * k, .35, .05)], [.03, .06, .03], 6), "skin", LEAF, shift=-.25) for k in range(4)]; solid((3.0, .45, .5), (0, 0, .25))
def shells():
    r = rnd(2)
    for k in range(9): a, d = r.uniform(0, TAU), r.uniform(.1, 1.5); (shell if k % 3 else star)(r.uniform(.10, .20), P(d, a, .01), (0, 0, r.uniform(0, 6)), (PINK, CREAM, CORAL, MUST, (.34, .26, .30))[k % 5])
    paint(tube([(.5, .5, .04), (.62, .62, .05), (.78, .66, .03)], [.07, .05, .01], 8), "bone", (.44, .34, .24))
def weed():
    r = rnd(5)
    for k in range(13): a = r.uniform(-.5, .5); x, y = r.uniform(-.3, .3), -1.6 + k * .27; L = r.uniform(.5, .95); d = P(L / 2, PI / 2 + a * 2.2); q = V3((x, y, .035)); paint(tube([q - d, q - d * .4 + V3((.10, 0, .05)), q + d * .3 + V3((-.10, 0, .04)), q + d], [.02, .055, .05, .015], 6), "skin", (LEAF, (.20, .165, .07), (.13, .19, .085))[k % 3], shift=-.2)
    [paint(ball(.05, (r.uniform(-.4, .4), r.uniform(-1.5, 1.5), .06), n=1), "gel", (.30, .26, .09)) for _ in range(12)]; shell(.14, (.3, .6, .02), (0, 0, 2), PINK)
def flops():                                                                                                 # flip-flops, one still occupied, and a dropped cone
    for k, (x, y, a) in enumerate(((0, .2, .3), (.35, -.35, -1.1))): paint(slab([(-.11, -.24), (.11, -.24), (.13, .10), (.09, .26), (-.09, .26), (-.13, .10)], .06, (x, y, .035), (0, PI / 2, a), .025), "gel", CORAL); [paint(tube([V3((x, y, .06)) + Matrix.Rotation(a, 3, "Z") @ V3((-.12, 0, 0)), V3((x, y, .13)) + Matrix.Rotation(a, 3, "Z") @ V3((0, s * .07, 0)), V3((x, y, .06)) + Matrix.Rotation(a, 3, "Z") @ V3((.10, s * .11, 0))], [.018] * 3, 5), "gel", CREAM) for s in (1, -1)]
    bone((0, .2, .10), (.03, .22, .52), .05); paint(lathe([(0, 0), (.13, .33), (0, .30)], 10), "bone", (.42, .275, .115)).matrix_world = Matrix.Translation((-.6, -.2, .30)) @ Euler((PI - .5, .3, 0)).to_matrix().to_4x4(); paint(blob(.24, (-.62, -.08, .0), (1.2, 1, .45), 2, .2, 3), "gel", PINK)
def clam():                                                                                                  # what the tide leaves: the lower half ...
    n = 11; V = []
    for ring_, (k, z) in enumerate(((1, .30), (.72, .10), (.25, 0))): V += [Vector((k * .52 * math.cos(a) * (1.05 if i % 2 else .97), k * .62 * math.sin(a) * (1.05 if i % 2 else .97), z)) for i, a in enumerate([j * TAU / (2 * n) for j in range(2 * n)])]
    m = 2 * n; top = [p * .86 + V3((0, 0, .05)) for p in V[:m]]; F = [(r * m + i, (r + 1) * m + i, (r + 1) * m + (i + 1) % m, r * m + (i + 1) % m) for r in (0, 1) for i in range(m)] + [tuple(range(2 * m, 3 * m))] + [(i, (i + 1) % m, 3 * m + (i + 1) % m, 3 * m + i) for i in range(m)] + [tuple(range(4 * m - 1, 3 * m - 1, -1))]; paint(mesh(V + top, F), "bone", (.38, .26, .30), sharp=40); paint(blob(.36, (0, 0, .28), (1.05, 1.3, .35), 2, .1), "gel", PINK)
def clamlid():                                                                                               # ... and the lid, hinged at the origin
    n = 11; m = 2 * n; V = []
    for k, z in ((1, 0), (.72, .22), (.25, .32)): V += [Vector((.52 + k * .52 * math.cos(a) * (1.05 if i % 2 else .97), k * .62 * math.sin(a) * (1.05 if i % 2 else .97), z)) for i, a in enumerate([j * TAU / m for j in range(m)])]
    low = [Vector((.52 + (p.x - .52) * .85, p.y * .85, .03)) for p in V[:m]]; F = [(r * m + i, r * m + (i + 1) % m, (r + 1) * m + (i + 1) % m, (r + 1) * m + i) for r in (0, 1) for i in range(m)] + [tuple(range(3 * m - 1, 2 * m - 1, -1))] + [(i, 3 * m + i, 3 * m + (i + 1) % m, (i + 1) % m) for i in range(m)] + [tuple(range(3 * m, 4 * m))]; paint(mesh(V + low, F), "bone", (.40, .275, .315), sharp=40)
def pearl(): paint(ball(.17, (0, 0, 0), n=3), "silver", (.58, .55, .50), sharp=180)
def fin():
    paint(slab([(-.55, -.2), (.55, -.2), (.42, .15), (.30, .42), (.34, .78), (.18, .84), (-.10, .55), (-.40, .1)], .16, (0, 0, 0), (0, 0, -PI / 2), .06), "skin", (.20, .235, .255), sharp=60, moles=3)
def buoys():                                                                                                 # 5 units of rope and floats along Y: this far and no further
    rope((0, -2.5, 0), (0, 2.5, 0), .0, .035); [paint(tube([(0, -2.1 + k * .84, 0), (0, -1.95 + k * .84, 0), (0, -1.75 + k * .84, 0), (0, -1.6 + k * .84, 0)], [.07, .17, .17, .07], 10), "gel", CORAL if k % 2 else CREAM) for k in range(6)]
def bell():                                                                                                  # a bell buoy
    paint(lathe([(0, -.4), (.62, -.35), (.74, .0), (.66, .22), (0, .26)], 18), "metal", CORAL); [paint(tube([P(.5, a, .2), P(.16, a, 1.55)], [.05, .045], 7), "metal", CREAM) for a in (0, PI / 2, PI, PI * 1.5)]; paint(lathe([(.24, .80), (.20, 1.0), (.10, 1.16), (0, 1.2)], 14), "gold", (.42, .30, .11)); paint(lathe([(0, 1.5), (.24, 1.5), (.18, 1.6), (0, 1.62)], 12), "metal", CORAL); lit(ball(.15, (0, 0, 1.74)), (1, .3, .05)); paint(chunk((.02, .5, .4), (.36, 0, .62), (0, -.26, 0), bevel=.1), "metal", CREAM)
def lights():                                                                                                # a string of bulbs, 5 units along Y
    n = 14; pts = [Vector((0, -2.5 + 5 * i / n, 2.75 - .55 * (1 - ((i - n / 2) / (n / 2)) ** 2))) for i in range(n + 1)]; paint(tube(pts, [.02] * len(pts), 4), "leather", DARK); [lit(ball(.085, p - Vector((0, 0, .10)), n=1), (WARM, HOT, AQUA, WARM)[i % 4]) for i, p in enumerate(pts[1:-1])]
def post():
    paint(tube([(0, 0, 0), (0, 0, 2.9)], [.10, .075], 9), "wood", WOOD); paint(lathe([(0, 2.82), (.13, 2.84), (.14, 2.93), (0, 2.97)], 10), "metal", STUFF.iron); [paint(ring(.10, .028, (0, 0, .5 + k * .07), n=12, m=6), "fur", ROPE) for k in range(3)]; solid((.25, .25, 3), (0, 0, 1.5))
def signs():                                                                                                 # which way to regret
    paint(tube([(0, 0, -.1), (.03, .02, 2.5)], [.10, .08], 9), "wood", WOOD)
    for k, (s, z, c, d, ro) in enumerate((("BAR", 2.15, CORAL, 1, .06), ("SHARKS", 1.62, TEAL, -1, -.05), ("HELL", 1.12, MUST, 1, .10))): line = [(-.62, -.2), (.55, -.2), (.86, 0), (.55, .2), (-.62, .2)]; line = [(y * d, zz) for y, zz in line]; paint(slab(line, .09, (.12, d * .16, z), (ro * d, 0, 0), .02), "wood", c); lit(text(s, .30, .04, (.19, d * .18, z), (PI / 2, 0, PI / 2)), WARM)
    group(lambda: gull(), (0, 0, 2.52), (0, 0, .5)); paint(blob(.4, (0, 0, -.06), (1, 1, .4), 2, .15, 2), "cloth", SAND, sharp=80); solid((.3, .3, 2.4), (0, 0, 1.2))
def gull():
    W, G = (.50, .48, .43), (.27, .285, .30); paint(blob(.17, (0, 0, .24), (1.5, .95, .95), 3, .03), "fur", W); paint(blob(.115, (.20, 0, .44), n=3, wonk=.03), "fur", W); [paint(blob(.15, (-.06, s * .13, .27), (1.55, .35, .75), 2, .03), "fur", G) for s in (1, -1)]; paint(spike((.29, 0, .43), (1, 0, -.12), .17, .045, (0, 0, -.05), 6, 4), "bone", MUST); [paint(ball(.030, (.27, s * .075, .48), n=1), "flat", DARK) for s in (1, -1)]; [paint(tube([(.02, s * .06, .14), (.02, s * .06, 0)], [.018, .018], 5), "bone", MUST) for s in (1, -1)]; paint(spike((-.2, 0, .24), (-1, 0, .05), .17, .07, (0, 0, 0), 5, 3), "fur", G)
def shower():                                                                                                 # rinse off the sand, keep the germs
    paint(chunk((1.2, 1.2, .12), (0, 0, .06), bevel=.15), "wood", PLANK); paint(chunk((.18, .7, 2.3), (-.45, 0, 1.2), bevel=.12), "wood", TEAL); paint(tube([(-.38, 0, .9), (-.38, 0, 2.5), (-.2, 0, 2.62), (.1, 0, 2.55)], [.05, .05, .05, .05], 8), "silver", STUFF.steel); paint(lathe([(0, .10), (.06, .10), (.17, 0), (0, -.01)], 14), "silver", STUFF.steel).location = (.12, 0, 2.42); paint(ring(.09, .025, (-.33, .0, 1.25), (0, PI / 2, 0), 12, 5), "metal", CORAL); [paint(blob(.13, (.1 + .1 * k, .3 - .3 * k, .13), (1.2, 1, .3), 2, .2, k), "gel", (.20, .33, .10)) for k in range(3)]; solid((.3, .8, 2.4), (-.45, 0, 1.2))
def racks():                                                                                                  # a rack of rental boards
    for s in (1, -1): paint(tube([(0, s * 1.5, 0), (0, s * 1.5, 1.35)], [.075, .07], 8), "wood", WOOD); paint(tube([(-.55, s * 1.5, .03), (.55, s * 1.5, .03)], [.07, .07], 8), "wood", WOOD)
    [paint(tube([(0, -1.6, z), (0, 1.6, z)], [.05, .05], 7), "wood", WOOD) for z in (.45, 1.25)]; [surfboard(2.15 - .1 * (k % 2), .50, c, st, (.13, -1.15 + k * .58, 1.05), (.04 * (k - 2), -.10, 0), None, False) for k, (c, st) in enumerate(((CREAM, CORAL), (TEAL, CREAM), (MUST, NAVY), (CORAL, CREAM), (NAVY, MUST)))]; solid((.6, 3.2, 2), (0, 0, 1))
def stuck():                                                                                                  # a board stuck in the sand, bite included
    surfboard(2.2, .56, MUST, CORAL, (0, 0, .85), (.10, .06, 0), (.28, .45, .28), True); paint(blob(.42, (0, 0, -.05), (.9, 1.1, .4), 2, .15, 2), "cloth", SAND, sharp=80); solid((.25, .55, 1.9), (0, 0, .95))
def donut():                                                                                                 # the swimming ring of a floatie, on its own at last
    R, r = .335, .135; q = rnd(2); paint(ring(R, r, n=24, m=10), "gel", (.42, .27, .13), sharp=85); o = ring(R, r * 1.07, n=24, m=10)
    for v in o.data.vertices:
        a = math.atan2(v.co.y, v.co.x)
        if v.co.z < -.010 + .028 * math.sin(a * 7) + .018 * math.sin(a * 4 + 1): c = P(R, a); v.co = c + (v.co - c) * .86
    paint(o, "gel", (.52, .23, .26), sharp=85)
    for i in range(20): a, b = q.uniform(0, TAU), q.uniform(.35, PI - .35); at = P(R + r * 1.07 * math.cos(b), a, r * 1.07 * math.sin(b)); t = q.uniform(0, PI); d = V3((math.cos(t) * .026, math.sin(t) * .026, 0)); paint(tube([at - d, at + d], [.012, .012], 5), "gel", (CREAM, TEAL, MUST, NAVY)[i % 4])
# ---------------------------------------------------------------- the Bite: big things made for the bay (docs/plans/beach.svg)
WALK_IN, WALK_OUT, WALK_DEG = 36.7, 47.3, 19.5                                                         # the boardwalk is a ring around the origin; one piece = 19.5 degrees of it, its middle towards +X
def walk_(seed):
    """Every board is one strip across the whole walk, wider outside than inside, so the boards turn with the curve and draw it."""
    r = rnd(seed); n = 13; d = math.radians(WALK_DEG) / n; last = None
    for i in range(n):
        a = (i + .5 - n / 2) * d; tone = r.choice([t for t in range(4) if t != last]); last = tone; x0, x1 = WALK_IN + r.uniform(-.26, .02), WALK_OUT + r.uniform(-.02, .22); m = (x0 + x1) / 2
        o = chunk((x1 - x0, 1, .12), bevel=0, wonk=0); half = d * .5 - .0017
        for v in o.data.vertices: x = v.co.x + m; v.co.y = (1 if v.co.y > 0 else -1) * x * math.tan(half + r.uniform(-.0006, .0004))
        o.location = P(m, a, .180 + r.uniform(-.006, .010)); o.rotation_euler = (0, 0, a); paint(o, "wood", shade((PLANK, PLANK2, (.33, .27, .22), (.40, .33, .26))[tone], (.98, .84, .80, 1.06)[tone] * r.uniform(.94, 1.06)), shift=0)
        for x in (WALK_IN + .45, 42, WALK_OUT - .45):
            for s in (-.3, .3): paint(tube([P(x, a + s * d, .235), P(x, a + s * d, .252)], [.055, .045], 6), "metal", DARK)       # nails, in three curved rows
    for i in range(6): a = (i - 2.5) * math.radians(WALK_DEG) / 6; paint(chunk((.20, (WALK_IN - .1) * math.radians(WALK_DEG) / 6 * 1.01, .30), P(WALK_IN - .04, a, .06), (0, 0, a), bevel=.12, seed=i), "wood", DARKWOOD)
    for i in range(4): a = (i - 1.5) * math.radians(WALK_DEG) / 4; solid((WALK_OUT - WALK_IN, 42 * math.radians(WALK_DEG) / 4 + .35, .24), P(42, a, .12), math.degrees(a))
def walk_a(): walk_(21)
def walk_b(): walk_(22)

SHIP_BOW = ((0, 2.8, 3.1, -1.0), (1.6, 2.82, 3.1, -1.0), (3.2, 2.8, 3.15, -1.0), (5, 2.7, 3.3, -.95), (7, 2.35, 3.6, -.8), (8.8, 1.75, 3.95, -.5), (10.2, 1.05, 4.3, .1), (11.2, .45, 4.6, 1.0), (11.9, .05, 4.8, 2.1))
SHIP_STERN = ((0, 2.8, 3.1, -1.0), (-1.6, 2.82, 3.1, -1.0), (-4, 2.8, 3.1, -1.0), (-7, 2.7, 3.15, -.8), (-9.4, 2.4, 3.3, -.2), (-10.8, 2.0, 3.45, .6), (-11.5, 1.55, 3.5, 1.4))
BITE = 1.35                                                                                              # how deep the teeth went in
def ship_(rows, sg):
    """Half of the UNSINKABLE II, along X, bitten off at x = 0. sg = +1: this half lies on the +X side."""
    HULL, RUST, INSIDE = (.50, .47, .40), (.27, .115, .06), (.16, .075, .06); K = 40
    bite = lambda s, n=4, A=BITE: sg * A * abs(math.sin(s * n * PI)) ** .8                                 # round tooth marks, sharp tips between them
    def section(q, first):
        x, w, top, low = q; out = []
        for k in range(K + 1):
            s = k / K; c, z = math.cos(PI * s), math.sin(PI * s); out.append(Vector((x + (bite(s) if first else 0), -w * math.copysign(abs(c) ** .42, c), top - (top - low) * z ** 1.1)))
        return out
    S = [section(q, i == 0) for i, q in enumerate(rows)]
    def skin(a, b, col, off=0, flip=False, kind="gel"):
        R = [[p - V3((0, math.copysign(off, p.y) if abs(p.y) > .2 else 0, -off)) for p in r[a:b + 1]] for r in S]; V = [p for r in R for p in r]; n = b - a + 1
        F = [(i * n + j, i * n + j + 1, (i + 1) * n + j + 1, (i + 1) * n + j) for i in range(len(R) - 1) for j in range(n - 1)]; F = [f if (sg > 0) == flip else tuple(reversed(f)) for f in F]; paint(mesh(V, F), kind, col, sharp=50, stains=.5)
    for a, b, col in ((0, 9, HULL), (9, 31, CORAL), (31, 40, HULL)): skin(a, b, col)
    skin(0, 40, INSIDE, .10, True, "wood"); e = S[0]
    paint(tube(e, [.105] * len(e), 7), "metal", RUST)                                                       # the torn edge
    for r0, r1 in ((0, 1), (-1, -1)):
        q = [r[0 if r0 == 0 else -1] for r in S]; y = 1 if r0 == 0 else -1; paint(tube([p + V3((0, 0, .03)) for p in q], [.10] * len(q), 8), "wood", (.30, .20, .11)); paint(tube([p + V3((0, -y * .02, -.42)) for p in q], [.085] * len(q), 7), "gel", NAVY)
    def floor(z, w, x1, col, A=.9, n=3, thick=.14):                                                         # a deck with its own tooth marks
        Y = [-w + 2 * w * k / 30 for k in range(31)]; X0 = [bite((k + (.5 if n == 2 else 0)) / 30, n, A) for k in range(31)]; paint(loft([[Vector((x, y, z)) for x, y in zip(X0, Y)] + [Vector((x, y, z - thick)) for x, y in reversed(list(zip(X0, Y)))], [Vector((sg * x1, y, z)) for y in Y] + [Vector((sg * x1, y, z - thick)) for y in reversed(Y)]]), "wood", col, sharp=40)
    L = 3.4; floor(.35, 2.5, L, (.30, .17, .13)); floor(1.75, 2.62, L, (.33, .20, .14), 1.1, 2)
    paint(chunk((.14, 5.3, 4.0), (sg * L, 0, 1.0)), "wood", (.23, .12, .10))                                    # the wall at the end of the open rooms
    deck = [q for q in rows]; D = [[Vector((q[0] + (bite(k / 16, 3, 1.0) if i == 0 else 0), (-1 + k / 8) * q[1] * .97, q[2] - .32)) for k in range(17)] for i, q in enumerate(deck)]; V = [p for r in D for p in r]
    F = [(i * 17 + j, i * 17 + j + 1, (i + 1) * 17 + j + 1, (i + 1) * 17 + j) for i in range(len(D) - 1) for j in range(16)]; F = [tuple(reversed(f)) if sg > 0 else f for f in F]; paint(mesh(V, F), "wood", (.36, .27, .18)); paint(tube([p for p in D[0]], [.09] * 17, 6), "metal", RUST)
    for z, y in ((1.15, -1.3), (1.15, 1.25), (2.5, -.4), (2.5, 1.5)): lit(chunk((.08, .62, .5), (sg * (L - .09), y, z), bevel=.2), WARM)     # somebody left the light on
    for z, y, c in ((.35, -.9, TEAL), (1.75, .8, PINK)): paint(chunk((1.5, .9, .34), (sg * 2.35, y, z + .22), bevel=.2), "cloth", c); paint(chunk((.36, .8, .20), (sg * 2.95, y, z + .46), bevel=.3), "cloth", CREAM)      # beds
    group(lambda: (group(lambda: skull(.24), (0, 0, .95), (0, .1, 0)), group(lambda: ribs(.42, .2, 4), (-.08, 0, .66), (0, -PI / 2 + .1, 0))), (sg * 2.2, .8, 2.02), (0, 0, 0 if sg < 0 else PI)); lamp((sg * 1.3, 0, 1.6), WARM, 9, 1.4)
    for k in range(6):                                                                                      # portholes
        x = sg * (2.2 + k * 1.15)
        for s in (1, -1):
            w = np_w(rows, x) + .03; paint(ring(.23, .06, (x, s * w, 1.72), (PI / 2, 0, 0), 16, 7), "gold", (.34, .25, .12)); (lit if (k + (s > 0)) % 3 else lambda o, c: paint(o, "flat", (.04, .06, .08)))(ball(.20, (x, s * (w - .02), 1.72), (1, .25, 1), 2), WARM)
def np_w(rows, x):
    q = sorted((r[0], r[1]) for r in rows)
    for a, b in zip(q, q[1:]):
        if a[0] <= x <= b[0]: return a[1] + (b[1] - a[1]) * (x - a[0]) / (b[0] - a[0])
    return q[-1][1]
def house(x0, x1, w, z0, z1, col, roof): paint(chunk((x1 - x0, 2 * w, z1 - z0), ((x0 + x1) / 2, 0, (z0 + z1) / 2), bevel=.06), "gel", col); paint(chunk((x1 - x0 + .5, 2 * w + .5, .14), ((x0 + x1) / 2, 0, z1 + .05), bevel=.25), "gel", roof)
def ship_bow():
    def boat():
        ship_(SHIP_BOW, 1); house(3.6, 7.0, 1.35, 2.95, 4.35, CORAL, CREAM)
        for k in range(3): [lit(chunk((.62, .05, .46), (4.25 + k * 1.05, s * 1.37, 3.80), bevel=.2), WARM) for s in (1, -1)]
        paint(chunk((.05, 2.1, .50), (7.03, 0, 3.86), bevel=.15), "chitin", (.05, .10, .13)); paint(tube([(5.2, 0, 4.4), (5.0, 0, 6.6)], [.12, .06], 8), "silver", (.44, .45, .47)); paint(chunk((.12, 1.7, .14), (5.08, 0, 5.8), bevel=.3), "gel", CREAM); lit(ball(.12, (4.99, 0, 6.68)), HOT)
        paint(tube([(9.0, -.6, 3.86), (9.0, .6, 3.86)], [.22, .22], 12), "metal", STUFF.iron); [paint(ring(.27, .05, (9.0, s * .5, 3.86), (PI / 2, 0, 0), 16, 6), "metal", STUFF.iron) for s in (1, -1)]
        for s in (1, -1):                                                                                   # every letter lies on the curved planks by itself
            for k, ch in enumerate("UNSINKABLE II"):
                x = 6.1 - s * (k - 6) * .40
                if ch != " ": a = math.atan2(np_w(SHIP_BOW, x + .25) - np_w(SHIP_BOW, x - .25), .5); lit(text(ch, .60, .09, (x, s * (np_w(SHIP_BOW, x) * .984 + .05), 2.42), (PI / 2, 0, PI + a if s > 0 else -a)), AQUA)
        for s in (1, -1): paint(ring(.42, .12, (3.9, s * 1.42, 3.4), (PI / 2, 0, 0), 18, 8), "gel", CREAM)
    group(boat, (0, 0, .1), (.13, -.075, 0)); r = rnd(9)
    for k in range(18): a = k * TAU / 18; q = Vector((5.4 + 6.0 * math.cos(a), 2.7 * math.sin(a), -.10)); paint(blob(r.uniform(.8, 1.3), q, (1.3, .9, .34), 2, .15, k), "cloth", SAND, sharp=80) if q.x > 1.4 else None
    solid((2.0, .5, 4), (1.2, 2.5, 1.5)); solid((2.0, .5, 4), (1.2, -2.5, 1.5)); solid((3.9, 5.5, 5), (3.6, 0, 1.6)); solid((2.6, 5.0, 5), (6.7, 0, 1.6)); solid((1.9, 3.6, 5), (8.8, 0, 1.6)); solid((1.9, 1.7, 5), (10.6, 0, 1.8))
def ship_stern():
    def boat():
        ship_(SHIP_STERN, -1); house(-7.6, -3.7, 1.55, 2.80, 4.10, CORAL, CREAM)
        for k in range(3): [lit(chunk((.62, .05, .46), (-6.75 + k * 1.1, s * 1.57, 3.55), bevel=.2), WARM) if (k + s) % 2 else paint(chunk((.62, .05, .46), (-6.75 + k * 1.1, s * 1.57, 3.55), bevel=.2), "flat", (.04, .06, .08)) for s in (1, -1)]
        for a, b, c in ((4.15, 5.05, CORAL), (5.05, 5.45, CREAM), (5.45, 5.95, NAVY)): paint(tube([(-6.1, 0, a), (-6.2, 0, b)], [.62 - (a - 4.1) * .04, .62 - (b - 4.1) * .04], 16), "gel", c)
        paint(ring(.55, .09, (-6.27, 0, 5.95), n=18, m=7), "metal", STUFF.iron); paint(lathe([(0, 3.12), (.50, 3.12), (.50, 3.06), (0, 3.06)], 18), "flat", DARK).location = (-6.27, 0, 2.86)
        paint(tube([(-10.9, 0, 3.4), (-11.4, 0, 5.2)], [.06, .04], 7), "wood", WOOD); paint(slab([(0, 0), (1.1, .1), (1.0, .7), (.5, .62), (0, .75)], .03, (-11.35, .02, 4.4), (0, 0, PI / 2 + .4), .01), "cloth", CORAL)
    group(boat, (0, 0, -.55), (-.10, .10, 0))
    solid((2.0, .5, 4), (-1.2, 2.5, .8)); solid((2.0, .5, 4), (-1.2, -2.5, .8)); solid((4.6, 5.5, 5), (-4.0, 0, .8)); solid((2.6, 5.1, 5), (-7.5, 0, .8)); solid((2.4, 4.2, 5), (-9.9, 0, 1.0))

def totem_(w, h, col, eyes, seed=0):                                                                        # tikiface for a crowd: a quarter of its triangles
    f = h / 2
    for i in range(2):
        z = i * f; c = (col, shade(CORAL, .9), TEAL)[(i + seed) % 3]; paint(chunk((w * 1.02, w * 1.08, f * .97), (0, 0, z + f * .49), bevel=.2, wonk=.03, seed=i + seed), "wood", c)
        paint(chunk((w * .3, w * 1.16, f * .15), (w * .48, 0, z + f * .80), (0, .25, 0), bevel=.25), "wood", shade(col, .62)); paint(chunk((w * .34, w * .24, f * .34), (w * .56, 0, z + f * .55), (0, .18, 0), bevel=.3), "wood", shade(col, 1.15))
        for s in (1, -1): paint(chunk((w * .08, w * .34, f * .20), (w * .51, s * w * .28, z + f * .62), bevel=.3), "bone", CREAM); lit(chunk((w * .08, w * .22, f * .12), (w * .54, s * w * .28, z + f * .62), bevel=.3), eyes)
        paint(chunk((w * .12, w * .82, f * .26), (w * .50, 0, z + f * .22), bevel=.35), "flat", DARK)
        for k in range(4): paint(chunk((w * .11, w * .13, f * .14), (w * .55, (k - 1.5) * w * .2, z + f * (.28 if k % 2 else .16)), bevel=.2, seed=k), "bone", STUFF.tooth)
def tikihut():                                                                                          # the round bar on the island: totems hold up the roof
    for i in range(32): a = i * TAU / 32; paint(tube([P(2.55, a, 0), P(2.58, a, 1.02)], [.24, .23], 5), "bone", (MUST if i % 2 else (.40, .32, .13)))
    paint(lathe([(1.9, 1.02), (2.86, 1.02), (2.90, 1.10), (2.84, 1.18), (1.9, 1.18)], 26), "wood", shade(WOOD, 1.25)); paint(lathe([(0, 0), (1.35, 0), (1.35, 2.1), (0, 2.1)], 12), "wood", DARKWOOD); [paint(ring(2.72, .05, (0, 0, z), n=28, m=4), "fur", ROPE) for z in (.2, .85)]
    r = rnd(4)
    for z in (1.24, 1.66):
        paint(ring(1.45, .07, (0, 0, z), n=18, m=4), "wood", WOOD)
        for i in range(14): a = i * TAU / 14; h = r.uniform(.8, 1.2); paint(lathe([(0, 0), (.085, 0), (.09, .19 * h), (.03, .29 * h), (.033, .37 * h), (0, .38 * h)], 5), "gel", (TEAL, CORAL, MUST, (.14, .26, .10), PLUM)[r.randrange(5)]).location = P(1.47, a, z + .05)
    for i in range(6): a = (i + .5) * TAU / 6; group(lambda: totem_(.80, 2.12, (.30, .20, .11), (LIME, HOT, AQUA)[i % 3], i), P(3.05, a), (0, 0, a))
    for i in range(3): a = i * TAU / 3 + .16; glass(P(2.45, a, 1.20), (CORAL, HOT, TEAL)[i % 3], (MUST, PINK, CREAM)[i % 3])
    octasolid(3.1, 3.4); [lamp(P(2.3, a, 1.7), WARM, 6, .8) for a in (PI, PI - 2.1, PI + 2.1)]

def tikiroof():                                                                                         # its roof is a piece of its own: only this turns to glass, the bar and the totems stay
    paint(lathe([(0, 2.1), (1.35, 2.1), (1.35, 2.9), (0, 2.9)], 12), "wood", DARKWOOD)
    for i in range(6): a = (i + .5) * TAU / 6; paint(tube([P(3.05, a, 2.05), P(3.05, a, 3.25)], [.15, .13], 8), "wood", WOOD); paint(ring(.16, .035, P(3.05, a, 2.24), n=12, m=5), "fur", ROPE)
    thatch([(4.15, 4.15, 2.95, .74), (3.5, 3.5, 3.34, .74), (2.8, 2.8, 3.76, .72), (2.1, 2.1, 4.20, .68), (1.4, 1.4, 4.66, .62), (.2, .2, 5.34, .40)], 20)
    paint(lathe([(0, 2.95), (4.0, 2.72), (2.4, 3.66), (1.3, 4.60), (.62, 5.12), (0, 5.3)], 24), "fur", THATCH2); group(lambda: skull(.42), (0, 0, 5.55), (0, .15, PI)); [bone(P(.2, a, 5.2), P(.75, a, 5.95), .06) for a in (.6, -.6, 2.5, -2.5)]

def pierpart(x0, x1, z0, z1, tilt, seed, missing=()):                                                        # boards of a pier from x0 to x1, its top going from z0 down to z1
    r = rnd(seed); n = round((x1 - x0) / .52)
    for i in range(n):
        if i in missing: continue
        t = (i + .5) / n; paint(chunk((.48, 2.6 + r.uniform(-.12, .12), .11), (x0 + (x1 - x0) * t, r.uniform(-.05, .05), z0 + (z1 - z0) * t - .055), (tilt + r.uniform(-.02, .02), math.atan2(z0 - z1, x1 - x0), r.uniform(-.03, .03)), bevel=.14, wonk=.03, seed=seed * 9 + i), "wood", shade((PLANK, PLANK2)[r.randrange(2)], r.uniform(.84, 1.12)))
    for s in (1, -1): paint(chunk((x1 - x0, .16, .24), ((x0 + x1) / 2, s * 1.1, (z0 + z1) / 2 - .22), (tilt, math.atan2(z0 - z1, x1 - x0), 0), bevel=.12), "wood", DARKWOOD)
def post_(x, y, top, lean=0, seed=0):
    paint(tube([(x, y, -1.3), (x + lean * .4, y, 0), (x + lean, y + lean * .3, top)], [.20, .19, .16], 11), "wood", DARKWOOD); [paint(ring(.20, .032, (x + lean * .5, y, z), n=14, m=6), "fur", ROPE) for z in (.10, .18, .26)] if top > .5 else None
def pier_a():                                                                                              # the piece that still hangs on to the shore; every part lower than the one before
    pierpart(0, 4.6, .26, .22, 0, 1, (6,)); pierpart(4.65, 7.7, .02, -.12, .05, 2, (3,)); pierpart(7.75, 10.3, -.36, -.62, -.07, 3, (4,))
    for x, t, l in ((.3, .95, 0), (4.4, 1.05, .05), (7.5, .9, -.12), (10.0, .45, .25)): [post_(x, s * 1.32, t - .25 * (s < 0), l * s, x) for s in (1, -1)]
    solid((4.7, 2.6, 1.5), (2.3, 0, -.51)); solid((3.1, 2.6, 1.2), (6.2, 0, -.66)); solid((2.6, 2.6, .8), (9.0, 0, -.88))
def pier_b():                                                                                              # what is left further out
    pierpart(-2.0, 2.1, -.02, -.50, .10, 4, (2, 6)); [post_(x, s * 1.32, t, l * s, 0) for x, s, t, l in ((-1.9, 1, 1.15, .05), (-1.9, -1, .8, .2), (1.9, 1, .4, .3), (1.9, -1, .9, -.1))]
    solid((2.1, 2.6, 1.1), (-.95, 0, -.70)); solid((2.1, 2.6, .8), (1.1, 0, -.86))
# ---------------------------------------------------------------- the Bite, second round: what stands along the curve and what moves
def terrace():                                                                                            # 19.5 degrees of raised boards behind the walk: shops and tables stand on it
    r = rnd(31); n = 15; d = math.radians(WALK_DEG) / n; A, B_ = 47.55, 53.2
    for i in range(n):
        a = (i + .5 - n / 2) * d; m = (A + B_) / 2; o = chunk((B_ - A + r.uniform(-.1, .2), 1, .12), bevel=0, wonk=0); half = d * .5 - .0014
        for v in o.data.vertices: x = v.co.x + m; v.co.y = (1 if v.co.y > 0 else -1) * x * math.tan(half)
        o.location = P(m, a, .30 + r.uniform(-.006, .008)); o.rotation_euler = (0, 0, a); paint(o, "wood", shade(((.23, .175, .13), (.27, .21, .155), (.20, .155, .12))[(i * 7) % 3], r.uniform(.92, 1.08)), shift=0)
    for i in range(6): a = (i - 2.5) * math.radians(WALK_DEG) / 6; paint(chunk((.14, A * math.radians(WALK_DEG) / 6 * 1.01, .34), P(A - .02, a, .17), (0, 0, a), bevel=.1, seed=i), "wood", DARKWOOD)
def table():                                                                                              # a round table with two stools, somebody never paid
    paint(lathe([(0, .86), (.62, .86), (.66, .91), (.62, .96), (0, .96)], 18), "wood", shade(WOOD, 1.3)); paint(lathe([(.30, 0), (.10, .08), (.08, .80), (.22, .86)], 10), "wood", DARKWOOD)
    for a in (.5, 2.7): q = P(1.12, a); o = paint(lathe([(0, .50), (.27, .50), (.29, .56), (.24, .60), (0, .60)], 12), "cloth", CORAL if a < 1 else TEAL); o.location = q; [paint(tube([q + P(.12, a + k * TAU / 3, .50), q + P(.22, a + k * TAU / 3, 0)], [.035, .03], 6), "wood", WOOD) for k in range(3)]
    glass((.22, .20, 1.03), CORAL, MUST); glass((-.20, .26, 1.03), HOT, CREAM); group(lambda: skull(.17), (.05, -.30, 1.09), (0, .1, .6)); paint(chunk((.34, .24, .012), (-.28, -.18, .967), (0, 0, .4), bevel=0), "bone", CREAM)
    paint(tube([(0, 0, .9), (.06, .03, 2.35)], [.045, .035], 7), "wood", WOOD); thatch([(1.25, 1.25, 2.05, .34), (.80, .80, 2.28, .30), (.35, .35, 2.46, .26)], 16); paint(loft([[P(k, j * TAU / 14, z) for j in range(14)] for k, z in ((1.24, 2.00), (.7, 2.27), (.03, 2.52))]), "fur", THATCH2)
def signboard(lines, col, w=2.0, h=.95, z=1.55):
    for y in (-.62, .62): paint(tube([(-.06, y * w / 2, -.25), (-.06, y * w / 2, z + h * .55)], [.075, .06], 8), "wood", WOOD)
    paint(chunk((.10, w, h), (0, 0, z), (.03, 0, 0), bevel=.2, wonk=.03, seed=3), "wood", col); paint(chunk((.02, w * .92, h * .84), (.055, 0, z), (.03, 0, 0), bevel=.1), "wood", CREAM)
    for k, (t, size) in enumerate(lines): paint(text(t, size, .04, (.07, 0, z + h * (.20 - .42 * k)), (PI / 2 + .03, 0, PI / 2)), "flat", (.30, .035, .025))
    paint(blob(.36, (-.05, 0, -.08), (.9, 1.9, .4), 2, .15, 4), "cloth", SAND, sharp=80); solid((.22, w, 1.9), (0, 0, .95))
def tidesign():                                                                                           # stands where a sandbar begins; the lamp flashes when the sea comes
    signboard((("LOW TIDE", .36), ("ONLY", .36)), CORAL); paint(lathe([(.10, 2.06), (.12, 2.10), (.12, 2.18), (.10, 2.20)], 12), "metal", STUFF.iron); lit(ball(.15, (0, 0, 2.30), (1, 1, .9)), (1, .16, .05))
    group(lambda: gull(), (-.02, .72, 2.02), (0, 0, .4), .8)
def gapsign(): signboard((("MIND", .40), ("THE GAP", .40)), MUST, 2.1); [paint(slab([(-.12, 0), (.12, 0), (0, -.22)], .05, (.07, y, 1.98), (0, 0, 0), .0), "bone", CREAM) for y in (-.8, -.5, -.2, .1, .4, .7)]
def flagpole():
    paint(tube([(0, 0, -.3), (0, 0, 5.2)], [.11, .07], 10), "wood", WOOD); paint(ball(.15, (0, 0, 5.28), n=2), "gold", (.42, .30, .12)); paint(tube([(.12, .05, .4), (.10, .05, 5.0)], [.015, .015], 4), "fur", ROPE); [paint(ring(.12, .035, (0, 0, .5 + k * .08), n=12, m=6), "fur", ROPE) for k in range(3)]
    for i in range(9): a = i * TAU / 9; paint(blob(.24, P(.62, a, .02), (1.1, .9, .75), 2, .2, i), "stone", (.24, .22, .20), sharp=60)
    solid((.35, .35, 5), (0, 0, 2.5))
def kingflag():                                                                                           # the flag alone, its pole side at the origin, flies along +Y
    n = 14; X = lambda y, z: .15 * math.sin(y * 3.4) * y / 2 + .02 * math.sin(z * 4)
    cloth_([(X(.10 + 1.9 * i / n, (k / 4 - .5) * 1.25), .10 + 1.9 * i / n, (k / 4 - .5) * 1.25 + .05 * math.sin(i * .5 + k)) for i in range(n + 1) for k in range(5)], n, 4, (.018, 0, 0), (.36, .05, .035))
    top = lambda y: .02 + .34 * abs((y * 4.45) % 2 - 1) if abs(y) < .46 else .3                             # the crown follows the folds
    cloth_([(X(1.02 + y, z), 1.02 + y, z) for y in [-.45 + .9 * i / 16 for i in range(17)] for z in (-.26, top(y))], 16, 1, (.038, 0, 0), (.62, .46, .16))

def chest():
    paint(chunk((1.0, 1.5, .62), (0, 0, .31), bevel=.1, seed=1), "wood", (.23, .125, .07)); [paint(chunk((1.05, .13, .66), (0, y, .31), bevel=.1), "metal", STUFF.iron) for y in (-.58, 0, .58)]; paint(chunk((.86, 1.34, .05), (0, 0, .62), bevel=.1), "flat", DARK)
    r = rnd(8); [paint(lathe([(0, -.02), (.09, -.02), (.09, .02), (0, .02)], 9), "gold", (.55, .36, .10)) for _ in ()]
    for k in range(26): o = paint(lathe([(0, -.018), (.10, -.018), (.10, .018), (0, .018)], 8), "gold", shade((.56, .37, .10), r.uniform(.8, 1.2))); o.location = (r.uniform(-.34, .34), r.uniform(-.56, .56), .66 + r.uniform(0, .09)); o.rotation_euler = (r.uniform(-.5, .5), r.uniform(-.5, .5), 0)
    bone((-.2, .3, .72), (.25, .1, .84), .04); solid((1.0, 1.5, .8), (0, 0, .4))
def chestlid():                                                                                           # hinge at the origin, opens around Y
    n = 9; prof = [(1.02 * (1 - math.cos(PI * k / n)) / 2, .40 * math.sin(PI * k / n)) for k in range(n + 1)]
    paint(loft([[Vector((x, y, z)) for x, z in prof] + [Vector((x, y, -.02)) for x, z in reversed(prof)] for y in (-.76, .76)]), "wood", (.27, .15, .08), sharp=30)
    for y in (-.58, 0, .58): paint(tube([(x, y, z + .012) for x, z in prof], [.05] * len(prof), 6), "metal", STUFF.iron)
    paint(chunk((.10, .26, .30), (1.04, 0, .0), bevel=.2), "gold", (.46, .32, .12)); group(lambda: skull(.12), (1.12, 0, .06), (0, .1, 0))
def fishnet(at, L, W, seed):                                                                              # a net in a heap: ropes both ways over a bumpy shape
    r = rnd(seed); H = lambda u, v: at[2] + .34 * math.exp(-((u - .1) ** 2 + (v + .1) ** 2) * 3) + .12 * math.sin(u * 5 + seed) * math.cos(v * 4) + .06; q = lambda u, v: Vector((at[0] + u * L, at[1] + v * W, max(.03, H(u, v))))
    for i in range(9): v = -1 + i * .25; paint(tube([q(-1 + k * .2, v + .05 * math.sin(k + i)) for k in range(11)], [.020] * 11, 4), "fur", (.24, .30, .24))
    for i in range(9): u = -1 + i * .25; paint(tube([q(u + .05 * math.sin(k * 1.3 + i), -1 + k * .2) for k in range(11)], [.020] * 11, 4), "fur", (.24, .30, .24))
    for k in range(7): paint(blob(.13, q(-1 + k * .33, 1.0) + V3((0, 0, .05)), n=2, wonk=.02, seed=k), "gel", CORAL if k % 2 else CREAM)
def wreck_a():                                                                                            # what fell out of the ship: boxes, a barrel, the net, the anchor
    paint(chunk((.95, .95, .90), (-.9, -.6, .40), (.05, -.10, .35), bevel=.08, seed=4), "wood", (.29, .215, .145)); paint(chunk((.75, .8, .70), (-.75, .55, .33), (-.12, .1, -.3), bevel=.08, seed=5), "wood", (.33, .25, .17))
    for z in (.12, .68): paint(chunk((1.0, 1.0, .09), (-.9, -.6, z), (.05, -.10, .35), bevel=.1), "wood", DARKWOOD)
    o = paint(lathe([(0, 0), (.34, .02), (.43, .35), (.44, .5), (.43, .65), (.34, .98), (0, 1.0)], 16), "wood", (.25, .15, .085)); o.location, o.rotation_euler = (.35, -1.05, .40), (0, PI / 2 + .05, .5)
    fishnet((.55, .35, 0), 1.35, 1.1, 2)
    group(lambda: (paint(tube([(0, 0, 0), (0, 0, 1.7)], [.09, .075], 8), "metal", STUFF.iron), paint(tube([P(.78, 0, .22) + V3((0, 0, .22)), P(.45, 0, .02), (0, 0, -.08), P(.45, PI, .02), P(.78, PI, .22) + V3((0, 0, .22))], [.05, .09, .11, .09, .05], 8), "metal", STUFF.iron), paint(tube([(0, -.45, 1.42), (0, .45, 1.42)], [.06, .06], 7), "wood", WOOD), paint(ring(.17, .04, (0, 0, 1.86), (PI / 2, 0, 0), 14, 6), "metal", STUFF.iron)), (1.5, -.5, .16), (.5, .9, .6))
    solid((1.2, 2.0, .9), (-.8, -.05, .45)); solid((1.0, .9, .8), (.35, -1.05, .4), 28)
def cloth_(V, n, m, off, col):                                                                          # a grid of (n+1) x (m+1) points as a closed thin piece: the exporter turns faces of closed things only
    k = len(V); w = m + 1; F = [(i * w + j, i * w + j + 1, (i + 1) * w + j + 1, (i + 1) * w + j) for i in range(n) for j in range(m)]
    rim = [i * w for i in range(n + 1)] + [n * w + j for j in range(1, w)] + [i * w + m for i in range(n - 1, -1, -1)] + [j for j in range(m - 1, 0, -1)]
    paint(mesh([tuple(v[c] + s * off[c] for c in range(3)) for s in (1, -1) for v in V], F + [tuple(k + q for q in reversed(f)) for f in F] + [(rim[i], rim[(i + 1) % len(rim)], k + rim[(i + 1) % len(rim)], k + rim[i]) for i in range(len(rim))]), "cloth", col, sharp=180)
def wreck_b():                                                                                            # the mast with what is left of the sail
    paint(tube([(-2.6, 0, .18), (.4, .05, .30), (2.9, .18, .22)], [.17, .15, .09], 10), "wood", WOOD); paint(tube([(.9, -1.35, .16), (1.0, 1.4, .34)], [.075, .06], 8), "wood", DARKWOOD)
    r = rnd(6); n, m = 12, 8; V = []
    for i in range(n + 1):
        for k in range(m + 1): u, v = i / n, k / m; tear = 1 - .30 * abs(math.sin(v * 9)) * u; V.append((.95 - 2.5 * u * tear, -1.2 + 2.5 * v, .30 * (1 - u) + .06 + .10 * abs(math.sin(u * 5 + v * 4)) + .02 * r.random()))
    cloth_(V, n, m, (0, 0, .015), (.44, .38, .30))
    paint(tube([(2.4, .15, .3), (1.9, .9, .05), (.9, 1.6, .03), (1.6, 2.0, .03)], [.03] * 4, 6), "fur", ROPE); solid((5.2, .4, .5), (.1, .05, .2), 2)
def sandball():                                                                                          # what the castle throws
    paint(blob(.34, n=3, wonk=.07, seed=3), "cloth", (.46, .33, .215), stains=.7); [shell(.09, P(.33, a, z), (1.2, 0, a + PI / 2), c) for a, z, c in ((.4, .05, PINK), (2.6, -.06, CREAM), (4.4, .08, TEAL))]
def moat():                                                                                               # around the castle, open towards the boardwalk (+X); flat: you walk through it
    a0, a1 = math.radians(52), math.radians(308); n = 44; A = [a0 + (a1 - a0) * i / n for i in range(n + 1)]; w = lambda a: 5.6 + .10 * math.sin(a * 5) + .07 * math.sin(a * 11)
    def band(rows, kind, col): V = [Vector(P(w(a) + o, a, z)) for a in A for o, z in rows]; k = len(rows); paint(mesh(V, [(i * k + j, i * k + j + 1, (i + 1) * k + j + 1, (i + 1) * k + j) for i in range(n) for j in range(k - 1)]), kind, col, sharp=80)
    band(((-.62, -.02), (-.50, .13), (-.36, .15), (-.28, .055)), "cloth", (.40, .28, .185)); band(((-.29, .06), (.29, .06)), "gel", (.055, .20, .20)); band(((.28, .055), (.36, .16), (.52, .14), (.70, -.32)), "cloth", (.40, .28, .185))
    for i in range(7):
        a = a0 + .12 + (a1 - a0 - .24) * i / 6; q = P(w(a) + .46, a, .1); paint(tube([q, q + V3((0, 0, 1.15))], [.030, .024], 6), "wood", WOOD); c = (CORAL, CREAM, TEAL)[i % 3]
        for s in (1, -1): paint(mesh([q + V3((.01 * s, .02, 1.12)), q + V3((.01 * s, .62, .93)), q + V3((.01 * s, .02, .72))], [(0, 1, 2) if s > 0 else (0, 2, 1)]), "cloth", c)
    a = PI; q = P(5.6, a, .16); paint(chunk((1.5, 1.25, .09), q, (0, 0, 0), bevel=.12, seed=2), "wood", PLANK); [paint(chunk((1.56, .05, .04), q + V3((0, y, .055)), bevel=0), "wood", DARKWOOD) for y in (-.3, .02, .33)]
BUILDINGS = {"beach_" + k.strip("_"): f for k, f in dict(sandball=sandball, guardseat=guardseat, tikiroof=tikiroof, deck_a=deck_a, deck_b=deck_b, deck_c=deck_c, ramp=ramp, terrace=terrace, table=table, tidesign=tidesign, gapsign=gapsign, flagpole=flagpole, kingflag=kingflag, chest=chest, chestlid=chestlid, wreck_a=wreck_a, wreck_b=wreck_b, moat=moat, walk_a=walk_a, walk_b=walk_b, ship_bow=ship_bow, ship_stern=ship_stern, tikihut=tikihut, pier_a=pier_a, pier_b=pier_b, rail=rail, tape=tape, cabins_b=cabins_b, pile=pile, surf=surf, tiki=tiki, arcade=arcade, freeze=freeze, cabins=cabins, boombox=boombox, woofer=woofer, dj=dj, floor0=floor0, floor1=floor1, floor2=floor2, floor3=floor3,
    yacht=yacht, jaws=jaws, ribs_a=ribs_a, ribs_b=ribs_b, sharktail=sharktail, flamingo=flamingo, castle=castle, pierarch=pierarch, palm_a=palm_a, palm_b=palm_b, palm_full=palm_full, crown_a=crown_a, crown_b=crown_b, umb_a=umb_a, umb_b=umb_b, umb_c=umb_c, sun_a=sun_a, sun_b=sun_b, lounger=lounger, mermaid=mermaid,
    net=net, ball=ball_, torch=torch, oil=oil, rum=barrelsign, hottub=hottub, duck=duck, tubwater=tubwater, guard=guard, harpoon=harpoon, spear=spear, rocks=rocks, rock_s=rock_s, grass=grass, dune=dune, fence=fence_, campfire=campfire, cooler=cooler, rowboat=rowboat, drift=drift, shells=shells, weed=weed, flops=flops,
    clam=clam, clamlid=clamlid, pearl=pearl, fin=fin, buoys=buoys, bell=bell, lights=lights, post=post, signs=signs, gull=gull, shower=shower, racks=racks, stuck=stuck, donut=donut, tubsign=tubsign).items()}
