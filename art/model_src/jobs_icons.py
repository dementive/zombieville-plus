"""Pack "jobs": the little pictures of the challenges, made from tiny models that are only photographed, never put in the game.
  sh tools/bl.sh art/model_src/jobs_icons.py [name ...]        -> art/icons/jobs/<name>.png (256 x 256, transparent)"""
import sys, tempfile
from pathlib import Path
ROOT = Path(__file__).resolve().parent.parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import creaturekit, modelkit
from creaturekit import *
from modelkit import PALETTE, SOLIDS, LAMPS
V3 = lambda *p: Vector(p)
RED, CREAM, BLACK, GOLD, GREEN = (.42, .07, .06), (.52, .48, .38), (.09, .085, .10), (.50, .35, .08), SKIN.green
def zombie_face(at=(0, 0, 0), k=1.0, look=EYE.yellow, skin=SKIN.green, seed=2):
    a = V3(*at); paint(blob(.42 * k, a, (.95, 1.0, 1.06), 4, .05, seed), "skin", skin, moles=6)
    for s, r in ((1, .135), (-1, .115)): eyeball(r * k, a + V3(.34, s * .155, .10) * k, (1, s * .15, 0), look)
    paint(chunk((.10 * k, .34 * k, .13 * k), a + V3(.36, 0, -.17) * k, bevel=.4), "skin", (.20, .05, .05))
    for i, y in enumerate((-.11, .0, .10)): paint(chunk((.05 * k, .065 * k, .07 * k), a + V3(.42, y, -.13 - .06 * (i % 2)) * k, bevel=.3), "bone", STUFF.tooth)
    for s in (1, -1): paint(blob(.09 * k, a + V3(-.02, s * .41, .02) * k, (.6, .6, 1), 2), "skin", skin)
def glass_jaw():                                                       # a jaw of glass, cracked
    for up in (1, -1):
        paint(tube([V3(.42 * math.cos(a), .46 * math.sin(a), up * (.14 + .04 * abs(math.sin(a)))) for a in [k * .28 - 1.4 for k in range(11)]], [.095] * 11, 8), "gel", (.32, .10, .12))
        for k in range(8): a = k * .33 - 1.155; paint(chunk((.11, .125, .17), V3(.44 * math.cos(a), .48 * math.sin(a), up * .035 + up * .02), (0, 0, a), bevel=.3, seed=k), "silver", (.36, .56, .62), cracks=(.8, .95, 1) if k in (2, 5) else None) if k in (2, 5) else paint(chunk((.11, .125, .17), V3(.44 * math.cos(a), .48 * math.sin(a), up * .055), (0, 0, a), bevel=.3, seed=k), "silver", (.36, .56, .62))
def big_head():
    zombie_face((0, 0, .5), 1.25); paint(chunk((.22, .30, .28), (0, 0, -.14), bevel=.2), "cloth", CLOTH.brown); paint(chunk((.18, .24, .20), (0, 0, -.36), bevel=.2), "cloth", CLOTH.denim)
    for s in (1, -1): paint(tube([V3(0, s * .15, -.05), V3(.22, s * .20, -.08)], [.05, .045], 7), "skin", GREEN)
def fast_food():                                                      # a burger on the run
    paint(blob(.45, (0, 0, .22), (1, 1, .62), 4, .02), "skin", (.46, .27, .10)); paint(lathe([(0, -.30), (.38, -.30), (.45, -.22), (.44, -.12), (0, -.12)], 20), "skin", (.46, .27, .10))
    paint(lathe([(0, -.12), (.46, -.12), (.48, -.04), (.46, .03), (0, .03)], 20), "leather", (.20, .10, .06)); paint(cloth_ring([V3(.45 * math.cos(k * math.tau / 26), .45 * math.sin(k * math.tau / 26), .10) for k in range(26)], .10, 1.16, .03, .8), "cloth", (.24, .42, .10)); paint(chunk((.80, .80, .035), (0, 0, .055), (0, 0, .5), bevel=.2), "cloth", (.55, .38, .06))
    r = random.Random(1)
    for k in range(16): a, e = r.random() * 6.3, .5 + r.random() * .9; paint(blob(.024, (.44 * math.cos(a) * math.cos(e), .44 * math.sin(a) * math.cos(e), .22 + .275 * math.sin(e)), (1, 1.6, .7), 1), "bone", CREAM)
    for s in (1, -1): paint(tube([V3(0, s * .17, -.28), V3(.12 * s, s * .18, -.50), V3(.02 + .16 * s, s * .18, -.66)], [.05, .045, .04], 7), "leather", BLACK); paint(blob(.09, (.07 + .16 * s, s * .18, -.68), (1.5, .9, .7), 2), "leather", RED)
