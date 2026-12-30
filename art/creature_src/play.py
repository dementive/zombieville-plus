# The Play pack's animals: Biscuit the fetch dog in three ages, and what the Black Market's two pets grow into.
#   sh tools/bl.sh creaturekit art/creature_src/play.py [name ...] --preview art/previews/play
from math import sin, cos, pi, tau
exec(compile(Path("art/creature_src/market.py").read_text(encoding="utf-8"), "market.py", "exec"))     # Goose, Stabby and their helpers
ease = lambda t: t * t * (3 - 2 * t)
clamp = lambda t: min(1, max(0, t))
part = lambda t, a, b: ease(clamp((t - a) / (b - a)))


def on(parent, o):
    o.parent = parent
    return o


class Dog:
    """Biscuit. A scruffy mutt with one patch over one eye, a red collar, and no plan."""
    ANIMS = {"idle": (2.0, True), "walk": (.40, True), "dig": (.5, True), "bark": (.6, False)}
    STRIDE, SCALE, TEXTURE = 84, 1.0, 512
    head_k, collar = 1.0, (.48, .07, .05)

    def build(self):
        tan, cream, dark, pink = (.46, .28, .12), (.62, .52, .35), (.16, .09, .05), (.56, .20, .22)
        self.body = pivot("body"); B = self.body
        on(B, paint(tube([(-.34, 0, 0), (-.30, 0, .01), (-.16, 0, .005), (0, 0, -.005), (.14, 0, .02), (.24, 0, .045), (.29, 0, .07)], [.05, .15, .175, .165, .19, .155, .05], 16), "fur", tan))
        on(B, paint(blob(.13, (.17, 0, -.045), (1.0, 1.05, .95), 3, .05), "fur", cream))                      # chest
        on(B, paint(blob(.09, (-.17, .098, .108), (1.4, .85, .60), 2, .08), "fur", dark))                       # a patch on his back
        on(B, paint(tube([(.16, 0, .06), (.24, 0, .17), (.29, 0, .24)], [.135, .105, .095], 12), "fur", tan))  # neck
        collar = paint(ring(.110, .028, (.235, 0, .160), (0, .62, 0), 20, 7), "leather", self.collar); on(B, collar)
        on(B, paint(blob(.032, (.352, 0, .118), (.6, 1, 1.15), 2, 0), "gold", (.62, .44, .08)))                # his tag
        self.head = pivot("head"); H = self.head
        on(H, paint(blob(.150, (.01, 0, .035), (1.05, .98, .96), 3, .03), "fur", tan))
        on(H, paint(tube([(.07, 0, .015), (.15, 0, -.002), (.225, 0, -.006)], [.085, .066, .050], 12), "fur", cream))    # snout
        on(H, paint(blob(.038, (.248, 0, .018), (.9, 1.15, .85), 2, 0), "flat", (.03, .025, .03)))              # nose
        on(H, paint(blob(.075, (.104, -.082, .088), (.60, .95, .95), 2, .04), "fur", dark))                       # the patch over one eye
        for s in (1, -1):
            on(H, paint(blob(.040, (.130, s * .064, .082), (.8, 1, 1.1), 2, 0), "bone", (.70, .69, .64)))
            on(H, paint(blob(.024, (.158, s * .062, .080), n=2, wonk=0), "flat", (.03, .02, .02)))
            on(H, paint(blob(.008, (.178, s * .070, .094), n=1, wonk=0), "flat", (.85, .85, .80)))
        self.ears = []
        for s in (1, -1):
            e = pivot(f"ear{s}", H); e.location = (-.025, s * .112, .125); self.ears.append((e, s))
            on(e, paint(blob(.075, (0, s * .040, -.072), (.85, .42, 1.55), 3, .04), "fur", dark))
        self.jaw = pivot("jaw", H); self.jaw.location = (.075, 0, -.048)
        on(self.jaw, paint(tube([(0, 0, 0), (.07, 0, -.004), (.125, 0, .004)], [.040, .034, .018], 8), "fur", cream))
        on(self.jaw, paint(tube([(.06, 0, .012), (.11, 0, .006), (.155, 0, -.028)], [.022, .026, .010], 7), "gel", pink))   # tongue
        self.tail = pivot("tail", B); self.tail.location = (-.30, 0, .07)
        on(self.tail, paint(tube([(0, 0, 0), (-.10, 0, .08), (-.14, 0, .19), (-.125, 0, .275)], [.055, .045, .042, .016], 9), "fur", tan))
        on(self.tail, paint(blob(.038, (-.125, 0, .262), (1, 1, 1.2), 2, .1), "fur", cream))
        self.legs = []
        for x, s, front in ((.155, 1, True), (.155, -1, True), (-.215, 1, False), (-.215, -1, False)):
            a = limb([.15, .15], [(.072, .066, .050), (.048, .042, .040)], 8)
            for o in a: paint(o, "fur", tan)
            paw = paint(blob(.058, (0, 0, 0), (1.35, 1.0, .68), 2, .03), "fur", cream)
            self.legs.append((a, paw, x, s, front))
        self.dress(B, H)

    def dress(self, B, H):
        pass

    def pose(self, anim, t):
        w = t * tau
        x, up, pitch, roll, yaw = 0, .345, 0, 0, 0
        hx, hz, hp, hy, hroll, gape, wag, lift_tail = .345, .315, 0, 0, 0, .12, .45 * sin(2 * w), 0
        if anim == "idle":
            up += .006 * sin(2 * w); hroll = .20 * part(t, .35, .45) * (1 - part(t, .75, .85)); gape = .22 + .08 * sin(4 * w); hy = .12 * sin(w)
        if anim == "walk":
            up += .028 * abs(sin(w)); pitch = .05 * sin(2 * w + .6); hz += .02 * sin(2 * w); gape = .30 + .10 * sin(2 * w); wag = .30 * sin(w); lift_tail = .25
        if anim == "dig":
            up = .30; pitch = .34; hx, hz, hp = .385, .175 + .012 * sin(2 * w), .50; wag = .8 * sin(2 * w); gape = .05; yaw = .05 * sin(w)
        if anim == "bark":
            k = hump(t, .06, .18, .34, .48) + hump(t, .50, .60, .74, .9)
            hp = -.45 * k; hz += .05 * k; gape = .12 + .75 * k; pitch = -.10 * k; up += .02 * k; wag = .7 * sin(6 * w)
        B = self.body; B.location = (x, 0, up); B.rotation_euler = (roll, pitch, yaw)
        bpy.context.view_layer.update(); M = B.matrix_world
        self.head.location = (hx, 0, up + hz - .10); self.head.rotation_euler = (hroll, hp, hy); self.head.scale = (self.head_k,) * 3
        self.jaw.rotation_euler = (0, .55 * gape, 0)
        for e, s in self.ears:
            flop = .12 * sin(2 * w + .8) if anim == "walk" else .05 * sin(w)
            if anim == "bark": flop = -.25 * hump(t, .06, .18, .74, .9)
            e.rotation_euler = (s * (.16 + flop), flop * .6, 0)
        self.tail.rotation_euler = (0, -lift_tail, wag)
        for a, paw, lx, s, front in self.legs:
            hip = M @ Vector((lx, s * .105, -.045))
            sx = z = 0
            if anim == "walk":                                                     # a trot: corners move in pairs
                ph = (t + (0 if (s > 0) == front else .5)) % 1
                R = self.STRIDE / self.SCALE / 100 * .5
                sx = R * (.5 - ph / .5) if ph < .5 else R * (-.5 + ease((ph - .5) / .5))
                z = .09 * sin((ph - .5) / .5 * pi) if ph > .5 else 0
            if anim == "dig" and front:
                ph = (t + (0 if s > 0 else .5)) % 1
                sx = .14 + .11 * cos(ph * tau); z = max(0, .09 * sin(ph * tau))
            foot = Vector((lx + .02 + sx, s * .115, .035 + z))
            knee = hip.lerp(foot, .52) + Vector((.045 if front else -.075, 0, 0))
            pose_limb(a, [hip, knee, foot])
            paw.location = foot + Vector((.022, 0, 0))


