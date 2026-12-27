"""Shared art library: shapes and hand-painted textures in Zombieville's own style. Available in every modelkit and
creaturekit file. The numbers come from measuring the game's five zombie textures; see docs/ART.md.

  paint(obj, "skin", SKIN.green, moles=6)      say what an object is made of (instead of colour())
  Materials: skin cloth metal gold silver bone eye leather hair fur silk lens chitin gel stone wood lava flat
  Options for any material:
    moles=N         soft round blemishes            stains=0..1    grime, mostly low down
    blood=0..1      dark red splashes near edges    plaid=True     checked cloth (like the brown shirt)
    stripes=(rgb,n) painted bands                   cracks=rgb     glowing cracks
    glow=rgb        colour of an eye's centre       shift=x        lighter (>0) or darker (<0) overall
    detail=2        twice the texture sharpness, for small parts people look at (faces, badges)
Hats, gear and clothes MUST be marked with wear() and seated with the helpers in tools/fitkit.py: the kits check every
frame and refuse to export anything that cuts into the body or floats off it.
Everything not given a material keeps the plain colour() look; do not ship that.
"""
import bpy, bmesh, math, random
import numpy as np
import OpenImageIO as oiio
from mathutils import Vector, Matrix, noise as mnoise
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree


class SKIN:                     # medians measured from the game's textures
    green, pale, teal, lavender, olive = (.26, .33, .15), (.43, .46, .33), (.13, .30, .24), (.35, .38, .48), (.27, .29, .11)
    rot, burnt, frost, plague = (.30, .22, .20), (.16, .11, .10), (.34, .45, .52), (.36, .36, .10)
class CLOTH:
    brown, denim, navy, vest, orange, teal = (.26, .22, .11), (.09, .16, .22), (.13, .19, .24), (.43, .43, .36), (.28, .18, .09), (.13, .22, .25)
    red, black, purple, white, moss = (.34, .10, .08), (.11, .11, .13), (.21, .13, .26), (.50, .49, .45), (.17, .22, .10)
class STUFF:
    leather, wood, steel, iron, silver, gold, bone, horn, tooth = (.24, .12, .06), (.26, .17, .09), (.34, .37, .40), (.17, .18, .20), (.50, .54, .60), (.62, .43, .10), (.55, .50, .38), (.40, .33, .22), (.60, .56, .44)
    blood, stone, chitin, slime = (.30, .03, .04), (.27, .27, .26), (.17, .11, .20), (.16, .46, .14)
class EYE:                      # (centre, rim)
    yellow, red, magenta, ice, toxic = ((.98, .88, .25), (.62, .45, .06)), ((1, .45, .08), (.52, .06, .02)), ((.98, .86, .22), (.45, .04, .22)), ((.85, .97, 1), (.10, .35, .60)), ((.85, 1, .35), (.15, .42, .05))


def paint(obj, kind, base, **opt):
    if kind not in KINDS:
        raise SystemExit(f"unknown material {kind}; use one of {', '.join(KINDS)}")
    obj["mat"] = len(SPECS)
    SPECS.append((kind, base, opt))
    obj["detail"] = float(opt.get("detail", 1.5 if kind == "eye" else 1))
    if "sharp" in opt or kind in ROUND: obj["sharp"] = opt.get("sharp", ROUND.get(kind))
    if not obj.get("flat"):
        obj["smooth"] = True
    return obj
SPECS = []
ROUND = {"eye": 180, "gel": 180, "hair": 100, "fur": 80, "skin": 65, "bone": 70, "gold": 80}   # edges flatter than this look smooth


# ---------------------------------------------------------------------------------------------- shapes
def _obj():
    return bpy.context.object

def chunk(size, at=(0, 0, 0), rot=(0, 0, 0), bevel=.18, wonk=.05, seed=0):
    """A chunky, slightly wonky bevelled block: the game's look for crates, plates, buckles, heads."""
    bpy.ops.mesh.primitive_cube_add(size=1, location=at, rotation=rot); o = _obj()
    o.data.transform(Matrix.Diagonal((*size, 1)))
    bm = bmesh.new(); bm.from_mesh(o.data)
    r = random.Random(seed)
    for v in bm.verts:
        v.co *= 1 + r.uniform(-wonk, wonk)
    bmesh.ops.bevel(bm, geom=bm.edges[:], offset=min(size) * bevel, segments=2, profile=.6, affect="EDGES")
    bm.to_mesh(o.data); bm.free()
    return o

def blob(r, at=(0, 0, 0), scale=(1, 1, 1), n=3, wonk=.06, seed=0):
    """An uneven ball: bodies, bellies, heads, warts."""
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=n, radius=r, location=at); o = _obj()
    for v in o.data.vertices:
        v.co *= 1 + wonk * mnoise.noise(v.co / r * 1.3 + Vector((seed * 7.1, 0, 0)))
    o.data.transform(Matrix.Diagonal((*scale, 1)))
    return o

