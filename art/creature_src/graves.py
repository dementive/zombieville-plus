# Who lives (well) in Rest In Pieces Memorial Park:
#   graves_bones      a skeleton in heart boxers. Falls apart, and puts himself together again
#   graves_ghost      a bed sheet with red sneakers. The sneakers outlive him
#   graves_hand       a hand on its way somewhere, with an eye on its back
#   graves_coffin     a coffin in a hurry, with somebody on a spring inside
#   graves_scarecrow  a pumpkin head on a pogo stick, and his crow
#   graves_bog        the thing from the swamp, with a flamingo ring (brute size)
#   graves_grabber    the arm that comes out of the swamp (not a zombie, the map moves it)
#   sh tools/bl.sh creaturekit art/creature_src/graves.py [name ...] --preview art/previews/graves
from math import sin, cos, pi
ease = lambda t: t * t * (3 - 2 * t)
clamp = lambda t: max(0.0, min(1.0, t))
seg = lambda t, a, b: ease(clamp((t - a) / (b - a)))                            # 0 before a, 1 after b, smooth between
bump = lambda t, a, b: sin(pi * clamp((t - a) / (b - a)))                       # up and down again between a and b
def bounce(t): return 1 - (1 - t * 1.6) ** 2 * 0 - (1 - min(1, t / .62) ** 2 if t < .62 else .22 * 4 * ((t - .62) / .24) * (1 - (t - .62) / .24) if t < .86 else .05 * 4 * ((t - .86) / .14) * (1 - (t - .86) / .14))   # a fall from 1 to 0 with two hops: returns 0..1 (1 = lies)
def two(a, c, l1, l2, out):
    """Where the elbow or knee goes: a and c are the ends, `out` the side it bends to."""
    a, c = Vector(a), Vector(c); d = c - a; L = min(max(d.length, .01), (l1 + l2) * .999); u = d.normalized(); k = (l1 * l1 - l2 * l2 + L * L) / (2 * L); h = max(0, l1 * l1 - k * k) ** .5
    o = Vector(out); o = o - u * o.dot(u); return a + u * k + o.normalized() * h
def tread(ph, R, duty=.56, lift=.2):
    """A foot during a step: x, height, pitch. It pushes at constant speed, then swings."""
    ph %= 1
    if ph < duty: return R * (.5 - ph / duty), 0, 0
    s = (ph - duty) / (1 - duty); return R * (-.5 + ease(s)), lift * sin(pi * s), .7 * sin(pi * s) * (1 - 1.7 * s)
def on(par, *obs):
    for o in obs: o.parent = par
    return obs[0]
def solidify(o):
    """Bake an object's place into its points, so that it can share a stretched parent."""
    bpy.context.view_layer.update(); o.data.transform(o.matrix_basis); o.matrix_basis = Matrix(); return o
def slab(outline, t, bevel=.02, x=0):
    """A plate with this (y, z) outline, t thick, facing +X."""
    n = len(outline); bm = bmesh.new(); a = [bm.verts.new((x + t / 2, y, z)) for y, z in outline]; b = [bm.verts.new((x - t / 2, y, z)) for y, z in outline]
    f = [bm.faces.new(a), bm.faces.new(b[::-1])] + [bm.faces.new((a[i], b[i], b[(i + 1) % n], a[(i + 1) % n])) for i in range(n)]; bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if bevel: bmesh.ops.bevel(bm, geom=list(set(f[0].edges) | set(f[1].edges)), offset=bevel, segments=2, profile=.6, affect="EDGES")
    me = bpy.data.meshes.new("slab"); bm.to_mesh(me); bm.free(); o = bpy.data.objects.new("slab", me); bpy.context.scene.collection.objects.link(o); bpy.context.view_layer.objects.active = o; return o
def heart(r, x=0, at=(0, 0), t=.03): return slab([(at[0] + r * p, at[1] + r * q) for p, q in ((0, -1), (.62, -.35), (1, .25), (.86, .72), (.45, .82), (0, .42), (-.45, .82), (-.86, .72), (-1, .25), (-.62, -.35))], t, 0, x)
BONE, INK, PINK = (.60, .55, .42), (.075, .06, .07), (.50, .20, .30)
def long_bone(L, r=.042):
    """A cartoon bone from 0 to L along +X, for pose_limb()."""
    P = [(-.55, .5), (-.35, 1.15), (0, 1.45), (.35, 1.2), (.9, .72)]; pts = [(x * r * 1.4, k * r) for x, k in P] + [(L * .5, r * .66)] + [(L - x * r * 1.4, k * r) for x, k in P[::-1]]
    o = tube([(x, 0, 0) for x, _ in pts], [k for _, k in pts], 8); o["len"] = float(L); return paint(o, "bone", BONE)
class Rig:
    """Loose pieces that can be thrown about: every mover is a top-level object."""
    def lay(self, movers): bpy.context.view_layer.update(); return [o.matrix_world.copy() for o in movers]
    def put(self, o, M): o.rotation_mode = "QUATERNION"; o.location, o.rotation_quaternion, o.scale = M.decompose()
    def between(self, A, B, k, hop=0, turn=0):
        (a, qa, sa), (b, qb, sb) = A.decompose(), B.decompose(); q = qa.slerp(qb, clamp(k))
        if turn: q = Quaternion((sin(turn * 3), cos(turn * 5), .4), turn * sin(pi * clamp(k))) @ q
        return Matrix.LocRotScale(a.lerp(b, k) + Vector((0, 0, hop)), q, sa.lerp(sb, clamp(k)))
from mathutils import Quaternion, Euler


