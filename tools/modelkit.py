"""Turn Blender models into .lua mesh files the game can build at runtime.
  blender -b --factory-startup -P tools/modelkit.py -- art/model_src/file.py [name ...]

GEAR WORN BY A CHARACTER: do not guess sizes. Use a scanned body (tools/scankit.py) and define
FITTED = {"name": function(body)} plus optional FIT = {"name": (("Basic","Slow"), "Head")}.
One fitted model per body type is exported as <name>_<type>, to be attached with no offsets.
Add  --preview folder  to also render <model>.png from front, side and back on the real body.

Free-standing things: a model file defines MODELS = {"name": function}. Each function creates mesh objects in the
(empty) scene; everything in the scene is joined and exported. Paint with colour(obj,(r,g,b)).
Buildings and scenery for maps go into BUILDINGS = {"name": function} instead of MODELS, and can also use:
  solid((sx, sy, sz), at, yaw=0)     an invisible box that stops people, zombies and bullets (at = its middle). Nothing else does!
  lit(obj, (r, g, b))                this object glows in that colour (bulbs, neon, windows)
  lamp(at, (r, g, b), reach=6, strength=1)     a real light that shines on the surroundings; at most 3 per building
Output for buildings: art/map/<name>.lua + .png. Use them in a map with {"my/name", col, row, yaw}; see zcore/maps.lua.
Units: 1 Blender unit = 100 game units, Z up, the model faces +X. Keep it under ~3000 triangles.
Output: art/models/<name>.lua and a 256x1-ish palette PNG <name>.png (flat colours, one texel each).
"""
import bpy, bmesh, sys, math, random
from mathutils import Vector, Matrix
from pathlib import Path
import numpy as np
sys.path.insert(0, str(Path(__file__).resolve().parent))
import OpenImageIO as oiio
from scankit import Body, TYPES
import artkit
from artkit import *
OUT = Path(__file__).resolve().parent.parent / "art/models"
PALETTE = []
SOLIDS, LAMPS = [], []


def solid(size, at, yaw=0):
    SOLIDS.append((*at, *size, yaw))


def lamp(at, rgb, reach=6, strength=1):
    LAMPS.append((*at, *rgb, reach, strength))


def lit(obj, rgb):
    obj["lit"] = [float(c) for c in rgb]
    if "mat" not in obj: artkit.paint(obj, "flat", rgb)
    return obj


def text(s, size=1, depth=.12, at=(0, 0, 0), rot=(math.pi / 2, 0, math.pi / 2), font=None):
    """Chunky raised letters, facing +X by default; `at` is the middle."""
    c = bpy.data.curves.new("t", "FONT"); c.body, c.size, c.extrude, c.bevel_depth, c.align_x, c.align_y, c.resolution_u = s, size, depth / 2, size * .03, "CENTER", "CENTER", 3
    c.offset = size * .02
    o = bpy.data.objects.new("t", c); bpy.context.scene.collection.objects.link(o); o.location, o.rotation_euler = at, rot
    bpy.context.view_layer.update(); me = bpy.data.meshes.new_from_object(o); m = bpy.data.objects.new("text", me); m.matrix_world = o.matrix_world
    bpy.context.scene.collection.objects.link(m); bpy.data.objects.remove(o); bpy.context.view_layer.objects.active = m
    return m


def colour(obj, rgb):
    """Give a whole object one flat colour (sRGB 0..1)."""
    rgb = tuple(round(float(c), 4) for c in rgb)
    if rgb not in PALETTE:
        PALETTE.append(rgb)
    obj["pal"] = PALETTE.index(rgb)
    return obj


def last():
    return bpy.context.object


def cone(r1, r2, h, at=(0, 0, 0), rot=(0, 0, 0), n=12):
    bpy.ops.mesh.primitive_cone_add(vertices=n, radius1=r1, radius2=r2, depth=h, location=at, rotation=rot); return last()


def ball(r, at=(0, 0, 0), scale=(1, 1, 1), n=2):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=n, radius=r, location=at); last().scale = scale; return last()


def box(size, at=(0, 0, 0), rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=at, rotation=rot); last().scale = size; return last()


def ring(R, r, at=(0, 0, 0), rot=(0, 0, 0), n=20, m=8):
    bpy.ops.mesh.primitive_torus_add(major_radius=R, minor_radius=r, location=at, rotation=rot, major_segments=n, minor_segments=m); return last()


