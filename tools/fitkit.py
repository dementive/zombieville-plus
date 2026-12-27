"""HARD RULE: hats, gear and clothing never cut into a body and never float off it. This file seats gear on real surfaces
and checks every baked frame. creaturekit and modelkit run the check themselves and refuse to export a bad fit.

  wear("hat", objs)                      mark objects as something WORN (do this for every accessory and garment)
  settle(objs, body, at, tilt=(roll, pitch), up=None)
                                         in pose(): lower gear onto `body` above the point `at` until it just touches.
                                         It turns with the surface underneath. Gear needs an open underside (see hat()).
  conform(obj, bodies, gap=.012)         in build() or pose(): push every point of a garment out of the bodies
  fly(objs, start, land, t, height=1.2, turns=1)
                                         in pose(): gear thrown off, spinning, landing upright on the ground (great for deaths)
  drape(points, bodies, r)               the same for a list of points (chains, straps, ribbons) before making the mesh
  wear("sash", objs, loose=.10)          allow gear to hang this far away from the body (capes, dangling things)
  o["hidden"] = 1                        in pose(): nobody can see this gear now (its owner ducked into a car, a coffin, the ground),
                                         so this frame does not count. Set it back to 0 in every other pose.
  clear(objs, bodies, out, only=None)    in pose(): how far things HELD in a hand (or the hand itself) must move along `out` so that they
                                         do not cut into the bodies; 0 = free already. Add it to the hand's place and lay the arm again.
                                         only(o, points) -> mask looks at a part of an object only (a forearm without its elbow).
Embedded parts (teeth, thorns, eyes, bones stuck in jelly) are part of the body: do not wear() them.
"""
import math
import numpy as np
import bpy
from mathutils import Vector, Matrix, Quaternion
from mathutils.bvhtree import BVHTree

GAP, CUT, FLOAT = .004, .006, .030          # resting gap, deepest allowed cut, furthest allowed gap (1 = 100 game units)


def wear(name, objs, loose=0):
    objs = list(objs) if isinstance(objs, (list, tuple)) else [objs]
    for o in objs: o["worn"], o["loose"] = name, float(loose)
    return objs


def _world(o):
    me = o.data; co = np.empty(len(me.vertices) * 3); me.vertices.foreach_get("co", co); M = np.array(o.matrix_world)
    return co.reshape(-1, 3) @ M[:3, :3].T + M[:3, 3]

def _tris(o):
    me = o.data; me.calc_loop_triangles(); t = np.empty(len(me.loop_triangles) * 3, int); me.loop_triangles.foreach_get("vertices", t); return t.reshape(-1, 3)

class Solid:
    def __init__(s, o):
        s.o, s.v, s.t = o, _world(o), _tris(o); s.lo, s.hi = s.v.min(0), s.v.max(0)
        s.tree = BVHTree.FromPolygons(s.v.tolist(), s.t.tolist())
    def near(s, other, pad=.05): return bool((s.lo - pad < other.hi).all() and (other.lo - pad < s.hi).all())
    def samples(s):
        a, b, c = (s.v[s.t[:, i]] for i in range(3)); return np.concatenate([s.v, (a + b) / 2, (b + c) / 2, (a + c) / 2, (a + b + c) / 3])
    def depth(s, p):
        """How deep inside this closed shape a point is (negative = outside, by that distance)."""
        q, n, _, d = s.tree.find_nearest(p)
        if q is None: return -9
        inside = (Vector(p) - q).dot(n) < 0
        if inside:                                                 # confirm by counting crossings; thin shapes fool the normal
            o, k, up = Vector(p), 0, Vector((.137, .211, .967)).normalized()
            for _ in range(24):
                h = s.tree.ray_cast(o, up)[0]
                if h is None: break
                k += 1; o = h + up * 1e-5
            inside = k % 2 == 1
        return d if inside else -d

def solids(objs):
    bpy.context.view_layer.update(); return [Solid(o) for o in objs]


