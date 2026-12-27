"""Flying bits and small animals for packs/juice. 1 unit = 100 game units, front = +X. All are small: 60 to 400 triangles."""
def sheet(points, thick, plane="xy", bow=0.0):
    """A flat shape cut from a board. points in the plane, thickness along the third axis; bow bends it."""
    bm = bmesh.new(); vs = [bm.verts.new((x, y, 0)) for x, y in points]; f = bm.faces.new(vs)
    r = bmesh.ops.extrude_face_region(bm, geom=[f]); bmesh.ops.translate(bm, vec=(0, 0, thick), verts=[v for v in r["geom"] if isinstance(v, bmesh.types.BMVert)])
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    for v in bm.verts:
        v.co.z += bow * (v.co.x ** 2 + v.co.y ** 2)
        if plane == "yz": v.co = Vector((v.co.z, v.co.x, v.co.y))
    me = bpy.data.meshes.new("sheet"); bm.to_mesh(me); bm.free(); o = bpy.data.objects.new("sheet", me); bpy.context.scene.collection.objects.link(o); bpy.context.view_layer.objects.active = o
    return o
B = STUFF.bone
def bone():
    paint(tube([Vector((-.15, 0, 0)), Vector((0, 0, .012)), Vector((.15, 0, 0))], [.042, .034, .042], 8), "bone", B)
    for x in (-1, 1):
        for y in (-1, 1): paint(blob(.055, (x * .18, y * .042, 0), n=2, seed=x + y), "bone", B, shift=.05)
def rib():
    pts = [Vector((.17 * math.cos(a), .17 * math.sin(a), 0)) for a in (0, .5, 1, 1.5, 2, 2.4)]
    paint(tube(pts, [.045, .038, .034, .032, .028, .016], 7), "bone", B)
def skull():
    paint(blob(.17, (0, 0, .05), (1.02, .95, .92), n=3, wonk=.03), "bone", B, detail=1.5)
    paint(chunk((.15, .17, .11), (.05, 0, -.09), bevel=.3, wonk=.04), "bone", B, shift=-.04)
    for y in (-1, 1): paint(blob(.055, (.135, y * .062, .055), (.6, 1, 1.15), n=2), "flat", (.07, .05, .06))
    paint(blob(.022, (.165, 0, -.005), (.6, .9, 1.3), n=1), "flat", (.07, .05, .06))
    for i in range(4): paint(chunk((.03, .032, .05), (.128, (i - 1.5) * .038, -.135), bevel=.25, seed=i), "bone", STUFF.tooth, shift=.08)
def tooth():
    paint(chunk((.10, .11, .09), (0, 0, .05), bevel=.38, wonk=.06), "bone", STUFF.tooth, shift=.1)
    for y in (-1, 1): paint(spike((0, y * .03, .02), (0, y * .15, -1), .11, .032, n=6, rings=4), "bone", STUFF.tooth)
def eye():
    paint(blob(.10, n=3, wonk=0), "bone", (.62, .60, .54), shift=.08, sharp=180)
    paint(blob(.062, (.060, 0, 0), (.85, 1, 1), n=2, wonk=0), "flat", (.24, .40, .10), sharp=180); paint(blob(.034, (.096, 0, 0), (.6, 1, 1), n=2, wonk=0), "flat", (.05, .04, .05), sharp=180)
    paint(tube([Vector((-.08, 0, 0)), Vector((-.15, .02, -.02)), Vector((-.21, -.02, -.05))], [.026, .020, .008], 6), "skin", STUFF.blood)
def coin():
    paint(lathe([(0, -.022), (.10, -.022), (.125, -.012), (.125, .012), (.10, .022), (0, .022)], 14), "gold", STUFF.gold, shift=.06, sharp=30)
    for z in (-.024, .024): paint(chunk((.03, .10, .012), (0, 0, z), bevel=.2), "gold", (.42, .27, .05)); paint(chunk((.085, .03, .012), (0, 0, z), bevel=.2), "gold", (.42, .27, .05))
def bill():
    o = sheet([(-.15, -.07), (-.05, -.07), (.05, -.07), (.15, -.07), (.15, .07), (.05, .07), (-.05, .07), (-.15, .07)], .008)
    for v in o.data.vertices: v.co.z += .03 * math.sin(v.co.x * 22)
    paint(o, "cloth", (.20, .34, .17), stains=.2)
    paint(chunk((.055, .055, .010), (0, 0, .006), bevel=.3), "cloth", (.33, .46, .28)); paint(chunk((.055, .055, .010), (0, 0, .001), bevel=.3), "cloth", (.33, .46, .28))
def shard():
    V = [(-.05, -.05, -.17), (.06, -.03, -.15), (.03, .06, -.16), (-.07, -.05, .03), (.08, -.05, .05), (.04, .08, .02), (.0, .01, .20)]
    paint(mesh([Vector(v) for v in V], [(0, 2, 1), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5), (3, 4, 6), (4, 5, 6), (5, 3, 6)]), "gel", (.42, .62, .74), sharp=10, shift=.08)