class Puppy(Dog):
    """All head and paws."""
    SCALE, head_k = .74, 1.28


class Grown(Dog):
    """Grown up, and he has been given a blue bandana."""
    SCALE, collar = .95, (.05, .14, .46)

    def dress(self, B, H):
        blue, white = (.05, .14, .46), (.62, .62, .58)
        V = [(.300, -.095, .095), (.300, .095, .095), (.335, 0, -.085), (.320, -.090, .095), (.320, .090, .095), (.358, 0, -.078)]
        on(B, paint(mesh(V, [(0, 2, 1), (3, 4, 5), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5)]), "cloth", blue))
        for y, z in ((0, .045), (-.035, .005), (.035, .005)):
            on(B, paint(blob(.014, (.352, y, z), n=1, wonk=0), "flat", white))


class Hero(Dog):
    """Fully grown. There is a cape. There are goggles. Do not ask where he got them."""
    SCALE = 1.08

    def dress(self, B, H):
        red = (.52, .06, .05)
        rows = [(.205, .085, .235), (.10, .150, .205), (-.06, .185, .197), (-.20, .200, .192), (-.33, .215, .170), (-.45, .230, .120)]
        V = []
        for x, half, z in rows: V += [(x, -half, z - .035), (x, -half * .5, z), (x, 0, z + .008), (x, half * .5, z), (x, half, z - .035)]
        n = len(V); V = V + [(x, y, z - .016) for x, y, z in V]
        F = []
        for r in range(len(rows) - 1):
            for c in range(4):
                a = r * 5 + c
                F.append((a, a + 1, a + 6, a + 5)); F.append((n + a, n + a + 5, n + a + 6, n + a + 1))
        on(B, paint(mesh(V, F), "cloth", red))
        for s in (1, -1):
            on(B, paint(tube([(.205, s * .085, .200), (.235, s * .105, .150)], [.022, .022], 7), "cloth", red))
        on(B, paint(chunk((.11, .11, .018), (-.14, 0, .214), (0, 0, pi / 4), bevel=.25, wonk=0), "gold", (.66, .46, .08)))
        on(H, paint(ring(.146, .016, (.022, 0, .118), (0, -.18, 0), 24, 6), "leather", (.10, .07, .05)))
        for s in (1, -1):
            on(H, paint(ring(.040, .013, (.145, s * .052, .145), (0, pi / 2 - .35, 0), 14, 6), "metal", (.34, .28, .12)))
            on(H, paint(blob(.036, (.142, s * .052, .144), (.35, 1, 1), 2, 0), "gel", (.20, .55, .62)))