class Corners:
    """The scene as one list of render vertices, split only where UVs or hard edges need it. The split is decided once
    (rest pose); frame() then reads positions and normals for the current pose in the same order."""
    def __init__(self, objs=None):
        self.objs = objs or sorted((o for o in bpy.context.scene.objects if o.type == "MESH" and not o.get("scan")), key=lambda o: o.name)
        self.reps, T, U, base = [], [], [], 0
        for o in self.objs:
            me = o.data; me.calc_loop_triangles(); n = len(me.loops)
            lv = np.empty(n, int); me.loops.foreach_get("vertex_index", lv)
            uv = np.empty(n * 2); me.uv_layers[0].uv.foreach_get("vector", uv); uv = uv.reshape(-1, 2)
            cn = np.empty(n * 3); me.corner_normals.foreach_get("vector", cn); cn = cn.reshape(-1, 3)
            key = np.column_stack([lv, np.round(uv * 8192), np.round(cn * 40)]).astype(int)
            _, rep, inv = np.unique(key, axis=0, return_index=True, return_inverse=True)
            tl = np.empty(len(me.loop_triangles) * 3, int); me.loop_triangles.foreach_get("loops", tl)
            t = inv.ravel()[tl].reshape(-1, 3)
            if np.linalg.det(np.array(o.matrix_world)[:3, :3]) < 0: t = t[:, ::-1]
            T.append(t + base); U.append(uv[rep]); self.reps.append((rep, lv[rep])); base += len(rep)
        self.t, self.uv = np.concatenate(T), np.concatenate(U) * [1, -1] + [0, 1]

    def frame(self):
        bpy.context.view_layer.update(); P, N = [], []
        for o, (rep, vi) in zip(self.objs, self.reps):
            me = o.data; M = np.array(o.matrix_world); R = np.linalg.inv(M[:3, :3]).T
            co = np.empty(len(me.vertices) * 3); me.vertices.foreach_get("co", co)
            cn = np.empty(len(me.loops) * 3); me.corner_normals.foreach_get("vector", cn)
            P.append(co.reshape(-1, 3)[vi] @ M[:3, :3].T + M[:3, 3]); N.append(cn.reshape(-1, 3)[rep] @ R.T)
        P, N = np.concatenate(P), np.concatenate(N)
        return P, N / np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)


def painted():
    return any("mat" in o for o in bpy.context.scene.objects)


def plain_to_paint():
    """Objects that only got colour() become 'flat' paint, so old files still export."""
    for o in bpy.context.scene.objects:
        if o.type == "MESH" and not o.get("scan") and "mat" not in o:
            keep = o.get("smooth", False); artkit.paint(o, "flat", PALETTE[o["pal"]] if "pal" in o and PALETTE else (1, 0, 1)); o["smooth"] = keep


def export_building(name, size=1024):
    """Normal parts, then one part per glow colour, plus collision boxes and lamps. All in game units, Y flipped."""
    out = OUT.parent / "map"; out.mkdir(parents=True, exist_ok=True)
    plain_to_paint(); objs = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    artkit.render_texture(out / f"{name}.png", size)
    f = lambda rows: ",".join("{" + ",".join(f"{x:.4g}" for x in r) + "}" for r in rows)
    def part(sel):
        c = Corners(sorted(sel, key=lambda o: o.name)); P, N = c.frame()
        return f"v={{{f(P * [100, -100, 100])}}},n={{{f(N * [1, -1, 1])}}},uv={{{f(c.uv)}}},t={{{','.join(map(str, c.t.ravel()))}}}", len(c.t)
    glow = {}
    for o in objs:
        if o.get("lit"): glow.setdefault(tuple(o["lit"]), []).append(o)
    body, n = part([o for o in objs if not o.get("lit")])
    parts = []
    for rgb, sel in glow.items(): p, k = part(sel); n += k; parts.append(f"{{color={{{rgb[0]:.3g},{rgb[1]:.3g},{rgb[2]:.3g}}},{p}}}")
    sol = ",".join(f"{{{x*100:.0f},{-y*100:.0f},{z*100:.0f},{sx*50:.0f},{sy*50:.0f},{sz*50:.0f},{-yaw:.0f}}}" for x, y, z, sx, sy, sz, yaw in SOLIDS)
    lam = ",".join(f"{{{x*100:.0f},{-y*100:.0f},{z*100:.0f},{r:.3g},{g:.3g},{b:.3g},{reach*100:.0f},{s:.3g}}}" for x, y, z, r, g, b, reach, s in LAMPS)
    (out / f"{name}.lua").write_text(f"return {{name='{name}',{body},glow={{{','.join(parts)}}},solid={{{sol}}},lamp={{{lam}}}}}\n")
    if not SOLIDS: print(f"NOTE {name}: no solid() boxes, so everyone walks straight through it")
    if n > 8000: print(f"NOTE {name}: {n} triangles is a lot; aim for under 5000")
    print(f"BUILDING {name}: {n} triangles, {len(SOLIDS)} solid, {len(LAMPS)} lamps, {len(glow)} glow colours")


