"""The game's five zombies as movable bodies and as canvases, for the pack `people`.

  z = Zed("Basic")          one of Basic Fast Slow Boomer Spitter
  z.p z.n z.uv z.c z.w      points of its surface at rest: place, facing, spot in the texture, colour, pull of every bone
  z.posed(bone)             the same points in every different recorded pose (climbing, walking, lunging, hit, burning), as seen from that bone
  z.map(1024)               for every pixel of its texture: place, facing, distance from the island's rim   -> painting in 3D without seams
Frame: origin = between the feet, +X forward, +Y the zombie's LEFT, +Z up, 1 unit = 100 game units. (z.bone["Head"] = where that bone is.)

Making the data (only if the game's zombies change): tests/packs/people_scan.lua and people_record.lua, then
  sh tools/bl.sh peoplekit pack [kind ...]      sh tools/bl.sh peoplekit moves       sh tools/bl.sh peoplekit look [kind ...]
Checking and packing the models: sh tools/bl.sh peoplekit fit Basic [cap ...]      sh tools/bl.sh peoplekit atlas Basic
"""
import json, math, sys
from pathlib import Path
import numpy as np
import OpenImageIO as oiio
ROOT = Path(__file__).resolve().parent.parent
RAW, SCANS = ROOT / "reports/people_raw", ROOT / "art/scans/people"
KINDS = ("Basic", "Fast", "Slow", "Boomer", "Spitter")
TEX = {"Basic": "T_Zombie_MainTex", "Fast": "T_ZombieFast_MainTex", "Slow": "T_ZombieSlow_MainTex", "Boomer": "T_ZombieBoomer_MainTex", "Spitter": "T_Zombie_Spitter"}
BONES = "Hips chest UpperChest L_Clav R_Clav L_Shoulder R_Shoulder L_Elbow R_Elbow L_Wrist R_Wrist Head_Base Head Jaw Top L_Hip R_Hip L_Knee R_Knee".split()
IX = {b: i for i, b in enumerate(BONES)}
ALIAS = {"Jaw": ("Jaw", "Jaw_Physics", "JawKeyframe"), "Top": ("joint4", "HatWiggle", "Head"), "Head_Base": ("Head_Base", "Head")}
C = np.array([[0, .01, 0], [.01, 0, 0], [0, 0, .01]])                       # the game's component space (cm, faces +Y, left = +X) -> our frame


def mats(t):
    """(..., 7) quaternion xyzw + place -> (..., 4, 4)"""
    t = np.asarray(t, float); x, y, z, w = (t[..., i] for i in range(4)); M = np.zeros(t.shape[:-1] + (4, 4)); M[..., 3, 3] = 1; M[..., :3, 3] = t[..., 4:7]
    M[..., 0, 0], M[..., 0, 1], M[..., 0, 2] = 1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)
    M[..., 1, 0], M[..., 1, 1], M[..., 1, 2] = 2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)
    M[..., 2, 0], M[..., 2, 1], M[..., 2, 2] = 2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)
    return M

def inv(M):
    R = np.swapaxes(M[..., :3, :3], -1, -2); out = np.zeros_like(M); out[..., :3, :3] = R; out[..., 3, 3] = 1; out[..., :3, 3] = -(R @ M[..., :3, 3, None])[..., 0]; return out

def pick(names, b): return next(n for n in ALIAS.get(b, (b,)) if n in names)

def surface(v, d, wide):
    n = len(d); ax = ((np.arange(n) + .5) / n * 2 - 1) * wide / 2; X, Y = np.meshgrid(ax, -ax); f, r, u = (np.array(v[k]) for k in "fru")
    P = np.array(v["p"]) + d[..., None] * f + X[..., None] * r + Y[..., None] * u; hit = d < 2500; N = np.zeros_like(P); ok = np.zeros((n, n), bool)
    a, b = P[1:-1, 2:] - P[1:-1, :-2], P[:-2, 1:-1] - P[2:, 1:-1]; N[1:-1, 1:-1] = np.cross(a, b); N /= np.maximum(np.linalg.norm(N, axis=-1, keepdims=True), 1e-9); N[(N @ f) > 0] *= -1; s = wide / n
    ok[1:-1, 1:-1] = hit[1:-1, 1:-1] & hit[1:-1, 2:] & hit[1:-1, :-2] & hit[:-2, 1:-1] & hit[2:, 1:-1] & (np.linalg.norm(a, axis=-1) < 9 * s) & (np.linalg.norm(b, axis=-1) < 9 * s)
    return P, N, ok & (-(N @ f) > .22)