class GooseKnight(Goose):
    """Sir Honksalot, promoted: a tin pot with horns."""
    SCALE = 1.0

    def build(self):
        super().build()
        H = self.head
        tin, horn = (.20, .24, .32), (.60, .54, .38)
        pot = paint(lathe([(.118, 0), (.124, .012), (.108, .030), (.090, .075), (.050, .098), (0, .104)], 18), "metal", tin)
        pot.location = (.018, 0, .112); on(H, pot)
        for s in (1, -1):
            on(H, paint(tube([(.018, s * .095, .150), (.018, s * .160, .175), (.018, s * .185, .235)], [.030, .022, .004], 8), "bone", horn))
        on(H, paint(blob(.018, (.018, 0, .220), n=1, wonk=0), "gold", (.66, .46, .08)))


class GooseKing(Goose):
    """His Majesty. A crown and a cape."""
    SCALE = 1.08

    def build(self):
        super().build()
        H, B = self.head, self.body
        gold, red = (.66, .46, .08), (.52, .06, .05)
        on(H, paint(lathe([(.082, 0), (.092, .006), (.096, .050), (.084, .052), (.080, .010)], 18), "gold", gold)).location = (.012, 0, .122)
        for k in range(6):
            a = k * tau / 6
            on(H, paint(tube([(.012 + .090 * cos(a), .090 * sin(a), .165), (.012 + .102 * cos(a), .102 * sin(a), .225)], [.022, .004], 6), "gold", gold))
            on(H, paint(blob(.012, (.012 + .102 * cos(a), .102 * sin(a), .228), n=1, wonk=0), "gel", red))
        rows = [(.20, .14, .262), (.06, .24, .268), (-.14, .26, .272), (-.34, .25, .250), (-.50, .24, .235), (-.64, .23, .200)]
        V = []
        for x, half, z in rows: V += [(x, -half, z - .070), (x, -half * .55, z - .010), (x, 0, z + .008), (x, half * .55, z - .010), (x, half, z - .070)]
        n = len(V); V = V + [(x, y, z - .016) for x, y, z in V]
        F = []
        for r in range(len(rows) - 1):
            for c in range(4):
                a = r * 5 + c
                F.append((a, a + 1, a + 6, a + 5)); F.append((n + a, n + a + 5, n + a + 6, n + a + 1))
        on(B, paint(mesh(V, F), "cloth", red))
        on(B, paint(ring(.150, .030, (.245, 0, .130), (0, .55, 0), 22, 7), "fur", (.62, .61, .56)))


