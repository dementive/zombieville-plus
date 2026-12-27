"""The player characters as movable bodies, for building armor that never touches anything it should not.
All 22 characters were scanned in the game together with their exact skin weights (how strongly every bone pulls every
point of the surface), so any pose the game ever showed can be replayed here with every character.

  d = Doll("Santa")                    skin name; needs art/scans/player/<skin>_skin.npz (made by `pack`, see below)
  d.p, d.n, d.c                        points, facing and colours in the resting pose;  d.part: TORSO, ARMS, HEAD or LEGS
  d.posed(poses, "L_Shoulder")         all points in these poses, as seen by something that is fixed to that bone
  Q = poses("boy")                     every different pose recorded with all weapons: run, fire, melee, reload, sprint, hit, die
  Around("cap", d.bones)               unrolls the space around a body part, so that armor can be modelled flat and wrapped on
  <skin>_fit.npz                       per place: how far the clothes reach in any pose, and how near arms, head and guns come
Frame everywhere: origin = the UpperChest bone at rest, +X forward, +Y the character's LEFT, +Z up, 1 unit = 100 game units.
A model built in this frame around the resting body is attached to ANY bone by zcore/armor.lua and lands exactly there.

Making the data (only needed again if the game's characters change):
  tests/packs/armor_scan.lua and armor_record.lua take the pictures in the game;  sh tools/bl.sh bodykit pack <raw> [name ...]
  sh tools/bl.sh bodykit poses <raw>       sh tools/bl.sh bodykit fit [name ...]
"""
import json, math, sys
from pathlib import Path
import numpy as np
ROOT = Path(__file__).resolve().parent.parent
SCANS = ROOT / "art/scans/player"
NAMES = ("Survivor Cop Clown Doctor Foreman Tycoon Chef Convict KarateGirl Princess Disco Goth Soldier Hazmat Ninja Granny "
         "Cheerleader Santa Firefighter Pirate Cowboy Hitman").split()
GIRLS = {"KarateGirl", "Princess", "Goth", "Cheerleader", "Pirate"}
BONES = ("Root Hips chest UpperChest L_Clav R_Clav L_Shoulder R_Shoulder L_Elbow R_Elbow L_Wrist R_Wrist Head L_Hip R_Hip L_Knee R_Knee").split()
IX = {b: i for i, b in enumerate(BONES)}
GROUPS = {"Hips": ("Hips",) * 2, "chest": ("chest",) * 2, "UpperChest": ("UpperChest",) * 2, "Clav": ("L_Clav", "R_Clav"), "Shoulder": ("L_Shoulder", "R_Shoulder"),
          "Elbow": ("L_Elbow", "R_Elbow"), "Wrist": ("L_Wrist", "R_Wrist"), "Head": ("Head",) * 2, "Hip": ("L_Hip", "R_Hip"), "Knee": ("L_Knee", "R_Knee")}
TORSO, ARMS, HEAD, LEGS = 0, 1, 2, 3


# ------------------------------------------------------------------------------------------ transforms (component space, cm)
def mats(t):
    """(…, 7) quaternion xyzw + position  ->  (…, 4, 4)."""
    t = np.asarray(t, float); x, y, z, w = (t[..., i] for i in range(4)); M = np.zeros(t.shape[:-1] + (4, 4)); M[..., 3, 3] = 1; M[..., :3, 3] = t[..., 4:7]
    M[..., 0, 0], M[..., 0, 1], M[..., 0, 2] = 1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)
    M[..., 1, 0], M[..., 1, 1], M[..., 1, 2] = 2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)
    M[..., 2, 0], M[..., 2, 1], M[..., 2, 2] = 2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)
    return M

def rigid_inv(M):
    R = np.swapaxes(M[..., :3, :3], -1, -2); out = np.zeros_like(M); out[..., :3, :3] = R; out[..., 3, 3] = 1
    out[..., :3, 3] = -(R @ M[..., :3, 3, None])[..., 0]; return out

def frame(rest):
    """Component space (cm, faces +Y, left = +X) -> our frame."""
    C = np.zeros((4, 4)); C[0, 1] = C[1, 0] = C[2, 2] = .01; C[3, 3] = 1; C[:3, 3] = -(C[:3, :3] @ rest[IX["UpperChest"], :3, 3]); return C


# ------------------------------------------------------------------------------------------ reading the pictures
def surface(v, d, wide):
    """Points and normals of one parallel depth picture; ok = pixels that really see a surface at a fair angle."""
    n = len(d); ax = ((np.arange(n) + .5) / n * 2 - 1) * wide / 2; X, Y = np.meshgrid(ax, -ax); f, r, u = (np.array(v[k]) for k in "fru")
    P = np.array(v["p"]) + d[..., None] * f + X[..., None] * r + Y[..., None] * u; hit = d < 2500
    N = np.zeros_like(P); ok = np.zeros((n, n), bool); a, b = P[1:-1, 2:] - P[1:-1, :-2], P[:-2, 1:-1] - P[2:, 1:-1]
    N[1:-1, 1:-1] = np.cross(a, b); N /= np.maximum(np.linalg.norm(N, axis=-1, keepdims=True), 1e-9)
    N[(N @ f) > 0] *= -1; s = wide / n
    ok[1:-1, 1:-1] = hit[1:-1, 1:-1] & hit[1:-1, 2:] & hit[1:-1, :-2] & hit[:-2, 1:-1] & hit[2:, 1:-1] & (np.linalg.norm(a, axis=-1) < 9 * s) & (np.linalg.norm(b, axis=-1) < 9 * s)
    return P, N, ok & (-(N @ f) > .22)

