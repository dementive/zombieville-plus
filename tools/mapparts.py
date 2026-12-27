"""Makes mods/shared/zcore/map_parts.lua from reference/level_*.json: every building, vehicle and prop of the game by short name.
  python tools/mapparts.py"""
import json, re
from pathlib import Path
R = Path(__file__).resolve().parent.parent
acts = json.load(open(R / "reference/level_actors.json")); mesh = json.load(open(R / "reference/level_meshes.json"))
out = {}
size = {}
for k, v in mesh.items():
    for o in v["owners"]:
        s = [round(2 * x) for x in v["e"]]
        if o not in size or s[0] * s[1] * s[2] > size[o][0] * size[o][1] * size[o][2]: size[o] = s
for k in acts:
    if k.startswith("/Game/Environment/"):
        n = k.split(".")[-1]; out[n[3:-2]] = (k, False, size.get(n, [0, 0, 0]))
for k, v in mesh.items():
    if k.startswith("/Game/Environment/") and "StaticMeshActor" in v["owners"]:
        n = k.split(".")[-1].replace("mesh_", ""); out.setdefault(n, (k, True, [round(2 * x) for x in v["e"]]))
L = ["-- made by tools/mapparts.py: name = {path, size in units, mesh = true for a plain model}", "return {"]
for n, (p, m, s) in sorted(out.items()): L.append(f'["{n}"] = {{path = "{p}", size = {{{s[0]}, {s[1]}, {s[2]}}}{", mesh = true" if m else ""}}},')
(R / "mods/shared/zcore/map_parts.lua").write_text("\n".join(L + ["}"]) + "\n", encoding="utf-8")
print(len(out), "parts")
