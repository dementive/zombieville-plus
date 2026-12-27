# Rest In Pieces Memorial Park: every building, stone, tree and trap of the graveyard map.
#   sh tools/bl.sh modelkit art/map_src/graves.py [graves_name ...] --preview art/previews/graves      (then copy with tools/ or cp)
# 1 unit = 100 game units; a player is about 1.2 tall. Fronts face +X; +Y is on the right-hand side of the screen.
from mathutils import Euler
STONE, SLATE, MOSSY, DIRT = (.275, .265, .335), (.18, .165, .24), (.24, .28, .21), (.215, .14, .10)
PLANK, DARKW, BARK = (.27, .20, .17), (.17, .12, .12), (.21, .16, .17)
ROOFA, ROOFB, ROOFC = (.24, .15, .32), (.19, .13, .28), (.30, .19, .36)
IRON, COPPER, BONEC = (.13, .13, .17), (.46, .22, .10), (.56, .51, .40)
PUMP, PUMP2, LEAF, MOSS = (.56, .22, .035), (.48, .17, .03), (.16, .25, .08), (.20, .29, .10)
INK, VOID = (.055, .05, .075), (.020, .015, .03)
GRIN = (1.25, .72, .13)                                                     # inside a pumpkin: pale, so that the face stands out from the orange
FIRE, SLIME, VIOLET, BLOODY = (.62, .165, .010), (.06, .46, .022), (.22, .06, .60), (.75, .02, .012)     # the game doubles these: brighter ones turn white

def names(): return {o.name for o in bpy.context.scene.objects}
def fresh(before): return [o for o in bpy.context.scene.objects if o.name not in before and o.type == "MESH"]
def move(objs, at=(0, 0, 0), rot=(0, 0, 0), s=1):
    """Shift, turn and scale a finished group about the origin."""
    bpy.context.view_layer.update(); M = Matrix.LocRotScale(Vector(at), Euler(rot), Vector((s, s, s)))
    for o in objs: o.matrix_world = M @ o.matrix_world
    bpy.context.view_layer.update(); return objs
def letters(s, size, at, rgb=INK, depth=.05, glow=None):
    """Flat chunky letters facing +X without round edges: a tenth of the triangles of text(), for epitaphs and signs."""
    c = bpy.data.curves.new("t", "FONT"); c.body, c.size, c.extrude, c.bevel_depth, c.align_x, c.align_y, c.resolution_u, c.offset = s, size, depth / 2, 0, "CENTER", "CENTER", 1, size * .022
    o = bpy.data.objects.new("t", c); bpy.context.scene.collection.objects.link(o); o.location, o.rotation_euler = at, (math.pi / 2, 0, math.pi / 2)
    bpy.context.view_layer.update(); me = bpy.data.meshes.new_from_object(o); m = bpy.data.objects.new("letters", me); m.matrix_world = o.matrix_world
    bpy.context.scene.collection.objects.link(m); bpy.data.objects.remove(o); bpy.context.view_layer.objects.active = m; m["flat"] = 1
    return lit(m, glow) if glow else paint(m, "flat", rgb)
def lines(rows, x, top, gap=1.12, rgb=INK, glow=None):
    """Lines of text under each other: rows = [(text, size), ...]"""
    z = top
    for s, size in rows: letters(s, size, (x, 0, z - size * .5), rgb, glow=glow); z -= size * gap
def plate(outline, t, bevel=.04, x=0):
    """A slab with this (y, z) outline, t thick, its front at x + t / 2."""
    n = len(outline); bm = bmesh.new(); a = [bm.verts.new((x + t / 2, y, z)) for y, z in outline]; b = [bm.verts.new((x - t / 2, y, z)) for y, z in outline]
    f = [bm.faces.new(a), bm.faces.new(b[::-1])] + [bm.faces.new((a[i], b[i], b[(i + 1) % n], a[(i + 1) % n])) for i in range(n)]
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if bevel: bmesh.ops.bevel(bm, geom=list(set(f[0].edges) | set(f[1].edges)), offset=bevel, segments=2, profile=.6, affect="EDGES")
    me = bpy.data.meshes.new("plate"); bm.to_mesh(me); bm.free(); o = bpy.data.objects.new("plate", me); bpy.context.scene.collection.objects.link(o); bpy.context.view_layer.objects.active = o
    return o
def arc(r, a0, a1, n, cy=0, cz=0, k=1): return [(cy + r * math.cos(a0 + (a1 - a0) * i / n), cz + k * r * math.sin(a0 + (a1 - a0) * i / n)) for i in range(n + 1)]
def shingles(a, b, c, d, rows, cols, thick=.10, colors=(ROOFA, ROOFB, ROOFC), kind="stone", seed=0, drop=.10):
    """A roof side from the eave (a to b) up to the ridge (d to c), laid with thick crooked tiles. One object per colour."""
    r = random.Random(seed); a, b, c, d = map(Vector, (a, b, c, d)); nrm = (b - a).cross(d - a).normalized()
    if nrm.z < 0: nrm = -nrm
    VV, FF = [[] for _ in colors], [[] for _ in colors]; P = lambda u, v: a.lerp(b, u).lerp(d.lerp(c, u), v)
    for i in range(rows):
        for j in range(cols + (i % 2)):
            u0, u1 = max(0, (j - .5 * (i % 2)) / cols), min(1, (j + 1 - .5 * (i % 2)) / cols)
            if u1 - u0 < .01: continue
            k = r.randrange(len(colors)); V, F = VV[k], FF[k]; v0, v1 = (i - .22 - r.random() * drop) / rows, min(1, (i + 1) / rows); lift = nrm * (thick * (.9 + r.random() * .5)); g = (u1 - u0) * .03
            lo0, lo1 = P(u0 + g, v0), P(u1 - g, v0 + r.uniform(-.04, .04) / rows); hi0, hi1 = P(u0 + g, v1), P(u1 - g, v1); n = len(V)
            V += [lo0, lo1, hi1, hi0, lo0 + lift, lo1 + lift, hi1 + nrm * thick * .25, hi0 + nrm * thick * .25]
            F += [(n + 3, n + 2, n + 1, n), (n + 4, n + 5, n + 6, n + 7), (n, n + 1, n + 5, n + 4), (n + 1, n + 2, n + 6, n + 5), (n + 2, n + 3, n + 7, n + 6), (n + 3, n, n + 4, n + 7)]
    return [paint(mesh(V, F), kind, col) for V, F, col in zip(VV, FF, colors) if V]
def planks(y0, y1, z0, z1, x, col, n, r=None, thick=.07, kind="wood", dark=.0):
    """Upright boards covering a wall that faces +X."""
    r = r or random.Random(1); w = (y1 - y0) / n
    for i in range(n): paint(chunk((thick, w * .93, (z1 - z0) * (1 - r.random() * .03)), (x + r.uniform(-.012, .012), y0 + (i + .5) * w, (z0 + z1) / 2), (r.uniform(-.012, .012), 0, 0), bevel=.2, wonk=.01, seed=i), kind, tuple(c * (.88 + r.random() * .24) for c in col), stains=.25)
def tuft(at, rgb=MOSS, r=.16, n=5, seed=0, h=.26):
    q = random.Random(seed)
    for i in range(n): a = i * math.tau / n + q.random(); paint(spike((at[0] + math.cos(a) * r * .5, at[1] + math.sin(a) * r * .5, at[2] - .02), (math.cos(a) * .5, math.sin(a) * .5, 1), h * (.7 + q.random() * .6), .045, (math.cos(a) * .3, math.sin(a) * .3, 0), 4, 3), "hair", rgb)
def candle(at, h=.22, r=.06):
    paint(lathe([(0, 0), (r * 1.5, 0), (r * 1.2, .03), (r, .05), (r * .92, h), (0, h * .96)], 8), "bone", (.52, .47, .36)).location = at; lit(blob(r * .62, (at[0], at[1], at[2] + h + r * .75), (.8, .8, 1.5), n=1), FIRE)
def skull(at, r=.2, yaw=0, tilt=0, eyes=None, jaw=True):
    """A small chunky skull; `at` is where it rests."""
    b = names(); paint(blob(r, (0, 0, r * .95), (1.02, .92, .92), n=2, wonk=.03), "bone", BONEC); paint(chunk((r * .8, r * .95, r * .55), (r * .38, 0, r * .38), bevel=.3, seed=2), "bone", BONEC)
    for s in (1, -1): paint(blob(r * .27, (r * .80, s * r * .38, r * .92), (.6, 1, 1.05), n=1, wonk=0), "flat", INK) if not eyes else (paint(blob(r * .30, (r * .78, s * r * .38, r * .92), (.5, 1, 1.05), n=1, wonk=0), "flat", INK), lit(blob(r * .15, (r * .93, s * r * .38, r * .92), n=1), eyes))
    paint(blob(r * .11, (r * .92, 0, r * .60), (.6, .8, 1.2), n=1), "flat", INK)
    for k in range(3) if jaw else (): paint(chunk((r * .1, r * .20, r * .24), (r * .80, (k - 1) * r * .26, r * .16), bevel=.25, seed=k), "bone", (.60, .56, .44))
    return move(fresh(b), at, (0, tilt, yaw))
def lantern(at, glow=FIRE, s=1):
    b = names(); paint(lathe([(0, 0), (.13, 0), (.15, .05), (.11, .07)], 8), "metal", IRON); lit(lathe([(.10, .07), (.13, .17), (.10, .28), (0, .28)], 8), glow); paint(lathe([(.15, .28), (.16, .32), (.05, .42), (0, .43)], 8), "metal", IRON)
    for k in range(4): a = k * math.pi / 2 + .4; paint(tube([(.12 * math.cos(a), .12 * math.sin(a), .05), (.145 * math.cos(a), .145 * math.sin(a), .17), (.12 * math.cos(a), .12 * math.sin(a), .30)], [.016] * 3, 4), "metal", IRON)
    paint(ring(.06, .014, (0, 0, .47), (math.pi / 2, 0, 0), 8, 4), "metal", IRON); return move(fresh(b), at, (0, 0, 0), s)
def pumpkin(at, r=.4, grin=True, yaw=0, squash=.8, seed=0, glow=GRIN, col=PUMP):
    """A ribbed pumpkin that rests on `at`, with a carved grin that glows from inside."""
    b = names(); n, m = 24, 9; V, F = [], []
    for j in range(m + 1):
        t = math.pi * j / m; R, z = math.sin(t) ** .8 * r, -math.cos(t) * r * squash * (1 - .12 * math.sin(t))
        for i in range(n): a = i * math.tau / n; k = 1 - .13 * (math.cos(a * 4 + math.pi) * .5 + .5) ** 2; V.append((R * k * math.cos(a), R * k * math.sin(a), z + r * squash))
    for j in range(m):
        for i in range(n): F.append((j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i))
    body = paint(mesh(V, F), "skin", col, moles=2, stripes=(tuple(c * .72 for c in col), .01)); body["sharp"] = 70
    from mathutils.bvhtree import BVHTree
    tree = BVHTree.FromPolygons([Vector(v) for v in V], F)
    paint(tube([(0, 0, r * squash * 1.86), (r * .05, 0, r * squash * 2.15), (r * .22, r * .06, r * squash * 2.4)], [r * .17, r * .11, r * .13], 7), "wood", (.22, .26, .09))
    if grin:
        def q(y, z): h = tree.ray_cast(Vector((r * 3, y, z)), Vector((-1, 0, 0)))[0]; return (h.x if h else 0, y, z)
        def fine(pts): return [Vector(pts[i]).lerp(Vector(pts[(i + 1) % len(pts)]), f) for i in range(len(pts)) for f in (0, .34, .67)]
        def cut(pts, depth=.05):                                              # a flat glowing shape bent onto the front
            c = [Vector(q(y * r, r * squash + z * r)) for y, z in fine(pts)]; k = len(c); m = sum(c, Vector()) / k; m.x = q(m.y, m.z)[0]; lit(mesh([p + Vector((.012 + .012 * r, 0, 0)) for p in c] + [p - Vector((depth, 0, 0)) for p in c] + [m + Vector((.012 + .02 * r, 0, 0))], [(2 * k, i, (i + 1) % k) for i in range(k)] + [(i, i + k, (i + 1) % k + k, (i + 1) % k) for i in range(k)]), glow)
        for s in (1, -1): cut([(s * .16, .12), (s * .52, .20), (s * .44, .46)] if s > 0 else [(-.16, .12), (-.44, .46), (-.52, .20)])
        cut([(-.07, .02), (.07, .02), (0, .14)])
        up = [(-.60, -.02), (-.38, -.17), (-.30, -.07), (-.20, -.21), (.0, -.23), (.10, -.12), (.20, -.21), (.38, -.17), (.60, -.02)]; dn = [(.44, -.36), (.26, -.46), (.18, -.35), (.06, -.50), (-.10, -.50), (-.18, -.38), (-.28, -.46), (-.44, -.36)]
        for i in range(len(up) - 1): lo = lambda y: min(-.30, -.52 + .55 * y * y); cut([up[i], (up[i][0], lo(up[i][0])), (up[i + 1][0], lo(up[i + 1][0])), up[i + 1]])
    return move(fresh(b), at, (0, 0, yaw))
def mound(size, at=(0, 0, 0), col=DIRT, seed=0, n=3, kind="cloth"):
    o = blob(1, n=n, wonk=.16, seed=seed)
    for v in o.data.vertices: v.co = (v.co.x * size[0], v.co.y * size[1], max(0, v.co.z) ** .8 * size[2] if v.co.z > 0 else -.02)
    o.location = at; return paint(o, kind, col, stains=.5)
def coffin_outline(w, h, z=0): return [(-w * .30, z), (w * .30, z), (w * .5, z + h * .68), (w * .30, z + h), (-w * .30, z + h), (-w * .5, z + h * .68)]
def coffin(at, w=.7, h=1.7, d=.34, col=(.30, .15, .10), rot=(0, 0, 0), cross=True, lid=True, inside=(.34, .10, .16)):
    """A coffin standing up, front +X."""
    b = names(); paint(plate(coffin_outline(w, h), d, .03), "wood", col, stains=.2)
    if lid: paint(plate(coffin_outline(w * 1.08, h * 1.03, -h * .015), .09, .025, d / 2 + .03), "wood", tuple(c * 1.25 for c in col)); [paint(o, "gold", (.50, .36, .12)) for o in ((chunk((.05, .07, h * .36), (d / 2 + .09, 0, h * .66), bevel=.2), chunk((.05, w * .40, .07), (d / 2 + .09, 0, h * .72), bevel=.2)) if cross else ())]
    else: paint(plate(coffin_outline(w * .82, h * .88, h * .06), .05, .02, d / 2 + .0), "silk", inside)
    return move(fresh(b), at, rot)
def bone(a, b, r=.045):
    a, b = Vector(a), Vector(b); d = (b - a).normalized(); s = d.orthogonal().normalized(); paint(tube([a, a.lerp(b, .5), b], [r, r * .8, r], 6), "bone", BONEC)
    for p in (a, b): [paint(blob(r * 1.45, p + s * k * r * 1.1, n=1), "bone", BONEC) for k in (1, -1)]

