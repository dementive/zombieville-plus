"""The bosses of packs/bosses. Facing +X, 1 unit = 100 game units. Each class: build() makes and paints it, pose() moves it.
  sh tools/bl.sh creaturekit art/creature_src/bosses.py bosses_clown --still <folder> idle 0      one big picture
  sh tools/bl.sh creaturekit art/creature_src/bosses.py bosses_clown --preview art/previews/bosses   the real thing"""
from math import sin, cos, pi, radians
from mathutils import Euler
V = Vector
DARK, RUBBER, CREAM = (.13, .12, .13), (.145, .135, .14), (.52, .48, .37)
ease = lambda t: (lambda x: x * x * (3 - 2 * x))(min(1, max(0, t)))
span = lambda t, a, b: min(1, max(0, (t - a) / (b - a)))                       # 0..1 while t goes from a to b
hump = lambda t, a, b: sin(span(t, a, b) * pi)                                 # up and down again between a and b
def key(t, *k):
    """Eased keyframes: key(t, (0, 1.0), (.4, 2.0), ...); values may be tuples."""
    if t <= k[0][0]: return V(k[0][1]) if isinstance(k[0][1], tuple) else k[0][1]
    for (a, x), (b, y) in zip(k, k[1:]):
        if t <= b:
            f = ease((t - a) / (b - a)); return V(x).lerp(V(y), f) if isinstance(x, tuple) else x + (y - x) * f
    return V(k[-1][1]) if isinstance(k[-1][1], tuple) else k[-1][1]
def boing(t, a, b, n=2.5):
    """A spring that starts at 1 and swings out: 1, -.5, .25 ..."""
    k = span(t, a, b); return cos(k * n * 2 * pi) * (1 - k) ** 2 if t > a else 1
def on(par, *obs):
    for o in obs:
        for q in (o if isinstance(o, (list, tuple)) else [o]): q.parent = par
    return obs[0] if len(obs) == 1 else obs
def put(p, loc=(0, 0, 0), rot=(0, 0, 0), s=1):
    p.rotation_mode = "XYZ"; p.location = loc; p.rotation_euler = rot; p.scale = s if isinstance(s, tuple) else (s, s, s)
def place(o, at, x, up=(0, 0, 1), s=1):
    """Object at a point, its +X along x."""
    x = V(x).normalized(); z = V(up); z = z - x * z.dot(x); z = z.normalized() if z.length > 1e-3 else x.orthogonal().normalized(); y = z.cross(x)
    o.rotation_mode = "QUATERNION"; o.location = at; o.rotation_quaternion = Matrix((x, y, z)).transposed().to_quaternion(); o.scale = (s, s, s)
def bend(a, c, l1, l2, pole):
    """The elbow between a and c for two bones; the joint points towards `pole`."""
    a, c, d = V(a), V(c), V(c) - V(a); L = max(d.length, 1e-4); u = d / L; m = min(1, max(-1, (l1 * l1 + L * L - l2 * l2) / (2 * l1 * L)))
    q = V(pole) - a; q = q - u * q.dot(u); q = q.normalized() if q.length > 1e-4 else u.orthogonal().normalized()
    return a + u * (l1 * m) + q * (l1 * max(0, 1 - m * m) ** .5)
def loft(secs, n=20, p=2.6):
    """A body along X from soft-cornered cross sections (x, half width, bottom, top): cars, hulls, bellies."""
    P, F = [], []
    for x, w, lo, hi in secs:
        for k in range(n):
            a = k * 2 * pi / n; c, s = cos(a), sin(a); f = lambda v: (1 if v >= 0 else -1) * abs(v) ** (2 / p)
            P.append((x, w * f(c), (lo + hi) / 2 + (hi - lo) / 2 * f(s)))
    for i in range(len(secs) - 1):
        for k in range(n): F.append((i * n + k, i * n + (k + 1) % n, (i + 1) * n + (k + 1) % n, (i + 1) * n + k))
    F += [tuple(reversed(range(n))), tuple(range(len(P) - n, len(P)))]
    return mesh(P, F)
def gores(profile, n, cols, mat="cloth", sub=2, bulge=.05, **opt):
    """A lathe made of coloured slices (circus tents, clown suits, beach balls)."""
    out = []
    for i in range(n):
        P, F = [], []
        for r, z in profile:
            for j in range(sub + 1): a = (i + j / sub) * 2 * pi / n; q = r * (1 + bulge * sin(j / sub * pi)); P.append((q * cos(a), q * sin(a), z))
        for k in range(len(profile) - 1):
            for j in range(sub): a = k * (sub + 1) + j; F.append((a, a + 1, a + sub + 2, a + sub + 1))
        me = bpy.data.meshes.new("g"); me.from_pydata(P, [], F); o = bpy.data.objects.new("gore", me); bpy.context.scene.collection.objects.link(o)
        if profile[-1][1] < profile[0][1]: me.flip_normals()
        out.append(paint(o, mat, cols[i % len(cols)], **opt))
    return out
def ruffle(r0, r1, z=0, waves=12, amp=.06, thick=.05, drop=0):
    """A wavy collar lying flat."""
    n = waves * 4; P, F = [], []
    for i in range(n):
        a = i * 2 * pi / n; w = amp * sin(a * waves)
        for r, h in ((r0, z + thick / 2), (r1, z + thick / 2 + w - drop), (r1 * 1.015, z + w - drop), (r1, z - thick / 2 + w - drop), (r0, z - thick / 2)): P.append((r * cos(a), r * sin(a), h))
    for i in range(n):
        for k in range(5): a, b = i * 5 + k, ((i + 1) % n) * 5 + k; F.append((a, i * 5 + (k + 1) % 5, ((i + 1) % n) * 5 + (k + 1) % 5, b))
    return mesh(P, F)
def loop(points, r, n=8):
    """A closed tube through points: rims, frames, wheels of any shape."""
    k = len(points); P, F = [], []
    for i in range(k):
        d = (V(points[(i + 1) % k]) - V(points[i - 1])).normalized(); s = d.cross(V((0, 0, 1))); s = s.normalized() if s.length > .1 else d.orthogonal().normalized(); u = s.cross(d)
        P += [V(points[i]) + (s * cos(j * 2 * pi / n) + u * sin(j * 2 * pi / n)) * r for j in range(n)]
    for i in range(k):
        for j in range(n): F.append((i * n + j, i * n + (j + 1) % n, ((i + 1) % k) * n + (j + 1) % n, ((i + 1) % k) * n + j))
    return mesh(P, F)
def surface(body, at, towards):
    """Where a ray from `at` to `towards` meets the body: point and normal."""
    s = fitkit.solids([body] if not isinstance(body, (list, tuple)) else body); d = (V(towards) - V(at)).normalized(); best = None
    for q in s:
        h = q.tree.ray_cast(V(at), d)
        if h[0] and (best is None or h[3] < best[2]): best = (h[0], h[1], h[3])
    return best[0], best[1]
def stuck(o, p, n, sink=0):
    """Turn a thing modelled along +Z so that it sits on a surface point."""
    o.rotation_mode = "QUATERNION"; o.location = V(p) - V(n) * sink; o.rotation_quaternion = V((0, 0, 1)).rotation_difference(V(n)); return o
def fuse(o):
    """Bake location, rotation and scale into the mesh, so pose() can move it from zero."""
    bpy.context.view_layer.update(); M = o.matrix_basis.copy(); o.data.transform(M); o.matrix_basis = Matrix(); return o
def block(size, at=(0, 0, 0), rot=(0, 0, 0), bevel=.2, wonk=.05, seed=0):
    """chunk() with a third of the triangles."""
    P = []; r = __import__("random").Random(seed); b = min(size) * bevel
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
    for v in bm.verts: v.co = V((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2])) * (1 + r.uniform(-wonk, wonk))
    bmesh.ops.bevel(bm, geom=bm.edges[:], offset=b, segments=1, profile=.6, affect="EDGES")
    me = bpy.data.meshes.new("block"); bm.to_mesh(me); bm.free(); o = bpy.data.objects.new("block", me); bpy.context.scene.collection.objects.link(o); o.location = at; o.rotation_euler = rot; return o
def dot(r, h=.05, n=10):
    """A flat round spot, along +Z: buttons, polka dots, rivets."""
    return lathe([(r, 0), (r * .8, h), (0, h * 1.15)], n)
def lettering(s, size, depth, at, rot=(pi / 2, 0, pi / 2)):
    """text() without the hundreds of triangles in its curves."""
    o = text(s, size, depth, at, rot); bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=size * .02)
    bmesh.ops.dissolve_limit(bm, angle_limit=radians(38), verts=bm.verts, edges=bm.edges); bmesh.ops.triangulate(bm, faces=bm.faces); bm.to_mesh(o.data); bm.free(); return o
def teeth(n, wide, at, size=(.05, .075, .10), down=True, arc=.12, col=STUFF.tooth):
    out = []
    for i in range(n):
        u = (i - (n - 1) / 2) / max(1, (n - 1) / 2); o = block((size[0], size[1] * (1 + .25 * sin(i * 7.3)), size[2] * (1 + .35 * sin(i * 4.1 + 1))), bevel=.28, wonk=.10, seed=i)
        o.location = V(at) + V((-arc * u * u, wide * u, 0)); o.rotation_euler = (.15 * sin(i * 5), 0, -.35 * u); out.append(paint(fuse(o), "bone", col))
    return out
def hand(r, col, mat="skin", side=1, claw=None):
    """A fat cartoon hand along +X, palm down, thumb on the inside. One object list for one part."""
    out = [paint(fuse(blob(r, (r * .55, 0, 0), (1.05, 1.0, .62), 2, .05, 3)), mat, col)]
    for i in range(3):
        y = (i - 1) * r * .62; L = r * (1.05 if i == 1 else .9)
        out.append(paint(tube([(r * 1.1, y * .8, 0), (r * 1.1 + L * .6, y * 1.15, .02), (r * 1.1 + L, y * 1.2, -r * .28)], [r * .30, r * .31, r * .22], 8), mat, col))
        if claw: out.append(paint(spike((r * 1.05 + L, y * 1.2, -r * .28), (1, 0, -.7), r * .55, r * .17, (0, 0, -.4), 6, 4), "bone", claw))
    out.append(paint(tube([(r * .35, side * r * .7, 0), (r * .75, side * r * 1.25, 0), (r * 1.15, side * r * 1.35, -.02)], [r * .30, r * .30, r * .22], 8), mat, col))
    return out

def stride(ph, step, lift):
    """Where a foot is during a walk: on the ground from +step/2 back to -step/2, then through the air. STRIDE = 200 * step."""
    ph %= 1
    return V((step * (.5 - 2 * ph), 0, 0)) if ph < .5 else V((-step / 2 + step * ease((ph - .5) * 2), 0, lift * sin((ph - .5) * 2 * pi)))
class Big:
    """Arms and legs for the big ones. arm(): shoulder in the chest's space, hands in the world; leg(): hip in the hips' space, feet in the world."""
    def start(self): self.A, self.L = {}, {}
    def arm(self, s, body, at, lens, up, fo, hand): self.A[s] = (body, V(at), lens, up, fo, hand)
    def leg(self, s, body, at, lens, th, sh, foot): self.L[s] = (body, V(at), lens, th, sh, foot)
    def limbs(self, hands=None, feet=None, elbow=None, knee=None, dirs=None, foot_rot=None, thick=1):
        bpy.context.view_layer.update()
        for s, (body, at, (a1, a2), up, fo, h) in self.A.items():
            M = body.matrix_world; a, c = M @ at, V(hands[s]); far = (c - a).length
            if far > (a1 + a2) * 1.12: c = a + (c - a) * ((a1 + a2) * 1.12 / far)
            e = bend(a, c, a1, a2, a + V((elbow or {}).get(s, (-.7, .8 * (1 if at.y > 0 else -1), -.3)))); pose_limb([up, fo], [a, e, c])
            if thick != 1: up.scale = (up.scale[0], thick, thick); fo.scale = (fo.scale[0], thick, thick)
            place(h, c, (dirs or {}).get(s) or (c - e), (0, 0, 1))
        for s, (body, at, (l1, l2), th, sh, h) in self.L.items():
            M = body.matrix_world; a, c = M @ at, V(feet[s]); ank = c + V((0, 0, .14)); k = bend(a, ank, l1, l2, a + V((knee or {}).get(s, (1.2, .25 * (1 if at.y > 0 else -1), -.2)))); pose_limb([th, sh], [a, k, ank])
            if thick != 1: th.scale = (th.scale[0], thick, thick); sh.scale = (sh.scale[0], thick, thick)
            put(h, c, (foot_rot or {}).get(s, (0, 0, 0)))
    def free(self, lay, hands, mid, bodies, held=None, both=False, side=.7, most=.7, arms=(1, -1)):
        """lay(hands) lays the arms and what they hold. Hands go round the bodies, never through them: out from `mid` and to their own side."""
        hands = {s: V(h) for s, h in hands.items()}; went = {s: 0 for s in hands}
        for _ in range(6):
            lay(hands); bpy.context.view_layer.update(); push = {}
            for s in arms:
                fo, h = self.A[s][4], self.A[s][5]; at = h.matrix_world.translation.copy(); r = V((at.x - mid.x, at.y - mid.y, 0)); out = (r.normalized() + V((0, side * s, 0)) * (0 if both else 1)).normalized()
                far = lambda o, p: ((p - np.array(fo.matrix_world.translation)) @ np.array(fo.matrix_world.to_3x3().col[0].normalized()) > .40 * fo["len"]) if o == fo else None
                push[s] = (at, out, clear([fo] + [o for o in h.children_recursive if o.type == "MESH"] + ((held or {}).get(s) or []), bodies, out, far))
            if both: q = max(push.values(), key=lambda q: q[2]); push = {s: (hands[s], q[1], q[2]) for s in push}
            if max(q[2] for q in push.values()) < .003: return hands
            for s, (at, out, d) in push.items():
                d = min(d, most - went[s])
                if d > 0: went[s] += d; hands[s] = at + out * d
        lay(hands); return hands


