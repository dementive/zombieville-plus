# The natives of Mount Kill-a-man-jaro (packs/frost). 1 = 100 game units, facing +X, a zombie is 1.4 tall.
#   sh tools/bl.sh creaturekit art/creature_src/frost.py --preview art/previews/frost
from math import sin, cos, pi, tau, exp
ease = lambda t: (lambda t: t * t * (3 - 2 * t))(min(1, max(0, t)))
bump = lambda t: sin(min(1, max(0, t)) * pi)                       # 0 -> 1 -> 0
part = lambda t, a, b: ease((t - a) / (b - a))                      # 0 before a, 1 after b
V3 = lambda *a: Vector(a)
SNOW, CARROT, TWIG, COAL = (.62, .70, .82), (.55, .24, .05), (.17, .11, .075), (.05, .045, .07)
RED, CREAM, TEAL, NAVY, MUST, ICING, GINGER = (.42, .075, .06), (.50, .45, .34), (.08, .25, .28), (.10, .16, .28), (.50, .33, .08), (.66, .66, .66), (.42, .22, .09)

def _snow(t, base, o):
    k = t.light(.34, .05, .42, .12); b = np.array(base); lo, hi = b * [.44, .55, .76], np.minimum(b * [1.40, 1.32, 1.18], .97)
    c = lerp(lerp(np.broadcast_to(lo, (len(k), 3)), b, smooth(.10, .52, k)), hi, smooth(.52, .92, k))
    g = noise3(t.p, 9 / max(t.size, .3) * 1.2, t.seed + 3); return lerp(c, np.array([.30, .27, .24]), .38 * o.get("dirt", 0) * smooth(.55, .85, g))   # dirty old snow
def _cookie(t, base, o):
    c = tones(base, t.light(.24, .08, .5, .2)); c = lerp(c, np.array(base) * [.50, .42, .38], .65 * smooth(.10, .02, t.edge)); g = noise3(t.p, 14 / max(t.size, .5) * 1.5, t.seed); return lerp(c, tones(base, np.full(len(c), .95)), .35 * smooth(.70, .78, g))
KINDS.update(snow=_snow, cookie=_cookie); ROUND.update(snow=70, cookie=50)

def on(par, *obs):
    for o in obs: o.parent = par
    return obs[0]
def goggles(r, z, x0=0, col=MUST, lens=(.75, .22, .05)):
    """Ski goggles for a round head of radius r (centre x0,0,z0=0)."""
    a = [(-.95 + 1.9 * k / 8) for k in range(9)]; f = lambda q, e, dz: V3(x0 + (r + e) * cos(q) * cos(.0), (r + e) * sin(q), z + dz)
    out = [paint(tube([f(q, .03, 0) for q in a], [.055] + [.085] * 7 + [.055], 8), "leather", col), paint(tube([f(q, .075, .0) for q in a[1:-1]], [.045] + [.062] * 5 + [.045], 8), "eye" if 0 else "silk", lens)]
    return out + [paint(ring_of(r + .012, .035, z, x0), "cloth", NAVY)]
def ring_of(r, w, z=0, x0=0, n=18, rx=1):
    return tube([V3(x0 - r * rx * cos(k * tau / n), r * sin(k * tau / n), z) for k in range(n + 1)], [w] * (n + 1), 6)
def beanie(r, col, z=.03, tilt=0):
    """A bobble hat over a round head of radius r, as one worn group; the brim is a soft roll."""
    R = r * 1.045 + .012; T = .032; a0 = z / R; an = [a0 + (pi / 2 - a0) * k / 7 for k in range(8)]; inner = [(R * cos(a), R * sin(a)) for a in an]; outer = [((R + T) * cos(a), (R + T) * sin(a) + .03 * (k / 7) ** 2) for k, a in enumerate(an)]; inner[-1] = (0, R); outer[-1] = (0, R + T + .03)
    cap = paint(lathe(list(reversed(inner)) + outer, 16), "cloth", col); roll = paint(ring_of(R * cos(a0) + .041, .037, z), "cloth", CREAM); bob = paint(blob(.085, (0, 0, R + .115), n=2, wonk=.12), "fur", CREAM)
    return [cap, roll, bob]
def ski_(L, col):
    """A ski lying on the ground under the origin, tip forward."""
    pts = [(-L * .5, .02), (L * .30, .02), (L * .42, .045), (L * .50, .12)]; V = []
    for k, (x, z) in enumerate(pts): w = .062 if k < 3 else .03; V += [(x, -w, z), (x, w, z), (x, w, z + .028), (x, -w, z + .028)]
    F = [(k * 4 + a, k * 4 + (a + 1) % 4, k * 4 + 4 + (a + 1) % 4, k * 4 + 4 + a) for k in range(3) for a in range(4)] + [(3, 2, 1, 0), (12, 13, 14, 15)]
    return [paint(mesh_of(V, F), "wood", col), paint(chunk((.17, .10, .05), (0, 0, .065), wonk=0), "metal", (.17, .18, .20))]
def mesh_of(V, F):
    me = bpy.data.meshes.new("m"); me.from_pydata([tuple(v) for v in V], [], F); me.validate(); b = bmesh.new(); b.from_mesh(me); bmesh.ops.recalc_face_normals(b, faces=b.faces); b.to_mesh(me); b.free(); o = bpy.data.objects.new("m", me); bpy.context.scene.collection.objects.link(o); return o
def skullhead(r, eyes=None):
    """A skull at the origin, looking along +X."""
    o = [paint(blob(r, (0, 0, .03), (1, .92, .95), 3, .04), "bone", STUFF.bone), paint(chunk((r * .8, r * 1.05, r * .62), (r * .32, 0, -r * .72), bevel=.25), "bone", STUFF.bone)]
    for s in (1, -1): o.append(paint(ball(r * .34, (r * .78, s * r * .40, r * .10), (.55, 1, 1), 2), "flat", COAL)); o.append(eyeball(r * .17, (r * .90, s * r * .38, r * .08), (1, 0, 0), eyes or EYE.yellow))
    o.append(paint(spike((r * .93, 0, -r * .30), (.15, 0, 1), r * .30, r * .12), "flat", COAL)); o += [paint(chunk((.03, r * .05, r * .34), (r * .735, (k - 1.5) * r * .24, -r * .78), wonk=0), "flat", COAL) for k in range(4)]
    return o