def pack(raw, who):
    from mathutils.kdtree import KDTree
    raw = Path(raw); M = json.load(open(raw / f"{who}.json")); n, nw, wide, D = M["n"], M["nw"], M["fov"], M["delta"]; rest = mats([M["poses"]["rest"]["bones"][b] for b in BONES])
    C = frame(rest); names = M["groups"]; AP, AN, AC, AW = [], [], [], []
    for pose, info in M["poses"].items():
        now = mats([info["bones"][b] for b in BONES]); S = now @ rigid_inv(rest); LP, LW, got = [], [], []
        for v in info["views"]:
            d = np.fromfile(raw / f"{v['id']}.f32", "<f4").reshape(n, n); P, N, ok = surface(v, d, wide)
            col = np.fromfile(raw / f"{v['id']}.col", "<f4").reshape(n, n, 3) if pose == "rest" else np.full((n, n, 3), np.nan)
            got.append((P[ok], N[ok], col[ok]))
            if v["w"]:
                b = np.fromfile(raw / f"{v['id']}_w0.f32", "<f4").reshape(nw, nw); P, N, ok = surface(v, b, wide)
                w = np.stack([b - np.fromfile(raw / f"{v['id']}_w{g + 1}.f32", "<f4").reshape(nw, nw) for g in range(len(names))], -1) / D
                ok &= (w > -.08).all(-1) & (w < 1.08).all(-1) & (w.sum(-1) < 1.08); LP.append(P[ok]); LW.append(w[ok].clip(0, 1))
        LP, LW = np.concatenate(LP), np.concatenate(LW); P, N, col = (np.concatenate(x) for x in zip(*got))
        key = np.floor(P / .55).astype(int); _, i = np.unique(key, axis=0, return_index=True); P, N, col = P[i], N[i], col[i]      # one point per half unit is plenty
        kd = KDTree(len(LP)); [kd.insert(p, k) for k, p in enumerate(LP.tolist())]; kd.balance()
        near = [kd.find_n(p, 5) for p in P.tolist()]; dist = np.array([[q[2] for q in k] for k in near]); idx = np.array([[q[1] for q in k] for k in near])
        k = 1 / (dist + .15) ** 2; W = LW[idx]; spread = (W.max(1) - W.min(1)).max(-1); w = (W * k[..., None]).sum(1) / k.sum(1)[:, None]
        ok = (dist[:, 0] < 1.6) & (spread < .45); P, N, col, w = P[ok], N[ok], col[ok], w[ok]
        lost = 1 - ok.mean(); W = np.zeros((len(P), len(BONES)))
        # left or right: in the posed picture the character's left is +X
        for g, name in enumerate(names): a, b = (IX[x] for x in GROUPS[name]); left = P[:, 0] >= 0; W[left, a] += w[left, g]; W[~left, b] += w[~left, g]
        W[:, 0] += (1 - W.sum(1)).clip(0); W /= W.sum(1, keepdims=True)
        T = np.einsum("nb,bij->nij", W, S); I = np.linalg.inv(T); P = np.einsum("nij,nj->ni", I[:, :3, :3], P) + I[:, :3, 3]; N = np.einsum("nji,nj->ni", T[:, :3, :3], N)
        AP.append(P); AN.append(N / np.linalg.norm(N, axis=1, keepdims=True)); AC.append(col); AW.append(W); print(f"  {who} {pose}: {len(P)} points, {lost:.1%} unclear, {(w.sum(1) > .5).mean():.0%} have a known bone")
    P, N, col, W = (np.concatenate(x) for x in (AP, AN, AC, AW))
    key = np.floor(P / .7).astype(int); side = (N @ np.array([[1, 0, 0], [0, 1, 0], [0, 0, 1.0]]) > .3) @ [1, 2, 4] + (N < -.3) @ [8, 16, 32]
    order = np.argsort(np.isnan(col[:, 0]), kind="stable"); key, side = key[order], side[order]; _, i = np.unique(np.column_stack([key, side]), axis=0, return_index=True); i = order[i]
    P, N, col, W = P[i], N[i], col[i], W[i]
    P = P @ C[:3, :3].T + C[:3, 3]; N = N[:, [1, 0, 2]]
    arm = W[:, [IX[b] for b in BONES if any(k in b for k in ("Shoulder", "Elbow", "Wrist"))]].sum(1); head = W[:, IX["Head"]]; leg = W[:, IX["L_Hip"]:].sum(1)
    part = np.select([head > .4, arm > .5, leg > .5], [HEAD, ARMS, LEGS], TORSO)
    np.savez_compressed(SCANS / f"{who}_skin.npz", p=P.astype("f4"), n=N.astype("f4"), c=np.nan_to_num(col, nan=-1).astype("f2"), w=W.astype("f2"), part=part.astype("i1"), rest=np.array([M["poses"]["rest"]["bones"][b] for b in BONES]))
    print(f"PACKED {who}: {len(P)} points, torso {np.sum(part == 0)}, arms {np.sum(part == 1)}, head {np.sum(part == 2)}, legs {np.sum(part == 3)}")


# ------------------------------------------------------------------------------------------ poses
_poses = {}
def poses(kind):
    """(count, bones, 4, 4) for "boy" or "girl"; poses.what(kind) says which weapon and movement each one is."""
    if kind not in _poses: z = np.load(SCANS / f"moves_{kind}.npz"); _poses[kind] = (mats(z["b"]), z["what"], z)
    return _poses[kind][0]
poses.what = lambda kind: (poses(kind), _poses[kind][1])[1]

HANDS = ("RHandMesh", "LHandMesh", "BackMesh")
def pack_poses(raw, tight=.8):
    """Keep only poses that differ by more than `tight` units somewhere on the arms, head or hips. Remembers where the weapon was."""
    for tag in ("boy", "girl"):
        f = Path(raw) / f"poses_{tag}.json"
        if not f.exists(): continue
        R = json.load(open(f)); at = {b: i for i, b in enumerate(R["bones"])}; name = {w["i"]: w["name"] for w in R["weapons"]}
        B = np.array([[p["b"][at[b]] for b in BONES] for p in R["poses"]]); M = mats(B); L = rigid_inv(M[:, IX["UpperChest"]])[:, None] @ M; W = np.array([p["w"] for p in R["poses"]])
        probe = np.array([[0, 0, 0], [15, 0, 0], [0, 15, 0]]); F = np.einsum("pbij,kj->pbki", L[..., :3, :3], probe) + L[..., None, :3, 3]; F = F.reshape(len(F), -1, 3)
        keep = [0]
        for i in range(1, len(F)):
            k = [j for j in keep if W[j] == W[i]]
            if not k or np.linalg.norm(F[k] - F[i], axis=-1).max(1).min() > tight: keep.append(i)
        G = np.full((len(keep), 3, 8), np.nan)
        for n, i in enumerate(keep):
            for k, h in enumerate(HANDS):
                if h in R["poses"][i]["p"]: G[n, k] = R["poses"][i]["p"][h]
        what = np.array([f"{p['what']} {name.get(p['w'], '-')}" for p in R["poses"]]); np.savez_compressed(SCANS / f"moves_{tag}.npz", b=B[keep], what=what[keep], w=W[keep], gun=G)
        print(f"POSES {tag}: {len(keep)} different ones out of {len(F)}")
        out = {}
        for w in R["weapons"]:
            for s in w.get("shape") or []:
                T = mats(np.array(s["at"][:7])); P = []
                for v in s["views"]:
                    d = np.fromfile(Path(raw) / v["id"], "<f4").reshape(s["n"], s["n"]); q, _, ok = surface(v, d, s["wide"]); P.append(q[d < 2500])
                P = np.concatenate(P); P = (P - T[:3, 3]) @ T[:3, :3] / s["at"][7]; _, i = np.unique(np.floor(P / 1.0).astype(int), axis=0, return_index=True); out[f"{w['i']}_{HANDS.index(s['part'])}"] = P[i].astype("f4")
        if out: np.savez_compressed(SCANS / "guns.npz", **out); print("GUNS", len(out), "shapes,", sum(map(len, out.values())), "points")

