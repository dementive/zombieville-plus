"""Area 52: the tin foil hat, folded around the scanned head of the ordinary zombie (so the head always fits inside).
  sh tools/bl.sh modelkit art/model_src/area52.py area52_tinfoil --preview art/previews/area52"""
V3 = lambda *p: Vector(p)
def foil(b, base, rows, n=24, crumple=0.0, **k):
    """rows = (z above base, share of the hat band's radius, extra radius), from the inside of the band out and up to the tip"""
    c, top = b.center, b.top(); ring0 = [((p.x - c.x) ** 2 + (p.y - c.y) ** 2) ** .5 for p in b.wrap(base, top + .3, n, .012)]; V, F = [], []
    for j, (z, share, extra) in enumerate(rows):
        env = [((p.x - c.x) ** 2 + (p.y - c.y) ** 2) ** .5 for p in b.wrap(base + z, top + .3, n, .014)] if base + z < top - .01 else [0] * n
        for i in range(n):
            a = i * math.tau / n; w = crumple * ((i % 2) * .8 + .5 * math.sin(i * 2.3 + j * 1.7)) if 1 < j < len(rows) - 2 else 0; r = max(ring0[i] * share + extra + max(0, w), env[i] + (0 if j == 0 else .014)) if share > 0 else 0
            V.append(V3(c.x + r * math.cos(a) - .10 * max(0, z - .30), c.y + r * math.sin(a) + .14 * max(0, z - .34), base + z + (.02 * math.sin(a * 3 + j) if extra > .06 else 0)))
    for j in range(len(rows) - 1):
        for i in range(n): F.append((j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i))
    o = mesh(V, F); bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.0005); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(o.data); bm.free()
    return paint(o, "silver", (.42, .45, .50), sharp=25, **k)
def tinfoil(b):
    z = b.eyes() + .115; h = max(.24, b.top() - z); H = h + .40
    foil(b, z, [(.03, 1, 0), (0, 1, 0), (-.005, 1, .085), (.02, 1, .115), (.045, 1, .095), (.05, 1, .02), (h * .55, .96, .014), (h, .80, .006), (h + .12, .52, .0), (h + .26, .25, 0), (H, .05, 0), (H + .01, 0, 0)], crumple=.018)
    c = b.center; t = V3(c.x - .10 * (H - .30), c.y + .14 * (H - .34), z + H)
    paint(tube([t + V3(0, 0, -.04), t + V3(-.01, .02, .10), t + V3(.02, .05, .20)], [.013, .012, .011], 6), "metal", (.34, .33, .34)); paint(blob(.042, t + V3(.02, .05, .22), n=2), "gel", (.50, .08, .06))
FITTED = {"area52_tinfoil": tinfoil}
FIT = {"area52_tinfoil": (("Basic",), "Head")}
