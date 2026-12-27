# Hats, hair, glasses and small belongings for the pack `people`, fitted to the game's zombies.
#   sh tools/bl.sh modelkit art/model_src/people.py [people_cap ...] --preview art/previews/people      then: sh tools/bl.sh peoplekit atlas Basic / fit Basic
# Everything on the head is a shell that follows the skull at a set distance (skull() below), so it can neither cut in nor float. The zombies have three stiff
# hairs on the scalp, 6 units high: whatever covers the top leaves room for them.
import numpy as np
from mathutils import noise as _n
R_, D_ = math.radians, math.degrees
SPIKE = .072

def skull(b):
    """S(azimuth, elevation) -> distance from the middle of the head to the skin; smooth and the same left and right."""
    if hasattr(b, "S"): return b.S
    top = b.top(); e = b.eyes(); c = Vector((b.center.x - .02, 0, e + .03)); az, el = np.arange(0, 360, 15), np.arange(-40, 91, 10); G = np.zeros((len(el), len(az)))
    for i, q in enumerate(el):
        for j, a in enumerate(az):
            d = Vector((math.cos(R_(a)) * math.cos(R_(q)), math.sin(R_(a)) * math.cos(R_(q)), math.sin(R_(q)))); h = b.hit(c + d * 1.5, -d, spread=.05); G[i, j] = (h[0] - c).length if h else np.nan
    for i in range(len(el)): G[i] = np.where(np.isnan(G[i]), np.nanmedian(G[i]), G[i])
    G[-1] = np.median(G[-1]); G = np.maximum(G, G[:, (-np.arange(len(az))) % len(az)]); s = (np.roll(G, 1, 1) + 2 * G + np.roll(G, -1, 1)) / 4; G = np.maximum(G * .5 + s * .5, s)
    def S(a, q):
        x, y = (a % 360) / 15, min(max((q + 40) / 10, 0), len(el) - 1.001); i, j = int(y), int(x) % 24; f, g = y - i, x - int(x); k = (j + 1) % 24
        return (G[i, j] * (1 - g) + G[i, k] * g) * (1 - f) + (G[i + 1, j] * (1 - g) + G[i + 1, k] * g) * f
    b.S, b.c0 = S, c; return S

# where the stiff hairs stand (direction from the middle of the head): hats bulge a little over them
HAIRS = {"Fast": ((-132, 20), (-136, 51), (110, 38), (52, 10), (-51, 11)), "Slow": ((103, 12), (-104, 27), (-102, -2), (-50, 34), (47, 21), (-43, 69)), "Basic": ((46, 41), (-49, 63), (135, 75))}
def over(b, a, q, g, need=.066):
    """Room above the skin: g, but at least `need` where one of the stiff hairs stands."""
    if b.kind == "Slow": need = .080
    d = lambda a, q: np.array([math.cos(R_(a)) * math.cos(R_(q)), math.sin(R_(a)) * math.cos(R_(q)), math.sin(R_(q))]); k = max([0] + [math.exp(-(D_(math.acos(min(1, float(d(a, q) @ d(*h))))) / 24) ** 3) for h in HAIRS.get(b.kind, ())]); return max(g, g + (need - g) * k)
def at(b, a, q, gap=0.0):
    """A point over the skull: azimuth 0 = face, 90 = its left; elevation 0 = eye height, 90 = crown."""
    r = skull(b)(a, q) + gap; return b.c0 + Vector((math.cos(R_(a)) * math.cos(R_(q)), math.sin(R_(a)) * math.cos(R_(q)), math.sin(R_(q)))) * r

def slab(A, B, wrap=True):
    """A closed skin between two grids of points (outside A, inside B)."""
    r, n = len(A), len(A[0]); V = [p for row in A for p in row] + [p for row in B for p in row]; o = r * n; F = []; m = n if wrap else n - 1
    for i in range(r - 1):
        for j in range(m): k = (j + 1) % n; F += [(i*n+j, i*n+k, (i+1)*n+k, (i+1)*n+j), (o+i*n+k, o+i*n+j, o+(i+1)*n+j, o+(i+1)*n+k)]
    for j in range(m): k = (j + 1) % n; F += [(k, j, o+j, o+k), ((r-1)*n+j, (r-1)*n+k, o+(r-1)*n+k, o+(r-1)*n+j)]
    if not wrap:
        for i in range(r - 1): F += [(i*n, (i+1)*n, o+(i+1)*n, o+i*n), ((i+1)*n+n-1, i*n+n-1, o+i*n+n-1, o+(i+1)*n+n-1)]
    me = bpy.data.meshes.new("m"); me.from_pydata([tuple(v) for v in V], [], F); bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
    x = bpy.data.objects.new("m", me); bpy.context.scene.collection.objects.link(x); bpy.context.view_layer.objects.active = x; return x

def shell(b, low, gap, thick=.022, rows=7, n=24, inner=.006):
    """A cap over the skull. low(az) = elevation of its rim, gap(az, t) = room above the skin, t: 0 at the rim, 1 at the crown."""
    A, B = [], []
    for i in range(rows):
        t = i / (rows - 1); ra, rb = [], []
        for j in range(n): a = j * 360 / n; q = low(a) + (90 - low(a)) * t; g = over(b, a, q, gap(a, t)); ra.append(at(b, a, q, g + thick)); rb.append(at(b, a, q, max(g, inner)))
        A.append(ra); B.append(rb)
    top = sum(A[-1], Vector()) / n; tb = sum(B[-1], Vector()) / n; A[-1] = [top] * n; B[-1] = [tb] * n; return slab(A, B)

def rim(front=17, side=9, back=2): return lambda a: side + (front - side) * max(math.cos(R_(a)), 0) ** 1.5 + (back - side) * max(-math.cos(R_(a)), 0) ** 1.2
def puff(edge=.012, top=SPIKE, k=.55): return lambda a, t: edge + (top - edge) * min(1, t / k) ** .7
def hoop(b, low, gap, r, dq=0, n=28, m=6, kind="cloth", col=(1, 0, 1), flat=1.0, **o):
    """A cord or band around the head along the line low(az)."""
    pts = [at(b, j * 360 / n, low(j * 360 / n) + dq, over(b, j * 360 / n, low(j * 360 / n) + dq, gap) + r) for j in range(n)]; return paint(tube(pts + [pts[0]], [r] * (n + 1), m, False), kind, col, **o)
def belt(b, low, h, gap=.008, thick=.024, n=28):
    """A flat band around the head, h degrees tall."""
    f = lambda q, g: [at(b, j * 360 / n, low(j * 360 / n) + q, over(b, j * 360 / n, low(j * 360 / n) + q, gap) + g - gap) for j in range(n)]; k = [0, .15, .5, .85, 1]; w = [.35, .9, 1, .9, .35]
    return slab([f(h * q, gap + thick * e) for q, e in zip(k, w)], [f(h * q, gap) for q in k])
