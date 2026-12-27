# The black market's goods: gadgets, bits of gadgets, trinkets (used for their icons), trophies for the town.
# 1 unit = 100 game units; a player is about 1.2 tall. Everything faces +X and stands on the ground.
#   sh tools/bl.sh art/model_src/market_icons.py art/model_src/market.py [name ...]     models AND shop icons
from math import sin, cos, pi, tau
RED, ORANGE, TEAL, CREAM, WOOD, DARK = (.40, .08, .055), (.46, .20, .05), (.08, .25, .27), (.50, .45, .33), (.27, .17, .09), (.075, .07, .085)
IRON, STEEL, PINK, BLUE, PURPLE, GRASS = (.17, .18, .20), (.34, .37, .40), (.50, .20, .27), (.10, .20, .38), (.23, .11, .32), (.16, .27, .09)
RUBBER, WHITE, YEL = (.10, .10, .11), (.52, .51, .47), (.52, .36, .07)
def P(r, a, z=0): return Vector((r * cos(a), r * sin(a), z))
def rod(a, b, r=.05, n=8, r2=None): return tube([a, b], [r, r2 or r], n)
def extrude(outline, h, z=0):
    """A flat shape (x, y points) with a thickness."""
    n = len(outline); V = [(x, y, z) for x, y in outline] + [(x, y, z + h) for x, y in outline]
    return mesh(V, [tuple(range(n))[::-1], tuple(range(n, 2 * n))] + [(i, (i + 1) % n, (i + 1) % n + n, i + n) for i in range(n)])
_text = text
def text(s, size=1, depth=.12, at=(0, 0, 0), rot=(pi / 2, 0, pi / 2), font=None):
    """Raised letters with a third of the triangles."""
    o = _text(s, size, depth, at, rot, font); M = o.matrix_world.copy(); bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=size * .012); bm.to_mesh(o.data); bm.free(); m = o.modifiers.new("d", "DECIMATE"); m.ratio = .42; bpy.context.view_layer.objects.active = o; bpy.ops.object.modifier_apply(modifier="d"); return o
def bevelled(o, w=.02, s=2):
    m = o.modifiers.new("b", "BEVEL"); m.width, m.segments, m.limit_method = w, s, "ANGLE"; bpy.context.view_layer.objects.active = o; bpy.ops.object.modifier_apply(modifier="b"); return o
def googly(r, at, face=(1, 0, .1)):
    f = Vector(face).normalized(); paint(blob(r, at, n=2, wonk=0), "bone", (.58, .57, .52)); paint(blob(r * .5, Vector(at) + f * r * .66, n=2, wonk=0), "flat", (.03, .03, .04))

# ------------------------------------------------------------------------------------------------ gadgets
def blower_base():
    for i in range(3):
        a = i * tau / 3 + pi; paint(tube([P(.05, a, .56), P(.24, a, .30), P(.44, a, .03)], [.055, .05, .06], 8), "metal", IRON); paint(blob(.075, P(.45, a, .045), (1.2, 1.2, .6), 2), "leather", RUBBER)
    paint(lathe([(0, .46), (.13, .46), (.15, .52), (.12, .62), (0, .63)], 12), "metal", STEEL); paint(ring(.135, .03, (0, 0, .52), n=14, m=6), "cloth", (.36, .36, .34))
def blower_head():
    paint(blob(.27, (-.02, 0, .20), (1.25, .92, .88), 3, .05), "wood", ORANGE)                                        # motor housing
    paint(lathe([(0, -.29), (.20, -.27), (.225, -.18), (.225, .18), (.20, .27), (0, .29)], 16), "metal", IRON).rotation_euler = (pi / 2, 0, 0); last_obj().location = (-.06, 0, .17)
    for s in (1, -1):
        for k in range(3): paint(chunk((.24 - .05 * abs(k - 1), .02, .022), (-.06, s * .287, .11 + k * .06), bevel=.1), "flat", (.05, .05, .06))
    paint(tube([(.18, 0, .17), (.42, 0, .15), (.70, 0, .16), (.98, 0, .20)], [.13, .115, .105, .14], 12), "metal", DARK)
    paint(ring(.135, .032, (.97, 0, .20), (0, pi / 2, 0), 16, 6), "wood", ORANGE); paint(lathe([(0, 0), (.115, 0), (.10, -.1), (0, -.11)], 12), "flat", (.03, .03, .035)).rotation_euler = (0, pi / 2, 0); last_obj().location = (.985, 0, .202)
    paint(tube([(-.26, 0, .34), (-.16, 0, .56), (.10, 0, .56), (.20, 0, .36)], [.05, .05, .05, .05], 8), "leather", RUBBER)
    paint(ring(.128, .02, (.52, 0, .152), (0, pi / 2 - .05, 0), 14, 6), "cloth", (.42, .42, .40))                    # duct tape
    googly(.085, (.15, .125, .40), (1, .1, .15)); googly(.07, (.16, -.115, .40), (1, -.3, .1))
def last_obj(): return bpy.context.view_layer.objects.active
def boombox():
    paint(chunk((.34, 1.12, .60), (0, 0, .36), bevel=.16), "metal", (.16, .20, .25)); paint(chunk((.36, .34, .50), (0, 0, .36), bevel=.1), "metal", (.30, .33, .36))
    for f in (1, -1):
        for s in (1, -1):
            c = Vector((f * .165, s * .345, .33)); paint(ring(.185, .032, c, (0, pi / 2, 0), 18, 6), "silver", STUFF.silver)
            paint(lathe([(.18, 0), (.17, .012), (.07, -.05), (.065, .03), (0, .045)], 16), "leather", (.12, .11, .12)).rotation_euler = (0, f * pi / 2, 0); last_obj().location = c
        paint(chunk((.03, .26, .16), (f * .178, 0, .38), bevel=.1), "flat", (.06, .06, .08)); 
        for s in (1, -1): paint(ring(.036, .013, (f * .195, s * .06, .38), (0, pi / 2, 0), 10, 5), "bone", CREAM)
        for k, c in enumerate((RED, YEL, TEAL, CREAM)): paint(chunk((.03, .055, .04), (f * .18, -.105 + k * .07, .53), bevel=.15), "wood", c)
        paint(chunk((.02, .26, .045), (f * .186, 0, .23), bevel=.1), "flat", (.35, .75, .35))
    paint(tube([(0, .46, .62), (0, .44, .80), (0, 0, .84), (0, -.44, .80), (0, -.46, .62)], [.04, .042, .042, .042, .04], 8), "leather", RUBBER)
    paint(rod((-.05, .40, .66), (-.22, .66, 1.18), .014, 6), "silver", STUFF.silver); paint(blob(.032, (-.22, .66, 1.18), n=1), "silver", STUFF.silver)
    for s in (1, -1): paint(chunk((.26, .14, .07), (0, s * .4, .035), bevel=.2), "leather", RUBBER)
    paint(blob(.09, (.18, .50, .56), (.3, 1, 1), 2), "skin", (.44, .10, .30)); paint(text("ROT", .10, .02, (.215, .50, .56)), "flat", (.9, .85, .6))     # a sticker
