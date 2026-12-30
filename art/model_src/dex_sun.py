# Certified Organic Angry Sun in a Jar: a pickle jar full of one furious baby sun, bolted on a wooden stock, held with an oven mitt.
#   dex_sun          in the hand (barrel +X, grip at 0,0,0)
#   dex_sun_ball     the sun itself (painted; drawn unlit with its own picture, so it shines by itself)
#   dex_sun_face     his face (looks +X; sits on the ball)
#   dex_sun_rays     his flames: a crown in the flat of Y and Z, turned about X (drawn glowing)
#   dex_sun_lid      the jar lid that flies off
#   sh tools/bl.sh art/model_src/dex_icons.py art/model_src/dex_sun.py
from math import sin, cos, pi, tau
WOOD, COPPER, TIN, DARK, CREAM = (.34, .17, .06), (.62, .26, .09), (.55, .58, .63), (.06, .05, .05), (.80, .76, .62)
SUN, HOT, WHITE, BROW, MOUTH = (1.0, .62, .05), (1.0, .30, .02), (.97, .96, .90), (.20, .03, .01), (.30, .01, .01)


def _sunskin(t, base, o):
    """Boiling orange: brighter in the middle of each bubble, red cracks between them."""
    a = noise3(t.p, 4.2 / t.size, t.seed); b = noise3(t.p, 9.0 / t.size, t.seed + 3)
    c = np.broadcast_to(np.array((1.0, .60, .02)), (len(a), 3)).copy()
    c = lerp(c, np.array((1.0, .86, .10)), smooth(.52, .72, a))
    c = lerp(c, np.array((1.0, .36, .0)), smooth(.48, .30, a))
    c = lerp(c, np.array((.86, .13, .0)), smooth(.045, .0, np.abs(b - .5)) * .8)
    return lerp(c, np.array((1.0, .40, .0)), smooth(.3, -.6, t.n[:, 2]) * .5)


artkit.KINDS["sunskin"] = _sunskin


def along(o, x, z=0, y=0):
    o.rotation_euler = (0, pi / 2, 0); o.location = (x, y, z); return o


def angry(c, r, s=1.0):
    """Eyes, brows and a mouth full of teeth on the +X side of a ball of radius r at c."""
    c = Vector(c); out = []
    def on(y, z, lift=1.0):
        y, z = y * r, z * r
        return c + Vector(((max(r * r - y * y - z * z, r * r * .05)) ** .5 * lift, y, z))
    for k in (1, -1):
        out.append(paint(ball(.20 * r, on(k * .35, .14, .97), (.55, 1, 1), n=2 if r > .5 else 1), "flat", WHITE))
        out.append(paint(ball(.085 * r, on(k * .29, .10, 1.10), (.6, 1, 1), n=2 if r > .5 else 1), "flat", DARK))
        out.append(paint(tube([on(k * .68, .52, 1.06), on(k * .40, .40, 1.14), on(k * .08, .22, 1.10)], [.055 * r, .09 * r, .06 * r], 8), "flat", BROW))
    top = [on(y, z, 1.04) for y, z in ((-.46, -.34), (-.24, -.20), (0, -.17), (.24, -.20), (.46, -.34))]
    bot = [on(y, z, 1.04) for y, z in ((-.46, -.34), (-.26, -.58), (0, -.66), (.26, -.58), (.46, -.34))]
    V = [tuple(p) for p in top] + [tuple(p) for p in bot[1:-1]] + [tuple(on(0, -.40, 1.07))]
    loop = [0, 1, 2, 3, 4, 7, 6, 5]
    F = [(loop[i], loop[(i + 1) % 8], 8) for i in range(8)]
    out.append(paint(mesh(V, F), "flat", MOUTH))
    for y, z, d in ((-.22, -.21, -1), (.02, -.18, -1), (.24, -.22, -1), (-.13, -.58, 1), (.14, -.57, 1)):
        a = on(y, z, 1.10); out.append(paint(spike(a, (.25, 0, d), .16 * r * s, .055 * r, n=6, rings=3), "flat", WHITE))
    out.append(paint(tube([top[0]] + top[1:], [.028 * r] * 5, 6), "flat", BROW))
    out.append(paint(tube(bot, [.028 * r] * 5, 6), "flat", BROW))
    return out