class Snowman:
    """A snowman with a grudge. Takes off his head and throws it; a new one grows back."""
    ANIMS = {"idle": (1.8, True), "walk": (.74, True), "attack": (.60, False), "throw": (1.30, False), "regrow": (.70, False), "hurt": (.30, False), "death": (1.0, False), "spawn": (.9, False)}
    STRIDE, SCALE, TEXTURE = 84, .98, 512
    def build(self):
        self.base = paint(blob(.385, n=3, wonk=.05, seed=1), "snow", SNOW, dirt=1); self.base.name = "base"
        self.mid = pivot("mid"); on(self.mid, paint(blob(.285, n=3, wonk=.05, seed=2), "snow", SNOW, dirt=.5)).name = "mid"
        on(self.mid, *[paint(ball(.042, (.278 - .014 * k, .01 * k, .06 - .12 * k), n=2), "flat", COAL) for k in range(2)])
        self.head = pivot("head"); skull = on(self.head, paint(blob(.225, n=3, wonk=.04, seed=3), "snow", SNOW)); skull.name = "head"
        eyes = [on(self.head, eyeball(.062 - .010 * (s < 0), (.185, s * .088, .055), (1, s * .15, .05), EYE.yellow)) for s in (1, -1)]
        for s in (1, -1): on(self.head, paint(tube([(.225, s * .035, .110), (.222, s * .150, .165)], [.020, .014], 6), "wood", TWIG))
        on(self.head, paint(spike((.20, 0, -.005), (1, 0, -.16), .27, .050, (0, .02, -.03), 8, 5), "bone", CARROT))
        on(self.head, paint(tube([(.185, -.115, -.070), (.205, -.05, -.115), (.205, .05, -.115), (.185, .115, -.070)], [.018, .030, .030, .018], 6), "flat", COAL))
        on(self.head, *[paint(chunk((.03, .032, .05), (.222, y, -.092 + abs(y) * .2), bevel=.25), "bone", STUFF.tooth) for y in (-.045, .012, .06)])
        topper = wear("hat", hat(.255, color=(.13, .12, .15), band=RED)); settle(topper, [skull, *eyes], (-.02, 0, .20), (0, -.12)); on(self.head, *topper); self.hat = topper
        self.scarf = pivot("scarf"); on(self.scarf, paint(ring_of(.190, .058), "cloth", RED)).name = "scarf"; on(self.scarf, paint(tube([(.17, .10, -.01), (.285, .135, -.12), (.32, .13, -.28)], [.05, .052, .062], 7), "cloth", RED))
        self.arms = []
        for s in (1, -1):
            p = limb([.25, .27], [(.030, .026, .026), (.026, .022, .016)], 6); p[0].name, p[1].name = ("arm left", "hand left") if s > 0 else ("arm right", "hand right")
            for o in p: paint(o, "wood", TWIG)
            for d in ((.10, .06, .02), (.12, -.05, .03), (.11, .01, -.05)): on(p[1], paint(tube([(.25, 0, 0), (.25 + d[0], d[1], d[2])], [.017, .009], 5), "wood", TWIG))
            on(p[0], paint(tube([(.12, 0, 0), (.17, .06 * s, .05)], [.016, .008], 5), "wood", TWIG)); self.arms.append(p)
        for piv, n in ((self.head, "head"), (self.mid, "mid"), (self.scarf, "scarf")):   # the exporter names a moving part after any object in it, and the game code asks for "head"
            for o in piv.children_recursive:
                if o.type == "MESH" and not o.name.startswith(("arm", "hand")): o.name = n
    def pose(self, anim, t):
        w = t * tau; hop, sq, lean, sway, turn = 0, 1 + .012 * sin(w), 0, .02 * sin(w), 0; reach = [V3(.20, .50, .02 + .02 * sin(w)), V3(.20, -.50, .02 - .02 * sin(w))]; head = V3(0, 0, 0); hr = (0, .04 * sin(w - .6), .10 * sin(w * 1)); hs = 1; gone = 0
        if anim == "walk":                                                   # one angry hop per cycle; everything on top swings after it
            air = min(1, max(0, (t - .20) / .50)); hop = .17 * 4 * air * (1 - air); sq = 1 - .13 * bump(t / .20) if t < .20 else 1 + .08 * bump(air) if t < .70 else 1 - .16 * bump((t - .70) / .30) * (1.2 - (t - .70) / .30)
            lean = .10 + .10 * sin(w - .9); sway = .035 * sin(w); hr = (0, -.12 * sin(w - 1.9), .05 * sin(w)); q = .13 * sin(w - 2.2); reach = [V3(.36, .34, .16 + q), V3(.36, -.34, .16 + q * .8)]
        if anim == "attack":
            a, b, c = part(t, 0, .35), part(t, .35, .52), part(t, .62, 1); k = (1 - c); lean = (-.16 * a + .42 * b) * k; hop = .05 * bump((t - .3) / .3); hr = (0, (-.2 * a + .55 * b) * k, 0)
            for i, s in enumerate((1, -1)): reach[i] = reach[i].lerp(V3(-.05, s * .42, .42), a * k).lerp(V3(.52, s * .10, -.02), b * k)
        if anim == "throw":                                                  # grabs his own head, winds up, hurls it
            a, b, c, d = part(t, 0, .22), part(t, .22, .46), part(t, .52, .62), part(t, .72, 1); lean = (-.05 * a - .20 * b + .55 * c) * (1 - d)
            head = V3(-.16 * b + .62 * c, 0, .30 * b - .06 * c); hr = (0, -.5 * b + 1.3 * c, 0); gone = 1 if t > .615 else 0
            for i, s in enumerate((1, -1)): reach[i] = reach[i].lerp(V3(.06, s * .21, .36), a).lerp(V3(-.14, s * .22, .64), b).lerp(V3(.60, s * .16, .34), c).lerp(V3(.20, s * .50, .02), d)
            sq = 1 - .06 * b + .06 * c
        if anim == "regrow": k = part(t, 0, .55); hs = max(.02, k * (1 + .22 * bump((t - .35) / .5))); sq = 1 - .10 * bump(t / .4) + .08 * bump((t - .4) / .4); lean = 0; hr = (0, 0, tau * (1 - part(t, .1, .8))); q = .35 * bump(t); reach = [r + V3(0, 0, q) for r in reach]
        if anim == "hurt": k = bump(t) * (1 - t) * 1.4; lean = -.22 * k; hr = (.25 * k, -.3 * k, 0); reach = [r + V3(-.1 * k, 0, .2 * k) for r in reach]
        if anim == "spawn":                                                  # the balls roll together out of a snowdrift
            sq = .25 + .75 * part(t, 0, .4) + .12 * bump((t - .3) / .3); hs = max(.02, part(t, .55, .85) * (1 + .15 * bump((t - .7) / .3))); reach = [V3(.05, s * .10, -.05).lerp(r, part(t, .45, .9)) for r, s in zip(reach, (1, -1))]
        fat = 1 / max(sq, .3) ** .5; self.base.location = (0, 0, hop + .355 * sq); self.base.scale = (fat, fat, .94 * sq); self.base.rotation_euler = (0, 0, turn)
        m = V3(lean * .42, sway, hop + .355 * sq + (.42 - .02) * sq + .0); mr = lean * .8; ms = min(1, .25 + part(t, .15, .6)) if anim == "spawn" else 1
        up = V3(sin(mr), 0, cos(mr)); n = m + up * .355 * ms; self.mid.location = m; self.mid.rotation_euler = (sway * 1.5, mr, 0); self.mid.scale = (ms,) * 3
        hp = n + V3(sin(mr + .1) * .07, 0, .06) + head; self.head.location = hp; self.head.rotation_euler = hr; self.head.scale = (.012 if gone else hs,) * 3
        self.scarf.location = m + up * .235 * ms; self.scarf.rotation_euler = (sway, mr, 0); self.scarf.scale = (ms,) * 3
        if gone: self.head.location = n + up * .06
        fallen = part(t, .25, .75) if anim == "death" else 0
        for p, s, r in zip(self.arms, (1, -1), reach):
            a = m + Matrix.Rotation(mr, 3, "Y") @ V3(.02, s * .24, .07); b = m + Matrix.Rotation(mr, 3, "Y") @ (r + V3(0, 0, .06)); e = a.lerp(b, .5) + V3(-.03, s * .08, .07 if anim != "throw" else .02)
            if fallen: a = a.lerp(V3(.10, s * .42, .05), fallen); b = b.lerp(V3(.42, s * .74, .05), fallen); e = a.lerp(b, .5) + V3(0, 0, .02)
            pose_limb(p, [a, e, b])
        if anim == "death":                                                  # comes apart: the balls roll away and sink into slush
            k = part(t, 0, .5); melt = part(t, .45, 1); r = part(t, .12, .8); b = 1 - .55 * melt
            self.base.scale = (1 + .35 * melt, 1 + .35 * melt, .94 * b); self.base.location = (0, 0, .36 * b)
            z = lambda z0, z1, g: z0 + (z1 - z0) * g + .22 * bump((t - .1) / .4) * (1 - g)
            self.mid.location = (-.62 * r, .30 * r, max(.26, z(.775, .26, part(t, .1, .45)) + .08 * bump((t - .45) / .25))); self.mid.rotation_euler = (-1.0 * r, -2.4 * r, 0); self.scarf.location = V3(0, 0, 1.0).lerp(V3(.10, -.30, .36 * b + .10), part(t, .1, .55)); self.scarf.rotation_euler = (.35 * r, .3 * r, .8 * r); self.scarf.scale = (1, 1, 1)
            rh = part(t, .02, .50); self.head.location = (.86 * rh, -.30 * rh, max(.22, z(1.19, .22, part(t, .05, .40)) + .16 * bump((t - .40) / .28))); self.head.rotation_euler = (.28 * r + .30 * sin(t * 24) * exp(-5 * max(0, t - .4)) * (t > .4), .75 * bump(rh) - .10 * r, .7 * r); self.head.scale = (1, 1, 1)