class Clown:
    """Chuckles McCrash: a huge clown folded into a tiny car."""
    ANIMS = {"idle": (1.6, True), "walk": (.8, True), "spawn": (2.7, False), "throw": (.9, False), "rev": (.4, True), "charge": (.4, True), "stun": (1.4, True),
             "honk": (1.5, False), "pop": (2.3, False), "roar": (1.7, False), "jump": (1.6, False), "death": (4.0, False)}
    STRIDE, TEXTURE = 226, 1024
    def build(self):
        teal, spot, purple, skin, hair = (.10, .29, .28), (.50, .44, .28), (.25, .12, .29), (.50, .50, .42), (.50, .21, .08)
        self.car, self.torso, self.head, self.jaw = (pivot(n) for n in ("car", "torso", "head", "jaw")); self.torso.parent = self.car; self.head.parent = self.torso; self.jaw.parent = self.head; self.belly = pivot("belly", self.torso)   # only the belly is squeezed
        shell = paint(loft([(-1.10, .40, .46, .78), (-1.02, .56, .38, .92), (-.72, .65, .33, 1.02), (-.2, .69, .32, 1.03), (.3, .68, .32, 1.01), (.72, .61, .34, .95), (1.0, .50, .39, .84), (1.10, .36, .46, .72)], 22), "metal", teal, stains=.35); shell.name = "a car"
        on(self.car, shell)
        for x in (.72, -.70):
            for s in (1, -1): on(self.car, paint(fuse(blob(.44, (x, s * .52, .50), (1.02, .42, .80), 2, .03, 2)), "metal", (.085, .24, .24), stains=.4))
        for x, y, z in ((-.62, 2, .75), (-.05, 2, .66), (.28, 2, .86), (-.3, 2, .90), (-.62, -2, .82), (-.05, -2, .72), (.28, -2, .60), (-.32, -2, .52), (-3, .22, .74), (-3, -.25, .62), (.05, 2, .42)):
            p, n = surface(shell, (x, y, z), (x if abs(y) == 2 else 0, 0 if abs(y) == 2 else y, z)); on(self.car, paint(stuck(dot(.095, .022), p, n, .004), "metal", spot))
        rim = [(-.12 + .60 * cos(i * 2 * pi / 20), .50 * sin(i * 2 * pi / 20), 1.035 - .02 * cos(i * 2 * pi / 20)) for i in range(20)]
        on(self.car, paint(loop(rim, .065, 6), "leather", (.27, .10, .07))); hole = lathe([(.56, 0), (.3, .012), (0, .018)], 20); hole.data.transform(Matrix.Diagonal((1, .83, 1, 1))); hole.location = (-.12, 0, 1.055); on(self.car, paint(hole, "flat", (.035, .03, .035)))
        on(self.car, paint(tube([(1.02, -.62, .42), (1.16, -.40, .42), (1.19, 0, .42), (1.16, .40, .42), (1.02, .62, .42)], [.06] * 5, 6), "silver", STUFF.silver))
        on(self.car, paint(tube([(-1.02, -.60, .44), (-1.15, -.3, .44), (-1.15, .3, .44), (-1.02, .60, .44)], [.06] * 4, 6), "silver", STUFF.silver))
        for s in (1, -1):                                                      # headlights are eyes, with sleepy lids
            on(self.car, eyeball(.155, (.99, s * .31, .73), (1, s * .1, .1)))
            on(self.car, paint(fuse(blob(.178, (.965, s * .31, .775), (1, 1.02, .72), 2, .02)), "metal", (.085, .24, .24)))
        on(self.car, paint(block((.05, .52, .20), (1.21, 0, .57), bevel=.2, wonk=.02), "metal", CREAM)); on(self.car, paint(lettering("HONK", .18, .035, (1.243, 0, .57)), "flat", (.40, .07, .05)))
        horn = [paint(lathe([(.035, 0), (.045, .22), (.07, .32), (.15, .42), (.165, .43), (.12, .41), (0, .30)], 12), "gold", STUFF.gold), paint(blob(.115, (0, 0, -.07), n=2, wonk=.02), "leather", (.42, .07, .05))]
        for o in horn: o.rotation_euler = (0, pi / 2, 0); o.location = (.28, .76, .98); on(self.car, o)
        for y in (.2, .36): on(self.car, paint(tube([(-1.0, y, .42), (-1.32, y, .44), (-1.40, y, .50)], [.05, .055, .06], 6), "metal", STUFF.iron))
        self.wheels = []
        for x in (.72, -.70):
            for s in (1, -1):
                w = pivot(f"wheel {'F' if x > 0 else 'B'}{'L' if s > 0 else 'R'}", self.car); self.wheels.append((w, x, s))
                tyre = paint(lathe([(.17, -.11), (.30, -.13), (.355, -.08), (.36, 0), (.355, .08), (.30, .13), (.17, .11)], 18), "leather", RUBBER); hub = paint(lathe([(0, .10), (.08, .15), (.11, .115), (.19, .095), (.20, .06), (.20, -.06), (0, -.06)], 14), "metal", CREAM)
                spokes = [paint(block((.13, .055, .03), (.12 * cos(a), .12 * sin(a), .115), (0, 0, a), .3, .02), "metal", (.42, .09, .06)) for a in (0, pi / 2, pi, pi * 1.5)]
                for o in [tyre, hub] + spokes: fuse(o); o.data.transform(Matrix.Rotation(-s * pi / 2, 4, "X")); on(w, o)
        # the driver
        suit = gores([(.40, .80), (.56, .95), (.62, 1.18), (.60, 1.42), (.50, 1.68), (.34, 1.88), (.16, 1.96)], 12, (purple, CREAM), stains=.45)
        for o in suit: o.data.transform(Matrix.Translation((0, 0, -.95)))
        self.suit = suit; suit[0].name = "b suit"; on(self.belly, suit)
        for z, x in ((1.62, .50), (1.36, .615)): on(self.belly, paint(blob(.095, (x, 0, z - .95), n=2), "fur", hair))
        on(self.belly, paint(ruffle(.14, .56, .97, 11, .075, .07), "cloth", CREAM, stains=.35), paint(ruffle(.12, .42, 1.05, 9, .06, .06), "cloth", (.30, .16, .33)))
        skull = paint(blob(.49, (.03, 0, .42), (.96, 1.04, .98), 3, .05, 4), "skin", skin, moles=6, detail=1.5); skull.name = "c head"; self.skull = skull; on(self.head, skull)
        on(self.head, paint(fuse(blob(.16, (.545, 0, .40), n=3, wonk=.02)), "chitin", (.48, .09, .07), detail=1.4))
        self.eyes = []
        for s in (1, -1):
            e = V((.41, s * .20, .57)); on(self.head, paint(fuse(blob(.17, e - V((.055, 0, -.02)), (.55, .80, 1.55), 2, .02)), "skin", (.11, .20, .32), detail=1.5))
            self.eyes.append(on(self.head, eyeball(.135 if s > 0 else .12, e + V((.035, 0, .0)), (1, s * .12, 0))))
            on(self.head, paint(tube([(.44, s * .06, .72), (.45, s * .20, .80), (.35, s * .34, .80)], [.030, .042, .022], 7), "hair", (.26, .09, .03)))
            for k, (y, z, r, x) in enumerate(((.55, .50, .20, -.02), (.62, .68, .17, -.04), (.50, .84, .17, -.06), (.66, .55, .13, -.20), (.50, .62, .17, -.24))): on(self.head, paint(blob(r, (x, s * y, z), n=2, wonk=.30, seed=k + 3), "hair", hair))
        smile = [(.40, .33, .30), (.475, .20, .175), (.50, 0, .13), (.475, -.20, .175), (.40, -.33, .30)]
        on(self.head, paint(tube(smile, [.045, .060, .062, .060, .045], 8), "chitin", (.40, .05, .05))); on(self.head, paint(fuse(blob(.24, (.33, 0, .12), (.70, 1.0, .45), 2, .02)), "skin", (.12, .035, .035)))
        on(self.head, *teeth(5, .19, (.485, 0, .115), (.05, .075, .085)))
        jaw = paint(fuse(blob(.30, (.20, 0, -.03), (.98, 1.02, .52), 3, .05, 6)), "skin", skin, moles=2); jaw.name = "d jaw"; on(self.jaw, jaw)
        on(self.jaw, paint(tube([(.38, .24, .06), (.475, .12, .035), (.49, 0, .03), (.475, -.12, .035), (.38, -.24, .06)], [.035, .05, .05, .05, .035], 8), "chitin", (.40, .05, .05))); on(self.jaw, *teeth(4, .13, (.45, 0, .085), (.045, .065, .07), arc=.08))
        self.hat = wear("tiny hat", hat(.27, color=(.24, .27, .11), band=(.40, .09, .06))); on(self.head, self.hat); self.hat_on = None
        self.arms = []
        for s, n in ((1, "L"), (-1, "R")):
            up, fo = limb([.50, .46], [(.185, .20, .165), (.165, .17, .12)]); up.name, fo.name = f"arm {n}", f"forearm {n}"; paint(up, "cloth", purple, stains=.35); paint(fo, "cloth", CREAM, stains=.45)
            g = pivot(f"hand {n}"); H = hand(.185, (.50, .49, .44), "cloth", -s); H[0].name = f"glove {n}"; on(g, H, paint(fuse(blob(.155, (-.02, 0, 0), (.55, 1.15, 1.15), 2, .05)), "cloth", (.42, .12, .09))); self.arms.append((s, up, fo, g))
        self.wheel = pivot("steer", self.car); st = paint(ring(.25, .038, n=14, m=5), "leather", DARK); st.name = "steering"; on(self.wheel, st, paint(tube([(0, 0, 0), (0, 0, -.30)], [.03, .04], 7), "metal", STUFF.iron), paint(block((.46, .06, .035), bevel=.3), "metal", STUFF.steel), paint(blob(.07, n=2), "leather", (.42, .07, .05)))
        self.shoes = []
        for s in (1, -1):
            q = pivot(f"shoe {s}", self.car); self.shoes.append((s, q))
            on(q, paint(fuse(blob(.25, (0, 0, .20), (.58, .82, 1.30), 2, .06, 5)), "leather", (.42, .13, .06), stains=.3), paint(fuse(blob(.25, (.075, 0, .20), (.42, .86, 1.36), 3, .03, 5)), "leather", (.30, .22, .12)), paint(tube([(-.02, 0, -.02), (-.18, 0, -.10), (-.34, 0, -.22)], [.105, .10, .10], 8), "cloth", (.46, .10, .08), stripes=(CREAM, 3)))
    def pose(self, anim, t):
        w = 2 * pi * t; spin = 0; car = dict(x=0, z=0, yaw=0, pitch=0, roll=0); lift = 0; tp = tr = ty = 0; sq = 1; hp = hy = hr = 0; jaw = .10; shrink = 1; st = [0, 0, 0]; kick = 0; hat_off = 0
        hands = {1: V((.61, .27, 1.42)), -1: V((.61, -.27, 1.42))}; flat = [0, 0, 0, 0]
        if anim == "idle": car["z"] = .008 * sin(w * 4); sq = 1 + .012 * sin(w); hp = .05 * sin(w + .6); hr = .06 * sin(w); jaw = .10 + .05 * sin(w); kick = .06 * sin(w)
        if anim == "walk": spin = w; car["z"] = .03 * abs(sin(w)); car["pitch"] = .03 * sin(w * 2); car["roll"] = .03 * sin(w); hr = .10 * sin(w + .7); hp = .07 * sin(2 * w + 1); sq = 1 + .03 * sin(2 * w); kick = .10 * sin(w)
        if anim in ("rev", "charge"):
            spin = 2 * w; car["z"] = .02 * sin(w * 3) + .02; car["pitch"] = (-.10 if anim == "rev" else .05) + .02 * sin(2 * w); car["roll"] = .03 * sin(w * 2 + 1); tp = .10 if anim == "rev" else .42; hp = -.05 if anim == "rev" else -.35; hr = .05 * sin(2 * w); jaw = .55 + .1 * sin(w); kick = .08 * sin(2 * w)
        if anim == "stun": car["roll"] = .02 * sin(w); tr = .16 * sin(w); tp = -.05 + .10 * cos(w); hr = .35 * sin(w - .6); hp = .12 * cos(w - .6); jaw = .40; hands = {s: V((.35 + .05 * sin(w + s), s * .82, 1.24 + .05 * sin(w * 2 + s))) for s in (1, -1)}
        if anim == "throw":                                                     # one big overarm throw with the right hand
            k = key(t, (0, 0), (.38, -1), (.55, 1), (.68, .8), (1, 0)); tp = .30 * k; ty = .40 * k if k < 0 else .30 * k; hp = -.12 * k; jaw = .1 + .5 * hump(t, .3, .8)
            hands[-1] = key(t, (0, (.61, -.27, 1.42)), (.36, (-.45, -1.0, 2.35)), (.46, (.1, -.98, 2.72)), (.55, (1.05, -.50, 1.90)), (.72, (.92, -.36, 1.74)), (1, (.61, -.27, 1.42))); car["pitch"] = -.05 * k
        if anim == "honk":                                                      # deep breath, then everything out through the horn
            k = key(t, (0, 0), (.42, -1), (.50, 1), (.80, .9), (1, 0)); tp = .32 * k; sq = 1 + (.16 if k < 0 else .10) * -k; hp = .30 * k if k < 0 else -.10 * k; jaw = .1 + (.2 * -k if k < 0 else .75 * k); hr = .06 * sin(t * 90) * max(0, k)
            hands[1] = key(t, (0, (.61, .27, 1.42)), (.30, (.30, .98, 1.18)), (.80, (.27, .84, 1.02)), (1, (.61, .27, 1.42))); car["z"] = .03 * abs(sin(t * 60)) * max(0, k); car["pitch"] = -.07 * max(0, k)
        if anim == "pop":                                                       # ducks into the car, the car shakes, everybody out, jack in the box
            d = key(t, (0, 0), (.06, -.10), (.20, 1), (.74, 1), (.80, -.28), (.88, .08), (.94, -.03), (1, 0)); lift = -1.15 * max(0, d) - .3 * min(0, d); shrink = 1 - .42 * max(0, d); sq = 1 - .5 * min(0, d)
            r = span(t, .22, .30) * (1 - span(t, .70, .76)); car["roll"] = .13 * sin(t * 62) * r; car["z"] = .07 * abs(sin(t * 48)) * r; hp = -.2 * min(0, d); jaw = .1 + .5 * hump(t, .76, 1)
            up = {s: V((.10, s * .30, 1.15)) for s in (1, -1)}; sky = {s: V((.15, s * 1.05, 2.65)) for s in (1, -1)}
            hands = {s: key(t, (0, tuple(hands[s])), (.15, tuple(up[s])), (.74, tuple(up[s])), (.81, tuple(sky[s])), (.90, tuple(sky[s])), (1, tuple(hands[s]))) for s in (1, -1)}
        if anim == "roar":                                                      # shakes both fists, the car jumps up and down
            k = ease(t / .18) * (1 - ease((t - .82) / .18)); car["z"] = .22 * abs(sin(t * 5 * pi)) * k; car["pitch"] = -.10 * k + .06 * sin(t * 30) * k; hp = -.22 * k; jaw = .1 + .75 * k; hr = .16 * sin(t * 26) * k; sq = 1 + .08 * sin(t * 31) * k; kick = .35 * sin(t * 40) * k
            hands = {s: V(hands[s]).lerp(V((.35 + .12 * sin(t * 34 + s), s * .85, 2.35 + .22 * sin(t * 34 + s * 1.5))), k) for s in (1, -1)}
        if anim == "jump":
            k = hump(t, .22, .80); car["pitch"] = key(t, (0, 0), (.2, .12), (.35, -.45), (.75, .30), (.88, .06), (1, 0)); car["z"] = -.06 * hump(t, 0, .22) - .08 * hump(t, .78, 1); spin = 14 * t; sq = 1 + .15 * k - .2 * hump(t, .8, 1); lift = .25 * k; jaw = .1 + .7 * k; hp = -.2 * k; kick = .5 * k
            hands = {s: V(hands[s]).lerp(V((.1, s * .95, 2.6)), ease(k * 1.3)) for s in (1, -1)}
        if anim == "spawn":                                                     # full speed out of the dark, brakes, empty car; then boing
            car["x"] = key(t, (0, -10), (.03, -9)) if t < .03 else -9 * (1 - span(t, .03, .36)) ** 1.35 + .5 * hump(t, .30, .48); spin = car["x"] / .36
            car["pitch"] = key(t, (0, -.42), (.22, -.36), (.33, .20), (.44, -.05), (.50, 0)); car["yaw"] = .5 * hump(t, .24, .46); car["z"] = .10 * hump(t, .30, .42) - .06 * hump(t, .55, .66)
            d = key(t, (0, 1), (.62, 1), (.69, -.34), (.76, .12), (.83, -.06), (.90, 0)); lift = -1.15 * max(0, d) - .35 * min(0, d); shrink = 1 - .42 * max(0, d); sq = 1 - .6 * min(0, d) - .3 * max(0, d) * (t > .62); jaw = .1 + .65 * hump(t, .64, .98); hr = .22 * sin(t * 40) * hump(t, .72, 1); hp = -.15 * hump(t, .7, 1)
            sky = {s: (.15, s * 1.05, 2.65) for s in (1, -1)}; low = {s: (.10, s * .30, 1.15) for s in (1, -1)}
            hands = {s: key(t, (0, low[s]), (.62, low[s]), (.70, sky[s]), (.84, sky[s]), (1, tuple(hands[s]))) for s in (1, -1)}
        if anim == "death":                                                     # the car falls apart, wheel by wheel; he keeps the steering wheel; he falls over
            flat = [ease(span(t, .06 + .075 * i, .24 + .075 * i)) for i in range(4)]; n = [max(flat[0], 0), flat[1], flat[2], flat[3]]
            F, Bk, L, R = (n[0] + n[1]) / 2, (n[2] + n[3]) / 2, (n[0] + n[2]) / 2, (n[1] + n[3]) / 2
            car["z"] = -.30 * sum(n) / 4 + .06 * abs(sin(t * 40)) * (1 - span(t, .3, .40)); car["pitch"] = .22 * (F - Bk); car["roll"] = .24 * (R - L)
            st = key(t, (0, (0, 0, 0)), (.34, (0, 0, 0)), (.42, (.02, 0, .55)), (.62, (0, 0, .60)), (.70, (0, 0, .60)), (1, (0, 0, .60)))
            hp = key(t, (0, 0), (.08, -.3), (.36, -.1), (.44, .28), (.54, .28), (.58, -.08), (.66, -.10), (.80, -.1)); hy = key(t, (0, 0), (.10, .4), (.18, -.4), (.26, .4), (.34, 0), (.60, 0)); jaw = key(t, (0, .1), (.06, .7), (.34, .5), (.42, .05), (.56, .1), (.62, .75), (1, .5))
            tip = ease(span(t, .66, .80)); tp = -1.42 * tip - .12 * hump(t, .80, .90); lift = -.10 * tip; kick = .9 * tip + .25 * sin(t * 45) * span(t, .8, .84) * (1 - span(t, .92, .98)); hat_off = span(t, .67, .92)
            for s in (1, -1): hands[s] = key(t, (0, tuple(hands[s])), (.07, (.4, s * .9, 2.3)), (.30, (.4, s * .8, 2.2)), (.40, (.60, s * .27, 1.95)), (.66, (.58, s * .27, 1.98)), (.72, (.0, s * .95, 2.2)), (.80, (-1.35, s * 1.0, .95)), (1, (-1.42, s * 1.02, .82)))
            if t > .66: q = span(t, .66, .96); st = V((0, 0, .60)).lerp(V((.66, .75, -.97)), q) + V((0, 0, 2.6 * q * (1 - q)))
        put(self.car, (car["x"], 0, car["z"]), (car["roll"], car["pitch"], car["yaw"]))
        for i, (p, x, s) in enumerate(self.wheels):
            f = flat[i]
            if f: q = V((x + (.9 if x > 0 else -.8) * f, s * (.64 + .85 * f), .36 - .22 * f + .9 * f * (1 - f) * 2)); put(p, q - V((0, 0, car["z"])), (s * -pi / 2 * ease(span(f, .4, 1)), 5 * f, .6 * f * s))
            else: put(p, (x, s * .64, .36 - car["z"] * (.8 if car["z"] < .1 and anim not in ("spawn", "jump", "roar") else 0)), (0, spin, 0))
        put(self.torso, (-.12, 0, .95 + lift), (tr, tp, ty), shrink); put(self.belly, s=(sq ** -.5, sq ** -.5, sq))
        put(self.head, (0, 0, sq), (hr, hp, hy)); put(self.jaw, (.02, 0, .10), (0, .75 * jaw, 0))
        if hat_off:
            for o in self.hat: o.matrix_basis = self.hat_on
            bpy.context.view_layer.update()
            if t <= .67: self.start = None
            put(self.torso, (-.12, 0, .95), (0, 0, 0)); put(self.head, (0, 0, 1.0), (0, hp, 0)); bpy.context.view_layer.update(); start = self.head.matrix_world @ self.hat_on
            put(self.torso, (-.12, 0, .95 + lift), (tr, tp, ty)); put(self.head, (0, 0, 1.0), (hr, hp, hy)); fly(self.hat, start, (.2, -2.0, 0), hat_off, 1.5)
        else:
            if self.hat_on is None: bpy.context.view_layer.update(); settle(self.hat, [self.skull], self.head.matrix_world @ V((-.02, .12, .9)), (-.20, -.06)); self.hat_on = self.hat[0].matrix_basis.copy()
            for o in self.hat: o.matrix_basis = self.hat_on; o["loose"] = 0.0
        for o in self.hat: o["hidden"] = int(lift < -.35)
        lean = .45 * max(0, tp) * (anim != "death")
        for s in hands: hands[s] = V(hands[s]) + V((lean, 0, 0)) * max(0, 1 - (V(hands[s]) - V((.61, .27 * s, 1.42))).length / .3)
        put(self.wheel, V((.79 + lean, 0, 1.34)) + V(st), (0, -.75 if anim != "death" else key(t, (0, -.75), (.34, -.75), (.42, -1.3), (.66, -1.3), (.96, 0)), .12 * sin(w) if anim == "idle" else .3 * sin(w) if anim == "walk" else 0))
        for s, q in self.shoes: put(q, (.96, s * .49, 1.04), (s * -.22 - kick * .3 * s, .10 - .5 * kick * (1 if s > 0 else .8), s * .15))
        bpy.context.view_layer.update(); C, T = self.car.matrix_world, self.torso.matrix_world
        for s, up, fo, g in self.arms:
            a, c = T @ V((-.02, s * .40, .72 * sq)), C @ hands[s]; e = bend(a, c, .50, .46, C @ V((-.15, s * 2.2, .85))); pose_limb([up, fo], [a, e, c]); up.scale = (up.scale[0], shrink, shrink); fo.scale = (fo.scale[0], shrink, shrink)
            place(g, c, (c - e) + V((0, 0, -.05)), (0, 0, 1), shrink)