def turn(objs, a, b):
    M = Matrix.Translation(b.c0) @ Matrix.Rotation(R_(a), 4, "Z") @ Matrix.Translation(-b.c0)
    for o in objs: o.data.transform(M @ o.matrix_world); o.matrix_world = Matrix()
def rough(o, amp, scale, seed=0):
    for v in o.data.vertices: v.co += v.normal * amp * _n.noise(v.co * scale + Vector((seed * 3.7, 0, 0)))
    return o

# ------------------------------------------------------------------------------------------------ on the head
def peak(b, low, length, span=62, drop=.06, col=None, kind="cloth", thick=.022, rows=5, n=13, az=0, **o):
    """The stiff brim of a cap, growing out of the front of its rim."""
    A, B = [], []
    for i in range(rows):
        t = i / (rows - 1); ra, rb = [], []
        for j in range(n):
            u = -1 + 2 * j / (n - 1); a = az + u * span; p = at(b, a, low(a) + 2.5, over(b, a, low(a) + 2.5, .014)); out = Vector((1, .25 * u, 0) if not az else (-1, -.25 * u, 0)).normalized(); w = (1 - abs(u) ** 2.6) ** .5 if abs(u) < 1 else 0
            q = p + out * length * t * w + Vector((0, 0, -drop * t * w - .035 * u * u * t)); ra.append(q + Vector((0, 0, thick / 2))); rb.append(q - Vector((0, 0, thick / 2)))
        A.append(ra); B.append(rb)
    return paint(slab(A, B, False), kind, col, **o)

def split(o, b, k, pick):
    """Cut a shell into differently coloured panels: pick(azimuth, height) -> panel number 0..k-1. Returns the panels."""
    out = []
    for q in range(k):
        c = o.copy(); c.data = o.data.copy(); bpy.context.scene.collection.objects.link(c); bm = bmesh.new(); bm.from_mesh(c.data)
        kill = [f for f in bm.faces if pick(D_(math.atan2(f.calc_center_median().y, f.calc_center_median().x - b.c0.x)) % 360, f.calc_center_median().z) != q]; bmesh.ops.delete(bm, geom=kill, context="FACES"); bm.to_mesh(c.data); bm.free(); out.append(c)
    bpy.data.objects.remove(o); return out
def _cap(b, col, brim, front=None, back=False):
    low = rim(17, 11, 9) if back else rim(18, 11, 6); o = shell(b, low, puff(.012, .078), rows=8)
    if front: o, f = split(o, b, 2, lambda a, z: int(a < 45 or a > 315)); paint(f, "cloth", front, sharp=60)
    paint(o, "cloth", col, sharp=60); peak(b, low, .25, col=brim, sharp=50, az=180 if back else 0); hoop(b, low, .010, .012, 1.5, col=[c * .7 for c in col]); paint(blob(.030, at(b, 0, 90, .104), (1, 1, .6), 2), "cloth", brim)
def cap(b): _cap(b, (.36, .09, .08), (.30, .07, .07), (.50, .47, .40))
def capback(b): _cap(b, (.10, .28, .30), (.44, .20, .07), back=True)
def beanie(b):
    low = rim(17, 8, 0); paint(shell(b, low, puff(.016, .095, .8)), "cloth", (.12, .18, .32), sharp=80, stripes=None); paint(belt(b, lambda a: low(a) - 1, 19, .030, .042), "cloth", (.48, .44, .36), detail=1.3)
    paint(rough(blob(.085, at(b, 180, 86, .165), (1, 1, .92), 3), .016, 22), "fur", (.46, .14, .11))
def hardhat(b):
    low = rim(18, 13, 9); y = (.56, .36, .05); paint(shell(b, low, puff(.024, .085, .5), .026), "chitin", y, sharp=60); paint(belt(b, lambda a: low(a) - 3, 5, .012, .070), "chitin", y); peak(b, low, .15, 55, .035, y, "chitin", .026)
    for s in (0, 1, -1): paint(tube([at(b, 0, 90, .112) + Vector((x, s * .085, -.9 * x * x - (.012 if s else 0))) for x in (-.16, -.09, 0, .09, .16)], [.020, .028, .030, .028, .020], 6), "chitin", y)
def cowboy(b):
    low = rim(19, 15, 10); br = (.27, .16, .08); paint(shell(b, low, lambda a, t: .012 + (.17 if t < .82 else .17) * min(1, t / .55) ** .8 - .075 * max(0, 1 - abs(math.sin(R_(a)))) * (t > .75), .024), "leather", br, sharp=60)
    A, B = [], []
    for i in range(5):
        t = i / 4; ra, rb = [], []
        for j in range(28): a = j * 360 / 28; p = at(b, a, low(a) + 2, .012); o = Vector((math.cos(R_(a)), math.sin(R_(a)), 0)); s = abs(math.sin(R_(a))); q = p + o * (.21 + .03 * s) * t + Vector((0, 0, .17 * s ** 3 * t * t - .035 * (1 - s) * t)); ra.append(q + Vector((0, 0, .013))); rb.append(q - Vector((0, 0, .013)))
        A.append(ra); B.append(rb)
    paint(slab(A, B), "leather", br, sharp=50); paint(belt(b, lambda a: low(a) + 5, 7, .062, .022), "cloth", (.42, .10, .07)); p = at(b, 0, low(0) + 9, .092); paint(ball(.030, p, (.5, 1, 1)), "silver", STUFF.silver)
def chefhat(b):
    low = rim(17, 13, 9); w = (.54, .53, .48); z0 = at(b, 0, 90).z + .075; lo = [at(b, j * 15, low(j * 15), over(b, j * 15, low(j * 15) + 6, .014)) for j in range(24)]; A, B = [], []
    for t in (0, .06, .5, 1): r = [Vector((p.x * (1 - .06 * t) + b.c0.x * .06 * t, p.y * (1 - .06 * t), p.z + (z0 - p.z) * t)) for p in lo]; A.append([p + Vector((p.x - b.c0.x, p.y, 0)).normalized() * (.028 if t else .012) for p in r]); B.append(r)
    paint(slab(A, B), "cloth", w, detail=1.3); c = Vector((b.c0.x, 0, z0 + .05)); paint(blob(.26, c, (1.06, .98, .50), 3, .02), "cloth", w)
    for i in range(8): a = i * math.tau / 8; paint(blob(.118, c + Vector((math.cos(a) * .215, math.sin(a) * .19, .02 + .025 * (i % 2))), (1, 1, 1.0), 2, .05, i), "cloth", w)