def gnome():
    ice, snow = (.34, .47, .55), (.50, .54, .57)
    paint(blob(.40, (0, 0, .05), (1.1, 1.1, .28), 3, .18, 3), "gel", ice)
    for i in range(7): a = i * tau / 7 + .3; paint(spike(P(.33, a, .05), P(.55, a, 1), .20 + .07 * (i % 3), .055, (0, 0, 0), 5, 3), "gel", ice)
    for s in (1, -1): paint(blob(.13, (.09, s * .12, .17), (1.35, .9, .8), 2), "leather", (.13, .09, .07))
    paint(blob(.29, (0, 0, .42), (.95, 1.05, 1.0), 3, .05), "cloth", (.09, .17, .30)); paint(ring(.275, .04, (0, 0, .36), n=20, m=6), "leather", STUFF.leather); paint(chunk((.05, .11, .09), (.29, 0, .36), bevel=.2), "silver", STUFF.silver)
    paint(blob(.225, (.03, 0, .78), (1, 1, .92), 3, .04), "skin", (.42, .36, .38))
    paint(blob(.225, (.12, 0, .585), (.75, 1.0, 1.15), 3, .12, 5), "fur", snow); paint(blob(.13, (.20, 0, .40), (.7, .8, 1.2), 2, .1, 6), "fur", snow)
    paint(blob(.072, (.26, 0, .775), n=2), "skin", (.46, .24, .26))
    for s in (1, -1): googly(.05, (.215, s * .085, .855), (1, s * .15, .05)); paint(tube([(.24, s * .035, .905), (.23, s * .14, .945)], [.022, .018], 6), "fur", snow)
    paint(tube([(-.01, 0, .84), (-.01, 0, .92), (-.02, .01, 1.08), (-.06, .02, 1.26), (-.15, .03, 1.42)], [.262, .245, .165, .085, .03], 14), "cloth", (.10, .28, .42)); paint(ring(.250, .035, (-.01, 0, .875), n=18, m=6), "fur", snow); paint(blob(.055, (-.16, .03, 1.43), n=2), "fur", snow)
    for s in (1, -1): paint(tube([(.02, s * .27, .52), (.16, s * .33, .43), (.28, s * .22, .47)], [.095, .085, .075], 8), "cloth", (.09, .17, .30)); paint(blob(.075, (.31, s * .19, .48), n=2), "leather", (.30, .10, .08))
    paint(tube([(.36, .19, .34), (.37, .19, .50)], [.028, .075], 8), "wood", (.42, .28, .13)); paint(blob(.095, (.37, .19, .58), n=2, wonk=.08), "gel", (.30, .52, .62))      # a snow cone
def cow():
    hide, black = (.52, .50, .45), (.085, .075, .08)
    body = paint(blob(.42, (0, 0, .66), (1.38, 1.0, .98), 3, .06, 2), "bone", hide)
    for c, r, s in (((.18, .34, .82), .19, (1.2, .5, .9)), ((-.32, -.30, .80), .22, (1.1, .55, .9)), ((-.25, .33, .56), .15, (1, .55, 1)), ((-.05, .05, 1.03), .20, (1.3, 1, .35)), ((.25, -.34, .58), .15, (1, .5, 1))): paint(blob(r, c, s, 2, .15, int(r * 99)), "bone", black)
    for x in (.33, -.33):
        for s in (1, -1): paint(tube([(x, s * .22, .46), (x * 1.08, s * .24, .22), (x * 1.08, s * .24, .06)], [.135, .115, .115], 9), "bone", hide if x * s > 0 else black); paint(lathe([(0, 0), (.13, 0), (.12, .11), (0, .12)], 10), "leather", (.12, .10, .09)).location = (x * 1.08, s * .24, 0)
    paint(blob(.16, (-.18, 0, .30), (1.1, 1, .8), 2), "skin", PINK)
    for a in range(4): t = a * tau / 4 + .7; paint(rod((-.18 + .08 * cos(t), .08 * sin(t), .24), (-.18 + .09 * cos(t), .09 * sin(t), .12), .03, 6), "skin", PINK)
    paint(blob(.29, (.66, 0, .95), (.95, 1.0, .98), 3, .04), "bone", hide); paint(blob(.20, (.68, -.13, 1.06), (.9, .8, .85), 2), "bone", black)
    paint(blob(.20, (.88, 0, .84), (.8, 1.25, .82), 3, .03), "skin", PINK)
    for s in (1, -1):
        paint(blob(.035, (1.035, s * .08, .88), (.5, 1, 1.2), 1), "flat", (.16, .05, .07)); googly(.10, (.86, s * .135, 1.09), (1, s * .1, .25))
        paint(spike((.62, s * .17, 1.18), (.1, s * .5, 1), .20, .055, (0, -s * .3, .2), 7), "bone", STUFF.bone); paint(blob(.12, (.55, s * .34, 1.05), (.45, 1.25, .6), 2), "bone", black if s > 0 else hide)
    paint(tube([(-.54, 0, .80), (-.72, .04, .72), (-.78, .08, .48)], [.035, .03, .028], 6), "bone", hide); paint(blob(.07, (-.785, .08, .42), (1, 1, 1.4), 2), "hair", black)
    paint(ring(.245, .035, (.50, 0, .84), (0, 1.05, 0), 18, 6), "leather", (.36, .09, .07)); paint(lathe([(0, .15), (.05, .14), (.075, .05), (.095, 0), (0, .0)], 10), "gold", (.55, .37, .10)).location = (.67, 0, .53)
def piano():
    w = [(.0, -.75), (.42, -.75), (.42, .75), (0, .75), (-.35, .74), (-.62, .60), (-.70, .35), (-.80, .10), (-1.02, -.10), (-1.12, -.35), (-1.05, -.62), (-.88, -.75)]
    paint(bevelled(extrude(w, .30, .55), .03), "silk", (.10, .085, .10)); lid = paint(bevelled(extrude([(x * .98 - .02, y) for x, y in w[3:] + [(0, -.75)]], .045), .012), "silk", (.13, .10, .12)); lid.location = (0, -.05, .97); lid.rotation_euler = (.62, 0, 0); lid.location = (0, .0, 1.27)
    paint(extrude([(x * .9 - .04, y * .9) for x, y in w[3:] + [(0, -.75)]], .02, .845), "wood", (.42, .26, .08))
    for k in range(9): y = -.6 + k * .14; paint(rod((-.05, y, .885), (-.35 - .45 * (1 - k / 9), y, .885), .009, 4), "silver", STUFF.silver)
    paint(chunk((.26, 1.34, .06), (.36, 0, .74), bevel=.05), "bone", (.56, .54, .47)); 
    for k in range(13): paint(chunk((.15, .045, .05), (.31, -.60 + k * .10, .785), bevel=.1, wonk=0), "flat", (.05, .045, .05))
    for x, y in ((.22, .58), (.22, -.58), (-.85, -.38)): paint(tube([(x, y, .58), (x, y, .32), (x, y, .06)], [.085, .06, .075], 8), "silk", (.10, .085, .10)); paint(blob(.055, (x, y, .05), n=1), "gold", STUFF.gold)
    paint(chunk((.04, .56, .30), (.02, 0, 1.0), (0, -.2, 0), bevel=.05), "silk", (.13, .10, .12)); paint(chunk((.02, .40, .22), (.05, 0, 1.01), (0, -.2, 0), bevel=.02), "cloth", CREAM)