class Skier:
    """Came for the powder, stayed for the brains. Very fast. Very bad at stopping."""
    ANIMS = {"idle": (1.4, True), "walk": (.95, True), "tuck": (.50, True), "fall": (2.0, False), "attack": (.55, False), "hurt": (.28, False), "death": (1.0, False)}
    STRIDE, SCALE, TEXTURE = 178, .92, 1024
    def build(self):
        self.hip = pivot("hip"); self.chest = pivot("chest"); self.head = pivot("head")
        on(self.hip, paint(blob(.185, (0, 0, .01), (.92, 1.12, .80), 3, .04, 2), "cloth", NAVY)).name = "hip"
        body = on(self.chest, paint(blob(.235, (0, 0, .16), (.86, 1.05, 1.12), 3, .04, 3), "cloth", RED, stains=.3)); body.name = "chest"
        on(self.chest, paint(ring_of(.222, .028, .12, 0, 16, .88), "cloth", CREAM)); on(self.chest, paint(ring_of(.120, .055, .385, .02), "cloth", MUST)); on(self.chest, paint(chunk((.02, .15, .15), (-.205, 0, .17), bevel=.1, wonk=0), "bone", CREAM)); on(self.chest, *[paint(chunk((.02, .035, .10), (-.217, y, .17), bevel=.1, wonk=0), "flat", COAL) for y in (-.03, .035)])   # start number 11
        skull = on(self.head, paint(blob(.262, (.02, 0, .02), (.95, .98, 1), 3, .045, 5), "skin", SKIN.green, moles=5)); skull.name = "head"
        jaw = on(self.head, paint(blob(.165, (.12, 0, -.165), (.95, 1.15, .62), 2, .05), "skin", SKIN.green)); on(self.head, paint(chunk((.05, .19, .055), (.262, 0, -.140), bevel=.3, wonk=0), "flat", (.16, .04, .04)))
        on(self.head, *[paint(chunk((.03, .036, .05), (.285, y, -.128), bevel=.25), "bone", STUFF.tooth) for y in (-.06, -.01, .055)]); on(self.head, paint(blob(.055, (.285, 0, -.035), (1, .9, .8), 2), "skin", (.36, .30, .13)))
        on(self.head, *goggles(.255, .035, .02)); on(self.head, *[paint(ball(.026, (.325 + .02, s * .095, .055), (.6, 1, 1), 1), "bone", (.80, .74, .55)) for s in (1, -1)])
        hatty = wear("beanie", beanie(.268, TEAL, .150), .06); [setattr(o, "location", o.location + V3(.015, 0, .025)) for o in hatty]; on(self.head, *hatty)
        self.legs, self.arms, self.skis, self.poles = [], [], [], []
        for s in (1, -1):
            n = "left" if s > 0 else "right"; p = limb([.24, .24], [(.105, .095, .080), (.080, .078, .075)], 8); p[0].name, p[1].name = "thigh " + n, "shin " + n; [paint(o, "cloth", NAVY) for o in p]; on(p[1], paint(chunk((.16, .15, .23), (.225, -.03, 0), bevel=.25), "leather", MUST)); self.legs.append(p)
            k = pivot("ski"); on(k, *ski_(1.45, (RED, TEAL)[s > 0])); k.children[0].name = "ski " + n; self.skis.append(k)
            a = limb([.22, .20], [(.085, .078, .066), (.066, .062, .055)], 8); a[0].name, a[1].name = "arm " + n, "hand " + n; [paint(o, "cloth", RED) for o in a]; on(a[1], paint(blob(.072, (.23, 0, 0), (1.15, .9, 1), 2), "leather", COAL if 0 else (.12, .11, .12))); self.arms.append(a)
            q = pivot("pole"); on(q, paint(tube([(0, 0, .10), (0, 0, -.82)], [.016, .013], 6), "metal", STUFF.steel)).name = "pole " + n; on(q, paint(tube([(0, 0, .13), (0, 0, -.06)], [.027, .024], 7), "leather", (.12, .11, .12)), paint(ring_of(.055, .012, -.74), "metal", MUST)); self.poles.append(q)
    def rig(self, hip, lean, head, feet, hands, tips, nod=0, twist=0, roll=0, look=0):
        """hip: position; lean: forward lean of the back; feet: (pos, yaw, pitch) per ski; hands: positions; tips: where each pole points."""
        R = Matrix.Rotation(twist, 3, "Z") @ Matrix.Rotation(lean, 3, "Y") @ Matrix.Rotation(roll, 3, "X"); self.hip.location = hip; self.hip.rotation_euler = (roll, lean * .4, twist)
        self.chest.location = hip + R @ V3(0, 0, .06); self.chest.rotation_euler = R.to_euler(); nk = hip + R @ V3(.02, 0, .47); self.head.location = nk + R @ V3(.05, 0, .10) + V3(0, 0, .06); self.head.rotation_euler = (roll * .6 + look, lean * .35 + nod, twist * .6)
        for i, s in enumerate((1, -1)):
            f, yaw, pitch = feet[i]; F = Matrix.Rotation(yaw, 3, "Z") @ Matrix.Rotation(pitch, 3, "Y"); self.skis[i].location = f; self.skis[i].rotation_euler = F.to_euler(); a = f + F @ V3(-.02, 0, .19); h = hip + Matrix.Rotation(twist, 3, "Z") @ V3(0, s * .10, -.05); d = a - h; L = min(d.length, .475); mid = h.lerp(a, .5); bend = (max(0, .24 ** 2 - (d.length / 2) ** 2)) ** .5; fw = F @ V3(1, 0, 0) if abs(pitch) < 1 else V3(1, 0, .2); fw = (fw - d.normalized() * fw.dot(d.normalized())).normalized(); pose_limb(self.legs[i], [h, mid + fw * bend, a], up=fw)
            sh = hip + R @ V3(.02, s * .235, .36); g = V3(*hands[i]); d = g - sh
            if d.length > .43: g = sh + d.normalized() * .43; d = g - sh
            bend = max(0, .215 ** 2 - (d.length / 2) ** 2) ** .5; back = V3(-.6, s * .7, -.35); back = (back - d.normalized() * back.dot(d.normalized())).normalized(); pose_limb(self.arms[i], [sh, sh.lerp(g, .5) + back * bend, g])
            dn = (V3(*tips[i]) - g).normalized(); self.poles[i].location = g + d.normalized() * .02; self.poles[i].rotation_mode = "QUATERNION"; self.poles[i].rotation_quaternion = (-dn).to_track_quat("Z", "Y")
    def pose(self, anim, t):
        w = t * tau; hip = V3(-.05, 0, .52 + .012 * sin(w)); lean = .30; feet = [(V3(0, .15, 0), .06, 0), (V3(0, -.15, 0), -.06, 0)]; hands = [V3(.28, .33, .66 + .01 * sin(w)), V3(.28, -.33, .66 - .01 * sin(w))]; tips = [V3(.24, .40, 0), V3(.24, -.40, 0)]; nod = .05 * sin(w - 1); twist = roll = look = 0
        if anim == "idle": look = .10 * sin(w)
        if anim == "walk":                                                   # skating: push left, glide, push right, glide
            q = sin(w); k = cos(w); hip = V3(.0, .085 * q, .50 + .030 * cos(2 * w)); lean = .42 + .05 * cos(2 * w); twist = .16 * k; roll = -.10 * q
            for i, s in enumerate((1, -1)): ph = (t + (0 if s > 0 else .5)) % 1; back = bump((ph - .52) / .46) if ph > .52 else 0; feet[i] = (V3(.12 - .42 * back + .10 * sin(ph * tau), s * (.14 + .20 * back), .11 * bump((ph - .66) / .30)), s * (.12 + .32 * back), .10 * bump((ph - .66) / .30))
            for i, s in enumerate((1, -1)): u = sin(2 * w + .5); hands[i] = V3(.27 + .20 * u, s * .34, .63 + .10 * u); tips[i] = hands[i] + V3(-.34 - .25 * (1 - u), s * .10, -.62)
            nod = .06 * sin(2 * w)
        if anim == "tuck":                                                   # downhill: small, low, screaming
            hip = V3(-.12, .012 * sin(2 * w), .385 + .012 * sin(2 * w)); lean = 1.02 + .02 * sin(w); nod = -.62; feet = [(V3(.02, .13, 0), 0, 0), (V3(-.02, -.13, 0), 0, 0)]; hands = [V3(.42, .13, .50), V3(.42, -.13, .50)]; tips = [V3(-.50, .30, .42), V3(-.50, -.30, .42)]
        if anim == "attack":
            a, b, c = part(t, 0, .34), part(t, .34, .50), part(t, .62, 1); k = 1 - c; lean += (-.22 * a + .42 * b) * k; hip = hip + V3((-.05 * a + .16 * b) * k, 0, (.03 * a - .05 * b) * k); twist = (-.5 * a + .8 * b) * k; hands[1] = hands[1].lerp(V3(-.02, -.34, 1.05), a * k).lerp(V3(.60, -.02, .74), b * k); tips[1] = tips[1].lerp(V3(.75, -.25, 1.15), a * k).lerp(V3(1.5, .10, .50), b * k); hands[0] = hands[0].lerp(V3(.10, .42, .62), a * k); nod = (-.2 * a + .3 * b) * k
        if anim == "hurt": k = bump(t); lean -= .45 * k; hip = hip + V3(-.05 * k, 0, .02 * k); nod = -.35 * k; hands = [h + V3(-.12 * k, 0, .22 * k) for h in hands]; tips = [h + V3(-.2, s * .3, -.7) for h, s in zip(hands, (1, -1))]
        if anim in ("fall", "death"):
            T = t * (2.0 if anim == "fall" else 1.6); up = part(T, 1.45, 1.95) if anim == "fall" else 0; k = part(T, .10, .50) * (1 - up); cross = part(T, 0, .16) * (1 - up); slide = .18 * part(T, .12, .7) * (1 - up)
            if anim == "fall":                                               # skis cross, face first into the snow, legs wave, back up
                kick = .16 * sin(T * 13) * part(T, .5, .7) * (1 - part(T, 1.2, 1.45)); wob = .10 * sin(T * 30) * bump(T / .25)
                hip = hip.lerp(V3(.26 + slide, 0, .20), k) + V3(0, 0, .16 * bump((T - .10) / .38)); lean = .30 + 1.22 * k + wob; nod = .30 * k; roll = wob
                for i, s in enumerate((1, -1)): feet[i] = (feet[i][0].lerp(V3(.14, -s * .02, .03 * (s > 0)), cross).lerp(V3(-.12 + slide, s * .17, .50 + s * kick), k), feet[i][1] - s * .55 * cross + s * (.55 + .45) * 0, .62 * k + s * kick)
                hands = [h.lerp(V3(.62 + slide, s * .46, .10), k) for h, s in zip(hands, (1, -1))]; tips = [p.lerp(V3(1.35 + slide, s * .72, .10), k) for p, s in zip(tips, (1, -1))]
            else:                                                            # heels over head, lands on the back, skis in the air
                k = part(T, 0, .55); land = .06 * bump((T - .55) / .25); hip = V3(-.05, 0, .52).lerp(V3(-.20, 0, .17), k) + V3(0, 0, .34 * bump(T / .55) + land); lean = .30 - 1.84 * k; nod = .30 * k; tw = .12 * sin(T * 20) * exp(-3 * max(0, T - .55)) * (T > .55)
                for i, s in enumerate((1, -1)): feet[i] = (feet[i][0].lerp(V3(.20 + .04 * s, s * (.17 + .02), .52 + .03 * s), k) + V3(0, tw * .4, land), s * .30 * k, -1.30 * k + tw + s * .14 * k)
                hands = [h.lerp(V3(-.62, s * .56, .09), k) + V3(0, 0, .3 * bump(T / .5)) for h, s in zip(hands, (1, -1))]; tips = [p.lerp(V3(-.30, s * 1.4, .06), k) + V3(0, 0, .3 * bump(T / .5)) for p, s in zip(tips, (1, -1))]
        self.rig(hip, lean, None, feet, hands, tips, nod, twist, roll, look)