def spike(at, direction, length, radius, bend=(0, 0, 0), n=8, rings=5):
    """A claw, horn, thorn or tooth from a base point, curving by `bend`."""
    from modelkit import tube
    d, b = Vector(direction).normalized(), Vector(bend)
    pts = [Vector(at) + d * length * t + b * length * t * t for t in (i / (rings - 1) for i in range(rings))]
    pts.insert(0, Vector(at) - d * radius * .8)
    return tube(pts, [radius] + [radius * (1 - (i / (rings - 1)) ** 1.3) + .004 for i in range(rings)], n)

def eyeball(r, at, facing=(1, 0, 0), look=EYE.yellow):
    """The game's glowing eye. `facing` is where the bright centre points."""
    bpy.ops.mesh.primitive_uv_sphere_add(segments=14 if r > .09 else 8, ring_count=9 if r > .09 else 5, radius=r, location=at)
    return paint(_obj(), "eye", look[1], glow=look[0], facing=tuple(facing))

def cloth_ring(points, drop, flare=1.12, thick=.025, teeth=.35, seed=0):
    """A torn piece of clothing hanging from a ring of points: capes, skirts, collars, sleeves. The hem is ragged like
    the zombies' shirts. drop = how far down it hangs."""
    from modelkit import mesh
    n, r = len(points), random.Random(seed)
    c = sum((Vector(p) for p in points), Vector()) / n
    rows = 5
    V, F = [], []
    for k in range(rows):
        t = k / (rows - 1)
        for i, p in enumerate(points):
            p = Vector(p); out = Vector((p.x - c.x, p.y - c.y, 0))
            rag = (r.random() if i % 2 else r.random() * .3) * teeth if k == rows - 1 else 0
            V.append(Vector((c.x + out.x * (1 + (flare - 1) * t), c.y + out.y * (1 + (flare - 1) * t), p.z - drop * (t - rag * .5))))
    for k in range(rows - 1):
        for i in range(n):
            j = (i + 1) % n
            F.append((k * n + i, (k + 1) * n + i, (k + 1) * n + j, k * n + j))
    o = mesh(V, F)
    m = o.modifiers.new("s", "SOLIDIFY"); m.thickness = thick
    bpy.context.view_layer.objects.active = o; bpy.ops.object.modifier_apply(modifier="s")
    return o

def _hatlike(parts, at, tilt):
    for o in parts:
        o.data.transform(Matrix.Diagonal((1, .93, 1, 1))); o.location = at; o.rotation_euler = tilt
    return parts

def hat(r=.3, at=(0, 0, 0), tilt=(0, 0, 0), color=CLOTH.brown, band=CLOTH.navy):
    """The spitter's battered little hat. r = brim radius. Hollow underneath, so a head fits inside: seat it with settle()."""
    p = [(.60, .16), (.625, .03), (.97, .015), (1.0, .05), (.96, .075), (.67, .09), (.655, .14), (.60, .55), (.52, .70), (.40, .73), (.18, .62), (0, .60)]
    b = [(.668, .10), (.682, .115), (.655, .29), (.632, .30)]
    return _hatlike([paint(lathe([(x * r, y * r) for x, y in p], 18), "cloth", color, stains=.5, sharp=40), paint(lathe([(x * r, y * r) for x, y in b], 18), "cloth", band, stains=.3, sharp=40)], at, tilt)

def top_hat(r=.27, at=(0, 0, 0), tilt=(0, 0, 0), color=(.135, .13, .165), band=(.42, .09, .08), tall=1.25):
    """A gentleman's top hat: curled brim, crown that widens at the top, silk ribbon. Hollow underneath like hat()."""
    p = [(.57, .22), (.60, .03), (.98, .06), (1.02, .11), (.96, .13), (.66, .085), (.60, .16), (.575, .55 * tall), (.60, .85 * tall), (.66, 1.0 * tall), (.62, 1.05 * tall), (0, 1.06 * tall)]
    b = [(.612, .13), (.635, .15), (.622, .38), (.59, .40)]
    return _hatlike([paint(lathe([(x * r, y * r) for x, y in p], 18), "silk", color, sharp=35), paint(lathe([(x * r, y * r) for x, y in b], 18), "cloth", band, sharp=35)], at, tilt)

