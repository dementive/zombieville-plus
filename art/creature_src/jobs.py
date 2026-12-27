"""Pack "jobs": Granny Mabel's cats. Small, round, extremely unimpressed.   sh tools/bl.sh creaturekit art/creature_src/jobs.py --preview art/previews/jobs"""
from math import sin, cos, pi
ease = lambda t: (lambda u: u * u * (3 - 2 * u))(max(0, min(1, t)))
class Cat:
    ANIMS = {"idle": (2.6, True), "walk": (.44, True), "meow": (1.0, False), "sit": (3.0, True)}
    STRIDE, SCALE, TEXTURE = 62, 1, 512
    FUR, BELLY, STRIPE, EYE = (.40, .22, .08), (.52, .42, .28), (.24, .10, .04), EYE.toxic
    def build(self):
        B = self.body = pivot("body"); H = self.head = pivot("head", B); on = lambda p, o: (setattr(o, "parent", p), o)[1]
        o = on(B, paint(blob(.17, (0, 0, 0), (1.55, 1.0, .98), 3, .05, 3), "fur", self.FUR, stripes=(self.STRIPE, 5) if self.STRIPE else None)) if self.STRIPE else on(B, paint(blob(.17, (0, 0, 0), (1.55, 1.0, .98), 3, .05, 3), "fur", self.FUR)); o.name = "torso"
        on(B, paint(blob(.12, (.12, 0, -.045), (1.0, .95, .95), 3, .04), "fur", self.BELLY)).name = "chest"
        k = dict(stripes=(self.STRIPE, 3)) if self.STRIPE else {}
        on(H, paint(blob(.175, (.03, 0, .03), (.92, 1.16, .94), 3, .04, 5), "fur", self.FUR, **k)).name = "skull"
        for s in (1, -1):
            on(H, paint(blob(.062, (.165, s * .042, -.035), (.75, 1, .8), 2, .04), "fur", self.BELLY))                                     # cheeks
            on(H, paint(spike((.00, s * .105, .135), (-.1, s * .35, 1), .15, .075, (.0, 0, 0), 4, 3), "fur", self.FUR)); on(H, paint(spike((.022, s * .108, .135), (-.05, s * .35, 1), .11, .045, (0, 0, 0), 4, 3), "skin", (.42, .20, .20)))
            for q in (1, 0, -1): on(H, paint(tube([V3(.18, s * .06, -.035 + q * .01), V3(.17, s * .20, -.03 + q * .035)], [.005, .002], 4), "bone", (.55, .52, .46)))
        self.eyes = [on(H, eyeball(.052, (.158, s * .078, .045), (1, s * .25, .05), self.EYE)) for s in (1, -1)]
        self.lids = [on(H, paint(blob(.058, (.150, s * .078, .052), (1.0, 1.05, 1), 2, .02), "fur", self.FUR, shift=-.03)) for s in (1, -1)]
        on(H, paint(blob(.020, (.213, 0, -.012), (.8, 1.2, .8), 2), "skin", (.46, .20, .22))).name = "nose"
        self.jaw = on(H, paint(blob(.040, (.155, 0, -.082), (1, 1, .55), 2), "skin", (.40, .14, .15)))
        self.legs = []
        for x in (.155, -.155):
            for s in (1, -1):
                L = pivot(f"leg{'f' if x > 0 else 'b'}{s}", B); on(L, paint(tube([V3(0, 0, .03), V3(0, 0, -.07), V3(.0, 0, -.155)], [.060, .046, .042], 8), "fur", self.FUR)); on(L, paint(blob(.050, (.018, 0, -.165), (1.25, 1, .62), 2, .03), "fur", self.BELLY)); L.location = (x, s * .085, -.055); self.legs.append((L, x, s))
        self.tail = limb([.12, .12, .13], [.040, .042, .040, .026], 7)
        for i, o in enumerate(self.tail): paint(o, "fur", self.FUR if i < 2 else self.BELLY); o.name = f"tail{i}"
        paint(o := on(H, ring(.118, .017, (-.02, 0, -.105), (0, .35, 0), 18, 6)), "leather", (.36, .07, .07)); o["stuck"] = True; on(H, paint(blob(.028, (.110, 0, -.150), n=2), "silver", STUFF.silver)).name = "bell"
    def pose(self, anim, t):
        w = t * 2 * pi; up, pitch, hp, hy, hr, tl, tw, sit, op, blink = .225, 0, 0, 0, 0, 1.0, .35 * sin(w), 0, .15, 0
        if anim == "idle": up += .004 * sin(2 * w); hy = .55 * ease(sin(w) * 1.6) - .55 * ease(-sin(w) * 1.6); hp = .05 * sin(w + 1); blink = max(0, 1 - abs(t - .5) / .035)
        if anim == "walk": up += .014 * sin(2 * w); hp = .05 * sin(2 * w + 1); tl = 1.25; tw = .22 * sin(w); pitch = .02 * sin(2 * w)
        if anim == "meow": k = sin(pi * ease(t)); hp = -.42 * k; op = .15 + 1.5 * k; blink = .8 * k; tl = 1 + .3 * k; tw = .3 * sin(3 * w) * (1 - t); up += .01 * k
        if anim == "sit": sit = 1; hy = .35 * sin(w); hr = .12 * sin(w + .7); blink = .35 + .65 * max(0, 1 - abs(t - .3) / .05); tw = .8 * sin(2 * w)
        self.body.location = (0, 0, up + .012 * sit); self.body.rotation_euler = (0, pitch - .38 * sit, .05 * sin(w) if anim == "walk" else 0)
        self.head.location = (.245, 0, .115 - .02 * sit); self.head.rotation_euler = (hr, hp + .38 * sit, hy)
        for o in self.lids: o.rotation_euler = (0, 0, 0); o.scale = (1, 1, .38 + .62 * blink); 
        for o, s in zip(self.lids, (1, -1)): o.location = (0, 0, .034 * (1 - blink) + (1 - (.38 + .62 * blink)) * .052)
        self.jaw.location = (0, 0, -.012 * op); self.jaw.scale = (1, 1, .55 + .8 * op); self.jaw.location.z += -.082 * (1 - self.jaw.scale.z)
        for L, x, s in self.legs:
            a, z = 0, 0
            if anim == "walk":
                ph = (t + (0 if (x > 0) == (s > 0) else .5)) % 1; R = .62
                a = R * (.5 - ph / .6) if ph < .6 else R * (-.5 + ease((ph - .6) / .4)); z = .035 * sin(pi * (ph - .6) / .4) if ph > .6 else 0; a = -a * 1.35
            L.location = (x, s * .085, -.055 + z); L.rotation_euler = (0, a, 0)
            L.scale = (1, 1, 1)
            if sit: L.rotation_euler = (0, .38 if x > 0 else -.85, 0); L.location = (x + (0 if x > 0 else .05), s * (.085 if x > 0 else .115), -.050 if x > 0 else .008); L.scale = (1, 1, 1.24 if x > 0 else 1)
        bpy.context.view_layer.update(); M = self.body.matrix_world; p = M @ V3(-.235, 0, .045); a = .15 + .5 * tl - (1.0 if sit else 0); q = [p]
        for i, L in enumerate((.12, .12, .13)): p = p + V3(-cos(a) * cos(tw * i * .5), sin(tw * (i + 1) * .6) * .8, sin(a)).normalized() * L; p.z = max(p.z, .04); q.append(p); a += .42 * tl if not sit else .1
        pose_limb(self.tail, q, (0, 1, 0))
V3 = lambda *p: Vector(p)
class Grey(Cat): FUR, BELLY, STRIPE, EYE = (.24, .25, .29), (.44, .44, .44), (.13, .13, .16), EYE.yellow
class Black(Cat): FUR, BELLY, STRIPE, EYE = (.11, .10, .12), (.50, .48, .43), None, EYE.toxic
CREATURES = {"jobs_cat": Cat, "jobs_cat_grey": Grey, "jobs_cat_black": Black}
