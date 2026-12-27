"""Natives of Area 52 (map "area52", pack packs/area52).
  area52_jockey   a little grey in a cowboy hat, riding a zombie, steering by the ears
  area52_grey     the same little grey after its zombie has died: on foot and not happy
  area52_cow      she stood too close to the green barrels. Now she walks upright and has questions
  area52_cactus   looks like every other cactus (art/map_src/area52.py cactus_a) until you are near
  area52_hazmat   the suit did its job: nothing got OUT. Inflates and floats
  area52_coyote   two heads, one brain, and they take turns
  sh tools/bl.sh creaturekit art/creature_src/area52.py [names] --preview art/previews/area52
Everything is modelled in world coordinates and hung on hubs (joints); pose() only turns and moves hubs and lays the limbs."""
import random
from math import sin, cos, pi, tau
from mathutils import Euler
V3 = lambda *p: Vector(p)
clamp = lambda x, a=0.0, b=1.0: max(a, min(b, x))
ease = lambda t: (lambda u: u * u * (3 - 2 * u))(clamp(t))
ramp = lambda t, a, b: ease((t - a) / (b - a))
bump = lambda t, a, b: sin(pi * clamp((t - a) / (b - a)))
def keys(t, *k):
    if t <= k[0][0]: return k[0][1]
    for (a, u), (b, v) in zip(k, k[1:]):
        if t <= b: return u + (v - u) * ease((t - a) / max(b - a, 1e-6))
    return k[-1][1]
def step(ph, reach, lift, duty=.6):
    """A foot: slides back at constant speed while it carries, then swings forward through the air. -> forward, up"""
    ph %= 1
    if ph < duty: return reach * (.5 - ph / duty), 0
    k = (ph - duty) / (1 - duty); return reach * (-.5 + ease(k)), lift * sin(k * pi)
def joint(a, b, L1, L2, toward):
    a, b = Vector(a), Vector(b); d = b - a; D = clamp(d.length, .02, L1 + L2 - .002); d.normalize(); x = clamp((L1 * L1 - L2 * L2 + D * D) / (2 * D), -L1, L1); n = Vector(toward); n = n - d * n.dot(d)
    return a + d * x + (n.normalized() if n.length > 1e-4 else d.orthogonal().normalized()) * max(0, L1 * L1 - x * x) ** .5
def reach(a, b, L):
    """b, or the farthest point towards it that a limb of length L can touch."""
    a, b = Vector(a), Vector(b); d = b - a; return b if d.length <= L else a + d.normalized() * L
GREY, DARK, BLACK = (.33, .42, .31), (.10, .095, .10), (.045, .045, .055)
HIDE, PATCH, PINK = (.52, .48, .42), (.10, .085, .085), (.54, .32, .32)
CACT = (.115, .27, .10)
GOO = (.20, .62, .07)

class Rig:
    TEXTURE = 512
    def hub(self, name, at=(0, 0, 0), parent=None):
        h = pivot(name, parent); self.hubs = getattr(self, "hubs", {}); at = Vector(at)
        self.hubs[name] = (h, at - (self.hubs[parent.name][2] if parent else Vector()), at); h.location = self.hubs[name][1]; return h
    def on(self, hub, *things):
        for o in things:
            for q in (o if isinstance(o, (list, tuple)) else [o]): q.parent = hub; q.location = Vector(q.location) - self.hubs[hub.name][2]
        return things[0]
    def rest(self):
        for h, at, _ in self.hubs.values(): h.rotation_mode = "XYZ"; h.location = at; h.rotation_euler = (0, 0, 0); h.scale = (1, 1, 1)
    def move(self, hub, d=(0, 0, 0), r=None, s=None):
        hub.location = Vector(self.hubs[hub.name][1]) + Vector(d)
        if r is not None: hub.rotation_euler = r
        if s is not None: hub.scale = (s, s, s) if isinstance(s, (int, float)) else s
    def at(self, hub, p): return hub.matrix_world @ (Vector(p) - self.hubs[hub.name][2])
    def sync(self): bpy.context.view_layer.update()
    def leg(self, pieces, a, b, toward):
        L = [o["len"] for o in pieces]; b = reach(a, b, sum(L) * .995); pose_limb(pieces, [a, joint(a, b, L[0], L[1], toward), b]); return b
    def hang(self, group, start, land, turn, t, height=1.0):
        """A hub breaks loose: from the matrix `start` in an arc to `land`, turned by `turn` at the end, with one small bounce."""
        t = clamp(t); p0, q0, _ = start.decompose(); k = min(1, t / .75); b = clamp((t - .75) / .25)
        p = p0.lerp(Vector(land), 1 - (1 - t) ** 1.6); p.z = p0.z + (land[2] - p0.z) * k + 4 * height * k * (1 - k) + .8 * b * (1 - b) * height
        M = Euler([v * ease(t * 1.05) for v in turn]).to_matrix().to_4x4() @ q0.to_matrix().to_4x4(); M.translation = p; group.matrix_basis = group.parent.matrix_world.inverted() @ M if group.parent else M

def named(o, n): o.name = n; return o
def soft(o, kind, base, **k): k.setdefault("sharp", 85); return paint(o, kind, base, **k)
def boot(at, col=DARK, s=1): return [paint(chunk((.30 * s, .19 * s, .13 * s), (at[0] + .05 * s, at[1], at[2] + .065 * s), bevel=.4, wonk=.04), "leather", col)]

# ---------------------------------------------------------------- the little grey
class GreyParts:
    """Body, head, limbs of a grey. Rest pose: standing on the ground, feet at 0, 1.07 tall."""
    def grey(self, parent, base, k=1.0):
        P0 = Vector(base); w = lambda x, y, z: P0 + Vector((x, y, z)) * k
        self.gk, self.gw = k, w
        self.gbody = self.hub("grey body", w(0, 0, .36), parent); self.ghead = self.hub("grey head", w(.0, 0, .60), self.gbody)
        self.on(self.gbody, named(soft(tube([w(0, 0, .28), w(.0, 0, .34), w(.01, 0, .46), w(0, 0, .56), w(0, 0, .64)], [.07 * k, .125 * k, .135 * k, .10 * k, .055 * k], 12), "skin", GREY, stains=.1), "grey torso"))
        self.on(self.gbody, soft(ring(.128 * k, .022 * k, w(0, 0, .35), n=16, m=6), "leather", (.20, .11, .06)), paint(chunk((.03 * k, .07 * k, .06 * k), w(.128, 0, .35), bevel=.3), "gold", STUFF.gold if hasattr(STUFF, "gold") else (.50, .33, .07)))
        h = blob(.28 * k, w(.02, 0, .84), (.90, 1.0, 1.02), 3, .03)
        for v in h.data.vertices:                                             # a pointed chin
            z = v.co.z / (.28 * k)
            if z < 0: q = 1 + z * .55; v.co.x = v.co.x * q + .02 * k * -z; v.co.y *= q
        self.gskull = self.on(self.ghead, named(soft(h, "skin", GREY, moles=2), "grey skull"))
        for s in (1, -1):
            e = soft(blob(.115 * k, w(.215, s * .125, .815), (.50, .80, 1.22), 2, 0), "gel", BLACK); e.rotation_euler = (s * .55, 0, s * .42); self.on(self.ghead, e)
            self.on(self.ghead, soft(ball(.022 * k, w(.285, s * .125 + .03, .885), n=1), "flat", (.75, .82, .85)))
        self.on(self.ghead, soft(tube([w(.232, -.055, .640), w(.250, 0, .628), w(.232, .055, .640)], [.007 * k, .013 * k, .007 * k], 5), "flat", (.10, .12, .09)))
        self.garms, self.glegs = [], []
        for s, n in ((1, "left"), (-1, "right")):
            a = limb([.20 * k, .21 * k], [(.046 * k, .042 * k, .040 * k), (.040 * k, .038 * k, .055 * k)], 8); [soft(o, "skin", GREY) for o in a]; a[0].name, a[1].name = "grey arm " + n, "grey hand " + n; self.garms.append(a)
            g = limb([.17 * k, .19 * k], [(.060 * k, .055 * k, .048 * k), (.048 * k, .048 * k, .065 * k)], 8); soft(g[0], "skin", GREY); paint(g[1], "leather", (.26, .14, .07)); g[0].name, g[1].name = "grey thigh " + n, "grey boot " + n; self.glegs.append(g)
        self.ghat = wear("cowboy hat", self.cowboy(.225 * k)); settle(self.ghat, [self.gskull], w(.0, 0, 1.1), (-.10, .06)); self.hats = self.hub("hat hub", w(0, 0, 1.0), self.ghead)
        self.sync(); inv = Matrix.Translation(-self.hubs["hat hub"][2])
        for o in self.ghat: M = inv @ o.matrix_world; o.parent = self.hats; o.matrix_basis = M
    def cowboy(self, r):
        """A ten gallon hat: crown with a crease, brim rolled up at the sides."""
        brim = lathe([(r * .80, .012), (r * 1.1, .0), (r * 1.75, .02), (r * 1.80, .035), (r * 1.72, .05), (r * 1.1, .03), (r * .80, .04)], 24)
        for v in brim.data.vertices: y = v.co.y / (r * 1.8); v.co.z += r * .85 * abs(y) ** 2.4 - r * .10 * (v.co.x / (r * 1.8)) ** 2; v.co.y *= .92
        crown = lathe([(r * 1.02, .0), (r * 1.0, r * .35), (r * .95, r * .8), (r * .78, r * 1.05), (r * .35, r * 1.10), (0, r * 1.02)], 18)
        for v in crown.data.vertices:
            if v.co.z > r * .7: v.co.z -= r * .30 * max(0, 1 - abs(v.co.y) / (r * .45)); v.co.y *= .86
        rib = lathe([(r * 1.035, .03), (r * 1.06, .04), (r * 1.05, r * .27), (r * 1.01, r * .29)], 18)
        return [paint(brim, "leather", (.40, .25, .12)), paint(crown, "leather", (.42, .265, .13)), paint(rib, "cloth", (.46, .10, .07))]