# ---------------------------------------------------------------------------------------------- the chapel: a house with a face
def graves_chapel():
    r = random.Random(3); W, D, H, R, S = 3.1, 2.2, 3.0, 5.9, (.24, .21, .29)                       # half width, half depth, wall, ridge
    paint(chunk((5.0, 6.9, .5), (-.1, 0, .25), bevel=.12), "stone", SLATE)
    for k in range(3): paint(chunk((.55, 2.5 - k * .22, .20), (2.95 - k * .42, .35, .10 + k * .17), (0, 0, r.uniform(-.03, .03)), bevel=.2, seed=k), "stone", STONE)
    lean = .16                                                                                     # everything leans a little to the right
    front = [(-W, .4), (W, .4), (W + lean, H), (lean * 1.6, R - .15), (-W + lean, H + .12)]
    paint(plate(front, D * 2, .02), "wood", tuple(c * .8 for c in S))
    n = 13                                                                                         # crooked boards up to the slanted gable
    for i in range(n):
        y0, y1 = -W + 2 * W * i / n, -W + 2 * W * (i + 1) / n; m = (y0 + y1) / 2; top = lambda y: H + .06 + (R - H - .25) * (1 - min(1, abs(y - .1) / W)); g = .03
        paint(plate([(y0 + g, .42 + r.random() * .05), (y1 - g, .42 + r.random() * .05), (y1 - g + lean * .6, top(y1) - .1), (y0 + g + lean * .6, top(y0) - .1)], .10, .02, D + .03 + r.uniform(-.012, .012)), "wood", tuple(c * (.90 + r.random() * .28) for c in S), stains=.3)
    for s in (1, -1): paint(chunk((.22, .26, H - .3), (D + .06, s * (W - .05) + lean * .4, H / 2 + .35), (-.03, 0, 0), bevel=.15), "wood", DARKW)
    e = .55
    for s in (1, -1): shingles((D + e, s * (W + .55) + lean, H - .42), (-D - .2, s * (W + .55) + lean, H - .42), (-D - .2, lean * 1.6, R + .06), (D + e, lean * 1.6, R + .06), 6, 6, .13, seed=5 + s)
    paint(tube([(D + e + .1, lean * 1.6, R + .10), (0, lean * 1.6, R + .02), (-D - .3, lean * 1.6, R + .14)], [.16, .14, .16], 7), "stone", ROOFB)
    for s in (1, -1):                                                                              # white bargeboards like eyebrows
        a, b = Vector((D + e + .02, s * (W + .62) + lean, H - .56)), Vector((D + e + .02, lean * 1.6, R - .06)); paint(tube([a, a.lerp(b, .5) + Vector((0, 0, .08)), b], [.10, .12, .10], 5), "wood", (.36, .31, .36))
        for k in range(5): p = a.lerp(b, .12 + k * .17); paint(spike(p - Vector((0, 0, .02)), (0, 0, -1), .26, .07, n=5, rings=3), "wood", (.36, .31, .36))
    # eyes: two slanted windows; nose: a round one; mouth: the door
    for s in (1, -1):
        o = [(s * .62, 2.62), (s * 1.95, 2.92), (s * 1.90, 1.98), (s * .72, 1.86)]; o = o if s < 0 else o[::-1]
        lit(plate(o, .06, 0, D + .11), FIRE); q = [Vector((D + .17, y + .0, z)) for y, z in o]
        for i in range(4): paint(tube([q[i], q[(i + 1) % 4]], [.085, .085], 5), "wood", DARKW)
        paint(tube([q[0].lerp(q[1], .5), q[2].lerp(q[3], .5)], [.045, .045], 5), "wood", DARKW); paint(tube([q[1].lerp(q[2], .5), q[3].lerp(q[0], .5)], [.045, .045], 5), "wood", DARKW)
        paint(chunk((.30, 1.75, .20), (D + .24, s * 1.28, 3.02), (s * .24, 0, 0), bevel=.25, seed=s + 3), "wood", DARKW)      # brow
    lit(lathe([(0, .05), (.40, .05), (.40, -.02), (0, -.02)], 14), VIOLET).matrix_world = Matrix.Translation((D + .12, .18, 4.05)) @ Matrix.Rotation(math.pi / 2, 4, "Y")
    paint(ring(.44, .08, (D + .15, .18, 4.05), (0, math.pi / 2, 0), 16, 6), "wood", DARKW); [paint(tube([(D + .17, .18 - .4 * math.cos(a), 4.05 - .4 * math.sin(a)), (D + .17, .18 + .4 * math.cos(a), 4.05 + .4 * math.sin(a))], [.035, .035], 4), "wood", DARKW) for a in (0, math.pi / 2)]
    arch_ = [(-.95, .5), (.95, .5), (1.0, 1.05)] + arc(1.0, .1, math.pi - .1, 8, 0, 1.05, .62) + [(-1.0, 1.05)]
    paint(plate([(y + .35, z) for y, z in arch_], .06, 0, D + .10), "flat", VOID)
    lit(plate([(y * .86 + .35, .52 + (z - .5) * .5) for y, z in arch_[:3]] + [(.35 - .86, .52 + .275)], .03, 0, D + .13), (.13, .02, .24))
    lip = [Vector((D + .16, y + .35, z)) for y, z in [(-1.02, .5), (-1.04, 1.05)] + arc(1.05, math.pi - .1, .1, 10, 0, 1.05, .62) + [(1.04, 1.05), (1.02, .5)]]; paint(tube(lip, [.12] * len(lip), 7), "wood", (.33, .13, .13))
    for k in range(6): a = math.pi * (.14 + .144 * k); paint(spike((D + .20, .35 - .98 * math.cos(a), 1.03 + .60 * math.sin(a)), (0, 0, -1), .34 - .05 * (k % 2), .115, n=7, rings=4), "bone", (.60, .55, .42))
    tongue = [(D + .15, .52), (2.35, .535), (2.75, .37), (3.25, .22), (3.8, .055), (4.5, .05)]; V = [(x, .35 + s * (.52 + .10 * i / 5) + .06 * math.sin(i * 2), z + .02) for i, (x, z) in enumerate(tongue) for s in (1, -1)]; m = len(V)
    paint(mesh(V + [(x, y, z - .04) for x, y, z in V], [f for i in range(5) for f in ((i*2, i*2+1, i*2+3, i*2+2), (i*2+m, i*2+2+m, i*2+3+m, i*2+1+m), (i*2, i*2+2, i*2+2+m, i*2+m), (i*2+1, i*2+1+m, i*2+3+m, i*2+3))] + [(0, m, m + 1, 1), (10, 11, 11 + m, 10 + m)]), "cloth", (.25, .05, .065))
    paint(chunk((.14, 2.9, .50), (D + .30, .35, 1.98 + .0), (.03, 0, 0), bevel=.2), "wood", (.20, .13, .16)); lit(letters("WELCOME BACK", .37, (D + .40, .35, 1.97), glow=SLIME), SLIME)
    # the crooked bell tower on the left
    b = names(); T = .98
    paint(plate([(-T, .3), (T, .3), (T * .92, 5.0), (-T * .92, 5.0)], T * 2, .04), "wood", tuple(c * .92 for c in S), stains=.3); [paint(chunk((.2, .2, 4.7), (sx * T * .95, sy * T * .95, 2.65), bevel=.2, seed=sx + sy * 3), "wood", DARKW) for sx in (1, -1) for sy in (1, -1)]
    for z in (.42, 3.0, 4.95): paint(chunk((T * 2.25, T * 2.25, .20), (0, 0, z), bevel=.2, seed=int(z)), "wood", DARKW)
    paint(lathe([(0, .10), (.70, .10), (.76, .04), (.76, -.08), (0, -.08)], 20), "wood", DARKW).matrix_world = Matrix.Translation((T * 1.02, 0, 3.95)) @ Matrix.Rotation(math.pi / 2, 4, "Y"); lit(lathe([(0, .135), (.60, .13), (.60, .0), (0, .0)], 20), (.30, .27, .12)).matrix_world = Matrix.Translation((T * 1.02, 0, 3.95)) @ Matrix.Rotation(math.pi / 2, 4, "Y")
    for k in range(12): a = k * math.tau / 12; paint(chunk((.04, .05 + .03 * (k % 3 == 0), .13), (T * 1.02 + .15, .47 * math.sin(a), 3.95 + .47 * math.cos(a)), (-a, 0, 0), bevel=.1, seed=k), "flat", INK)
    for sx in (1, -1):
        for sy in (1, -1): paint(chunk((.22, .22, 1.35), (sx * .74, sy * .74, 5.7), (sy * .05, -sx * .05, 0), bevel=.2, seed=sx * 2 + sy), "wood", DARKW)
    paint(chunk((1.75, 1.75, .16), (0, 0, 6.38), bevel=.2), "wood", DARKW)
    q = [Vector((sx * 1.18, sy * 1.18, 6.36)) for sx, sy in ((1, -1), (1, 1), (-1, 1), (-1, -1))]; top = Vector((.05, .12, 8.9))
    for i in range(4): shingles(q[i], q[(i + 1) % 4], top.lerp(q[(i + 1) % 4], .02), top.lerp(q[i], .02), 5, 3, .10, seed=i + 20)
    paint(tube([top - Vector((0, 0, .2)), top + Vector((.02, .03, .8))], [.07, .035], 6), "metal", IRON); bat = top + Vector((0, 0, .72))
    paint(plate([(y, z) for y, z in ((-.62, .22), (-.42, .10), (-.30, -.04), (-.14, .02), (0, -.14), (.14, .02), (.30, -.04), (.42, .10), (.62, .22), (.36, .32), (.10, .22), (.06, .34), (-.06, .34), (-.10, .22), (-.36, .32))], .07, .015), "metal", IRON).location = bat
    move(fresh(b), (1.05, -3.25, 0), (.045, .03, .05))
    b = names(); paint(chunk((.8, .8, 2.3), (0, 0, 1.1), bevel=.1, wonk=.06), "stone", (.28, .20, .20)); paint(chunk((1.0, 1.0, .24), (0, 0, 2.3), bevel=.2), "stone", SLATE); paint(chunk((.5, .5, .1), (0, 0, 2.42), bevel=.1), "flat", VOID); move(fresh(b), (-.7, 2.1, 3.4), (-.07, 0, .1))
    for y in (-1.35, 2.1): pumpkin((3.0, y, .5 if y < 0 else .0), .36 if y < 0 else .5, yaw=.2 if y < 0 else -.3, seed=int(y))
    for y in (-.95, 1.65): paint(tube([(2.62, y, .4), (2.62, y, 1.35)], [.05, .05], 6), "metal", IRON); lantern((2.62, y, 1.33), SLIME, 1.15)
    solid((4.7, 6.8, 6), (-.1, 0, 3)); solid((2.2, 2.2, 6), (1.05, -3.25, 3), 3); lamp((3.4, .4, 1.6), (1, .45, .15), 9, 1.3); lamp((2.7, -3.0, 4.2), (.55, .30, 1), 8, .8)
def graves_bell():                                                                                  # hangs from its top: the origin is the axle
    paint(chunk((.14, 1.1, .16), (0, 0, .02), bevel=.2), "wood", DARKW)
    paint(lathe([(0, -.08), (.16, -.10), (.24, -.20), (.28, -.46), (.38, -.68), (.42, -.76), (.36, -.76), (.24, -.52), (0, -.40)], 14), "gold", (.44, .30, .13)); paint(blob(.10, (0, 0, -.80), n=2), "metal", IRON)
def graves_clockhand():                                                                             # points up at midnight; turns about X
    for a, L, w in ((0, .50, .055),): paint(plate([(-w, -.10), (w, -.10), (w * .7, L * .72), (w * 2.1, L * .72), (0, L * 1.08), (-w * 2.1, L * .72), (-w * .7, L * .72)], .05, .008), "flat", (.30, .04, .05))
    paint(lathe([(0, .06), (.07, .05), (.08, -.02), (0, -.02)], 10), "metal", IRON).rotation_euler = (0, math.pi / 2, 0)

# ---------------------------------------------------------------------------------------------- business
def graves_parlor():                                                                                # BURY & SONS, funeral home with a drive-through
    r = random.Random(8); C, W2, TR = (.36, .33, .33), (.45, .42, .39), (.20, .12, .24)
    paint(chunk((4.4, 5.2, .32), (0, -.9, .16), bevel=.15), "stone", SLATE)
    paint(plate([(-3.35, .3), (1.55, .3), (1.55, 2.75), (-3.35, 2.75)], 3.6, .03, -.2), "wood", tuple(c * .75 for c in C))
    for i in range(7): paint(chunk((.10, 4.95, .33), (1.62 + r.uniform(-.01, .01), -.9, .50 + i * .34), (r.uniform(-.008, .008), .10, 0), bevel=.15, wonk=.008, seed=i), "wood", tuple(c * (.95 + r.random() * .15) for c in C), stains=.2)
    shingles((2.35, -3.75, 2.70), (2.35, 1.95, 2.70), (0, 1.75, 4.05), (0, -3.55, 4.05), 4, 8, .12, (TR, (.16, .10, .20), (.25, .15, .29)), seed=4); shingles((-2.3, 1.95, 2.70), (-2.3, -3.75, 2.70), (0, -3.55, 4.05), (0, 1.75, 4.05), 3, 8, .12, (TR, (.16, .10, .20)), seed=6)
    for y, s in ((-3.38, -1), (1.58, 1)): paint(mesh([(2.0, y, 2.7), (-2.1, y, 2.7), (0, y, 4.0), (2.0, y - s * .1, 2.7), (-2.1, y - s * .1, 2.7), (0, y - s * .1, 4.0)], [(0, 1, 2), (5, 4, 3), (0, 3, 4, 1), (1, 4, 5, 2), (2, 5, 3, 0)]), "wood", tuple(c * .9 for c in C))
    # a white porch like a real American funeral home, with a gable that carries the name
    for y in (-3.05, -2.1, -.55, .4): paint(lathe([(.24, 0), (.24, .12), (.16, .18), (.145, 1.2), (.15, 2.05), (.22, 2.12), (.22, 2.24), (0, 2.24)], 12), "bone", W2).location = (2.62, y, .3)
    paint(chunk((1.35, 4.2, .24), (2.15, -1.32, 2.62), bevel=.2), "wood", W2); paint(plate([(-3.42, 2.70), (.78, 2.70), (-1.32, 4.15)], .5, .05, 2.52), "wood", W2)
    for s in (1, -1): a, b = Vector((2.55, -1.32 + s * 2.35, 2.66)), Vector((2.55, -1.32, 4.32)); paint(tube([a, b], [.15, .15], 6), "stone", TR)
    letters("BURY", .62, (2.82, -1.32, 3.48), (.30, .05, .08)); letters("& SONS", .50, (2.82, -1.32, 2.98), (.10, .07, .13))
    paint(chunk((.12, .95, 1.75), (1.70, -1.32, 1.2), bevel=.12), "wood", (.30, .08, .10)); paint(ring(.20, .055, (1.80, -1.32, 1.55), (0, math.pi / 2, 0), 14, 6), "hair", LEAF); [paint(blob(.055, (1.84, -1.32 + .2 * math.cos(a), 1.55 + .2 * math.sin(a)), n=1), "gel", (.45, .08, .12)) for a in (0, 1.3, 2.6, 3.9, 5.2)]
    for y in (-2.62, -.02): lit(chunk((.08, .62, .85), (1.70, y, 1.52), bevel=.05), FIRE); [paint(chunk((.12, .70, .08), (1.72, y, z), bevel=.1), "wood", W2) for z in (1.08, 1.52, 1.96)]; [paint(chunk((.12, .08, .92), (1.72, y + d, 1.52), bevel=.1), "wood", W2) for d in (-.33, 0, .33)]
    # the drive-through: a striped awning over the window, a menu, an arrow
    paint(chunk((1.1, .55, .95), (1.55, 2.15, .78), bevel=.1), "wood", (.30, .10, .12))
    lit(chunk((.10, .95, .62), (1.66, 1.02, 1.62), bevel=.05), (.42, .26, .05)); paint(chunk((.34, 1.15, .10), (1.84, 1.02, 1.25), bevel=.2), "wood", W2)
    for i in range(9):
        y0 = -.10 + i * .30; V = [(2.95, y0, 1.98), (2.95, y0 + .30, 1.98), (1.60, y0 + .30, 2.48), (1.60, y0, 2.48)]; V += [(x - .02, y, z - .07) for x, y, z in V] + [(2.97, y0, 1.72), (2.97, y0 + .30, 1.72), (2.94, y0 + .30, 1.72), (2.94, y0, 1.72)]
        paint(mesh(V, [(0, 1, 2, 3), (7, 6, 5, 4), (0, 3, 7, 4), (1, 5, 6, 2), (2, 6, 7, 3), (0, 8, 9, 1), (4, 5, 10, 11), (8, 11, 10, 9)]), "cloth", (.42, .40, .38) if i % 2 else (.24, .11, .30))
    b = names(); paint(tube([(0, 0, 0), (0, 0, 2.0)], [.08, .08], 7), "metal", IRON); paint(chunk((.16, 2.0, 1.72), (0, 0, 2.55), bevel=.1), "wood", (.15, .10, .17)); lines([("DRIVE-THRU", .33)], .10, 3.30, glow=(.70, .20, .012)); lines([("1 URN MEAL", .24), ("2 COMBO PLOT", .24), ("3 KIDS SIZE", .24), ("4 JUST LOOKING", .21)], .10, 2.86, 1.25, (.60, .56, .46)); move(fresh(b), (2.2, 3.35, 0), (0, -.12, -.12)); solid((.5, 2.0, 2), (2.2, 3.35, 1))
    for y in (-3.9, 1.6): paint(lathe([(0, 0), (.26, 0), (.20, .22), (.30, .40), (0, .36)], 10), "stone", STONE).location = (2.9, y, 0); [paint(blob(.13, (2.9 + .12 * math.cos(k * 1.3), y + .13 * math.sin(k * 1.3), .46 + .05 * (k % 2)), n=1, seed=k), "gel", ((.42, .10, .30), (.50, .47, .40))[k % 2]) for k in range(5)]
    solid((4.0, 5.1, 4), (-.1, -.9, 2)); solid((1.2, 4.2, 3), (2.2, -1.32, 1.5)); solid((1.1, .6, 1.4), (1.55, 2.15, .7)); lamp((3.3, 1.0, 1.7), (1, .62, .25), 6, 1.1); lamp((3.4, -1.3, 1.9), (1, .5, .3), 7, 1)
