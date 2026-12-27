from math import sin, cos, pi

ease = lambda t: t * t * (3 - 2 * t)

class Spider:
    """A zombie-green tarantula: huge goofy eyes, fat furry legs, a top hat and a monocle. Quite the gentleman."""
    ANIMS = {"idle": (1.6, True), "walk": (.62, True), "attack": (.55, False), "death": (.9, False)}
    STRIDE, SCALE, TEXTURE = 74, .66, 1024
    def build(self):
        fur, dark = (.33, .28, .15), (.25, .18, .13)
        self.body = pivot("body"); self.tail, self.head = pivot("tail", self.body), pivot("head", self.body)
        def on(par, o): o.parent = par; return o
        on(self.tail, paint(blob(.52, (-.46, 0, .16), (1.05, 1, .92), 4, .10, 2), "fur", fur, moles=4, stripes=((.36, .12, .07), 1.5), stains=.35))
        for i in range(16):                                                   # tufts, like the zombies' few thick hairs
            a = i * 2.4; d = Vector((-.55 + .5 * (i / 16), cos(a) * .8, .55 + .5 * abs(sin(a)))).normalized()
            on(self.tail, paint(spike(Vector((-.46, 0, .16)) + Vector((d.x * .52, d.y * .50, d.z * .46)), d, .17 + .06 * (i % 3), .040, (-.35, 0, .1), 5, 4), "hair", (.20, .12, .08)))
        on(self.body, paint(blob(.30, (.02, 0, 0), (1.05, 1.05, .8), 2), "fur", dark))
        skull = on(self.head, paint(blob(.36, (.10, 0, .02), (.95, 1.12, .92), 3, .06, 4), "skin", SKIN.olive, moles=6))
        snout = on(self.head, paint(blob(.20, (.34, 0, -.15), (.75, 1.25, .7), 2, .04), "skin", (.31, .30, .14), moles=1))
        balls, at = [], []
        for y, z, r in ((.175, .12, .145), (-.135, .15, .135), (-.31, .07, .066), (.285, .225, .044), (-.27, .225, .050)):
            x = .10 + .33 * max(0, 1 - (y / .42) ** 2 - ((z - .02) / .36) ** 2) ** .5
            balls.append(on(self.head, eyeball(r, (x + (.02 if r > .1 else 0), y, z), (1, y * .4, .05), EYE.yellow))); at.append(Vector((x + (.02 if r > .1 else 0), y, z)))
        self.fangs = [on(self.head, paint(spike((0, 0, .03), (.15, 0, -1), .25 + .03 * s, .065, (-.30, 0, 0), 8), "bone", STUFF.tooth)) for s in (1, -1)]
        for f, s in zip(self.fangs, (1, -1)): f.location = (.42, s * .12, -.24)
        for o in wear("monocle", monocle(at[0], .145, (1, .06, .05), (.10, .40, -.12), [skull, snout, *balls])): on(self.head, o)
        topper = wear("top hat", top_hat(.285)); settle(topper, [skull, *balls], (.04, .01, .3), (-.10, -.10))
        for o in topper: on(self.head, o)
        self.topper, self.seat = topper, topper[0].matrix_basis.copy()
        self.legs = []
        for i in range(4):
            for s in (1, -1):
                pieces = limb([.62, .66], [(.10, .135, .115), (.120, .115, .060)])
                for o, part in zip(pieces, ("thigh", "shin")): o.name = f"{part} {i}{'left' if s > 0 else 'right'}"
                paint(pieces[0], "fur", fur if i % 2 else dark); paint(pieces[1], "fur", dark if i % 2 else fur, stripes=((.20, .13, .09), 1.4))
                self.legs.append((pieces, i, s))
    def pose(self, anim, t):
        w = t * 2 * pi; up, pitch, roll, x, curl, hp, tl = .50, 0, 0, 0, 0, 0, 0
        if anim == "idle": up += .02 * sin(w); hp = .05 * sin(w + 1); tl = .04 * sin(w - 1)
        if anim == "walk": up += .035 * sin(2 * w + .6); roll = .05 * sin(w); pitch = .025 * sin(2 * w); hp = .07 * sin(2 * w + 1.5); tl = .09 * sin(2 * w - 1.2)
        if anim == "attack":                                                  # wind up, pounce, settle
            a, b = ease(min(1, t / .35)), ease(min(1, max(0, t - .35) / .18)); c = ease(min(1, max(0, t - .55) / .45))
            x = (-.16 * a + .62 * b) * (1 - c); up += (.20 * a - .12 * b) * (1 - c); pitch = (-.38 * a + .62 * b) * (1 - c); hp = (-.10 * a + .3 * b) * (1 - c); tl = .10 * a * (1 - c)
        if anim == "death":
            curl = ease(min(1, t / .6)); up += .38 * sin(min(1, t / .55) * pi) + .10 * curl + .03 * sin(max(0, t - .6) * 40) * (1 - t); tl = .2 * curl
        self.body.location = (x, 0, up); self.body.rotation_euler = (pi * curl + roll, pitch, 0)
        self.head.location = (.33, 0, .06); self.head.rotation_euler = (0, hp, .06 * sin(w) if anim == "walk" else 0)
        self.tail.location = (-.12, 0, .04); self.tail.rotation_euler = (0, tl, -.06 * sin(w) if anim == "walk" else 0)
        gape = sin(min(1, t / .5) * pi) if anim == "attack" else .12 * sin(w)
        for f, s in zip(self.fangs, (1, -1)): f.rotation_euler = (s * .25 * gape, -.7 * max(0, gape), 0)
        for o in self.topper: o.matrix_basis = self.seat; o["loose"] = 0.0
        if anim == "death":
            self.body.rotation_euler = (0, 0, 0); self.body.location = (0, 0, .50); self.head.rotation_euler = (0, 0, 0); bpy.context.view_layer.update()
            start = self.head.matrix_world @ self.seat; self.body.location = (x, 0, up); self.body.rotation_euler = (pi * curl + roll, pitch, 0)
            fly(self.topper, start, (.75, -1.15, 0), t / .8, 1.3)
        for pieces, i, s in self.legs:
            hip = Vector((x + .20 - i * .13, s * .20, up - .02)); ph = (t + (.5 if (i + (s > 0)) % 2 else 0) + i * .05) % 1; sw = lift = wide = 0
            if anim == "walk":                                                # feet push at constant speed, then swing with ease
                R = self.STRIDE / self.SCALE / 100 * .62
                sw = R * (.5 - ph / .62) if ph < .62 else R * (-.5 + ease((ph - .62) / .38)); sw *= .75; lift = .24 * sin((ph - .62) / .38 * pi) if ph > .62 else 0
            if anim == "attack" and i == 0: k = ease(min(1, t / .35)) * (1 - ease(min(1, max(0, t - .4) / .3))); lift, sw = .62 * k, .28 * k; wide = .42 * k
            ang = (.95, .33, -.33, -.95)[i]; foot = Vector((.02 + sin(ang) * .80 + sw + x * .35, s * (.56 + cos(ang) * .46 + wide), lift + .03))
            knee = hip.lerp(foot, .48) + Vector((-wide * .3, s * (.10 + wide * .5), .42 - lift * .2))
            if curl:
                hip = hip + Vector((-.06, s * .10, 0)) * sin(min(1, t / .6) * pi) * (i == 0); foot.y += s * .40 * sin(min(1, t / .6) * pi); knee.y += s * .30 * sin(min(1, t / .6) * pi)
                foot = foot.lerp(Vector((x + .10 - i * .13, s * .12, up + .52)), curl); knee = knee.lerp(Vector((x + .20 - i * .16, s * .50, up + .30)), curl)
            pose_limb(pieces, [hip, knee, foot])