def guns(kind, bone, rest, C, parts=(0, 1)):
    """For every pose the points of the held weapon (parts 0, 1) or the pack on the back (2), seen from a bone, in our frame."""
    M = poses(kind); z = _poses[kind][2]; shape = np.load(SCANS / "guns.npz"); G, W = z["gun"], z["w"]; back = rest[IX[bone]] @ rigid_inv(M[:, IX[bone]])
    for i in range(len(M)):
        for k in parts:
            key = f"{W[i]}_{k}"
            if key in shape.files and not np.isnan(G[i, k, 0]):
                p = shape[key] * G[i, k, 7]; T = C @ back[i] @ mats(G[i, k, :7]); yield i, p @ T[:3, :3].T + T[:3, 3]


# ------------------------------------------------------------------------------------------ the bodies
class Doll:
    def __init__(self, name):
        z = np.load(SCANS / f"{name}_skin.npz"); self.name, self.kind = name, "girl" if name in GIRLS else "boy"
        self.p, self.n, self.c, self.w, self.part = (z[k].astype("i4" if k == "part" else "f4") for k in ("p", "n", "c", "w", "part"))
        ok = self._solid(); self.p, self.n, self.c, self.w, self.part = (x[ok] for x in (self.p, self.n, self.c, self.w, self.part))
        self.rest = mats(z["rest"]); self.C = frame(self.rest); self.back = np.linalg.inv(self.C); self.bones = {b: (self.C @ self.rest[i])[:3, 3] for b, i in IX.items()}

    def _solid(self, r=.016, need=7):
        """Which points belong to a real surface: strays at the rims of the depth pictures have few neighbours."""
        k = np.floor(self.p / r).astype(np.int64) + 512; key = lambda q: (q[:, 0] << 40) | (q[:, 1] << 20) | q[:, 2]
        u, c = np.unique(key(k), return_counts=True); near = np.zeros(len(k), int)
        for o in np.ndindex(3, 3, 3): q = key(k + np.array(o) - 1); j = np.clip(np.searchsorted(u, q), 0, len(u) - 1); near += np.where(u[j] == q, c[j], 0)
        return near >= need

    def moves(self, M, bone=None):
        """Per pose and bone the matrix that carries a resting point to where it is, in our frame, as seen from `bone`."""
        S = M @ rigid_inv(self.rest)
        if bone: i = IX[bone]; S = (self.rest[i] @ rigid_inv(M[:, i]))[:, None] @ S
        return self.C @ S @ self.back

    def posed(self, M, bone=None, sel=slice(None)):
        T = self.moves(M, bone).astype("f4"); p, w = self.p[sel], self.w[sel]; q = np.concatenate([p, np.ones((len(p), 1), "f4")], 1)
        wq = (w[:, :, None] * q[:, None, :]).reshape(len(p), -1)                                   # (points, bones*4)
        K = T[:, :, :3, :].transpose(1, 3, 0, 2).reshape(len(BONES) * 4, -1)                        # (bones*4, poses*3): one big multiplication
        return (wq @ K).reshape(len(p), len(T), 3).transpose(1, 0, 2)


# ------------------------------------------------------------------------------------------ how much room there is
class Around:
    """A way to unroll the space around a body part: point <-> (across, along, distance).
    kind "body": across = azimuth in degrees (0 = front, 90 = left), along = height, distance from the vertical axis.
    kind "cap":  a dome on the shoulder. across = direction around the pole (0 = front, 90 = down the arm, 180 = back, 270 = towards the
                 head), along = degrees away from the pole, distance from a point inside the shoulder.
    kind "limb": round the forearm. across = around it (0 = front, 90 = outside), along = way from elbow (0) to wrist (1).  side -1 mirrors."""
    def __init__(self, kind, bones, side=1):
        self.kind, self.side = kind, side; s = np.array(bones["L_Shoulder"]); e, w = np.array(bones["L_Elbow"]), np.array(bones["L_Wrist"])
        if kind == "body": self.na, self.b = 72, np.arange(-.36, .165, .01)
        elif kind == "cap":
            self.c = s + [0, 0, -.03]; z = np.array([-.12, .78, .62]); self.z = z / np.linalg.norm(z); self.na, self.b = 48, np.arange(2.5, 100, 5.)
        else: self.c = e; self.len = np.linalg.norm(w - e); self.z = (w - e) / self.len; self.na, self.b = 24, np.arange(-.35, 1.26, .1)
        if kind != "body":
            x = np.array([1., 0, 0]); x -= self.z * (x @ self.z); self.x = x / np.linalg.norm(x); y = np.cross(self.z, self.x); self.y = y if kind == "cap" else (y if y[1] > 0 else -y)
    def unroll(self, p):
        p = np.asarray(p, float) * [1, self.side, 1]
        if self.kind == "body": return np.degrees(np.arctan2(p[..., 1], p[..., 0])), p[..., 2], np.hypot(p[..., 0], p[..., 1])
        q = p - self.c; X, Y, Z = q @ self.x, q @ self.y, q @ self.z
        if self.kind == "cap": r = np.linalg.norm(q, axis=-1); return np.degrees(np.arctan2(Y, X)), np.degrees(np.arccos(np.clip(Z / np.maximum(r, 1e-6), -1, 1))), r
        return np.degrees(np.arctan2(Y, X)), Z / self.len, np.hypot(X, Y)
    def roll(self, a, b, r):
        a, b, r = np.broadcast_arrays(np.radians(a), np.asarray(b, float), np.asarray(r, float)); C, S_ = np.cos(a), np.sin(a)
        if self.kind == "body": p = np.stack([r * C, r * S_, b], -1)
        elif self.kind == "cap": t = np.radians(b); p = self.c + (r * np.sin(t))[..., None] * (C[..., None] * self.x + S_[..., None] * self.y) + (r * np.cos(t))[..., None] * self.z
        else: p = self.c + (r * C)[..., None] * self.x + (r * S_)[..., None] * self.y + (b * self.len)[..., None] * self.z
        return p * [1, self.side, 1]
    def cells(self, p):
        a, b, r = self.unroll(p); return np.round(a / 360 * self.na).astype(int) % self.na, np.round((b - self.b[0]) / (self.b[1] - self.b[0])).astype(int), r

