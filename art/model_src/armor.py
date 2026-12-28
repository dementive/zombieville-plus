"""Body armor for the 22 player characters: five ranks, every one made to measure for every character.
Everything is modelled FLAT on sheets (tools/bodykit.py: Canvas) and then wrapped round each character's own clothes, so one
design and one texture fit everybody and nothing is ever inside a jacket.

  sh tools/bl.sh art/model_src/armor.py design [1 2 ..]            model and paint the ranks (texture + shapes)
  sh tools/bl.sh art/model_src/armor.py settle Name [1 2 ..]       find the best place for the big things on one character (all poses)
  sh tools/bl.sh art/model_src/armor.py seen [Name ...]            how much of the shoulder pieces shows from in front
  sh tools/bl.sh art/model_src/armor.py fit [Name ...]             wrap them on the characters, check all recorded poses, print the worst
  sh tools/bl.sh art/model_src/armor.py join                       write the game files (mods/ZombievillePlus/packs/armor/art)
  sh tools/bl.sh art/model_src/armor.py poster folder              the show pictures, from a run of tests/packs/armor_show.lua
  sh tools/bl.sh art/model_src/armor.py show out.png rank Name ... pictures (front, side, back, from the game's camera)
Sheets:  chest: x runs round the body (0 = front, +left, .785 = middle of the back), y = up.   belt: same, further down.
         padL, padR, back: the big things, not flat: drawn in their own space, see bodykit.Loose.   arm: round the forearm, y+ = towards the elbow."""
import bpy, json, math, shutil, sys, tempfile
from pathlib import Path
import numpy as np
ROOT = Path(__file__).resolve().parent.parent.parent; sys.path.insert(0, str(ROOT / "tools"))
import OpenImageIO as oiio
import artkit
from modelkit import Corners, mesh, text as raw_text
from artkit import paint, lerp, smooth, tones, noise3, CLOTH, STUFF
from bodykit import *
TEMP = Path(tempfile.gettempdir()) / "zcore_armor"; TEMP.mkdir(exist_ok=True)
OUT = ROOT / "mods/ZombievillePlus/packs/armor/art"
MASTER, SIZE, BIG = "Survivor", 1024, 3                                                          # painted three times as big: artkit's edge strips come out finer and unbroken
BACK = .785                                                                                   # x of the middle of the back



# ------------------------------------------------------------------------------------------ where things sit on a character
PLACED = ROOT / "art/model_src/armor_places"                                                   # where the big things sit, per character and rank: found by `settle`
START = {"pad": dict(x=-.24, y=.28, z=.0, droop=25, turn=30, size=1.), "back": dict(z=-.14, out=.27, tilt=22, size=1.)}
def loose(doll, rank, pads=None, back=None):
    """The places of the shoulder pieces and of the thing on the back."""
    f = PLACED / f"{doll.name}.json"; P = json.loads(f.read_text()).get(str(rank), {}) if f.exists() else {}; a = pads or P.get("pad") or START["pad"]; b = back or P.get("back") or START["back"]
    return {"padL": Loose.blade(doll, 1, **a), "padR": Loose.blade(doll, -1, **(P.get("padR") or a if not pads else a)), "back": Loose.back(doll, **b), "footL": P.get("footL", (-.3, .1, 0)), "footR": P.get("footR", (-.3, -.1, 0))}

# ------------------------------------------------------------------------------------------ flat shapes
HERE = ["back", "back"]                                                                      # sheet, and which part of the armor it belongs to
def piece(sheet, part=None): HERE[:] = [sheet, part or sheet]
def keep(o, glow=False):
    o.data.transform(o.matrix_world); o.matrix_world.identity(); o["sheet"], o["part"] = HERE[0], HERE[1] + ("_glow" if glow else ""); o.name = f"{HERE[1]}_{len(bpy.data.objects):03d}"; return o
def ccw(p):
    p = np.asarray(p, float); q = np.roll(p, -1, 0); return p if (p[:, 0] * q[:, 1] - q[:, 0] * p[:, 1]).sum() > 0 else p[::-1]
def fine(p, step=.035):
    out = []
    for a, b in zip(p, np.roll(p, -1, 0)): n = max(1, int(np.ceil(np.linalg.norm(b - a) / step))); out += [a + (b - a) * i / n for i in range(n)]
    return np.array(out)
def shape(pts, r=.015, n=3, step=.035):
    """Outline through these corners, every corner rounded; r may be a list."""
    p = ccw(pts); R = np.broadcast_to(r, len(p)); out = []
    for i in range(len(p)):
        a, b, c = p[i - 1], p[i], p[(i + 1) % len(p)]; u, v = a - b, c - b; lu, lv = np.linalg.norm(u), np.linalg.norm(v); k = min(R[i], lu * .48, lv * .48)
        if k < .002: out.append(b); continue
        s, e = b + u / lu * k, b + v / lv * k; out += [(1 - t) ** 2 * s + 2 * t * (1 - t) * b + t * t * e for t in np.linspace(0, 1, n + 1)]
    return fine(np.array(out), step)
def rect(w, h, r=.015, at=(0, 0), turn=0, n=3): return spin(shape([(-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2)], r, n), at, turn)
def disc(w, h=None, at=(0, 0), n=16): a = np.arange(n) / n * math.tau; return np.stack([np.cos(a) * w / 2 + at[0], np.sin(a) * (h or w) / 2 + at[1]], 1)
def spin(p, at=(0, 0), turn=0): a = math.radians(turn); return np.asarray(p) @ np.array([[math.cos(a), math.sin(a)], [-math.sin(a), math.cos(a)]]) + at
def move(p, x=0, y=0, sx=1, sy=1): return ccw(np.asarray(p) * [sx, sy] + [x, y])
def inset(p, d):
    e = np.roll(p, -1, 0) - p; e /= np.maximum(np.linalg.norm(e, axis=1, keepdims=True), 1e-9); n = np.stack([-e[:, 1], e[:, 0]], 1); m = n + np.roll(n, 1, 0); m /= np.maximum((m * m).sum(1, keepdims=True), .5) / 2; return p + m * d / 2 * 1.0

def slab(p, t, bevel=.005, rings=2, dome=0, z=0, glow=False, hollow=0, lean=0):
    """A chunky plate with this outline: thickness t, a bevelled edge, optionally bulging in the middle (dome), hollow like a tray, or thicker at the top (lean)."""
    p = ccw(p); n = len(p); mid = p.mean(0); V, L = [], []
    def layer(q, h): L.append(range(len(V), len(V) + n)); V.extend(np.column_stack([q, np.broadcast_to(h, n) + lean * (q[:, 1] - mid[1])]))
    bump = lambda s: dome * (1 - s ** 2.2)
    layer(inset(p, min(.012, np.ptp(p, 0).min() * .25)), z); layer(p, z); layer(p, z + t - bevel); q = inset(p, bevel); layer(q, z + t)
    if hollow: q = inset(p, bevel + .006); layer(q, z + t); q = inset(p, bevel + .010); layer(q, z + t - hollow)
    for k in range(1, rings + 1 if rings else 0): s = 1 - k / (rings + 1); layer(mid + (q - mid) * s, z + t - hollow + bump(s))
    F = [(a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]) for a, b in zip(L, L[1:]) for i in range(n)]
    if rings: V.append((*mid, z + t - hollow + bump(0))); F += [(L[-1][i], L[-1][(i + 1) % n], len(V) - 1) for i in range(n)]
    else: F.append(tuple(L[-1]))
    if HERE[0] in BIG_PLACES: F.append(tuple(reversed(L[0])))                                     # seen from all sides: needs an underside
    return keep(solid_mesh(V, F), glow)
def solid_mesh(V, F):
    me = bpy.data.meshes.new("m"); me.from_pydata([tuple(map(float, v)) for v in V], [], [tuple(f) for f in F]); o = bpy.data.objects.new("m", me); bpy.context.scene.collection.objects.link(o); return o
def strip(path, w, t, bevel=.003, z=0, closed=False, step=.05, glow=False, round_=False):
    """A strap: path of (x, y) or (x, y, z) points, width w (one number or one per point)."""
    P = np.array([(*p, 0)[:3] if len(p) == 2 else p for p in path], float); Wd = np.broadcast_to(w, len(P)).astype(float); Q, S = [], []
    for i in range(len(P) - (0 if closed else 1)):
        a, b = P[i], P[(i + 1) % len(P)]; m = max(1, int(np.ceil(np.linalg.norm(b - a) / step))) if not closed else 1
        for k in range(m): Q.append(a + (b - a) * k / m); S.append(Wd[i] + (Wd[(i + 1) % len(P)] - Wd[i]) * k / m)
    if not closed: Q.append(P[-1]); S.append(Wd[-1])
    Q, S = np.array(Q), np.array(S); n = len(Q); V, F = [], []
    prof = [(-.5, 0, 0, 0), (-.5, 0, 1, -bevel), (-.5, bevel, 1, 0), (.5, -bevel, 1, 0), (.5, 0, 1, -bevel), (.5, 0, 0, 0)]
    if round_: prof = [(-.5, 0, 0, 0), (-.45, 0, .55, 0), (-.25, 0, .92, 0), (0, 0, 1, 0), (.25, 0, .92, 0), (.45, 0, .55, 0), (.5, 0, 0, 0)]
    m = len(prof)
    for i in range(n):
        if closed: d = Q[(i + 1) % n] - Q[i - 1]; d[0] = (Q[(i + 1) % n][0] - Q[i - 1][0]) % closed if closed is not True else d[0]
        else: d = Q[min(i + 1, n - 1)] - Q[max(i - 1, 0)]
        d = d[:2] / max(np.linalg.norm(d[:2]), 1e-9); s = np.array([-d[1], d[0]])
        for a, ox, tz, oz in prof: V.append((*(Q[i][:2] + s * (a * S[i] + ox)), z + Q[i][2] + tz * t + oz))
    for i in range(n if closed else n - 1):
        j = (i + 1) % n; F += [(i * m + k + 1, i * m + k, j * m + k, j * m + k + 1) for k in range(m - 1)]
    if not closed: F += [tuple(range(m)), tuple(reversed(range((n - 1) * m, n * m)))]
    return keep(solid_mesh(V, F), glow)
def rope(path, r, n=6, closed=False, z=0, glow=False):
    """A round tube along (x, y[, z]) points; r one number or one per point."""
    P = np.array([(*p, 0)[:3] if len(p) == 2 else p for p in path], float); R = np.broadcast_to(r, len(P)); V, F, m = [], [], len(P)
    for i in range(m):
        d = P[(i + 1) % m] - P[i - 1] if closed else P[min(i + 1, m - 1)] - P[max(i - 1, 0)]; d /= max(np.linalg.norm(d), 1e-9); s = np.cross(d, [0, 0, 1.]); s /= max(np.linalg.norm(s), 1e-9); u = np.cross(s, d)
        for k in range(n): a = (k + .5) / n * math.tau; V.append(P[i] + (s * math.cos(a) + u * math.sin(a)) * R[i] + [0, 0, z])
    for i in range(m if closed else m - 1): j = (i + 1) % m; F += [(i * n + k, i * n + (k + 1) % n, j * n + (k + 1) % n, j * n + k) for k in range(n)]
    if not closed: F += [tuple(reversed(range(n))), tuple(range((m - 1) * n, m * n))]
    return keep(solid_mesh(V, F), glow)