class Bones(Rig):
    ANIMS = {"idle": (1.5, True), "walk": (.78, True), "attack": (.62, False), "hurt": (.3, False), "death": (1.0, False), "spawn": (.95, False), "dance": (1.0, True)}
    STRIDE, SCALE, TEXTURE = 104, .98, 512
    def build(self):
        self.skull, self.jaw, self.chest, self.hips = pivot("skull"), pivot("jaw"), pivot("chest"), pivot("hips"); self.jaw.parent = self.skull
        def s(*o): return on(self.skull, *o)
        s(paint(blob(.30, (.02, 0, .30), (1.02, .98, .94), 3, .03, 2), "bone", BONE, moles=2)); s(paint(chunk((.26, .34, .17), (.17, 0, .115), bevel=.3, seed=2), "bone", BONE))
        for k in (1, -1):
            s(paint(blob(.095, (.245, k * .125, .285), (.62, 1, 1.05), 2, .04), "flat", INK)); s(eyeball(.050, (.285, k * .120, .285), (1, 0, .1), EYE.yellow)); s(paint(blob(.055, (.20, k * .20, .17), (1, .8, .7), 2), "bone", BONE))
            s(paint(tube([(.27, k * .04, .375), (.285, k * .13, .405), (.22, k * .235, .37)], [.022, .034, .018], 6), "bone", (.52, .47, .35)))
        s(paint(slab([(-.03, .15), (.03, .15), (0, .22)], .04, .004, .315), "flat", INK))
        for k in range(5): s(paint(chunk((.055, .056, .075), (.285 - .018 * abs(k - 2), (k - 2) * .062, .045), bevel=.25, seed=k), "bone", STUFF.tooth))
        for o in (paint(chunk((.25, .29, .085), (.145, 0, -.055), bevel=.35, seed=5), "bone", BONE), *[paint(chunk((.045, .054, .065), (.255 - .018 * abs(k - 1.5), (k - 1.5) * .064, .002), bevel=.25, seed=k), "bone", STUFF.tooth) for k in range(4)]): on(self.jaw, o)
        def c(*o): return on(self.chest, *o)
        for k in range(6): c(paint(chunk((.095, .11, .062), (-.075 + .012 * abs(k - 3), 0, -.10 + k * .085), (0, 0, 0), bevel=.3, seed=k), "bone", BONE))
        for k, (r, z) in enumerate(((.135, .03), (.165, .125), (.165, .22), (.13, .305))):
            pts = [(-.07 + r * 1.02 * (1 - cos(a)) * .86, r * 1.22 * sin(a), z - .035 * (1 - cos(a))) for a in [pi * q / 7 for q in range(8)]]
            for m in (1, -1): c(paint(tube([(x, m * y, q) for x, y, q in pts], [.030] * 7 + [.022], 6), "bone", BONE))
        c(paint(chunk((.05, .085, .30), (.195, 0, .125), (0, -.08, 0), bevel=.3), "bone", BONE)); [c(paint(tube([(-.02, m * .02, .37), (.09, m * .13, .375), (.02, m * .245, .36)], [.030, .032, .042], 7), "bone", BONE)) for m in (1, -1)]
        for m in (1, -1): c(paint(mesh([(.235, 0, .335), (.23, m * .115, .395), (.23, m * .115, .285), (.205, 0, .335), (.19, m * .115, .395), (.19, m * .115, .285)], [(0, 1, 2), (3, 5, 4), (0, 3, 4, 1), (1, 4, 5, 2), (2, 5, 3, 0)]), "silk", (.36, .06, .08)))   # his good bow tie
        c(paint(blob(.032, (.23, 0, .335), n=1), "silk", (.36, .06, .08)))
        def h(*o): return on(self.hips, *o)
        SH = (.52, .50, .46); h(paint(lathe([(0, .10), (.17, .115), (.185, .10), (.20, .03), (.215, -.08), (.19, -.115), (0, -.10)], 16), "cloth", SH)).scale = (.82, 1.06, 1); h(paint(ring(.176, .024, (0, 0, .105), n=18, m=6), "cloth", (.40, .08, .10))).scale = (.84, 1.06, 1)
        for m in (1, -1): h(paint(lathe([(0, -.02), (.10, -.02), (.125, -.09), (.140, -.185), (.118, -.18), (0, -.12)], 12), "cloth", SH)).location = (.005, m * .105, -.02)
        for y, z, r in ((.0, .015, .062), (.115, -.12, .050), (-.12, -.11, .055), (-.115, .03, .034), (.12, .045, .036)):
            for f in (1, -1): x = .178 * (1 - (y / .30) ** 2) ** .5 if z > -.05 else .137; o = h(paint(heart(r, 0, (0, 0)), "cloth", (.46, .05, .08))); o.location = (f * x, y, z); o.rotation_euler = (0, 0, y * 2.0 * f + (pi if f < 0 else 0))
        self.arms, self.legs, self.hands, self.feet = [], [], [], []
        for m in (1, -1):
            q = "left" if m > 0 else "right"; a = [long_bone(.23), long_bone(.22, .038)]; g = [long_bone(.21, .048), long_bone(.21, .044)]
            for o, nm in zip(a + g, ("upper arm", "forearm", "thigh", "shin")): o.name = f"{nm} {q}"
            hand = pivot("hand " + q); on(hand, paint(chunk((.105, .055, .10), (.045, 0, 0), bevel=.35), "bone", BONE)); [on(hand, paint(tube([(.08, 0, z), (.14, m * -.012, z * 1.5), (.185, m * -.035, z * 1.6)], [.024, .022, .014], 6), "bone", BONE)) for z in (.045, 0, -.045)]; on(hand, paint(tube([(.03, m * -.03, .03), (.07, m * -.085, .05), (.11, m * -.09, .045)], [.024, .021, .014], 6), "bone", BONE))
            foot = pivot("foot " + q); on(foot, paint(blob(.115, (.055, 0, .062), (1.35, .82, .60), 2, .04, 3), "cloth", (.50, .49, .45))); on(foot, paint(lathe([(0, .03), (.075, .03), (.072, .12), (.080, .20), (.086, .215), (.06, .215), (0, .18)], 12), "cloth", (.50, .49, .45))).location = (-.03, 0, 0)
            for z in (.125, .165): on(foot, paint(ring(.076, .012, (-.03, 0, z), n=14, m=5), "cloth", (.40, .07, .08) if m > 0 else (.10, .16, .36)))
            self.arms.append(a); self.legs.append(g); self.hands.append(hand); self.feet.append(foot)
        self.movers = [self.skull, self.chest, self.hips, *self.hands, *self.feet, *[o for l in self.arms + self.legs for o in l]]
        L = lambda at, rot: Matrix.LocRotScale(Vector(at), Euler(rot), Vector((1, 1, 1)))          # the heap he falls into
        self.heap = [L((.02, .03, .30), (.18, .22, .3)), L((-.10, -.05, .20), (.3, 1.35, .5)), L((-.12, .12, .17), (.35, -.3, -.6)), L((.38, .30, .05), (1.5, 0, .7)), L((.30, -.40, .05), (1.5, 0, -.9)), L((-.36, .34, .02), (0, 0, 2.2)), L((-.30, -.42, .10), (1.45, 0, -2.0)),
                     L((.10, .24, .06), (0, .05, .5)), L((.26, .10, .11), (0, .2, -.35)), L((.02, -.22, .06), (0, -.05, -.5)), L((.25, -.12, .10), (0, .1, 1.7)), L((-.10, .30, .06), (0, .0, 2.0)), L((-.36, .05, .06), (0, 0, 1.2)), L((-.28, -.20, .06), (0, 0, -1.5)), L((-.06, -.40, .07), (0, 0, .3))]
    def pose(self, anim, t):
        for o in self.movers: o.scale = (1, 1, 1); o.rotation_mode = "QUATERNION" if "len" in o else "XYZ"
        w = t * 2 * pi; hz, hx, hy, roll, yaw, lean = .455 + .012 * sin(w), 0, 0, 0, 0, .06; sk = Vector((.02, 0, 0)); sp, sr, sy, jaw = -.02, .05 * sin(w), .10 * sin(w * 1 + .5), .10 + .06 * sin(2 * w)
        feet = [(0.03, .135, 0, 0), (.0, -.135, 0, 0)]; hands = [Vector((.16, .34, .56 + .02 * sin(w))), Vector((.18, -.33, .58 + .02 * sin(w + 1)))]; knees = [(1, .25, 0), (1, -.25, 0)]
        if anim == "walk":
            R = self.STRIDE / self.SCALE / 100 * .5; f = [tread(t + .5 * i, R, .5, .20) for i in (0, 1)]; feet = [(x, (.10, -.10)[i], z, p) for i, (x, z, p) in enumerate(f)]
            hz = .44 + .045 * abs(sin(w + .5)); roll = .10 * sin(w); yaw = .28 * cos(w); lean = .16; sk = Vector((.03, .03 * sin(w - .8), .02 * sin(2 * w - 1.2))); sp = -.10 + .10 * sin(2 * w - .6); sr = -.16 * sin(w - .7); jaw = .22 + .20 * sin(2 * w)
            hands = [Vector((.10 + .24 * cos(w), .33, .62 + .10 * cos(w))), Vector((.10 - .24 * cos(w), -.33, .62 - .10 * cos(w)))]
        if anim == "attack":                                                   # his head jumps off his neck, bites, and snaps back
            a, b, c = seg(t, 0, .34), seg(t, .34, .50), seg(t, .60, 1); k = b * (1 - c); lean = .06 + (-.30 * a + .75 * b) * (1 - c); hx = (-.06 * a + .16 * b) * (1 - c)
            sk = Vector((.02, 0, 0)) + Vector((-.05 * a * (1 - b) + .34 * k, 0, .05 * a * (1 - b) + .05 * k)); sp = (-.5 * a * (1 - b) + .1 * b) * (1 - c); jaw = .12 + (1.0 * a * (1 - seg(t, .44, .52))) * (1 - c) + .35 * bump(t, .55, .72)
            for i, m in enumerate((1, -1)): hands[i] = hands[i].lerp(Vector((-.12, m * .46, .98)), a * (1 - b)).lerp(Vector((.42, m * .22, .72)), k)
        if anim == "hurt": k = bump(t, 0, 1); lean = .06 - .45 * k; sk = Vector((-.05 * k, 0, .07 * k)); sp = -.45 * k; sy = .7 * k; hands = [h + Vector((-.08 * k, m * .10 * k, .22 * k)) for h, m in zip(hands, (1, -1))]; jaw = .1 + .5 * k
        if anim == "dance":                                                    # knees together, knees apart, hands crossing over them
            b = sin(w); hz = .37 + .035 * cos(2 * w); knees = [(1, .9 * b, 0), (1, -.9 * b, 0)]; feet = [(.02, .17, 0, 0), (.02, -.17, 0, 0)]; hands = [Vector((.24, .16 * -b, .40)), Vector((.27, .16 * b, .42))]; lean = .34; sp = -.30 + .10 * cos(2 * w); sr = .22 * sin(w); hy = .03 * sin(w); jaw = .15 + .2 * abs(sin(w))
        self.hips.location = (hx, hy, hz); self.hips.rotation_euler = (roll, 0, yaw * .6)
        up = Matrix.Rotation(-yaw * .7, 3, "Z") @ Matrix.Rotation(lean, 3, "Y") @ Matrix.Rotation(-roll * .8, 3, "X"); base = Vector((hx, hy, hz + .13)); self.chest.location = base + up @ Vector((0, 0, .06)); self.chest.rotation_euler = up.to_euler()
        self.skull.location = self.chest.location + up @ Vector((-.045, 0, .43)) + sk; self.skull.rotation_euler = (sr, sp + lean * .35, sy); self.jaw.location = (0, 0, 0); self.jaw.rotation_euler = (0, jaw, 0)
        for i, m in enumerate((1, -1)):
            x, y, z, p = feet[i]; self.feet[i].location = (x, y, z); self.feet[i].rotation_euler = (0, p, m * .15); an = Vector((x, y, z)) + Matrix.Rotation(p, 3, "Y") @ Vector((-.03, 0, .15)); hip = Vector((hx, hy, hz)) + self.hips.rotation_euler.to_matrix() @ Vector((0, m * .10, -.06)); pose_limb(self.legs[i], [hip, two(hip, an, .21, .21, knees[i]), an], up=(0, 1, .1))
            sh = self.chest.location + up @ Vector((.0, m * .255, .345)); hd = hands[i]; hd = sh + (hd - sh).normalized() * min((hd - sh).length, .445); el = two(sh, hd, .23, .22, (-.6, m * .8, -.3)); pose_limb(self.arms[i], [sh, el, hd], up=(0, 0, 1)); self.hands[i].location = hd; d = (hd - el).normalized(); self.hands[i].rotation_euler = (0, -math.asin(max(-1, min(1, d.z))), math.atan2(d.y, d.x))
        if anim in ("death", "spawn"):
            A = self.lay(self.movers); n = len(A)
            for i, o in enumerate(self.movers):
                hi = A[i].translation.z
                if anim == "death":                                            # knees give way first, the head hangs in the air for a moment
                    d = .30 if i == 0 else .05 + .16 * min(1, hi / 1.0); u = clamp((t - d) / (.62 if i else .55)); k = bounce(u); M = self.between(A[i], self.heap[i], k, 0, .8 * sin(pi * u) * (i > 2)); M.translation = A[i].translation.lerp(self.heap[i].translation, ease(u)); M.translation.z = A[i].translation.z + (self.heap[i].translation.z - A[i].translation.z) * k
                    if i == 0: M.translation.z += .05 * bump(t, .0, .30)
                else:                                                          # feet first, the head last
                    order = (1.0, .55, .40, .80, .85, .0, .06, .60, .66, .62, .70, .22, .14, .26, .18)[i]; u = clamp((t - .10 - order * .48) / .34); k = ease(u) * (1 + .16 * sin(pi * clamp((u - .55) / .45))); M = self.between(self.heap[i], A[i], k, .16 * sin(pi * u), 1.6 * (1 - u)); M.translation.z += .012 * sin(t * 70 + i * 2) * (u == 0) * clamp(t * 5)
                self.put(o, M)
            self.jaw.rotation_euler = (0, (.12 + .5 * bump(t, .1, .5)) if t < .72 and anim == "death" else .10 + .14 * abs(sin(t * 38)), 0)


