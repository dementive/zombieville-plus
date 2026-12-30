"""Uncle Dex's models and, in the same go, a picture of each for the shop and the HUD (transparent, soft dark edge).
  sh tools/bl.sh art/model_src/dex_icons.py art/model_src/dex_chrono.py [name ...]
Models go to art/models (BUILDINGS to art/map: use these for anything that glows), pictures to art/previews/dex/icons/<name>.png,
four views of each to art/previews/dex/<name>.png. Copy what the game needs into mods/ZombievillePlus/packs/dex/art/{map,models,icons,creatures}/"""
import sys
from pathlib import Path
ROOT = Path(__file__).resolve().parent.parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import modelkit
from modelkit import *
from modelkit import PALETTE, SOLIDS, LAMPS
import creaturekit
VIEW = {}                                        # name -> (yaw, pitch); a model file may fill its own VIEW. 90 = a gun seen from its side
def icon(path, name, tex, size=256):
    sc = bpy.context.scene
    modelkit.setup_view(sc, None, (VIEW.get(name, (62, 20)),), size * 2, tex)
    pts = [o.matrix_world @ Vector(c) for o in sc.objects if o.type == "MESH" for c in o.bound_box]                 # fill the frame tightly
    sc.camera.data.type = "ORTHO"; bpy.context.view_layer.update(); inv = sc.camera.matrix_world.inverted(); q = [inv @ p for p in pts]
    lo, hi = [min(p[i] for p in q) for i in (0, 1)], [max(p[i] for p in q) for i in (0, 1)]
    sc.camera.data.ortho_scale = max(hi[0] - lo[0], hi[1] - lo[1]) * 1.12; sc.camera.matrix_world = sc.camera.matrix_world @ Matrix.Translation(((lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2, 0))
    sc.render.film_transparent = True; sc.render.image_settings.color_mode = "RGBA"; sc.render.filepath = str(path); bpy.ops.render.render(write_still=True)
    px = oiio.ImageBuf(str(path)).get_pixels(oiio.FLOAT); h, w = px.shape[:2]; px = px.reshape(h // 2, 2, w // 2, 2, 4).mean((1, 3)); a = px[..., 3]
    rgb = np.where(a[..., None] > .01, px[..., :3] / np.maximum(a[..., None], .01), 0); edge = a.copy()
    for _ in range(5): edge = np.maximum.reduce([edge] + [np.roll(edge, d, (0, 1)) * .93 for d in ((0, 1), (0, -1), (1, 0), (-1, 0))])
    rgb = np.clip(rgb * 1.18, 0, 1) * a[..., None] + np.array([.03, .03, .04]) * (1 - a[..., None])
    out = np.dstack([rgb, np.clip(np.maximum(a, edge ** 1.5), 0, 1)]).astype(np.float32); b = oiio.ImageBuf(oiio.ImageSpec(out.shape[1], out.shape[0], 4, oiio.UINT8)); b.set_pixels(oiio.ROI(), out); b.write(str(path))
args = sys.argv[sys.argv.index("--") + 1:]
ns = {**vars(modelkit), **vars(creaturekit)}; exec(compile(Path(args[0]).read_text(encoding="utf-8"), args[0], "exec"), ns)
VIEW.update(ns.get("VIEW", {}))
if any(n.startswith("dex_") for n in ns.get("BUILDINGS", {})): pass
shots = ROOT / "art/previews/dex"; (shots / "icons").mkdir(parents=True, exist_ok=True)
for kind, table in (("model", ns.get("MODELS", {})), ("building", ns.get("BUILDINGS", {}))):
    for name, fn in table.items():
        if len(args) > 1 and not any(name.endswith(w) for w in args[1:]): continue
        bpy.ops.wm.read_factory_settings(use_empty=True); PALETTE.clear(); artkit.SPECS.clear(); SOLIDS.clear(); LAMPS.clear(); fn()
        if kind == "building": export_building(name, 512); tex = OUT.parent / f"map/{name}.png"
        else: export(name, 512); tex = OUT / f"{name}.png"
        preview(shots / f"{name}.png", None, tex); icon(shots / "icons" / f"{name}.png", name, tex)
for name, cls in ns.get("CREATURES", {}).items():                                         # a puppet's picture: its idle pose as one model
    if len(args) > 1 and not any(name.endswith(w) for w in args[1:]): continue
    bpy.ops.wm.read_factory_settings(use_empty=True); PALETTE.clear(); artkit.SPECS.clear(); c = cls(); c.build(); c.pose("idle", 0); bpy.context.view_layer.update()
    for o in [o for o in bpy.context.scene.objects if o.type == "MESH"]: m = o.matrix_world.copy(); o.parent = None; o.matrix_world = m
    export(name + "_icon", 1024); tex = OUT / f"{name}_icon.png"; icon(shots / "icons" / f"{name}.png", name, tex); [q.unlink() for q in OUT.glob(f"{name}_icon.*")]