def words(s, size, at, z, depth=.004, turn=0, font=None, squash=1):
    c = bpy.data.curves.new("t", "FONT"); c.body, c.size, c.extrude, c.align_x, c.align_y, c.resolution_u, c.offset = s, size, depth / 2, "CENTER", "CENTER", 2, size * .035
    o = bpy.data.objects.new("t", c); bpy.context.scene.collection.objects.link(o); o.location, o.rotation_euler, o.scale = (*at, z + depth / 2), (0, 0, math.radians(turn)), (squash, 1, 1); bpy.context.view_layer.update()
    me = bpy.data.meshes.new_from_object(o); me.transform(o.matrix_world); m = bpy.data.objects.new("text", me); bpy.context.scene.collection.objects.link(m); bpy.data.objects.remove(o); return keep(m)
def bolts(pts, r=.007, z=0, n=7, kind="metal", rgb=(.16, .17, .20)):
    """Round bolt heads."""
    out = []
    for x, y in pts: q = disc(r * 2, at=(x, y), n=n); out.append(paint(slab(q, r * .75, r * .35, 1, r * .15, z), kind, rgb))
    return out


# ------------------------------------------------------------------------------------------ big things: drawn in their own space (see bodykit.Loose), closed all round
BIG_PLACES = ("padL", "padR", "back")
def put(objs, at=(0, 0, 0), turn=(0, 0, 0), size=1, M=None, squash=(1, 1, 1)):
    """Turns (degrees round x, then y, then z), sizes and moves finished pieces."""
    if M is None: a, b, c = np.radians(turn); X = np.array([[1, 0, 0], [0, math.cos(a), -math.sin(a)], [0, math.sin(a), math.cos(a)]]); Y = np.array([[math.cos(b), 0, math.sin(b)], [0, 1, 0], [-math.sin(b), 0, math.cos(b)]]); Z = np.array([[math.cos(c), -math.sin(c), 0], [math.sin(c), math.cos(c), 0], [0, 0, 1]]); M = Z @ Y @ X
    for o in np.atleast_1d(np.array(objs, object)): v = verts(o) * squash @ (np.asarray(M, float) * size).T + at; o.data.vertices.foreach_set("co", v.ravel()); o.data.update()
    return objs
def bend(objs, k, along=1, low=2):
    """Bends flat things down towards their ends: over a shoulder (along y) or round a back (along x)."""
    for o in np.atleast_1d(np.array(objs, object)): v = verts(o); v[:, low] -= k * v[:, along] ** 2; o.data.vertices.foreach_set("co", v.ravel()); o.data.update()
    return objs
def ball(r, at=(0, 0, 0), n=16, m=9, low=-1., glow=False, f=None):
    """An egg with three radii; low: cut flat below this part of its height; f(directions) -> factor for the radius."""
    d = np.array([(math.sin(a) * math.cos(b), math.sin(a) * math.sin(b), math.cos(a)) for a in np.linspace(0, math.pi, m + 1)[1:-1] for b in np.arange(n) / n * math.tau] + [(0, 0, 1), (0, 0, -1)])
    v = d * (f(d)[:, None] if f else 1); v[:, 2] = np.maximum(v[:, 2], low); v = v * np.broadcast_to(r, 3) + at; k = m - 1; F = [(i * n + j, (i + 1) * n + j, (i + 1) * n + (j + 1) % n, i * n + (j + 1) % n) for i in range(k - 1) for j in range(n)]
    F += [(k * n, j, (j + 1) % n) for j in range(n)] + [(k * n + 1, (k - 1) * n + (j + 1) % n, (k - 1) * n + j) for j in range(n)]; return keep(solid_mesh(v, F), glow)
def turned(prof, n=20, at=(0, 0, 0), glow=False):
    """A turned piece round z: (radius, height) from the middle of the underside, outside round, to the middle of the top."""
    V, F, R = [], [], []
    for r, z in prof:
        if r < 1e-6: R.append([len(V)] * n); V.append((0, 0, z))
        else: R.append(list(range(len(V), len(V) + n))); V += [(r * math.cos(k / n * math.tau), r * math.sin(k / n * math.tau), z) for k in range(n)]
    for a, b in zip(R, R[1:]):
        for k in range(n):
            q = list(dict.fromkeys((a[k], a[(k + 1) % n], b[(k + 1) % n], b[k])))
            if len(q) > 2: F.append(tuple(q))
    return keep(solid_mesh(np.array(V) + at, F), glow)
UP = np.array([(0, 0, 1), (1, 0, 0), (0, 1, 0)], float)                                          # turns a flat drawing so that it stands up and is seen from in front and from behind
def foot(r, rgb, top):
    """What a shoulder piece stands on: a stout foot behind its rim that ends inside the shoulder blade (see `planted`)."""
    o = paint(turned([(0, -.200), (.060, -.200), (.072, -.180), (r, top - .012), (r, top), (0, top + .02)], 16), "metal", rgb); o["mount"] = True; return o
def mount(w, h, deep=.16, at=(0, 0), rgb=(.10, .11, .13), top=.02):
    """The block that holds the thing on the back; its far end is inside the clothes."""
    o = paint(slab(rect(w, h, .02, at), deep + top, .01, 1, z=-deep), "metal", rgb); o["mount"] = True; return o

# ------------------------------------------------------------------------------------------ paint: patterns that follow the sheet
def _marked(t, base, o):
    """Any material plus painted marks: marks = [(function of sheet x, y -> 0..1, colour), ...]."""
    c = artkit.KINDS[o.get("on", "metal")](t, base, o); x, y = spot(t, o); k = t.light()
    for f, rgb in o.get("marks", ()): m = np.clip(f(x, y), 0, 1); c = lerp(c, tones(rgb, k + .06), m)
    if "dents" in o: c = lerp(c, c * .72, o["dents"] * smooth(.62, .74, noise3(t.p, 9, t.seed + 7)))
    return c
def spot(t, o):
    """Where on the drawing a point is. up: the drawing stands upright (see UP)."""
    s = SHEETS[o["sheet"]]
    if o.get("up"): q = s.local(t.p / BIG); return q[..., 1], q[..., 2]
    return s.sheet(t.p / BIG)
def _quilt(t, base, o):
    """Padded cloth sewn in diamonds: soft pillows with dark seams."""
    g = o.get("size", .030); x, y = spot(t, o); u, v = (x + y) / g, (x - y) / g; a, b = np.abs((u % 1) - .5) * 2, np.abs((v % 1) - .5) * 2; seam = np.maximum(a, b)
    c = tones(base, t.light(.26, .10, .45, .10) + .20 * (.62 - seam)); return lerp(c, tones(base, np.full(len(c), .12)), .8 * smooth(.86, .97, seam))
def _polish(t, base, o):
    """Polished plate: broad soft upright reflections, a crisp pale edge, darker towards the bottom."""
    x, y = spot(t, o); g = o.get("size", .11); u = (x + .25 * y + .03 * noise3(t.p, 3, t.seed)) / g; k = t.light(.30, .10, .50, .06)
    c = tones(base, k - .05 + .16 * np.sin(u * math.tau)); c = lerp(c, tones(base, np.full(len(c), 1.15)), .55 * smooth(.93, .995, np.sin(u * math.tau + .4)))
    return lerp(c, tones(base, np.full(len(c), 1.12)), .75 * smooth(.024, .008, t.edge))
artkit.KINDS.update({"marked": _marked, "quilt": _quilt, "polish": _polish})
def polish(o, rgb, **k): return paint(o, "polish", rgb, sheet=o["sheet"], sharp=48, **k)
SHEETS = {}
def marks(o, on, rgb, *m, **k): return paint(o, "marked", rgb, on=on, sheet=o["sheet"], marks=list(m), sharp=k.pop("sharp", 42), **k)
def quilt(o, rgb, **k): return paint(o, "quilt", rgb, sheet=o["sheet"], sharp=70, **k)
edge = lambda a, b, s=.0015: (lambda v: smooth(a - s, a + s, v) * smooth(b + s, b - s, v))
across = lambda lo, hi, rgb: (lambda x, y: edge(lo, hi)(y), rgb)                               # a band painted at this height
upright = lambda lo, hi, rgb: (lambda x, y: edge(lo, hi)(x), rgb)
def hazard(x0, x1, y0, y1, rgb=(.62, .43, .06), g=.024): return (lambda x, y: edge(x0, x1)(x) * edge(y0, y1)(y) * smooth(.46, .54, np.abs((((x + y) / g) % 1) * 2 - 1)), rgb)

STEEL, TAPE, IRON, WHITE, BLUE, RED = (.25, .30, .35), (.33, .36, .40), (.125, .135, .16), (.42, .41, .36), (.07, .15, .33), (.36, .06, .05)
def sorted_new():
    """The pieces of the big thing that is being built, without its mount."""
    return [o for o in bpy.data.objects if o.get("sheet") == HERE[0] and o.get("part", "").split("_")[0] == HERE[1] and not o.get("mount")]

# ------------------------------------------------------------------------------------------ 1: whatever was in the kitchen
def kitchen():
    PALE, ICE = (.42, .39, .31), (.50, .48, .42)
    for s, col in ((1, (.44, .075, .06)), (-1, (.05, .27, .29))):                                                # two real oven mitts, a left and a right one from different sets
        piece("pad" + "LR"[s < 0], "pad" + "LR"[s < 0])
        mitt = [(-.095, -.13), (.085, -.13), (.100, -.045), (.135, -.040), (.178, .020), (.172, .070), (.128, .072), (.102, .040), (.108, .115), (.062, .188), (-.020, .208), (-.092, .172), (-.122, .080), (-.110, -.020)]
        o = [quilt(slab(shape(mitt, .04, 3, .03), .056, .038, 3, .036, -.002), col, size=.056, up=True), put(quilt(slab(shape([(-x, y) for x, y in mitt], .04, 3, .03), .056, .038, 3, .036, -.002), col, size=.056, up=True), (0, 0, 0), (0, 180, 0))]     # padded in front and behind
        o.append(marks(put(turned([(0, -.032), (.100, -.032), (.112, -.022), (.112, .022), (.100, .032), (0, .032)], 18), (-.004, -.135, 0), (90, 0, 0), squash=(1.05, .72, 1)), "cloth", PALE, (lambda x, y: edge(-.124, -.106)(y), col), up=True))
        o.append(paint(put(rope([(math.cos(a) * .034, math.sin(a) * .034) for a in np.arange(9) / 9 * math.tau], .009, 5, True), (-.125, -.150, 0), (0, 0, 0)), "cloth", PALE)); put(o, (0, 0, .02), M=UP); foot(.078, (.33, .22, .11), -.125)          # it stands up and waves, on the handle of a wooden spoon
    piece("back"); mount(.17, .17); IRONS = (.105, .115, .14)                                                    # the whole frying pan: two eggs and bacon, sunny side up
    paint(turned([(0, 0), (.165, 0), (.190, .012), (.226, .078), (.224, .090), (.210, .088), (.176, .030), (.160, .022), (0, .022)], 28), "metal", IRONS, sharp=50)
    for s, dx in ((1, 0), (-1, .7)):
        a = np.arange(16) / 16 * math.tau; r = .066 + .010 * np.sin(a * 3 + .5 + dx * 3) + .006 * np.sin(a * 5 + dx); paint(slab(np.stack([s * .078 + np.cos(a) * r, .050 + np.sin(a) * r * .95], 1), .016, .006, 1, .006, .020), "bone", (.62, .60, .52))
        paint(ball((.034, .034, .026), (s * .074, .052, .044), 12, 6), "gel", (.72, .33, .02))
    w = [(x, -.066 - .050 * (1 - (x / .125) ** 2) + .009 * math.sin(x * 95), .030 + .012 * math.sin(x * 70)) for x in np.linspace(-.125, .125, 15)]; marks(strip(w, .046, .012, .004, step=.03), "bone", (.42, .09, .05), (lambda x, y: edge(-.006, .006, .003)(y + .066 + .050 * (1 - (x / .125) ** 2)), (.62, .40, .27)))
    paint(strip([(.205, -.052, .056), (.30, -.084, .064), (.42, -.124, .058), (.505, -.152, .050)], [.044, .042, .056, .062], .034, .010), "metal", IRONS); paint(slab(disc(.030, at=(.486, -.146), n=9), .040, .004, 0, z=.048), "flat", (.03, .03, .035))
