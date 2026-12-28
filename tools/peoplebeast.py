# Our own creatures as bodies to dress: reads art/creatures/<name>.lua/.zan/.png back, shows them, and gives every part as something to fit a small thing on.
#   sh tools/bl.sh peoplebeast look freaks_gnome ...     pictures (four sides) to art/previews/people/beast_<name>.png and a list of its parts
#   sh tools/bl.sh peoplebeast fit [name ...]            hangs the finished things of art/models/people_b_*.lua on them and replays every pose: how deep, how far away
#   sh tools/bl.sh peoplebeast colours [name ...]        the main colours of the texture and where they are
import sys, re, json, math
from pathlib import Path
import numpy as np
ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
from peoplekit import load, save, rgb, pieces, in_

def nums(t): return np.array([float(x) for x in re.findall(r"-?\d[\d.]*(?:e-?\d+)?", t)])
class Beast:
    """Everything in metres (1 = 100 units), +X forward, +Y left, Z up, feet at 0, like the models of modelkit."""
    def __init__(s, name):
        s.name = name; t = (ROOT / f"art/creatures/{name}.lua").read_text(encoding="utf-8"); head, body = t.split("parts={", 1); s.height = float(re.search(r"height=([\d.]+)", head)[1]) / 100; s.stride = float(re.search(r"stride=([\d.]+)", head)[1]); s.poses = int(re.search(r"poses=(\d+)", head)[1])
        s.anims = {m[0]: (int(m[1]), int(m[2])) for m in re.findall(r"(\w+)=\{first=(\d+),n=(\d+)", head)}; s.parts = []
        for m in re.split(r"\{name='", body)[1:]:
            n = m.split("'", 1)[0]; g = lambda k: nums(re.search(r"[,{]" + k + r"=\{(.*?)\}\}", m)[1]) if k != "t" else nums(re.search(r",t=\{(.*?)\}", m)[1])
            s.parts.append(dict(name=n, v=g("v").reshape(-1, 3) * [.01, -.01, .01], n=g("n").reshape(-1, 3) * [1, -1, 1], uv=g("uv").reshape(-1, 2), t=g("t").astype(int).reshape(-1, 3)))
        P = np.frombuffer((ROOT / f"art/creatures/{name}.zan").read_bytes(), "<f4").reshape(s.poses, len(s.parts), 10).astype(float); s.pose = P.copy(); s.pose[..., :3] *= [.01, -.01, .01]; s.pose[..., 3:7] *= [-1, 1, -1, 1]
    def index(s, name): return next(i for i, p in enumerate(s.parts) if p["name"] == name)
    def mat(s, f, i):
        x, y, z, w = s.pose[f, i, 3:7] / np.linalg.norm(s.pose[f, i, 3:7]); R = np.array([[1-2*(y*y+z*z), 2*(x*y-z*w), 2*(x*z+y*w)], [2*(x*y+z*w), 1-2*(x*x+z*z), 2*(y*z-x*w)], [2*(x*z-y*w), 2*(y*z+x*w), 1-2*(x*x+y*y)]]); return R * s.pose[f, i, 7:10], s.pose[f, i, :3]
    def at(s, f, i, p): M, o = s.mat(f, i); return p @ M.T + o                                             # part space -> stands in the world
    def into(s, f, i, p): M, o = s.mat(f, i); return (p - o) @ np.linalg.inv(M).T                             # the other way
    def rest(s): return s.anims.get("idle", s.anims.get("walk", (0, 1)))[0]
    def alive(s): return [f for n, (a, k) in s.anims.items() for f in range(a, a + k)]

def look(name, things=(), views=((0, 8), (90, 8), (145, 25), (35, 35)), tex=None, frame=None, size=420, out=None):
    import bpy
    from mathutils import Matrix, Vector
    import modelkit as mk
    b = Beast(name); f = b.rest() if frame is None else frame; bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene
    def mesh(v, uv, t, png, key):
        me = bpy.data.meshes.new(key); me.from_pydata(v.tolist(), [], t.tolist()); u = me.uv_layers.new(); loops = np.array([l.vertex_index for l in me.loops]); u.data.foreach_set("uv", np.c_[uv[loops, 0], 1 - uv[loops, 1]].ravel()); o = bpy.data.objects.new(key, me); sc.collection.objects.link(o); [setattr(p, "use_smooth", True) for p in me.polygons]
        m = bpy.data.materials.get(str(png)) or bpy.data.materials.new(str(png)); m.use_nodes = True
        if not m.node_tree.nodes.get("tex"): n = m.node_tree.nodes.new("ShaderNodeTexImage"); n.name = "tex"; n.image = bpy.data.images.load(str(png)); n.image.alpha_mode = "NONE"; m.node_tree.nodes.active = n
        me.materials.append(m)
    for i, p in enumerate(b.parts): mesh(b.at(f, i, p["v"]), p["uv"], p["t"], tex or ROOT / f"art/creatures/{name}.png", p["name"])
    for th in things: M = thing(th["model"]); mesh(b.at(f, th["i"], M["v"]), M["uv"], M["t"], ROOT / f"art/models/{th['model']}.png", th["model"])
    pts = np.concatenate([b.at(f, i, p["v"]) for i, p in enumerate(b.parts)]); lo, hi = pts.min(0), pts.max(0); sc["mid"], sc["rad"] = tuple((lo + hi) / 2), float(np.linalg.norm(hi - lo) / 2 * .86); sc.camera = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(sc.camera); ims = []
    for v in views: mk.setup_view(sc, None, (v,), size, None); ims.append(mk.render_view(sc, ROOT / f"art/previews/people/_tmp{__import__(chr(111) + chr(115)).getpid()}.png"))
    im = np.concatenate(ims, 1)
    if out: save(im, out)
    return im, b