def monocle(eye, r, facing=(1, 0, 0), hang=None, on=(), metal=STUFF.silver, glow=EYE.yellow[0]):
    """A polished silver rim with a dark outline (never gold: it melts into a yellow eye) holding a glass lens in front of an eyeball of radius r at `eye`. The lens is painted: the
    eye shows through, bigger and paler, with bright diagonal glints. A bead chain droops to the point `hang`, lying on
    top of the objects in `on` instead of passing through them."""
    from modelkit import ring
    from fitkit import drape
    f = Vector(facing).normalized(); side = Vector((0, 0, 1)).cross(f).normalized(); e = Vector(eye); q = f.to_track_quat("Z", "Y").to_euler()
    m, fwd, R, bulge = r * .095, r * .72, r * 1.05, r * .33; c = (R * R + bulge * bulge) / (2 * bulge)
    lens = lathe([(0, bulge)] + [(R * k / 5, bulge - c + (c * c - (R * k / 5) ** 2) ** .5) for k in range(1, 6)][:-1] + [(R - m * .3, 0)], 22)
    lens.location = e + f * fwd; lens.rotation_euler = q
    out = [paint(lens, "lens", (.62, .80, .92), glow=glow, detail=2.6, sharp=180), paint(ring(R + m * .15, m, e + f * fwd, q, 26, 7), "silver", metal, sharp=180, detail=1.6), paint(ring(R + m * .75, m * .85, e + f * (fwd - m * .9), q, 26, 6), "flat", (.07, .07, .10))]
    if hang:
        s = 1 if Vector(hang).y > e.y else -1; a = e + f * fwd + side * s * (R + m * 1.7 + r * .11); b = Vector(hang); big, small = r * .090, r * .070
        n = max(5, int((b - a).length * 1.5 / (r * .19)))
        pts = [a] + [a.lerp(b, i / n) - Vector((0, 0, 4 * i / n * (1 - i / n) * (b - a).length * .45)) for i in range(1, n + 1)]
        if on: pts = drape(pts, list(on), r * .13)
        out += [paint(blob(r * .12 if i == 0 else big if i % 2 else small, p, n=1, wonk=0), "silver", metal) for i, p in enumerate(pts)]
    return out

def lathe(profile, n=16):
    """Spin a (radius, height) outline round the vertical axis: hats, cups, bells, barrels, bottles."""
    from modelkit import mesh
    V, F, rows = [], [], []
    for a, b in profile:
        if a < 1e-6: rows.append([len(V)] * n); V.append((0, 0, b))
        else: rows.append([len(V) + i for i in range(n)]); V += [(a * math.cos(i * math.tau / n), a * math.sin(i * math.tau / n), b) for i in range(n)]
    for p, q in zip(rows, rows[1:]):
        for i in range(n):
            f = list(dict.fromkeys((p[i], p[(i + 1) % n], q[(i + 1) % n], q[i]))); len(f) > 2 and F.append(tuple(f))
    return mesh(V, F)

def rivets(points, r=.03):
    """Bolt heads on (point, normal) pairs."""
    out = []
    for p, nrm in points:
        bpy.ops.mesh.primitive_uv_sphere_add(segments=8, ring_count=5, radius=r, location=p)
        o = _obj(); o.data.transform(Matrix.Diagonal((1, 1, .6, 1))); o.rotation_euler = Vector(nrm).to_track_quat("Z", "Y").to_euler(); out.append(o)
    return out


# ---------------------------------------------------------------------------------------------- painting
def rgb2hsv(c):
    c = np.asarray(c, float); mx, mn = c.max(-1), c.min(-1); d = np.maximum(mx - mn, 1e-9)
    r, g, b = c[..., 0], c[..., 1], c[..., 2]
    h = np.where(mx == r, ((g - b) / d) % 6, np.where(mx == g, (b - r) / d + 2, (r - g) / d + 4)) / 6
    return h, np.where(mx > 0, (mx - mn) / np.maximum(mx, 1e-9), 0), mx

def hsv2rgb(h, s, v):
    h, s, v = np.broadcast_arrays(h % 1, np.clip(s, 0, 1), v)
    k = lambda n: (n + h * 6) % 6
    f = lambda n: v - v * s * np.clip(np.minimum(k(n), 4 - k(n)), 0, 1)
    return np.stack([f(5), f(3), f(1)], -1)

def noise3(p, scale, seed=0):
    """Smooth 0..1 noise in 3D (so it has no seams between UV islands)."""
    q = p * scale + seed * 17.3; i = np.floor(q).astype(np.int64); f = q - i; f = f * f * (3 - 2 * f); out = 0
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                a, b, c = i[:, 0] + dx, i[:, 1] + dy, i[:, 2] + dz
                x = (a * 374761393 + b * 668265263 + c * 2147483647 + seed * 974711) & 0xFFFFFFFF
                x = ((x ^ (x >> 13)) * 1274126177) & 0xFFFFFFFF
                out = out + ((x ^ (x >> 16)) & 0xFFFF) / 65535 * (f[:, 0] if dx else 1 - f[:, 0]) * (f[:, 1] if dy else 1 - f[:, 1]) * (f[:, 2] if dz else 1 - f[:, 2])
    return out

smooth = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
lerp = lambda a, b, t: a + (np.asarray(b) - a) * np.asarray(t)[..., None]