def tape(path, w, seed, **k): o = strip(path, w, .0035, .001, **k); return marks(o, "metal", TAPE, (lambda x, y: .35 * smooth(.5, .7, np.sin((x + y * .3) * 330)), (.45, .48, .52)))
def round_(half, n, f=lambda x: 0): return [(-half + 2 * half * i / n, f(-half + 2 * half * i / n)) for i in range(n)]


# ------------------------------------------------------------------------------------------ 2: found in the school gym
REAR = 1.0                                                                                     # x of the middle of the back on the belt sheet
def gym():
    NAVY, LACE = (.075, .115, .22), (.38, .32, .19)
    piece("padL", "pad"); foot(.125, (.085, .13, .26), -.055)                                                               # football pads, worn over everything
    o = marks(ball((.180, .205, .185), (0, 0, -.015), 24, 12, -.28, f=lambda d: (np.abs(d) ** 2.6).sum(1) ** (-1 / 2.6)), "metal", WHITE, (lambda x, y: edge(.024, .072, .003)(np.abs(y)), BLUE), (lambda x, y: edge(.150, .172, .003)(y), BLUE))          # the stripes run from front to back: seen from everywhere
    paint(rope([(math.cos(a) * .184 * (abs(math.cos(a)) ** 2.6 + abs(math.sin(a)) ** 2.6) ** (-1 / 2.6), math.sin(a) * .209 * (abs(math.cos(a)) ** 2.6 + abs(math.sin(a)) ** 2.6) ** (-1 / 2.6)) for a in np.arange(26) / 26 * math.tau], .020, 6, True, -.052), "cloth", NAVY)
    q = slab(rect(.300, .170, .05), .050, .018, 2, .016, -.025); marks(q, "metal", WHITE, (lambda x, y: edge(.225, .243, .003)(y), BLUE)); put(q, (0, .185, -.085), (-42, 0, 0))
    bolts([(-.090, .118), (.090, .118)], .014, .118)
    piece("back"); mount(.20, .20); FOAM = (.05, .34, .60)                                                         # we are number one
    hand = [(-.090, -.275), (.090, -.275), (.098, -.165), (.160, -.105), (.172, .030), (.146, .088), (.064, .098), (.060, .310), (.0, .362), (-.060, .310), (-.064, .100), (-.105, .092), (-.192, .112), (-.214, .060), (-.166, .000), (-.156, -.105), (-.098, -.165)]
    o = [paint(slab(shape(hand, .045, 3, .035), .115, .036, 3, .016, -.02), "cloth", FOAM), paint(words("#1", .200, (-.002, -.030), .104, .018), "flat", (.62, .60, .54))]
    for x in (.052, .098, .140): o.append(paint(strip([(x - .035, .078 - .1 * (x - .05), .092), (x - .030, .020, .108)], .010, .005, .001), "flat", (.02, .13, .27)))
    o.append(paint(strip([(-.094, -.222, .080), (0, -.222, .100), (.094, -.222, .080)], .034, .020, .005), "cloth", (.62, .60, .54))); put(o, (.105, .080, .020), (0, 0, -31), 1.28)


# ------------------------------------------------------------------------------------------ 3: borrowed from the police station
def riot():
    DARK, PLATE, PALE = (.095, .12, .16), (.15, .185, .235), (.45, .47, .44)
    piece("padL", "pad"); foot(.125, (.10, .11, .13), -.055)                                                            # riot plates in three steps, with a police light on top
    put(marks(slab(shape([(-.125, .040), (.090, .040), (.205, -.018), (.275, -.130), (.235, -.160), (.130, -.115), (-.105, -.085)], .02), .290, .012, 1, 0, -.145), "metal", (.115, .14, .18), (lambda x, y: edge(.150, .195, .003)(x - y * .8), (.55, .56, .52)), up=True), (0, 0, 0), M=UP)          # closed in front and behind
    for i, (y, z, a, w, d) in enumerate(((.258, -.108, -60, .305, .130), (.165, -.022, -34, .335, .150), (.0, .040, -6, .350, .250))):
        q = slab(rect(w, d, .035), .050, .016, 2, .010, -.02); marks(q, "metal", PLATE, *([] if i == 2 else [(lambda x, v, y=y: edge(y + .020, y + .048, .003)(v), (.55, .56, .52))])); put(q, (0, y, z), (a, 0, 0))
    paint(slab(rect(.180, .310, .025, (0, .010)), .040, .012, 1, .004, .060), "metal", DARK)                      # the lights lie across: red and blue are both seen from in front and from behind
    for s, col in ((1, (.95, .06, .05)), (-1, (.06, .20, 1.0))): glow(slab(rect(.136, .128, .030, (0, .010 + s * .074)), .118, .030, 2, .012, .096), col)
    bolts([(-.140, .055), (.140, .055), (-.140, -.065), (.140, -.065)], .013, .056)
    piece("back"); mount(.24, .22)                                                                                 # a whole riot shield; somebody did bite
    q = [(-.330, .330), (.120, .330), (.150, .285), (.205, .275), (.215, .225), (.270, .205), (.285, .150), (.330, .125), (.330, -.300), (.280, -.350), (-.280, -.350), (-.330, -.300)]
    o = [marks(slab(shape(q, [.045, .012, .02, .010, .02, .010, .02, .012, .045, .03, .03, .045], 3, .04), .040, .014, 3, 0, 0), "metal", DARK, (lambda x, y: edge(-.332, -.300, .003)(y), (.55, .56, .52)))]
    o.append(marks(slab(shape([(-.285, .285), (.085, .285), (.120, .235), (.120, .150), (-.285, .150)], .02, 2, .04), .012, .005, 1, 0, .038), "metal", (.36, .45, .50), (lambda x, y: edge(-.10, -.02, .006)(x + y * .6), (.60, .68, .70)), (lambda x, y: edge(.01, .03, .006)(x + y * .6), (.60, .68, .70))))
    o.append(paint(slab(rect(.590, .345, .03, (0, -.075)), .014, .006, 1, 0, .038), "metal", PLATE)); o += [paint(words("NO", .215, (0, .012), .051, .012), "flat", (.62, .63, .58)), paint(words("BITING", .185, (0, -.150), .051, .012), "flat", (.62, .63, .58))]
    bolts([(-.302, .302), (-.302, -.270), (.302, -.270)], .014, .038); bend(sorted_new(), .34, 0)


# ------------------------------------------------------------------------------------------ 4: museum, please touch
def knight():
    SHINE, BRASS, CREST = (.27, .31, .37), (.42, .27, .06), (.32, .05, .05)
    piece("padL", "pad"); foot(.150, (.10, .11, .13), -.10)                                                              # two steel duck heads looking outward
    polish(put(turned([(0, -.150), (.185, -.150), (.206, -.140), (.204, -.120), (.186, -.070), (.158, -.020), (.130, .010), (0, .010)], 24), (0, .035, 0), (-12, 0, 0), squash=(1, 1.06, 1)), (.215, .25, .305))
    for z, r in ((-.132, .206), (-.006, .150)): paint(put(rope([(math.cos(a) * r, math.sin(a) * r * 1.06, z) for a in np.arange(24) / 24 * math.tau], .018 if z < -.1 else .022, 7, True), (0, .035, 0), (-12, 0, 0)), "gold", BRASS)
    polish(ball((.150, .165, .152), (0, .015, .082), 22, 12), SHINE); polish(ball((.055, .085, .040), (0, -.055, .215), 10, 6), SHINE)
    q = [(-.060, .0), (.060, .0), (.082, .070), (.102, .130), (.080, .172), (0, .188), (-.080, .172), (-.102, .130), (-.082, .070)]
    for z, a, t_ in ((.066, -4, .034), (.030, -20, .026)): put(paint(slab(shape(q, .03, 2, .03), t_, .011, 2, .010, -.01), "gold", BRASS), (0, .150, z), (a, 0, 0))
    for s in (1, -1): put(paint(turned([(0, 0), (.044, 0), (.046, .012), (.034, .020), (0, .020)], 12), "gold", BRASS), (s * .108, .080, .135), (0, s * 58, 32 * s)); paint(ball((.024, .024, .024), (s * .124, .090, .144), 10, 6), "flat", (.03, .03, .04))
    piece("back"); mount(.24, .24)                                                                                 # the family shield, and the family
    h = shape([(-.335, .310), (-.170, .335), (0, .300), (.170, .335), (.335, .310), (.350, .060), (.265, -.170), (0, -.400), (-.265, -.170), (-.350, .060)], [.02, .06, .03, .06, .02, .10, .10, .03, .10, .10], 4, .045)
    o = [polish(slab(h, .045, .014, 3, .030, 0), SHINE), marks(slab(inset(h, .045), .016, .006, 3, .034, .042), "metal", CREST, (lambda x, y: np.where((x < 0) == (y < -.02), 1., 0), (.055, .15, .33)))]
    o.append(paint(rope(inset(h, .020), .021, 7, True, .040), "gold", BRASS)); o += bolts([(-.285, .262), (.285, .262), (0, -.330)], .020, .058, 9, "gold", BRASS); bend(o, .30, 0)
    YEL, up = (.70, .47, .035), math.radians(START["back"]["tilt"]); u = np.array([0, math.cos(up), math.sin(up)]); fw = np.array([.66, 0, .75]); fw -= u * (fw @ u); fw /= np.linalg.norm(fw); D = np.stack([fw, np.cross(u, fw), u], 1)          # upright, looking out to the side
    d = [paint(ball((.170, .130, .115), (0, 0, 0), 18, 10, -.75, f=lambda e: 1 + .16 * np.clip(-e[:, 0], 0, 1) ** 3 + .10 * np.clip(-e[:, 0], 0, 1) * np.clip(e[:, 2], 0, 1)), "bone", YEL), paint(ball((.100, .096, .096), (.090, 0, .165), 16, 9), "bone", YEL)]
    for s in (1, -1): d.append(paint(put(ball((.090, .026, .058), (0, 0, 0), 12, 7), (-.035, s * .122, .012), (0, 14, 0)), "bone", (.62, .39, .025))); d.append(paint(ball((.021, .021, .026), (.158, s * .050, .186), 9, 6), "flat", (.02, .02, .025))); d.append(paint(ball((.007, .007, .008), (.176, s * .049, .196), 6, 4), "flat", (.8, .8, .75)))
    d.append(paint(put(slab(shape([(-.02, -.052), (.070, -.046), (.094, 0), (.070, .046), (-.02, .052)], .02, 2, .03), .034, .012, 1, .008), (.165, 0, .135), (0, -8, 0)), "bone", (.68, .22, .03)))
    d.append(polish(ball((.108, .104, .104), (.080, 0, .186), 16, 9, .12), SHINE)); d.append(paint(put(rope([(math.cos(a) * .106, math.sin(a) * .102) for a in np.arange(16) / 16 * math.tau], .013, 6, True), (.080, 0, .200)), "gold", BRASS))
    d.append(paint(strip([(.120, 0, .285), (.060, 0, .322), (-.010, 0, .312), (-.070, 0, .255)], [.030, .044, .046, .022], .036, .010), "cloth", (.50, .05, .045))); put(d, (0, .020, .150), M=D, size=1.12)