PLACES = {"chest": ("body", "chest", 1), "belt": ("body", "Root", 1), "capL": ("cap", "L_Shoulder", 1), "capR": ("cap", "R_Shoulder", -1), "armL": ("limb", "L_Elbow", 1), "armR": ("limb", "R_Elbow", -1)}
OTHERS = ("torso", "head", "arm", "far", "gun", "legs")

def fit(name, places=PLACES):
    """For every place where armor can sit: `own` = furthest reach of what is underneath in any pose, and how near everything else comes
    (`<other>` = array of shares of time .002 .01 .03 .1 .3). Small, kept in the project."""
    d = Doll(name); out = {}; M = poses(d.kind); W = np.array([w.split()[0] for w in poses.what(d.kind)]); alive = np.nonzero(W != "die")[0][::2]
    _, k = np.unique(np.floor(d.p / .008).astype(int), axis=0, return_index=True); k = k[(d.p[k, 2] > -.5) & (d.p[k, 2] < .75)]; w, part, left = d.w[k], d.part[k], d.p[k, 1] > 0
    for place, (kind, bone, side) in places.items():
        A = Around(kind, d.bones, side); na, nb = A.na, len(A.b); own = np.zeros((na, nb)); O = {o: np.full((len(alive), na, nb), 9., "f4") for o in OTHERS}; rest = np.zeros((na, nb))
        mine = left == (side > 0); up = w[:, [IX[x] for x in ("L_Shoulder", "R_Shoulder", "L_Clav", "R_Clav")]].sum(1); fore = w[:, [IX["L_Elbow"], IX["R_Elbow"], IX["L_Wrist"], IX["R_Wrist"]]].sum(1)
        if kind == "body": lab = np.select([part == HEAD, part == ARMS, part == LEGS], [1, 2, 5], -1)
        elif kind == "cap": lab = np.select([part == HEAD, (part == ARMS) & ~mine, (part == ARMS) & (fore > .6), part == ARMS, part == LEGS], [1, 3, 2, -1, 5], 0)
        else: lab = np.select([part == HEAD, (part == ARMS) & ~mine, (part == ARMS) & (fore > .35), part == ARMS, part == LEGS], [1, 3, -1, 2, 5], 0)
        a, b, r = A.cells(d.p[k]); ok = (lab == -1) & (b >= 0) & (b < nb) & (r < .5); np.maximum.at(rest, (a[ok], b[ok]), r[ok])
        reach = []
        for i in range(0, len(alive), 50):
            Q = d.posed(M[alive[i:i + 50]], bone, k); one = np.zeros((len(Q), na, nb)); a, b, r = A.cells(Q); ok = (b >= 0) & (b < nb) & (r < .55); fr = np.broadcast_to(np.arange(len(Q))[:, None], a.shape)
            e = ok & (lab == -1); np.maximum.at(one, (fr[e], a[e], b[e]), r[e]); reach.append(one)
            for g, o in enumerate(OTHERS):
                e = ok & (lab == g)
                if e.any(): np.minimum.at(O[o], (fr[e] + i, a[e], b[e]), r[e].astype("f4"))
        ix = {p: n for n, p in enumerate(alive)}
        for i, q in guns(d.kind, bone, d.rest, d.C):
            if i in ix: a, b, r = A.cells(q); ok = (b >= 0) & (b < nb) & (r < .55); np.minimum.at(O["gun"][ix[i]], (a[ok], b[ok]), r[ok].astype("f4"))
        own = np.percentile(np.concatenate(reach), 99.8, axis=0); out[place + "_own"], out[place + "_rest"] = own.astype("f4"), rest.astype("f4")
        for o, G in O.items(): G.sort(0); out[f"{place}_{o}"] = np.stack([G[int(s * (len(alive) - 1))] for s in (.002, .01, .03, .1, .3)]).astype("f4")
    np.savez_compressed(SCANS / f"{name}_fit.npz", **out); print(f"FIT {name}: {len(alive)} poses, {len(places)} places", flush=True)