class Snowman(Big):
    """Mr. Avalanche: a snow slide with a face. He ate the ski class; some of them are still kicking."""
    ANIMS = {"idle": (2.0, True), "walk": (1.0, True), "spawn": (2.4, False), "spit": (1.5, False), "slam": (1.5, False), "roll": (.6, True), "breath": (2.2, False), "stun": (1.4, True), "roar": (1.7, False), "jump": (1.6, False), "death": (4.0, False)}
    STRIDE, TEXTURE = 180, 1024
    def build(self):
        self.start(); ice, snow, deep, claw = (.33, .41, .49), (.62, .66, .68), (.12, .17, .24), (.36, .54, .63)
        self.root = pivot("root"); self.hips = pivot("hips", self.root); self.belly = pivot("belly", self.hips); self.chest = pivot("chest", self.root); self.torso = pivot("torso", self.chest); self.head = pivot("head", self.chest); self.skull = pivot("skull", self.head); self.jaw = pivot("jaw", self.head)
        lower = paint(blob(.80, (0, 0, 0), (.98, 1.12, .86), 3, .20, 5), "bone", ice, detail=1.3); lower.name = "a belly"; on(self.belly, lower)
        for k, (x, y, z, q) in enumerate(((.35, .62, .30, .28), (-.45, -.55, .32, .30), (.55, -.45, .20, .24), (-.62, .30, .25, .26))): on(self.belly, paint(blob(q, (x, y, z), (1.1, 1.1, .8), 2, .3, k), "bone", snow))
        upper = paint(blob(.86, (0, 0, 0), (1.0, 1.22, .92), 3, .20, 8), "bone", ice, detail=1.3); upper.name = "b chest"; on(self.torso, upper); self.solid = [lower, upper]
        for k, (x, y, z, q) in enumerate(((-.1, .72, .52, .42), (-.1, -.74, .50, .42), (-.45, .2, .62, .40), (-.40, -.32, .64, .38), (-.72, -.05, .30, .34), (.38, .80, .20, .24), (.40, -.82, .16, .24))): on(self.torso, paint(blob(q, (x, y, z), (1.1, 1.1, .72), 2, .28, k + 5), "bone", snow))
        # the head sits low between the shoulders
        face = paint(blob(.50, (.05, 0, .18), (1.0, 1.12, .92), 3, .14, 3), "bone", ice, detail=1.4); face.name = "c face"; self.face = face; on(self.skull, face); self.solid.append(face)
        for s in (1, -1):
            on(self.skull, paint(fuse(blob(.19, (.44, s * .23, .27), (.6, 1.05, .9), 2, .05)), "skin", deep)); on(self.skull, eyeball(.115, (.52, s * .22, .27), (1, s * -.1, -.05), ((.75, 1, 1), (.10, .45, .62))))
            o = paint(blob(.20, (0, 0, 0), (.8, 1.3, .50), 2, .22, 7 + s), "bone", snow); o.location = (.50, s * .24, .425); o.rotation_euler = (s * .38, .1, 0); on(self.skull, o)
        on(self.skull, paint(spike((.55, 0, .16), (1, 0, -.12), .42, .085, (0, 0, .1), 7, 4), "skin", (.50, .24, .08)))                            # a carrot, slightly chewed
        on(self.skull, paint(fuse(blob(.33, (.27, 0, -.06), (.80, 1.15, .50), 2, .04)), "skin", deep))
        for i in range(6): y = -.30 + .12 * i; on(self.skull, paint(spike((.50 - y * y * 1.2, y, .02), (.15, 0, -1), .20 + .07 * (i % 2), .055, n=5, rings=3), "gel", claw))
        jaw = paint(fuse(blob(.36, (.24, 0, -.06), (.95, 1.20, .52), 3, .12, 2)), "bone", ice, detail=1.4); jaw.name = "d jaw"; on(self.jaw, jaw); self.solid.append(jaw)
        for i in range(5): y = -.24 + .12 * i; on(self.jaw, paint(spike((.51 - y * y * 1.4, y, .03), (.1, 0, 1), .17 + .06 * (i % 2), .05, n=5, rings=3), "gel", claw))
        self.hat = wear("bobble hat", [paint(lathe([(.225, 0), (.245, .03), (.245, .09), (.215, .10), (.20, .20), (.13, .30), (.05, .335), (0, .335)], 14), "cloth", (.44, .11, .08), stripes=((.52, .48, .38), 3)), paint(blob(.085, (0, 0, .39), n=2, wonk=.25), "fur", (.55, .52, .43))]); on(self.head, self.hat); self.hat_on = None
        # who is in there
        self.kick = []
        for s, col in ((1, (.15, .33, .45)), (-1, (.45, .35, .11))):
            q = pivot(f"kick {s}", self.hips); self.kick.append((s, q))
            on(q, paint(tube([(-.15, 0, 0), (.22, 0, .02), (.40, 0, -.16)], [.10, .105, .085], 8), "cloth", (.46, .16, .08)), paint(block((.17, .13, .22), (.42, 0, -.24), bevel=.3), "leather", (.20, .19, .22)))
            on(q, paint(tube([(-.05, 0, -.37), (.70, 0, -.35), (.98, 0, -.27), (1.10, 0, -.14)], [.055, .06, .05, .025], 6), "wood", col))
        self.wave = pivot("wave", self.chest); on(self.wave, paint(tube([(0, 0, -.1), (.02, 0, .22), (.05, 0, .46)], [.10, .09, .07], 8), "cloth", (.16, .36, .24)), paint(blob(.105, (.06, 0, .55), n=2), "leather", (.44, .38, .20)), paint(tube([(.06, 0, .30), (.06, 0, 1.12)], [.022, .018], 5), "metal", STUFF.steel), paint(ring(.09, .014, (.06, 0, .98), n=10, m=4), "leather", DARK))
        self.peek = pivot("peek", self.chest); on(self.peek, paint(blob(.20, (0, 0, .10), n=2, wonk=.04), "skin", (.36, .45, .47)), paint(fuse(blob(.215, (-.025, 0, .18), (1, 1.02, .72), 2, .02)), "cloth", (.36, .16, .40)), paint(tube([(.12, .16, .12), (.195, 0, .12), (.12, -.16, .12)], [.05, .06, .05], 7), "eye", (.55, .30, .05), glow=(1, .75, .25)), paint(fuse(blob(.055, (.175, 0, -.01), (.6, 1, 1.2), 1)), "skin", (.10, .04, .04)))
        # a sign he walked through
        for o in (paint(tube([(0, 0, -.2), (0, 0, .62)], [.05, .045], 6), "wood", (.26, .15, .08)), paint(block((.06, .80, .34), (.03, 0, .68), bevel=.2), "wood", (.40, .26, .12)), paint(lettering("SKI SCHOOL", .125, .03, (-.012, 0, .73), (pi / 2, 0, -pi / 2)), "flat", (.60, .56, .44)), paint(lettering("BEGINNERS", .105, .03, (-.012, 0, .60), (pi / 2, 0, -pi / 2)), "flat", (.60, .56, .44))):
            bpy.context.view_layer.update(); fuse(o); o.data.transform(Matrix.Translation((-.62, .10, .60)) @ Matrix.Rotation(-.42, 4, "Y") @ Matrix.Rotation(.12, 4, "X")); on(self.torso, o)
        for s, n in ((1, "L"), (-1, "R")):
            up, fo = limb([.78, .74], [(.30, .33, .27), (.27, .31, .33)]); up.name, fo.name = f"arm {n}", f"forearm {n}"; paint(up, "bone", ice); paint(fo, "bone", ice); h = pivot(f"fist {n}")
            fist = paint(blob(.40, (.16, 0, 0), (1.0, 1.05, .92), 3, .22, 11 + s), "bone", snow); fist.name = f"hand {n}"; on(h, fist)
            for i in range(3): on(h, paint(spike((.44, (i - 1) * .24, -.06), (1, (i - 1) * .2, -.35), .30, .095, (0, 0, -.35), 6, 4), "gel", claw))
            self.arm(s, self.chest, (0, s * .92, .20), (.78, .74), up, fo, h)
            th, sh = limb([.40, .42], [(.36, .36, .30), (.30, .32, .34)]); th.name, sh.name = f"thigh {n}", f"shin {n}"; paint(th, "bone", ice); paint(sh, "bone", ice); q = pivot(f"foot {n}")
            foot = paint(fuse(blob(.40, (.12, 0, .17), (1.25, .95, .55), 2, .18, 4 + s)), "bone", snow); foot.name = f"toes {n}"; on(q, foot, *[paint(spike((.50, (i - 1) * .18, .10), (1, (i - 1) * .2, -.1), .16, .06, n=5, rings=3), "gel", claw) for i in range(3)])
            self.leg(s, self.hips, (0, s * .42, -.35), (.40, .42), th, sh, q)
    def pose(self, anim, t):
        w = 2 * pi * t; root = V((0, 0, 0)); rp = 0; hip = V((0, 0, 1.02)); hr = hp = 0; ch = V((.12, 0, 1.92)); cp = .16; cr = cy = 0; hd = V((.62, 0, .18)); hp2 = hy = hr2 = 0; jaw = .12; b = V((1, 1, 1)); c = V((1, 1, 1)); k1 = 1; kick = .10; flail = .15; thick = 1; off = 0; tuck = 0
        hands = {s: V((.55, s * 1.25, .62)) for s in (1, -1)}; feet = {s: V((0, s * .50, 0)) for s in (1, -1)}; dirs = {s: V((.35, -s * .1, -1)) for s in (1, -1)}; fr = {}
        if anim == "idle": ch.z += .04 * sin(w); c = V((1, 1, 1 + .03 * sin(w))); jaw = .12 + .06 * sin(w + 1); hy = .10 * sin(w); [setattr(hands[s], "z", .62 + .05 * sin(w + s)) for s in (1, -1)]
        if anim == "walk":
            for s in (1, -1): ph = t + (0 if s > 0 else .5); feet[s] = V((0, s * .50, 0)) + stride(ph, .90, .32); fr[s] = (0, .35 * max(0, sin((ph % 1 - .5) * 2 * pi)) if ph % 1 > .5 else 0, 0); q = stride(ph + .5, .95, .40); hands[s] = V((.60 + q.x, s * 1.22, .42 + q.z)); 
            hip.z += .05 * cos(2 * w); ch.z += .06 * cos(2 * w - .6); cr = .09 * sin(w); cy = .10 * cos(w); hr = .06 * sin(w); hy = -.10 * cos(w); jaw = .18; kick = .28; flail = .3
        if anim == "spit":                                                      # chews, leans back, hawks a skier
            k = key(t, (0, 0), (.42, -1), (.54, 1.1), (.72, .9), (1, 0)); cp += .38 * k; hp2 = .32 * k; jaw = key(t, (0, .12), (.12, .5), (.2, .1), (.3, .5), (.40, .1), (.52, 1.0), (.74, .9), (1, .12)); c = V((1 + .08 * -min(k, 0), 1 + .10 * -min(k, 0), 1 + .08 * -min(k, 0))); hip.x = .12 * k
            for s in (1, -1): hands[s] += V((-.35 * k if k < 0 else -.55 * k, s * .10 * abs(k), .35 * abs(min(k, 0))))
        if anim == "slam":
            k = key(t, (0, 0), (.40, -1), (.52, -1), (.62, 1), (.80, 1), (1, 0)); up = max(0, -k); dn = max(0, k); cp += -.42 * up + .55 * dn; ch.z += .16 * up - .30 * dn; hip.z += .04 * up - .14 * dn; hp2 = -.25 * up + .32 * dn; jaw = .12 + .6 * dn + .3 * up
            for s in (1, -1): hands[s] = key(t, (0, tuple(hands[s])), (.38, (.12, s * 1.15, 3.10)), (.50, (.08, s * 1.10, 3.18)), (.555, (1.20, s * .95, 2.2)), (.62, (1.40, s * .90, .36)), (.80, (1.40, s * .90, .36)), (1, tuple(hands[s]))); dirs[s] = key(t, (0, (.35, 0, -1)), (.36, (-.2, 0, 1)), (.52, (-.2, 0, 1)), (.60, (.4, 0, -1)), (1, (.35, 0, -1)))
            kick = .1 + .5 * dn
        if anim == "roll": tuck = 1; root = V((0, 0, .06 * abs(sin(w)))); rp = w
        if anim == "breath":
            k = key(t, (0, 0), (.26, -1), (.34, 1), (.86, 1), (1, 0)); cp += .30 * k if k < 0 else .22 * k; hp2 = .30 * k if k < 0 else .05 * k; jaw = .12 + (1.0 * k if k > 0 else .3 * -k); hy = .30 * sin((t - .34) / .52 * 2 * pi) * (1 if .34 < t < .86 else 0) * hump(t, .34, .86); c = V((1, 1, 1)) * (1 + .12 * -min(k, 0)); ch.z += .015 * sin(t * 90) * max(0, k)
            for s in (1, -1): hands[s] += V((.15 * k, s * .22 * max(0, k), .28 * max(0, k)))
        if anim == "stun": cr = .14 * sin(w); cp = .05 + .10 * cos(w); hr2 = .30 * sin(w - .7); hp2 = .16 * cos(w - .7); jaw = .5; hip.x = .05 * cos(w); hip.y = .06 * sin(w); kick = .5; flail = .8; [hands.__setitem__(s, V((.35 + .15 * sin(w + s), s * 1.35, .75 + .15 * cos(w + s)))) for s in (1, -1)]
        if anim == "roar":                                                      # beats the chest like a gorilla
            k = ease(t / .15) * (1 - ease((t - .85) / .15)); cp -= .34 * k; ch.z += .16 * k; hp2 = -.28 * k; jaw = .12 + .85 * k; hr2 = .10 * sin(t * 40) * k; kick = .1 + .6 * k; flail = .15 + .8 * k
            for s in (1, -1): b2 = max(0, sin(t * 9 * pi + (0 if s > 0 else pi))) * k; hands[s] = V(hands[s]).lerp(V((1.30 + .35 * b2, s * (.68 + .30 * b2), 2.02)), k); dirs[s] = V((.35, 0, -1)).lerp(V((-.4, -s, .1)), k)
        if anim == "jump":                                                      # a belly flop. It is a belly for it
            k = hump(t, .24, .74); a = key(t, (0, 0), (.20, .18), (.34, -.35), (.60, 1.0), (.74, 1.28), (.86, 1.20), (1, 0)); d = key(t, (0, 0), (.20, -.32), (.30, .10), (.70, 0), (.76, 0), (1, 0))
            root = V((0, 0, d + .35 * k)); rp = a; low = key(t, (0, 0), (.55, 0), (.74, .32), (.86, .32), (1, 0)); root.z -= low * .3; jaw = .12 + .8 * k; kick = .1 + .6 * k; tuck = .001
            spread = key(t, (0, 0), (.24, 0), (.44, 1), (.84, 1), (1, 0)); jaw = .15 + .7 * spread
        if anim == "spawn":                                                     # a heap of snow stands up
            u = key(t, (0, -3.3), (.10, -3.2), (.42, .28), (.52, 0)); root = V((0, 0, u)); k = hump(t, .45, .98); cp -= .34 * k; hp2 = -.25 * k; jaw = .12 + .9 * k; hr2 = .10 * sin(t * 50) * k; flail = .8; kick = .5
            for s in (1, -1): hands[s] = key(t, (0, (.6, s * 1.05, 3.0)), (.30, (.6, s * 1.0, 3.0)), (.46, (.50, s * 1.35, 2.90)), (.74, (.45, s * 1.42, 2.80)), (.90, tuple(hands[s])), (1, tuple(hands[s]))); dirs[s] = key(t, (0, (0, 0, 1)), (.74, (0, s * .3, 1)), (.92, (.35, 0, -1)))
            for s in (1, -1): feet[s] = V((0, s * .5, min(0, u)))
            if t < .46: hands = {s: V((hands[s].x, hands[s].y, hands[s].z + u)) for s in hands}
        m = 0
        if anim == "death":                                                     # melts. The class goes home
            m = ease(span(t, .16, .74)); wob = hump(t, .02, .60) * sin(t * 34); hp2 = key(t, (0, 0), (.10, .10), (.5, .05), (.75, 0)); jaw = key(t, (0, .12), (.08, .9), (.5, .6), (.72, .1)); hr2 = .12 * wob; cp = .16 * (1 - m); cr = .05 * wob
            b = V((1 + .75 * m, 1 + .60 * m, 1 - .86 * m)); c = V((1 + .35 * m, 1 + .25 * m, 1 - .84 * m)); hip = V((0, 0, 1.02 - .94 * m)); ch = V((.12 - .1 * m, 0, 1.92 - 1.74 * m)); hd = V((.62 + .30 * m + .14 * hump(t, .02, .6), 0, .18 - .12 * m)); k1 = 1 - .74 * m; thick = 1 - .62 * m; kick = .6 * (1 - m); flail = 1.0 * (1 - m)
            for s in (1, -1): hands[s] = key(t, (0, tuple(hands[s])), (.06, (.8, s * 1.5, 1.4)), (.12, (.5, s * 1.45, 2.5)), (.26, (.6, s * 1.5, 2.1)), (.62, (.55, s * 1.55, .12)), (1, (.55, s * 1.6, .06))); dirs[s] = key(t, (0, (.35, 0, -1)), (.12, (0, 0, 1)), (.30, (0, 0, 1)), (.60, (.6, s, -.1)), (1, (.6, s, 0))); feet[s] = V((.1 * m, s * (.5 + .25 * m), -.10 * m))
            off = span(t, .50, .74)
        put(self.root, root + (V((0, 0, 1.25)) if tuck else V((0, 0, 0))), (0, rp, 0)); o0 = V((0, 0, 1.25)) if tuck else V((0, 0, 0))
        if tuck == 1: hip = V((-.12, 0, .95)); ch = V((.05, 0, 1.66)); cp = .55; hd = V((.74, 0, .20)); jaw = .3; kick = .9; flail = .9
        put(self.hips, hip - o0, (hr, hp, 0)); put(self.belly, s=tuple(b)); put(self.chest, ch - o0, (cr, cp, cy)); put(self.torso, s=tuple(c))
        put(self.head, hd + V((.36, 0, .05)) * max(0, cp - .30) * (tuck != 1), (hr2, hp2 - cp * .62, hy)); put(self.skull, s=(1 + .4 * m, 1 + .3 * m, k1)); put(self.jaw, (.02, 0, -.10 * k1), (0, .85 * jaw, 0), (1 + .4 * m, 1 + .3 * m, k1))
        for s, q in self.kick: put(q, (.62 * b.x, s * .26 * b.y, .05 * b.z), (0, -.05 + kick * sin(w * (2 if anim in ("walk", "idle", "stun", "roll") else 6) + s * 1.6), s * .22))
        put(self.wave, (-.10 * c.x, .62 * c.y, .62 * c.z), (-.35 + flail * .55 * sin(w * (2 if anim in ("walk", "idle", "stun", "roll") else 5)), .2, 0)); put(self.peek, (.10 * c.x, -.70 * c.y, .66 * c.z), (.15 + flail * .2 * sin(w + 1), .1 * flail * sin(2 * w), -.25))
        if tuck == 1:
            bpy.context.view_layer.update(); R = self.root.matrix_world
            hands = {s: R @ V((.72, s * .74, -.38)) for s in (1, -1)}; feet = {s: R @ V((.25, s * .40, -1.02)) for s in (1, -1)}; dirs = {s: R.to_3x3() @ V((.4, -s, -.3)) for s in (1, -1)}
            self.limbs(hands, feet, elbow={s: R.to_3x3() @ V((-.3, s * 1.2, -.2)) for s in (1, -1)}, knee={s: R.to_3x3() @ V((1.2, s * .2, .2)) for s in (1, -1)}, dirs=dirs, foot_rot={s: (0, rp, 0) for s in (1, -1)})
        elif tuck:
            bpy.context.view_layer.update(); R = self.root.matrix_world; g = 1 - spread
            hands = {s: V(hands[s]).lerp(R @ V((.35, s * 1.55, .75)), spread) + V((0, 0, root.z)) * g for s in (1, -1)}; dirs = {s: V(dirs[s]).lerp(R.to_3x3() @ V((.2, s, .5)), spread) for s in (1, -1)}
            gone = span(t, .24, .30) * (1 - span(t, .88, 1)); feet = {s: V((0, s * .5, 0)).lerp(R @ V((-.15, s * .55, -1.10)), gone) for s in (1, -1)}; self.limbs(hands, feet, dirs=dirs, foot_rot={s: (0, rp * gone, 0) for s in (1, -1)})
        elif anim == "death": self.limbs(hands, feet, dirs=dirs, foot_rot=fr, thick=thick)
        else: self.free(lambda H: self.limbs(H, feet, dirs=dirs, foot_rot=fr), hands, self.chest.matrix_world.translation, self.solid, side=.4)
        if self.hat_on is None: bpy.context.view_layer.update(); settle(self.hat, [self.face], self.head.matrix_world @ V((-.02, .10, .9)), (-.18, -.05)); self.hat_on = self.hat[0].matrix_basis.copy()
        for o in self.hat: o.matrix_basis = self.hat_on; o["loose"] = 0.0
        if m: bpy.context.view_layer.update(); H = self.head.matrix_world @ self.hat_on; H.translation.z -= .40 * (1 - k1); fly(self.hat, H, (.10, .30, .40), off, .3, 0) if off else [setattr(o, "matrix_basis", self.head.matrix_world.inverted() @ H) for o in self.hat]; [o.__setitem__("loose", 9.0) for o in self.hat]


def coat(r0, r1, z0, z1, a0, a1, n=18, rag=.12, thick=.05, seed=0):
    """An open coat skirt from angle a0 to a1 (degrees, 0 = front) with a torn hem."""
    rnd = __import__("random").Random(seed); P, F = [], []
    for i in range(n + 1):
        a = radians(a0 + (a1 - a0) * i / n); z2 = z1 + rnd.uniform(0, rag) * (1 + (i % 2)); wav = 1 + .05 * sin(i * 2.1)
        for rr, z in ((r0, z0), ((r0 + r1) / 2, (z0 + z2) / 2), (r1 * wav, z2), (r1 * wav - thick, z2 + .01), ((r0 + r1) / 2 - thick, (z0 + z2) / 2), (r0 - thick, z0)): P.append((rr * cos(a), rr * sin(a), z))
    for i in range(n):
        for k in range(6): F.append((i * 6 + k, (i + 1) * 6 + k, (i + 1) * 6 + (k + 1) % 6, i * 6 + (k + 1) % 6))
    F += [tuple(range(6)), tuple(n * 6 + k for k in range(5, -1, -1))]
    return mesh(P, F)
def mix(A, B, k):
    """Between two matrices."""
    (a, p, s1), (b, q, s2) = A.decompose(), B.decompose(); return Matrix.LocRotScale(a.lerp(b, k), p.slerp(q, k), s1.lerp(s2, k))
def setm(o, M): o.rotation_mode = "QUATERNION"; o.location, o.rotation_quaternion, o.scale = M.decompose()


