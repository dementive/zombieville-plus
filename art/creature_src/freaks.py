"""Pack "freaks": the suburb gone wrong. Everything a quiet street has to offer, undead.
  mower (Lawn Mauler), gnome / gnome2 (Gnome Sweet Gnome), grill (Grill Sergeant), couch (Couch Potato), baby (Baby Boomer),
  paperboy (The Daily Dead), vacuum (Dust in Peace), mailbox (Chain Letter)
  sh tools/bl.sh creaturekit art/creature_src/freaks.py [freaks_mower ...] --preview art/previews/freaks
Everything is modelled in world coordinates and hung on hubs (joints); pose() only turns and moves hubs."""
from math import sin, cos, pi, tau
from mathutils import Euler

clamp = lambda x, a=0.0, b=1.0: max(a, min(b, x))
ease = lambda t: (lambda u: u * u * (3 - 2 * u))(clamp(t))
ramp = lambda t, a, b: ease((t - a) / (b - a))                      # 0 before a, 1 after b, soft in between
bump = lambda t, a, b: sin(pi * clamp((t - a) / (b - a)))           # 0 .. 1 .. 0
def keys(t, *k):
    """A soft curve through (time, value) points."""
    if t <= k[0][0]: return k[0][1]
    for (a, u), (b, v) in zip(k, k[1:]):
        if t <= b: return u + (v - u) * ease((t - a) / max(b - a, 1e-6))
    return k[-1][1]
def step(ph, reach, lift, duty):
    """A foot: slides back at constant speed while it carries (duty), then swings forward through the air. -> forward, up"""
    ph %= 1
    if ph < duty: return reach * (.5 - ph / duty), 0
    k = (ph - duty) / (1 - duty); return reach * (-.5 + ease(k)), lift * sin(k * pi)
def rot(o, axis, a): o.data.transform(Matrix.Rotation(a, 4, axis)); return o
def put(o, at, turn=None):
    o.location = at
    if turn: o.data.transform(Euler(turn).to_matrix().to_4x4())             # into the mesh, so squashing the parent later cannot shear it
    return o
def soft(o, kind, base, **k): k.setdefault("sharp", 85); return paint(o, kind, base, **k)      # round things without painted edge lines
def joint(a, b, L1, L2, toward):
    """Where the knee or elbow goes between a and b."""
    a, b = Vector(a), Vector(b); d = b - a; D = clamp(d.length, .02, L1 + L2 - .002); d.normalize(); x = clamp((L1 * L1 - L2 * L2 + D * D) / (2 * D), -L1, L1); n = Vector(toward); n = n - d * n.dot(d)
    return a + d * x + (n.normalized() if n.length > 1e-4 else d.orthogonal().normalized()) * max(0, L1 * L1 - x * x) ** .5
def hop(t, S, c):
    """Hopping without sliding: stands still on the ground for the share c of the cycle, then flies. -> x offset, flight 0..1 (-1 = standing)"""
    t %= 1
    if t < c: return S * (c / 2 - t), -1
    u = (t - c) / (1 - c); return S * c * (u - .5), u
def bend(o, fn):
    for v in o.data.vertices: v.co = fn(v.co.copy())
    o.data.update(); return o

RUBBER, SOOT, DARK, GREY = (.150, .135, .125), (.17, .155, .16), (.09, .08, .085), (.47, .44, .36)

import numpy as np
from mathutils import Quaternion
class Rig:
    TEXTURE = 512
    def hub(self, name, at=(0, 0, 0), parent=None):
        h = pivot(name, parent); self.hubs = getattr(self, "hubs", {}); at = Vector(at)
        self.hubs[name] = (h, at - (self.hubs[parent.name][2] if parent else Vector()), at); h.location = self.hubs[name][1]; return h
    def on(self, hub, *things):
        for o in things:
            for q in (o if isinstance(o, (list, tuple)) else [o]): q.parent = hub; q.location = Vector(q.location) - self.hubs[hub.name][2]; q.name = "p_" + hub.name                      # the pack finds the parts by these names
        return things[0]
    def rest(self):
        for h, at, _ in self.hubs.values(): h.rotation_mode = "XYZ"; h.location = at; h.rotation_euler = (0, 0, 0); h.scale = (1, 1, 1)
    def move(self, hub, d=(0, 0, 0), r=None):
        hub.location = Vector(self.hubs[hub.name][1]) + Vector(d)
        if r is not None: hub.rotation_euler = r
    def show(self, **where):
        """Things that start hidden (tiny, inside something) would be painted black. So for the very first pose, which is the one that
        gets painted, they stand out in the open."""
        if getattr(self, "painted", False): return
        self.painted = True; bpy.context.view_layer.update()
        for i, (hub, up) in enumerate(where.items()):
            h = getattr(self, hub); M = Matrix.Translation((0, 0, up)) @ Matrix.Translation(self.hubs[h.name][2]); h.matrix_basis = h.parent.matrix_world.inverted() @ M if h.parent else M
    def at(self, hub, p):
        """Where a point of the resting model is right now (call after moving hubs)."""
        bpy.context.view_layer.update(); return hub.matrix_world @ (Vector(p) - self.hubs[hub.name][2])
    def free(self, hub, start, land, turn, t, height=1.0, bounce=.25, flat=False):
        """A part breaks loose: from where it was (matrix) in an arc to `land` with the final rotation `turn`, with one small bounce. flat: it ends up level, however it hung before."""
        t = clamp(t); p0, q0, _ = start.decompose(); k = min(1, t / .72); b = clamp((t - .72) / .28)
        p = p0.lerp(Vector(land), 1 - (1 - t) ** 1.6); p.z = p0.z + (land[2] - p0.z) * k + 4 * height * k * (1 - k) + bounce * 4 * b * (1 - b)
        e = Matrix.Rotation(turn[2] * ease(t * 1.05), 4, "Z") @ Matrix.Rotation(turn[1] * ease(t * 1.05), 4, "Y") @ Matrix.Rotation(turn[0] * ease(t * 1.05), 4, "X")
        if flat: up = q0 @ Vector((0, 0, 1)); q0 = Quaternion().slerp(up.rotation_difference(Vector((0, 0, 1))), ease(min(1, t / .72))) @ q0
        M = e @ q0.to_matrix().to_4x4(); M.translation = p; bpy.context.view_layer.update()
        hub.matrix_basis = hub.parent.matrix_world.inverted() @ M if hub.parent else M
    def lowest(self, hub):
        """Height of the lowest point of everything that hangs on this hub, in the pose of right now."""
        bpy.context.view_layer.update(); self.points = getattr(self, "points", {}); out = 9.0
        for o in hub.children_recursive:
            if o.type != "MESH": continue
            if o.name not in self.points: self.points[o.name] = np.array([(*v.co, 1) for v in o.data.vertices])
            row = np.array(o.matrix_world)[2]
            if abs(row[:3]).max() > .2: out = min(out, float((self.points[o.name] @ row).min()))      # (tiny = put away, does not count)
        return out
    def above(self, hub, z=.004):
        """NOTHING GOES INTO THE GROUND: lifts a hub until everything on it is above height z. Call it before arms and legs are posed."""
        lo = self.lowest(hub)
        if lo < z:
            M = hub.matrix_world.copy(); M.translation.z += z - lo; hub.matrix_basis = hub.parent.matrix_world.inverted() @ M if hub.parent else M; bpy.context.view_layer.update()

def wheel(r, w, at, cap=(.36, .34, .30), n=16):
    """A fat tyre with a painted hubcap; the bolts show that it turns."""
    out = [paint(rot(lathe([(r * .5, -w * .40), (r * .86, -w * .50), (r, -w * .28), (r, w * .28), (r * .86, w * .50), (r * .5, w * .40)], n), "X", pi / 2), "leather", RUBBER),
           paint(rot(lathe([(0, -w * .56), (r * .30, -w * .54), (r * .58, -w * .40), (r * .58, w * .40), (r * .30, w * .54), (0, w * .56)], n), "X", pi / 2), "metal", cap, stains=.5)]
    for i in range(3):
        a = i * tau / 3
        for s in (1, -1): out.append(paint(blob(r * .12, (cos(a) * r * .36, s * w * .50, sin(a) * r * .36), n=1, wonk=0), "metal", DARK))
    for o in out: o.location = Vector(o.location) + Vector(at)
    return out
def fist(at, r, skin, axis="Y"):
    """A hand closed around a bar that runs along `axis`."""
    out = [blob(r, (0, 0, 0), (.95, 1.05, .9), 2, .05)] + [blob(r * .46, (r * .72, (i - 1) * r * .62, -r * .10), (1, .95, 1.25), 1, .02) for i in range(3)] + [blob(r * .42, (r * .25, 0, -r * .85), (1.3, .9, .8), 1, .02)]
    for o in out:
        paint(o, "skin", skin)
        if axis == "X": o.data.transform(Matrix.Rotation(pi / 2, 4, "Z") @ Matrix.Translation(o.location)); o.location = (0, 0, 0)
        o.location = Vector(o.location) + Vector(at)
    return out
def teeth(points, size, base=STUFF.tooth, down=-1, seed=0):
    out = []
    for i, p in enumerate(points): k = size * (1 + .30 * sin(i * 2.7 + seed)); out.append(paint(spike(p, (.12, 0, down), k, k * .42, n=6, rings=3), "bone", base))
    return out