class StabbyPlus(Stabby):
    """Stabby found two more knives."""

    def build(self):
        super().build()
        b = self.b
        for s in (1, -1):
            o = paint(tube([(.02, 0, 0), (.16, 0, 0)], [.036, .034], 8), "wood", (.17, .10, .055)); o.location = (.10, s * .335, .165); o.rotation_euler = (0, 0, s * .55); on(b, o)
            V = [(x, y, z) for y in (-.010, .010) for x, z in ((.16, -.040), (.40, -.040), (.52, .010), (.46, .040), (.16, .042))]
            m = paint(mesh(V, [(0, 1, 2, 3, 4), (9, 8, 7, 6, 5)] + [(i, i + 5, (i + 1) % 5 + 5, (i + 1) % 5) for i in range(5)]), "silver", STUFF.silver, blood=.3)
            m.location = (.10, s * .335, .165); m.rotation_euler = (0, 0, s * .55); on(b, m)


class StabbyMax(StabbyPlus):
    """And then spikes, and a crown he made himself."""
    SCALE = 1.08

    def build(self):
        super().build()
        b = self.b
        for k in range(14):
            a = 1.5 + 3.3 * k / 13                                              # round the back, clear of the bumper and the knives
            on(b, paint(tube([(.40 * cos(a), .40 * sin(a), .125), (.52 * cos(a), .52 * sin(a), .140)], [.034, .002], 7), "silver", STUFF.silver))
        gold = (.66, .46, .08)
        on(b, paint(lathe([(.078, 0), (.090, .006), (.094, .055), (.080, .057), (.076, .010)], 16), "gold", gold)).location = (-.22, -.10, .205)
        for k in range(5):
            a = k * tau / 5
            on(b, paint(tube([(-.22 + .088 * cos(a), -.10 + .088 * sin(a), .255), (-.22 + .100 * cos(a), -.10 + .100 * sin(a), .315)], [.022, .004], 6), "gold", gold))


CREATURES = {"play_puppy": Puppy, "play_dog": Grown, "play_herodog": Hero, "play_goose2": GooseKnight, "play_goose3": GooseKing,
             "play_stabby2": StabbyPlus, "play_stabby3": StabbyMax}