def tones(base, k):
    """Colour at tone k: 0 deepest shadow, .5 the base colour, 1 highlight. Matches how the originals shift: highlights
    are ~1.65x brighter, paler and a little yellower; shadows ~.55x, richer and a little cooler."""
    h, s, v = rgb2hsv(base); k = np.clip(k, 0, 1.15)
    up, dn = np.clip(k * 2 - 1, 0, 1.3), np.clip(1 - k * 2, 0, 1)
    dh = ((.16 - h + .5) % 1 - .5)                                    # way to yellow
    return hsv2rgb(h + np.clip(dh, -.06, .06) * up * .45 - np.clip(dh, -.05, .05) * dn * .3, s * (1 - .28 * up + .12 * dn), v * (1 + .65 * up) * (1 - .45 * dn))

class Texels:
    """What every painted texel knows about itself."""
    def __init__(s, p, n, ao, near, edge, crease, lo, hi, seed):
        s.p, s.n, s.ao, s.near, s.edge, s.crease, s.seed = p, n, ao, near, edge, crease, seed
        s.h = (p[:, 2] - lo) / max(hi - lo, 1e-6)                      # height within the object, 0..1
        s.size = max(hi - lo, 1e-3)
    def light(s, up=.24, fwd=.08, ao=.42, soft=.16):
        """The painted light: from above, a little from the front, darker where surfaces meet, big soft blotches."""
        r = 1 / max(s.size, .15)
        return .46 + up * s.n[:, 2] + fwd * s.n[:, 0] + ao * (s.ao - .72) + soft * (noise3(s.p, 1.7 * r, s.seed) - .5) + .08 * (s.h - .5)

def _skin(t, base, o):
    c = tones(base, t.light() + .10 * smooth(.6, .9, noise3(t.p, 3.2 / t.size, t.seed + 3)))
    return c
def _cloth(t, base, o):
    r = 1 / max(t.size, .2)
    fold = noise3(t.p * [2.2, 2.2, .7], 2.4 * r, t.seed + 5)                                 # long vertical folds
    k = t.light(.26, .10, .48, .20) + .26 * (smooth(.35, .75, fold) - .5)
    c = tones(base, k)
    if o.get("plaid"):
        a = np.arctan2(t.p[:, 1] - t.p[:, 1].mean(), t.p[:, 0] - t.p[:, 0].mean()); g = 9
        c = c * (1 - .16 * ((np.sin(a * 7) > .55) | (np.sin(t.p[:, 2] * g * 3) > .6)))[:, None]
    return lerp(c, tones(base, np.full(len(k), .98)), .75 * smooth(.030, .012, t.edge))      # the pale strip on every edge
def _metal(t, base, o):
    k = t.light(.30, .10, .50, .10) + .16 * smooth(.62, .70, noise3(t.p * [1, 1, .25], 6 / t.size, t.seed))
    c = tones(base, k)
    c = lerp(c, np.array(base) * .5 * [1.15, .85, .65], .5 * smooth(.55, .8, noise3(t.p, 4 / t.size, t.seed + 9)) * smooth(.9, .5, t.ao))
    return lerp(c, tones(base, np.full(len(k), 1.12)), .85 * smooth(.026, .008, t.edge))
def _gold(t, base, o):
    k = t.light(.34, .12, .5, .12); band = np.sin(t.p[:, 2] / t.size * 9 + noise3(t.p, 3 / t.size, t.seed) * 3)
    c = tones(base, k + .10 * band); return lerp(c, np.array([.98, .86, .42]), .8 * smooth(.028, .008, t.edge))
def _silver(t, base, o):
    """Polished metal: cool, high contrast, crisp dark and light bands like a cartoon mirror."""
    a = np.arctan2(t.p[:, 1] - t.p[:, 1].mean(), t.p[:, 2] - t.p[:, 2].mean()); k = t.light(.34, .12, .5, .08)
    c = tones(base, k + .10); s = np.sin(a * 3 + .6); c = lerp(c, np.array([.93, .97, 1.0]), .85 * smooth(.35, .75, s)); return lerp(c, np.array(base) * [.38, .42, .52], .7 * smooth(-.6, -.9, s))
def _bone(t, base, o):
    c = tones(base, t.light(.22, .08, .45, .12)); g = noise3(t.p * [1, 1, .3], 9 / t.size, t.seed)
    c = c * (1 - .20 * smooth(.6, .72, g))[:, None]
    return lerp(c, np.array(base) * [.55, .42, .30], .7 * smooth(.75, .35, t.near))          # stained at the root