LIE = (-.28, .525)                                                               # how the dead mower lies: lean, height. Handle and engine both touch the ground
class Mower(Rig):
    """A possessed lawn mower. Whoever pushed it last is still holding on, or at least their arms are."""
    ANIMS = {"idle": (.5, True), "walk": (.42, True), "attack": (.60, False), "hurt": (.30, False), "rev": (.36, True), "charge": (.34, True), "stall": (1.3, False), "death": (1.5, False)}
    R = .20; STRIDE = 2 * pi * .20 * 100; TEXTURE = 1024
    def build(self):
        red, iron = (.44, .105, .075), (.20, .205, .22)
        self.all = self.hub("all", (-.34, 0, self.R)); self.body = self.hub("body", (0, 0, .28), self.all)
        self.jaw = self.hub("jaw", (.16, 0, .20), self.body); self.bar = self.hub("bar", (-.36, 0, .42), self.body); self.sack = self.hub("sack", (-.34, 0, .40), self.body)
        self.front, self.back = self.hub("front", (.33, 0, self.R), self.all), self.hub("back", (-.34, 0, self.R), self.all)
        on, B = self.on, self.body
        deck = chunk((.88, .70, .24), (.03, 0, .36), bevel=.42, wonk=.03, seed=2); on(B, paint(deck, "metal", red, stains=.45))
        on(B, paint(chunk((.52, .56, .12), (.0, 0, .50), bevel=.45, wonk=.03, seed=3), "metal", red, shift=-.15))
        on(B, put(paint(lathe([(0, .54), (.215, .54), (.225, .58), (.20, .60), (.225, .62), (.20, .645), (.225, .67), (.20, .69), (.215, .72), (.17, .77), (.10, .79), (.085, .84), (0, .85)], 16), "metal", iron, stains=.5), (-.06, 0, 0)))
        on(B, soft(tube([(-.02, .20, .60), (.0, .33, .60), (-.04, .37, .66), (-.06, .37, .80)], [.05, .05, .055, .065], 9), "metal", (.30, .27, .24), stains=.8))
        on(B, paint(chunk((.16, .60, .15), (.40, 0, .30), bevel=.3, wonk=.0), "flat", (.055, .03, .035)))                       # the dark of the mouth
        on(B, teeth([(.475, y, .285) for y in (-.27, -.17, -.06, .05, .16, .26)], .125, (.46, .49, .52)))
        for y, r, f in ((.175, .135, .12), (-.165, .115, -.10)):
            on(B, eyeball(r, (.36, y, .53), (1, f, .18)))
        for s, y in ((1, .18), (-1, -.17)):                                                                                     # angry brows, thick bent sheet metal
            on(B, put(paint(chunk((.12, .28, .060), bevel=.4, wonk=.06, seed=s + 4), "metal", (.27, .12, .10)), (.330, y * 1.05, .672), (s * .42, -.10, 0)))
        on(self.jaw, paint(chunk((.42, .58, .075), (.34, 0, .155), bevel=.4, wonk=.03), "metal", red, shift=-.25, stains=.7))
        on(self.jaw, teeth([(.515, y, .185) for y in (-.21, -.10, .01, .11, .22)], .10, (.46, .49, .52), 1, 3))
        for o in wheel(self.R, .15, (.33, .43, self.R)) + wheel(self.R, .15, (.33, -.43, self.R)): on(self.front, o)
        for o in wheel(self.R, .15, (-.34, .43, self.R)) + wheel(self.R, .15, (-.34, -.43, self.R)): on(self.back, o)
        for s in (1, -1): on(self.bar, soft(tube([(-.34, s * .29, .40), (-.50, s * .29, .60), (-.84, s * .27, .98), (-.93, s * .24, 1.04)], [.036] * 4, 8), "metal", (.34, .35, .36), stains=.5))
        on(self.bar, soft(tube([(-.93, .27, 1.04), (-.93, -.27, 1.04)], [.045, .045], 9), "leather", RUBBER))
        bag = blob(.27, (-.60, 0, .44), (1.02, 1.0, 1.0), 3, .16, 5); on(self.sack, paint(bag, "cloth", (.17, .22, .11), stains=.5))
        on(self.sack, put(soft(rot(ring(.19, .035, (0, 0, 0)), "Y", pi / 2), "metal", iron), (-.40, 0, .44)))
        for o in [soft(tube([(-.66, .06, .62), (-.69, .07, .80)], [.075, .080], 10), "leather", (.25, .15, .09)), paint(blob(.085, (-.64, .065, .83), (1.65, 1, .8), 2, .04), "leather", (.25, .15, .09)), soft(ring(.082, .018, (-.688, .07, .78)), "cloth", (.42, .38, .30))]: on(self.sack, o)
        self.arms = []
        for s in (1, -1):
            for o in fist((-.93, s * .135, 1.04), .085, SKIN.green): on(self.bar, o)
            P = limb([.25, .22], [(.058, .070, .062), (.066, .082, .088)], 9); P[0].name, P[1].name = f"forearm{s}", f"upperarm{s}"
            paint(P[0], "skin", SKIN.green, moles=2); soft(P[1], "cloth", CLOTH.brown, plaid=True, blood=.8)
            for o in (paint(blob(.082, (.215, 0, 0), (.45, 1, 1), 2, .03), "flat", STUFF.blood), soft(tube([(.20, 0, 0), (.31, 0, .005)], [.034, .030], 8), "bone", STUFF.bone), paint(blob(.042, (.315, .012, .014), n=1), "bone", STUFF.bone), paint(blob(.042, (.315, -.014, -.012), n=1), "bone", STUFF.bone)): o.parent = P[1]
            self.arms.append((P, s))
    def pose(self, anim, t):
        self.rest(); w = t * tau; M = self.move; spin = shake = up = pitch = roll = 0; mouth = .10; swing, wild, bag = 0, .10, .04 * sin(w * 2)
        if anim == "idle": shake = .008 * sin(w * 4); roll = .012 * sin(w * 3); mouth = .12 + .05 * sin(w); swing = .10 * sin(w)
        if anim == "walk": spin = w; shake = .012 * sin(w * 2); pitch = .03 * sin(w); roll = .035 * sin(w + 1); mouth = .14 + .12 * sin(w * 2); swing = .30 * sin(w); wild = .25
        if anim == "charge": spin = w * 2; shake = .02 * sin(w * 3); pitch = .09 + .03 * sin(w * 2); roll = .05 * sin(w * 2 + 1); mouth = .55 + .10 * sin(w * 2); swing = 1.25 + .18 * sin(w * 2); wild = .35; bag = .10 * sin(w * 2)
        if anim == "rev": shake = .022 * sin(w * 4); pitch = -.10 + .025 * sin(w * 3); roll = .06 * sin(w * 2); mouth = .34 + .16 * sin(w * 2); swing = -.25 + .25 * sin(w); wild = .5; bag = .12 * sin(w * 2)
        tilt = 0
        if anim == "attack": tilt = keys(t, (0, 0), (.36, -.55), (.56, 0), (.68, -.06), (1, 0)); mouth = keys(t, (0, .1), (.34, .80), (.46, .85), (.57, 0), (.66, 0), (1, .1)); pitch = .05 * bump(t, .50, .66); swing = keys(t, (0, 0), (.36, -.5), (.6, .6), (1, 0)); up = .05 * bump(t, .54, .72)
        if anim == "hurt": tilt = -.16 * bump(t, 0, .7); roll = .12 * sin(t * 14) * (1 - t); mouth = .1 + .4 * bump(t, 0, 1); swing = .5 * bump(t, 0, 1)
        if anim == "stall":                                                     # cough, hop, cough, start again
            for a in (.05, .32, .56): up += .10 * bump(t, a, a + .16); tilt += -.12 * bump(t, a, a + .20); mouth += .5 * bump(t, a, a + .2); swing += .7 * bump(t, a, a + .24)
            shake = .02 * sin(t * 90) * ramp(t, .74, .86) * (1 - ramp(t, .92, 1)); pitch = .06 * ramp(t, 0, .1) * (1 - ramp(t, .74, .84))
        T = self.all
        if anim == "death":                                                     # a somersault, and it lands on its back with the wheels still turning
            k = ramp(t, .04, .40); tilt = 0; M(T, (-.10 * k - .22 * ramp(t, .1, .5), 0, LIE[1] * k + .62 * bump(t, .02, .42) + .09 * bump(t, .42, .56)), (0, (pi + LIE[0]) * k + .06 * sin(t * 40) * bump(t, .40, .75), .5 * k)); spin = 9 * (1 - (1 - t) ** 2.5); mouth = .1 + .55 * ramp(t, .4, .6); swing = 2.2 * k; bag = .2 * bump(t, .3, .6)
        else: M(T, (0, 0, up), (0, tilt, 0))
        M(self.body, (0, 0, shake), (roll, pitch, 0)); M(self.jaw, (0, 0, 0), (0, mouth * .62, 0))
        for _ in range(6 if anim != "death" else 0):                            # the mouth opens upwards: the chin stays clear of the lawn, the nose goes up instead
            lo = self.lowest(self.jaw)
            if lo > .014: break
            pitch -= (.018 - lo) / .50; M(self.body, (0, 0, shake), (roll, pitch, 0))
        self.front.rotation_euler = self.back.rotation_euler = (0, spin, 0)
        M(self.bar, (0, 0, 0), (0, -.35 * shake * 6 + (.10 * sin(w) if anim in ("walk", "charge", "rev") else 0) * .5, 0)); M(self.sack, (0, 0, 0), (0, bag, bag * .5))
        if anim == "death": self.above(self.all)
        for P, s in self.arms:                                                  # the arms flap behind the handle like streamers
            h = self.at(self.bar, (-.96, s * .15, 1.02)); a = swing + wild * sin(w + s * .8) * .6; b = a + .35 + wild * sin(w - .9 + s) * .7
            if anim == "death": a, b = 1.3 + .2 * s, 1.5
            up_ = 1 if anim != "death" else 0
            d = lambda q, L: Vector((-sin(clamp(q, -.4, 1.5)) * L - .04 * up_, s * .10 * L * 2, -cos(clamp(q, -.4, 1.5)) * L))
            e = h + d(a, .25); f = e + d(b, .22)
            if anim == "death":                                                 # they let go and drop to the lawn
                k = ramp(t, .30, .62); g = Vector((-.55, s * .72, .08)); fall = Vector((0, 0, .35 * bump(t, .3, .6)))
                h, e, f = h.lerp(g, k) + fall, e.lerp(g + Vector((.20, s * .14, .0)), k) + fall, f.lerp(g + Vector((.40, s * .04, .02)), k) + fall
                for q in (h, e, f): q.z = max(q.z, .08)
            if anim != "death": e.z, f.z = max(e.z, .10), max(f.z, .12)
            pose_limb(P, [h, e, f])


class Gnome(Rig):
    """A garden gnome that is perfectly innocent for as long as you are looking."""
    ANIMS = {"idle": (.4, True), "walk": (.36, True), "attack": (.5, False), "hurt": (.25, False), "death": (1.3, False)}
    STRIDE = 92; COAT, HAT, TOOL = CLOTH.navy, (.46, .10, .08), "lantern"
    def build(self):
        on = self.on; self.all = self.hub("all", (-.10, 0, 0)); self.body = self.hub("body", (0, 0, .20), self.all); self.head = self.hub("head", (0, 0, .47), self.body)
        self.jaw = self.hub("jaw", (.06, 0, .50), self.head); self.lids = self.hub("lids", (.142, 0, .610), self.head)
        trunk = blob(.215, (0, 0, .33), (1.0, 1.08, 1.0), 3, .04, 2); on(self.body, paint(trunk, "cloth", self.COAT, stains=.5))
        on(self.body, paint(cloth_ring([(cos(a) * .185, sin(a) * .20, .27) for a in (i * tau / 14 for i in range(14))], .13, 1.22, .03, .25, 4), "cloth", self.COAT, stains=.6, shift=-.1))
        belt = soft(ring(.205, .030, (0, 0, .285), (0, 0, 0), 20, 6), "leather", STUFF.leather); belt.scale = (1.03, 1.10, 1.1); on(self.body, belt)
        on(self.body, paint(chunk((.05, .10, .085), (.222, 0, .285), bevel=.3), "gold", STUFF.gold))
        skull = blob(.185, (0, 0, .585), (1, 1.05, 1.0), 3, .03, 1); on(self.head, paint(skull, "skin", SKIN.pale, moles=3))
        on(self.head, paint(blob(.066, (.205, .004, .545), (1.05, 1.1, .95), 2, .03), "skin", (.50, .27, .21)))
        for s in (1, -1):
            on(self.head, paint(blob(.062, (-.01, s * .190, .575), (.55, .6, 1.15), 2, .03), "skin", SKIN.pale))
            on(self.head, eyeball(.074, (.142, s * .084, .610), (1, s * .15, .05)))
            on(self.lids, paint(self.lid(.0830, (.142, s * .084, .610)), "skin", SKIN.pale, shift=.10))
            on(self.lids, soft(tube([(.142 + .082 * cos(a), s * .084 + .082 * sin(a), .610 - .014) for a in (-1.0, -.5, 0, .5, 1.0)], [.006, .011, .012, .011, .006], 6), "flat", (.14, .09, .07)))
            on(self.head, put(paint(bend(blob(.060, (0, 0, 0), (.75, 1.55, .62), 2, .06, s + 2), lambda v, s=s: v + Vector((0, 0, -.5 * abs(v.y * s + .06) ** 1.6))), "hair", GREY), (.195, s * .075, .497)))
        on(self.head, paint(blob(.10, (.095, 0, .475), (.9, 1.05, .8), 2, 0), "flat", (.10, .025, .03)))
        on(self.head, teeth([(.178, y, .485) for y in (-.066, -.022, .022, .066)], .072))
        beard = blob(.19, (0, 0, 0), (.60, 1.10, 1.0), 3, .07, 6)
        bend(beard, lambda v: Vector((v.x + .02 + (.10 if v.z < 0 else 0) * v.z, v.y * (1 - .75 * clamp(-v.z / .20) ** 1.3), v.z * (1.35 if v.z < 0 else .45)))); beard.location = (.125, 0, .425); on(self.jaw, paint(beard, "hair", GREY))
        on(self.jaw, teeth([(.190, y, .470) for y in (-.045, .0, .045)], .070, down=1, seed=2))
        self.hat = self.hub("hat", (0, 0, .70), self.head)
        cone = lathe([(0, .13), (.12, .105), (.168, .0), (.196, -.012), (.205, .02), (.180, .07), (.135, .18), (.085, .29), (.035, .375), (0, .39)], 18)
        bend(cone, lambda v: v + Vector((-.55 * max(0, v.z - .10) ** 2, .30 * max(0, v.z - .10) ** 2, 0)))
        self.cone = wear("hat", paint(cone, "cloth", self.HAT, stains=.3)); self.hats = []
        bpy.context.view_layer.update(); settle(self.cone, skull, (-.015, 0, .7), (0, -.16), up=(0, 0, 1)); M = self.cone[0].matrix_world.copy(); self.cone[0].rotation_mode = "XYZ"
        self.cone[0].parent = self.hat; self.cone[0].matrix_basis = Matrix.Translation(-self.hubs["hat"][2]) @ M
        self.arms = []
        for s in (1, -1):
            h = self.hub(f"arm{s}", (.0, s * .195, .41), self.body); self.arms.append((h, s))
            on(h, soft(tube([(-.0, s * .185, .41), (.02, s * .255, .36), (.10, s * .265, .30), (.13, s * .255, .285)], [.062, .066, .066, .072], 9), "cloth", self.COAT, shift=.1))
            on(h, paint(blob(.062, (.180, s * .240, .275), (1.1, .95, .9), 2, .04), "skin", SKIN.pale))
            for i in range(3): on(h, paint(blob(.026, (.232, s * (.205 + .035 * i), .278), (1.5, .9, .9), 1, 0), "skin", SKIN.pale))
        h = self.arms[1][0]
        if self.TOOL == "lantern":
            on(h, soft(ring(.040, .012, (.195, -.240, .215), (pi / 2, 0, pi / 2), 14, 5), "metal", SOOT), put(paint(lathe([(0, .035), (.066, .030), (.066, .055), (0, .06)], 10), "metal", SOOT), (.195, -.240, 0)), put(paint(lathe([(0, .165), (.03, .16), (.070, .150), (.070, .165), (.035, .195), (0, .20)], 10), "metal", SOOT), (.195, -.240, 0)), paint(blob(.056, (.195, -.240, .105), (1, 1, 1.0), 2, 0), "eye", (.70, .42, .08), glow=(1, .84, .35)))
        else:
            on(h, soft(tube([(.195, -.240, .06), (.195, -.240, .60)], [.022, .022], 8), "wood", STUFF.wood), put(paint(bend(blob(.085, (0, 0, 0), (.35, 1, 1.15), 2, .02), lambda v: Vector((v.x + v.y * v.y * 2.0, v.y, v.z))), "metal", STUFF.steel, stains=.5), (.195, -.240, .66)))
        self.boots = []
        for s in (1, -1):
            h = self.hub(f"boot{s}", (0, s * .095, .19), self.all); self.boots.append((h, s))
            on(h, soft(tube([(0, s * .095, .22), (0, s * .10, .08)], [.070, .062], 9), "cloth", (.20, .16, .10)), paint(blob(.082, (.035, s * .10, .050), (1.40, .95, .70), 2, .04), "leather", (.17, .11, .07)))
    def lid(self, r, at):
        """An eyelid: half a ball that covers the eye when its hub is not turned."""
        o = mesh(*self.dome(r)); o.location = at; return o
    @staticmethod
    def dome(r, n=12, m=6):
        """The front half of a ball, closed at the back."""
        V = [(r, 0, 0)] + [(r * cos(j / m * pi / 2 * 1.02), r * sin(j / m * pi / 2 * 1.02) * cos(i * tau / n), r * sin(j / m * pi / 2 * 1.02) * sin(i * tau / n)) for j in range(1, m + 1) for i in range(n)]
        F = [(0, 1 + i, 1 + (i + 1) % n) for i in range(n)] + [(1 + (j - 1) * n + i, 1 + j * n + i, 1 + j * n + (i + 1) % n, 1 + (j - 1) * n + (i + 1) % n) for j in range(1, m) for i in range(n)] + [tuple(1 + (m - 1) * n + i for i in range(n))]
        return V, F
    def pose(self, anim, t):
        self.rest(); w = t * tau; M = self.move; up = lean = bow = nod = 0; wake = 0; gape = 0; arms = [0, 0]; feet = [(0, 0), (0, 0)]; sway = 0
        if anim == "walk":                                                      # a mad scuttle, arms in the air
            wake = gape = 1; R = self.STRIDE / 100 * .36
            feet = [step(t, R, .13, .36), step(t + .5, R, .13, .36)]; up = .035 + .05 * sin(2 * w - .4); lean = .24; bow = -.20 + .06 * sin(2 * w); sway = .10 * sin(w); arms = [1.45 + .30 * sin(2 * w), 1.45 + .30 * sin(2 * w + 1.3)]; gape = .8 + .3 * sin(2 * w + 1)
        x = 0
        if anim == "attack":
            wake = ramp(t, 0, .1); gape = keys(t, (0, 0), (.3, 1.3), (.55, 1.5), (.66, 0), (1, .4)); lean = keys(t, (0, 0), (.32, -.35), (.56, .75), (.75, .3), (1, .1)); up = .30 * bump(t, .28, .66); x = keys(t, (0, 0), (.32, -.08), (.58, .20), (1, 0)); a = keys(t, (0, 1.0), (.32, 1.75), (.56, .7), (1, 1.2)); arms = [a, a * .95]; bow = keys(t, (0, 0), (.32, -.3), (.56, .1), (1, 0)); feet = [(-.05 * bump(t, .28, .66), 0), (-.09 * bump(t, .28, .66), 0)]
        if anim == "hurt": lean = -.22 * bump(t, 0, 1); wake = 1 - ramp(t, .7, 1); gape = .7 * bump(t, 0, 1)
        A = self.all; fall = 0
        if anim == "death":                                                     # it tips over like the statue it is, and the head comes off
            fall = keys(t, (0, 0), (.10, .05), (.40, -pi / 2), (.50, -pi / 2 + .16), (.60, -pi / 2), (.66, -pi / 2 + .05), (.72, -pi / 2)); wake = 1 - ramp(t, 0, .12); fall = -abs(fall) if t > .1 else fall
        M(A, (x, 0, up + (.12 * ramp(t, .1, .4) if anim == "death" else 0)), (0, fall, 0))
        if anim not in ("death",): self.body.rotation_euler = (sway, lean, 0)
        M(self.head, (0, 0, 0), (-sway * 1.4, bow, 0)); M(self.jaw, (.015 * gape, 0, -.062 * gape), (0, .30 * gape, 0)); self.lids.scale = [1 - .94 * wake] * 3; self.lids.location.x -= .07 * wake
        if self.TOOL == "shovel": arms[1] *= .45                                # keeps the blade away from the hat
        for (h, s), a, (fx, fz) in zip(self.arms, arms, feet): M(h, (0, s * .03 * min(a, 1), 0), (s * -.10 * min(a, 1), -a, s * .55 * min(1, a)))
        for (h, s), (fx, fz) in zip(self.boots, feet): M(h, (fx, 0, fz), (0, clamp(fz * 3.2, 0, .6), 0))
        self.cone[0]["loose"] = 0.0
        if anim == "death" and t > .40:
            S = self.start; k = (t - .40) / .60
            self.free(self.head, S[0], (-.92, .45, .185), (2.6, .3, 1.2), clamp((k - .22) / .78), .16, .06); self.above(self.head)
            self.cone[0]["loose"] = 9.0; self.free(self.hat, S[1], (-1.95, -.40, .02), (-pi * 2, pi / 2, .4), k, .40, .08); self.above(self.hat)
        elif anim == "death": bpy.context.view_layer.update(); self.start = (self.head.matrix_world.copy(), self.hat.matrix_world.copy())

