"""The staff of the Carnevil. Seven bodies that only live there: a clown on stilts, a clown car and its tiny passengers, a mime,
a strongman, a balloon dog and a sad clown.   sh tools/bl.sh creaturekit art/creature_src/carnival.py [name] --preview art/previews/carnival"""
from math import sin, cos, pi
from mathutils import Euler

ease = lambda t: (lambda t: t * t * (3 - 2 * t))(max(0.0, min(1.0, t)))
bump = lambda t: sin(max(0.0, min(1.0, t)) * pi)
def on(par, o): o.parent = par; return o
def seat(name, head, bits, at, up, objs):
    """Put a hat on: bake loose pieces into place, lower it until it touches, then hang it on the head where it is."""
    for o in objs: o.data.transform(o.matrix_basis); o.matrix_basis = Matrix()
    settle(wear(name, objs), bits, at, up=up)
    for o in objs: M = o.matrix_world.copy(); o.parent = head; o.matrix_basis = head.matrix_world.inverted() @ M
    return objs
RED, CREAM, TEAL, PLUM, MUSTARD, INK, FACE = (.36, .075, .06), (.50, .45, .34), (.10, .27, .30), (.23, .11, .27), (.44, .29, .07), (.075, .075, .10), (.47, .46, .37)

def sleeve(o, a, b, n):                                                   # candy stripes along a limb
    paint(o, "cloth", a, stripes=(b, n), stains=.25); return o

class Biped:
    """Two legs, two arms, a big head. Subclasses set the measures in P, dress it in build() and may add to pose()."""
    ANIMS = {"idle": (1.6, True), "walk": (.72, True), "attack": (.55, False), "death": (.9, False)}
    STRIDE, SCALE, TEXTURE, LIE = 84, 1, 512, .30                          # LIE = how thick it is, lying on its back
    P = dict(hip=.40, hw=.105, sz=.33, sw=.215, sx=0, arm=(.20, .19), leg=(.18, .17), foot=.07, neck=.42, lean=.10, step=.34)
    def rig(self):
        self.root = pivot("root"); self.body = pivot("body", self.root); self.head = pivot("head", self.body)
    def limbs(self, arm, leg, ra=(.075, .070, .060), rl=(.095, .085, .070)):
        self.arms, self.legs = [], []
        for s in (1, -1):
            n = "left" if s > 0 else "right"
            a, l = limb(self.P["arm"], ra, 8), limb(self.P["leg"], rl, 8)
            for o, k in zip(a, ("upper arm ", "forearm ")): o.name = k + n; arm(o, s); on(self.root, o)
            for o, k in zip(l, ("thigh ", "shin ")): o.name = k + n; leg(o, s); on(self.root, o)
            self.arms.append(a); self.legs.append(l)
    def ends(self, glove, shoe, rg=.082, size=(.30, .17, .11)):
        self.hands, self.feet = [], []
        for s in (1, -1):
            h = pivot("hand"); on(self.root, h); self.hands.append(h)
            on(h, paint(blob(rg, (.02, 0, 0), (1.05, .95, .72), 2, .03), "leather" if glove[0] < .3 else "silk", glove))
            for i in (-1, 0, 1): on(h, paint(blob(rg * .42, (rg * 1.15, i * rg * .62, 0), (1.6, 1, .95), 2, .02), "leather" if glove[0] < .3 else "silk", glove))
            on(h, paint(blob(rg * .42, (rg * .35, -s * rg * .95, .01), (1.1, 1.3, .9), 2, .02), "leather" if glove[0] < .3 else "silk", glove))
            f = pivot("foot"); on(self.root, f); self.feet.append(f)
            on(f, paint(blob(.5, (size[0] * .30, 0, -.005), (size[0], size[1], size[2] * 1.1), 3, .02), "leather", shoe)); on(f, paint(chunk((size[0] * 1.02, size[1] * 1.04, .035), (size[0] * .30, 0, -size[2] * .5), bevel=.3), "leather", tuple(v * .45 for v in shoe)))
            on(f, paint(blob(size[1] * .5, (size[0] * .66, 0, .02), (1.0, 1.12, .85), 2, .02), "leather", tuple(min(1, v * 1.15) for v in shoe)))
    def clown_head(self, R, face=FACE, hair=RED, nose=(.55, .05, .05), look=EYE.yellow, tufts=True, mouth=True, brow=True, patch=True):
        """A painted zombie face: skull, googly eyes with coloured patches, a red nose, a wide grin."""
        c = Vector((0, 0, R * .86)); self.c, self.R = c, R; X = lambda y, z, k=.95: c.x + R * k * max(0, 1 - (y / R) ** 2 - ((z - c.z) / R) ** 2) ** .5
        self.X = X
        self.skull = on(self.head, paint(blob(R, c, (.95, 1.0, 1.02), 3, .035, 3), "skin", face, moles=5, stains=.12)); self.bits = [self.skull]
        for s, r in ((1, .30), (-1, .25)):
            y, z = s * R * .37, c.z + R * .22
            if patch: self.bits.append(on(self.head, paint(blob(R * .36, (X(y, z) - R * .10, y * 1.02, z + R * .03), (.42, .92, 1.25), 2, .03), "skin", TEAL if s > 0 else PLUM)))
            self.bits.append(on(self.head, eyeball(R * r, (X(y, z) + R * .01, y, z), (1, y * .5, .02), look)))
            if brow: self.bits.append(on(self.head, paint(tube([(X(y, z) + R * .10, y - R * .22, z + R * (.40 + .06 * s)), (X(y, z) + R * .15, y, z + R * .50), (X(y, z) + R * .06, y + R * .22, z + R * (.40 - .06 * s))], [R * .035, R * .055, R * .035], 6), "hair", INK)))
        self.bits.append(on(self.head, paint(blob(R * .20, (X(0, c.z - R * .10) + R * .12, 0, c.z - R * .10), n=3, wonk=.01), "gel", nose)))
        if mouth:
            z = c.z - R * .48; pts = [(X(y * R, z + R * .30 * abs(y) ** 1.6) + R * .02, y * R, z + R * .30 * abs(y) ** 1.6) for y in (-.62, -.42, -.2, 0, .2, .42, .62)]
            self.bits.append(on(self.head, paint(tube(pts, [R * .05, R * .13, R * .16, R * .17, R * .16, R * .13, R * .05], 8), "skin", (.40, .06, .06))))
            for i, y in enumerate((-.33, -.13, .08, .29)): self.bits.append(on(self.head, paint(chunk((R * .10, R * .15, R * (.13 + .03 * (i % 2))), (X(y * R, z) + R * .13, y * R, z + R * (.055 + .05 * abs(y))), bevel=.25, wonk=.1, seed=i), "bone", STUFF.tooth)))
        if tufts:
            for s in (1, -1):
                for i, (x, y, z, r) in enumerate(((-.12, 1.00, .10, .34), (-.38, .90, -.12, .31), (.10, .94, -.16, .24), (-.26, .96, .30, .25), (-.02, 1.20, -.04, .24))): self.bits.append(on(self.head, paint(blob(R * r, (c.x + x * R, s * y * R, c.z + z * R), n=2, wonk=.10, seed=i + 5), "fur", hair)))
    def ruff(self, r, z, col, par=None, n=11):
        """A pleated collar: one lumpy ring of cloth beads."""
        for i in range(n): a = i * math.tau / n; on(par or self.body, paint(blob(r * .33, (cos(a) * r, sin(a) * r, z + .012 * (-1) ** i), (1, 1, .62), 2, .04, i), "silk", col if i % 2 else tuple(v * .8 for v in col)))
    def buttons(self, xs, col, r=.045):
        for x, z in xs: on(self.body, paint(blob(r, (x, 0, z), (.7, 1, 1), 2, .03), "fur", col))

    # ------------------------------------------------------------------ moving
    def base(self, anim, t):
        """Everything a two-legged zombie does, as a dict that subclasses may change before place()."""
        P, w = self.P, t * math.tau; q = dict(at=[0, 0, P["hip"]], rot=[0, P["lean"], 0], head=[0, -.02, 0], root=[(0, 0, 0), [0, 0, 0]], hands=[], feet=[], knee=(.12, .02), elbow=(-.05, .06, -.07))
        reach = sum(P["arm"]); lift = -.10 * reach
        for i, s in enumerate((1, -1)):
            q["hands"].append([reach * .84, s * .02, lift + (.03 if i else -.02), 0, .1, 0]); q["feet"].append([0, s * (P["hw"] + .015), 0, 0])
        if anim == "idle":
            q["at"][2] += .012 * sin(w); q["head"][0] = .06 * sin(w); q["rot"][1] += .02 * sin(w + 1)
            for i, h in enumerate(q["hands"]): h[2] += .02 * sin(w + i * 2)
        if anim == "walk":
            R = self.STRIDE / self.SCALE / 100 * .60; q["at"][2] += .028 * sin(2 * w + .4); q["at"][1] = .030 * sin(w); q["rot"][0] = -.09 * sin(w); q["rot"][2] = .12 * cos(w); q["head"][0] = .11 * sin(w + .4); q["head"][1] = .05 * sin(2 * w)
            for i in (0, 1):
                ph = (t + .5 * i + .05) % 1; f = q["feet"][i]
                if ph < .60: f[0] = R * (.5 - ph / .60)
                else: k = (ph - .60) / .40; f[0] = R * (-.5 + ease(k)); f[2] = P["step"] * .5 * bump(k); f[3] = .45 * sin(k * math.tau) * -1
                q["hands"][i][2] += .05 * sin(w + i * pi); q["hands"][i][0] += .03 * cos(w + i * pi)
        if anim == "attack":                                              # arms back and up, then everything falls forward
            a, b, c = ease(t / .36), ease((t - .36) / .18), 1 - ease((t - .60) / .40)
            q["at"][0] = (-.06 * a + .24 * b) * c; q["at"][2] += (.03 * a - .07 * b) * c; q["rot"][1] += (-.26 * a + .62 * b) * c; q["head"][1] = (-.10 * a - .12 * b) * c
            for i, h in enumerate(q["hands"]): h[0] += (-.28 * a + .36 * b) * reach * c; h[2] += (.95 * a - 1.05 * b) * reach * c; h[4] += (-.9 * a + 1.1 * b) * c
            q["feet"][0][0] = .20 * b * c; q["feet"][1][0] = -.10 * b * c
        if anim == "death":                                               # over backwards, with a bounce
            k = ease(t / .52) ** 1.5; hop = .13 * bump((t - .50) / .30) * (t > .5); q["root"] = [(-.10 * k, 0, self.LIE * k + hop), [.10 * k, -(pi / 2) * k + .18 * bump((t - .50) / .30) * (t > .5), 0]]
            for i, h in enumerate(q["hands"]): s = 1 - 2 * i; h[0] += (-.55 * k) * reach; h[1] += s * (.55 * k + .1 * sin(t * 20) * (1 - t)) * reach; h[2] += (.55 * k + .25 * bump(t / .5)) * reach
            for i, f in enumerate(q["feet"]): f[0] += (.22 * bump(t / .55) + .10 * k) * (1.2 - i * .5); f[2] += .16 * bump(t / .6) + .06 * k * (1 - i); f[1] += (1 - 2 * i) * .06 * k; f[3] = -.5 * k
            q["head"][1] = .12 * k + .3 * bump(t / .4); q["at"][2] += .0
        return q
    def place(self, q):
        P = self.P; self.root.location, self.root.rotation_euler = q["root"]; self.body.location = q["at"]; self.body.rotation_euler = q["rot"]; self.head.location = (P["sx"], 0, P["neck"]); self.head.rotation_euler = q["head"]
        T = Matrix.LocRotScale(Vector(q["at"]), Euler(q["rot"]), None)
        for i, s in enumerate((1, -1)):
            sh = T @ Vector((P["sx"], s * P["sw"], P["sz"])); h = q["hands"][i]; hand = sh + Matrix.Rotation(q["rot"][2], 3, "Z") @ Vector(h[:3]); L = sum(P["arm"]); d = hand - sh
            if d.length > L * 1.02: hand = sh + d.normalized() * L * 1.02
            e = q["elbow"]; slack = max(0, L - (hand - sh).length) ** .5; elbow = sh.lerp(hand, .51) + Vector((e[0], s * e[1], e[2])) * (.5 + 2.2 * slack)
            pose_limb(self.arms[i], [sh, elbow, hand]); u = (hand - elbow).normalized(); self.hands[i].location = hand + u * .035; self.hands[i].rotation_euler = (h[3] * s, h[4] - math.asin(max(-1, min(1, u.z))), math.atan2(u.y, u.x) * .7 + h[5] * s)
            hip = T @ Vector((0, s * P["hw"], .02)); f = q["feet"][i]; ank = Vector((f[0] - .02, f[1], P["foot"] + f[2])); L = sum(P["leg"]); d = ank - hip; slack = max(0, L - d.length) ** .5
            knee = hip.lerp(ank, .5) + Vector((q["knee"][0], s * q["knee"][1], .02)) * (.35 + 2.4 * slack); pose_limb(self.legs[i], [hip, knee, ank]); self.feet[i].location = ank; self.feet[i].rotation_euler = (0, f[3], s * .16)
    def pose(self, anim, t): self.place(self.base(anim, t))