SHEET, SHEET2 = (.47, .48, .56), (.20, .27, .50)
class Ghost(Rig):
    ANIMS = {"idle": (1.8, True), "walk": (.96, True), "attack": (.66, False), "hurt": (.3, False), "death": (1.6, False), "dance": (1.0, True)}
    STRIDE, SCALE, TEXTURE = 92, 1.0, 512
    def build(self):
        P = [(0, .87), (.13, .855), (.225, .79), (.285, .68), (.305, .56), (.315, .42), (.335, .25), (.36, .10), (.37, 0), (.34, 0), (.30, .25), (.26, .55), (0, .70)]
        self.body = paint(lathe(P, 28), "skin", SHEET); self.body.name = "sheet"
        for v in self.body.data.vertices: a = math.atan2(v.co.y, v.co.x); k = 1 + .035 * sin(a * 8) * clamp(1.1 - v.co.z * 1.5); v.co.x *= k * .92; v.co.y *= k
        face = [paint(blob(1, (.262, m * .108, .60 + .01 * m), (.045, .072, .112), 2, 0), "flat", INK) for m in (1, -1)] + [paint(blob(1, (.283, .0, .385), (.040, .070, .095), 2, 0), "flat", INK)]
        patch = paint(slab([(-.075, -.08), (.08, -.07), (.07, .08), (-.08, .07)], .03, .008), "cloth", (.36, .13, .12), plaid=True); patch.location = (.20, -.245, .27); patch.rotation_euler = (0, -.10, -.90)
        for o in face + [patch]: solidify(o); o.parent = self.body
        self.eyes = pivot("eyes"); [on(self.eyes, eyeball(.044, (.296, m * .106, .60 + .01 * m), (1, 0, 0), EYE.toxic)) for m in (1, -1)]
        self.hem = []
        for i in range(8):                                                     # the hem: eight loose panels, each swings by itself
            n = 5; w = math.tau / 8 * 1.10; V = []
            for q, (r, z) in enumerate(((.352, .03), (.372, -.09), (.392, -.21), (.405, -.29))):
                for j in range(n): a = w * (j / (n - 1) - .5); e = -.045 * (q == 3) * (1 - abs(j - 2) / 2) * (1 + i % 2); V += [(r * cos(a) - .352, r * sin(a), z + e)]
            m = len(V); V += [(x - .022, y * .97, z) for x, y, z in V]; F = [(q * n + j, (q + 1) * n + j, (q + 1) * n + j + 1, q * n + j + 1) for q in range(3) for j in range(n - 1)]; F += [tuple(m + x for x in f[::-1]) for f in F] + [(3 * n + j, 3 * n + j + m, 3 * n + j + 1 + m, 3 * n + j + 1) for j in range(n - 1)] + [(q * n + s, q * n + s + m, (q + 1) * n + s + m, (q + 1) * n + s) if s else ((q + 1) * n, (q + 1) * n + m, q * n + m, q * n) for q in range(3) for s in (0, n - 1)]
            o = mesh(V, F); o.name = f"hem {i}"; paint(o, "skin", SHEET); b = mesh([(x + (.012 if x > -.4 else 0), y, z) for x, y, z in [((.386 + .004) * cos(a) - .352, .390 * sin(a), z) for z in (-.16, -.215) for a in [w * (j / 4 - .5) * .985 for j in range(5)]]], [(j, j + 5, j + 6, j + 1) for j in range(4)]); paint(b, "cloth", SHEET2); b.parent = o; self.hem.append(o)
        self.arms = []
        for m in (1, -1):
            a = limb([.20, .20], [(.135, .125, .115), (.115, .105, .085)], 12); [paint(o, "skin", SHEET) for o in a]; a[0].name, a[1].name = "sleeve " + str(m), "mitten " + str(m); self.arms.append(a)
        self.shins, self.shoes = [], []
        RED = (.42, .07, .06)
        for m in (1, -1):
            o = tube([(0, 0, 0), (.30, 0, 0)], [.052, .045], 8); o["len"] = .30; o.name = f"shin {m}"; paint(o, "skin", SKIN.green); self.shins.append(o); s = pivot(f"sneaker {m}"); self.shoes.append(s)
            on(s, paint(blob(.115, (.055, 0, .080), (1.38, .84, .66), 2, .03, 4), "cloth", RED)); on(s, paint(blob(.082, (.155, 0, .062), (.85, 1.02, .66), 2, .02), "leather", (.52, .51, .47))); on(s, paint(chunk((.335, .200, .055), (.055, 0, .026), bevel=.35, wonk=.02), "leather", (.52, .51, .47)))
            on(s, paint(lathe([(0, .06), (.078, .06), (.074, .16), (.082, .185), (.058, .185), (0, .15)], 10), "cloth", RED)).location = (-.035, 0, 0); [on(s, paint(tube([(.045 + k * .036, -.045, .142 - k * .010), (.05 + k * .036, .045, .142 - k * .010)], [.012, .012], 5), "cloth", (.52, .51, .47))) for k in range(3)]
    def pose(self, anim, t):
        w = t * 2 * pi; z, x, pitch, roll, yaw, sz, sx = .47 + .02 * sin(w), 0, .03, .03 * sin(w), .05 * sin(w), 1 + .02 * sin(w - .6), 1; fl = [.10 + .09 * sin(w * 1 - i * 1.57) for i in range(8)]
        hands = [Vector((.33, .37, .62 + .03 * sin(w))), Vector((.33, -.37, .64 + .03 * sin(w + 1.2)))]; feet = [(.02, .12, 0, 0), (.0, -.12, 0, 0)]; blink = 1 if anim != "idle" or not .80 < t < .86 else .15; flat = 0; run = [1, 1]
        if anim == "walk":                                                     # on tiptoe, arms up: wooooo
            R = self.STRIDE / self.SCALE / 100 * .54; f = [tread(t + .5 * i, R, .54, .20) for i in (0, 1)]; feet = [(q, (.11, -.11)[i], h, p) for i, (q, h, p) in enumerate(f)]
            z = .46 + .05 * abs(sin(w + .6)); roll = .11 * sin(w); pitch = .13 + .04 * sin(2 * w); yaw = .10 * cos(w); fl = [.16 + .16 * sin(2 * w - i * .8) + .10 * (cos(i * pi / 4) < -.3) for i in range(8)]; hands = [Vector((.36, .33, .80 + .09 * sin(w + .6))), Vector((.36, -.33, .80 - .09 * sin(w + .6)))]
        if anim == "attack":                                                   # BOO!
            a, b, c = seg(t, 0, .36), seg(t, .36, .52), seg(t, .66, 1); k = b * (1 - c); g = a * (1 - b); z += -.10 * g + .13 * k; sz += -.16 * g + .20 * k; sx += .10 * g - .04 * k; x = -.08 * g + .24 * k; pitch = -.22 * g + .32 * k; fl = [.10 + .85 * k - .10 * g] * 8
            hands = [h.lerp(Vector((.10, m * .40, .40)), g).lerp(Vector((.46, m * .42, 1.10)), k) for h, m in zip(hands, (1, -1))]
        if anim == "hurt": k = bump(t, 0, 1); pitch = -.35 * k; sz -= .12 * k; fl = [.1 + .5 * k] * 8; hands = [h + Vector((-.1 * k, m * .1 * k, .2 * k)) for h, m in zip(hands, (1, -1))]
        if anim == "dance": roll = .16 * sin(w); yaw = .55 * sin(w); z = .47 + .05 * abs(cos(w)); fl = [.22 + .20 * sin(w - i * .8) for i in range(8)]; hands = [Vector((.20, .38, .62 + .30 * sin(w))), Vector((.20, -.38, .62 - .30 * sin(w)))]; feet = [(.0, .13, .07 * max(0, sin(w)), 0), (.0, -.13, .07 * max(0, -sin(w)), 0)]
        if anim == "death":                                                    # the air goes out, and the sneakers go home without him
            a = seg(t, .02, .16); flat = clamp((t - .12) / .30) ** 1.6; z = (.47 + .16 * a) * (1 - flat) + .03 * flat; sz = 1 + .15 * a * (1 - flat) - .955 * flat; sx = 1 + .12 * flat; fl = [.10 + .5 * a * (1 - flat) + 1.42 * flat] * 8; pitch *= 1 - flat; roll *= 1 - flat; yaw *= 1 - flat
            hands = [h.lerp(Vector((.12, m * .46, .05)), flat) for h, m in zip(hands, (1, -1))]; go = clamp((t - .34) / .66); d = 2.3 * go ** 1.5; q = go * 9; run = [1, 1]
            feet = []
            for i in (0, 1): s = tread(q + .5 * i, .5, .5, .20); feet.append(((.02 if i == 0 else 0) - .30 * bump(t, .3, .6) * 0 + .10 * go * (1 - 2 * i), (.12, -.12)[i] * (1 - go) + d + s[0] * min(1, go * 4), s[1] * min(1, go * 5), s[2] * min(1, go * 4)))
        turn = Euler((roll, pitch, yaw)); M = Matrix.LocRotScale(Vector((x, 0, z)), turn, Vector((sx, sx, sz))); N = Matrix.LocRotScale(Vector((x, 0, z)), turn, Vector((1, 1, 1)))
        self.body.location, self.body.rotation_euler, self.body.scale = (x, 0, z), turn, (sx, sx, sz); self.eyes.location = M @ Vector((0, 0, .60)) - turn.to_matrix() @ Vector((0, 0, .60 * max(blink * (1 - flat * .8), .1))); self.eyes.rotation_euler = turn; self.eyes.scale = (1, 1, max(blink * (1 - flat * .8), .1))
        for i, o in enumerate(self.hem): a = i * pi / 4 + pi / 8; o.location = N @ Vector((.352 * .92 * cos(a) * sx, .352 * sin(a) * sx, .0)); o.rotation_euler = (turn.to_matrix() @ Matrix.Rotation(a, 3, "Z") @ Matrix.Rotation(-fl[i], 3, "Y")).to_euler()
        for i, m in enumerate((1, -1)):
            sh = M @ Vector((.05, m * .19, .52)); hd = hands[i] + Vector((x, 0, 0)); hd = sh + (hd - sh).normalized() * min((hd - sh).length, .395); pose_limb(self.arms[i], [sh, two(sh, hd, .20, .20, (-.3, m * .4, -.7)), hd]); 
            for o in self.arms[i]: o.scale = (o.scale.x, 1 - .1 * flat, 1 - .70 * flat)
            q, y, h, p = feet[i]; out = pi / 2 if anim == "death" and t > .34 else 0; tn = seg(t, .28, .38) if anim == "death" else 0; self.shoes[i].location = (q, y, h); self.shoes[i].rotation_euler = (0, p, m * .18 * (1 - tn) + tn * pi / 2); an = Vector((q, y, h + .12)); top = Vector((x * .5 + q * .25, m * .11 if not tn else y, max(z + .02, .40) if not tn else h + .40)) if anim != "death" else Vector((q, y + .06 * tn, h + .12 + .28)); pose_limb([self.shins[i]], [an, top], up=(1, 0, 0))