class Map:
    """Every pixel of a creature's texture with the place it is painted on (rest pose), so colours can be put on in 3D."""
    def __init__(s, name, size=512):
        s.b = b = Beast(name); t = load(ROOT / f"art/creatures/{name}.png", True); k = t.shape[0] // size; t = t[::1] if k <= 1 else t.reshape(size, k, size, k, 4).mean((1, 3)); s.tex, s.size = t, size; f = b.rest(); P = np.full((size, size, 3), np.nan); N = np.zeros((size, size, 3)); W = np.full((size, size), -1); A = np.zeros((size, size))
        for i, q in enumerate(b.parts):
            R, _ = b.mat(f, i); p3, n3, uv = b.at(f, i, q["v"]), q["n"] @ R.T, q["uv"] * size - .5
            for tri in q["t"]:
                u = uv[tri]; lo = np.maximum(np.floor(u.min(0)).astype(int), 0); hi = np.minimum(np.ceil(u.max(0)).astype(int), size - 1)
                if (hi < lo).any(): continue
                X, Y = np.meshgrid(np.arange(lo[0], hi[0] + 1), np.arange(lo[1], hi[1] + 1)); d = np.linalg.det(np.array([u[1] - u[0], u[2] - u[0]]))
                if abs(d) < 1e-9: continue
                b1 = ((X - u[0, 0]) * (u[2, 1] - u[0, 1]) - (Y - u[0, 1]) * (u[2, 0] - u[0, 0])) / d; b2 = ((Y - u[0, 1]) * (u[1, 0] - u[0, 0]) - (X - u[0, 0]) * (u[1, 1] - u[0, 1])) / d; e = .6 / max(abs(d) ** .5, 1); ok = (b1 > -e) & (b2 > -e) & (b1 + b2 < 1 + e); y, x = Y[ok], X[ok]; B = np.stack([1 - b1 - b2, b1, b2], -1)[ok]
                P[y, x] = B @ p3[tri]; N[y, x] = B @ n3[tri]; W[y, x] = i; A[y, x] = np.linalg.norm(np.cross(p3[tri[1]] - p3[tri[0]], p3[tri[2]] - p3[tri[0]])) / abs(d)
        s.m = W >= 0; s.i = np.nonzero(s.m); s.p, s.part, s.area, s.a = P[s.i], W[s.i], A[s.i], t[..., 3][s.i]; s.n = N[s.i] / np.maximum(np.linalg.norm(N[s.i], axis=1, keepdims=True), 1e-9); s.o = t[..., :3][s.i]
    def image(s, c):
        """The finished texture: new colours where something is painted, carried a few pixels over the edges, the glow of the eyes as it was."""
        im = s.tex.copy(); im[s.i[0], s.i[1], :3] = c; known = s.m.copy()
        for _ in range(5):
            S = np.zeros(im[..., :3].shape); K = np.zeros(known.shape)
            for d, ax in ((1, 0), (-1, 0), (1, 1), (-1, 1)): r = np.roll(known, d, ax); S += np.roll(im[..., :3], d, ax) * r[..., None]; K += r
            g = ~known & (K > 0); im[g, :3] = S[g] / K[g][:, None]; known |= g
        return im

def thing(model):
    t = (ROOT / f"art/models/{model}.lua").read_text(); g = lambda k: nums(re.search(r"[,{]" + k + r"=\{(.*?)\}\}", t)[1]) if k != "t" else nums(re.search(r",t=\{(.*?)\}", t)[1]); return dict(v=g("v").reshape(-1, 3) * [.01, -.01, .01], uv=g("uv").reshape(-1, 2), t=g("t").astype(int).reshape(-1, 3))