def mower():
    paint(chunk((.86, .66, .20), (.02, 0, .24), bevel=.35, wonk=.03), "wood", (.42, .07, .055)); paint(chunk((.55, .72, .10), (.0, 0, .33), bevel=.3), "wood", (.36, .06, .05))
    paint(lathe([(.21, 0), (.23, .04), (.21, .16), (.13, .22), (0, .23)], 16), "metal", IRON).location = (.0, 0, .36); paint(lathe([(.10, 0), (.12, .05), (.05, .10), (0, .10)], 12), "metal", (.36, .30, .10)).location = (0, 0, .57)
    for x in (.36, -.34):
        for s in (1, -1): r = .16 if x > 0 else .20; paint(lathe([(0, -.05), (r * .8, -.055), (r, -.035), (r, .035), (r * .8, .055), (0, .05)], 14), "leather", RUBBER).rotation_euler = (pi / 2, 0, 0); last_obj().location = (x, s * .39, r); paint(lathe([(0, -.07), (r * .45, -.065), (r * .45, .065), (0, .07)], 10), "metal", (.42, .38, .26)).rotation_euler = (pi / 2, 0, 0); last_obj().location = (x, s * .39, r)
    for s in (1, -1): paint(tube([(-.36, s * .27, .28), (-.72, s * .27, .72), (-.98, s * .25, 1.02)], [.032, .032, .032], 7), "metal", STEEL)
    paint(rod((-.98, .28, 1.02), (-.98, -.28, 1.02), .045, 8), "leather", RUBBER); paint(blob(.18, (-.52, 0, .36), (1.2, 1.35, .9), 2, .1), "cloth", (.17, .20, .12))
    # the skull in a hood on the front, and teeth along the deck: the grim part
    paint(blob(.17, (.32, 0, .56), (.95, .92, 1), 3, .05), "bone", STUFF.bone); paint(chunk((.14, .17, .10), (.39, 0, .44), bevel=.25), "bone", STUFF.bone)
    for s in (1, -1): paint(blob(.048, (.455, s * .062, .58), (.6, 1, 1.1), 2), "flat", (.95, .20, .05)); 
    for k in range(3): paint(chunk((.02, .022, .05), (.463, -.04 + k * .04, .435), bevel=.1), "flat", (.08, .06, .05))
    V = []; hood = tube([(.44, 0, .60), (.36, 0, .60), (.24, 0, .58), (.10, 0, .55)], [.185, .225, .23, .14], 14, cap=False); m = hood.modifiers.new("s", "SOLIDIFY"); m.thickness = .035; m.offset = 1; bpy.context.view_layer.objects.active = hood; bpy.ops.object.modifier_apply(modifier="s"); paint(hood, "cloth", (.10, .095, .12))
    for k in range(7): paint(spike((.44, -.27 + k * .09, .17), (1, 0, -.25), .13, .035, (0, 0, 0), 5, 3), "bone", STUFF.tooth)
    for k in range(9): paint(blob(.045 + .02 * (k % 3), (-.25 + (k * .37) % .62, -.30 + (k * .23) % .60, .39), (1, 1, .16), 1), "gel", (.30, .03, .04))
def beans():
    """One giant can of beans. You stand on it."""
    paint(lathe([(0, .10), (.36, .10), (.385, .13), (.385, .16), (.365, .18), (.365, .86), (.385, .88), (.385, .92), (.35, .93), (.34, .90), (0, .90)], 22), "silver", (.42, .44, .47))
    paint(lathe([(.372, .22), (.378, .24), (.378, .80), (.372, .82)], 22), "cloth", (.12, .28, .30)); paint(lathe([(.380, .40), (.386, .41), (.386, .63), (.380, .64)], 22), "cloth", (.46, .10, .06))
    for f in (0, pi): t = paint(text("BEANS", .235, .035, (0, 0, 0)), "flat", (.88, .80, .55)); t.matrix_world = Matrix.Rotation(f, 4, "Z") @ Matrix.Translation((.385, 0, .515)) @ Matrix.Rotation(pi / 2, 4, "Z") @ Matrix.Rotation(pi / 2, 4, "X"); curl(t, .39)
    for i in range(3): a = i * tau / 3; paint(lathe([(.05, .12), (.07, .06), (.13, -.06), (.11, -.07), (0, 0)], 10), "metal", IRON).location = P(.20, a, 0)
    for i in range(5): a = i * 1.35; paint(blob(.075, P(.16 + .05 * (i % 2), a, .925), (1.35, .85, .7), 2, .03, i), "gel", (.42, .16, .05))
    for s in (1, -1): paint(tube([P(.37, s * pi / 2, .25), P(.50, s * pi / 2, .30), P(.50, s * pi / 2, .70), P(.37, s * pi / 2, .78)], [.03, .035, .035, .03], 7), "metal", IRON)
def curl(o, r):
    """Wrap a flat object around the Z axis at radius r, so painted letters follow a can."""
    bpy.context.view_layer.update(); M = o.matrix_world.copy(); f = 1 if M.translation.x > 0 else -1
    for v in o.data.vertices: p = M @ v.co; a = p.y / r; d = r + (abs(p.x) - abs(M.translation.x)); v.co = Vector((f * d * cos(a), d * sin(a), p.z))
    o.matrix_world = Matrix()
def twister():
    """One ring of the tornado: a fat, lumpy curl of dust with torn wisps. The game stacks and spins nine of them."""
    n = 40; pts = [P(.86 + .045 * sin(i * tau / n * 2), i * tau / n, .05 * sin(i * tau / n * 2 + .8)) for i in range(n)]
    V, F = [], []
    for i in range(n):
        a = i * tau / n; r = .155 + .05 * sin(a * 3) + .02 * sin(a * 7 + 1); c = pts[i]; d = Vector((cos(a), sin(a), 0))
        for k in range(9): b = k * tau / 9; V.append(c + d * (r * .8 * cos(b)) + Vector((0, 0, r * 1.15 * sin(b))))
    for i in range(n):
        for k in range(9): F.append((i * 9 + k, ((i + 1) % n) * 9 + k, ((i + 1) % n) * 9 + (k + 1) % 9, i * 9 + (k + 1) % 9))
    paint(mesh(V, F), "cloth", (.29, .25, .185))
    for i in range(6):                                                     # long streaks lying in the dust
        a = i * tau / 6 + .4; q = [a + t * .15 for t in range(9)]
        paint(tube([P(.86 + .045 * sin(b * 2) + (.155 + .05 * sin(b * 3)) * .66, b, (-.09, .07, .0)[i % 3] + .05 * sin(b * 2 + .8) + t * .008) for t, b in enumerate(q)], [.012, .035, .05, .058, .06, .055, .045, .03, .01], 7), "cloth", ((.36, .315, .235), (.19, .16, .12))[i % 2])
def jar():
    paint(lathe([(0, 0), (.26, 0), (.31, .05), (.31, .50), (.24, .60), (.24, .66), (0, .66)], 18), "gel", (.24, .34, .36)); paint(lathe([(.255, .62), (.27, .64), (.27, .76), (.24, .79), (0, .79)], 18), "metal", (.44, .32, .10))
    for k in range(6): r_ = .06 + .042 * k; paint(tube([Vector((.315 - .012 * abs(k - 3), 0, .09 + .083 * k)) if 0 else Vector((.318 * cos(a), .318 * sin(a), .09 + .083 * k + .03 * sin(a * 2 + k))) for a in [-(.2 + .19 * k) + (.4 + .38 * k) * j / 8 for j in range(9)]], [.012, .03, .036, .038, .038, .038, .036, .03, .012], 7), "gel", (.50, .53, .50)).rotation_euler = (0, 0, -1.0)
    tag = [chunk((.03, .34, .24), (.33, 0, .30), bevel=.05), text("DO NOT", .082, .012, (.353, 0, .345)), text("OPEN", .10, .012, (.353, 0, .25))]; [paint(o, k, c) for o, k, c in zip(tag, ("cloth", "flat", "flat"), (CREAM, (.35, .05, .04), (.35, .05, .04)))]
    for o in tag: bpy.context.view_layer.update(); o.matrix_world = Matrix.Rotation(.62, 4, "Z") @ o.matrix_world