class Hand(Rig):
    ANIMS = {"idle": (1.2, True), "walk": (.50, True), "attack": (.55, False), "hurt": (.3, False), "death": (1.15, False), "dance": (.8, True)}
    STRIDE, SCALE, TEXTURE = 88, .92, 512
    def build(self):
        G, D = SKIN.green, (.20, .25, .12); self.palm = pivot("palm"); p = lambda *o: on(self.palm, *o)
        p(paint(blob(.25, (.0, 0, 0), (1.12, 1.08, .56), 3, .05, 3), "skin", G, moles=5)); [p(paint(blob(.078, (.20, (.21, .075, -.065, -.195)[k], .045), n=2, seed=k), "skin", G)) for k in range(4)]
        p(paint(blob(.12, (-.06, .21, -.02), (1.2, .8, .7), 2), "skin", G)); p(paint(tube([(-.18, 0, 0), (-.30, 0, .02), (-.40, 0, .03)], [.155, .135, .150], 12), "skin", G, stains=.4)); [p(paint(spike((-.38, .10 * cos(a), .03 + .10 * sin(a)), (-1, .3 * cos(a), .3 * sin(a)), .09 + .03 * (k % 2), .045, n=5, rings=3), "skin", (.36, .10, .08))) for k, a in enumerate([k * 1.05 for k in range(6)])]
        p(paint(tube([(-.36, 0, .03), (-.47, 0, .045)], [.055, .050], 8), "bone", BONE)); [p(paint(blob(.052, (-.485, .038 * m, .05), n=2), "bone", BONE)) for m in (1, -1)]
        p(paint(tube([(-.235, 0, .01), (-.300, 0, .018)], [.168, .165], 14), "leather", (.15, .10, .08))); p(paint(lathe([(0, .0), (.085, .0), (.088, .035), (.070, .045), (0, .045)], 14), "silver", STUFF.silver)).location = (-.268, 0, .165); p(paint(lathe([(0, .0), (.062, .0), (.060, .006), (0, .006)], 12), "flat", (.62, .60, .50))).location = (-.268, 0, .209); p(paint(chunk((.045, .012, .008), (-.250, 0, .218), bevel=.1), "flat", INK)); p(paint(chunk((.012, .034, .008), (-.268, .015, .218), bevel=.1), "flat", INK))   # still on time
        p(eyeball(.150, (.03, .0, .155), (1, 0, .70), EYE.yellow)); p(paint(ring(.142, .034, (.03, 0, .125), (0, .10, 0), 16, 7), "skin", D)); self.lid = on(self.palm, paint(lathe([(.158, -.02), (.161, 0), (.142, .076), (.083, .139), (0, .163)], 14), "skin", D)); self.lid.name = "eyelid"; self.lid.location = (.03, 0, .155)
        self.fingers = []
        for k in range(5):
            L = ((.19, .20, .19), (.20, .23, .21), (.20, .23, .21), (.18, .20, .18), (.19, .20))[k]; r = (.064, .068, .066, .058, .070)[k]; f = limb(L, [(r, r * 1.0, r * 1.02), (r * 1.02, r * .95, r * .98), (r * .98, r * .98, r * .86)][:len(L)] if len(L) == 3 else [(r, r * 1.05, r * 1.05), (r * 1.05, r, r * .85)], 9)
            for j, o in enumerate(f): o.name = f"finger {k} {j}"; paint(o, "skin", G if j != 1 else (.245, .315, .145))
            nail = solidify(paint(chunk((.075, r * 1.25, .022), (L[-1] * .98, 0, r * .62), (0, .35, 0), bevel=.35), "bone", (.40, .36, .20))); on(f[-1], nail); self.fingers.append((f, L))
        self.seat = [Vector((.21, .205, .02)), Vector((.235, .075, .03)), Vector((.235, -.065, .03)), Vector((.205, -.195, .02)), Vector((-.02, .235, -.03))]; self.toes = [Vector((.38, .40, 0)), Vector((.52, .14, 0)), Vector((.51, -.15, 0)), Vector((.36, -.40, 0)), Vector((-.14, .46, 0))]
    def joints(self, M, k, tip, high=.15):
        (f, L), s = self.fingers[k], M @ self.seat[k]; tip = Vector(tip)
        if len(L) == 2: return [s, two(s, tip, L[0], L[1], (0, .3, 1)), tip]
        d = tip - s; a = s + Vector((d.x * .30, d.y * .30, high)); a = s + (a - s).normalized() * L[0]; return [s, a, two(a, tip, L[1], L[2], (d.x, d.y, .9)), tip]
    def pose(self, anim, t):
        w = t * 2 * pi; at, rot, lid = Vector((0, 0, .29 + .012 * sin(w))), Euler((0, -.10, 0)), -1.55; tips = [p.copy() for p in self.toes]; r = .05
        if anim == "idle":                                                     # drums its fingers: come on, come on
            for k in range(4): tips[k].z = .13 * max(0, sin(w * 2 - k * .75)) * (t < .72); 
            lid = -1.55 + (1.25 * bump(t, .80, .95)); rot = Euler((.03 * sin(w), -.10, .05 * sin(w)))
        if anim == "walk":
            R = self.STRIDE / self.SCALE / 100 * .55; at.z = .29 + .045 * sin(2 * w + .5); rot = Euler((.08 * sin(w), -.06 + .10 * sin(2 * w), .07 * sin(w + 1)))
            for k, ph in enumerate((0, .5, .08, .58, .30)): q, h, _ = tread(t + ph, R, .55, .19); tips[k] += Vector((q * (.9 if k < 4 else .8), 0, h))
        if anim == "attack":                                                   # rears up on its wrist, and slap
            a, b, c = seg(t, 0, .40), seg(t, .40, .56), seg(t, .68, 1); g, k = a * (1 - b), b * (1 - c); at += Vector((-.12 * g + .22 * k, 0, .24 * g - .20 * k)); rot = Euler((0, -.10 - .95 * g + .12 * k, 0)); lid = -1.55 - .3 * g + .7 * k
            for i in range(5): up = Vector((self.toes[i].x * .55 + .10, self.toes[i].y * 1.15, .86 if i < 4 else .55)); dn = Vector((self.toes[i].x * 1.25 + .16, self.toes[i].y * 1.12, .02)); tips[i] = tips[i].lerp(up + Vector((0, 0, .04 * sin(t * 40 + i * 2))), g).lerp(dn, k)
        if anim == "hurt": k = bump(t, 0, 1); at.z -= .10 * k; rot = Euler((.25 * k, .2 * k, 0)); lid = -1.55 + 1.2 * k; tips = [p * (1 + .18 * k) for p in tips]
        if anim == "dance": rot = Euler((.22 * sin(w), -.10, .35 * sin(w))); at.z += .05 * abs(sin(w)); tips = [p + Vector((0, 0, .16 * max(0, sin(w + (k % 2) * pi)))) for k, p in enumerate(tips)]; lid = -1.1 + .4 * sin(w)
        turned = 0
        if anim == "death":                                                    # rolls onto its side, shakes, and says goodbye: thumbs up
            turned = seg(t, .0, .34); at = at.lerp(Vector((0, 0, .27)), turned) + Vector((0, 0, .26 * bump(t, 0, .34))); rot = Euler((1.50 * turned, -.10 * (1 - turned), 0)); lid = -1.55 + 1.25 * seg(t, .35, .55)
        self.palm.location, self.palm.rotation_euler = at, rot; self.lid.rotation_euler = (0, lid, 0); M = Matrix.LocRotScale(at, rot, Vector((1, 1, 1)))
        for k in range(5):
            J = self.joints(M, k, tips[k])
            if turned:
                s = self.seat[k]; shake = .05 * sin(t * 55 + k * 2) * bump(t, .28, .58); fist = seg(t, .46, .64)
                open_ = [s, s + Vector((.19, s.y * .15, .03)), s + Vector((.35, s.y * .3 + shake, .02 + shake)), s + Vector((.49, s.y * .45 + shake, -.03 + shake))]; shut = [s, s + Vector((.15, 0, -.10)), s + Vector((.06, 0, -.235)), s + Vector((-.06, 0, -.17))]
                if k == 4: open_ = [s, s + Vector((.05, .15, .0)), s + Vector((.12, .28 + shake, .0))]; shut = [s, s + Vector((.03, .155, .02)), s + Vector((.06, .31 + .02 * sin(t * 30) * (t > .62) * (1 - t), .03))]
                B = [M @ (a.lerp(b, fist)) for a, b in zip(open_, shut)]; J = [a.lerp(b, turned) for a, b in zip(J, B)]
            pose_limb(self.fingers[k][0], J, up=(0, -turned, 1 - turned * .9))