class Digger(Big):
    """Doug Graves, undertaker. He brings his own coffin, and a shovel for everybody else."""
    ANIMS = {"idle": (2.2, True), "walk": (1.0, True), "spawn": (2.7, False), "dig": (1.4, False), "sweep": (1.4, False), "burrow": (1.3, False), "emerge": (1.2, False), "lend": (2.2, False), "stun": (1.4, True), "roar": (1.7, False), "jump": (1.6, False), "death": (4.0, False)}
    STRIDE, TEXTURE = 190, 1024
    def build(self):
        self.start(); black, red, skin, shirt, wood, dirt = (.165, .165, .235), (.40, .10, .09), (.43, .48, .36), (.50, .47, .37), (.33, .19, .09), (.23, .15, .09)
        self.root = pivot("root"); self.hips = pivot("hips", self.root); self.chest = pivot("chest", self.root); self.head = pivot("head", self.chest); self.jaw = pivot("jaw", self.head)
        tails = coat(.40, .66, .12, -.72, 38, 322, 20, .16); seat = blob(.40, (0, 0, .02), (.92, 1.02, .62), 2, .04)
        for v in tails.data.vertices: v.co.x *= .80 if v.co.x < 0 else 1                                                                              # flat at the back: room for the coffin
        on(self.hips, paint(tails, "cloth", black, stains=.5), paint(seat, "cloth", (.24, .22, .22)))
        body = paint(loft([(-.02, .36, -.30, .30), (.20, .41, -.34, .36), (.48, .47, -.36, .40), (.76, .50, -.36, .38), (1.0, .42, -.28, .30), (1.10, .24, -.18, .18)], 18, 2.4), "cloth", black, stains=.5); body.data.transform(Matrix(((0, 0, 1, 0), (0, 1, 0, 0), (1, 0, 0, 0), (0, 0, 0, 1)))); body.data.flip_normals(); body.name = "a coat"; on(self.chest, body); self.solid = [body, tails, seat]
        q = [surface(body, (2, y, z), (0, y * .8, z))[0] for y, z in ((.07, .10), (.10, .45), (.17, .82), (-.17, .82), (-.10, .45), (-.07, .10))]
        on(self.chest, paint(mesh([(p.x + .02, p.y, p.z) for p in q] + [(p.x - .06, p.y, p.z) for p in q], [(0, 1, 4, 5), (1, 2, 3, 4), (6, 7, 1, 0), (7, 8, 2, 1), (11, 5, 4, 10), (10, 4, 3, 9), (8, 9, 3, 2)]), "cloth", shirt, stains=.6))
        for z in (.22, .42, .62): p, n = surface(body, (2, .20, z), (0, .16, z)); on(self.chest, paint(stuck(dot(.045, .03, 8), p, n, .004), "gold", STUFF.gold))
        for s in (1, -1): on(self.chest, paint(fuse(tube([(.24, s * .10, 1.06), (.36, s * .24, .86), (.40, s * .22, .60), (.40, s * .10, .30)], [.05, .10, .08, .02], 6)), "cloth", (.22, .21, .30)))     # lapels
        on(self.chest, paint(fuse(blob(.13, (.35, 0, .97), (.7, 1.5, .7), 2, .1)), "cloth", red), paint(tube([(.37, .02, .93), (.43, .05, .78), (.44, .03, .64)], [.06, .08, .03], 6), "cloth", red))
        # head: long, sad and hungry
        face = paint(loft([(-.30, .15, -.12, .14), (-.16, .27, -.24, .26), (.10, .31, -.30, .30), (.36, .29, -.27, .28), (.56, .20, -.18, .20), (.64, .07, -.07, .08)], 16, 2.2), "skin", skin, moles=5); face.data.transform(Matrix(((0, 0, 1, .04), (0, 1, 0, 0), (1, 0, 0, .26), (0, 0, 0, 1)))); face.data.flip_normals(); face.name = "b face"; self.face = face; on(self.head, face); self.solid.append(face)
        for s in (1, -1):
            on(self.head, paint(fuse(blob(.125, (.255, s * .135, .47), (.7, 1, 1), 2, .02)), "skin", (.14, .13, .10))); on(self.head, eyeball(.085, (.305, s * .13, .465), (1, s * .05, 0))); on(self.head, paint(fuse(blob(.075, (.31, s * .13, .385), (.8, 1.3, .5), 2, .05)), "skin", tuple(c * .8 for c in skin)))
            on(self.head, paint(tube([(.36, s * .05, .60), (.355, s * .15, .625), (.27, s * .27, .56)], [.03, .045, .02], 6), "hair", (.34, .33, .30))); on(self.head, paint(fuse(blob(.10, (.02, s * .31, .36), (.7, .45, 1.2), 2, .05)), "skin", skin))
            for k in range(3): on(self.head, paint(blob(.115 - .02 * k, (-.02 + .05 * k, s * (.285 - .02 * k), .20 - .13 * k), n=1, wonk=.4, seed=k + s), "hair", (.36, .35, .32)))
        on(self.head, paint(tube([(.32, 0, .52), (.43, 0, .42), (.53, 0, .31), (.50, 0, .22)], [.05, .07, .085, .045], 8), "skin", tuple(c * v for c, v in zip(skin, (1.12, .92, .85)))))
        on(self.head, paint(fuse(blob(.19, (.17, 0, .10), (.85, 1.0, .40), 2, .02)), "skin", (.12, .05, .05)), *teeth(4, .12, (.325, 0, .115), (.04, .055, .09)))
        jaw = paint(fuse(blob(.235, (.14, 0, -.03), (1.0, .98, .62), 3, .04, 2)), "skin", skin, moles=2); jaw.name = "c jaw"; self.chin = jaw; on(self.jaw, jaw, *teeth(3, .10, (.33, 0, .075), (.04, .055, .08)), paint(fuse(blob(.10, (.31, 0, -.10), (.8, 1.1, .9), 2, .05)), "skin", skin))
        self.hat = wear("stovepipe hat", top_hat(.29, color=(.15, .145, .20), band=(.42, .10, .08), tall=1.55)); on(self.head, self.hat); self.hat_on = None
        # the coffin: local Z = head end, the lid looks backwards (-X)
        self.box = pivot("coffin"); self.lid = pivot("lid", self.box); q = [(-1.12, .27), (.42, .47), (1.12, .30), (1.12, -.30), (.42, -.47), (-1.12, -.27)]; n = 6
        P = [(x, y * k, z * f) for x, k, f in ((.24, .97, .99), (.20, 1, 1), (-.20, 1, 1), (-.20, .84, .94), (.14, .82, .93)) for z, y in q]
        on(self.box, paint(mesh(P, [(i * n + j, (i + 1) * n + j, (i + 1) * n + (j + 1) % n, i * n + (j + 1) % n) for i in range(4) for j in range(n)] + [tuple(range(6)), tuple(range(29, 23, -1))]), "wood", wood, detail=1.2))
        cush = paint(mesh([(.125, y * .80, z * .92) for z, y in q], [(5, 4, 3, 2, 1, 0)]), "cloth", (.40, .12, .13)); cush.name = "cushion"; on(self.box, cush)
        L = mesh([(x, y * k, z * k) for x, k in ((-.20, 1.05), (-.24, 1.06), (-.30, .98)) for z, y in q], [(i * n + j, (i + 1) * n + j, (i + 1) * n + (j + 1) % n, i * n + (j + 1) % n) for i in range(2) for j in range(n)] + [tuple(range(6)), tuple(range(17, 11, -1))]); L.data.transform(Matrix.Translation((.22, .48, 0))); on(self.lid, paint(L, "wood", (.40, .23, .11), detail=1.2))
        for sz, at in (((.05, .10, .95), (-.095, .48, .12)), ((.05, .46, .10), (-.095, .48, .38))): on(self.lid, paint(block(sz, at, bevel=.3), "gold", STUFF.gold))
        for s in (1, -1): on(self.box, paint(tube([(0, s * .40, .10), (.0, s * .53, .12), (0, s * .54, -.20), (0, s * .36, -.24)], [.028] * 4, 5), "gold", (.42, .30, .10)))
        on(self.box, paint(blob(.17, (.0, 0, .55), n=2, wonk=.06), "bone", STUFF.bone), paint(fuse(blob(.10, (-.05, 0, .42), (1, 1, .7), 1)), "bone", STUFF.bone), *[eyeball(.05, (-.14, s * .07, .57), (-1, 0, 0)) for s in (1, -1)], paint(tube([(0, -.10, .28), (-.04, .12, .12), (-.10, .02, -.05)], [.04, .03, .05], 6), "bone", STUFF.bone), paint(tube([(.02, 0, .35), (.02, 0, -.35)], [.07, .06], 6), "bone", STUFF.bone))
        on(self.box, paint(tube([(.05, -.26, .95), (.10, -.60, 1.35), (.40, -.90, 1.78), (.95, -.96, 1.84), (1.26, -.92, 1.70)], [.045, .042, .038, .034, .03], 6), "metal", STUFF.iron))
        self.lamp = pivot("lantern", self.box); on(self.lamp, paint(tube([(0, 0, 0), (0, 0, -.14)], [.015, .015], 4), "metal", STUFF.iron), paint(lathe([(0, -.13), (.06, -.15), (.13, -.22), (.12, -.24), (0, -.24)][::-1], 10), "metal", (.30, .24, .12)), paint(lathe([(0, -.52), (.13, -.52), (.13, -.47), (.10, -.46)], 10), "metal", (.30, .24, .12)), paint(blob(.105, (0, 0, -.35), (1, 1, 1.25), 2, .03), "eye", (1, .55, .12), glow=(1, .88, .45), facing=(.5, 0, .3)))
        for a in range(4): b = a * pi / 2 + .78; on(self.lamp, paint(tube([(.115 * cos(b), .115 * sin(b), -.24), (.115 * cos(b), .115 * sin(b), -.48)], [.014] * 2, 4), "metal", STUFF.iron))
        for s in (1, -1): on(self.chest, paint(tube(drape([(-.30, s * .27, .95), (-.12, s * .28, 1.02), (.14, s * .30, .98), (.34, s * .33, .74), (.34, s * .36, .44), (.10, s * .42, .20), (-.22, s * .38, .16)], [body], .035), [.045] * 7, 6), "leather", (.29, .17, .10)))
        # the shovel, along +X from the handle to the tip
        self.shovel = pivot("shovel"); on(self.shovel, paint(tube([(0, 0, 0), (2.15, 0, 0)], [.05, .055], 8), "wood", (.38, .25, .12)), paint(loop([(-.02, .13, 0), (-.20, .14, 0), (-.20, -.14, 0), (-.02, -.13, 0)], .038, 6), "leather", (.26, .10, .07)), paint(tube([(1.95, 0, 0), (2.28, 0, 0)], [.085, .10], 8), "metal", STUFF.iron))
        P = [(x, y * w, t + .10 * y * y * w - .02) for t in (.03, -.03) for x, w in ((2.12, .33), (2.45, .37), (2.75, .33), (2.96, .19), (3.08, .03)) for y in (-1, -.5, 0, .5, 1)]; g = lambda t, i, j: t * 25 + i * 5 + j
        F = [(g(0, i, j), g(0, i + 1, j), g(0, i + 1, j + 1), g(0, i, j + 1)) for i in range(4) for j in range(4)] + [(g(1, i, j), g(1, i, j + 1), g(1, i + 1, j + 1), g(1, i + 1, j)) for i in range(4) for j in range(4)]
        F += [(g(0, i, j), g(1, i, j), g(1, i + 1, j), g(0, i + 1, j))[::1 if j else -1] for i in range(4) for j in (0, 4)] + [(g(0, i, j), g(0, i, j + 1), g(1, i, j + 1), g(1, i, j))[::1 if i else -1] for i in (0, 4) for j in range(4)]
        blade = paint(mesh(P, F), "metal", (.40, .42, .45), stains=.5); blade.name = "blade"; on(self.shovel, blade, *[paint(blob(.07 + .03 * (i % 2), (2.45 + .13 * i, .12 * sin(i * 2.2), .05), (1.2, 1.2, .5), 1, .4, i), "stone", dirt) for i in range(4)])
        self.spade = [o for o in self.shovel.children if o.type == "MESH"]
        for s, n in ((1, "L"), (-1, "R")):
            up, fo = limb([.76, .70], [(.17, .18, .14), (.145, .15, .165)]); up.name, fo.name = f"arm {n}", f"forearm {n}"; paint(up, "cloth", black, stains=.4); paint(fo, "cloth", black, stains=.5); h = pivot(f"hand {n}")
            on(h, hand(.165, skin, side=-s), paint(fuse(blob(.135, (-.04, 0, 0), (.6, 1.15, 1.15), 2, .05)), "cloth", shirt, stains=.6)); self.arm(s, self.chest, (0, s * .46, .88), (.76, .70), up, fo, h)
            th, sh = limb([.56, .54], [(.19, .17, .13), (.13, .125, .12)]); th.name, sh.name = f"thigh {n}", f"shin {n}"; paint(th, "cloth", (.24, .22, .22), stains=.4); paint(sh, "cloth", (.24, .22, .22), stains=.6); f = pivot(f"boot {n}")
            on(f, paint(loft([(-.20, .11, 0, .20), (-.10, .14, 0, .27), (.10, .14, 0, .24), (.28, .17, 0, .19), (.42, .13, 0, .13), (.46, .05, .02, .08)], 12), "leather", (.27, .17, .10), stains=.6), paint(tube([(0, 0, .12), (0, 0, .42)], [.14, .16], 8), "leather", (.27, .17, .10)), *[paint(blob(.07, (.1 * i, s * .12 * (-1) ** i, .05), (1.3, 1, .7), 1, .4, i), "stone", dirt) for i in range(4)]); self.leg(s, self.hips, (0, s * .22, -.02), (.56, .54), th, sh, f)
        self.stone = pivot("stone"); st = loft([(-.11, .42, -.3, 1.0), (-.08, .45, -.3, 1.04), (.08, .45, -.3, 1.04), (.11, .42, -.3, 1.0)], 20, 3.2); on(self.stone, paint(st, "stone", (.36, .36, .39), moles=3), paint(lettering("DOUG", .27, .03, (.12, 0, .72)), "flat", (.08, .07, .09)), paint(lettering("HE DUG", .17, .03, (.12, 0, .46)), "flat", (.08, .07, .09)))
    def pose(self, anim, t):
        w = 2 * pi * t; root = V((0, 0, 0)); rp = ry = 0; rs = 1; hip = V((-.12, 0, 1.12)); cp, cr, cy = .38, 0, 0; hd = V((.20, 0, 1.06)); hp, hr, hy = -.22, 0, 0; jaw = .12; lid = .0; sway = .10; stone = -1.6; off = 0; hat = 0; feet = {s: V((-.02, s * .27, 0)) for s in (1, -1)}; fr = {}; a1, a2 = .10, 1.08; roll = 0
        sp, sd = V((.38, -.52, 1.00)), V((.74, 1.0, .92)); up = (0, 0, 1)
        if anim == "idle": k = .03 * sin(w); hip.z += k; cp += .03 * sin(w + .4); hy = .12 * sin(w); jaw += .05 * sin(w); sp.z += k * 1.5; lid = .10 * max(0, sin(w * 2)) ** 4
        if anim == "walk":
            for s in (1, -1): ph = t + (0 if s > 0 else .5); feet[s] = V((-.02, s * .27, 0)) + stride(ph, .95, .26); fr[s] = (0, .5 * sin((ph % 1 - .5) * 2 * pi) if ph % 1 > .5 else 0, 0)
            hip.z += -.05 + .05 * cos(2 * w); cp += .05 * cos(2 * w - .5); cr = .07 * sin(w); cy = .10 * cos(w); hr = -.05 * sin(w); hy = -.10 * cos(w); sp += V((.05 + .03 * cos(2 * w), .05 * cos(w), .06 + .05 * cos(2 * w - .8))); sway = .28; lid = .07 * abs(sin(w))
        if anim == "dig":
            sp = key(t, (0, tuple(sp)), (.28, (.62, -.70, 3.05)), (.38, (.60, -.72, 3.10)), (.47, (1.10, -.78, 2.38)), (.60, (1.10, -.78, 2.12)), (.72, (.50, -.55, 1.05)), (.84, (.35, -.35, 1.15)), (1, tuple(sp))); sd = key(t, (0, tuple(sd)), (.28, (.30, .05, -1)), (.38, (.22, .05, -1)), (.47, (.42, 0, -1)), (.60, (.52, 0, -1)), (.72, (1, .05, .55)), (.84, (.8, .3, .9)), (1, tuple(sd)))
            k = key(t, (0, 0), (.30, -1), (.38, -1), (.48, 1), (.60, 1.1), (.72, -.4), (.84, -.3), (1, 0)); cp += .20 * k if k > 0 else .40 * k; hip.z -= .16 * max(0, k); hp += -.25 * k; jaw = .12 + .5 * hump(t, .4, .9); sway = .5
        if anim == "sweep":
            a = key(t, (0, .75), (.34, -1.95), (.44, -2.05), (.66, 1.95), (.78, 2.05), (1, .75)); k = ease(span(t, 0, .2)) * (1 - ease(span(t, .85, 1))); R = Matrix.Rotation(a, 3, "Z"); sp = V(sp).lerp(R @ V((.80, -.10, 1.10 - .25 * hump(t, .4, .75))) + V((-.1, 0, 0)), k); sd = V(sd).normalized().lerp(R @ V((1, 0, -.18)), k); cy = a * .72 * k; cp += .15 * k; hy = -cy * .5; hip.z -= .10 * k; jaw = .1 + .6 * hump(t, .4, .8); up = (0, 0, 1); sway = .6
            feet[1] = V((-.02, .27, 0)) + V((.22, .10, 0)) * k; feet[-1] = V((-.02, -.27, 0)) + V((-.20, -.12, 0)) * k
        if anim in ("burrow", "emerge", "spawn"):
            if anim == "burrow": z = key(t, (0, 0), (.22, .25), (.34, 0), (1, -4.3)); ry = 7 * pi * max(0, t - .30) ** 1.3 * 1.6; k = ease(span(t, 0, .25)); sp2, sd2 = V((1.08, -.34, 2.55)), V((-.04, 0, -1))
            else:
                j = t if anim == "emerge" else span(t, .30, .80); z = key(j, (0, -4.3), (.42, .55), (.58, 0), (.66, -.06), (.74, 0)); k = 1 - ease(span(j, .62, 1)); sp2, sd2 = V((.92, -.62, 1.20)), V((.05, -.03, 1)); a2 = 1.08 - .50 * k; jaw = .1 + .8 * hump(j, .3, .95); lid = .8 * hump(j, .40, .75)
                if anim == "spawn" and t < .34: z = key(t, (0, -5.6), (.05, -5.6), (.10, -4.15), (.15, -4.5), (.20, -4.1), (.26, -4.6), (.30, -4.3)); ry = .5 * sin(t * 40)
            root.z = z; sp = V(sp).lerp(sp2, k); sd = V(sd).normalized().lerp(sd2, k); hip.z += -.18 * hump(j, .52, .8) if anim != "burrow" else 0; feet = {s: feet[s] + V((0, 0, z)) for s in feet}
            if anim == "burrow" and t > .3: feet = {s: V((-.02, s * .16, z)) for s in feet}
        if anim == "lend":                                                      # take a bow. The coffin opens: customers
            k = key(t, (0, 0), (.24, 1), (.80, 1), (1, 0)); cp += .78 * k; hip.x -= .12 * k; hd = V((.20 + .16 * k, 0, 1.06 + .10 * k)); hp = -.22 - .42 * k; lid = 2.3 * key(t, (0, 0), (.24, 0), (.32, 1), (.38, .85), (.74, .95), (.82, 0), (1, 0)) + .12 * sin(t * 70) * span(t, .05, .2) * (1 - span(t, .22, .26)); off = k; sp = V(sp).lerp(V((.72, -1.05, 2.00)), k); sd = V(sd).normalized().lerp(V((.10, -.05, -1)), k); cr = .05 * sin(t * 44) * hump(t, .25, .8); jaw = .12 + .4 * k; a2 = 1.08 - .5 * k; sway = .7
        if anim == "stun": sp = V((1.40 + .05 * sin(w), -.46 + .05 * cos(w), 1.72)); sd = V((-.03 * sin(w), -.02 * cos(w), -1)); a2 = .62; cp = .52 + .06 * cos(w); cr = .12 * sin(w); hr = .24 * sin(w - .7); hp = .02 + .13 * cos(w - .7); jaw = .5; hip += V((.06 * cos(w), .07 * sin(w), -.10)); lid = .35 + .25 * sin(2 * w); sway = .6
        if anim == "roar":
            k = ease(t / .18) * (1 - ease((t - .84) / .16)); sp = V(sp).lerp(V((.66, -.98 + .05 * sin(t * 40), 3.02 + .14 * sin(t * 44))), k); sd = V(sd).normalized().lerp(V((.05, 1, .10 * sin(t * 37))), k); a1, a2 = .10 + .25 * k, 1.08 + .45 * k; cp -= .42 * k; hp -= .15 * k; jaw = .12 + .85 * k; hr = .12 * sin(t * 42) * k; lid = 1.5 * abs(sin(t * 16)) * k; hip.z += .05 * k; sway = .5 * k + .1
        if anim == "jump":
            k = hump(t, .22, .78); root.z = .3 * k; hip.z += -.30 * hump(t, 0, .25) - .32 * hump(t, .74, 1) ; cp += .15 * hump(t, 0, .25) - .35 * k; sp = V(sp).lerp(V((.95, -.62, 2.75)), ease(k * 1.4)); sd = V(sd).normalized().lerp(V((.45, .25, -.9 + 1.2 * (1 - span(t, .3, .6)))), ease(k * 1.4)); jaw = .12 + .7 * k; lid = 1.2 * k; feet = {s: feet[s] + V((-.04 * k, 0, .50 * k)) for s in feet}; sway = .8
        d = anim == "death"
        if d:                                                                   # an undertaker to the end
            fall = ease(span(t, .40, .54)) ; k = ease(span(t, 0, .10)); cp = .38 - .38 * ease(span(t, .06, .3)) + .10 * sin(t * 40) * (1 - span(t, .1, .3)); hp = key(t, (0, -.22), (.10, -.45), (.30, -.1), (.36, .25), (.42, -.2), (.60, .0)); jaw = key(t, (0, .12), (.08, .9), (.28, .5), (.36, .9), (.50, .6), (.60, .1)); rp = -(pi / 2) * fall; rs = 1 - .40 * ease(span(t, .38, .56)); root = V((-.45 * fall, 0, .34 * fall - .42 * ease(span(t, .585, .65)))); hr = .1 * sin(t * 30) * (1 - span(t, .2, .4))
            flat = Matrix.Translation((-1.28, 0, .25)) @ Matrix.Rotation(-pi / 2, 4, "Y") @ Matrix.Rotation(pi, 4, "Z"); lid = key(t, (0, 0), (.20, 0), (.28, 2.5), (.58, 2.5), (.655, -.0), (.68, .16), (.71, 0)); stone = key(t, (0, -1.6), (.73, -1.6), (.80, .12), (.83, 0)); hat = span(t, .47, .86); hip.z -= .12 * hump(t, .05, .4) + .10 * fall * 0
        put(self.root, root, (0, rp, ry), rs); put(self.hips, hip, (0, .10, cy * .35)); put(self.chest, hip + V((0, 0, .05)), (cr, cp, cy)); put(self.head, hd, (hr, hp, hy)); put(self.jaw, (.02, 0, .03), (0, .75 * jaw, 0))
        bpy.context.view_layer.update(); C = self.chest.matrix_world; worn = C @ Matrix.Translation((-.64, 0, .45)) @ Matrix.Rotation(-.16, 4, "Y")
        if d and t > .10: k = ease(span(t, .10, .26)); worn = Matrix.LocRotScale(C.translation + (C.to_3x3() @ V((-.60 / rs, 0, .45))), C.to_quaternion(), None) if t < .11 else worn; setm(self.box, mix(self.loose, flat, ease(k ** 2.4))); self.box.location += V((-1.10, -1.60, .15)) * sin(k ** .7 * pi)
        else: setm(self.box, worn); self.loose = worn.copy()
        put(self.lid, (-.22, -.48, 0), (0, 0, lid)); L = self.box.matrix_world if False else Matrix.LocRotScale(self.box.location, self.box.rotation_quaternion, None)
        q = L.to_quaternion().inverted() @ Quaternion((1, 0, 0), sway * sin(w * (1 if anim in ("idle", "walk", "stun") else 5))) @ Quaternion((0, 1, 0), sway * .6 * cos(w * (1 if anim in ("idle", "walk", "stun") else 4))); self.lamp.rotation_mode = "QUATERNION"; self.lamp.location = (1.26, -.92, 1.70); self.lamp.rotation_quaternion = q
        sd = V(sd).normalized(); Rz = Matrix.Rotation(ry, 3, "Z") if ry else Matrix.Identity(3); sp = Rz @ V(sp) + V((0, 0, root.z if anim in ("burrow", "emerge", "spawn", "jump") else 0)); sd = Rz @ sd; hands = {-1: sp + sd * a1, 1: (sp + sd * a2).lerp(V((.35, 1.25, 1.45)), off)}
        if ry: feet = {s: Rz @ feet[s] for s in feet}; fr = {s: (0, 0, ry) for s in feet}
        dirs = {s: (sd.cross(V((0, 0, 1))) * .5 + V((.8, 0, 0)) if abs(sd.z) > .8 else V((.7, 0, -.7))) for s in (1, -1)}
        if d:
            R = self.root.matrix_world; k = ease(span(t, .30, .42)); g = ease(span(t, .02, .10)) * (1 - k)
            fly_p, fly_d = key(t, (0, tuple(sp)), (.10, (.55, -.62, 1.32)), (.38, (.55, -.74, 1.32)), (.50, (.75, -.95, 3.6)), (.60, (.95, -1.10, 2.45)), (1, (.95, -1.10, 2.45))), key(t, (0, tuple(sd)), (.10, (.6, .5, 1)), (.38, (.4, .3, 1)), (.49, (1, 0, .3)), (.60, (.08, .05, -1)), (1, (.08, .05, -1)))
            sp, sd = fly_p, V(fly_d).normalized(); hands = {-1: sp + sd * a1, 1: sp + sd * a2}
            for s in (1, -1):
                up2 = R @ V((.55, s * .75, 2.35)); rest = R @ V((.42, s * -.10, 1.55 + .06 * s)); q = ease(span(t, .52, .60)); hands[s] = V(hands[s]).lerp(up2, ease(span(t, .36, .44))).lerp(rest, q); dirs[s] = V((.7, 0, -.7)).lerp(R.to_3x3() @ V((.2, -s, -.2)), q); feet[s] = V((-.02, s * .27, 0)).lerp(R @ V((.06, s * .16, -.50)), fall); fr[s] = (0, rp, 0)
        hands = {s: hands[s] - V(dirs[s]).normalized() * .15 * (1 - (ease(span(t, .5, .6)) if d else 0)) for s in hands}; first = V(hands[-1])
        def lay(hands): place(self.shovel, sp + hands[-1] - first, sd, up if abs(sd.z) < .9 else (1, 0, 0)); self.limbs(hands, feet, elbow={s: self.root.matrix_world.to_3x3() @ Matrix.Rotation(cy, 3, "Z") @ V((-.5 + (.9 * fall if d else 0), s * (1.0 - (.75 * fall if d else 0)), -.35)) for s in (1, -1)}, knee={s: self.root.matrix_world.to_3x3() @ V((1.2, s * .35, -.1)) for s in (1, -1)}, dirs=dirs, foot_rot=fr, thick=rs if d else 1)
        for o in self.hat: o.matrix_basis = self.hat_on or o.matrix_basis
        if d and t > .36: lay(hands)
        else: self.free(lay, hands, self.chest.matrix_world @ V((0, 0, .5)), self.solid + (self.hat if self.hat_on else []) + [self.chin], held={-1: self.spade}, both=not off)
        for s in (1, -1):
            if d: self.A[s][5].scale = (rs,) * 3; self.L[s][5].scale = (rs,) * 3
        put(self.stone, (-2.86, 0, stone), (0, .04, 0))
        if self.hat_on is None: bpy.context.view_layer.update(); settle(self.hat, [self.face], self.head.matrix_world @ V((-.02, .02, 1.1)), (.05, -.16)); self.hat_on = self.hat[0].matrix_basis.copy()
        for o in self.hat: o.matrix_basis = self.hat_on; o["loose"] = 0.0
        if hat: fly(self.hat, Matrix.LocRotScale(V((-.62, 0, 2.85)), Quaternion((0, 1, 0), -.5), None), (-2.86, 0, 1.045), hat, 1.0, 1.0, (0, -1, 0))


def patch(body, pts, towards, lift=.012):
    """A thin piece glued on a body: pts are aimed from outside towards the plane given by `towards` (an axis letter with a sign)."""
    ax = "xyz".index(towards[1]); sg = 1 if towards[0] == "+" else -1; out = []
    for q in pts: far = V(q); far[ax] = -3 * sg; to = V(q); to[ax] = 0; p, n = surface(body, far, to); out.append(p + n * lift)
    return out