class Gnome2(Gnome):
    COAT, HAT, TOOL = (.20, .24, .10), (.12, .22, .30), "shovel"

ENAMEL, COALS, WURST = (.13, .25, .27), (1, .50, .10), (.44, .19, .09)
def sausage(a, b, r=.045, sag=.05, burnt=.0):
    a, b = Vector(a), Vector(b); L = (b - a).length; p = [a.lerp(b, i / 6) + Vector((0, 0, sag * 4 * (i / 6) * (1 - i / 6))) for i in range(7)]
    return soft(tube(p, [r * .45, r * .92, r, r, r, r * .92, r * .45], 9), "skin", WURST, stripes=((.17, .08, .05), 2.2), shift=-burnt)
def boot(at, r=.085, color=(.20, .13, .08)):
    x, y, z = at
    return [paint(blob(r, (x + r * .45, y, z + r * .62), (1.45, .98, .72), 2, .04), "leather", color), soft(tube([(x, y, z + r * .7), (x, y, z + r * 2.1)], [r * .80, r * .86], 10), "leather", color), soft(ring(r * .84, r * .20, (x, y, z + r * 2.05), n=14, m=6), "cloth", GREY)]

class Grill(Rig):
    """A kettle barbecue on army boots. It is always open for business."""
    ANIMS = {"idle": (1.2, True), "walk": (.44, True), "attack": (.60, False), "hurt": (.30, False), "spit": (1.9, False), "death": (1.5, False)}
    STRIDE = 60; TEXTURE = 1024
    def build(self):
        on = self.on; self.all = self.hub("all"); self.pot = self.hub("pot", (0, 0, .62), self.all); self.lid = self.hub("lid", (-.37, 0, .80), self.pot)
        P, L = self.pot, self.lid; steel = (.33, .335, .33)
        bowl = lathe([(0, .38), (.17, .40), (.31, .50), (.395, .66), (.415, .76), (.43, .775), (.425, .80), (.385, .80), (.365, .76), (.355, .70), (0, .69)], 22); on(P, paint(bowl, "metal", ENAMEL, stains=.6, sharp=50))
        on(P, soft(lathe([(.075, .33), (.075, .40), (.0, .40)][:3] + [(0, .33), (.075, .33)], 10), "metal", steel, stains=.6))
        r = random.Random(3)
        for i in range(9):
            a = i * 2.4; q = .27 * (i / 8) ** .5; on(P, paint(blob(.092, (cos(a) * q, sin(a) * q, .725), (1, 1, .75), 2, .25, i), "stone", (.15, .115, .10), cracks=COALS, cells=9))
        on(P, soft(ring(.418, .024, (0, 0, .795), n=26, m=8), "metal", steel, stains=.4))
        on(P, sausage((.28, -.20, .80), (.47, -.05, .80), .044, .025), sausage((.22, .20, .80), (.46, .13, .805), .046, .03))
        front = [.60, .30, .02, -.27, -.55]
        on(P, teeth([(cos(a) * .405, sin(a) * .405, .80) for a in (front[0], front[2] + .03, front[3], front[4])], .085, down=1))
        dome = lathe([(.395, .805), (.425, .815), (.43, .84), (.405, .92), (.33, 1.03), (.20, 1.105), (0, 1.135)][:7] + [(0, 1.10), (.19, 1.07), (.31, 1.0), (.385, .90), (.395, .805)], 22); on(L, paint(dome, "metal", ENAMEL, stains=.35, sharp=50))
        on(L, teeth([(cos(a) * .400, sin(a) * .400, .825) for a in (.46, .17, -.12, -.41, .74, -.70)], .095, seed=1))
        on(L, soft(tube([(0, -.14, 1.10), (0, -.13, 1.19), (0, .13, 1.19), (0, .14, 1.10)], [.026, .034, .034, .026], 9), "wood", STUFF.wood), paint(chunk((.10, .10, .03), (-.17, .0, 1.105), (0, -.35, 0), bevel=.3), "metal", steel))
        for s, q in ((1, .115), (-1, .100)): on(L, eyeball(q, (.325, s * .155, .955 + (.012 if s < 0 else 0)), (1, s * .2, .25)), put(paint(chunk((.13, .25, .050), bevel=.4, wonk=.06, seed=s + 3), "metal", (.17, .17, .16)), (.335, s * .165, 1.060), (s * .38, .30, s * .1)))
        for s in (1, -1): on(P, soft(tube([(-.36, s * .10, .78), (-.43, s * .10, .82)], [.04, .04], 8), "metal", steel))
        self.legs = []
        for i, a in enumerate((.62, -.62, pi)):
            leg = limb([.34], [(.052, .058, .048)], 10); leg[0].name = f"leg{i}"; soft(leg[0], "metal", steel, stains=.7)
            h = self.hub(f"boot{i}", (cos(a) * .30, sin(a) * .34, 0), self.all); on(h, boot((cos(a) * .30, sin(a) * .34, 0), .088)); self.legs.append((leg, h, a, i))
        self.arms = []
        for s in (1, -1):
            h = self.hub(f"arm{s}", (.05, s * .40, .66), P); self.arms.append((h, s)); A = Vector((.05, s * .40, .66)); on(h, soft(tube([A, A + Vector((.06, s * .15, -.02)), A + Vector((.17, s * .21, .05))], [.050, .046, .044], 9), "metal", steel, stains=.5))
            on(h, paint(blob(.066, A + Vector((.19, s * .215, .065)), n=2, wonk=.04), "leather", (.30, .12, .08)))
            d = Vector((.42, s * .10, .90)).normalized(); b = A + Vector((.17, s * .21, .02)); on(h, soft(tube([b - d * .03, b + d * .26], [.022, .020], 8), "metal", (.36, .355, .34)))
            if s > 0:
                for k in (-.045, .045): on(h, soft(tube([b + d * .25, b + d * .30 + Vector((0, k, 0)), b + d * .44 + Vector((0, k, 0))], [.018, .018, .010], 7), "metal", (.36, .355, .34)))
                on(h, sausage(b + d * .36 + Vector((-.02, -.13, 0)), b + d * .36 + Vector((.02, .13, .02)), .046, .02))
            else: on(h, put(paint(chunk((.035, .19, .20), bevel=.25, wonk=.03), "metal", (.36, .355, .34)), b + d * .34, (0, .42, 0)))
    def pose(self, anim, t):
        self.rest(); w = t * tau; M = self.move; up = pitch = roll = x = 0; gape = .06; arms = [.10 * sin(w), .10 * sin(w + 2)]; feet = [(0, 0)] * 3; squat = 0
        if anim == "idle": up = .012 * sin(w); gape = .07 + .05 * sin(w * 2); roll = .02 * sin(w)
        if anim == "walk":
            R = self.STRIDE / 100 * .58; feet = [step(t + q, R, .13, .58) for q in (0, .5, .25)]; up = .02 + .025 * sin(2 * w + .8); roll = .085 * sin(w); pitch = .05 * sin(2 * w); gape = .12 + .11 * sin(2 * w); arms = [.45 * sin(w), -.45 * sin(w)]
        if anim == "attack": x = keys(t, (0, 0), (.36, -.12), (.56, .20), (1, 0)); pitch = keys(t, (0, 0), (.36, -.22), (.56, .34), (1, 0)); gape = keys(t, (0, .06), (.36, 1.25), (.54, 1.15), (.60, 0), (.68, .15), (1, .06)); up = keys(t, (0, 0), (.36, -.05), (.52, .08), (1, 0)); arms = [keys(t, (0, 0), (.36, 1.0), (.58, -.8), (1, 0))] * 2
        if anim == "hurt": pitch = -.20 * bump(t, 0, 1); gape = .06 + .55 * bump(t, 0, 1); arms = [.9 * bump(t, 0, 1)] * 2
        if anim == "spit":                                                      # squat and simmer, then three coughs
            sim = ramp(t, 0, .12) * (1 - ramp(t, .40, .46)); gape = keys(t, (0, .06), (.10, 0), (.30, .10), (.42, 1.25), (.78, 1.25), (.92, .02), (1, .06)); up = -.10 * sim; roll = .05 * sin(t * 120) * sim * ramp(t, .1, .38); pitch = -.10 * sim
            for a in (.44, .55, .66): k = bump(t, a - .03, a + .09); pitch += -.26 * k; up += .10 * k; gape += .15 * k
            arms = [1.1 * ramp(t, .34, .44) * (1 - ramp(t, .82, 1)) + .2 * sin(t * 60) * bump(t, .4, .8)] * 2
        spread = 0
        if anim == "death":                                                     # the lid takes off like a flying saucer and the legs give way
            up = keys(t, (0, 0), (.10, -.06), (.20, .10), (.42, -.36), (.52, -.32), (.60, -.36)); spread = ramp(t, .16, .42); roll = .22 * ramp(t, .25, .55); pitch = .10 * ramp(t, .3, .5); arms = [keys(t, (0, 0), (.18, 1.4), (.45, -.9)), keys(t, (0, 0), (.18, 1.4), (.5, -1.1))]
        M(self.pot, (x, 0, up), (roll, pitch, 0)); self.above(self.pot) if anim == "death" else None; M(self.lid, (0, 0, 0), (0, -gape, 0))
        for (h, s), a in zip(self.arms, arms):
            M(h, (0, 0, 0), (0, -a, 0))
            for _ in range(24 if anim == "death" else 0):                       # the ground stops the arm
                if self.lowest(h) > .002: break
                a += .05; M(h, (0, 0, 0), (0, -a, 0))
        for (leg, h, a, i), (fx, fz) in zip(self.legs, feet):
            out = Vector((cos(a), sin(a), 0)); M(h, Vector((fx, 0, fz)) + out * .26 * spread, (0, 0, a * .0) if not spread else (sin(a) * -1.1 * spread, (-1 if i == 2 else 1) * .5 * spread, 0)); h.location.z += .03 * spread; self.above(h)
            hip = self.at(self.pot, (cos(a) * .20, sin(a) * .22, .50)); foot = h.location + Vector((0, 0, .14)); pose_limb(leg, [hip, foot])
        if anim == "death" and t > .12:
            k = (t - .12) / .60; a = tau * 3 * (1 - (1 - clamp(k)) ** 1.5); z = 1.15 * 4 * clamp(k) * (1 - clamp(k)) + .10 * bump(t, .72, .84) + .03 * bump(t, .84, .92)      # ... and comes back down on the pot: clang
            tip = .16 * ramp(t, .72, .84); self.move(self.lid, Vector((.37 - .37 * cos(a), -.37 * sin(a), z + .02)), (0, -.10 * bump(t, .7, .86) - tip, a))


