"""Pack "beach": who lives (or does not) on Dead Beach.
  sh tools/bl.sh creaturekit art/creature_src/beach.py [name ...] --preview art/previews/beach
Zombies: surfer, crab, tourist, floatie, guard. Puppets that the pack moves by itself: shark, piranha, gull."""
from math import sin, cos, pi, tau, exp
import random, math
from mathutils import Euler
V3 = lambda x, y, z: Vector((x, y, z))
clamp = lambda x, a=0.0, b=1.0: max(a, min(b, x))
ease = lambda t: (lambda u: u * u * (3 - 2 * u))(clamp(t))
ramp = lambda t, a, b: ease((t - a) / (b - a))
bump = lambda t, a, b: sin(pi * clamp((t - a) / (b - a)))
def keys(t, *k):
    if t <= k[0][0]: return k[0][1]
    for (a, u), (b, v) in zip(k, k[1:]):
        if t <= b: return u + (v - u) * ease((t - a) / max(b - a, 1e-6))
    return k[-1][1]
def step(ph, reach, lift, duty):
    ph %= 1
    if ph < duty: return reach * (.5 - ph / duty), 0
    k = (ph - duty) / (1 - duty); return reach * (-.5 + ease(k)), lift * sin(k * pi)
def joint(a, b, L1, L2, toward):
    a, b = Vector(a), Vector(b); d = b - a; D = clamp(d.length, .02, L1 + L2 - .002); d.normalize(); x = clamp((L1 * L1 - L2 * L2 + D * D) / (2 * D), -L1, L1); n = Vector(toward); n = n - d * n.dot(d)
    return a + d * x + (n.normalized() if n.length > 1e-4 else d.orthogonal().normalized()) * max(0, L1 * L1 - x * x) ** .5
def soft(o, kind, base, **k): k.setdefault("sharp", 85); return paint(o, kind, base, **k)
def on(par, *obs):
    for o in obs:
        for q in (o if isinstance(o, (list, tuple)) else [o]): q.parent = par
    return obs[0]
def mesh_of(V, F):
    me = bpy.data.meshes.new("m"); me.from_pydata([tuple(v) for v in V], [], F); me.validate(); b = bmesh.new(); b.from_mesh(me); bmesh.ops.recalc_face_normals(b, faces=b.faces); b.to_mesh(me); b.free(); o = bpy.data.objects.new("m", me); bpy.context.scene.collection.objects.link(o); return o
def loft(rings):
    n = len(rings[0]); V = [p for r in rings for p in r]; F = [(k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i) for k in range(len(rings) - 1) for i in range(n)]
    return mesh_of(V, F + [tuple(reversed(range(n))), tuple(range(len(V) - n, len(V)))])
def plate(line, thick, bevel=.02):
    """A flat cut-out in the X-Y plane with softened edges."""
    q = [V3(x, y, 0) for x, y in line]; n = len(q); mid = sum(q, V3(0, 0, 0)) / n; inn = [p + (mid - p).normalized() * bevel for p in q]; h = thick / 2; Z = lambda ps, z: [V3(p.x, p.y, z) for p in ps]
    return loft([Z(inn, h), Z(q, h - bevel * .6), Z(q, bevel * .6 - h), Z(inn, -h)])
def torus(R, r, n=22, m=9, a0=0, a1=tau, rx=1):
    """A piece of a ring lying flat around the origin."""
    whole = abs(a1 - a0 - tau) < .01; V = []; k = n if whole else n + 1
    for i in range(k):
        a = a0 + (a1 - a0) * i / n
        for j in range(m): b = j * tau / m; V.append(V3((R + r * cos(b)) * cos(a) * rx, (R + r * cos(b)) * sin(a), r * sin(b)))
    F = [(i * m + j, i * m + (j + 1) % m, ((i + 1) % k) * m + (j + 1) % m, ((i + 1) % k) * m + j) for i in range(n) for j in range(m)]
    if not whole: F += [tuple(range(m)), tuple(range(n * m, n * m + m))]
    return mesh_of(V, F)
CREAM, TEAL, CORAL, MUST, PINK, NAVY, BLOND, COAL, STRAW = (.50, .46, .36), (.10, .29, .30), (.46, .13, .09), (.46, .31, .085), (.52, .23, .26), (.085, .13, .20), (.50, .36, .13), (.06, .05, .055), (.44, .33, .16)
BURN = (.50, .17, .115)