class Crab(Big):
    """Mr. Snippy: a hermit crab who found an ice cream truck."""
    ANIMS = {"idle": (1.8, True), "walk": (.7, True), "spawn": (3.0, False), "snap": (1.3, False), "scoop": (.9, False), "scuttle": (.35, True), "spin": (.5, True), "stun": (1.4, True), "roar": (1.7, False), "jump": (1.6, False), "death": (4.0, False)}
    STRIDE, TEXTURE = 150, 1024
    def claw(self, h, k, col):
        """A pincer along +X that opens up and down. Returns the moving half."""
        on(h, paint(fuse(blob(.36 * k, (.28 * k, 0, 0), (1.25, .72, 1.0), 3, .08, 4)), "chitin", col, detail=1.2), paint(tube([(.45 * k, 0, -.14 * k), (.80 * k, 0, -.30 * k), (1.12 * k, 0, -.24 * k), (1.32 * k, 0, -.02 * k)], [.19 * k, .17 * k, .12 * k, .02 * k], 8), "chitin", col, detail=1.2))
        for i in range(4): on(h, paint(blob(.055 * k, ((.72 + .15 * i) * k, 0, (-.17 + .015 * i * i) * k), n=1, wonk=.2, seed=i), "bone", STUFF.bone))
        for i in range(3): on(h, paint(spike((.05 * k + .2 * k * i, 0, .30 * k - .02 * i), (-.3, 0, 1), .13 * k, .05 * k, n=5, rings=3), "bone", STUFF.bone))
        q = pivot("pincer", h); on(q, paint(tube([(-.06 * k, 0, 0), (.22 * k, 0, .15 * k), (.58 * k, 0, .15 * k), (.88 * k, 0, -.08 * k)], [.13 * k, .17 * k, .12 * k, .02 * k], 8), "chitin", tuple(c * 1.08 for c in col), detail=1.2))
        for i in range(3): on(q, paint(blob(.05 * k, ((.30 + .15 * i) * k, 0, (.02 - .02 * i) * k), n=1, wonk=.2, seed=i), "bone", STUFF.bone))
        q["at"] = (.46 * k, 0, .10 * k); return q
    def build(self):
        self.start(); red, pale, cream, pink, stripe, waffle = (.50, .20, .09), (.55, .40, .24), (.55, .51, .39), (.50, .25, .28), (.46, .11, .09), (.46, .30, .13)
        self.root = pivot("root"); self.body = pivot("body", self.root); self.van = pivot("van", self.root)
        # the truck. Its back doors are in front, that is where the tenant looks out
        top = paint(loft([(.78, .70, 1.02, 1.93), (.74, .76, 1.0, 1.98), (-.85, .76, 1.0, 1.98), (-.98, .73, 1.0, 1.92), (-1.22, .68, 1.0, 1.66), (-1.42, .64, .98, 1.12)], 24, 5), "metal", cream, stains=.4); top.name = "a truck"; self.top = top
        low = paint(loft([(.80, .74, .42, 1.03), (.76, .78, .38, 1.05), (-.98, .78, .38, 1.05), (-1.40, .72, .40, 1.05), (-1.68, .66, .42, .98), (-1.76, .52, .50, .88)], 24, 5), "metal", pink, stains=.5); on(self.van, top, low)
        on(self.van, paint(block((.10, 1.40, .10), (-1.74, 0, .52), bevel=.3), "silver", STUFF.silver), *[eyeball(.10, (-1.72, s * .42, .76), (-1, 0, .1)) for s in (1, -1)])
        on(self.van, paint(block((.03, 1.26, 1.36), (.80, 0, 1.14), bevel=.2, wonk=.01), "flat", (.06, .05, .06))); g = patch(top, [(0, y, z) for z in (1.22, 1.62) for y in (-.50, 0, .50)], "+x"); on(self.van, paint(mesh(g, [(0, 3, 4, 1), (1, 4, 5, 2)]), "metal", (.16, .22, .30)))
        for s in (1, -1):
            a = "-y" if s > 0 else "+y"; q = patch(top, [(x, 0, z) for z in (1.12, 1.62) for x in (-.62, .52)], a, .02); fr = [(0, 1, 3, 2)[::s]]; on(self.van, paint(mesh(q, fr), "flat", (.07, .06, .08)))
            on(self.van, paint(block((1.34, .22, .06), (-.05, s * .86, 1.10), bevel=.3), "wood", (.42, .27, .13)))
            for i in range(8):                                                 # the awning
                x = -.70 + i * .163; P = [(x, s * .75, 1.80), (x + .163, s * .75, 1.80), (x + .163, s * 1.16, 1.60), (x, s * 1.16, 1.60), (x + .02, s * 1.17, 1.50), (x + .143, s * 1.17, 1.50), (x, s * .75, 1.76), (x + .163, s * .75, 1.76), (x + .163, s * 1.13, 1.57), (x, s * 1.13, 1.57)]
                on(self.van, paint(mesh(P, [f[::s] for f in ((0, 3, 2, 1), (3, 4, 5, 2), (6, 7, 8, 9), (9, 8, 5, 4), (0, 6, 9, 3), (1, 2, 8, 7))]), "cloth", stripe if i % 2 else cream))
            on(self.van, paint(lettering("MR. SNIPPY", .235, .03, (-.12, s * .795, .74), (pi / 2, 0, pi if s > 0 else 0)), "flat", cream)); g = patch(top, [(x, 0, z) for z in (1.25, 1.62) for x in (-1.10, -.90)], a, .015); on(self.van, paint(mesh(g, [(0, 1, 3, 2)[::s]]), "metal", (.16, .22, .30)))
            on(self.van, eyeball(.055, (-.45, s * .74, 1.36), (0, s, 0)), eyeball(.055, (-.32, s * .74, 1.36), (0, s, 0)))                       # somebody is still in there
        self.wheels = []
        for x in (.38, -1.05):
            for s in (1, -1):
                w = pivot(f"wheel {x} {s}", self.van); self.wheels.append((w, x, s)); tyre = paint(lathe([(.14, -.10), (.27, -.11), (.31, -.06), (.31, .06), (.27, .11), (.14, .10)], 14), "leather", RUBBER); hub = paint(lathe([(0, .11), (.09, .13), (.17, .08), (.17, -.06)], 10), "metal", cream)
                for o in (tyre, hub): o.data.transform(Matrix.Rotation(-s * pi / 2, 4, "X")); on(w, o)
        self.doors = []
        for s in (1, -1):
            d = pivot(f"door {s}", self.van); self.doors.append((s, d)); o = block((.06, .70, 1.36), (.02, -s * .36, .66), bevel=.3, wonk=.02); on(d, paint(o, "metal", cream, stains=.4), paint(block((.07, .50, .40), (.03, -s * .36, .96), bevel=.2, wonk=.02), "metal", (.16, .22, .30)), paint(block((.05, .05, .24), (.07, -s * .62, .55), bevel=.3), "silver", STUFF.silver))
        self.cone = pivot("cone", self.van)                                    # the thing on the roof. It is loaded
        c = paint(lathe([(0, 0), (.10, .02), (.33, .74), (.37, .76), (.37, .86), (.30, .88)], 14), "bone", waffle, detail=1.5); on(self.cone, c)
        for i in range(7): a = i * 2 * pi / 7; on(self.cone, paint(tube([((.11 + .235 * k) * cos(a + k * 1.5), (.11 + .235 * k) * sin(a + k * 1.5), .04 + .70 * k) for k in (0, .34, .67, 1)], [.018] * 4, 4), "bone", (.32, .19, .08)))
        on(self.cone, paint(blob(.42, (0, 0, 1.06), (1, 1, .86), 3, .06, 2), "cloth", (.55, .29, .32), detail=1.3), paint(ruffle(.10, .47, .90, 8, .04, .10, .02), "cloth", (.52, .27, .30), detail=1.3), paint(blob(.29, (.02, .02, 1.45), (1, 1, .86), 3, .06, 5), "cloth", (.32, .50, .39), detail=1.3), paint(ruffle(.08, .33, 1.33, 7, .03, .08, .02), "cloth", (.30, .47, .37), detail=1.3), paint(blob(.095, (.03, .02, 1.74), n=2), "chitin", (.50, .08, .06)))
        for i in range(12): z = .1 + .8 * ((i * .37) % 1); a = i * 2.4; d = V((cos(a) * (1 - z * z) ** .5, sin(a) * (1 - z * z) ** .5, z * .86)); on(self.cone, paint(stuck(block((.08, .026, .026), bevel=.3), V((0, 0, 1.06)) + d * .425, d), "flat", ((.60, .55, .38), (.16, .34, .46), (.40, .12, .10))[i % 3]))
        # the tenant
        shell = paint(blob(.62, (.30, 0, .02), (1.0, 1.12, .70), 3, .07, 3), "chitin", red, detail=1.2, moles=4); shell.name = "b crab"; on(self.body, shell, paint(blob(.52, (.36, 0, -.18), (1.0, 1.05, .60), 3, .04, 6), "chitin", pale))
        for i, (x, y, z) in enumerate(((.05, .3, .40), (.05, -.3, .40), (.40, .42, .30), (.40, -.42, .30), (.25, 0, .46))): on(self.body, paint(spike((x, y, z), (0, y * .5, 1), .15, .075, n=6, rings=3), "bone", STUFF.bone))
        on(self.body, paint(fuse(blob(.22, (.80, 0, -.10), (.6, 1.25, .62), 2, .03)), "skin", (.14, .05, .05)), *teeth(6, .22, (.90, 0, -.005), (.05, .06, .10), arc=.10), *teeth(5, .18, (.90, 0, -.20), (.05, .06, .08), arc=.10))
        self.chew = pivot("mandibles", self.body); [on(self.chew, paint(tube([(0, s * .30, .02), (.14, s * .26, -.12), (.12, s * .08, -.22)], [.07, .065, .025], 6), "chitin", red)) for s in (1, -1)]
        self.eyes = []
        for s in (1, -1):
            q = pivot(f"eye {s}", self.body); self.eyes.append((s, q)); on(q, paint(tube([(0, 0, -.05), (.03, 0, .20), (0, 0, .40)], [.075, .055, .07], 7), "chitin", red), eyeball(.165, (.02, 0, .52), (1, 0, -.1)), paint(fuse(blob(.18, (-.012, 0, .555), (1, 1.03, .80), 2, .03)), "chitin", (.42, .16, .07)))
            q["at"] = (.48, s * .22, .36)
        for s, n, k in ((1, "L", 1.15), (-1, "R", .82)):
            up, fo = limb([.50, .48], [(.17, .19, .13), (.14, .15, .13)]); up.name, fo.name = f"arm {n}", f"forearm {n}"; paint(up, "chitin", red); paint(fo, "chitin", red); h = pivot(f"claw {n}"); q = self.claw(h, k, red); setattr(self, "pin" + n, q); self.arm(s, self.body, (.42, s * .52, -.02), (.50, .48), up, fo, h)
        self.six = []
        for s in (1, -1):
            for k in range(3):
                th, sh = limb([.62, .82], [(.12, .14, .10), (.10, .10, .018)]); n = f"{'L' if s > 0 else 'R'}{k}"; th.name, sh.name = f"leg {n}", f"tip {n}"; paint(th, "chitin", red); paint(sh, "chitin", tuple(c * .92 for c in red)); key_ = (s, k); self.six.append(key_); self.leg(key_, self.root, (.42 - .36 * k, s * .40, .62), (.62, .82), th, sh, pivot(f"toe {n}"))
    def pose(self, anim, t):
        w = 2 * pi * t; root = V((0, 0, 0)); ry = 0; bd = V((.62, 0, .82)); bp = br = by = 0; bs = 1; van = V((0, 0, .34)); vp = -.10; vr = vy = 0; door = 1; roll = 0; cs = V((1, 1, 1)); cr = cp = 0; gape = {1: .35, -1: .35}; chew = .15 * sin(w * 2); eye = {s: (.10 * sin(w + s), .12 * sin(w * 1 + s * .5)) for s in (1, -1)}; tuck = 0; cone_at = None
        H = {1: V((1.35, .98, 1.02)), -1: V((1.25, -.92, .92))}; D = {1: V((1, -.12, .10)), -1: V((1, .15, .10))}; feet = {(s, k): V((.62 - .62 * k, s * (1.28 + .10 * (k == 1)), -.14)) for s, k in self.six}; up6 = {q: V((0, q[0] * .55, 1.3)) for q in self.six}
        def snapping(f, a=.45): return max(0, a * (.5 + .5 * sin(f)))
        if anim == "idle": q = .035 * sin(w); bd.z += q; van.z += .03 * sin(w - .5); cp = .03 * sin(w - 1); gape = {1: .30 + .22 * sin(w), -1: snapping(w * 2, .6)}; H[1].z += q * 1.6; H[-1].z += .05 * sin(w + 1)
        if anim in ("walk", "scuttle"):
            for s, k in self.six:
                ph = t + (.5 if (k + (s > 0)) % 2 else 0)
                if anim == "walk": feet[s, k] += stride(ph, .75, .30)
                else: q = stride(ph, 1.0, .42); feet[s, k] += V((0, -q.x, q.z)) + V((0, 0, 0))
            a = 1 if anim == "walk" else 1.6; bd.z += .05 * abs(sin(w)) * a; van.z += .06 * abs(sin(w - .4)) * a; vr = .05 * sin(w) * a; br = -.05 * sin(w) * a; cr = .08 * sin(w - .8) * a; cp = .05 * sin(2 * w); H[1].z += .08 * sin(w); H[-1].z += .08 * sin(w + 2); gape = {1: snapping(w, .7), -1: snapping(w + 2, .7)}
            if anim == "scuttle": H = {1: V((1.15, 1.25, 1.55)), -1: V((1.05, -1.2, 1.45))}; D = {1: V((.7, .5, .7)), -1: V((.7, -.5, .7))}; van.z -= .06
        if anim == "snap":
            k = key(t, (0, 0), (.42, -1), (.54, 1), (.74, .95), (1, 0)); a, b = max(0, -k), max(0, k); H[1] = key(t, (0, tuple(H[1])), (.40, (1.12, 1.45, 1.80)), (.46, (1.10, 1.46, 1.84)), (.54, (2.02, .28, .62)), (.74, (2.0, .28, .60)), (1, tuple(H[1]))); D[1] = key(t, (0, (1, -.12, .10)), (.40, (.60, .35, .65)), (.54, (1, -.15, -.12)), (.74, (1, -.15, -.12)), (1, (1, -.12, .10))); gape[1] = key(t, (0, .35), (.36, 1.15), (.555, 1.15), (.60, -.10), (.80, -.06), (1, .35)); root.x = -.22 * a + .42 * b; bp = -.16 * a + .14 * b; vp += -.06 * a + .12 * b; by = .35 * a - .10 * b; H[-1].x += .28 * b; eye = {s: (-.2 * a + .35 * b, 0) for s in (1, -1)}; feet = {q: feet[q] - V((root.x * .0, 0, 0)) for q in feet}; chew = .4 * b
        if anim == "scoop":                                                     # the cone is a mortar
            k = key(t, (0, 0), (.36, 1), (.46, -.75), (.60, .25), (.74, -.08), (1, 0)); vp += .14 * key(t, (0, 0), (.30, 1), (.46, 1.2), (.60, .5), (1, 0)); cs = V((1 + .16 * k, 1 + .16 * k, 1 - .30 * k)); bd.z -= .12 * hump(t, .1, .8); van.z -= .16 * hump(t, .1, .55) + .06 * hump(t, .42, .7); cp = .10 * k; eye = {s: (-.12 * hump(t, .1, .9), 0) for s in (1, -1)}; gape = {1: .3 + .6 * hump(t, .3, .7), -1: .3 + .6 * hump(t, .3, .7)}
        if anim == "stun":
            bd = V((.66, 0, .60)); van = V((0, 0, .10)); vp = -.04 + .03 * cos(w); vr = .07 * sin(w); br = -.06 * sin(w); cr = .22 * sin(w - .8); cp = .14 * cos(w - .8); eye = {s: (.45 * sin(w + s * .4), .45 * cos(w + s * .25)) for s in (1, -1)}; H = {1: V((1.45, 1.05, .45 + .06 * sin(w))), -1: V((1.35, -1.0, .40 + .06 * cos(w)))}; D = {s: V((1, s * .25, -.15)) for s in (1, -1)}; gape = {1: .75, -1: .75}; chew = .3 * sin(w); feet = {q: V((feet[q].x * 1.1, feet[q].y * 1.18, -.14)) for q in feet}
        if anim == "roar":
            k = ease(t / .18) * (1 - ease((t - .84) / .16)); bp = -.30 * k; bd.z += .22 * k; van.z += .12 * k; vp -= .12 * k; cr = .20 * sin(t * 40) * k; chew = .5 * sin(t * 50) * k; eye = {s: (-.25 * k + .15 * sin(t * 44 + s) * k, .25 * s * k) for s in (1, -1)}
            H = {s: V(H[s]).lerp(V((1.05, s * 1.20, 2.15 + .10 * sin(t * 38 + s))), k) for s in (1, -1)}; D = {s: V(D[s]).lerp(V((.35, s * .15, 1)), k) for s in (1, -1)}; gape = {s: .35 + k * (.55 * (1 if sin(t * 46 + s) > 0 else -.7)) for s in (1, -1)}
        if anim == "jump":
            k = hump(t, .22, .78); d = -.34 * hump(t, 0, .25) - .36 * hump(t, .74, 1); root.z = .30 * k; bd.z += d; van.z += d * .8; vp += -.25 * k + .10 * hump(t, .7, 1); cs.z = 1 - .2 * hump(t, .74, .95); feet = {q: V((feet[q].x, feet[q].y * (1 - .15 * k), -.14 + .10 * k)) for q in feet}; H = {s: V(H[s]).lerp(V((.95, s * 1.45, 1.75)), k) for s in (1, -1)}; D = {s: V(D[s]).lerp(V((.3, s * .8, .6)), k) for s in (1, -1)}; gape = {1: .35 + .7 * k, -1: .35 + .7 * k}
        if anim == "spin": tuck = 1; ry = w; van = V((0, 0, -.06 + .03 * abs(sin(w)))); vp = 0; vr = .05 * sin(w); door = .25; cr = .30; roll = 0
        if anim == "spawn":                                                     # beep. beep. beep.
            x = -11 * (1 - span(t, .02, .34)) ** 1.5 + .25 * hump(t, .30, .42); root.x = x; roll = x / .31; o = key(t, (0, 0), (.60, 0), (.655, 1.15), (.70, .92), (.74, 1)); door = o; u = key(t, (0, 0), (.62, 0), (.72, .55), (.86, 1.12), (.93, .97), (1, 1)); tuck = 1 - min(1, u) if u < 1 else 0; sh = span(t, .40, .46) * (1 - span(t, .60, .63)); vr = .10 * sin(t * 90) * sh; van = V((0, 0, -.07 + .41 * u + .05 * abs(sin(t * 70)) * sh)); vp = -.10 * u + .10 * hump(t, .29, .40); cr = .25 * sin(t * 80) * sh + .2 * hump(t, .3, .42)
            c = hump(t, .74, 1); H = {s: V(H[s]).lerp(V((1.05, s * 1.25, 2.05)), c) for s in (1, -1)}; D = {s: V(D[s]).lerp(V((.35, s * .2, 1)), c) for s in (1, -1)}; gape = {s: .35 + c * (.6 if sin(t * 80 + s) > 0 else -.35) for s in (1, -1)}; bp = -.2 * c
        lose = {q: 0 for q in self.six}; droop = 0
        if anim == "death":
            for i, q in enumerate(self.six): lose[q] = ease(span(t, .04 + .035 * i, .12 + .035 * i))
            m = sum(lose.values()) / 6; hit_ = hump(t, .28, .40); van = V((0, 0, .34 - .41 * m + .06 * hit_)); vp = -.10 * (1 - m); vr = .22 * (lose[-1, 0] + lose[-1, 1] + lose[-1, 2] - lose[1, 0] - lose[1, 1] - lose[1, 2]) / 3 + .05 * sin(t * 60) * hit_; bd = V((.62 + .18 * m, 0, .82 - .40 * m)); droop = ease(span(t, .30, .42)); eye = {s: (.2 * sin(t * 40) * (1 - span(t, .2, .3)) + .5 * droop - .85 * hump(t, .42, .60), s * .35 * droop) for s in (1, -1)}; chew = .4 * sin(t * 60) * (1 - span(t, .2, .35))
            H[1] = key(t, (0, tuple(H[1])), (.08, (.9, 1.3, 2.0)), (.26, (1.0, 1.2, 1.7)), (.36, (1.35, 1.20, .30)), (1, (1.35, 1.22, .28))); H[-1] = key(t, (0, tuple(H[-1])), (.08, (.9, -1.2, 1.9)), (.26, (1.0, -1.1, 1.6)), (.36, (1.30, -1.05, .24)), (.74, (1.30, -1.05, .24)), (.80, (1.15, -1.05, .85)), (.86, (1.15, -1.05, .90)), (.93, (1.30, -1.08, .24)), (1, (1.30, -1.08, .22)))
            D = {1: key(t, (0, tuple(D[1])), (.08, (.3, .2, 1)), (.26, (.3, .2, 1)), (.36, (1, .3, -.05)), (1, (1, .3, 0))), -1: key(t, (0, tuple(D[-1])), (.08, (.3, -.2, 1)), (.26, (.3, -.2, 1)), (.36, (1, -.3, -.05)), (.74, (1, -.3, 0)), (.80, (.3, 0, 1)), (.86, (.3, 0, 1)), (.93, (1, -.3, 0)), (1, (1, -.3, 0)))}
            gape = {1: .35 + .6 * droop, -1: .35 + .5 * droop - .55 * (1 if .80 < t < .86 and sin(t * 200) > 0 else 0)}
            for q in self.six: f = lose[q]; feet[q] = V(feet[q]).lerp(V((feet[q].x * 1.05, q[0] * 1.62, -.10)), f); up6[q] = V(up6[q]).lerp(V((.1, q[0] * 1.0, .25)), f)
            cr = .3 * sin(t * 40) * hit_; cone_at = span(t, .42, .66)
        if tuck:
            k = ease(tuck); bd = V(bd).lerp(V((.10, 0, .92)), k); bs = 1 - .62 * k
            for s in (1, -1): H[s] = V(H[s]).lerp(V((.25, s * .25, 1.0)), k); D[s] = V(D[s]).lerp(V((1, 0, .1)), k); gape[s] *= 1 - k
            for q in self.six: feet[q] = V(feet[q]).lerp(V((.25 - .2 * q[1], q[0] * .22, .70)), k); up6[q] = V((0, q[0] * .3, .4)).lerp(up6[q], 1 - k)
        thick = 1 - .62 * ease(tuck) if tuck else 1; Rz = Matrix.Rotation(ry, 3, "Z")
        put(self.root, root, (0, 0, ry)); put(self.body, bd, (br, bp, by), bs); put(self.van, van, (vr, vp, vy)); put(self.chew, (.66, 0, -.02), (0, chew, 0))
        for p, x, s in self.wheels: put(p, (x, s * .72, .37), (0, roll, 0))
        for s, d in self.doors: put(d, (.78, s * .73, .46), (0, 0, s * (2.95 * door)))
        for s, q in self.eyes: put(q, q["at"], (eye[s][1] - s * .16, eye[s][0], 0))
        base = V((-.30, 0, 1.95))
        if cone_at:                                                             # up it goes, over, and lands on his head. Point up, like a party hat
            k = cone_at; m = ease(k); a = V((1.02, 0, 2.52 - .12 * 0)); at = base.lerp(V((1.26, 0, 2.60)), m) + V((0, 0, 1.0 * sin(k * pi))); splash = hump(t, .655, .78); put(self.cone, at - V((0, 0, .22 * splash)), (0, pi * m, 0), (1 + .15 * splash, 1 + .15 * splash, 1 - .18 * splash))
        else: put(self.cone, base, (cr, .10 + cp, 0), tuple(cs))
        hands = {s: Rz @ V(H[s]) + root for s in (1, -1)}; F = {q: Rz @ V(feet[q]) + root for q in feet}
        if anim not in ("spawn", "jump"): F = {q: F[q] - V((root.x, 0, 0)) for q in F}
        self.limbs(hands, F, elbow={s: Rz @ V((.9 if not tuck else .2, s * 1.0, .5 if not tuck else .1)) for s in (1, -1)}, knee={q: Rz @ up6[q] for q in up6}, dirs={s: Rz @ V(D[s]) for s in (1, -1)}, thick=thick)
        for s, n in ((1, "L"), (-1, "R")): self.A[s][5].scale = (thick,) * 3; q = getattr(self, "pin" + n); put(q, q["at"], (0, -gape[s], 0))