def load(path, alpha=False):
    """RGB 0..1. The ALPHA of a zombie texture says what glows: 0 = shines by itself (the eyes), 1 = lit normally. Reading it the usual way turns the eyes black."""
    s = oiio.ImageSpec(); s["oiio:UnassociatedAlpha"] = 1; b = oiio.ImageBuf(str(path), 0, 0, s); assert not b.has_error, b.geterror(); a = b.get_pixels(oiio.FLOAT).copy(); return a if alpha else a[..., :3]
def save(rgb, path, alpha=None):
    rgb = np.clip(rgb, 0, 1).astype("f4"); a = np.dstack([rgb, np.ones(rgb.shape[:2], "f4") if alpha is None else alpha.astype("f4")]).copy(); s = oiio.ImageSpec(a.shape[1], a.shape[0], 4, oiio.UINT8); s["oiio:UnassociatedAlpha"] = 1
    b = oiio.ImageBuf(s); b.set_pixels(oiio.ROI(), a); Path(path).parent.mkdir(parents=True, exist_ok=True); assert b.write(str(path)), b.geterror()

def ungray(bits):
    v = np.zeros(bits.shape[:-1], int); acc = np.zeros(bits.shape[:-1], int)
    for k in range(8, -1, -1): acc = acc ^ bits[..., k].astype(int); v |= acc << k
    return v

def spread(A, known, mask, rounds=600):
    """Fill the unknown pixels of an island from its known ones; never across the black between the islands."""
    A = np.where(known[..., None], A, 0.0); known = known & mask
    for _ in range(rounds):
        if not (mask & ~known).any(): break
        s = np.zeros_like(A); c = np.zeros(known.shape)
        for dy, dx in ((0, 1), (1, 0), (0, -1), (-1, 0), (1, 1), (-1, -1), (1, -1), (-1, 1)):
            k = np.roll(known, (dy, dx), (0, 1)); s += np.roll(A, (dy, dx), (0, 1)) * k[..., None]; c += k
        new = mask & ~known & (c > 0)
        if not new.any(): break
        A[new] = s[new] / c[new][:, None]; known = known | new
    return A, known

def soften(A, mask, rounds):
    for _ in range(rounds):
        s = A * mask[..., None]; c = mask.astype(float)
        for dy, dx in ((0, 1), (1, 0), (0, -1), (-1, 0)): k = np.roll(mask, (dy, dx), (0, 1)); s = s + np.roll(A, (dy, dx), (0, 1)) * k[..., None]; c = c + k
        A = np.where(mask[..., None], s / np.maximum(c, 1)[..., None], A)
    return A

def half(A): return (A[::2, ::2] + A[1::2, ::2] + A[::2, 1::2] + A[1::2, 1::2]) / 4