class Tiny(Biped):
    """One of the many who live in the car: nearly all head, red ball-hair, a dotted onesie."""
    ANIMS = {"idle": (.9, True), "walk": (.42, True), "attack": (.42, False), "spawn": (.75, False), "death": (.7, False)}
    STRIDE, SCALE, LIE = 58, .66, .37
    P = dict(hip=.27, hw=.09, sz=.24, sw=.17, sx=0, arm=(.15, .14), leg=(.11, .10), foot=.065, neck=.28, lean=.06, step=.40)
    def build(self):
        self.rig(); on(self.body, paint(blob(.215, (0, 0, .11), (.98, 1.0, 1.02), 3, .03), "cloth", MUSTARD, stripes=(RED, 1.6), stains=.2)); self.ruff(.165, .285, CREAM, n=9); self.buttons(((.205, .16), (.205, .04)), PLUM, .038)
        self.limbs(lambda o, s: sleeve(o, MUSTARD, RED, .9), lambda o, s: sleeve(o, MUSTARD, RED, .9), (.065, .060, .052), (.080, .075, .066)); self.ends(CREAM, RED, .070, (.28, .16, .11)); self.clown_head(.36, hair=TEAL)
        self.hat = seat("cone", self.head, self.bits, (-.02, .07, .6), (-.08, .22, 1), self.cone(.15, .30))
    def cone(self, r, h): return [paint(lathe([(r * 1.02, 0), (r, .012), (r * .55, h * .5), (.012, h)], 12), "cloth", PLUM, stripes=(MUSTARD, 1.2)), paint(blob(.050, (0, 0, h + .02), n=2, wonk=.08), "fur", RED)]
    def pose(self, anim, t):
        q = self.base(anim, t); w = t * math.tau
        if anim == "walk":                                                # arms up, running wildly
            for i, h in enumerate(q["hands"]): h[0] = .10 + .05 * sin(w * 2 + i); h[1] = (1 - 2 * i) * .10; h[2] = .20 + .05 * sin(w + i * pi)
            q["rot"][0] *= 1.8; q["head"][0] *= 1.6; q["at"][2] += .03 * abs(sin(w))
        if anim == "spawn":                                               # out of the car, one somersault, ta-daa
            k = min(1, t / .62); a = math.tau * ease(k); up = .62 * 4 * k * (1 - k) + .45 * (1 - k); mid = .42; q["root"] = [(-.35 * (1 - k) - mid * sin(a), 0, up + mid * (1 - cos(a))), [0, a, 0]]; d = ease((t - .62) / .12) * (1 - ease((t - .84) / .16))
            for i, h in enumerate(q["hands"]): h[1] += (1 - 2 * i) * .16 * d; h[2] += .26 * d; h[0] -= .10 * d
            for f in q["feet"]: f[2] += .10 * bump(k)
            q["at"][2] -= .06 * bump((t - .60) / .16)
        self.place(q)