class Brain(Big):
    """The Head of Security: a general of whom only the brain is left. It drives a tank with legs."""
    ANIMS = {"idle": (1.8, True), "walk": (1.0, True), "spawn": (2.4, False), "laser": (2.6, False), "rockets": (1.7, False), "stomp": (1.1, False), "think": (1.9, False), "stun": (1.4, True), "roar": (1.7, False), "jump": (1.6, False), "death": (4.0, False)}
    STRIDE, TEXTURE = 210, 1024
    BEAM = 7.4
    def build(self):
        self.start(); olive, dark, sand, pink, fold, red = (.23, .28, .17), (.15, .18, .12), (.50, .45, .30), (.58, .31, .31), (.36, .14, .17), (.47, .10, .07)
        self.root = pivot("root"); self.hull = pivot("hull", self.root)
        h = paint(loft([(-.92, .40, -.22, .24), (-.80, .60, -.34, .36), (-.30, .74, -.42, .44), (.40, .74, -.42, .44), (.72, .62, -.34, .36), (.92, .42, -.20, .20)], 24, 4), "metal", olive, stains=.5); h.name = "a hull"; on(self.hull, h)
        on(self.hull, paint(lathe([(.50, -.06), (.70, -.05), (.72, .06), (.66, .13), (.60, .12), (.58, .03)], 22), "metal", dark), paint(lathe([(.62, .05), (.35, .08), (0, .09)], 18), "eye", (.35, .85, .25), glow=(.55, 1, .35)))
        for o in list(self.hull.children)[-2:]: o.location = (0, 0, .44)
        for i in range(10): a = i * 2 * pi / 10; on(self.hull, paint(stuck(dot(.035, .025, 6), V((.72 * cos(a), .72 * sin(a), .44)), V((cos(a), sin(a), .1))), "metal", STUFF.iron))
        for y, col in ((-.34, sand), (-.17, (.10, .10, .10)), (0, sand), (.17, (.10, .10, .10)), (.34, sand)):                                # hazard stripes on the bumper
            on(self.hull, paint(block((.10, .165, .20), (.93, y, -.02), bevel=.15, wonk=.02), "metal", col))
        for s in (1, -1):
            on(self.hull, paint(lathe([(0, 0), (.13, 0), (.14, .07), (.10, .09)], 12), "metal", dark), eyeball(.095, (.80, s * .44, .19), (1, s * .3, .1))); q = list(self.hull.children)[-2]; q.data.transform(Matrix.Rotation(pi / 2, 4, "Y")); q.location = (.72, s * .44, .19)
            p, n = surface(h, (-.1, s * 3, .05), (-.1, 0, .05)); on(self.hull, paint(lettering("52", .42, .03, (-.38, s * .755, .02), (pi / 2, 0, pi if s > 0 else 0)), "flat", sand))
            on(self.hull, paint(tube([(-.80, s * .28, .1), (-1.08, s * .30, .14), (-1.14, s * .31, .42), (-1.13, s * .31, .74)], [.09, .09, .085, .10], 8), "metal", STUFF.iron), paint(tube([(-1.13, s * .31, .735), (-1.13, s * .31, .755)], [.075, .07], 8), "flat", (.04, .04, .04)))
            on(self.hull, paint(blob(.30, (.02, s * .52, -.40), (1.1, .8, .7), 2, .02), "metal", dark))
        for i, c in enumerate(((.45, .10, .08), (.12, .20, .42), (.42, .32, .10))): on(self.hull, paint(block((.05, .09, .10), (.885, -.20 + .13 * i, .27), (0, -.55, 0), .2, .03), "cloth", c), paint(blob(.055, (.925, -.20 + .13 * i, .19), (.5, 1, 1), 1), "gold", STUFF.gold))
        on(self.hull, paint(tube([(-.78, -.52, .30), (-1.02, -.62, .85), (-1.40, -.72, 1.42)], [.03, .022, .012], 5), "metal", STUFF.iron), paint(mesh([(-1.20, -.665, 1.12), (-1.39, -.715, 1.41), (-1.72, -.74, 1.10), (-1.22, -.69, 1.12), (-1.41, -.74, 1.41), (-1.72, -.75, 1.10)], [(0, 1, 2), (5, 4, 3), (0, 2, 5, 3), (1, 4, 5, 2), (0, 3, 4, 1)]), "cloth", red))
        # the general himself. Origin = where he sits
        self.brain = pivot("brain"); b = fuse(blob(.60, (.02, 0, .40), (1.08, .98, .82), 3, .05, 4)); paint(b, "skin", tuple(c * .86 for c in pink), detail=1.4, moles=0); b.name = "b brain"; self.body = b; on(self.brain, b)
        self.folds = []
        def crawl(yaw, up, turn, n, r0):                                        # one fold of the brain
            pts = []; a, e, d = yaw, up, turn
            for i in range(n):
                q, m = surface(b, V((.02, 0, .40)) + V((cos(a) * cos(e), sin(a) * cos(e), sin(e))) * 3, (.02, 0, .40)); pts.append(q - m * r0 * .10); d += .75 * sin(i * .9 + turn); a += .19 * cos(d) / max(.35, cos(e)); e = min(.66 if abs(a - pi) > .9 else .5, max(-.35, e + .19 * sin(d)))
            self.folds.append(on(self.brain, paint(tube(pts, [r0 * .5] + [r0] * (n - 2) + [r0 * .5], 7), "skin", tuple(c * v for c, v in zip(pink, (1.12, 1.1, 1.1))), detail=1.3, moles=0)))
        for i in range(19): a = .95 + (i / 19) * 4.4; crawl(a, -.15 + .75 * ((i * .618) % 1), i * 1.3, 9, .08)
        on(self.brain, paint(tube([surface(b, V((.02, 0, .4)) + V((-cos(a), 0, sin(a))) * 3, (.02, 0, .4))[0] for a in (.0, .3, .55)], [.05] * 3, 6), "skin", fold))
        self.lids = []
        for s in (1, -1):
            r1 = .185 if s > 0 else .155; e = V((.52, s * .21, .43)); on(self.brain, paint(fuse(blob(r1 * 1.15, e - V((.05, 0, 0)), (.7, 1, 1), 2, .02)), "skin", fold), eyeball(r1, e, (1, s * .06, -.12)))
            l = pivot(f"lid {s}", self.brain); self.lids.append((s, l, e, r1)); on(l, paint(fuse(blob(r1 * 1.09, (-.012, 0, .035), (1, 1.03, .72), 2, .02)), "skin", tuple(c * .86 for c in pink))); on(l, paint(tube([(r1 * .92, -s * r1 * .9, .07), (r1 * 1.08, 0, .13), (r1 * .7, s * r1 * 1.1, .22)], [.030, .05, .025], 6), "hair", (.50, .49, .45)))
        on(self.brain, paint(fuse(blob(.17, (.52, 0, .10), (.7, 1.25, .55), 2, .02)), "skin", (.12, .04, .05)), *teeth(5, .15, (.615, 0, .115), (.045, .06, .07), arc=.07))
        for s in (1, -1): on(self.brain, paint(tube([(.62, s * .02, .215), (.66, s * .15, .205), (.60, s * .30, .17), (.52, s * .40, .25)], [.05, .075, .06, .02], 7), "hair", (.52, .51, .47)))      # a moustache with a rank of its own
        self.jaw = pivot("jaw", self.brain); on(self.jaw, paint(fuse(blob(.19, (.05, 0, -.02), (.85, 1.2, .50), 2, .04)), "skin", pink, moles=0), *teeth(4, .12, (.17, 0, .055), (.04, .05, .06), arc=.05))
        C = [paint(lathe([(.40, 0), (.43, .10), (.43, .15)], 20), "cloth", red), paint(lathe([(.43, .14), (.58, .26), (.62, .33), (.58, .37), (.30, .42), (0, .43)], 20), "cloth", (.20, .24, .14), stains=.4), paint(loop([(.435 * cos(i * pi / 10), .435 * sin(i * pi / 10), .145) for i in range(20)], .022, 5), "gold", STUFF.gold)]
        P = [(cos(a) * r, sin(a) * r * .98, z) for r, z in ((.42, .055), (.64, -.03), (.63, -.06), (.41, .02)) for a in [(-1.05 + 2.1 * i / 10) for i in range(11)]]; C.append(paint(mesh(P, [(k * 11 + i, ((k + 1) % 4) * 11 + i, ((k + 1) % 4) * 11 + i + 1, k * 11 + i + 1) for k in range(4) for i in range(10)] + [(0, 11, 22, 33)[::-1], (10, 21, 32, 43)]), "leather", (.09, .09, .10)))
        C += [paint(fuse(blob(.085, (.545, 0, .245), (.5, 1, 1), 2, .02)), "bone", STUFF.bone), paint(fuse(blob(.05, (.545, 0, .175), (.6, 1, .8), 1)), "bone", STUFF.bone)] + [paint(fuse(blob(.022, (.588, s * .032, .25), n=1)), "flat", (.05, .05, .05)) for s in (1, -1)] + [paint(tube([(.545, s * .07, .20), (.52, s * .19, .25), (.47, s * .27, .29)], [.03, .035, .01], 5), "gold", STUFF.gold) for s in (1, -1)]
        self.cap = wear("officer's cap", C); on(self.brain, self.cap); self.cap_on = None
        # left arm: the laser. Right arm: post
        self.gun = pivot("gun", self.hull); g = [paint(blob(.27, (0, 0, 0), (1.1, .9, 1), 2, .02), "metal", dark), *[fuse_x(paint(o, m, c)) for o, m, c in ((lathe([(.17, -.35), (.20, -.30), (.20, .28), (.15, .34)], 12), "metal", olive), (lathe([(.11, .30), (.11, .95), (.16, 1.0), (.20, 1.16), (.17, 1.22), (.12, 1.16)], 12), "metal", STUFF.iron), (lathe([(.155, .50), (.17, .54), (.155, .58)], 12), "silver", STUFF.silver), (lathe([(.155, .70), (.17, .74), (.155, .78)], 12), "silver", STUFF.silver))]]
        on(self.gun, g, paint(blob(.135, (1.17, 0, 0), (.6, 1, 1), 2, .02), "eye", (1, .16, .08), glow=(1, .35, .2)), paint(tube([(-.25, .10, .12), (-.22, .20, .26), (-.08, .25, .33), (.10, .23, .31), (.28, .17, .24), (.42, .08, .14)], [.03] * 6, 6), "leather", red))
        self.beam = pivot("beam", self.gun); on(self.beam, paint(tube([(0, 0, 0), (.3, 0, 0), (1, 0, 0)], [.9, 1.0, 1.0], 8), "eye", (1, .22, .10), glow=(1, .45, .25)), paint(tube([(0, 0, 0), (1.004, 0, 0)], [.45, .45], 6), "eye", (1, .9, .7), glow=(1, 1, .9)))
        self.pod = pivot("pod", self.hull); on(self.pod, paint(blob(.25, (0, .04, 0), (1, .9, 1), 2, .02), "metal", dark), paint(block((.92, .56, .62), (.10, -.34, .10), bevel=.12, wonk=.02), "metal", olive, stains=.4), paint(block((.10, .62, .68), (.50, -.34, .10), bevel=.2, wonk=.02), "metal", dark))
        for y in (-.18, -.50):
            for z in (-.06, .26): on(self.pod, fuse_x(paint(lathe([(.13, 0), (.15, .02), (.12, .06), (.11, .02)], 10), "metal", STUFF.iron), (.54, y, z)), fuse_x(paint(lathe([(.105, 0), (.09, .08), (0, .20)], 10), "chitin", red), (.54, y, z)))
        on(self.pod, paint(lettering("MAIL", .22, .025, (.06, -.63, .10), (pi / 2, 0, 0)), "flat", sand))
        for s, n in ((1, "L"), (-1, "R")):
            th, sh = limb([.86, .92], [(.17, .19, .13), (.13, .145, .10)]); th.name, sh.name = f"thigh {n}", f"shin {n}"; paint(th, "metal", olive, stains=.4); paint(sh, "metal", STUFF.iron, stains=.4); f = pivot(f"foot {n}")
            on(f, paint(blob(.17, (0, 0, .16), n=2, wonk=.02), "metal", dark), *[paint(tube([(0, 0, .15), (cos(a) * .26, sin(a) * .26, .13), (cos(a) * .50, sin(a) * .50, .04)], [.12, .12, .045], 7), "metal", olive) for a in (-.5, .5, pi)]); self.leg(s, self.hull, (.02, s * .52, -.44), (.86, .92), th, sh, f)
            k = pivot(f"knee {n}"); on(k, paint(blob(.20, n=2, wonk=.02), "metal", dark)); setattr(self, "knee" + n, k)
    def pose(self, anim, t):
        w = 2 * pi * t; root = V((0, 0, 0)); hz = 1.86; hp = hr = hy = 0; hx = 0; b = V((0, 0, .50)); bp = br = by = 0; bs = 1; jaw = .12; lid = {1: .0, -1: .0}; gun = [0, .10, 0]; pod = [0, -.05, 0]; beam = 0; kick = 0; feet = {s: V((.05, s * .60, 0)) for s in (1, -1)}; fr = {}; free = None; cap = 0; low = 0
        if anim == "idle": hz += .03 * sin(w); b.z += .02 * sin(w - .7); bp = .04 * sin(w - .7); bs = 1 + .02 * sin(w * 2); by = .16 * sin(w); gun[1] += .06 * sin(w + 1); pod[1] += .05 * sin(w + 2); jaw += .06 * sin(w)
        if anim == "walk":
            for s in (1, -1): ph = t + (0 if s > 0 else .5); feet[s] += stride(ph, 1.05, .42); fr[s] = (0, .5 * sin((ph % 1 - .5) * 2 * pi) if ph % 1 > .5 else 0, 0)
            hz += -.06 + .07 * cos(2 * w); hr = .06 * sin(w); hp = .03 * cos(2 * w); b.z += .035 * cos(2 * w - 1.2); br = -.10 * sin(w - .4); bp = .05 * cos(2 * w - 1); gun[1] += .07 * cos(2 * w - 1); pod[1] += .07 * cos(2 * w - 1.3)
        if anim == "laser":                                                     # t .35 to .88 it burns
            c = key(t, (0, 0), (.20, 1), (.90, 1), (1, 0)); on_ = span(t, .335, .37) * (1 - span(t, .87, .90)); gun = [0, .10 + .125 * c + .03 * sin(t * 90) * span(t, .15, .33) * (1 - on_), -.13 * c]; beam = on_; hp = -.05 * on_ + .012 * sin(t * 150) * on_; kick = .14 * on_ + .02 * sin(t * 170) * on_; hz -= .12 * c; bp = .10 * c; jaw = .12 + .7 * on_; feet[1] += V((.22, .06, 0)) * c; feet[-1] += V((-.20, -.06, 0)) * c; lid = {1: -.2 * c, -1: .5 * c}
        if anim == "rockets":
            c = key(t, (0, 0), (.20, 1), (.85, 1), (1, 0)); pod[1] = -.05 - .95 * c; hz -= .10 * c; bp = -.25 * c; jaw = .12 + .5 * c
            for i in range(4): k = hump(t, .28 + i * .14, .28 + i * .14 + .13); pod[1] += .16 * k; hp -= .05 * k; hz -= .05 * k; b.z += .04 * k
        if anim == "stomp":
            k = key(t, (0, 0), (.40, 1), (.48, 1), (.575, 0), (1, 0)); feet[-1] += V((.42 * key(t, (0, 0), (.40, 1), (.80, 1), (1, 0)), .06 * k, .95 * k)); fr[-1] = (0, -.5 * k, 0); hr = .20 * k; hy = 0; hx = .12 * key(t, (0, 0), (.45, -.6), (.60, 1), (.80, 1), (1, 0)); hz += .10 * k - .30 * hump(t, .55, .95); hp = -.10 * k + .10 * hump(t, .55, .95); b.z += .22 * hump(t, .60, .90); jaw = .12 + .7 * hump(t, .5, 1); gun[1] -= .3 * k; pod[1] += .3 * hump(t, .57, .9)
        if anim == "think":                                                     # so hard that it hurts. You.
            c = key(t, (0, 0), (.15, 1), (.92, 1), (1, 0)); p1, p2 = hump(t, .12, .50), hump(t, .52, .90); q = max(p1, p2); bs = 1 + .30 * ease(q) + .02 * sin(t * 120) * q; b.z += .10 * c; bp = -.10 * c; lid = {s: .65 * q for s in (1, -1)}; jaw = .1 + .25 * q + (.5 if .47 < t < .54 or .88 < t < .93 else 0); hz -= .16 * c; gun[1] += .35 * c; pod[1] += .35 * c; hr = .012 * sin(t * 140) * q
        if anim == "stun": hr = .13 * sin(w); hp = .08 + .06 * cos(w); hz -= .22; br = -.22 * sin(w - .6); bp = .16 * cos(w - .6); lid = {1: .55, -1: .15 + .2 * sin(w)}; jaw = .55; gun[1] = .55 + .08 * sin(w); pod[1] = .45 + .08 * cos(w); feet = {s: V((.05 + s * .10, s * .72, 0)) for s in (1, -1)}
        if anim == "roar":
            k = ease(t / .18) * (1 - ease((t - .84) / .16)); hp = -.22 * k; hz += .14 * k; b.z += .12 * k + .03 * sin(t * 60) * k; bs = 1 + .12 * k; bp = -.12 * k; jaw = .12 + .85 * k; gun[1] -= (.75 + .10 * sin(t * 38)) * k; pod[1] -= (.70 + .10 * sin(t * 38 + 1)) * k; lid = {s: -.35 * k for s in (1, -1)}
        if anim == "jump":
            k = hump(t, .22, .78); root.z = .3 * k; hz += -.45 * hump(t, 0, .25) - .50 * hump(t, .74, 1) + .1 * k; hp = .12 * hump(t, 0, .25) - .15 * k; b.z += .16 * hump(t, .70, .95); feet = {s: feet[s] + V((-.12 * k, 0, .28 * k)) for s in feet}; jaw = .12 + .6 * k; gun[1] -= .4 * k; pod[1] -= .4 * k
        if anim == "spawn":                                                     # dropped from very high. Then the periscope: hello
            z = 26 * (1 - span(t, 0, .34)) ** 1.0; root.z = z if t < .34 else 0; k = hump(t, .34, .60); q = boing(t, .34, .75, 2); hz += -.75 * k if t >= .34 else .10; feet = {s: feet[s] + V((0, s * .20 * k, 0)) for s in feet}; b.z = key(t, (0, -.30), (.52, -.30), (.62, -.10), (.74, -.10), (.83, .66), (.90, .46), (1, .50)); by = key(t, (0, 0), (.60, 0), (.65, .7), (.70, -.7), (.76, 0)); bs = .72 + .28 * ease(span(t, .74, .84)); jaw = .12 + .8 * hump(t, .78, 1); gun[1] = .10 + .5 * k; pod[1] = -.05 + .5 * k; lid = {s: .5 * (1 - span(t, .76, .84)) for s in (1, -1)}
        if anim == "death":
            f = ease(span(t, .05, .28)); shake = sin(t * 150) * (1 - span(t, .22, .30)); hz = 1.86 - 1.36 * f; hr = .16 * f + .03 * shake; hp = .05 * f + .03 * shake; hx = -.10 * f; feet = {s: V((.05 + .25 * f, s * (.60 + .42 * f), 0)) for s in (1, -1)}; gun[1] = .10 + .42 * f - .3 * hump(t, .1, .2); pod[1] = -.05 + .40 * f - .3 * hump(t, .12, .24); jaw = .12 + .8 * span(t, .05, .12); low = f; cap = span(t, .27, .52)
            if t > .30:                                                         # everybody out. That is him
                a, c = V((0, 0, .95)), V((1.55, 0, -.04)); k = span(t, .30, .46); free = a.lerp(c, k) + V((0, 0, 4 * 1.5 * k * (1 - k))); fs = 1; fp = 2 * pi * k; hop = 0
                for i in range(3):
                    u = span(t, .50 + i * .10, .59 + i * .10); free.x += .42 * u; hop = max(hop, sin(u * pi)); fs = fs if u in (0, 1) else 1
                free.z += .42 * hop; q = hump(t, .455, .50); fz = 1 - .28 * q - .16 * (1 - hop) * (1 if .49 < t < .80 else 0) * abs(sin((t - .5) * 10 * pi)); sw = key(t, (0, 1), (.83, 1), (.93, 1.55), (.945, 1.5), (.955, .01), (1, .01)); jit = .03 * sin(t * 260) * span(t, .84, .93); jaw = .3 + .6 * hop + .5 * span(t, .84, .92); lid = {s: -.4 * span(t, .84, .90) for s in (1, -1)}; free.z += -.04 * 0
                M = Matrix.LocRotScale(free + V((jit, 0, .03)), Euler((0, fp, .5 * sin((t - .5) * 20) * span(t, .5, .55) * (1 - span(t, .8, .84)))), V((sw * fz ** .5,) * 3))
        put(self.root, root); put(self.hull, (hx, 0, hz), (hr, hp, hy)); put(self.gun, (.05 - kick, .98, .06), tuple(gun)); put(self.pod, (.0, -.86, .10), tuple(pod))
        put(self.beam, (1.24, 0, 0), (0, 0, 0), (max(.001, self.BEAM * beam), max(.001, .11 * beam * (1 + .18 * sin(t * 260))), max(.001, .11 * beam * (1 + .18 * sin(t * 260)))))
        bpy.context.view_layer.update(); H = self.hull.matrix_world
        setm(self.brain, M if free is not None else H @ Matrix.LocRotScale(b, Euler((br, bp, by)), V((bs,) * 3)))
        put(self.jaw, (.44, 0, .02), (0, .85 * jaw, 0))
        for s, l, e, r1 in self.lids: put(l, e, (0, lid[s] + .02, 0))
        self.limbs(None, {s: feet[s] + V((0, 0, root.z)) for s in feet}, knee={s: V((-1.2, s * (.10 + .9 * low), -.1 + .5 * low)) for s in (1, -1)}, foot_rot=fr)
        for s, n in ((1, "L"), (-1, "R")):
            body, at, (l1, l2), *_ = self.L[s]; a, c = body.matrix_world @ at, feet[s] + V((0, 0, root.z + .14)); put(getattr(self, "knee" + n), bend(a, c, l1, l2, a + V((-1.2, s * (.10 + .9 * low), -.1 + .5 * low))))
        if self.cap_on is None: bpy.context.view_layer.update(); settle(self.cap, [self.body] + self.folds, self.brain.matrix_world @ V((-.04, .03, 2)), (.10, -.10)); self.cap_on = self.cap[0].matrix_basis.copy()
        for o in self.cap: o.matrix_basis = self.cap_on; o["loose"] = 0.0; o["hidden"] = int(anim == "spawn" and t < .82)
        if cap: fly(self.cap, Matrix.LocRotScale(V((-.1, .1, 1.95)), Quaternion((1, 0, 0), .1), None), (-1.4, 2.0, .07), cap, 2.6, 2.0, (0, 1, 0))
def fuse_x(o, at=(0, 0, 0)):
    """A lathe laid along +X at a place."""
    o.data.transform(Matrix.Translation(at) @ Matrix.Rotation(pi / 2, 4, "Y")); return o


def carve(body, y0, y1, low, high, lift, cols=20, rows=4):
    """A shape cut into the front of a round body: between low(y) and high(y), lying on the surface."""
    P, F = [], []
    for i in range(cols + 1):
        y = y0 + (y1 - y0) * i / cols; a, b = low(y), high(y)
        for j in range(rows + 1): z = a + (b - a) * j / rows; p, n = surface(body, (4, y, z), (0, y * .55, z * .7)); P.append(p + n * lift)
    for i in range(cols):
        for j in range(rows): a = i * (rows + 1) + j; F.append((a, a + rows + 1, a + rows + 2, a + 1))
    return mesh(P, F)
def leaf(L, w, bow=.25):
    """A leaf along +X with a fold, seen from both sides."""
    P = [(0, 0, 0), (.25 * L, w * .8, .10 * w), (.5 * L, w * .72, .12 * w), (.62 * L, w, .16 * w), (L, 0, -bow * L * .4), (.62 * L, -w, .16 * w), (.5 * L, -w * .72, .12 * w), (.25 * L, -w * .8, .10 * w), (.5 * L, 0, bow * L * .35)]
    F = [(0, 8, 1), (1, 8, 2), (2, 8, 3), (3, 8, 4), (4, 8, 5), (5, 8, 6), (6, 8, 7), (7, 8, 0)]; n = len(P); return mesh(P + [(x, y, z - .02) for x, y, z in P], [f[::-1] for f in F] + [tuple(i + n for i in f) for f in F])