# ------------------------------------------------------------------------------------------ free space for big things that stand off the body
GRID = {"UpperChest": ((-1.0, -.9, -.6), (76, 72, 56)), "L_Shoulder": ((-.6, -.35, -.55), (48, 48, 48)), "R_Shoulder": ((-.6, -.85, -.55), (48, 48, 48))}; CELL = .025
FILL = ("head", "arms", "guns", "legs", "torso", "own")
def room(name):
    """How often (share of all living poses) every little cube of space around the chest and the shoulders is filled by head and hair, arms, held guns,
    legs, torso.  "own" = the arm the shoulder piece sits on.  -> <name>_room.npz: {bone: (6, x, y, z)}"""
    d = Doll(name); M = poses(d.kind); W = np.array([w.split()[0] for w in poses.what(d.kind)]); alive = np.nonzero(W != "die")[0][::2]; at = {p: n for n, p in enumerate(alive)}; out = {}
    _, k = np.unique(np.floor(d.p / .011).astype(int), axis=0, return_index=True); k = k[d.p[k, 2] > -.6]; part, left = d.part[k], d.p[k, 1] > 0
    for bone, (lo, n) in GRID.items():
        lab = np.select([part == HEAD, part == ARMS, part == LEGS], [0, 1, 3], 4)
        if bone[1] == "_": lab[(part == ARMS) & (left == (bone[0] == "L"))] = 5
        size = np.prod(n); R = np.zeros((len(FILL), size), "f4")
        def cells(q): c = np.floor((q - lo) / CELL).astype("i4"); ok = ((c >= 0) & (c < n)).all(-1); return ok, (c[..., 0] * n[1] + c[..., 1]) * n[2] + c[..., 2]
        for i in range(0, len(alive), 40):
            Q = d.posed(M[alive[i:i + 40]], bone, k); ok, c = cells(Q); fr = np.broadcast_to(np.arange(len(Q))[:, None], c.shape); L = np.broadcast_to(lab, c.shape)
            u = np.unique((fr[ok].astype("i8") * len(FILL) + L[ok]) * size + c[ok]); np.add.at(R, (u // size % len(FILL), u % size), 1)
        for i, q in guns(d.kind, bone, d.rest, d.C):
            if i in at: ok, c = cells(q); np.add.at(R[2], np.unique(c[ok]), 1)
        out[bone] = (R / len(alive)).reshape(len(FILL), *n).astype("f2")
    np.savez_compressed(SCANS / f"{name}_room.npz", **out); print(f"ROOM {name}: {len(alive)} poses", flush=True)


# ------------------------------------------------------------------------------------------ wrapping flat models round a body
_fits = {}
def fitmap(name):
    if name not in _fits: z = np.load(SCANS / f"{name}_fit.npz"); _fits[name] = {k: z[k] for k in z.files}
    return _fits[name]

class Canvas:
    """A flat sheet to model on (x = across, y = up, z = away from the body; people looking at the sheet see x to their right), and the
    smooth surface it is wrapped onto: always at least `gap` outside everything the clothes do there in any recorded pose.
      place   one of PLACES        half    half width and half height of the sheet, in units
      mid     its middle in the place's own coordinates (body: degrees and height; cap: direction and degrees from the pole; limb: degrees and 0..1)
      ext     what the half sizes cover there: degrees and height; caps: degrees to the left, right, down and up
      soft    how much the surface is smoothed, in units;  keep(x, y): where on the sheet armor really is (-1..1), all by default
      slack   how far beyond the resting clothes the surface may go to make room for what they do in extreme poses. Without it the
              armor clears everything but stands off a lot; with it rare bulges push up into the hollow plate, unseen (the Judge tells)
      loose   for things that dangle (a stethoscope): whatever is narrower than 40 degrees counts only this far beyond the clothes beside it
      top     body only: (front, sides, back) heights of the upper edge, instead of one straight line"""
    def __init__(self, doll, place, half, mid, ext, soft=.05, gap=.005, keep=None, top=None, slack=None, loose=None):
        self.kind, self.bone, side = PLACES[place]; self.place, self.A, self.half, self.mid, self.ext, self.top = place, Around(self.kind, doll.bones, side), half, mid, ext, top; A = self.A
        self.soft, self.gap = soft, gap; F = fitmap(doll.name); self.map = F; own = F[place + "_own"]; self.resting = F[place + "_rest"]
        if slack is not None:
            rest = self.resting; pad = np.pad(rest, ((2, 2), (0, 0)), "wrap") if self.kind != "limb" else np.pad(rest, ((2, 2), (0, 0))); pad = np.pad(pad, ((0, 0), (2, 2))); near = np.max([pad[2 + i:pad.shape[0] - 2 + i, 2 + j:pad.shape[1] - 2 + j] for i in range(-2, 3) for j in range(-2, 3)], 0)
            self.resting = np.where(rest > 0, rest, near)                                         # a hole in the resting body (nothing scanned there): what is next to it
            if loose is not None:
                roll = lambda m, f: f([np.roll(m, i, 0) for i in range(-4, 5)], 0); self.resting = np.minimum(self.resting, roll(roll(self.resting, np.min), np.max) + loose)
            own = np.where(self.resting > 0, np.minimum(own, self.resting + slack), own * (self.kind == "body"))
        if self.kind == "cap":
            t, p = np.radians(mid); self.D = np.array([np.sin(p) * np.cos(t), np.sin(p) * np.sin(t), np.cos(p)]); up = np.array([0, 0, 1.]) - self.D * self.D[2]; self.up = up / np.linalg.norm(up); self.right = np.cross(self.up, self.D)
        ia, ib = np.meshgrid(np.arange(A.na), np.arange(len(A.b)), indexing="ij"); a, b, r = ia.ravel() * 360 / A.na, A.b[ib.ravel()], own.ravel(); x, y = self.flat(a, b)
        ok = (r > 0) & (np.abs(x) < 1.25) & (np.abs(y) < 1.25)
        if keep: ok &= keep(x, y)
        self.cells = (ia.ravel()[ok], ib.ravel()[ok]); self.F, self.want = self.feature(a[ok], b[ok]), r[ok]; T = self.want.copy(); self.T = T
        d = ((self.F[:, None] - self.F[None]) ** 2).sum(-1); K = np.exp(-d / (2 * soft ** 2)); K /= K.sum(1, keepdims=True)
        for _ in range(60): T += np.maximum(self.want - K @ T, 0) * .9                          # push up until nothing pokes through
        self.above = K @ T - self.want                                                          # how far the shell stands off, per cell
        self.xy = x[ok], y[ok]
    def four(self): return self.ext if len(self.ext) == 4 else (self.ext[0], self.ext[0], self.ext[1], self.ext[1])      # caps: degrees to the left, right, down, up
    def height(self, a, y=None, b=None):
        """The upper edge follows the shoulders: turn y (-1..1) into a height, or back."""
        if self.top is None: hi = self.mid[1] + self.ext[1]
        else: f, s, k = self.top; c = np.cos(np.radians(a)); hi = s + (np.where(c > 0, f, k) - s) * c ** 2
        lo = self.mid[1] - self.ext[1]; return lo + (np.asarray(y) + 1) / 2 * (hi - lo) if b is None else (np.asarray(b) - lo) / (hi - lo) * 2 - 1
    def flat(self, a, b):
        """Place coordinates -> sheet, -1..1."""
        if self.kind == "body": return ((np.asarray(a) - self.mid[0] + 180) % 360 - 180) / self.ext[0], self.height(a, b=b)
        if self.kind == "limb": return ((np.asarray(a) - self.mid[0] + 180) % 360 - 180) / self.ext[0] * self.A.side, -(np.asarray(b) - self.mid[1]) / self.ext[1]
        t, p = np.radians(a), np.radians(b); d = np.stack([np.sin(p) * np.cos(t), np.sin(p) * np.sin(t), np.cos(p)], -1); g = np.degrees(np.arccos(np.clip(d @ self.D, -1, 1)))
        x, y = d @ self.right * self.A.side, d @ self.up; h = np.maximum(np.hypot(x, y), 1e-9); x, y = x / h * g, y / h * g; l, r, lo, hi = self.four(); return x / np.where(x < 0, l, r), y / np.where(y < 0, lo, hi)
    def native(self, x, y):
        """Sheet, in units -> place coordinates."""
        x, y = np.asarray(x) / self.half[0], np.asarray(y) / self.half[1]
        if self.kind == "body": a = self.mid[0] + x * self.ext[0]; return a, self.height(a, y)
        if self.kind == "limb": return self.mid[0] + x * self.ext[0] * self.A.side, self.mid[1] - y * self.ext[1]
        l, r, lo, hi = self.four(); x, y = x * np.where(x < 0, l, r) * self.A.side, y * np.where(y < 0, lo, hi); g = np.hypot(x, y); h = np.maximum(g, 1e-9); g = np.radians(g)
        d = np.cos(g)[..., None] * self.D + np.sin(g)[..., None] * ((x / h)[..., None] * self.right + (y / h)[..., None] * self.up)
        return np.degrees(np.arctan2(d[..., 1], d[..., 0])), np.degrees(np.arccos(np.clip(d[..., 2], -1, 1)))
    def feature(self, a, b):
        a, b = np.radians(a), np.asarray(b, float)
        if self.kind == "cap": b = np.radians(b); return np.stack([np.sin(b) * np.cos(a), np.sin(b) * np.sin(a), np.cos(b)], -1) * .13
        R, L = (.25, 1) if self.kind == "body" else (.09, self.A.len); return np.stack([np.cos(a) * R, np.sin(a) * R, b * L], -1)
    def radius(self, a, b):
        q = self.feature(a, b); s = q.shape[:-1]; q = q.reshape(-1, 3); K = np.exp(-((q[:, None] - self.F[None]) ** 2).sum(-1) / (2 * self.soft ** 2)) + 1e-30
        return (K @ self.T / K.sum(1)).reshape(s) + self.gap
    def base(self, x, y):
        a, b = self.native(x, y); return self.A.roll(a, b, self.radius(a, b))
    def wrap(self, P):
        """(n, 3) points on the sheet -> armor frame."""
        P = np.asarray(P, float); x, y, z = P.T; e = .012; p = self.base(x, y); n = np.cross(self.base(x + e, y) - self.base(x - e, y), self.base(x, y + e) - self.base(x, y - e))
        n /= np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-9); return p + n * z[:, None]
    def sheet(self, p):
        """Points in the armor frame -> (x, y) on the sheet in units: for painting patterns."""
        a, b, _ = self.A.unroll(p); x, y = self.flat(a, b); return x * self.half[0], y * self.half[1]
    def room(self, thick, who="head", share=1):
        """Per constraint cell: space left between armor of this thickness and what comes near (negative = it gets hit)."""
        near = self.map[f"{self.place}_{who}"][share][self.cells]; return near - (self.want + self.above + self.gap + thick)
    def thin(self, P, tall, who="head", share=1, least=.4, spread=.03):
        """Factor (least..1) by which something `tall` high at these sheet points has to be flattened so that hair, beard or hood still pass over it."""
        P = np.asarray(P, float); room = np.clip(self.room(0, who, share), 0, .15); q = self.feature(*self.native(P[:, 0], P[:, 1])); K = np.exp(-((q[:, None] - self.F[None]) ** 2).sum(-1) / (2 * spread ** 2)) + 1e-30
        return np.clip(K @ room / K.sum(1) / tall, least, 1)


# ------------------------------------------------------------------------------------------ big things that stand off the body: not wrapped, only placed
class Loose:
    """A place for a rigid model that is fixed to one bone. Models are drawn in their own space and land in the armor frame.
      Loose.back(doll, z, out, tilt, size)      x = to the character's right, y = up, z = away from the back; tilt: the lower end stands off, so the face looks up
      Loose.blade(doll, side, x, y, z, droop, turn, size)   behind a shoulder, middle at x, y, z; the right one (side -1) is a mirror image"""
    kind = "loose"
    def __init__(self, bone, at, R, size=1.): self.bone, self.at, self.R, self.size = bone, np.array(at, float), np.array(R, float), size
    def wrap(self, P): return self.at + np.asarray(P, float) * self.size @ self.R.T
    def local(self, p): return (np.asarray(p, float) - self.at) @ self.R / self.size
    def sheet(self, p): q = self.local(p); return q[..., 0], q[..., 1]
    @staticmethod
    def back(doll, z=-.16, out=.24, tilt=20, size=1.):
        c, s = math.cos(math.radians(tilt)), math.sin(math.radians(tilt)); return Loose("UpperChest", (-out, 0, z), np.array([(0, -1, 0), (s, 0, c), (-c, 0, s)]).T, size)
    @staticmethod
    def blade(doll, side=1, x=-.24, y=.28, z=.0, droop=25, turn=30, size=1.):
        """Behind the shoulder, on the shoulder blade: moves with the back, never with the arm. (There is no room ON the shoulder: these heads cover it whenever an arm goes up.)
        y of the model = outward, z = up, x = forward; droop: the outer end hangs down; turn: it looks backward."""
        c, s = math.cos(math.radians(droop)), math.sin(math.radians(droop)); C, S = math.cos(math.radians(turn)), math.sin(math.radians(turn)); m = np.array([1, side, 1.])
        R = np.array([(C, S, 0), (-S, C, 0), (0, 0, 1)]).T @ np.array([(1, 0, 0), (0, c, -s), (0, s, c)]).T; return Loose("UpperChest", np.array([x, y, z]) * m, R * m[:, None], size)

class Solid:
    """A closed model as little cubes: how deep is a point inside it?   S = Solid([triangles of piece 1, ...]);  S.depth(points)  -> 0 = outside
    skin(points): inside, and less than two cubes below a face that looks up or outward. An arm may be in the hollow of a shoulder piece, but not there."""
    def __init__(self, pieces, cell=.01):
        P = np.concatenate([p.reshape(-1, 3) for p in pieces]); self.cell = cell; self.lo = P.min(0) - 3 * cell; n = np.ceil((P.max(0) - self.lo) / cell).astype(int) + 3; self.n = n; full = np.zeros(n, bool); self.top = np.zeros(n, bool)
        for T in pieces:
            w = np.zeros(n, bool); e = np.max([np.linalg.norm(T[:, a] - T[:, b], axis=1) for a, b in ((0, 1), (1, 2), (2, 0))], 0); N = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-12); up = N @ [0, .5, .86] > .25
            steps = np.ceil(e / cell * 1.6).astype(int).clip(1)
            for m in np.unique(steps):
                s = steps == m; g = np.array([(i / m, j / m) for i in range(m + 1) for j in range(m + 1 - i)])
                q = T[s][:, None, 0] + g[None, :, :1] * (T[s][:, None, 1] - T[s][:, None, 0]) + g[None, :, 1:] * (T[s][:, None, 2] - T[s][:, None, 0]); c = np.floor((q - self.lo) / cell).astype(int)
                w[tuple(c.reshape(-1, 3).T)] = True; self.top[tuple(c[up[s]].reshape(-1, 3).T)] = True
            a, b = np.argwhere(w).min(0) - 1, np.argwhere(w).max(0) + 2; k = tuple(slice(x, y) for x, y in zip(a, b)); full[k] |= self._fill(w[k])
        d = np.zeros(n, "f4"); now = full
        for _ in range(14): d += now; now = self._shrink(now)
        self.full, self.d = full, (d * cell * 100).astype("f4"); near = self.top
        for _ in range(2): near = self._grow(near)
        self.near = near & full; self.close = full
        for _ in range(3): self.close = self._grow(self.close)
    @staticmethod
    def _grow(a):
        o = a.copy()
        for x in range(3): s = [slice(None)] * 3; r = [slice(None)] * 3; s[x], r[x] = slice(1, None), slice(None, -1); o[tuple(s)] |= a[tuple(r)]; o[tuple(r)] |= a[tuple(s)]
        return o
    def _shrink(self, a): return ~self._grow(~a)
    def _fill(self, wall):
        out = np.zeros_like(wall); out[0], out[-1], out[:, 0], out[:, -1], out[:, :, 0], out[:, :, -1] = (True,) * 6
        while True:
            new = self._grow(out) & ~wall | out
            if (new == out).all(): return ~out
            out = new
    def _at(self, p): c = np.floor((p - self.lo.astype("f4")) * np.float32(1 / self.cell)).astype("i4"); ok = ((c >= 0) & (c < self.n)).all(-1); c = np.where(ok[..., None], c, 0); return ok, (c[..., 0], c[..., 1], c[..., 2])
    def depth(self, p): ok, c = self._at(p); return np.where(ok, self.d[c], 0)
    def skin(self, p): ok, c = self._at(p); return ok & self.near[c]
    def by(self, p): ok, c = self._at(p); return ok & self.close[c]