# ------------------------------------------------------------------------------------------ 5: some assembly required
def power():
    HULL, SUIT, CREAM, GLOW = (.155, .070, .275), (.10, .115, .145), (.43, .39, .30), (.25, .95, 1.0)
    piece("back"); mount(.30, .30, rgb=SUIT)                                                                       # a reactor from somebody's garage, with two chimneys
    paint(slab(shape([(-.215, .270), (.215, .270), (.290, .190), (.290, -.200), (.215, -.280), (-.215, -.280), (-.290, -.200), (-.290, .190)], .03), .120, .030, 2, .010, -.01), "metal", HULL)
    marks(slab(rect(.400, .070, .012, (0, -.225)), .022, .008, 1, 0, .108), "metal", (.52, .36, .05), hazard(-.22, .22, -.30, -.15, (.04, .04, .05), .070))
    paint(turned([(0, 0), (.222, 0), (.232, .012), (.232, .070), (.214, .092), (.178, .092), (.168, .078), (.168, .050), (0, .050)], 28, (0, .035, .100)), "metal", CREAM, sharp=48)
    glow(ball((.150, .150, .060), (0, .035, .150), 20, 8, -.4), GLOW)
    for k in range(4): a = math.radians(45 + 90 * k); put(paint(slab(rect(.070, .120, .012), .050, .012, 1), "metal", SUIT), (math.cos(a) * .185, .035 + math.sin(a) * .185, .150), (0, 0, 45 + 90 * k + 90))
    for s in (1, -1):
        lean = math.tan(math.radians(START["back"]["tilt"])); path = [(s * .200, -.090, .060), (s * .310, -.125, .085), (s * .395, -.110, .125), (s * .440, -.040, .165)] + [(s * (.448 + .02 * k), .10 + .15 * k, .165 + (.14 + .15 * k) * lean) for k in range(4)]
        paint(rope(path, .062, 12), "metal", CREAM); top = np.array(path[-1]); u = np.array([s * .06, 1, lean]); u /= np.linalg.norm(u); w = np.cross(u, [0, 0, 1.]); w /= np.linalg.norm(w); M = np.stack([w, np.cross(u, w), u], 1)
        paint(put(turned([(0, 0), (.066, 0), (.100, .100), (.100, .130), (.076, .130), (.060, .080), (0, .080)], 16), top - u * .02, M=M), "metal", HULL, sharp=48); glow(put(turned([(0, 0), (.066, 0), (.066, .014), (0, .026)], 14), top + u * .072, M=M), GLOW)
        for i, j in ((4, 5), (5, 6)): p, q = np.array(path[i]), np.array(path[j]); paint(rope([p + (q - p) * .30, p + (q - p) * .62], .076, 12), "metal", SUIT)
        for y in (.170, .120): glow(strip([(s * .225, y, .118), (s * .272, y - .02, .116)], .020, .008, .002), GLOW)
    piece("padL", "pad"); foot(.150, SUIT, -.055)                                                                          # each shoulder has a small reactor of its own
    put(paint(slab(rect(.360, .200, .035), .060, .016, 1, .006, -.03), "metal", SUIT), (0, .215, -.085), (-38, 0, 0))
    paint(slab(shape([(-.130, -.170), (.130, -.170), (.215, -.080), (.220, .110), (.140, .225), (-.140, .225), (-.220, .110), (-.215, -.080)], .03, 2, .04), .150, .050, 3, .024, -.060, lean=-.12), "metal", HULL)
    paint(turned([(0, 0), (.112, 0), (.120, .010), (.120, .046), (.106, .060), (.086, .060), (.080, .046), (0, .046)], 22, (0, .005, .092)), "metal", CREAM, sharp=48); glow(ball((.078, .078, .034), (0, .005, .138), 16, 7, -.3), GLOW)
    for x in (-.135, 0, .135): put(paint(slab(shape([(-.075, 0), (.075, 0), (.140, .150), (.095, .165)], .012, 2, .04), .042, .012, 1, 0, -.021), "metal", CREAM), (x, .190, .010), (90, 0, 90))
    for s in (1, -1): glow(put(strip([(-.085, 0), (.085, 0)], .022, .012, .003), (s * .196, .015, .064), (0, s * 40, 90)), GLOW)
def glow(o, rgb): o["part"] += "_glow" if not o["part"].endswith("_glow") else ""; return paint(o, "flat", rgb)

RANKS = {1: ("Oven Mitt Mail", kitchen), 2: ("Varsity Benchwarmer", gym), 3: ("Riot Gear", riot), 4: ("Sir Quacks-a-Lot", knight), 5: ("The Overcompensator", power)}


# ------------------------------------------------------------------------------------------ design: model, wrap on the master, paint, remember
def verts(o): v = np.empty(len(o.data.vertices) * 3); o.data.vertices.foreach_get("co", v); return v.reshape(-1, 3)
def design(rank):
    bpy.ops.wm.read_factory_settings(use_empty=True); artkit.SPECS.clear(); RANKS[rank][1](); doll = Doll(MASTER); SHEETS.clear(); SHEETS.update(loose(doll, rank, START["pad"], START["back"]))
    objs = sorted((o for o in bpy.context.scene.objects if o.type == "MESH"), key=lambda o: o.name); flat = {}
    for o in objs: flat[o.name] = verts(o); o.data.vertices.foreach_set("co", (SHEETS[o["sheet"]].wrap(flat[o.name]) * BIG).ravel()); o["sheet"] == "padR" and o.data.flip_normals(); o.data.update()     # the right shoulder is a mirror image
    artkit.render_texture(TEMP / f"rank{rank}.png", SIZE); out = {"parts": []}
    miss = [o.name for o in objs if "mat" not in o]
    if miss: raise SystemExit(f"not painted: {miss}")
    for part in dict.fromkeys(sorted(o["part"] for o in objs)):
        sel = [o for o in objs if o["part"] == part]; c = Corners(sel); P, N = c.frame(); at, vi, base = [], [], 0
        for o, (rep, lv) in zip(sel, c.reps): vi.append(lv + base); base += len(flat[o.name])
        piece_of = np.concatenate([np.full(len(o.data.loop_triangles), -1 if o.get("mount") else k) for k, o in enumerate(sel)]); vi = np.concatenate(vi); key = np.column_stack([vi, np.round(N * 12)]).astype(int); _, group = np.unique(key, axis=0, return_inverse=True)
        assert len(piece_of) == len(c.t), (part, len(piece_of), len(c.t)); out[part + "_piece"] = piece_of
        out["parts"].append(part); out[part + "_flat"] = np.concatenate([flat[o.name] for o in sel]); out[part + "_vi"] = vi; out[part + "_group"] = group.ravel(); out[part + "_t"] = c.t; out[part + "_uv"] = c.uv; out[part + "_sheet"] = sel[0]["sheet"]
        if part.split("_")[0] == "pad":                                                       # one drawing for both shoulders
            out["parts"].pop(); glow_ = part[3:]
            for s in "LR":
                q = "pad" + s + glow_; out["parts"].append(q); out[q + "_sheet"] = "pad" + s
                for k in ("flat", "vi", "group", "uv", "piece", "t"): out[f"{q}_{k}"] = out[f"{part}_{k}"][:, ::-1] if k == "t" and s == "R" else out[f"{part}_{k}"]
    np.savez(TEMP / f"rank{rank}.npz", **out); print(f"RANK {rank}: " + ", ".join(f"{p} {len(out[p + '_t'])}" for p in out["parts"]) + f"; {sum(len(out[p + '_t']) for p in out['parts'])} triangles")

def anchored(q, piece, vi, tri, place, doll, deep=.045):
    """The thing on the back stands off as far as this character's hair needs. Its mount is made as long as that: it always ends inside the body, so nothing hangs in the air."""
    m = np.zeros(len(q), bool); m[vi[np.unique(tri[piece < 0])]] = True
    if not m.any(): return q
    B = place.local(doll.p[(doll.part != HEAD) & (doll.part != ARMS) & (doll.part != LEGS)]); lo, hi = q[m][:, :2].min(0), q[m][:, :2].max(0); end = q[m][:, 2].min(); reach = []
    for x in np.linspace(lo[0], hi[0], 5):
        for y in np.linspace(lo[1], hi[1], 5):
            near = B[(np.abs(B[:, :2] - (x, y)) < .03).all(1)]
            if len(near): reach.append(near[:, 2].max())                                       # the outside of the clothes behind this spot
    if not reach: raise SystemExit("the mount does not meet the body")
    q = q.copy(); low = m & (q[:, 2] < end + .03); q[low, 2] += min(0, max(np.percentile(reach, 15) - deep, max(reach) - .13) - end); return q             # never so deep that it comes out in front
def planted(q, piece, vi, tri, place, goal):
    """The foot of a shoulder piece ends inside the thing on the back (goal, found by `settle`): behind the body, where no arm and no hair comes, and both hang on the same bone."""
    m = np.zeros(len(q), bool); m[vi[np.unique(tri[piece < 0])]] = True; low = q[m][:, 2].min(); top = q[m][:, 2].max(); w = np.clip((top - .02 - q[:, 2]) / (top - .02 - low), 0, 1) * m
    a = np.array([0, 0, top - .02]); u = place.local(np.array(goal)) - a; n = np.linalg.norm(u); u /= n; axis = np.cross([0, 0, -1.], u); s = np.linalg.norm(axis); axis /= max(s, 1e-9); turn = math.atan2(s, -u[2]) * smooth(0, .35, w)[:, None]     # round all the way: every ring stands square to the leg, so a flat leg is as stout as a steep one
    r = q * [1, 1, 0]; r = r * np.cos(turn) + np.cross(axis, r) * np.sin(turn) + axis * (r @ axis)[:, None] * (1 - np.cos(turn)); return np.where((w > 0)[:, None], a + (w * n)[:, None] * u + r, q)