class Penguin:
    """Undead, overdressed, and never alone. Slides on the belly when it is in a hurry."""
    ANIMS = {"idle": (1.3, True), "walk": (.52, True), "slide": (.60, True), "attack": (.45, False), "death": (.9, False)}
    STRIDE, SCALE, TEXTURE = 46, .92, 512
    def build(self):
        black, belly = (.105, .115, .17), (.50, .50, .46); self.body = pivot("body"); self.head = pivot("head", self.body)
        coat = on(self.body, paint(blob(.335, (0, 0, 0), (.90, 1.0, 1.22), 3, .035, 2), "fur", black)); coat.name = "body"; on(self.body, paint(blob(.300, (.075, 0, -.035), (.86, .86, 1.12), 3, .03, 4), "fur", belly))
        on(self.body, paint(tube([(-.25, 0, -.27), (-.36, 0, -.35), (-.42, 0, -.37)], [.11, .07, .02], 7), "fur", black))
        on(self.body, paint(tube([(.310, -.11, .02), (.335, .00, -.05), (.305, .11, -.10)], [.016, .018, .014], 5), "skin", (.36, .07, .07))); on(self.body, *[paint(tube([(.325, y - .015, z + .055), (.345, y, z), (.322, y + .015, z - .055)], [.010] * 3, 4), "cloth", COAL) for y, z in ((-.07, .01), (-.005, -.045), (.06, -.08))])      # badly stitched belly
        skull = on(self.head, paint(blob(.232, (0, 0, .06), (1, 1.0, .95), 3, .035, 3), "fur", black)); skull.name = "head"
        for s in (1, -1): on(self.head, paint(blob(.120, (.115, s * .095, .055), (.80, .95, 1.15), 2, .03), "fur", belly))
        on(self.head, eyeball(.082, (.185, .092, .085), (1, .25, .1), EYE.yellow)); on(self.head, eyeball(.060, (.192, -.092, .08), (1, -.3, -.2), EYE.yellow))
        self.beak = pivot("beak", self.head); on(self.head, paint(spike((.185, 0, .005), (1, 0, -.12), .25, .085, (0, 0, -.05), 8, 5), "bone", (.52, .27, .05))); on(self.beak, paint(spike((0, 0, 0), (1, 0, -.10), .17, .058, (0, 0, .01), 7, 4), "bone", (.40, .17, .05))).name = "beak"
        for k in range(3): on(self.head, paint(spike((-.03, (k - 1) * .05, .265), (-.5 - .2 * k, (k - 1) * .5, 1), .14, .022, (-.1, 0, 0), 5, 3), "hair", (.05, .05, .08)))
        tie = V3(.262, 0, .255)                                              # bow tie, sewn on
        for s in (1, -1): o = on(self.body, paint(cone(.075, .022, .125, (0, 0, 0), n=6), "silk", RED)); o.matrix_basis = Matrix.Translation(tie + V3(0, s * .065, 0)) @ Matrix.Rotation(s * pi / 2, 4, "X")
        on(self.body, paint(ball(.036, tie + V3(.02, 0, 0), n=2), "silk", RED)); self.wings, self.feet = [], []
        for s in (1, -1):
            p = pivot("wing", self.body); self.wings.append(p); on(p, paint(blob(.20, (0, 0, -.19), (.48, .17, 1.08), 3, .04, 6 + s), "fur", black)).name = "wing left" if s > 0 else "wing right"
            f = pivot("foot"); self.feet.append(f); on(f, *[paint(tube([(-.03, 0, .035), (.09, y * .5, .035), (.19, y, .025)], [.042, .040, .020], 6), "skin", (.50, .24, .05)) for y in (-.075, 0, .075)], paint(tube([(-.03, 0, .03), (-.03, 0, .16)], [.045, .05], 6), "skin", (.50, .24, .05))); f.children[0].name = "foot left" if s > 0 else "foot right"
    def pose(self, anim, t):
        w = t * tau; loc, rot = V3(0, 0, .465), (0, .03 * sin(w), 0); head = (0, .05 * sin(w - .8), .25 * sin(w)); wing = [.16 + .05 * sin(w)] * 2; fb = [0, 0]; gape = .12; feet = [(V3(.03, s * .13, 0), 0, s * .25) for s in (1, -1)]
        if anim == "walk":                                                   # waddle: the body rocks over the standing foot
            q = sin(w); loc = V3(0, .055 * q, .465 + .030 * abs(cos(w))); rot = (-.20 * q, .07, .12 * cos(w)); head = (.14 * q, -.04, -.10 * cos(w)); wing = [.42 + .20 * q, .42 - .20 * q]; fb = [.2 * cos(w), -.2 * cos(w)]
            for i, s in enumerate((1, -1)): ph = (t + (.25 if s > 0 else .75)) % 1; R = self.STRIDE / self.SCALE / 100 * .5; x = R * (.5 - ph / .5) if ph < .5 else R * (-.5 + ease((ph - .5) / .5)); lift = .10 * bump((ph - .5) / .5) if ph > .5 else 0; feet[i] = (V3(.03 + x, s * .13, lift), -.5 * bump((ph - .5) / .4) if ph > .5 else 0, s * .25)
        if anim == "slide":                                                  # belly down, beak first, paddling
            q = sin(w); loc = V3(0, .01 * q, .315 + .012 * sin(2 * w)); rot = (.09 * q, 1.45, .06 * cos(w)); head = (0, -1.20 + .05 * sin(2 * w), .12 * q); wing = [1.15 + .28 * q, 1.15 - .28 * q]; fb = [-.7, -.7]; gape = .45
            feet = [(V3(-.44, s * .13, .24 + .05 * sin(w * 2 + s)), 1.9 + .3 * sin(w * 2 + s), s * .3) for s in (1, -1)]
        if anim == "attack": a, b, c = part(t, 0, .35), part(t, .35, .52), part(t, .62, 1); k = 1 - c; loc = loc + V3((-.06 * a + .20 * b) * k, 0, (.05 * a - .06 * b) * k); rot = (0, (-.35 * a + .95 * b) * k, 0); head = (0, (-.30 * a + .25 * b) * k, 0); wing = [.2 + (.9 * a + .3 * b) * k] * 2; fb = [-.6 * a * k] * 2; gape = .12 + .55 * a * k * (1 - b)
        if anim == "death":                                                  # flat on the back, spinning, feet up
            k = part(t, 0, .4); q = exp(-3 * t); loc = V3(-.10 * k, 0, .465 + (.325 - .465) * k + .30 * bump(t / .4) + .05 * bump((t - .4) / .2)); yaw = 5.2 * part(t, .3, 1); rot = (0, -1.52 * k, yaw); head = (0, .30 * k, .15 * sin(t * 22) * q); wing = [.16 + 1.05 * k + .3 * sin(t * 26) * q] * 2; gape = .12 + .5 * k
            R = Matrix.Rotation(yaw, 3, "Z"); feet = [(feet[i][0].lerp(loc + R @ V3(.40, s * .14, .05 + .05 * sin(t * 30 + s) * q), k), -1.35 * k, s * .25 * (1 - k) + yaw) for i, s in enumerate((1, -1))]
        self.body.location, self.body.rotation_euler = loc, rot; self.head.location = (.015, 0, .345); self.head.rotation_euler = head; self.beak.location = (.175, 0, -.045); self.beak.rotation_euler = (0, gape, 0)
        for p, s, a, f in zip(self.wings, (1, -1), wing, fb): p.location = (.0, s * .305, .205); p.rotation_euler = (s * a, f, 0)
        for p, (l, pi_, y) in zip(self.feet, feet): p.location = l; p.rotation_euler = (0, pi_, y)