class Crowd:
    """Everything of one character that moves, in every n-th living pose, seen from one bone, sorted by what it is."""
    def __init__(self, doll, bone, every=8, size=.016, box=((-1.1, -1.1, -.75), (.6, 1.1, .95))):
        M = poses(doll.kind); W = np.array([w.split()[0] for w in poses.what(doll.kind)]); self.sel = np.nonzero(W != "die")[0][::every]; self.what = poses.what(doll.kind)[self.sel]; at = {p: n for n, p in enumerate(self.sel)}
        _, k = np.unique(np.floor(doll.p / size).astype(int), axis=0, return_index=True); k = k[doll.p[k, 2] > -.75]; part, left = doll.part[k], doll.p[k, 1] > 0; side = {"L": 1, "R": -1}.get(bone[0] if bone[1] == "_" else "", 0)
        lab = np.select([part == HEAD, (part == ARMS) & (side != 0) & (left == (side > 0)), part == ARMS, part == LEGS], [0, 5, 1, 3], 4); Q = np.concatenate([doll.posed(M[self.sel[i:i + 60]], bone, k) for i in range(0, len(self.sel), 60)]).astype("f4")
        fr = np.broadcast_to(np.arange(len(Q), dtype="i4")[:, None], Q.shape[:2]); lb = np.broadcast_to(lab.astype("i1"), Q.shape[:2]); ok = ((Q > box[0]) & (Q < box[1])).all(-1); P, F, L = [Q[ok]], [fr[ok]], [lb[ok]]
        for i, q in guns(doll.kind, bone, doll.rest, doll.C):
            if i in at: q = q[::3]; P.append(q.astype("f4")); F.append(np.full(len(q), at[i], "i4")); L.append(np.full(len(q), 2, "i1"))
        self.p, self.f, self.l = np.concatenate(P), np.concatenate(F), np.concatenate(L)
    def test(self, solid, place, enough=1.0):
        """{what: (deepest, share of poses deeper than `enough` units, which pose)} for a Solid that sits at a Loose place. "skin": the own arm comes out on top; "loose": nothing of the body is within 3 units."""
        q = ((self.p - place.at.astype("f4")) @ (place.R / place.size).astype("f4")); d = solid.depth(q) * place.size; n = len(self.sel); res = {}
        for g, name in enumerate(FILL):
            if name == "own": continue
            m = (self.l == g) & (d > 0); w = np.zeros(n); np.maximum.at(w, self.f[m], d[m]); res[name] = (float(w.max()), float((w > enough).mean()), str(self.what[w.argmax()]))
        own = self.l == 5
        if own.any(): w = np.zeros(n, bool); w[self.f[own][solid.skin(q[own])]] = True; res["skin"] = (0., float(w.mean()), str(self.what[w.argmax()]))
        held = np.zeros(n, bool); m = (self.l == 5) | (self.l == 4); held[self.f[m][solid.by(q[m])]] = True; res["loose"] = (0., float(1 - held.mean()), str(self.what[(~held).argmax()])); return res