class Feet:
    """Where the foot of a shoulder piece can end, and what comes into its way."""
    def __init__(self, D, solid, B, aside=0):
        k = D["padL_flat"][D["padL_vi"][np.unique(D["padL_t"][D["padL_piece"] < 0])]]; self.top = k[:, 2].max() - .02; self.r = float(np.abs(k[:, :2]).max()); c = np.argwhere(solid.d >= min(3., solid.d.max() * .8)); c = c[np.abs(solid.lo[0] + (c[:, 0] + .5) * solid.cell) >= aside]; c = c[:: max(1, len(c) // 1500)]; self.ends = B.wrap(solid.lo + (c + .5) * solid.cell)
    def best(self, crowd, place):
        a = place.at + place.R @ np.array([0, 0, self.top]) * place.size; far = np.linalg.norm(self.ends - a, axis=1); r = self.r * place.size; out = None; n = len(crowd.sel); m = crowd.l != 4
        for k in (0., .6, 2.):                                                                 # straight to it, or rather further back
            b = self.ends[(far + k * self.ends[:, 0]).argmin()]; lo, hi = np.minimum(a, b) - r, np.maximum(a, b) + r; s = m & ((crowd.p > lo) & (crowd.p < hi)).all(1); p = crowd.p[s] - a; u = b - a; h = np.clip(p @ u / max(u @ u, 1e-9), 0, 1); d = (r - np.linalg.norm(p - h[:, None] * u, axis=1)) * 100
            w = np.zeros(n); np.maximum.at(w, crowd.f[s], d); v = (float(w.max()), float((w > 1).mean()))
            if out is None or v[1] < out[0][1] - .002: out = v, b
        return out
def wrapped(rank, D, doll, big=None):
    """All parts of one rank on one character: {part: (points, normals, triangles, uv)}."""
    out = {}; C = big or loose(doll, rank)
    for part in D["parts"].tolist():
        q = D[part + "_flat"]
        if part == "back": q = anchored(q, D["back_piece"], D["back_vi"], D["back_t"], C["back"], doll)
        if part in ("padL", "padR"): q = planted(q, D[part + "_piece"], D[part + "_vi"], D[part + "_t"], C[part], C["foot" + part[3]])
        v = C[str(D[part + "_sheet"])].wrap(q)[D[part + "_vi"]]; t, g = D[part + "_t"], D[part + "_group"]; a, b, c = v[t[:, 0]], v[t[:, 1]], v[t[:, 2]]; n = np.cross(b - a, c - a); N = np.zeros((g.max() + 1, 3))
        for k in range(3): np.add.at(N, g[t[:, k]], n)
        N = N[g]; out[part] = (v, N / np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-12), t, D[part + "_uv"])
    return out


# ------------------------------------------------------------------------------------------ fit: wrap on a character, check all poses
def solids(D):
    """The big things of a rank as closed bodies, in their own space, without mounts: {"pad": Solid, "back": Solid}."""
    out = {}
    for what in ("padL", "back"):
        P = []
        for part in D["parts"].tolist():
            if part.split("_")[0] == what:
                v, t, k = D[part + "_flat"][D[part + "_vi"]], D[part + "_t"], D[part + "_piece"]; P += [v[t[k == i]] for i in np.unique(k) if i >= 0]
        out[what[:3] if what != "back" else what] = Solid(P)
    return out
def in_mount(crowd, place, box, behind=-.25):
    """Share of poses in which hair, headband, arms or guns are where the mount is (behind the clothes, more than a unit deep)."""
    m = (crowd.p[:, 0] < behind) & np.isin(crowd.l, [k for k, n in enumerate(FILL) if n in ("head", "arms", "guns")]); q = place.local(crowd.p[m]); d = box[1] - np.abs(q[:, :2] - box[0])
    return len(np.unique(crowd.f[m][(d.min(1) > .01) & (q[:, 2] < 0)])) / len(crowd.sel)
SHOWN = {1: 3.6, 2: 4.6, 3: 5.4, 4: 6.2}                                                              # so much of each shoulder piece has to be seen from in front (see Seen); rank 5 stands high anyway
WANT = {1: .85, 2: .92, 3: .92, 4: 1.12, 5: 1.05}                                              # how big the shoulder pieces would like to be
PAD = dict(y=(.04, .12, .48), x=(.04, -.50, -.08), z=(.04, -.24, .16), droop=(10, -5, 70), turn=(12, -10, 95), size=(.08, .55, 1.0))
class Seen:
    """How much of a shoulder piece is seen from in front, past the head, the arms and the clothes: standing with empty hands, and with every weapon."""
    VIEWS = ((18, 7), (-18, 7), (0, 7), (0, 36), (32, 36), (-32, 36))
    def __init__(self, doll, n=16, cell=.03):
        W = poses.what(doll.kind); k = np.nonzero(np.logical_or.reduce([np.char.startswith(W, w) for w in ("idle", "run", "fire")]))[0]; M = poses(doll.kind)[k[np.linspace(0, len(k) - 1, n).astype(int)]]; pick = np.unique(np.floor(doll.p / .018).astype(int), axis=0, return_index=True)[1]
        P = np.concatenate([doll.p[pick][None], doll.posed(M, None, pick)]); T = np.concatenate([np.eye(4)[None], doll.moves(M)[:, IX["UpperChest"]]]); self.n = n + 1; self.cell, self.K, self.Z = cell, [], []; self.g = 90
        for yaw, up in self.VIEWS:
            a, b = math.radians(yaw), math.radians(up); d = np.array((math.cos(a) * math.cos(b), math.sin(a) * math.cos(b), math.sin(b))); u = np.array((-math.sin(a), math.cos(a), 0)); E = np.stack([u, np.cross(d, u), d])
            for p, t in zip(P, T):
                mid = E[:2] @ t[:3, 3]; q = p @ E.T; c = np.clip(((q[:, :2] - mid) / cell + self.g / 2).astype(int), 0, self.g - 1); z = np.full((self.g, self.g), -9.); np.maximum.at(z, (c[:, 0], c[:, 1]), q[:, 2])
                near = np.max([np.roll(z, s, a_) for a_ in (0, 1) for s in (1, -1)], 0); z = np.where(z < -8, np.where(sum(np.roll(z, s, a_) > -8 for a_ in (0, 1) for s in (1, -1)) > 2, near, z), z)
                self.K.append(np.concatenate([E @ t[:3, :3], (E @ t[:3, 3] - [*mid, 0])[:, None]], 1)); self.Z.append(z)
        self.K, self.Z = np.array(self.K), np.array(self.Z)
    def area(self, v):
        """In square units / 100, the mean of the views: (standing, with weapons). The one behind the head counts too."""
        q = np.einsum("nij,pj->npi", self.K[:, :, :3], v) + self.K[:, None, :, 3]; c = np.clip((q[..., :2] / self.cell + self.g / 2).astype(int), 0, self.g - 1); n = np.arange(len(q))[:, None]; ok = q[..., 2] > self.Z[n, c[..., 0], c[..., 1]] - .01
        hit = np.zeros(self.Z.shape, bool); hit[np.broadcast_to(n, ok.shape)[ok], c[..., 0][ok], c[..., 1][ok]] = True; a = hit.sum((1, 2)).reshape(-1, self.n) * self.cell ** 2 * 100; return min(a[:, 0].mean(), 1.5 * a[:2, 0].min()), a[:, 1:].mean()
def few3(D, p): q = D[p + "_flat"][D[p + "_vi"][np.unique(D[p + "_t"][D[p + "_piece"] >= 0])]]; return q[np.unique(np.floor(q / .03).astype(int), axis=0, return_index=True)[1]]
def seen(names):
    """Prints how much of both shoulder pieces is seen from in front, left right (left right with weapons), for every rank."""
    for n in names:
        doll = Doll(n); e = Seen(doll); row = []
        for r in RANKS: D = np.load(TEMP / f"rank{r}.npz"); L = loose(doll, r); a, b = (e.area(L[p].wrap(few3(D, p))) for p in ("padL", "padR")); row.append("%.1f %.1f (%.1f %.1f)" % (a[0], b[0], a[1], b[1]))
        print(f"SEEN {n:12s}", "  ".join(row), flush=True)
def cells(P, up=36):
    """The outline as `outline` sees it, as two pictures of little squares: from behind and from in front."""
    A = np.zeros((2, 140, 140), bool)
    for i, s in enumerate((1, -1)): a = math.radians(up); u = np.stack([P[:, 1], P[:, 0] * s * math.sin(a) + P[:, 2] * math.cos(a)], 1); c = np.clip(np.floor(u / .025).astype(int) + 70, 0, 139); A[i][c[:, 0], c[:, 1]] = True
    return A
SHARE = {1: (.42, .56), 2: (.64, .76), 3: (.76, .85), 4: (.50, .80)}                                         # how much a rank may add to the outline, as shares of what rank 4 adds (4: of rank 5): every rank has to look bigger than the one before
def settle(name, ranks, what=("pad", "back")):
    """Finds the best places: as big as this character's hair, hat, arms and guns allow. Shoulder caps sit on the arm, ranks may only grow."""
    doll = Doll(name); f = PLACED / f"{name}.json"; PLACED.mkdir(exist_ok=True); P = json.loads(f.read_text()) if f.exists() else {}
    strict = "strict" in what; back = Crowd(doll, "UpperChest", 4 if strict else 9, .024, ((-1.1, -.95, -.75), (.12, .95, .95))); bad = lambda v: v[1] * (1 + v[0] / 5) + 12 * max(0, v[1] - .011)     # deep is worse than often; more than 1.1% of the poses is not wanted at all
    say = lambda r: "  ".join(f"{k} {v[0]:.1f}/{v[1]:.0%}" if k not in ("shown", "grow") else f"grow {v[0]:.2f}" if k == "grow" else f"shown {v[0]:.1f} {v[1]:.1f}" for k, v in r.items() if v[1] > .004); clothes = doll.p[(doll.part == TORSO) & (np.abs(doll.p[:, 2]) < .3) & (doll.p[:, 0] < .02)]; clothes = clothes[np.unique(np.floor(clothes / .03).astype(int), axis=0, return_index=True)[1]]
    def search(cost, o, steps):
        c, r = cost(o)
        for scale in (1, .5, .25):
            again = True
            while again:
                again = False
                for k, (d, lo, hi) in steps.items():
                    for s in (1, -1):
                        while True:
                            n = {**o, k: round(float(np.clip(o[k] + s * d * scale, lo, hi)), 4)}
                            if n == o: break
                            c2, r2 = cost(n)
                            if c2 >= c - 1e-4: break
                            o, c, r, again = n, c2, r2, True
        return c, o, r
    for rank in ranks:
        D = np.load(TEMP / f"rank{rank}.npz"); S = solids(D); q = D["back_flat"][D["back_vi"][np.unique(D["back_t"][D["back_piece"] < 0])]][:, :2]; box = (q.min(0) + q.max(0)) / 2, (q.max(0) - q.min(0)) / 2; now = P.setdefault(str(rank), {})
        low = few3(D, "back"); up_ = doll.moves(poses(doll.kind)[back.sel])[:, IX["UpperChest"], 2]
        def sunk(o): z = (Loose.back(doll, **o).wrap(low) @ up_[:, :3].T + up_[:, 3]).min(0); q = (float(doll.C[2, 3]) - z) * 100; return float(np.median(q)), float(q.max())         # how deep it hangs in the floor: usually, at worst
        def cost_back(o):
            r = back.test(S["back"], Loose.back(doll, **o)); g = sunk(o); r["floor"] = (g[0], 1.); r["mount"] = (1., in_mount(back, Loose.back(doll, **o), box)); return .05 * max(0, g[0] + 1) + .012 * max(0, g[1] - 8) + (3 if strict else 1) * 2.4 * r["mount"][1] + (6 if strict else 2) * (bad(r["head"]) + bad(r["arms"]) + (1 if strict else .4) * bad(r["guns"]) + bad(r["legs"]) + bad(r["torso"])) + 1.6 * (o["out"] - .22) + 1.1 * (1 - o["size"]) + .5 * abs(o["z"] + .12) + .006 * abs(o["tilt"] - 24), r
        if "back" in what or "tune" in what:                                                       # "tune": starts from the place that is there, for the few that touch something
            n_ = now.get("back"); starts = [n_, {**n_, "size": max(.55, n_["size"] - .1)}, {**n_, "size": max(.55, n_["size"] - .12), "z": n_["z"] + .06}, {**n_, "z": n_["z"] + .06, "out": n_["out"] + .06}, {**n_, "z": n_["z"] - .06, "size": max(.55, n_["size"] - .1)}] if "tune" in what else [{**START["back"], "z": z, "out": out} for z, out in ((-.14, .30), (-.24, .30), (-.18, .42))]; best = min((search(cost_back, o, dict(out=(.04, .20, .60), z=(.04, -.50, .06), tilt=(8, 0, 44), size=(.08, .55, 1.0))) for o in starts), key=lambda b: b[0]); now["back"] = best[1]; print(f"  {name:12s} {rank} back {best[1]}  {say(best[2])}", flush=True)
        if "pad" not in what and "feet" not in what: continue
        B = Loose.back(doll, **now["back"]); pick = lambda p: (lambda q: q[np.unique(np.floor(q / .03).astype(int), axis=0, return_index=True)[1]])(D[p + "_flat"][D[p + "_vi"][np.unique(D[p + "_t"][D[p + "_piece"] >= 0])]]); thing, shape_ = B.wrap(pick("back")), pick("padL"); firm = np.concatenate([clothes, thing]); feet = Feet(D, S["back"], B, {3: .27, 4: .22}.get(rank, 0)); want = next((float(w[5:]) for w in what if w.startswith("size=")), WANT[rank])
        goal = next((float(w[6:]) for w in what if w.startswith("shown=")), SHOWN.get(rank)); eye = Seen(doll) if goal else None; half = {}; R = {**PAD, "size": (.08, .45, want), **(dict(z=(.04, -.20, .40), y=(.04, .20, .62), droop=(10, {1: -30, 2: -10, 3: 0, 4: 0}[rank], 50), turn=(12, -40, 60)) if goal else {})}          # (the feet of rank 3 stay beside the words on the shield, those of rank 4 beside the rubber duck)
        if goal:
            bare = cells(doll.p); size_ = bare.sum((1, 2)); above = 5 if rank == 4 else 4; W = wrapped(above, np.load(TEMP / f"rank{above}.npz"), doll); four = float(((cells(np.concatenate([w[0] for w in W.values()])) & ~bare).sum((1, 2)) / size_).mean()); low, high = (x * four for x in SHARE[rank])
            fine_ = lambda q: q[np.unique(np.floor(q / .015).astype(int), axis=0, return_index=True)[1]]; body_ = bare | cells(B.wrap(D["back_flat"])); K_ = np.nonzero(D["padL_piece"] >= 0)[0]; T_ = D["padL_flat"][D["padL_vi"]][D["padL_t"][K_]]; dense = fine_(np.concatenate([np.einsum("nij,i->nj", T_, w) for w in ((1, 0, 0), (0, 1, 0), (0, 0, 1), (.5, .5, 0), (0, .5, .5), (.5, 0, .5), (.34, .33, .33))]))
            def flat_(v): a = math.radians(25); return set(map(tuple, np.floor(np.stack([v[:, 1], v[:, 0] * math.sin(a) + v[:, 2] * math.cos(a)], 1) / .03).astype(int).tolist()))
            joke = flat_(thing); cover = lambda o: len(joke & set().union(*(flat_(Loose.blade(doll, s, **o).wrap(dense)) for s in (1, -1)))) / len(joke)                    # how much of the thing on the back the shoulder pieces hide from behind
            grown = lambda o: float((((body_ | cells(np.concatenate([Loose.blade(doll, s, **o).wrap(dense) for s in (1, -1)]))) & ~bare).sum((1, 2)) / size_).mean())
        for s in (1, -1): m = back.p[:, 1] * s > -.05; h = half[s] = Crowd.__new__(Crowd); h.__dict__.update(back.__dict__); h.p, h.f, h.l = back.p[m], back.f[m], back.l[m]
        def one(o, s):
            p = Loose.blade(doll, s, **o); r = half[s].test(S["pad"], p); [r.pop(k, 0) for k in ("torso", "skin", "loose")]; v = p.wrap(shape_)
            gap = np.percentile(np.sqrt(((v[:, None] - firm[None]) ** 2).sum(-1)).min(1), 5) * 100; r["in back"] = (0., float((S["back"].depth(B.local(v)) > 0).mean())); r["gap"] = (float(gap), 0.); r["foot"] = feet.best(half[s], p)[0]
            if eye: r["shown"] = eye.area(v)
            return r
        def cost_pad(o, sides=(1, -1), like=None):
            two = [one(o, s) for s in sides]; shown = [x.pop("shown", None) for x in two]; r = {k: max((x[k] for x in two), key=lambda v: (v[1], v[0])) for k in two[0]}; gap = max(x["gap"][0] for x in two); r["gap"] = (gap, 0.)
            same = sum(abs(o[k] - like[k]) for k in ("x", "y", "z", "size")) * 1.5 + .008 * (abs(o["droop"] - like["droop"]) + abs(o["turn"] - like["turn"])) if like else 0
            if goal:
                g = grown(o); r["grow"] = (g / four, 1.); r["shown"] = still, busy = min(x[0] for x in shown), float(np.mean([x[1] for x in shown])); return (6 if strict else 2) * sum(bad(r[k]) for k in ("head", "arms", "guns", "legs", "foot")) + 2 * max(0, cover(o) - .06) + max(0, 1 - still / goal) + .5 * max(0, 1 - busy / goal) + .03 * max(0, gap - 4) + .06 * max(0, gap - 12) + 2.5 * max(0, r["in back"][1] - .08) + .3 * max(0, want - o["size"]) + 4 * max(0, g / high - 1) + 4 * max(0, 1 - g / low) + 1. * max(0, -.42 - o["x"]) + .6 * max(0, o["y"] - .50) + .003 * abs(o["droop"] - 14) + .002 * abs(o["turn"] - (20 if rank == 4 else 5)) + same, r
            return 2 * sum(bad(r[k]) for k in ("head", "arms", "guns", "legs", "foot")) + .10 * max(0, gap - 1.2) + .30 * max(0, gap - 2.5) + 2.5 * max(0, r["in back"][1] - .08) + 4 * max(0, .31 - o["y"]) + 1.3 * max(0, .36 - o["y"]) + .6 * max(0, o["y"] - .40) + 1. * abs(o["z"] - .02) + 1.2 * max(0, want - o["size"]) + 1. * max(0, -.22 - o["x"]) + .003 * abs(o["droop"] - 22) + .002 * abs(o["turn"] - 25) + same, r
        spots = ((.34, -.24, .0, .9), (.28, -.30, .04, .9), (.36, -.30, -.12, .8), (.40, -.36, .02, .9), (.20, -.40, .04, .8)) if not goal else ((.42, -.40, .06, .8), (.46, -.34, .14, .7), (.40, -.44, .20, .8), (.36, -.36, .0, .8))
        if "from" in what: starts = [now["pad"]] + ([{**now["pad"], "y": .5, "z": now["pad"]["z"] - .12, "droop": 14}] if rank == 2 else [])                                              # "from": starts from the place that is there; "strict": looks at more poses and minds every touch three times as much
        else: starts = [{**START["pad"], "y": y, "x": x, "z": z, "size": k, **(dict(droop=14, turn=5) if goal else {})} for y, x, z, k in spots]
        if "pad" in what:                                                                      # "feet" alone: the pieces stay, only their feet look for a better place
            best = min((search(cost_pad, {**o, "size": min(want, o["size"])}, R) for o in starts), key=lambda b: b[0]); both = best[1]; now["pad"] = both; now.pop("padR", 0); now.pop("wide", 0)
            print(f"  {name:12s} {rank} pads {best[0]:.2f} {both}  {say(best[2])}  gap {best[2]['gap'][0]:.1f}", flush=True)
            if max(best[2][k][1] for k in ("head", "arms", "guns", "legs", "foot")) > .015:                    # left and right alike does not work here: a little different then
                for s, key in ((1, "pad"), (-1, "padR")): b_ = search(lambda o: cost_pad(o, (s,), both), both, R); now[key] = b_[1]; print(f"  {name:12s} {rank} {key:4s} {b_[0]:.2f} {b_[1]}  {say(b_[2])}  gap {b_[2]['gap'][0]:.1f}", flush=True)
        for s, key in ((1, "footL"), (-1, "footR")): now[key] = [round(float(x), 4) for x in feet.best(half[s], Loose.blade(doll, s, **(now["pad"] if s > 0 else now.get("padR", now["pad"]))))[1]]
        f.write_text(json.dumps(P, indent=1))
    f.write_text(json.dumps(P, indent=1))
def outline(P, up=36):
    """Size of the outline of points seen from the game's camera, from behind and from in front, as sets of little squares."""
    out = []
    for s in (1, -1): a = math.radians(up); u = np.stack([P[:, 1], P[:, 0] * s * math.sin(a) + P[:, 2] * math.cos(a)], 1); out.append(set(map(tuple, np.floor(u / .025).astype(int).tolist())))
    return out
def fit_all(name):
    """The honest table: every 4th living pose, everything of this character against everything it wears. (deepest in units, share of poses deeper than one unit)
    All of it hangs on one bone, so the pieces cannot touch each other in motion. "grow": how much the outline of the character grows for the game's camera, from behind and in front."""
    doll = Doll(name); rows = []; c = Crowd(doll, "UpperChest", 4, .015, ((-1.1, -1.1, -.75), (.25, 1.1, .95))); few = lambda q: q[np.unique(np.floor(q / .012).astype(int), axis=0, return_index=True)[1]]; bare = outline(doll.p); T = doll.p[(doll.part == TORSO)]
    G = np.full((80, 80), 9.); g = lambda p: tuple(np.clip(((p[:, 1:] + .8) / .02).astype(int), 0, 79).T); B_ = doll.p[(doll.part == TORSO) | (doll.part == LEGS)]; np.minimum.at(G, g(B_), B_[:, 0]); bare_c = Crowd.__new__(Crowd); bare_c.__dict__.update(c.__dict__); k = c.p[:, 0] < G[g(c.p)] + .005; bare_c.p, bare_c.f, bare_c.l = c.p[k], c.f[k], c.l[k]     # what is outside the resting clothes
    for rank in RANKS:
        D = np.load(TEMP / f"rank{rank}.npz"); big = loose(doll, rank); W = wrapped(rank, D, doll, big); S = solids(D); inside_back = np.concatenate([W[q][0][W[q][2]].reshape(-1, 3) for q in ("back",)]); pts = {p: few(np.concatenate([W[q][0][W[q][2]].reshape(-1, 3) for q in (p, p + "_glow") if q in W])) for p in ("padL", "padR", "back")}
        for part, say in (("back", "mount"), ("padL", "footL"), ("padR", "footR")):
            k = D[part + "_piece"] < 0; tri = W[part][0][W[part][2][k]]; r = (bare_c if part == "back" else c).test(Solid([big[part].local(tri)]), big[part]); inside = float((np.linalg.norm(tri.reshape(-1, 3)[:, None, :] - T[None, ::9], axis=2).min(1) * 100).min()) if part == "back" else -float(S["back"].depth(big["back"].local(np.array([big["foot" + part[3]]])))[0]); rows.append((name, rank, say, {**{x: r[x][:2] for x in ("head", "arms", "guns", "legs")}, "to body": (inside, 0)}, {x: r[x][2] for x in ("head", "arms", "guns", "legs")}))
        for part in ("padL", "padR", "back"):
            r = c.test(S["pad" if part != "back" else "back"], big[part]); r = {k: r[k] for k in ("head", "arms", "guns", "legs")}
            if part != "back": other = np.concatenate([T, pts["back"]]); v = pts[part][::5]; r["gap"] = (float(min(np.linalg.norm(v[i:i + 50, None] - other[None, ::3], axis=2).min() for i in range(0, len(v), 50)) * 100), 0., "")
            rows.append((name, rank, part, {k: v[:2] for k, v in r.items()}, {k: v[2] for k, v in r.items()}))
        a = outline(np.concatenate(list(pts.values()))); rows.append((name, rank, "all", {"grow": tuple(len(x - b) / len(b) for x, b in zip(a, bare))}, {}))
        for n, k, place, r, _ in rows[-7:]: print(f"  {n:12s} {k} {place:5s} " + "  ".join(f"{k2} {v[0]:.2f}/{v[1]:.0%}" for k2, v in r.items() if v[0] > 1 or v[1] > .004 or k2 == "gap"), flush=True)
    json.dump([(a, b, c, {k: [float(x) for x in v] for k, v in r.items()}, {k: str(v) for k, v in w.items()}) for a, b, c, r, w in rows], open(TEMP / f"check_{name}.json", "w"))


# ------------------------------------------------------------------------------------------ pictures
def body_mesh(doll, T=None, bone=None):
    """The scanned body as a skin of little coloured tiles."""
    grey = doll.c[:, 0] < 0; key = lambda q, s: (np.floor(q / s).astype(np.int64) + 512) @ np.array([1 << 40, 1 << 20, 1])       # points without a colour: hide them where others have one, else borrow it
    if grey.any():
        for s in (.02, .04, .08):
            u, i = np.unique(key(doll.p[~grey], s), return_inverse=True); C = np.stack([np.bincount(i.ravel(), doll.c[~grey][:, k]) for k in range(3)], 1) / np.bincount(i.ravel())[:, None]
            g = np.nonzero(grey)[0]; q = key(doll.p[g], s); j = np.clip(np.searchsorted(u, q), 0, len(u) - 1); hit = u[j] == q; doll.c[g[hit]] = C[j[hit]]; grey = doll.c[:, 0] < 0
    p, n = (doll.p, doll.n) if T is None else (doll.posed(T[None], bone)[0], np.einsum("nb,bij,nj->ni", doll.w, doll.moves(T[None], bone)[0][:, :3, :3], doll.n)); k = len(p)
    a = np.cross(n, [.3, .2, .93]); a /= np.maximum(np.linalg.norm(a, axis=1, keepdims=True), 1e-9); b = np.cross(n, a); s = .009; p = p - n * .003
    V = np.stack([p - a * s - b * s, p + a * s - b * s, p + a * s + b * s, p - a * s + b * s], 1).reshape(-1, 3); me = bpy.data.meshes.new("body"); me.from_pydata(V.tolist(), [], np.arange(4 * k).reshape(-1, 4).tolist())
    side = int(np.ceil(np.sqrt(k))); img = bpy.data.images.new("bodycol", side, side); px = np.full((side * side, 4), .5, "f4"); px[:, 3] = 1; px[:k, :3] = np.where(doll.c >= 0, np.clip(doll.c, 0, 1) ** (1 / 2.2), .5); img.pixels.foreach_set(px.ravel())
    i = np.arange(k); uv = np.stack([(i % side + .5) / side, (i // side + .5) / side], 1); lay = me.uv_layers.new(name="uv"); lay.data.foreach_set("uv", np.repeat(uv, 4, 0).ravel().astype("f4"))
    me.normals_split_custom_set_from_vertices(np.repeat(n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9), 4, 0).tolist()) if hasattr(me, "normals_split_custom_set_from_vertices") else None
    return look(me, img)
def bone_of(sheet): return "UpperChest"                                                         # all of it is one rigid thing on the back: no part ever moves against another
def look(me, img):
    m = bpy.data.materials.new("m"); m.use_nodes = True; t = m.node_tree.nodes.new("ShaderNodeTexImage"); t.image = img; t.interpolation = "Closest" if img.name.startswith("bodycol") else "Linear"; m.node_tree.nodes.active = t; me.materials.append(m)
    o = bpy.data.objects.new("o", me); bpy.context.scene.collection.objects.link(o); return o
VIEWS = ((-18, 7), (-32, 36), (90, 6), (160, 12), (215, 36))
def show(out, jobs, views=VIEWS, size=400, wide=1.75, mid=(-.08, 0, .02)):
    """jobs = [(name, rank, pose matrix or None)]"""
    rows = []
    for name, rank, T in jobs:
        bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; doll = Doll(name); body_mesh(doll, T, "UpperChest" if T is not None else None)
        if rank:
            D = np.load(TEMP / f"rank{rank}.npz"); W = wrapped(rank, D, doll); img = bpy.data.images.load(str(TEMP / f"rank{rank}.png"))
            for part, (v, n, t, uv) in W.items():
                if T is not None: M = doll.moves(T[None], "UpperChest")[0][IX[bone_of(str(D[part + "_sheet"]))]]; v = v @ M[:3, :3].T + M[:3, 3]; n = n @ M[:3, :3].T
                me = bpy.data.meshes.new(part); me.from_pydata(v.tolist(), [], t.tolist()); me.uv_layers.new(name="uv").data.foreach_set("uv", (uv[t.ravel()] * [1, -1] + [0, 1]).ravel().astype("f4")); me.shade_smooth(); me.normals_split_custom_set_from_vertices(n.tolist()); look(me, img)
        sc.render.engine = "BLENDER_WORKBENCH"; sh = sc.display.shading; sh.light, sh.color_type, sh.show_cavity, sh.show_shadows, sh.shadow_intensity = "STUDIO", "TEXTURE", False, True, .25; sc.view_settings.view_transform = "Standard"; sc.render.resolution_x = sc.render.resolution_y = size
        cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam); sc.camera = cam; cam.data.type = "ORTHO"; cam.data.ortho_scale = wide; row = []
        for yaw, pitch in views:
            a, b = math.radians(yaw), math.radians(pitch); d = Vector((math.cos(a) * math.cos(b), math.sin(a) * math.cos(b), math.sin(b))); cam.location = Vector(mid) + d * 5; cam.rotation_euler = d.to_track_quat("Z", "Y").to_euler()
            sc.render.filepath = str(TEMP / "v.png"); bpy.ops.render.render(write_still=True); row.append(oiio.ImageBuf(sc.render.filepath).get_pixels(oiio.FLOAT)[..., :3])
        rows.append(np.concatenate(row, 1))
    px = np.concatenate(rows, 0).astype("f4"); b = oiio.ImageBuf(oiio.ImageSpec(px.shape[1], px.shape[0], 3, oiio.UINT8)); b.set_pixels(oiio.ROI(), px); b.write(str(out)); print("PICTURE", out)


# ------------------------------------------------------------------------------------------ join: write what the game reads
GLOWS = {3: ".04,.02,.05"}                                                                     # extra light of the glowing parts (they shine in the color they are painted with)
def join(which):
    """rank<n>.lua: what the parts are, their triangles and texture places (the same for everybody).  rank<n>.fit: for each of the 22
    characters in the game's order all points (3 x int16, 1/50 of a game unit) and normals (3 x int8).  rank<n>.png: the paint."""
    for rank in which:
        if not (TEMP / f"rank{rank}.npz").exists(): continue
        D = np.load(TEMP / f"rank{rank}.npz"); names = D["parts"].tolist(); f = lambda x: f"{x:.4g}"
        rows = [f"{{name='{p}',bone='{bone_of(str(D[p + '_sheet']))}',glow={str(p.endswith('_glow')).lower()},pack={str(p.startswith('back')).lower()},count={len(D[p + '_vi'])},uv={{{','.join('{' + f(a) + ',' + f(b) + '}' for a, b in D[p + '_uv'])}}},t={{{','.join(map(str, D[p + '_t'].ravel()))}}}}}" for p in names]
        data, total = [], sum(len(D[p + "_vi"]) for p in names)
        for name in NAMES:
            doll = Doll(name); W = wrapped(rank, D, doll); P = np.concatenate([W[q][0] for q in names]) * [100, -100, 100]; N = np.concatenate([W[q][1] for q in names]) * [1, -1, 1]
            assert np.abs(P).max() < 600, name; data.append(np.round(P * 50).astype("<i2").tobytes() + np.round(N * 127).astype("i1").tobytes())
        shutil.copy(TEMP / f"rank{rank}.png", OUT / f"rank{rank}.png"); (OUT / f"rank{rank}.fit").write_bytes(b"".join(data)); (OUT / f"rank{rank}.lua").write_text(f"return {{title='{RANKS[rank][0]}',points={total},glow={{{GLOWS.get(rank, '0,.30,.42')}}},parts={{\n" + ",\n".join(rows) + "}}\n"); print(f"WROTE rank {rank}: {total} points, {len(names)} parts, {len(b''.join(data)) / 1e6:.1f} MB")

# ------------------------------------------------------------------------------------------ icons for the shop window
def icons(size=288):
    """One picture of every set without a body, seen from behind, and an open and a shut eye for the switch."""
    to = OUT / "icons"; to.mkdir(parents=True, exist_ok=True); doll = Doll(MASTER)
    def ready():
        bpy.ops.wm.read_factory_settings(use_empty=True); return bpy.context.scene
    def take(sc, name, yaw, pitch):
        P = np.concatenate([np.array([o.matrix_world @ v.co for v in o.data.vertices]) for o in sc.objects if o.type == "MESH"]); a, b = math.radians(yaw), math.radians(pitch); d = Vector((math.cos(a) * math.cos(b), math.sin(a) * math.cos(b), math.sin(b))); q = d.to_track_quat("Z", "Y"); X, Y = np.array(q @ Vector((1, 0, 0))), np.array(q @ Vector((0, 1, 0))); u, v = P @ X, P @ Y
        mid = Vector(X * (u.min() + u.max()) / 2 + Y * (v.min() + v.max()) / 2); cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam); sc.camera = cam; cam.data.type = "ORTHO"; cam.data.ortho_scale = max(np.ptp(u), np.ptp(v)) * 1.08; cam.location = mid + d * 5; cam.rotation_euler = q.to_euler()
        sc.render.engine = "BLENDER_WORKBENCH"; sh = sc.display.shading; sh.light, sh.color_type, sh.show_shadows, sh.shadow_intensity = "STUDIO", "TEXTURE", True, .25; sc.view_settings.view_transform = "Standard"; sc.view_settings.exposure = .9; sc.render.film_transparent = True; sc.render.resolution_x = sc.render.resolution_y = size; sc.render.image_settings.file_format = "PNG"; sc.render.image_settings.color_mode = "RGBA"
        sc.render.filepath = str(to / f"armor_{name}.png"); bpy.ops.render.render(write_still=True); print("ICON", sc.render.filepath)
    for rank in RANKS:
        sc = ready(); D = np.load(TEMP / f"rank{rank}.npz"); img = bpy.data.images.load(str(TEMP / f"rank{rank}.png"))
        for part, (v, n, t, uv) in wrapped(rank, D, doll).items():
            me = bpy.data.meshes.new(part); me.from_pydata(v.tolist(), [], t.tolist()); me.uv_layers.new(name="uv").data.foreach_set("uv", (uv[t.ravel()] * [1, -1] + [0, 1]).ravel().astype("f4")); me.shade_smooth(); me.normals_split_custom_set_from_vertices(n.tolist()); look(me, img)
        take(sc, rank, 187, 22)
    for name in ("shown", "hidden"):
        sc = ready(); lens = np.array([(math.cos(a) * .5, math.copysign(abs(math.sin(a)) ** 1.25, math.sin(a)) * .29) for a in np.arange(40) / 40 * math.tau]); HERE[:] = ["back", "back"]; parts = []
        if name == "shown": parts = [(slab(shape(lens, .02), .05, .015, 1), (.62, .60, .54)), (slab(disc(.36, n=28), .05, .015, 1, z=.045), (.12, .30, .42)), (slab(disc(.17, n=20), .04, .01, 1, z=.085), (.02, .02, .03)), (slab(disc(.07, at=(.07, .07), n=12), .02, .005, 0, z=.12), (.85, .85, .82))]
        else:
            low = [(x, -.17 * (1 - (x / .5) ** 2) + .06) for x in np.linspace(-.5, .5, 17)]; parts = [(strip(low, .075, .05, .015), (.62, .60, .54))] + [(strip([(x, -.17 * (1 - (x / .5) ** 2) + .03), (x * 1.22, -.17 * (1 - (x / .5) ** 2) - .11)], .055, .05, .015), (.62, .60, .54)) for x in (-.34, -.17, 0, .17, .34)]
        for o, c in parts:
            m = bpy.data.materials.new("c"); m.diffuse_color = (*[x ** 2.2 for x in c], 1); o.data.materials.append(m)
        cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam); sc.camera = cam; cam.location = (0, 0, 5); cam.data.type = "ORTHO"; cam.data.ortho_scale = 1.25
        sc.render.engine = "BLENDER_WORKBENCH"; sh = sc.display.shading; sh.light, sh.color_type = "STUDIO", "MATERIAL"; sc.view_settings.view_transform = "Standard"; sc.render.film_transparent = True; sc.render.resolution_x = sc.render.resolution_y = size; sc.render.image_settings.color_mode = "RGBA"; sc.render.filepath = str(to / f"armor_{name}.png"); bpy.ops.render.render(write_still=True); print("ICON", sc.render.filepath)