class Pumpkin(Big):
    """The Great Gourdon: grew too big for the county fair, and too angry."""
    ANIMS = {"idle": (1.8, True), "walk": (.9, True), "spawn": (2.7, False), "spit": (1.1, False), "roots": (1.6, False), "whip": (1.5, False), "mines": (1.2, False), "roll": (.55, True), "stun": (1.4, True), "roar": (1.7, False), "jump": (1.6, False), "death": (4.0, False)}
    STRIDE, TEXTURE, WHIP = 170, 1024, .60
    def build(self):
        self.start(); orange, vine, leafc, blue = (.52, .24, .055), (.20, .27, .10), (.22, .31, .11), (.12, .20, .42)
        self.root = pivot("root"); self.body = pivot("gourd", self.root); N, R = 60, [(-.86, .30), (-.93, .55), (-.84, .86), (-.60, 1.10), (-.25, 1.22), (.10, 1.23), (.42, 1.13), (.68, .93), (.80, .72), (.84, .52)]
        rib = lambda a: 1 - .085 * (1 - abs(cos(a * 5)) ** .55); P, F = [], []
        for z, q in R:
            for i in range(N): a = i * 2 * pi / N; k = q * rib(a); P.append((k * cos(a), k * sin(a), z * (1 - .03 * (1 - rib(a)) * 10)))
        for j in range(len(R) - 1):
            for i in range(N): F.append((j * N + i, j * N + (i + 1) % N, (j + 1) * N + (i + 1) % N, (j + 1) * N + i))
        F.append(tuple(reversed(range(N)))); g = paint(mesh(P, F), "skin", orange, detail=1.3, moles=6, stains=.45); g.name = "a gourd"; self.gourd = g; on(self.body, g)
        on(self.body, paint(lathe([(.54, .80), (.40, .60), (0, .50)][::-1], 20), "eye", (1, .55, .10), glow=(1, .80, .25)))                                 # the light inside
        rim, fire = dict(mat="skin", col=(.20, .085, .02)), dict(glow=(1, .86, .30))
        def hole(y0, y1, low0, high0, cols, rows=4):
            k = 1.2; y0, y1 = y0 * k, y1 * k; low, high = (lambda y: low0(y / k) * k + .13), (lambda y: high0(y / k) * k + .13); on(self.body, paint(carve(g, y0 - .045, y1 + .045, lambda y: low(min(y1, max(y0, y))) - .045, lambda y: high(min(y1, max(y0, y))) + .045, .012, cols, rows), "skin", (.20, .085, .02)), paint(carve(g, y0, y1, low, high, .034, cols, rows), "eye", (1, .56, .10), **fire))
        for s in (1, -1):
            f = lambda k: (lambda y: k(abs(y))); hole(min(s * .17, s * .72), max(s * .17, s * .72), f(lambda y: .16 + .12 * (y - .17)), f(lambda y: .20 + .72 * (y - .17) if y < .60 else .51 - 2.4 * (y - .60)), 10)
        hole(-.12, .12, lambda y: -.02, lambda y: .11 - abs(y) * 1.0, 6, 2)
        mid = lambda y: -.42 + .50 * y * y; th = lambda y: .22 * max(0.02, 1 - (y / .86) ** 2) ** .6; tooth = lambda y, o: .13 * (1 if (y * 5.2 + o) % 1 < .46 else 0) * (1 if abs(y) < .72 else 0)
        hole(-.84, .84, lambda y: mid(y) - th(y) + tooth(y, .35), lambda y: mid(y) + th(y) * .8 - tooth(y, .80), 44)
        # first prize
        ro = [paint(q, "cloth", c) for q, c in ((ruffle(.10, .27, 0, 10, .035, .04), blue), (ruffle(.06, .20, .045, 8, .03, .04), tuple(c * 1.35 for c in blue)), (lathe([(.15, .03), (.15, .10), (.12, .115), (0, .12)], 14), (.62, .58, .46)))]
        for o in ro: o.data.transform(Matrix.Rotation(pi / 2, 4, "Y"))
        for s in (1, -1): ro.append(paint(mesh([(-.02, s * .02, -.08), (-.02, s * .16, -.10), (.02, s * .30, -.62), (.03, s * .17, -.56), (.02, s * .08, -.66), (-.05, s * .02, -.08), (-.05, s * .16, -.10), (-.01, s * .30, -.62), (.0, s * .17, -.56), (-.01, s * .08, -.66)], [q[::s] for q in ((0, 4, 3), (0, 3, 1), (1, 3, 2), (5, 8, 9), (5, 6, 8), (6, 7, 8), (0, 5, 9, 4), (1, 2, 7, 6))]), "cloth", blue))
        ro.append(paint(lettering("1ST", .15, .02, (.125, 0, 0)), "flat", blue)); p, n = surface(g, V((cos(-1.16), sin(-1.16), .16)) * 4, (0, 0, .30)); M = Matrix.Translation(p + n * .05) @ Matrix.Rotation(-1.16, 4, "Z") @ Matrix.Rotation(-.20, 4, "Y")
        for o in ro: fuse(o); o.data.transform(M); on(self.body, o)
        # the lid
        self.lid = pivot("lid", self.body); P, F = [], []; R2 = [(-.10, .50), (-.02, .60), (.06, .50), (.12, .28), (.10, .10)]
        for z, q in R2:
            for i in range(N): a = i * 2 * pi / N; k = q * rib(a) * (1 + .06 * cos(a * 10) * (z < 0)); P.append((k * cos(a), k * sin(a), z))
        for j in range(len(R2) - 1):
            for i in range(N): F.append((j * N + i, j * N + (i + 1) % N, (j + 1) * N + (i + 1) % N, (j + 1) * N + i))
        F += [tuple(reversed(range(N))), tuple(range(len(P) - N, len(P)))]; on(self.lid, paint(mesh(P, F), "skin", orange, detail=1.3, stains=.4), paint(tube([(0, 0, .02), (.02, 0, .22), (.10, .02, .42), (.27, .05, .55)], [.20, .13, .12, .15], 9), "wood", (.27, .29, .12), detail=1.4))
        for i, (a, L) in enumerate(((.5, .62), (2.4, .70), (3.9, .62), (5.3, .55))): o = leaf(L, .22); o.data.transform(Matrix.Rotation(a, 4, "Z") @ Matrix.Translation((.10, 0, .16)) @ Matrix.Rotation(-.12 + .1 * (i % 2), 4, "Y")); on(self.lid, paint(o, "skin", leafc, detail=1.2))
        on(self.lid, paint(tube([(.10 + (.10 + .012 * i) * cos(i * .9 + 2), -.20 - .030 * i, .22 + .02 * i + (.10 + .004 * i) * sin(i * .9 + 2)) for i in range(14)], [.032] * 10 + [.026, .022, .018, .010], 5), "skin", vine))
        thorn = lambda o, pts: [on(o, paint(spike(p, d, .13, .05, n=5, rings=3), "bone", (.44, .42, .24))) for p, d in pts]
        for s, n in ((1, "L"), (-1, "R")):
            up, fo = limb([.66, .66], [(.17, .13, .13), (.13, .12, .11)]); up.name, fo.name = f"arm {n}", f"forearm {n}"; paint(up, "skin", vine, detail=1.3); paint(fo, "skin", vine, detail=1.3); h = pivot(f"hand {n}")
            on(h, hand(.20, leafc, side=-s, claw=(.44, .42, .24)), *[paint(o, "skin", leafc) for o in [leaf(.42, .16)]]); q = list(h.children)[-1]; q.data.transform(Matrix.Translation((.02, 0, .10)) @ Matrix.Rotation(-.7, 4, "Y") @ Matrix.Rotation(pi, 4, "Z")); self.arm(s, self.body, (.10, s * 1.02, .12), (.66, .66), up, fo, h)
            th, sh = limb([.50, .46], [(.20, .16, .15), (.15, .14, .17)]); th.name, sh.name = f"thigh {n}", f"shin {n}"; paint(th, "skin", vine, detail=1.3); paint(sh, "skin", vine, detail=1.3); f = pivot(f"foot {n}")
            on(f, paint(blob(.20, (0, 0, .15), (1.1, 1, .9), 2, .05), "skin", vine), *[paint(tube([(0, 0, .13), (cos(a) * .28, sin(a) * .28, .12), (cos(a) * .46, sin(a) * .46, .10), (cos(a + .2) * .60, sin(a + .2) * .60, .02)], [.12, .10, .07, .015], 6), "skin", vine) for a in (-.6, .15, .8, 2.6, -2.4)]); self.leg(s, self.body, (-.02, s * .46, -.72), (.50, .46), th, sh, f)
        self.whip = limb([self.WHIP] * 7, [(.10, .095, .09), (.09, .085, .08), (.08, .075, .07), (.07, .065, .06), (.06, .055, .05), (.05, .045, .04), (.04, .03, .008)], 7)
        for i, o in enumerate(self.whip): o.name = f"whip {i}"; paint(o, "skin", vine, detail=1.2); q = [on(o, paint(spike((.12 + .22 * k, 0, 0), (.2, cos(k * 2 + i), sin(k * 2 + i)), .19 - .012 * i, .05, n=5, rings=3), "bone", (.44, .42, .24))) for k in range(2)]
    def pose(self, anim, t):
        w = 2 * pi * t; root = V((0, 0, 0)); bz = 1.80; bx = 0; bp = br = by = 0; sq = 1; big = 1; lid = 0; lz = 0; tuck = 0; limbs = 1; feet = {s: V((.04, s * .56, 0)) for s in (1, -1)}; fr = {}; roll = 0; lidfree = None
        H = {1: V((.62, 1.50, 1.18)), -1: V((.62, -1.50, 1.22))}; D = {1: V((1, -.3, -.35)), -1: V((1, .3, -.25))}
        wa = lambda i: (-2.55 + .22 * i + .10 * sin(w - i * .7), None); whip = None                                      # how the whip lies: angle for each piece
        if anim == "idle": k = sin(w); bz += .035 * k; sq = 1 + .022 * sin(w - .5); br = .02 * sin(w * .5 * 2); lid = .05 + .05 * sin(w * 2); H[1].z += .06 * sin(w - .6); H[-1].z += .06 * sin(w - .9)
        if anim == "walk":
            for s in (1, -1): ph = t + (0 if s > 0 else .5); feet[s] += stride(ph, .85, .30); fr[s] = (0, .5 * sin((ph % 1 - .5) * 2 * pi) if ph % 1 > .5 else 0, 0)
            bz += -.04 + .07 * cos(2 * w); sq = 1 + .04 * cos(2 * w - .8); br = .11 * sin(w); by = .08 * cos(w); lid = .10 + .10 * cos(2 * w - 1.4)
            for s in (1, -1): H[s] += V((.26 * s * -cos(w), 0, .08 * cos(2 * w - 1)))
        if anim == "spit":
            k = key(t, (0, 0), (.36, -1), (.42, -1), (.47, 1), (.60, .7), (1, 0)); bp = -.16 * max(0, -k) + .16 * max(0, k); bx = -.14 * max(0, -k) + .20 * max(0, k); big = 1 + .10 * max(0, -k) - .06 * max(0, k); sq = 1 - .05 * k; lid = .10 + .9 * max(0, k); lz = .10 * max(0, k)
            for s in (1, -1): H[s] = V(H[s]).lerp(V((-.15, s * 1.62, 1.85)), max(0, -k)).lerp(V((.35, s * 1.75, 1.35)), max(0, k))
        if anim == "mines":
            k = key(t, (0, 0), (.30, -1), (.40, 1), (.50, .3), (.55, -.3), (.65, .9), (1, 0)); sq = 1 + .13 * k; bz += .08 * k; lid = .1 + 1.5 * hump(t, .30, .85); lz = .22 * hump(t, .30, .85); bp = -.08 * hump(t, .1, .9)
            for s in (1, -1): H[s] = V(H[s]).lerp(V((.50, s * 1.30, .95)), hump(t, .05, .9))
        if anim == "roots":                                                     # hands into the ground, up to the elbows
            k = key(t, (0, 0), (.20, -1), (.27, -1), (.34, 1), (.80, 1), (1, 0)); u, d = max(0, -k), max(0, k); shake = .03 * sin(t * 160) * span(t, .34, .4) * (1 - span(t, .75, .82)); bp = -.18 * u + .34 * d; bz += .10 * u - .34 * d; bx = .10 * d; br = shake; lid = .1 + .25 * d + shake * 3
            for s in (1, -1): H[s] = V(H[s]).lerp(V((.45, s * 1.05, 3.05)), u).lerp(V((1.32, s * .74, -.05 + shake)), d); D[s] = V(D[s]).lerp(V((.3, 0, 1)), u).lerp(V((.35, 0, -1)), d)
        if anim == "whip":
            a = key(t, (0, -.9), (.36, -2.55), (.44, -2.7), (.70, 1.85), (.78, 1.75), (.91, -.2), (1, -1.3)); k = ease(span(t, 0, .22)) * (1 - ease(span(t, .84, 1))); body = key(t, (0, 0), (.40, -.55), (.46, -.55), (.66, .75), (.80, .5), (1, 0)); by = body; bz -= .10 * k; bp = .08 * k; lid = .1 + .5 * hump(t, .4, .8)
            H[-1] = V(H[-1]).lerp(Matrix.Rotation(max(-1.9, min(1.1, a)), 3, "Z") @ V((1.55, 0, 1.15)), k); D[-1] = V(D[-1]).lerp(V((cos(a), sin(a), 0)), k); H[1] = V(H[1]).lerp(V((-.5, 1.5, 1.6)), k)
            sp = key(t, (0, 0), (.40, .05), (.52, .42), (.66, .30), (.76, .02), (1, 0)); whip = (a, sp, k)
            feet[1] += V((.16, .08, 0)) * k; feet[-1] += V((-.14, -.08, 0)) * k
        if anim == "stun": br = .13 * sin(w); bp = .05 + .07 * cos(w); bz -= .16; sq = .95 + .03 * sin(2 * w); lid = .45 + .22 * sin(w - .8); lz = .06; H = {s: V((.55 + .08 * cos(w + s), s * 1.55, .62 + .06 * sin(w))) for s in (1, -1)}; feet = {s: V((.04 + s * .08, s * .66, 0)) for s in (1, -1)}
        if anim == "roar":
            k = ease(t / .18) * (1 - ease((t - .84) / .16)); big = 1 + .10 * k + .012 * sin(t * 90) * k; bz += .12 * k; bp = -.16 * k; lid = .1 + (1.0 + .25 * sin(t * 60)) * k; lz = (.16 + .05 * sin(t * 48)) * k
            for s in (1, -1): H[s] = V(H[s]).lerp(V((.30, s * 1.70, 2.75 + .08 * sin(t * 40 + s))), k); D[s] = V(D[s]).lerp(V((.3, s * .3, 1)), k)
        if anim == "jump":
            k = hump(t, .22, .78); d = hump(t, 0, .25) + 1.15 * hump(t, .74, 1); root.z = .3 * k; bz += -.30 * d + .05 * k; sq = 1 - .17 * d + .09 * k; lid = .1 + .5 * k; lz = .10 * k; feet = {s: feet[s] + V((-.15 * k, 0, .42 * k)) for s in feet}
            for s in (1, -1): H[s] = V(H[s]).lerp(V((.2, s * 1.65, 2.55)), k)
        if anim == "roll": tuck = 1; roll = w; bz = 1.16; sq = 1
        if anim == "spawn":                                                     # just a pumpkin. Nothing to see here
            big = key(t, (0, .20), (.22, .20), (.28, .46), (.33, .38), (.42, .40), (.48, .74), (.53, .64), (.60, .66), (.67, 1.10), (.72, .96), (.76, 1)); wig = sin(t * 70) * (hump(t, .10, .22) + hump(t, .34, .42) + hump(t, .53, .60)); br = .16 * wig; up_ = key(t, (0, 0), (.74, 0), (.84, 1.12), (.89, .96), (.94, 1)); bz = (.93 * big) * (1 - up_) + 1.80 * up_; sq = 1 + .08 * sin(t * 40) * (hump(t, .24, .36) + hump(t, .44, .56) + hump(t, .64, .78)); limbs = ease(span(t, .74, .80)); lid = .9 * hump(t, .80, 1); lz = .12 * hump(t, .80, 1)
            k = hump(t, .78, 1)
            for s in (1, -1): H[s] = V(H[s]).lerp(V((.3, s * 1.65, 2.75)), k); D[s] = V(D[s]).lerp(V((.3, s * .3, 1)), k)
            if limbs < .02: feet = {s: V((0, s * .10, bz - .2 * big)) for s in feet}; H = {s: V((0, s * .2 * big, bz)) for s in H}
        if anim == "death":                                                     # too much pressure
            k = span(t, .06, .52); sh = sin(t * 190) * (.4 + k) * (1 - span(t, .52, .54)); big = 1 + .10 * hump(t, .04, .16) + .16 * hump(t, .18, .32) * 1 + .34 * ease(span(t, .30, .52)); br = .035 * sh; bp = -.06 * k; bz += .30 * ease(span(t, .30, .52)); lid = .1 + .3 * k + .12 * sh; lz = .05 * k
            for s in (1, -1): H[s] = V(H[s]).lerp(V((.95, s * .95, 1.35 + .05 * sh)), ease(span(t, .02, .14))).lerp(V((.3, s * 1.9, 2.3 + .1 * sh)), ease(span(t, .28, .46)))
            if t > .525:
                q = span(t, .525, .545); big = 1.44 * (1 - q) + .01; f = ease(span(t, .53, .64)); bz = 2.10 * (1 - f) + .12 * f; limbs = 1
                for s in (1, -1): H[s] = V((.3, s * 1.9, 2.3)).lerp(V((.55, s * 1.75, .10)), f); D[s] = V((1, s * .6, 0)); feet[s] = V((.04, s * .56, 0)).lerp(V((.35, s * .95, .02)), f)
                j = span(t, .525, .80); lidfree = V((0, 0, 2.9)).lerp(V((-1.5, .8, .12)), j) + V((0, 0, 4 * 1.5 * j * (1 - j))), 4 * pi * j
        S3 = (big * (2 - sq) ** .5, big * (2 - sq) ** .5, big * sq)
        put(self.root, root); put(self.body, (bx, 0, bz), (br, bp + roll, by), S3)
        if lidfree: bpy.context.view_layer.update(); k = big; M = self.body.matrix_world.inverted() @ Matrix.LocRotScale(lidfree[0], Euler((lidfree[1], .1, .3)), V((1, 1, 1))); put(self.lid, (0, 0, .82)); self.lid.parent = self.root; setm(self.lid, Matrix.LocRotScale(lidfree[0], Euler((lidfree[1], .1, .3)), V((1, 1, 1))))
        else:
            self.lid.parent = self.root; bpy.context.view_layer.update(); B = self.body.matrix_world; at = B @ V((-.50, 0, .84)); m = big; R3 = Euler((br, bp + roll, by)).to_matrix() @ Matrix.Rotation(-lid * .75, 3, "Y"); setm(self.lid, self.root.matrix_world.inverted() @ Matrix.LocRotScale(at + R3 @ V((.50 * m, 0, lz * m)), R3.to_quaternion(), V((m, m, m))))
        thick = 1
        if tuck: H = {s: V((0, s * .35, bz)) for s in H}; feet = {s: V((0, s * .15, bz - .3)) for s in feet}; D = {s: V((1, 0, 0)) for s in D}; thick = .3
        if anim == "spawn": thick = max(.05, limbs)
        self.limbs(H, {s: feet[s] + V((0, 0, root.z)) for s in feet}, elbow={s: V((-.2, s * 1.0, -.35 if H[s].z < 2 else .3)) for s in (1, -1)}, knee={s: V((1.0, s * .7, .1)) for s in (1, -1)}, dirs=D, foot_rot=fr, thick=thick)
        for s in (1, -1): self.A[s][5].scale = (thick,) * 3; self.L[s][5].scale = (thick,) * 3
        # the whip hangs from the right hand
        p = V(H[-1]) if not tuck else V((0, 0, bz)); bpy.context.view_layer.update(); p = self.A[-1][5].matrix_world @ V((.22, 0, -.03)); J = [p]
        if tuck or thick < .5 or (anim == "death" and t > .53): J = [V((p.x, p.y, max(.05, p.z))) + V((.01 * i, 0, 0)) for i in range(8)]; pose_limb(self.whip, J); [setattr(o, "scale", (o.scale[0], .05, .05)) for o in self.whip]; return
        for i in range(7):
            q = J[-1]; a = -1.9 - .20 * i + .16 * sin(w - i * .9) * (1 if anim in ("idle", "walk", "stun") else 0); z = max(.07, q.z - self.WHIP * (.93 if q.z > .6 else .5)) if q.z > .1 else .07; flat = max(.0, self.WHIP ** 2 - (q.z - z) ** 2) ** .5; r1 = q + V((cos(a) * flat, sin(a) * flat, 0)); r1.z = z
            if whip:
                a0, sp, k = whip; b = a0 - sp * (i + 1); lev = q + V((cos(b), sin(b), 0)) * self.WHIP * .99; lev.z = max(.10, q.z - (.16 if i < 5 else .05)); r1 = r1.lerp(lev, k); d = (r1 - q).normalized(); r1 = q + d * self.WHIP
            J.append(r1)
        if whip: J = J[:1] + drape(J[1:], [bpy.data.objects["a gourd"]] + [o for L in self.L.values() for o in L[3:5]], .12)                                   # round the legs, not through
        pose_limb(self.whip, J)