class Coffin(Rig):
    ANIMS = {"idle": (1.4, True), "walk": (.56, True), "attack": (.70, False), "hurt": (.3, False), "death": (1.2, False), "dance": (.9, True)}
    STRIDE, SCALE, TEXTURE = 118, .98, 1024
    def outline(self, k=1, z0=0): W, H = .70 * k, 1.12; c = H / 2; return [(y, z0 + c + (z - c) * k) for y, z in ((-W * .30, 0), (W * .30, 0), (W * .50, H * .68), (W * .30, H), (-W * .30, H), (-W * .50, H * .68))]
    def build(self):
        WD, LD, IN = (.25, .135, .085), (.33, .18, .105), (.30, .09, .13); self.box, self.lid, self.head = pivot("box"), pivot("lid"), pivot("head"); self.lid.parent = self.box
        O, I = self.outline(), self.outline(.84); n = 6; X0, X1 = -.20, .15; V = [(X1, y, z) for y, z in O] + [(X0, y * .92, z) for y, z in O] + [(X1, y, z) for y, z in I] + [(X0 + .07, y * .95, z) for y, z in I]
        shell = mesh(V, [(i, i + n, (i + 1) % n + n, (i + 1) % n) for i in range(n)] + [tuple(range(n, 2 * n))] + [(i, (i + 1) % n, (i + 1) % n + 2 * n, i + 2 * n) for i in range(n)] + [(i + 2 * n, (i + 1) % n + 2 * n, (i + 1) % n + 3 * n, i + 3 * n) for i in range(n)] + [tuple(range(4 * n - 1, 3 * n - 1, -1))])
        m = shell.modifiers.new("b", "BEVEL"); m.width, m.segments, m.limit_method, m.angle_limit = .018, 2, "ANGLE", .5; bpy.context.view_layer.objects.active = shell; [o.select_set(o == shell) for o in bpy.context.scene.objects]; bpy.ops.object.modifier_apply(modifier="b"); shell["flat"] = 1; on(self.box, paint(shell, "wood", WD, stains=.3))
        on(self.box, paint(slab([(y, z) for y, z in self.outline(.835)], .02, 0, X0 + .085), "silk", IN)); [on(self.box, paint(blob(.032, (X0 + .10, y, z), (.5, 1, 1), 1), "silk", (.36, .12, .17))) for y in (-.12, .0, .12) for z in (.28, .52, .76)]
        for s in (1, -1): on(self.box, paint(tube([(.02, s * .325, .62), (.02, s * .372, .60), (.02, s * .372, .46), (.02, s * .300, .44)], [.022] * 4, 6), "gold", (.42, .30, .11)))
        L = paint(slab([(y + .37, z) for y, z in self.outline(1.05)], .075, .022, .045), "wood", LD, stains=.25); on(self.lid, L); L.name = "lid"
        for o in (chunk((.03, .062, .40), (.093, .37, .66), bevel=.25), chunk((.03, .24, .062), (.093, .37, .73), bevel=.25)): on(self.lid, paint(o, "gold", (.50, .36, .13)))
        [on(self.lid, paint(blob(.024, (.088, .37 + y, z), n=1), "gold", (.42, .30, .11))) for y, z in ((-.16, .10), (.16, .10), (-.28, .74), (.28, .74), (-.16, 1.05), (.16, 1.05))]
        for k in range(4): on(self.lid, paint(tube([(-.035, .715, .50 + k * .058), (.05, .752 - abs(k - 1.5) * .006, .50 + k * .058), (.105, .705, .50 + k * .058)], [.027, .030, .024], 6), "skin", SKIN.green))         # somebody holds it shut from inside
        g = SKIN.green; h = lambda *o: on(self.head, *o); h(paint(blob(.185, (0, 0, .0), (1, 1.04, 1.02), 3, .05, 5), "skin", g, moles=4)); h(paint(chunk((.17, .22, .09), (.075, 0, -.115), bevel=.3, seed=3), "skin", g)); h(paint(blob(.09, (.135, 0, -.075), (.5, 1.1, .50), 2), "flat", (.13, .035, .04)))
        h(eyeball(.074, (.135, .080, .055), (1, .15, .1), EYE.yellow)); h(eyeball(.058, (.145, -.080, .045), (1, -.15, .1), EYE.yellow)); [h(paint(chunk((.03, .042, .045 + .012 * (k % 2)), (.172 - .012 * abs(k - 1), (k - 1) * .055, -.045), bevel=.25, seed=k), "bone", STUFF.tooth)) for k in range(3)]; [h(paint(chunk((.03, .042, .040), (.170, (k - .5) * .065, -.105), bevel=.25, seed=k + 5), "bone", STUFF.tooth)) for k in range(2)]
        h(paint(blob(.045, (.185, 0, .0), (1, .9, .8), 2), "skin", (.30, .35, .17))); [h(paint(spike((-.02, y, .17), (-.2, y * 2, 1), .13, .030, (-.4, 0, 0), 5, 4), "hair", (.18, .12, .08))) for y in (-.08, -.02, .05, .10)]
        pts = [(L_ / 30, .058 * cos(L_ * 1.257), .058 * sin(L_ * 1.257)) for L_ in range(31)]; self.spring = paint(tube(pts, [.016] * 31, 5), "silver", STUFF.steel); self.spring.name = "spring"
        self.flower = pivot("flower"); f = lambda *o: on(self.flower, *o); f(paint(tube([(0, 0, 0), (0, 0, .20)], [.050, .042], 8), "skin", g)); f(paint(blob(.062, (0, 0, .24), (1, 1.1, 1), 2), "skin", g)); f(paint(tube([(.04, .0, .18), (.045, .01, .36), (.03, .02, .50)], [.014, .013, .011], 5), "hair", (.16, .30, .09))); f(paint(blob(.042, (.035, .02, .52), n=2), "gel", (.55, .42, .10)))
        for k in range(6): a = k * pi / 3; f(paint(blob(.048, (.035 + .02, .02 + .072 * cos(a), .52 + .072 * sin(a)), (.5, 1, 1), 1), "gel", (.52, .28, .44)))
        self.legs, self.feet = [], []
        for m in (1, -1):
            l = limb([.20, .19], [(.088, .085, .075), (.078, .066, .055)], 9); l[0].name, l[1].name = f"thigh {m}", f"shin {m}"; paint(l[0], "cloth", CLOTH.denim, stains=.4); paint(l[1], "skin", g, moles=2); self.legs.append(l); q = pivot(f"foot {m}"); self.feet.append(q)
            on(q, paint(blob(.105, (.045, 0, .060), (1.42, .88, .60), 2, .05, 3), "skin", g)); [on(q, paint(blob(.036 - .004 * k, (.180 - .014 * k, m * (-.055 + k * .036), .040), n=2), "skin", g)) for k in range(4)]; on(q, paint(tube([(-.03, 0, .05), (-.03, 0, .13)], [.055, .052], 8), "skin", g))
            if m > 0: on(q, paint(slab([(-.04, -.05), (.04, -.05), (.04, .05), (-.04, .05)], .008, 0), "bone", (.52, .47, .36))); q.children[-1].location = (.245, -.03, .10); q.children[-1].rotation_euler = (0, -.5, 0); on(q, paint(tube([(.19, -.02, .05), (.235, -.03, .075)], [.006, .006], 4), "flat", INK))      # a tag on his toe
    def pose(self, anim, t):
        w = t * 2 * pi; z, x, pitch, roll, yaw, gap = .335 + .012 * sin(w), 0, .02, .025 * sin(w), 0, .05 + .05 * max(0, sin(w)); feet = [(.04, .12, 0, 0), (.0, -.12, 0, 0)]; out, look, fl = 0, 0, 0
        if anim == "idle": gap = .06 + .34 * bump(t, .45, .85); out = .10 * bump(t, .5, .85)
        if anim == "walk":
            R = self.STRIDE / self.SCALE / 100 * .42; f = [tread(t + .5 * i, R, .42, .22) for i in (0, 1)]; feet = [(q, (.115, -.115)[i], h, p) for i, (q, h, p) in enumerate(f)]
            z = .335 + .055 * abs(sin(w + .9)); roll = .13 * sin(w + .3); pitch = .15 + .03 * sin(2 * w); yaw = .12 * cos(w); gap = .16 + .20 * abs(sin(w - .3)); out = .04
        if anim == "attack":                                                   # the lid flies open and the tenant says hello
            a, b, c = seg(t, 0, .30), seg(t, .30, .44), seg(t, .64, 1); g, k = a * (1 - b), b * (1 - c); pitch = .02 - .24 * g + .20 * k; x = -.05 * g + .10 * k; gap = .05 * (1 - k) + 2.0 * seg(t, .26, .42) * (1 - seg(t, .74, 1)); out = .74 * k * (1 + .12 * sin((t - .44) * 34) * (t > .44) * (1 - c)); look = .35 * sin((t - .44) * 26) * k; z -= .03 * g
        if anim == "hurt": k = bump(t, 0, 1); pitch = -.26 * k; gap = .05 + .7 * k; roll = .12 * k
        if anim == "dance": roll = .26 * sin(w); yaw = .30 * sin(w); z = .33 + .04 * abs(cos(w)); gap = .1 + .5 * max(0, sin(2 * w)); feet = [(.02, .125, .10 * max(0, -sin(w)), 0), (.0, -.125, .10 * max(0, sin(w)), 0)]
        dead = 0
        if anim == "death":                                                    # timber! a last kick, and a flower
            u = clamp((t - .06) / .40); dead = bounce(u); x = -.10 * ease(u); pitch = -.24 * bump(t, 0, .12) * 0 - (pi / 2) * dead; z = .335 * (1 - dead) + .205 * dead; gap = .05 + 1.95 * seg(t, .40, .56) - .10 * bump(t, .56, .70); fl = seg(t, .62, .82)
        E = Euler((roll, pitch, yaw)); M = Matrix.LocRotScale(Vector((x, 0, z)), E, Vector((1, 1, 1))); self.box.location, self.box.rotation_euler = (x, 0, z), E; self.lid.location = (.152, -.37, 0); self.lid.rotation_euler = (0, 0, -gap)
        s0 = Vector((-.09, 0, .80)); hd = s0 + Vector((.105 + out, 0, .06 * sin(pi * clamp(out / .8)))); a, b = M @ s0, M @ (hd - Vector((.12, 0, .02))); self.head.location = M @ hd; self.head.rotation_euler = Euler((roll + look, pitch, yaw + look * .5))
        if (b - a).length < .03: b = a + (M.to_3x3() @ Vector((.03, 0, 0)))
        self.spring["len"] = 1.0; pose_limb([self.spring], [a, b]); self.spring.scale = ((b - a).length, 1, 1)
        q = M @ Vector((.0, .10, .60)); self.flower.location = q + Vector((0, 0, -.02)); self.flower.scale = (max(fl, .01),) * 3; self.flower.rotation_euler = (.12 * sin(t * 24) * fl, .1, 0)
        for i, m in enumerate((1, -1)):
            q, y, h, p = feet[i]; hip = M @ Vector((-.02, m * .115, .02)); kn = (1, m * .15, 0)
            if dead:
                kick = bump(t, .30, .75); L = M @ Vector((.02 + .22 * kick * (1 if i else .6), m * .13, -.34 + .10 * kick)); g = Vector((q, y, h)).lerp(L, seg(t, .06, .40)); rot = Euler((0, pitch - .15 + .5 * kick * sin(t * 30 + i * 2), 0)); self.feet[i].location = g; self.feet[i].rotation_euler = rot; an = g + rot.to_matrix() @ Vector((-.03, 0, .12)); pose_limb(self.legs[i], [hip, two(hip, an, .20, .19, M.to_3x3() @ Vector((1, 0, .0))), an], up=(0, 1, 0)); continue
            self.feet[i].location = (q + x * .4, y, h); self.feet[i].rotation_euler = (0, p, m * .16); an = Vector((q + x * .4, y, h)) + Matrix.Rotation(p, 3, "Y") @ Vector((-.03, 0, .12)); pose_limb(self.legs[i], [hip, two(hip, an, .20, .19, kn), an], up=(0, 1, 0))