def low_gravity():
    o = paint(blob(.5, (0, 0, 0), n=4, wonk=.01), "stone", (.42, .43, .46), moles=5)
    for at, r in (((.40, .15, .22), .13), ((.42, -.20, -.10), .16), ((.30, .10, -.36), .09), ((.34, -.22, .30), .08), ((.44, .22, -.10), .06)): p = V3(*at).normalized() * .495; o = paint(ring(r, r * .24, p, p.to_track_quat("Z", "Y").to_euler(), 18, 6), "stone", (.46, .47, .50)); o = paint(lathe([(0, .0), (r, .0), (r, .01), (0, .01)], 16), "stone", (.24, .25, .28)); o.location, o.rotation_euler = p, p.to_track_quat("Z", "Y").to_euler()
    paint(tube([V3(.05, .1, .48), V3(.05, .12, .86)], [.018, .018], 6), "silver", STUFF.silver); paint(chunk((.02, .30, .20), (.05, .27, .75), bevel=.05), "cloth", RED)
def lights_out():
    lathe_ = lathe([(0, .60), (.20, .57), (.36, .40), (.40, .20), (.34, .0), (.20, -.18), (.17, -.28), (0, -.28)], 20); paint(lathe_, "silver", (.13, .14, .19))
    for k in range(4): paint(ring(.165, .035, (0, 0, -.33 - .075 * k), n=16, m=6), "metal", STUFF.steel)
    paint(blob(.09, (0, 0, -.64), (1, 1, .7), 2), "metal", BLACK)
    for s in (1, -1): eyeball(.09, (.34, s * .13, .24), (1, 0, 0), EYE.yellow)
def double_trouble(): zombie_face((-.12, .36, .10), .82, seed=5, skin=SKIN.olive); zombie_face((.12, -.34, -.06), .86, look=EYE.red)
def floor_lava():
    for x, y, z, r in ((0, 0, 0, .56), (.15, .3, .0, .30), (-.1, -.35, 0, .28)): paint(blob(r, (x, y, z), (1, 1, .22), 3, .10), "lava", (.14, .08, .07), cracks=(1, .45, .05))
    for y, x, h in ((-.05, 0, .62), (.26, .05, .40), (-.30, .02, .44)): lit(spike((x, y, .02), (0, .05, 1), h, .15, (0, .1, 0), 9, 6), (1, .30, .02)); lit(spike((x + .10, y, .02), (0, .05, 1), h * .55, .09, (0, .1, 0), 9, 6), (1, .72, .12))
def roulette():
    for at, r, c in (((0, .26, .0), (.3, .2, .5), RED), ((.10, -.32, -.08), (.1, -.3, .1), CREAM)):
        M = Matrix.Translation(at) @ Euler3(r); o = paint(chunk((.52, .52, .52), bevel=.28, wonk=.0), "bone" if c == CREAM else "leather", c); o.matrix_world = M
        for face, spots in (((1, 0, 0), ((0, 0), (.13, .13), (-.13, -.13), (.13, -.13), (-.13, .13))), ((0, 0, 1), ((.12, .12), (-.12, -.12))), ((0, 1, 0), ((0, 0), (.12, .12), (-.12, -.12))), ((0, -1, 0), ((.12, .12), (-.12, -.12)))):
            n = V3(*face); u = V3(0, 0, 1) if abs(n.z) < .5 else V3(1, 0, 0); v = n.cross(u)
            for a, b in spots: o = paint(blob(.048, n * .252 + u * a + v * b, n=2, wonk=0), "flat", BLACK if c == CREAM else CREAM); o.matrix_world = M @ o.matrix_world