def disco():
    n, m = 18, 11; quads = {}
    for i in range(m):
        t0, t1 = pi * i / m, pi * (i + 1) / m; k = max(4, round(n * sin((t0 + t1) / 2)))
        for j in range(k):
            a0, a1 = tau * j / k, tau * (j + 1) / k; c = [Vector((sin(t) * cos(a), sin(t) * sin(a), cos(t))) for t, a in ((t0, a0), (t1, a0), (t1, a1), (t0, a1))]; mid = sum(c, Vector()) / 4
            quads.setdefault((i * 5 + j * 3 + i * j) % 5, []).append([(mid + (p - mid) * .88) * .5 for p in c])
    paint(ball(.482, n=3), "flat", (.07, .07, .09))
    for g, qs in quads.items():
        V, F = [], []
        for q in qs: b = len(V); V += q + [p * .97 for p in q]; F += [(b, b + 1, b + 2, b + 3)] + [(b + i, b + 4 + i, b + 4 + (i + 1) % 4, b + (i + 1) % 4) for i in range(4)]
        paint(mesh(V, F), "bone", ((.56, .60, .66), (.40, .46, .54), (.62, .62, .60), (.34, .30, .46), (.30, .48, .52))[g], sharp=20)
    paint(lathe([(.10, .47), (.10, .56), (.04, .58), (0, .58)], 10), "metal", IRON); paint(ring(.05, .016, (0, 0, .61), (pi / 2, 0, 0), 12, 5), "metal", IRON)
def beam(): paint(box((1, .055, .055), (.5, 0, 0)), "flat", (1, 1, 1)); paint(box((1, .02, .02), (.5, 0, 0)), "flat", (1, 1, 1))
def magnet():
    arc = [Vector((-.12 + .42 * cos(a) * -1, .42 * sin(a), 0)) for a in [-pi / 2 + pi * k / 12 for k in range(13)]]
    pts = [Vector((.10, -.42, 0))] + arc + [Vector((.10, .42, 0))]; paint(tube(pts, [.165] * len(pts), 10), "wood", (.44, .06, .05))
    for s in (1, -1): paint(rod((.08, s * .42, 0), (.42, s * .42, 0), .175, 12), "silver", STUFF.silver)
    googly(.10, (-.26, .13, .17), (.5, .1, 1)); googly(.085, (-.27, -.12, .17), (.6, -.3, 1))
def bubblegum():
    paint(blob(.40, (.06, 0, .78), n=3, wonk=.02), "gel", (.52, .20, .33)); paint(tube([(-.30, 0, .30), (-.16, 0, .46), (-.05, 0, .58)], [.05, .07, .11], 9), "gel", (.52, .20, .33))
    paint(chunk((.30, .74, .17), (-.18, 0, .16), (0, -.35, .25), bevel=.12), "cloth", (.10, .28, .36)); paint(chunk((.31, .30, .18), (-.13, .20, .165), (0, -.35, .25), bevel=.1), "silver", (.46, .48, .50)); paint(text("GUM", .15, .03, (0, 0, 0)), "flat", (.9, .8, .3)).matrix_world = Matrix.Translation((-.10, -.10, .27)) @ Matrix.Rotation(.25, 4, "Z") @ Matrix.Rotation(-.35, 4, "Y") @ Matrix.Rotation(pi / 2, 4, "Z")
def bowling():
    b = paint(blob(.50, n=4, wonk=0), "gel", (.17, .08, .25), moles=9, shift=.1)
    for y, z in ((.12, .40), (-.12, .40), (.0, .22)): d = Vector((.34, y, z)).normalized(); paint(lathe([(0, .012), (.068, .012), (.075, 0), (0, -.02)], 12), "flat", (.03, .02, .04)).rotation_euler = d.to_track_quat("Z", "Y").to_euler(); last_obj().location = d * .495
def pin():
    paint(lathe([(0, 0), (.13, 0), (.16, .08), (.195, .26), (.18, .42), (.09, .62), (.075, .70), (.10, .80), (.105, .88), (.07, .97), (0, 1.0)], 16), "bone", (.55, .53, .46))
    for z, r in ((.60, .104), (.68, .083)): paint(ring(r, .018, (0, 0, z), n=16, m=5), "cloth", (.46, .06, .05))
def pinata():
    cols = ((.48, .12, .26), (.50, .33, .07), (.10, .34, .34), (.45, .17, .06), (.24, .36, .09))
    def fringe(c, r, L, axis, n, k0=0):
        d = Vector(axis).normalized(); q = d.to_track_quat("Z", "Y").to_euler()
        for k in range(n):
            o = lathe([(r * .86, 0), (r * 1.0, -.005), (r * 1.10, -L / n * 1.05), (r * .9, -L / n * .9)], 11); o.location = Vector(c) + d * (L / 2 - k * L / n); o.rotation_euler = q; paint(o, "cloth", cols[(k + k0) % 5], sharp=30)
    paint(blob(.24, (0, 0, .74), (1.55, 1, 1), 3), "cloth", cols[1]); fringe((0, 0, .74), .255, .62, (1, 0, 0), 6)
    for x in (.24, -.24):
        for s in (1, -1): paint(rod((x, s * .13, .70), (x, s * .14, .28), .085, 8), "cloth", cols[3]); fringe((x, s * .135, .46), .092, .36, (0, 0, 1), 4, 1 if s > 0 else 3)
    paint(rod((.30, 0, .82), (.46, 0, 1.14), .115, 9), "cloth", cols[0]); fringe((.39, 0, 1.0), .125, .30, (.4, 0, 1), 4, 2)
    paint(blob(.15, (.56, 0, 1.16), (1.45, .95, .95), 3), "cloth", cols[2]); fringe((.58, 0, 1.15), .15, .34, (1, 0, -.12), 4, 1); paint(blob(.105, (.75, 0, 1.12), (.8, 1.1, .95), 2), "cloth", CREAM)
    for s in (1, -1): paint(spike((.43, s * .09, 1.25), (-.1, s * .25, 1), .26, .055, (0, 0, 0), 7, 4), "cloth", cols[0]); googly(.052, (.60, s * .125, 1.24), (.6, s * 1, .3))
    paint(tube([(-.36, 0, .82), (-.52, 0, .72), (-.56, 0, .50)], [.05, .06, .03], 7), "cloth", cols[4])
    paint(rod((0, 0, 0), (0, 0, .62), .045, 8), "wood", WOOD); paint(lathe([(0, 0), (.28, 0), (.24, .07), (.06, .10), (0, .10)], 14), "wood", WOOD); fringe((0, 0, .98), .10, .10, (0, 0, 1), 2, 3)
def candy(kind=0):
    c = ((.52, .12, .22), (.12, .36, .40), (.52, .36, .08))[kind]; paint(blob(.13, n=2, wonk=.02), "gel", c)
    for s in (1, -1): paint(lathe([(.03, 0), (.12, .12), (.10, .13), (.02, .04)], 9), "cloth", c).rotation_euler = (s * pi / 2, 0, 0); last_obj().location = (0, -s * .10, 0)
