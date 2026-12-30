# The Deep-Space Chrome Catfish Summoner with Heated Seats: a chrome catfish you hold by the belly, mouth first, with a
# portal in its throat, long whiskers, and a little red bucket seat on top with the heating on.
# A gun in the hand: barrel along +X, up +Z, the grip at 0,0,0.  (The big fish it calls: art/creature_src/dex_catfish.py)
#   sh tools/bl.sh art/model_src/dex_icons.py art/model_src/dex_catfish.py
from math import sin, cos, pi, tau
CHROME, BACK, DARK, RED = (.56, .62, .70), (.20, .27, .42), (.07, .07, .09), (.58, .08, .07)
TEAL, HOT = (.10, 1.0, .85), (1.0, .50, .08)


def along(o, x, z=0, y=0):
    o.rotation_euler = (0, pi / 2, 0); o.location = (x, y, z); return o


def dex_catfish():
    paint(chunk((.14, .12, .28), (-.02, 0, -.04), (0, -.28, 0), bevel=.3), "leather", DARK)                        # grip
    body = along(lathe([(0, 0), (.035, .02), (.07, .16), (.12, .38), (.175, .62), (.20, .84), (.19, .98), (.165, 1.06), (.12, 1.05), (0, .96)], 18), -.50, .18)
    paint(body, "silver", CHROME)
    paint(tube([Vector((-.46, 0, .22)), Vector((-.20, 0, .29)), Vector((.08, 0, .355)), Vector((.36, 0, .375))], [.02, .055, .075, .06], 8), "metal", BACK)     # the dark back
    lit(along(lathe([(0, 0), (.115, 0), (.115, .012), (0, .012)], 16), .51, .18), TEAL)                            # the portal in its throat
    lit(ring(.165, .020, (.555, 0, .18), (0, pi / 2, 0), 20, 5), TEAL)                                             # lips
    for s in (1, -1):
        paint(ball(.062, (.40, s * .135, .315), n=2), "bone", (.82, .80, .70))                                     # eyes: it don't like nobody
        paint(ball(.030, (.438, s * .158, .325), n=2), "flat", (.03, .03, .05))
        paint(chunk((.13, .09, .040), (.405, s * .140, .372), (s * .35, .22, -s * .25), bevel=.3, wonk=0), "metal", BACK)   # eyebrows
        paint(tube([Vector((.53, s * .12, .19)), Vector((.66, s * .24, .24)), Vector((.66, s * .33, .14)), Vector((.55, s * .36, .02)), Vector((.46, s * .33, -.06))], [.028, .022, .017, .012, .006], 7), "leather", BACK)
        paint(tube([Vector((.50, s * .08, .06)), Vector((.55, s * .10, -.05)), Vector((.50, s * .11, -.12))], [.017, .012, .006], 6), "leather", BACK)
        w = 1 if s < 0 else 0                                                                                     # (the fin on the holder's side lies flat)
        paint(mesh([(.12, s * .17, .14), (-.06, s * .165, .14), (-.20, s * (.19 + .11 * w), .02), (.02, s * (.19 + .08 * w), .04)], [(0, 1, 2, 3), (3, 2, 1, 0)]), "metal", BACK)   # side fins
    paint(mesh([(-.45, 0, .18), (-.66, 0, .40), (-.60, 0, .19), (-.68, 0, -.04)], [(0, 1, 2), (0, 2, 3), (2, 1, 0), (3, 2, 0)]), "metal", BACK)     # tail = stock
    paint(mesh([(.10, 0, .34), (-.16, 0, .30), (-.34, 0, .45)], [(0, 1, 2), (2, 1, 0)]), "metal", BACK)
    # the heated seat (ahead of the grip: the holder's head is above the back of the gun)
    paint(chunk((.20, .17, .055), (.30, 0, .400), bevel=.3), "leather", RED)
    paint(chunk((.060, .17, .20), (.19, 0, .490), (0, -.22, 0), bevel=.3), "leather", RED)
    paint(chunk((.050, .09, .065), (.165, 0, .605), (0, -.22, 0), bevel=.35), "leather", RED)
    for y in (-.045, .045):
        lit(chunk((.13, .022, .014), (.315, y, .432), bevel=0, wonk=0), HOT)
        lit(chunk((.014, .022, .13), (.225, y, .490), (0, -.22, 0), bevel=0, wonk=0), HOT)


BUILDINGS = {"dex_catfish": dex_catfish}


# ---- what the gun does: the hole in space on the ground (all radius 1 = 100 game units, lying flat)
def disc(r, z=0, n=36, wobble=0):
    V = [(0, 0, z)] + [(r * (1 + wobble * sin(5 * a)) * cos(a), r * (1 + wobble * sin(5 * a)) * sin(a), z) for a in (i * tau / n for i in range(n))]
    return mesh(V, [(0, 1 + i, 1 + (i + 1) % n) for i in range(n)])


def dex_catfish_deep():                                      # deep space, with a few stars in it
    colour(disc(1.0), (.015, .02, .07))
    rnd = random.Random(7)
    for k in range(22):
        a, r, s = rnd.random() * tau, rnd.random() ** .6 * .9, .012 + rnd.random() * .022
        colour(mesh([(r * cos(a) + s, r * sin(a), .012), (r * cos(a), r * sin(a) + s, .012), (r * cos(a) - s, r * sin(a), .012), (r * cos(a), r * sin(a) - s, .012)], [(0, 1, 2, 3)]), (.85, .92, 1.0))


def dex_catfish_swirl():                                     # three arms of a whirlpool, to spin
    for k in range(3):
        V, F, n = [], [], 18
        for i in range(n + 1):
            t = i / n; a = k * tau / 3 + t * 3.6; r = .10 + .92 * t; w = .015 + .10 * sin(pi * t)
            V += [((r - w) * cos(a), (r - w) * sin(a), .02), ((r + w) * cos(a), (r + w) * sin(a), .02)]
        for i in range(n):
            F.append((i * 2, i * 2 + 1, i * 2 + 3, i * 2 + 2))
        colour(mesh(V, F), (.10, 1.0, .85))


def dex_catfish_rim():
    o = ring(1.02, .075, (0, 0, .02), n=36, m=5); o.scale = (1, 1, .6); colour(o, (.10, 1.0, .85))


MODELS = {"dex_catfish_deep": dex_catfish_deep, "dex_catfish_swirl": dex_catfish_swirl, "dex_catfish_rim": dex_catfish_rim}