def settle(objs, body, at, tilt=(0, 0), up=None, reach=.12):
    """Rest gear on `body`. Gear is modelled at the origin with +Z up. Returns the axis it ended up on."""
    bodies = body if isinstance(body, (list, tuple)) else [body]
    S = solids(bodies); at = Vector(at)
    if up is None:                                                 # average facing of the surface under the gear
        n = Vector()
        for i in range(12):
            for r in (reach * .5, reach):
                a = i * math.tau / 12; o = at + Vector((math.cos(a) * r, math.sin(a) * r, 3))
                best = max((h for h in (s.tree.ray_cast(o, Vector((0, 0, -1))) for s in S) if h[0]), key=lambda h: h[0].z, default=None)
                if best: n += best[1]
        up = n.normalized() if n.length > .1 else Vector((0, 0, 1))
    up = Vector(up).normalized()
    q = Vector((0, 0, 1)).rotation_difference(up) @ Quaternion((1, 0, 0), tilt[0]) @ Quaternion((0, 1, 0), tilt[1])
    start = at + up * 2.0
    for o in objs:
        o.rotation_mode = "QUATERNION"
        if o.parent: W = o.parent.matrix_world.inverted() @ Matrix.LocRotScale(start, q, None); o.location, o.rotation_quaternion, _ = W.decompose()
        else: o.location, o.rotation_quaternion = start, q
    bpy.context.view_layer.update()
    # first contact along -up, tested both ways (gear points against body, body points against gear)
    best = 9.0
    for g in solids(objs):
        for p in g.samples():
            for s in S:
                h = s.tree.ray_cast(Vector(p), -up, 4)
                if h[0] is not None: best = min(best, h[3])
        c = Vector((g.lo + g.hi) / 2); rad = max(g.hi - g.lo)
        for s in S:
            P = s.samples(); rel = P - np.array(c); rel = rel - np.outer(rel @ np.array(up), np.array(up))
            for p in P[(rel ** 2).sum(1) < rad ** 2]:
                h = g.tree.ray_cast(Vector(p), up, 4)
                if h[0] is not None: best = min(best, h[3])
    if best > 8: raise SystemExit("settle(): nothing under the gear; check `at`")
    for o in objs:
        d = -up * (best - GAP); o.location = o.location + (o.parent.matrix_world.to_3x3().inverted() @ d if o.parent else d)
    bpy.context.view_layer.update()
    return up


def fly(objs, start, land, t, height=1.2, turns=1.0, axis=(1, 0, 0)):
    """Gear leaves the body at t=0 (world matrix `start`) and lands upright at `land` at t=1. It is allowed to be far away."""
    t = max(0, min(1, t)); p0, q0, _ = start.decompose(); p = p0.lerp(Vector(land), t) + Vector((0, 0, 4 * height * t * (1 - t)))
    q = Quaternion(Vector(axis), turns * math.tau * t) @ q0.slerp(Quaternion(), t)
    bpy.context.view_layer.update()
    for o in objs:
        o["loose"] = 9.0; M = Matrix.LocRotScale(p, q, None); o.matrix_basis = o.parent.matrix_world.inverted() @ M if o.parent else M


def _push(p, S, gap):
    p = Vector(p)
    for _ in range(12):
        worst = None
        for s in S:
            q, n, _, d = s.tree.find_nearest(p)
            k = d if (p - q).dot(n) >= 0 else -d
            if k < gap - 1e-4 and (worst is None or k < worst[0]): worst = (k, q, n)
        if not worst: break
        p = worst[1] + worst[2] * (gap + .0005)
    return p

def drape(points, bodies, r):
    S = solids(bodies if isinstance(bodies, (list, tuple)) else [bodies]); return [_push(p, S, r + GAP) for p in points]

def conform(obj, bodies, gap=.012):
    S = solids(bodies if isinstance(bodies, (list, tuple)) else [bodies]); bpy.context.view_layer.update(); I = obj.matrix_world.inverted()
    for v in obj.data.vertices: v.co = I @ _push(obj.matrix_world @ v.co, S, gap)
    obj.data.update()


def dense(s, step=.07):
    """Points all over a Solid, also in the middle of big flat triangles (blades, planks)."""
    out = [s.v]; a, b, c = (s.v[s.t[:, i]] for i in range(3)); L = np.max([np.linalg.norm(a - b, axis=1), np.linalg.norm(b - c, axis=1), np.linalg.norm(a - c, axis=1)], 0); N = np.clip(np.ceil(L / step), 1, 16).astype(int)
    for n in range(2, 17):
        m = N == n
        if m.any(): out += [(a[m] * i + b[m] * j + c[m] * (n - i - j)) / n for i in range(n + 1) for j in range(n + 1 - i) if max(i, j, n - i - j) < n]
    return np.concatenate(out)