class Grey(Rig, GreyParts):
    ANIMS = {"idle": (1.2, True), "walk": (.44, True), "attack": (.5, False), "hurt": (.3, False), "death": (1.1, False)}
    STRIDE, SCALE = 74, 1.0
    def build(self): self.root = self.hub("root"); self.grey(self.root, (0, 0, 0))
    def pose(self, anim, t):
        start = None
        if anim == "death" and t > .42: self.pose("death", .42); self.sync(); start = self.hats.matrix_world.copy()
        self.rest(); w = t * tau; up, x, pitch, roll, hp, hr, yaw = 0, 0, .04, 0, 0, 0, 0; hands = [V3(.12, .24, .40), V3(.12, -.24, .40)]; feet = [V3(.02, .09, .05), V3(.02, -.09, .05)]; flop = 0
        if anim == "idle": up = .012 * sin(w); hp = .05 * sin(w + .8); hr = .06 * sin(w)
        if anim == "walk":                                                    # panic: arms in the air
            up = .05 * abs(sin(w)) + .01; pitch = .20; roll = .07 * sin(w); hp = -.10 + .05 * sin(2 * w); hr = .14 * sin(w)
            for i, s in enumerate((1, -1)): f, u = step(t + .5 * i, .74 * .5, .20, .5); feet[i] = V3(f + .02, s * .09, .05 + u); hands[i] = V3(.10 + .10 * sin(2 * w + i * pi), s * (.30 + .06 * sin(2 * w)), .98 + .12 * sin(2 * w + i * pi))
        if anim == "attack":                                                  # hop and a two-handed slap
            a, b, c = ramp(t, 0, .32), ramp(t, .32, .48), ramp(t, .60, 1); k = 1 - c
            up = .22 * bump(t, .10, .55); x = (-.06 * a + .30 * b) * k; pitch = .04 + (-.30 * a + .75 * b) * k; hp = (-.25 * a + .15 * b) * k
            for i, s in enumerate((1, -1)): hands[i] = hands[i].lerp(V3(-.05, s * .22, 1.05), a * (1 - b)).lerp(V3(.55, s * .06, .52), b * k); feet[i] += V3(x * .6, 0, up * .9)
        if anim == "hurt": q = bump(t, 0, 1); pitch -= .35 * q; hp = -.3 * q; x = -.10 * q; hands = [h + V3(.05, 0, .30) * q for h in hands]
        if anim == "death":                                                   # spins once on the spot, sits, falls over backwards
            yaw = tau * 1.5 * ease(t / .5) - pi * 1.0 * ease(t / .5); fall = ramp(t, .42, .72); up = .10 * bump(t, .0, .42) + .10 * fall; pitch = .04 - 1.50 * fall - .12 * bump(t, .72, .88); x = -.10 * fall; hp = -.10 * fall; flop = fall
        self.move(self.gbody, (x, 0, up - .36 * flop + .12 * flop), (roll, pitch, yaw if anim == "death" else 0)); self.move(self.ghead, r=(hr, hp, .10 * sin(w) if anim == "idle" else 0)); self.sync()
        turn = Matrix.Rotation(yaw, 3, "Z") if anim == "death" else Matrix.Identity(3)
        for i, s in enumerate((1, -1)):
            sh, hp2 = self.at(self.gbody, (0, s * .10, .55)), self.at(self.gbody, (0, s * .07, .33)); h, f = turn @ hands[i], turn @ feet[i]
            if flop: h = h.lerp(self.at(self.gbody, (.02, s * .40, .70)), flop); f = f.lerp(self.at(self.gbody, (.06 + .10 * bump(t, .8, 1) * (i == 0), s * .16, .0)), flop)
            self.leg(self.garms[i], sh, h, turn @ V3(-.4, s * 1, -.2)); self.leg(self.glegs[i], hp2, f, turn @ V3(1, s * .2, .1))
        for o in self.ghat: o["loose"] = 0.0
        if anim == "death" and t > .42:
            self.sync(); self.hang(self.hats, start, (.10, -1.12, .06), (.0, 0, 2.4), (t - .42) / .55, .75)
            for o in self.ghat: o["loose"] = 99.0

