# The black market's crew: Rigor Morty (the dealer), Sir Honksalot (attack goose), Stabby (robot vacuum), Wavy Gary (inflatable).
# They are puppets of their own (zcore/gear.lua), not zombies.
from math import sin, cos, pi, tau, atan2
ease = lambda t: t * t * (3 - 2 * t)
clamp = lambda t: min(1, max(0, t))
def part(t, a, b): return ease(clamp((t - a) / (b - a)))
def hump(t, a, b, c, d): return part(t, a, b) * (1 - part(t, c, d))

class Dealer:
    """A zombie who went straight: fedora, sunglasses, trench coat. Opens the coat to show what fell off the truck."""
    ANIMS = {"idle": (3.2, True), "show": (3.4, False), "nod": (1.2, False), "no": (1.1, False)}
    STRIDE, SCALE, TEXTURE = 60, 1.0, 1024
    def build(self):
        coat, dark, skin = (.30, .23, .13), (.19, .14, .085), SKIN.pale
        self.body, self.head = pivot("body"), pivot("head"); on = lambda p, o: (setattr(o, "parent", p), o)[1]; B, H = self.body, self.head
        for s in (1, -1): on(None, paint(blob(.14, (.06, s * .15, .07), (1.45, .9, .62), 2), "leather", (.15, .10, .08))); paint(tube([(0, s * .14, .10), (0, s * .14, .34)], [.105, .12], 9), "cloth", CLOTH.navy)
        on(B, paint(tube([(0, 0, .26), (0, 0, .44), (0, 0, .66), (0, 0, .78)], [.255, .255, .215, .15], 16), "cloth", (.40, .38, .33)))         # shirt
        back = tube([(-.02, 0, .13), (-.02, 0, .40), (-.02, 0, .68), (-.01, 0, .82)], [.37, .345, .30, .20], 20, cap=False); bm = bmesh.new(); bm.from_mesh(back.data)
        for v in bm.verts: v.co.y *= 1.05
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if (lambda c: c.x > .13 and abs(c.y) < .30)(f.calc_center_median())], context="FACES"); bm.to_mesh(back.data); bm.free()
        m = back.modifiers.new("s", "SOLIDIFY"); m.thickness = .035; bpy.context.view_layer.objects.active = back; bpy.ops.object.modifier_apply(modifier="s"); on(B, paint(back, "cloth", coat, stains=.35))
        on(B, paint(ring(.205, .062, (-.01, 0, .80), (0, .12, 0), 16, 7), "cloth", dark))
        on(B, paint(mesh([(.226, .035, .70), (.226, -.035, .70), (.272, .055, .46), (.272, -.055, .46), (.276, 0, .40)], [(0, 1, 3, 2), (2, 3, 4)]), "cloth", (.40, .07, .06)))          # tie
        self.flaps, self.arms = [], []
        for s in (1, -1):                                                    # the coat's front: two flaps on hinges at the sides, goods inside
            f = pivot(f"flap{s}", B); f.location = (.13, s * .305, 0); self.flaps.append(f)
            V = [(x, -s * y, z) for z, y0, bulge in ((.14, .31, .165), (.42, .285, .155), (.68, .225, .120), (.79, .16, .055)) for x, y in ((0, 0), (bulge * .85, y0 * .45), (bulge * 1.25, y0 * .92))]
            n = 3; F = [(r * n + c, r * n + c + 1, (r + 1) * n + c + 1, (r + 1) * n + c) for r in range(3) for c in range(2)]; o = mesh(V, F); m = o.modifiers.new("s", "SOLIDIFY"); m.thickness = .035; bpy.context.view_layer.objects.active = o; bpy.ops.object.modifier_apply(modifier="s"); on(f, paint(o, "cloth", coat, stains=.3))
            for k, z in enumerate((.60, .45, .30)):
                p = Vector(((.108, .118, .128)[k] - .045, -s * (.15 + .02 * (k % 2)), z)); c = ((.50, .36, .10), STUFF.silver, (.42, .08, .06))[k] if s > 0 else (STUFF.silver, (.16, .34, .30), (.50, .36, .10))[k]
                on(f, paint(lathe([(0, -.012), (.045, -.012), (.05, 0), (.045, .012), (0, .012)], 12), "silver" if c == STUFF.silver else "gold", c)); q = last_o(); q.location = p; q.rotation_euler = (0, pi / 2, 0); on(f, paint(tube([p + Vector((0, 0, .04)), p + Vector((-.004, 0, .085))], [.018, .018], 5), "leather", STUFF.leather))
            a = limb([.24, .22], [(.10, .10, .09), (.092, .088, .082)]); [paint(x, "cloth", coat) for x in a]; h = paint(blob(.088, (0, 0, 0), (1.1, 1, .9), 2), "skin", skin); self.arms.append((a, h, s))
        on(H, paint(blob(.335, (0, 0, .30), (.95, 1.05, 1.0), 4, .05, 3), "skin", skin, moles=6)); self.skull = last_o(); on(H, paint(blob(.20, (.17, 0, .13), (.85, 1.15, .75), 3, .04), "skin", (.38, .40, .27))); self.jaw = last_o()
        on(H, paint(blob(.070, (.345, .0, .235), (1, 1, .9), 2), "skin", (.36, .40, .27)))
        for s in (1, -1): on(H, paint(blob(.085, (-.02, s * .345, .27), (.6, .5, 1), 2), "skin", (.38, .40, .27)))
        on(H, paint(tube([(.332, -.10, .115), (.352, 0, .10), (.322, .12, .135)], [.016, .020, .016], 6), "flat", (.10, .06, .05)))              # a crooked smile
        on(H, paint(chunk((.03, .05, .045), (.350, .055, .098), bevel=.2), "gold", (.55, .36, .08)))                                                 # one gold tooth
        on(H, paint(tube([(.335, -.07, .112), (.46, -.12, .085)], [.012, .007], 5), "wood", (.42, .30, .15)))                                   # toothpick
        lens = []
        for s in (1, -1): lens.append(paint(blob(.112, (.292, s * .135, .335), (.42, 1.12, .80), 3, 0), "silk", (.050, .050, .070), sharp=180)); lens.append(paint(chunk((.02, .05, .016), (.340, s * .115 + .03, .372), (0, -.4, .2 * s), bevel=.2, wonk=0), "flat", (.62, .66, .72)))
        lens += [paint(tube([(.315, -.05, .36), (.325, 0, .368), (.315, .05, .36)], [.016] * 3, 6), "flat", (.05, .05, .06))] + [paint(tube([(.27, s * .25, .36), (.10, s * .345, .37), (-.02, s * .372, .36)], [.015] * 3, 6), "flat", (.05, .05, .06)) for s in (1, -1)]
        for o in lens: on(H, o); o["stuck"] = True
        topper = wear("fedora", hat(.36, color=(.17, .14, .16), band=(.40, .07, .06))); settle(topper, [self.skull], (-.03, .0, .62), (.05, -.10)); [on(H, o) for o in topper]
    def pose(self, anim, t):
        w = t * tau; sway = .022 * sin(w); br = 1 + .012 * sin(2 * w); hy = .10 * sin(w); hp = .03 * sin(2 * w + 1); open_ = 0; hands = 0; up = .012 * sin(2 * w); roll = .03 * sin(w + .6)
        if anim == "show":
            sway = up = roll = 0; hy = .55 * (hump(t, 0, .10, .13, .17) - hump(t, .15, .23, .26, .32)); br = 1
            open_ = hump(t, .28, .40, .82, .95); open_ += .07 * sin(clamp((t - .40) / .4) * tau * 2) * (1 - clamp((t - .40) / .4)) * (t > .40); hp = -.12 * hump(t, .30, .42, .80, .95) + .05 * sin(t * tau * 3) * hump(t, .45, .5, .75, .8); up = .03 * hump(t, .28, .36, .40, .5)
        if anim == "nod": sway = roll = hy = up = 0; hp = .26 * sin(t * tau * 2) * (1 - t) * (t > 0) if t < 1 else 0; hands = hump(t, .05, .3, .7, 1)
        if anim == "no": sway = roll = up = hp = 0; hy = .45 * sin(t * tau * 2) * (1 - t)
        self.body.location = (0, sway, up); self.body.rotation_euler = (roll * .5, 0, 0); self.body.scale = (1, 1, br)
        self.head.location = (.03, sway * 1.5, .77 + up * 1.4); self.head.rotation_euler = (roll, hp, hy)
        for f, s in zip(self.flaps, (1, -1)): f.rotation_euler = (0, 0, s * (.05 + 1.85 * open_))
        for a, h, s in self.arms:
            sh = Vector((-.01, s * .295 + sway, .68 + up)); o = open_
            low = Vector((.17, s * .33 + sway, .33 + up * .5)); wide = Vector((.34, s * .62, .50)); hand = low.lerp(wide, o)
            if hands and s > 0: hand = hand.lerp(Vector((.42, .30, .72)), hands)                                            # thumbs up
            d = (hand - sh); L = d.length; mid = sh.lerp(hand, .52) + Vector((-.09, s * .11, -.05)) * (1 - .6 * o); pose_limb(a, [sh, mid, hand]); h.location = hand + d.normalized() * .06; h.rotation_euler = (0, .4, 0)