class Folk:
    """A person-shaped puppet. Bodies hang on three hubs (hip, chest, head) and a root that can fall over; arms and legs find their
    own knees and elbows. pose() fills in a small table (see base) and calls apply()."""
    TEXTURE, SKINC = 1024, SKIN.green
    LEG, ARM, HIP, NECK, SHOULDER, STANCE, FAT = (.20, .20), (.215, .225), .455, .40, (.0, .225, .27), .115, 1
    def person(self, chest=None, shorts=TEAL, eyes=EYE.yellow, belly=.0, shoes=None, sleeves=None, r=.25):
        S = self.SKINC; F = self.FAT; self.root = pivot("root"); self.hip, self.chest, self.head = pivot("hip", self.root), pivot("chest", self.root), pivot("head", self.root)
        on(self.hip, soft(blob(.175 * F, (0, 0, 0), (.95, 1.14, .80), 3, .03, 2), "cloth", shorts)).name = "hip"
        self.torso = on(self.chest, soft(blob(.215 * F, (0, 0, .16), (.84, 1.08, 1.12), 3, .04, 3), "cloth" if chest else "skin", chest or S)); self.torso.name = "chest"
        if belly: self.belly = on(self.chest, soft(blob(belly, (.06 * F, 0, .06), (.95, 1.12, .92), 3, .03, 5), "cloth" if chest else "skin", chest or S))
        on(self.chest, soft(tube([(0, 0, .30), (.02, 0, .44)], [.085, .08], 9), "skin", S))
        self.skull = on(self.head, soft(blob(r, (.02, 0, .17), (.97, .98, 1), 3, .045, 6), "skin", S, moles=4)); self.skull.name = "head"
        self.eyes = [on(self.head, eyeball(q, (.02 + r * .84, s * r * .40, .17 + r * .16), (1, s * .12, .05), eyes)) for s, q in ((1, r * .30), (-1, r * .24))]
        on(self.head, soft(blob(r * .22, (.02 + r * .98, 0, .15 - r * .14), (1, .9, .8), 2), "skin", tuple(c * 1.12 for c in S)))
        self.jaw = pivot("jaw", self.head); on(self.jaw, soft(blob(r * .60, (.12, 0, -.035), (1.0, 1.18, .55), 2, .05, 3), "skin", S)).name = "jaw"; on(self.head, soft(ball(r * .52, (.115, 0, .015), (1.05, 1.15, .5), 2), "flat", (.15, .035, .035)))
        on(self.jaw, *[paint(chunk((.03, .040, .055), (.12 + r * .56, y, .012), bevel=.25, seed=k), "bone", STUFF.tooth) for k, y in enumerate((-.075, .02, .085))]); on(self.head, *[paint(chunk((.03, .042, .05), (.115 + r * .60, y, .035), bevel=.25, seed=k), "bone", STUFF.tooth) for k, y in enumerate((-.035, .06))])
        self.arms, self.legs, self.feet = [], [], []
        for s in (1, -1):
            n = "left" if s > 0 else "right"; A = limb(self.ARM, [(.070 * F, .070 * F, .056 * F), (.056 * F, .054 * F, .044 * F)], 8); A[0].name, A[1].name = "upperarm " + n, "arm " + n; [soft(o, "skin", S) for o in A]; L2 = self.ARM[1]
            on(A[1], soft(blob(.068 * F, (L2 + .03, 0, 0), (1.05, .95, .7), 2, .05), "skin", S), *[soft(tube([(L2 + .06, y, 0), (L2 + .125, y * 1.35, -.012), (L2 + .165, y * 1.4, -.045)], [.024 * F, .022 * F, .016 * F], 6), "skin", S) for y in (-.042 * F, 0, .042 * F)])
            if sleeves: on(A[0], soft(tube([(-.05, 0, 0), (.06, 0, 0), (.135, 0, 0)], [.080 * F, .094 * F, .100 * F], 9), "cloth", sleeves))
            L = limb(self.LEG, [(.088 * F, .084 * F, .066 * F), (.066 * F, .064 * F, .052 * F)], 8); L[0].name, L[1].name = "thigh " + n, "shin " + n; [soft(o, "skin", S) for o in L]; on(L[0], soft(tube([(-.05, 0, 0), (.07, 0, 0), (.15, 0, 0)], [.085 * F, .106 * F, .108 * F], 9), "cloth", shorts))
            f = pivot("foot " + n, self.root); on(f, *self.shoe(s)); [q.__setattr__("parent", self.root) for q in A + L]; self.arms.append(A); self.legs.append(L); self.feet.append(f)
    def shoe(self, s): return [soft(blob(.075 * self.FAT, (.035, 0, -.020), (1.55, .95, .66), 2, .05), "skin", self.SKINC)] + [soft(ball(.026, (.15, y, -.035), n=1), "skin", self.SKINC) for y in (-.04, 0, .04)]
    def base(self, w=0):
        return dict(hip=V3(0, .012 * sin(w), self.HIP + .008 * sin(2 * w)), hr=[0, 0, 0], cr=[0, .06 + .02 * sin(w), .04 * sin(w)], nr=[.03 * sin(w), .04 * sin(w - .7), -.05 * sin(w)], hands=[V3(.26, .27, .10 + .02 * sin(w)), V3(.24, -.28, .06 - .02 * sin(w))],
                    feet=[V3(.02, self.STANCE, 0), V3(-.02, -self.STANCE, 0)], fp=[0, 0], fy=[.22, -.22], jaw=.12 + .08 * sin(w), root=((0, 0, 0), (0, 0, 0)), elbow=(-.25, .8, -.55), knee=.25)
    def shuffle(self, p, t, stride, sway=.05, lift=.10, duty=.58):
        w = t * tau; R = stride / self.SCALE / 100 * duty
        for i in (0, 1): x, z = step(t + .5 * i, R, lift, duty); p["feet"][i] = V3(x, (1 - 2 * i) * self.STANCE, z); p["fp"][i] = .9 * bump((t + .5 * i) % 1, duty - .10, duty + .16) - .35 * bump((t + .5 * i) % 1, .86, 1.06)
        p["hip"] = V3(.02, -sway * .6 * sin(w + .6), self.HIP - .015 + .022 * cos(2 * w)); p["hr"] = [sway * sin(w + .6), .05, .12 * cos(w)]; p["cr"] = [-sway * 1.5 * sin(w + .6), .12, -.20 * cos(w)]; p["nr"] = [sway * 1.2 * sin(w), -.10 + .05 * sin(2 * w), .08 * cos(w)]
    def reach(self, p, t, a=(.12, .34), k0=.36, k1=.52):
        """The usual zombie bite: lean back, fall forward with both hands, let go."""
        A, B, C = ramp(t, 0, k0), ramp(t, k0, k1), ramp(t, .68, 1); k = 1 - C; p["cr"][1] += (-.30 * A + .85 * B) * k; p["hip"].x += (-.06 * A + .22 * B) * k; p["jaw"] += .55 * bump(t, .1, .8); p["nr"][1] += (.1 * A - .45 * B) * k
        for i, s in enumerate((1, -1)): p["hands"][i] = p["hands"][i].lerp(V3(.05, s * .34, .46), A * k).lerp(V3(.42, s * .10, .20), B * k)
        p["feet"][0].x += .16 * B * k; return A, B, k
    def fall(self, p, t, back=True):
        """Goes down flat: on the back (or the face), one bounce, limbs flop."""
        k = clamp((t - .06) / .46) ** 1.7; b = bump(t, .52, .74) * .10; s = -1 if back else 1; p["root"] = ((s * -.10 * k, 0, .17 * self.FAT * k + b * .5), (0, s * (pi / 2) * k - s * b, .12 * k)); q = ramp(t, .1, .6); p["jaw"] += .4 * q
        for i, e in enumerate((1, -1)): p["hands"][i] = p["hands"][i].lerp(V3(-.02 + .10 * s * -1, e * (.46 - .06 * i), .36 - .30 * i), q); p["feet"][i] = p["feet"][i].lerp(V3(.02, e * .17, .03 + .05 * i), q); p["fp"][i] += -.3 * q
        p["hip"].z = self.HIP + .01 * q; p["nr"] = [.25 * q, 0, .35 * q]; p["cr"] = [0, 0, .1 * q]
    def apply(self, p):
        E = lambda e: Euler(e).to_matrix().to_4x4(); T = Matrix.Translation; Mh = T(p["hip"]) @ E(p["hr"]); Mc = Mh @ T((0, 0, .075 * self.FAT)) @ E(p["cr"]); Mn = Mc @ T((.02, 0, self.NECK)) @ E(p["nr"]); self.Mc, self.Mn = Mc, Mn
        self.root.location, self.root.rotation_euler = p["root"]; self.hip.matrix_basis, self.chest.matrix_basis, self.head.matrix_basis = Mh, Mc, Mn; self.jaw.location = (0, 0, 0); self.jaw.rotation_euler = (0, max(0, p["jaw"]) * .6, 0)
        for i, s in enumerate((1, -1)):
            a = Mc @ V3(self.SHOULDER[0], s * self.SHOULDER[1], self.SHOULDER[2]); b = Mc @ p["hands"][i]; d = b - a; m = sum(self.ARM) - .004; b = a + d * min(1, m / max(d.length, 1e-5)); e = p["elbow"]; pose_limb(self.arms[i], [a, joint(a, b, *self.ARM, Mc.to_3x3() @ V3(e[0], s * e[1], e[2])), b])
            f = p["feet"][i] + V3(0, 0, .062 * self.FAT); a = Mh @ V3(0, s * .095 * self.FAT, -.03); d = f - a; m = sum(self.LEG) - .004; g = a + d * min(1, m / max(d.length, 1e-5)); pose_limb(self.legs[i], [a, joint(a, g, *self.LEG, Mh.to_3x3() @ V3(1, s * p["knee"], 0)), g]); self.feet[i].location = f; self.feet[i].rotation_euler = (0, p["fp"][i], p["fy"][i])

def locks(head, col, n=11, L=.30, r=.052, z=.24, spread=.24, seed=1):
    """Long wet hair around the back and the sides of a head."""
    q = random.Random(seed); out = [soft(blob(.262, (-.005, 0, .205), (.98, 1.03, .90), 3, .05, 4), "hair", col)]
    for i in range(n): a = pi * (.36 + 1.28 * i / (n - 1)); d = V3(cos(a), sin(a), 0); p = V3(0, 0, z) + d * spread; k = L * q.uniform(.8, 1.15); out.append(soft(tube([p + V3(0, 0, .06), p + d * .035 + V3(0, 0, -k * .35), p + d * .055 + V3(0, 0, -k * .75), p + d * .03 + V3(0, q.uniform(-.03, .03), -k)], [r * .9, r, r * .8, r * .25], 6), "hair", tuple(c * q.uniform(.85, 1.1) for c in col)))
    return out
def board_line(L, W, n=30):
    out = []
    for i in range(n): a = i * tau / n; z = cos(a); w = W / 2 * (1 - abs(z) ** 2.6) ** .62 * (1.05 - .12 * z) if abs(z) < 1 else 0; w = max(w, W * .20) if z < -.88 else w; out.append((z * L / 2, w * (1 if a < pi else -1)))
    return out