# ---------------------------------------------------------------- the jockey
class Jockey(Rig, GreyParts):
    ANIMS = {"idle": (1.6, True), "walk": (.86, True), "attack": (.62, False), "hurt": (.32, False), "death": (1.0, False)}
    STRIDE, SCALE, TEXTURE = 92, .90, 1024
    SHIRT = (.36, .20, .30)
    def build(self):
        skin = SKIN.green; self.root = self.hub("root"); self.hips = self.hub("hips", (0, 0, .42), self.root); self.chest = self.hub("chest", (0, 0, .52), self.hips); self.head = self.hub("head", (.03, 0, .84), self.chest)
        self.on(self.hips, named(paint(tube([(0, 0, .30), (0, 0, .36), (0, 0, .46), (0, 0, .54)], [.15, .215, .235, .21], 14), "cloth", (.16, .19, .27), stains=.4), "pants"))
        self.on(self.chest, named(paint(tube([(0, 0, .46), (.02, 0, .54), (.03, 0, .68), (.0, 0, .80), (.0, 0, .87)], [.225, .265, .285, .225, .12], 16), "cloth", self.SHIRT, stains=.5), "shirt"))
        rim = [(.225 * cos(i * tau / 18), .245 * sin(i * tau / 18), .49) for i in range(18)]; self.on(self.chest, paint(cloth_ring(rim, .12, teeth=.5, seed=3), "cloth", self.SHIRT))
        sk = blob(.31, (.07, 0, 1.03), (.98, 1.06, .95), 3, .05, 2); self.skull = self.on(self.head, named(paint(sk, "skin", skin, moles=5), "skull"))
        self.on(self.head, eyeball(.095, (.315, .125, 1.09), (1, .25, .05), EYE.yellow), eyeball(.078, (.330, -.115, 1.10), (1, -.3, -.1), EYE.yellow))
        for y, z, a in ((.125, 1.185, -.35), (-.115, 1.17, .45)): self.on(self.head, paint(chunk((.10, .17, .05), (.325, y, z), (a, .3, 0), .4), "skin", skin))
        self.on(self.head, paint(blob(.055, (.385, .0, 1.02), (1, 1, .8), 2), "skin", (skin[0] * 1.05, skin[1] * .9, skin[2] * .9)))
        self.jaw = self.hub("jaw", (.10, 0, .93), self.head)
        self.on(self.head, paint(blob(.15, (.26, 0, .915), (.70, 1.05, .50), 2, .0), "skin", (.13, .035, .035)))
        self.on(self.jaw, paint(blob(.165, (.235, 0, .855), (.85, 1.12, .42), 2, .05), "skin", skin))
        for i, y in enumerate((-.095, -.02, .075)): self.on(self.jaw, paint(spike((.345 - abs(y) * .5, y, .885), (.1, 0, 1), .085 + .015 * (i % 2), .030, n=6, rings=3), "bone", STUFF.tooth))
        for y in (.05, -.07): self.on(self.head, paint(spike((.365, y, .955), (.05, 0, -1), .07, .026, n=6, rings=3), "bone", STUFF.tooth))
        for i in range(6): y = (-.27, -.22, -.25, .27, .22, .25)[i]; self.on(self.head, paint(spike((.10 + .07 * (i % 3), y, 1.19 + .02 * (i % 2)), (.3, y * 3.4, .7), .12, .024, (-.1, 0, .2), 5, 3), "hair", (.16, .11, .07)))
        self.ears = []
        for s, n in ((1, "left"), (-1, "right")):
            e = self.hub("ear " + n, (.03, s * .29, 1.04), self.head); self.ears.append(e)
            self.on(e, paint(blob(.12, (.02, s * .40, 1.10), (.34, 1.15, .95), 2, .06, 5), "skin", skin), paint(blob(.075, (.060, s * .40, 1.10), (.25, 1.15, .9), 2, .03), "skin", (skin[0] * 1.15, skin[1] * .72, skin[2] * .85)))
        self.arms, self.legs, self.feet = [], [], []
        for s, n in ((1, "left"), (-1, "right")):
            a = limb([.24, .25], [(.095, .085, .072), (.072, .075, .085)], 9); paint(a[0], "cloth", self.SHIRT); paint(a[1], "skin", skin, moles=1); a[0].name, a[1].name = "arm " + n, "forearm " + n; self.arms.append(a)
            for k in range(3): paint(spike((.25, (k - 1) * .055, .01 * k), (1, (k - 1) * .25, -.35), .11, .030, (0, 0, -.25), 6, 3), "skin", skin).parent = a[1]
            g = limb([.17, .17], [(.115, .105, .095), (.095, .09, .08)], 9); [paint(o, "cloth", (.16, .19, .27)) for o in g]; g[0].name, g[1].name = "thigh " + n, "shin " + n; self.legs.append(g)
            f = self.hub("foot " + n, (0, s * .13, 0), self.root); self.on(f, *boot((0, s * .13, 0), (.17, .10, .07))); self.feet.append(f)
        self.grey(self.chest, (-.15, 0, .77), .84)
    def pose(self, anim, t):
        self.rest(); w = t * tau; hup = hx = 0; cp, cr, cy = .14, 0, 0; jp, jr, jy, jaw = 0, 0, 0, .10; gp, gr, gu, ghp, ghr = -.02, 0, 0, .04, 0; yank = [.0, .0]; feet = [V3(.03, .13, 0), V3(-.03, -.13, 0)]; hands = [V3(.42, .27, .58), V3(.40, -.27, .52)]; wave = 0; tilt = 0; down = 0; gone = 0
        if anim == "idle": hup = .012 * sin(w); jr = .05 * sin(w); cp += .02 * sin(w + 1); ghp = .05 * sin(w - .6); ghr = .07 * sin(w + 1); yank = [.25 + .2 * sin(w), .25 - .2 * sin(w)]; hands = [h + V3(0, 0, .02 * sin(w + i)) for i, h in enumerate(hands)]
        if anim == "walk":                                                    # left ear, right ear, left ear...
            pull = sin(w); hup = .030 * cos(2 * w); hx = 0; cr = .09 * sin(w); cp = .20 + .03 * sin(2 * w); cy = .12 * sin(w); jr = -.20 * pull; jy = -.16 * pull; jaw = .16 + .08 * sin(2 * w)
            gr = .13 * sin(w - .7); gp = -.12 + .07 * sin(2 * w - .8); gu = .020 * sin(2 * w - .5); ghp = .10 + .08 * sin(2 * w - 1.4); ghr = -.14 * sin(w - 1.1); yank = [.5 + .5 * pull, .5 - .5 * pull]
            for i, s in enumerate((1, -1)): f, u = step(t + .5 * i, .92 / .90 * .6, .13, .6); feet[i] = V3(f, s * .13, u); hands[i] = V3(.46 + .03 * sin(w + i * pi), s * .24, .62 + .06 * sin(w + i * 2))
        if anim == "attack":                                                  # the grey pulls both ears back, then sends the zombie in, teeth first
            a, b, c = ramp(t, 0, .34), ramp(t, .34, .50), ramp(t, .64, 1); k = 1 - c
            cp = .14 + (-.36 * a + .80 * b) * k; jp = (-.38 * a + .30 * b) * k; jaw = .10 + (.55 * a - .50 * b) * k + .1 * c * k; hx = (-.08 * a + .26 * b) * k; gp = -.02 + (-.30 * a + .15 * b) * k; ghp = .04 + (.05 * a - .25 * b) * k; yank = [.25 + (.75 * a - .8 * b) * k] * 2; wave = b * k
            for i, s in enumerate((1, -1)): hands[i] = hands[i].lerp(V3(.12, s * .42, .86), a * (1 - b) * k).lerp(V3(.72, s * .12, .70), b * k); feet[i] += V3((.10 if i == 0 else -.06) * a * k, 0, 0)
        if anim == "hurt": q = bump(t, 0, 1); cp -= .30 * q; jp = -.25 * q; jaw += .3 * q; gp = -.35 * q; ghp = .2 * q; hx = -.06 * q; yank = [.25 + .6 * q] * 2; hands = [h + V3(-.05, 0, .12) * q for h in hands]
        if anim == "death": gone = ramp(t, .02, .40); down = ramp(t, .16, .62); tilt = 1.45 * down + .10 * bump(t, .62, .80); jaw = .10 + .35 * down; jp = -.55 * down
        self.move(self.hips, (hx + .20 * down, 0, hup - .13 * down), (cr * .4, tilt * .9 + cp * .25, cy * .3)); self.move(self.chest, r=(cr * .6, cp * .75 + tilt * .1, cy)); self.move(self.head, r=(jr, jp - cp * .55, jy)); self.move(self.jaw, r=(0, jaw, 0))
        sit = V3(0, 0, 0); self.move(self.gbody, sit + V3(0, 0, gu), (gr, gp - cp * .5, 0)); self.move(self.ghead, r=(ghr, ghp, 0))
        for i, s in enumerate((1, -1)): self.move(self.ears[i], (0, s * .02 * yank[i], .03 * yank[i]), (s * .35 * yank[i], -.45 * yank[i], s * .30 * yank[i]), 1 + .10 * yank[i])
        self.sync()
        if gone: M = self.gbody.matrix_world.copy(); p = M.translation + V3(.95 * gone, 0, .55 * sin(pi * min(1, gone * .8)) - .62 * gone); M = Matrix.Translation(p) @ Euler((0, .5 * sin(gone * pi), 0)).to_matrix().to_4x4() @ Matrix.Scale(1 if t < .40 else .01, 4); self.gbody.matrix_basis = self.gbody.parent.matrix_world.inverted() @ M; self.sync()
        G = self.gw; gs = 1 if t < .40 or not gone else .01
        for i, s in enumerate((1, -1)):
            sh = self.at(self.gbody, G(0, s * .10, .55)); hp = self.at(self.gbody, G(.02, s * .09, .35)); ear = self.at(self.ears[i], (.0, s * .43, 1.16)); foot = self.at(self.chest, (.265, s * .20, .70)); knee = V3(.3, s, .3)
            if wave and i == 1: ear = ear.lerp(self.at(self.gbody, G(.30, -.12, 1.0)), wave)
            if gone: ear = ear.lerp(self.at(self.gbody, G(.12, s * .34, .95)), clamp(gone * 4)); foot = foot.lerp(self.at(self.gbody, G(.12, s * .10, .02)), clamp(gone * 4))
            self.leg(self.garms[i], sh, ear, (-.35, s, .25)); self.leg(self.glegs[i], hp, foot, knee)
            if gs < 1:
                for o in self.garms[i] + self.glegs[i]: o.scale = (gs, gs, gs); o.location = self.gbody.matrix_world.translation
            sh = self.at(self.chest, (.0, s * .255, .765)); h = hands[i]
            if down: h = h.lerp(V3(.98, s * .34, .09), down)
            self.leg(self.arms[i], sh, h, (-.3, s * .7, -.6))
            hip = self.at(self.hips, (0, s * .115, .40)); f = feet[i] + V3(hx * .3, 0, 0)
            if down: f = f.lerp(V3(-.30, s * .16, .05), down)
            self.move(self.feet[i], f - V3(0, s * .13, 0), (0, 1.25 * down - (.5 * f.z if anim == "walk" else 0) * 1.5, 0)); self.leg(self.legs[i], hip, f + V3(-.01 - .05 * down, 0, .10 + .02 * down), (1, s * .15, .0))
        for o in self.ghat: o["loose"] = 99.0 if gs < 1 else 0.0