def last_o(): return bpy.context.view_layer.objects.active

class Goose:
    """Sir Honksalot. Peace was never an option."""
    ANIMS = {"idle": (2.4, True), "walk": (.46, True), "attack": (.42, False), "honk": (.9, False)}
    STRIDE, SCALE, TEXTURE = 62, .92, 512
    def build(self):
        fe, sh, org = (.53, .52, .47), (.44, .42, .37), (.52, .24, .05); self.body = pivot("body"); on = lambda p, o: (setattr(o, "parent", p), o)[1]; B = self.body
        on(B, paint(blob(.27, (0, 0, 0), (1.42, .98, .92), 3, .04), "fur", fe)); on(B, paint(tube([(-.28, 0, .04), (-.45, 0, .13), (-.56, 0, .20)], [.15, .09, .02], 9), "fur", sh)); on(B, paint(blob(.17, (.24, 0, .05), (1, 1, 1), 2), "fur", fe))
        self.neck = limb([.20, .20, .17], [(.125, .10, .085), (.085, .078, .075), (.076, .078, .085)]); [paint(o, "fur", fe) for o in self.neck]
        self.head = pivot("head"); H = self.head; on(H, paint(blob(.125, (.03, 0, .02), (1.22, .92, .95), 3, .02), "fur", fe)); on(H, paint(tube([(.12, 0, .015), (.22, 0, .0), (.315, 0, -.012)], [.068, .055, .028], 9), "bone", org))
        self.jaw = pivot("jaw", H); self.jaw.location = (.10, 0, -.035); on(self.jaw, paint(tube([(.0, 0, .0), (.10, 0, -.004), (.185, 0, .0)], [.045, .040, .020], 8), "bone", (.42, .17, .04)))
        for s in (1, -1): on(H, paint(blob(.040, (.085, s * .096, .058), n=2, wonk=0), "flat", (.035, .03, .035))); on(H, paint(blob(.012, (.108, s * .122, .074), n=1, wonk=0), "flat", (.85, .85, .80))); on(H, paint(tube([(.145, s * .065, .118), (.05, s * .112, .096)], [.017, .014], 6), "hair", (.18, .15, .13)))
        self.wings = []
        for s in (1, -1):
            p = pivot(f"wing{s}", B); p.location = (.08, s * .215, .07); self.wings.append(p)
            on(p, paint(blob(.20, (-.16, s * .035, -.02), (1.45, .30, .86), 3, .04), "fur", sh)); on(p, paint(tube([(-.30, s * .04, .02), (-.47, s * .035, .05), (-.56, s * .03, .08)], [.10, .07, .015], 8), "fur", fe))
        self.legs = []
        for s in (1, -1): a = limb([.15, .14], [(.042, .038, .036), (.036, .034, .034)], 7); [paint(o, "bone", org) for o in a]; f = paint(mesh([(-.05, 0, .0), (.17, .10, 0), (.20, 0, 0), (.17, -.10, 0), (-.05, 0, .05), (.17, .10, .022), (.20, 0, .03), (.17, -.10, .022)], [(0, 1, 2), (0, 2, 3), (4, 6, 5), (4, 7, 6), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)]), "bone", org); self.legs.append((a, f, s))
        self.tie = [paint(ring(.093, .026, (0, 0, 0), n=14, m=6), "cloth", (.40, .06, .06))] + [paint(blob(.05, (.10, s * .05, -.005), (.6, 1.1, .85), 2), "cloth", (.40, .06, .06)) for s in (1, -1)]; self.scarf = pivot("tie"); [on(self.scarf, o) for o in self.tie]; [o.__setitem__("stuck", True) for o in self.tie]
        kn = [paint(rod_((0, -.02, 0), (0, .17, 0), .026), "wood", (.15, .09, .055)), paint(blade(), "silver", STUFF.silver)]; self.knife = pivot("knife", H); self.knife.location = (.265, 0, -.012); [on(self.knife, o) for o in kn]
    def pose(self, anim, t):
        w = t * tau; up, pitch, roll, yaw = .37, 0, 0, 0; reach = Vector((.27, 0, .52)); hp = .05 * sin(w); hy = .35 * sin(w) ** 3; gape = 0; flap = 0; x = 0
        if anim == "idle": up += .010 * sin(2 * w); reach.z += .018 * sin(2 * w + .7); flap = .10 * max(0, sin(w * 1 + 2)) ** 8
        if anim == "walk": up += .022 * abs(sin(w)) ; roll = .16 * sin(w); hy = -.08 * sin(w); hp = 0; reach.x += .05 * sin(2 * w + .5); reach.z -= .02 * cos(2 * w); yaw = .08 * sin(w)
        if anim == "attack": a, b, c = part(t, 0, .28), part(t, .28, .46), part(t, .60, 1); k = b * (1 - c); reach += Vector((-.14, 0, -.05)) * a * (1 - b) + Vector((.27, 0, -.27)) * k; pitch = -.18 * a * (1 - b) + .30 * k; x = -.05 * a * (1 - b) + .22 * k; flap = 1.0 * hump(t, .05, .3, .65, 1) + .2 * sin(t * 40) * hump(t, .2, .3, .6, .8); hy = 0; hp = .25 * k
        if anim == "honk": k = hump(t, .08, .28, .72, 1); reach += Vector((.03, 0, .13)) * k; hp = -.45 * k; gape = k * (.7 + .3 * sin(t * tau * 5)); flap = 1.15 * k + .28 * sin(t * tau * 6) * k; pitch = -.12 * k; hy = 0; up += .02 * k
        B = self.body; B.location = (x, 0, up); B.rotation_euler = (roll, pitch, yaw); bpy.context.view_layer.update(); M = B.matrix_world
        base = M @ Vector((.24, 0, .09)); top = Vector((x + reach.x + .02, roll * -.10, up + reach.z - .02)); L = [.20, .20, .17]
        side = Vector((1, 0, 0)); bow = .16 if anim != "attack" else .16 - .12 * hump(t, .28, .46, .6, 1)
        p1 = base.lerp(top, .34) + Vector((.055 + bow * .35, 0, -.01)); p2 = base.lerp(top, .70) + Vector((-bow * .35, 0, .0)); pose_limb(self.neck, [base, p1, p2, top], (1, 0, .2))
        self.head.location = top + Vector((.0, 0, .02)); self.head.rotation_euler = (0, hp, hy); self.jaw.rotation_euler = (0, .10 + .55 * gape, 0)
        d = (p2 - p1).normalized(); self.scarf.location = p1.lerp(p2, .18); self.scarf.rotation_euler = d.to_track_quat("Z", "Y").to_euler(); self.scarf.rotation_mode = "QUATERNION"; z = d; x_ = (Vector((1, 0, 0)) - z * z.x).normalized(); self.scarf.rotation_quaternion = Matrix((x_, z.cross(x_), z)).transposed().to_quaternion()
        for p, s in zip(self.wings, (1, -1)): p.rotation_euler = (s * (.10 + 1.15 * flap), .30 * flap, -s * .35 * flap)
        for a, f, s in self.legs:
            hip = M @ Vector((-.02, s * .10, -.16)); ph = (t + (.5 if s > 0 else 0)) % 1; sx = lift = 0
            if anim == "walk": R = self.STRIDE / self.SCALE / 100 * .58; sx = R * (.5 - ph / .58) if ph < .58 else R * (-.5 + ease((ph - .58) / .42)); lift = .10 * sin((ph - .58) / .42 * pi) if ph > .58 else 0
            foot = Vector((sx, s * .105, lift)); ank = foot + Vector((-.01, 0, .045)); pose_limb(a, [hip, hip.lerp(ank, .5) + Vector((-.045, 0, 0)), ank]); f.location = foot; f.rotation_euler = (0, .7 * lift / .1 * .6, s * .15)
