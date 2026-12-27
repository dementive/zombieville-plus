# Small things for our own creatures (pack `people`): a bow, a flower, a plaster, a rubber duck ... each one made for one place on one creature and fixed to the part that is there.
#   sh tools/bl.sh modelkit art/model_src/people_beasts.py [b_slime ...]      then: sh tools/bl.sh peoplebeast fit [slime ...]  and  sh tools/bl.sh peoplebeast atlas
# A thing is built at the origin (+Z = away from the skin, +X = up along it), then put where a look from outside meets the creature: ("top", x, y), ("front", y, z), ("back", y, z), ("left", x, z), ("right", x, z).
import numpy as np, json
from pathlib import Path as _P
_src = _P("art/model_src/people.py").read_text(encoding="utf-8"); exec(compile(_src.split("# ------------------------------------------------------------------------------------------------ on the head")[0], "people.py", "exec"), globals())
from peoplebeast import Beast
from mathutils.bvhtree import BVHTree
C = dict(red=(.44, .09, .08), blue=(.12, .24, .44), pink=(.52, .28, .36), cream=(.54, .52, .46), teal=(.10, .32, .34), purple=(.28, .14, .38), orange=(.52, .22, .06), green=(.13, .32, .16), black=(.10, .095, .11), brown=(.28, .16, .08), sky=(.28, .42, .54), lilac=(.40, .33, .50), brick=(.40, .15, .09))
UP = Vector((0, 0, 1))
def tf(objs, M):
    bpy.context.view_layer.update()
    for o in objs: o.data.transform(M @ o.matrix_world); o.matrix_world = Matrix(); o.data.update()
# ------------------------------------------------------------------------------------------------ the things
def bow(s, c="red"):
    for k in (1, -1):
        P = [Vector((0, k * .01, .030)), Vector((.012, k * .055, .040)), Vector((.018, k * .115, .046)), Vector((.012, k * .150, .040))]; o = tube(P, [.020, .046, .066, .046], 10); [setattr(v, "co", Vector((v.co.x, v.co.y, .036 + (v.co.z - .036) * .52))) for v in o.data.vertices]; paint(o, "cloth", C[c]); paint(tube([Vector((-.01, k * .015, .022)), Vector((-.060, k * .045, .022)), Vector((-.125, k * .070, .016))], [.018, .024, .030], 6), "cloth", tuple(q * .8 for q in C[c]))
    paint(chunk((.055, .055, .050), (0, 0, .034), bevel=.45), "cloth", tuple(q * .72 for q in C[c]))
def flower(s, c="pink"):
    for k in range(6): a = k * math.tau / 6; o = blob(.052, (0, 0, 0), (1.3, .92, .34), 2, 0); o.data.transform(Matrix.Translation((math.cos(a) * .066, math.sin(a) * .066, .026)) @ Matrix.Rotation(a, 4, "Z") @ Matrix.Rotation(-.22, 4, "Y")); paint(o, "cloth", C[c])
    paint(ball(.040, (0, 0, .034), (1, 1, .62)), "cloth", (.42, .22, .06) if c != "orange" else (.24, .12, .08))
    for k in (150, 215): a = R_(k); o = blob(.050, (0, 0, 0), (1.7, .7, .2), 2, 0); o.data.transform(Matrix.Translation((math.cos(a) * .11, math.sin(a) * .11, .012)) @ Matrix.Rotation(a, 4, "Z")); paint(o, "cloth", (.14, .30, .12))
def star(s, c="cream"):
    n = 10; f = lambda r, z: [Vector((math.cos(i * math.tau / n) * r * (1 if i % 2 == 0 else .50), math.sin(i * math.tau / n) * r * (1 if i % 2 == 0 else .50), z)) for i in range(n)]
    paint(slab([f(.112, .004), f(.112, .020), f(.050, .040), [Vector((0, 0, .044))] * n], [f(.108, -.010), f(.100, -.010), f(.05, -.010), [Vector((0, 0, -.010))] * n]), "silver", STUFF.silver if c == "silver" else C[c]); [paint(ball(.016, (math.cos(i * math.tau / 5) * .100, math.sin(i * math.tau / 5) * .100, .014)), "silver", tuple(q * .85 for q in (STUFF.silver if c == "silver" else C[c]))) for i in range(5)]