SPUD, PLAID, CUSHION = (.52, .40, .22), (.15, .22, .30), (.21, .29, .36)
class Couch(Rig):
    """A couch potato that has grown together with its recliner. Beer helmet, chips, remote control. The remote works."""
    ANIMS = {"idle": (1.8, True), "walk": (.52, True), "attack": (.62, False), "hurt": (.32, False), "zap": (1.7, False), "death": (1.5, False)}
    STRIDE, SCALE, TEXTURE = 80, .95, 1024
    def build(self):
        on = self.on; self.all = self.hub("all"); C = self.chair = self.hub("chair", (0, 0, .05), self.all); self.back = self.hub("back", (-.34, 0, .44), C); self.rest_ = self.hub("footrest", (.44, 0, .46), C)
        self.seat = self.hub("seat", (-.02, 0, .50), C); self.spud = self.hub("spud", (-.02, 0, .50), self.seat); self.lids = self.hub("lids", (.29, 0, 1.03), self.spud); self.jaw = self.hub("jaw", (.10, 0, .84), self.spud)
        for x in (.32, -.36):
            for s in (1, -1): on(C, soft(lathe([(0, .0), (.060, .0), (.075, .05), (.085, .13), (0, .14)], 10), "wood", STUFF.wood)); 
        for o, (x, s) in zip([o for o in bpy.context.scene.objects if o.type == "MESH"], ((.32, 1), (.32, -1), (-.36, 1), (-.36, -1))): o.location = Vector(o.location) + Vector((x, s * .42, 0))
        up = dict(plaid=True, stains=.55); on(C, paint(chunk((.92, .92, .30), (.0, 0, .27), bevel=.3, wonk=.03, seed=1), "cloth", PLAID, **up)); on(C, paint(chunk((.80, .70, .16), (.06, 0, .46), bevel=.48, wonk=.04, seed=2), "cloth", CUSHION, stains=.6))
        for s in (1, -1):
            on(C, paint(chunk((.88, .20, .36), (.02, s * .47, .46), bevel=.35, wonk=.03, seed=3 + s), "cloth", PLAID, **up)); on(C, soft(tube([(-.42, s * .48, .66), (.40, s * .48, .66), (.47, s * .48, .64)], [.125, .130, .105], 12), "cloth", PLAID, **up))
        on(self.back, put(paint(chunk((.24, .98, .98), bevel=.42, wonk=.035, seed=6), "cloth", PLAID, **up), (-.46, 0, .92), (0, -.20, 0)))
        on(self.back, put(paint(chunk((.18, .74, .34), bevel=.48, wonk=.05, seed=7), "cloth", CUSHION, stains=.6), (-.44, 0, 1.22), (0, -.20, 0)))
        spring = [(-.55 + .055 * cos(i * .9), .30 + .055 * sin(i * .9), 1.36 + i * .0105) for i in range(22)]; on(self.back, soft(tube(spring, [.014] * 22, 6), "metal", (.36, .35, .33)))
        for i, (x, y, z, q) in enumerate(((-.52, .30, 1.39, .085), (-.47, .23, 1.40, .06), (-.58, .36, 1.37, .06))): on(self.back, paint(blob(q, (x, y, z), (1, 1, .8), 2, .3, i), "cloth", GREY))
        on(C, paint(blob(.075, (.33, -.575, .42), (1, .6, 1), 2, .3, 5), "cloth", GREY), paint(blob(.05, (.27, -.575, .36), (1, .6, 1), 2, .3, 6), "cloth", GREY))
        F = self.rest_; on(F, paint(chunk((.13, .66, .32), (.50, 0, .29), bevel=.42, wonk=.03, seed=8), "cloth", PLAID, **up))
        for s in (1, -1):                                                       # legs on the footrest, in slippers
            on(F, soft(tube([(.36, s * .15, .56), (.52, s * .155, .555), (.605, s * .16, .47), (.615, s * .16, .20)], [.095, .100, .090, .075], 11), "skin", SPUD, moles=2))
            on(F, paint(blob(.105, (.66, s * .165, .125), (1.45, .98, .80), 3, .05, s + 2), "fur", (.36, .19, .21)))
            for k in (1, -1): on(F, paint(blob(.045, (.635, s * .165 + k * .045, .235), (.6, .75, 1.75), 2, .02), "fur", (.36, .19, .21)))
            for k in (1, -1): on(F, paint(blob(.019, (.795, s * .165 + k * .040, .155), n=1, wonk=0), "flat", (.05, .04, .04)))
        B = self.spud; body = blob(.42, (0, 0, .86), (.86, .98, 1.12), 4, .16, 9); on(B, paint(body, "skin", SPUD, moles=16, stains=.35)); self.body = body
        for i, (a, z, q) in enumerate(((.9, 1.12, .05), (2.4, 1.05, .06), (-1.2, .98, .05), (-2.2, 1.18, .055))):                     # sprouts, as on every forgotten potato
            c = Vector((cos(a) * .36, sin(a) * .40, z)); on(B, soft(tube([c, c + Vector((cos(a) * .05, sin(a) * .06, .04)), c + Vector((cos(a) * .06, sin(a) * .07, .11))], [.022, .020, .010], 7), "skin", (.36, .40, .17)))
        for s, q in ((1, .112), (-1, .100)): on(B, eyeball(q, (.290, s * .135, 1.03), (1, s * .12, -.05)))
        for s, q in ((1, .124), (-1, .112)): on(self.lids, put(paint(mesh(*Gnome.dome(q)), "skin", SPUD, shift=-.18), (.290, s * .135, 1.03)))
        on(B, paint(blob(.13, (.265, 0, .80), (.62, 1.45, .62), 3, .02), "flat", (.13, .035, .04))); on(B, teeth([(.342, y, .845) for y in (-.09, .10)], .070, seed=2))
        on(self.jaw, put(paint(bend(blob(.165, (0, 0, 0), (.72, 1.30, .52), 3, .05, 4), lambda v: Vector((v.x, v.y, min(v.z, .035)))), "skin", SPUD, moles=2), (.255, 0, .755))); on(self.jaw, teeth([(.355, y, .785) for y in (-.045, .055)], .060, down=1, seed=1))
        self.cap = self.hub("cap", (0, 0, 1.25), self.seat)                             # the beer helmet: one can for each side
        shell = lathe([(0, .16), (.15, .13), (.235, .02), (.245, -.02), (.285, -.025), (.290, .01), (.255, .11), (.17, .20), (0, .235)], 20); parts = [paint(shell, "metal", (.44, .13, .10), stains=.3, sharp=60)]
        for s in (1, -1):
            parts += [put(soft(lathe([(0, -.09), (.055, -.09), (.066, -.075), (.066, .075), (.052, .095), (0, .092)], 12), "metal", (.17, .26, .33)), (.02, s * .335, .06)), put(soft(lathe([(.0685, -.035), (.0685, .035), (.064, .035), (.064, -.035), (.0685, -.035)], 12), "metal", (.43, .40, .34)), (.02, s * .335, .06))]
            parts.append(soft(tube([(.02, s * .335, .15), (.03, s * .325, .21), (.12, s * .30, .20), (.25, s * .27, .06)], [.013] * 4, 7), "flat", (.40, .13, .10)))
        self.hat = wear("beer helmet", parts); offs = [Vector(o.location) for o in parts]; bpy.context.view_layer.update()
        for o, d in zip(parts, offs): o.data.transform(Matrix.Translation(d)); o.location = (0, 0, 0)
        settle(parts, body, (-.03, 0, 1.3), (0, -.08), up=(.04, 0, 1))
        for o in parts: W = o.matrix_world.copy(); o.rotation_mode = "XYZ"; o.parent = self.cap; o.matrix_basis = Matrix.Translation(-self.hubs["cap"][2]) @ W
        self.arm = limb([.26, .25], [(.080, .082, .070), (.072, .074, .060)], 10); self.arm[0].name, self.arm[1].name = "upperarm", "forearm"
        for o in self.arm: paint(o, "skin", SPUD, moles=2)
        for o in [paint(blob(.075, (.27, 0, 0), (1.05, .9, 1), 2, .04), "skin", SPUD), paint(chunk((.22, .085, .055), (.36, 0, .055), bevel=.25), "metal", (.13, .125, .13)), paint(blob(.024, (.40, 0, .086), (1, 1, .6), 1, 0), "flat", (.62, .10, .07)), paint(blob(.030, (.475, 0, .055), n=2, wonk=0), "eye", (.55, .05, .03), glow=(1, .30, .16)), paint(chunk((.05, .05, .02), (.33, 0, .086), bevel=.3), "flat", (.30, .29, .27))]: o.parent = self.arm[1]
        L = self.left = self.hub("left", (-.02, .36, .92), B); on(L, soft(tube([(-.02, .36, .92), (.10, .50, .80), (.25, .44, .80), (.30, .40, .81)], [.080, .082, .070, .066], 10), "skin", SPUD, moles=2))
        on(L, put(paint(chunk((.13, .27, .30), bevel=.46, wonk=.06, seed=3), "silk", (.30, .15, .33)), (.335, .315, .88), (0, .12, -.12)), put(paint(chunk((.03, .29, .05), bevel=.3, wonk=.05, seed=4), "silk", (.36, .20, .38)), (.350, .315, 1.045), (0, .12, -.12)), put(paint(blob(.075, (0, 0, 0), (.25, 1, .85), 2, .04), "bone", (.50, .42, .20)), (.405, .310, .87), (0, .12, -.12)))
        for i in range(5): on(L, paint(blob(.050, (.31 + .035 * (i % 2), .23 + .045 * i, 1.065 + .02 * sin(i * 2)), (1, 1, .32), 2, .2, i), "bone", (.50, .38, .15)))
    def pose(self, anim, t):
        self.rest(); w = t * tau; M = self.move; x = up = pitch = roll = yaw = 0; kick = 0; recl = .02 * sin(w); jig = .02 * sin(w); lid = 2.10; gape = .45 + .15 * sin(w); aim = 0; left = .05 * sin(w); squash = 1
        if anim == "idle": gape = .40 + .60 * bump(t, .3, .7); left = .35 * bump(t, .25, .65)
        if anim == "walk":                                                      # the whole chair gallops
            x, u = hop(t, self.STRIDE / 100 / self.SCALE, .42); air = u >= 0
            up = .20 * 4 * u * (1 - u) if air else 0; pitch = keys(t, (0, .10), (.14, .02), (.40, -.20), (.70, -.12), (.92, .12), (1, .10)); roll = .05 * sin(w); jig = -.09 * sin(w - .6); recl = .10 * sin(w - .4); kick = .22 * max(0, sin(w - 2.2)); gape = .55 + .4 * sin(w); left = .3 * sin(w - 1)
        if anim == "attack": kick = keys(t, (0, 0), (.34, -.10), (.50, 1.62), (.70, 1.5), (1, 0)); recl = keys(t, (0, 0), (.34, -.12), (.52, .42), (.72, .38), (1, 0)); pitch = keys(t, (0, 0), (.34, .12), (.52, -.22), (1, 0)); jig = -.12 * bump(t, .4, .8); lid = .4 * bump(t, .3, .9) + 2.10; gape = .4 + .9 * bump(t, .35, .85); x = keys(t, (0, 0), (.34, -.06), (.52, .10), (1, 0))
        if anim == "hurt": pitch = -.09 * bump(t, 0, 1); lid = 2.10 + .35 * bump(t, 0, 1); gape = .8 * bump(t, 0, 1); jig = -.08 * sin(t * 14) * (1 - t)
        if anim == "zap": aim = ramp(t, 0, .20) * (1 - ramp(t, .82, 1)); lid = 2.10 + .35 * ramp(t, .1, .3) * (1 - ramp(t, .8, 1)); jig = .03 * sin(t * 60) * bump(t, .15, .56) - .08 * bump(t, .56, .72); gape = .15 + .9 * bump(t, .55, .80); recl = .10 * bump(t, .54, .74)
        if anim == "death":                                                     # the recliner snaps shut like a clam
            fold = keys(t, (0, 0), (.12, -.10), (.34, 1.50), (.44, 1.32), (.54, 1.50)); recl = -fold; kick = keys(t, (0, 0), (.12, .25), (.34, 2.10), (.44, 1.95), (.54, 2.10)); squash = keys(t, (0, 1), (.10, 1), (.34, .34), (.44, .42), (.54, .34)); up = .24 * bump(t, .32, .56) + .05 * bump(t, .56, .70); pitch = .12 * bump(t, .32, .6); lid = 1.6; gape = 1.0 * (1 - ramp(t, .2, .34))
        M(self.chair, (x, 0, up), (roll, pitch, yaw)); M(self.back, (0, 0, 0), (0, -recl, 0)); M(self.rest_, (0, 0, 0), (0, -kick, 0)); M(self.seat, (0, 0, 0), (0, jig - (.75 * recl if anim == "attack" else 0) if squash == 1 else 0, 0))
        self.spud.scale = (1 / squash ** .30, 1, squash) if squash != 1 else (1, 1, 1)
        self.lids.rotation_euler = (0, -lid if squash == 1 else 0, 0); M(self.jaw, (.01 * gape, 0, -.05 * gape))
        if squash == 1: self.left.rotation_euler = (0, -left, 0)
        self.above(self.chair)
        sh = self.at(self.spud, (.02, -.36, .92)); rest_hand = self.at(self.chair, (.27, -.47, .84)); point = self.at(self.chair, (.50, -.36, 1.06 + .02 * sin(t * 50) * bump(t, .2, .56))); hand = rest_hand.lerp(point, aim)
        if anim == "death": hand = rest_hand + Vector((.10 * ramp(t, .1, .4), -.10 * ramp(t, .1, .4), -.30 * ramp(t, .3, .5))); sh = Vector((sh.x, sh.y, max(sh.z, .55)))
        el = joint(sh, hand, .26, .25, (-.3, -1, -.6)); pose_limb(self.arm, [sh, el, hand])
        for o in self.hat: o["loose"] = 0.0
        if anim == "death" and t > .04:
            for o in self.hat: o["loose"] = 9.0
            self.free(self.cap, self.start, (1.25, -1.15, .06), (0, 0, pi * 5), (t - .04) / .86, 1.45, .10)
        elif anim == "death": bpy.context.view_layer.update(); self.start = self.cap.matrix_world.copy()