def export(name, size=512):
    OUT.mkdir(parents=True, exist_ok=True)
    plain_to_paint(); artkit.render_texture(OUT / f"{name}.png", size)
    c = Corners(); P, N = c.frame()
    f = lambda rows: ",".join("{" + ",".join(f"{x:.4g}" for x in r) + "}" for r in rows)
    # Unreal is left-handed: flipping Y also gives the winding it expects.
    (OUT / f"{name}.lua").write_text(f"return {{name='{name}',v={{{f(P * [100, -100, 100])}}},n={{{f(N * [1, -1, 1])}}},uv={{{f(c.uv)}}},t={{{','.join(map(str, c.t.ravel()))}}}}}\n")
    print(f"MODEL {name}: {len(c.t)} triangles, {len(P)} vertices")


def gear_fit(name, body, force=False):
    """Hard rule for gear on the game's zombies: touch the body, never cut into it more than a hair."""
    import fitkit
    bpy.context.view_layer.update(); deep, closest = 0, 9
    for o in bpy.context.scene.objects:
        if o.type != "MESH" or o.get("scan") or o.get("stuck"): continue
        for p in fitkit.Solid(o).samples():
            q, n, _, d = body.tree.find_nearest(Vector(p))
            if q is None: continue
            s = (Vector(p) - q).dot(n); deep = max(deep, -s if abs(s) > d * .7 else 0); closest = min(closest, d)
    bad = [f"cuts {deep*100:.1f} units into the body"] * (deep > .025) + [f"floats {closest*100:.1f} units away"] * (.03 < closest < 9)
    print(f"FIT {'BAD' if bad else 'ok'} {name}: " + ("; ".join(bad) or f"deepest contact {deep*100:.1f} units"))
    if bad and not force: raise SystemExit(f"{name} was NOT exported (tools/fitkit.py explains the rule; parts that grow out of the body need obj['stuck'] = True)")


def tube(points, radii, n=10, cap=True):
    """A smooth-ish tube through 3D points with a radius at each: horns, tentacles, straps."""
    V, F = [], []
    pts = [Vector(p) for p in points]
    side = None
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        side = (side - d * side.dot(d)).normalized() if side else d.orthogonal().normalized()
        up = d.cross(side)
        for k in range(n):
            a = k * math.tau / n
            V.append(p + (side * math.cos(a) + up * math.sin(a)) * radii[i])
    for i in range(len(pts) - 1):
        for k in range(n):
            a, b = i * n + k, i * n + (k + 1) % n
            F.append((a, b, b + n, a + n))
    if cap:
        F += [tuple(reversed(range(n))), tuple(range(len(V) - n, len(V)))]
    return mesh(V, F)


def band(low, high, thick=.03):
    """A closed band (crown, headband, collar) from two rings of matching points, given a thickness."""
    n = len(low)
    c = sum((Vector(p) for p in low + high), Vector()) / (2 * n)
    def off(p):
        d = Vector((p[0] - c.x, p[1] - c.y, 0)).normalized()
        return Vector(p) + d * thick
    V = [Vector(p) for p in low] + [Vector(p) for p in high] + [off(p) for p in low] + [off(p) for p in high]
    F = []
    for i in range(n):
        j = (i + 1) % n
        F += [(2*n+i, 2*n+j, 3*n+j, 3*n+i), (j, i, n+i, n+j), (n+i, 3*n+i, 3*n+j, n+j), (i, j, 2*n+j, 2*n+i)]
    return mesh(V, F)


def mesh(V, F):
    me = bpy.data.meshes.new("m")
    me.from_pydata([tuple(v) for v in V], [], F)
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new("m", me)
    bpy.context.scene.collection.objects.link(o)
    bpy.context.view_layer.objects.active = o
    return o