def badge(s, c="sky"):
    paint(cone(.092, .078, .030, (0, 0, .008), (0, 0, 0), 20), "chitin", C[c]); [paint(ball(.013, (.024, k * .028, .024), (1.5, 1, .5)), "chitin", (.09, .08, .10)) for k in (1, -1)]; paint(tube([Vector((-.012 - .026 * (1 - abs(q) ** 2), q * .046, .024)) for q in (-1, -.5, 0, .5, 1)], [.007] * 5, 6), "chitin", (.09, .08, .10))
def partyhat(s, c="purple"):
    o = lathe([(.088, -.012), (.092, .0), (.070, .07), (.044, .15), (.018, .225), (0, .245)], 16); paint(o, "silk", C[c], stripes=(C["cream"], 3.0), sharp=60); paint(rough(blob(.036, (0, 0, .245), (1, 1, 1), 3), .010, 40), "fur", C["orange" if c != "orange" else "blue"])
def propeller(s, c="red"):
    paint(cone(.075, .055, .034, (0, 0, .006), (0, 0, 0), 16), "cloth", C[c]); paint(cone(.012, .010, .085, (0, 0, .055), (0, 0, 0), 8), "metal", STUFF.steel)
    for k in (1, -1): o = blob(.070, (0, 0, 0), (.42, 1.55, .13), 2, 0); o.data.transform(Matrix.Translation((0, k * .098, .104)) @ Matrix.Rotation(k * .35, 4, "Y")); paint(o, "chitin", C["sky"] if k > 0 else C["orange"])
    paint(ball(.020, (0, 0, .106)), "chitin", C["cream"])
def duck(s, c=None):
    y = (.54, .27, .05); paint(blob(.092, (0, 0, .058), (1.25, .92, .78), 3, .02), "chitin", y); paint(blob(.064, (.055, 0, .150), (1, 1, .96), 3, .01), "chitin", y); paint(blob(.036, (-.108, 0, .098), (1, .8, .7), 2, .0), "chitin", y); o = blob(.032, (.118, 0, .142), (1.1, 1.2, .42), 2, 0); paint(o, "chitin", (.48, .11, .05))
    for k in (1, -1): paint(ball(.012, (.098, k * .034, .168)), "chitin", (.08, .07, .09)); paint(blob(.050, (-.018, k * .076, .068), (1.2, .4, .7), 2, 0), "chitin", tuple(q * .88 for q in y))
def umbrella(s, c="teal"):
    paint(cone(.008, .007, .20, (0, 0, .088), (0, 0, 0), 8), "wood", (.46, .34, .20)); n = 16; A = [[Vector((math.cos(i * math.tau / n) * r, math.sin(i * math.tau / n) * r, z + (.012 if i % 2 else 0) * (r > .06))) for i in range(n)] for r, z in ((.150, .118), (.105, .150), (.055, .178), (.0, .196))]; B = [[p - Vector((0, 0, .012)) for p in r] for r in A]; o = slab(A, B); paint(o, "silk", C[c], stripes=(C["cream"], 5.0)); paint(ball(.014, (0, 0, .200)), "chitin", C["red"])
def mushroom(s, c="red"):
    for x, y, k in ((0, 0, 1), (.062, .050, .62), (-.045, .062, .48)):
        paint(tube([(x, y, -.012), (x, y, .05 * k), (x + .006, y, .095 * k)], [.026 * k, .022 * k, .020 * k], 8), "cloth", (.52, .48, .38)); o = lathe([(.0, .080 * k), (.060 * k, .078 * k), (.074 * k, .090 * k), (.064 * k, .122 * k), (.036 * k, .146 * k), (0, .154 * k)], 14); tf([o], Matrix.Translation((x + .006, y, 0))); paint(o, "chitin", C[c])
        for a, r, z in ((20, .050, .134), (140, .046, .136), (260, .052, .132), (80, .0, .154)): paint(ball(.013 * k, (x + .006 + math.cos(R_(a)) * r * k, y + math.sin(R_(a)) * r * k, z * k), (1, 1, .5)), "chitin", (.55, .53, .47))
def snail(s, c="brown"):
    b = (.44, .38, .26); paint(tube([Vector((-.115, 0, .010)), Vector((-.06, 0, .020)), Vector((.03, 0, .022)), Vector((.085, 0, .030)), Vector((.115, 0, .072))], [.012, .028, .032, .030, .026], 8), "gel", b); [paint(tube([Vector((.115, k * .010, .085)), Vector((.132, k * .026, .128))], [.007, .006], 6), "gel", b) for k in (1, -1)]; [paint(ball(.013, (.134, k * .027, .134)), "chitin", (.09, .08, .1)) for k in (1, -1)]
    P = []; [P.append(Vector((-.020 + math.cos(t) * r, .0, .088 + math.sin(t) * r))) for t, r in ((q * .55 - 1.2, .066 * (1 - q / 20)) for q in range(18))]; o = tube(P, [.036 * (1 - i / 26) for i in range(18)], 9); paint(o, "chitin", C[c])