# ------------------------------------------------------------------------------------------ posters from the pictures of tests/packs/armor_show.lua
def sharp(F, name, tan=math.tan(math.radians(12))):
    """Joins the two halves that armor_show takes through the long lens to one picture of twice the size (same place of the camera, only turned)."""
    P = [oiio.ImageBuf(str(F / f"{name}{i}.png")).get_pixels(oiio.FLOAT)[..., :3] for i in (1, 2)]; H, W = P[0].shape[:2]; half = math.atan(tan * H / W / 2); out = np.zeros((2 * H, 2 * W, 3), "f4")
    y, x = np.mgrid[0:2 * H, 0:2 * W]; X, Y = ((x + .5) / W - 1) * tan, -((y + .5) / H - 1) * tan * H / W
    for p, s in zip(P, (1, -1)):
        c, k = math.cos(half), s * math.sin(half); d, v = c + Y * k, Y * c - k; u, v = X / d / (tan / 2), v / d / (tan / 2 * H / W); px, py = (u + 1) / 2 * W - .5, (1 - v) / 2 * H - .5
        use = (y < H) == (s > 0); i, j = np.clip(px, 0, W - 1.001), np.clip(py, 0, H - 1.001); a, b = i.astype(int), j.astype(int); f, g = (i - a)[..., None], (j - b)[..., None]
        q = (p[b, a] * (1 - f) + p[b, a + 1] * f) * (1 - g) + (p[b + 1, a] * (1 - f) + p[b + 1, a + 1] * f) * g; out[use] = q[use]
    return out