def _eye(t, base, o):
    f = np.array(o.get("facing", (1, 0, 0)), float); f /= np.linalg.norm(f); f = f + [0, 0, .25]; f /= np.linalg.norm(f)
    d = t.n @ f; glow = np.array(o.get("glow", (1, .9, .3)))
    c = lerp(np.broadcast_to(np.array(base) * .75, (len(d), 3)), np.array(base), smooth(-.2, .45, d))
    c = lerp(c, glow * .82, smooth(.35, .82, d)); return lerp(c, np.minimum(glow * 1.05 + .04, 1), smooth(.80, .98, d))
def _lens(t, base, o):
    """Glass over an eye: glow in the middle, cool glass towards the rim, two diagonal glints."""
    n = t.n.mean(0); n /= np.linalg.norm(n); a = np.cross([0, 0, 1], n); a /= np.linalg.norm(a); b = np.cross(n, a)
    u, v = t.p @ a, t.p @ b; u, v = u - (u.max() + u.min()) / 2, v - (v.max() + v.min()) / 2; R = max(u.max(), v.max()); u, v = u / R, v / R; d = np.hypot(u, v)
    glow = np.array(o.get("glow", (1, .9, .3))); base = np.array(base)
    c = lerp(np.broadcast_to(np.array([.07, .09, .14]), (len(d), 3)), base, smooth(.95, .84, d))
    c = lerp(c, glow * [.80, .66, .55], smooth(.74, .60, d)); c = lerp(c, np.minimum(glow * 1.04 + .03, 1), smooth(.56, .28, np.hypot(u, v - .05)))
    c = lerp(c, np.array([.10, .07, .05]), smooth(.17, .13, np.hypot(u + .02, v)))                            # a tiny squinting pupil
    w = u * .72 + v * .70; along = u * .70 - v * .72
    for mid, half in ((.44, .115), (.20, .045)): c = lerp(c, np.array([.98, 1, .97]), .92 * smooth(half + .03, half - .01, abs(-u * .72 + v * .70 - mid)) * smooth(.86, .80, d))
    return c
def _leather(t, base, o):
    c = tones(base, t.light(.26, .12, .45, .14)); return lerp(c, tones(base, np.full(len(c), 1.0)), .5 * smooth(.024, .008, t.edge))
def _hair(t, base, o):
    a = noise3(t.p * [6, 6, .8], 3 / t.size, t.seed); return tones(base, t.light(.26, .06, .45, .06) + .30 * (smooth(.3, .7, a) - .5))
def _fur(t, base, o):
    """Short painted tufts lying down the body, like the brush strokes in the zombies' hair."""
    q = t.p + .10 * t.size * (np.stack([noise3(t.p, 5 / t.size, s) for s in (4, 5, 6)], 1) - .5)
    a, b = noise3(q * [5, 5, 1.1], 3.2 / t.size, t.seed), noise3(q * [5, 5, 1.3], 6.5 / t.size, t.seed + 1)
    return tones(base, t.light(.32, .10, .58, .22) + .30 * (smooth(.3, .7, a) - .5) + .12 * (smooth(.35, .65, b) - .5))
def _silk(t, base, o):
    """Dark dressy cloth with a soft vertical sheen."""
    a = np.arctan2(t.p[:, 1] - t.p[:, 1].mean(), t.p[:, 0] - t.p[:, 0].mean())
    c = tones(base, t.light(.22, .08, .42, .06) + .42 * smooth(.55, 1, np.cos(a - .5)) + .22 * smooth(.75, 1, np.cos(a + 1.5)) - .06)
    return lerp(c, tones(base, np.full(len(c), 1.15)) * 1.15, .8 * smooth(.022, .007, t.edge))
def _chitin(t, base, o):
    k = t.light(.34, .12, .60, .24); c = tones(base, k)
    shine = smooth(.55, .95, t.n @ (np.array([.35, .25, .9]) / 1.0)) * smooth(.3, .6, noise3(t.p, 2.2 / t.size, t.seed + 1))
    return lerp(lerp(c, tones(base, np.full(len(k), 1.15)), .55 * shine), tones(base, np.full(len(k), .95)), .5 * smooth(.03, .01, t.edge))
def _gel(t, base, o):
    k = t.light(.18, .06, .30, .18); c = tones(base, k)
    c = lerp(c, np.minimum(np.array(base) * [1.7, 1.45, 1.3] + .05, 1), .6 * smooth(.35, .0, t.h))   # light pools at the bottom of jelly
    b = noise3(t.p, 7 / t.size, t.seed + 2); c = lerp(c, tones(base, np.full(len(k), 1.1)), .6 * smooth(.74, .80, b))
    return lerp(c, tones(base, np.full(len(k), 1.15)) * 1.15, .8 * smooth(.80, .97, t.n @ (np.array([.45, .35, .82]) / 1.0)))
def _stone(t, base, o):
    q = np.floor(noise3(t.p, 5 / t.size, t.seed) * 5) / 5; c = tones(base, t.light(.26, .06, .5, .12) + .18 * (q - .4))
    return lerp(c, tones(base, np.full(len(c), 1.0)), .6 * smooth(.03, .01, t.edge))