class Ginger:
    """Run, run, as fast as you can. Loses an arm, loses the other one, loses a leg, and still keeps coming."""
    ANIMS = {"idle": (1.5, True), "walk": (.70, True), "hop": (.56, True), "attack": (.55, False), "butt": (.50, False), "hurt": (.26, False), "death": (.9, False)}
    STRIDE, SCALE, TEXTURE = 98, .93, 512
    def flat_(self, pts, r, thick=.15, seed=0): return paint(self.slab(pts, r, thick), "cookie", GINGER)
    def slab(self, pts, r, thick):
        """A thick, rounded cookie shape around a line of points in the Y-Z plane with radii r."""
        n = 26; P = [V3(0, y, z) for y, z in pts]; out = []
        for k in range(n):
            a = k * tau / n; d = V3(0, cos(a), sin(a)); best = max(((p + d * q).dot(d), i) for i, (p, q) in enumerate(zip(P, r))); out.append(P[best[1]] + d * r[best[1]])
        c = sum(out, V3(0, 0, 0)) / n; V, F = [], []
        for x, k in ((-.5, .82), (-.38, .96), (0, 1.0), (.38, .96), (.5, .82)): V += [V3(x * thick, 0, 0) + c + (p - c) * k for p in out]
        for j in range(4): F += [(j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i) for i in range(n)]
        return mesh_of(V + [V3(-.53 * thick, 0, 0) + c, V3(.53 * thick, 0, 0) + c], F + [(5 * n, (i + 1) % n, i) for i in range(n)] + [(5 * n + 1, 4 * n + i, 4 * n + (i + 1) % n) for i in range(n)])
    def icing(self, pts, w=.018, x=.080): return paint(tube([(x, y, z) for y, z in pts], [w] * len(pts), 6), "snow", ICING)
    def build(self):
        self.body = pivot("body"); self.head = pivot("head"); zig = lambda y0, z0, y1, z1, n=5, a=.018: [(y0 + (y1 - y0) * k / n + (z1 - z0) * (a if k % 2 else -a) * 4, z0 + (z1 - z0) * k / n + (y1 - y0) * (a if k % 2 else -a) * 4) for k in range(n + 1)]
        on(self.body, self.flat_([(0, -.12), (0, .16)], [.235, .215], .17)).name = "body"; on(self.body, *[paint(blob(.050, (.10, 0, z), (.8, 1, 1), 2, .03), "gel", c) for z, c in ((.17, (.45, .07, .06)), (.02, (.12, .34, .12)), (-.13, (.50, .34, .06)))])
        tie = V3(.105, 0, .30); on(self.body, *[paint(blob(.055, tie + V3(0, s * .062, 0), (.55, 1.1, .85), 2, .03), "silk", TEAL) for s in (1, -1)], paint(ball(.03, tie + V3(.012, 0, 0), n=1), "silk", TEAL))
        for s in (1, -1): on(self.body, paint(blob(.075, (.0, s * .185, .235), (.75, .8, 1), 2, .22, 4 + s), "cookie", (.27, .13, .055)), paint(blob(.085, (.0, s * .105, -.315), (.75, 1, .8), 2, .22, 6 + s), "cookie", (.27, .13, .055)))    # torn dough under the limbs
        on(self.head, self.flat_([(0, .22)], [.262], .18)).name = "head"; on(self.head, self.icing([(-.17, .37), (-.10, .425), (0, .445), (.10, .425), (.17, .37)], .018, .082))
        for s, r in ((1, .070), (-1, .054)): on(self.head, eyeball(r, (.075, s * .095, .255), (1, s * .1, .05), EYE.yellow)); on(self.head, self.icing([(s * .035, .325), (s * .16, .365)], .020, .102))
        on(self.head, paint(tube([(.088, -.135, .135), (.094, -.07, .095), (.094, .07, .095), (.088, .135, .135)], [.020, .034, .034, .020], 6), "flat", (.13, .035, .03))); on(self.head, *[paint(spike((.105, y, .125 - abs(y) * .1), (.1, 0, -1), .055, .020, n=5, rings=3), "snow", ICING) for y in (-.075, -.02, .035, .085)])
        bite = V3(.0, -.225, .385); on(self.head, *[paint(blob(.058, bite + V3(0, .040 * cos(a), .040 * sin(a)), (1.15, 1, 1), 2, .15, k), "cookie", (.20, .095, .04)) for k, a in enumerate((2.6, 3.9, 5.2))])                   # somebody took a bite
        self.arms, self.legs = [], []
        for s in (1, -1):
            a = pivot("arm"); self.arms.append(a); n = "left" if s > 0 else "right"; on(a, self.flat_([(0, 0), (s * .30, 0)], [.092, .108], .15)).name = "arm " + n; on(a, self.icing(zig(s * .25, -.095, s * .25, .095, 4, .05)))
            l = pivot("leg"); self.legs.append(l); on(l, self.flat_([(0, 0), (s * .03, -.27)], [.108, .125], .16)).name = "leg " + n; on(l, self.icing(zig(s * .03 - .11, -.24, s * .03 + .11, -.24, 4, .05), .018, .084))
    def pose(self, anim, t):
        w = t * tau; hip = V3(0, 0, .72 + .008 * sin(w)); rot = [0, .02 * sin(w), 0]; head = [.06 * sin(w), 0, 0]; arm = [(-.55 + .05 * sin(w), 0), (-.55 - .05 * sin(w), 0)]; leg = [0, 0]; lift = [0, 0]
        if anim == "walk":                                                   # stiff as a board: rocks from edge to edge
            q = sin(w); hip = V3(0, .05 * q, .72 + .035 * abs(cos(w))); rot = [-.14 * q, .10, .28 * cos(w)]; head = [.20 * sin(w - .5), .05, 0]; leg = [.62 * cos(w), -.62 * cos(w)]; lift = [.10 * max(0, -q), .10 * max(0, q)]; arm = [(.10 + .16 * q, -1.15), (.10 - .16 * q, -1.15)]
        if anim == "hop":                                                    # on the left leg, if you can call it that
            air = min(1, max(0, (t - .22) / .50)); h = .20 * 4 * air * (1 - air); hip = V3(0, .0, .72 + h - .03 * bump(t / .22)); q = sin(w - .6); rot = [-.13 + .06 * sin(w), .16 + .12 * sin(w - 1.2), .10 * sin(w)]; head = [.20 * q, .10 * q, 0]; leg = [.42 * cos(w), 0]; arm = [(.35 + .6 * sin(w - 1), -.5), (.35 + .6 * sin(w - 1), -.5)]
        if anim == "attack": a, b, c = part(t, 0, .36), part(t, .36, .52), part(t, .64, 1); k = 1 - c; rot[1] = (-.30 * a + .75 * b) * k; hip.x += (-.05 * a + .14 * b) * k; hip.z += .06 * bump((t - .3) / .3); arm = [(-.55 + (1.65 * a - .9 * b) * k, -1.45 * b * k)] * 2; head[1] = (-.2 * a + .3 * b) * k; leg = [-.25 * b * k, .30 * b * k]
        if anim == "butt": a, b, c = part(t, 0, .36), part(t, .36, .52), part(t, .64, 1); k = 1 - c; rot[1] = (-.45 * a + 1.25 * b) * k; hip.x += (-.08 * a + .16 * b) * k; hip.z += .10 * bump((t - .28) / .3); head[1] = (-.3 * a + .5 * b) * k; leg = [.30 * b * k, .1]
        if anim == "hurt": k = bump(t); rot[1] = -.38 * k; rot[2] = .3 * k; head[1] = -.3 * k; arm = [(-.55 + .9 * k, 0)] * 2
        R = Matrix.Rotation(rot[2], 3, "Z") @ Matrix.Rotation(rot[1], 3, "Y") @ Matrix.Rotation(rot[0], 3, "X"); low = V3(0, 0, -.30)
        self.body.location = hip; self.body.rotation_euler = R.to_euler(); self.head.location = hip + R @ V3(0, 0, .335); self.head.rotation_euler = (R @ Matrix.Rotation(head[0], 3, "X") @ Matrix.Rotation(head[1], 3, "Y")).to_euler()
        for i, s in enumerate((1, -1)): self.arms[i].location = hip + R @ V3(0, s * .235, .215); self.arms[i].rotation_euler = (R @ Matrix.Rotation(s * arm[i][1] * -1, 3, "Z") @ Matrix.Rotation(s * arm[i][0], 3, "X")).to_euler(); self.legs[i].location = hip + R @ V3(0, s * .115, -.315) + V3(0, 0, lift[i]); self.legs[i].rotation_euler = (rot[0] * .4, -leg[i], rot[2])
        if anim == "death":                                                  # that's the way the cookie crumbles
            def drop(o, start, land, r0, r1, a, b, h=.25): k = part(t, a, b); j = min(1, max(0, (t - a) / (b - a))); o.location = start.lerp(land, k) + V3(0, 0, h * 4 * j * (1 - j) * .6 + .06 * bump((t - b) / .15)); o.rotation_euler = [x + (y - x) * k for x, y in zip(r0, r1)]
            drop(self.head, V3(0, 0, 1.055), V3(.42, .10, .09), (0, 0, 0), (0, 1.5, .5), .05, .55, .55); drop(self.body, V3(0, 0, .72), V3(-.12, -.04, .09), (0, 0, 0), (0, 1.52, -.2), .16, .50, .10)
            for i, s in enumerate((1, -1)): drop(self.arms[i], V3(0, s * .235, .935), V3(.12, s * .52, .08), (-.55 * s, 0, 0), (0, 1.52, s * .7), .0 + .06 * i, .42 + .06 * i, .30); drop(self.legs[i], V3(0, s * .115, .405), V3(-.52, s * .24, .09), (0, 0, 0), (0, 1.52, s * .35), .05, .38, .16)

