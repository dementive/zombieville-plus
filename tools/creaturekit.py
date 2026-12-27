"""Original creatures with their own bodies and animations, no Unreal Editor needed.
  sh tools/bl.sh creaturekit art/creature_src/file.py [name ...] [--preview art/previews] [--force]
  ... name --still folder [anim t]      only paint it and render one pose large from four sides (quick, exports nothing)
  ... name --still folder all           the same for a sheet of all animations, or of some: walk,death

A creature is a set of PARTS that move, turn and stretch (like a puppet), animated by your pose() code. The game blends
between the baked poses on every rendered frame, so motion is smooth at any frame rate. A creature file defines:

  class Spider:
      ANIMS = {"walk": (.6, True), "idle": (1.4, True), "attack": (.5, False), "death": (.8, False)}   # seconds, loops?
      STRIDE = 70                      # game units it travels during ONE walk cycle, so the feet never slide
      SCALE = 1                        # resize the finished creature (model at any handy size)
      TEXTURE = 512                    # 1024 for bosses and anything with fine detail
      def build(self): ...             create objects and paint() them (tools/artkit.py)
      def pose(self, anim, t): ...     move/turn/scale the objects for time t (0..1); called fresh for every pose
  CREATURES = {"spider": Spider}

Rules
  * pose() may change location, rotation and scale only, never the vertices. Bending things: limb() + pose_limb().
    Squash and stretch: scale. Parent things to empties to move them together. No shear: do not rotate a child inside a
    parent that is scaled unevenly.
  * Things that never move relative to each other become one part. Aim for under 25 parts, at most 40; ~6000 triangles.
  * attack, hurt and death should START from the idle pose. Useful names: idle walk attack hurt death special spawn.
    "spawn" replaces climbing out of the ground: start hidden or far away, end in the idle pose. Its height and that of "death" do
    not count as the creature's height, so it may fall from the sky.
  * Accessories and clothes: wear() + settle()/conform()/drape() from tools/fitkit.py. Nothing worn may cut into the
    body or float.
  * SIZE: ordinary enemies are no taller or wider than the zombies next to them. Only bosses are big.
Units: 1 = 100 game units, origin on the GROUND under the body, facing +X, Z up. A normal zombie is ~1.4 tall, the brute ~1.9.
Output: art/creatures/<name>.lua (parts and index), <name>.zan (motion), <name>.png (texture).
"""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from modelkit import *
from modelkit import PALETTE
from fitkit import *
import fitkit
OUT = Path(__file__).resolve().parent.parent / "art/creatures"
RATE = 30                                                          # stored poses per second; the game fills in the rest


def pivot(name, parent=None):
    """An invisible handle to parent things to."""
    e = bpy.data.objects.new(name, None); bpy.context.scene.collection.objects.link(e); e.parent = parent
    return e

def limb(lengths, radii, n=9):
    """A jointed limb: one rounded piece per length, overlapping at the joints like an action figure. radii has one
    entry per joint (lengths + 1), or a (start, middle, end) triple per piece. Pose it with pose_limb()."""
    out = []
    for i, L in enumerate(lengths):
        a, m, b = radii[i] if isinstance(radii[i], (tuple, list)) else (radii[i], (radii[i] + radii[i + 1]) / 2 * 1.06, radii[i + 1])
        pts = [(-a * .92, a * .38), (-a * .55, a * .83), (0, a)] + [(L * .5, m)] + [(L, b), (L + b * .55, b * .83), (L + b * .92, b * .38)]
        o = tube([(x, 0, 0) for x, _ in pts], [r for _, r in pts], n); o["len"] = float(L); out.append(o)
    return out

def pose_limb(pieces, joints, up=(0, 0, 1), stretch=True):
    """Lay the pieces of a limb along a list of joints (one more than pieces)."""
    for o, a, b in zip(pieces, joints, joints[1:]):
        a, b = Vector(a), Vector(b); x = b - a; L = max(x.length, 1e-4); x /= L; z = Vector(up); z = z - x * z.dot(x)
        z = z.normalized() if z.length > 1e-3 else x.orthogonal().normalized(); y = z.cross(x)
        o.rotation_mode = "QUATERNION"; o.location = a; o.rotation_quaternion = Matrix((x, y, z)).transposed().to_quaternion(); o.scale = (L / o["len"] if stretch else 1, 1, 1)