def moon():
    """The Moon. It was asleep. 1 unit radius; the game makes it nine times bigger."""
    rock = (.42, .41, .37); o = blob(1, n=5, wonk=.03, seed=4); r = random.Random(8); holes = []
    for _ in range(26):
        d = Vector((r.gauss(0, 1), r.gauss(0, 1), r.gauss(0, 1))).normalized()
        if d.x > .45 and abs(d.y) < .62 and -.75 < d.z < .55 or d.z > .72: continue
        holes.append((d, r.uniform(.10, .26)))
    for v in o.data.vertices:
        d = v.co.normalized(); k = 1
        for h, w in holes:
            q = (d - h).length / w
            if q < 1.6: k += w * (.16 * math.exp(-((q - 1.0) / .24) ** 2) - .24 * max(0, 1 - q * q))
        k += .10 * math.exp(-((d - Vector((.96, 0, -.10)).normalized()).length / .17) ** 2)                         # nose
        for s in (1, -1): k += .05 * math.exp(-((d - Vector((.82, s * .42, -.22)).normalized()).length / .20) ** 2)  # cheeks
        v.co = v.co * k
    paint(o, "stone", rock, moles=10, shift=.12, sharp=150)
    for s in (1, -1):
        e = Vector((.80, s * .345, .20)); paint(blob(.235, e, (.62, 1.05, 1), 3, 0), "bone", (.62, .60, .50)); paint(blob(.085, e + Vector((.118, -s * .035, -.055)), (.5, 1, 1), 2, 0), "flat", (.05, .04, .06))
        lid = paint(blob(.258, e + Vector((.004, 0, .03)), (.66, 1.08, 1), 3, 0), "stone", (.33, .32, .31)); [setattr(v, "co", Vector((v.co.x, v.co.y, max(v.co.z, .03 + .22 * s * v.co.y)))) for v in lid.data.vertices]
        paint(tube([e + Vector((.115, -s * .20, .19)), e + Vector((.15, 0, .31)), e + Vector((-.01, s * .27, .36))], [.045, .072, .035], 8), "stone", (.20, .19, .19))
        paint(tube([e + Vector((.095, -s * .13, -.20)), e + Vector((.085, 0, -.255)), e + Vector((.01, s * .15, -.225))], [.018, .034, .018], 7), "stone", (.27, .24, .27))
        paint(blob(.16, (.76, s * .53, -.18), (.32, 1, .8), 2, .05), "skin", (.50, .29, .27))
    paint(tube([(.83, -.27, -.55), (.885, -.13, -.44), (.90, .02, -.415), (.885, .14, -.45), (.82, .27, -.58)], [.03, .052, .056, .052, .03], 8), "flat", (.13, .07, .08)); paint(chunk((.06, .10, .07), (.915, .04, -.455), bevel=.2), "bone", STUFF.tooth)
    cap = paint(tube([(0, 0, .66), (0, 0, .80), (-.05, .04, 1.00), (-.20, .14, 1.24), (-.44, .34, 1.32), (-.66, .58, 1.10), (-.74, .72, .84)], [.76, .70, .55, .36, .21, .12, .06], 20), "cloth", (.12, .15, .33), stripes=((.44, .33, .13), 5))
    paint(blob(.80, (0, 0, .60), (1, 1, .46), 4, 0), "cloth", (.12, .15, .33)); paint(ring(.79, .135, (0, 0, .64), n=34, m=9), "fur", (.50, .48, .42)); paint(blob(.15, (-.75, .74, .74), n=2, wonk=.1), "fur", (.50, .48, .42))
def leaf_pile(): paint(blob(.3, n=2), "fur", GRASS)
def crate(open_=False):
    paint(chunk((.62, .62, .56), (0, 0, .28), bevel=.05), "wood", WOOD)
    for z in (.05, .51):
        for s in (1, -1): paint(chunk((.68, .06, .10), (0, s * .31, z), bevel=.1), "wood", (.36, .24, .13)); paint(chunk((.06, .68, .10), (s * .31, 0, z), bevel=.1), "wood", (.36, .24, .13))

# ------------------------------------------------------------------------------------------------ trinkets (icons)
def t_shoes():                                                              # clown shoes
    for s in (1, -1): x = s * .04; paint(blob(.24, (.30, s * .27, .17), (1.25, 1, .72), 3), "leather", (.45, .08, .05)); paint(blob(.18, (-.12, s * .25, .20), (1.35, .85, .95), 3), "leather", (.45, .08, .05)); paint(lathe([(.10, 0), (.14, .10), (.12, .12), (.05, .02)], 12), "leather", CREAM).location = (-.20, s * .25, .33); paint(chunk((.92, .34, .07), (.09, s * .26, .035), bevel=.3), "leather", (.50, .36, .10)); paint(tube([(.10, s * .25 - .1, .36), (.13, s * .25, .40), (.10, s * .25 + .1, .36)], [.03, .03, .03], 6), "cloth", CREAM)
def t_heart():                                                              # deep fried heart
    for s in (1, -1): paint(blob(.26, (0, s * .155, .56), (.72, 1, 1), 3, .12, 3 + s), "bone", (.50, .29, .08))
    paint(tube([(0, 0, .06), (0, 0, .25), (0, 0, .50)], [.03, .20, .30], 14), "bone", (.50, .29, .08)); r = random.Random(2)
    for i in range(46): d = Vector((r.gauss(0, 1) * .5, r.gauss(0, 1), r.gauss(0, 1) * .9)).normalized(); paint(blob(.035 + .02 * r.random(), Vector((0, 0, .47)) + Vector((d.x * .19, d.y * .34 * (1 if d.z > -.2 else .6), d.z * .33)), n=1, wonk=.3, seed=i), "bone", (.44, .24, .06))
    paint(rod((0, 0, .1), (0, 0, -.22), .035, 7), "wood", WOOD)
def t_pig():                                                                # piggy bank with a hole
    P_ = (.50, .26, .28); paint(blob(.34, (0, 0, .42), (1.2, 1, .95), 3, .03), "skin", P_); paint(blob(.13, (.40, 0, .42), (.6, 1.1, .85), 2), "skin", (.46, .19, .22))
    for s in (1, -1):
        paint(blob(.026, (.475, s * .05, .43), n=1), "flat", (.15, .04, .06)); googly(.05, (.32, s * .145, .56), (1, s * .3, .2)); paint(spike((.18, s * .19, .68), (.2, s * .4, 1), .17, .07, (0, 0, 0), 6, 3), "skin", P_)
        for x in (.2, -.2): paint(rod((x, s * .17, .22), (x, s * .17, .02), .075, 8), "skin", P_)
    paint(chunk((.20, .035, .04), (0, 0, .745), bevel=.1), "flat", (.08, .03, .04)); paint(lathe([(0, 0), (.13, 0), (.13, .03), (0, .03)], 14), "gold", STUFF.gold).rotation_euler = (pi / 2, 0, .1); last_obj().location = (0, .015, .84); paint(chunk((.10, .02, .2), (.05, .335, .45), (0, .3, 0), bevel=.1), "cloth", CREAM)
def t_watch():                                                              # overclocked pocket watch
    paint(lathe([(0, -.06), (.34, -.055), (.38, 0), (.34, .055), (0, .06)], 24), "silver", STUFF.silver).rotation_euler = (0, pi / 2, 0); last_obj().location = (0, 0, .42); paint(lathe([(0, .068), (.30, .064)], 24), "bone", CREAM).rotation_euler = (0, pi / 2, 0); last_obj().location = (0, 0, .42)
    for i in range(12): a = i * tau / 12; paint(chunk((.012, .025, .05), (.068, .25 * sin(a), .42 + .25 * cos(a)), (-a, 0, 0), bevel=0, wonk=0), "flat", (.1, .08, .07))
    for a, L in ((.9, .15), (-.6, .22)): paint(rod((.075, 0, .42), (.075, L * sin(a), .42 + L * cos(a)), .016, 6), "flat", (.40, .05, .04))
    paint(ring(.07, .022, (0, 0, .87), (0, pi / 2, 0), 12, 6), "silver", STUFF.silver)
    for s in (1, -1): paint(tube([(-.02, s * .30, .66), (-.02, s * .42, .84), (-.02, s * .36, .98)], [.07, .06, .015], 8), "gel", (.55, .24, .05))