class Surfer(Folk):
    """Caught the big one in 1994. It caught him back. Rides the sand now, badly."""
    ANIMS = {"idle": (1.6, True), "walk": (.90, True), "attack": (.60, False), "charge": (.45, True), "wipeout": (2.0, False), "hurt": (.28, False), "death": (1.1, False)}
    STRIDE, SCALE, HIP, SKINC = 200, 1.02, .52, (.24, .345, .185)
    def build(self):
        self.person(shorts=CORAL, eyes=EYE.yellow)
        on(self.head, *locks(self.head, BLOND, 11, .34)); on(self.head, *[soft(tube([V3(.10, y, .40), V3(.21, y * 1.5, .37), V3(.255, y * 2.2, .28)], [.05, .045, .018], 6), "hair", BLOND) for y in (.05, -.06, .13, -.14)])
        for y in (-.14, -.05, .05, .14): on(self.hip, paint(blob(.035, (.155 - abs(y) * .25, y, -.02), (.4, 1, 1), 1), "cloth", CREAM))
        on(self.chest, soft(torus(.135, .016, 16, 5), "leather", (.14, .10, .07))).location = (.02, 0, .335); on(self.chest, paint(spike((.175, 0, .285), (.15, 0, -1), .13, .034, (0, 0, 0), 6, 4), "bone", STUFF.tooth))
        on(self.chest, soft(blob(.085, (.115, -.115, .08), (.75, 1, 1.05), 2, .12, 3), "gel", (.30, .045, .045)), *[paint(tube([(.170, -.175, .05 + k * .055), (.190, -.11, .045 + k * .055), (.175, -.05, .05 + k * .055)], [.012, .016, .012], 5), "bone", STUFF.bone) for k in range(2)])          # the shark was here
        self.board = pivot("board"); L, W = 1.75, .54; N = 26
        def cut(x0, x1, fat, col):                                             # a slice of the board; bands of colour are slices a little thicker
            rows = []
            for k in range(N + 1):
                x = x0 + (x1 - x0) * k / N; z = x / (L / 2); hw = W / 2 * max(0, 1 - abs(z) ** 2.6) ** .62 * (1.05 - .12 * z); hw = max(hw, W * .20) if z < -.85 else max(hw, .012); left = hw; d = abs(x + .30)
                if d < .20: left = min(hw, .275 - (.04 - d * d) ** .5 * (.90 + .10 * abs(sin(x * 70))))
                lift = .17 * max(0, (x - .25) / .62) ** 2; th = (.036 + fat) * (1 - .55 * abs(z) ** 6); rows.append([V3(x, (left if cos(a) > 0 else hw) * (1 + fat * .8) * (abs(cos(a)) ** .75) * (1 if cos(a) > 0 else -1), lift + th * sin(a)) for a in [b * tau / 12 for b in range(12)]])
            return on(self.board, soft(loft(rows), "gel", col))
        cut(-.874, .872, 0, CREAM).name = "board"; cut(.02, .12, .005, TEAL); cut(.15, .20, .005, CORAL); cut(-.62, -.55, .005, TEAL); cut(.60, .80, .005, CORAL)
        for y in (-.12, 0, .12): on(self.board, paint(spike((-.66 - .05 * (y == 0), y, -.02), (-.35, 0, -1), .14, .05, (0, 0, 0), 5, 3), "gel", TEAL))
    def pose(self, anim, t):
        w = t * tau; p = self.base(w); bz, bp, br, by, bx, bs = .15 + .012 * sin(w), -.04, .03 * sin(w), 0, 0, 0; crouch = .02 * sin(w); turn = -1.15; lean = [.05 * sin(w + .5), 0]; arms = [V3(.10, .42, .16 + .05 * sin(w)), V3(.06, -.42, .22 - .05 * sin(w))]
        if anim in ("walk", "charge"):
            k = 1 if anim == "walk" else .5; bz = .16 + .035 * sin(2 * w); bp = -.10 + .06 * sin(2 * w + .9) - (.10 if k < 1 else 0); br = .16 * k * sin(w); crouch = -.045 - .03 * sin(2 * w - .5) - (.07 if k < 1 else 0); lean = [.20 * k * sin(w - .5), .10]; arms = [V3(.10, .42, .22 + .16 * k * sin(w - .7)), V3(.04, -.42, .26 - .16 * k * sin(w - .7))]
            if k < 1: arms = [V3(.05, .44, .10), V3(-.10, -.40, .36)]; bs = .02 * sin(w * 2)
        A = B = K = 0
        if anim == "attack": A, B = ramp(t, 0, .38), ramp(t, .38, .54); K = 1 - ramp(t, .66, 1); bp += (-.42 * A + .56 * B) * K; bz += (.10 * A - .06 * B) * K; bx = (-.10 * A + .34 * B) * K; crouch += (.03 * A - .10 * B) * K; arms = [arms[0].lerp(V3(.14, .16, .58), A * K).lerp(V3(.30, .40, -.02), B * K), arms[1].lerp(V3(0, -.42, .40), A * K)]
        if anim == "hurt": q = bump(t, 0, 1) * (1 - t) * 1.5; br += .3 * q; lean = [-.35 * q, -.1 * q]; arms = [a + V3(0, 0, .22 * q) for a in arms]
        E = Matrix.Translation((bx, bs, bz)) @ Euler((br, bp, by)).to_matrix().to_4x4(); foot = lambda x: E @ V3(x, 0, .042)
        p["feet"] = [foot(.30), foot(-.30)]; p["fp"] = [bp, bp]; p["fy"] = [turn + .45, turn - .25]; mid = E @ V3(0, 0, 0); p["hip"] = V3(mid.x - .02, mid.y - .03, bz + .355 + crouch); p["hr"] = [0, .06, turn]; p["cr"] = [lean[0], .16 + lean[1], .12]; p["nr"] = [0, -.06, -turn * .80]; p["hands"] = arms; p["knee"] = .9; p["elbow"] = (-.2, .5, -.8); p["jaw"] = .25 + .15 * sin(w)
        if anim == "attack": p["jaw"] = .3 + .6 * bump(t, .2, .8)
        if anim == "wipeout":                                                 # nose digs in, he flies, lies there, and climbs back on as if nothing had happened
            f = keys(t, (0, 0), (.16, 1), (.60, 1), (.86, 0)); air = bump(t, .02, .22); up = bump(t, .60, .90); p["root"] = ((keys(t, (0, 0), (.18, .62), (.60, .62), (.88, 0)), 0, .16 * f + .30 * air + .10 * up - .05 * f), (0, 1.52 * f, .25 * f)); kick = .25 * sin(t * 40) * bump(t, .25, .58)
            p["hands"] = [arms[0].lerp(V3(.04, .40, .52), f), arms[1].lerp(V3(.04, -.40, .52), f)]; p["feet"] = [q.lerp(V3(-.05 + kick * s, s * .14, .10), f) for q, s in zip(p["feet"], (1, -1))]; p["fp"] = [.5 * f, .5 * f]; p["nr"] = [0, -.7 * f, -turn * .8 * (1 - f)]; p["hr"][2] = turn * (1 - f); p["knee"] = .9 - .6 * f
            j = clamp(t / .42); E = Matrix.Translation((-.10 * bump(t, 0, .5) - .28 * f, 0, bz + .95 * 4 * j * (1 - j))) @ Euler((0, 0 if j >= 1 else -tau * ease(j), 0)).to_matrix().to_4x4() @ Matrix.Translation((0, 0, 0)) @ Euler((br, bp * (1 - f), 0)).to_matrix().to_4x4(); E.translation.z -= .09 * f * (j >= 1)
        if anim == "death":                                                  # the board goes up, turns over and lands like a gravestone
            pp = {k: (list(v) if isinstance(v, list) else v) for k, v in p.items()}; self.fall(p, t); p["hr"] = [0, 0, turn * (1 - ramp(t, 0, .4))]; p["feet"] = [a.lerp(b + V3(0, 0, .10 * (1 - ramp(t, .2, .6))), ramp(t, 0, .45)) for a, b in zip(pp["feet"], p["feet"])]; p["nr"] = [.2 * ramp(t, .1, .5), 0, -turn * .8 * (1 - ramp(t, 0, .4)) + .3 * ramp(t, .2, .6)]
            j = clamp(t / .66); z = .15 + (.60 - .15) * j + 1.25 * 4 * j * (1 - j); sh = .10 * sin((t - .66) * 60) * exp(-(t - .66) * 16) if t > .66 else 0; E = Matrix.Translation((-.10 - .95 * j, .16 * j, z)) @ Euler((.12 * j, bp - (pi * 2.5 - bp) * ease(j) + sh, 0)).to_matrix().to_4x4()
        self.apply(p); self.board.matrix_basis = E