def graves_showroom():                                                                              # COFFIN CITY: half price, half size
    r = random.Random(5); A, B = (.17, .25, .27), (.32, .27, .20)
    paint(chunk((3.0, 5.0, .26), (0, 0, .13), bevel=.15), "stone", SLATE); paint(plate([(-2.35, .2), (2.35, .2), (2.35, 2.7), (-2.35, 2.7)], 2.2, .03, -.3), "wood", tuple(c * .8 for c in A)); planks(-2.35, 2.35, .25, 2.7, .84, A, 12, r)
    paint(chunk((2.75, 5.05, .20), (-.25, 0, 2.78), bevel=.2), "wood", DARKW); paint(chunk((.22, 4.9, .95), (1.02, 0, 3.10), (0, -.12, 0), bevel=.12), "wood", (.30, .07, .09)); letters("COFFIN CITY", .66, (1.20, 0, 3.10), glow=(.70, .20, .012))
    b = names(); paint(chunk((.14, 3.5, .74), (0, 0, 0), bevel=.12), "wood", (.52, .42, .16)); lines([("HALF PRICE!", .34), ("HALF SIZE!", .27)], .09, .35, 1.05, (.30, .03, .04)); move(fresh(b), (1.16, .1, 2.18), (.05, -.05, 0))
    for y, w in ((-1.55, 1.2), (1.55, 1.2)): lit(chunk((.08, w, 1.15), (.90, y, 1.12), bevel=.04), (.34, .13, .02)); [paint(chunk((.14, w + .14, .10), (.92, y, z), bevel=.15), "wood", DARKW) for z in (.52, 1.72)]; [paint(chunk((.14, .10, 1.2), (.92, y + s * w / 2, 1.12), bevel=.15), "wood", DARKW) for s in (1, -1)]
    coffin((1.12, -1.55, .26), .62, 1.30, .22, (.34, .16, .30), (0, -.08, 0)); coffin((1.12, 1.55, .26), .62, 1.30, .22, (.14, .28, .24), (0, -.08, 0)); paint(chunk((.10, .95, 1.62), (.90, 0, 1.05), bevel=.1), "flat", VOID); coffin((1.02, 0, .26), .80, 1.55, .20, (.42, .24, .10), (0, -.10, .0), lid=False)
    lines([("XXL", .26)], 1.22, 1.35, rgb=(.62, .56, .42))
    coffin((2.0, -.95, .0), .34, .62, .18, (.45, .16, .10), (0, -.16, .25)); coffin((2.1, -.42, .0), .22, .40, .13, (.12, .30, .32), (0, -.16, -.2)); coffin((2.05, -.08, 0), .13, .24, .09, (.44, .36, .10), (0, -.16, .1), cross=False)
    b = names(); paint(tube([(0, 0, 0), (0, 0, .7)], [.03, .03], 5), "wood", PLANK); paint(chunk((.07, .66, .42), (0, 0, .82), bevel=.15), "wood", BONEC); letters("$5", .34, (.05, 0, .82), (.30, .03, .04)); move(fresh(b), (2.15, .62, 0), (0, -.1, -.2))
    # the big one on the roof
    b = names(); coffin((0, 0, 0), 1.55, 3.9, .72, (.36, .17, .11)); move(fresh(b), (-.25, -1.95, 3.42), (-math.pi / 2, 0, 0)); bpy.context.view_layer.update(); move(fresh(b), (0, 0, 0), (0, 0, 0))
    for s in (1, -1): paint(tube([(-.2, s * 1.2, 2.8), (-.2, s * 1.2, 3.1)], [.10, .10], 6), "wood", DARKW)
    solid((2.9, 4.9, 3), (-.1, 0, 1.5)); lamp((2.2, 0, 1.9), (1, .55, .2), 7, 1.2)