def closed(o):
    """Does the mesh have an inside? A small hole (a neck, the end of a lathe) does not matter. Remembered on the object."""
    if "shut" not in o:
        n = {}
        for f in o.data.polygons:
            for e in f.edge_keys: n[e] = n.get(e, 0) + 1
        o["shut"] = int(sum(k != 2 for k in n.values()) <= .08 * len(n))
    return bool(o["shut"])

def clear(objs, bodies, out, only=None, gap=.008, tries=8):
    A, B = solids(objs), [b for b in solids(bodies) if closed(b.o)]; out = np.array(Vector(out).normalized()); d = 0.0
    P = [dense(a) for a in A]
    if only: M = [only(a.o, p) for a, p in zip(A, P)]; P = [p if m is None else p[m] for p, m in zip(P, M)]; A = [a if m is None else None for a, m in zip(A, M)]
    inside = lambda p, s, by: p[((p > s.lo + by - .02) & (p < s.hi + by + .02)).all(1)]
    for _ in range(tries):
        deep = -9
        for a, p in zip(A, P):
            for b in B:
                deep = max([deep] + [b.depth(q + out * d) for q in inside(p, b, -out * d)])
                if a and closed(a.o): deep = max([deep] + [a.depth(q - out * d) for q in inside(b.v, a, out * d)])
        if deep + gap < 1e-3: break
        d += deep + gap
    return d


class Checker:
    """Looks at every pose; remembers the worst cut and the widest gap for each worn thing."""
    def __init__(s): s.cut, s.gap, s.poses = {}, {}, 0
    def look(s, where):
        objs = [o for o in bpy.context.scene.objects if o.type == "MESH" and not o.get("scan")]; worn = [o for o in objs if o.get("worn") and not o.get("hidden")]
        if not worn: return
        s.poses += 1; W, B = solids(worn), solids([o for o in objs if not o.get("worn") or o.get("hidden")])
        for name in dict.fromkeys(o["worn"] for o in worn):
            key = (name, where.split()[0]); mine = [w for w in W if w.o["worn"] == name]; rest = B + [w for w in W if w.o["worn"] != name]; closest = 9.0
            for g in mine:
                pts = None
                for b in rest:
                    if not g.near(b): continue
                    pts = g.samples() if pts is None else pts
                    P = pts[((pts > b.lo - .05) & (pts < b.hi + .05)).all(1)]
                    d = [b.depth(p) for p in P]
                    if d: closest = min(closest, -max(d))
                    deep = max(d, default=-9)
                    if b.tree.overlap(g.tree):                      # surfaces cross somewhere: measure from the other side too
                        Q = b.samples(); Q = Q[((Q > g.lo - .01) & (Q < g.hi + .01)).all(1)]; deep = max([deep] + [g.depth(p) for p in Q]); closest = min(closest, 0)
                    if deep > s.cut.get(key, (CUT,))[0]: s.cut[key] = (deep, where, b.o.name)
            loose = max(g.o["loose"] for g in mine)
            if closest > max(FLOAT, loose) and closest > s.gap.get(key, (0,))[0]: s.gap[key] = (closest, where)
    def problems(s):
        far = lambda d: f"{d * 100:.1f} units" if d < 5 else "far"
        return [f"{n[0]} cuts {far(d)} into {b} ({w})" for n, (d, w, b) in s.cut.items()] + [f"{n[0]} floats {far(d)} away ({w})" for n, (d, w) in s.gap.items()]
    def verdict(s, name, force=False):
        bad = s.problems()
        if bad:
            print(f"FIT BAD {name}: " + "; ".join(bad))
            if not force: raise SystemExit(f"{name} was NOT exported. Use settle(), conform() or drape() (tools/fitkit.py), or look at it with --force.")
        elif s.poses: print(f"FIT ok {name}: everything worn touches the body and never cuts into it, in all {s.poses} poses")