MINT, PINE = (.27, .38, .30), (.40, .30, .17)
class Baby(Rig):
    """A zombie baby in a high chair. The mobile over its bed has become a helicopter. The diapers are bombs."""
    ANIMS = {"idle": (.96, True), "walk": (.64, True), "attack": (.60, False), "hurt": (.32, False), "bomb": (1.5, False), "death": (1.7, False)}
    STRIDE, SCALE, TEXTURE = 0, .92, 1024
    def build(self):
        on = self.on; self.all = self.hub("all"); C = self.chair = self.hub("chair", (0, 0, .62), self.all); self.rotor = self.hub("rotor", (0, 0, 1.56), C)
        self.kid = self.hub("kid", (-.04, 0, .66), C); self.head = self.hub("head", (-.02, 0, .93), self.kid); self.jaw = self.hub("jaw", (.10, 0, 1.0), self.head)
        for x in (1, -1):
            for s in (1, -1): on(C, soft(tube([(x * .17 - .02, s * .19, .56), (x * .24 - .02, s * .245, .18)], [.042, .036], 10), "wood", PINE), soft(lathe([(0, 0), (.045, 0), (.050, .03), (.040, .06), (0, .06)], 10), "leather", RUBBER)); 
        feet = [o for o in bpy.context.scene.objects if o.type == "MESH" and len(o.data.vertices) == 32]
        for o, (x, s) in zip(sorted(feet, key=lambda o: o.name), ((1, 1), (1, -1), (-1, 1), (-1, -1))): o.location = Vector(o.location) + Vector((x * .245 - .02, s * .25, .14))
        for s in (1, -1): on(C, soft(tube([(.195, s * .215, .36), (-.235, s * .215, .36)], [.026, .026], 8), "wood", PINE))
        on(C, paint(chunk((.42, .46, .10), (-.02, 0, .585), bevel=.4, wonk=.03, seed=1), "wood", PINE), put(paint(chunk((.10, .46, .52), bevel=.42, wonk=.03, seed=2), "metal", MINT, stains=.5), (-.255, 0, .83), (0, -.12, 0)))
        on(C, paint(chunk((.27, .60, .055), (.275, 0, .775), bevel=.48, wonk=.02, seed=3), "metal", MINT, stains=.7), soft(tube([(.39, -.26, .81), (.40, 0, .815), (.39, .26, .81)], [.020] * 3, 8), "metal", MINT))
        for s in (1, -1): on(C, soft(tube([(-.23, s * .235, .75), (.25, s * .27, .76)], [.028, .028], 8), "wood", PINE))
        on(C, put(soft(lathe([(0, .0), (.06, .0), (.095, .05), (.10, .065), (.085, .06), (.05, .03), (0, .028)], 14), "metal", (.42, .17, .13)), (.31, .17, .80)), paint(blob(.062, (.31, .17, .842), (1.1, 1.1, .5), 2, .3, 2), "skin", (.46, .22, .23)))
        on(C, soft(tube([(-.29, 0, 1.02), (-.36, 0, 1.25), (-.30, 0, 1.46), (-.14, 0, 1.545), (0, 0, 1.55)], [.036, .034, .032, .030, .034], 9), "wood", PINE))
        R = self.rotor; on(R, put(soft(lathe([(0, -.03), (.055, -.02), (.075, .02), (.05, .06), (0, .075)], 12), "wood", (.42, .16, .12)), (0, 0, 1.58)))
        for i in range(4):
            a = i * tau / 4 + .4; d = Vector((cos(a), sin(a), 0)); on(R, put(rot(rot(paint(chunk((.46, .085, .022), bevel=.45, wonk=.02, seed=i), "wood", (PINE, MINT)[i % 2]), "X", .30), "Z", a), Vector((0, 0, 1.585)) + d * .27))
            e = Vector((0, 0, 1.585)) + d * .50; f = e + d * .10 + Vector((0, 0, -.085)); on(R, soft(tube([e, f], [.009, .009], 6), "flat", (.45, .42, .34)))
            toy = f + d * .03 + Vector((0, 0, -.05))
            if i % 2 == 0:                                                      # a little skull
                on(R, paint(blob(.066, toy, (1, 1, .95), 2, .02), "bone", STUFF.bone), paint(blob(.040, toy + Vector((0, 0, -.052)), (.9, .9, .8), 1, .02), "bone", STUFF.bone))
                for k in (1, -1): on(R, paint(blob(.020, toy + d * .052 + Vector((-d.y, d.x, 0)) * .026 * k + Vector((0, 0, .004)), n=1, wonk=0), "flat", DARK))
            else:                                                               # a star
                n = 5; V = [(0, 0, .024), (0, 0, -.024)] + [((.080 if j % 2 == 0 else .042) * cos(j * pi / n), (.080 if j % 2 == 0 else .042) * sin(j * pi / n), 0) for j in range(2 * n)]; F = [(0, 2 + j, 2 + (j + 1) % (2 * n)) for j in range(2 * n)] + [(1, 2 + (j + 1) % (2 * n), 2 + j) for j in range(2 * n)]
                on(R, put(rot(rot(paint(mesh(V, F), "gold", (.55, .40, .12)), "Y", pi / 2), "Z", a), toy))
        K, H, skin = self.kid, self.head, (.29, .37, .19)
        on(K, paint(blob(.185, (-.03, 0, .765), (.95, 1.05, 1.0), 3, .04, 3), "skin", skin, moles=2), paint(blob(.20, (-.03, 0, .685), (1.0, 1.10, .62), 3, .10, 4), "cloth", (.47, .45, .38), stains=.8))
        for s in (1, -1): on(K, soft(tube([(.06, s * .09, .69), (.20, s * .11, .69), (.27, s * .115, .60)], [.072, .070, .050], 10), "skin", skin), paint(blob(.055, (.295, s * .118, .575), (1.25, .85, .80), 2, .04), "skin", skin))
        skull = blob(.275, (0, 0, 1.10), (.98, 1.08, .95), 4, .05, 5); on(H, paint(skull, "skin", skin, moles=5))
        for s in (1, -1): on(H, paint(blob(.066, (-.02, s * .290, 1.07), (.6, .6, 1), 2, .03), "skin", skin), eyeball(.102 if s > 0 else .088, (.205, s * .118, 1.135), (1, s * .15, .15)))
        curl = [(.02 + .055 * cos(i * .55) * (1 - i / 16), .055 * sin(i * .55) * (1 - i / 16), 1.355 + .012 * i) for i in range(13)]; on(H, soft(tube(curl, [.022 - .001 * i for i in range(13)], 7), "hair", (.33, .20, .10)))
        on(H, paint(blob(.125, (.170, 0, .985), (.75, 1.2, .62), 3, .02), "flat", (.15, .03, .04))); on(H, teeth([(.262, .035, 1.03)], .062))
        on(self.jaw, put(paint(bend(blob(.150, (0, 0, 0), (.78, 1.15, .55), 3, .03, 6), lambda v: Vector((v.x, v.y, min(v.z, .03)))), "skin", skin), (.155, 0, .945)), paint(blob(.062, (.205, .0, .968), (1.1, .9, .4), 2, .03), "skin", (.45, .16, .17)))
        self.arms = []
        for s in (1, -1):
            h = self.hub(f"arm{s}", (-.02, s * .165, .86), K); self.arms.append((h, s)); on(h, soft(tube([(-.02, s * .155, .86), (.07, s * .275, .86), (.21, s * .285, .89)], [.060, .058, .048], 10), "skin", skin), paint(blob(.062, (.245, s * .283, .90), n=2, wonk=.04), "skin", skin))
        h = self.arms[1][0]; d = Vector((.25, -.10, .96)).normalized(); b = Vector((.245, -.283, .90)); on(h, soft(tube([b - d * .09, b + d * .17], [.024, .024], 8), "bone", STUFF.bone))   # the rattle is a bone
        for e, k in ((b - d * .10, .032), (b + d * .18, .045)):
            for q in (1, -1): on(h, paint(blob(k, e + Vector((0, q * k * .8, 0)), n=2, wonk=.04), "bone", STUFF.bone))
    def pose(self, anim, t):
        self.rest(); w = t * tau; M = self.move; up = .10 + .05 * sin(w); pitch = .06 * sin(w + 1); roll = .05 * sin(w + .5); x = 0; spin = w * 2; gape = .25 + .2 * sin(w); arms = [.4 * sin(2 * w), .4 * sin(2 * w + 2)]; nod = .06 * sin(w + 2); push = 0; tw = 0
        if anim == "idle": spin = w * 3
        if anim == "walk": pitch = .22 + .05 * sin(w); up = .14 + .05 * sin(w); roll = .09 * sin(w); nod = -.16 + .05 * sin(w + 1.5); gape = .5 + .3 * sin(w); arms = [1.3 + .5 * sin(2 * w), 1.3 + .5 * sin(2 * w + 2.4)]
        if anim in ("attack", "hurt", "bomb", "death"): up = .10; pitch = roll = nod = 0; gape = .25; arms = [0, 0]; n = {"attack": 2, "hurt": 1, "bomb": 5, "death": 0}[anim]; spin = w * n
        if anim == "attack": pitch = keys(t, (0, 0), (.34, -.40), (.56, .55), (1, 0)); x = keys(t, (0, 0), (.34, -.14), (.56, .24), (1, 0)); up = keys(t, (0, .10), (.34, .30), (.58, .06), (1, .10)); arms = [keys(t, (0, 0), (.34, 1.8), (.56, -.5), (1, 0))] * 2; gape = keys(t, (0, .25), (.34, 1.2), (.62, 0), (1, .25)); nod = keys(t, (0, 0), (.34, -.2), (.56, .2), (1, 0))
        if anim == "hurt": roll = .22 * sin(t * 12) * (1 - t); pitch = -.22 * bump(t, 0, 1); gape = 1.1 * bump(t, 0, 1); arms = [1.8 * bump(t, 0, 1)] * 2
        if anim == "bomb":                                                      # pushes ... reaches under itself ... and throws
            push = ramp(t, 0, .12) * (1 - ramp(t, .36, .42)); up = .10 - .05 * push + .16 * bump(t, .40, .70); tw = .06 * sin(t * 110) * push; nod = .26 * push - .30 * bump(t, .40, .60); gape = .25 - .22 * push + 1.0 * bump(t, .52, .95); arms = [keys(t, (0, 0), (.12, .7), (.36, .7), (.46, -.9), (.56, 2.4), (.66, -.3), (1, 0)), keys(t, (0, 0), (.12, .7), (.36, .7), (.5, 1.4), (.8, .8), (1, 0))]; pitch = keys(t, (0, 0), (.36, -.06), (.54, -.34), (.66, .26), (1, 0))
        if anim == "death":                                                     # engine failure: the chair drops, the baby leaves like a balloon somebody let go
            k = ramp(t, .10, .34); up = keys(t, (0, .10), (.10, .22), (.30, -.13), (.38, -.07), (.46, -.14)); roll = .20 * bump(t, .02, .3) + .13 * k; pitch = -.16 * bump(t, .05, .3); gape = keys(t, (0, .25), (.12, 1.3), (1, 1.2)); arms = [1.9 + .5 * sin(t * 70), 1.9 + .5 * sin(t * 70 + 2)]; spin = 2.2 * (1 - (1 - t) ** 3)
        M(self.chair, (x, 0, up), (roll, pitch, 0)); self.above(self.chair) if anim == "death" else None; M(self.rotor, (0, 0, 0), (0, 0, spin)); M(self.kid, (0, 0, -.02 * push), (0, 0, tw)); M(self.head, (0, 0, -.03 * push), (tw, nod, 0)); M(self.jaw, (.008 * gape, 0, -.062 * gape), (0, .25 * gape, 0))
        for (h, s), a in zip(self.arms, arms): M(h, (0, 0, 0), (0, -a, 0))
        if anim == "death" and t > .24:
            k = (t - .24) / .76; a = k * 15; q = .55 * sin(min(1, k * 1.4) * pi * .5); self.kid.rotation_mode = "XYZ"
            p = self.at(self.chair, (-.04, 0, .66)); p = Vector((p.x + q * sin(a) * .9, p.y + q * (1 - cos(a)) * .6, p.z + .25 * ramp(k, 0, .12) + 3.0 * k ** 1.3))
            Mx = Matrix.Rotation(a * 1.3, 4, "Z") @ Matrix.Rotation(1.1 * sin(a * 1.7), 4, "Y") @ Matrix.Rotation(.9 * sin(a * 1.1 + 1), 4, "X"); z = (1 + .45 * bump(k, 0, .16)) * (1 - .55 * k) if k < .90 else max(.03, .5 * (1 - (k - .90) / .06))
            Mx = Matrix.Translation(p) @ Mx @ Matrix.Diagonal((z, z, z, 1)); bpy.context.view_layer.update(); self.kid.matrix_basis = self.chair.matrix_world.inverted() @ Mx
            self.free(self.rotor, self.start, (-1.05, -1.15, .16), (0, 0, 9), k * 1.15, .75, .06, flat=True); self.above(self.rotor)
        elif anim == "death": bpy.context.view_layer.update(); self.start = self.rotor.matrix_world.copy()