def Euler3(r):
    from mathutils import Euler
    return Euler(r).to_matrix().to_4x4()
def slippery():                                                       # a banana peel
    paint(tube([V3(0, 0, .02), V3(.02, .02, .34), V3(.06, .05, .52)], [.10, .085, .045], 9), "leather", (.52, .38, .07)); paint(blob(.05, (.065, .055, .53), n=2), "wood", (.16, .10, .05))
    for k in range(4): a = k * math.pi / 2 + .5; d = V3(math.cos(a), math.sin(a), 0); paint(tube([d * .03 + V3(0, 0, .16), d * .22 + V3(0, 0, .13), d * .42 + V3(0, 0, -.08), d * .62 + V3(0, 0, -.10)], [.09, .105, .085, .02], 8), "leather", (.52, .38, .07), stains=.3)
def speed_freak():
    o = paint(lathe([(0, -.09), (.42, -.09), (.47, -.04), (.47, .06), (.42, .10), (0, .10)], 26), "metal", STUFF.steel); o.rotation_euler = (0, math.pi / 2, 0); o = paint(lathe([(0, .10), (.38, .10), (.38, .11), (0, .115)], 26), "bone", CREAM); o.rotation_euler = (0, math.pi / 2, 0)
    for k in range(12): a = k * math.tau / 12; paint(chunk((.02, .03, .075), (.115, .32 * math.sin(a), .32 * math.cos(a)), (-a, 0, 0), bevel=0), "flat", BLACK)
    paint(tube([V3(.13, 0, 0), V3(.13, .22, .16)], [.022, .010], 6), "flat", RED); paint(blob(.04, (.125, 0, 0), n=2), "flat", RED); paint(tube([V3(0, 0, .46), V3(0, 0, .60)], [.05, .05], 8), "metal", STUFF.steel); paint(lathe([(0, .58), (.10, .58), (.10, .68), (0, .68)], 12), "metal", RED)
    paint(tube([V3(0, .33, .36), V3(0, .42, .46)], [.045, .055], 8), "metal", RED)
def boom_town():
    paint(blob(.44, (0, 0, 0), n=4, wonk=.01), "metal", (.12, .12, .15)); paint(tube([V3(0, 0, .40), V3(.02, .02, .54)], [.13, .13], 12), "metal", STUFF.steel); paint(tube([V3(.02, .02, .54), V3(.04, .10, .68), V3(.05, .26, .72)], [.03, .028, .026], 6), "leather", CREAM)
    for k in range(7): a = k * .9; lit(spike((.05, .28, .72), (.4, math.cos(a), math.sin(a)), .19, .045, n=5, rings=3), (1, .62, .08) if k % 2 else (1, .25, .03))
    for s in (1, -1): eyeball(.10, (.38, s * .13, .10), (1, 0, 0), EYE.red)
def tiny():
    zombie_face((0, .10, -.24), .42); paint(chunk((.14, .20, .16), (0, .10, -.48), bevel=.2), "cloth", CLOTH.brown)
    for z in (-.6, .55): paint(chunk((.10, .72, .06), (0, -.02, z), bevel=.2), "wood", STUFF.wood)
    paint(chunk((.05, .20, 1.15), (0, -.34, -.02), bevel=.05), "wood", (.46, .34, .16))
    for k in range(9): paint(chunk((.02, .10 if k % 2 else .16, .022), (.03, -.29 if k % 2 else -.32, -.50 + k * .12), bevel=0), "flat", BLACK)