# ---------------------------------------------------------------- the cow
class Cow(Rig):
    ANIMS = {"idle": (1.9, True), "walk": (1.04, True), "attack": (.75, False), "hurt": (.36, False), "special": (1.1, False), "death": (1.5, False)}
    STRIDE, SCALE, TEXTURE = 98, .96, 1024
    def build(self):
        self.root = self.hub("root"); self.hips = self.hub("hips", (0, 0, .46), self.root); self.chest = self.hub("chest", (0, 0, .75), self.hips); self.head = self.hub("head", (.10, 0, 1.18), self.chest)
        body = tube([(-.02, 0, .32), (-.02, 0, .40), (.02, 0, .58), (.04, 0, .78), (.03, 0, .98), (.03, 0, 1.14), (.05, 0, 1.24)], [.17, .29, .375, .37, .30, .235, .15], 18); self.on(self.chest, named(paint(body, "skin", HIDE, stains=.25), "barrel"))
        for p, r, sc, sd in (((.20, .23, .80), .20, (.8, .8, 1.1), 1), ((-.12, -.27, .72), .23, (1, .75, 1), 2), ((.24, -.16, 1.00), .13, (.8, 1, .9), 3), ((-.24, .16, .95), .20, (.7, 1, 1.1), 4), ((.10, .28, .50), .13, (1, .6, .8), 5)): self.on(self.chest, soft(blob(r, p, sc, 2, .2, sd), "skin", PATCH))
        self.udder = self.hub("udder", (.30, 0, .55), self.chest); self.on(self.udder, named(soft(blob(.165, (.36, 0, .47), (.85, 1.1, .9), 2, .04), "skin", PINK), "udder bag"))
        for y, z, dx in ((.085, .40, .0), (-.085, .40, .0), (.06, .47, .08), (-.06, .47, .08)): self.on(self.udder, soft(tube([(.42 + dx * .6, y, z), (.50 + dx * .6, y * 1.25, z - .05), (.545 + dx * .6, y * 1.3, z - .08)], [.042, .034, .026], 6), "skin", (.50, .26, .28)))
        collar = self.hub("collar", (.05, 0, 1.12), self.chest); self.on(collar, paint(ring(.245, .035, (.035, 0, 1.12), (0, .12, 0), 22, 7), "leather", (.38, .08, .06)))
        self.bell = self.hub("bell", (.27, 0, 1.08), self.chest); self.on(self.bell, paint(lathe([(0, .02), (.05, .01), (.075, -.05), (.10, -.14), (.09, -.15), (0, -.13)], 12), "gold", (.46, .31, .07)), soft(ball(.03, (0, 0, -.155), n=1), "metal", DARK))
        for o in self.bell.children: o.location = (.03, 0, -.02)
        sk = tube([(-.12, 0, 1.36), (-.06, 0, 1.37), (.08, 0, 1.36), (.20, 0, 1.32), (.30, 0, 1.28)], [.12, .205, .225, .19, .16], 14); self.skull = self.on(self.head, named(paint(sk, "skin", HIDE), "skull"))
        self.on(self.head, soft(blob(.19, (.375, 0, 1.235), (.72, 1.12, .82), 3, .03), "skin", PINK), soft(blob(.16, (.02, .10, 1.48), (1.1, .9, .5), 2, .12, 4), "skin", PATCH))
        for s in (1, -1):
            self.on(self.head, soft(ball(.036, (.505, s * .085, 1.275), n=1), "flat", (.14, .05, .06)))
            self.on(self.head, eyeball(.110 if s > 0 else .092, (.165, s * .135, 1.50), (1, s * .35, .15 * s), ((.90, .88, .78), (.55, .50, .40))), soft(ball(.040, (.165 + (.090 if s > 0 else .074), s * (.135 + (.052 if s > 0 else .040)), 1.50 + (.030 if s > 0 else -.022)), n=2), "flat", BLACK))
            self.on(self.head, paint(tube([(-.02, s * .14, 1.50), (-.04, s * .26, 1.55), (.0, s * .33, 1.66), (.05, s * .32, 1.76)], [.055, .05, .035, .010], 8), "bone", STUFF.horn))
        self.on(self.head, eyeball(.060, (.225, .0, 1.545), (1, 0, .3), EYE.yellow))                                    # the third one came with the barrels
        self.ears = []
        for s, n in ((1, "left"), (-1, "right")):
            e = self.hub("ear " + n, (-.05, s * .19, 1.42), self.head); self.ears.append(e); self.on(e, paint(tube([(-.05, s * .17, 1.42), (-.06, s * .30, 1.42), (-.05, s * .42, 1.37), (-.04, s * .47, 1.33)], [.045, .085, .065, .015], 8), "skin", PATCH if s > 0 else HIDE))
        self.on(self.ears[1], paint(chunk((.02, .10, .08), (.03, -.36, 1.35), bevel=.2), "flat", (.50, .37, .06)))       # ear tag
        self.jaw = self.hub("jaw", (.12, 0, 1.18), self.head); self.on(self.jaw, soft(blob(.14, (.33, 0, 1.105), (.95, 1.05, .45), 2, .03), "skin", HIDE), paint(chunk((.09, .15, .05), (.415, 0, 1.155), bevel=.3), "bone", STUFF.tooth))
        self.tongue = self.hub("tongue", (.40, -.06, 1.13), self.jaw); self.on(self.tongue, soft(tube([(.38, -.06, 1.14), (.47, -.07, 1.12), (.51, -.08, 1.04), (.51, -.085, .96)], [.035, .05, .05, .022], 7), "skin", (.52, .16, .20)))
        self.tail = self.hub("tail", (-.27, 0, .48), self.hips); self.on(self.tail, soft(tube([(-.26, 0, .48), (-.42, .0, .44), (-.52, .02, .30), (-.50, .03, .18)], [.04, .03, .026, .024], 7), "skin", HIDE), paint(blob(.065, (-.50, .03, .13), (.9, .9, 1.3), 2, .2), "hair", PATCH))
        self.arms, self.legs, self.hands, self.feet = [], [], [], []
        for s, n in ((1, "left"), (-1, "right")):
            a = limb([.25, .25], [(.10, .092, .078), (.078, .072, .066)], 9); [paint(o, "skin", HIDE) for o in a]; a[0].name, a[1].name = "arm " + n, "forearm " + n; self.arms.append(a); paint(chunk((.13, .13, .13), (.29, 0, 0), bevel=.3), "leather", PATCH).parent = a[1]
            g = limb([.20, .20], [(.135, .12, .095), (.095, .085, .075)], 9); [paint(o, "skin", HIDE if s > 0 else PATCH) for o in g]; g[0].name, g[1].name = "thigh " + n, "shin " + n; self.legs.append(g)
            f = self.hub("hoof " + n, (0, s * .16, 0), self.root); self.on(f, paint(chunk((.21, .17, .13), (.03, s * .16, .065), bevel=.32), "leather", PATCH if s > 0 else (.16, .13, .11))); self.feet.append(f)
    def pose(self, anim, t):
        self.rest(); w = t * tau; hx = hup = 0; tilt, sway, cp, cr, cy = 0, 0, .06, 0, 0; hp = hr = hy = 0; jaw = .05; ud, ur, bl, tg = 0, 0, 0, 0; ear = .1 * sin(w * 2) if anim == "idle" else 0; feet = [V3(.02, .16, 0), V3(-.02, -.16, 0)]; hands = [V3(.40, .30, .86), V3(.42, -.30, .80)]; down = 0; tl = .2 * sin(w)
        if anim == "idle": hup = .012 * sin(w); cp += .02 * sin(w + 1); hp = .03 * sin(w); jaw = .08 + .07 * sin(3 * w); hy = .10 * sin(w); hr = .05 * sin(w + 1); ud = .05 * sin(w); tg = .1 * sin(w)
        if anim == "walk":
            hup = .028 * cos(2 * w); cr = .13 * sin(w); cy = .16 * sin(w); cp = .13 + .03 * sin(2 * w); hp = -.05 + .07 * sin(2 * w - 1); hr = -.12 * sin(w - .5); jaw = .12 + .06 * sin(2 * w); ud = .20 * sin(2 * w - 1.2); ur = .30 * sin(w - 1.0); bl = .35 * sin(w - .8); tg = .3 * sin(2 * w - 1.6); tl = .5 * sin(w - .6); ear = .2 * sin(2 * w - 1)
            for i, s in enumerate((1, -1)): f, u = step(t + .5 * i, .98 / .96 * .62, .16, .62); feet[i] = V3(f, s * .16, u); hands[i] = V3(.46 - .06 * sin(w + i * pi), s * .27, .92 + .07 * sin(w + i * 2.4))
        if anim == "attack":                                                  # lowers the horns and means it
            a, b, c = ramp(t, 0, .38), ramp(t, .38, .54), ramp(t, .66, 1); k = 1 - c
            cp = .06 + (-.28 * a + .95 * b) * k; hp = (.55 * a + .05 * b) * k; hx = (-.12 * a + .34 * b) * k; ud = (-.3 * a + .9 * b) * k; bl = (.4 * a - 1.0 * b) * k; jaw = .05 + .2 * a * k; tl = .6 * a * k
            for i, s in enumerate((1, -1)): hands[i] = hands[i].lerp(V3(-.02, s * .46, 1.0), a * k); feet[i] += V3((.16 if i == 0 else -.10) * a * k, 0, 0)
        if anim == "hurt": q = bump(t, 0, 1); cp -= .28 * q; hp = -.22 * q; jaw = .05 + .4 * q; hx = -.05 * q; ud = .5 * q; tg = .5 * q; hands = [h + V3(-.06, 0, .14) * q for h in hands]
        if anim == "special":                                                 # fresh milk, green: arms on the hips, udder forward
            a = ramp(t, 0, .25) * (1 - ramp(t, .85, 1)); sh = sin(t * 60) * .5 * a * (.3 < t < .85); cp = .06 - .42 * a; hp = .35 * a; hx = .10 * a; ud = -.75 * a + .10 * sh; ur = .15 * sh; jaw = .05 + .35 * a; tl = .8 * a; hands = [hands[i].lerp(V3(.05, s * .44, .60), a) for i, s in enumerate((1, -1))]
        if anim == "death":                                                   # stands, thinks about it, falls on her back, four legs up
            q = bump(t, 0, .28); hy = .35 * sin(clamp(t / .28) * tau); cp = .06 - .15 * q; down = ramp(t, .24, .52); tilt = -1.50 * down - .10 * bump(t, .52, .66); jaw = .05 + .35 * down; tg = .9 * down; hp = -.18 * down; ud = .4 * bump(t, .5, .8); bl = -.8 * down; ear = .5 * bump(t, .52, .7)
        self.move(self.hips, (hx - .10 * down, 0, hup - .10 * down + .05 * bump(t, .52, .66) * (down > 0)), (sway + cr * .35, tilt + cp * .2, cy * .3)); self.move(self.chest, r=(cr * .65, cp * .8, cy * .7)); self.move(self.head, r=(hr, hp - cp * .6, hy)); self.move(self.jaw, r=(0, jaw, 0)); self.move(self.tongue, r=(.3 * tg, tg * .5, 0))
        self.move(self.udder, r=(ur, ud, 0)); self.move(self.bell, r=(bl, .4 * bl, 0)); self.move(self.tail, r=(0, -1.35 * down, tl * (1 - down))); [self.move(e, r=(s * ear, 0, 0)) for e, s in zip(self.ears, (1, -1))]; self.sync()
        for i, s in enumerate((1, -1)):
            sh = self.at(self.chest, (.06, s * .25, 1.02)); h = hands[i]; tw = .06 * sin(t * 50 + i * 2) * bump(t, .6, .95)
            if down: h = h.lerp(self.at(self.chest, (.60 + tw, s * .24, 1.02)), down)
            self.leg(self.arms[i], sh, h, (-.2, s, -.5))
            hip = self.at(self.hips, (0, s * .16, .42)); f = feet[i] + V3(hx * .35, 0, 0)
            if down: f = f.lerp(self.at(self.hips, (.52 + tw, s * .20, .36)), down)
            self.move(self.feet[i], f - V3(0, s * .16, 0), (0, -1.45 * down + (.7 * f.z if anim == "walk" else 0), 0)); d = V3(0, 0, .10) * (1 - down) + V3(-.10, 0, 0) * down; self.leg(self.legs[i], hip, f + d, (1, s * .2, 0) if not down else (0, s * .3, 1))