def pack(kind):
    M = json.load(open(RAW / f"{kind}.json")); n, nw, wide, D, G = M["n"], M["nw"], M["wide"], M["delta"], {g: i for i, g in enumerate(M["groups"])}; names = M["poses"]["rest"]["bones"]
    rest = mats([names[pick(names, b)] for b in BONES]); orig = load(ROOT / f"art/original/{TEX[kind]}.png"); mask = orig.max(-1) > .02; mask5 = mask[::2, ::2] | mask[1::2, ::2] | mask[::2, 1::2] | mask[1::2, 1::2]
    W5 = None; AP, AN, AC, AU, AW = [], [], [], [], []
    for pose in ("rest", "open"):
        LP, LN, LC, LU, LW = [], [], [], [], []
        for v in M["poses"][pose]["views"]:
            i = RAW / v["id"]; d = np.fromfile(f"{i}.f32", "<f4").reshape(n, n); P, N, ok = surface(v, d, wide); col = np.fromfile(f"{i}.col", "<f4").reshape(n, n, 3)
            raw = np.concatenate([np.fromfile(f"{i}_{k}.bit", "u1").reshape(n, n, 3) for k in range(6)], -1); bit = raw > 110; uv = np.stack([ungray(bit[..., :9]), ungray(bit[..., 9:])], -1)
            jump = np.zeros((n, n), bool); du = np.abs(np.diff(uv, axis=1)).max(-1) > 12; dv = np.abs(np.diff(uv, axis=0)).max(-1) > 12; jump[:, 1:] |= du; jump[:, :-1] |= du; jump[1:] |= dv; jump[:-1] |= dv   # seams between islands: the address there is a mixture
            ok &= ~jump
            if pose == "rest":
                b = np.fromfile(f"{i}_w0.f32", "<f4").reshape(nw, nw); w = np.stack([b - np.fromfile(f"{i}_w{g + 1}.f32", "<f4").reshape(nw, nw) for g in range(len(G))], -1) / D
                s = 1 if "1" == v["id"][-1] else 1; w = np.repeat(np.repeat(w, 2, 0), 2, 1); w = np.where(np.isfinite(w), w, 9)
                good = (np.abs(w) < 1.15).all(-1); LW.append((np.abs(w)[ok & good]).clip(0, 1)); ok = ok & good
            LP.append(P[ok]); LN.append(N[ok]); LC.append(col[ok]); LU.append(uv[ok])
        P, N, col, uv = (np.concatenate(x) for x in (LP, LN, LC, LU)); on = mask5[uv[:, 1], uv[:, 0]]; print(f"  {kind} {pose}: {len(P)} points, {on.mean():.1%} on painted ground")
        if pose == "rest":
            w = np.concatenate(LW)[on]; P, N, col, uv = P[on], N[on], col[on], uv[on]; left = P[:, 0] >= 0; W = np.zeros((len(P), len(BONES)))
            for g in ("Hips", "chest", "UpperChest"): W[:, IX[g]] = w[:, G[g]]
            for g in ("Clav", "Shoulder", "Elbow", "Wrist", "Hip", "Knee"): W[left, IX["L_" + g]] = w[left, G[g]]; W[~left, IX["R_" + g]] = w[~left, G[g]]
            W[:, IX["Jaw"]], W[:, IX["Top"]] = w[:, G["Jaw"]], w[:, G["Top"]]; rest_ = (w[:, G["HeadAll"]] - w[:, G["Jaw"]] - w[:, G["Top"]]).clip(0); h = np.minimum(w[:, G["Head"]] + w[:, G["Eyes"]], rest_)
            h = rest_ if "Head_Base" not in names else np.where(rest_ > .02, np.maximum(h, 0), 0); W[:, IX["Head"]], W[:, IX["Head_Base"]] = h, rest_ - h
            tot = W.sum(1); W[:, 0] += (1 - tot).clip(0); W /= W.sum(1, keepdims=True); print(f"  weights add up to {np.percentile(tot, [5, 50, 95]).round(2)}")
            S = np.zeros((512, 512, len(BONES))); cnt = np.zeros((512, 512)); np.add.at(S, (uv[:, 1], uv[:, 0]), W); np.add.at(cnt, (uv[:, 1], uv[:, 0]), 1); W5, known = spread(S / np.maximum(cnt, 1)[..., None], cnt > 0, mask5); W5 = soften(W5, known, 3)
        else:
            P, N, col, uv = P[on], N[on], col[on], uv[on]; W = W5[uv[:, 1], uv[:, 0]]; ok = W.sum(1) > .5; P, N, col, uv, W = (x[ok] for x in (P, N, col, uv, W))
            now = mats([M["poses"]["open"]["bones"][pick(names, b)] for b in BONES]); T = np.einsum("nb,bij->nij", W, now @ inv(rest)); I = np.linalg.inv(T); P = np.einsum("nij,nj->ni", I[:, :3, :3], P) + I[:, :3, 3]; N = np.einsum("nji,nj->ni", T[:, :3, :3], N)
        AP.append(P); AN.append(N); AC.append(col); AU.append(uv); AW.append(W)
    P, N, col, uv, W = (np.concatenate(x) for x in (AP, AN, AC, AU, AW)); nr = len(AP[0])
    P = P @ C.T; N = N @ C.T; N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
    # the texture's own map: every painted pixel gets a place; pixels seen in the resting pose count more than those from the opened one
    k = np.where(np.arange(len(P)) < nr, 6.0, 1.0); S = np.zeros((512, 512, 6)); cnt = np.zeros((512, 512)); np.add.at(S, (uv[:, 1], uv[:, 0]), np.concatenate([P, N], 1) * k[:, None]); np.add.at(cnt, (uv[:, 1], uv[:, 0]), k)
    A, known = spread(S / np.maximum(cnt, 1e-9)[..., None], cnt > 0, mask5); seen = (cnt > 0)[mask5].mean(); A = soften(A, known, 2)
    _, i = np.unique(np.column_stack([np.floor(P / .008).astype(int), (N > .3) @ [1, 2, 4] + (N < -.3) @ [8, 16, 32]]), axis=0, return_index=True)
    np.savez_compressed(SCANS / f"{kind}_skin.npz", p=P[i].astype("f4"), n=N[i].astype("f4"), uv=uv[i].astype("i2"), c=col[i].astype("f2"), w=W[i].astype("f2"), rest=np.array([names[pick(names, b)] for b in BONES]), map=A.astype("f4"), wmap=W5.astype("f2"), known=known, bone=np.array([[k] + [str(x) for x in v] for k, v in names.items()]))
    print(f"PACKED {kind}: {len(i)} points; {seen:.0%} of the painted pixels seen directly, {known[mask5].mean():.1%} have a place")