def _wood(t, base, o):
    g = np.sin((t.p[:, 1] + .3 * noise3(t.p, 4 / t.size, t.seed)) * 60 / max(t.size, .3)); c = tones(base, t.light(.24, .08, .45, .10) + .07 * g)
    return lerp(c, tones(base, np.full(len(c), 1.0)), .65 * smooth(.03, .01, t.edge))
def _lava(t, base, o):
    return tones(base, t.light(.2, .06, .45, .2))
def _flat(t, base, o):
    return np.broadcast_to(np.array(base, float), (len(t.p), 3)).copy()
KINDS = {"skin": _skin, "cloth": _cloth, "metal": _metal, "gold": _gold, "silver": _silver, "bone": _bone, "eye": _eye, "lens": _lens, "leather": _leather, "hair": _hair, "fur": _fur, "silk": _silk, "chitin": _chitin,
         "gel": _gel, "stone": _stone, "wood": _wood, "lava": _lava, "flat": _flat}

def _extras(c, t, base, o, kind):
    rng = np.random.default_rng(t.seed + 11); k = t.light()
    for i in range(int(o.get("moles", 0))):                                      # soft darker spot, slightly paler ring
        at = t.p[rng.integers(len(t.p))]; r = t.size * rng.uniform(.025, .075); d = np.linalg.norm((t.p - at) * [1, 1, rng.uniform(.7, 1.3)], axis=1) / r
        c = lerp(c, tones(base, k + .10), .35 * smooth(1.9, 1.2, d) * smooth(.8, 1.2, d)); c = lerp(c, tones(base, k - .30) * [1.05, .92, .85], .75 * smooth(1.15, .55, d))
    if o.get("stripes"):
        col, n = o["stripes"]; w = np.sin((t.p[:, 0] + .12 * t.size * noise3(t.p, 4 / t.size, t.seed)) / t.size * n * 2 * np.pi)
        c = lerp(c, tones(col, k), smooth(.25, .5, w))
    if o.get("stains"):
        g = noise3(t.p, 3.6 / t.size, t.seed + 21) - .30 * t.h; c = lerp(c, c * [.62, .48, .36], o["stains"] * smooth(.42, .54, g))
    if o.get("blood"):
        g = noise3(t.p, 4.2 / t.size, t.seed + 31) + .22 * smooth(.12, .0, t.edge) - .22 * t.h; c = lerp(c, tones(STUFF.blood, k), o["blood"] * smooth(.50, .56, g))
    if o.get("cracks"):
        rng2 = np.random.default_rng(t.seed + 5); q = t.p + (np.stack([noise3(t.p, 6 / t.size, s) for s in (1, 2, 3)], 1) - .5) * .16 * t.size
        n = int(o.get("cells", 26)); s = t.p[rng2.integers(0, len(t.p), n)]; d = np.sort(np.linalg.norm(q[:, None] - s[None], axis=2), 1)[:, :2]
        e = (d[:, 1] - d[:, 0]) / t.size; g = np.array(o["cracks"]); c = lerp(c, g * [.75, .5, .4], .8 * smooth(.09, .02, e)); c = lerp(c, np.minimum(g * 1.05 + [.05, .22, .08], 1), smooth(.035, .010, e))
    return np.clip(c * (1 + .5 * o.get("shift", 0)), 0, 1)


def unwrap(objs):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        while len(o.data.uv_layers): o.data.uv_layers.remove(o.data.uv_layers[0])
        o.data.uv_layers.new(name="uv"); o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(70), island_margin=0, scale_to_bounds=False)
    bpy.ops.uv.select_all(action="SELECT"); bpy.ops.uv.average_islands_scale()
    if any(o.get("detail", 1) != 1 for o in objs):                                # small but important parts get more pixels
        bpy.ops.object.mode_set(mode="OBJECT")
        for o in objs:
            if o.get("detail", 1) != 1:
                uv = np.empty(len(o.data.loops) * 2, np.float32); o.data.uv_layers[0].uv.foreach_get("vector", uv); o.data.uv_layers[0].uv.foreach_set("vector", uv * o["detail"])
        bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.pack_islands(margin=.006, rotate=True)
    bpy.ops.object.mode_set(mode="OBJECT")