def bake(name, cls, force=False):
    c = cls(); c.build()
    first = next(iter(cls.ANIMS)); c.pose(first, 0)
    OUT.mkdir(parents=True, exist_ok=True)
    plain_to_paint(); artkit.render_texture(OUT / f"{name}.png", getattr(cls, "TEXTURE", 512))
    C, index, fit = Corners(), [], fitkit.Checker(); size = getattr(cls, "SCALE", 1)
    shape = lambda o: (lambda a: (o.data.vertices.foreach_get("co", a), a)[1])(np.empty(len(o.data.vertices) * 3))
    rest, M, total, low, high = [shape(o) for o in C.objs], [], 0, 9, 0
    for anim, (secs, loop, *_) in cls.ANIMS.items():
        n = max(2, round(secs * RATE)); index.append((anim, total, n, secs, loop)); total += n
        for i in range(n):
            c.pose(anim, i / n if loop else i / (n - 1)); bpy.context.view_layer.update()
            for o, r in zip(C.objs, rest):
                now = shape(o)
                if len(now) != len(r) or np.abs(now - r).max() > 1e-5: raise SystemExit(f"{name}: the shape of '{o.name}' changes in {anim}. Move, turn or scale it instead (see limb()).")
            M.append([np.array(o.matrix_world) for o in C.objs]); fit.look(f"{anim} frame {i}")
            z = [(np.array(o.bound_box) @ m[2, :3] + m[2, 3]) for o, m in zip(C.objs, M[-1])]; high = max(high, max(q.max() for q in z) if anim not in ("spawn", "death") else 0); low = min(low, min(q.min() for q in z))
    fit.verdict(name, force)
    M = np.array(M)                                                # pose, object, 4, 4
    parts = []                                                     # [reference object, [(object, its fixed place in the part)]]
    for k in range(len(C.objs)):
        for ref, members in parts:
            A = np.linalg.inv(M[:, ref]) @ M[:, k]
            if np.abs(A - A[0]).max() < 2e-4: members.append((k, A[0])); break
        else: parts.append((k, [(k, np.eye(4))]))
    if len(parts) > 40: raise SystemExit(f"{name}: {len(parts)} moving parts, at most 40. Parent small things together.")
    f = lambda rows: ",".join("{" + ",".join(f"{x:.4g}" for x in r) + "}" for r in rows)
    text, tris, verts, start = [], 0, 0, np.cumsum([0] + [len(r[0]) for r in C.reps]); face = np.searchsorted(start, C.t[:, 0], side="right") - 1
    for ref, members in parts:
        V, N, U, T, base = [], [], [], [], 0
        for k, A in members:
            rep, vi = C.reps[k]; me = C.objs[k].data; cn = np.empty(len(me.loops) * 3); me.corner_normals.foreach_get("vector", cn); R = np.linalg.inv(A[:3, :3]).T
            V.append(rest[k].reshape(-1, 3)[vi] @ A[:3, :3].T + A[:3, 3]); q = cn.reshape(-1, 3)[rep] @ R.T; N.append(q / np.maximum(np.linalg.norm(q, axis=1, keepdims=True), 1e-9))
            U.append(C.uv[start[k]:start[k + 1]]); T.append(C.t[face == k] - start[k] + base); base += len(rep)
        V, N, U, T = map(np.concatenate, (V, N, U, T)); tris += len(T); verts += len(V)
        text.append(f"{{name='{C.objs[ref].name}',v={{{f(V * [100 * size, -100 * size, 100 * size])}}},n={{{f(N * [1, -1, 1])}}},uv={{{f(U)}}},t={{{','.join(map(str, T.ravel()))}}}}}")
    data = np.empty((total, len(parts), 10), "<f4")
    for j, (ref, _) in enumerate(parts):
        last = None
        for i in range(total):
            loc, q, s = Matrix(M[i, ref]).decompose(); back = np.array(Matrix.LocRotScale(loc, q, s))
            if np.abs(back - M[i, ref]).max() > .02: raise SystemExit(f"{name}: '{C.objs[ref].name}' is sheared. Do not rotate a child inside an unevenly scaled parent.")
            if last and q.dot(last) < 0: q = -q
            last = q; data[i, j] = (loc.x * 100 * size, -loc.y * 100 * size, loc.z * 100 * size, -q.x, q.y, -q.z, q.w, s.x, s.y, s.z)
    (OUT / f"{name}.zan").write_bytes(data.tobytes())
    anims = ",".join(f"{a}={{first={s},n={n},secs={t},loop={'true' if l else 'false'}}}" for a, s, n, t, l in index)
    (OUT / f"{name}.lua").write_text(f"return {{name='{name}',poses={total},height={high * 100 * size:.1f},stride={getattr(cls, 'STRIDE', 0)},anims={{{anims}}},parts={{\n" + ",\n".join(text) + "}}\n")
    print(f"CREATURE {name}: {len(parts)} parts, {tris} triangles, {verts} vertices, {total} poses, {high * size:.2f} tall" + (f"; WARNING goes {-low * 100 * size:.0f} units under the ground" if low < -.06 else ""))
    return c


