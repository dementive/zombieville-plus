# The Deep-Space Chrome Catfish (with Heated Seats). Uncle Dex's summoner calls it up out of a portal: it is a puppet
# (zcore/gear.lua), not a zombie, about four and a half units from whiskers to tail. Its origin is the MIDDLE of the
# fish, not the ground, so that the game code can tip it up and over round its own centre.
#   sh tools/bl.sh creaturekit art/creature_src/dex_catfish.py [--preview art/previews/dex]
from math import sin, cos, pi, tau
ease = lambda t: t * t * (3 - 2 * t)
clamp = lambda t: min(1, max(0, t))
def part(t, a, b): return ease(clamp((t - a) / (b - a)))

CHROME, NAVY, LIP, MOUTH, THROAT = (.70, .74, .80), (.36, .50, .70), (.52, .60, .76), (.34, .03, .07), (.06, .02, .10)
TONGUE, RED, HOT, TOOTH, FIN = (.62, .17, .22), (.56, .07, .06), (.98, .52, .08), (.92, .88, .72), (.10, .30, .44)


def at_(table, x):                                            # read a profile [(x, value), ...] going up in x
    if x <= table[0][0]: return table[0][1]
    for (a, u), (b, v) in zip(table, table[1:]):
        if x <= b: return u + (v - u) * (x - a) / (b - a)
    return table[-1][1]


def shell(x0, x1, wide, high, sign, rows=9, n=12, shut=True):
    """Half a fish: an arc from one side over the top (sign 1) or under the belly (sign -1), closed by a flat floor."""
    V, F = [], []
    for k in range(rows):
        x = x0 + (x1 - x0) * k / (rows - 1); a, h = at_(wide, x), at_(high, x)
        for i in range(n + 1):
            t = pi * i / n
            V.append(Vector((x, a * cos(t), sign * h * sin(t))))
    w = n + 1
    for k in range(rows - 1):
        for i in range(n): F.append((k * w + i, k * w + i + 1, (k + 1) * w + i + 1, (k + 1) * w + i))
    if shut:
        for k in (0, rows - 1): F.append(tuple(k * w + i for i in range(w)))
    return mesh(V, F)


def floor_(x0, x1, wide, z, rows=8, inset=.96):
    V, F = [], []
    for k in range(rows):
        x = x0 + (x1 - x0) * k / (rows - 1); a = at_(wide, x) * inset
        V += [Vector((x, a, z)), Vector((x, 0, z)), Vector((x, -a, z))]
    for k in range(rows - 1):
        b = k * 3
        F += [(b, b + 1, b + 4, b + 3), (b + 1, b + 2, b + 5, b + 4)]
    return mesh(V, F)


def fin(points, th=.05):
    V = [Vector(p) for p in points]; n = len(V)
    side = (V[1] - V[0]).cross(V[-1] - V[0]).normalized() * th / 2
    W = [p + side for p in V] + [p - side for p in V]
    F = [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))] + [(i, i + n, (i + 1) % n + n, (i + 1) % n) for i in range(n)]
    return mesh(W, F)


# width and height along the fish
HW = [(.45, .90), (.9, .99), (1.4, .94), (1.75, .78), (1.98, .50), (2.08, .22)]                                     # head
HU = [(.45, .80), (.9, .74), (1.4, .57), (1.75, .40), (1.98, .24), (2.08, .09)]                                     # skull
JW = [(.45, .88), (.9, .96), (1.4, .93), (1.8, .76), (2.05, .50), (2.18, .22)]                                      # jaw
JD = [(.45, .70), (.9, .66), (1.4, .55), (1.8, .40), (2.05, .24), (2.18, .08)]
AW = [(-.65, .72), (-.25, .86), (.25, .93), (.65, .90)]
AU = [(-.65, .62), (-.25, .73), (.25, .80), (.65, .79)]
AD = [(-.65, .58), (-.25, .70), (.25, .75), (.65, .70)]
BW = [(-1.55, .40), (-1.2, .55), (-.8, .70), (-.45, .76)]
BH = [(-1.55, .34), (-1.2, .47), (-.8, .60), (-.45, .66)]
CW = [(-2.15, .10), (-1.85, .22), (-1.45, .44), (-1.30, .47)]
CH = [(-2.15, .12), (-1.85, .23), (-1.45, .38), (-1.30, .40)]