def rod_(a, b, r): return tube([a, b], [r, r], 8)
def blade():
    V = [(x, -y, z) for x in (-.009, .009) for y, z in ((.02, -.035), (.24, -.035), (.33, .012), (.02, .035))]; return mesh(V, [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)])

class Stabby:
    """A robot vacuum with a kitchen knife taped on top. It has seen the dirt. It is not coming back."""
    ANIMS = {"idle": (2.0, True), "walk": (.5, True), "attack": (.5, False), "honk": (1.0, False)}
    STRIDE, SCALE, TEXTURE = 90, 1.0, 512
    def build(self):
        self.b = pivot("b"); on = lambda o, p=None: (setattr(o, "parent", p or self.b), o)[1]; self.eyes = []
        on(paint(lathe([(0, .045), (.37, .045), (.415, .075), (.42, .13), (.395, .185), (.33, .205), (0, .21)], 26), "metal", (.17, .20, .23))); on(paint(lathe([(.17, .206), (.175, .222), (.26, .220), (.265, .206)], 22), "metal", (.36, .38, .40)))
        o = on(paint(tube([(.425 * cos(a), .425 * sin(a), .115) for a in [-1.2 + 2.4 * k / 12 for k in range(13)]], [.045] * 13, 8), "leather", (.42, .10, .06)))
        on(paint(blob(.055, (-.23, 0, .205), (1, 1, .45), 2), "gel", (.20, .55, .18)))
        kz = .285; on(paint(tube([(-.10, 0, kz), (.17, 0, kz)], [.045, .042], 8), "wood", (.17, .10, .055))); [on(paint(blob(.016, (x, 0, kz + .042), n=1), "silver", STUFF.silver)) for x in (-.05, .10)]
        V = [(x, y, z) for y in (-.012, .012) for x, z in ((.16, kz - .055), (.60, kz - .055), (.80, kz + .02), (.72, kz + .055), (.16, kz + .06))]; on(paint(mesh(V, [(0, 1, 2, 3, 4), (9, 8, 7, 6, 5)] + [(i, i + 5, (i + 1) % 5 + 5, (i + 1) % 5) for i in range(5)]), "silver", STUFF.silver, blood=.5))
        for x in (-.05, .11): on(paint(tube([(x, -.16, .215), (x, -.075, .262), (x, -.05, .322), (x, .0, .338), (x, .05, .322), (x, .075, .262), (x, .16, .215)], [.028] * 7, 5), "cloth", (.40, .40, .37)))
        for s in (1, -1): e = pivot(f"eye{s}", self.b); e.location = (.20, s * .20, .275); self.eyes.append(e); on(paint(blob(.092, n=2, wonk=0), "bone", (.60, .59, .54)), e); on(paint(blob(.048, (.052, -s * .012, .028), n=2, wonk=0), "flat", (.03, .03, .04)), e)
        self.flag = pivot("flag", self.b); self.flag.location = (-.30, .12, .19); on(paint(tube([(0, 0, 0), (0, 0, .46)], [.014, .011], 6), "silver", STUFF.silver), self.flag); on(paint(mesh([(0, .0, .46), (0, .0, .28), (-.24, 0, .37), (0, .018, .46), (0, .018, .28), (-.24, .018, .37)], [(0, 1, 2), (5, 4, 3), (0, 3, 4, 1), (1, 4, 5, 2), (2, 5, 3, 0)]), "cloth", (.45, .10, .06)), self.flag)
        self.brush = []
        for s in (1, -1):
            p = pivot(f"brush{s}", self.b); p.location = (.30, s * .27, .035); self.brush.append(p)
            for k in range(4): a = k * tau / 4; on(paint(tube([(0, 0, 0), (.12 * cos(a), .12 * sin(a), -.018)], [.018, .010], 5), "hair", (.42, .30, .10)), p)
    def pose(self, anim, t):
        w = t * tau; x = z = pitch = roll = yaw = 0; ey = .10 * sin(w); ex = .25 * sin(w) ** 3; fl = .10 * sin(w * 2)
        if anim == "walk": z = .008 * sin(2 * w); pitch = .02 * sin(2 * w + 1); roll = .025 * sin(w); fl = .35 + .10 * sin(2 * w); ex = 0
        if anim == "attack": a, b, c = part(t, 0, .25), part(t, .25, .42), part(t, .55, 1); x = (-.12 * a + .52 * b) * (1 - c); pitch = (-.22 * a + .20 * b) * (1 - c); fl = .6 * b * (1 - c) - .3 * a * (1 - b); ey = -.3 * a * (1 - c)
        if anim == "honk": k = hump(t, .05, .2, .8, 1); yaw = tau * part(t, .1, .85); z = .10 * sin(clamp((t - .1) / .7) * pi); fl = .4 * sin(t * tau * 3) * k; ey = 0; ex = 0
        self.b.location = (x, 0, z); self.b.rotation_euler = (roll, pitch, yaw); self.flag.rotation_euler = (.05 * sin(w), -fl, 0)
        for e, s in zip(self.eyes, (1, -1)): e.rotation_euler = (0, ey * (1 if s > 0 else -1), ex + .12 * s * sin(2 * w if anim == "walk" else w))
        for p, s in zip(self.brush, (1, -1)): p.rotation_euler = (0, 0, s * t * tau * (2 if anim == "walk" else 1))

