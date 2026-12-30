# Uncle Dex's tactical penguin. Two tours in Antarctica: a snow camouflage helmet, war paint, three sticks of dynamite on his back.
# He waddles, he slides on his belly, he salutes.
#   sh tools/bl.sh creaturekit art/creature_src/dex_penguin.py
from math import sin, cos, pi, tau
ease = lambda t: t * t * (3 - 2 * t)
clamp = lambda t: min(1, max(0, t))
part = lambda t, a, b: ease(clamp((t - a) / (b - a)))


class Penguin:
    ANIMS = {"walk": (.42, True), "idle": (1.6, True), "slide": (.5, True), "salute": (.55, False), "fly": (.4, True)}
    STRIDE, SCALE, TEXTURE = 52, 1.0, 512
    def build(self):
        black, white, orange, snow = (.050, .085, .21), (.78, .78, .76), (.90, .38, .02), (.70, .74, .80)    # it has to show from high up, on grass and on road
        self.body = pivot("body"); B = self.body; on = lambda p, o: (setattr(o, "parent", p), o)[1]
        # everything is placed round the middle of the body
        trunk = paint(tube([(0, 0, -.30), (0, 0, -.19), (0, 0, -.02), (0, 0, .14), (.005, 0, .24), (.015, 0, .34), (.02, 0, .44), (.02, 0, .50)], [.12, .235, .265, .215, .165, .175, .135, .05], 16), "fur", black)
        on(B, trunk)
        on(B, paint(blob(.205, (.115, 0, -.040), (.84, .96, 1.30), 3, .02), "bone", white))                        # belly
        for s in (1, -1):
            on(B, paint(blob(.068, (.135, s * .070, .34), (.75, 1, 1.05), 2, 0), "fur", white))                   # the face
            on(B, paint(blob(.031, (.182, s * .072, .352), n=2, wonk=0), "flat", (.015, .015, .025)))
            on(B, paint(chunk((.015, .075, .020), (.183, s * .083, .305), (s * .35, 0, s * .45), bevel=.2, wonk=0), "flat", (.62, .05, .03)))   # war paint
            on(B, paint(tube([(.198, s * .035, .388), (.185, s * .115, .402)], [.012, .012], 5), "flat", (.015, .015, .025)))               # a brow
        on(B, paint(tube([(.175, 0, .305), (.26, 0, .292), (.325, 0, .278)], [.052, .032, .006], 8), "bone", orange))
        helmet = paint(lathe([(.175, 0), (.205, .008), (.195, .030), (.170, .040), (.150, .105), (.095, .148), (0, .165)], 18), "metal", snow)
        helmet.location = (.01, 0, .420); helmet.rotation_euler = (0, -.10, 0); on(B, helmet)
        rim = paint(ring(.170, .024, (.012, 0, .468), (0, -.10, 0), 18, 6), "cloth", (.75, .05, .03)); on(B, rim)                  # a red band
        for p, r in (((-.085, .085, .515), .062), ((.075, -.095, .525), .052), ((-.035, -.075, .560), .045)):
            on(B, paint(blob(r, p, (1, 1, .55), 2, .15), "metal", (.28, .36, .48)))                               # camouflage patches
        # three sticks of dynamite on his back, taped round
        for y in (-.108, 0, .108):
            on(B, paint(tube([(-.322, y, -.17), (-.322, y, .13)], [.060, .060], 8), "cloth", (.85, .08, .04)))
            on(B, paint(tube([(-.322, y, .13), (-.322, y, .165)], [.038, .030], 6), "cloth", (.80, .72, .50)))
        for z in (-.09, .055): on(B, paint(tube([(-.265, -.17, z), (-.385, -.085, z), (-.39, .085, z), (-.265, .17, z)], [.020] * 4, 6), "leather", (.08, .07, .08)))
        on(B, paint(tube([(-.322, 0, .16), (-.37, .02, .24), (-.43, -.01, .265)], [.013, .013, .013], 5), "leather", (.12, .09, .06)))
        on(B, paint(blob(.065, (-.445, -.012, .272), n=1, wonk=.25), "flat", (1.0, .80, .10)))                     # the fuse is lit
        self.flippers = []
        for s in (1, -1):
            p = pivot(f"flipper{s}", B); p.location = (0, s * .225, .10); self.flippers.append(p)
            on(p, paint(blob(.125, (0, s * .03, -.14), (.98, .36, 1.70), 2, .03), "fur", black))
            on(p, paint(blob(.070, (0, s * .047, -.25), (1.0, .34, 1.35), 2, 0), "fur", white))                 # white flipper tips
        self.feet = []
        for s in (1, -1):
            f = pivot(f"foot{s}")
            on(f, paint(mesh([(-.06, 0, 0), (.13, s * .03 + .085, 0), (.17, s * .03, 0), (.13, s * .03 - .085, 0), (-.06, 0, .055), (.13, s * .03 + .085, .028), (.17, s * .03, .04), (.13, s * .03 - .085, .028)], [(0, 1, 2), (0, 2, 3), (4, 6, 5), (4, 7, 6), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)]), "bone", orange))
            self.feet.append((f, s))
    def pose(self, anim, t):
        w = t * tau; x, z, pitch, roll, yaw = 0, .355, 0, 0, 0; fl = [.22, .22]; back = 0
        feet = {1: (0, .10, 0), -1: (0, -.10, 0)}
        if anim == "walk":                                                      # the waddle
            roll = .24 * sin(w); z += .035 * abs(sin(w)); pitch = .05; yaw = .10 * sin(w); fl = [.55 + .2 * sin(w), .55 - .2 * sin(w)]
            for s in (1, -1):
                ph = (t + (.5 if s > 0 else 0)) % 1; R = self.STRIDE / self.SCALE / 100 * .5
                sx = R * (.5 - ph / .5) if ph < .5 else R * (-.5 + ease((ph - .5) / .5)); lift = .07 * sin((ph - .5) / .5 * pi) if ph > .5 else 0
                feet[s] = (sx, s * .11, lift)
        if anim == "idle": z += .008 * sin(2 * w); roll = .03 * sin(w); fl = [.20 + .06 * sin(2 * w)] * 2
        if anim == "salute":
            k = part(t, 0, .3); fl = [.22, .22 + 2.35 * k]; pitch = -.12 * k; z += .03 * sin(clamp(t / .4) * pi)
        if anim == "slide":                                                     # flat on his belly, flippers back
            pitch = 1.50 + .04 * sin(2 * w); z = .265 + .012 * sin(2 * w); roll = 0; yaw = .10 * sin(w); x = .02 * sin(w)
            fl = [.85 + .18 * sin(w)] + [.85 - .18 * sin(w)]; back = .5
            feet = {s: (-.31, s * (.10 + .025 * sin(w * 2 + s)), .17 + .025 * sin(w * 2)) for s in (1, -1)}
        if anim == "fly":                                                       # out of the tube, flapping
            pitch = .5; z = .40; fl = [1.5 + .7 * sin(w)] * 2; roll = .15 * sin(w)
            feet = {s: (-.12, s * .12, .08) for s in (1, -1)}
        B = self.body; B.location = (x, 0, z); B.rotation_euler = (roll, pitch, yaw)
        for p, s, k in zip(self.flippers, (1, -1), fl): p.rotation_euler = (s * k, back, 0)
        for f, s in self.feet:
            f.location = feet[s]; f.rotation_euler = (0, pitch * .9 if anim in ("slide", "fly") else 0, s * .18)


CREATURES = {"dex_penguin": Penguin}