def cherry(s, c="red"): paint(blob(.066, (0, 0, .048), (1, 1, .94), 3, .01), "gel", (.42, .05, .07)); paint(tube([Vector((0, 0, .105)), Vector((.012, .012, .155)), Vector((.045, .025, .200))], [.007, .006, .007], 6), "wood", (.20, .24, .10))
def feather(s, c="brick"):
    L = .30; up = Vector((.92, 0, .36)).normalized(); c_ = [up * L * t + Vector((0, .10 * t * t, 0)) + Vector((0, 0, .008)) for t in (0, .2, .4, .6, .8, 1)]; paint(tube(c_, [.010, .009, .008, .007, .006, .004], 6), "cloth", C["cream"]); side = Vector((0, 1, 0)); out = side.cross(up).normalized(); A = [[q + side * w * u + out * (.010 * (1 - u * u) + .002) - up * .03 * abs(u) for u in (-1, -.5, 0, .5, 1)] for q, w in zip(c_[1:], (.030, .052, .056, .044, .010))]; paint(slab(A, [[v - out * .012 for v in r] for r in A], False), "fur", C[c]); paint(ball(.026, (0, 0, .010)), "silver", STUFF.silver)
def butterfly(s, c="blue"):
    paint(tube([Vector((-.05, 0, .022)), Vector((.0, 0, .028)), Vector((.05, 0, .026))], [.010, .015, .012], 8), "fur", (.12, .10, .11))
    for k in (1, -1):
        for x, w, l, t in ((.034, .058, 1.45, .5), (-.034, .044, 1.3, .35)): o = blob(w, (0, 0, 0), (.92, l, .12), 2, 0); o.data.transform(Matrix.Rotation(k * t, 4, "X") @ Matrix.Translation((x, k * w * l * .92, .026))); paint(o, "silk", C[c]); o = ball(w * .36, (0, 0, 0), (1, 1, .3)); tf([o], Matrix.Rotation(k * t, 4, "X") @ Matrix.Translation((x, k * w * l * 1.15, .034))); paint(o, "silk", C["cream"])
        paint(tube([Vector((.052, k * .004, .030)), Vector((.088, k * .026, .052))], [.004, .005], 5), "fur", (.12, .10, .11))
# lying on the skin like a sticker: every point is laid on the creature itself
def lay(hit, w, h, turn=0, rise=.013, m=9, n=7, corner=3.2):
    """A soft patch w wide and h high, laid on the skin."""
    A, B = [], []
    for i in range(n):
        v = -1 + 2 * i / (n - 1); ra, rb = [], []
        for j in range(m): u = -1 + 2 * j / (m - 1); k = max(abs(u), abs(v)); r = (abs(u) ** corner + abs(v) ** corner) ** (1 / corner); q = k / r if r > 1e-6 else 1; x, y = v * q * h / 2, u * q * w / 2; a = R_(turn); p, nn = hit(x * math.cos(a) - y * math.sin(a), x * math.sin(a) + y * math.cos(a)); ra.append(p + nn * (rise * (1 - .75 * k ** 4))); rb.append(p - nn * .012)
        A.append(ra); B.append(rb)
    return slab(A, B, False)
def plaster(s, c=None, hit=None):
    for t in (42, -42): paint(lay(hit, .070 * s, .235 * s, t, .012 if t > 0 else .017), "cloth", (.50, .36, .25)); 
    o = lay(hit, .062 * s, .062 * s, 42, .024, 5, 5); paint(o, "cloth", (.55, .46, .36))
def patch(s, c="brick", hit=None):
    paint(lay(hit, .20 * s, .19 * s, 8, .012), "cloth", C[c]); 
    for k in range(12):
        a = k * math.tau / 12 + .26; r = .108 * s; q = [Vector((math.cos(a) * r * e, math.sin(a) * r * e, 0)) for e in (.80, 1.16)]; P = []
        for v in q: p, nn = hit(v.x, v.y); P.append(p + nn * .012)
        paint(tube(P, [.0075 * s] * 2, 5), "cloth", C["cream"] if c != "cream" else C["brick"])