class Crab:
    """Lives in the head of a tourist. Better view than he ever had. Walks sideways, like all of them."""
    ANIMS = {"idle": (1.5, True), "walk": (.46, True), "attack": (.55, False), "hide": (1.5, False), "hurt": (.26, False), "death": (.9, False)}
    STRIDE, SCALE, TEXTURE = 64, 1.0, 1024
    def build(self):
        C, D, B = (.44, .125, .08), (.36, .09, .065), (.52, .47, .36); self.root = pivot("root"); self.body = pivot("body", self.root); self.shell = pivot("shell", self.body)
        on(self.body, soft(blob(.27, (0, 0, 0), (1.0, 1.22, .50), 3, .05, 2), "chitin", C)).name = "body"; on(self.body, soft(blob(.10, (.24, 0, -.02), (.8, 1.5, .7), 2, .05), "chitin", D)); on(self.body, *[paint(tube([(.29, s * .045, -.03), (.34, s * .03, -.09)], [.022, .012], 5), "chitin", D) for s in (1, -1)])
        s = .34; self.cap = on(self.shell, soft(blob(s, (-.05, 0, s * .82), (1.04, .96, .98), 4, .035, 3), "bone", B)); self.cap.name = "skull"; on(self.shell, soft(chunk((s * .8, s * 1.12, s * .52), (.12, 0, s * .20), bevel=.32), "bone", B), paint(chunk((s * .22, s * .20, s * .26), (.27, 0, s * .60), (0, 0, .78), bevel=.3), "flat", COAL))
        on(self.shell, *[paint(chunk((s * .16, s * .16, s * .22), (.12 + s * .40, (k - 2) * s * .19, s * .02), bevel=.22, seed=k), "bone", STUFF.tooth) for k in range(5)]); on(self.shell, *[soft(ball(s * .30, (.205, y * s * .44, s * .94), (.6, 1, 1.05), 2), "flat", COAL) for y in (1, -1)])
        on(self.shell, paint(tube([(.02, .06, s * 1.80), (-.10, .10, s * 1.78), (-.17, .19, s * 1.66), (-.26, .20, s * 1.48)], [.010, .014, .012, .006], 5), "flat", COAL))                                                          # a crack
        self.stalks = []
        for y in (1, -1): h = pivot("eye", self.shell); h.location = (.205, y * s * .44, s * .92); on(h, soft(tube([(-.03, 0, 0), (.06, 0, .03), (.10, 0, .11)], [.034, .030, .026], 7), "chitin", C), eyeball(.066, (.105, 0, .16), (1, y * .1, 0), EYE.toxic)); self.stalks.append(h)
        self.legs, self.arms = [], []
        for i in range(3):
            for y in (1, -1):
                L = limb([.24, .27], [(.045, .050, .038), (.040, .034, .012)], 7); [soft(o, "chitin", (C, D)[k]) for k, o in enumerate(L)]; L[0].name = f"leg {i}{y}"; [o.__setattr__("parent", self.root) for o in L]; self.legs.append((L, i, y))
        for y in (1, -1):
            k = 1.25 if y > 0 else .95; A = limb([.17, .17], [(.045, .05, .04), (.042, .055, .05)], 7); [soft(o, "chitin", D) for o in A]; [o.__setattr__("parent", self.root) for o in A]; h = pivot("claw", self.root); u = pivot("pinch", h); h.scale = (1, 1, 1)
            on(h, soft(blob(.11 * k, (.09 * k, 0, 0), (1.15, .60, .95), 2, .04), "chitin", C), soft(tube([(.13 * k, 0, -.045 * k), (.24 * k, 0, -.065 * k), (.32 * k, 0, -.015 * k)], [.058 * k, .044 * k, .010], 7), "chitin", C), *[paint(ball(.016 * k, (.18 * k + .045 * k * j, 0, -.025 * k + .012 * j), n=1), "bone", STUFF.tooth) for j in range(3)])
            on(u, soft(tube([(0, 0, 0), (.11 * k, 0, .045 * k), (.20 * k, 0, -.01 * k)], [.050 * k, .040 * k, .010], 7), "chitin", (.50, .17, .10))); u.location = (.13 * k, 0, .05 * k); self.arms.append((A, h, u, y))
    def pose(self, anim, t):
        w = t * tau; up = .25 + .012 * sin(w); yaw = 0; roll = pitch = 0; rx = ry = rz = 0; gape = [.35 + .25 * sin(w), .35 + .25 * sin(w + 2)]; hands = [V3(.40, .34, .30 + .03 * sin(w)), V3(.40, -.34, .28 - .03 * sin(w))]; wig = [.12 * sin(w), -.12 * sin(w + .8)]; tuck = curl = 0; shell = 0
        if anim == "walk": yaw = 1.25; up = .27 + .022 * sin(2 * w); roll = .07 * sin(w); pitch = .05 * sin(2 * w + 1); shell = .05 * sin(2 * w - .8); hands = [V3(.36, .36, .44 + .05 * sin(w)), V3(.36, -.36, .42 - .05 * sin(w))]; gape = [.5 + .5 * sin(2 * w), .5 - .5 * sin(2 * w)]
        if anim == "attack":
            A, B = ramp(t, 0, .34), ramp(t, .34, .50); K = 1 - ramp(t, .66, 1); up += (.12 * A - .08 * B) * K; pitch = (-.35 * A + .50 * B) * K; rx = (-.10 * A + .36 * B) * K; gape = [.4 + .9 * A * (1 - B)] * 2
            hands = [h.lerp(V3(.22, s * .46, .78), A * K).lerp(V3(.66, s * .10, .26), B * K) for h, s in zip(hands, (1, -1))]
        if anim == "hurt": k = bump(t, 0, 1) * (1 - t) * 1.6; pitch = -.3 * k; up -= .06 * k; wig = [-.6 * k, .6 * k]
        if anim == "hide": tuck = keys(t, (0, 0), (.14, 1), (.78, 1), (1, 0)); shell = .06 * sin(t * 50) * bump(t, .2, .7)
        if anim == "death": curl = ramp(t, .04, .50); rz = .55 * bump(t, 0, .52) + .10 * curl; roll = pi * curl + .12 * sin(max(0, t - .5) * 30) * exp(-max(0, t - .5) * 9)
        up -= .15 * tuck; self.root.location = (rx, 0, rz); self.root.rotation_euler = (0, 0, yaw); R = Matrix.Rotation(-yaw, 3, "Z"); M = Matrix.Translation((0, 0, up + (.12 * curl))) @ Euler((roll, pitch, 0)).to_matrix().to_4x4(); self.body.matrix_basis = M
        self.shell.location = (-.03, 0, .06 - .05 * tuck); self.shell.rotation_euler = (shell, .04 - .10 * tuck, 0)
        for h, y, g in zip(self.stalks, (1, -1), wig): h.location = (.205 - .16 * tuck, y * .15, .313); h.rotation_euler = (g, .15 * g + .5 * tuck, 0)
        for L, i, y in self.legs:
            a = M @ V3(.13 - .13 * i, y * .26, -.02); ph = t + (.5 if (i + (y > 0)) % 2 else 0); f = V3(.24 - .24 * i, y * (.60 - .02 * i), 0)
            if anim == "walk": x, z = step(ph, self.STRIDE / self.SCALE / 100 * .55, .10, .55); f += R @ V3(x, 0, 0); f.z += z
            f = f.lerp(V3(.12 - .12 * i, y * .24, .06), tuck * .75); f = f.lerp(M @ V3(.12 - .12 * i, y * .12, -.40 - .02 * i), curl); e = joint(a, f, .24, .27, V3(0, y * .5, 1) if not curl else M.to_3x3() @ V3(0, y, .1)); pose_limb(L, [a, e, f])
        for (A, h, u, y), g, H in zip(self.arms, gape, hands):
            a = M @ V3(.20, y * .20, .0); b = H.lerp(V3(.26, y * .13, .10), tuck); b = b.lerp(M @ V3(.42, y * .34, .04), curl); d = b - a; b = a + d * min(1, .336 / max(d.length, 1e-5)); e = joint(a, b, .17, .17, V3(-.1, y, .5)); pose_limb(A, [a, e, b]); h.location = b; h.rotation_euler = (0, -.45 + .6 * tuck + 1.2 * curl, y * -.35); u.rotation_euler = (0, -max(0, g) * (1 - tuck) * .8, 0)