def t_cactus():                                                             # cactus underpants
    paint(tube([(0, 0, .16), (0, 0, .32), (0, 0, .52)], [.16, .34, .37], 16), "cloth", (.17, .33, .12)); paint(ring(.365, .045, (0, 0, .52), n=22, m=6), "cloth", CREAM)
    for s in (1, -1): paint(tube([(0, s * .16, .30), (.02, s * .27, .12)], [.17, .18], 12), "cloth", (.17, .33, .12)); paint(ring(.175, .03, (.02, s * .275, .11), (s * -.55, 0, 0), 14, 5), "cloth", CREAM)
    r = random.Random(4)
    for i in range(30): a = i * 2.4; z = .20 + .28 * r.random(); R = .27 + .10 * (z - .2) / .28; paint(spike(P(R, a, z), P(1, a, .2), .11, .018, (0, 0, 0), 4, 2), "bone", STUFF.tooth)
    paint(blob(.06, (.37, 0, .42), (.5, 1, 1), 2), "skin", (.50, .14, .24))
def t_teeth():                                                              # vampire dentures
    for z, k in ((.44, 1), (.16, -1)):
        pts = [Vector((.30 * cos(a) - .08, .32 * sin(a), z)) for a in [-1.75 + 3.5 * i / 12 for i in range(13)]]; paint(tube(pts, [.095] * 13, 8), "gel", (.47, .13, .16))
        for i in range(8): a = -1.35 + 2.7 * i / 7; p = Vector((.33 * cos(a) - .08, .35 * sin(a), z - k * .09)); long = i in (2, 5) and k > 0; paint(spike(p + Vector((0, 0, k * .05)), (0, 0, -k), .27 if long else .13, .06, (0, 0, 0), 6, 3) if long else chunk((.07, .085, .13), p, (0, 0, a), bevel=.25), "bone", STUFF.tooth)
    for s in (1, -1): paint(blob(.05, (.02, s * .33, .30), n=2), "metal", STEEL)
def t_rabbit():                                                             # the wrong end of a lucky rabbit
    paint(blob(.33, (0, 0, .36), (1, 1.05, .95), 3, .05), "fur", (.42, .33, .24)); paint(blob(.17, (.27, 0, .46), n=3, wonk=.15), "fur", (.54, .52, .46))
    for s in (1, -1): paint(blob(.17, (.12, s * .24, .16), (1.5, .8, .75), 2), "fur", (.38, .29, .21)); paint(blob(.055, (.36, s * .24, .15), (.4, 1.1, .8), 1), "skin", (.48, .26, .28))
    paint(ring(.09, .025, (0, 0, .74), (0, pi / 2, 0), 12, 6), "silver", STUFF.silver); paint(lathe([(0, 0), (.12, 0), (.10, .09), (0, .10)], 12), "gold", STUFF.gold).location = (0, 0, .63)
def t_bell():                                                               # dinner bell
    paint(lathe([(0, .62), (.09, .60), (.17, .48), (.21, .26), (.32, .10), (.34, .05), (.29, .05), (0, .12)], 20), "gold", (.55, .36, .12)); paint(blob(.09, (0, 0, .04), n=2), "metal", IRON); paint(tube([(0, 0, .60), (0, 0, .72), (0, 0, .95)], [.05, .06, .075], 9), "wood", (.32, .10, .07)); paint(ring(.225, .02, (0, 0, .25), n=20, m=5), "cloth", (.36, .07, .05))
def t_sock():                                                               # sock of doom
    c = (.36, .37, .22); paint(tube([(-.10, 0, .80), (-.10, 0, .55), (-.09, 0, .32), (.0, 0, .17), (.20, 0, .13), (.38, 0, .14)], [.155, .15, .155, .175, .15, .11], 12), "cloth", c); paint(ring(.155, .05, (-.10, 0, .79), n=16, m=6), "cloth", (.42, .10, .07)); paint(ring(.153, .025, (-.10, 0, .66), n=16, m=5), "cloth", (.42, .10, .07))
    paint(blob(.12, (.38, 0, .14), (.9, 1.05, .95), 2), "cloth", (.42, .10, .07)); paint(blob(.055, (.44, -.06, .20), n=2), "skin", (.45, .30, .24))
    for i, (x, z, s) in enumerate(((.18, .52, .07), (.30, .70, .09), (.22, .92, .06))): paint(blob(s, (x, .05 * (-1) ** i, z), n=2, wonk=.2), "gel", (.33, .44, .10))
def t_nugget():                                                             # phoenix nugget
    paint(blob(.30, (0, 0, .34), (.85, 1.15, 1), 3, .22, 6), "bone", (.50, .28, .08)); 
    for s in (1, -1):
        for k in range(3): paint(tube([(-.05, s * .28, .34 + k * .05), (-.10, s * (.48 + .04 * k), .44 + k * .14), (-.14, s * (.56 + .03 * k), .62 + k * .15)], [.05, .065, .012], 7), "gel", ((.50, .10, .04), (.54, .24, .05), (.55, .38, .08))[k])
        googly(.05, (.225, s * .10, .44), (1, s * .2, .1))
    for k in range(3): paint(tube([(0, (k - 1) * .09, .58), (-.02, (k - 1) * .13, .76), (-.05, (k - 1) * .10, .92)], [.05, .055, .01], 7), "gel", ((.54, .24, .05), (.50, .10, .04), (.54, .24, .05))[k])
def t_cannon():                                                             # glass cannonball
    paint(blob(.36, (0, 0, .40), n=4, wonk=.01), "gel", (.22, .36, .44), cracks=(.75, .90, .95), cells=9); paint(lathe([(.08, .72), (.09, .80), (0, .80)], 10), "metal", IRON); paint(tube([(0, 0, .78), (.05, .03, .90), (.13, .02, .97)], [.025, .025, .02], 6), "cloth", CREAM); paint(blob(.06, (.15, .02, .99), n=1, wonk=.3), "flat", (1, .62, .15))
def t_voodoo():                                                             # voodoo zombie doll
    c = (.33, .37, .20); paint(blob(.22, (0, 0, .74), (.9, 1.1, .95), 3, .05), "cloth", c); paint(tube([(0, 0, .56), (0, 0, .36), (0, 0, .24)], [.13, .17, .15], 12), "cloth", (.30, .20, .10))
    for s in (1, -1): paint(tube([(0, s * .14, .48), (.03, s * .36, .42)], [.075, .07], 8), "cloth", c); paint(tube([(0, s * .09, .26), (.02, s * .12, .05)], [.085, .08], 8), "cloth", (.10, .16, .22)); [paint(chunk((.02, .10, .022), (.205, s * .095, .77), (d * .78, 0, 0), bevel=0), "flat", (.06, .05, .05)) for d in (1, -1)]
    for k in range(5): paint(chunk((.02, .018, .05), (.20, -.08 + k * .04, .655), bevel=0), "flat", (.06, .05, .05))
    paint(tube([(.2, -.08, .655), (.2, .08, .655)], [.009, .009], 5), "flat", (.06, .05, .05))
    for a, b, col in (((.12, .10, .50), (.42, .26, .66), (.50, .08, .06)), ((.10, -.10, .40), (.40, -.30, .40), (.10, .30, .50)), ((0, .05, .92), (.08, .20, 1.16), (.52, .38, .08))): paint(rod(a, b, .012, 5), "silver", STUFF.silver); paint(blob(.05, b, n=2), "gel", col)
def t_wallet():                                                             # a wallet on a chain that bites
    paint(chunk((.22, .66, .46), (0, 0, .32), (0, -.15, 0), bevel=.2), "leather", (.27, .14, .07)); paint(chunk((.10, .60, .16), (.06, 0, .56), (0, -.15, 0), bevel=.1), "cloth", (.17, .33, .13)); 
    for k in range(6): paint(spike((.14, -.23 + k * .092, .50), (.35, 0, -1), .10, .035, (0, 0, 0), 5, 3), "bone", STUFF.tooth)
    for s in (1, -1): googly(.07, (.13, s * .14, .60), (1, s * .1, .2))