PAPER = (.47, .45, .38)
def roll_of_paper(a, b, r=.045):
    a, b = Vector(a), Vector(b); d = (b - a).normalized()
    return [soft(tube([a, b], [r, r], 10), "cloth", PAPER, stains=.4), soft(tube([a.lerp(b, .44), a.lerp(b, .56)], [r * 1.12] * 2, 10), "cloth", (.40, .13, .10)), soft(tube([a - d * .004, a - d * .002], [r * .55] * 2, 8), "flat", (.20, .19, .17)), soft(tube([b + d * .002, b + d * .004], [r * .55] * 2, 8), "flat", (.20, .19, .17))]

class Paperboy(Rig):
    """The paper boy. He was hit by a bus in 1987 and has not missed a delivery since."""
    ANIMS = {"idle": (1.2, True), "walk": (.50, True), "attack": (.60, False), "hurt": (.30, False), "throw": (.80, False), "death": (1.7, False)}
    R = .235; STRIDE = 2 * pi * .235 * 100 * .95; SCALE = .95; TEXTURE = 1024
    def build(self):
        on, R = self.on, self.R; red, chrome, skin = (.40, .115, .085), (.36, .36, .35), (.31, .37, .33)
        self.all = self.hub("all"); F = self.frame = self.hub("frame", (0, 0, 0), self.all); S = self.steer = self.hub("steer", (.30, 0, .55), F); self.front = self.hub("front", (.42, 0, R), S); self.back = self.hub("back", (-.40, 0, R), F); self.crank = self.hub("crank", (-.02, 0, .27), F)
        for h, x in ((self.front, .42), (self.back, -.40)):
            on(h, soft(rot(ring(R - .038, .040, (0, 0, 0), n=22, m=10), "X", pi / 2), "leather", RUBBER))
            for o in list(h.children): o.location = (0, 0, 0)
            on(h, *[put(q, (x, 0, R)) for q in (paint(rot(lathe([(0, -.045), (.05, -.04), (.05, .04), (0, .045)], 10), "X", pi / 2), "metal", chrome),)])
            for i in range(4): a = i * pi / 4; on(h, soft(tube([(x - cos(a) * (R - .05), 0, R - sin(a) * (R - .05)), (x + cos(a) * (R - .05), 0, R + sin(a) * (R - .05))], [.009, .009], 6), "metal", chrome))
            on(h, put(paint(chunk((.13, .012, .10), bevel=.3), "cloth", (.46, .40, .28)), (x + .10, .028, R + .03), (0, .3, 0)))                    # a playing card in the spokes
        bar = lambda pts, r=.030, c=red: soft(tube(pts, [r] * len(pts), 9), "metal", c, stains=.35)
        on(F, bar([(-.02, 0, .27), (-.14, 0, .56)]), bar([(-.02, 0, .27), (.29, 0, .50)]), bar([(-.12, 0, .52), (.28, 0, .56)]))
        for s in (1, -1): on(F, bar([(-.40, s * .055, R), (-.13, s * .045, .52)], .018), bar([(-.40, s * .055, R), (-.02, s * .045, .27)], .018)); on(S, bar([(.42, s * .058, R), (.33, s * .058, .50), (.30, 0, .55)], .020))
        on(F, paint(chunk((.27, .16, .07), (-.15, 0, .595), bevel=.45, wonk=.06, seed=1), "leather", (.17, .12, .09)))
        on(S, bar([(.30, 0, .52), (.275, 0, .70)], .028), bar([(.20, .25, .755), (.27, .20, .73), (.275, 0, .70), (.27, -.20, .73), (.20, -.25, .755)], .020, chrome), *[soft(tube([(.215, s * .235, .75), (.165, s * .275, .765)], [.031, .031], 9), "leather", RUBBER) for s in (1, -1)])
        crate = [paint(chunk(z, p, bevel=.2, wonk=.05, seed=i), "wood", STUFF.wood) for i, (z, p) in enumerate((((.26, .34, .035), (.50, 0, .585)), ((.030, .34, .15), (.375, 0, .665)), ((.030, .34, .15), (.625, 0, .665)), ((.26, .030, .15), (.50, .165, .665)), ((.26, .030, .15), (.50, -.165, .665))))]; on(S, crate)
        for k in (1, -1): on(S, soft(tube([(.60, k * .115, .575), (.42, k * .075, R)], [.013, .013], 6), "metal", chrome))   # the crate rests on two rods from the axle
        on(S, paint(chunk((.13, .10, .035), (.325, 0, .655), bevel=.3, wonk=0), "metal", chrome), paint(chunk((.10, .06, .030), (.33, 0, .590), bevel=.3, wonk=0), "metal", chrome))
        for i, (a, b) in enumerate((((.44, .09, .62), (.40, .12, .90)), ((.55, .06, .62), (.60, .09, .88)), ((.46, -.05, .62), (.45, -.07, .93)), ((.56, -.09, .62), (.60, -.13, .89)), ((.50, .02, .62), (.52, .01, .86)))): on(S, roll_of_paper(a, b, .046))
        on(S, eyeball(.045, (.655, 0, .60), (1, 0, 0), ((1, .9, .6), (.45, .30, .10))))
        C = self.crank; on(C, put(paint(rot(lathe([(0, -.02), (.080, -.018), (.080, .018), (0, .02)], 12), "X", pi / 2), "metal", chrome), (-.02, -.045, .27)))
        for s in (1, -1): on(C, bar([(-.02, s * .055, .27), (-.02 + s * .105, s * .070, .27)], .016, chrome), paint(chunk((.085, .090, .028), (-.02 + s * .105, s * .115, .27), bevel=.3), "leather", RUBBER))
        T = self.torso = self.hub("torso", (-.14, 0, .62), F); self.head = self.hub("head", (.02, 0, .98), T); self.tongue = self.hub("tongue", (.17, 0, 1.045), self.head)
        body = blob(.185, (-.07, 0, .80), (.85, 1.0, 1.18), 3, .05, 2); on(T, paint(body, "cloth", (.44, .38, .26), stripes=((.33, .11, .09), 2.6), stains=.4)); body.data.transform(Matrix.Rotation(-.0, 4, "Y"))
        on(T, paint(blob(.165, (-.13, 0, .665), (1.0, 1.08, .72), 3, .04, 3), "cloth", CLOTH.denim, stains=.4))
        skull = blob(.235, (.03, 0, 1.15), (.98, 1.04, .95), 4, .05, 6); H = self.head; on(H, paint(skull, "skin", skin, moles=5))
        for s, q in ((1, .082), (-1, .094)): on(H, paint(blob(.060, (.0, s * .240, 1.13), (.55, .6, 1.05), 2, .03), "skin", skin), eyeball(q, (.205, s * .098, 1.155), (1, s * .15, .08)))
        on(H, paint(blob(.045, (.262, 0, 1.10), (.9, 1, .9), 2, .02), "skin", skin), paint(blob(.095, (.175, 0, 1.025), (.7, 1.25, .55), 2, .02), "flat", (.14, .03, .04)), teeth([(.232, .022, 1.055), (.232, -.026, 1.055)], .058))
        for i in range(10): a = 1.62 + i * .336; on(H, paint(spike((cos(a) * .185 + .02, sin(a) * .205, 1.17), (cos(a) * .62, sin(a) * .62, -1), .17 + .03 * (i % 2), .062, (cos(a) * .05, sin(a) * .05, 0), 7, 5), "hair", (.25, .17, .10)))  # a mop of hair
        on(self.tongue, soft(tube([(.17, 0, 1.04), (.24, .01, 1.02), (.27, .015, .97), (.26, .02, .90)], [.034, .036, .034, .026], 9), "skin", (.45, .15, .16)))
        crown = lathe([(0, .125), (.14, .10), (.205, .02), (.215, -.015), (.245, -.012), (.262, .04), (.235, .10), (.13, .155), (0, .165)], 20); bend(crown, lambda v: v + Vector((.05 * (v.z > .03), 0, .25 * max(0, v.x) * (v.z > .03) * .1)))
        visor = bend(blob(.15, (0, 0, 0), (1.0, 1.15, .14), 3, 0), lambda v: Vector((max(v.x, -.02) + .235, v.y, v.z - .9 * v.y * v.y - .10 * max(0, v.x)))); btn = blob(.026, (.05, 0, .170), n=1, wonk=0)
        cap = wear("cap", [paint(crown, "cloth", CLOTH.brown, plaid=True), paint(visor, "cloth", CLOTH.brown, shift=-.2, sharp=80), paint(btn, "cloth", CLOTH.brown)]); btn.data.transform(Matrix.Translation(btn.location)); btn.location = (0, 0, 0)
        settle(cap, skull, (-.005, 0, 1.4), (0, -.10), up=(0, 0, 1)); self.cap = self.hub("cap", (0, 0, 1.33), H); self.hat = cap
        for o in cap: W = o.matrix_world.copy(); o.rotation_mode = "XYZ"; o.parent = self.cap; o.matrix_basis = Matrix.Translation(-self.hubs["cap"][2]) @ W
        self.legs, self.arms = [], []
        for s in (1, -1):
            L = limb([.25, .25], [(.080, .078, .062), (.062, .056, .044)], 10); L[0].name, L[1].name = f"thigh{s}", f"shin{s}"; paint(L[0], "cloth", CLOTH.denim, stains=.4); paint(L[1], "skin", skin); self.legs.append((L, s))
            q = blob(.070, (.262, 0, 0), (.80, .95, 1.45), 2, .04); q.data.transform(Matrix.Translation((0, 0, .04))); paint(q, "leather", (.40, .13, .09)); q.parent = L[1]
            q = soft(ring(.055, .018, (.20, 0, 0), (0, pi / 2, 0), 12, 6), "cloth", PAPER); q.parent = L[1]
            A = limb([.20, .19], [(.060, .058, .050), (.050, .046, .040)], 10); A[0].name, A[1].name = f"upperarm{s}", f"forearm{s}"; paint(A[0], "cloth", (.44, .38, .26), stripes=((.33, .11, .09), 1.6)); paint(A[1], "skin", skin); self.arms.append((A, s)); q = paint(blob(.054, (.205, 0, 0), n=2, wonk=.04), "skin", skin); q.parent = A[1]
        self.paper = self.hub("paper", (0, 0, 0)); on(self.paper, roll_of_paper((0, 0, -.10), (0, 0, .13), .046))
    def pose(self, anim, t):
        self.rest(); w = t * tau; M = self.move; spin = ped = roll = lean = pitch = x = up = 0; bob = .012 * sin(w); nod = .05 * sin(w); thr = None; stand = 0; tw = 0; lick = .1 * sin(w); turn = 0
        if anim == "idle": roll = -.16 + .01 * sin(w); stand = 1; lean = .04 * sin(w); nod = .10 * sin(w * .5 * 2)
        if anim == "walk": spin = ped = w; roll = .05 * sin(w); lean = .16; bob = .018 * sin(2 * w); nod = -.12 + .06 * sin(2 * w); lick = .9 + .35 * sin(2 * w); turn = -.07 * sin(w)
        if anim == "attack": pitch = keys(t, (0, 0), (.36, -.55), (.57, 0), (.70, -.07), (.84, 0)); lean = .2; spin = 2 * t; lick = 1.2 * bump(t, .2, .9); nod = -.2 * bump(t, .1, .6); x = keys(t, (0, 0), (.36, -.08), (.58, .14), (1, 0)); roll = -.16 * (1 - ramp(t, 0, .1)); stand = 1 - ramp(t, 0, .12); ped = 0
        if anim == "hurt": roll = -.16 * (1 - ramp(t, 0, .2)) + .14 * sin(t * 13) * (1 - t); lean = -.25 * bump(t, 0, 1); nod = -.2 * bump(t, 0, 1); lick = bump(t, 0, 1)
        if anim == "throw": spin = ped = tau * 1.5 * t; lean = .12; thr = t; tw = keys(t, (0, 0), (.42, -.65), (.58, .55), (1, 0)); nod = -.10; lick = .6 + .3 * sin(t * 20); roll = .06 * bump(t, .3, .8)
        fly_ = 0
        if anim == "death":                                                     # the bike goes on without him for a while
            roll = -.16 * (1 - ramp(t, 0, .1)); k = 1 - (1 - clamp(t / .80)) ** 1.6; x = 2.5 * k; spin = x / self.R; ped = spin; roll += .16 * sin(t * 16) * bump(t, .08, .62) + (pi / 2 - .22) * keys(t, (.55, 0), (.78, 1), (.84, .93), (.90, 1)); fly_ = ramp(t, .04, .42); lick = 1
        A = self.all; M(A, (x, 0, up + (.04 * ramp(t, .6, .78) if anim == "death" else 0)), (roll, 0, 0))
        M(self.frame, (0, 0, 0), (0, 0, 0))
        if pitch: a = -pitch; self.frame.location = Vector((-.40 + .40 * cos(a) + self.R * sin(a) * -1 * -1 * 0 , 0, 0)); self.frame.matrix_basis = Matrix.Translation((-.40, 0, self.R)) @ Matrix.Rotation(pitch, 4, "Y") @ Matrix.Translation((.40, 0, -self.R))
        M(self.steer, (0, 0, 0), (0, 0, turn if anim != "death" else .7 * ramp(t, .5, .8))); self.front.rotation_euler = self.back.rotation_euler = (0, spin, 0); self.crank.rotation_euler = (0, ped + .6, 0)
        M(self.torso, (0, 0, bob), (0, lean, tw)); M(self.head, (0, 0, 0), (0, nod - lean * .5, -tw * .7)); self.tongue.rotation_euler = (.25 * sin(w * 2) * lick, -.75 * lick, 0)
        if anim == "death": A.location.z += max(0, .004 - min(self.lowest(h) for h in (self.steer, self.crank, self.front, self.back)))   # the bike comes to lie on handlebar and pedal
        if fly_:                                                                # over the handlebars, face first, then the legs flop down
            bpy.context.view_layer.update(); k = clamp((t - .04) / .42); z = .62 + .95 * 4 * k * (1 - k) * .62 - .44 * k; turn_ = keys(t, (.04, 0), (.44, 2.55), (.54, 2.55), (.74, 1.62), (.80, 1.70), (.86, 1.60))
            z += .02 + .10 * bump(t, .44, .56) - .0; z = keys(t, (.46, z), (.70, .30), (.78, .24), (1, .24)) if t > .46 else z; px = -.14 + 1.05 * (1 - (1 - k) ** 1.3)
            W = Matrix.Translation((px, .62 * (1 - (1 - k) ** 2), z)) @ Matrix.Rotation(turn_, 4, "Y"); self.torso.matrix_basis = self.frame.matrix_world.inverted() @ W; self.head.rotation_euler = (0, -.75 * ramp(t, .3, .5) - .15 * ramp(t, .6, .8), .3 * ramp(t, .6, .8)); self.above(self.torso)   # lands on his head and tips over
        bpy.context.view_layer.update(); T, F = self.torso.matrix_world, self.frame.matrix_world; loc = lambda h, p: h.matrix_world @ (Vector(p) - self.hubs[h.name][2]); fwd = (F.to_3x3() @ Vector((1, 0, .5)))
        for L, s in self.legs:
            hip = loc(self.torso, (-.12, s * .085, .655)); ped_ = loc(self.crank, (-.02 + s * .105, s * .115, .27)); ankle = ped_ + F.to_3x3() @ Vector((-.045, 0, .085))
            if stand and s < 0: ankle = ankle.lerp(Vector((-.02, -.33, .085)), stand)
            if fly_:
                D = T.to_3x3(); free = hip + D @ Vector((.08 + .10 * sin(t * 30 + s) * (1 - ramp(t, .5, .8)), s * .13, -.44)); ankle = ankle.lerp(free, clamp(fly_ * 3)); fwd = D @ Vector((1, s * .3, 0))
            pose_limb(L, [hip, joint(hip, ankle, .25, .25, fwd), ankle], up=fwd)
        D = T.to_3x3(); hand2 = None
        for A_, s in self.arms:
            sh = loc(self.torso, (-.03, s * .165, .93)); g = loc(self.steer, (.185, s * .265, .775))
            if thr is not None and s < 0:                                       # reach into the crate, wind up, throw
                grab, back, out = loc(self.steer, (.42, -.12, .95)), sh + Vector((-.22, -.20, .20)), sh + Vector((.33, .06, .08)); g = g.lerp(grab, ramp(t, 0, .14)).lerp(back, ramp(t, .16, .42)).lerp(out, ramp(t, .44, .56)).lerp(g, ramp(t, .72, 1)); hand2 = g
            if fly_: free = sh + D @ Vector((.10, s * .24, .24 + .05 * sin(t * 40))); g = g.lerp(free, clamp(fly_ * 4)); g.z = max(g.z, .09)
            el = joint(sh, g, .20, .19, D @ Vector((-.5, s * .8, -.6)))
            if fly_: el.z = max(el.z, .08)
            pose_limb(A_, [sh, el, g])
        P = self.paper; show = 1 if thr is not None and .13 < t < .535 else .02
        P.location = (hand2 if hand2 else loc(self.torso, (-.07, 0, .80))) + (Vector((0, 0, .02)) if hand2 else Vector()); P.rotation_euler = (.3, .5 - 1.6 * ramp(t, .16, .42) + 2.6 * ramp(t, .44, .56) if hand2 else 0, 0); P.scale = (show, show, show)
        for o in self.hat: o["loose"] = 0.0
        self.show(paper=3)
        if anim == "death" and t > .03:
            for o in self.hat: o["loose"] = 9.0
            self.free(self.cap, self.start, (-.55, -.55, .02), (0, 0, pi * 3), (t - .03) / .8, 1.5, .08); self.above(self.cap)
        elif anim == "death": bpy.context.view_layer.update(); self.start = self.cap.matrix_world.copy()