SPOT = {"Basic": (.0, -.035, .071), "Fast": (-.01, -.02, .071), "Slow": (.17, .04, .165)}      # a clear place between the hairs (above the floor's middle), and where the head bone is
def on_crown(b, up=0.0): x, y, o = SPOT[b.kind]; z = at(b, 0, 90).z; return Vector((x - o, y, z + up))
def party(b):
    p = on_crown(b, -.010); up = Vector((.06, -.05, 1)).normalized(); q = up.to_track_quat("Z", "Y").to_matrix().to_4x4(); f = [(.172, 0), (.178, .012), (.142, .12), (.092, .24), (.038, .37), (0, .42), ]
    o = lathe(f + [], 18); m = o.modifiers.new("s", "SOLIDIFY"); m.thickness = .016; m.offset = -1; bpy.context.view_layer.objects.active = o; bpy.ops.object.modifier_apply(modifier="s"); paint(o, "silk", (.24, .12, .38), stripes=((.56, .42, .14), 3.2), sharp=60)
    o.data.transform(q); o.location = p - up * .010; c = p + up * .42; paint(rough(blob(.060, c, (1, 1, 1), 3), .014, 30), "fur", (.50, .16, .26))
def mohawk(b):
    for i in range(9):
        t = i / 8; q = 30 + 142 * t; a, e = (0, q) if q <= 90 else (180, 180 - q); p = at(b, a, e, -.03); d = (p - b.c0).normalized(); h = .20 + .13 * math.sin(math.pi * min(1, .12 + t * .95)); d2 = (d + Vector((-.25, 0, .15))).normalized()
        o = tube([p, p + d * .08, p + d * .08 + d2 * h * .55, p + d * .08 + d2 * h], [.060, .064, .052, .008], 8); [setattr(v, "co", Vector((v.co.x, v.co.y * .62, v.co.z))) for v in o.data.vertices]; paint(o, "hair", (.38, .09, .28) if i % 2 else (.44, .13, .32))["stuck"] = True
def _hair(b, col, front=33, side=5, back=-22, gap=.074, sag=1.0):
    low = rim(front, side, back); o = shell(b, low, puff(.010, gap, .35), .024, 9, 32); rough(o, .010, 9); return paint(o, "hair", col, sharp=80), low
def bun(b):
    g = (.40, .40, .41); _hair(b, g); p = at(b, 180, 66, .13); paint(rough(blob(.135, p, (1, 1, .9), 3), .014, 14), "hair", g); paint(ring(.100, .022, p - (p - b.c0).normalized() * .075, (p - b.c0).to_track_quat("Z", "Y").to_euler(), 18, 6), "cloth", (.42, .16, .30))
    for s in (1, -1): d = Vector((.10, .8 * s, .55)).normalized(); q = p + Vector((0, 0, .03)); paint(tube([q - d * .19, q + d * .21], [.011, .011], 6), "wood", (.42, .28, .14)); paint(ball(.022, q + d * .22), "gel", (.12, .30, .34) if s > 0 else (.46, .12, .10))
def curlers(b):
    g = (.40, .40, .41); _hair(b, g, 34, 4, -16, .074); pink = (.52, .26, .34)
    for q, az in ((44, (0,)), (60, (62, -62)), (84, (0,)), (62, (180,)), (32, (90, -90)), (34, (142, -142))):
        for a in az:
            p = at(b, a, q, .140); n = (at(b, a, q + 3, .05) - at(b, a, q - 3, .05)).normalized(); ax = (p - b.c0).normalized().cross(n).normalized() * .105; o = tube([p - ax, p - ax * .96, p + ax * .96, p + ax], [.050, .060, .060, .050], 10); paint(o, "cloth", pink, sharp=40)
            for k in (-.5, .5): paint(ring(.060, .009, p + ax * k, ax.to_track_quat("Z", "Y").to_euler(), 10, 4), "cloth", (.38, .16, .24))
def afro(b):
    low = rim(27, 9, -18); o = shell(b, low, lambda a, t: .02 + .20 * min(1, t / .30) ** .6, .03, 10, 32); rough(o, .035, 11); rough(o, .02, 24, 2); paint(o, "fur", (.15, .085, .055)); p = at(b, 62, 52, .245); d = (p - b.c0).normalized()
    paint(chunk((.02, .13, .05), p, d.to_track_quat("X", "Z").to_euler()), "cloth", (.46, .14, .10)); [paint(tube([p + Vector((0, k * .022, 0)) * 1, p + Vector((0, k * .022, 0)) - d * .10], [.008, .006], 5), "cloth", (.46, .14, .10)) for k in (-2, -1, 0, 1, 2)]
def headphones(b):
    k = (.13, .13, .16); r = (.46, .12, .09); P = [at(b, 90 if q <= 90 else -90, q if q <= 90 else 180 - q, .030 + .055 * math.sin(R_(max(0, q - 0)))) for q in range(8, 173, 12)]
    o = tube(P, [.026] * len(P), 8); [setattr(v, "co", Vector((b.c0.x + .0 + (v.co.x - b.c0.x) * 1.9, v.co.y, v.co.z))) for v in o.data.vertices]; paint(o, "leather", k)
    for s in (1, -1): p = at(b, s * 90, 0, .070); q = (.0, s * math.pi / 2, 0); y = Vector((0, s, 0)); rot = y.to_track_quat("Z", "Y").to_euler(); paint(cone(.118, .118, .055, p - y * .000, rot, 18), "leather", k, sharp=40); paint(cone(.108, .078, .060, p + y * .050, rot, 18), "chitin", r, sharp=40); paint(cone(.045, .040, .02, p + y * .085, rot, 12), "silver", STUFF.silver)
