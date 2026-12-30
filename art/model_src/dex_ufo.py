# Pre-Owned Mothership Key Fob: a fat car remote with a saucer button, an antenna, a key ring with fuzzy dice. And the car it opens.
#   dex_ufo             in the hand (points along +X, grip at 0,0,0)
#   dex_ufo_saucer      the mothership, 6 across, much used: rust, a primer-grey panel, duct tape, its owner in the open cockpit (+X = front)
#   dex_ufo_lights      half of the bulbs round its rim (drawn glowing; turn it by one step for the other half)
#   dex_ufo_dice        its fuzzy dice (origin at the top of the cord)
#   art/models/dex_ufo_beam.png   the picture on the tractor beam
#   sh tools/bl.sh art/model_src/dex_icons.py art/model_src/dex_ufo.py
from math import sin, cos, pi, tau
BODY, CHROME, DARK, WHITE = (.09, .09, .12), (.58, .62, .70), (.05, .05, .06), (.82, .81, .76)
HULL, PRIMER, RUST, TAPE = (.34, .40, .47), (.46, .30, .22), (.40, .17, .05), (.55, .55, .52)
ALIEN, RED, LIME, CYAN, ORANGE = (.36, .50, .26), (.70, .05, .04), (.45, .95, .20), (.30, .90, 1.0), (.95, .42, .04)


def along(o, x, z=0, y=0):
    o.rotation_euler = (0, pi / 2, 0); o.location = (x, y, z); return o


def die(c, s, turn):
    """A fuzzy die: white fur, red dots."""
    c = Vector(c)
    paint(chunk((s, s, s), c, turn, bevel=.3, wonk=.03), "fur", WHITE)
    M = Matrix.Rotation(turn[2], 3, "Z")
    for axis, pts in (((1, 0, 0), ((0, 0), (.25, .25), (-.25, -.25))), ((0, 0, 1), ((.22, .22), (-.22, -.22), (.22, -.22), (-.22, .22))), ((0, 1, 0), ((0, 0),)), ((0, -1, 0), ((.2, .2), (-.2, -.2)))):
        n = Vector(axis); u = Vector((0, 1, 0)) if abs(n.x) > .5 else Vector((1, 0, 0)); v = n.cross(u)
        for a, b in pts:
            paint(ball(s * .10, c + M @ (n * s * .50 + u * a * s + v * b * s), n=1), "flat", RED)


def dex_ufo():
    paint(chunk((.52, .30, .17), (.10, 0, .055), bevel=.48, wonk=0), "leather", BODY)                                # the fob
    paint(chunk((.54, .32, .035), (.10, 0, .055), bevel=.45, wonk=0), "silver", CHROME)                              # chrome waistline
    paint(lathe([(0, 0), (.075, 0), (.075, .02), (.06, .03), (0, .03)], 14), "silver", CHROME).location = (.21, 0, .128)
    lit(ball(.058, (.21, 0, .150), (1, 1, .55), n=2), LIME)                                                         # the saucer button
    lit(ring(.064, .012, (.21, 0, .166), (0, 0, 0), 16, 5), CYAN)
    for y, c in ((.062, RED), (-.062, ORANGE)):
        lit(chunk((.09, .08, .045), (.02, y, .135), bevel=.45, wonk=0), c)
    paint(along(lathe([(0, 0), (.062, 0), (.05, .07), (.035, .09), (0, .09)], 12), .34, .06), "silver", CHROME)          # aerial
    paint(tube([Vector((.42, 0, .06)), Vector((.70, 0, .06))], [.020, .014], 8), "silver", CHROME)
    for x, r in ((.52, .055), (.60, .043)):
        lit(ring(r, .010, (x, 0, .06), (0, pi / 2, 0), 14, 5), CYAN)
    lit(ball(.048, (.73, 0, .06), n=2), LIME)
    paint(ring(.085, .016, (-.23, 0, .055), (pi / 2, 0, 0), 16, 6), "silver", CHROME)                                 # key ring
    paint(tube([Vector((-.30, 0, .01)), Vector((-.34, -.02, -.09))], [.011, .011], 6), "silver", CHROME)
    die((-.355, -.035, -.155), .13, (.3, .2, .6))
    paint(tube([Vector((-.31, .01, .06)), Vector((-.43, .06, .04))], [.011, .011], 6), "silver", CHROME)
    paint(blob(.085, (-.48, .085, .03), (1, .9, 1.1), 2), "skin", ALIEN)                                             # a little alien on the chain
    for y in (.052, .122):
        paint(ball(.030, (-.55, .072 + (y - .087), .045), (.5, .8, 1.2), n=1), "flat", DARK)


