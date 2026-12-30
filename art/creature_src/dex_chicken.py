# The chicken a grown man turns into (Uncle Dex's Poultry Converter). Fat, white, wild-eyed. It runs about flapping and
# screaming, pecks, and shakes like a kettle just before it goes.
#   sh tools/bl.sh creaturekit art/creature_src/dex_chicken.py
from math import sin, cos, pi, tau
ease = lambda t: t * t * (3 - 2 * t)
clamp = lambda t: min(1, max(0, t))


class Chicken:
    ANIMS = {"walk": (.36, True), "idle": (1.6, True), "swell": (.5, True)}
    STRIDE, SCALE, TEXTURE = 62, 1.0, 512
    def build(self):
        white, shade, red, yel = (.84, .82, .74), (.66, .62, .52), (.55, .045, .035), (.75, .36, .02)
        self.body = pivot("body"); B = self.body; on = lambda p, o: (setattr(o, "parent", p), o)[1]
        # everything on the body is placed round its middle
        on(B, paint(blob(.25, (-.01, 0, 0), (1.26, 1.04, .98), 3, .03), "gel", white))
        for dy, dz, l in ((0, .20, .26), (.07, .10, .24), (-.07, .10, .24)):
            on(B, paint(tube([(-.24, dy * .5, .05), (-.34, dy, .05 + dz * .7), (-.30 - l * .55, dy * 1.4, .06 + dz * 1.35)], [.085, .06, .012], 7), "gel", white if dy == 0 else shade))
        self.head = pivot("head", B); H = self.head
        on(H, paint(tube([(-.06, 0, -.09), (.0, 0, .02), (.035, 0, .11)], [.13, .095, .095], 10), "gel", white))
        on(H, paint(blob(.135, (.05, 0, .15), (1.05, 1, 1), 3, .03), "gel", white))
        for x, z, r in ((-.02, .29, .048), (.055, .315, .063), (.125, .28, .046)):
            on(H, paint(blob(r, (x, 0, z), (1, .55, 1.2), 2, 0), "skin", red))
        on(H, paint(blob(.040, (.145, 0, .055), (.8, .8, 1.5), 2, 0), "skin", red))
        on(H, paint(tube([(.155, 0, .15), (.24, 0, .145), (.32, 0, .125)], [.060, .038, .006], 8), "bone", yel))
        self.jaw = pivot("jaw", H); self.jaw.location = (.155, 0, .11)
        on(self.jaw, paint(tube([(0, 0, 0), (.065, 0, -.008), (.125, 0, -.008)], [.040, .025, .005], 8), "bone", (.60, .26, .01)))
        for s in (1, -1):                                                        # eyes like saucers
            on(H, paint(blob(.062, (.11, s * .098, .195), (.85, .75, 1), 2, 0), "bone", (.74, .73, .68)))
            on(H, paint(blob(.026, (.14, s * .138, .20), n=1, wonk=0), "flat", (.02, .02, .03)))
        self.wings = []
        for s in (1, -1):
            p = pivot(f"wing{s}", B); p.location = (.06, s * .225, .07); self.wings.append(p)
            on(p, paint(blob(.155, (-.09, s * .045, -.02), (1.35, .34, .80), 3, .04, 5), "gel", shade))
            on(p, paint(tube([(-.21, s * .05, -.02), (-.31, s * .055, .01), (-.39, s * .05, .06)], [.068, .045, .008], 7), "gel", white))
        self.legs = []
        for s in (1, -1):
            a = limb([.10, .10], [(.040, .036, .032), (.032, .030, .030)], 7); [paint(o, "bone", yel) for o in a]
            f = paint(mesh([(-.05, 0, 0), (.14, .085, 0), (.17, 0, 0), (.14, -.085, 0), (-.05, 0, .045), (.14, .085, .022), (.17, 0, .03), (.14, -.085, .022)], [(0, 1, 2), (0, 2, 3), (4, 6, 5), (4, 7, 6), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)]), "bone", yel)
            self.legs.append((a, f, s))
    def pose(self, anim, t):
        w = t * tau; z, x, pitch, roll, yaw = .39, 0, 0, 0, 0; hp = hy = 0; hz = hx = 0; gape = .1; flap = 0
        if anim == "walk":                                                          # a flat-out panic
            z += .055 * abs(sin(w)); roll = .20 * sin(w); pitch = .14 + .06 * sin(2 * w); yaw = .10 * sin(w)
            hx = .05 * sin(2 * w); hz = .03 * cos(2 * w); hp = -.20; hy = .20 * sin(w + 1); gape = .50 + .22 * sin(2 * w)
            flap = .75 + .35 * sin(2 * w)
        if anim == "idle":                                                          # two pecks and a suspicious look
            peck = max(0, sin(w * 4)) * (t < .5); pitch = .30 * peck; hp = .75 * peck; hx = .06 * peck; hz = -.07 * peck
            hy = .6 * sin((t - .5) * tau) * (t >= .5); z += .008 * sin(2 * w)
        if anim == "swell":                                                         # shaking like a kettle
            roll = .10 * sin(w * 3); pitch = -.12 + .05 * sin(w * 2); x = .018 * sin(w * 4); z += .03 * abs(sin(w * 2))
            hp = -.35; gape = .95 + .1 * sin(w * 5); flap = 1.15 + .25 * sin(w * 4); hy = .15 * sin(w * 2)
        B = self.body; B.location = (x, 0, z); B.rotation_euler = (roll, pitch, yaw); bpy.context.view_layer.update(); M = B.matrix_world
        self.head.location = (.185 + hx, 0, .085 + hz); self.head.rotation_euler = (-roll * .5, hp - pitch * .5, hy)
        self.jaw.rotation_euler = (0, .9 * gape, 0)
        for p, s in zip(self.wings, (1, -1)): p.rotation_euler = (s * (.10 + 1.0 * flap), .35 * flap, -s * .30 * flap)
        for a, f, s in self.legs:
            hip = M @ Vector((0, s * .10, -.17)); ph = (t + (.5 if s > 0 else 0)) % 1; sx = lift = 0
            if anim == "walk":
                R = self.STRIDE / self.SCALE / 100 * .5; sx = R * (.5 - ph / .5) if ph < .5 else R * (-.5 + ease((ph - .5) / .5)); lift = .11 * sin((ph - .5) / .5 * pi) if ph > .5 else 0
            foot = Vector((sx * .8, s * .105, lift)); ank = foot + Vector((-.01, 0, .04))
            pose_limb(a, [hip, hip.lerp(ank, .5) + Vector((-.04, 0, 0)), ank]); f.location = foot; f.rotation_euler = (0, lift * 5, s * .15)


CREATURES = {"dex_chicken": Chicken}