LAID = (plaster, patch)
# ------------------------------------------------------------------------------------------------ who may wear what, and where
WHERE = {
 "area52_cactus": [(bow, "red", "front", 0, .70, 1.25), (plaster, None, "front", .16, 1.55, .9), (partyhat, "purple", "top", .02, .55, 1.1), (snail, "brown", "right", .02, .60, 1.0)],
 "area52_cow": [(flower, "pink", "top", .12, .0, 1.0), (plaster, None, "left", .0, .82, 1.15), (butterfly, "blue", "back", .10, 1.05, 1.1), (patch, "orange", "right", .0, .72, 1.1)],
 "area52_coyote": [(bow, "pink", "top", .56, .23, .8), (plaster, None, "left", -.05, .74, .95), (butterfly, "teal", "top", -.40, .0, .9), (flower, "orange", "top", .56, -.22, .75)],
 "area52_grey": [(flower, "pink", "front", .05, 1.22, .8), (star, "silver", "front", .0, .54, .75), (plaster, None, "back", .06, .88, .9)],
 "area52_hazmat": [(duck, None, "top", -.03, .0, 1.15), (badge, "sky", "front", -.20, .72, .95), (flower, "red", "back", .02, 1.30, 1.0), (propeller, "red", "top", -.03, .0, 1.2)],
 "area52_jockey": [(flower, "red", "front", .02, 1.60, .75), (plaster, None, "back", .08, .95, .95), (badge, "sky", "front", .0, .70, .8)],
 "beach_crab": [(umbrella, "teal", "top", -.08, .0, 1.2), (bow, "pink", "top", -.06, .0, 1.1), (plaster, None, "back", .05, .68, 1.0), (partyhat, "orange", "top", -.08, .0, 1.1)],
 "beach_floatie": [(duck, None, "top", .05, -.02, .95), (umbrella, "orange", "top", .04, -.02, 1.0), (star, "orange", "top", .36, .20, .8), (propeller, "blue", "top", .05, -.02, 1.0)],
 "beach_guard": [(flower, "orange", "front", .12, 1.45, .9), (star, "cream", "front", -.09, .92, .6), (bow, "blue", "top", .02, .0, 1.0)],
 "beach_surfer": [(flower, "pink", "top", .06, -.17, .9), (star, "orange", "top", .62, .0, .95), (patch, "brick", "top", -.62, .0, .95), (umbrella, "teal", "top", -.02, -.17, .95)],
 "beach_tourist": [(flower, "red", "front", .06, 1.90, .8), (badge, "sky", "front", .27, 1.0, .8), (plaster, None, "back", .08, 1.45, 1.0), (umbrella, "red", "top", .10, .0, .95)],
 "carnival_car": [(duck, None, "top", .52, .0, 1.0), (flower, "pink", "left", -.30, .50, 1.1), (plaster, None, "right", -.30, .50, 1.15), (bow, "blue", "back", .0, .52, 1.2)],
 "carnival_dog": [(bow, "blue", "top", -.10, .0, .95), (plaster, None, "left", .0, .42, .85), (partyhat, "teal", "top", .05, .0, .9), (flower, "orange", "back", .0, .82, .7)],
 "carnival_mime": [(flower, "pink", "front", .10, 1.29, .7), (plaster, None, "back", .10, .85, .95), (bow, "blue", "front", .0, .64, .62), (butterfly, "orange", "top", -.06, .10, .8)],
 "carnival_sad": [(badge, "sky", "front", .20, .60, .85), (patch, "orange", "front", -.20, .38, 1.0), (plaster, None, "back", .10, 1.10, .95), (bow, "pink", "back", .0, .62, 1.1)],
 "carnival_stilts": [(flower, "orange", "front", .08, 2.16, .7), (patch, "teal", "front", -.13, .80, .8), (plaster, None, "back", .06, 1.86, .9), (butterfly, "blue", "back", .0, 1.40, .9)],
 "carnival_strongman": [(bow, "pink", "back", .0, 1.60, .95), (plaster, None, "front", .20, 1.12, .95), (butterfly, "blue", "top", .06, .0, .9), (star, "silver", "back", .16, 1.02, .8)],
 "carnival_tiny": [(badge, "sky", "back", .0, .30, .7), (plaster, None, "back", .12, .58, .9), (flower, "red", "front", .02, .82, .55)],
 "freaks_baby": [(bow, "pink", "front", .0, 1.40, .75), (patch, "teal", "back", .0, .92, 1.0), (plaster, None, "right", .02, 1.22, .75), (star, "cream", "back", .0, 1.05, .8)],
 "freaks_couch": [(duck, None, "top", .22, .49, 1.0), (patch, "orange", "back", .18, 1.05, 1.3), (flower, "pink", "back", -.15, 1.10, 1.1), (snail, "brown", "top", .15, -.49, 1.0)],
 "freaks_gnome": [(flower, "pink", "front", .02, .82, .62), (patch, "orange", "back", .0, .80, .8), (snail, "brown", "back", .02, .84, .72), (butterfly, "blue", "left", -.02, .80, .7)],
 "freaks_gnome2": [(flower, "orange", "front", .02, .82, .62), (patch, "brick", "back", .0, .80, .8), (mushroom, "red", "back", .0, .82, .6), (butterfly, "orange", "left", -.02, .80, .7)],
 "freaks_grill": [(bow, "red", "front", .0, .52, 1.05), (plaster, None, "back", .10, 1.02, 1.1), (flower, "pink", "back", -.12, 1.0, 1.1), (star, "silver", "front", .20, .62, .75)],
 "freaks_mailbox": [(duck, None, "top", -.18, .0, 1.1), (flower, "red", "left", .05, 1.02, 1.0), (snail, "brown", "top", -.16, .0, 1.1), (butterfly, "blue", "back", .0, 1.05, 1.1)],
 "freaks_mower": [(flower, "pink", "back", .0, .62, .95), (plaster, None, "top", .36, .0, .85), (duck, None, "top", .36, .02, .85)],
 "freaks_paperboy": [(flower, "red", "front", .24, 1.31, .65), (propeller, "red", "top", .03, .20, .95), (badge, "sky", "back", .12, .74, .75), (feather, "brick", "left", .02, 1.30, .8)],
 "freaks_vacuum": [(bow, "red", "front", .0, .64, .9), (plaster, None, "front", .12, 1.10, .75), (flower, "pink", "front", -.09, 1.12, .7), (duck, None, "top", .22, .0, .75)],
 "frost_boney": [(flower, "red", "front", .10, 1.50, .7), (badge, "sky", "front", .0, 1.51, .7), (plaster, None, "back", .06, 1.18, .95)],
 "frost_ginger": [(cherry, "red", "top", .02, -.02, .95), (bow, "pink", "back", .0, 1.10, 1.0), (plaster, None, "front", -.12, .55, .7), (star, "cream", "back", .0, .72, .95)],
 "frost_penguin": [(star, "silver", "front", .16, .58, .7), (plaster, None, "back", .06, .55, 1.0), (flower, "pink", "back", .08, .94, .8), (bow, "blue", "back", .0, .92, .8)],
 "frost_skier": [(flower, "pink", "back", .10, 1.32, .75), (star, "silver", "front", .10, .80, .55), (feather, "brick", "left", .14, 1.33, .85)],
 "frost_snowman": [(flower, "red", "front", .08, 1.44, .65), (feather, "brick", "left", .05, 1.44, .9), (plaster, None, "front", -.14, .40, 1.05), (bow, "pink", "back", .0, 1.10, 1.0)],
 "graves_bog": [(mushroom, "red", "top", .10, .0, 1.15), (flower, "pink", "top", .12, .08, 1.0), (plaster, None, "front", .18, .95, .95), (snail, "brown", "top", .14, .0, 1.1)],
 "graves_bones": [(bow, "pink", "top", .02, .0, 1.05), (partyhat, "purple", "top", .0, .0, 1.1), (plaster, None, "back", .10, 1.38, 1.0), (propeller, "red", "top", .0, .0, 1.1)],
 "graves_coffin": [(flower, "red", "front", .0, .62, 1.25), (mushroom, "red", "back", .12, .60, 1.1), (snail, "brown", "back", -.05, .90, 1.2), (plaster, None, "front", .16, .92, 1.1)],
 "graves_ghost": [(bow, "pink", "back", .0, 1.12, 1.15), (partyhat, "orange", "top", .0, .0, 1.1), (patch, "brick", "back", .12, .75, 1.1), (flower, "red", "top", .10, .08, .95)],
 "graves_hand": [(plaster, None, "back", .0, .34, .65), (flower, "pink", "left", -.22, .32, .7), (butterfly, "blue", "top", .16, .02, .75)],
 "graves_scarecrow": [(flower, "red", "front", .08, 1.44, .75), (feather, "brick", "left", .02, 1.44, .95), (patch, "teal", "back", .0, .62, 1.0), (butterfly, "blue", "back", .05, 1.44, .85)],
 "slime": [(mushroom, "red", "top", -.36, .0, 1.2), (duck, None, "top", -.36, .02, 1.15), (plaster, None, "front", -.26, .52, 1.15), (snail, "brown", "back", .05, .60, 1.2)],
 "spider": [(bow, "red", "back", .0, .58, 1.25), (plaster, None, "left", -.42, .60, 1.1), (flower, "pink", "right", -.42, .62, 1.05)],
}
MODELS, _B = {}, {}
def _beast(n):
    if n not in _B:
        b = Beast(n); f = b.rest(); V, T, W, k = [], [], [], 0
        for i, p in enumerate(b.parts): q = b.at(f, i, p["v"]); V.append(q); T.append(p["t"][:, ::1] + k); W += [i] * len(p["t"]); k += len(q)
        b.tree = BVHTree.FromPolygons(np.concatenate(V).tolist(), np.concatenate(T).tolist()); b.who = W; _B[n] = b
    return _B[n]