class Tourist(Folk):
    """All inclusive, forgot the sunscreen. Wants to show you 400 photos. The flash is the last thing you see."""
    ANIMS = {"idle": (1.9, True), "walk": (1.20, True), "attack": (.80, False), "photo": (1.5, False), "hurt": (.34, False), "death": (1.2, False)}
    STRIDE, SCALE, SKINC, FAT, HIP, ARM, LEG, SHOULDER, STANCE, NECK = 92, 1.20, BURN, 1.32, .47, (.24, .25), (.19, .20), (.0, .315, .33), .165, .50
    def build(self):
        self.person(chest=TEAL, shorts=(.40, .35, .24), belly=.335, sleeves=TEAL, r=.265, eyes=EYE.yellow); q = random.Random(4)
        for o, c, r0, k in ((self.belly, V3(.079, 0, .06), .335, (.95, 1.12, .92)), (self.torso, V3(0, 0, .16), .284, (.84, 1.08, 1.12))):   # flowers, printed on
            for i in range(15 if r0 > .3 else 9):
                a, h = i * 2.4, q.uniform(-.55, .75); d = V3(cos(a) * (1 - h * h) ** .5, sin(a) * (1 - h * h) ** .5, h); hit, at, no, _ = o.ray_cast(c + d * 2 - o.location, -d)
                if hit:
                    for j in range(5): b = j * tau / 5; e1 = no.orthogonal().normalized(); e2 = no.cross(e1); f = soft(blob(.030, at + o.location + (e1 * cos(b) + e2 * sin(b)) * .036, (1, 1, 1), 1, .0), "cloth", (PINK, MUST, CREAM)[i % 3]); on(self.chest, f)
        brim = wear("hat", hat(.285, color=STRAW, band=CORAL)); settle(brim, [self.skull], (-.01, 0, .36), (.04, -.10)); on(self.head, *brim)
        on(self.head, soft(blob(.066, (.292, 0, .134), (1, 1, .85), 2), "bone", (.62, .60, .54)))                                                    # zinc on the nose: he did think of that
        self.cam = pivot("camera", self.root); on(self.cam, paint(chunk((.12, .24, .16), (0, 0, 0), bevel=.16, wonk=0), "metal", (.13, .12, .135)), paint(chunk((.10, .10, .05), (0, 0, .095), bevel=.2, wonk=0), "metal", (.40, .40, .42)), paint(tube([(.05, 0, -.01), (.15, 0, -.01), (.16, 0, -.01)], [.066, .066, .072], 12), "metal", (.10, .10, .11)), paint(ball(.054, (.150, 0, -.01), (.35, 1, 1), 2), "gel", (.16, .27, .34)), paint(chunk((.05, .085, .055), (.055, -.0, .125), bevel=.15, wonk=0), "bone", (.72, .70, .60)))
        self.strap = [soft(o, "leather", (.18, .10, .06)) for o in (tube([(0, 0, 0), (.5, 0, 0), (1, 0, 0)], [.016] * 3, 5), tube([(0, 0, 0), (.5, 0, 0), (1, 0, 0)], [.016] * 3, 5))]; [o.__setattr__("parent", self.root) for o in self.strap]
    def shoe(self, s): return [soft(tube([(0, 0, .10), (0, 0, .02), (.0, 0, -.04)], [.082, .080, .080], 10), "cloth", (.55, .53, .47)), soft(blob(.095, (.05, 0, -.028), (1.5, .92, .58), 2, .04), "cloth", (.55, .53, .47)), paint(chunk((.30, .165, .035), (.05, 0, -.070), bevel=.3), "leather", (.20, .12, .07)), soft(tube([(.09, .095, -.05), (.09, .06, .022), (.09, -.06, .022), (.09, -.095, -.05)], [.022] * 4, 6), "leather", (.24, .14, .08))]
    def pose(self, anim, t):
        w = t * tau; p = self.base(w); f = 0; p["hands"] = [V3(.24, .40, .02 + .02 * sin(w)), V3(.24, -.40, -.02 - .02 * sin(w))]
        if anim == "walk": self.shuffle(p, t, self.STRIDE, .10, .08, .62); p["hands"] = [V3(.22 + .10 * cos(w), .42, .04), V3(.22 - .10 * cos(w), -.42, .04)]
        if anim == "attack": self.reach(p, t)
        if anim == "hurt": k = bump(t, 0, 1) * (1 - t) * 1.5; p["cr"][1] -= .25 * k; p["nr"][1] -= .3 * k; p["hands"] = [h + V3(0, 0, .15 * k) for h in p["hands"]]
        if anim == "death": self.fall(p, t)
        if anim == "photo": f = keys(t, (0, 0), (.22, 1), (.86, 1), (1, 0)); p["cr"][1] += -.10 * f + .10 * bump(t, .66, .78); p["nr"][1] += .06 * f; p["feet"][0].x += .10 * f; p["knee"] = .5
        hang = V3(.445, 0, .10 + .012 * sin(w)); face = V3(.40, 0, self.NECK + .20); c = hang.lerp(face, f) + V3(.10 * bump(f, 0, 1), 0, 0)
        if f: grip = lambda s: c + V3(-.01, s * .135, -.02); p["hands"] = [h.lerp(grip(s), f) for h, s in zip(p["hands"], (1, -1))]
        self.apply(p); E = self.Mc @ Matrix.Translation(c) @ Euler((0, .12 * (1 - f), 0)).to_matrix().to_4x4(); self.cam.matrix_basis = E
        for o, s in zip(self.strap, (1, -1)): a, b = E @ V3(-.02, s * .12, .06), self.Mc @ V3(.045, s * .125, .47); d = b - a; o.rotation_mode = "QUATERNION"; o.location = a; o.rotation_quaternion = d.to_track_quat("X", "Z"); o.scale = (d.length, 1, 1)