ORANGE = (.50, .19, .035)
class Scarecrow(Rig):
    ANIMS = {"idle": (1.6, True), "walk": (.66, True), "attack": (.66, False), "hurt": (.3, False), "death": (1.3, False), "dance": (.8, True)}
    STRIDE, SCALE, TEXTURE = 96, .96, 1024
    def build(self):
        ST, WD = (.50, .38, .16), (.27, .19, .12); self.pole, self.chest, self.head, self.crow = pivot("pole"), pivot("chest"), pivot("head"), pivot("crow"); c = lambda *o: on(self.chest, *o); h = lambda *o: on(self.head, *o); k_ = lambda *o: on(self.crow, *o)
        on(self.pole, paint(tube([(0, 0, .02), (0, 0, .30), (0, 0, .62)], [.052, .058, .060], 9), "wood", WD)); on(self.pole, paint(lathe([(0, 0), (.085, 0), (.095, .045), (.075, .075), (0, .08)], 12), "leather", (.12, .10, .10))); on(self.pole, paint(tube([(0, .055 * cos(a * 1.1), .10 + a * .0125) if False else (.075 * cos(a * .9), .075 * sin(a * .9), .11 + a * .0105) for a in range(29)], [.014] * 29, 5), "silver", STUFF.steel)); on(self.pole, paint(chunk((.10, .42, .05), (0, 0, .425), bevel=.3), "metal", STUFF.iron))
        c(paint(lathe([(0, -.02), (.165, -.02), (.215, .03), (.205, .15), (.195, .28), (.175, .38), (.095, .44), (0, .45)], 14), "cloth", (.33, .13, .10), plaid=True, stains=.4)).scale = (.86, 1.08, 1); [c(paint(spike((.14 * cos(a), .17 * sin(a), .0), (cos(a) * .7, sin(a) * .7, -1), .16 + .04 * (k % 3), .035, (0, 0, -.2), 5, 3), "hair", ST)) for k, a in enumerate([k * .70 for k in range(9)])]
        c(paint(chunk((.018, .12, .12), (.180, .085, .17), (0, -.08, .30), bevel=.2), "cloth", (.18, .25, .32))); [c(paint(blob(.020, (.182, -.0, .10 + k * .10), n=1), "bone", BONE)) for k in range(3)]; [c(paint(spike((.10 * cos(a), .11 * sin(a), .42), (cos(a), sin(a), .55), .12, .030, n=5, rings=3), "hair", ST)) for a in [k * .9 for k in range(7)]]
        self.arms, self.gloves = [], []
        for m in (1, -1):
            a = limb([.23, .22], [(.090, .080, .078), (.080, .080, .092)], 10); [paint(o, "cloth", (.33, .13, .10), plaid=True) for o in a]; a[0].name, a[1].name = f"sleeve {m}", f"cuff {m}"; self.arms.append(a); g = pivot(f"glove {m}"); self.gloves.append(g)
            [on(g, paint(spike((-.03, .045 * cos(q), .045 * sin(q)), (.9, .5 * cos(q), .5 * sin(q)), .15, .026, n=5, rings=3), "hair", ST)) for q in [j * 1.05 for j in range(6)]]; on(g, paint(blob(.074, (.07, 0, 0), (1.1, .9, 1), 2), "leather", (.36, .27, .13))); [on(g, paint(tube([(.10, 0, z), (.17, -m * .01, z * 1.35), (.225, -m * .035, z * 1.4)], [.028, .027, .021], 6), "leather", (.36, .27, .13))) for z in (.045, 0, -.045)]
        # the head: a carved pumpkin, lit from inside
        n, mm, R, sq = 24, 9, .285, .84; V, F = [], []
        for j in range(mm + 1):
            t = pi * j / mm; r_, z = sin(t) ** .8 * R, -cos(t) * R * sq * (1 - .12 * sin(t))
            for i in range(n): a = i * math.tau / n; k = 1 - .13 * (cos(a * 4 + pi) * .5 + .5) ** 2; V.append((r_ * k * cos(a), r_ * k * sin(a), z + R * sq))
        for j in range(mm):
            for i in range(n): F.append((j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i))
        from mathutils.bvhtree import BVHTree
        tree = BVHTree.FromPolygons([Vector(v) for v in V], F); b = h(paint(mesh(V, F), "skin", ORANGE, moles=2)); b["sharp"] = 70; b.name = "pumpkin"; self.skullmesh = b
        def cut(pts, col=((1, .88, .32), (.85, .48, .06)), up=.012):
            P = [Vector((0, y * R, z * R + R * sq)) for y, z in pts]; P = [P[i].lerp(P[(i + 1) % len(P)], f) for i in range(len(P)) for f in (0, .34, .67)]; mid = sum(P, Vector()) / len(P); q = lambda p: (tree.ray_cast(Vector((2, p.y, p.z)), Vector((-1, 0, 0)))[0] or p); k = len(P); h(paint(mesh([q(p) + Vector((up, 0, 0)) for p in P] + [q(p) - Vector((.05, 0, 0)) for p in P] + [q(mid) + Vector((up * 1.4, 0, 0))], [(2 * k, i, (i + 1) % k) for i in range(k)] + [(i, i + k, (i + 1) % k + k, (i + 1) % k) for i in range(k)]), "flat", col[0]))
        cut([(.14, .14), (.56, .26), (.48, .56), (.22, .40)]); cut([(-.14, .14), (-.22, .40), (-.48, .56), (-.56, .26)]); cut([(-.07, .02), (.07, .02), (0, .14)])
        up = [(-.66, .02), (-.40, -.14), (-.30, -.05), (-.20, -.19), (0, -.22), (.10, -.11), (.20, -.19), (.40, -.14), (.66, .02)]
        for i in range(len(up) - 1): lo = lambda y: min(-.30, -.54 + .60 * y * y); cut([up[i], (up[i][0], lo(up[i][0])), (up[i + 1][0], lo(up[i + 1][0])), up[i + 1]])
        self.hat = wear("straw hat", [paint(lathe([(x * .37, y * .37) for x, y in ((.60, .10), (.63, .015), (.99, -.02), (1.02, .02), (.97, .05), (.67, .075), (.62, .14), (.50, .62), (.34, .70), (.12, .66), (0, .67))], 18), "hair", (.42, .31, .13), sharp=40), paint(lathe([(x * .37, y * .37) for x, y in ((.652, .085), (.668, .10), (.622, .24), (.598, .25))], 18), "cloth", (.30, .06, .07), sharp=40)])
        settle(self.hat, [b], (-.04, .02, R * 2), (-.10, -.12)); [on(self.head, o) for o in self.hat]; self.seat = self.hat[0].matrix_basis.copy(); self.fuse = h(paint(tube([(-.22, -.06, R * sq * .95), (-.33, -.09, R * sq * 1.05), (-.38, -.02, R * sq * .85)], [.020, .018, .016], 6), "cloth", (.46, .40, .28))); self.fuse.name = "fuse"
        BL = (.105, .095, .15); k_(paint(blob(.105, (0, 0, .085), (1.35, .85, .95), 2), "fur", BL)); k_(paint(blob(.078, (.105, 0, .185), n=2), "fur", BL)); k_(paint(spike((.165, 0, .180), (1, 0, -.12), .125, .034, n=6, rings=3), "leather", (.46, .27, .07))); [k_(eyeball(.024, (.150, m * .046, .215), (1, m * .6, .2), EYE.yellow)) for m in (1, -1)]; k_(paint(chunk((.17, .095, .035), (-.165, 0, .075), (0, .25, 0), bevel=.3), "fur", BL)); [k_(paint(tube([(.01, m * .035, .03), (.015, m * .035, -.01)], [.012, .012], 4), "leather", (.46, .27, .07))) for m in (1, -1)]
        self.wings = []
        for m in (1, -1): o = slab([(0, -.05), (.10, -.065), (.21, -.02), (.25, .05), (.17, .055), (.08, .065), (0, .05)], .026, .008); o.data.transform(Matrix(((0, 0, 1, 0), (0, m, 0, 0), (1, 0, 0, 0), (0, 0, 0, 1)))); o.data.update(); [o.data.flip_normals() if m > 0 else None]; o.name = f"wing {m}"; paint(o, "fur", BL); o.parent = self.crow; self.wings.append(o)
    def pose(self, anim, t):
        w = t * 2 * pi; hop, x, pitch, roll, yaw, sq = 0, 0, .03 * sin(w), .05 * sin(w), .04 * sin(w), .012 * sin(2 * w); hp, hr, hy = .03 * sin(w + 1), .10 * sin(w + .4), .16 * sin(w * 1); A = [Vector((.04, .47, .06 * sin(w))), Vector((.04, -.47, -.06 * sin(w)))]; fl, cz = .10 + .1 * max(0, sin(4 * w)) * (t > .7), 0
        if anim == "walk":                                                     # boing
            air = clamp((t - .16) / .62); up = 4 * air * (1 - air); hop = .30 * up; sq = -.13 * bump(t, 0, .20) - .12 * bump(t, .78, 1.0); x = (self.STRIDE / self.SCALE / 100) * ((ease(air) if False else air) - t); pitch = .16 * cos(pi * air) + .03; roll = .05 * sin(w); hp = -.24 * cos(pi * air + .5); hr = .12 * sin(w)
            fa = .16 - .34 * cos(pi * air); A = [Vector((.02, .45, .26 * (up - .3) + .05)), Vector((.02, -.45, .26 * (up - .3) + .05))]; fl = 1.0 * up; cz = .03 * up
        if anim == "attack":                                                   # winds up his head like a top, then slaps you with both arms
            a, b, c = seg(t, 0, .38), seg(t, .38, .56), seg(t, .70, 1); g, k = a * (1 - b), b * (1 - c); yaw = -1.0 * g + (.9 * k); hy = -1.2 * g + 2 * pi * seg(t, .36, .74) + .2 * k * 0; hy = hy if t < .999 else 0; pitch = -.16 * g + .30 * k; x = .14 * k; hop = .12 * bump(t, .32, .56); A = [q.lerp(Vector((.42, m * .22, .10)), k) for q, m in zip(A, (1, -1))]; fl = 1.2 * bump(t, .2, .8); cz = .05 * bump(t, .2, .85)
        if anim == "hurt": k = bump(t, 0, 1); pitch = -.35 * k; hr = .5 * k; hp = -.3 * k; fl = 1.2 * k; cz = .1 * k
        if anim == "dance": roll = .30 * sin(w); hop = .10 * abs(cos(w)); hr = -.22 * sin(w); A = [Vector((.05, .42, .16 * sin(w) - .08)), Vector((.05, -.42, -.16 * sin(w) - .08))]; yaw = .35 * sin(w); fl = .5 + .5 * sin(2 * w); cz = .06 * abs(cos(w))
        dead = clamp((t - .16) / .44) if anim == "death" else 0; fall = bounce(dead) if dead else 0
        if anim == "death": roll *= 1 - dead; yaw = 0; hr *= 1 - dead; hy *= 1 - dead; pitch = -.10 * bump(t, 0, .3) - 1.52 * fall; A = [q.lerp(Vector((-.05, m * .40, .24)), ease(dead)) for q, m in zip(A, (1, -1))]
        E = Euler((roll, pitch, yaw)); foot = Vector((x - .18 * fall * 0, 0, hop + .10 * fall)); N = Matrix.LocRotScale(foot, E, Vector((1, 1, 1))); self.pole.location, self.pole.rotation_euler = foot, E; M = Matrix.LocRotScale(N @ Vector((0, 0, .47 + sq * 1.2)), E, Vector((1, 1, 1))); self.chest.location, self.chest.rotation_euler, self.chest.scale = M.translation, E, (1, 1, 1)
        for i, m in enumerate((1, -1)):
            sh = M @ Vector((0, m * .17, .345)); hd = M @ (Vector((0, m * .17, .345)) + Vector((A[i].x, A[i].y - m * .02, A[i].z)).normalized() * min(.445, A[i].length)); el = two(sh, hd, .23, .22, (-.4, 0, -.6)); pose_limb(self.arms[i], [sh, el, hd]); self.gloves[i].location = hd; d = (hd - el).normalized(); self.gloves[i].rotation_euler = (0, -math.asin(max(-1, min(1, d.z))), math.atan2(d.y, d.x))
        for o in self.hat: o.matrix_basis = self.seat; o["loose"] = 0.0
        H = N @ Vector((0, 0, .885 + sq * 1.5)); self.head.location, self.head.rotation_euler = H, Euler((roll + hr, pitch * .6 + hp, yaw + hy))
        if anim == "death":                                                    # the head pops off, rolls in front of your feet and starts to tremble
            bpy.context.view_layer.update(); W0 = self.head.matrix_world @ self.seat; u = clamp((t - .10) / .55); h = (1 - u) ** 1 * 4 * u * .55 + .10 * abs(sin(pi * clamp((t - .65) / .16))) * (t > .65) * (t < .81); p = H.lerp(Vector((.42, -.10, .015)), ease(u)); p.z = (H.z) * (1 - u) ** 1.3 + .015 * u + h * .9; tr = .05 * sin(t * 90) * seg(t, .74, 1); self.head.location = p; r0 = self.head.rotation_euler.copy(); e = 1 - ease(clamp(u * 3)); self.head.rotation_euler = Euler((r0.x * e + tr, r0.y * e + 2 * pi * ease(u) - tr, r0.z * e - .25 * u + tr)); fly(self.hat, W0, (.62, .78, .02), clamp(t / .75), 1.9)
        S = M @ Vector((-.02, .42, .40)); cr = Vector((S.x, S.y, S.z + cz)); cy = .15 * sin(w)
        if anim == "death": q_ = ease(clamp(t / .9)); cr = cr + Vector((-.25 * q_, 1.1 * q_, 1.5 * q_ ** 1.8)) ; fl = (.9 + .9 * sin(t * 46)) * clamp(t * 6); cy = .9 * clamp(t * 3)
        self.crow.location = cr; self.crow.rotation_euler = (0, -.12 * (cz > .05), cy); s_ = 1 if anim != "death" else 1 - .98 * seg(t, .80, 1); self.crow.scale = (s_, s_, s_)
        for o, m in zip(self.wings, (1, -1)): o.location = (-.02, m * .062, .135); o.rotation_euler = (m * (fl * 1.15 - 1.20), 0, m * -.30)