class Gary:
    """Wavy Gary, the inflatable zombie in front of the shop. Full of hot air, like the prices."""
    ANIMS = {"idle": (2.6, True), "honk": (1.6, False)}
    STRIDE, SCALE, TEXTURE = 0, 1.0, 1024
    def build(self):
        g, sh = (.25, .40, .13), (.30, .20, .10); n = 7
        paint(chunk((.86, .86, .52), (0, 0, .30), bevel=.12), "metal", (.36, .12, .07)); paint(lathe([(.34, 0), (.37, .02), (.37, .09), (.33, .10)], 18), "metal", IRON_).location = (0, 0, .54); paint(ring(.27, .03, (.435, 0, .30), (0, pi / 2, 0), 18, 6), "metal", STEEL_)
        for k in range(3): paint(chunk((.03, .05, .50), (.445, 0, .30), (k * pi / 3, 0, 0), bevel=.1), "metal", STEEL_)
        self.seg = limb([.42] * n, [(.30 - .006 * k, .32 - .008 * k, .295 - .006 * k) for k in range(n)], 14)
        for k, o in enumerate(self.seg): paint(o, "cloth", (CLOTH.denim if k < 2 else sh if k < 5 else g), stains=.2)
        self.arms = []
        for s in (1, -1): a = limb([.40, .40, .36], [(.15, .15, .135), (.135, .135, .12), (.12, .13, .09)], 10); paint(a[0], "cloth", sh); [paint(o, "cloth", g) for o in a[1:]]; fr = [paint(tube([(0, 0, 0), (.16, (k - 1) * .09, 0), (.28, (k - 1) * .13, .02)], [.05, .045, .015], 6), "cloth", g) for k in range(3)]; p = pivot(f"hand{s}"); [setattr(o, "parent", p) for o in fr]; self.arms.append((a, p, s))
        self.head = pivot("head"); H = self.head; on = lambda o: (setattr(o, "parent", H), o)[1]
        for s in (1, -1): on(eyeball(.125, (.205, s * .125, .02), (1, s * .1, .1), EYE.yellow))
        on(paint(blob(.16, (.225, 0, -.24), (.45, 1.05, .85), 3, .03), "flat", (.13, .04, .05))); [on(paint(chunk((.05, .07, .08), (.275, y, -.24 + z), bevel=.2), "bone", STUFF.tooth)) for y, z in ((-.07, .09), (.05, .10), (.0, -.09))]
        self.hair = []
        for k in range(5): p = pivot(f"hair{k}", H); p.location = (-.05 + .06 * (k % 2), (k - 2) * .10, .22); q = paint(tube([(0, 0, -.04), (0, (k - 2) * .02, .22), (-.02, (k - 2) * .05, .44)], [.055, .05, .012], 6), "cloth", (.36, .10, .06)); q.parent = p; self.hair.append(p)
    def spine(self, w, big):
        p = [Vector((0, 0, .56))]; ax, ay = 0, 0
        for k in range(7):
            f = (k + 1) / 7; ax = big * (.42 * sin(w - k * .75) + .20 * sin(2 * w - k * .9 + 1)) * f; ay = big * (.55 * sin(w + .9 - k * .70) + .16 * sin(3 * w - k * .8)) * f; d = Vector((sin(ax), sin(ay), cos(ax) * cos(ay))).normalized(); p.append(p[-1] + d * .42)
        return p
    def pose(self, anim, t):
        w = t * tau; big = 1
        if anim == "honk": k = hump(t, .0, .25, .5, 1); w = t * tau; big = 1 - .9 * hump(t, .02, .2, .35, .55) 
        p = self.spine(w, big)
        if anim == "honk": sq = 1 - .50 * hump(t, .02, .22, .30, .48) + .08 * sin(clamp((t - .45) / .4) * tau * 2) * (1 - clamp((t - .45) / .4)) * (t > .45); p = [Vector((q.x, q.y, .56 + (q.z - .56) * sq)) for q in p]
        pose_limb(self.seg, p, (1, 0, 0)); bpy.context.view_layer.update(); H = self.head; H.rotation_mode = "QUATERNION"
        z = (p[7] - p[6]).normalized(); x = (Vector((1, 0, 0)) - z * z.x).normalized(); y = z.cross(x); H.location = p[6].lerp(p[7], .62); H.rotation_quaternion = Matrix((x, y, z)).transposed().to_quaternion()
        for i, h in enumerate(self.hair): h.rotation_euler = (.5 * sin(w * 2 - .8 + i * .3), .45 * sin(w * 2 + i), 0)
        z5 = (p[5] - p[4]).normalized(); y5 = (Vector((0, 1, 0)) - z5 * z5.y).normalized()
        for a, hnd, s in self.arms:
            q = [p[4].lerp(p[5], .45) + y5 * s * .20]; ang = s * (1.15 + .75 * sin(w * 2 + s * .9))
            for k in range(3): ang2 = ang * (1 - .10 * k) + s * .55 * sin(w * 2 - k * 1.1 + s); L = (.40, .40, .36)[k]; q.append(q[-1] + Vector((.22 * sin(w + k + s), s * abs(sin(ang2)) * .95 + .001, cos(ang2))).normalized() * L)
            pose_limb(a, q, (1, 0, 0)); d = (q[3] - q[2]).normalized(); hnd.rotation_mode = "QUATERNION"; u = Vector((1, 0, .01)); u = (u - d * u.dot(d)).normalized(); hnd.location = q[3] - d * .03; hnd.rotation_quaternion = Matrix((d, u.cross(d), u)).transposed().to_quaternion()
IRON_, STEEL_ = (.17, .18, .20), (.34, .37, .40)
CREATURES = {"market_dealer": Dealer, "market_goose": Goose, "market_stabby": Stabby, "market_gary": Gary}