def propeller(b):
    low = rim(17, 10, 4); C = [(.42, .09, .08), (.54, .40, .10), (.10, .20, .42), (.14, .34, .14)]; o = shell(b, low, puff(.012, .078), .024, 7, 32)
    for k, c in enumerate(split(o, b, 4, lambda a, z: int((a + 45) // 90) % 4)): paint(c, "cloth", C[k], sharp=60)
    hoop(b, low, .010, .016, 1.5, col=(.12, .13, .20)); p = at(b, 0, 90, .095); paint(tube([p, p + Vector((0, 0, .10))], [.016, .013], 8), "metal", STUFF.steel); q = p + Vector((0, 0, .105))
    for s in (1, -1): o = blob(.13, (0, 0, 0), (.36, 1, .10), 2, 0); o.data.transform(Matrix.Translation(q + Vector((0, s * .125, 0))) @ Matrix.Rotation(s * .35, 4, "Y")); paint(o, "chitin", C[0] if s > 0 else C[1])
    paint(ball(.028, q), "chitin", C[2])
def visor(b):
    low = rim(18, 12, 8); paint(belt(b, low, 12, .022, .028), "cloth", (.50, .48, .42)); peak(b, low, .27, 64, .07, (.10, .36, .22), "gel")
def sweatband(b):
    low = rim(17, 11, 6); paint(belt(b, lambda a: low(a) - 1, 21, .026, .040), "cloth", (.52, .49, .43)); 
    for q, c in ((6, (.42, .10, .09)), (13, (.12, .22, .42))): hoop(b, low, .054, .012, q, col=c)
def nursecap(b):
    w = (.55, .55, .52); low = lambda a: 36; A, B = [], []
    for t in (0, .5, 1): A.append([at(b, a, 40 + 6 * t, .012) + Vector((-.02 * t, 0, .17 * t * (1 - (a / 36) ** 2 * .75))) for a in range(-36, 37, 9)]); B.append([p - (p - b.c0).normalized() * .02 + Vector((-.006, 0, 0)) for p in A[-1]])
    paint(slab([[p + Vector((.022, 0, 0)) for p in r] for r in A], A, False), "cloth", w, detail=1.4); c = at(b, 0, 42, .012) + Vector((.024, 0, .085)); paint(chunk((.022, .034, .10), c), "cloth", (.46, .07, .07)); paint(chunk((.022, .10, .034), c), "cloth", (.46, .07, .07))
def mailcap(b):
    n_ = (.12, .16, .28); low = rim(19, 14, 10); paint(belt(b, low, 12, .026, .028), "cloth", (.08, .10, .18)); o = shell(b, lambda a: low(a) + 11, lambda a, t: .036 + .085 * math.sin(math.pi * min(1, t * 1.5 + .12) * .62) , .024, 7, 28); paint(o, "cloth", n_, sharp=70); peak(b, lambda a: low(a) + 2, .20, 48, .045, (.09, .08, .09), "leather")
    p = at(b, 0, low(0) + 17, .105); paint(ball(.045, p, (.35, 1, .9)), "silver", STUFF.silver); paint(ball(.026, p + Vector((.010, 0, 0)), (.4, 1, 1)), "gel", (.44, .10, .09))
def showercap(b):
    low = rim(20, 9, -8); o = shell(b, low, lambda a, t: .02 + .15 * math.sin(math.pi * min(1, t * .85 + .10)) ** .7, .024, 9, 32); rough(o, .016, 10, 3); paint(o, "gel", (.30, .44, .50)); r = np.random.default_rng(3)
    ruf = [at(b, j * 7.5, low(j * 7.5) - 1 + (3.4 if j % 2 else -2.4), .046) for j in range(48)]; paint(tube(ruf + [ruf[0]], [.026] * 49, 6, False), "cloth", (.52, .54, .52))
    for i in range(16): a, q = i * 137.5 % 360, 20 + 62 * ((i * .618) % 1); t = max(0, (q - low(a)) / (90 - low(a))); d = at(b, a, q, .02 + .15 * math.sin(math.pi * min(1, t * .85 + .10)) ** .7 + .036); n = (d - b.c0).normalized(); o = blob(.034, (0, 0, 0), (1, 1, .32), 2, 0); o.data.transform(Matrix.Translation(d) @ n.to_track_quat("Z", "Y").to_matrix().to_4x4()); paint(o, "cloth", (.54, .40, .16) if i % 2 else (.50, .26, .34))
def sunhat(b):
    s = (.46, .37, .20); low = rim(20, 15, 10); paint(shell(b, low, puff(.012, .10, .5), .024), "cloth", s, plaid=True, sharp=70); A, B = [], []
    for i in range(5): t = i / 4; r = [at(b, a, low(a) + 2, .012) + Vector((math.cos(R_(a)), math.sin(R_(a)), 0)) * .25 * t + Vector((0, 0, -.05 * t * t + .022 * math.sin(R_(a * 4)) * t)) for a in np.arange(0, 360, 12.0)]; A.append([p + Vector((0, 0, .012)) for p in r]); B.append([p - Vector((0, 0, .012)) for p in r])
    paint(slab(A, B), "cloth", s, plaid=True, sharp=60); paint(belt(b, lambda a: low(a) + 3, 10, .050, .024), "cloth", (.16, .30, .34)); p = at(b, 48, low(48) + 9, .105); n = (p - b.c0).normalized(); m = n.to_track_quat("Z", "Y").to_matrix().to_4x4()
    for k in range(6): o = blob(.042, (0, 0, 0), (1.15, .75, .5), 2, 0); o.data.transform(Matrix.Translation(p) @ m @ Matrix.Rotation(k * math.tau / 6, 4, "Z") @ Matrix.Translation((.050, 0, 0))); paint(o, "cloth", (.48, .15, .20))
    paint(ball(.032, p + n * .02, (1, 1, 1)), "cloth", (.54, .42, .14))
def cone_(b):
    p = at(b, 180, 80, 0); o = (.56, .19, .04); w = (.56, .54, .50); z0 = at(b, 0, 90, 0).z; c = {'Fast': Vector((-.105, -.04, 0)), 'Slow': on_crown(b).xy.to_3d()}.get(b.kind, Vector((b.c0.x - .01, 0, 0))); prof = [(.236, -.075), (.206, .05), (.155, .18), (.105, .33), (.060, .46), (.045, .47), (0, .475)]
    q = lathe(prof, 20); m = q.modifiers.new("s", "SOLIDIFY"); m.thickness = .02; m.offset = -1; bpy.context.view_layer.objects.active = q; bpy.ops.object.modifier_apply(modifier="s"); q.data.transform(Matrix.Translation(c + Vector((0, 0, z0 + .022)))); paint(q, "chitin", o, sharp=60)
    for lo, hi, r1, r2 in ((.10, .19, .186, .153), (.26, .33, .131, .107)): t = lathe([(r1 - .004, lo), (r1 + .009, lo), (r2 + .009, hi), (r2 - .004, hi)], 20); t.data.transform(Matrix.Translation(c + Vector((0, 0, z0 + .022)))); paint(t, "cloth", w)
def bandana(b):
    low = rim(17, 10, 2); r = (.40, .08, .08); o = shell(b, low, puff(.010, SPIKE, .45), .022, 8, 28); paint(o, "cloth", r, sharp=70); hoop(b, low, .008, .018, 1, col=(.30, .06, .06)); p = at(b, 180, 6, .060); paint(blob(.050, p, (.9, 1.1, .9), 2), "cloth", r)
    for s in (1, -1): d = Vector((-.45, .45 * s, -.75)).normalized(); t = tube([p, p + d * .09 + Vector((-.02, 0, 0)), p + d * .20], [.028, .046, .012], 8); [setattr(v, "co", Vector((p.x + (v.co.x - p.x), v.co.y, v.co.z))) for v in t.data.vertices]; paint(t, "cloth", r)
    for i in range(18): a, q = i * 137.5 % 360, 22 + 58 * ((i * .618) % 1); d = at(b, a, q, puff(.010, SPIKE, .45)(a, (q - low(a)) / (90 - low(a))) + .022); n = (d - b.c0).normalized(); k = blob(.021, (0, 0, 0), (1, 1, .35), 1, 0); k.data.transform(Matrix.Translation(d) @ n.to_track_quat("Z", "Y").to_matrix().to_4x4()); paint(k, "cloth", (.54, .50, .44))
def pigtails(b):
    h = (.20, .12, .07); _hair(b, h, 36, 5, -14, .072)
    for s in (1, -1): p = at(b, s * 112, 42, .085); d = Vector((-.12, s * .80, .35)).normalized(); P = [p, p + d * .06, p + d * .15 + Vector((0, 0, .01)), p + d * .24 + Vector((0, 0, -.06)), p + d * .28 + Vector((0, 0, -.17))]; paint(rough(tube(P, [.050, .058, .085, .072, .012], 10), .01, 14), "hair", h); paint(ring(.056, .020, p + d * .045, d.to_track_quat("Z", "Y").to_euler(), 14, 6), "gel", (.48, .14, .24))

# ------------------------------------------------------------------------------------------------ on the face
def eyes_(b):
    """Middle and size of both eyes: the scan's most forward points around the eye bones."""
    out = []
    for s in ("L_Eye", "R_Eye"): e = b.bones[s]; p = b.pts[(np.abs(b.pts[:, 1] - e.y) < .06) & (np.abs(b.pts[:, 2] - e.z) < .05)]; out.append(Vector((float(np.percentile(p[:, 0], 96)), e.y, e.z)))
    x = max(o.x for o in out); return [Vector((x, o.y, o.z)) for o in out]
def temples(b, x, y, z, col, r=.014, kind="chitin"):
    skull(b)
    for s in (1, -1):
        P = [Vector((x, s * y, z))] + [at(b, s * a, D_(math.atan2(z - b.c0.z, .28)) * .9, .020) for a in (48, 62, 76, 90)]; paint(tube(P, [r] * len(P), 6), kind, col)
def _specs(b, col, shape, lens=None, R=.115, r=.020, kind="chitin", deep=.030):
    E = eyes_(b); x = E[0].x - deep; w = max(abs(E[0].y), R + .004); z = (E[0].z + E[1].z) / 2
    if b.kind in ("Slow", "Boomer"): w = (abs(E[0].y) + abs(E[1].y)) / 2; w = max(w, R + .004); f = b.pts; rr = np.hypot(np.abs(f[:, 1]) - w, f[:, 2] - z); f = f[(rr < R + .03) & (rr > R - .035) & (f[:, 0] > 0)]; x = float(np.percentile(f[:, 0], 98)) + r * .4 + .02
    for s in (1, -1):
        c = Vector((x, s * w, z)); P = [c + Vector((-.030 * q[0] if q[0] > 0 else (.036 if b.kind not in ('Slow', 'Boomer') else 0) * q[0] ** 2, s * q[0] * R, q[1] * R)) for q in shape]; paint(tube(P + [P[0]], [r] * (len(P) + 1), 7, False), kind, col, detail=1.3)
        if lens: L = [p + Vector((.0, 0, 0)) for p in P]; m = sum(L, Vector()) / len(L) + Vector((deep + .030, 0, 0)); mid = [(p * .45 + m * .55) + Vector((.020, 0, 0)) for p in L]; paint(slab([L, mid, [m + Vector((.006, 0, 0))] * len(L)], [[p - Vector((.012, 0, 0)) for p in L], [p - Vector((.012, 0, 0)) for p in mid], [m - Vector((.006, 0, 0))] * len(L)]), "silk", lens, detail=1.5)
    paint(tube([(x, w - R + .01, z + .035), (x + (.096 if b.kind not in ('Slow', 'Boomer') else .050), 0, z + .062), (x, -w + R - .01, z + .035)], [r * .9] * 3, 7), kind, col); temples(b, x - .02, w + R * .97, z + .02, col, r * .85, kind)
CIRC = [(math.cos(i * math.tau / 16), math.sin(i * math.tau / 16)) for i in range(16)]
SQ = [(math.copysign(abs(math.cos(a)) ** .5, math.cos(a)), .86 * math.copysign(abs(math.sin(a)) ** .5, math.sin(a))) for a in (i * math.tau / 20 for i in range(20))]
def glasses(b): _specs(b, (.10, .08, .09), SQ, R=.118, r=.021)
def roundspecs(b): _specs(b, (.42, .14, .10), CIRC, R=.122, r=.017)
def shades(b): _specs(b, (.09, .08, .10), SQ, (.075, .08, .115), R=.118, r=.021)
def moustache(b):
    """Sits right under the nose and stands off the lip, which rises when the mouth opens for a bite."""
    h = (.24, .13, .07); e = b.eyes(); k = 1.35 if b.kind == "Slow" else 1.0; z = e - LIP.get(b.kind, .078); x = max(b.hit((1.5, y, z + d), (-1, 0, 0), spread=.02)[0].x for y in (-.05, 0, .05) for d in (-.01, .01)) + (.022 if b.kind != 'Slow' else .034)
    for s in (1, -1):
        P = [Vector((x, s * .010 * k, z)), Vector((x + .006, s * .045 * k, z + .006)), Vector((x + .002, s * .080 * k, z + .006)), Vector((x - .002, s * .108 * k, z + .016)), Vector((x + .002, s * .122 * k, z + .036)), Vector((x + .008, s * .116 * k, z + .054))]
        o = rough(tube(P, [.022 * k, .029 * k, .025 * k, .018 * k, .011 * k, .004], 9), .004, 30); paint(o, "hair", h)["stuck"] = True
LIP = {"Slow": .125, "Boomer": .080}
def clownnose(b): p = b.hit((1.5, 0, b.eyes() - .085), (-1, 0, 0), spread=.03)[0]; paint(blob(.055, p + Vector((.030, 0, .012)), (1, 1, 1), 3, .01), "gel", (.48, .07, .06), sharp=180)["stuck"] = True
def eyepatch(b):
    E = eyes_(b)[0]; k = (.10, .085, .09); n = 18; f = lambda r, d: [Vector((E.x + d - .30 * max(0, math.cos(i * math.tau / n)) * r * r * 3, E.y + r * math.cos(i * math.tau / n), E.z + r * math.sin(i * math.tau / n))) for i in range(n)]
    paint(slab([f(.122, -.060), f(.095, .004), f(.055, .010), [E + Vector((.014, 0, 0))] * n], [f(.112, -.062), f(.088, -.008), f(.050, .000), [E + Vector((.003, 0, 0))] * n]), "leather", k, detail=1.4); L = (lambda a: 10 + 16 * math.cos(R_(a + 38))) if b.kind == 'Slow' else (lambda a: 15 + 10 * math.cos(R_(a + 38))); P = [at(b, a, L(a), .030) for a in range(48, 363, 14)]; P = [Vector((E.x - .055, E.y + .10, E.z + .055))] + P + [Vector((E.x - .020, E.y - .060, E.z + .100))]; paint(tube(P, [.015] * len(P), 6), "leather", k)
def snorkel(b):
    E = eyes_(b); x = E[0].x - .050; z = (E[0].z + E[1].z) / 2; t = (.08, .30, .34); n = 28; W, H = .262, .135
    f = lambda k, d: [Vector((x + d - .30 * (k * W * math.copysign(abs(math.cos(a)) ** .6, math.cos(a))) ** 2 * 3, k * W * math.copysign(abs(math.cos(a)) ** .6, math.cos(a)), z + k * H * math.copysign(abs(math.sin(a)) ** .7, math.sin(a)))) for a in (i * math.tau / n for i in range(n))]
    paint(slab([f(1.10, -.02), f(1.12, .045), f(1.02, .075), f(.90, .070)], [f(1.00, -.02), f(1.0, .0), f(.95, .03), f(.88, .055)]), "gel", t); low = lambda a: 2; P = [at(b, a, 1, .042) for a in range(56, 305, 14)]; paint(tube([Vector((x - .06, W, z))] + P + [Vector((x - .06, -W, z))], [.022] * (len(P) + 2), 6), "leather", (.10, .10, .13))
    q = at(b, 72, 3, .060); T = [q + Vector((.02, .0, -.10)), q, q + Vector((-.02, .012, .16)), q + Vector((-.05, .010, .33)), q + Vector((-.10, -.005, .44))]; paint(tube(T, [.032] * 5, 10), "chitin", (.54, .30, .08)); paint(tube([T[-1] - Vector((-.02, 0, .04)), T[-1] + Vector((-.014, 0, .03))], [.040, .040], 10), "chitin", (.48, .09, .07))

# ------------------------------------------------------------------------------------------------ on the body (fitted to the chest)
def trunk(b):
    """The clothed trunk without arms and head, as points around the bone the thing hangs on."""
    if not hasattr(b, "trunk"):
        from peoplekit import Zed, IX; z = Zed(b.kind); w = z.w; arm = w[:, [IX[k] for k in ("L_Shoulder", "R_Shoulder", "L_Elbow", "R_Elbow", "L_Wrist", "R_Wrist")]].sum(1); head = w[:, [IX[k] for k in ("Head", "Jaw", "Head_Base", "Top")]].sum(1); b.trunk = (z.p - z.bone[b.bone])[(arm < .5) & (head < .5)]; b.up = float(z.bone[b.bone][2])
    return b.trunk
def around(b, z, n=28, gap=.0, h=.03, r=.0):
    """n points around the trunk at height z above the floor, just outside the clothes."""
    p = trunk(b); q = p[np.abs(p[:, 2] + b.up - z) < h]; a = np.arctan2(q[:, 1], q[:, 0]); d = np.hypot(q[:, 0], q[:, 1]); R = np.zeros(n)
    for i in range(n): m = np.abs((a - i * math.tau / n + math.pi) % math.tau - math.pi) < math.pi / n * 1.4; R[i] = np.percentile(d[m], 97) if m.sum() > 3 else np.nan
    R = np.where(np.isnan(R), np.nanmedian(R), R); R = np.maximum(R, (R + (np.roll(R, 1) + np.roll(R, -1)) / 2) / 2); R = np.maximum(R, r); return [Vector(((R[i] + gap) * math.cos(i * math.tau / n), (R[i] + gap) * math.sin(i * math.tau / n), z - b.up)) for i in range(n)]
def strap(b, y, gap=.014):
    """A line over the shoulder, from the middle of the back to the middle of the chest, lying on the clothes."""
    p = trunk(b); q = p[np.abs(p[:, 1] - y) < .028]; mid = Vector((.0, 0, .50 - b.up)); out = []
    for a in range(200, -21, -20):
        d = np.array([math.cos(R_(a)), math.sin(R_(a))]); r = q[:, [0, 2]] - [mid.x, mid.z]; t = r @ d; side = np.abs(r[:, 0] * -d[1] + r[:, 1] * d[0]); m = (side < .03) & (t > 0); out.append(Vector((mid.x + d[0] * (np.percentile(t[m], 96) + gap), y, mid.z + d[1] * (np.percentile(t[m], 96) + gap))) if m.sum() > 3 else None)
    return [o for o in out if o]
def flatten(o, ax, k):
    return o
def _pack(b, col, trim, size=(.17, .34, .34), z=.44):
    A = around(b, z, 36, .0, .10); x = min(p.x for p in A) - .004; c = Vector((x - size[0] / 2, 0, z - b.up)); paint(chunk(size, c, bevel=.32, wonk=.03), "cloth", col); paint(chunk((.075, size[1] * .70, size[2] * .42), c + Vector((-size[0] / 2 - .012, 0, -.065)), bevel=.35, wonk=.03, seed=2), "cloth", trim); paint(chunk((size[0] * .9, size[1] * 1.03, .075), c + Vector((-.012, 0, size[2] / 2 - .018)), bevel=.45, seed=3), "cloth", trim)
    paint(ball(.020, c + Vector((-size[0] / 2 - .055, 0, -.02))), "silver", STUFF.silver)
    for s in (1, -1): P = strap(b, s * .165); P = [Vector((x - .01, s * .15, z + .13 - b.up))] + [p for p in P if p.x > x + .03] ; paint(tube(P, [.015] * len(P), 6), "cloth", trim)
def backpack(b): _pack(b, (.13, .30, .32), (.44, .20, .07))
def schoolbag(b): _pack(b, (.40, .11, .22), (.52, .40, .30), (.15, .31, .30), .45)
def fanny(b):
    P = around(b, .345, 28, .012, .03); paint(tube(P + [P[0]], [.020] * 29, 6, False), "cloth", (.10, .10, .13)); f = max(P, key=lambda p: p.x); c = Vector((f.x + .030, .02, f.z - .005)); paint(chunk((.065, .19, .10), c, bevel=.42, wonk=.04), "cloth", (.46, .16, .34)); paint(chunk((.030, .19, .022), c + Vector((.040, 0, .022)), bevel=.4), "cloth", (.12, .34, .38)); paint(ball(.018, c + Vector((.056, .085, .022))), "silver", STUFF.silver)
def lei(b):
    P = [Vector((p.x, max(-.15, min(.15, p.y)), p.z)) for p in around(b, .635, 15, .030, .025, .17)]; C = [(.50, .15, .22), (.54, .46, .34), (.54, .30, .08), (.34, .16, .42)]
    for i, p in enumerate(P):
        d = Vector((p.x, p.y, .06)).normalized(); m = Matrix.Translation(p + Vector((0, 0, -.018 * max(0, p.x) / .2))) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4()
        o = blob(.044, (0, 0, 0), (1, 1, .62), 2, 0)
        for v in o.data.vertices: a = math.atan2(v.co.y, v.co.x); k = .80 + .25 * abs(math.cos(a * 2.5)); v.co.x *= k; v.co.y *= k
        o.data.transform(m); paint(o, "cloth", C[i % 4], sharp=60)
def kerchief(b):
    P = around(b, .640, 24, .016, .025, .16); c = (.42, .10, .08); paint(tube([p + Vector((0, 0, -.03 * max(0, p.x) / .2)) for p in P] + [P[0] + Vector((0, 0, -.03 * max(0, P[0].x) / .2))], [.034] * 25, 8, False), "cloth", c)
def camera(b):
    F = around(b, .42, 28, .0, .06); f = max(p.x for p in F); c = Vector((f + .042, 0, .43 - b.up)); k = (.13, .13, .15); paint(chunk((.075, .17, .11), c, bevel=.25), "leather", k); paint(cone(.046, .042, .07, c + Vector((.060, 0, -.004)), (0, math.pi / 2, 0), 16), "metal", STUFF.steel); paint(cone(.034, .032, .012, c + Vector((.098, 0, -.004)), (0, math.pi / 2, 0), 16), "gel", (.10, .16, .34)); paint(chunk((.05, .055, .035), c + Vector((0, 0, .068)), bevel=.3), "silver", STUFF.silver)
    for s in (1, -1): P = [p for p in strap(b, s * .10) if p.x > -.10]; P = P[:-1] + [c + Vector((-.030, s * .078, .040))] if P else P; P = [p for p in P[:-1] if p.z > c.z + .08] + [P[-1]]; paint(tube(P, [.013] * len(P), 6), "leather", (.30, .15, .07))

# ------------------------------------------------------------------------------------------------ only for the big ones and for grandpa
def front(b, y, z, r=.05, pc=97):
    """How far the clothes come forward around this place (z above the floor)."""
    p = trunk(b); q = p[(np.abs(p[:, 1] - y) < r) & (np.abs(p[:, 2] + b.up - z) < r) & (p[:, 0] > 0)]; return float(np.percentile(q[:, 0], pc)) if len(q) else np.nan
def medal(b):
    F = around(b, MID[b.kind], 36, .0, .06); f = max(p.x for p in F); c = Vector((f + .022, 0, MID[b.kind] - b.up)); R = .075; o = cone(R, R * .94, .028, c, (0, math.pi / 2, 0), 20); paint(o, "silver", STUFF.gold); paint(cone(R * .62, R * .55, .012, c + Vector((.020, 0, 0)), (0, math.pi / 2, 0), 16), "chitin", (.40, .10, .10))
    for s in (1, -1): P = [p for p in strap(b, s * MIDY[b.kind]) if p.x > .02 and p.z > c.z + .10]; n = len(P); P = [Vector((p.x, p.y * (1 - .75 * ((i + 1) / n) ** 1.5), p.z)) for i, p in enumerate(P)] + [c + Vector((-.004, s * .014, R))]; P = [a.lerp(e, k / 3) for a, e in zip(P, P[1:]) for k in range(3)] + [P[-1]]; X = [np.nanmax([p.x * (i < 4), front(b, p.y, p.z + b.up, .035) + .018 if p.z < .2 else -9]) for i, p in enumerate(P)]; X = [max(X[max(0, i - 1):i + 2]) for i in range(len(X))]; P = [Vector((x, p.y, p.z)) for x, p in zip(X, P)]; paint(tube(P, [.016] * len(P), 6), "cloth", (.12, .20, .40) if s > 0 else (.46, .10, .10))
MID = {"Slow": .56, "Boomer": .66}; MIDY = {"Slow": .20, "Boomer": .30}
def badge(b):
    y = {"Slow": .24, "Boomer": .22, "Spitter": .125}[b.kind]; z = {"Slow": .80, "Boomer": .84, "Spitter": .45}[b.kind]; k = 1.5 if b.kind != "Spitter" else 1; p = trunk(b); h, w = .042 * k, .060 * k; q = p[(np.abs(p[:, 1] - y) < w) & (np.abs(p[:, 2] + b.up - z) < h) & (p[:, 0] > 0)]; q = q[q[:, 0] > np.percentile(q[:, 0], 40)]; A = np.c_[q[:, 1] - y, q[:, 2] + b.up - z, np.ones(len(q))]; a_, b_, c_ = np.linalg.lstsq(A, q[:, 0], rcond=None)[0]
    x = float(np.percentile(q[:, 0] - A[:, :2] @ [a_, b_], 99)) + .008; N = Vector((1, -a_, -b_)).normalized(); U = (Vector((0, 0, 1)) - N * N.z).normalized(); L = U.cross(N); M = Matrix(((N.x, L.x, U.x, x), (N.y, L.y, U.y, y), (N.z, L.z, U.z, z - b.up), (0, 0, 0, 1)))
    for o, kd, c in ((chunk((.020, .115 * k, .075 * k), (.004, 0, 0), bevel=.3), "chitin", (.54, .52, .47)), (chunk((.014, .115 * k, .024 * k), (.012, 0, .024 * k), bevel=.3), "chitin", (.42, .10, .09)), (chunk((.010, .080 * k, .010 * k), (.016, 0, -.012 * k), bevel=.3), "chitin", (.14, .13, .15))): o.data.transform(M @ o.matrix_world); o.matrix_world = Matrix(); paint(o, kd, c)
def bigfanny(b):
    z = {"Slow": .46, "Boomer": .40}[b.kind]; P = around(b, z, 40, .016, .035); paint(tube(P + [P[0]], [.020] * 41, 6, False), "cloth", (.10, .10, .13)); f = max(P, key=lambda p: p.x); c = Vector((f.x + .040, .04, f.z - .008)); paint(chunk((.085, .27, .14), c, bevel=.42, wonk=.04), "cloth", (.12, .30, .32)); paint(chunk((.040, .27, .030), c + Vector((.052, 0, .030)), bevel=.4), "cloth", (.50, .26, .10)); paint(ball(.024, c + Vector((.074, .12, .030))), "silver", STUFF.silver)
def bigpack(b):
    z = .80 if b.kind == "Slow" else .74; A = around(b, z, 40, .0, .16); x = min(p.x for p in A) - .020; c = Vector((x - .11, 0, z - b.up)); col, trim = (.40, .13, .10), (.50, .42, .30); paint(chunk((.22, .46, .44), c, bevel=.32, wonk=.03), "cloth", col); paint(chunk((.09, .32, .19), c + Vector((-.125, 0, -.08)), bevel=.35, wonk=.03, seed=2), "cloth", trim); paint(chunk((.20, .475, .095), c + Vector((-.014, 0, .205)), bevel=.45, seed=3), "cloth", trim); paint(ball(.026, c + Vector((-.178, 0, -.03))), "silver", STUFF.silver)
    r = tube([c + Vector((-.01, y, .285)) for y in (-.24, -.12, 0, .12, .24)], [.062, .066, .066, .066, .062], 12); paint(r, "cloth", (.14, .30, .24)); [paint(ring(.068, .011, c + Vector((-.01, y, .285)), (math.pi / 2, 0, 0), 14, 5), "leather", (.24, .14, .07)) for y in (-.14, .14)]
    B = around(b, .64, 40, .024, .03)
    for s in (1, -1): P = [p for p in strap(b, s * .27) if p.x > x + .05 and (p.z > .70 - b.up or p.x < 0)]; Q = [q for q in (B if s > 0 else [B[0]] + B[:0:-1]) if q.x > x + .10 and q.y * s > .27]; P = P + [P[-1] + Vector((.004, s * .03, -.07))]; P = [Vector((x - .01, s * .21, z + .17 - b.up))] + P; paint(tube(P, [.020] * len(P), 6), "cloth", trim)
# grandpa's hat: everything sits on the hat itself and swings with it (bone joint4)
def hatspot(b, a, z, reach=.6):
    """Outside of the hat, a = direction round it, z above the floor -> place and facing."""
    q = b.pts[(b.pts[:, 2] > 1.30 - b.off) | (np.hypot(b.pts[:, 0] - b.mid.x, b.pts[:, 1] - b.mid.y) > 9)]; d = Vector((math.cos(R_(a)), math.sin(R_(a)), 0)); m = b.mid; r = q[:, :2] - [m.x, m.y]; t = r @ [d.x, d.y]; side = np.abs(r @ [-d.y, d.x]); k = (np.abs(q[:, 2] + b.off - z) < .025) & (side < .05) & (t > 0); return Vector((m.x, m.y, z - b.off)) + d * float(np.percentile(t[k], 92)), d
def _hat(b):
    if not hasattr(b, "off"):
        from peoplekit import Zed, IX; Z = Zed("Spitter"); b.off = float(Z.bone[b.bone][2]); w = Z.w[:, IX["Top"]] > .5; b.pts = (Z.p - Z.bone[b.bone])[w & (Z.p[:, 2] > 1.05)]; t = b.pts[b.pts[:, 2] > b.pts[:, 2].max() - .09]; b.mid = Vector((float(t[:, 0].mean()), float(t[:, 1].mean()), 0)); b.crown = float(b.pts[:, 2].max())
def feather(b):
    _hat(b); p, d = hatspot(b, 105, 1.365); p = p + d * .014; up = (Vector((-.55, 0, 1)) + d * .30).normalized(); L = .34; c = [p + up * L * t + Vector((-.16 * t * t, 0, 0)) + d * .02 for t in (0, .2, .4, .6, .8, 1)]; paint(tube(c, [.010, .009, .008, .007, .006, .004], 6), "cloth", (.55, .52, .46))
    A = []; side = up.cross(d).normalized()
    for i, (q, w) in enumerate(zip(c[1:], (.030, .052, .056, .044, .010))): A.append([q + side * w * u + d * (.010 * (1 - u * u) + .002) - up * .03 * abs(u) for u in (-1, -.5, 0, .5, 1)])
    B = [[v - d * .012 for v in r] for r in A]; paint(slab(A, B, False), "fur", (.46, .13, .09)); paint(ball(.026, p + d * .010), "silver", STUFF.silver)
def daisy(b):
    _hat(b); p, d = hatspot(b, 40, 1.375); n = (d + Vector((0, 0, .25))).normalized(); p = p + d * .020; m = Matrix.Translation(p) @ n.to_track_quat("Z", "Y").to_matrix().to_4x4()
    for k in range(8): o = blob(.036, (0, 0, 0), (1.3, .62, .35), 2, 0); o.data.transform(m @ Matrix.Rotation(k * math.tau / 8, 4, "Z") @ Matrix.Translation((.050, 0, 0))); paint(o, "cloth", (.55, .53, .49))
    paint(ball(.030, p + n * .010, (1, 1, .8)), "cloth", (.50, .28, .06))
def ticket(b):
    """A card stuck in the hat band, leaning on the crown."""
    _hat(b); a = -35; p0, d = hatspot(b, a, 1.36); p1, _ = hatspot(b, a, 1.44); U = (p1 - p0).normalized(); L = U.cross(d).normalized(); N = L.cross(U).normalized(); N = N if N.dot(d) > 0 else -N; c = p0 + U * .050 + N * .010; M = Matrix(((N.x, L.x, U.x, c.x), (N.y, L.y, U.y, c.y), (N.z, L.z, U.z, c.z), (0, 0, 0, 1))) @ Matrix.Rotation(.20, 4, "X")
    for o, col in ((chunk((.016, .110, .150), (0, 0, 0), bevel=.2), (.55, .52, .44)), (chunk((.010, .072, .016), (.010, 0, .034), bevel=.2), (.44, .10, .10)), (chunk((.010, .058, .013), (.010, 0, .002), bevel=.2), (.16, .16, .20))): o.data.transform(M @ o.matrix_world); o.matrix_world = Matrix(); paint(o, "cloth", col)
def bowtie(b):
    p = trunk(b); z = .575 - b.up; q = p[(np.abs(p[:, 1]) < .05) & (np.abs(p[:, 2] - z) < .03) & (p[:, 0] > 0)]; x = float(np.percentile(q[:, 0], 97)) + .012; c = (.40, .09, .12)
    for s in (1, -1): o = tube([Vector((x, s * .010, z)), Vector((x + .008, s * .045, z + .004)), Vector((x + .002, s * .082, z + .006))], [.018, .036, .046], 8); [setattr(v, "co", Vector((x + (v.co.x - x) * .55, v.co.y, v.co.z))) for v in o.data.vertices]; paint(o, "cloth", c)
    paint(ball(.024, (x + .010, 0, z), (.8, 1, 1)), "cloth", tuple(k * .75 for k in c))

HEADS = dict(cap=cap, capback=capback, beanie=beanie, hardhat=hardhat, cowboy=cowboy, chefhat=chefhat, party=party, mohawk=mohawk, bun=bun, curlers=curlers, afro=afro, headphones=headphones, propeller=propeller, visor=visor, sweatband=sweatband, nursecap=nursecap, mailcap=mailcap,
             showercap=showercap, sunhat=sunhat, cone=cone_, bandana=bandana, pigtails=pigtails, feather=feather, daisy=daisy, ticket=ticket)
FACES = dict(glasses=glasses, roundspecs=roundspecs, shades=shades, moustache=moustache, clownnose=clownnose, eyepatch=eyepatch)
BODIES = dict(backpack=backpack, schoolbag=schoolbag, fanny=fanny, camera=camera, medal=medal, badge=badge, bigfanny=bigfanny, bigpack=bigpack, bowtie=bowtie)
FITTED = {"people_" + k: f for k, f in {**HEADS, **FACES, **BODIES}.items()}
HAT, BIG = ("feather", "daisy", "ticket"), ("medal", "badge", "bigfanny", "bigpack")
# who wears what: the thin one takes everything of the common one; grandpa keeps his own hat; the balloon keeps its own tiny cap
def who(k):
    if k in HAT or k == "bowtie": return ("Spitter",)
    if k == "badge": return ("Slow", "Boomer", "Spitter")
    if k == "medal": return ("Boomer",)
    if k == "camera": return ("Basic",)
    if k == "bigfanny": return ("Boomer",)
    if k in BIG: return ("Slow", "Boomer")
    if k in ("backpack", "schoolbag", "fanny"): return ("Basic", "Fast", "Spitter")[:2 + (k == "schoolbag")]
    if k == "clownnose": return ("Basic", "Fast", "Slow", "Boomer")
    if k == "moustache": return ("Basic", "Fast", "Boomer", "Spitter")
    if k == "cone": return ("Basic", "Fast")
    if k in FACES: return ("Basic", "Fast", "Slow", "Boomer", "Spitter")
    return ("Basic", "Fast", "Slow")
FIT = {"people_" + k: (who(k), "joint4" if k in HAT else "Hips" if k in ("fanny", "bigfanny") else "UpperChest" if k in BODIES else "Head") for k in [n[7:] for n in FITTED]}