# ------------------------------------------------------------------------------------------ the check: does anything touch anything in any pose?
class Judge:
    """Holds one character in every recorded living pose and measures how deep anything sinks into a piece of armor.
      J = Judge(doll);  J.test("capL", {"capL": triangles, ...})  -> {what: (worst depth in units, share of poses deeper than half a unit)}"""
    STEP = {"body": (180, np.arange(-.36, .165, .006)), "cap": (120, np.arange(0, 120, 3.)), "limb": (72, np.arange(-.35, 1.26, .05))}
    def __init__(self, doll, every=2, size=.009):
        self.d = doll; M = poses(doll.kind); self.what = poses.what(doll.kind); W = np.array([w.split()[0] for w in self.what]); self.sel = np.nonzero(W != "die")[0][::every]; self.M = M[self.sel]
        p = doll.p; _, k = np.unique(np.floor(p / size).astype(int), axis=0, return_index=True); self.k = k[(p[k, 2] > -.42) & (p[k, 2] < .75)]; self.cache = {}
    def seen(self, place):
        """Every point in every pose, unrolled around that place (kept for the next rank)."""
        if place not in self.cache:
            kind, bone, side = PLACES[place]; A = Around(kind, self.d.bones, side); out = [self.cell(kind, *A.unroll(self.d.posed(self.M[i:i + 60], bone, self.k))) for i in range(0, len(self.M), 60)]
            c, r = (np.concatenate([o[n] for o in out]) for n in range(2)); near = (c < c.max()).any(0) & (r.min(0) < .6); self.cache[place] = c[:, near], r[:, near], near        # points that never come near are left out
        return self.cache[place]
    def cell(self, kind, a, b, r):
        """Number of the direction cell of every point (the last number = outside the map) and its distance."""
        na, bs = self.STEP[kind]; i = np.round(a / 360 * na).astype("i4") % na; j = np.round((b - bs[0]) / (bs[1] - bs[0])).astype("i4"); return np.where((j >= 0) & (j < len(bs)), i * len(bs) + j, na * len(bs)).astype("i4"), r.astype("f4")
    def labels(self, place):
        d, k = self.d, self.k; kind, bone, side = PLACES[place]; part = d.part[k]; mine = (d.p[k, 1] > 0) == (side > 0); fore = d.w[k][:, [IX["L_Elbow"], IX["R_Elbow"], IX["L_Wrist"], IX["R_Wrist"]]].sum(1)
        if kind == "body": return np.select([part == HEAD, part == ARMS, part == LEGS], ["head", "arms", "legs"], "own")
        arm = np.where(~mine, "arms", np.where((fore > .5) == (kind == "limb"), "own", "same arm")); return np.where(part == HEAD, "head", np.where(part == ARMS, arm, np.where(part == LEGS, "legs", "torso")))
    def rim(self, place, tris, canvas):
        """(inner, outer) distance of a piece in every direction. Outer: by shooting rays at it; inner: the sheet it was wrapped on."""
        from mathutils.bvhtree import BVHTree
        kind, bone, side = PLACES[place]; A = Around(kind, self.d.bones, side); na, bs = self.STEP[kind]; T = BVHTree.FromPolygons([tuple(v) for v in tris.reshape(-1, 3).tolist()], [(i, i + 1, i + 2) for i in range(0, len(tris) * 3, 3)])
        a, b = np.meshgrid(np.arange(na) * 360 / na, bs, indexing="ij"); far, near = A.roll(a, b, .8), A.roll(a, b, .001); out = np.full(a.shape, np.nan)
        for i in np.ndindex(a.shape):
            v = near[i] - far[i]; L = np.linalg.norm(v); h = T.ray_cast(tuple(far[i]), tuple(v / L), L)[3]
            if h is not None: out[i] = .8 - h
        return np.where(np.isnan(out), np.nan, canvas.radius(a, b)), out
    def look(self, shell, c, r):
        """How far each point is outside the inner face and inside the outer face; both > 0 = inside the armor."""
        inn, out = (np.append(np.nan_to_num(s, nan=n).ravel(), n).astype("f4") for s, n in zip(shell, (99, -99))); return r - inn[c], out[c] - r
    def test(self, place, tris, canvas, others=()):
        """tris (n, 3, 3) in the armor frame. others = {name: (bone, points)}: other pieces that must not touch this one.
        "own": the clothes below come out through the armor; "into": they push into the hollow plate, which nobody sees except at its edge.
        "was ...": the same for the clothes under the piece alone, as the game is without armor. "air": the gap at rest (half of the piece, worst tenth)."""
        shell = self.rim(place, tris, canvas); c, r, k = self.seen(place); lab = self.labels(place)[k]; res = {}; self.worst = {}; kind, _, side = PLACES[place]; A = Around(kind, self.d.bones, side)
        c0, r0 = self.cell(kind, *A.unroll(self.d.p[self.k][k])); u0, v0 = self.look(shell, c0, r0); under = u0 < .002; hit = c0 < c0.max(); near = -u0[under & (lab == "own") & (u0 > -.3)]
        if len(near): res["air"] = (np.percentile(near, 50) * 100, np.percentile(near, 90) * 100)
        up, dn = self.look(shell, c, r)
        def note(what, d): res[what] = (d.max() * 100, (d > .005).mean()); self.worst[what] = self.what[self.sel[d.argmax()]]
        for l in sorted(set(lab)):
            m = (lab == l) & (under if l == "own" else True)
            if not m.any(): continue
            u, v = up[:, m], dn[:, m]
            if l == "own": note("own", np.where((u > 0) & (v > -.06), -v, 0).max(1)); note("into", np.where((u > 0) & (v > -.06), u, 0).max(1))
            else: note(l, np.where((u > 0) & (v > 0), v, 0).max(1))
        base = np.full(shell[0].size + 1, np.nan); o = lab == "own"; np.fmax.at(base, c0[o], r0[o]); base = np.where(np.isnan(shell[1]).ravel(), np.nan, base[:-1])
        for l in ("arms", "head"):
            m = lab == l
            if m.any(): u, _ = self.look((base, base), c[:, m], r[:, m]); note("was " + l, np.where((u < 0) & (u > -.06), -u, 0).max(1))
        for n, (bone, q) in dict(others).items():
            Mv = self.d.moves(self.M, PLACES[place][1])[:, IX[bone]]; u, v = self.look(shell, *self.cell(kind, *A.unroll(np.einsum("pij,nj->pni", Mv[:, :3, :3], q) + Mv[:, None, :3, 3]))); note(n, np.where((u > 0) & (v > 0), np.minimum(u, v), 0).max(1))
        return res


if __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:]
    if a[0] == "pack":
        for n in a[2:] or [n for n in NAMES if (Path(a[1]) / f"{n}.json").exists()]: pack(a[1], n)
    if a[0] == "poses": pack_poses(a[1])
    if a[0] == "room":
        for n in a[1:] or NAMES: room(n)
    if a[0] == "fit":
        for n in a[1:] or NAMES: fit(n)