def no_crates():
    paint(chunk((.78, .78, .74), (0, 0, 0), bevel=.05), "wood", (.24, .15, .08))
    for z in (.31, -.31):
        for s in (1, -1): paint(chunk((.09, .86, .15), (s * .39, 0, z), bevel=.15), "wood", (.33, .22, .12)); paint(chunk((.86, .09, .15), (0, s * .39, z), bevel=.15), "wood", (.33, .22, .12))
    for s in (1, -1): paint(tube([V3(.52, s * -.42, -.40), V3(.52, s * .42, .40)], [.075, .075], 8), "leather", (.50, .06, .05))
def extra_spicy():
    pts = [V3(0, .42, .38), V3(.02, .30, .26), V3(.02, .06, .04), V3(0, -.18, -.18), V3(0, -.36, -.46), V3(0, -.34, -.66)]; paint(tube(pts, [.10, .17, .185, .15, .08, .01], 12), "leather", (.52, .05, .04))
    paint(blob(.15, (0, .41, .37), (1, 1, .8), 2, .1), "leather", (.17, .30, .08)); paint(tube([V3(0, .42, .40), V3(0, .50, .54), V3(0, .60, .58)], [.045, .035, .035], 7), "leather", (.17, .30, .08))
    for y, z in ((.10, .12), (-.08, -.04)): eyeball(.07, (.17, y, z), (1, 0, 0), EYE.red)
def boss_rush():
    zombie_face((0, 0, 0), 1.0, look=EYE.red, skin=SKIN.olive); low = [V3(.37 * math.cos(k * math.tau / 24), .39 * math.sin(k * math.tau / 24), .33) for k in range(24)]
    paint(band(low, [V3(p.x * 1.05, p.y * 1.05, .47) for p in low], .04), "gold", GOLD)
    for i in range(0, 24, 3): p = low[i]; paint(tube([V3(p.x * 1.08, p.y * 1.08, .45), V3(p.x * 1.16, p.y * 1.16, .72 if i % 2 else .66)], [.07, .008], 6), "gold", GOLD); paint(blob(.034, (p.x * 1.13, p.y * 1.13, .42), n=1), "gel", (.55, .05, .10))
def disco():
    o = blob(.46, (0, 0, 0), n=3, wonk=0); m = o.modifiers.new("w", "BEVEL"); m.width = .012; m.segments = 1; m.limit_method = "ANGLE"; m.angle_limit = .05; bpy.ops.object.modifier_apply(modifier="w"); o["flat"] = True; paint(o, "silver", (.42, .40, .56), sharp=5)
    paint(tube([V3(0, 0, .44), V3(0, 0, .74)], [.03, .02], 6), "metal", STUFF.steel)
    for y, z, c, r in ((.48, .34, (1, .2, .6), .10), (-.46, .42, (.2, .9, 1), .12), (-.52, -.30, (1, .8, .2), .08), (.46, -.36, (.4, 1, .3), .10)):
        for a in (0, math.pi / 2): lit(tube([V3(.25, y - r * math.cos(a), z - r * math.sin(a)), V3(.25, y, z), V3(.25, y + r * math.cos(a), z + r * math.sin(a))], [.002, .022, .002], 5), c)
def vampire():                                                        # a heart with fangs
    o = paint(blob(.45, (0, 0, 0), n=4, wonk=0), "gel", (.50, .05, .07))
    for v in o.data.vertices: x, y, z = v.co / .45; v.co = V3(x * .30, y * .50 * (1 - .28 * max(0, -z)), (z * .92 + abs(y) * .55 * (1 - abs(y) * .55) - .12) * .46)
    paint(chunk((.10, .36, .10), (.27, 0, -.02), bevel=.4), "flat", BLACK)
    for s in (1, -1): paint(spike((.31, s * .11, .0), (.05, 0, -1), .20, .045, n=8, rings=4), "bone", STUFF.tooth); eyeball(.08, (.25, s * .15, .20), (1, 0, 0), EYE.yellow)