def t_magnet(): magnet()
def ticket():                                                               # the Golden Ticket
    n = 40; V = []; w, h = .62, .32
    out = [(-w, -h), (w, -h)] + [(w - .07 * cos(a), .07 * sin(a)) for a in [-pi / 2 + pi * k / 6 for k in range(7)]] + [(w, h), (-w, h)] + [(-w + .07 * cos(a), .07 * sin(a)) for a in [pi / 2 - pi * k / 6 for k in range(7)]]
    M_ = Matrix.Translation((0, 0, .5)) @ Matrix.Rotation(.18, 4, "X") @ Matrix.Rotation(pi / 2, 4, "Z") @ Matrix.Rotation(pi / 2, 4, "X")
    a = paint(extrude(out, .05), "gold", (.58, .40, .10)); a.matrix_world = M_; b = paint(extrude([(x * .86, y * .74) for x, y in out], .065), "gold", (.66, .52, .22)); b.matrix_world = M_
    t = paint(text("ADMIT 1", .23, .03, (0, 0, 0)), "flat", (.30, .035, .03)); t.matrix_world = M_ @ Matrix.Translation((0, .06, .075)); t = paint(text("(FOREVER)", .12, .03, (0, 0, 0)), "flat", (.30, .035, .03)); t.matrix_world = M_ @ Matrix.Translation((0, -.13, .075))
def medal():                                                                # the retirement badge
    for s in (1, -1): paint(chunk((.05, .16, .42), (-.02 * s, s * .11, .86), (s * .32, 0, 0), bevel=.1), "cloth", (.36, .07, .06) if s > 0 else (.10, .18, .34))
    paint(lathe([(0, -.05), (.30, -.05), (.34, 0), (.30, .05), (0, .05)], 24), "gold", STUFF.gold).rotation_euler = (0, pi / 2, 0); last_obj().location = (0, 0, .40); paint(ring(.27, .03, (.045, 0, .40), (0, pi / 2, 0), 24, 6), "gold", (.50, .30, .06))
    for f in (1, -1): paint(extrude([((.20 if i % 2 == 0 else .085) * sin(i * pi / 5), (.20 if i % 2 == 0 else .085) * cos(i * pi / 5)) for i in range(10)], .05), "wood", (.42, .07, .05)).matrix_world = Matrix.Translation((f * .045, 0, .40)) @ Matrix.Rotation(f * pi / 2, 4, "Y") @ Matrix.Rotation(f * pi / 2, 4, "Z")

# ------------------------------------------------------------------------------------------------ trophies in town
def goose_statue():
    bronze, stone_ = (.20, .33, .27), (.30, .30, .28)
    paint(lathe([(0, 0), (.62, 0), (.62, .14), (.52, .20), (.46, .26), (.46, .74), (.54, .80), (.56, .90), (0, .90)], 8), "stone", stone_); paint(chunk((.04, .60, .30), (.445, 0, .50), bevel=.1), "gold", (.42, .27, .08)); paint(text("PEACE WAS", .095, .02, (.475, 0, .56)), "flat", (.10, .07, .04)); paint(text("NOT AN OPTION", .072, .02, (.475, 0, .44)), "flat", (.10, .07, .04))
    b = lambda o: paint(o, "gold", bronze); z = .90
    b(blob(.36, (-.06, 0, z + .60), (1.35, 1, .95), 3, .04)); b(tube([(-.42, 0, z + .66), (-.66, 0, z + .80), (-.80, 0, z + .84)], [.18, .09, .02], 9)); b(tube([(.24, 0, z + .72), (.42, 0, z + .98), (.36, 0, z + 1.28), (.42, 0, z + 1.50)], [.20, .13, .105, .115], 11)); b(blob(.17, (.46, 0, z + 1.56), (1.15, .95, .95), 3, .02))
    b(tube([(.58, 0, z + 1.56), (.74, 0, z + 1.53), (.84, 0, z + 1.51)], [.10, .075, .03], 9))
    for s in (1, -1): b(blob(.045, (.55, s * .115, z + 1.62), n=2)); b(tube([(.06, s * .30, z + .74), (-.10, s * .66, z + 1.06), (-.26, s * .92, z + 1.44), (-.42, s * 1.02, z + 1.62)], [.14, .17, .13, .03], 9)); b(tube([(-.10, s * .34, z + .70), (-.34, s * .66, z + .88), (-.52, s * .86, z + 1.10)], [.12, .14, .03], 9)); b(rod((.0, s * .15, z + .32), (.03, s * .16, z + .04), .05, 7)); b(blob(.13, (.10, s * .16, z + .03), (1.35, .9, .35), 2))
    paint(tube([(.80, .30, z + 1.52), (.80, .02, z + 1.52)], [.035, .035], 7), "wood", (.16, .10, .06)); k = extrude([(0, -.045), (.40, -.045), (.52, .0), (.40, .05), (0, .05)], .025); paint(k, "silver", STUFF.silver); k.matrix_world = Matrix.Translation((.80, .0, z + 1.51)) @ Matrix.Rotation(-pi / 2, 4, "Z") @ Matrix.Rotation(pi / 2, 4, "X"); solid_box((1.2, 1.2, 2.4), (0, 0, 1.2))
def star():                                                                 # the walk of fame: one for every retirement
    paint(chunk((1.02, 1.02, .05), (0, 0, .02), bevel=.25, wonk=0), "stone", (.13, .13, .15), stains=.3)
    pts = lambda r: [((r if i % 2 == 0 else r * .45) * cos(i * pi / 5), (r if i % 2 == 0 else r * .45) * sin(i * pi / 5)) for i in range(10)]
    paint(extrude(pts(.47), .03, .035), "gold", (.42, .27, .08)); paint(extrude(pts(.40), .045, .035), "stone", (.52, .20, .20), stains=.2)
    paint(extrude(pts(.13), .056, .035), "gold", (.55, .37, .10))
def moon_leash():                                                           # the Moon lives here now: a hydrant and a very short leash
    red = (.40, .08, .05); paint(lathe([(0, 0), (.26, 0), (.26, .07), (.19, .10), (.18, .52), (.23, .55), (.23, .61), (.17, .66), (.12, .78), (0, .81)], 14), "metal", red, stains=.4); paint(blob(.06, (0, 0, .83), n=2), "metal", (.42, .36, .16))
    for a in (0, pi / 2, pi, -pi / 2): paint(tube([P(.14, a, .40), P(.27, a, .40), P(.29, a, .40)], [.09, .09, .05], 10), "metal", (.42, .36, .16))
    paint(ring(.205, .030, (0, 0, .30), n=16, m=6), "wood", (.42, .30, .15)); paint(tube([(.19, .06, .31), (.30, .14, .60), (.26, .12, 1.1), (.12, .05, 1.7), (.02, 0, 2.5)], [.026] * 5, 6), "wood", (.46, .34, .18))
    paint(chunk((.03, .50, .26), (.42, -.42, .52), (0, -.15, .2), bevel=.1), "wood", WOOD if "WOOD" in globals() else (.34, .24, .14)); paint(rod((.42, -.42, 0), (.41, -.42, .5), .025), "wood", (.24, .16, .09)); paint(text("HE BITES", .10, .02, (.445, -.44, .50), (pi / 2 - .15, 0, pi / 2 + .2)), "flat", (.40, .05, .04))
    solid((.6, .6, 1.2), (0, 0, .6))
def solid_box(size, at):
    if "solid" in globals(): solid(size, at)