SHEET, WINE = (.50, .51, .56), (.33, .13, .17)
class Vacuum(Rig):
    """A haunted vacuum cleaner. The ghost lives in the bag, together with your money."""
    ANIMS = {"idle": (1.4, True), "walk": (.70, True), "attack": (.60, False), "hurt": (.30, False), "suck": (.48, True), "death": (1.7, False)}
    STRIDE = 130; TEXTURE = 1024
    def build(self):
        on = self.on; self.all = self.hub("all"); N = self.nose = self.hub("nose", (-.10, 0, .10), self.all); P = self.pole = self.hub("pole", (-.12, 0, .20), self.all); B = self.bag = self.hub("bag", (-.17, 0, .52), P); steel = (.36, .36, .35)
        on(N, paint(chunk((.48, .70, .17), (.13, 0, .150), bevel=.46, wonk=.03, seed=1), "metal", WINE, stains=.4), paint(chunk((.30, .44, .10), (.02, 0, .245), bevel=.46, wonk=.03, seed=2), "metal", WINE, shift=-.12), paint(chunk((.07, .73, .055), (.355, 0, .215), bevel=.45), "leather", RUBBER))
        on(N, paint(chunk((.10, .60, .12), (.335, 0, .125), bevel=.3, wonk=0), "flat", (.05, .03, .04)), teeth([(.385, y, .195) for y in (-.26, -.155, -.05, .055, .16, .265)], .095), teeth([(.375, y, .050) for y in (-.21, -.10, .0, .11, .22)], .070, down=1, seed=2))
        on(N, paint(chunk((.40, .60, .05), (.13, 0, .055), bevel=.4), "metal", (.20, .19, .19), stains=.6))
        for s, q in ((1, .108), (-1, .096)): on(N, eyeball(q, (.225, s * .185, .285), (1, s * .1, .22)), put(paint(chunk((.10, .23, .045), bevel=.4, wonk=.05, seed=s + 5), "metal", (.22, .085, .11)), (.175, s * .20, .395), (s * .36, -.15, 0)))
        for s in (1, -1): on(N, put(soft(rot(lathe([(0, -.04), (.06, -.04), (.075, -.02), (.075, .02), (.06, .04), (0, .04)], 12), "X", pi / 2), "leather", RUBBER), (-.13, s * .27, .075)))
        on(P, paint(blob(.165, (-.17, 0, .33), (1.0, 1.15, 1.0), 3, .03, 3), "metal", (.24, .23, .24), stains=.5), soft(ring(.150, .020, (-.17, 0, .36), n=20, m=6), "metal", steel))
        on(P, soft(tube([(-.24, 0, .40), (-.375, 0, .95), (-.43, 0, 1.20)], [.040, .034, .034], 10), "metal", steel, stains=.3), soft(tube([(-.43, 0, 1.18), (-.48, 0, 1.33), (-.44, 0, 1.44), (-.35, 0, 1.43), (-.33, 0, 1.34)], [.046, .046, .046, .044, .040], 10), "leather", (.20, .15, .14)))
        on(P, soft(ring(.055, .018, (-.413, 0, 1.13), n=12, m=6), "metal", steel), soft(tube([(-.15, 0, .43), (-.09, 0, .49), (-.03, 0, .53)], [.075, .070, .085], 10), "leather", RUBBER))
        sack = blob(.30, (0, 0, 0), (.80, .98, 1.22), 4, .10, 7)                # the bag: a bed sheet ghost that has been sucked in
        bend(sack, lambda v: Vector((v.x * (1 - .35 * clamp(v.z / .36)) - .22 * v.z, v.y * (1 - .42 * clamp(v.z / .36) ** 1.5) * (1 + .05 * sin(v.z * 34)), v.z))); sack.location = (-.085, 0, .815)
        on(B, paint(sack, "cloth", SHEET, stains=.35, sharp=80)); q = lambda y, z: (-.085 + .235 * max(0, 1 - (y / .29) ** 2 - ((z - .815) / .40) ** 2) ** .5 - .22 * (z - .815))
        for s, k in ((1, 1.0), (-1, .86)):
            x = q(s * .10, .935); on(B, put(paint(blob(.075 * k, (0, 0, 0), (.45, .95, 1.35), 2, .03), "flat", (.07, .055, .10)), (x + .012, s * .10, .935)), eyeball(.034 * k, (x + .038, s * .10, .930), (1, 0, 0), EYE.ice))
        self.mouth = self.hub("mouth", (.150, 0, .745), B); on(self.mouth, put(paint(blob(.082, (0, 0, 0), (.42, .85, 1.0), 2, .03), "flat", (.07, .055, .10)), (.150, 0, .745)))
        on(B, soft(tube([(-.165, 0, 1.12), (-.195, 0, 1.20), (-.215, 0, 1.27)], [.060, .030, .052], 10), "cloth", SHEET), soft(ring(.036, .016, (-.195, 0, 1.195), n=12, m=6), "leather", (.42, .13, .10)))
        self.arms = []
        for s in (1, -1):
            h = self.hub(f"arm{s}", (-.09, s * .22, .86), B); self.arms.append((h, s)); on(h, soft(tube([(-.10, s * .19, .87), (-.03, s * .33, .86), (.08, s * .39, .90), (.17, s * .38, .87)], [.085, .070, .060, .030], 10), "cloth", SHEET, stains=.2))
        self.cord = limb([.17] * 5, [(.024, .024, .024)] * 5, 7)
        for i, o in enumerate(self.cord): o.name = f"cord{i}"; soft(o, "leather", (.19, .17, .16))
        L = self.cord[-1]
        for o in [paint(chunk((.10, .075, .055), (.20, 0, 0), bevel=.35), "leather", (.42, .36, .24))] + [soft(tube([(.24, k * .022, 0), (.31, k * .022, 0)], [.011, .010], 6), "metal", steel) for k in (1, -1)]: o.parent = L
        G = self.ghost = self.hub("ghost", (-.09, 0, .85), P)                   # what is left when the bag bursts: he is free, with a halo
        g = blob(.21, (0, 0, 0), (.95, 1, 1.15), 3, .04, 2); bend(g, lambda v: Vector((v.x * (1 - .55 * clamp(-v.z / .24)) - .55 * max(0, -v.z - .05), v.y * (1 - .55 * clamp(-v.z / .24)), v.z * (1.5 if v.z < 0 else 1)))); on(G, put(paint(g, "cloth", SHEET, sharp=80), (-.09, 0, .85)))
        for s in (1, -1): on(G, put(paint(blob(.042, (0, 0, 0), (.5, .8, 1.3), 2, 0), "flat", (.07, .055, .10)), (.095, s * .070, .91)), soft(tube([(-.09, s * .17, .84), (.0, s * .27, .90), (.05, s * .28, .98)], [.055, .042, .022], 8), "cloth", SHEET))
        on(G, put(paint(blob(.035, (0, 0, 0), (.5, 1.5, .6), 2, 0), "flat", (.07, .055, .10)), (.115, 0, .82)), soft(ring(.13, .020, (-.09, 0, 1.18), n=18, m=6), "eye", (.70, .42, .08), glow=(1, .86, .35), facing=(0, 0, 1)))
    def pose(self, anim, t):
        self.rest(); w = t * tau; M = self.move; x = 0; nose = 0; pole = .03 * sin(w); bag = (1 + .03 * sin(w), 1 + .03 * sin(w), 1 - .02 * sin(w)); mouth = 1 + .15 * sin(w); arms = [.25 * sin(w), .25 * sin(w + 1.6)]; whip = .5; sway = .03 * sin(w); up = 0; pr = 0; ghost = .02; gp = (0, 0, 0); gone = False
        if anim == "walk": x = .15 * sin(w); pole = -.20 * cos(w) - .02; bag = (1 + .06 * cos(w), 1 + .05 * cos(w), 1 - .04 * cos(w)); sway = .10 * sin(w - .8); arms = [.7 + .45 * sin(w), .7 + .45 * sin(w + 2.2)]; mouth = 1.15 + .25 * sin(w); whip = 1; nose = .035 * sin(2 * w)
        if anim == "attack": x = keys(t, (0, 0), (.36, -.20), (.54, .30), (1, 0)); nose = keys(t, (0, 0), (.36, -.75), (.54, .06), (.66, -.06), (1, 0)); pole = keys(t, (0, 0), (.36, -.22), (.54, .22), (1, 0)); mouth = 1 + .9 * bump(t, .2, .8); arms = [1.3 * bump(t, .1, .9)] * 2
        if anim == "hurt": pole = -.24 * bump(t, 0, 1); pr = .10 * sin(t * 13) * (1 - t); mouth = 1 + .6 * bump(t, 0, 1); arms = [1.2 * bump(t, 0, 1)] * 2; nose = -.15 * bump(t, 0, 1)
        if anim == "suck": nose = -.40 + .05 * sin(w * 2); pole = -.16 + .04 * sin(w + 1); k = .10 * sin(w * 2 - 1); bag = (1.08 + k, 1.08 + k, 1.04 - k * .5); mouth = .55 + .12 * sin(w * 2); arms = [1.5 + .4 * sin(w * 2), 1.5 + .4 * sin(w * 2 + 1.7)]; whip = 1.6; up = .012 * sin(w * 3); pr = .03 * sin(w * 2)
        if anim == "death":                                                     # fuller, fuller, fuller ... pop
            k = keys(t, (0, 1), (.10, 1.18), (.16, 1.12), (.26, 1.62), (.31, 1.52), (.38, 1.95)) if t < .385 else .03; k *= 1 + (.03 * sin(t * 140) if t < .385 else 0); bag = (k, k, k); gone = t >= .385; mouth = .8; arms = [1.4 + .3 * sin(t * 90)] * 2; pr = .05 * sin(t * 75) * (1 - ramp(t, .3, .4))
            pole = keys(t, (.0, 0), (.36, -.10), (.44, .20), (.68, -1.12), (.76, -1.00), (.84, -1.14)); nose = -.25 * bump(t, .36, .50) - .06 * bump(t, .66, .76); up = .10 * bump(t, .37, .50); whip = 2 * (1 - ramp(t, .5, .8))
            q = clamp((t - .385) / .58); ghost = (.02 + 1.15 * ramp(q, 0, .16)) * (1 - ramp(q, .82, 1)) + .02 if t >= .385 else .02; gp = (.25 * ramp(q, 0, .2), .22 * sin(q * 9), 2.1 * q ** 1.15)
        M(self.all, (x, 0, up)); M(self.nose, (0, 0, 0), (0, nose, 0)); M(self.pole, (0, 0, 0), (pr, pole, 0)); M(self.bag, (0, 0, 0), (sway, 0, 0) if anim != "death" else (0, 0, 0)); self.bag.scale = bag if anim == "death" else (1, 1, 1)
        if anim != "death": self.bag.children and None
        self.mouth.scale = (1, .75 + .25 * mouth, mouth); self.bag.scale = bag if anim == "death" else ((bag[0] + bag[2]) / 2,) * 3
        for (h, s), a in zip(self.arms, arms): h.rotation_euler = (0, -a, 0)
        if gone: self.pole.hide_viewport = False
        self.ghost.scale = (ghost,) * 3
        if anim == "death" and t >= .385: bpy.context.view_layer.update(); W = Matrix.Translation(Vector((-.05, 0, .95)) + Vector(gp)) @ Matrix.Rotation(.35 * sin(q * 9 + 1), 4, "X") @ Matrix.Diagonal((ghost, ghost, ghost, 1)); self.ghost.matrix_basis = self.pole.matrix_world.inverted() @ W
        a = self.at(self.pole, (-.27, .06, .28)); J = [a]                        # the cord snakes along behind it, plug and all
        for i in range(5): y = .11 * whip * sin(w - i * 1.25) * (.5 + i * .22); J.append(Vector((a.x - x * .5 * (i + 1) / 5 - .15 * (i + 1), .06 + y, max(.026, .28 - .13 * (i + 1) + (.05 * whip * max(0, sin(w - i * 1.1)) if anim in ("suck", "death") else 0)))))
        pose_limb(self.cord, J); self.show(ghost=3)