def sign(lines, w, h, size):
    """A strip with words, one per column."""
    bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; n = len(lines); font = bpy.data.fonts.load("C:/Windows/Fonts/arialbd.ttf")
    for i, s in enumerate(lines): c = bpy.data.curves.new("t", "FONT"); c.body, c.size, c.align_x, c.align_y, c.font = s, size, "CENTER", "CENTER", font; o = bpy.data.objects.new("t", c); sc.collection.objects.link(o); o.location = ((i + .5) * w - n * w / 2, 0, 0)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam); sc.camera = cam; cam.location = (0, 0, 10); cam.data.type = "ORTHO"; cam.data.ortho_scale = w * n; cam.data.clip_end = 100
    sc.render.engine = "BLENDER_WORKBENCH"; sh = sc.display.shading; sh.light, sh.color_type, sh.single_color = "FLAT", "SINGLE", (.85, .80, .68); sc.view_settings.view_transform = "Standard"; sc.render.film_transparent = True; sc.render.resolution_x, sc.render.resolution_y = w * n, h
    sc.render.filepath = str(TEMP / "sign.png"); bpy.ops.render.render(write_still=True); p = oiio.ImageBuf(sc.render.filepath).get_pixels(oiio.FLOAT); return p[..., :3] * p[..., 3:] + .035 * (1 - p[..., 3:])