class Boney:
    """Got on the chair lift in 1987. Just got off."""
    ANIMS = {"idle": (1.3, True), "walk": (.66, True), "attack": (.50, False), "hurt": (.26, False), "death": (.85, False), "spawn": (1.1, False)}
    STRIDE, SCALE, TEXTURE = 108, .90, 512
    def build(self):
        B = STUFF.bone; self.hip = pivot("hip"); on(self.hip, paint(blob(.13, (0, 0, 0), (.75, 1.35, .72), 2, .10, 2), "bone", B)).name = "hip"; self.chest = pivot("chest"); on(self.chest, paint(tube([(-.03, 0, -.02), (-.05, 0, .16), (-.02, 0, .36)], [.042, .040, .045], 7), "bone", B)).name = "chest"
        for k in range(3): on(self.chest, paint(ring_of(.165 - .018 * (k == 2) - .010 * (k == 0), .027, .13 + .085 * k, .02, 14, .80), "bone", B))
        on(self.chest, paint(tube([(-.0, -.20, .385), (.02, 0, .40), (0, .20, .385)], [.032, .036, .032], 6), "bone", B)); on(self.chest, paint(ring_of(.105, .055, .43, .0), "cloth", RED)); on(self.chest, paint(tube([(-.09, .05, .43), (-.20, .08, .34), (-.24, .09, .16)], [.05, .055, .065], 7), "cloth", RED))
        self.head = pivot("head"); on(self.head, *skullhead(.225)); self.head.children[0].name = "head"
        hatty = wear("beanie", beanie(.228, TEAL, .115), .08); [setattr(o, "location", o.location + V3(-.012, 0, .028)) for o in hatty]; on(self.head, *hatty)
        self.arms, self.legs = [], []
        for s in (1, -1):
            n = "left" if s > 0 else "right"; a = limb([.24, .24], [(.042, .030, .036), (.034, .026, .030)], 7); a[0].name, a[1].name = "arm " + n, "hand " + n; [paint(o, "bone", B) for o in a]; on(a[1], *[paint(tube([(.24, 0, 0), (.32, y * .7, .01), (.37, y, -.02)], [.020, .017, .010], 5), "bone", B) for y in (-.045, 0, .045)]); self.arms.append(a)
            l = limb([.27, .27], [(.052, .036, .044), (.044, .034, .036)], 7); l[0].name, l[1].name = "leg " + n, "shin " + n; [paint(o, "bone", B) for o in l]; self.legs.append(l); f = pivot("boot"); on(f, paint(chunk((.27, .13, .12), (.05, 0, .06), bevel=.25, seed=2), "leather", NAVY), paint(tube([(-.02, 0, .08), (-.02, 0, .20)], [.075, .080], 8), "leather", NAVY), paint(ring_of(.082, .018, .16, -.02), "metal", MUST)); f.children[0].name = "boot " + n; self.legs[-1].append(f)
    def pose(self, anim, t):
        w = t * tau; hip = V3(0, 0, .60 + .010 * sin(w)); lean, twist, roll = .12, 0, 0; nod = [.0, .06 * sin(w), .15 * sin(w * 1)]; feet = [(V3(.03, s * .11, 0), 0) for s in (1, -1)]; hands = [V3(.16, s * .33, .62 + .015 * sin(w + s)) for s in (1, -1)]; pile = 0; rattle = 0
        if anim == "walk":                                                   # loose-hinged jog
            q = sin(w); hip = V3(0, .03 * q, .585 + .050 * abs(sin(w + .5))); lean = .26; twist = .30 * cos(w); roll = -.08 * q; nod = [.16 * sin(w), .10 * sin(2 * w), -.18 * cos(w)]
            for i, s in enumerate((1, -1)): ph = (t + (.0 if s > 0 else .5)) % 1; R = self.STRIDE / self.SCALE / 100 * .45; x = R * (.5 - ph / .45) if ph < .45 else R * (-.5 + ease((ph - .45) / .55)); lz = .20 * bump((ph - .45) / .55) if ph > .45 else 0; feet[i] = (V3(.04 + x, s * .10, lz), .55 * bump((ph - .45) / .45) if ph > .45 else 0)
            hands = [V3(.34 + .16 * cos(w) * -s, s * .24, .74 + .10 * sin(2 * w + s)) for s in (1, -1)]
        if anim == "attack":
            a, b, c = part(t, 0, .35), part(t, .35, .50), part(t, .62, 1); k = 1 - c; lean += (-.35 * a + .75 * b) * k; hip = hip + V3((-.05 * a + .13 * b) * k, 0, 0); nod[1] = (-.25 * a + .35 * b) * k
            for i, s in enumerate((1, -1)): hands[i] = hands[i].lerp(V3(-.05, s * .34, 1.20), a * k).lerp(V3(.58, s * .08, .62), b * k)
        if anim == "hurt": k = bump(t); lean -= .5 * k; nod[1] = -.4 * k; nod[2] = .5 * k; hands = [h + V3(-.10 * k, 0, .30 * k) for h in hands]
        if anim == "death": pile = part(t, .05, .75)
        if anim == "spawn": pile = 1 - part(t, .25, .90); rattle = .05 * bump(t / .45)
        R = Matrix.Rotation(twist, 3, "Z") @ Matrix.Rotation(lean, 3, "Y") @ Matrix.Rotation(roll, 3, "X"); nk = hip + R @ V3(-.01, 0, .53); jump = lambda p, k: V3(0, 0, .28 * bump(pile)) + V3(rattle * sin(t * 60 + k), rattle * cos(t * 53 + k * 2), rattle * abs(sin(t * 47 + k)))
        def put(o, l, r, l2, r2, k): o.location = V3(*l).lerp(V3(*l2), pile) + jump(o, k); q = Euler_(r).to_quaternion(); o.rotation_mode = "QUATERNION"; o.rotation_quaternion = q.slerp(Euler_(r2).to_quaternion(), pile)
        put(self.hip, hip, (roll, lean * .4, twist), (-.10, -.08, .10), (.9, .3, .6), 1); put(self.chest, hip + R @ V3(0, 0, .07), R.to_euler(), (-.12, .16, .15), (1.3, .5, 1.9), 2); put(self.head, nk + R @ V3(.03, 0, .10) + V3(0, 0, .13), (nod[0], lean * .3 + nod[1], nod[2] + twist * .4), (.10, -.02, .40), (.15, .12, .35), 3)
        for i, s in enumerate((1, -1)):
            sh = hip + R @ V3(0, s * .205, .455); g = hands[i]; d = g - sh; d = d if d.length < .465 else d.normalized() * .465; g = sh + d; back = V3(-.5, s * .8, -.4); dn = d.normalized(); back = (back - dn * back.dot(dn)).normalized(); e = sh.lerp(g, .5) + back * max(0, .24 ** 2 - (d.length / 2) ** 2) ** .5; J = [sh, e, g]
            P = [V3(.30, s * .02 + .08, .06), V3(.42, s * .20, .05), V3(.36, s * .42, .05)] if s > 0 else [V3(-.26, -.30, .06), V3(-.05, -.42, .05), V3(.18, -.40, .06)]; pose_limb(self.arms[i], [a.lerp(b, pile) + jump(None, 4 + i) for a, b in zip(J, P)])
            f, pt = feet[i]; F = Matrix.Rotation(pt, 3, "Y"); an = f + F @ V3(-.02, 0, .16); h = hip + Matrix.Rotation(twist, 3, "Z") @ V3(0, s * .10, -.03); d = an - h
            if d.length > .535: d = d.normalized() * .535
            dn = d.normalized(); fw = V3(1, 0, 0); fw = (fw - dn * fw.dot(dn)).normalized(); kn = h + d * .5 + fw * max(0, .27 ** 2 - (d.length / 2) ** 2) ** .5; J = [h, kn, h + d]
            P = [V3(-.40, .10, .06), V3(-.30, .34, .05), V3(-.04, .44, .05)] if s > 0 else [V3(.02, .06, .20), V3(-.20, -.12, .23), V3(-.42, -.22, .10)]; J2 = [a.lerp(b, pile) + jump(None, 6 + i) for a, b in zip(J, P)]; pose_limb(self.legs[i][:2], J2); b = self.legs[i][2]
            put(b, f + (h + d - an), (0, pt, 0), (.46, .02, .0) if s > 0 else (-.50, -.44, .05), (0, 0, .9) if s > 0 else (1.4, .2, -.8), 8 + i)
from mathutils import Euler as Euler_

CREATURES = {"frost_snowman": Snowman, "frost_skier": Skier, "frost_penguin": Penguin, "frost_ginger": Ginger, "frost_boney": Boney}