def plank():
    paint(chunk((.42, .10, .035), bevel=.2, wonk=.05, seed=3), "wood", STUFF.wood)
    for s in (-1, 1): paint(spike((s * .20, .02 * s, 0), (s, .25, 0), .09, .022, n=5, rings=3), "wood", STUFF.wood, shift=.1)
def scrap():
    o = sheet([(-.13, -.09), (.02, -.12), (.14, -.04), (.10, .09), (-.03, .07), (-.11, .11)], .02, bow=1.6); paint(o, "metal", STUFF.iron, stains=.4); rivets([((-.08, .05, .035), (0, 0, 1)), ((.07, -.05, .035), (0, 0, 1))], .016)
    for r in [x for x in bpy.context.scene.objects if "mat" not in x]: paint(r, "metal", STUFF.steel)
def nut():
    o = lathe([(.045, -.035), (.10, -.035), (.11, -.02), (.11, .02), (.10, .035), (.045, .035), (.045, -.035)], 6); paint(o, "metal", STUFF.steel, sharp=20)
def duck():
    Y, O = (.62, .46, .08), (.60, .20, .05)
    paint(blob(.20, (0, 0, .02), (1.15, .92, .82), n=3, wonk=.03), "silk", Y); paint(blob(.135, (.12, 0, .22), n=3, wonk=.02), "silk", Y, shift=.05)
    paint(spike((-.18, 0, .08), (-1, 0, .9), .13, .06, n=7, rings=4), "silk", Y); paint(chunk((.10, .11, .035), (.265, 0, .20), bevel=.45, wonk=.02), "silk", O)
    for y in (-1, 1): paint(blob(.028, (.215, y * .062, .265), n=2, wonk=0), "flat", (.05, .04, .05)); paint(blob(.10, (-.03, y * .165, .05), (1.1, .4, .65), n=2), "silk", Y, shift=-.10)
CROW, CROW2 = (.17, .165, .23), (.13, .125, .18)
def crow():
    paint(blob(.13, (0, 0, 0), (1.35, .92, .92), n=3, wonk=.05), "fur", CROW, shift=.04); paint(blob(.105, (.15, 0, .10), n=3, wonk=.03), "fur", CROW, shift=.08)
    paint(spike((.23, 0, .10), (1, 0, -.18), .13, .038, n=7, rings=4), "bone", (.40, .33, .22))
    paint(sheet([(-.10, -.045), (-.34, -.085), (-.36, -.03), (-.33, 0), (-.36, .03), (-.34, .085), (-.10, .045)], .03), "fur", CROW2)
    for y in (-1, 1): eyeball(.030, (.215, y * .058, .135), (.75, y * .75, .1), EYE.yellow); paint(tube([Vector((.01, y * .05, -.09)), Vector((.02, y * .055, -.17)), Vector((.08, y * .06, -.175))], [.013, .011, .009], 5), "bone", (.30, .24, .16))
def wing(s, col, pts, thick=.022):
    o = sheet([(x, s * y) for x, y in (pts if s > 0 else pts[::-1])], thick); paint(o, "fur" if col is CROW2 else "leather", col); return o
CW = [(.10, .03), (.12, .22), (.06, .42), (.0, .50), (-.02, .43), (-.07, .44), (-.07, .36), (-.13, .36), (-.12, .27), (-.18, .24), (-.15, .14), (-.12, .03)]
def crow_l(): wing(1, CROW2, CW)
def crow_r(): wing(-1, CROW2, CW)
BAT, BATW = (.20, .13, .20), (.24, .11, .16)
def bat():
    paint(blob(.115, (0, 0, 0), (1, 1, .95), n=3, wonk=.05), "fur", BAT, shift=.05)
    for y in (-1, 1): paint(spike((-.01, y * .06, .08), (-.1, y * .35, 1), .12, .045, n=6, rings=4), "fur", BAT); eyeball(.036, (.092, y * .045, .025), (1, y * .3, .1), EYE.red); paint(spike((.10, y * .026, -.035), (.25, 0, -1), .045, .012, n=5, rings=3), "bone", STUFF.tooth)
BW = [(.05, .05), (.11, .24), (.07, .44), (-.02, .40), (-.09, .42), (-.07, .30), (-.13, .27), (-.09, .17), (-.11, .07)]
def bat_l(): wing(1, BATW, BW, .018)
def bat_r(): wing(-1, BATW, BW, .018)
def leaf3():
    o = sheet([(-.10, 0), (-.04, -.055), (.05, -.05), (.12, 0), (.05, .05), (-.04, .055)], .008, bow=3); paint(o, "leather", (.36, .20, .07))
MODELS = {"juice_" + f.__name__: f for f in (bone, rib, skull, tooth, eye, coin, bill, shard, plank, scrap, nut, duck, crow, crow_l, crow_r, bat, bat_l, bat_r)}
