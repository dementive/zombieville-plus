"""Pack "jobs": hats for wanted zombies and party guests. Every hat is a shell built around the scanned head, so the head always fits inside.
  sh tools/bl.sh modelkit art/model_src/jobs.py [jobs_cowboy ...] --preview art/previews/jobs"""
def shell(b, base, rows, kind, rgb, n=24, wave=None, **k):
    """rows = (z above base, wanted radius as a share of the hat band, extra radius), from the inside of the band outwards and up to the middle of the top."""
    c, top = b.center, b.top(); band = [((p.x - c.x) ** 2 + (p.y - c.y) ** 2) ** .5 for p in b.wrap(base, top + .3, n, .012)]; hair = HAIR if b.kind == "Fast" else 0; V, F = [], []
    for j, (z, share, extra) in enumerate(rows):
        env = [((p.x - c.x) ** 2 + (p.y - c.y) ** 2) ** .5 for p in b.wrap(base + z, top + .3, n, .014)] if base + z < top - .01 else [0] * n
        for i in range(n):
            a = i * math.tau / n; r = band[i] * share + extra; r = max(r, env[i] + (0 if j == 0 else .012) + hair) if share > 0 else 0
            up = wave(a, extra) if wave else 0; V.append(V3(c.x + r * math.cos(a), c.y + r * math.sin(a), base + z + up))
    for j in range(len(rows) - 1):
        for i in range(n): F.append((j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i))
    o = mesh(V, F); bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.0005); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(o.data); bm.free()
    return paint(o, kind, rgb, **k)
QFAST, HAIR = .15, .03                                                          # the runner has a few stiff hairs: more room
V3 = lambda *p: Vector(p)
def head(b): q = QFAST if b.kind == "Fast" else .115; return b.eyes() + q, max(.24, b.top() - b.eyes() - q)      # the runner has high ears
def cowboy(b, felt=(.20, .13, .08), band=(.36, .08, .06)):
    z, h = head(b); h += .06; w = lambda a, e: .20 * max(0, e) / .24 * abs(math.sin(a)) ** 2 - .05 * max(0, e) / .24 * abs(math.cos(a))
    shell(b, z, [(.03, 1, 0), (0, 1, 0), (.004, 1, .13), (.03, 1, .25), (.055, 1, .245), (.03, 1, .13), (.03, 1, .022), (h * .55, .98, .014), (h, .88, .0), (h + .035, .70, 0), (h - .01 + .03, .30, 0), (h + .02, 0, 0)], "leather", felt, wave=w, sharp=50, stains=.3)
    shell(b, z, [(.032, 1, .02), (.032, 1, .032), (.095, 1, .030), (.095, .99, .018)], "leather", band)
    p = b.wrap(z + .06, b.top() + .3, 24, .05)[0]; o = paint(lathe([(0, 0), (.040, 0), (.034, .016), (0, .020)], 5), "silver", STUFF.silver); o.location, o.rotation_euler = p + V3(-.006, 0, 0), (0, math.pi / 2, 0)
def topper(b):
    z, h = head(b); h = max(h + .05, .52)
    shell(b, z, [(.03, 1, 0), (0, 1, 0), (.01, 1, .12), (.035, 1, .17), (.055, 1, .165), (.03, 1, .10), (.03, 1, .02), (h * .5, .95, .008), (h * .9, 1.02, .02), (h, 1.05, .02), (h + .02, 1.0, .01), (h + .02, 0, 0)], "silk", (.115, .11, .145), sharp=40)
    shell(b, z, [(.034, 1, .018), (.034, 1, .034), (.13, .99, .030), (.13, .985, .015)], "cloth", (.36, .28, .08))
def chef(b):
    z, h = head(b); h += .02
    shell(b, z, [(.03, 1, 0), (0, 1, 0), (0, 1, .035), (h * .72, 1, .040), (h * .74, 1, .015), (h * .80, 1.12, .06), (h * .80 + .10, 1.22, .10), (h * .80 + .20, 1.15, .07), (h * .80 + .25, .8, 0), (h * .80 + .24, 0, 0)], "cloth", (.52, .50, .44), stains=.55, sharp=70, wave=lambda a, e: .02 * math.sin(a * 7) * (e > .05))
def beanie(b):
    z, h = head(b); h += .03
    shell(b, z, [(.03, 1, 0), (0, 1, 0), (.0, 1, .022), (h * .5, .97, .020), (h * .85, .80, .0), (h, .50, 0), (h + .02, 0, 0)], "cloth", (.10, .22, .40), sharp=70)
    shell(b, z, [(.0, 1, .012), (-.004, 1, .034), (.055, 1, .034), (.055, 1, .014)], "cloth", (.46, .36, .08))
    c = b.center; t = z + h + .02; paint(tube([V3(c.x, c.y, t - .01), V3(c.x, c.y, t + .11)], [.016, .014], 6), "metal", STUFF.steel)
    for s in (1, -1): o = paint(chunk((.10, .24, .018), (0, 0, 0), bevel=.35, wonk=.02), "cloth", (.42, .08, .06) if s > 0 else (.46, .36, .08)); o.location, o.rotation_euler = (c.x, c.y + s * .13, t + .105), (0, s * .35, 0)
    paint(blob(.03, (c.x, c.y, t + .115), n=2), "metal", STUFF.steel)
def party(b):
    z, h = head(b); H = h + .42
    shell(b, z, [(.03, 1, 0), (0, 1, 0), (0, 1, .020), (h * .5, .93, .014), (h * .9, .78, .008), (h + .06, .60, 0), (h + .20, .34, 0), (H, .05, 0), (H + .005, 0, 0)], "cloth", (.40, .12, .30), sharp=80, stripes=((.10, .34, .36), 2.2))
    for k in range(9): a = k * math.tau / 9; paint(blob(.036, b.wrap(z + .01, b.top() + .3, 9, .035)[k], (1, 1, 1), 1, .1, k), "fur", (.50, .42, .12))
    paint(blob(.062, (b.center.x, b.center.y, z + H + .02), (1, 1, 1), 2, .15), "fur", (.50, .42, .12))
FITTED = dict(jobs_cowboy=cowboy, jobs_topper=topper, jobs_chef=chef, jobs_beanie=beanie, jobs_party=party)
FIT = dict(jobs_cowboy=(("Basic", "Fast", "Slow", "Boomer"), "Head"), jobs_topper=(("Slow",), "Head"), jobs_chef=(("Slow", "Basic"), "Head"), jobs_beanie=(("Fast",), "Head"), jobs_party=(("Basic",), "Head"))