class Bog(Rig):
    ANIMS = {"idle": (2.0, True), "walk": (1.1, True), "attack": (.95, False), "hurt": (.35, False), "death": (1.8, False), "dance": (1.0, True)}
    STRIDE, SCALE, TEXTURE = 104, 1.0, 1024
    def build(self):
        MUD, WEED, BEL = (.225, .305, .15), (.17, .30, .08), (.37, .40, .21); self.torso, self.head, self.jaw, self.hips = pivot("torso"), pivot("head"), pivot("jaw"), pivot("hips"); c = lambda *o: on(self.torso, *o); h = lambda *o: on(self.head, *o); self.jaw.parent = self.head
        self.belly = c(paint(blob(.36, (.0, 0, .24), (.95, 1.06, 1.05), 3, .05, 4), "skin", MUD, moles=7)); front = c(paint(blob(.27, (.135, 0, .20), (.82, .98, 1.05), 3, .03, 6), "skin", BEL, moles=3)); c(paint(blob(.30, (-.05, 0, .58), (.95, 1.38, .72), 3, .06, 8), "skin", MUD, moles=4))
        for k in range(16): a = k * 2.4; y, z = .40 * cos(a), .52 + .24 * (k / 16); c(paint(tube([(-.10 - .15 * abs(sin(a)), y, z), (-.20 - .15 * abs(sin(a)), y * 1.10, z - .13), (-.17 - .15 * abs(sin(a)), y * 1.08, z - .27)], [.040, .036, .010], 6), "hair", WEED if k % 3 else (.24, .30, .08)))       # weeds down his back
        h(paint(blob(.30, (.02, 0, .13), (1.05, 1.28, .74), 3, .05, 3), "skin", MUD, moles=5)); h(paint(tube([(.23, y, .035 - .15 * y * y) for y in (-.30, -.20, -.10, 0, .10, .20, .30)], [.03, .052, .058, .060, .058, .052, .03], 8), "skin", (.26, .35, .17)))
        for m, r in ((1, .115), (-1, .100)): h(paint(blob(r * 1.18, (.075, m * .185, .325), (.9, 1, 1), 2), "skin", (.20, .28, .13))); h(eyeball(r, (.125, m * .185, .335), (1, m * .1, .05), EYE.yellow)); h(paint(tube([(.13, m * .08, .425), (.17, m * .19, .465), (.10, m * .30, .415)], [.022, .036, .018], 6), "hair", WEED))
        [h(paint(spike((.245 - .22 * y * y, y, -.005), (.1, 0, -1), .105 + .03 * (k % 2), .034, n=6, rings=4), "bone", STUFF.tooth)) for k, y in enumerate((-.22, -.13, .10, .21))]; [h(paint(blob(.016, (.315, m * .045, .10), n=1), "flat", INK)) for m in (1, -1)]
        for k in range(9): y = -.24 + k * .06; h(paint(tube([(-.02, y, .335), (-.14, y * 1.25, .36), (-.27, y * 1.3, .22), (-.30, y * 1.3, .02)], [.035, .040, .034, .010], 6), "hair", WEED if k % 2 else (.25, .31, .09)))
        h(paint(lathe([(0, 0), (.13, 0), (.125, .012), (0, .016)], 12), "hair", (.13, .33, .11))).location = (-.05, .06, .35); [h(paint(spike((-.05, .06, .362), (.6 * cos(a), .6 * sin(a), .8), .085, .028, n=5, rings=3), "gel", (.54, .24, .40))) for a in [k * 1.257 for k in range(5)]]; h(paint(blob(.026, (-.05, .06, .40), n=1), "gel", (.56, .42, .10)))          # a water lily: he likes to look nice
        j = lambda *o: on(self.jaw, *o); j(paint(blob(.24, (.085, 0, -.03), (.98, 1.22, .42), 3, .03, 5), "skin", (.26, .35, .17))); j(paint(blob(.19, (.095, 0, .018), (.98, 1.20, .25), 2, 0), "flat", (.15, .035, .045))); [j(paint(spike((.275 - .22 * y * y, y, .005), (.1, 0, 1), .085, .030, n=6, rings=4), "bone", STUFF.tooth)) for y in (-.17, -.03, .16)]
        on(self.hips, paint(blob(.29, (0, 0, 0), (.92, 1.12, .66), 2, .05, 2), "skin", MUD))
        # the flamingo: a swimming ring that sits tight round his middle
        RG = (.52, .19, .30); m_, n_ = 28, 12; V = []; from mathutils.bvhtree import BVHTree
        bpy.context.view_layer.update(); S = [self.belly, front]; T = [BVHTree.FromPolygons([o.matrix_world @ v.co for v in o.data.vertices], [p.vertices for p in o.data.polygons]) for o in S]; r = .095; z0 = .125
        for i in range(m_):
            a = i * math.tau / m_; d = Vector((cos(a), sin(a), 0)); R = 0
            for zz in (-.10, -.05, 0, .05, .10):
                for tr in T: q = tr.ray_cast(Vector((0, 0, z0 + zz)) + d * 2, -d)[0]; R = max(R, ((q.x ** 2 + q.y ** 2) ** .5 - (r - max(0, r * r - zz * zz) ** .5)) if q else 0)
            V += [d * (R + r + .006 + r * cos(b)) + Vector((0, 0, z0 + r * sin(b))) for b in [k * math.tau / n_ for k in range(n_)]]
        ring_ = paint(mesh(V, [(i * n_ + k, ((i + 1) % m_) * n_ + k, ((i + 1) % m_) * n_ + (k + 1) % n_, i * n_ + (k + 1) % n_) for i in range(m_) for k in range(n_)]), "gel", RG, shift=-.05); X = max(v.x for v in V)
        neck = paint(tube([(X - .10, 0, z0 + .05), (X + .02, 0, z0 + .17), (X + .10, 0, z0 + .30), (X + .06, 0, z0 + .44), (X + .13, 0, z0 + .50)], [.085, .070, .056, .056, .062], 10), "gel", RG); hd = paint(blob(.088, (X + .15, 0, z0 + .515), (1.15, .88, .92), 2, .02), "gel", RG); beak = [paint(spike((X + .22, 0, z0 + .505), (1, 0, -.35), .10, .045, (0, 0, -.35), 7, 4), "bone", (.52, .48, .40)), paint(blob(.030, (X + .305, 0, z0 + .445), (1, .9, 1.1), 1), "flat", INK)]; ey = [paint(blob(.020, (X + .185, m * .070, z0 + .545), n=1), "flat", INK) for m in (1, -1)]
        tail = [paint(spike((-X + .02 + .10, y, z0 + .06), (-.8, y * 2, .9), .19, .055, (0, 0, .3), 7, 4), "gel", RG) for y in (-.05, .05)]
        self.ring = wear("flamingo ring", [ring_, neck, hd, *beak, *ey, *tail], loose=.05); self.float = pivot("float", self.torso); [on(self.float, o) for o in self.ring]
        self.arms, self.hands, self.legs, self.feet = [], [], [], []
        for m in (1, -1):
            a = limb([.36, .36], [(.150, .150, .125), (.130, .150, .115)], 11); a[0].name, a[1].name = f"arm {m}", f"forearm {m}"; paint(a[0], "skin", MUD, moles=2); paint(a[1], "skin", (.20, .28, .13), moles=3); [on(a[1], paint(tube([(x, m * .02, -.09), (x + .02, 0, -.15), (x - .02, m * .03, -.21 + .03 * q)], [.034, .028, .009], 5), "hair", WEED)) for q, x in enumerate((.08, .18, .28))]; self.arms.append(a)
            g = pivot(f"hand {m}"); on(g, paint(blob(.135, (.07, 0, 0), (1.05, .62, 1.12), 2, .05), "skin", (.26, .35, .17))); [on(g, paint(tube([(.13, 0, z), (.23, -m * .02, z * 1.5), (.31, -m * .06, z * 1.65)], [.050, .046, .034], 7), "skin", (.26, .35, .17))) for z in (.085, 0, -.085)]; [on(g, paint(blob(.045, (.315, -m * .065, z), n=1), "skin", BEL)) for z in (.14, 0, -.14)]; on(g, paint(tube([(.03, -m * .06, .07), (.10, -m * .15, .10), (.17, -m * .17, .09)], [.045, .042, .030], 7), "skin", (.26, .35, .17))); self.hands.append(g)
            l = limb([.19, .19], [(.145, .140, .125), (.130, .118, .100)], 10); l[0].name, l[1].name = f"thigh {m}", f"shin {m}"; [paint(o, "skin", MUD) for o in l]; self.legs.append(l); f = pivot(f"foot {m}"); on(f, paint(blob(.16, (.05, 0, .060), (1.25, .92, .48), 2, .05), "skin", (.26, .35, .17))); [on(f, paint(tube([(.12, y * .7, .05), (.24, y * 1.35, .035)], [.050, .034], 6), "skin", (.26, .35, .17))) for y in (-.10, 0, .10)]; self.feet.append(f)
    def pose(self, anim, t):
        w = t * 2 * pi; z, x, y, lean, roll, yaw = .44 + .015 * sin(w), 0, 0, .10 + .02 * sin(w), .03 * sin(w), 0; hp, hr, hy, jaw = .02 * sin(w - .5), .04 * sin(w + .6), .10 * sin(w), .10 + .05 * sin(w); feet = [(.05, .22, 0, 0), (-.02, -.22, 0, 0)]; hands = [Vector((.46, .56, .97 + .02 * sin(w))), Vector((.48, -.56, 1.0 + .02 * sin(w + .8)))]; melt = 0
        if anim == "walk":
            R = self.STRIDE / self.SCALE / 100 * .60; f = [tread(t + .5 * i, R, .60, .12) for i in (0, 1)]; feet = [(q, (.20, -.20)[i], h, p * .6) for i, (q, h, p) in enumerate(f)]; z = .43 + .045 * abs(sin(w + .4)); y = .05 * sin(w + .1); roll = .13 * sin(w); yaw = .16 * cos(w); lean = .18; hr = -.10 * sin(w - .6); hp = .06 * sin(2 * w - .8); jaw = .12 + .10 * abs(sin(w)); hands = [Vector((.48 + .15 * cos(w), .56, 1.0 + .09 * cos(w - .5))), Vector((.48 - .15 * cos(w), -.56, 1.0 - .09 * cos(w - .5)))]
        if anim == "attack":                                                   # both arms up, wait for it, splat
            a, b, c = seg(t, 0, .42), seg(t, .44, .58), seg(t, .72, 1); g, k = a * (1 - b), b * (1 - c); lean = .10 + (-.42 * g + .55 * k); z += .06 * g - .10 * k; x = -.08 * g + .12 * k; jaw = .1 + .75 * a * (1 - c); hp = -.25 * g + .10 * k; hands = [q.lerp(Vector((.05, m * .46, 1.62)), g).lerp(Vector((.86, m * .64, .22)), k) for q, m in zip(hands, (1, -1))]
        if anim == "hurt": k = bump(t, 0, 1); lean = .10 - .30 * k; hp = -.25 * k; jaw = .1 + .6 * k; hands = [q + Vector((-.05 * k, m * .08 * k, .16 * k)) for q, m in zip(hands, (1, -1))]
        if anim == "dance": roll = .20 * sin(w); y = .07 * sin(w); z = .42 + .05 * abs(cos(w)); hr = -.18 * sin(w); hands = [Vector((.34, .60, 1.12 + .30 * sin(w))), Vector((.34, -.60, 1.12 - .30 * sin(w)))]; feet = [(.02, .22, .06 * max(0, -sin(w)), 0), (.0, -.22, .06 * max(0, sin(w)), 0)]; yaw = .20 * sin(w)
        thin = 1
        if anim == "death":                                                    # he sinks through his ring, waving
            thin = 1 - .45 * seg(t, .02, .22); melt = seg(t, .10, .56); lean *= 1 - melt; roll = 0; z = .44 - 1.35 * melt; jaw = .1 + .6 * bump(t, .0, .4); hp = -.55 * seg(t, .02, .25)
            hands = [q.lerp(Vector((.05, m * .13, 1.55 - .95 * melt - 1.1 * seg(t, .54, .64))), seg(t, .02, .22)) + Vector((0, .05 * sin(t * 40 + i), 0)) * bump(t, .2, .6) for i, (q, m) in enumerate(zip(hands, (1, -1)))]
        self.hips.scale = self.torso.scale = self.head.scale = (thin,) * 3; self.hips.location = (x * .5, y, z); self.hips.rotation_euler = (roll * .5, 0, yaw * .6); E = Euler((-roll * .6, lean, -yaw * .5)); M = Matrix.LocRotScale(Vector((x, y, z + .03)), E, Vector((thin,) * 3)); self.torso.location, self.torso.rotation_euler = M.translation, E; H = M @ Vector((.10, 0, .74)); self.head.location = H; self.head.rotation_euler = (hr, hp + lean * .3, hy - yaw * .3); self.jaw.location = (0, 0, -.03); self.jaw.rotation_euler = (0, jaw, 0)
        for o in self.ring: o["loose"] = .05
        self.float.location = (0, 0, 0); self.float.rotation_euler = (0, 0, 0); self.float.scale = (1, 1, 1)
        if anim == "death":                                                    # he goes down, the ring stays up, spins, and whistles away empty
            bpy.context.view_layer.update(); I = self.torso.matrix_world.inverted(); up = clamp((t - .62) / .38); fall = seg(t, .12, .40)
            p = Vector((x, y, .47 - .475 * fall)) + Vector((.9 * sin(up * 9) * up, .9 * (cos(up * 9) - 1) * up, 1.5 * up ** 1.2)); q = Euler((.5 * sin(up * 14), .10 * (1 - fall) + .6 * sin(up * 11) * up, up * 16)); r = 1 - .80 * up; self.float.matrix_basis = I @ Matrix.LocRotScale(p, q, Vector((r, r, r)))
            for o in self.ring: o["loose"] = 9.0
        for i, m in enumerate((1, -1)):
            q, fy, h, p = feet[i]; h = h - 1.0 * melt * (anim == "death"); self.feet[i].location = (q, fy, h); self.feet[i].rotation_euler = (0, p, m * .22); an = Vector((q, fy, h + .09)); hip = self.hips.location + Vector((0, m * .16, -.03)); pose_limb(self.legs[i], [hip, two(hip, an, .19, .19, (1, m * .4, 0)), an], up=(0, 1, 0))
            sh = M @ Vector((-.02, m * .38, .60)); hd = hands[i] + Vector((x * .6, y, 0)); hd = sh + (hd - sh).normalized() * min((hd - sh).length, .715); el = two(sh, hd, .36, .36, (-.5, m * .8, .1) if anim != "death" or t < .05 else (-1, 0, 0)); pose_limb(self.arms[i], [sh, el, hd]); self.hands[i].location = hd; d = (hd - el).normalized(); self.hands[i].rotation_euler = (0, -math.asin(max(-1, min(1, d.z))), math.atan2(d.y, d.x))