class Stilts(Biped):
    """A thin clown far above the crowd, on two crooked poles in much too long trousers."""
    ANIMS = {"idle": (1.8, True), "walk": (.95, True), "attack": (.70, False), "death": (1.0, False)}
    STRIDE, SCALE = 150, .94
    P = dict(hip=1.22, hw=.12, sz=.40, sw=.17, sx=0, arm=(.23, .23), leg=(.62, .56), foot=.05, neck=.46, lean=.05, step=.36)
    def build(self):
        self.rig(); on(self.body, paint(lathe([(.02, -.07), (.15, -.05), (.185, .04), (.165, .18), (.15, .32), (.10, .42), (.02, .44)], 14), "cloth", TEAL, stripes=(CREAM, .1), stains=.2)); self.ruff(.150, .445, CREAM); self.buttons(((.165, .08), (.155, .20), (.145, .32)), RED, .036)
        for s in (1, -1): on(self.body, paint(tube([(.12, s * .10, .02), (.155, s * .10, .20), (.06, s * .11, .40), (-.10, s * .10, .36), (-.16, s * .07, .02)], [.018] * 5, 6), "leather", (.20, .10, .05)))
        self.arms, self.legs, self.hands, self.feet = [], [], [], []; self.limbs(lambda o, s: sleeve(o, TEAL, CREAM, 1.1), lambda o, s: None, (.062, .056, .050), (.075, .070, .064))
        for l in self.legs:
            for o in l: bpy.data.objects.remove(o)
        self.legs = []
        for s in (1, -1):                                                  # each leg is one stiff piece: trousers on top, the pole below
            L = 1.18; leg = pivot("leg"); on(self.root, leg); self.legs.append(leg)
            on(leg, paint(tube([(0, 0, -.02), (.012, 0, -.26), (-.008, 0, -.52), (.006, 0, -.78)], [.105, .100, .092, .112], 10), "cloth", RED if s > 0 else CREAM, stains=.3)); on(leg, paint(lathe([(.118, -.80), (.128, -.775), (.118, -.75)], 10), "cloth", MUSTARD))
            on(leg, paint(tube([(0, 0, -.74), (.012, .008 * s, -.98), (-.004, 0, -L)], [.036, .040, .044], 7), "wood", STUFF.wood)); on(leg, paint(chunk((.13, .10, .06), (.01, 0, -L + .01), bevel=.25), "leather", INK)); on(leg, paint(lathe([(.050, -.92), (.054, -.90), (.050, -.88)], 8), "metal", STUFF.iron))
            f = pivot("foot"); on(self.root, f); self.feet.append(f); on(f, paint(chunk((.10, .08, .035), (0, 0, 0), bevel=.3), "leather", INK))
        for s in (1, -1):
            h = pivot("hand"); on(self.root, h); self.hands.append(h); on(h, paint(blob(.072, (.02, 0, 0), (1.05, .95, .72), 2, .03), "silk", CREAM)); [on(h, paint(blob(.030, (.085, i * .046, 0), (1.9, 1, .95), 2, .02), "silk", CREAM)) for i in (-1, 0, 1)]
        self.clown_head(.30, hair=RED); self.hat = seat("bowler", self.head, self.bits, (-.02, -.01, .55), (-.10, -.12, 1), self.bowler(.205))
    def bowler(self, r): return [paint(lathe([(r * .97, .03), (r * .98, .0), (r * 1.30, .012), (r * 1.36, .030), (r * 1.28, .045), (r * 1.04, .032), (r * 1.02, .10), (r * .90, .19), (r * .52, .235), (.01, .245)], 14), "cloth", INK), paint(lathe([(r * 1.03, .042), (r * 1.045, .075), (r * 1.02, .105)], 14), "silk", RED), paint(blob(.050, (.02, r * 1.07, .115), (1, .6, 1), 2, .06), "fur", MUSTARD)]
    def pose(self, anim, t):
        P, w = self.P, t * math.tau; q = self.base(anim, t); s_ = 0
        for i, h in enumerate(q["hands"]): s = 1 - 2 * i; h[0], h[1], h[2] = .10, s * .36, .02 + .05 * sin(w + i * 2.2)      # arms out like a tightrope walker
        q["elbow"] = (-.02, .02, -.06)
        if anim == "walk": q["at"][2] = P["hip"] + .02 * sin(2 * w + .4); q["at"][1] = .07 * sin(w); q["rot"][0] = -.16 * sin(w); q["rot"][2] = .05 * cos(w); q["head"][0] = .16 * sin(w + .4); q["hands"][0][2] += .16 * sin(w); q["hands"][1][2] -= .16 * sin(w)
        if anim == "attack":                                              # folds down from above and swats
            a, b, c = ease(t / .36), ease((t - .36) / .16), 1 - ease((t - .60) / .40); q["rot"][1] = P["lean"] + (-.30 * a + 1.65 * b) * c; q["at"][0] = (-.05 * a + .10 * b) * c; q["at"][2] = P["hip"] - .06 * b * c; q["head"][1] = (-.2 * a - .75 * b) * c
            for i, h in enumerate(q["hands"]): s = 1 - 2 * i; h[0] += (-.10 * a + .30 * b) * c; h[1] -= s * .26 * b * c; h[2] += (.40 * a - .72 * b) * c
            q["feet"][0][0] = .12 * b * c; q["feet"][1][0] = -.12 * b * c
        if anim == "death":                                               # sways, and falls like a tree, face first
            k = ease((t - .22) / .44) ** 2; sway = .16 * sin(t / .22 * pi) * (t < .22); hop = .10 * bump((t - .66) / .22) * (t > .66); q["root"] = [(.10 * k, 0, .26 * k + hop), [0, -sway + (pi / 2 - .02) * k - .10 * bump((t - .66) / .22) * (t > .66), 0]]; q["feet"] = [[0, .135, 0, 0], [0, -.135, 0, 0]]; q["head"][1] = -.45 * k
            for i, h in enumerate(q["hands"]): s = 1 - 2 * i; a = t * 34 + i * pi; f = 1 - ease((t - .55) / .1); h[0], h[1], h[2] = .10 * cos(a) * f + .06, s * (.34 + .05 * k), .22 * sin(a) * f + .22 * (1 - f)
        L, F = self.legs, self.feet; self.arms_only(q)
        T = Matrix.LocRotScale(Vector(q["at"]), Euler((q["rot"][0], 0, q["rot"][2])), None)
        for i, s in enumerate((1, -1)):
            f = q["feet"][i]; hip = T @ Vector((0, s * P["hw"], .0)); a = Vector((f[0], f[1] + s * .02, .045 + f[2])); d = a - hip; L[i].rotation_mode = "QUATERNION"; L[i].location = hip; L[i].rotation_quaternion = Vector((0, 0, -1)).rotation_difference(d.normalized()); L[i].scale = (1, 1, d.length / 1.18); F[i].location = a - Vector((0, 0, .022)); F[i].rotation_euler = (0, f[3] * .3, 0)
    def arms_only(self, q):
        L, F = self.legs, self.feet; self.legs = [limbless] * 2; self.feet = [Dummy()] * 2
        try: self.place(q)
        finally: self.legs, self.feet = L, F