DIR = dict(top=((0, 0, -1), lambda a, b: (a, b, 4)), front=((-1, 0, 0), lambda a, b: (4, a, b)), back=((1, 0, 0), lambda a, b: (-4, a, b)), left=((0, -1, 0), lambda a, b: (a, 4, b)), right=((0, 1, 0), lambda a, b: (a, -4, b)))
def make(n, fn, c, side, a, b_, s):
    def f():
        b = _beast(n); d, o = DIR[side]; d = Vector(d); O = Vector(o(a, b_)); u = UP if side != "top" else Vector((1, 0, 0)); v = d.cross(u).normalized(); r = .035 * s; h0 = b.tree.ray_cast(O, d)
        if h0[0] is None: raise SystemExit(f"{n} {fn.__name__}: nothing there")
        i = b.who[h0[2]]; N = Vector()
        for x, y in ((0, 0), (r, 0), (-r, 0), (0, r), (0, -r), (r, r), (-r, -r), (r, -r), (-r, r)):
            h = b.tree.ray_cast(O + u * x + v * y, d)
            if h[0] is not None and b.who[h[2]] == i: N += h[1] if h[1].dot(d) < 0 else -h[1]
        N.normalize()
        if side == "top": N = (N + UP * .6).normalized()
        X = (u - N * N.dot(u)).normalized(); Y = N.cross(X); M = Matrix(((X.x, Y.x, N.x, h0[0].x), (X.y, Y.y, N.y, h0[0].y), (X.z, Y.z, N.z, h0[0].z), (0, 0, 0, 1)))
        if fn in LAID:
            def hit(x, y):
                p = M @ Vector((x, y, 0)); best = b.tree.ray_cast(p + N * .12, -N, .30)
                if best[0] is None or b.who[best[2]] != i: q = b.tree.find_nearest(p); best = q if q[0] is not None else (p, N, 0, 0)
                nn = best[1] if best[1].dot(N) > 0 else -best[1]; return best[0], (nn + N * .8).normalized()
            fn(s, c, hit) if c else fn(s, hit=hit)
        else:
            fn(s, c) if c else fn(s); lift = 0; bpy.context.view_layer.update()
            # sits on the highest skin under its foot, so that no bump of the creature comes through
            for q in range(12): w = .045 * s; p = M @ Vector((math.cos(q * .5236) * w, math.sin(q * .5236) * w, 0)); h = b.tree.ray_cast(p + N * .10, -N, .2); lift = max(lift, min((h[0] - p).dot(N), .025) if h[0] is not None else 0)
            tf([o for o in bpy.context.scene.objects if o.type == "MESH"], M @ Matrix.Translation((0, 0, lift * .7)) @ Matrix.Scale(s, 4))
        R, t = b.mat(b.rest(), i); I = Matrix([[*R[k], t[k]] for k in range(3)] + [[0, 0, 0, 1]]).inverted(); tf([o for o in bpy.context.scene.objects if o.type == "MESH"], I)
        PLACES[f"people_b_{n}_{fn.__name__}"] = i; P = _P("art/models/people_b_places.json"); D = json.loads(P.read_text()) if P.exists() else {}; D[f"people_b_{n}_{fn.__name__}"] = i; P.write_text(json.dumps(D, indent=0))
    return f
PLACES = {}
for _k, _l in WHERE.items():
    for _q in _l: MODELS[f"people_b_{_k}_{_q[0].__name__}"] = make(_k, *_q)