def dex_sun():
    paint(chunk((.19, .17, .26), (-.015, 0, -.03), (0, -.28, 0), bevel=.45), "cloth", (.62, .10, .08), plaid=True)      # oven mitt
    paint(ball(.07, (.085, -.075, .01), (1.2, .8, .8), n=2), "cloth", (.62, .10, .08), plaid=True)                       # its thumb
    paint(chunk((.21, .19, .07), (-.055, 0, -.165), (0, -.28, 0), bevel=.4), "cloth", CREAM)
    paint(chunk((.62, .19, .13), (.02, 0, .15), bevel=.25), "wood", WOOD)
    paint(chunk((.26, .15, .20), (-.37, 0, .11), (0, -.18, 0), bevel=.35), "wood", WOOD)
    paint(along(lathe([(0, 0), (.055, 0), (.055, .42), (.095, .50), (.105, .53), (.072, .535), (.04, .48), (0, .48)], 14), .30, .15), "metal", COPPER)
    for x in (.42, .50, .58):
        paint(ring(.068, .016, (x, 0, .15), (0, pi / 2, 0), 10, 5), "metal", TIN)
    lit(ball(.036, (.80, 0, .15), n=2), HOT)
    c = (.07, 0, .43)
    paint(lathe([(0, 0), (.215, 0), (.23, .03), (.20, .055), (0, .055)], 14), "metal", TIN).location = (.07, 0, .19)      # the jar's seat
    paint(lathe([(0, 0), (.20, 0), (.215, .025), (.215, .09), (.19, .11), (0, .12)], 14), "metal", (.66, .09, .06)).location = (.07, 0, .66)      # red pickle lid
    for k in range(5):                                       # what you see of the glass: thin shines, none in front of his face
        a = pi / 5 + k * tau / 5 + pi / 2
        lit(tube([Vector((.07 + cos(a) * r, sin(a) * r, z)) for r, z in ((.185, .24), (.232, .33), (.238, .50), (.215, .62), (.19, .67))], [.012] * 5, 4), (.55, .85, 1.0))
    lit(ball(.175, c, n=2), SUN)
    angry(c, .178)
    for k in range(6):
        a = k * tau / 6
        lit(spike((c[0] - .02, cos(a) * .16, c[2] + sin(a) * .16), (0, cos(a), sin(a)), .075, .035, n=6, rings=3), HOT)
    paint(chunk((.17, .012, .09), (.02, -.098, .14), bevel=.1, wonk=0), "flat", CREAM)                                     # ORGANIC label
    paint(blob(.028, (.02, -.108, .14), (1.4, .35, 1.0), 2), "flat", (.14, .50, .10))


def dex_sun_ball():
    paint(ball(1.0, n=4), "sunskin", SUN, sharp=180)


def dex_sun_face():
    angry((0, 0, 0), 1.0, 1.25)


def dex_sun_rays():
    n = 11
    for k in range(n):
        a = k * tau / n; long = 1.0 if k % 2 == 0 else .62
        d = Vector((0, cos(a), sin(a))); side = Vector((0, -sin(a), cos(a)))
        base, tip = d * .86, d * (1.05 + .72 * long) + side * .28 * long
        mid = d * (1.05 + .30 * long) - side * .03
        lit(tube([base, mid, tip], [.22, .13 * long + .03, .006], 6), HOT)


def dex_sun_lid():
    paint(lathe([(0, 0), (.50, 0), (.54, .06), (.54, .22), (.47, .27), (0, .30)], 20), "metal", (.66, .09, .06))


BUILDINGS = {"dex_sun": dex_sun}
MODELS = {"dex_sun_ball": dex_sun_ball, "dex_sun_face": dex_sun_face, "dex_sun_rays": dex_sun_rays, "dex_sun_lid": dex_sun_lid}
VIEW = {"dex_sun": (38, 24)}