def setup_view(sc, body, views, size, tex=None):
    """Workbench look, object colours, and a camera that frames everything. Returns the camera poses."""
    for o in sc.objects:
        if o.type == "MESH" and not o.get("scan"):
            if tex and not o.data.materials:
                m = bpy.data.materials.get("painted") or bpy.data.materials.new("painted"); m.use_nodes = True
                if not m.node_tree.nodes.get("tex"):
                    n = m.node_tree.nodes.new("ShaderNodeTexImage"); n.name = "tex"; n.image = bpy.data.images.load(str(tex)); m.node_tree.nodes.active = n
                o.data.materials.append(m)
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.display.shading.light, sc.display.shading.color_type = "STUDIO", "TEXTURE"
    sc.display.shading.show_cavity = True
    sc.view_settings.view_transform = "Standard"
    sc.render.resolution_x = sc.render.resolution_y = size
    if not sc.camera:
        sc.camera = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(sc.camera)
        bpy.context.view_layer.update()
        pts = [o.matrix_world @ Vector(c) for o in sc.objects if o.type == "MESH" and not o.get("scan") for c in o.bound_box]
        mid = sum(pts, Vector()) / len(pts)
        rad = max((p - mid).length for p in pts)
        if body:
            mid, rad = (mid + body.center) / 2, max(rad, .6) + .25
        sc["mid"], sc["rad"] = tuple(mid), rad
    aim(sc, *views[0])


def aim(sc, yaw, pitch):
    a, b = math.radians(yaw), math.radians(pitch)
    d = Vector((math.cos(a) * math.cos(b), math.sin(a) * math.cos(b), math.sin(b)))
    sc.camera.location = Vector(sc["mid"]) + d * sc["rad"] * 3.4
    sc.camera.rotation_euler = d.to_track_quat("Z", "Y").to_euler()


def render_view(sc, tmp):
    sc.render.filepath = str(tmp)
    bpy.ops.render.render(write_still=True)
    px = oiio.ImageBuf(str(tmp)).get_pixels(oiio.FLOAT)[..., :3]
    Path(tmp).unlink()
    return px


def preview(path, body, tex=None):
    """Front, side and back renders on the scanned body, side by side."""
    sc = bpy.context.scene
    if body:
        body.mannequin()
    out = []
    for v in ((0, 8), (90, 8), (145, 25), (35, 35)):
        setup_view(sc, body, (v,), 420, tex)
        out.append(render_view(sc, Path(str(path) + ".tmp.png")))
    px = np.concatenate(out, 1).astype(np.float32)
    b = oiio.ImageBuf(oiio.ImageSpec(px.shape[1], px.shape[0], 3, oiio.UINT8)); b.set_pixels(oiio.ROI(), px); b.write(str(path))


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:]
    shots, force = None, "--force" in args
    args = [a for a in args if a != "--force"]
    if "--preview" in args:
        k = args.index("--preview"); shots = Path(args[k + 1]).resolve(); del args[k:k + 2]; shots.mkdir(parents=True, exist_ok=True)
    ns = dict(globals())
    exec(compile(Path(args[0]).read_text(encoding="utf-8"), args[0], "exec"), ns)
    jobs = [(n, fn, None) for n, fn in ns.get("MODELS", {}).items()]
    for n, fn in ns.get("FITTED", {}).items():
        kinds, bone = ns.get("FIT", {}).get(n, (TYPES, "Head"))
        jobs += [(f"{n}_{k}", fn, (k, bone)) for k in kinds]
    jobs += [(n, fn, "building") for n, fn in ns.get("BUILDINGS", {}).items()]
    bodies = {}
    for name, fn, fit in jobs:
        if len(args) > 1 and not any(name == w or name.startswith(w + "_") for w in args[1:]):
            continue
        bpy.ops.wm.read_factory_settings(use_empty=True)
        PALETTE.clear(); artkit.SPECS.clear(); SOLIDS.clear(); LAMPS.clear()
        if fit == "building":
            fn(); export_building(name)
            if shots: preview(shots / f"{name}.png", None, OUT.parent / f"map/{name}.png")
            continue
        body = None
        if fit:
            body = bodies.get(fit) or bodies.setdefault(fit, Body(*fit))
        fn(body) if fit else fn()
        if fit: gear_fit(name, body, force)
        export(name)
        if shots:
            preview(shots / f"{name}.png", body, OUT / f"{name}.png")