class Dummy: location = rotation_euler = None
limbless = []

class Mime(Biped):
    """White face, striped shirt, and the best invisible wall in the business."""
    ANIMS = {"idle": (2.2, True), "walk": (1.0, True), "attack": (.60, False), "special": (1.3, False), "death": (1.2, False)}
    STRIDE, SCALE, LIE = 74, .84, .42
    P = dict(hip=.43, hw=.095, sz=.36, sw=.195, sx=0, arm=(.21, .20), leg=(.19, .18), foot=.06, neck=.44, lean=.05, step=.26)
    def build(self):
        self.rig(); on(self.body, paint(lathe([(.02, -.06), (.150, -.05), (.180, .03)], 14), "cloth", INK))
        for i in range(6): z = .02 + i * .062; r = .182 - .004 * i - .010 * max(0, i - 3) ** 2; on(self.body, paint(lathe([(r * .98, z), (r * 1.02, z + .031), (r * .98 - .003 * i, z + .064)] + ([(.02, z + .07)] if i == 5 else []), 14), "cloth", CREAM if i % 2 == 0 else INK))
        for s in (1, -1): on(self.body, paint(tube([(.150, s * .10, .0), (.182, s * .095, .16), (.160, s * .095, .30), (.02, s * .10, .405), (-.150, s * .09, .28), (-.165, s * .07, .0)], [.017] * 6, 6), "leather", RED))
        self.limbs(lambda o, s: sleeve(o, CREAM, INK, 1.7), lambda o, s: paint(o, "cloth", INK), (.066, .060, .052), (.088, .078, .064)); self.ends(CREAM, INK, .085, (.26, .14, .09)); self.clown_head(.31, face=(.56, .55, .50), tufts=False, patch=False, look=((.92, .90, .62), (.30, .28, .20)), nose=(.50, .48, .43), mouth=False)
        X, R, c = self.X, self.R, self.c
        for s in (1, -1):                                                  # the painted diamond through each eye
            y = s * R * .37
            for z0, z1 in ((.50, .80), (-.06, -.36)): on(self.head, paint(tube([(X(y, c.z + R * (z0 + (z1 - z0) * k)) + .002, y, c.z + R * (z0 + (z1 - z0) * k)) for k in (0, .5, 1)], [R * .075, R * .05, R * .012], 6), "leather", INK))
        z = c.z - R * .50; on(self.head, paint(blob(R * .15, (X(0, z), 0, z), (.5, 1.25, .8), 2, .03), "skin", (.34, .05, .05)))
        for i in range(9): a = 1.35 + i * .43; self.bits.append(on(self.head, paint(blob(R * .24, (cos(a) * R * .84, sin(a) * R * .90, c.z + R * .22 - .02 * (i % 2)), (1, 1, 1.1), 2, .08, i), "hair", INK)))
        self.beret = seat("beret", self.head, self.bits, (-.02, -.02, .60), (-.14, -.26, 1), [paint(lathe([(.232, .022), (.238, .0), (.262, .0), (.318, .040), (.312, .085), (.22, .128), (.10, .146), (.012, .150)], 16), "cloth", (.30, .06, .06)), paint(tube([(0, 0, .140), (.012, 0, .190)], [.018, .013], 6), "cloth", (.30, .06, .06))])
    def pose(self, anim, t):
        q = self.base(anim, t); w = t * math.tau; q["elbow"] = (-.02, .10, -.10)
        flat = lambda h, i, x, y, z: h.__setitem__(slice(0, 6), [x, (1 - 2 * i) * y, z, 0, -1.25, 0])                                      # palms flat against the wall
        for i, h in enumerate(q["hands"]): flat(h, i, .31, .05, .0)
        if anim == "idle":                                                 # feels along it: up, across, down
            for i, h in enumerate(q["hands"]): p = w + i * pi; k = max(0, sin(p)); flat(h, i, .315 - .06 * k, .06 + .06 * cos(p), .05 + .16 * sin(p + .8))
            q["head"][2] = .22 * sin(w); q["at"][1] = .03 * sin(w)
        if anim == "walk":                                                 # leans in and pushes, hand over hand
            q["rot"][1] = .30; q["head"][1] = -.26; q["at"][0] = -.09
            for i, h in enumerate(q["hands"]): p = w + i * pi; k = max(0, sin(p)); flat(h, i, .34 - .08 * k, .04 + .02 * k, .03 + .09 * cos(p))
        if anim == "attack":
            a, b, c = ease(t / .36), ease((t - .36) / .14), 1 - ease((t - .62) / .38); q["rot"][1] = .05 + (-.22 * a + .55 * b) * c; q["at"][0] = (-.08 * a + .22 * b) * c
            for i, h in enumerate(q["hands"]): flat(h, i, .31 + (-.16 * a + .20 * b) * c, .05, .05 * a * c)
        if anim == "special":                                              # the wall is gone! hands to the cheeks, a long silent scream
            a = ease(t / .14) * (1 - ease((t - .86) / .14)); q["rot"][1] = .05 - .26 * a; q["head"][1] = -.12 * a; q["head"][2] = .20 * a * sin(t * 46) * (t > .2); q["at"][2] += .05 * bump(t / .16)
            for i, h in enumerate(q["hands"]): h[0] = .31 + (.17 - .31) * a; h[1] = (1 - 2 * i) * (.05 + .055 * a); h[2] = .27 * a; h[4] = -1.25 + .1 * a
        if anim == "death":                                                # clutches the heart, turns once, faints with style
            k = ease((t - .46) / .32) ** 1.5; hop = .08 * bump((t - .78) / .16) * (t > .78); turn = math.tau * ease((t - .06) / .40); q["root"] = [(-.10 * k, 0, self.LIE * k + hop), [0, -(pi / 2) * k, turn]]; q["head"][1] = -.35 * ease(t / .2) * (1 - k) + .20 * k; q["head"][0] = .25
            for i, h in enumerate(q["hands"]): p = ease(t / .14); h[:6] = [.31 - .17 * p, (1 - 2 * i) * (.05 - .11 * p), -.02 * p, 0, -1.25 + .2 * p, 0] if i else [.31 - .28 * p, .05 + .05 * p, .34 * p + .02 * sin(t * 25) * (1 - k), 0, -1.25 + .6 * p, 0]
            q["feet"][0][0] += .14 * k; q["feet"][0][2] += .10 * bump(t / .46 * 2 % 1) * (t < .46) + .05 * k
        self.place(q)