def moves(tight=1.0):
    rows = {k: [] for k in KINDS}; NAMES = None
    lua = (ROOT / "tests/packs/people_record.lua").read_text(encoding="utf-8"); NAMES = [x.strip('" ') for x in lua.split("local BONES = {")[1].split("}")[0].split(",")]
    for line in open(RAW / "moves.txt"):
        q = line.strip().split(";"); b = {}
        for x in q[4:]: y = x.split(","); b[NAMES[int(y[0]) - 1]] = [float(t) for t in y[1:]]
        rows[q[0]].append(("climb" if q[1] == "1" else "lunge" if q[2] == "true" else q[3] if q[3] != "-" else "walk", [b[pick(b, x)] for x in BONES]))
    for k, R in rows.items():
        B = np.array([r[1] for r in R]); M = mats(B); L = inv(M[:, IX["UpperChest"]])[:, None] @ M; probe = np.array([[0, 0, 0], [15, 0, 0], [0, 15, 0]]); F = (np.einsum("pbij,kj->pbki", L[..., :3, :3], probe) + L[..., None, :3, 3]).reshape(len(L), -1, 3); keep = [0]
        for i in range(1, len(F)):
            if np.linalg.norm(F[keep] - F[i], axis=-1).max(1).min() > tight * 3: keep.append(i)
        np.savez_compressed(SCANS / f"{k}_moves.npz", b=B[keep], what=np.array([R[i][0] for i in keep])); print(f"MOVES {k}: {len(keep)} different poses out of {len(R)}:", {w: sum(R[i][0] == w for i in keep) for w in ("climb", "walk", "lunge", "burn")})