# ---------------------------------------------------------------- the cactus
class Cactus(Rig):
    ANIMS = {"idle": (1.3, True), "walk": (.66, True), "attack": (.62, False), "hurt": (.3, False), "special": (.85, False), "asleep": (1.0, True), "spawn": (.9, False), "death": (1.0, False)}
    STRIDE, SCALE = 66, 1.0
    H, R = 1.55, .27
    def build(self):
        h, r = self.H, self.R; self.root = self.hub("root"); self.body = self.hub("body", (0, 0, .0), self.root); R = random.Random(1)
        def trunk(pts, rr):
            n = 14; o = tube(pts, rr, n)
            for i, v in enumerate(o.data.vertices):
                c = V3(*pts[i // n]) if i < n * len(pts) else None
                if c is not None and i % 2: v.co = c + (v.co - c) * .84
            return paint(o, "skin", (.16, .30, .13), stains=.25, sharp=75)
        self.on(self.body, named(trunk([(0, 0, -.05), (0, 0, .25), (0, 0, h * .55), (0, 0, h * .85), (0, 0, h * .96), (0, 0, h)], [r * .92, r, r * 1.06, r * .92, r * .62, r * .2]), "trunk")); self.arms = []
        for z, s, up, n in ((.62, 1, .30, "left"), (.86, -1, .42, "right")):
            a = self.hub("arm " + n, (0, s * r * .75, z), self.body); self.arms.append(a)
            self.on(a, trunk([(0, s * r * .6, z), (0, s * (r + .16), z), (0, s * (r + .27), z + .10), (0, s * (r + .29), z + up), (0, s * (r + .29), z + up + .10), (0, s * (r + .29), z + up + .14)], [.12, .13, .145, .14, .10, .04]))
        for i in range(26):
            a, z = R.random() * tau, .15 + R.random() * (h * .8)
            self.on(self.body, paint(spike((r * .92 * cos(a), r * .92 * sin(a), z), (cos(a), sin(a), .3), .11, .016, n=4, rings=3), "bone", (.50, .46, .33)))
        self.flower = self.hub("flower", (0, 0, h), self.body)
        for i in range(6): a = i * tau / 6; o = soft(blob(.085, (.085 * cos(a), .085 * sin(a), h + .03), (1, .6, .45), 2), "skin", (.52, .14, .26)); o.rotation_euler = (0, -.5, a); self.on(self.flower, o)
        self.on(self.flower, soft(ball(.05, (0, 0, h + .06), n=1), "skin", (.46, .32, .05)))
        self.face = self.hub("face", (0, 0, .95), self.body); self.eyes, self.lids = [], []
        for s, q in ((1, .115), (-1, .095)):
            e = self.hub("eye %d" % s, (.215, s * .125, 1.20), self.face); self.eyes.append(e); self.on(e, eyeball(q, (.225, s * .125, 1.20), (1, s * .2, -.05), EYE.yellow), paint(chunk((.11, .20, .055), (.265, s * .125, 1.20 + q * .95), (s * .42, .25, 0), .4), "skin", (.16, .30, .13)))
        self.mouth = self.hub("mouth", (.16, 0, .84), self.face); self.on(self.mouth, named(soft(blob(.215, (.135, 0, .84), (.82, 1.02, .82), 3, .03), "skin", (.20, .035, .045)), "maw"), soft(blob(.115, (.255, 0, .755), (.85, 1.1, .45), 2, .03), "skin", (.46, .13, .17)))
        lips = [(.135 + .82 * .215 * cos(a * .0) * .80, .205 * sin(a), .84 + .172 * cos(a)) for a in [i * tau / 18 for i in range(19)]]; self.on(self.mouth, paint(tube(lips, [.030] * 19, 6, False), "skin", (.20, .33, .13)))
        for i in range(12): a = i * tau / 12 + .2; self.on(self.mouth, paint(spike((.283, .185 * sin(a), .84 + .155 * cos(a)), (.10, -sin(a), -cos(a)), .105 + .02 * (i % 2), .028, n=6, rings=3), "bone", STUFF.tooth))
        self.roots = []
        for s, n in ((1, "left"), (-1, "right")):
            f = self.hub("root " + n, (0, s * .13, 0), self.root); self.roots.append(f); self.on(f, paint(tube([(0, s * .10, .30), (0, s * .12, .16), (.01, s * .13, .07)], [.10, .085, .09], 8), "wood", (.30, .19, .11)))
            for k in range(5): a = -1.1 + k * .75; self.on(f, paint(tube([(0, s * .13, .08), (.13 * cos(a), s * .13 + .11 * sin(a), .055), (.23 * cos(a), s * .13 + .19 * sin(a), .012)], [.06, .042, .012], 6), "wood", (.30, .19, .11)))
    def pose(self, anim, t):
        self.rest(); w = t * tau; up, x, pitch, roll, yaw = .14, 0, 0, 0, 0; awake, op, arm, fl = 1, .55, [0, 0], 1; feet = [V3(0, 0, 0), V3(0, 0, 0)]; armp = [0, 0]; squash = 1
        if anim == "asleep": up, awake = 0, 0
        if anim == "spawn": q = ramp(t, 0, .8); up = -1.75 * (1 - q) + .05 * bump(t, .7, 1); awake = 0; yaw = .5 * (1 - q) * sin(t * 20)
        if anim == "special":                                                 # one eye. The other eye. All the teeth
            up = .14 * ramp(t, .30, .50) + .16 * bump(t, .30, .65); awake = 1; op = keys(t, (.25, 0), (.5, 1.25), (.75, 1.1), (1, .55)); arm = [.9 * bump(t, .35, .95)] * 2; pitch = -.18 * bump(t, .35, .8); roll = .10 * sin(t * 40) * bump(t, .5, .95); fl = 1 + .5 * bump(t, .3, .8)
        if anim == "idle": roll = .03 * sin(w); pitch = .03 * sin(w + 1); op = .50 + .18 * sin(w); arm = [.10 * sin(w), .10 * sin(w + 1)]; squash = 1 + .012 * sin(w)
        if anim == "walk":                                                    # waddles from root to root
            roll = .15 * sin(w); up = .14 + .05 * abs(cos(w)); yaw = .16 * sin(w); pitch = .10 + .04 * sin(2 * w); op = .60 + .35 * sin(2 * w); arm = [.25 + .30 * sin(w), .25 - .30 * sin(w)]; armp = [.35 * sin(w), -.35 * sin(w)]
            for i, s in enumerate((1, -1)): f, u = step(t + .5 * i, .66 * .55, .15, .55); feet[i] = V3(f, 0, u)
        if anim == "attack":                                                  # a hug, the pointy kind
            a, b, c = ramp(t, 0, .36), ramp(t, .36, .52), ramp(t, .66, 1); k = 1 - c; pitch = (-.26 * a + .78 * b) * k; x = (-.08 * a + .22 * b) * k; op = .5 + (.95 * a - 1.15 * b) * k; arm = [(.75 * a - .85 * b) * k] * 2; armp = [(-.5 * a + 1.7 * b) * k] * 2; up = .14 + .06 * bump(t, .3, .6)
        if anim == "hurt": q = bump(t, 0, 1); pitch = -.24 * q; op = .5 + .5 * q; arm = [.4 * q] * 2; x = -.05 * q; squash = 1 - .05 * q
        fall = 0
        if anim == "death": fall = ramp(t, .22, .66) ** 1.5; roll = .20 * sin(t * 30) * bump(t, 0, .30); pitch = -1.50 * fall - .09 * bump(t, .66, .82); op = .55 + .5 * bump(t, .0, .5) - .45 * ramp(t, .6, .9); up = .14 + .12 * fall; x = .10 * fall; arm = [-.45 * fall, .35 * fall]; fl = 1
        eye = [ramp(t, 0, .10), ramp(t, .18, .28)] if anim == "special" else [awake, awake]; mouth = ramp(t, .25, .42) if anim == "special" else awake; legs = ramp(t, .28, .48) if anim == "special" else awake
        self.move(self.body, (x, 0, up), (roll, pitch, yaw)); self.move(self.flower, r=(0, 0, .3 * sin(w) if anim == "walk" else 0), s=fl)
        for i, e in enumerate(self.eyes): k = max(.01, eye[i]); self.move(e, (-.14 * (1 - k), 0, 0), s=k)
        k = max(.01, mouth); self.move(self.mouth, (-.14 * (1 - k), 0, 0), s=(k, k * (1.0 - .10 * clamp(op)), k * clamp(.30 + op * .75, .12, 1.3)))
        for i, s in enumerate((1, -1)): self.move(self.arms[i], r=(s * arm[i], 0, s * armp[i]))
        self.sync()
        for i, s in enumerate((1, -1)):
            k = max(.01, legs); f = feet[i]
            if fall: f = f.lerp(self.at(self.body, (0, s * .13, -.16)) - V3(0, s * .13, 0), fall)
            self.move(self.roots[i], f + V3(x * .3, 0, 0) * (1 - fall) + V3(0, 0, .06 * (1 - k)), (0, -1.4 * fall + 1.2 * f.z * (1 - fall), 0), k)

# ---------------------------------------------------------------- the hazmat
class Hazmat(Rig):
    ANIMS = {"idle": (1.7, True), "walk": (.96, True), "attack": (.7, False), "hurt": (.34, False), "special": (.9, False), "float": (2.0, True), "death": (1.15, False)}
    STRIDE, SCALE, TEXTURE = 84, .95, 1024
    SUIT = (.62, .43, .085)
    def build(self):
        S = self.SUIT; self.root = self.hub("root"); self.hips = self.hub("hips", (0, 0, .44), self.root); self.belly = self.hub("belly", (0, 0, .66), self.hips); self.head = self.hub("head", (.02, 0, 1.02), self.belly)
        self.on(self.belly, named(soft(blob(.40, (0, 0, .66), (.92, 1.0, .98), 3, .04, 3), "leather", S, stains=.35), "suit"))
        self.on(self.belly, paint(tube([(.33 + .035 * sin(i / 8 * pi), 0, .38 + i * .07) if 0 < i < 8 else (.30, 0, .38 + i * .07) for i in range(9)], [.022] * 9, 6), "metal", DARK))
        self.on(self.belly, paint(chunk((.04, .16, .16), (.355, .16, .80), (0, -.35, .42), .2), "flat", (.06, .06, .055)))
        self.on(self.belly, paint(chunk((.045, .12, .025), (.375, .165, .80), (0, -.35, .42), .2), "flat", (.60, .45, .08)), paint(chunk((.045, .025, .12), (.375, .165, .80), (0, -.35, .42), .2), "flat", (.60, .45, .08)))
        self.on(self.hips, named(soft(tube([(0, 0, .30), (0, 0, .38), (0, 0, .50)], [.20, .27, .30], 14), "leather", (S[0] * .92, S[1] * .92, S[2] * .92)), "seat"), paint(ring(.315, .045, (0, 0, .50), n=22, m=7), "leather", DARK))
        hood = blob(.335, (.0, 0, 1.24), (.98, 1.05, 1.0), 3, .02); self.on(self.head, named(soft(hood, "leather", S, stains=.25), "hood"))
        self.on(self.head, paint(ring(.285, .042, (.12, 0, 1.24), (0, pi / 2, 0), 24, 8), "leather", DARK))
        self.goo = self.on(self.head, named(soft(blob(.285, (.13, 0, 1.24), (.86, 1, 1), 3, 0), "gel", GOO), "goo"))
        self.zed = self.hub("face", (.33, 0, 1.23), self.head)                                                             # somebody is still in there
        self.on(self.zed, soft(blob(.180, (.262, 0, 1.215), (.88, 1.0, 1.05), 2, .05), "skin", (.15, .27, .11)), eyeball(.066, (.392, .078, 1.270), (1, .2, 0), EYE.yellow), eyeball(.052, (.398, -.070, 1.280), (1, -.4, .2), EYE.yellow), soft(blob(.060, (.400, .0, 1.140), (.5, 1.35, .9), 1, 0), "flat", (.07, .07, .035)), paint(chunk((.03, .035, .045), (.430, .02, 1.172), bevel=.3), "bone", STUFF.tooth), paint(chunk((.03, .035, .045), (.428, -.03, 1.110), bevel=.3), "bone", STUFF.tooth))
        self.bub = []
        for i, (y, r) in enumerate(((.16, .036), (-.17, .030), (-.10, .022), (.10, .024))): b = self.hub("bubble %d" % i, (.35, y, 1.10), self.head); self.bub.append((b, y, r)); self.on(b, soft(ball(r, (.35, y, 1.10), n=1), "gel", (.42, .78, .22)))
        self.on(self.belly, paint(tube([(-.40, .13, .50), (-.43, .13, .56), (-.43, .13, .88), (-.40, .13, .95)], [.06, .105, .105, .05], 12), "metal", (.36, .37, .36)), paint(tube([(-.40, -.13, .50), (-.43, -.13, .56), (-.43, -.13, .88), (-.40, -.13, .95)], [.06, .105, .105, .05], 12), "metal", (.36, .37, .36)))
        self.on(self.belly, paint(tube([(-.40, .13, .96), (-.40, .20, 1.10), (-.26, .30, 1.16)], [.03] * 3, 7), "leather", DARK))
        self.arms, self.legs, self.feet = [], [], []
        for s, n in ((1, "left"), (-1, "right")):
            a = limb([.24, .22], [(.12, .115, .10), (.10, .10, .085)], 10); [soft(o, "leather", S) for o in a]; a[0].name, a[1].name = "arm " + n, "forearm " + n; self.arms.append(a)
            for o in [paint(ring(.092, .024, (.17, 0, 0), (0, pi / 2, 0), 14, 6), "leather", DARK), soft(blob(.10, (.26, 0, 0), (1.05, 1.0, .85), 2, .03), "leather", DARK)] + [soft(blob(.042, (.34, (k - 1) * .055, -.02), (1.4, .9, .9), 1, .02), "leather", DARK) for k in range(3)]: o.parent = a[1]
            g = limb([.17, .17], [(.145, .135, .12), (.12, .12, .105)], 10); [soft(o, "leather", S) for o in g]; g[0].name, g[1].name = "thigh " + n, "shin " + n; self.legs.append(g)
            f = self.hub("boot " + n, (0, s * .17, 0), self.root); self.feet.append(f); self.on(f, *boot((.0, s * .17, 0), DARK, 1.15), paint(ring(.10, .03, (-.01, s * .17, .155), n=14, m=6), "leather", DARK))
    def pose(self, anim, t):
        self.rest(); w = t * tau; hx = hup = 0; tilt = cp = cr = cy = hp = hr = hy = 0; big = 1; hs = 1; feet = [V3(.02, .17, 0), V3(-.02, -.17, 0)]; hands = [V3(.20, .52, .52), V3(.20, -.52, .52)]; fly = 0; sl = .05 * sin(w); toe = 0; flat = 0; yaw = 0
        if anim == "idle": big = 1 + .025 * sin(w); hr = .05 * sin(w); hup = .010 * sin(w); hy = .1 * sin(w)
        if anim == "walk":                                                    # full of liquid, and it sloshes
            hup = .030 * cos(2 * w); cr = .15 * sin(w); cy = .15 * sin(w); cp = .10 + .04 * sin(2 * w); hr = -.10 * sin(w - .6); big = 1 + .035 * sin(2 * w - .8); sl = .16 * sin(w - 1.2)
            for i, s in enumerate((1, -1)): f, u = step(t + .5 * i, .84 / .95 * .62, .12, .62); feet[i] = V3(f, s * .17, u); hands[i] = V3(.20 - .16 * sin(w + i * pi), s * (.52 + .04 * sin(2 * w)), .56 + .04 * sin(w + i * 2))
        if anim == "attack":
            a, b, c = ramp(t, 0, .36), ramp(t, .36, .52), ramp(t, .66, 1); k = 1 - c; cp = (-.30 * a + .75 * b) * k; hx = (-.06 * a + .24 * b) * k; big = 1 + (.08 * a - .04 * b) * k; sl = (-.15 * a + .3 * b) * k; hands = [h.lerp(V3(-.05, s * .46, 1.18), a * (1 - b) * k).lerp(V3(.62, s * .10, .72), b * k) for h, s in zip(hands, (1, -1))]
        if anim == "hurt": q = bump(t, 0, 1); cp = -.22 * q; big = 1 + .10 * q; hp = -.2 * q; hands = [h + V3(0, 0, .16) * q for h in hands]
        if anim == "special": big = keys(t, (0, 1), (.25, 1.10), (.40, 1.08), (.62, 1.24), (.74, 1.20), (1, 1.32)); hs = 1 + (big - 1) * .35; fly = .50 * ramp(t, .55, 1); cp = -.10 * ramp(t, .1, .5); toe = ramp(t, .6, 1); hands = [h.lerp(V3(.05, s * .66, .86), ramp(t, .1, .6)) + V3(0, 0, fly) for h, s in zip(hands, (1, -1))]
        if anim == "float":                                                   # up, up, but not away
            big = 1.32 + .03 * sin(2 * w); hs = 1.11; fly = .50 + .07 * sin(w); cr = .10 * sin(w); cp = -.10 + .06 * sin(w + 1); hy = .15 * sin(w); toe = 1; sl = .12 * sin(w - 1); hands = [V3(.05 + .10 * sin(2 * w + i * pi), s * .66, .86 + .12 * sin(2 * w + i * pi) + fly) for i, s in enumerate((1, -1))]
        if anim == "death":                                                   # somebody pulled the plug: pffffft
            u = clamp(t / .72); big = keys(t, (0, 1), (.10, 1.28), (.72, .70), (1, .62)); hs = keys(t, (0, 1), (.1, 1.1), (.72, .82), (1, .80)); fly = 1.35 * sin(pi * u ** .8) * (t < .72); a = u * tau * 1.6; hx = .42 * sin(a) * bump(t, 0, .72); yaw = 0; cr = a * .5 * (1 - ramp(t, .60, .74)) + .4 * sin(a * 2) * bump(t, 0, .7); flat = ramp(t, .62, .80); tilt = 1.45 * flat; toe = ramp(t, .05, .2) * (1 - flat); hands = [None, None]
        self.move(self.hips, (hx, .28 * sin(clamp(t / .72) * tau * 1.6 + 1.2) * bump(t, 0, .72) if anim == "death" else 0, hup + fly - .15 * flat), (cr * .5 if anim != "death" else 0, cp * .3 + tilt, cy * .3)); self.move(self.belly, r=(cr * .5 if anim != "death" else 0, cp * .7, cy * .5), s=big); self.move(self.head, r=(hr, hp - cp * .5, hy), s=hs / big)
        if anim == "death": self.hips.rotation_euler = (cr, tilt, 0)
        self.move(self.zed, (0, sl * .45, .03 * sin(w * 2) - abs(sl) * .1), (sl * 1.6, 0, 0), .98)
        for i, (b, y, r) in enumerate(self.bub): q = (t * (1 if anim in ("walk", "attack") else 2) + i * .29) % 1; e = sin(pi * q) ** .5; z = .26 * q; self.move(b, (-.05 * abs(q - .5), sl * .3 + .015 * sin(q * 12), z), s=max(.02, e))
        self.sync()
        for i, s in enumerate((1, -1)):
            sh = self.at(self.belly, (.0, s * .335, .86)); h = hands[i] or self.at(self.belly, (.05, s * .80, .95 + .2 * sin(t * 40 + i * 2) * (1 - flat)))
            self.leg(self.arms[i], sh, h, (-.6, s * .5, -.3)); hip = self.at(self.hips, (0, s * .15, .40)); f = feet[i] + V3(hx * .3, 0, 0)
            if toe: f = f.lerp(self.at(self.hips, (-.05 + .06 * sin(w + i * pi), s * .17, .03)), toe)
            if flat: f = f.lerp(self.at(self.hips, (.02, s * .24, .04)), flat)
            self.move(self.feet[i], f - V3(0, s * .17, 0), (0, .55 * toe + 1.35 * flat, 0)); self.leg(self.legs[i], hip, f + V3(-.01 - .08 * flat, 0, .13 * (1 - flat * .8)), (1, s * .1, 0))

# ---------------------------------------------------------------- the coyote
class Coyote(Rig):
    ANIMS = {"idle": (1.8, True), "walk": (.50, True), "attack": (.55, False), "hurt": (.3, False), "death": (1.0, False)}
    STRIDE, SCALE, TEXTURE = 150, 1.08, 1024
    FUR, PALE, BACK = (.40, .275, .155), (.52, .44, .31), (.23, .165, .125)
    def build(self):
        F, P, B = self.FUR, self.PALE, self.BACK; self.root = self.hub("root"); self.body = self.hub("body", (0, 0, .58), self.root); self.rump = self.hub("rump", (-.18, 0, .58), self.body)
        self.on(self.body, named(paint(tube([(-.16, 0, .60), (-.04, 0, .59), (.14, 0, .58), (.30, 0, .60), (.40, 0, .64)], [.17, .185, .225, .22, .14], 14), "fur", F, stains=.2), "ribs"), paint(blob(.17, (.24, 0, .47), (1.3, .9, .62), 2, .08), "fur", P))
        self.on(self.rump, named(paint(tube([(-.10, 0, .60), (-.22, 0, .58), (-.38, 0, .59), (-.50, 0, .60)], [.165, .175, .195, .11], 14), "fur", F, stains=.2), "hind"))
        for i in range(8): x = .34 - i * .10; self.on(self.body if x > -.12 else self.rump, paint(spike((x, .02 * (-1) ** i, .775 - .02 * abs(i - 1)), (-.55, .1 * (-1) ** i, 1), .13 + .03 * (i % 2), .045, (-.3, 0, 0), 5, 3), "hair", B))
        self.tail = self.hub("tail", (-.48, 0, .62), self.rump); self.on(self.tail, paint(tube([(-.46, 0, .62), (-.60, 0, .60), (-.76, 0, .52), (-.92, 0, .44), (-1.02, 0, .40)], [.05, .085, .11, .08, .015], 9), "fur", F), paint(blob(.075, (-.95, 0, .43), (1.4, 1, 1), 2, .1), "fur", B))
        self.heads = []
        for s, n in ((1, "left"), (-1, "right")):
            k = self.hub("neck " + n, (.34, s * .08, .66), self.body); self.on(k, paint(tube([(.30, s * .07, .62), (.42, s * .15, .74), (.50, s * .21, .84)], [.135, .115, .105], 10), "fur", F))
            h = self.hub("head " + n, (.50, s * .21, .86), k); y = s * .21; dull = s < 0
            self.on(h, named(paint(blob(.165, (.53, y, .90), (1.0, 1.05, .92), 3, .04, 3), "fur", F), "skull " + n), paint(tube([(.60, y, .87), (.72, y, .855), (.85, y, .845), (.90, y, .84)], [.105, .075, .060, .035], 9), "fur", P), soft(blob(.036, (.905, y, .868), n=1), "leather", BLACK))
            self.on(h, eyeball(.060, (.645, y + .070, .965), (1, .25, .0) if not dull else (1, .9, .4), EYE.yellow), eyeball(.060 if not dull else .076, (.645, y - .070, .965), (1, -.25, .0) if not dull else (1, -.5, -.4), EYE.yellow))
            if not dull: [self.on(h, paint(chunk((.07, .11, .03), (.665, y + q * .07, 1.02), (-q * .5, .3, 0), .4), "fur", B)) for q in (1, -1)]
            for q in (1, -1): self.on(h, paint(tube([(.48, y + q * .09, .98), (.455, y + q * .13, 1.10), (.44 if not (dull and q < 0) else .56, y + q * .145, 1.20 if not (dull and q < 0) else 1.13)], [.065, .052, .008], 7), "fur", F))
            j = self.hub("jaw " + n, (.60, y, .82), h); self.on(j, paint(tube([(.58, y, .815), (.72, y, .795), (.85, y, .79)], [.065, .050, .028], 8), "fur", P))
            for x in (.72, .78, .84):
                for q in (1, -1): self.on(j, paint(spike((x, y + q * .036, .82), (0, 0, 1), .045, .014, n=5, rings=2), "bone", STUFF.tooth)); self.on(h, paint(spike((x + .02, y + q * .048, .815), (0, 0, -1), .050, .015, n=5, rings=2), "bone", STUFF.tooth))
            if dull: self.tongue = self.hub("tongue", (.76, y, .82), j); self.on(self.tongue, soft(tube([(.74, y - .01, .83), (.83, y - .05, .82), (.86, y - .09, .74), (.86, y - .10, .66)], [.025, .036, .038, .015], 6), "skin", (.54, .17, .20)))
            self.heads.append((k, h, j))
        self.legs = []
        for x, fr in ((.27, True), (-.36, False)):
            for s in (1, -1):
                g = limb([.26, .27], [(.092 if fr else .115, .075, .056), (.056, .046, .050)], 8); nm = ("front " if fr else "back ") + ("left" if s > 0 else "right"); paint(g[0], "fur", F); paint(g[1], "fur", P); g[0].name, g[1].name = "upper " + nm, "lower " + nm; paint(blob(.062, (.285, 0, .025), (.9, .95, 1.25), 1, .05), "fur", P).parent = g[1]; self.legs.append((g, x, s, fr))
    def pose(self, anim, t):
        self.rest(); w = t * tau; x = up = 0; pitch = roll = 0; arch = 0; tl, th = 0, .1; nk = [[0, 0, 0], [0, 0, 0]]; hd = [[0, 0, 0], [0, 0, 0]]; jw = [.10, .30]; tg = 0; feet = None; flip = 0
        if anim == "idle":                                                    # they argue
            up = .008 * sin(w); a, b = bump(t, .05, .45), bump(t, .50, .95); nk = [[0, 0, -.30 * a], [0, 0, .25 * b]]; hd = [[0, .05, -.75 * a + .1 * sin(w)], [.35 * a, -.05, .85 * b]]; jw = [.08 + .5 * a * abs(sin(t * 28)), .25 + .5 * b * abs(sin(t * 26))]; tl = .35 * sin(2 * w); tg = .15 * sin(2 * w)
        if anim == "walk":                                                    # gallop
            up = .075 * sin(w + .6); pitch = .13 * sin(w - .5); arch = .22 * sin(w + 2.4); nk = [[0, -.12 * sin(w - .9), 0], [0, -.12 * sin(w - 1.4), 0]]; hd = [[0, .10 * sin(w), 0], [.12 * sin(w), .16 * sin(w - .6), .1 * sin(w)]]; jw = [.18 + .10 * sin(w), .34 + .12 * sin(w - 1)]; th = -.25 + .2 * sin(w - 1.5); tg = .5 * sin(w - 1.6)
        if anim == "attack":                                                  # one bites high, the other one low
            a, b, c = ramp(t, 0, .30), ramp(t, .30, .46), ramp(t, .62, 1); k = 1 - c; x = (-.12 * a + .42 * b) * k; up = -.07 * a * (1 - b) + .10 * bump(t, .30, .62); pitch = (.10 * a - .22 * b) * k; nk = [[0, (-.35 * a + .10 * b) * k, 0], [0, (.10 * a + .30 * b) * k, 0]]; hd = [[0, (-.1 * a + .3 * b) * k, -.12 * b * k], [0, (-.35 * a + .2 * b) * k, .12 * b * k]]; jw = [.10 + (.75 * a - .75 * b) * k, .30 + (.55 * a - .75 * b) * k]
        if anim == "hurt": q = bump(t, 0, 1); x = -.08 * q; up = -.05 * q; hd = [[.3 * q, -.3 * q, .4 * q], [-.3 * q, -.3 * q, -.4 * q]]; jw = [.10 + .4 * q, .30 + .4 * q]
        if anim == "death": flip = ramp(t, .10, .55); up = .55 * bump(t, .05, .60) - .22 * flip + .05 * bump(t, .60, .75); roll = pi * .97 * flip; hd = [[0, -.35 * flip, .3 * flip], [0, -.35 * flip, -.3 * flip]]; nk = [[0, .30 * flip, .35 * flip], [0, .30 * flip, -.35 * flip]]; jw = [.10 + .3 * flip, .30 + .2 * flip]; tg = -1.6 * flip; th = .1 + .2 * flip
        self.move(self.body, (x, 0, up), (roll, pitch, 0)); self.move(self.rump, r=(0, -arch, 0)); self.move(self.tail, r=(0, th, tl))
        for i, (k, h, j) in enumerate(self.heads): self.move(k, r=nk[i]); self.move(h, r=hd[i]); self.move(j, r=(0, jw[i], 0))
        self.move(self.tongue, r=(.4 * tg, .5 * tg, 0)); self.sync()
        for n, (g, lx, s, fr) in enumerate(self.legs):
            hip = self.at(self.body if fr else self.rump, (lx, s * .125, .54)); f = V3(lx + (.03 if fr else -.02), s * .13, .055)
            if anim == "walk": o, u = step(t + ((.0 if s > 0 else .10) if fr else (.52 if s > 0 else .60)), 1.50 / 1.08 * .36, .22, .36); f = V3(lx + o * .80, s * .115, .055 + u)
            if anim == "attack": f += V3((.38 if fr else .10) * ramp(t, .30, .46) * (1 - ramp(t, .62, 1)), 0, (.16 if fr else 0) * bump(t, .30, .62))
            if flip: f = f.lerp(self.at(self.body if fr else self.rump, (lx + .05 * sin(t * 45 + n) * bump(t, .55, .95), s * .20, .12)), clamp(flip * 1.4))
            self.leg(g, hip, f, (-1 if fr else -1, 0, 0) if not flip else (-1, 0, .2))

CREATURES = {"area52_" + k: c for k, c in (("jockey", Jockey), ("grey", Grey), ("cow", Cow), ("cactus", Cactus), ("hazmat", Hazmat), ("coyote", Coyote))}