def sheet(name, c, folder):
    """One row per animation, six moments each."""
    import modelkit
    sc = bpy.context.scene; rows = []
    for anim, (_, loop, *_) in c.ANIMS.items():
        row = []
        for i in range(6):
            c.pose(anim, i / 6 if loop else i / 5)
            modelkit.setup_view(sc, None, ((30, 18),), 300, OUT / f"{name}.png")
            row.append(modelkit.render_view(sc, folder / f"_{name}.png"))
        rows.append(np.concatenate(row, 1))
    px = np.concatenate(rows).astype(np.float32)
    b = oiio.ImageBuf(oiio.ImageSpec(px.shape[1], px.shape[0], 3, oiio.UINT8)); b.set_pixels(oiio.ROI(), px); b.write(str(folder / f"{name}.png"))


def still(name, cls, folder, anim, t):
    import modelkit
    c = cls(); c.build(); c.pose(next(iter(cls.ANIMS)), 0); plain_to_paint(); tex = folder / f"_{name}_tex.png"; artkit.render_texture(tex, 512); sc = bpy.context.scene; out = []
    bpy.context.view_layer.update(); low = [o for o in sc.objects if o.type == "MESH" and max((o.matrix_world @ Vector(q)).z for q in o.bound_box) < 0]      # things waiting underground do not count for the framing
    for o in low: o["scan"] = 1
    modelkit.setup_view(sc, None, ((0, 0),), 64, tex)
    for o in low: del o["scan"]
    if anim == "all" or "," in anim:
        for a in cls.ANIMS if anim == "all" else [a for a in anim.split(",") if a]:
            row = []
            for i in range(8): c.pose(a, i / 8 if cls.ANIMS[a][1] else i / 7); modelkit.setup_view(sc, None, ((35, 20),), 240, tex); row.append(modelkit.render_view(sc, folder / f"_{name}.png"))
            out.append(np.concatenate(row, 1))
        px = np.concatenate(out).astype(np.float32); tex.unlink(); b = oiio.ImageBuf(oiio.ImageSpec(px.shape[1], px.shape[0], 3, oiio.UINT8)); b.set_pixels(oiio.ROI(), px); b.write(str(folder / f"{name}_anims.png"))
        return print(f"STILL {name}: {folder / (name + '_anims.png')}")
    c.pose(anim, t)
    for v in ((25, 14), (90, 8), (205, 25), (0, 42)):
        modelkit.setup_view(sc, None, (v,), 640, tex); out.append(modelkit.render_view(sc, folder / f"_{name}.png"))
    px = np.concatenate([np.concatenate(out[:2], 1), np.concatenate(out[2:], 1)]).astype(np.float32); tex.unlink()
    b = oiio.ImageBuf(oiio.ImageSpec(px.shape[1], px.shape[0], 3, oiio.UINT8)); b.set_pixels(oiio.ROI(), px); b.write(str(folder / f"{name}_still.png"))
    n = sorted(((sum(len(q.vertices) - 2 for q in o.data.polygons), o.name) for o in sc.objects if o.type == "MESH"), reverse=True)
    print(f"STILL {name}: {sum(k for k, _ in n)} triangles, {folder / (name + '_still.png')}\n  the heaviest: " + ", ".join(f"{b} {k}" for k, b in n[:14]))


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:]
    shots, force = None, "--force" in args
    one = None
    if "--still" in args:
        k = args.index("--still"); one = [Path(args[k + 1]).resolve()] + (args[k + 2:k + 4] + ["idle", "0"][len(args[k + 2:k + 4]):]); del args[k:]; one[0].mkdir(parents=True, exist_ok=True)
    args = [a for a in args if a != "--force"]
    if "--preview" in args:
        k = args.index("--preview"); shots = Path(args[k + 1]).resolve(); del args[k:k + 2]; shots.mkdir(parents=True, exist_ok=True)
    ns = dict(globals())
    exec(compile(Path(args[0]).read_text(encoding="utf-8"), args[0], "exec"), ns)
    for name, cls in ns["CREATURES"].items():
        if len(args) == 1 or name in args[1:]:
            bpy.ops.wm.read_factory_settings(use_empty=True); PALETTE.clear(); artkit.SPECS.clear()
            if one: still(name, cls, one[0], one[1], float(one[2])); continue
            c = bake(name, cls, force)
            if shots:
                sheet(name, c, shots)