class Floatie(Folk):
    """Cannot swim. Cannot drown either. The ring stays on."""
    ANIMS = {"idle": (1.4, True), "walk": (.80, True), "attack": (.60, False), "hurt": (.40, False), "death": (1.0, False)}
    STRIDE, SCALE, SKINC, HIP = 66, 1.04, SKIN.pale, .46
    def build(self):
        self.person(shorts=NAVY, eyes=EYE.yellow); A = (.10, .33, .36); R, r = .335, .135; self.ring = pivot("ring", self.root); q = random.Random(2)
        on(self.ring, soft(torus(R, r, 24, 10), "gel", (.42, .27, .13))).name = "ring"; ice = on(self.ring, soft(torus(R, r * 1.07, 24, 10), "gel", PINK))
        for v in ice.data.vertices:                                          # icing: the upper half only, with a wavy edge
            a = math.atan2(v.co.y, v.co.x); d = Vector((v.co.x, v.co.y, 0)).length; lim = -.010 + .028 * sin(a * 7) + .018 * sin(a * 4 + 1)
            if v.co.z < lim: k = .86; c = V3(cos(a) * R, sin(a) * R, 0); v.co = c + (v.co - c) * k
        for i in range(26): a, b = q.uniform(0, tau), q.uniform(.35, pi - .35); d = V3(cos(a), sin(a), 0); at = d * (R + r * 1.07 * cos(b)) + V3(0, 0, r * 1.07 * sin(b)); c = paint(tube([(-.026, 0, 0), (.026, 0, 0)], [.012, .012], 5), "gel", (CREAM, TEAL, MUST, NAVY)[i % 4]); n = (at - d * R).normalized(); c.data.transform((n.to_track_quat("Z", "X").to_matrix() @ Matrix.Rotation(q.uniform(0, pi), 3, "Z")).to_4x4()); c.location = at; on(self.ring, c)
        mask = []; ringy = torus(.105, .030, 18, 7); ringy.data.transform(Matrix.Diagonal((.86, 1.75, 1, 1))); ringy.data.transform(Matrix.Rotation(pi / 2, 4, "Y")); ringy.location = (.262, 0, .215); mask.append(soft(ringy, "gel", CORAL)); glass_ = soft(ball(.100, (.245, 0, .215), (.42, 1.70, .84), 3), "gel", (.20, .42, .46)); mask.append(glass_)
        mask += [soft(ball(.030, (.292, s * .082, .222), (.6, 1, 1), 2), "bone", (.95, .85, .30)) for s in (1, -1)] + [soft(ball(.013, (.309, s * .080, .222), (.6, 1, 1), 1), "flat", COAL) for s in (1, -1)]; band = torus(.257, .020, 24, 5); band.location = (.02, 0, .22); mask.append(soft(band, "gel", CORAL)); on(self.head, *mask)
        for e in self.eyes: e.scale = (.5, .5, .5); e.location = (.12, e.location.y * .4, .2)
        on(self.head, soft(tube([(.27, -.06, .02), (.27, -.17, .0), (.20, -.275, .06), (.08, -.300, .22), (.03, -.300, .44), (.04, -.295, .53)], [.022, .024, .026, .026, .026, .028], 7), "gel", CORAL)); on(self.head, soft(tube([(.034, -.299, .45), (.042, -.295, .54)], [.034, .036], 7), "gel", CREAM))
    def shoe(self, s): return [self.flip(), soft(blob(.080, (.0, 0, -.012), (1.25, .95, .7), 2, .04), "gel", (.10, .33, .36))]
    def flip(self):
        o = plate([(-.10, .045), (.02, .06), (.17, .10), (.33, .135), (.345, .05), (.36, 0), (.345, -.05), (.33, -.135), (.17, -.10), (.02, -.06), (-.10, -.045)], .040, .018); o.location = (0, 0, -.042); return paint(o, "gel", (.10, .33, .36))
    def pose(self, anim, t):
        w = t * tau; p = self.base(w); up = [V3(.16, .50, .28 + .03 * sin(w)), V3(.16, -.50, .26 - .03 * sin(w))]; p["hands"] = up; p["elbow"] = (-.3, .3, .9); rb = V3(.02, 0, .035 + .008 * sin(2 * w)); rr = [.03 * sin(w), .03 * cos(w), 0]; rs = V3(1, 1, 1)
        if anim == "walk": self.shuffle(p, t, self.STRIDE, .12, .15, .56); p["hands"] = [V3(.14, .50, .30 + .10 * sin(w)), V3(.14, -.50, .30 - .10 * sin(w))]; rr = [.16 * sin(w - .6), .06 * sin(2 * w), .1 * cos(w)]; rb.z += .025 * sin(2 * w - .9)
        if anim == "attack": self.reach(p, t); b = bump(t, .36, .72); rb.x += .16 * b; rs = V3(1 + .14 * b, 1 - .06 * b, 1); p["hip"].x += .08 * b
        if anim == "hurt": k = sin(t * tau * 2) * (1 - t); rs = V3(1 + .16 * k, 1 + .16 * k, 1 - .22 * k); p["cr"][1] -= .3 * bump(t, 0, .7); p["hands"] = [h + V3(-.05, 0, .16 * bump(t, 0, .8)) for h in up]
        if anim == "death": self.fall(p, t); k = max(.02, 1 - ramp(t, .0, .10)); rs = V3(k, k, k)
        self.apply(p); self.ring.matrix_basis = Matrix.Translation(p["hip"]) @ Euler(p["hr"]).to_matrix().to_4x4() @ Matrix.Translation(rb) @ Euler(rr).to_matrix().to_4x4() @ Matrix.Diagonal((*rs, 1))

class Guard(Folk):
    """She runs to the rescue in slow motion, and so does everybody near her. Nobody has ever been saved."""
    ANIMS = {"idle": (2.4, True), "walk": (2.0, True), "attack": (.80, False), "hurt": (.40, False), "death": (1.4, False)}
    STRIDE, SCALE, SKINC, HIP, LEG = 150, 1.06, (.33, .37, .20), .50, (.22, .22)
    def build(self):
        RED = (.50, .075, .06); self.person(chest=RED, shorts=RED, eyes=EYE.yellow); self.manes = []
        for L in self.legs: [bpy.data.objects.remove(c) for c in list(L[0].children)]
        H = (.30, .15, .07); on(self.head, soft(blob(.264, (-.008, 0, .215), (.98, 1.02, .90), 3, .05, 4), "hair", H)); on(self.head, *[soft(tube([V3(.06, y, .43), V3(.19, y * 1.7, .40), V3(.245, y * 2.5, .28)], [.06, .05, .02], 6), "hair", H) for y in (.05, -.07)])
        for i in range(5):
            h = pivot(f"hair {i}", self.root); L = limb([.17, .17, .16], [(.082, .092, .076), (.076, .080, .060), (.058, .052, .016)], 7); [soft(o, "hair", tuple(c * (.86 + .09 * (i % 3)) for c in H)) for o in L]; [o.__setattr__("parent", self.root) for o in L]; self.manes.append((L, i)); bpy.data.objects.remove(h)
        on(self.chest, soft(torus(.125, .010, 16, 5), "leather", COAL)).location = (.02, 0, .34); on(self.chest, paint(chunk((.03, .06, .04), (.185, .02, .22), bevel=.3), "silver", STUFF.silver)); on(self.chest, soft(blob(.055, (.165, -.10, .245), (.4, 1, 1), 2), "cloth", CREAM), paint(chunk((.02, .075, .022), (.190, -.10, .245), wonk=0), "cloth", RED), paint(chunk((.02, .022, .075), (.190, -.10, .245), wonk=0), "cloth", RED))
        A = self.arms[1][1]; can = [soft(tube([(-.30, 0, 0), (-.22, 0, 0), (.0, 0, 0), (.22, 0, 0), (.30, 0, 0)], [.03, .085, .095, .085, .03], 10), "gel", (.50, .10, .06)), soft(tube([(-.05, 0, 0), (.05, 0, 0)], [.099, .099], 10), "gel", CREAM)] + [soft(tube([(-.13, s * .085, .0), (-.10, s * .135, 0), (.10, s * .135, 0), (.13, s * .085, 0)], [.018] * 4, 6), "gel", COAL) for s in (1, -1)]
        for o in can: o.data.transform(Matrix.Rotation(pi / 2, 4, "Y") @ Matrix.Rotation(.0, 4, "Z")); o.location = V3(self.ARM[1] + .055, .125, -.02); on(A, o)
    def shoe(self, s): return Folk.shoe(self, s)
    def pose(self, anim, t):
        w = t * tau; p = self.base(w); wind = .25; flow = w; p["hands"][1] = V3(.14, -.36, -.06)
        if anim == "walk":                                                   # the most beautiful run in the history of television
            self.shuffle(p, t, self.STRIDE, .06, .26, .46); p["hip"].z += .035 * cos(2 * w + .6); p["cr"][1] = .16; p["hands"] = [V3(.10 - .30 * cos(w), .27, .10 + .10 * abs(cos(w))), V3(.08 + .28 * cos(w), -.34, .04)]; p["elbow"] = (-.8, .3, -.4); p["nr"] = [.12 * sin(w), -.14 + .06 * sin(2 * w), .25 * sin(w)]; wind = 1; p["jaw"] = .3
        if anim == "attack":
            A, B, k = self.reach(p, t); p["hands"][1] = V3(.14, -.36, -.06).lerp(V3(-.05, -.32, .58), A * k).lerp(V3(.44, -.06, .06), B * k); wind = .25 + .5 * bump(t, .3, .8)
        if anim == "hurt": k = bump(t, 0, 1) * (1 - t) * 1.5; p["cr"][1] -= .3 * k; p["nr"][1] -= .3 * k; wind = .5
        if anim == "death": self.fall(p, t); wind = .25 + .9 * bump(t, .05, .6)
        self.apply(p); M = self.Mn; R = M.to_3x3(); fl = ramp(t, .3, .6) if anim == "death" else 0
        for L, i in self.manes:
            y = (i - 2) / 2; a = M @ V3(-.12 - .10 * (1 - abs(y)), y * .19, .19 + .06 * (1 - abs(y))); pts = [a]; d0 = R @ V3(-.5, y * .45, -.7)
            for k in range(3): d = d0.lerp(V3(-1, y * .35, -.10 + .35 * sin(flow - k * 1.1 - i * .5)), wind * (.55 + .2 * k)).lerp(V3(-.1, y * .3, -1), (1 - wind) * .5 * k / 2); d = d.lerp(V3(.55, y * .6, -.5) if k else d, fl * .7); pts.append(pts[-1] + d.normalized() * (.17, .17, .16)[k])
            pose_limb(L, pts, up=(0, 1, 0))