def render_texture(path, size=512, seed=1, rays=20):
    """UV-unwrap everything in the scene, paint it, save the PNG. Call once, in the rest pose."""
    objs = sorted((o for o in bpy.context.scene.objects if o.type == "MESH" and not o.get("scan")), key=lambda o: o.name)
    for o in objs:
        o.data.shade_smooth() if o.get("smooth") else o.data.shade_flat()
        if o.get("smooth"): o.data.set_sharp_from_angle(angle=math.radians(o.get("sharp", 42)))
    unwrap(objs); bpy.context.view_layer.update()
    P, N, O = np.zeros((size, size, 3)), np.zeros((size, size, 3)), np.full((size, size), -1)
    allv, allf, base, ob = [], [], 0, []
    for k, o in enumerate(objs):
        me = o.data; me.calc_loop_triangles(); M = np.array(o.matrix_world); R = np.linalg.inv(M[:3, :3]).T
        co = np.empty(len(me.vertices) * 3); me.vertices.foreach_get("co", co); co = co.reshape(-1, 3) @ M[:3, :3].T + M[:3, 3]
        cn = np.empty(len(me.loops) * 3); me.corner_normals.foreach_get("vector", cn); cn = cn.reshape(-1, 3) @ R.T
        uv = np.empty(len(me.loops) * 2); me.uv_layers[0].uv.foreach_get("vector", uv); uv = uv.reshape(-1, 2)
        tv = np.empty(len(me.loop_triangles) * 3, int); me.loop_triangles.foreach_get("vertices", tv); tl = np.empty_like(tv); me.loop_triangles.foreach_get("loops", tl)
        tv, tl = tv.reshape(-1, 3), tl.reshape(-1, 3)
        allv.append(co); allf.append(tv + base); base += len(co)
        lo, hi = co[:, 2].min(), co[:, 2].max(); ext = (co.max(0) - co.min(0)).max()
        # sharp outer edges, for the painted edge strips
        bm = bmesh.new(); bm.from_mesh(me); pts = []
        for e in bm.edges:
            if len(e.link_faces) == 2 and e.is_convex and e.calc_face_angle(0) > math.radians(max(38, o.get("sharp", 0))) or e.is_boundary:
                a, b = (o.matrix_world @ v.co for v in e.verts); n = max(2, int((b - a).length / .02)); pts += [a.lerp(b, i / n) for i in range(n + 1)]
        bm.free(); kd = KDTree(len(pts))
        for i, p in enumerate(pts): kd.insert(p, i)
        kd.balance(); ob.append((lo, max(hi, lo + 1e-3), ext, kd if pts else None))
        for a, b in zip(tv, tl):
            q = np.stack([uv[b, 0] * size - .5, (1 - uv[b, 1]) * size - .5], 1)
            x0, y0 = np.maximum(np.floor(q.min(0)).astype(int), 0); x1, y1 = np.minimum(np.ceil(q.max(0)).astype(int), size - 1)
            if x1 < x0 or y1 < y0: continue
            X, Y = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1)); d = (q[1, 1] - q[2, 1]) * (q[0, 0] - q[2, 0]) + (q[2, 0] - q[1, 0]) * (q[0, 1] - q[2, 1])
            if abs(d) < 1e-9: continue
            u = ((q[1, 1] - q[2, 1]) * (X - q[2, 0]) + (q[2, 0] - q[1, 0]) * (Y - q[2, 1])) / d; v = ((q[2, 1] - q[0, 1]) * (X - q[2, 0]) + (q[0, 0] - q[2, 0]) * (Y - q[2, 1])) / d
            w = np.stack([u, v, 1 - u - v], -1); inside = w.min(-1) > -.02
            if not inside.any(): continue
            w = np.clip(w[inside], 0, 1); yy, xx = Y[inside], X[inside]
            P[yy, xx] = w @ co[a]; N[yy, xx] = w @ cn[b]; O[yy, xx] = k
    N /= np.maximum(np.linalg.norm(N, axis=-1, keepdims=True), 1e-9)
    tree = BVHTree.FromPolygons([Vector(v) for v in np.concatenate(allv)], np.concatenate(allf).tolist())
    # Occlusion on a coarse grid (smooth anyway), then spread out. `near` uses short rays: contact shadows.
    step = max(1, size // 170); rng = np.random.default_rng(3); dirs = rng.normal(size=(rays, 3)); dirs /= np.linalg.norm(dirs, axis=1)[:, None]; dirs = [Vector(d) for d in dirs]
    big = max(o[2] for o in ob); A = np.full((size, size, 2), np.nan)
    for y in range(step // 2, size, step):
        for x in np.nonzero(O[y, step // 2::step] >= 0)[0] * step + step // 2:
            n = Vector(N[y, x]); p = Vector(P[y, x]) + n * .012 * max(big, .3); far = near = 0
            for d in dirs:
                if d.dot(n) < 0: d = -d
                h = tree.ray_cast(p, d, .55 * big)[3]
                far += h is None; near += h is None or h > .10 * big
            A[y, x] = far / rays, near / rays
    A = _spread(A, O, step)
    img = np.zeros((size, size, 3))
    for k, o in enumerate(objs):
        m = O == k
        if not m.any(): continue
        kind, col, opt = SPECS[o["mat"]] if "mat" in o else ("flat", (1, 0, 1), {})
        p, (lo, hi, ext, kd) = P[m], ob[k]
        edge = np.array([kd.find(q)[2] for q in p]) if kd and kind != "eye" else np.full(len(p), 9.0)
        t = Texels(p, N[m], A[m][:, 0], A[m][:, 1], edge, None, lo, hi, seed + k * (0 if o.get("same") else 1)); t.size = max(ext, .05); t.edge = edge * max(1, .6 / t.size)      # small things get thinner edge strips
        img[m] = _extras(KINDS[kind](t, col, opt), t, col, opt, kind)
    for mat in {o.get("mat", -1) for o in objs}:                                  # bring flat-looking materials up to the game's contrast
        if mat < 0 or SPECS[mat][0] in ("eye", "lens", "flat"): continue
        m = np.isin(O, [i for i, o in enumerate(objs) if o.get("mat", -1) == mat])
        if m.sum() < 900: continue
        V = img[m].max(1); lo, mid, hi = np.maximum(np.percentile(V, [10, 50, 90]), .01); g = np.where(V > mid, np.clip(math.log(1.45) / max(math.log(hi / mid), .02), 1, 2.4), np.clip(math.log(.66) / min(math.log(lo / mid), -.02), 1, 2.4))
        img[m] = np.clip(img[m] * ((np.maximum(V, .004) / mid) ** (g - 1))[:, None], 0, 1)
    raw = img.copy(); mask = O >= 0
    for _ in range(6):                                                            # bleed colours past island borders
        grow = np.zeros_like(img); cnt = np.zeros((size, size))
        for dy, dx in ((0, 1), (1, 0), (0, -1), (-1, 0), (1, 1), (-1, -1), (1, -1), (-1, 1)):
            grow += np.roll(img * mask[..., None], (dy, dx), (0, 1)); cnt += np.roll(mask, (dy, dx), (0, 1))
        new = ~mask & (cnt > 0); img[new] = grow[new] / cnt[new][:, None]; mask = mask | new
    out = np.dstack([img, np.ones((size, size))]).astype(np.float32)
    b = oiio.ImageBuf(oiio.ImageSpec(size, size, 4, oiio.UINT8)); b.set_pixels(oiio.ROI(), out); b.write(str(path))
    grade(raw, O, objs)
    return img


def _spread(A, O, step):
    """Fill the coarse occlusion samples out to every texel of the same object, smoothly."""
    size = len(O); out = np.zeros((size, size, 2)); wsum = np.zeros((size, size)); ys, xs = np.nonzero(~np.isnan(A[..., 0])); r = step * 2
    g = {(dy, dx): math.exp(-(dy * dy + dx * dx) / (2 * (step * .9) ** 2)) for dy in range(-r, r + 1) for dx in range(-r, r + 1)}
    for (dy, dx), w in g.items():
        y, x = ys + dy, xs + dx; ok = (y >= 0) & (x >= 0) & (y < size) & (x < size); y, x, a, b = y[ok], x[ok], ys[ok], xs[ok]; same = O[y, x] == O[a, b]
        y, x, a, b = y[same], x[same], a[same], b[same]; out[y, x] += A[a, b] * w; wsum[y, x] += w
    good = wsum > 1e-6; out[good] /= wsum[good][:, None]; out[~good] = .72
    return out


# Ranges seen across the five original zombie textures (each painted material separately).
TARGET = {"mid brightness": (.18, .52), "highlight / mid": (1.35, 2.1), "shadow / mid": (.35, .75), "saturation": (.16, .78), "fine noise": (0, .012)}

def grade(img, O, objs):
    """Compare each material with the ranges measured from the game's own art, and say what is off."""
    _, S, V = rgb2hsv(img); bad = []
    for mat in sorted({o.get("mat", -1) for o in objs}):
        if mat < 0: bad.append("some objects have no paint()"); continue
        kind = SPECS[mat][0]
        if kind in ("eye", "lens", "flat"): continue
        m = np.isin(O, [i for i, o in enumerate(objs) if o.get("mat", -1) == mat])
        if m.sum() < 900: continue
        q = np.percentile(V[m], [10, 50, 90]); mm = m[1:] & m[:-1]; got = {"mid brightness": q[1], "highlight / mid": q[2] / q[1], "shadow / mid": q[0] / q[1], "saturation": np.median(S[m]), "fine noise": np.median(np.abs(np.diff(V, axis=0))[mm])}
        slack = {"gold": 1.35, "silver": 1.8, "bone": 1.2, "gel": 1.25}.get(kind, 1)
        for name, (a, b) in TARGET.items():
            if not a / slack / 1.05 <= got[name] <= b * slack * 1.05: bad.append(f"{kind}: {name} is {got[name]:.2f}, the game's art has {a}-{b}")
    print("STYLE ok: brightness, contrast, saturation and smoothness match the game's art" if not bad else "STYLE off: " + "; ".join(dict.fromkeys(bad)))