POSTAL = (.23, .30, .37)
def arch(w, side, n=10):
    """The outline of a mailbox, seen from the front: (y, z) points, flat bottom, round top."""
    r = w / 2; return [(-r, 0), (r, 0)] + [(r * cos(i * pi / n), side + r * sin(i * pi / n)) for i in range(n + 1)]
def extrude(outline, x0, x1):
    n = len(outline); return mesh([(x0, y, z) for y, z in outline] + [(x1, y, z) for y, z in outline], [tuple(reversed(range(n))), tuple(range(n, 2 * n))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)])
class Mailbox(Rig):
    """A mailbox that has torn itself out of the front lawn. It looks harmless until the flag goes up."""
    ANIMS = {"idle": (.5, True), "walk": (.56, True), "attack": (.52, False), "hurt": (.28, False), "aim": (.30, True), "leap": (.80, False), "stuck": (1.7, False), "death": (1.6, False)}
    STRIDE = 128; TEXTURE = 1024
    def build(self):
        on = self.on; self.all = self.hub("all"); P = self.post = self.hub("post", (0, 0, 0), self.all); X = self.box = self.hub("box", (0, 0, .70), P)
        on(P, paint(chunk((.17, .17, .72), (0, 0, .42), bevel=.22, wonk=.05, seed=1), "wood", (.36, .27, .17), stains=.6), paint(chunk((.44, .13, .10), (.02, 0, .665), bevel=.3, wonk=.04, seed=2), "wood", (.36, .27, .17)))
        on(P, put(paint(chunk((.34, .10, .09), bevel=.3, wonk=.04, seed=3), "wood", (.36, .27, .17)), (.13, 0, .55), (0, -.80, 0)), paint(blob(.20, (0, 0, .11), (1.05, 1.0, .58), 3, .30, 4), "stone", (.22, .155, .10)))
        r = random.Random(5)
        for i in range(9): a = i * 2.4; on(P, paint(spike((cos(a) * .13, sin(a) * .13, .16), (cos(a) * .5, sin(a) * .5, 1), .13 + .05 * r.random(), .026, (cos(a) * .05, sin(a) * .05, 0), 5, 4), "hair", (.20, .29, .10)))
        for i in range(4): a = i * 1.6 + .5; on(P, soft(tube([(cos(a) * .15, sin(a) * .15, .09), (cos(a) * .22, sin(a) * .22, .05), (cos(a + .3) * .26, sin(a + .3) * .26, .015)], [.026, .018, .008], 6), "wood", (.30, .22, .13)))
        out = arch(.48, .24); inner = [(y * .86, .03 + z * .90) for y, z in out]; hull = extrude([(y, .715 + z) for y, z in out], -.42, .32); on(X, paint(hull, "metal", POSTAL, stains=.7))
        n = len(out); rim = mesh([(x, y * k, .715 + (z - .24) * k + .24) for k in (1.06, .88) for x in (.27, .345) for y, z in out], [f for i in range(n) for j in ((i + 1) % n,) for f in ((i, j, n + j, n + i), (n + i, n + j, 3 * n + j, 3 * n + i), (3 * n + i, 3 * n + j, 2 * n + j, 2 * n + i), (2 * n + i, 2 * n + j, j, i))]); on(X, paint(rim, "metal", (.30, .37, .43), stains=.4))
        on(X, paint(extrude([(y * .88, .715 + (z - .24) * .88 + .24) for y, z in out], .318, .326), "flat", (.055, .035, .045)))
        on(X, teeth([(.330, .185 * cos(a), .955 + .175 * sin(a)) for a in (.35, .85, 1.35, 1.80, 2.30, 2.80)], .105))
        for x in (-.25, .06): on(X, soft(tube([(x, .2435 * cos(i * pi / 8), .955 + .2435 * sin(i * pi / 8)) for i in range(9)], [.014] * 9, 6), "metal", (.30, .37, .43)))
        for s, q in ((1, .108), (-1, .096)): on(X, eyeball(q, (.165, s * .135, 1.175), (1, s * .12, .25)))
        for s, q in ((1, .115), (-1, .103)): on(X, put(paint(mesh(*Gnome.dome(q)), "metal", (.27, .34, .41), stains=.5, sharp=80), (.165, s * .135, 1.175), (0, 0, pi)))
        L = self.lids = self.hub("lids", (.165, 0, 1.175), X)
        for s, q in ((1, .121), (-1, .109)): on(L, put(paint(mesh(*Gnome.dome(q)), "metal", (.27, .34, .41), stains=.5, sharp=80), (.165, s * .135, 1.175), (0, -.30, 0)))
        for s in (1, -1): on(X, put(paint(text("13", .25, .035, (0, 0, 0), (pi / 2, 0, pi if s > 0 else 0)), "bone", (.50, .46, .36)), (-.12, s * .245, .885)))
        D = self.door = self.hub("door", (.35, 0, .725), X); on(D, paint(extrude([(y * 1.03, .715 + (z - .24) * 1.03 + .24) for y, z in out], .348, .392), "metal", POSTAL, stains=.5), put(paint(chunk((.05, .11, .05), bevel=.35), "metal", (.36, .36, .35)), (.415, 0, 1.10)))
        on(D, [paint(spike((.350, .19 * cos(a), .955 + .165 * sin(a)), (-1, 0, .10), .085, .036, n=6, rings=3), "bone", STUFF.tooth) for a in (.15, .75, 1.3, 1.85, 2.4, 3.0)])
        T = self.tongue = self.hub("tongue", (.30, 0, .80), X); on(T, soft(bend(tube([(.24, 0, .80), (.40, 0, .815), (.56, 0, .80), (.70, 0, .74), (.78, 0, .67)], [.07, .085, .085, .075, .040], 10), lambda v: Vector((v.x, v.y * 1.15, v.z))), "skin", (.44, .15, .16)), put(paint(chunk((.17, .24, .014), bevel=.2, wonk=.02), "cloth", PAPER), (.575, .015, .885), (.05, .22, .25)), put(paint(chunk((.045, .045, .008), bevel=.2, wonk=0), "flat", (.42, .13, .11)), (.52, -.055, .908), (.05, .22, .25)))
        F = self.flag = self.hub("flag", (-.02, .262, .90), X); on(F, put(soft(rot(lathe([(0, -.02), (.034, -.02), (.034, .02), (0, .022)], 10), "X", -pi / 2), "metal", (.36, .36, .35)), (-.02, .268, .90)), paint(chunk((.036, .022, .38), (-.02, .275, 1.07), bevel=.3), "metal", (.44, .11, .085)), paint(chunk((.20, .026, .15), (.085, .275, 1.20), bevel=.25, wonk=.05), "metal", (.48, .12, .09)))
    def pose(self, anim, t):
        self.rest(); w = t * tau; M = self.move; x = up = pitch = roll = yaw = 0; flag = 0; door = 0; lid = 0; tongue = .03; boxp = 0; sink = 0
        if anim == "walk":
            x, u = hop(t, self.STRIDE / 100, .36); up = .30 * 4 * u * (1 - u) if u >= 0 else 0; lid = 1
            pitch = keys(t, (0, -.16), (.10, .02), (.34, .26), (.55, .10), (.85, -.20), (1, -.16)); boxp = .14 * sin(w - 1.9); door = .30 + .28 * sin(w - 2.6); flag = .35 + .30 * sin(w - 1); tongue = .10; roll = .03 * sin(w)
        if anim == "attack": lid = ramp(t, 0, .12); door = keys(t, (0, 0), (.34, 1.75), (.52, 1.65), (.60, 0), (.70, .22), (1, .05)); pitch = keys(t, (0, 0), (.34, -.38), (.56, .62), (.76, .2), (1, 0)); up = .16 * bump(t, .32, .62); x = keys(t, (0, 0), (.34, -.10), (.56, .16), (1, 0)); tongue = max(.03, bump(t, .15, .62)); flag = ramp(t, 0, .2)
        if anim == "hurt": pitch = -.20 * bump(t, 0, 1); roll = .10 * sin(t * 14) * (1 - t); lid = bump(t, 0, 1); door = .6 * bump(t, 0, 1)
        if anim == "aim": flag = 1 + .07 * sin(w * 2); lid = 1; pitch = -.16 + .025 * sin(w * 3); door = .35 + .16 * sin(w * 2); boxp = -.10; tongue = .10; roll = .035 * sin(w * 2); up = 0
        if anim == "leap": flag = 1 - .8 * bump(t, .1, .8); lid = 1; up = 1.25 * 4 * (q := clamp((t - .06) / .86)) * (1 - q); pitch = keys(t, (0, -.16), (.10, -.50), (.45, -.10), (.80, .60), (.93, .10), (1, 0)); door = keys(t, (0, .4), (.35, 1.85), (.86, 1.95), (.95, 0), (1, .05)); tongue = max(.03, keys(t, (0, .10), (.08, .10), (.3, 1), (.84, 1), (.92, .03))); sink = .20 * ramp(t, .92, 1)
        if anim == "stuck":                                                     # planted: it pulls, and pulls, and plop
            lid = 1; a = (1 - ramp(t, .80, .86)); sink = .20 * a; g = ramp(t, .10, .2) * a; roll = .24 * sin(t * 34) * g; pitch = .10 * sin(t * 23 + 1) * g - .12 * bump(t, .80, 1); up = .26 * bump(t, .82, .98); door = .25 + .22 * sin(t * 40) * g; flag = .3 + .4 * abs(sin(t * 17)) * g; boxp = -.10 * sin(t * 34 + .8) * g; tongue = .09 * a + .01
        if anim == "death": lid = 1 - ramp(t, .74, .84); door = keys(t, (0, 0), (.14, 2.0), (.3, 1.75), (.6, 1.95)); flag = keys(t, (0, 0), (.12, 1.1), (.8, .55)); tongue = max(.03, ramp(t, .05, .2) * (1 - ramp(t, .3, .4))); pitch = keys(t, (0, 0), (.12, -.18), (.30, .10), (.42, .05), (.70, -1.50), (.77, -1.40), (.84, -1.50)); up = .06 * ramp(t, .5, .7)
        M(self.all, (x, 0, up - sink)); M(self.post, (0, 0, 0), (roll, pitch, yaw)); M(self.box, (0, 0, 0), (0, boxp, 0)); M(self.door, (0, 0, 0), (0, max(0, door), 0)); self.tongue.scale = (tongue,) * 3; M(self.flag, (0, 0, 0), (0, -(1 - flag) * pi / 2, 0)); self.lids.rotation_euler = (0, -2.25 * lid, 0); self.show(tongue=3)
        self.above(self.all, .004 - 1.35 * sink)                                # only when it is stuck, its foot is in the lawn
        if anim == "death" and t > .13:                                         # the box hops off its post and lands on its nose
            self.free(self.box, self.start, (.62, .10, .30), (.35, pi * 2 + .62, .5), (t - .13) / .66, .85, .10)
            for _ in range(24):                                                 # the ground pushes the door shut as far as it must
                if self.lowest(self.door) > .004 or door <= 0: break
                door -= .08; M(self.door, (0, 0, 0), (0, max(0, door), 0))
            self.above(self.box)
        elif anim == "death": bpy.context.view_layer.update(); self.start = self.box.matrix_world.copy()

CREATURES = {"freaks_mower": Mower, "freaks_gnome": Gnome, "freaks_gnome2": Gnome2, "freaks_grill": Grill, "freaks_couch": Couch, "freaks_baby": Baby, "freaks_paperboy": Paperboy, "freaks_vacuum": Vacuum, "freaks_mailbox": Mailbox}