class Catfish:
    ANIMS = {"idle": (.9, True), "open": (.5, True), "gulp": (.6, False), "chew": (.56, True)}
    STRIDE, SCALE, TEXTURE = 0, 1.0, 1024

    def build(self):
        on = lambda p, o: (setattr(o, "parent", p), o)[1]
        self.a = A = pivot("a")
        where = {A: Vector((0, 0, 0))}
        def child(name, parent, at):                          # a joint at `at` (in fish coordinates, like all that is hung on it)
            j = pivot(name, parent); j.location = Vector(at) - where[parent]; where[j] = Vector(at); h = pivot(name + "_", j); h.location = -Vector(at); return j, h
        # the middle of the fish
        self.belly = on(A, paint(shell(-.65, .65, AW, AD, -1), "silver", CHROME, moles=9))
        on(A, paint(shell(-.65, .65, AW, AU, 1), "silver", NAVY, moles=14))
        for s in (1, -1):
            on(A, paint(tube([Vector((x, s * at_(AW, x) * .995, 0)) for x in (-.62, -.25, .15, .5, .63)], [.035] * 5, 6), "silver", STUFF.silver))
            for o in rivets([((x, s * at_(AW, x) * .93, at_(AU, x) * .37), (0, s, .5)) for x in (-.45, -.05, .35)], .045): on(A, paint(o, "silver", STUFF.silver))
        # the head and the jaw
        self.head, H = child("head", A, (.60, 0, 0)); self.jaw, J = child("jaw", A, (.62, 0, -.03))
        on(H, paint(shell(.45, 2.08, HW, HU, 1, 10, 14), "silver", NAVY, moles=10))
        on(H, paint(floor_(.50, 2.02, HW, .008), "gel", MOUTH))
        on(H, paint(tube([Vector((x, s * at_(HW, x), .012)) for s, xs in ((1, (.55, 1.0, 1.45, 1.8, 2.0)), (-1, (2.0, 1.8, 1.45, 1.0, .55))) for x in xs], [.075] * 10, 7), "leather", LIP))
        on(J, paint(shell(.45, 2.18, JW, JD, -1, 10, 14), "silver", CHROME, moles=8))
        on(J, paint(floor_(.50, 2.12, JW, -.008), "gel", MOUTH))
        on(J, paint(tube([Vector((x, s * at_(JW, x), -.012)) for s, xs in ((1, (.55, 1.0, 1.45, 1.85, 2.11)), (-1, (2.11, 1.85, 1.45, 1.0, .55))) for x in xs], [.085] * 10, 7), "leather", LIP))
        on(J, paint(blob(.34, (1.30, 0, -.04), (1.9, 1.15, .28), 3, .03), "gel", TONGUE))
        for s in (1, -1):
            for x in (.95, 1.3, 1.62, 1.86):                                                                        # little teeth
                on(H, paint(spike((x, s * at_(HW, x) * .86, 0), (.0, 0, -1), .22, .065, n=6, rings=3), "flat", TOOTH))
                on(J, paint(spike((x + .10, s * at_(JW, x + .10) * .84, -.01), (0, 0, 1), .24, .070, n=6, rings=3), "flat", TOOTH))
            # eyes that have seen Neptune, under lids that have had enough
            on(H, eyeball(.25, (1.32, s * .60, .53), (.55, s * .65, .30), EYE.yellow))
            on(H, paint(blob(.245, (1.285, s * .585, .60), (1.05, 1.05, .55), 3, 0), "silver", NAVY)); e = bpy.context.view_layer.objects.active
            on(H, paint(tube([Vector((1.56, s * .37, .655)), Vector((1.49, s * .62, .72)), Vector((1.27, s * .86, .72))], [.035, .075, .045], 7), "leather", LIP))
            on(H, paint(blob(.055, (1.93, s * .20, .27), (1, 1, .7), 2), "flat", (.04, .03, .07)))                   # nostrils
        on(H, paint(tube([Vector((.52, 0, .0)), Vector((.60, 0, .0))], [.56, .50], 14), "flat", THROAT))             # down the hatch
        # barbels on the chin ride on the jaw, the long whiskers are jointed
        for s in (1, -1):
            on(J, paint(tube([Vector((1.80, s * .30, -.36)), Vector((1.98, s * .38, -.62)), Vector((1.90, s * .42, -.88))], [.055, .038, .014], 7), "leather", NAVY))
            on(J, paint(tube([Vector((1.35, s * .55, -.45)), Vector((1.45, s * .70, -.68)), Vector((1.32, s * .76, -.90))], [.050, .034, .012], 7), "leather", NAVY))
        self.whisk = []
        for s in (1, -1):
            w = limb([.60, .60, .55], [(.085, .075, .062), (.062, .052, .042), (.042, .030, .016)], 7); [paint(o, "leather", NAVY) for o in w]; self.whisk.append((w, s))
        # the tail end
        self.b, B = child("b", A, (-.55, 0, 0)); self.c, C = child("c", self.b, (-1.42, 0, 0))
        on(B, paint(shell(-1.55, -.45, BW, BH, -1), "silver", CHROME, moles=8)); on(B, paint(shell(-1.55, -.45, BW, BH, 1), "silver", NAVY, moles=10))
        on(B, paint(fin([(-.55, 0, .62), (-1.00, 0, 1.38), (-1.22, 0, 1.30), (-1.20, 0, .46)]), "silk", FIN, stripes=(CHROME, 5)))
        on(B, paint(fin([(-.85, 0, -.58), (-1.15, 0, -1.02), (-1.50, 0, -.36)]), "silk", FIN, stripes=(CHROME, 4)))
        on(C, paint(shell(-2.15, -1.30, CW, CH, -1), "silver", CHROME, moles=6)); on(C, paint(shell(-2.15, -1.30, CW, CH, 1), "silver", NAVY, moles=8))
        self.tail, T = child("tail", self.c, (-2.08, 0, 0))
        on(T, paint(fin([(-2.02, 0, .12), (-2.55, 0, .88), (-2.92, 0, .96), (-2.58, 0, .02), (-2.84, 0, -.66), (-2.48, 0, -.62), (-2.02, 0, -.12)], .07), "silk", FIN, stripes=(CHROME, 6)))
        self.fins = []
        for s in (1, -1):
            f, F_ = child(f"fin{s}", A, (.30, s * .84, -.30)); self.fins.append((f, s))
            on(F_, paint(fin([(.48, s * .86, -.30), (.02, s * 1.62, -.55), (-.30, s * 1.56, -.52), (-.14, s * .84, -.34)], .06), "silk", FIN, stripes=(CHROME, 4)))
        self.seats(A, on)

    def seats(self, A, on):
        """Two red bucket seats with the heating on, standing on two chrome rails along the back."""
        out = []
        top = lambda x, y: at_(AU, x) * max(0, 1 - (y / at_(AW, x)) ** 2) ** .5
        for s in (1, -1):
            y = s * .36
            out.append(paint(chunk((.58, .50, .11), (-.05, y, top(.0, y - s * .26) + .14), bevel=.3, wonk=0), "leather", RED))
            z = top(.0, y - s * .26) + .14
            out.append(paint(chunk((.14, .48, .66), (-.37, y, z + .33), (0, -.20, 0), bevel=.3, wonk=0), "leather", RED))
            out.append(paint(chunk((.12, .27, .20), (-.49, y, z + .78), (0, -.20, 0), bevel=.4, wonk=0), "leather", RED))
            for d in (-.12, .12):
                out.append(paint(chunk((.42, .055, .028), (-.01, y + d, z + .062), bevel=0, wonk=0), "flat", HOT))
                out.append(paint(chunk((.028, .055, .46), (-.285, y + d, z + .345), (0, -.20, 0), bevel=0, wonk=0), "flat", HOT))
            for d in (-.235, .235):
                out.append(paint(chunk((.46, .065, .085), (-.07, y + d, z + .08), bevel=.3, wonk=0), "leather", RED))
            for x in (-.20, .18):                                                                              # legs down to the back
                p = Vector((x, y - s * .10, top(x, y - s * .10) + .028))
                out.append(paint(tube([p, Vector((x, y, z - .045))], [.030, .030], 6), "silver", STUFF.silver))
        for o in out: on(A, o)
        wear("seats", out, loose=.05)

    def pose(self, anim, t):
        w = t * tau; jaw = .10; up = -.02; wig = .10; bend = 0; belly = 1; flare = 0; flap = .25 * sin(w); shake = 0
        if anim == "idle": jaw = .10 + .05 * sin(w); wig = .22
        if anim == "open": jaw = 1.12 + .06 * sin(w * 2); up = -.38 + .03 * sin(w * 2); wig = .34; flare = 1; flap = .7 * sin(w)
        if anim == "chew": jaw = .03 + .17 * max(0, sin(w)); up = -.03 - .05 * max(0, sin(w)); wig = .16; belly = 1.16 + .10 * sin(w); flap = .2 * sin(w)
        if anim == "gulp":
            k = part(t, .08, .30); jaw = 1.12 * (1 - k) + .22 * sin(clamp((t - .30) / .7) * pi * 3) * (1 - part(t, .5, 1)) + .03 * k
            up = -.38 * (1 - k) - .03 * k; flare = 1 - k; belly = 1 + .42 * sin(clamp((t - .3) / .55) * pi) + .16 * part(t, .5, 1); wig = .2; flap = .7 * (1 - k)
        self.head.rotation_euler = (0, up, 0); self.jaw.rotation_euler = (0, jaw, 0)
        self.belly.scale = (1, 1 + (belly - 1) * .7, belly)
        self.b.rotation_euler = (0, bend, wig * sin(w)); self.c.rotation_euler = (0, bend, wig * 1.3 * sin(w - 1.1)); self.tail.rotation_euler = (0, bend, wig * 1.8 * sin(w - 2.2))
        for f, s in self.fins: f.rotation_euler = (s * (.10 + flap * .6), 0, s * (-.15 - .1 * flare))
        for (wh, s), k in zip(self.whisk, (0, 1)):
            root = Vector((1.84, s * .72, .06))
            a = Vector((.20, s * .50, .12)) if not flare else Vector((.20, s * .50, .12)).lerp(Vector((-.18, s * .55, .24)), flare)
            sw = sin(w + k * 2)
            p1 = root + a.normalized() * .60
            d2 = Vector((-.55 - .2 * flare, s * (.55 + .08 * sw), -.10 + .14 * sin(w - 1 + k)))
            p2 = p1 + d2.normalized() * .60
            d3 = Vector((-.80, s * (.20 + .22 * sin(w - 2 + k)), -.45 + .20 * sin(w - 2 + k) + .5 * flare))
            p3 = p2 + d3.normalized() * .55
            pose_limb(wh, [root, p1, p2, p3])


CREATURES = {"dex_catfish_fish": Catfish}