class Zed:
    def __init__(self, kind):
        z = np.load(SCANS / f"{kind}_skin.npz"); self.kind = kind; self.p, self.n, self.c, self.w, self.uv = (z[k].astype(t) for k, t in (("p", "f4"), ("n", "f4"), ("c", "f4"), ("w", "f4"), ("uv", "i4")))
        self.rest = mats(z["rest"]); self._map, self.known, self._w = z["map"], z["known"], z["wmap"].astype("f4"); self.bone = {r[0]: np.array(r[5:8], float) @ C.T for r in z["bone"]}; self._m = None
        w_ = {"Slow": .86, "Boomer": 1.08}.get(kind, .62); ok = self._solid() & (np.abs(self.p[:, 1]) < w_) & (self.p[:, 0] < 1.0) & (self.p[:, 0] > -.62); self.p, self.n, self.c, self.w, self.uv = (x[ok] for x in (self.p, self.n, self.c, self.w, self.uv))
    def _solid(self, r=.02, need=5):
        k = np.floor(self.p / r).astype(np.int64) + 512; key = lambda q: (q[:, 0] << 40) | (q[:, 1] << 20) | q[:, 2]; u, c = np.unique(key(k), return_counts=True); near = np.zeros(len(k), int)
        for o in np.ndindex(3, 3, 3): q = key(k + np.array(o) - 1); j = np.clip(np.searchsorted(u, q), 0, len(u) - 1); near += np.where(u[j] == q, c[j], 0)
        return near >= need
    def poses(self):
        if self._m is None: z = np.load(SCANS / f"{self.kind}_moves.npz"); self._m = mats(z["b"]); self.what = z["what"]
        return self._m
    def posed(self, bone=None, sel=slice(None), M=None):
        """(poses, points, 3): where the points are in every pose, in our frame, as seen by something fixed to that bone."""
        M = self.poses() if M is None else M; S = M @ inv(self.rest); i = IX[bone] if bone else None
        if bone: S = (self.rest[i] @ inv(M[:, i]))[:, None] @ S
        c = np.eye(4); c[:3, :3] = C; T = (c @ S @ np.linalg.inv(c)).astype("f4"); p, w = self.p[sel], self.w[sel]; q = np.concatenate([p, np.ones((len(p), 1), "f4")], 1)
        K = T[:, :, :3, :].transpose(1, 3, 0, 2).reshape(len(BONES) * 4, -1); return ((w[:, :, None] * q[:, None, :]).reshape(len(p), -1) @ K).reshape(len(p), len(T), 3).transpose(1, 0, 2)
    def map(self, size=1024):
        A, k = self._map, self.known
        if size == 1024:
            y = np.clip((np.arange(1024) + .5) / 2 - .5, 0, 511); i = np.floor(y).astype(int); j = np.minimum(i + 1, 511); f = y - i; B, kk = 0, 0
            for a, fa in ((i, 1 - f), (j, f)):
                for b, fb in ((i, 1 - f), (j, f)): w = np.outer(fa, fb) * k[np.ix_(a, b)]; B = B + A[np.ix_(a, b)] * w[..., None]; kk = kk + w
            A, k = B / np.maximum(kk, 1e-6)[..., None], kk > .01
        return A[..., :3], A[..., 3:] / np.maximum(np.linalg.norm(A[..., 3:], axis=-1, keepdims=True), 1e-6), k


    def pull(self, *bones, size=1024):
        """How strongly these bones hold each pixel of the texture (0..1): tells sleeves, legs and head from the trunk."""
        w = self._w[..., [IX[b] for b in bones]].sum(-1); return np.repeat(np.repeat(w, 2, 0), 2, 1) if size == 1024 else w


def splat(P, N, col, yaw, pitch, size=420, span=1.7, mid=(.1, 0, .72), light=True):
    """A quick picture of coloured points: no Blender scene needed."""
    a, b = math.radians(yaw), math.radians(pitch); f = np.array([math.cos(a) * math.cos(b), math.sin(a) * math.cos(b), math.sin(b)]); r = np.array([-math.sin(a), math.cos(a), 0]); u = np.cross(f, r)
    q = P - np.array(mid); x, y, d = q @ r, q @ u, q @ f; px = ((x / span + .5) * size).astype(int); py = ((.5 - y / span) * size).astype(int); face = N @ f > -.05
    if light: s = (.55 + .45 * np.clip(N @ (f * .5 + np.array([0, 0, .8])), 0, 1)); col = col * s[:, None]
    img = np.full((size, size, 3), .16); dep = np.full((size, size), -9.0); o = np.argsort(d)
    for dy in (0, 1, -1):
        for dx in (0, 1, -1):
            X, Y = px[o] + dx, py[o] + dy; ok = (X >= 0) & (X < size) & (Y >= 0) & (Y < size) & face[o]; X, Y, D, K = X[ok], Y[ok], d[o][ok] - .004 * (abs(dx) + abs(dy)), col[o][ok]
            np.maximum.at(dep, (Y, X), D); hit = D >= dep[Y, X] - 1e-6; img[Y[hit], X[hit]] = K[hit]
    return img