class Strongman(Biped):
    """All chest and moustache on two very small legs. Never puts the barbell down, he puts it in your face."""
    ANIMS = {"idle": (1.9, True), "walk": (1.0, True), "attack": (.70, False), "special": (1.15, False), "death": (1.1, False)}
    STRIDE, SCALE, TEXTURE = 88, 1.0, 512
    P = dict(hip=.46, hw=.15, sz=.62, sw=.40, sx=.02, arm=(.30, .29), leg=(.20, .19), foot=.07, neck=.76, lean=.03, step=.26)
    def build(self):
        skin = (.30, .36, .17); fur = (.42, .27, .09)
        self.rig(); torso = on(self.body, paint(blob(.40, (0, 0, .46), (.80, 1.10, .84), 3, .035, 2), "skin", skin, moles=4)); on(self.body, paint(blob(.27, (.02, 0, .10), (.88, 1.02, .82), 3, .03), "fur", fur, moles=9))
        self.chest = []
        for s in (1, -1): self.chest.append(on(self.body, paint(blob(.20, (.20, s * .165, .56), (.70, 1.0, .82), 3, .03), "skin", tuple(v * 1.06 for v in skin)))); on(self.body, paint(blob(.155, (.02, s * .385, .60), (1, 1, .95), 2, .03), "skin", skin))
        P = [(.30, .02, .12), (.34, -.03, .30), (.36, -.12, .48), (.30, -.21, .66), (.12, -.27, .81), (-.10, -.26, .80), (-.30, -.16, .60), (-.31, -.05, .34), (-.24, 0, .12)]
        P = [Vector(P[min(i // 4, 7)]).lerp(P[min(i // 4 + 1, 8)], (i % 4) / 4) for i in range(33)]; on(self.body, paint(tube([Vector(p) * 1.0 for p in drape(P, [torso, *self.chest], .018)], [.050] * 33, 7), "fur", fur, moles=9)); on(self.body, paint(lathe([(.268, .085), (.285, .115), (.285, .165), (.268, .195)], 16), "leather", (.20, .09, .05))); on(self.body, paint(chunk((.05, .17, .14), (.268, 0, .14), bevel=.3), "gold", STUFF.gold))
        self.limbs(lambda o, s: paint(o, "skin", skin, moles=2), lambda o, s: paint(o, "skin", skin), ((.125, .150, .100), (.105, .125, .080)), (.115, .105, .080)); self.ends(tuple(skin), (.20, .09, .05), .105, (.27, .17, .13))
        for o in self.legs: [setattr(x, "name", x.name) for x in o]
        self.clown_head(.27, face=skin, tufts=False, mouth=False, brow=True, patch=False, nose=(.34, .40, .20)); X, R, c = self.X, self.R, self.c
        for s in (1, -1):                                                  # the moustache
            pts = [(X(0, c.z - R * .34) + .02, s * .005, c.z - R * .34), (X(R * .3, c.z - R * .42) + .05, s * R * .34, c.z - R * .44), (X(R * .6, c.z - R * .3) + .06, s * R * .74, c.z - R * .30), (X(R * .8, c.z) + .05, s * R * .98, c.z - R * .02), (X(R * .8, c.z) + .02, s * R * .92, c.z + R * .18)]
            on(self.head, paint(tube(pts, [.050, .062, .046, .028, .012], 8), "hair", INK))
        on(self.head, paint(tube([(X(0, c.z - R * .62), -.05, c.z - R * .60), (X(0, c.z - R * .62) + .01, 0, c.z - R * .64), (X(0, c.z - R * .62), .05, c.z - R * .60)], [.02, .03, .02], 6), "skin", (.20, .07, .06)))
        self.curl = on(self.head, paint(tube([(.10, 0, c.z + R * .93), (.14, .03, c.z + R * 1.10), (.20, .02, c.z + R * 1.06), (.19, -.02, c.z + R * .96)], [.035, .032, .024, .012], 6), "hair", INK))
        self.bar = pivot("barbell", self.root); on(self.bar, paint(tube([(0, -.72, 0), (0, 0, 0), (0, .72, 0)], [.028] * 3, 8), "metal", STUFF.steel))
        for s in (1, -1): on(self.bar, paint(blob(.200, (0, s * .74, 0), n=3, wonk=.03, seed=2), "stone", (.13, .13, .15))); on(self.bar, paint(lathe([(.045, -.03), (.05, 0), (.045, .03)], 10), "gold", STUFF.gold)).matrix_basis = Matrix.LocRotScale(Vector((0, s * .52, 0)), Euler((pi / 2, 0, 0)), None)
    def pose(self, anim, t):
        q = self.base(anim, t); w = t * math.tau; P = self.P; q["elbow"] = (-.16, .10, -.06); size = 1
        bx, bz, tilt = .36, P["hip"] + .24, 0                              # where the bar is, in the body's world
        if anim == "idle": bz += .10 * ease(.5 + .5 * sin(w)); q["head"][2] = .12 * sin(w + 1)
        if anim == "walk": bz += .035 * sin(2 * w); tilt = .10 * sin(w); q["rot"][0] *= 1.5; q["at"][1] = .05 * sin(w)
        if anim == "attack":                                               # shoves it forward
            a, b, c = ease(t / .36), ease((t - .36) / .14), 1 - ease((t - .60) / .40); bx += (-.12 * a + .34 * b) * c; bz += (.16 * a + .02 * b) * c; q["rot"][1] += (-.18 * a + .42 * b) * c; q["at"][0] = (-.05 * a + .20 * b) * c
        gone = 0
        if anim == "special":                                              # up over the head, and away; then he has another one, of course
            a, b, c = ease(t / .42), ease((t - .50) / .12), ease((t - .78) / .22); up = a * (1 - c); bx = bx + (-.32 * a + .55 * b) * (1 - c); bz += (1.00 * a - .10 * b) * (1 - c); q["rot"][1] += (-.24 * a + .50 * b) * (1 - c); q["at"][2] += -.04 * bump(t / .3)
            gone = 1 if .57 < t < .80 else 0; size = .02 if gone else 1
        if anim == "death":                                                # drops it on his foot, hops, goes over
            k = ease((t - .42) / .34) ** 1.5; d = ease(t / .20) ** 2; roll = .5 * ease((t - .2) / .5); q["root"] = [(-.12 * k, 0, .36 * k + .07 * bump((t - .76) / .18) * (t > .76)), [0, -(pi / 2) * k, 0]]; q["feet"][0][2] += .20 * bump((t - .14) / .4); q["head"][1] = .10 * k
            for i, h in enumerate(q["hands"]): s = 1 - 2 * i; h[0] = .25 - .15 * k; h[1] = s * (.10 + .22 * k); h[2] = .10 + .28 * bump(t / .5) + .14 * k
            self.place(q); R = Matrix.LocRotScale(Vector(q["root"][0]), Euler(q["root"][1]), None).inverted() @ Matrix.LocRotScale(Vector((bx + .02 + roll, 0, bz + (.205 - bz) * d + .06 * bump((t - .2) / .12))), Euler((0, roll * 5, .10 * roll)), None); l, r, _ = R.decompose(); self.bar.location, self.bar.rotation_mode, self.bar.rotation_quaternion, self.bar.scale = l, "QUATERNION", r, (1, 1, 1); return
        T = Matrix.LocRotScale(Vector(q["at"]), Euler(q["rot"]), None); B = Vector((bx + q["at"][0], q["at"][1], bz)); turn = Euler((tilt, 0, q["rot"][2])).to_matrix()
        for i, s in enumerate((1, -1)): sh = T @ Vector((P["sx"], s * P["sw"], P["sz"])); g = B + turn @ Vector((-.075, s * .30, .0)); v = Matrix.Rotation(-q["rot"][2], 3, "Z") @ (g - sh); q["hands"][i] = [*v, 0, .0, 0]
        if gone:
            for i, h in enumerate(q["hands"]): h[2] -= .18
        self.place(q); self.bar.rotation_mode = "QUATERNION"; self.bar.location = B; self.bar.rotation_quaternion = turn.to_quaternion(); self.bar.scale = (size,) * 3

class Sad(Biped):
    """He has been holding it in for a very long time. A round clown full of confetti, with one limp balloon left."""
    ANIMS = {"idle": (2.4, True), "walk": (1.0, True), "attack": (.80, False), "death": (.5, False)}
    STRIDE, SCALE = 60, .86
    P = dict(hip=.36, hw=.13, sz=.42, sw=.33, sx=0, arm=(.20, .19), leg=(.15, .15), foot=.075, neck=.60, lean=.02, step=.22)
    def build(self):
        self.rig(); self.belly = pivot("belly", self.body); on(self.belly, paint(blob(.41, (.03, 0, .22), (.96, 1.0, .98), 4, .03, 2), "cloth", (.15, .20, .34), stripes=(PLUM, .8), stains=.35)); [on(self.belly, paint(blob(.052, (x, 0, z), (.7, 1, 1), 2, .04), "fur", MUSTARD)) for x, z in ((.41, .32), (.43, .18), (.385, .03))]
        self.ruff(.215, .615, (.40, .38, .32), n=12); self.limbs(lambda o, s: sleeve(o, (.15, .20, .34), PLUM, .9), lambda o, s: paint(o, "cloth", (.15, .20, .34), stains=.4), (.080, .076, .066), (.105, .100, .088)); self.ends(CREAM, (.24, .15, .07), .085, (.34, .19, .12))
        self.clown_head(.29, face=(.36, .42, .40), hair=(.13, .24, .33), nose=(.42, .08, .09), mouth=False, brow=False, look=((.80, .82, .52), (.30, .34, .22))); X, R, c = self.X, self.R, self.c
        z = c.z - R * .56; on(self.head, paint(tube([(X(y * R, z - R * .26 * abs(y) ** 1.5) + R * .02, y * R, z - R * .30 * abs(y) ** 1.5) for y in (-.5, -.3, 0, .3, .5)], [R * .05, R * .10, R * .12, R * .10, R * .05], 8), "skin", (.34, .06, .08)))
        for s in (1, -1):                                                  # sorry eyebrows, heavy lids, big tears
            y = s * R * .37; on(self.head, paint(tube([(X(y, c.z + R * .6) + .01, y - s * R * .20, c.z + R * .74), (X(y, c.z + R * .6) + .02, y + s * R * .26, c.z + R * .52)], [R * .06, R * .035], 6), "hair", (.10, .16, .22)))
            for k, r in ((-.16, .085), (-.42, .062)): on(self.head, paint(blob(R * r, (X(y * 1.1, c.z + R * k) + .004, y * 1.1, c.z + R * k), (.6, 1, 1.5), 2, .01), "gel", (.20, .42, .58)))
        self.flower = pivot("flower", self.head); self.flower.location = (.0, 0, c.z + R * 1.0); on(self.flower, paint(tube([(0, 0, -.02), (.02, .01, .10), (.08, .02, .15), (.14, .03, .11)], [.016, .015, .014, .012], 6), "cloth", (.14, .24, .10))); [on(self.flower, paint(blob(.036, (.155 + .02 * cos(a), .03 + .055 * cos(a), .085 + .055 * sin(a)), (.6, 1, 1), 2, .03), "silk", MUSTARD)) for a in [i * math.tau / 5 for i in range(5)]]; on(self.flower, paint(blob(.030, (.172, .03, .085), n=2), "fur", RED))
        self.balloon = pivot("balloon", self.root); on(self.balloon, paint(tube([(0, 0, 0), (.0, .005, .20), (.01, 0, .34)], [.007] * 3, 5), "leather", (.3, .28, .24))); on(self.balloon, paint(blob(.115, (.055, 0, .36), (1.05, .92, .80), 3, .05, 3), "skin", (.42, .10, .12))); on(self.balloon, paint(spike((.0, 0, .335), (-.4, 0, -1), .06, .025), "skin", (.36, .08, .10)))
    def pose(self, anim, t):
        q = self.base(anim, t); w = t * math.tau; swell = 1 + .015 * sin(w); droop = .10 * sin(w * 2); q["head"][1] = .20 + .03 * sin(w); q["elbow"] = (-.06, .08, -.05)
        for i, h in enumerate(q["hands"]): s = 1 - 2 * i; h[0], h[1], h[2] = .20, s * .16, -.20 if i else -.06
        if anim == "idle": sob = max(0, sin(w * 3)) * (t > .5); q["at"][2] += .02 * sob; q["head"][1] += .10 * sob; q["hands"][0][2] += .02 * sob
        if anim == "walk": q["rot"][0] *= 1.9; q["at"][1] = .05 * sin(w); q["hands"][0][2] += .03 * sin(2 * w); q["hands"][1][0] += .06 * sin(w)
        if anim == "attack": a = ease(t / .7); swell = 1 + .20 * a + .03 * sin(t * 60) * a; q["at"][2] += .05 * a; q["head"][1] = .20 - .50 * a; q["hands"][1][1] -= .10 * a; q["hands"][0][1] += .12 * a; q["hands"][1][2] += .16 * a
        if anim == "death": a = ease(t); q["root"] = [(0, 0, 0), [0, 0, 0]]; q["at"] = [0, 0, self.P["hip"]]; q["feet"] = [[0, .145, 0, 0], [0, -.145, 0, 0]]; q["rot"] = [0, .02, 0]; swell = 1 + .30 * a; q["head"] = [0, .2 - .6 * a, 0]
        self.place(q); self.belly.scale = (swell,) * 3; self.belly.location = (-.02 * (swell - 1), 0, -.10 * (swell - 1)); self.flower.rotation_euler = (droop * .5, droop + .1, 0)
        self.balloon.location = self.hands[0].location + Vector((.04, .0, .03)); self.balloon.rotation_euler = (.25 + .10 * sin(w + 1), .20 + .12 * sin(w), 0)

class Dog:
    """A balloon animal somebody forgot. Squeaks when it walks, bites when it can, and hates needles."""
    ANIMS = {"idle": (1.0, True), "walk": (.46, True), "attack": (.50, False), "death": (1.3, False)}
    STRIDE, SCALE = 92, .82
    def build(self):
        A, B, D = (.42, .09, .25), (.50, .13, .31), (.30, .06, .18); self.root = pivot("root"); self.body, self.head, self.tail = pivot("body", self.root), pivot("head", self.root), pivot("tail", self.root)
        def bal(par, a, b, r, col=A, k=1.0):                                # one balloon section, thinner at both ends
            a, b = Vector(a), Vector(b); P = [a.lerp(b, u) for u in (0, .06, .20, .5, .80, .94, 1)]; o = on(par, paint(tube(P, [r * .30, r * .66, r * .94, r * k, r * .94, r * .66, r * .30], 11), "gel", col)); return o
        knot = lambda par, p, r=.06: on(par, paint(blob(r, p, n=2, wonk=.05), "gel", D))
        bal(self.body, (-.40, 0, 0), (.36, 0, .02), .165); knot(self.body, (.37, 0, .02), .075); knot(self.body, (-.41, 0, 0), .075)
        bal(self.head, (-.02, 0, -.02), (.05, 0, .30), .12); knot(self.head, (.05, 0, .32), .075); bal(self.head, (.05, 0, .34), (.50, 0, .36), .135, B)
        for s in (1, -1): bal(self.head, (.03, s * .05, .36), (-.12, s * .15, .72), .095)
        on(self.head, paint(blob(.055, (.515, 0, .37), n=2), "gel", INK)); self.eyes = [on(self.head, eyeball(r, (.20, s * .088, .455), (1, s * .35, .35), EYE.yellow)) for s, r in ((1, .088), (-1, .074))]
        for i, y in enumerate((-.07, -.025, .02, .065)): on(self.head, paint(spike((.40 + .02 * (i in (1, 2)), y, .262), (.1, 0, -1), .085, .024, n=6), "bone", STUFF.tooth))
        on(self.head, paint(tube([(.30, -.105, .285), (.42, -.095, .265), (.475, 0, .262), (.42, .095, .265), (.30, .105, .285)], [.014, .020, .022, .020, .014], 6), "gel", (.20, .03, .10)))
        bal(self.tail, (0, 0, 0), (-.14, 0, .34), .085); on(self.tail, paint(blob(.105, (-.165, 0, .43), n=3, wonk=.03), "gel", B))
        self.legs = []
        for x in (.34, -.38):
            for s in (1, -1): p = pivot("leg", self.root); self.legs.append((p, x, s)); bal(p, (0, 0, .0), (0, 0, -.40), .105, B if x > 0 else A, 1.02); on(p, paint(blob(.070, (.015, 0, -.41), (1.2, 1, .7), 2, .03), "gel", D))
    def pose(self, anim, t):
        w = t * math.tau; up, pitch, sq, x, hp, hz, tl = .50, 0, 1, 0, 0, 0, .10 * sin(w * 2); swing = [0] * 4; L = 1.0; root = [(0, 0, 0), (0, 0, 0), 1.0]
        if anim == "idle": up += .012 * sin(w); hp = .06 * sin(w); tl = .30 * sin(w * 2)
        if anim == "walk": up += .10 * abs(sin(w)) ; pitch = .16 * cos(w); sq = 1 + .06 * sin(2 * w); swing = [.75 * sin(w + (0 if i < 2 else 2.4) + (.35 if i % 2 else 0)) for i in range(4)]; hp = -.14 * cos(w + .5); tl = .35 * sin(w * 2)
        if anim == "attack":
            a, b, c = ease(t / .36), ease((t - .36) / .16), 1 - ease((t - .60) / .40); x = (-.14 * a + .50 * b) * c; up += (-.07 * a + .26 * bump((t - .36) / .34)) ; pitch = (.18 * a - .42 * b) * c; hp = (-.35 * a + .55 * b) * c; swing = [(-.4 * a + 1.3 * b) * c * (1 if i < 2 else -.7) for i in range(4)]; sq = 1 - .10 * a * c + .10 * b * c
        if anim == "death":                                               # pffffft: around the block, getting smaller all the time
            k = ease(t / .94); a = k * 3.2 * math.tau; r = .55 * bump(min(1, t * 1.15)) + .05; root = [(r * sin(a), r * (1 - cos(a)) * .8, 1.35 * bump(t) ** .8 + .05 * (1 - t)), (a * 1.3, a * .7, a), 1 - .86 * k]; swing = [.6 * sin(t * 40 + i) for i in range(4)]; tl = sin(t * 50)
        self.root.location, self.root.rotation_euler, s = root; self.root.scale = (s,) * 3; T = Matrix.LocRotScale(Vector((x, 0, up)), Euler((0, pitch, 0)), None)
        self.body.location = (x, 0, up); self.body.rotation_euler = (0, pitch, 0); self.body.scale = (sq, 1, 1)
        self.head.location = T @ Vector((.38 * sq, 0, .05)); self.head.rotation_euler = (.10 * sin(w) if anim == "walk" else 0, hp + pitch * .4, 0); self.tail.location = T @ Vector((-.43 * sq, 0, .05)); self.tail.rotation_euler = (tl, pitch, 0)
        for (p, lx, sd), a in zip(self.legs, swing): h = T @ Vector((lx * sq, sd * .125, -.03)); p.location = h; p.rotation_euler = (sd * -.10, -a, 0); p.scale = (1, 1, max(.55, min(1.12, (h.z / max(.6, cos(a)) if anim != "death" else .47) / .47)))

class Car:
    """A bubble car that is nearly all mouth. Nobody knows how many are in there, not even the driver."""
    ANIMS = {"idle": (.5, True), "walk": (.70, True), "attack": (.60, False), "special": (.90, False), "death": (1.1, False)}
    STRIDE, SCALE, TEXTURE = 138, .92, 1024
    def build(self):
        red, teal, dark = (.40, .085, .06), (.10, .30, .33), (.10, .10, .12); self.root = pivot("root"); self.body = pivot("body", self.root); self.hood = pivot("hood", self.body); self.door = pivot("door", self.body); self.driver = pivot("driver", self.body)
        shell = on(self.body, paint(blob(.5, (-.10, 0, .42), (1.40, 1.06, .74), 4, .015), "metal", teal)); on(self.body, paint(blob(.5, (-.16, 0, .62), (.98, .94, .74), 3, .01), "metal", red))
        for s in (1, -1): on(self.body, paint(blob(.5, (-.14, s * .335, .72), (.56, .32, .36), 2, .01), "gel", (.05, .085, .11)))
        on(self.body, paint(blob(.5, (.20, 0, .72), (.38, .66, .40), 2, .01), "gel", (.05, .085, .11))); on(self.body, paint(blob(.5, (-.55, 0, .72), (.30, .60, .32), 2, .01), "gel", (.05, .085, .11)))
        for i in range(6): a = i * math.tau / 6 + .3; on(self.body, paint(blob(.075, (-.16 + cos(a) * .30, sin(a) * .30, .90 - .02 * abs(sin(a))), (1, 1, .35), 2, .02), "silk", CREAM))
        hatch = on(self.body, paint(lathe([(.150, .0), (.205, .012), (.215, .035), (.19, .055), (.150, .05)], 14), "metal", dark)); hatch.location = (-.14, 0, .955)
        # the mouth: lower jaw on the body, the hood is the upper jaw
        on(self.body, paint(blob(.5, (.44, 0, .30), (.52, .86, .30), 3, .01), "skin", (.26, .05, .05))); on(self.body, paint(tube([(.34, -.44, .27), (.58, -.34, .24), (.70, 0, .23), (.58, .34, .24), (.34, .44, .27)], [.050, .062, .066, .062, .050], 9), "silver", STUFF.silver))
        for i in range(6): a = -1.05 + i * .42; on(self.body, paint(spike((.40 + .235 * cos(a), .38 * sin(a), .28), (.12 * cos(a), .1 * sin(a), 1), .13 + .03 * (i % 2), .045, n=6), "bone", STUFF.tooth))
        self.hood.location = (.12, 0, .50); on(self.hood, paint(blob(.5, (.30, 0, .03), (.66, .90, .34), 3, .01), "metal", red)); on(self.hood, paint(blob(.105, (.655, 0, .065), n=3, wonk=.01), "gel", (.55, .06, .05)))
        for i in range(7): a = -1.1 + i * .366; on(self.hood, paint(spike((.32 + .235 * cos(a), .37 * sin(a), -.03), (.10 * cos(a), .08 * sin(a), -1), .12 + .03 * ((i + 1) % 2), .042, n=6), "bone", STUFF.tooth))
        for s, r in ((1, .165), (-1, .140)): on(self.hood, paint(lathe([(r * 1.10, -.06), (r * 1.20, 0), (r * 1.08, .04)], 14), "silver", STUFF.silver)).matrix_basis = Matrix.LocRotScale(Vector((.36, s * .235, .235)), Euler((0, 1.35, 0)), None); on(self.hood, eyeball(r, (.37, s * .235, .24), (1, s * .12, .10), EYE.yellow))
        # the door and the one who lives in the hatch
        self.door.location = (.16, -.480, .42); on(self.door, paint(chunk((.42, .06, .40), (-.21, -.012, .0), bevel=.25, wonk=.02), "metal", red)); on(self.door, paint(blob(.028, (-.36, -.055, .06), (1.8, .8, 1), 2, .01), "gold", STUFF.gold)); on(self.door, paint(blob(.085, (-.20, -.045, -.02), (1, .22, 1), 2, .02), "silk", CREAM)); on(self.body, paint(chunk((.36, .05, .34), (-.05, -.475, .42), bevel=.2), "leather", (.03, .025, .035)))
        self.driver.location = (-.14, 0, .93); on(self.driver, paint(tube([(0, 0, -.10), (0, 0, .10)], [.105, .10], 9), "cloth", MUSTARD, stripes=(PLUM, 1)))
        self.head = pivot("clown", self.driver); self.head.location = (0, 0, .10); Biped.clown_head(self, .20, hair=(.42, .22, .05)); self.hat = seat("tiny topper", self.head, self.bits, (-.15, .02, 1.40), (-.05, .16, 1), [paint(lathe([(.084, .03), (.086, .0), (.128, .004), (.133, .016), (.092, .026), (.088, .12), (.097, .15), (.01, .155)], 12), "cloth", PLUM), paint(lathe([(.0905, .030), (.094, .045), (.0900, .060)], 12), "silk", MUSTARD)])
        self.wheels = []
        for x in (.36, -.52):
            for s in (1, -1):
                p = pivot("wheel", self.root); self.wheels.append((p, x, s)); tyre = on(p, paint(lathe([(.10, -.085), (.195, -.080), (.225, -.045), (.225, .045), (.195, .080), (.10, .085)], 16), "leather", (.07, .065, .075))); cap = on(p, paint(lathe([(.02, .10), (.10, .092), (.125, .075)], 12), "silver", STUFF.silver)); bolt = [on(p, paint(blob(.030, (.075 * cos(a), .095 * s, .075 * sin(a)), n=2), "silk", c)) for a, c in ((0, RED), (2.1, MUSTARD), (4.2, CREAM))]
                for o in (tyre, cap): o.rotation_euler = (-pi / 2 * s, 0, 0)
        self.key = pivot("key", self.body); self.key.location = (-.80, 0, .50); on(self.key, paint(tube([(.10, 0, 0), (-.14, 0, 0)], [.024, .024], 7), "gold", STUFF.gold)); [on(self.key, paint(blob(.095, (-.17, s * .085, 0), (.35, 1, .8), 2, .02), "gold", STUFF.gold)) for s in (1, -1)]
    def pose(self, anim, t):
        w = t * math.tau; z, pitch, roll, sq, gape, door, drv, x, spin, key = 0, 0, 0, 1, .05, 0, 0, 0, 0, 0; wob = 0
        if anim == "idle": sq = 1 + .012 * sin(2 * w); roll = .012 * sin(w); gape = .06 + .02 * sin(w); key = w
        if anim == "walk": z = .05 * abs(sin(w)); pitch = .05 * sin(2 * w); roll = .06 * sin(w); sq = 1 + .035 * sin(2 * w + 1); gape = .10 + .08 * sin(2 * w); spin = w; drv = .03 * sin(2 * w); key = w; wob = .16 * sin(w)
        if anim == "attack":
            a, b, c = ease(t / .36), ease((t - .36) / .14), 1 - ease((t - .60) / .40); x = (-.18 * a + .50 * b) * c; pitch = (.05 * a - .16 * b) * c; gape = .05 + (.95 * a * (1 - b) + .02 * b) * 1; z = .10 * bump((t - .36) / .3); sq = 1 + .05 * a * c; wob = .2 * a * c; spin = (-.6 * a + 1.6 * b) * c
        if anim == "special":                                              # squashes itself, and out comes another one
            a = ease(t / .18); b = ease((t - .26) / .10); c = ease((t - .74) / .26); sq = 1 - .16 * a * (1 - b) + .12 * bump((t - .26) / .30); door = 1.95 * b * (1 - c) + .12 * sin(t * 40) * (.3 < t < .6); roll = -.10 * bump((t - .24) / .3); gape = .05 + .25 * bump((t - .2) / .5); drv = .07 * bump((t - .26) / .3); wob = .3 * bump(t)
        fall = 0
        if anim == "death": fall = ease((t - .30) / .25); sh = (t < .32) * sin(t * 90) * .03; z = .22 * bump(t / .32) * .5 + sh - .13 * fall + .05 * bump((t - .55) / .2) * (t > .55); roll = sh * 2; pitch = .10 * fall; gape = .05 + .9 * ease(t / .3) - .55 * fall; door = 2.2 * fall; drv = .10 * bump(t / .4) - .10 * fall; sq = 1 + .10 * bump(t / .3) - .10 * fall; wob = .5 * fall
        W = Matrix.LocRotScale(Vector((x, 0, z)), Euler((roll, pitch, 0)), None); wide = 1 / max(.5, sq) ** .5; self.root.location = (x, 0, 0); self.body.location = (0, 0, z); self.body.rotation_euler = (roll, pitch, 0)
        self.body.scale = (1, 1, 1); self.hood.rotation_euler = (0, -gape * .75, 0); self.door.rotation_euler = (0, 0, door); self.driver.location = (-.14, 0, .93 + drv + (sq - 1) * .8); self.head.rotation_euler = (wob, .06, wob * .6); self.key.rotation_euler = (key, 0, 0); self.body.location.z += (sq - 1) * .5
        for i, (p, lx, s) in enumerate(self.wheels):
            p.rotation_mode = "XYZ"; k = fall; far = [(.95, .62), (.80, -.75), (-1.05, .60), (-.95, -.70)][i]; hop = .55 * bump((t - .28) / .45) if anim == "death" and t > .28 else 0; u = ease((t - .28) / .5) if anim == "death" else 0
            p.location = (lx + (far[0] - lx) * u, s * .47 + (far[1] - s * .47) * u, .225 + hop - .13 * ease((t - .6) / .16) * (anim == "death")); p.rotation_euler = (s * 1.35 * ease((t - .56) / .2) * (anim == "death"), spin + u * 5, 0)

CREATURES = {"carnival_stilts": Stilts, "carnival_car": Car, "carnival_tiny": Tiny, "carnival_mime": Mime, "carnival_strongman": Strongman, "carnival_dog": Dog, "carnival_sad": Sad}