class Mayor(Big):
    """Mayor Rottingham: died in office. Did not let that stop him."""
    ANIMS = {"idle": (1.9, True), "walk": (.95, True), "spawn": (2.9, False), "snip": (1.3, False), "run": (.5, True), "speech": (1.9, False), "toss": (1.0, False), "stun": (1.4, True), "roar": (1.7, False), "jump": (1.6, False), "death": (4.0, False)}
    STRIDE, TEXTURE = 150, 1024
    def build(self):
        self.start(); navy, white, red, blue, skin, grey = (.12, .15, .27), (.58, .55, .46), (.46, .09, .08), (.13, .22, .44), (.45, .49, .36), (.33, .32, .31)
        self.root = pivot("root"); self.torso = pivot("torso", self.root); self.head = pivot("head", self.torso); self.jaw = pivot("jaw", self.head)
        prof = [(.10, -.20), (.56, -.14), (.84, .10), (.97, .42), (.95, .72), (.80, 1.02), (.60, 1.26), (.36, 1.42), (.15, 1.48)]; b = lathe(prof, 30)
        for v in b.data.vertices: v.co.x = v.co.x * .96 + .10 * sin(max(0, min(1, (v.co.z + .2) / 1.3)) * pi)
        paint(b, "cloth", navy, stains=.35, detail=1.3); b.name = "a suit"; self.suit = b; on(self.torso, b, paint(coat(.70, .98, .16, -.52, 58, 302, 18, .10), "cloth", navy, stains=.4))
        f = lambda y: .30 + 1.6 * max(0, abs(y) - .0); on(self.torso, paint(carve(b, -.36, .36, lambda y: .22 + .9 * abs(y), lambda y: 1.36, .02, 12, 7), "cloth", white, stains=.5))
        for z in (.48, .72, .95): p, n = surface(b, (4, 0, z), (0, 0, z)); on(self.torso, paint(stuck(dot(.045, .03, 8), p, n, -.018), "gold", STUFF.gold))
        for s in (1, -1):                                                      # lapels
            P = []
            for k in range(6):
                z = .42 + .185 * k; y0 = s * (.17 + .22 * (k / 5) ** .8); w = .20 * sin((k + .6) / 5.6 * pi) ** .6 + .02
                for y in (y0, y0 + s * w): q, n = surface(b, (4, y, z), (0, y * .5, z)); P.append(q + n * .045)
            on(self.torso, paint(mesh(P, [(2 * k, 2 * k + 1, 2 * k + 3, 2 * k + 2)[::s] for k in range(5)]), "cloth", tuple(c * 1.18 for c in navy)))
        # the sash runs all the way round. Letters one by one
        N = 36; ring_ = []
        for i in range(N): a = i * 2 * pi / N; z = .80 + .40 * sin(a) + .06 * cos(a); q, n = surface(b, (cos(a) * 3, sin(a) * 3, z), (.05, 0, z)); ring_.append((q, n))
        P, F = [], []
        for i in range(N):
            q, n = ring_[i]; t = (ring_[(i + 1) % N][0] - ring_[i - 1][0]).normalized(); u = n.cross(t).normalized()
            if u.z < 0: u = -u
            for h, l in ((-.145, .025), (-.145, .05), (-.10, .058), (.10, .058), (.145, .05), (.145, .025)): g = q + u * h; back = surface(b, g + n * 1.5, g - n * .5); P.append(back[0] + back[1] * l)
        for i in range(N):
            for k in range(5): F.append((i * 6 + k, ((i + 1) % N) * 6 + k, ((i + 1) % N) * 6 + k + 1, i * 6 + k + 1))
        self.sash = paint(mesh(P, F), "cloth", red, stains=.25); on(self.torso, self.sash)
        for i, ch in enumerate("VOTE OR ELSE"):
            if ch == " ": continue
            a = -.96 + i * .168; z = .80 + .40 * sin(a) + .06 * cos(a); q, n = surface(b, (cos(a) * 3, sin(a) * 3, z), (.05, 0, z)); z2 = .80 + .40 * sin(a + .1) + .06 * cos(a + .1); q2, _ = surface(b, (cos(a + .1) * 3, sin(a + .1) * 3, z2), (.05, 0, z2)); t = (q2 - q).normalized(); u = n.cross(t)
            o = lettering(ch, .20, .02, (0, 0, 0), (0, 0, 0)); fuse(o); M = Matrix((t, u, n)).transposed().to_4x4(); M.translation = q + n * .062; o.data.transform(M); on(self.torso, paint(o, "flat", white))
        for i in range(11): a = -.95 + 1.9 * i / 10; p, n = surface(b, (3 * cos(a), 3 * sin(a), 1.40 - .24 * cos(a)), (0, 0, 1.30 - .24 * cos(a))); on(self.torso, paint(stuck(dot(.066, .035, 8), p, n, -.05), "gold", STUFF.gold))
        p, n = surface(b, (4, 0, 1.10), (0, 0, 1.06)); on(self.torso, paint(stuck(dot(.115, .05, 12), p, n, -.05), "gold", STUFF.gold), paint(stuck(dot(.07, .03, 10), p + n * .055, n, 0), "eye", (.35, .06, .05)))
        for s in (1, -1): on(self.torso, paint(fuse(blob(.12, (.36, s * .13, 1.43), (.55, 1.15, .75), 2, .08, s)), "cloth", red))
        on(self.torso, paint(blob(.055, (.42, 0, 1.43), n=1), "cloth", red), paint(tube([(0, 0, 1.36), (.02, 0, 1.52)], [.33, .31], 14), "cloth", white, stains=.4))
        # the winning smile
        k = paint(blob(.44, (.04, 0, .36), (.95, 1.0, .98), 3, .04, 9), "skin", skin, moles=7, detail=1.5); k.name = "b skull"; self.skull = k; on(self.head, k)
        for s in (1, -1):
            on(self.head, paint(fuse(blob(.22, (.16, s * .27, .17), (1, .9, .85), 2, .05, s)), "skin", skin), paint(fuse(blob(.11, (.02, s * .44, .38), (.6, .5, 1.2), 2, .05)), "skin", skin))
            on(self.head, paint(fuse(blob(.13, (.35, s * .165, .47), (.6, 1, 1), 2, .02)), "skin", (.18, .15, .12)), eyeball(.105, (.40, s * .165, .475), (1, s * .05, -.05)))
            on(self.head, paint(tube([(.44, s * .05, .59), (.45, s * .17, .66), (.34, s * .32, .60)], [.03, .055, .02], 6), "hair", grey), *[paint(blob(.135 - .012 * j, (-.10 + .06 * j, s * (.40 - .015 * j), .36 - .12 * j), n=1, wonk=.4, seed=j + s), "hair", grey) for j in range(4)])
        on(self.head, paint(fuse(blob(.115, (.49, 0, .36), (1, 1.05, .95), 2, .04)), "skin", (.46, .29, .22)))
        mono = loop([(.505, .165 + .125 * cos(a * pi / 8), .475 + .125 * sin(a * pi / 8)) for a in range(16)], .022, 5); on(self.head, paint(mono, "metal", (.30, .035, .035)), paint(tube([(.50, .28, .43), (.44, .38, .20), (.36, .42, -.06)], [.012] * 3, 4), "metal", (.06, .05, .06)))
        on(self.head, paint(fuse(blob(.25, (.24, 0, .12), (.85, 1.12, .42), 2, .02)), "skin", (.12, .04, .04)), *teeth(6, .235, (.435, 0, .135), (.05, .075, .10), arc=.10, col=(.62, .58, .42)))
        on(self.head, paint(block((.055, .075, .11), (.434, -.045, .13), bevel=.25), "gold", STUFF.gold))
        j = paint(fuse(blob(.27, (.18, 0, -.05), (.95, 1.12, .52), 3, .04, 5)), "skin", skin, moles=2); j.name = "c jaw"; self.chin = j; on(self.jaw, j, *teeth(5, .20, (.395, 0, .065), (.05, .07, .08), arc=.09, col=(.62, .58, .42)))
        self.hat = wear("top hat", top_hat(.31, color=(.13, .13, .18), band=red, tall=1.35)); on(self.head, self.hat); self.hat_on = None
        # arms, legs
        for s, n in ((1, "L"), (-1, "R")):
            up, fo = limb([.66, .60], [(.21, .21, .16), (.165, .165, .15)]); up.name, fo.name = f"arm {n}", f"forearm {n}"; paint(up, "cloth", navy, stains=.3); paint(fo, "cloth", navy, stains=.4); h = pivot(f"hand {n}")
            on(h, hand(.185, white, "cloth", side=-s), paint(fuse(blob(.165, (-.05, 0, 0), (.55, 1.1, 1.1), 2, .04)), "cloth", white)); self.arm(s, self.torso, (.02, s * .70, 1.06), (.66, .60), up, fo, h)
            th, sh = limb([.42, .40], [(.27, .25, .20), (.20, .19, .17)]); th.name, sh.name = f"thigh {n}", f"shin {n}"; paint(th, "cloth", (.27, .26, .27), stains=.3); paint(sh, "cloth", (.27, .26, .27), stains=.5); q = pivot(f"shoe {n}")
            on(q, paint(loft([(-.20, .12, 0, .20), (-.08, .15, 0, .26), (.12, .15, 0, .22), (.32, .17, 0, .17), (.44, .12, 0, .13), (.48, .05, .02, .08)], 12), "leather", (.12, .11, .12)), paint(tube([(0, 0, .12), (0, 0, .27)], [.17, .18], 9), "cloth", white, stains=.5)); self.leg(s, self.torso, (.02, s * .36, -.02), (.42, .40), th, sh, q)
        H = self.A[1][5]; mega = [fuse_x(paint(lathe([(.05, .05), (.08, .10), (.12, .40), (.24, .72), (.27, .74), (.25, .70), (.10, .36), (0, .30)], 16), "metal", white)), fuse_x(paint(lathe([(.245, .70), (.29, .735), (.27, .77), (.235, .74)], 16), "metal", red)), fuse_x(paint(lathe([(.122, .38), (.142, .42), (.15, .47), (.14, .49)], 14), "metal", red)), paint(block((.10, .06, .22), (.20, 0, -.02), bevel=.25), "metal", (.15, .14, .15))]
        for o in mega: fuse(o); o.data.transform(Matrix.Translation((-.02, 0, .20)))
        on(H, mega)
        self.sc = pivot("scissors"); self.half = []
        for s in (1, -1):
            q = pivot(f"blade {s}", self.sc); self.half.append((s, q)); z = .022 * s
            P = [(x, y * s, z + dz) for dz in (.02, -.02) for x, y in ((-.12, -.055), (-.12, .055), (.35, .15), (.95, .125), (1.62, .01), (.95, -.03), (.35, -.04))]; F = [tuple(range(7)), tuple(range(13, 6, -1))] + [(i, (i + 1) % 7, (i + 1) % 7 + 7, i + 7)[::-1] for i in range(7)]
            if s < 0: F = [f[::-1] for f in F]
            on(q, paint(mesh(P, F), "silver", STUFF.silver)); on(pivot(f"ring {s}", q), paint(tube([(-.05, 0, z), (-.30, -.07 * s, z), (-.46, -.13 * s, z)], [.05, .05, .055], 6), "metal", red), paint(loop([(-.68 + .22 * cos(a * pi / 6), -.20 * s + .155 * sin(a * pi / 6), z) for a in range(12)], .05, 6), "metal", red))
        on(self.sc, paint(lathe([(0, -.055), (.07, -.055), (.075, 0), (.07, .055), (0, .06)], 10), "gold", STUFF.gold)); self.sharp = [o for o in self.sc.children_recursive if o.type == "MESH"]
        self.bal = []
        for i, (c, w) in enumerate(((red, "VOTE"), (white, "FOR"), (blue, "ME"))):
            q = pivot(f"balloon {i}"); self.bal.append(q); o = blob(.42, (0, 0, 1.55), (1, 1, 1.18), 3, .01); on(q, paint(o, "chitin", c), paint(tube([(0, 0, 0), (.03, .02, .55), (0, 0, 1.05)], [.012] * 3, 4), "cloth", white), paint(lathe([(.07, 1.02), (.02, 1.08)], 6), "chitin", c), paint(lettering(w, .26, .02, (.415, 0, 1.55)), "flat", white if i != 1 else red))
    def pose(self, anim, t):
        w = 2 * pi * t; root = V((0, 0, 0)); rp = 0; tz = .92; tx = 0; bp = br = by = 0; sq = 1; hd = V((.06, 0, 1.44)); hp, hr, hy = -.05, 0, 0; jaw = .14; op = .16; feet = {s: V((.02, s * .36, 0)) for s in (1, -1)}; fr = {}; hat = 0; d = anim == "death"; sc = None; bal = [0, 0, 0]
        H = {1: V((.72, 1.02, 1.22)), -1: V((.72, -1.02, 1.12))}; D = {1: V((.8, .15, .6)), -1: V((.9, .12, .55))}; snap = lambda x: .06 + .34 * (.5 + .5 * sin(x))
        if anim == "idle": k = sin(w); tz += .015 * k; sq = 1 + .018 * k; hp += .04 * sin(w - .5); hy = .10 * sin(w); jaw += .06 * max(0, sin(w * 3)); op = .10 + .12 * max(0, sin(w * 2)); H[1].z += .04 * k; H[-1].z += .04 * sin(w - .4)
        if anim == "walk":
            for s in (1, -1): ph = t + (0 if s > 0 else .5); feet[s] += stride(ph, .75, .20); fr[s] = (0, .4 * sin((ph % 1 - .5) * 2 * pi) if ph % 1 > .5 else 0, 0)
            tz += -.03 + .05 * cos(2 * w); br = .13 * sin(w); by = .10 * cos(w); sq = 1 + .025 * cos(2 * w - .8); hr = -.09 * sin(w); hp += .04 * cos(2 * w - 1); jaw += .10 * abs(sin(w)); op = snap(2 * w) * .6
            for s in (1, -1): H[s] += V((.22 * s * -cos(w), 0, .07 * cos(2 * w - 1)))
        if anim == "run":                                                       # never run with scissors
            for s in (1, -1): ph = t + (0 if s > 0 else .5); feet[s] += stride(ph, 1.0, .34); fr[s] = (0, .7 * sin((ph % 1 - .5) * 2 * pi) if ph % 1 > .5 else 0, 0)
            tz += .05 * cos(2 * w); bp = .26; br = .07 * sin(w); hp = -.30; jaw = .85 + .1 * sin(3 * w); tz += .08; H = {1: V((.2, 1.35, 1.75 + .1 * sin(w))), -1: V((1.10, -.86, 1.42 + .04 * sin(2 * w)))}; D = {1: V((.1, .5, 1)), -1: V((1, .22, -.04))}; op = .05 + .55 * (.5 + .5 * sin(3 * w)); sq = 1 + .03 * cos(2 * w)
        if anim == "snip":
            k = key(t, (0, 0), (.42, -1), (.50, -1), (.575, 1), (.76, .95), (1, 0)); u, v = max(0, -k), max(0, k); H[-1] = key(t, (0, tuple(H[-1])), (.42, (.10, -1.25, 1.85)), (.50, (.05, -1.25, 1.88)), (.575, (1.16, -.80, 1.30)), (.76, (1.16, -.80, 1.27)), (1, tuple(H[-1]))); D[-1] = key(t, (0, tuple(D[-1])), (.42, (.8, -.3, .5)), (.50, (.8, -.3, .5)), (.575, (1, .34, -.16)), (.76, (1, .34, -.16)), (1, tuple(D[-1]))); op = key(t, (0, .16), (.40, .95), (.565, .95), (.61, .0), (.78, .0), (1, .16))
            by = -.45 * u + .32 * v; bp = -.10 * u + .26 * v; tx = -.14 * u + .24 * v; tz -= .08 * v; hp = -.05 - .22 * v; jaw = .14 + .7 * v; H[1] = V(H[1]).lerp(V((-.25, 1.35, 1.5)), v); feet[-1] = feet[-1] + V((.34, 0, 0)) * span(t, .46, .56) * (1 - span(t, .84, 1)); feet[1] += V((-.18, .04, 0)) * v
        if anim == "speech":                                                    # t .22 .40 .58 .76: another promise
            c = ease(span(t, 0, .13)) * (1 - ease(span(t, .88, 1))); q = max(hump(t, .20 + .18 * i, .31 + .18 * i) for i in range(4)); H[1] = V(H[1]).lerp(V((.74, .16, 2.44)), c); D[1] = V(D[1]).lerp(V((1, -.05, .0)), c); jaw = .14 + c * (.1 + .75 * q); hp = -.05 - .10 * c - .10 * q; sq = 1 + .05 * q; bp = -.12 * c + .06 * q; H[-1] = V(H[-1]).lerp(V((.45, -1.15, 2.2 + .15 * q)), c); D[-1] = V(D[-1]).lerp(V((.4, 0, 1)), c); op = .16 + .4 * q
        if anim == "toss":
            k = key(t, (0, 0), (.36, -1), (.52, 1), (.66, .8), (1, 0)); H[1] = key(t, (0, tuple(H[1])), (.36, (-.45, 1.15, 2.15)), (.45, (.15, .95, 2.65)), (.53, (1.15, .55, 1.95)), (.68, (1.0, .45, 1.3)), (1, tuple(H[1]))); by = -.40 * max(0, k) + .45 * max(0, -k); bp = .20 * k; hp = -.05 - .12 * k; jaw = .14 + .5 * hump(t, .3, .8)
        if anim == "stun": br = .13 * sin(w); bp = .04 + .08 * cos(w); hr = .30 * sin(w - .7); hp = .05 + .14 * cos(w - .7); jaw = .5; H = {1: V((.55 + .06 * sin(w), 1.30, .92)), -1: V((.60, -1.25, .85 + .05 * cos(w)))}; D = {1: V((.5, .4, -.7)), -1: V((.7, -.1, -.65))}; op = .5 + .2 * sin(w); feet = {s: V((.02 + s * .08, s * .46, 0)) for s in (1, -1)}
        if anim == "roar":
            k = ease(t / .18) * (1 - ease((t - .84) / .16)); bp = -.18 * k; jaw = .14 + (.80 + .1 * sin(t * 60)) * k; hp = -.05 - .18 * k; hr = .05 * sin(t * 40) * k; sq = 1 + .05 * k + .012 * sin(t * 90) * k; tz += .06 * k; op = .16 + k * (.45 + .45 * sin(t * 55))
            H = {1: V(H[1]).lerp(V((.35, 1.15, 2.85 + .05 * sin(t * 40))), k), -1: V(H[-1]).lerp(V((.35, -1.20, 2.55 + .06 * sin(t * 36))), k)}; D = {1: V(D[1]).lerp(V((.5, .2, .9)), k), -1: V(D[-1]).lerp(V((.30, .05, 1)), k)}
        if anim == "jump":                                                      # belly first
            k = hump(t, .22, .78); q = hump(t, 0, .25) + 1.1 * hump(t, .74, 1); root.z = .3 * k; tz += -.26 * q; sq = 1 - .13 * q + .05 * k; bp = .16 * hump(t, 0, .25) + .34 * k; hp = -.05 - .30 * k; jaw = .14 + .75 * k; feet = {s: feet[s] + V((-.45 * k, s * .06 * k, .42 * k)) for s in feet}; fr = {s: (0, .8 * k, 0) for s in feet}; H = {s: V(H[s]).lerp(V((-.05, s * 1.55, 1.95)), k) for s in (1, -1)}; op = .16 + .5 * k
        if anim == "spawn":                                                     # he does not take the bus
            z = key(t, (0, 9.0), (.36, 4.6)) if t < .36 else 4.6 * (1 - span(t, .36, .60)) ** .75; fall = t < .60; root.z = z; k = 1 - ease(span(t, .58, .66)); land = hump(t, .60, .80); sw = sin(t * 14) * k; br = .10 * sw; bp = .08 * cos(t * 11) * k; tz -= .30 * land; sq = 1 - .15 * land + .05 * hump(t, .72, .9); feet = {s: V((.05 + .10 * sin(t * 17 + s), s * .30, -.05)).lerp(feet[s], 1 - k) for s in feet}
            if not fall: feet = {s: V((feet[s].x, s * (.36 + .12 * land), 0)) for s in feet}
            H[1] = V((.25, .95, 2.95)).lerp(V((.72, 1.02, 1.22)), ease(span(t, .62, .74))); D[1] = V((.2, 0, 1)).lerp(V(D[1]), ease(span(t, .62, .74))); c = hump(t, .76, 1); H[-1] = V(H[-1]).lerp(V((.45, -1.15, 2.6)), c); D[-1] = V(D[-1]).lerp(V((.3, .05, 1)), c); op = .16 + .55 * c * (.5 + .5 * sin(t * 80)); jaw = .3 + .5 * c + .3 * hump(t, .34, .6); bal = [1 - span(t, a, a + .012) for a in (.36, .47, .58)]
        if d:                                                                   # one last speech
            f = ease(span(t, .47, .60)); f = span(t, .47, .60) ** 2.2; b2 = hump(t, .60, .67) * .10; talk = span(t, .10, .16) * (1 - span(t, .43, .45)); rp = -(pi / 2) * (f - b2 * .6); root = V((-.30 * f, 0, .93 * f + b2)); jaw = .2 + .6 * talk * abs(sin(t * 60)) + .3 * f; hp = key(t, (0, -.05), (.06, .30), (.14, -.22), (.44, -.22), (.50, -.05), (1, -.05)); bp = .16 * hump(t, 0, .14) + .02 * sin(t * 50) * talk; op = .5
            H[1] = key(t, (0, tuple(H[1])), (.06, (.62, .75, 1.35)), (.16, (.62, .62, 2.55)), (.45, (.62, .62, 2.60)), (.60, (.62, .70, 2.50)), (.72, (.10, 1.45, 1.30)), (1, (.02, 1.45, 1.25))); D[1] = key(t, (0, tuple(D[1])), (.16, (.25, 0, 1)), (.60, (.25, 0, 1)), (.72, (0, .9, .5)), (1, (0, .9, .5))); H[-1] = key(t, (0, tuple(H[-1])), (.10, (1.06, -.55, 1.55)), (.60, (1.06, -.55, 1.55)), (.74, (.02, -1.5, 1.2)), (1, (.02, -1.5, 1.2))); D[-1] = V((.6, .6, .2)).lerp(V((0, -.9, .4)), ease(span(t, .6, .74))); fr = {s: (0, 0, 0) for s in (1, -1)}
            j = span(t, 0, .30); a, e = V((.72, -1.02, 1.12)) + V((.9, .12, .55)).normalized() * .92, V((1.60, -1.55, 1.52)); sc = (a.lerp(e, j) + V((0, 0, 4 * 1.0 * j * (1 - j))), V((sin(j * 8.4 + 1.022), .11, cos(j * 8.4 + 1.022))) if j < 1 else V((.10, .04, -1))); op = .30 * (1 - j) + .12; hat = span(t, .465, .80)
        put(self.root, root, (0, rp, 0)); put(self.torso, (tx, 0, tz), (br, bp, by), (1, 1, 1)); put(self.head, hd, (hr, hp, hy)); put(self.jaw, (.04, 0, .06), (0, .62 * jaw, 0))
        bpy.context.view_layer.update(); R = self.root.matrix_world; R3 = R.to_3x3(); hands = {s: R @ V(H[s]) for s in H}; dirs = {s: R3 @ V(D[s]) for s in D}
        self.suit.scale = ((2 - sq) ** .5, (2 - sq) ** .5, sq) if False else (1, 1, 1)
        def lay(hands):
            self.limbs(hands, {s: R @ V(feet[s]) for s in feet}, elbow={s: R3 @ V((-.5, s * 1.0, -.45 if H[s].z < 2 else .1)) for s in (1, -1)}, knee={s: R3 @ V((1.0, s * .5, .1)) for s in (1, -1)}, dirs=dirs, foot_rot={s: (0, rp + (fr.get(s) or (0, 0, 0))[1], 0) for s in (1, -1)})
            bpy.context.view_layer.update(); hm = self.A[-1][5].matrix_world; x = dirs[-1].normalized()
            if sc: place(self.sc, sc[0], sc[1], (0, 1, 0) if abs(V(sc[1]).normalized().z) > .5 else (0, 0, 1))
            else: place(self.sc, hm.translation + x * (.80 + .12), x, R3 @ V((-.3, 0, 1)) if abs(x.z) < .85 else R3 @ V((-1, 0, .3)))
        for s, q in self.half: put(q, (0, 0, 0), (0, 0, s * op)); put(next(o for o in q.children if o.type == "EMPTY"), (0, 0, 0), (0, 0, -s * op * .7))       # blades open wide, the rings stay round the fingers
        self.free(lay, hands, self.torso.matrix_world @ V((.05, 0, .5)), [self.suit, self.sash, self.skull, self.chin], held=None if sc else {-1: self.sharp})
        up = self.A[1][5].matrix_world @ V((.18, 0, .05))
        for i, q in enumerate(self.bal): k = bal[i] * (1 + .25 * (1 - bal[i])) if bal[i] > .5 else .001; sway = .10 * sin(t * 13); put(q, up if k > .01 else V((0, 0, 1.2)), (.62 * (i - 1) * -1 + sway, (.16, -.20, .16)[i] + .05 * cos(t * 11), 0), k)
        if self.hat_on is None: bpy.context.view_layer.update(); settle(self.hat, [self.skull], self.head.matrix_world @ V((.0, .02, 1.2)), (.08, -.10)); self.hat_on = self.hat[0].matrix_basis.copy()
        for o in self.hat: o.matrix_basis = self.hat_on; o["loose"] = 0.0
        if hat: fly(self.hat, Matrix.LocRotScale(V((-.05, 0, 3.3)), Quaternion((0, 1, 0), -.2), None), (-4.3, -1.05, .02), hat, 1.5, 1.0, (0, -1, 0))

CREATURES = {"bosses_clown": Clown, "bosses_snowman": Snowman, "bosses_digger": Digger, "bosses_crab": Crab, "bosses_brain": Brain, "bosses_pumpkin": Pumpkin, "bosses_mayor": Mayor}