if __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:]
    if a[0] == "look":
        for n in a[1:]:
            im, b = look(n, out=ROOT / f"art/previews/people/beast_{n}.png"); f = b.rest(); print(f"== {n}  height {b.height:.2f}  {' '.join(b.anims)}")
            for i, p in enumerate(b.parts): q = b.at(f, i, p["v"]); print(f"   {p['name']:10} {len(p['v']):5}  x {q[:, 0].min():5.2f} {q[:, 0].max():5.2f}  y {q[:, 1].min():5.2f} {q[:, 1].max():5.2f}  z {q[:, 2].min():5.2f} {q[:, 2].max():5.2f}")
    elif a[0] == "colours":
        from artkit import rgb2hsv
        for n in a[1:]:
            m = Map(n); h, q, v = rgb2hsv(m.o); w = m.area; key = np.where(q < .22, 100 + (v > .12) + (v > .33), np.where(v < .06, 100, np.round(h * 14) % 14)); print(f"== {n}")
            for k in sorted(set(key.tolist()), key=lambda k: -w[key == k].sum())[:7]:
                g = key == k; s = w[g].sum() / w.sum()
                if s < .025: continue
                who = sorted(((w[g & (m.part == i)].sum(), m.b.parts[i]["name"]) for i in range(len(m.b.parts))), reverse=True)[:4]; z = m.p[g, 2]; print(f"   {s:4.0%} hsv {np.median(h[g]):.2f} ({np.percentile(h[g], 4):.2f}-{np.percentile(h[g], 96):.2f}) {np.median(q[g]):.2f} {np.median(v[g]):.2f}  rgb {np.round(np.median(m.o[g], 0), 2)}  z {np.percentile(z, 3):.2f}-{np.percentile(z, 97):.2f}  {', '.join(f'{p} {x / w[g].sum():.0%}' for x, p in who if x > .08 * w[g].sum())}")
    elif a[0] in ("fit", "atlas", "wear"):
        from mathutils.bvhtree import BVHTree
        PL = json.loads((ROOT / "art/models/people_b_places.json").read_text()); want = a[1:]; by = {}
        for k in sorted(PL): n = k[9:].rsplit("_", 1)[0]; by.setdefault(n, []).append(k)
        by = {n: l for n, l in by.items() if not want or n in want}
        if a[0] == "fit":
            for n, l in by.items():
                b = Beast(n)
                for k in l:
                    M = thing(k); i = PL[k]; tree = pieces(M["v"], M["t"], BVHTree); lo = np.min([q[1] for q in tree], 0); hi = np.max([q[2] for q in tree], 0); worst, bad, tot, when, who = 0, 0, 0, "", ""
                    own = np.concatenate([b.parts[i]["v"], b.parts[i]["v"][b.parts[i]["t"]].mean(1)]); own = own[((own > lo) & (own < hi)).all(1)]; d0 = max([0] + [in_(tree, p) for p in own])
                    for an, (f0, c) in b.anims.items():
                        for f in range(f0, f0 + c):
                            d = 0; tot += 1
                            for j, q in enumerate(b.parts):
                                if j == i: continue
                                p = b.into(f, i, b.at(f, j, q["v"])); p = np.concatenate([p, p[q["t"]].mean(1)]); p = p[((p > lo) & (p < hi)).all(1)]
                                for x in p:
                                    e = in_(tree, x)
                                    if e > d: d = e; name = q["name"]
                            if d > .012: bad += 1
                            if d > worst: worst, when, who = d, an, name
                    print(f"{'BAD ' if worst > .02 or d0 > .035 else 'ok  '}{k[9:]:32} on {b.parts[i]['name']:14} own skin {d0 * 100:4.1f}  others {worst * 100:4.1f} {when} {who}  in {bad} of {tot} poses", flush=True)
        if a[0] == "wear":
            for n, l in by.items(): save(np.concatenate([look(n, [dict(model=k, part=Beast(n).parts[PL[k]]["name"], i=PL[k])], views=((25, 14), (155, 24)), size=300)[0] for k in l], 1) * 1.15, ROOT / f"art/previews/people/wear_{n}.png"); print("WEAR", n, [k.rsplit("_", 1)[1] for k in l], flush=True)
        if a[0] == "atlas":
            from peoplekit import half
            GROUP = lambda n: n.split("_")[0] if "_" in n else "example"; out = ROOT / "mods/ZombievillePlus/packs/people/art"; groups = {}; [f.unlink() for f in out.glob("b_*.lua")]; [f.unlink() for f in out.glob("b_*_things*.png")]
            for n, l in by.items(): groups.setdefault(GROUP(n), []).extend(l)
            for g, l in groups.items():
                for s0 in range(0, len(l), 4):
                    big = np.zeros((512, 512, 3))
                    for q, k in enumerate(l[s0:s0 + 4]):
                        t = load(ROOT / f"art/models/{k}.png")
                        while len(t) > 256: t = half(t)
                        x, y = q % 2, q // 2; big[y * 256:y * 256 + 256, x * 256:x * 256 + 256] = t; text = (ROOT / f"art/models/{k}.lua").read_text().replace("return {", f"return {{sheet={s0 // 4 + 1},part={PL[k] + 1},", 1); u, v = text.split("uv={", 1); uv, rest = v.split("}}", 1); w = (nums(uv).reshape(-1, 2).clip(.004, .996) + [x, y]) / 2
                        (out / f"b_{k[9:]}.lua").write_text(u + "uv={" + ",".join("{%.5g,%.5g}" % tuple(z) for z in w) + "}" + rest)
                    save(big, out / f"b_{g}_things{s0 // 4 + 1}.png")
                print(f"ATLAS {g}: {len(l)} things")