def hazard():                                                         # for the page itself: a warning sign
    o = paint(mesh([V3(x, y, z) for x in (-.04, .04) for y, z in ((-.56, -.42), (.56, -.42), (0, .56))], [(3, 4, 5), (2, 1, 0), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5)]), "flat", GOLD); paint(blob(.20, (.06, 0, -.04), (.3, 1, .9), 3), "flat", BLACK); paint(chunk((.05, .22, .12), (.07, 0, -.24), bevel=.2), "flat", BLACK)
    for s in (1, -1): paint(blob(.055, (.115, s * .085, -.03), (.3, 1, 1), 2), "flat", GOLD)
VIEW = dict(floor_lava=(20, 18), roulette=(28, 26), slippery=(20, 30), speed_freak=(18, 6), tiny=(12, 6), hazard=(10, 4), glass_jaw=(14, 6), low_gravity=(4, 4), lights_out=(8, 4), disco=(0, 6), fast_food=(22, 16), no_crates=(24, 22), extra_spicy=(4, 6))
ICONS = [glass_jaw, big_head, fast_food, low_gravity, lights_out, double_trouble, floor_lava, roulette, slippery, speed_freak, boom_town, tiny, no_crates, extra_spicy, boss_rush, disco, hazard, vampire]
def shoot(path, name, tex, size=256):
    sc = bpy.context.scene; modelkit.setup_view(sc, None, (VIEW.get(name, (16, 8)),), size * 2, tex)
    for o in sc.objects:                                              # glowing parts keep their plain colour
        if o.type == "MESH" and o.get("lit"): m = bpy.data.materials.new("lit"); m.diffuse_color = (*o["lit"], 1); m.use_nodes = False; o.data.materials.clear(); o.data.materials.append(m)
    pts = [o.matrix_world @ v.co for o in sc.objects if o.type == "MESH" for v in o.data.vertices]; sc.camera.data.type = "ORTHO"; bpy.context.view_layer.update(); inv = sc.camera.matrix_world.inverted(); q = [inv @ p for p in pts]
    lo, hi = [min(p[i] for p in q) for i in (0, 1)], [max(p[i] for p in q) for i in (0, 1)]
    sc.camera.data.ortho_scale = max(hi[0] - lo[0], hi[1] - lo[1]) * 1.12; sc.camera.matrix_world = sc.camera.matrix_world @ Matrix.Translation(((lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2, 0))
    sc.render.film_transparent = True; sc.render.image_settings.color_mode = "RGBA"; sc.render.filepath = str(path); bpy.ops.render.render(write_still=True)
    px = oiio.ImageBuf(str(path)).get_pixels(oiio.FLOAT); h, w = px.shape[:2]; px = px.reshape(h // 2, 2, w // 2, 2, 4).mean((1, 3)); a = px[..., 3]; rgb = np.where(a[..., None] > .01, px[..., :3] / np.maximum(a[..., None], .01), 0); edge = a.copy()
    for _ in range(5): edge = np.maximum.reduce([edge] + [np.roll(edge, d, (0, 1)) * .93 for d in ((0, 1), (0, -1), (1, 0), (-1, 0))])
    rgb = np.clip(rgb * 1.2, 0, 1) * a[..., None] + np.array([.03, .03, .04]) * (1 - a[..., None]); out = np.dstack([rgb, np.clip(np.maximum(a, edge ** 1.5), 0, 1)]).astype(np.float32)
    b = oiio.ImageBuf(oiio.ImageSpec(out.shape[1], out.shape[0], 4, oiio.UINT8)); b.set_pixels(oiio.ROI(), out); b.write(str(path))
want = sys.argv[sys.argv.index("--") + 1:]; out = ROOT / "art/icons/jobs"; out.mkdir(parents=True, exist_ok=True); tmp = Path(tempfile.gettempdir()) / "jobs_icon_tex.png"
for fn in ICONS:
    if want and fn.__name__ not in want: continue
    bpy.ops.wm.read_factory_settings(use_empty=True); PALETTE.clear(); artkit.SPECS.clear(); fn(); modelkit.plain_to_paint(); artkit.render_texture(tmp, 1024); shoot(out / f"{fn.__name__}.png", fn.__name__, tmp); print("ICON", fn.__name__)
tmp.unlink(missing_ok=True)