def graves_hut():                                                                                   # the gravedigger's shed and his shovels
    r = random.Random(12); C = (.30, .20, .13)
    paint(plate([(-1.45, 0), (1.40, 0), (1.62, 2.0), (-1.30, 2.25)], 2.2, .03, -.2), "wood", tuple(c * .75 for c in C)); planks(-1.45, 1.45, .02, 2.08, .94, C, 9, r)
    for s, z in ((1, 2.0), (-1, 2.2)): shingles((1.35, s * 1.95, z - .28), (-1.6, s * 1.95, z - .28), (-1.6, .1, 3.15), (1.35, .1, 3.1), 3, 5, .10, ((.20, .16, .13), (.26, .20, .15), (.16, .13, .12)), "wood", seed=s + 2)
    paint(plate([(-1.62, 2.08), (1.72, 1.86), (.1, 3.12)], .12, .02, .92), "wood", tuple(c * .85 for c in C)); paint(chunk((.10, .92, 1.65), (.99, -.55, .84), (.02, 0, 0), bevel=.1), "wood", (.16, .22, .20)); lit(plate(arc(.17, 0, math.tau * .95, 12, -.55, 1.28), .05, 0, 1.05), FIRE)
    b = names(); paint(chunk((.12, 1.75, .52), (0, 0, 0), bevel=.15), "wood", (.42, .33, .16)); letters("I DIG IT", .40, (.07, 0, 0), (.13, .07, .05)); move(fresh(b), (1.06, .12, 2.38), (-.07, 0, 0))
    rail = 1.62; paint(chunk((.10, 1.35, .10), (1.05, .82, rail), bevel=.2), "wood", DARKW)
    def shovel(y, L, col, w=.26, blade=.36, tilt=0, handle=PLANK):
        b = names(); paint(tube([(0, 0, blade), (0, 0, L)], [.035, .032], 6), "wood", handle); paint(chunk((.06, .20, .06), (0, 0, L), bevel=.3), "wood", handle); paint(plate([(-w * .5, blade), (-w * .5, blade * .4), (0, 0), (w * .5, blade * .4), (w * .5, blade)], .05, .015), "metal", col); move(fresh(b), (1.16, y, .03), (tilt, -.05, 0))
    shovel(.30, 1.62, (.36, .38, .40), .30, .40, .02); shovel(.64, 1.50, (.42, .13, .09), .24, .34, -.03); shovel(.95, 1.74, (.52, .37, .10), .34, .46, .01); shovel(1.24, 1.05, (.20, .34, .36), .18, .24, -.05)
    b = names(); paint(tube([(0, 0, .16), (0, 0, .56)], [.02, .026], 5), "silver", STUFF.silver); paint(blob(.10, (0, 0, .09), (.4, .8, 1.1), n=2), "silver", STUFF.silver); move(fresh(b), (1.17, 1.46, .03), (-.12, -.05, 0))      # and a spoon, for the small jobs
    b = names(); paint(mesh([(-.5, -.34, .52), (.45, -.34, .52), (.45, .34, .52), (-.5, .34, .52), (-.28, -.22, .20), (.30, -.22, .20), (.30, .22, .20), (-.28, .22, .20)], [(3, 2, 1, 0)[::-1], (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]), "metal", (.17, .28, .25), stains=.5); mound((.40, .28, .26), (0, 0, .50), seed=4)
    paint(ring(.17, .055, (.52, 0, .17), (math.pi / 2, 0, 0), 14, 6), "leather", INK); [paint(tube([(.55, s * .10, .17), (-.3, s * .26, .36), (-1.0, s * .30, .52)], [.03, .03, .03], 5), "wood", PLANK) for s in (1, -1)]; skull((.05, .02, .70), .17, .3, -.2); move(fresh(b), (1.75, -1.35, 0), (0, 0, .7))
    paint(tube([(1.0, -1.35, 1.8), (1.35, -1.38, 1.9)], [.03, .03], 5), "metal", IRON); lantern((1.36, -1.38, 1.38), FIRE, 1.2)
    solid((2.4, 3.0, 3), (-.1, 0, 1.5)); solid((.8, .8, .8), (1.75, -1.35, .4)); lamp((1.9, -.9, 1.5), (1, .55, .2), 6, 1.1)

# ---------------------------------------------------------------------------------------------- the family crypt
def graves_crypt():                                                                                 # an open porch: the crate stands between the columns, behind the gate
    r = random.Random(2); S = (.33, .32, .36)
    paint(chunk((4.4, 4.7, .24), (0, 0, .12), bevel=.2), "stone", SLATE); paint(plate([(-1.95, .2), (1.95, .2), (1.95, 2.75), (-1.95, 2.75)], 1.3, .04, -1.25), "stone", tuple(c * .9 for c in S))
    for s in (1, -1):
        paint(chunk((2.7, .42, 2.5), (.15, s * 1.78, 1.45), bevel=.12, seed=s + 1), "stone", S); paint(lathe([(.34, 0), (.34, .16), (.24, .24), (.22, 1.2), (.23, 2.1), (.34, 2.2), (.34, 2.38), (0, 2.38)], 12), "stone", (.40, .39, .42)).location = (1.72, s * 1.72, .22)
        for k in range(4): paint(chunk((.10, .07, .5), (1.72 + .22 * math.cos(k * 1.57 + .8), s * 1.72 + .22 * math.sin(k * 1.57 + .8), .5 + .3 * k), (0, .5, k), bevel=.3, seed=k), "hair", MOSS)
    paint(chunk((.10, 2.9, 2.2), (-.55, 0, 1.3), bevel=.02), "flat", VOID); lit(plate(arc(.42, 0, math.tau * .96, 14, 0, 1.75), .04, 0, -.46), (.10, .42, .10))
    paint(chunk((1.15, 4.5, .42), (1.45, 0, 2.80), bevel=.15), "stone", (.38, .37, .40)); paint(plate([(-2.45, 2.98), (2.45, 2.98), (0, 4.15)], .9, .06, 1.42), "stone", S)
    paint(chunk((2.0, 4.1, .26), (-.95, 0, 2.86), bevel=.15), "stone", SLATE); shingles((1.0, -2.3, 2.95), (-2.0, -2.3, 2.95), (-2.0, 0, 3.75), (1.0, 0, 3.75), 3, 5, .12, (SLATE, (.23, .22, .30), (.16, .15, .21)), seed=3); shingles((-2.0, 2.3, 2.95), (1.0, 2.3, 2.95), (1.0, 0, 3.75), (-2.0, 0, 3.75), 3, 5, .12, (SLATE, (.23, .22, .30), (.16, .15, .21)), seed=9)
    skull((1.75, 0, 3.12), .36, 0, 0, SLIME); letters("THE STIFFS", .52, (2.05, 0, 2.80), (.09, .07, .12)); 
    for s in (1, -1): paint(blob(.24, (1.55, s * 2.05, 3.24), n=2, seed=s), "stone", S); paint(spike((1.55, s * 2.05, 3.4), (0, 0, 1), .45, .12), "stone", S)
    b = names(); paint(chunk((.70, 1.5, .05), (0, 0, .025), bevel=.3), "fur", (.36, .22, .10)); o = letters("GO AWAY", .27, (0, 0, 0), (.10, .05, .03), .02); move([o], (0, 0, .055), (0, -math.pi / 2, 0)); move(fresh(b), (2.85, 0, 0))      # the doormat
    for s in (1, -1): paint(lathe([(0, 0), (.24, 0), (.20, .5), (.32, .66), (.26, .70), (0, .62)], 10), "stone", STONE).location = (2.45, s * 2.0, 0); lit(blob(.17, (2.45, s * 2.0, .82), (.8, .8, 1.5), n=2, wonk=.2), SLIME)
    for z, y in ((3.0, -1.2), (2.98, 1.6), (.24, 2.2)): paint(blob(.22, (1.7 if z > 1 else 1.9, y, z), (1, 1.5, .5), n=2, wonk=.25), "fur", MOSS)
    solid((1.4, 4.1, 3.5), (-1.25, 0, 1.75)); [solid((3.3, .5, 3), (.35, s * 1.80, 1.5)) for s in (1, -1)]; lamp((2.7, 0, 1.9), (.35, 1, .30), 7, 1.1)
def graves_gate():                                                                                  # one wing of the crypt's gate: hinge at the origin, 1.45 wide along +Y
    for z in (.18, 1.15, 2.15): paint(chunk((.08, 1.40, .10), (0, .72, z), bevel=.2), "metal", IRON)
    for k in range(6): y = .08 + k * .26; paint(tube([(0, y, .06), (0, y, 2.32)], [.036, .036], 6), "metal", IRON); paint(spike((0, y, 2.30), (0, 0, 1), .20, .06, n=5, rings=3), "metal", IRON)
    paint(ring(.20, .035, (0, .72, 1.66), (0, math.pi / 2, 0), 14, 5), "metal", IRON); b = names(); skull((0, 0, 0), .17, 0, 0, SLIME); move(fresh(b), (.02, .72, 1.50))

# ---------------------------------------------------------------------------------------------- the way in
def graves_arch():
    for s in (1, -1):
        for k, (z, h, w) in enumerate(((.22, .44, 1.0), (.80, .72, .78), (1.50, .70, .74), (2.18, .66, .78))): paint(chunk((w, w, h), (0, s * 2.75, z), (0, 0, s * .04 * k), bevel=.1, wonk=.05, seed=k + s), "stone", STONE if k % 2 else (.33, .32, .36), stains=.3)
        paint(chunk((1.05, 1.05, .24), (0, s * 2.75, 2.62), bevel=.2), "stone", SLATE); pumpkin((0, s * 2.75, 2.72), .46, True, 0, .82, seed=s); solid((.9, .9, 3), (0, s * 2.75, 1.5)); paint(blob(.3, (.2, s * 2.75, 1.86), (1.3, 1.2, .35), n=2, wonk=.3, seed=s), "fur", MOSS)
    n = 16; P = lambda r, a: Vector((0, 2.42 * r * math.cos(a), 2.55 + 1.75 * r * math.sin(a)))
    for r_, w in ((1.02, .075), (.70, .06)): pts = [P(r_, math.pi * (i / n)) for i in range(n + 1)]; paint(tube(pts, [w] * len(pts), 6), "metal", IRON)
    for i in range(1, n): a = math.pi * i / n; paint(tube([P(.70, a), P(1.02, a)], [.022, .022], 4), "metal", IRON); paint(spike(P(1.03, a), P(1, a) - Vector((0, 0, 2.55)), .24, .05, n=5, rings=3), "metal", IRON)
    word = "REST IN PIECES"; crooked = random.Random(6)
    for i, ch in enumerate(word):
        if ch == " ": continue
        a = math.pi * (.5 - (i - 6.5) * .0635); c = P(.855, a); o = letters(ch, .60, (0, 0, 0), glow=SLIME, depth=.10); k = crooked.uniform(-.22, .22) if i > 7 else 0
        o.matrix_world = Matrix.Translation(c + Vector((.10, 0, -.07 if i == 12 else 0))) @ Matrix.Rotation(-(math.pi / 2 - a) * .8 + k, 4, "X") @ o.matrix_world
    paint(ring(.28, .05, (0, 0, 4.72), (0, math.pi / 2, 0), 14, 5), "metal", IRON); b = names(); skull((0, 0, 0), .25, 0, 0, FIRE); move(fresh(b), (.0, 0, 4.50)); lamp((1.2, 0, 3.0), (.4, 1, .35), 7, 1)
def graves_fence():                                                                                 # 2 units of crooked iron fence along Y
    r = random.Random(4)
    for z in (.28, .92): paint(tube([(0, -1.0, z), (r.uniform(-.03, .03), 0, z + r.uniform(-.05, .04)), (0, 1.0, z)], [.040] * 3, 5), "metal", IRON)
    for i in range(6): y = -.84 + i * .335; h = 1.22 + .10 * (i % 2); b = (r.uniform(-.10, .12), r.uniform(-.07, .07)); paint(tube([(0, y, 0), (b[0] * .3, y + b[1] * .3, .6), (b[0], y + b[1], h)], [.036] * 3, 5), "metal", IRON); paint(spike((b[0], y + b[1], h - .02), (b[0] * .5, b[1] * .5, 1), .22, .068, n=5, rings=3), "metal", (.17, .16, .21))
    solid((.22, 2.0, 1.2), (0, 0, .6))
def graves_post():
    paint(chunk((.52, .52, 1.25), (0, 0, .62), bevel=.1, wonk=.06), "stone", STONE, stains=.3); paint(chunk((.68, .68, .18), (0, 0, 1.30), bevel=.2), "stone", SLATE); b = names(); skull((0, 0, 1.38), .22, .15); solid((.55, .55, 1.5), (0, 0, .75))
def graves_lamp():                                                                                  # a crooked lamp post with a green flame
    p = [(0, 0, 0), (.04, .03, .8), (-.02, -.05, 1.6), (.05, .0, 2.25), (.24, .02, 2.55), (.48, .02, 2.52), (.56, .02, 2.40)]; paint(tube(p, [.11, .075, .065, .06, .055, .05, .045], 7), "metal", IRON); paint(lathe([(0, 0), (.26, 0), (.22, .12), (.12, .22), (0, .23)], 9), "stone", SLATE)
    paint(ring(.12, .03, (.10, .0, 2.02), (math.pi / 2, 0, 0), 10, 5), "metal", IRON); lantern((.57, .02, 1.88), SLIME, 1.25); solid((.3, .3, 2.4), (0, 0, 1.2), 45); lamp((.62, .02, 2.0), (.40, 1, .30), 6.5, .9)
def graves_lamp2():                                                                                 # the same post for orange light
    p = [(0, 0, 0), (-.04, .04, .8), (.03, -.03, 1.6), (.0, .04, 2.3)]; paint(tube(p, [.12, .08, .07, .07], 7), "wood", DARKW); paint(tube([(0, .03, 2.1), (.42, .02, 2.2)], [.05, .04], 6), "wood", DARKW); paint(tube([(0, .03, 1.7), (.28, .02, 2.14)], [.035, .035], 5), "wood", DARKW); lantern((.42, .02, 1.68), FIRE, 1.25); mound((.36, .36, .16), seed=3); solid((.3, .3, 2.4), (0, 0, 1.2), 45); lamp((.60, .02, 1.8), (1, .50, .16), 6.5, .9)

# ---------------------------------------------------------------------------------------------- the residents
def headstone(rows, shape="round", w=.62, h=1.35, t=.26, tilt=.16, lean=0, col=STONE, extra=None, seed=0, top=None, rgb=INK):
    """A chunky stone, a little crooked, with a mound of earth in front. rows = [(text, size)]"""
    b = names()
    if shape == "round": o = [(-w, 0), (w, 0)] + arc(w, 0, math.pi, 10, 0, h - w * .8, .8)
    elif shape == "shoulder": o = [(-w, 0), (w, 0), (w, h - .42), (w * .74, h - .36)] + arc(w * .70, .1, math.pi - .1, 8, 0, h - .36, .55) + [(-w * .74, h - .36), (-w, h - .42)]
    elif shape == "gothic": o = [(-w, 0), (w, 0), (w, h - w)] + [(w * (1 - k ** 1.7), h - w + w * math.sin(k * math.pi / 2) * 1.05) for k in (.3, .6, .85)] + [(0, h + .1)] + [(-w * (1 - k ** 1.7), h - w + w * math.sin(k * math.pi / 2) * 1.05) for k in (.85, .6, .3)] + [(-w, h - w)]
    elif shape == "broken": o = [(-w, 0), (w, 0), (w, h * .72), (w * .55, h * .80), (w * .40, h * .74), (w * .10, h * .95), (-w * .25, h * .90), (-w * .45, h * 1.02), (-w, h * .98)]
    else: o = [(-w, 0), (w, 0), (w * .97, h), (-w * .97, h)]
    paint(plate(o, t, .05), "stone", col, stains=.35); lines(rows, t / 2 + .012, (top or h - .22), rgb=rgb)
    if extra: extra(t / 2)
    move(fresh(b), (0, 0, .10), (lean, -tilt, 0)); paint(chunk((t + .26, w * 2 + .26, .20), (0, 0, .08), (0, 0, .03), bevel=.25, seed=seed), "stone", SLATE)
    q = random.Random(seed); paint(blob(.2, (t * .4, -w * .92, h * .10), (.7, .8, .7), n=2, wonk=.3, seed=seed), "fur", MOSS) if seed % 2 else None
    for s in (1, -1): tuft((t * .8 + .1, s * (w + .02), 0), MOSS, seed=seed + s)
    solid((max(.5, w * 1.15), max(.5, w * 1.15), 1.2), (0, 0, .6), 45)
def dirtbed(L=1.5, w=.55, seed=0): mound((L * .5, w, .20), (.45 + L * .5, 0, 0), seed=seed, n=3)
def graves_t_sick(): headstone([("I TOLD", .30), ("YOU I WAS", .235), ("SICK", .42)], "round", .74, 1.62, top=1.36, lean=.05, seed=1); dirtbed(seed=1)
def graves_t_brb(): headstone([("BRB", .66)], "shoulder", .82, 1.35, top=1.06, lean=-.07, seed=2, col=(.27, .29, .33)); dirtbed(1.3, .6, 2)
def graves_t_star():
    def stars(x):
        for k in range(5): c = (-.46 + k * .23, 1.20); q = [(c[0] + (.105 if i % 2 == 0 else .048) * math.sin(i * math.pi / 5), c[1] + (.105 if i % 2 == 0 else .048) * math.cos(i * math.pi / 5)) for i in range(10)]; p = plate(q[::-1], .05, 0, x + .02); lit(p, (.60, .32, .02)) if k == 0 else paint(p, "flat", (.17, .16, .20))
    headstone([("WOULD NOT", .235), ("DIE AGAIN", .245)], "flat", .76, 1.42, top=.98, lean=.04, seed=3, extra=stars, tilt=.26); dirtbed(1.3, .6, 3)
def graves_t_barry(): headstone([("BARRY", .36), ("D. ALIVE", .29), ("oops", .26)], "gothic", .74, 1.62, top=1.22, lean=-.04, seed=4, col=(.31, .30, .34)); dirtbed(1.5, .6, 4); armup(1.15, 0)
def armup(x, y, s=1):
    """Somebody who was not finished: an arm out of the earth."""
    b = names(); G = SKIN.green; paint(tube([(0, 0, -.1), (.02, 0, .22), (.0, .02, .46)], [.10, .085, .075], 8), "skin", G, moles=2); paint(tube([(0, 0, .06), (.01, 0, .20)], [.125, .115], 8), "cloth", CLOTH.brown); paint(chunk((.15, .20, .18), (0, .02, .56), bevel=.3), "skin", G)
    for k in range(4): paint(tube([(0, -.075 + k * .062, .62), (.03, -.10 + k * .078, .76), (.09, -.11 + k * .085, .84)], [.036, .034, .026], 6), "skin", G)
    paint(tube([(.02, .11, .54), (.06, .20, .62), (.08, .20, .72)], [.036, .034, .026], 6), "skin", G); move(fresh(b), (x, y, .12), (.12, .1, .3), s)
def graves_t_alb(): headstone([("AL B.", .38), ("BACK", .46)], "round", .74, 1.40, top=1.14, lean=.09, seed=5, col=(.25, .29, .27)); dirtbed(1.4, .6, 5)
def graves_t_dawn(): headstone([("DAWN", .40), ("O. DEAD", .32)], "gothic", .76, 1.48, top=1.12, lean=-.05, seed=6, col=(.32, .28, .33)); [paint(blob(.09, (.55 + .1 * k, -.2 + .14 * (k % 3), .16), n=1, seed=k), "gel", ((.46, .10, .28), (.52, .46, .36), (.40, .12, .10))[k % 3]) for k in range(6)]
def graves_t_diet(): headstone([("R.I.P.", .40), ("MY DIET", .30)], "shoulder", .78, 1.42, top=1.10, lean=.03, seed=7); b = names(); paint(ring(.17, .085, (0, 0, .085), n=16, m=8), "bone", (.44, .27, .12)); paint(ring(.17, .075, (0, 0, .115), n=16, m=6), "gel", (.48, .20, .34)); move(fresh(b), (.62, .1, .0), (0, .15, 0), 1.3)
def graves_t_eyes(): headstone([("JUST", .28), ("RESTING", .29), ("MY EYES", .29)], "flat", .80, 1.22, top=1.06, lean=-.03, seed=8, tilt=.42, col=(.28, .27, .33)); dirtbed(1.2, .6, 8)
def graves_t_fish(): 
    headstone([("GONE", .36), ("FISHING", .33)], "round", .78, 1.38, top=1.04, lean=.06, seed=9, col=(.24, .30, .29)); paint(tube([(-.05, .85, 0), (.05, .80, 1.0), (.35, .70, 1.75)], [.045, .035, .018], 6), "wood", PLANK); paint(tube([(.35, .70, 1.75), (.62, .66, 1.2), (.66, .66, .62)], [.010] * 3, 4), "flat", (.4, .4, .4)); bone((.60, .56, .52), (.70, .76, .52), .035)
def graves_t_kite(): headstone([("BEN:", .30), ("HOLD MY", .28), ("KITE", .38)], "broken", .74, 1.50, top=1.22, lean=-.08, seed=10, col=(.26, .25, .30)); b = names(); paint(plate([(0, -.42), (.30, .05), (0, .36), (-.30, .05)], .04, .01), "cloth", (.42, .12, .10), stains=.6); move(fresh(b), (.42, .62, .40), (.5, -.6, .2))
def graves_cross():                                                                                 # small nameless ones, three together
    for k, (x, y, a, s) in enumerate(((0, -.62, .16, 1), (.30, .10, -.10, .85), (-.12, .74, .22, 1.1))): b = names(); paint(chunk((.16, .20, 1.05), (0, 0, .52), bevel=.2, seed=k), "wood" if k == 1 else "stone", PLANK if k == 1 else STONE, stains=.3); paint(chunk((.16, .66, .19), (0, 0, .74), (.04, 0, 0), bevel=.2, seed=k + 5), "wood" if k == 1 else "stone", PLANK if k == 1 else STONE); move(fresh(b), (x, y, 0), (a, -.08, .1 * k), s); mound((.42, .24, .12), (x + .35, y, 0), seed=k)
    solid((.45, .45, 1), (0, -.62, .5), 45); solid((.4, .4, 1), (-.1, .74, .5), 45)

# ---------------------------------------------------------------------------------------------- traps and wonders
def graves_pit():                                                                                   # an open grave, 2.3 x 1.25 inside: long side along X. The bottom is black
    a, b = 1.15, .62; V, F, n = [], [], 28; q = random.Random(5)
    def oval(rx, ry, z, j=0): return [Vector((rx * (abs(math.cos(t)) ** .45) * (1 if math.cos(t) > 0 else -1) * (1 + q.uniform(-j, j)), ry * (abs(math.sin(t)) ** .45) * (1 if math.sin(t) > 0 else -1) * (1 + q.uniform(-j, j)), z)) for t in (i * math.tau / n for i in range(n))]
    rows = [oval(a + .52, b + .50, -.01, .06), oval(a + .34, b + .33, .13, .05), oval(a + .14, b + .14, .21, .03), oval(a, b, .16, .01)]
    for r_ in rows: V += r_
    for k in range(3): F += [(k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i) for i in range(n)]
    paint(mesh(V, F), "fur", DIRT)
    inner = oval(a, b, .16) + oval(a * .97, b * .95, .03); paint(mesh(inner, [(i, (i + 1) % n, (i + 1) % n + n, i + n) for i in range(n)]), "flat", (.075, .045, .040)); paint(mesh([p for p in oval(a * .975, b * .955, .035)], [tuple(range(n))]), "flat", (.006, .005, .010))
    mound((.62, .48, .52), (-.55, b + .72, 0), seed=7); mound((.44, .36, .34), (.35, b + .66, 0), seed=9)
    for s in (1, -1): paint(tube([(-.98, s * .17, .02), (-1.28, s * .19, .50)], [.045, .045], 6), "wood", (.36, .24, .13))            # a ladder sticks out
    for z in (.18, .40): k = (z - .02) / .48; paint(tube([(-.98 - .30 * k, -.22, z), (-.98 - .30 * k, .22, z)], [.034, .034], 5), "wood", (.36, .24, .13))
    b2 = names(); paint(tube([(0, 0, 0), (0, 0, .95)], [.034, .032], 6), "wood", PLANK); paint(chunk((.06, .20, .06), (0, 0, .96), bevel=.3), "wood", PLANK); paint(plate([(-.13, .02), (-.13, -.28), (.13, -.28), (.13, .02)], .05, .015), "metal", (.36, .38, .40)); move(fresh(b2), (-.5, b + .74, .58), (.25, .3, .4))
def graves_pitglow():                                                                               # lies in the grave and glows while it is hungry
    lit(mesh([(1.10 * (abs(math.cos(t)) ** .45) * (1 if math.cos(t) > 0 else -1), .58 * (abs(math.sin(t)) ** .45) * (1 if math.sin(t) > 0 else -1), .055) for t in (i * math.tau / 28 for i in range(28))] + [(.80 * (abs(math.cos(t)) ** .6) * (1 if math.cos(t) > 0 else -1), .34 * (abs(math.sin(t)) ** .6) * (1 if math.sin(t) > 0 else -1), .045) for t in (i * math.tau / 28 for i in range(28))], [(i, (i + 1) % 28, (i + 1) % 28 + 28, i + 28) for i in range(28)]), (.10, .70, .12))
def graves_statue():                                                                                # an angel that does not trust you. The head is a piece of its own
    S = (.38, .38, .42); paint(chunk((1.5, 1.5, .34), (0, 0, .17), bevel=.2), "stone", SLATE); paint(chunk((1.15, 1.15, .62), (0, 0, .62), bevel=.12), "stone", STONE, stains=.4); paint(chunk((1.3, 1.3, .16), (0, 0, .98), bevel=.25), "stone", SLATE); letters("DON'T", .27, (.60, 0, .74), INK); letters("BLINK", .27, (.60, 0, .50), INK)
    paint(lathe([(.46, 0), (.50, .10), (.40, .5), (.30, .95), (.33, 1.22), (.30, 1.40), (.13, 1.52), (.11, 1.60), (0, 1.60)], 14), "stone", S).location = (0, 0, 1.05)
    for k in range(9): a = k * math.tau / 9; paint(tube([(.47 * math.cos(a), .47 * math.sin(a), 1.08), (.38 * math.cos(a), .38 * math.sin(a), 1.6), (.29 * math.cos(a), .29 * math.sin(a), 2.05)], [.07, .05, .03], 5), "stone", S)
    for s in (1, -1):
        paint(tube([(0, s * .27, 2.38), (.16, s * .40, 2.10), (.36, s * .16, 2.14), (.40, s * .04, 2.28)], [.12, .11, .09, .07], 7), "stone", S)
        for k in range(5): p = Vector((-.20, s * .16, 2.36 - k * .06)); q = Vector((-.48 - .02 * k, s * (.95 - .13 * k), 2.92 - .42 * k)); paint(tube([p, p.lerp(q, .5) + Vector((-.10, 0, .16)), q], [.12, .13, .03], 6), "stone", (.42, .42, .46))
    paint(blob(.09, (.42, 0, 2.30), n=1), "stone", S); solid((1.4, 1.4, 2.5), (0, 0, 1.2)); solid((1.4, 1.4, 2.5), (0, 0, 1.2), 45)
def graves_statuehead():                                                                            # neck at the origin
    S = (.40, .40, .44); paint(blob(.36, (.02, 0, .34), (.98, .92, 1.0), n=3, wonk=.03), "stone", S); paint(blob(.40, (-.06, 0, .44), (.95, 1.02, .86), n=3, wonk=.10, seed=3), "stone", (.33, .33, .38))
    for s in (1, -1): paint(blob(.085, (.335, s * .14, .36), (.5, 1.1, .8), n=2, wonk=0), "flat", INK); paint(tube([(.36, s * .05, .45), (.37, s * .15, .48), (.31, s * .25, .43)], [.025, .035, .02], 5), "stone", S)
    paint(blob(.055, (.385, 0, .27), (.8, .8, 1.3), n=1), "stone", S); paint(tube([(.345, -.08, .16), (.365, 0, .15), (.345, .08, .16)], [.02, .028, .02], 5), "flat", (.12, .11, .14)); paint(ring(.28, .035, (-.05, 0, .92), (0, .12, 0), 18, 6), "gold", (.46, .34, .14))
def graves_statueeyes():
    for s in (1, -1): lit(blob(.062, (.375, s * .14, .36), (.5, 1.1, .8), n=2, wonk=0), BLOODY)
def graves_rod():                                                                                   # Ben Franklin's grave: a lightning rod with copper coils
    paint(chunk((1.5, 1.5, .40), (0, 0, .2), bevel=.15), "stone", SLATE); paint(chunk((1.05, 1.05, .50), (0, 0, .62), bevel=.12), "stone", STONE)
    for k in range(4): a = k * math.pi / 2 + math.pi / 4; paint(tube([(.58 * math.cos(a), .58 * math.sin(a), .8), (.10 * math.cos(a), .10 * math.sin(a), 2.5)], [.055, .045], 6), "metal", IRON)
    for z, s in ((1.35, .42), (1.9, .27)): paint(ring(s, .035, (0, 0, z), n=4, m=5), "metal", IRON)
    paint(tube([(0, 0, .8), (0, 0, 4.3)], [.06, .05], 7), "metal", COPPER)
    for z, s in ((2.55, .30), (2.80, .26), (3.05, .22), (3.30, .18), (3.55, .14)): paint(ring(s, .055, (0, 0, z), n=16, m=6), "gold", COPPER)
    paint(blob(.20, (0, 0, 4.3), n=2, wonk=0), "gold", COPPER); paint(spike((0, 0, 4.45), (0, 0, 1), .55, .05), "metal", IRON); solid((1.3, 1.3, 2.5), (0, 0, 1.2), 45); lit(chunk((.05, .5, .26), (.55, 0, .64), bevel=.05), (.03, .16, .50)); letters("ZAP", .21, (.585, 0, .64), INK)
def graves_rodglow():
    lit(blob(.24, (0, 0, 4.3), n=2, wonk=0), (.35, .75, 1.6)); [lit(ring(s + .02, .030, (0, 0, z), n=16, m=5), (.25, .60, 1.4)) for z, s in ((2.67, .30), (2.92, .26), (3.17, .22), (3.42, .18))]
def graves_bolt():                                                                                  # one stroke of lightning, 14 high, foot at the origin
    q = random.Random(3); p, w = Vector((0, 0, 0)), .16; pts = [p]
    for k in range(11): p = p + Vector((q.uniform(-.55, .55), q.uniform(-.75, .75), 1.28)); pts.append(p)
    lit(tube(pts, [.05] + [.15 + .02 * (k % 2) for k in range(10)] + [.10], 5), (.9, 1.5, 3))
    for k in (3, 6, 8): a = pts[k]; e = [a, a + Vector((q.uniform(-.5, .5), q.choice((-1, 1)) * .8, -.7)), a + Vector((q.uniform(-.6, .6), q.choice((-1, 1)) * 1.5, -1.7))]; lit(tube(e, [.09, .06, .02], 4), (.9, 1.5, 3))
def graves_ring():                                                                                  # a thin ring on the ground, radius 1: marks danger. Scaled by the game
    lit(mesh([(r * math.cos(i * math.tau / 40), r * math.sin(i * math.tau / 40), .0) for r in (1, .955) for i in range(40)], [(i, (i + 1) % 40, (i + 1) % 40 + 40, i + 40) for i in range(40)]), (.35, .75, 1.6))
def graves_organ():                                                                                 # plays by itself, badly
    W = (.30, .14, .14); paint(chunk((1.5, 3.3, .22), (.1, 0, .11), bevel=.2), "stone", SLATE); paint(chunk((.9, 2.7, 1.25), (-.2, 0, .82), bevel=.08), "wood", W); paint(chunk((1.05, 2.9, .14), (-.2, 0, 1.48), bevel=.2), "wood", DARKW)
    for i in range(9): k = abs(i - 4); h = 2.7 - k * .30 + (.2 if i % 2 else 0); r_ = .125 + .012 * (4 - k); y = (i - 4) * .30; paint(lathe([(.03, 0), (r_ * .8, .25), (r_, .42), (r_, h), (r_ * 1.18, h + .03), (r_ * 1.18, h + .10), (r_ * .8, h + .10), (r_ * .8, h - .1), (0, h - .1)], 10), "gold", (.42, .33, .22) if i % 2 else (.36, .30, .26)).location = (-.22, y, 1.5); paint(chunk((.06, r_ * 1.1, .14), (-.22 + r_, y, 2.02), bevel=.2, seed=i), "flat", INK)
    for z, x in ((1.02, .40), (1.20, .30)): paint(chunk((.34, 1.7, .08), (x, 0, z), bevel=.15), "bone", (.56, .52, .42)); [paint(chunk((.20, .06, .06), (x - .05, -.72 + k * .16, z + .05), bevel=.15, seed=k), "flat", INK) for k in range(10) if k % 7 not in (2, 6)]
    for s in (1, -1): candle((.12, s * 1.12, 1.55), .24, .065); candle((-.05, s * 1.28, 1.55), .16, .06); skull((.08, s * .92, 1.55), .16, s * .2, 0, VIOLET)
    paint(chunk((.42, 1.2, .12), (1.18, 0, .52), bevel=.3), "leather", (.34, .10, .16)); [paint(chunk((.10, .10, .42), (1.18 + x, y, .28), bevel=.2), "wood", DARKW) for x in (.12, -.12) for y in (.5, -.5)]; solid((1.3, 3.0, 2.5), (0, 0, 1.2)); solid((.5, 1.2, .8), (1.18, 0, .4)); lamp((1.2, 0, 2.0), (.65, .35, 1), 6.5, 1.1)
def graves_hearse():                                                                                # 5.4 long, drives towards +X, nobody at the wheel
    K, TR, CH = (.115, .10, .15), (.28, .12, .36), STUFF.steel
    def side(o, w, bevel=.07): p = plate([(-a, b) for a, b in o][::-1], w, bevel); p.matrix_world = Matrix.Rotation(math.pi / 2, 4, "Z"); return p
    paint(side([(-2.65, .34), (2.62, .34), (2.70, .62), (2.62, .92), (2.2, 1.02), (.95, 1.06), (-2.60, 1.10), (-2.72, .80)], 1.56, .10), "metal", K)                                  # lower body
    paint(side([(1.02, 1.04), (.52, 1.52), (.20, 1.62), (-1.2, 1.68), (-2.30, 1.58), (-2.55, 1.30), (-2.60, 1.04)], 1.40, .12), "metal", K)                                          # long roof
    paint(side([(-.30, 1.12), (-.30, 1.50), (-2.10, 1.48), (-2.28, 1.14)], 1.44, .02), "silk", TR); paint(side([(.80, 1.10), (.45, 1.46), (-.12, 1.50), (-.12, 1.12)], 1.44, .02), "flat", (.10, .17, .22)); paint(chunk((.07, 1.22, .56), (.80, 0, 1.30), (0, -.82, 0), bevel=.1), "flat", (.12, .20, .26)); paint(chunk((.07, 1.10, .36), (-2.47, 0, 1.36), (0, .55, 0), bevel=.1), "flat", (.12, .20, .26))
    for s in (1, -1):
        for x in (1.72, -1.62):
            paint(ring(.30, .13, (x, s * .74, .40), (math.pi / 2, 0, 0), 16, 8), "leather", INK); paint(lathe([(0, .06), (.12, .055), (.20, .03), (.20, -.04), (0, -.05)], 12), "silver", CH).matrix_world = Matrix.Translation((x, s * .84, .40)) @ Matrix.Rotation(-s * math.pi / 2, 4, "X")
            f = [(x + .50 * math.cos(a), s * (.74 + .05 * math.sin(a)), .42 + .50 * math.sin(a)) for a in [math.pi * (-.06 + 1.12 * k / 10) for k in range(11)]]; paint(tube(f, [.06, .10, .13, .15, .15, .15, .15, .15, .14, .11, .06], 8), "metal", K)
        paint(tube([(2.1, s * .62, .78), (2.5, s * .62, .80), (2.72, s * .62, .80)], [.10, .20, .21], 12), "metal", K); lit(blob(.165, (2.74, s * .62, .80), (.55, 1, 1), n=2, wonk=0), (.95, .62, .22)); paint(ring(.185, .042, (2.75, s * .62, .80), (0, math.pi / 2, 0), 14, 6), "silver", CH)
        fin = [(-2.9, 1.42), (-2.62, 1.36), (-1.7, 1.08), (-1.7, .98), (-2.75, .98)]; p = side(fin, .12, .03); p.location.y = s * .76; paint(p, "metal", K); lit(blob(.075, (-2.82, s * .76, 1.18), (.7, 1, 1.5), n=2, wonk=0), BLOODY)
        paint(tube([(-1.9, s * .84, 1.03), (.6, s * .82, 1.01), (2.3, s * .80, .95)], [.032] * 3, 5), "silver", CH)
        paint(tube([(-1.92, s * .745, 1.22), (-1.72, s * .755, 1.36), (-1.40, s * .755, 1.26), (-1.05, s * .755, 1.34), (-.72, s * .755, 1.24), (-.52, s * .745, 1.38)], [.02, .034, .034, .034, .034, .02], 6), "silver", (.52, .52, .56))
        paint(tube([(-2.2, s * .60, 1.55), (-2.2, s * .60, 2.05)], [.022, .022], 5), "silver", CH); paint(mesh([(-2.2, s * .60, 2.05), (-2.2, s * .60, 1.76), (-2.72, s * .60, 1.88), (-2.2, s * .62, 2.05), (-2.2, s * .62, 1.76), (-2.72, s * .62, 1.88)], [(0, 1, 2), (5, 4, 3), (0, 3, 4, 1), (1, 4, 5, 2), (2, 5, 3, 0)]), "cloth", TR)
    paint(chunk((.14, .86, .36), (2.68, 0, .70), bevel=.15), "silver", CH); [paint(chunk((.06, .045, .29), (2.75, -.33 + k * .11, .70), bevel=.1, seed=k), "flat", INK) for k in range(7)]; paint(chunk((.18, 1.80, .15), (2.80, 0, .40), bevel=.3), "silver", CH); paint(chunk((.18, 1.80, .15), (-2.80, 0, .46), bevel=.3), "silver", CH)
    b = names(); skull((0, 0, 0), .15, 0, 0, SLIME); move(fresh(b), (2.30, 0, .98)); b = names(); coffin((0, 0, 0), .84, 2.05, .38, (.36, .18, .10)); move(fresh(b), (0, 0, 0), (0, -math.pi / 2, 0)); move(fresh(b), (.18, 0, 1.92))
    for x in (-1.6, -.1): paint(tube([(x, -.62, 1.62), (x, -.46, 1.74), (x, .46, 1.74), (x, .62, 1.62)], [.035] * 4, 5), "silver", CH)
def graves_beam():                                                                                  # the light in front of the hearse, on the road
    for s in (1, -1): lit(mesh([(.0, s * .56 - .16, .02), (.0, s * .56 + .16, .02), (4.6, s * .9 + .75, .02), (4.6, s * .9 - .75, .02)], [(0, 1, 2, 3)]), (.32, .24, .10))
def graves_xing():                                                                                  # hearse crossing: two lamps blink before it comes
    paint(tube([(0, 0, 0), (0, 0, 2.5)], [.075, .07], 8), "wood", (.50, .48, .44)); [paint(tube([(0, 0, z), (0, 0, z + .3)], [.082, .080], 8), "wood", (.40, .08, .07)) for z in (.5, 1.1)]
    for s in (1, -1): paint(chunk((.07, 1.75, .30), (.06, 0, 2.42), (s * .62, 0, 0), bevel=.1, seed=s + 2), "wood", (.55, .52, .46))
    letters("HEARSE", .27, (.11, 0, 2.42), (.30, .04, .04)).rotation_euler = (math.pi / 2, -.62, math.pi / 2); paint(chunk((.09, .95, .32), (.05, 0, 1.68), bevel=.15), "wood", INK); paint(chunk((.10, 1.0, .30), (.05, 0, 1.28), bevel=.15), "wood", (.50, .38, .10)); letters("DEAD SLOW", .17, (.115, 0, 1.28), INK); paint(lathe([(0, 0), (.30, 0), (.24, .16), (0, .2)], 10), "stone", SLATE); solid((.25, .25, 2), (0, 0, 1), 45)
def graves_xlampa(): lit(blob(.13, (.11, -.27, 1.68), (.6, 1, 1), n=2, wonk=0), (1.1, .03, .015))
def graves_xlampb(): lit(blob(.13, (.11, .27, 1.68), (.6, 1, 1), n=2, wonk=0), (1.1, .03, .015))

# ---------------------------------------------------------------------------------------------- the swamp
SWAMP = [(6.9, .4), (6.7, 4.6), (6.6, 8.1), (4.2, 9.3), (.6, 9.5), (-2.4, 9.3), (-5.6, 8.8), (-6.9, 6.6), (-6.9, 2.6), (-7.1, -1.6), (-6.6, -5.2), (-6.3, -8.4), (-3.2, -9.3), (.4, -9.5), (3.6, -9.2), (6.5, -8.2), (7.1, -4.0)]     # x up, y right
def shore(k, z, n=72, jig=0, seed=0):
    """A smooth closed line through SWAMP, scaled by k."""
    m = len(SWAMP); out = []; q = random.Random(seed)
    for i in range(n):
        t = i * m / n; j = int(t); f = t - j; p = [Vector(SWAMP[(j + d) % m]) for d in (-1, 0, 1, 2)]
        c = .5 * (2 * p[1] + (p[2] - p[0]) * f + (2 * p[0] - 5 * p[1] + 4 * p[2] - p[3]) * f * f + (3 * p[1] - p[0] - 3 * p[2] + p[3]) * f ** 3); j_ = 1 + q.uniform(-jig, jig); L = c.length; c = c * ((L + k) / L) * j_; out.append(Vector((c.x, c.y, z)))
    return out
def graves_swamp():                                                                                 # green water about 14 x 19; its surface is .19 above the ground tiles below
    n = 72; w = .19; V = [Vector((0, 0, w))]; F = []; R = 9
    edge = shore(.15, w, n)
    for k in range(1, R + 1):
        for i, p in enumerate(edge): q = p * (k / R); V.append(Vector((q.x, q.y, w + .035 * math.sin(q.x * 1.3 + q.y * .7) * math.cos(q.y * 1.1 - q.x * .4) * (k < R))))
    F += [(0, 1 + i, 1 + (i + 1) % n) for i in range(n)]
    for k in range(R - 1): F += [(1 + k * n + i, 1 + (k + 1) * n + i, 1 + (k + 1) * n + (i + 1) % n, 1 + k * n + (i + 1) % n) for i in range(n)]
    o = paint(mesh(V, F), "skin", (.12, .285, .065), moles=0); o.name = "water"
    rows = [shore(-.45, w - .10, n, .008, 1), shore(.05, w + .06, n, .010, 2), shore(.45, w + .09, n, .012, 3), shore(1.05, .125, n, .014, 4)]; V = [p for r_ in rows for p in r_]
    paint(mesh(V, [(k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i) for k in range(3) for i in range(n)]), "fur", (.17, .15, .09))
    q = random.Random(11); mid = shore(.2, w, n)
    for i in range(0, n, 3):
        p = mid[i]
        if q.random() < .75: tuft((p.x, p.y, w), (.20, .30, .09), .26, 6, i, .55)
        if q.random() < .45:                                                                        # cattails
            for k in range(3): c = p + Vector((q.uniform(-.35, .35), q.uniform(-.35, .35), 0)); h = q.uniform(.9, 1.4); paint(tube([c, c + Vector((.05, .04, h))], [.022, .018], 4), "hair", (.22, .30, .10)); paint(tube([c + Vector((.045, .036, h - .30)), c + Vector((.05, .04, h))], [.065, .065], 6), "fur", (.26, .14, .07))
    for k in range(17):                                                                             # lily pads, some with a flower
        a, r_ = q.random() * math.tau, .25 + .62 * q.random() ** .6; c = Vector((6.6 * r_ * math.cos(a), 9 * r_ * math.sin(a), w + .05)); s = q.uniform(.30, .55); m = 11; b = q.random() * 6; o = mesh([(0, 0, .0)] + [(s * math.cos(b + .25 + 5.8 * i / m), s * math.sin(b + .25 + 5.8 * i / m), .035) for i in range(m + 1)] + [(0, 0, -.04)], [(0, i + 1, i + 2) for i in range(m)] + [(m + 2, i + 2, i + 1) for i in range(m)]); o.location = c; paint(o, "hair", (.12, .28, .10))
        if k % 4 == 0: [paint(spike(c + Vector((0, 0, .03)), (math.cos(j * 1.05), math.sin(j * 1.05), .9), .20, .06, n=5, rings=3), "gel", (.50, .20, .36)) for j in range(6)]; lit(blob(.05, c + Vector((0, 0, .12)), n=1), (.8, .5, .1))
    for k in range(15):                                                                             # scum: soft darker and lighter islands, so that it looks like water and not like a lawn
        a, r_ = q.random() * math.tau, .84 * q.random() ** .5; cx, cy = 6.0 * r_ * math.cos(a), 8.3 * r_ * math.sin(a); s = q.uniform(.5, 1.25); m = 30; wob = [q.uniform(.55, 1.2) for _ in range(6)]
        rim = [(cx + s * 1.0 * math.cos(math.tau * i / m) * (wob[i * 6 // m] * .5 + wob[(i * 6 // m + 1) % 6] * .5), cy + s * 1.7 * math.sin(math.tau * i / m) * (wob[i * 6 // m] * .5 + wob[(i * 6 // m + 1) % 6] * .5), w + .046) for i in range(m)]
        paint(mesh([(cx, cy, w + .062)] + rim, [(0, 1 + i, 1 + (i + 1) % m) for i in range(m)]), "skin", (.092, .235, .060) if k % 3 else (.145, .315, .072), moles=0)
    for k in range(26): a, r_ = q.random() * math.tau, .92 * q.random() ** .5; lit(blob(q.uniform(.07, .20), (6.4 * r_ * math.cos(a), 8.8 * r_ * math.sin(a), w + .02), (1, 1, .75), n=2, wonk=0), (.10, .36, .02))          # bubbles
    for k, (x, y, a) in enumerate(((5.3, 3.6, .5), (-3.6, 6.9, 2.2), (-4.4, -6.6, 4.0))):             # half sunk stones and a hand
        b = names(); paint(plate([(-.42, -.3), (.42, -.3)] + arc(.42, 0, math.pi, 8, 0, .45), .22, .05), "stone", MOSSY, stains=.4); move(fresh(b), (x, y, w - .05), (.25, .2, a))
    armup(-1.2, -6.4, 1.25)
    lamp((4.2, -3.2, 1.7), (.35, 1, .15), 10, 1.3); lamp((-1.5, 4.6, 1.6), (.35, 1, .15), 11, 1.5)
def graves_pier():                                                                                  # rotten, 5.6 long along X, over the water
    q = random.Random(9); W = (.29, .22, .17)
    for i in range(13):
        if i in (4, 9): continue
        paint(chunk((.38, 1.7 + q.uniform(-.2, .2), .10), (-2.6 + i * .43, q.uniform(-.06, .06), .36 + q.uniform(-.015, .015)), (q.uniform(-.03, .03), q.uniform(-.03, .03), q.uniform(-.06, .06)), bevel=.2, seed=i), "wood", tuple(c * q.uniform(.85, 1.2) for c in W), stains=.4)
    for s in (1, -1):
        paint(chunk((5.5, .14, .12), (0, s * .62, .27), bevel=.2), "wood", DARKW)
        for x, h in ((-2.5, .95), (-.4, .70), (1.6, 1.05), (2.7, .8)): paint(tube([(x, s * .86, -.05), (x + .03, s * .88, h)], [.11, .095], 8), "wood", DARKW)
    paint(ring(.12, .035, (1.62, .92, .85), (0, 0, 0), 10, 5), "cloth", (.42, .34, .20)); lantern((-2.48, .88, .93), FIRE, 1.1)
    solid((5.5, 1.6, .40), (0, 0, .20))                                                                # you can walk on it
    b = names(); paint(tube([(0, 0, 0), (0, 0, 1.2)], [.05, .05], 6), "wood", DARKW); paint(chunk((.10, 1.5, .78), (.04, 0, 1.45), (.06, 0, 0), bevel=.1), "wood", (.42, .37, .30)); lines([("NO DIVING", .245), ("NO SWIMMING", .195), ("NO SURVIVORS", .18)], .11, 1.78, 1.22, (.34, .04, .04)); move(fresh(b), (-2.75, -1.15, 0), (0, -.1, .1)); solid((.3, .3, 1.5), (-2.75, -1.15, .7), 45); lamp((-2.2, .9, 1.4), (1, .55, .2), 5, .8)

# ---------------------------------------------------------------------------------------------- plants and litter
def graves_tree():                                                                                  # a dead tree that has seen things
    q = random.Random(4); T = [(0, 0, -.1), (.02, .03, .5), (-.05, -.06, 1.2), (.02, .05, 1.9), (-.08, .10, 2.6), (-.16, .02, 3.3)]; paint(tube(T, [.66, .50, .46, .44, .32, .20], 12), "wood", BARK, stains=.3)
    for k in range(6): a = k * 1.05 + .3; paint(tube([(.38 * math.cos(a), .38 * math.sin(a), .35), (.72 * math.cos(a), .72 * math.sin(a), .12), (1.15 * math.cos(a + .15), 1.15 * math.sin(a + .15), -.05)], [.22, .15, .05], 7), "wood", BARK)
    def branch(p, d, L, r_, depth):
        p, d = Vector(p), Vector(d).normalized(); e = p + d * L; m = p.lerp(e, .5) + Vector((q.uniform(-.12, .12), q.uniform(-.12, .12), .12 * L)); paint(tube([p, m, e], [r_, r_ * .72, r_ * .42], 6), "wood", BARK)
        if depth: [branch(p.lerp(e, f), d + Vector((q.uniform(-.7, .7), q.uniform(-.7, .7), q.uniform(-.1, .8))), L * .58, r_ * .5, depth - 1) for f in (.62, 1.0)]
    for d, z, L in (((.1, 1, .55), 2.3, 1.55), ((.15, -1, .75), 2.55, 1.45), ((-.7, .4, 1), 3.1, 1.1), ((.3, .5, 1.2), 3.2, 1.0), ((-.2, -.7, .9), 3.0, 1.0)): branch((-.05, .05, z), d, L, .19, 2)
    for s in (1, -1): paint(blob(.19, (.40, s * .20, 1.72), (.6, 1, 1.15), n=2, wonk=.1), "flat", VOID); lit(blob(.075, (.50, s * .19, 1.70), n=1), FIRE); paint(tube([(.42, s * .04, 1.86), (.47, s * .20, 2.0), (.36, s * .40, 2.02)], [.07, .09, .05], 6), "wood", BARK)
    m = [(-.30, 1.28), (-.12, 1.16), (0, 1.24), (.14, 1.14), (.32, 1.30), (.26, .92), (.10, .80), (-.02, .90), (-.14, .78), (-.28, .94)]; o = plate(m[::-1], .30, .02, .38); paint(o, "flat", VOID); paint(blob(.09, (.50, 0, 1.46), (.8, .8, 1.4), n=1), "wood", BARK)
    [paint(spike((.50, y, z), (0, 0, d), .13, .045, n=5, rings=3), "bone", BONEC) for y, z, d in ((-.18, 1.16, -1), (.18, 1.18, -1), (.02, .90, 1))]
    paint(tube([(.12, 1.42, 3.10), (.14, 1.44, 2.62)], [.018, .018], 4), "leather", INK); lantern((.14, 1.44, 2.08), FIRE, 1.2); solid((.85, .85, 3), (0, 0, 1.5)); solid((.85, .85, 3), (0, 0, 1.5), 45); lamp((.8, .9, 2.0), (1, .5, .16), 6, .8)
def graves_tree2():                                                                                 # a slim one with a crow
    q = random.Random(17); paint(tube([(0, 0, -.1), (.05, -.05, .6), (-.04, .08, 1.4), (.10, .02, 2.2), (.04, .18, 3.0)], [.40, .29, .25, .20, .11], 9), "wood", (.24, .20, .24), stains=.3)
    for k in range(5): a = k * 1.26; paint(tube([(.22 * math.cos(a), .22 * math.sin(a), .25), (.62 * math.cos(a), .62 * math.sin(a), -.03)], [.13, .04], 6), "wood", (.24, .20, .24))
    for d, z, L in (((.0, 1, .5), 1.7, 1.2), ((.2, -1, .45), 2.0, 1.35), ((-.3, .6, 1), 2.7, .9), ((.2, -.4, 1.2), 2.8, .9)):
        p = Vector((.04, .05, z)); e = p + Vector(d).normalized() * L; paint(tube([p, p.lerp(e, .5) + Vector((0, 0, .15)), e], [.12, .09, .05], 6), "wood", (.24, .20, .24))
        for f in (.5, .95): c = p.lerp(e, f); g = c + (Vector(d).normalized() + Vector((q.uniform(-.8, .8), q.uniform(-.8, .8), .5))) * L * .42; paint(tube([c, c.lerp(g, .6) + Vector((0, 0, .06)), g], [.055, .04, .018], 5), "wood", (.24, .20, .24))
    c = Vector((.12, -.86, 2.58)); paint(blob(.17, c + Vector((0, 0, .12)), (1.3, .85, 1), n=2), "fur", (.12, .11, .17)); paint(blob(.12, c + Vector((.17, 0, .30)), n=2), "fur", (.12, .11, .17)); paint(spike(c + Vector((.26, 0, .29)), (1, 0, -.15), .17, .05, n=6, rings=3), "gold", (.46, .30, .09)); [paint(blob(.03, c + Vector((.255, s * .06, .34)), n=1), "eye", EYE.yellow[1], glow=EYE.yellow[0]) for s in (1, -1)]; paint(chunk((.26, .14, .05), c + Vector((-.24, 0, .08)), (0, .3, 0), bevel=.3), "fur", (.12, .11, .17)); solid((.6, .6, 2.5), (0, 0, 1.2), 45)
def graves_giant():                                                                                 # first prize at the fair, before it ate the fair
    pumpkin((0, 0, 0), 1.15, seed=2, squash=.80)
    for k in range(5): a = 1.0 + k * 1.05; p = [(.35 * math.cos(a), .35 * math.sin(a), 1.80), (.9 * math.cos(a), .9 * math.sin(a), 1.75), (1.32 * math.cos(a + .2), 1.32 * math.sin(a + .2), 1.0), (1.45 * math.cos(a + .3), 1.45 * math.sin(a + .3), .12)]; paint(tube(p[:2 + k % 3], [.07, .05, .045, .04][:2 + k % 3], 6), "hair", LEAF); c = Vector(p[1]); paint(mesh([c + Vector((x, y, z)) for x, y, z in ((0, 0, .06), (.34, .10, .0), (.20, .34, .02), (-.12, .36, .0), (-.32, .08, .03), (-.14, -.28, .0), (.2, -.26, .02))], [(0, i, i % 6 + 1) for i in range(1, 7)]), "hair", (.19, .30, .09))
    pumpkin((.75, 1.30, 0), .38, yaw=-.3, seed=5, col=PUMP2); pumpkin((.95, -1.25, 0), .30, yaw=.35, seed=7); solid((1.8, 1.8, 1.8), (0, 0, .9)); solid((1.8, 1.8, 1.8), (0, 0, .9), 45); lamp((1.7, 0, .9), (1, .42, .08), 6, 1.2)
def graves_bomb():                                                                                  # the pumpkin that explodes: a barrel in disguise. Fuse on top
    pumpkin((0, 0, 0), .46, seed=1, squash=.86); paint(tube([(.10, .02, .92), (.16, .10, 1.08), (.06, .20, 1.18)], [.028, .024, .022], 5), "cloth", (.46, .40, .28)); lit(blob(.055, (.05, .21, 1.21), n=1), (1.2, .45, .05))
def graves_shell():                                                                                 # a piece of pumpkin, for explosions
    paint(plate([(-.12, -.10), (.10, -.14), (.16, .04), (.02, .15), (-.14, .08)], .06, .015), "gel", PUMP)
def graves_patch():                                                                                 # a few pumpkins on their vines
    for k, (x, y, r_, g) in enumerate(((.1, -.7, .34, 1), (-.35, .15, .44, 0), (.35, .55, .26, 1), (-.2, .95, .22, 0), (.62, -.05, .20, 0))): pumpkin((x, y, 0), r_, bool(g), .3 * (k % 3 - 1), .78, k, col=PUMP if k % 2 else PUMP2)
    paint(tube([(-.6, -1.1, .04), (-.1, -.3, .06), (.0, .4, .05), (-.5, 1.1, .05), (-.2, 1.5, .03)], [.04, .045, .04, .035, .02], 5), "hair", LEAF)
    for k in range(6): c = Vector((-.5 + .22 * k % .7, -1.0 + k * .42, .07)); paint(mesh([c + Vector((x * .8, y * .8, z)) for x, y, z in ((0, 0, .10), (.30, .08, .0), (.16, .30, .03), (-.12, .30, .0), (-.28, .05, .03), (-.12, -.26, .0), (.18, -.22, .02))], [(0, i, i % 6 + 1) for i in range(1, 7)]), "hair", (.19, .30, .09))
    solid((.8, 1.1, .5), (-.2, -.1, .25))
def graves_sign():                                                                                  # the letter board in front of the chapel
    b = names(); [paint(tube([(0, s * 1.05, 0), (0, s * 1.05, .75)], [.09, .08], 7), "stone", SLATE) for s in (1, -1)]; paint(chunk((.26, 2.7, 1.62), (0, 0, 1.45), bevel=.12), "stone", STONE); paint(chunk((.10, 2.34, 1.28), (.12, 0, 1.45), bevel=.06), "flat", (.50, .47, .36)); lines([("DEAD TIRED?", .30), ("WE HAVE", .30), ("BEDS", .42)], .18, 2.03, 1.18, (.07, .05, .09)); paint(plate([(-1.5, 2.26), (1.5, 2.26), (0, 2.75)], .34, .04), "stone", SLATE); move(fresh(b), rot=(0, -.16, 0)); solid((.5, 2.6, 2), (0, 0, 1)); lamp((1.1, 0, 1.8), (1, .8, .5), 4.5, .7)
def graves_path():                                                                                  # flat stones for walking: 5 long along X, 1.7 wide
    q = random.Random(21); x = -2.45
    while x < 2.3:
        w = q.uniform(.42, .66); y = -.85
        while y < .62:
            h = q.uniform(.42, .74); c = Vector((x + w / 2 + q.uniform(-.04, .04), y + h / 2, 0)); m = 7; b = q.random(); y += h + .05
            if q.random() < .10: continue
            P_ = [Vector((c.x + w * .5 * (abs(math.cos(t)) ** .6) * (1 if math.cos(t) > 0 else -1) * q.uniform(.86, 1), c.y + h * .5 * (abs(math.sin(t)) ** .6) * (1 if math.sin(t) > 0 else -1) * q.uniform(.86, 1), 0)) for t in ((i + b) * math.tau / m for i in range(m))]
            o = mesh([p * 1 for p in P_] + [c + (p - c) * .88 + Vector((0, 0, .055)) for p in P_], [(i, (i + 1) % m, (i + 1) % m + m, i + m) for i in range(m)] + [tuple(range(m, 2 * m))]); paint(o, "stone", tuple(k * q.uniform(.88, 1.14) for k in (.215, .205, .235)))
        x += w + .05
def graves_grave():                                                                                 # a fresh mound with a wooden marker, flowers, and somebody's hand
    mound((1.05, .52, .30), (0, 0, 0), seed=6); armup(.45, -.05, .95); b = names(); paint(chunk((.10, .56, .95), (0, 0, .46), bevel=.15), "wood", PLANK); letters("TBD", .30, (.06, 0, .64), INK); move(fresh(b), (-1.05, 0, 0), (.10, -.12, 0)); [paint(blob(.08, (-.55 + .12 * (k % 2), .15 - .12 * k, .30), n=1, seed=k), "gel", ((.46, .10, .28), (.50, .44, .34))[k % 2]) for k in range(4)]
def graves_bones():                                                                                 # litter: ribs, skulls, long bones
    q = random.Random(31); skull((0, .1, 0), .24, .5, -.15); skull((.35, -.5, 0), .18, -.6, .1)
    for k in range(6): a, x, y = q.random() * 3, q.uniform(-.7, .6), q.uniform(-.8, .8); bone((x, y, .05 + .03 * (k % 2)), (x + .42 * math.cos(a), y + .42 * math.sin(a), .06), .045)
    for k in range(4): paint(tube([(-.5 + k * .16, .35, .0), (-.5 + k * .16, .55, .34), (-.5 + k * .16, .80, .30)], [.04, .04, .025], 6), "bone", BONEC)
def graves_candles():
    q = random.Random(2)
    for k in range(9): a = k * 2.4; r_ = .10 + .075 * k ** .9; candle((r_ * math.cos(a), r_ * math.sin(a), 0), .34 - .025 * k + q.uniform(-.04, .06), .07)
    skull((.42, .18, 0), .20, .1, 0); paint(lathe([(0, 0), (.62, 0), (.58, .015), (0, .02)], 14), "bone", (.44, .39, .30))
def graves_leaves():
    q = random.Random(8); mound((.70, .85, .20), seed=12, col=(.34, .18, .07))
    for k in range(34): a, r_ = q.random() * math.tau, q.random() ** .5 * 1.25; c = Vector((r_ * math.cos(a) * .85, r_ * math.sin(a), .02 + .21 * max(0, 1 - r_ * 1.1))); s, t = q.uniform(.10, .17), q.random() * 6; paint(mesh([c + Vector((s * math.cos(t + j * 1.571) * (1.5 if j % 2 == 0 else .7), s * math.sin(t + j * 1.571) * (1.5 if j % 2 == 0 else .7), .03 * (j % 2))) for j in range(4)], [(0, 1, 2, 3)]), "cloth", ((.46, .20, .05), (.38, .12, .06), (.44, .32, .08), (.26, .20, .09))[k % 4])
def graves_ooze():                                                                                  # a green puddle, flat, with drops around it
    q = random.Random(14); G = (.10, .25, .055)
    def pool(cx, cy, rx, ry, n, lobes, h=.05):
        rr = [1 + sum(a * math.sin(i * math.tau / n * k + f) for k, a, f in lobes) for i in range(n)]; V = [Vector((cx, cy, h + .012))]
        for k, z in ((.45, h + .010), (.80, h), (.95, h * .75), (1, 0)): V += [Vector((cx + rr[i] * k * rx * math.cos(i * math.tau / n), cy + rr[i] * k * ry * math.sin(i * math.tau / n), z)) for i in range(n)]
        return mesh(V, [(0, 1 + i, 1 + (i + 1) % n) for i in range(n)] + [(1 + k * n + i, 1 + (k + 1) * n + i, 1 + (k + 1) * n + (i + 1) % n, 1 + k * n + (i + 1) % n) for k in range(3) for i in range(n)])
    paint(pool(0, 0, .80, 1.0, 44, ((3, .16, 1), (5, .10, 2.2), (2, .10, .4))), "skin", G, moles=0)
    for x, y, r_ in ((.95, .75, .16), (-.85, -.85, .20), (.70, -1.05, .11), (-.75, 1.05, .12)): paint(pool(x, y, r_, r_ * 1.15, 16, ((2, .10, x),), .035), "skin", G, moles=0)
    for x, y, r_ in ((.2, .3, .10), (-.3, -.2, .075), (.05, -.6, .11), (-.40, .5, .06)): lit(blob(r_, (x, y, .05), (1, 1, .7), n=2, wonk=0), (.07, .30, .02))
def graves_grass():                                                                                 # long dead grass: breaks up bare ground
    q = random.Random(41)
    for k in range(9): tuft((q.uniform(-.8, .8), q.uniform(-.9, .9), 0), ((.26, .24, .15), (.20, .27, .13), (.30, .24, .20))[k % 3], .22, 6, k, q.uniform(.24, .46))
def graves_bench():                                                                                 # for those who have time
    paint(chunk((.52, 1.75, .14), (0, 0, .48), bevel=.2), "stone", STONE, stains=.3); [paint(chunk((.42, .24, .42), (0, s * .62, .21), bevel=.2, seed=s + 1), "stone", SLATE) for s in (1, -1)]; b = names(); skull((0, 0, 0), .22, .3, 0); move(fresh(b), (.0, .3, .55)); paint(blob(.24, (.0, -.45, .56), (.8, 1.2, .25), n=2, wonk=.2), "fur", MOSS); solid((.5, 1.7, .6), (0, 0, .3))
def graves_wreck():                                                                                 # somebody's last sports car, nose down in the mud (its roof and tail)
    C = (.42, .13, .08); b = names()
    body = [(-1.9, .30), (1.9, .30), (1.95, .72), (1.1, .84), (.55, 1.28), (-.75, 1.30), (-1.35, .92), (-1.95, .86)]; p = plate(body, 1.62, .08); p.matrix_world = Matrix.Rotation(-math.pi / 2, 4, "Z"); paint(p, "metal", C, stains=.8)
    for s in (1, -1): p = plate([(.40, .90), (.38, 1.18), (-.62, 1.20), (-1.0, .92)][::-1], 1.67, .02); p.matrix_world = Matrix.Rotation(-math.pi / 2, 4, "Z"); paint(p, "flat", (.08, .12, .13)); break
    paint(chunk((.08, 1.35, .42), (-1.03, 0, 1.10), (0, .62, 0), bevel=.05), "flat", (.08, .12, .13)); [paint(chunk((.10, .34, .15), (-1.95, s * .55, .70), bevel=.2), "gel", (.46, .06, .05)) for s in (1, -1)]; paint(chunk((.18, 1.70, .14), (-1.98, 0, .42), bevel=.3), "silver", STUFF.steel); paint(chunk((.05, .62, .26), (-2.0, 0, .70), bevel=.1), "bone", (.52, .48, .34)); o = letters("OH NO", .17, (0, 0, 0), INK); move([o], (-2.04, 0, .70), (0, 0, math.pi))
    for s in (1, -1): paint(ring(.27, .12, (-1.25, s * .74, .36), (math.pi / 2, 0, 0), 14, 7), "leather", INK)
    for k in range(4): paint(blob(.28, (-1.4 + k * .75, .5 - .4 * (k % 3), 1.0 + .25 * (k in (1, 2))), (1.2, 1, .3), n=2, wonk=.3, seed=k), "fur", MOSS)
    move(fresh(b), (0, 0, .15), (.10, .40, 0)); solid((3.0, 1.6, 1.5), (-.2, 0, .7))
# ---------------------------------------------------------------------------------------------- the skull: eyes, teeth, hat brim, crack. Numbers = docs/plans/graves.svg, in tiles; 1 tile = 5 units
EYE = [(4.5,7.55),(5.0,6.85),(6.0,6.80),(7.05,7.25),(7.52,7.95),(7.1,8.75),(6.05,9.12),(5.0,8.85)]
def eyeline(k, z, side, n=60):
    """The shore of an eye as in packs/graves/pack.lua, drawn around (6, 7.95) or (12, 7.95) and moved out by k."""
    P = [Vector(((r - 7.95) * 5, (c - 6) * 5 * side)) for c, r in EYE]; m = len(P); out = []
    for i in range(n):
        t = i * m / n; j = int(t); f = t - j; a, b, c, d = (P[(j + e) % m] for e in (-1, 0, 1, 2)); q = .5 * (2 * b + (c - a) * f + (2 * a - 5 * b + 4 * c - d) * f * f + (3 * b - a - 3 * c + d) * f ** 3); q = q * ((q.length + k) / q.length); out.append(Vector((q.x, q.y, z)))
    return out[::side]
def eye(side):
    n, w, q = 60, .07, random.Random(5 + side); edge = eyeline(.10, w, side)
    V = [Vector((0, 0, w))] + [Vector((p.x * k / 6, p.y * k / 6, w)) for k in range(1, 7) for p in edge]
    paint(mesh(V, [(0, 1 + i, 1 + (i + 1) % n) for i in range(n)] + [(1 + k * n + i, 1 + (k + 1) * n + i, 1 + (k + 1) * n + (i + 1) % n, 1 + k * n + (i + 1) % n) for k in range(5) for i in range(n)]), "flat", (.095, .27, .055)).name = "water"
    rows = [eyeline(-.42, w + .012, side), eyeline(-.12, w + .030, side)]; V = [p for r_ in rows for p in r_]; lit(mesh(V, [(i, i + n, (i + 1) % n + n, (i + 1) % n) for i in range(n)]), (.10, .52, .03))      # the glowing edge
    rows = [eyeline(-.14, w - .02, side), eyeline(.10, w + .10, side), eyeline(.42, w + .08, side), eyeline(.75, -.02, side)]; V = [p for r_ in rows for p in r_]; paint(mesh(V, [(k * n + i, (k + 1) * n + i, (k + 1) * n + (i + 1) % n, k * n + (i + 1) % n) for k in range(3) for i in range(n)]), "fur", (.105, .085, .115))
    for k in range(9):                                                                              # scum
        a, r_ = q.random() * math.tau, .25 + .5 * q.random(); cx, cy = 4.7 * r_ * math.cos(a), 6.2 * r_ * math.sin(a); t = q.uniform(.45, .95); m = 24; wob = [q.uniform(.6, 1.2) for _ in range(6)]
        rim = [(cx + t * math.cos(math.tau * i / m) * (wob[i * 6 // m] * .5 + wob[(i * 6 // m + 1) % 6] * .5), cy + t * 1.6 * math.sin(math.tau * i / m) * (wob[i * 6 // m] * .5 + wob[(i * 6 // m + 1) % 6] * .5), w + .02) for i in range(m)]; paint(mesh([(cx, cy, w + .028)] + rim, [(0, 1 + i, 1 + (i + 1) % m) for i in range(m)]), "skin", (.075, .215, .05) if k % 3 else (.13, .33, .07), moles=0)
    for k in range(14): a, r_ = q.random() * math.tau, .85 * q.random() ** .5; lit(blob(q.uniform(.07, .19), (4.6 * r_ * math.cos(a), 6.0 * r_ * math.sin(a), w + .01), (1, 1, .75), n=2, wonk=0), (.10, .36, .02))
    lashes = eyeline(.45, w, side)
    for i in range(0, n, 3):                                                                        # lashes: reeds on the upper lid
        c = lashes[i]
        if c.x > -2.2: continue
        d = Vector((c.x, c.y, 0)).normalized(); paint(tube([c, c + d * .28 + Vector((0, 0, .55)), c + d * .75 + Vector((0, 0, 1.0))], [.07, .05, .015], 5), "hair", (.13, .16, .10))
    lamp((-1.5, 0, 1.8), (.35, 1, .15), 11, 1.5); lamp((2.4, 0, 1.6), (.35, 1, .15), 9, 1.2)
def graves_eyel(): eye(1)
def graves_eyer(): eye(-1)
def graves_iris():                                                                                  # floats on the water of an eye; the map may move it
    def disc(r_, z, n=40): return mesh([(0, 0, z + .01)] + [(r_ * math.cos(i * math.tau / n), r_ * math.sin(i * math.tau / n), z) for i in range(n)], [(0, 1 + i, 1 + (i + 1) % n) for i in range(n)])
    lit(disc(2.15, .115), (.16, .62, .05)); lit(disc(1.72, .135), (.42, .95, .16)); paint(disc(.78, .160), "flat", (.03, .06, .03)); lit(blob(.24, (-.45, .42, .17), (1, 1, .3), n=2, wonk=0), (.8, 1.0, .6))
ENAMEL, ROOT, GUM = (.50, .455, .355), (.50, .40, .27), (.26, .12, .17)
def tooth(rows, low=False, seed=0, w=1.50, h=2.25, top=None, rgb=(.13, .09, .10)):
    """A tombstone that is a tooth: seen from above the slab and the stone make one long tooth, seen from the front it is a grave. low = lower jaw: the stone stands at the near end."""
    q = random.Random(seed); b = names(); L = 2.55                                                     # half its length
    def outline(k, z): return [Vector(((L * k_) * k, y * k, z)) for k_, y in ((-1, -.80 * w), (-.72, -.98 * w), (.45, -1.0 * w), (.80, -.86 * w), (.98, -.45 * w), (1.0, 0), (.98, .45 * w), (.80, .86 * w), (.45, 1.0 * w), (-.72, .98 * w), (-1, .80 * w))]
    rings = [outline(1.0, 0), outline(1.0, .10), outline(.95, .17), outline(.80, .19)]; m = 11; V = [p for r_ in rings for p in r_] + [Vector((0, 0, .16))]
    paint(mesh(V, [(k * m + i, k * m + (i + 1) % m, (k + 1) * m + (i + 1) % m, (k + 1) * m + i) for k in range(3) for i in range(m)] + [(3 * m + i, 3 * m + (i + 1) % m, 4 * m) for i in range(m)]), "skin", tuple(c * .92 for c in ENAMEL), moles=0)
    h = h if not low else h * .74                                                                # a stout stone, swollen like a molar, with two soft cusps
    o = [(-w * .84, 0), (w * .84, 0), (w * .97, h * .35), (w * 1.0, h * .68), (w * .86, h * .92), (w * .52, h * 1.02), (w * .20, h * .98), (0, h * .94), (-w * .20, h * .98), (-w * .52, h * 1.03), (-w * .86, h * .92), (-w * 1.0, h * .68), (-w * .97, h * .35)]
    b2 = names(); paint(plate(o, .95, .16), "skin", ENAMEL, moles=0); lines(rows, .49, top or h * .86, rgb=rgb)
    paint(chunk((1.25, w * 1.9, .34), (0, 0, .08), bevel=.35, seed=seed), "skin", GUM, moles=0)
    far = L - .75 if low else -L + .75; move(fresh(b2), (far, 0, .05), (q.uniform(-.03, .03), -.07, 0))                       # no solid(): the teeth bite, so skull.lua gives them walls that move along
def graves_u1(): tooth([("WISDOM", .50), ("1901-1923", .33)], seed=1, top=1.62)
def graves_u2(): tooth([("SWEET", .56), ("TOOTH", .56)], seed=2, top=1.68)
def graves_u3(): tooth([("OPEN", .66), ("WIDE", .66)], seed=3, top=1.75)
def graves_u4(): tooth([("FLOSS", .56), ("IN PEACE", .40)], seed=4, top=1.65)
def graves_u5(): tooth([("PLAQUE", .56), ("of honor", .36)], seed=5, top=1.62)
def graves_l1(): tooth([("ROOT", .48), ("CANAL", .44)], True, 6, top=1.28)
def graves_l2(): tooth([("NO MORE", .34), ("CAVITIES", .36)], True, 7, top=1.16)
def graves_l3(): tooth([("BIT", .44), ("THE DUST", .35)], True, 8, top=1.22)
def graves_l4(): tooth([("GUM", .46), ("AND GONE", .34)], True, 9, top=1.22)
def graves_l5(): tooth([("FILLING", .40), ("FINE", .42)], True, 10, top=1.18)
def graves_l6(): tooth([("LOST MY", .36), ("CROWN", .42)], True, 11, top=1.26)
def graves_brim():                                                                                  # the chapel is worn as a hat: this is its brim, 17 wide
    n = 28; C = (.150, .105, .205)
    def line(d, z, k=1): return [Vector((d - 1.5 * abs(t) ** 2.4, 8.3 * t * k, z + .75 * abs(t) ** 3)) for t in (-1 + 2 * i / n for i in range(n + 1))]
    rows = [line(-2.3, 0), line(-2.3, .42), line(.9, .46), line(1.28, .32), line(1.28, 0)]; V = [p for r_ in rows for p in r_]; m = n + 1; paint(mesh(V, [(k * m + i, (k + 1) * m + i, (k + 1) * m + i + 1, k * m + i + 1) for k in range(4) for i in range(n)]), "cloth", C)
    rows = [line(1.24, .42), line(1.42, .30), line(1.34, .10)]; V = [p for r_ in rows for p in r_]; paint(mesh(V, [(k * m + i, (k + 1) * m + i, (k + 1) * m + i + 1, k * m + i + 1) for k in range(2) for i in range(n)]), "cloth", (.36, .26, .47))          # piping, so that the edge shows from above
    solid((3.4, 11.5, .9), (-.5, 0, .3))
CRACK = [(8.88, 2.1), (8.5, 2.7), (9.6, 3.6), (8.7, 4.7), (9.3, 5.6), (8.2, 6.6)]
def graves_glowcrack():                                                                             # what shines out of the crack; the origin is at (9, 4.1)
    q = random.Random(3); P = [Vector(((r - 4.1) * 5, (c - 9) * 5, 0)) for c, r in CRACK]; C = []
    for a, b in zip(P, P[1:]):
        for k in range(6): C.append(a.lerp(b, k / 6))
    C.append(P[-1])
    def ribbon(w, z, col):
        V, m = [], len(C)
        for i, p in enumerate(C): d = (C[min(m - 1, i + 1)] - C[max(0, i - 1)]).normalized(); s_ = Vector((-d.y, d.x, 0)); e = w * min(1, .12 + 1.6 * i / m, .05 + 2.2 * (m - 1 - i) / m); V += [p + s_ * e * q.uniform(.75, 1.25) + Vector((0, 0, z)), p - s_ * e * q.uniform(.75, 1.25) + Vector((0, 0, z))]
        lit(mesh(V, [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(m - 1)]), col)
    ribbon(.60, .030, (.05, .26, .02)); ribbon(.30, .045, (.20, .78, .07)); ribbon(.10, .060, (.62, 1.0, .36))
    for i in (1, 3, 5): c = P[min(i, 5)] * .5 + P[i - 1] * .5; lamp((c.x, c.y, 1.4), (.35, 1, .2), 7, 1.1)
# ---- the parts of the skull that move (packs/graves/skull.lua)
LIDS = 7
def lid(side, step):
    """One picture of a blink: the upper and the lower eyelid, step / LIDS shut. They lie just over the water; between two frames nothing has to be squeezed."""
    E = eyeline(.26, 0, side, 120); ys = [p.y for p in E]; y0, y1 = min(ys) + .02, max(ys) - .02; n, m, k = 44, 6, step / LIDS
    def edges(y):
        X = []
        for a, b in zip(E, E[1:] + E[:1]):
            if (a.y > y) != (b.y > y): X.append(a.x + (b.x - a.x) * (y - a.y) / (b.y - a.y))
        return min(X), max(X)
    up, low, rim_u, rim_l = [], [], [], []
    for i in range(n + 1):
        y = y0 + (y1 - y0) * (.5 - .5 * math.cos(math.pi * i / n)); t, b = edges(y); meet = t + (b - t) * .70; u, v = t + (meet - t) * k, b - (b - meet) * k
        swell = math.sin(math.pi * i / n) ** .6
        for j in range(m + 1): f = j / m; up.append((t + (u - t) * f, y, .19 + .20 * swell * math.sin(math.pi * min(1, .25 + .62 * f)))); low.append((b + (v - b) * f, y, .185 + .12 * swell * math.sin(math.pi * min(1, .25 + .62 * f))))
        rim_u.append((u, y, .19 + .20 * swell * math.sin(math.pi * .87))); rim_l.append((v, y, .185 + .12 * swell * math.sin(math.pi * .87)))
    w = m + 1; F = [(i * w + j, i * w + j + 1, (i + 1) * w + j + 1, (i + 1) * w + j) for i in range(n) for j in range(m)]
    paint(mesh(up, F), "skin", (.395, .345, .315), moles=0); paint(mesh(low, [f[::-1] for f in F]), "skin", (.36, .315, .295), moles=0)
    r = [.02 + .075 * math.sin(math.pi * i / n) for i in range(n + 1)]
    paint(tube([Vector(p) for p in rim_u], r, 6), "skin", (.20, .15, .19), moles=0); paint(tube([Vector(p) for p in rim_l], [q * .8 for q in r], 6), "skin", (.20, .15, .19), moles=0)
for _side, _s in ((1, "l"), (-1, "r")):
    for _k in range(1, LIDS + 1): globals()[f"graves_lid{_s}{_k}"] = (lambda a, b: lambda: lid(a, b))(_side, _k)
def graves_tear():                                                                                  # a wave of swamp, 6.4 wide, rolls towards x+
    n = 26; prof = [(-2.6, .02), (-1.9, .30), (-1.1, .78), (-.35, 1.22), (.25, 1.42), (.72, 1.34), (.98, 1.05), (.80, .80), (.52, .62), (.50, .34), (.80, .02)]; V = []
    for i in range(n + 1):
        t = -1 + 2 * i / n; k = (1 - abs(t) ** 2.6) ** .55 * .92 + .08; bow = -1.0 * t * t
        for x, z in prof: V.append((x * (.45 + .55 * k) + bow + .10 * math.sin(i * 1.7), t * 3.2, max(.02, z * k * (1 + .07 * math.sin(i * 1.3)))))
    m = len(prof); paint(mesh(V, [(i * m + j, i * m + j + 1, (i + 1) * m + j + 1, (i + 1) * m + j) for i in range(n) for j in range(m - 1)]), "gel", (.075, .27, .045))
    def crest(i): t = -1 + 2 * i / n; k = (1 - abs(t) ** 2.6) ** .55 * .92 + .08; return Vector((.80 * (.45 + .55 * k) - t * t + .10 * math.sin(i * 1.7), t * 3.2, 1.33 * k * (1 + .07 * math.sin(i * 1.3))))
    lit(tube([crest(i) for i in range(1, n)], [.05 + .10 * math.sin(math.pi * i / n) + .03 * math.sin(i * 2.1) for i in range(1, n)], 6), (.30, .92, .12))
    q = random.Random(4)
    for _ in range(9): i = q.randrange(4, n - 3); c = crest(i); lit(blob(q.uniform(.07, .16), (c.x + q.uniform(.05, .35), c.y, c.z + q.uniform(-.25, .18)), n=2, wonk=0), (.42, 1.0, .20))
def graves_snot():                                                                                  # a bubble at a nostril, radius 1, sits on the ground
    lit(blob(1.0, (0, 0, .92), (1, 1, .95), n=4, wonk=.02), (.13, .50, .045)); lit(blob(.26, (.46, -.40, 1.55), (.9, .9, .6), n=2, wonk=0), (.75, 1.0, .55)); lit(blob(.12, (.70, -.02, 1.45), n=2, wonk=0), (.75, 1.0, .55))
def graves_crackwide():                                                                             # the crack when it opens its mouth: black, with a burning edge; same origin as graves_glowcrack
    P = [Vector(((r - 4.1) * 5, (c - 9) * 5, 0)) for c, r in CRACK]; C = []
    for a, b in zip(P, P[1:]):
        for k in range(8): C.append(a.lerp(b, k / 8))
    C.append(P[-1])
    def ribbon(w, z, col, glow, seed):
        q = random.Random(seed); V, m = [], len(C)
        for i, p in enumerate(C): d = (C[min(m - 1, i + 2)] - C[max(0, i - 2)]).normalized(); s_ = Vector((-d.y, d.x, 0)); e = w * min(1, .15 + 2.2 * i / m, .08 + 2.4 * (m - 1 - i) / m); V += [p + s_ * e * q.uniform(.82, 1.18) + Vector((0, 0, z)), p - s_ * e * q.uniform(.82, 1.18) + Vector((0, 0, z))]
        o = mesh(V, [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(m - 1)]); lit(o, col) if glow else paint(o, "flat", col)
    ribbon(1.62, .070, (.16, .72, .05), True, 7); ribbon(1.36, .085, (.030, .022, .045), False, 8); ribbon(.34, .100, (.05, .22, .02), True, 9)
# ---- more residents and what people left at their graves
def graves_t_404(): headstone([("404", .50), ("LIFE", .24), ("NOT FOUND", .20)], "shoulder", .80, 1.62, top=1.38, lean=.05, seed=11, col=(.25, .27, .34)); dirtbed(1.3, .6, 11)
def graves_t_beer():
    headstone([("HOLD", .38), ("MY BEER", .32)], "round", .80, 1.42, top=1.12, lean=-.06, seed=12, col=(.33, .28, .27)); dirtbed(1.3, .6, 12); b = names()
    paint(lathe([(0, 0), (.085, 0), (.095, .03), (.095, .24), (.075, .28), (0, .28)], 12), "metal", (.42, .12, .09)); paint(lathe([(.097, .09), (.099, .10), (.099, .18), (.097, .19)], 12), "flat", (.50, .44, .32)); move(fresh(b), (.62, .52, .20), (.1, .15, 0), 1.25)
def graves_t_lag(): headstone([("KILLED", .33), ("BY LAG", .36)], "flat", .78, 1.30, top=1.02, lean=.10, seed=13, tilt=.30, col=(.28, .30, .29)); dirtbed(1.2, .6, 13)
def graves_t_wifi(): headstone([("NO WIFI", .33), ("DOWN", .28), ("HERE", .28)], "gothic", .80, 1.60, top=1.18, lean=-.03, seed=14, col=(.27, .25, .32)); dirtbed(1.4, .6, 14)
def graves_t_gun(): headstone([("HE SAID IT", .215), ("WASN'T", .26), ("LOADED", .29)], "round", .80, 1.50, top=1.16, lean=.04, seed=15, col=(.29, .27, .30)); dirtbed(1.3, .6, 15)
def graves_t_quit(): headstone([("RAGE", .42), ("QUIT", .44)], "broken", .80, 1.52, top=1.12, lean=.08, seed=16, tilt=.24, col=(.30, .25, .28)); dirtbed(1.3, .6, 16)
def graves_t_coin():
    headstone([("GAME OVER", .225), ("INSERT", .26), ("COIN", .30)], "flat", .80, 1.50, top=1.30, lean=-.05, seed=17, tilt=.12, col=(.24, .26, .31), extra=lambda x: (paint(chunk((.05, .34, .20), (x + .02, 0, .22), bevel=.12), "metal", COPPER), paint(chunk((.03, .16, .035), (x + .05, 0, .23), bevel=0), "flat", INK))); dirtbed(1.3, .6, 17)
def graves_wreath():                                                                                # lies on the mound of a grave (dirtbed()), so that it does not cover the joke. Its origin is the middle of the stone
    q = random.Random(6); b = names(); R_ = .27
    for k in range(15):
        a = k * math.tau / 15; c = Vector((0, R_ * math.cos(a), R_ * math.sin(a))); paint(blob(.095, c, (.75, 1.15, 1.0), n=2, wonk=.35, seed=k), "fur", ((.13, .21, .08), (.18, .26, .09), (.11, .17, .08))[k % 3])
    for k in range(5): a = .5 + k * 1.25; paint(blob(.045, (.075, R_ * math.cos(a), R_ * math.sin(a)), n=2, wonk=0), "gel", (.50, .07, .10))
    paint(chunk((.05, .16, .13), (.085, 0, -R_), bevel=.3), "cloth", (.30, .13, .40)); [paint(chunk((.03, .10, .34), (.075, s * .09, -R_ - .13), (s * .30, 0, 0), bevel=.1), "cloth", (.30, .13, .40)) for s in (1, -1)]
    move(fresh(b), (1.12, 0, .30), (0, -1.28, 0), 1.15)
def splint(seed, n):
    """Bone splinters at the edge of the crack: they lean away from it (x+)."""
    q = random.Random(seed)
    for k in range(n):
        y = (k - (n - 1) / 2) * 1.7 / n + q.uniform(-.09, .09); h = q.uniform(.34, .86) * (1 - .35 * abs(y)); w, t = q.uniform(.13, .22), q.uniform(.10, .15); tip = Vector((.16 + h * .36, y + q.uniform(-.16, .16), h)); x = q.uniform(-.08, .10)
        lo = [(x - t, y - w, 0), (x + t, y - w * .8, 0), (x + t * 1.3, y + w * .9, 0), (x - t, y + w, 0)]; mid = [Vector(p).lerp(tip, .55) + Vector((.05, 0, .06)) for p in lo]
        paint(mesh([Vector(p) for p in lo] + mid + [tip], [(i, (i + 1) % 4, 4 + (i + 1) % 4, 4 + i) for i in range(4)] + [(4 + i, 4 + (i + 1) % 4, 8) for i in range(4)]), "skin", ((.47, .43, .35), (.42, .375, .31), (.51, .47, .39))[k % 3], moles=0)
    for k in range(4): paint(blob(q.uniform(.05, .10), (q.uniform(-.1, .55), q.uniform(-.9, .9), .03), (1.2, 1, .6), n=1, wonk=.4, seed=seed + k), "skin", (.45, .41, .34), moles=0)
def graves_splinta(): splint(3, 5)
def graves_splintb(): splint(8, 4)
def graves_web():                                                                                   # hangs in the corner of an eye: corner at the origin, opens towards x+
    q = random.Random(9); C = (.46, .45, .54); A = [-.62 + k * .31 for k in range(5)]; L = [1.9, 2.25, 2.4, 2.2, 1.85]
    def at_(k, f): sag = .04 * math.sin(math.pi * f); return Vector((L[k] * f * math.cos(A[k]), L[k] * f * math.sin(A[k]), .44 - .06 * f - sag))
    for k in range(5): paint(tube([at_(k, f / 6) for f in range(7)], [.020] * 7, 4), "flat", C)
    for f in (.26, .44, .62, .80, .95):
        for k in range(4): a, b = at_(k, f), at_(k + 1, f); m = a.lerp(b, .5) - Vector((.10 * f + .03, 0, .01)); paint(tube([a, m, b], [.014] * 3, 4), "flat", C)
    b = names(); paint(blob(.13, (0, 0, .14), (1.2, 1, .8), n=2, wonk=.05), "fur", (.12, .09, .15)); paint(blob(.08, (.15, 0, .13), n=2, wonk=0), "fur", (.12, .09, .15)); [lit(blob(.022, (.215, s * .035, .155), n=1, wonk=0), (.9, .10, .05)) for s in (1, -1)]
    for s in (1, -1):
        for k in range(4): a = s * (.5 + k * .55); paint(tube([(.04 * k - .04, s * .08, .13), (.04 + .18 * math.cos(a), s * (.10 + .12 * abs(math.sin(a))), .27), (.04 + .32 * math.cos(a), s * (.10 + .28 * abs(math.sin(a))), .03)], [.018, .016, .008], 4), "flat", (.07, .05, .09))
    move(fresh(b), (1.10, .12, .33), (0, 0, .5), 1.15)
def graves_moss():                                                                                  # at the edge of the eye water: soft clumps and small glowing mushrooms
    q = random.Random(12)
    for k in range(6): y = -1.05 + k * .42; r_ = q.uniform(.24, .42); paint(blob(r_, (q.uniform(-.16, .16), y, .02), (1.0, 1.15, .42), n=2, wonk=.22, seed=k), "fur", ((.15, .24, .08), (.20, .29, .10), (.12, .20, .09))[k % 3])
    for k in range(7):
        x, y, h = q.uniform(-.22, .24), -1.0 + k * .33, q.uniform(.16, .34); paint(tube([(x, y, .05), (x + .02, y + .01, h)], [.028, .022], 5), "skin", (.44, .42, .36), moles=0); lit(blob(.075 + .03 * (k % 2), (x + .02, y + .01, h + .01), (1, 1, .62), n=2, wonk=0), (.16, .60, .07))
BUILDINGS = {k: v for k, v in list(globals().items()) if k.startswith("graves_") and callable(v)}
