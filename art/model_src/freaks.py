"""Pack "freaks": what the freaks throw and what is left of them.  sh tools/bl.sh modelkit art/model_src/freaks.py --preview art/previews/freaks"""
from math import sin, cos, pi, tau
PAPER = (.47, .45, .38)
def sausage():
    p = [((i / 7 - .5) * .52, 0, .05 * (4 * (i / 7) * (1 - i / 7)) - .025) for i in range(8)]
    paint(tube(p, [.035, .075, .082, .084, .084, .082, .075, .035], 10), "skin", (.46, .19, .09), stripes=((.16, .07, .05), 3.0), sharp=85)
    for s in (1, -1): paint(blob(.024, (s * .275, 0, -.035), n=1), "skin", (.30, .12, .06))
def paper():
    paint(tube([(-.20, 0, 0), (.20, 0, 0)], [.075, .075], 12), "cloth", PAPER, stains=.4, sharp=85)
    paint(tube([(-.035, 0, 0), (.035, 0, 0)], [.083, .083], 12), "cloth", (.42, .13, .10), sharp=85)
    for s in (1, -1): paint(tube([(s * .199, 0, 0), (s * .203, 0, 0)], [.045, .045], 10), "flat", (.20, .19, .17))
def diaper():
    o = blob(.17, (0, 0, 0), (1.15, 1, .75), 3, .16, 3); paint(o, "cloth", (.48, .46, .39), stains=.9, sharp=80)
    for s in (1, -1): paint(chunk((.07, .05, .06), (.10, s * .12, .05), bevel=.3), "cloth", (.25, .36, .42))
    paint(blob(.06, (.05, 0, .11), (1.2, 1, .6), 2, .2), "skin", (.33, .27, .09))
def shard():
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=.13); o = bpy.context.object
    for v in o.data.vertices: v.co = (v.co.x * (1 + .5 * sin(v.co.y * 40)), v.co.y * .8, v.co.z * .32)
    paint(o, "stone", (.42, .13, .10), sharp=20)
def shard2():
    shard(); o = bpy.context.object; paint(o, "stone", (.17, .22, .29), sharp=20)
def wheel_():
    out = [(.05, -.05), (.13, -.065), (.16, -.04), (.16, .04), (.13, .065), (.05, .05)]
    paint(lathe(out, 14), "leather", (.15, .135, .125), sharp=60); paint(lathe([(0, -.055), (.06, -.05), (.09, -.04), (.09, .04), (.06, .05), (0, .055)], 12), "metal", (.36, .34, .30))
MODELS = {"freaks_sausage": sausage, "freaks_paper": paper, "freaks_diaper": diaper, "freaks_shard": shard, "freaks_shard2": shard2, "freaks_wheel": wheel_}