def brain_fountain():
    st, brain = (.30, .30, .29), (.50, .25, .29)
    paint(lathe([(0, 0), (1.12, 0), (1.18, .10), (1.12, .16), (1.08, .40), (1.20, .46), (1.20, .56), (1.02, .56), (1.0, .34), (0, .34)], 20), "stone", st); paint(lathe([(0, .43), (1.01, .43), (1.01, .40)], 20), "gel", (.16, .40, .10))
    paint(lathe([(0, .3), (.20, .3), (.15, .5), (.14, 1.0), (.24, 1.12), (.58, 1.22), (.62, 1.32), (.50, 1.31), (.48, 1.26), (0, 1.25)], 16), "stone", st); paint(lathe([(0, 1.29), (.50, 1.29), (.50, 1.27)], 16), "gel", (.16, .40, .10))
    r = random.Random(3)
    for s in (1, -1):
        paint(blob(.30, (0, s * .14, 1.62), (1.25, .75, .95), 3, .12, 3 + s), "gel", brain)
        for i in range(12): a = r.uniform(-1.2, 2.6); b_ = r.uniform(-.2, 1.2); c = Vector((.36 * cos(a) * cos(b_), s * (.15 + .20 * sin(b_)), 1.62 + .27 * sin(a))); d = Vector((-sin(a), s * .3, cos(a))) * .13; paint(tube([c - d, c + Vector((.03, 0, .03)), c + d], [.035, .05, .035], 6), "gel", brain)
    for i in range(6): a = i * tau / 6; paint(tube([P(.56, a, 1.27), P(.72, a, 1.12), P(.80, a, .80), P(.82, a, .42)], [.05, .055, .05, .07], 7), "gel", (.20, .46, .12))
    for i in range(4): a = i * tau / 4 + .4; paint(blob(.13, P(1.13, a, .62), n=2), "bone", STUFF.bone); [paint(blob(.03, P(1.24, a + s * .045, .64), n=1), "flat", (.05, .04, .04)) for s in (1, -1)]
    for k in range(4): solid_box((2.3, .95, 1.6), (0, 0, .8)) if k == 0 else None
    if "solid" in globals(): solid((2.3, .95, 1.6), (0, 0, .8), 45); solid((2.3, .95, 1.6), (0, 0, .8), 90); solid((2.3, .95, 1.6), (0, 0, .8), 135)
    if "lamp" in globals(): lamp((0, 0, 2.2), (.45, 1, .35), 5, .5)
def disco_pole():
    paint(lathe([(0, 0), (.42, 0), (.38, .12), (.14, .20), (0, .20)], 12), "stone", (.28, .28, .27)); paint(tube([(0, 0, .1), (0, 0, 2.9), (.10, 0, 3.35), (.45, 0, 3.58), (.80, 0, 3.52)], [.10, .08, .075, .07, .06], 9), "metal", (.24, .12, .26)); paint(rod((.80, 0, 3.52), (.80, 0, 3.16), .02, 6), "metal", IRON)
    for k in range(5): paint(ring(.11, .03, (0, 0, .5 + k * .5), n=12, m=5), "gold", (.46, .30, .08))
    solid_box((.7, .7, 3), (0, 0, 1.5))
    if "lamp" in globals(): lamp((.8, 0, 2.2), (1, .45, .9), 6, .8)
def throne():
    porcelain, gold = (.52, .51, .47), (.50, .33, .08)
    paint(chunk((1.9, 1.7, .22), (0, 0, .11), bevel=.15), "stone", (.30, .29, .29)); paint(chunk((1.4, 1.3, .20), (-.12, 0, .31), bevel=.15), "stone", (.34, .33, .32)); paint(chunk((.55, .56, .03), (.62, 0, .235), bevel=.1), "cloth", (.36, .06, .06)); paint(chunk((.9, .56, .03), (.25, 0, .42), bevel=.1), "cloth", (.36, .06, .06))
    paint(lathe([(0, 0), (.30, 0), (.27, .10), (.20, .22), (.26, .40), (.38, .52), (.40, .58), (.30, .58), (.26, .50), (0, .36)], 18), "bone", porcelain).location = (.02, 0, .41); paint(ring(.335, .06, (.02, 0, 1.01), n=22, m=8), "gold", gold); paint(blob(.22, (.02, 0, .86), (1, 1, .2), 2), "gel", (.12, .30, .36))
    paint(chunk((.30, .86, .56), (-.44, 0, 1.18), bevel=.18), "bone", porcelain); paint(chunk((.36, .92, .10), (-.44, 0, 1.50), bevel=.25), "gold", gold); paint(tube([(-.28, .30, 1.36), (-.18, .30, 1.36), (-.16, .18, 1.33)], [.03, .03, .03], 6), "gold", gold)
    lidc = Vector((-.24, 0, 1.38)); paint(lathe([(0, 0), (.36, 0), (.38, .03), (.36, .06), (0, .06)], 20), "cloth", (.36, .06, .06)).matrix_world = Matrix.Translation((-.22, 0, 1.40)) @ Matrix.Rotation(1.42, 4, "Y") @ Matrix.Diagonal((1.05, 1, 1, 1))
    for s in (1, -1):
        paint(tube([(-.50, s * .52, .40), (-.50, s * .52, 1.5), (-.48, s * .50, 2.25)], [.08, .07, .06], 8), "gold", gold); paint(blob(.15, (-.48, s * .50, 2.36), (.95, .95, 1), 2), "bone", STUFF.bone); [paint(blob(.034, (-.345, s * .50 + d * .05, 2.38), n=1), "flat", (.05, .04, .04)) for d in (1, -1)]
        paint(tube([(-.40, s * .56, 1.05), (.10, s * .54, 1.12), (.36, s * .52, 1.08)], [.07, .075, .09], 8), "gold", gold); paint(tube([(.32, s * .52, 1.06), (.32, s * .54, .42)], [.06, .07], 8), "gold", gold); paint(rod((.05, s * .60, .95), (.05, s * .74, .95), .02, 6), "metal", IRON)
    paint(lathe([(.05, -.10), (.13, -.10), (.13, .10), (.05, .10)], 14), "cloth", (.52, .50, .46)).matrix_world = Matrix.Translation((.05, .70, .95)) @ Matrix.Rotation(pi / 2, 4, "X")
    pts = [(-.50 + .02 * sin(i), .46 * cos(pi * i / 8), 2.05 + .62 * sin(pi * i / 8)) for i in range(9)]; paint(tube(pts, [.075] * 9, 8), "gold", gold); paint(blob(.20, (-.46, 0, 2.66), (.6, 1, .95), 3), "bone", STUFF.bone); [paint(blob(.05, (-.345, s * .075, 2.67), (.5, 1, 1), 1), "flat", (.42, .04, .04)) for s in (1, -1)]
    paint(chunk((.10, .80, 1.15), (-.55, 0, 1.95), bevel=.2), "cloth", (.33, .05, .06)); solid_box((1.6, 1.5, 2), (-.1, 0, 1))
    if "lamp" in globals(): lamp((.9, 0, 1.8), (1, .7, .35), 4, .5)

PRE = "market_"
MODELS = {PRE + f.__name__: f for f in (blower_base, blower_head, boombox, gnome, cow, piano, mower, beans, star, twister, jar, disco, beam, magnet, bubblegum, bowling, pin, pinata, moon, ticket, medal,
    t_shoes, t_heart, t_pig, t_watch, t_cactus, t_teeth, t_rabbit, t_bell, t_sock, t_nugget, t_cannon, t_voodoo)}
for k in range(3): MODELS[f"{PRE}candy{k}"] = (lambda k: lambda: candy(k))(k)
BUILDINGS = {PRE + f.__name__: f for f in (goose_statue, brain_fountain, disco_pole, throne, moon_leash)}