def ringpts(x, ry, rz, z=0, n=14, low=1.0): return [V3(x, ry * cos(a), z + (rz if sin(a) > 0 else rz * low) * sin(a)) for a in [k * tau / n for k in range(n)]]
class Shark:
    """The only regular guest who always tips over the table. x-y plane = the surface of the water; only the fin shows while it swims."""
    ANIMS = {"swim": (1.1, True), "leap": (1.35, False)}
    STRIDE, SCALE, TEXTURE = 100, 1.0, 1024
    def build(self):
        G, B = (.20, .265, .30), (.50, .48, .42); D = -.42; self.D = D; self.root = pivot("root"); self.front, self.jaw = pivot("front", self.root), None; self.jaw = pivot("jaw", self.front); self.mid = pivot("mid", self.root); self.tail = pivot("tail", self.mid); self.fan = pivot("fan", self.tail)
        prof = [(1.55, .10, .08, .10), (1.42, .26, .17, .09), (1.15, .38, .27, .05), (.80, .46, .37, .02), (.40, .50, .44, 0), (0, .48, .45, 0)]
        on(self.front, soft(loft([ringpts(x, ry, rz, z, low=.45 if x > .5 else .8) for x, ry, rz, z in prof]), "skin", G, moles=5)).name = "front"
        on(self.front, soft(loft([ringpts(x, ry * .95, rz * .9, z - .07, low=1.05) for x, ry, rz, z in ((.62, .40, .30, 0), (.40, .46, .38, 0), (0, .46, .42, 0))]), "skin", B)); on(self.front, soft(ball(.34, (.72, 0, -.10), (1.35, 1.05, .52), 3), "flat", (.24, .05, .05)))
        for s in (1, -1): on(self.front, eyeball(.075, (1.02, s * .33, .16), (.6, s * 1, .15), EYE.yellow), paint(tube([(1.12, s * .27, .27), (.98, s * .37, .255), (.86, s * .40, .21)], [.03, .036, .02], 6), "skin", tuple(c * .8 for c in G)), *[paint(tube([(.46 - .11 * k, s * .475, .13), (.43 - .11 * k, s * .50, -.02), (.45 - .11 * k, s * .47, -.16)], [.008, .018, .008], 5), "flat", (.09, .10, .12)) for k in range(3)])
        U = [V3(1.40 - .62 * (abs(a) / 1.25) ** 1.7, .345 * sin(a) * 1.10, -.05) for a in [-1.25 + 2.5 * i / 12 for i in range(13)]]; on(self.front, *[paint(spike(p, (.10, 0, -1), .15 + .03 * (i % 2), .042, (0, 0, 0), 5, 3), "bone", STUFF.tooth if i != 8 else STUFF.gold) for i, p in enumerate(U)])
        self.jaw.location = (.52, 0, -.17); on(self.jaw, soft(loft([ringpts(x, ry, rz, z, low=1.2) for x, ry, rz, z in ((.80, .10, .03, .0), (.68, .21, .06, -.01), (.42, .31, .10, -.03), (.10, .36, .14, -.05), (-.10, .32, .14, -.05))]), "skin", B)); W = [V3(.74 - .60 * (abs(a) / 1.25) ** 1.7, .30 * sin(a) * 1.05, .02) for a in [-1.2 + 2.4 * i / 10 for i in range(11)]]; on(self.jaw, *[paint(spike(p, (-.05, 0, 1), .13, .038, (0, 0, 0), 5, 3), "bone", STUFF.tooth) for p in W])
        on(self.mid, soft(loft([ringpts(x, ry, rz, 0, low=.8) for x, ry, rz in ((.10, .475, .445), (-.25, .43, .41), (-.60, .33, .33), (-.80, .27, .28))]), "skin", G, moles=3)); on(self.mid, soft(loft([ringpts(x, ry, rz, -.07, low=1.02) for x, ry, rz in ((.10, .455, .41), (-.25, .41, .37), (-.58, .29, .28))]), "skin", B))
        fin = lambda line, th: plate(line, th, .03); f = fin([(.42, 0), (-.34, 0), (-.42, .30), (-.46, .62), (-.34, .68), (-.12, .54), (.16, .28)], .13); f.data.transform(Matrix.Rotation(pi / 2, 4, "X")); f.location = (.05, 0, .36); on(self.mid, soft(f, "skin", G)).name = "fin"
        on(self.tail, soft(loft([ringpts(x, ry, rz, 0) for x, ry, rz in ((.08, .27, .28), (-.30, .17, .19), (-.66, .08, .11))]), "skin", G)); f = fin([(.10, .02), (-.10, .24), (-.36, .74), (-.52, .80), (-.40, .30), (-.30, 0), (-.40, -.26), (-.44, -.50), (-.28, -.46), (-.06, -.16), (.10, -.04)], .10); f.data.transform(Matrix.Rotation(pi / 2, 4, "X")); on(self.fan, soft(f, "skin", G))
        self.fins = []
        for s in (1, -1): h = pivot("flipper", self.front); h.location = (.20, s * .42, -.16); f = plate([(.20, 0), (-.18, 0), (-.40, s * .46), (-.34, s * .62), (-.20, s * .58), (.10, s * .26)], .10, .03); on(h, soft(f, "skin", G)); self.fins.append(h)
    def pose(self, anim, t):
        w = t * tau; amp = 1; up = pitch = x = roll = 0; op = .10
        if anim == "leap":                                                   # out of the water, one bite, and back in with a slap
            j = clamp((t - .06) / .80); up = 1.55 * 4 * j * (1 - j); pitch = -.95 * cos(j * pi) if 0 < j < 1 else 0; pitch *= bump(t, -.10, 1.02) ** .3 if t < .9 else ramp(1 - t, 0, .1); x = 1.6 * j - 1.6 * ramp(t, .90, 1) * 0; op = keys(t, (0, .1), (.22, 1.0), (.46, 1.05), (.54, 0), (.62, .5), (.70, .0), (1, .1)); amp = 1.5; w = t * tau * 2; roll = .3 * sin(j * tau) * .5
        self.root.location = (x, 0, self.D + up); self.root.rotation_euler = (roll, pitch, 0); self.front.location = (0, 0, 0); self.front.rotation_euler = (0, 0, .10 * amp * sin(w + .6)); self.jaw.location = (.52, 0, -.17); self.jaw.rotation_euler = (0, op * .75, 0)
        self.mid.location = (0, 0, 0); self.mid.rotation_euler = (0, 0, .10 * amp * sin(w)); self.tail.location = (-.80, 0, 0); self.tail.rotation_euler = (0, 0, .30 * amp * sin(w - .9)); self.fan.location = (-.62, 0, 0); self.fan.rotation_euler = (0, 0, .42 * amp * sin(w - 1.8))
        for h, s in zip(self.fins, (1, -1)): h.location = (.20, s * .42, -.16); h.rotation_euler = (-s * (.35 + .12 * sin(w)), .1, 0)

