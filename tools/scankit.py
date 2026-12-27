"""Scanned bodies of the real characters, for fitting gear in Blender (used by modelkit.py).

body = Body("Slow", "Head") gives the scanned surface in the bone's own fitting frame:
  origin = the bone, +X = the way the character faces, +Y = the character's LEFT, +Z = up,
  1 unit = 100 game units. A model built in this frame attaches with NO offsets.
Helpers: body.surface(azimuth, height), body.hit(origin, direction), body.top(), body.mannequin().
Azimuth in degrees: 0 = face, 90 = its left side, 180 = back of the head, -90 = its right side.
"""
import json, math
from pathlib import Path
import numpy as np
from mathutils import Vector, Quaternion
from mathutils.bvhtree import BVHTree
SCANS = Path(__file__).resolve().parent.parent / "art/scans"
TYPES = ("Basic", "Fast", "Slow", "Boomer", "Spitter")


def rot(q, v):
    x, y, z, w = q
    u = np.array([x, y, z])
    return v + 2 * np.cross(u, np.cross(u, v) + w * v)


class Body:
    def __init__(self, kind, bone="Head"):
        m = json.load(open(SCANS / f"{kind}.json"))["result"]
        n, f = m["n"], math.tan(math.radians(m["fov"] / 2))
        b, r = m["bones"][bone], m["rest"][bone]
        qi = np.array(b["q"]) * [-1, -1, -1, 1]
        self.kind, self.bone = kind, bone
        V, T, C = [], [], []
        ax = (np.arange(n) + .5) / n * 2 - 1
        X, Y = np.meshgrid(ax, -ax)
        for v in m["views"]:
            d = np.fromfile(SCANS / v["file"], "<f4").reshape(n, n)
            P = np.array(v["p"]) + d[..., None] * (np.array(v["f"]) + X[..., None] * f * np.array(v["r"]) + Y[..., None] * f * np.array(v["u"]))
            P = rot(qi, P - b["p"]) / np.array(b["s"])      # into the bone's space...
            P = rot(np.array(r["q"]), P)                      # ...then upright, facing +X
            P = P * [.01, -.01, .01]                          # Unreal is left-handed
            ok, base = d < 2000, len(V) and sum(map(len, V))
            V.append(P.reshape(-1, 3))
            C.append(np.fromfile(SCANS / v["file"].replace(".f32", ".rgb"), "u1").reshape(-1, 3) / 255.0)
            i = np.arange(n * n).reshape(n, n)
            for a, c, e in ((i[:-1, :-1], i[1:, :-1], i[:-1, 1:]), (i[1:, 1:], i[:-1, 1:], i[1:, :-1])):
                dd = np.stack([d.flat[a], d.flat[c], d.flat[e]])
                good = (dd < 2000).all(0) & (dd.max(0) - dd.min(0) < 9)
                T.append(np.stack([a[good], c[good], e[good]], -1) + base)
        self.v, self.t, self.rgb = np.concatenate(V), np.concatenate(T), np.concatenate(C)
        self.bones = {}
        for name, o in m["rest"].items():
            self.bones[name] = Vector((np.array(o["p"]) - r["p"]) * [.01, -.01, .01])
        used = np.unique(self.t)
        self.pts = self.v[used]
        self.tree = BVHTree.FromPolygons([Vector(p) for p in self.v], self.t.tolist())
        self.center = self._center()

    def _center(self):
        """Middle of the skull: centre of the scanned points well above the bone."""
        if self.bone != "Head":
            return Vector((0, 0, 0))
        zmax = self.top()
        p = self.pts[(self.pts[:, 2] > zmax * .45) & (np.hypot(self.pts[:, 0], self.pts[:, 1]) < .6)]
        lo, hi = np.percentile(p, 2, axis=0), np.percentile(p, 98, axis=0)
        return Vector(((lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2, zmax * .6))

    def top(self):
        """Height of the top of whatever is on the head. The Spitter wears a HAT and the Boomer has a top-knot,
        so never place headgear from this: use eyes()."""
        p = self.pts[np.hypot(self.pts[:, 0], self.pts[:, 1]) < .35]
        return float(np.percentile(p[:, 2], 99.7))

    def eyes(self):
        """Height of the eyes above the bone: the reliable anchor for headgear. The forehead starts ~.11 higher."""
        return (self.bones["L_Eye"].z + self.bones["R_Eye"].z) / 2

    def wrap(self, low, high, n=24, gap=.01):
        """n points at height `low`, far enough out that a band from low to high clears everything between
        (skull, hat brim, hair). Use it for crowns, helmets, headbands, collars and belts."""
        c = self.center
        p = self.pts[(self.pts[:, 2] > low) & (self.pts[:, 2] < high)]
        d = p[:, :2] - [c.x, c.y]
        r, a = np.hypot(d[:, 0], d[:, 1]), np.arctan2(d[:, 1], d[:, 0])
        rad = []
        for i in range(n):
            t = i * math.tau / n
            near = np.abs((a - t + math.pi) % math.tau - math.pi) < math.tau / n
            rad.append(np.percentile(r[near], 97) if near.any() else 0)
        rad = np.array(rad)
        rad = np.maximum(rad, (np.roll(rad, 1) + np.roll(rad, -1)) / 2) + gap
        return [Vector((c.x + rad[i] * math.cos(i * math.tau / n), c.y + rad[i] * math.sin(i * math.tau / n), low)) for i in range(n)]

    def hit(self, origin, direction, reach=3, spread=.06):
        """First skin point from outside, and its outward normal: (point, normal) or None.
        Uses the median of a small patch of rays, so a tuft of hair or a scan hole cannot throw it off."""
        o, d = Vector(origin), Vector(direction).normalized()
        s = d.orthogonal().normalized()
        u, got = d.cross(s), []
        for r, k in ((0, 1), (.5, 6), (1, 10)):
            for i in range(k):
                a = i * math.tau / k
                p, n, _, dist = self.tree.ray_cast(o + (s * math.cos(a) + u * math.sin(a)) * r * spread, d, reach)
                if p is not None:
                    got.append((dist, n if n.dot(d) < 0 else -n))
        if len(got) < 6:
            return None
        mid = sorted(g[0] for g in got)[len(got) // 2]
        n = sum((g[1] for g in got if abs(g[0] - mid) < spread), Vector())
        return o + d * mid, (n.normalized() if n.length > .1 else -d)

    def surface(self, azimuth, height, tilt=0):
        """Skin point at an azimuth and a height above the bone, looking in at the skull's axis.
        tilt > 0 looks down from above (degrees), good for the upper sides of the head."""
        a, t = math.radians(azimuth), math.radians(tilt)
        out = Vector((math.cos(a) * math.cos(t), math.sin(a) * math.cos(t), math.sin(t)))
        at = Vector((self.center.x, self.center.y, height))
        return self.hit(at + out * 1.5, -out)

    def ring(self, height, n=24, tilt=0):
        """n skin points around the head at one height."""
        out = []
        for i in range(n):
            s = self.surface(i * 360 / n, height, tilt)
            out.append(s[0] if s else None)
        return [p or next(q for q in out if q) for p in out]

    def mannequin(self):
        """The scan as a Blender object in its real colours, for previews. It is never exported."""
        import bpy
        me = bpy.data.meshes.new("scan")
        me.from_pydata(self.v.tolist(), [], self.t.tolist())
        att = me.color_attributes.new("c", "FLOAT_COLOR", "POINT")
        lin = np.where(self.rgb <= .04045, self.rgb / 12.92, ((self.rgb + .055) / 1.055) ** 2.4)
        att.data.foreach_set("color", np.column_stack([lin * 1.3, np.ones(len(lin))]).astype("f4").ravel())
        o = bpy.data.objects.new("scan", me)
        bpy.context.scene.collection.objects.link(o)
        o["scan"] = True
        return o