def beam_picture():
    """The tractor beam's own light: see-through, brighter at the top, with bands and streaks."""
    w, h = 64, 256
    u = np.linspace(0, 1, w, endpoint=False)[None, :]; v = np.linspace(0, 1, h)[:, None]
    a = (.50 - .24 * v) + .12 * np.sin(v * 60) ** 8 + .10 * np.sin(u * tau * 6 + v * 3) ** 4 + .06 * np.sin(u * tau * 13 - v * 2) ** 2
    a = a * np.clip((1 - v) / .07, 0, 1) * np.clip(v / .03, 0, 1)
    img = np.dstack([np.ones((h, w))] * 3 + [np.clip(a, 0, 1)]).astype(np.float32)
    where = OUT.parent / "models"; where.mkdir(parents=True, exist_ok=True)
    b = oiio.ImageBuf(oiio.ImageSpec(w, h, 4, oiio.UINT8)); b.set_pixels(oiio.ROI(), img); b.write(str(where / "dex_ufo_beam.png"))


def dex_ufo_saucer():
    beam_picture()
    hull = [(0, -.55), (1.1, -.52), (2.1, -.34), (2.93, -.05), (3.02, .06), (2.9, .17), (2.25, .40), (1.55, .60), (1.32, .66), (0, .68)]
    paint(lathe(hull, 32), "metal", HULL, stains=.45, sharp=50)
    paint(ring(2.99, .10, (0, 0, .06), n=36, m=6), "metal", (.16, .18, .22))
    def on(r, a, up=0.0):
        z = .17 if r >= 2.9 else (.17 + (2.9 - r) / .65 * .23 if r >= 2.25 else (.40 + (2.25 - r) / .70 * .20 if r >= 1.55 else .62))
        return Vector((r * cos(a), r * sin(a), z + up))
    def panel(a0, a1, r0, r1, col, n=6):
        V, F = [], []
        rs = (r0, 2.25, r1) if r0 < 2.25 < r1 else (r0, r1)
        for r in rs:
            V += [tuple(on(r, a0 + (a1 - a0) * i / n, .035)) for i in range(n + 1)]
        for j in range(len(rs) - 1):
            for i in range(n):
                q = j * (n + 1) + i; F.append((q, q + n + 1, q + n + 2, q + 1))
        paint(mesh(V, F), "metal", col, stains=.3)
    panel(.55, 1.35, 1.65, 2.75, PRIMER)                       # a door from another saucer
    panel(-2.3, -1.85, 1.8, 2.5, (.20, .36, .30))
    for a, r, turn in ((-.62, 2.2, .5), (-.62, 2.2, -.9), (2.4, 2.4, .2)):                                              # duct tape
        d = Vector((cos(a + turn + 1.57), sin(a + turn + 1.57), 0)); p = on(r, a, .07)
        paint(tube([p - d * .42 - Vector((0, 0, .02)), p, p + d * .42 - Vector((0, 0, .02))], [.075] * 3, 4), "cloth", TAPE)
    for a in (-.35, -.12, .14, 3.4, 3.7):                                                                             # rust
        paint(blob(.20, on(2.55, a, -.03), (1, .8, .28), 2, wonk=.3, seed=int(a * 10) % 9), "stone", RUST)
    # licence plate on the nose
    paint(chunk((.12, 1.15, .44), (2.99, 0, .06), bevel=.15, wonk=0), "flat", WHITE)
    for y, w in ((-.40, .14), (-.18, .18), (.05, .12), (.24, .16), (.43, .10)):
        paint(chunk((.04, w, .20), (3.07, y, .06), bevel=.1, wonk=0), "flat", (.08, .12, .45))
    # open cockpit and its owner
    paint(lathe([(1.30, 0), (1.36, .02), (1.34, .30), (1.24, .36), (1.14, .30), (1.12, .02)], 28), "metal", (.20, .23, .28)).location = (0, 0, .62)
    paint(lathe([(0, 0), (1.14, 0), (0, .06)], 28), "leather", (.24, .10, .06)).location = (0, 0, .66)
    paint(blob(.52, (.05, 0, .92), (.8, 1.1, .9), 3), "cloth", (.55, .12, .10))                                        # shirt
    paint(blob(.70, (.22, 0, 1.86), (.95, 1.08, .95), 3), "skin", ALIEN, moles=4)                                       # big head
    for y in (-.33, .33):
        eye = ball(.27, (.78, y, 1.90), (.55, 1.0, .72), n=2); eye.rotation_euler = (-y * 1.1, 0, y * .75)
        paint(eye, "lens", (.02, .02, .04), glow=(.55, .85, 1.0))
    paint(tube([Vector((.80, -.18, 1.55)), Vector((.90, 0, 1.50)), Vector((.80, .18, 1.55))], [.035] * 3, 6), "flat", DARK)   # smug mouth
    paint(tube([Vector((.05, .42, 1.05)), Vector((.45, 1.02, 1.00)), Vector((.95, 1.28, .92))], [.17, .14, .12], 8), "cloth", (.55, .12, .10))    # elbow out of the window
    paint(blob(.18, (1.02, 1.32, .92), (1.2, 1, .8), 2), "skin", ALIEN)
    paint(ring(.34, .065, (.86, -.42, 1.04), (0, 1.05, 0), 18, 6), "leather", DARK)                                    # steering wheel
    paint(tube([Vector((.05, -.42, 1.05)), Vector((.55, -.66, .98)), Vector((.90, -.56, 1.16))], [.16, .13, .11], 8), "cloth", (.55, .12, .10))
    paint(tube([Vector((-1.0, -.75, .9)), Vector((-1.25, -.95, 2.35))], [.035, .02], 6), "silver", CHROME)                    # aerial
    paint(blob(.20, (-1.26, -.96, 2.45), (1, 1, 1), 2), "cloth", ORANGE)
    for a in (-.9, .9):                                                                                                 # headlights, one broken
        p = on(2.72, a, .02)
        paint(ball(.19, p, (1, 1, .7), n=2), "silver", CHROME)
        lit_part = ball(.13, p + Vector((cos(a) * .12, sin(a) * .12, .05)), n=2)
        paint(lit_part, "flat", (1, .95, .6) if a < 0 else (.10, .09, .08))


def dex_ufo_lights():
    for k in range(7):
        a = k * tau / 7 + .22
        r = 2.55
        lit(ball(.21, (r * cos(a), r * sin(a), .33), (1, 1, .75), n=1), CYAN)


def dex_ufo_dice():
    paint(tube([Vector((0, -.05, 0)), Vector((0, -.20, -.75))], [.035, .035], 6), "leather", DARK)
    paint(tube([Vector((0, .05, 0)), Vector((0, .28, -1.15))], [.035, .035], 6), "leather", DARK)
    die((0, -.27, -1.02), .60, (.35, .2, .4))
    die((0, .36, -1.45), .60, (-.3, .3, -.5))


BUILDINGS = {"dex_ufo": dex_ufo}
MODELS = {"dex_ufo_saucer": dex_ufo_saucer, "dex_ufo_lights": dex_ufo_lights, "dex_ufo_dice": dex_ufo_dice}
VIEW = {"dex_ufo": (48, 36)}