class Piranha:
    """Complimentary with every hot tub."""
    ANIMS = {"snap": (.34, True)}
    STRIDE, SCALE = 100, 1.0
    def build(self):
        G = (.14, .33, .32); self.root = pivot("root"); self.jaw = pivot("jaw", self.root); self.tail = pivot("tail", self.root); on(self.root, soft(blob(.20, (0, 0, .02), (1.18, .52, .98), 3, .03), "skin", G, moles=3), soft(blob(.155, (.03, 0, -.06), (1.05, .62, .80), 2, .03), "skin", CORAL), soft(ball(.10, (.15, 0, -.03), (1, .8, .7), 2), "flat", (.2, .04, .04)))
        f = plate([(.10, 0), (-.12, 0), (-.16, .12), (-.06, .13)], .03, .01); f.data.transform(Matrix.Rotation(pi / 2, 4, "X")); f.location = (0, 0, .19); on(self.root, soft(f, "skin", CORAL)); on(self.root, *[eyeball(.052, (.135, s * .078, .085), (.5, s, .1), EYE.red) for s in (1, -1)], *[paint(spike((.225 - abs(y) * .5, y, -.005), (.1, 0, -1), .075, .018, (0, 0, 0), 5, 3), "bone", STUFF.tooth) for y in (-.066, -.022, .022, .066)])
        self.jaw.location = (.03, 0, -.07); on(self.jaw, soft(blob(.115, (.11, 0, -.02), (1.1, .78, .45), 2, .03), "skin", CORAL), *[paint(spike((.215 - abs(y) * .6, y, .005), (-.05, 0, 1), .085, .020, (0, 0, 0), 5, 3), "bone", STUFF.tooth) for y in (-.05, 0, .05)])
        f = plate([(.05, .03), (-.10, .13), (-.17, .14), (-.12, 0), (-.17, -.14), (-.10, -.13), (.05, -.03)], .03, .01); f.data.transform(Matrix.Rotation(pi / 2, 4, "X")); on(self.tail, soft(f, "skin", CORAL)); self.tail.location = (-.24, 0, .02)
    def pose(self, anim, t):
        w = t * tau; self.root.location = (0, 0, 0); self.root.rotation_euler = (0, 0, .12 * sin(w)); self.jaw.location = (.03, 0, -.07); self.jaw.rotation_euler = (0, .35 + .40 * sin(w), 0); self.tail.location = (-.24, 0, .02); self.tail.rotation_euler = (0, 0, .6 * sin(w - 1))

class Gull:
    """Steals fries, wallets and hope. Flies around the origin."""
    ANIMS = {"fly": (.50, True), "glide": (1.6, True), "dive": (.30, True), "loot": (.44, True)}
    STRIDE, SCALE, TEXTURE = 100, 1.25, 512
    def build(self):
        W, G, O = (.58, .56, .51), (.30, .33, .37), (.52, .25, .05); self.root = pivot("root"); self.head = pivot("head", self.root); on(self.root, soft(blob(.17, (0, 0, 0), (1.55, .95, .90), 3, .03), "skin", W, moles=0), soft(tube([(-.18, 0, .02), (-.34, 0, .03), (-.44, 0, .04)], [.10, .085, .05], 8), "skin", G)); on(self.root, *[paint(tube([(-.06, s * .06, -.12), (-.20, s * .06, -.15), (-.26, s * .06, -.15)], [.016, .014, .03], 5), "bone", O) for s in (1, -1)])
        self.head.location = (.24, 0, .10); on(self.head, soft(blob(.125, (.04, 0, .03), n=3, wonk=.03), "skin", W, moles=0), paint(spike((.13, 0, .01), (1, 0, -.12), .23, .052, (0, 0, -.05), 7, 4), "bone", O), *[eyeball(.042, (.115, s * .072, .07), (.6, s * .8, .1), EYE.yellow) for s in (1, -1)], *[paint(tube([(.155, s * .035, .115), (.11, s * .095, .135)], [.014, .012], 5), "flat", COAL) for s in (1, -1)])
        self.wings = []
        for s in (1, -1):
            a, b = pivot("wing", self.root), None; b = pivot("tip", a); on(a, soft(plate([(.13, 0), (-.12, 0), (-.13, s * .34), (.10, s * .36)], .055, .02), "skin", G)); on(b, soft(plate([(.10, 0), (-.13, 0), (-.16, s * .22), (-.17, s * .40), (-.10, s * .42), (.03, s * .24)], .045, .018), "skin", G), soft(plate([(-.05, s * .28), (-.165, s * .27), (-.175, s * .425), (-.10, s * .44)], .052, .015), "skin", COAL)); self.wings.append((a, b, s))
        self.bill = pivot("bill", self.head); o = mesh_of([V3(.02 * sin(i * 1.4) + .0, y, -.30 * i / 5) for i in range(6) for y in (-.11, .11)] + [V3(.02 * sin(i * 1.4) + .014, y, -.30 * i / 5) for i in range(6) for y in (-.11, .11)], [(2*i, 2*i+1, 2*i+3, 2*i+2) for i in range(5)] + [(12+2*i+2, 12+2*i+3, 12+2*i+1, 12+2*i) for i in range(5)] + [(2*i, 2*i+2, 14+2*i, 12+2*i) for i in range(5)] + [(2*i+1, 13+2*i, 15+2*i, 2*i+3) for i in range(5)] + [(0, 12, 13, 1), (10, 11, 23, 22)])
        on(self.bill, paint(o, "cloth", (.20, .38, .16)), soft(ball(.05, (.012, 0, -.15), (.4, 1, 1), 2), "cloth", (.42, .52, .30)))
    def pose(self, anim, t):
        w = t * tau; self.root.location = (0, 0, .02 * -sin(w)); self.root.rotation_euler = (0, .0, 0); self.head.location = (.24, 0, .10); self.head.rotation_euler = (0, .1 - .05 * sin(w), 0); k = 1 if anim == "loot" else .02; self.bill.location = (.27, 0, -.03); self.bill.rotation_euler = (.15 * sin(w), .5 + .2 * sin(w), 0); self.bill.scale = (k, k, k)
        for a, b, s in self.wings:
            f, g = (.70 * sin(w) + .15, .55 * sin(w - 1.0)) if anim in ("fly", "loot") else (.16 + .05 * sin(w), -.10 + .05 * sin(w - 1)) if anim == "glide" else (.55 + .08 * sin(w), .35); a.location = (.02, s * .10, .07); a.rotation_euler = (s * f, .05, -s * (.9 if anim == "dive" else 0)); b.location = (0, s * .33, 0); b.rotation_euler = (s * g, 0, -s * (.35 if anim == "dive" else .05))

CREATURES = {"beach_surfer": Surfer, "beach_crab": Crab, "beach_tourist": Tourist, "beach_floatie": Floatie, "beach_guard": Guard, "beach_shark": Shark, "beach_piranha": Piranha, "beach_gull": Gull}