class Slime:
    """What is left of a zombie: swamp-green jelly that has swallowed someone's hat, tie and bones."""
    ANIMS = {"idle": (1.4, True), "walk": (.80, True), "attack": (.60, False), "death": (.7, False)}
    STRIDE, SCALE = 88, .86
    def build(self):
        self.o = paint(blob(.62, n=4, wonk=.07, seed=3), "gel", (.24, .35, .12), moles=7, stains=.25); self.o.name = "jelly"
        for v in self.o.data.vertices:                                        # a pear with a lumpy, spreading foot
            h = min(1, max(0, (v.co.z + .62) / 1.24)); a = math.atan2(v.co.y, v.co.x); k = (1.16 - .42 * h ** 1.6) * (1 + (.07 * sin(a * 5) + .05 * sin(a * 3)) * (1 - h) ** 1.5)
            v.co = (v.co.x * k, v.co.y * k, max(h, .015) * 1.10)
        self.eyes = [eyeball(r, (0, 0, 0), (1, s * .1, .1), EYE.yellow) for s, r in ((1, .175), (-1, .145))]
        self.mouth = paint(ball(.2, n=3), "skin", (.20, .06, .05)); self.teeth = [paint(chunk((.05, .085, .10 + .02 * i), bevel=.25, wonk=.1, seed=i), "bone", STUFF.tooth) for i in range(3)]
        self.hat = wear("hat", hat(.34)); self.bones = []
        for i in range(2):
            em = pivot("bone"); self.bones.append(em)
            for o in [paint(tube([(-.2, 0, 0), (.2, 0, 0)], [.04, .04], 7), "bone", STUFF.bone)] + [paint(blob(.062, (e * .22, d * .045, 0), n=2), "bone", STUFF.bone) for e in (1, -1) for d in (1, -1)]: o.parent = em
    def pose(self, anim, t):
        w = t * 2 * pi; sq, hop, lean, op, wob = 1 + .04 * sin(w), 0, 0, .55 + .05 * sin(w), .025 * cos(w)
        if anim == "walk":                                                    # gather, leap, stretch, splat, jiggle
            air = min(1, max(0, (t - .22) / .46)); hop = .42 * 4 * air * (1 - air)
            sq = 1 - .26 * sin(t / .22 * pi) if t < .22 else 1 + .24 * sin(air * pi) if t < .68 else 1 - .30 * sin((t - .68) / .32 * pi) * (1.15 - (t - .68) / .32)
            lean = .22 * sin((t - .20) * 2 * pi); wob = .05 * sin(2 * w)
        if anim == "attack":
            a, b = ease(min(1, t / .35)), ease(min(1, max(0, t - .35) / .2)); c = ease(min(1, max(0, t - .6) / .4))
            sq = 1 + (-.38 * a + .85 * b) * (1 - c); lean = (-.25 * a + .75 * b) * (1 - c); op = .55 + 1.5 * (a * .4 + b * .6) * (1 - c)
        if anim == "death": sq = 1 - .86 * ease(min(1, t / .75)) + .05 * sin(t * 25) * (1 - t); op = .55 * (1 - t) + .05
        wide = 1 / max(sq, .30) ** .5; self.o.location = (0, 0, hop + abs(sin(lean * .55)) * .42 * wide); self.o.rotation_euler = (0, lean * .55, 0); self.o.scale = (wide * (1 + wob), wide * (1 - wob), sq)
        bpy.context.view_layer.update(); M = self.o.matrix_world; turn = self.o.rotation_euler
        rad = lambda h: (1.16 - .42 * h ** 1.6) * .62 * max(0, 1 - (2 * h - 1) ** 2) ** .5
        at = lambda h, y, out=1: M @ Vector((max(0, rad(h) ** 2 - y * y) ** .5 * out, y, h * 1.10))
        for e, (h, y) in zip(self.eyes, ((.72, .185), (.74, -.165))): e.location = at(h, y); e.rotation_euler = turn
        k = op * min(sq, 1.3); m = at(.46, .01, .97); self.mouth.location = m; self.mouth.rotation_euler = turn; self.mouth.scale = (.45, 1.25, k)
        for i, o in enumerate(self.teeth): o.location = m + Vector((.055, (-.13, .02, .14)[i], (.2 * k if i != 1 else -.2 * k) * .72)); o.rotation_euler = turn; o.scale = (1, 1, max(.2, min(1, op)))
        settle(self.hat, self.o, M @ Vector((-.03, .02, 1.05)), (-.10, .10))
        for i, b in enumerate(self.bones): b.location = M @ Vector((-.12, (.55, -.50)[i], (.30, .52)[i] * 1.1)); b.rotation_euler = (.9 * (1 - 2 * i), .5, 1.2 + .2 * sin(w))

CREATURES = {"spider": Spider, "slime": Slime}