class Grabber(Rig):
    """Comes straight out of the water: looks round, slams, holds, sinks. The hand is as long as a man."""
    ANIMS = {"peek": (1.6, True), "slam": (1.15, False), "hold": (.7, True), "sink": (.6, False)}
    STRIDE, SCALE, TEXTURE = 0, 1.35, 1024
    def build(self):
        MUD, WEED, BEL = (.33, .28, .40), (.16, .30, .08), (.46, .40, .50); self.arm = limb([.42, .40, .38, .34], [(.20, .185, .165), (.172, .165, .145), (.150, .155, .135), (.140, .125, .115)], 12)
        for i, o in enumerate(self.arm): o.name = f"arm {i}"; paint(o, "skin", MUD if i % 2 else (.37, .31, .44), moles=4); [on(o, paint(tube([(x, .10 * m, -.10), (x - .05, .14 * m, -.22), (x - .12, .12 * m, -.33)], [.042, .034, .010], 5), "hair", WEED)) for x, m in ((.10, 1), (.24, -1), (.32, .4))] if i else None
        [on(self.arm[k], paint(blob(.050, (.12 + .09 * j, 0, .13 - .01 * k), (1, 1, .5), 1), "skin", BEL)) for k in range(1, 4) for j in range(3)]
        self.hand = pivot("hand"); on(self.hand, paint(blob(.20, (.10, 0, 0), (1.05, 1.12, .55), 3, .05), "skin", (.44, .37, .50), moles=3)); on(self.hand, paint(ring(.150, .034, (-.03, 0, 0), (0, pi / 2, 0), 16, 7), "gold", (.46, .33, .12)))      # somebody's bracelet
        self.fing = []
        for k, (y, L) in enumerate(((.15, .19), (.05, .22), (-.06, .22), (-.155, .18))): f = limb([L, L * .85], [(.062, .060, .056), (.058, .054, .042)], 8); [paint(o, "skin", (.44, .37, .50)) for o in f]; f[0].name, f[1].name = f"finger {k} a", f"finger {k} b"; on(f[1], paint(spike((L * .80, 0, .01), (1, 0, -.25), .10, .032, n=6, rings=3), "bone", STUFF.tooth)); self.fing.append((f, Vector((.27, y, 0)), L))
        f = limb([.15, .15], [(.066, .064, .058), (.060, .055, .042)], 8); [paint(o, "skin", (.44, .37, .50)) for o in f]; f[0].name, f[1].name = "thumb a", "thumb b"; on(f[1], paint(spike((.13, 0, .01), (1, 0, -.2), .09, .030, n=6, rings=3), "bone", STUFF.tooth)); self.fing.append((f, Vector((.06, .20, -.02)), .15))
    def pose(self, anim, t):
        w = t * 2 * pi; J = [Vector((0, 0, -.55)), Vector((-.02, .03 * sin(w), -.14)), Vector((.05, .06 * sin(w + .5), .26)), Vector((.10, .08 * sin(w), .60)), Vector((.22, .06 * sin(w - .5), .88))]; curl, yawh, down = .35 + .20 * sin(w), .5 * sin(w), .35
        high = [Vector((0, 0, -.40)), Vector((-.10, 0, .02)), Vector((-.16, 0, .42)), Vector((-.10, 0, .80)), Vector((.08, 0, 1.08))]; flat = [Vector((0, 0, -.45)), Vector((.05, 0, -.03)), Vector((.36, 0, .26)), Vector((.74, 0, .28)), Vector((1.06, 0, .15))]
        if anim == "peek": J = [q + Vector((0, 0, -.62 + .05 * sin(w))) for q in J]
        if anim == "slam":
            a, b, c = seg(t, 0, .40), seg(t, .46, .60), seg(t, .78, 1); J = [(q + Vector((0, 0, -.62))).lerp(h, a).lerp(f, b) for q, h, f in zip(J, high, flat)]; J = [q + Vector((0, 0, .02 * sin(t * 60) * (.40 < t < .47))) for q in J]; yawh = 0; curl = .35 * (1 - a) - .15 * a * (1 - b) + .15 * b + .95 * c; down = .35 - .9 * a * (1 - b) + .0 * b
        if anim in ("hold", "sink"): J = [q + Vector((0, .02 * sin(w + i), .015 * sin(w * 2 + i))) for i, q in enumerate(flat)]; curl, yawh, down = 1.10 + .06 * sin(w), .06 * sin(w), 0
        if anim == "sink": k = seg(t, 0, 1); J = [q + Vector((-.5 * k * (i / 4), 0, -1.0 * k)) for i, q in enumerate(flat)]; curl, yawh = 1.1, 0
        pose_limb(self.arm, J, up=(-1, 0, .3) if anim == "peek" else (-.3, 0, 1)); d = (J[4] - J[3]).normalized(); E = Euler((0, -math.asin(max(-1, min(1, d.z))) + down, math.atan2(d.y, d.x) if abs(d.x) + abs(d.y) > .05 else 0)); R = E.to_matrix() @ Matrix.Rotation(yawh, 3, "Z"); self.hand.location = J[4]; self.hand.rotation_euler = R.to_euler(); M = Matrix.Translation(J[4]) @ R.to_4x4()
        for k, (f, s, L) in enumerate(self.fing):
            a = curl * (.75 + .1 * (k % 2)); b = a + curl * 1.0 + .15
            if k < 4: d1 = Vector((cos(a), s.y * .9 * (1 - .5 * clamp(curl)), -sin(a))).normalized(); d2 = Vector((cos(b), s.y * .4 * (1 - clamp(curl)), -sin(b))).normalized()
            else: d1 = Vector((.55, .75 - .35 * clamp(curl), -.35 * curl - .1)).normalized(); d2 = Vector((.75, .25 - .5 * clamp(curl), -.7 * curl - .1)).normalized()
            p = [s, s + d1 * L, s + d1 * L + d2 * L * (.85 if k < 4 else 1)]; pose_limb(f, [M @ q for q in p], up=R @ Vector((0, 0, 1)))


CREATURES = {"graves_bones": Bones, "graves_ghost": Ghost, "graves_hand": Hand, "graves_coffin": Coffin, "graves_scarecrow": Scarecrow, "graves_bog": Bog, "graves_grabber": Grabber}