def board(out, rows, heads=(), size=40, head=90):
    """rows of pictures (arrays) side by side, with a line of words above each column."""
    S = np.concatenate([np.concatenate(r, 1) for r in rows], 0); w = rows[0][0].shape[1]
    if heads: S = np.concatenate([sign(heads, w, head, size), S], 0)
    b = oiio.ImageBuf(oiio.ImageSpec(S.shape[1], S.shape[0], 3, oiio.UINT8)); b.set_pixels(oiio.ROI(), np.ascontiguousarray(S.astype("f4"))); out.parent.mkdir(parents=True, exist_ok=True); b.write(str(out)); print("PICTURE", out, S.shape[1], "x", S.shape[0])
def line(folder, to="0_game_camera.png", W=2560, H=1440, up=.60, down=.60):
    """One row per character and side: the pictures of armor_ranks.lua, all taken from the place of the game's camera, put back into ONE frame of that camera."""
    F = Path(folder); J = json.loads((ROOT / "reports/armor_ranks.json").read_text()); rad = math.radians
    def axes(p, y): p, y = rad(p), rad(y); return np.array([(math.cos(p) * math.cos(y), math.cos(p) * math.sin(y), math.sin(p)), (-math.sin(y), math.cos(y), 0), (-math.sin(p) * math.cos(y), -math.sin(p) * math.sin(y), math.cos(p))])
    B = axes(J["pitch"], J["yaw"]); tan = math.tan(rad(J["fov"] / 2)); half = math.tan(rad(J["fov"] / 4)); rows = []; groups = {}
    for s in J["shots"]: groups.setdefault(s["file"].rsplit("_", 1)[0], []).append(s)
    for g in groups.values():
        P = [axes(s["pitch"], s["yaw"]) for s in g]; mid = [np.array([(p[0] @ B[1]) / (p[0] @ B[0]), (p[0] @ B[2]) / (p[0] @ B[0])]) / tan * W / 2 for p in P]; cx = [m[0] + W / 2 for m in mid]; gap = (cx[-1] - cx[0]) / (len(cx) - 1); cy = H / 2 - np.mean([m[1] for m in mid])
        y0, y1 = int(cy - up * gap), int(cy + down * gap); x0, x1 = int(cx[0] - gap * .52), int(cx[-1] + gap * .52); y, x = np.mgrid[y0:y1, x0:x1]; X, Y = ((x + .5) / W - .5) * 2 * tan, -((y + .5) - H / 2) / W * 2 * tan; ray = B[0] + X[..., None] * B[1] + Y[..., None] * B[2]; out = np.zeros((*x.shape, 3)); sum_ = np.zeros(x.shape)
        for s, p, c in zip(g, P, cx):
            I = oiio.ImageBuf(str(F / (s["file"] + ".png"))).get_pixels(oiio.FLOAT)[..., :3]; h, w = I.shape[:2]; d = ray @ p[0]; u, v = (ray @ p[1] / d / half * .5 + .5) * w - .5, h / 2 - ray @ p[2] / d / half * w / 2 - .5
            i, j = np.clip(u, 0, w - 1.001), np.clip(v, 0, h - 1.001); a, b = i.astype(int), j.astype(int); f_, k = (i - a)[..., None], (j - b)[..., None]; q = (I[b, a] * (1 - f_) + I[b, a + 1] * f_) * (1 - k) + (I[b + 1, a] * (1 - f_) + I[b + 1, a + 1] * f_) * k
            m = np.clip((gap / 2 + 8 - np.abs(x - c)) / 16, 0, 1) if s is not g[0] and s is not g[-1] else np.clip((gap / 2 + 8 - (x - c) * (1 if s is g[0] else -1)) / 16, 0, 1); out += q * m[..., None]; sum_ += m
        rows.append(out / np.maximum(sum_, 1e-6)[..., None])
    w = min(r.shape[1] for r in rows) // 6 * 6; rows = [r[:, :w].astype("f4") for r in rows]; words = ["no armor"] + [f"{r}. {RANKS[r][0]}" for r in RANKS]
    P = np.concatenate([sign(words, w // 6, 70, 26)] + rows, 0); o = ROOT / "reports/show/armor" / to; o.parent.mkdir(parents=True, exist_ok=True); b = oiio.ImageBuf(oiio.ImageSpec(P.shape[1], P.shape[0], 3, oiio.UINT8)); b.set_pixels(oiio.ROI(), np.ascontiguousarray(P.astype("f4"))); b.write(str(o)); print("PICTURE", o, P.shape[1], "x", P.shape[0])
def poster(folder):
    F = Path(folder); to = ROOT / "reports/show/armor"; cut = lambda p: p[:, int(.25 * p.shape[1]):int(.75 * p.shape[1])]
    board(to / "1_five_ranks.png", [[cut(sharp(F, f"one_{r}_{s}")) for r in RANKS] for s in "ab"], [f"{r}. {RANKS[r][0]}" for r in RANKS], 46, 100)
    for kind, name in (("mix", "2_all_22_characters"), ("riot", "2b_all_22_in_riot_gear")):
        load = lambda i, s: cut(oiio.ImageBuf(str(F / f"{kind}_{i:02d}_{s}.png")).get_pixels(oiio.FLOAT)[..., :3]); board(to / f"{name}.png", [[load(i, s) for i in who] for who in (range(1, 12), range(12, 23)) for s in "ab"])

if __name__ == "__main__":
    from mathutils import Vector
    a = sys.argv[sys.argv.index("--") + 1:]
    if a[0] == "design": [design(int(r)) for r in a[1:] or RANKS]
    if a[0] == "settle": settle(a[1], [int(r) for r in a[2:] if r.isdigit()] or RANKS, [r for r in a[2:] if not r.isdigit()] or ("pad", "back"))
    if a[0] == "fit": [fit_all(n) for n in a[1:] or NAMES]
    if a[0] == "seen": seen(a[1:] or NAMES)
    if a[0] == "icons": icons()
    if a[0] == "join": join([int(r) for r in a[1:]] or RANKS)
    if a[0] == "show": show(a[1], [(n, int(r), None) for n in a[3:] for r in a[2]])
    if a[0] == "moves":                                                                        # out.png rank Name ...: running, firing, swinging, reloading, dying
        jobs = []
        for n in a[3:]: k = Doll(n).kind; W = poses.what(k); jobs += [(n, int(r), poses(k)[np.nonzero(np.char.startswith(W, w))[0][i]]) for r in a[2] for w, i in (("run", 40), ("fire", 60), ("swing", 90), ("swing", 200), ("reload", 100), ("die", 20))]
        show(a[1], jobs, ((180, 10), (215, 36), (145, 36), (35, 36), (90, 10)), 330, 1.9)
    if a[0] == "poster": poster(a[1])
    if a[0] == "line": line(*a[1:3])
    if a[0] == "backs":                                                                        # Name ranks: a table of possible places for the thing on the back, for the difficult ones
        doll = Doll(a[1]); c = Crowd(doll, "UpperChest", 9, .024, ((-1.1, -.95, -.75), (.12, .95, .95)))
        for rank in (int(r) for r in a[2:]):
            D = np.load(TEMP / f"rank{rank}.npz"); S = solids(D)["back"]; q = D["back_flat"][D["back_vi"][np.unique(D["back_t"][D["back_piece"] < 0])]][:, :2]; box = (q.min(0) + q.max(0)) / 2, (q.max(0) - q.min(0)) / 2; rows = []
            for z in (-.38, -.32, -.26, -.20):
                for out in (.24, .30, .36, .42):
                    for tilt in (10, 24, 36):
                        for size in (.65, .8, 1.):
                            p = Loose.back(doll, z=z, out=out, tilt=tilt, size=size); r = c.test(S, p); worst = max(r[k][1] for k in ("head", "arms", "guns", "legs", "torso")); m = in_mount(c, p, box); rows.append((max(worst, m) + .02 * (1 - size) + .03 * max(0, out - .3), z, out, tilt, size, {k: (round(r[k][0], 1), round(r[k][1], 3)) for k in ("head", "arms", "guns", "torso")}, round(m, 3)))
            for r in sorted(rows, key=lambda r: r[0])[:7]: print(rank, *r)