def look(kind, tex=None):
    z = Zed(kind); t = load(tex or ROOT / f"art/original/{TEX[kind]}.png"); s = t.shape[0] // 512; col = t[z.uv[:, 1] * s + s // 2, z.uv[:, 0] * s + s // 2]
    rows = [np.concatenate([splat(z.p, z.n, col * 1.6, y, 10) for y in (0, 60, 120, 180)], 1)]
    M = z.poses(); pick_ = np.linspace(0, len(M) - 1, 4).astype(int); Q = z.posed(None, M=M[pick_]); rows.append(np.concatenate([splat(q, z.n, col * 1.6, 40, 10) for q in Q], 1)); return np.concatenate(rows, 0)


def atlas(kind, cell=256, side=4):
    """All pictures of one body's things, 16 to a sheet, and every model with its place on it, small numbers and only what the game needs: packs/people/art/<kind>_things1.png ... and <kind>_<thing>.lua"""
    import re
    out = ROOT / "mods/ZombievillePlus/packs/people/art"; low = kind.lower(); files = sorted((ROOT / "art/models").glob(f"people_*_{kind}.lua")); total = 0
    src = (ROOT / "art/model_src/people.py").read_text(encoding="utf-8"); names = set(re.findall(r'(\w+)=', "".join(src.split(d + " = dict(")[1].split(")")[0] + " " for d in ("HEADS", "FACES", "BODIES")))); files = [f for f in files if f.stem[7:-len(kind) - 1] in names]; n_ = side * side; sheets = [np.zeros((cell * side, cell * side, 3)) for _ in range(0, len(files), n_)]
    for i, f in enumerate(files):
        n = f.stem[7:-len(kind) - 1]; big = sheets[i // n_]; x, y = i % n_ % side, i % n_ // side; t = load(f.with_suffix(".png")); 
        while len(t) > cell: t = half(t)
        big[y * cell:(y + 1) * cell, x * cell:(x + 1) * cell] = t; text = f.read_text().replace("return {", f"return {{sheet={i // n_ + 1},", 1); a, b = text.split("uv={", 1); uv, rest = b.split("}}", 1)
        q = np.array([float(v) for v in re.findall(r"-?[\d.]+(?:e-?\d+)?", uv)]).reshape(-1, 2); q = (q.clip(.004, .996) + [x, y]) / side; total += len(q)
        (out / f"{low}_{n}.lua").write_text(a + "uv={" + ",".join("{%.5g,%.5g}" % tuple(v) for v in q) + "}" + rest)
    [f.unlink() for f in out.glob(f"{low}_things*.png")]; [save(b, out / f"{low}_things{i + 1}.png") for i, b in enumerate(sheets)]; print(f"ATLAS {kind}: {len(files)} things, {total} points")

def pairs(kind):
    """Which hats and which glasses cannot be worn together because they would run through each other -> packs/people/art/<kind>_pairs.lua"""
    import re
    from mathutils.bvhtree import BVHTree
    src = (ROOT / "art/model_src/people.py").read_text(encoding="utf-8"); L = lambda d: re.findall(r"(\w+)=", src.split(d + " = dict(")[1].split(")")[0]); out = []; D = {}
    for n in L("HEADS") + L("FACES"):
        f = ROOT / f"art/models/people_{n}_{kind}.lua"
        if not f.exists(): continue
        text = f.read_text(); num = lambda k: np.array([float(x) for x in re.findall(r"-?[\d.]+(?:e-?\d+)?", text.split(k + "={", 1)[1].split("}}" if k != "t" else "}", 1)[0])]); V = num("v").reshape(-1, 3) * [.01, -.01, .01]; T = num("t").astype(int).reshape(-1, 3); D[n] = V, T, pieces(V, T, BVHTree)
    for h in L("HEADS"):
        bad = []
        for f in L("FACES"):
            if h not in D or f not in D: continue
            d = 0
            for a, b in ((h, f), (f, h)):
                V, T, _ = D[a]; P = np.concatenate([V, V[T].mean(1)]); lo = np.min([q[1] for q in D[b][2]], 0); hi = np.max([q[2] for q in D[b][2]], 0); P = P[((P > lo) & (P < hi)).all(1)]; d = max([d] + [in_(D[b][2], p) for p in P])
            if d > .004: bad.append(f)
        out.append(f"{h}={{{','.join(f'{b}=true' for b in bad)}}}"); print(f"PAIRS {kind} {h}: not with {bad}")
    (ROOT / f"mods/ZombievillePlus/packs/people/art/{kind.lower()}_pairs.lua").write_text("-- made by tools/peoplekit.py pairs: these would run through each other\nreturn {" + ",".join(out) + "}\n")

def rgb(c):
    sys.path.insert(0, str(ROOT / "tools")); from artkit import rgb2hsv
    return rgb2hsv(c)

def fit(kind, names, every=1):
    """Hangs the finished models on the body and replays every recorded pose: how deep does anything of the body come INTO the model, how often, and does it ever lose touch?"""
    from mathutils import Vector
    from mathutils.bvhtree import BVHTree
    import re
    z = Zed(kind); src = (ROOT / "art/model_src/people.py").read_text(encoding="utf-8"); bodies = re.findall(r"(\w+)=", src.split("BODIES = dict(")[1].split(")")[0]); Q = {}; out = {}; M = z.poses(); t = load(ROOT / f"art/original/{TEX[kind]}.png")
    arms = z.w[:, [IX[b] for b in ("L_Shoulder", "R_Shoulder", "L_Elbow", "R_Elbow", "L_Wrist", "R_Wrist")]].sum(1) > .5; head = z.w[:, [IX[b] for b in ("Head", "Jaw", "Head_Base", "Top")]].sum(1) > .5
    for n in names or [f.stem[7:-len(kind) - 1] for f in sorted((ROOT / "art/models").glob(f"people_*_{kind}.lua"))]:
        text = (ROOT / f"art/models/people_{n}_{kind}.lua").read_text(); num = lambda k: np.array([float(x) for x in re.findall(r"-?[\d.]+(?:e-?\d+)?", text.split(k + "={", 1)[1].split("}}" if k != "t" else "}", 1)[0])])
        bone = "Hips" if n in ("fanny", "bigfanny") else "Top" if n in ("feather", "daisy", "ticket") else "UpperChest" if n in bodies else "Head"; V = num("v").reshape(-1, 3) * [.01, -.01, .01] + z.bone["joint4" if bone == "Top" else bone]; T = num("t").astype(int).reshape(-1, 3); tree = pieces(V, T, BVHTree); lo, hi = V.min(0) - .02, V.max(0) + .02
        if bone not in Q: Q[bone] = z.posed(bone)
        hs, ss, vs = rgb(t[z.uv[:, 1] * 2 + 1, z.uv[:, 0] * 2 + 1]); stub = {"Basic": (hs > .13) & (hs < .19) & (ss > .8) & (vs < .34) & (z.p[:, 2] > .7), "Fast": (hs > .10) & (hs < .24) & (ss > .2) & (vs < .42) & (z.p[:, 2] > .82) & (z.p[:, 0] < .28), "Slow": (hs > .10) & (hs < .22) & (ss > .3) & (vs < .40) & (z.p[:, 2] > 1.15) & head}.get(kind, np.zeros(len(z.p), bool))       # stiff hairs: may end inside a hat or wig, as long as they do not come out of it
        if bone == "Head":
            c = z.bone["Head"] + [.03, 0, .28] if kind != "Slow" else z.bone["Head"] + [.0, 0, .25]; out_ = [z.p[j] for j in np.nonzero(stub)[0] if max((r[3] for r in (q_.ray_cast(c.tolist(), (z.p[j] - c).tolist()) for q_, _, _ in tree) if r[0] is not None), default=9) + .002 < np.linalg.norm(z.p[j] - c)]
            if out_: print(f"      {n}: {len(out_)} points of the stiff hairs come out of it, e.g. {np.round(out_[0], 2)}")
        rest = np.array([in_(tree, p) for p in z.p[near]]) if (near := np.nonzero(((z.p > lo) & (z.p < hi)).all(1))[0]).size else np.zeros(0); known = set(near[rest > .004].tolist()) if n in ("mohawk", "moustache", "clownnose") else set()      # these grow out of the skin
        deep, who, touch = [], {}, []; at_ = np.zeros(3); far_at = {}; stiff = z.w[:, IX[bone]] > .97; d0, far0, w0 = 0, 9, ""       # what hangs on the same bone never moves against the model: looked at once
        for j in np.nonzero(((Q[bone][0] > lo) & (Q[bone][0] < hi)).all(1) & stiff)[0]:
            if j in known or stub[j]: continue
            e = in_(tree, Q[bone][0][j]); far0 = min(far0, abs(e))
            if e > d0: d0, spot, w0 = e, z.p[j], "arm" if arms[j] else "head" if head[j] else "trunk"
        if d0 > .012: print(f"      {n}: always {d0 * 100:.1f} deep at {np.round(spot, 2)}")
        for i in range(0, len(M), every):
            q = Q[bone][i]; k = np.nonzero(((q > lo) & (q < hi)).all(1) & ~stiff)[0]; k = k[::max(1, len(k) // 1500)]; d, far, w = d0, far0, w0
            for j in k:
                if j in known or stub[j]: continue
                e = in_(tree, q[j]); far = min(far, abs(e))
                if e > d: d, at_, w = e, z.p[j], ("arm" if arms[j] else "head" if head[j] else "trunk")
            deep.append(d); touch.append(far)
            if d > .02: far_at[tuple(np.round(at_, 1).tolist())] = far_at.get(tuple(np.round(at_, 1).tolist()), 0) + 1
            if d > .012: who[w] = who.get(w, 0) + 1
        deep = np.array(deep) * 100; touch = np.array(touch) * 100; what = z.what[::every]; worst = what[deep.argmax()]; print(f"POSES {n:11} {kind}: deeper than 1.2 units in {(deep > 1.2).mean():5.1%} of {len(deep)} poses, than 3 in {(deep > 3).mean():5.1%}; worst {deep.max():4.1f} ({worst}) {who or ''} {far_at or ''}   widest gap {touch.max():.1f}"); out[n] = (deep, touch)
    return out

def pieces(V, T, BVHTree):
    """The model as its closed pieces (hat, brim, button ...), each with its own search tree and box."""
    _, one = np.unique(np.round(V * 2000).astype(int), axis=0, return_inverse=True); one = one.ravel(); F = one[T]; F = F[(F[:, 0] != F[:, 1]) & (F[:, 1] != F[:, 2]) & (F[:, 0] != F[:, 2])]; W = np.zeros((one.max() + 1, 3)); W[one] = V; tag = np.arange(len(W))
    while True:
        m = tag[F].min(1); new = tag.copy(); [np.minimum.at(new, F[:, k], m) for k in range(3)]; new = new[new]
        if (new == tag).all(): break
        tag = new
    return [(BVHTree.FromPolygons(W.tolist(), f.tolist()), W[f].min((0, 1)) - .02, W[f].max((0, 1)) + .02) for t in np.unique(tag[F[:, 0]]) for f in (F[tag[F[:, 0]] == t],)]

def in_(tree, p):
    """How deep a point is inside a model made of closed pieces (negative: outside, by that distance)."""
    from mathutils import Vector
    best = -9; P = Vector(p.tolist())
    for t, lo, hi in tree:
        if (p < lo).any() or (p > hi).any(): continue
        q, n, _, d = t.find_nearest(P)
        if q is None: continue
        if (P - q).dot(n) < 0:
            for up in (Vector((.137, .211, .967)).normalized(), Vector((-.31, .83, -.46)).normalized()):
                o, k = P.copy(), 0
                for _ in range(24):
                    h = t.ray_cast(o, up)[0]
                    if h is None: break
                    k += 1; o = h + up * 1e-5
                if k % 2 == 0: d = -abs(d)
        else: d = -d
        best = max(best, d)
    return best

if __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:]
    if a[0] == "pack": [pack(k) for k in (a[1:] or KINDS)]
    elif a[0] == "moves": moves()
    elif a[0] == "fit": fit(a[1], a[2:])
    elif a[0] == "pairs": [pairs(k) for k in a[1:]]
    elif a[0] == "atlas": [atlas(k) for k in a[1:]]
    elif a[0] == "look":
        for k in (a[1:] or KINDS): save(look(k), ROOT / f"art/previews/people/{k}_body.png"); print("LOOK", k)
