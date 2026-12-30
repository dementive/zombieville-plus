"""Pack "play": power-up drops, soda cans, ammo flavors, the gun truck and the soda machine. The drops spin on a ring and are seen from the game's high camera: one big shape each.
  sh tools/bl.sh modelkit art/model_src/play.py [play_button ...] --preview art/previews/play
They glow (lit), so they are BUILDINGS without anything solid: output goes to art/map/, copy it into packs/play/art/."""
import math
import bpy
from mathutils import Vector as V3

STEEL, DARK, WHITE = (.34, .36, .40), (.10, .10, .13), (.90, .90, .86)


def play_button():
    """The big red button: a fat red dome on a steel box."""
    paint(chunk((.80, .80, .22), (0, 0, .11), bevel=.22), "metal", STEEL)
    lit(lathe([(.34, .20), (.34, .28), (.29, .30), (.29, .22)], 20), WHITE)
    lit(lathe([(0, .26), (.27, .26), (.27, .40), (.22, .52), (.12, .60), (0, .62)], 20), (.95, .10, .07))
    for k in range(4):
        a = k * math.tau / 4 + math.tau / 8
        paint(ball(.045, (.34 * math.cos(a) * 1.15, .34 * math.sin(a) * 1.15, .23)), "metal", DARK)


def play_coffee():
    """An angry mug of coffee."""
    lit(lathe([(0, 0), (.27, 0), (.31, .06), (.31, .62), (.27, .63), (.26, .56), (0, .56)], 20), (.93, .92, .88))
    paint(lathe([(0, .565), (.262, .565), (0, .60)], 20), "flat", (.28, .13, .05))
    paint(tube([V3((0, .30, .52)), V3((0, .47, .48)), V3((0, .50, .32)), V3((0, .44, .18)), V3((0, .30, .15))], [.06] * 5, 8), "cloth", (.93, .92, .88))
    for s in (1, -1):                                     # both sides have the face, so it reads while it turns
        for side in (1, -1):
            paint(chunk((.03, .15, .05), (s * .32, side * .11, .42), (s * side * .42, 0, 0), bevel=.2, wonk=0), "flat", DARK)
            paint(ball(.040, (s * .31, side * .11, .33)), "flat", DARK)
        paint(chunk((.03, .20, .045), (s * .32, 0, .17), bevel=.2, wonk=0), "flat", DARK)
    for i, (x, y, z, r) in enumerate(((0, .05, .76, .085), (0, -.08, .90, .065), (0, .02, 1.02, .048))):
        lit(ball(r, (x, y, z), n=2), (.85, .88, .95))


def play_ammo():
    """An army crate brimming with shells."""
    green = (.24, .36, .14)
    paint(chunk((.56, .78, .34), (0, 0, .17), bevel=.16), "metal", green)
    for y in (.30, -.30):
        paint(chunk((.60, .07, .38), (0, y, .18), bevel=.1), "metal", DARK)
    for s in (1, -1):
        lit(chunk((.02, .34, .10), (s * .29, 0, .18), bevel=0, wonk=0), WHITE)
    for i, x in enumerate((-.15, .01, .17)):
        for j, y in enumerate((-.19, -.01, .17)):
            h = .03 * ((i + j) % 2)
            lit(lathe([(0, .30), (.068, .30), (.068, .50 + h), (.052, .53 + h)], 10), (.93, .58, .12)).location = (x, y, 0)
            lit(lathe([(0, .52 + h), (.052, .52 + h), (.040, .60 + h), (0, .66 + h)], 10), (.75, .30, .12)).location = (x, y, 0)


def play_coupon():
    """A fat green coupon: x2."""
    lit(chunk((.07, .92, .56), (0, 0, .42), bevel=.16, wonk=0), (.14, .72, .22))
    for s in (1, -1):
        lit(chunk((.02, .80, .03), (s * .045, 0, .64), bevel=0, wonk=0), WHITE)
        lit(chunk((.02, .80, .03), (s * .045, 0, .20), bevel=0, wonk=0), WHITE)
        lit(text("x2", .40, .04, (s * .05, 0, .42), (math.pi / 2, 0, s * math.pi / 2)), WHITE)
        paint(ball(.09, (s * 0, s * .47, .42), (.45, 1, 1)), "flat", (.08, .10, .08))



# ---------------------------------------------------------------------------------------------- soda cans: one shape, a color and a sign each
TIN, CAP = (.55, .57, .60), (.22, .23, .26)


def can(body, band, sign):
    lit(lathe([(0, 0), (.22, 0), (.27, .05), (.27, .62), (.22, .68), (0, .68)], 18), body)
    lit(lathe([(.274, .16), (.282, .18), (.282, .48), (.274, .50)], 18), band)
    paint(lathe([(0, .675), (.20, .675), (.21, .71), (.17, .715), (.16, .695), (0, .695)], 18), "metal", TIN)
    paint(ring(.055, .016, (.05, 0, .715), (0, 0, 0), 10, 5), "metal", CAP)
    for s in (1, -1):
        sign(s * .29, s)


def heart(x, s):
    for y in (.055, -.055):
        lit(ball(.075, (x, y, .37), (.35, 1, 1), n=2), WHITE)
    lit(chunk((.035, .15, .15), (x, 0, .32), (math.pi / 4, 0, 0), bevel=.2, wonk=0), WHITE)


def arrows(x, s):
    for z in (.40, .27):
        for side in (1, -1):
            lit(chunk((.03, .15, .05), (x, side * .055, z), (-side * .62, 0, 0), bevel=.2, wonk=0), WHITE)


def twice(x, s):
    lit(text("x2", .24, .03, (x, 0, .33), (math.pi / 2, 0, s * math.pi / 2)), WHITE)


def again(x, s):
    lit(text("+1", .24, .03, (x, 0, .33), (math.pi / 2, 0, s * math.pi / 2)), WHITE)


def bolt(x, s):
    lit(chunk((.03, .08, .17), (x, s * .03, .39), (s * .5, 0, 0), bevel=.1, wonk=0), WHITE)
    lit(chunk((.03, .15, .055), (x, 0, .33), (0, 0, 0), bevel=.1, wonk=0), WHITE)
    lit(chunk((.03, .08, .17), (x, -s * .03, .27), (s * .5, 0, 0), bevel=.1, wonk=0), WHITE)


def play_gulp():    can((.62, .10, .12), (.42, .05, .08), heart)
def play_zoomy():   can((.90, .45, .08), (.62, .24, .04), arrows)
def play_fizz():    can((.12, .38, .72), (.07, .22, .48), twice)
def play_wind():    can((.20, .55, .20), (.10, .34, .12), again)
def play_static():  can((.42, .18, .66), (.26, .09, .44), bolt)


# ---------------------------------------------------------------------------------------------- ammo flavors
def play_fire():
    """A bottle of very hot sauce."""
    lit(lathe([(0, 0), (.19, 0), (.22, .05), (.22, .44), (.10, .58), (.09, .70), (0, .70)], 16), (.80, .09, .04))
    paint(lathe([(.09, .69), (.115, .69), (.115, .82), (0, .82)], 12), "cloth", (.16, .42, .12))
    lit(lathe([(.224, .12), (.232, .14), (.232, .38), (.224, .40)], 16), (.90, .86, .74))
    for s in (1, -1):
        lit(ball(.075, (s * .235, 0, .22), (.3, 1, 1), n=2), (.95, .34, .05))
        lit(lathe([(.0, 0), (.055, .03), (0, .17)], 8), (.95, .34, .05)).location = (s * .235, 0, .24)


def play_ice():
    """An ice cube that hurts to look at."""
    lit(chunk((.50, .50, .50), (0, 0, .30), (0, 0, .5), bevel=.16, wonk=.04, seed=3), (.45, .78, .96))
    for s in (1, -1):
        for a in (0, math.pi / 3, -math.pi / 3):
            lit(chunk((.02, .28, .04), (s * .262, 0, .30), (a, 0, 0), bevel=0, wonk=0), WHITE).rotation_euler = (a, 0, .5)
    for i, (x, y, z) in enumerate(((.02, .05, .62), (-.12, -.10, .60), (.10, -.14, .58))):
        lit(chunk((.12, .12, .12), (x, y, z), (.4 * i, .3, .7 * i), bevel=.2, wonk=.05, seed=i), (.80, .93, 1.0))


def play_zap():
    """A fat spare battery."""
    lit(lathe([(0, 0), (.22, 0), (.24, .04), (.24, .50), (0, .50)], 18), (.14, .17, .22))
    lit(lathe([(.242, .50), (.242, .66), (.20, .70), (0, .70)], 18), (.10, .62, .70))
    paint(lathe([(0, .70), (.09, .70), (.09, .80), (0, .80)], 12), "metal", TIN)
    for s in (1, -1):
        bolt(s * .26, s)


def play_confetti():
    """A party popper going off."""
    lit(lathe([(0, 0), (.04, .0), (.24, .52), (.22, .54), (0, .54)], 16), (.62, .14, .44))
    for z, r in ((.17, .107), (.34, .18)):
        lit(lathe([(r, z - .03), (r + .012, z - .025), (r + .036, z + .025), (r + .024, z + .03)], 16), (.90, .86, .74))
    colors = ((.95, .20, .30), (.20, .65, .95), (.35, .85, .30), (.95, .70, .12), (.70, .35, .95))
    for i in range(14):
        a, r = i * 2.4, .06 + .16 * ((i * 7) % 5) / 5
        lit(chunk((.07, .07, .018), (r * math.cos(a), r * math.sin(a), .62 + .26 * ((i * 3) % 7) / 7), (a, a * .7, a * 1.3), bevel=0, wonk=0), colors[i % 5])


# ---------------------------------------------------------------------------------------------- what you buy from in a mission
RUBBER, STEEL2, OLIVE, PLANK = (.07, .07, .08), (.30, .32, .36), (.22, .29, .16), (.34, .22, .11)


def wheel(x, y, r=.34):
    o = paint(lathe([(.08, -.13), (r * .7, -.13), (r, -.10), (r, .10), (r * .7, .13), (.08, .13)], 16), "leather", RUBBER); o.location, o.rotation_euler = (x, y, r), (0, math.pi / 2, 0)
    o = paint(lathe([(0, -.15), (r * .45, -.14), (r * .45, .14), (0, .15)], 10), "metal", STEEL2); o.location, o.rotation_euler = (x, y, r), (0, math.pi / 2, 0)


def play_van():
    """A surplus truck full of guns. The side that sells faces +X; the shopkeeper stands beside it, not in it."""
    paint(chunk((1.30, 2.30, .16), (0, -.45, .66), bevel=.12), "metal", OLIVE)                   # the bed
    for x in (.62, -.62):
        h = .28 if x > 0 else .62                                                                 # low at the front, so the goods show
        paint(chunk((.09, 2.30, h), (x, -.45, .74 + h / 2), bevel=.12, seed=int(x * 9)), "metal", OLIVE)
    paint(chunk((1.30, .09, .62), (0, -1.60, 1.05), bevel=.12), "metal", OLIVE)
    paint(chunk((1.36, 1.10, .78), (0, 1.22, .98), bevel=.16), "metal", OLIVE)                    # the cab
    paint(chunk((1.24, .80, .62), (0, 1.14, 1.66), bevel=.22), "metal", OLIVE)
    for x in (.63, -.63):
        lit(chunk((.02, .56, .36), (x, 1.15, 1.70), bevel=.0, wonk=0), (.30, .46, .55))
    for y in (-1.10, .02, 1.30):
        for x in (.62, -.62):
            wheel(x, y)
    for y in (.45, -.45):
        lit(ball(.075, (y, 1.79, .98), n=2), (1.0, .85, .55))
    # the goods: crates, gun barrels, shells
    for i, (y, w) in enumerate(((-1.18, .52), (-.58, .48), (.10, .60))):
        paint(chunk((.56, w, .34), (-.10, y, .92), bevel=.10, seed=i), "wood", PLANK)
    for i in range(5):
        y = -1.36 + i * .24
        o = paint(lathe([(0, 0), (.035, 0), (.035, .86), (.052, .87), (.052, .98), (0, .98)], 8), "metal", STEEL2); o.location, o.rotation_euler = (-.36, y, .96), (.20 * ((i % 3) - 1), -.16, 0)
        paint(chunk((.10, .08, .30), (-.34, y, 1.04), bevel=.2, seed=i), "wood", PLANK)
    for y in (-.62, -.46, .02, .18):
        lit(lathe([(0, 1.09), (.055, 1.09), (.055, 1.24), (.03, 1.31), (0, 1.34)], 8), (.92, .56, .12)).location = (.08, y, 0)
    # the sign on two posts, above everything
    for y in (-1.52, .50):
        paint(chunk((.09, .09, 1.45), (-.60, y, 1.85), bevel=.05), "metal", STEEL2)
    paint(chunk((.11, 2.22, .60), (-.60, -.51, 2.55), bevel=.08), "wood", PLANK)
    paint(text("GUNS", .50, .05, (-.52, -.51, 2.54)), "wood", (.86, .82, .70))
    for y in (-1.30, -.50, .30):
        lit(ball(.055, (-.50, y, 2.16), n=1), (1.0, .72, .35))
    solid((1.4, 3.5, 1.6), (0, .02, .8))
    lamp((.9, -.4, 1.9), (1.0, .72, .35), 4.0, .5)


def play_machine():
    """A soda machine that has seen things."""
    paint(chunk((.72, 1.16, 2.10), (0, 0, 1.08), bevel=.07), "metal", (.52, .09, .08))
    paint(chunk((.66, 1.08, .10), (0, 0, .05), bevel=.1), "metal", RUBBER)
    lit(chunk((.03, .82, 1.16), (.355, -.06, 1.24), bevel=0, wonk=0), (.07, .16, .22))
    colors = ((.70, .12, .12), (.92, .48, .08), (.14, .42, .78), (.22, .60, .22), (.46, .20, .70))
    for row, z in enumerate((1.60, 1.22, .84)):
        lit(chunk((.07, .80, .025), (.37, -.06, z - .14), bevel=0, wonk=0), STEEL2)
        for i in range(4):
            lit(lathe([(0, -.11), (.065, -.11), (.065, .10), (.045, .13), (0, .13)], 10), colors[(i + row * 2) % 5]).location = (.39, -.36 + i * .20, z)
    paint(chunk((.04, .16, .60), (.365, .47, 1.20), bevel=.05), "metal", STEEL2)
    for k in range(4):
        lit(ball(.030, (.39, .47, 1.42 - k * .13), n=1), (.90, .86, .74))
    paint(chunk((.05, .66, .22), (.36, -.08, .38), bevel=.1), "metal", RUBBER)
    paint(chunk((.14, 1.20, .48), (.06, 0, 2.38), bevel=.1), "metal", (.86, .82, .70))
    lit(text("SODA", .40, .04, (.15, 0, 2.37)), (.70, .08, .06))
    solid((.8, 1.2, 2.2), (0, 0, 1.1))
    lamp((.9, 0, 1.6), (.62, .80, 1.0), 3.6, .45)


# ---------------------------------------------------------------------------------------------- mutations: seen as icons, and pinball in the air
def play_mut_popcorn():
    lit(lathe([(0, 0), (.22, 0), (.34, .52), (0, .52)], 14), (.88, .86, .80))
    for k in range(7):
        a = k * math.tau / 7
        lit(chunk((.035, .09, .50), (math.cos(a) * .285, math.sin(a) * .285, .26), (0, 0, a), bevel=0, wonk=0), (.82, .10, .08)).rotation_euler = (0, .23, a)
    for i, (x, y, z) in enumerate(((0, 0, .66), (.17, .10, .58), (-.14, .15, .58), (.08, -.19, .59), (-.18, -.08, .57), (.10, .02, .76), (-.07, -.05, .74), (.19, -.07, .55))):
        lit(ball(.11 - .008 * (i % 3), (x, y, z), n=2), (1.0, .90, .55) if i % 3 else (1.0, .97, .82))


def play_mut_pinball():
    lit(ball(.30, (0, 0, .40), n=3), (.74, .80, .88))
    lit(ring(.303, .035, (0, 0, .40), (0, 0, 0), 24, 6), (.86, .14, .10))
    lit(ball(.075, (.25, .13, .54), n=2), WHITE)
    for i, z in enumerate((.56, .40, .24)):
        lit(chunk((.05, .30 - .05 * (i != 1), .06), (0, -.50, z), bevel=.3, wonk=0), (1.0, .80, .25))


def play_mut_flamingo():
    pink, dark = (.95, .36, .55), (.12, .10, .10)
    lit(ball(.22, (0, -.04, .44), (.8, 1.35, .9), n=3), pink)
    lit(tube([V3((0, .18, .46)), V3((0, .34, .56)), V3((0, .30, .74)), V3((0, .22, .86)), V3((0, .28, .94))], [.075, .06, .055, .05, .05], 9), pink)
    lit(ball(.10, (0, .30, .95), n=2), pink)
    lit(tube([V3((0, .37, .96)), V3((0, .47, .90)), V3((0, .49, .80))], [.05, .038, .016], 8), dark)
    for s in (1, -1):
        lit(ball(.024, (s * .09, .33, .98), n=1), dark)
        lit(ball(.13, (s * .15, -.10, .46), (.35, 1.4, .8), n=2), (.82, .22, .42))
    for y in (.02, -.10):
        lit(tube([V3((0, y, .30)), V3((0, y, .02))], [.022, .022], 6), (.95, .55, .25))


def play_mut_gnome():
    lit(lathe([(0, 0), (.26, 0), (.22, .30), (.14, .42), (0, .42)], 14), (.14, .36, .70))
    lit(ball(.17, (0, 0, .52), n=2), (.95, .68, .52))
    for s in (1, -1):
        lit(lathe([(0, .0), (.15, .20), (0, .26)], 10), (.93, .93, .90)).location = (s * .11, 0, .24)
        lit(ball(.055, (s * .17, 0, .50), n=1), (.95, .55, .45))
        for y in (.065, -.065):
            lit(ball(.022, (s * .155, y, .565), n=1), DARK)
    lit(lathe([(0, .60), (.22, .60), (.09, .86), (0, 1.06)], 14), (.84, .10, .08))


def play_mut_hotfeet():
    leather = (.42, .24, .10)
    lit(chunk((.34, .30, .46), (0, -.10, .52), bevel=.3, wonk=0), leather)
    lit(chunk((.36, .62, .24), (0, .06, .26), bevel=.4, wonk=0), leather)
    lit(chunk((.40, .66, .07), (0, .06, .12), bevel=.3, wonk=0), DARK)
    lit(chunk((.38, .34, .07), (0, -.10, .76), bevel=.3, wonk=0), (.82, .66, .40))
    for y, z, h, c in ((-.42, .10, .50, (1.0, .42, .04)), (-.58, .08, .30, (1.0, .72, .08)), (-.30, .04, .34, (1.0, .72, .08))):
        for x in (.14, -.14):
            lit(ball(.10, (x, y, z + .07), (.6, 1, 1), n=2), c)
            lit(lathe([(.0, 0), (.085, .02), (0, h)], 8), c).location = (x, y, z + .08)


def play_mut_chill():
    ice = (.55, .84, 1.0)
    for a in (0, math.pi / 3, -math.pi / 3):
        lit(chunk((.09, .80, .09), (0, 0, .46), (a, 0, 0), bevel=.2, wonk=0), ice)
    for k in range(6):
        a = k * math.pi / 3
        y, z = math.cos(a), math.sin(a)
        for side in (1, -1):
            b = a + side * .8
            lit(chunk((.07, .18, .06), (0, y * .26 + math.cos(b) * .075, .46 + z * .26 + math.sin(b) * .075), (b, 0, 0), bevel=.2, wonk=0), WHITE)
    lit(ball(.10, (0, 0, .46), n=2), WHITE)


def play_mut_sneeze():
    lit(chunk((.50, .66, .34), (0, 0, .18), bevel=.14, wonk=0), (.22, .55, .78))
    for s in (1, -1):
        lit(chunk((.02, .50, .09), (s * .255, 0, .18), bevel=0, wonk=0), WHITE)
    lit(chunk((.20, .36, .04), (0, 0, .36), bevel=.4, wonk=0), DARK)
    for i, (y, z, r) in enumerate(((0, .48, .15), (.09, .62, .11), (-.08, .66, .09), (.01, .76, .07))):
        lit(chunk((r * .7, r * 1.6, r * 1.5), (0, y, z), (.5 * i, .2, .3 * i), bevel=.25, wonk=.18, seed=i), WHITE)


def play_mut_vampire():
    lit(ball(.36, (0, 0, .46), (.45, 1.15, .95), n=3), (.72, .06, .12))
    lit(ball(.29, (.05, 0, .45), (.42, 1.12, .72), n=3), (.20, .02, .05))
    lit(ball(.29, (-.05, 0, .45), (.42, 1.12, .72), n=3), (.20, .02, .05))
    for s in (1, -1):
        for y in (.16, -.16):
            lit(lathe([(0, 0), (.062, .22), (0, .23)], 10), WHITE).location = (s * .17, y, .40)
        for y in (.06, -.06):
            lit(chunk((.04, .09, .08), (s * .17, y, .62), bevel=.2, wonk=0), WHITE)


def play_mut_goblin():
    green = (.34, .60, .18)
    lit(ball(.28, (0, 0, .46), (.9, 1.0, .95), n=3), green)
    for y in (1, -1):
        lit(lathe([(0, 0), (.11, .02), (0, .40)], 8), green).location = (0, y * .24, .50)
    for o, y in zip(bpy.context.scene.objects[-2:], (1, -1)):
        o.rotation_euler = (-y * 1.15, 0, 0)
    for s in (1, -1):
        for y in (.10, -.10):
            lit(ball(.065, (s * .235, y, .54), (.6, 1, 1), n=2), (1.0, .92, .30))
            lit(ball(.026, (s * .275, y, .54), n=1), DARK)
        lit(lathe([(0, -.17), (.055, -.17), (.055, .06), (.03, .13), (0, .15)], 8), (.95, .60, .12)).location = (s * .25, 0, .33)
        o = bpy.context.scene.objects[-1]
        o.rotation_euler = (math.pi / 2, 0, 0)


def play_mut_tips():
    lit(lathe([(0, 0), (.26, 0), (.31, .06), (.31, .52), (.23, .60), (0, .60)], 16), (.55, .74, .80))
    lit(lathe([(.23, .60), (.25, .62), (.25, .70), (0, .70)], 16), (.62, .48, .30))
    for s in (1, -1):
        lit(text("$", .36, .04, (s * .315, 0, .30), (math.pi / 2, 0, s * math.pi / 2)), (.10, .42, .14))
    for i, (y, z) in enumerate(((0, .78), (.13, .76), (-.11, .75))):
        o = lit(lathe([(0, -.025), (.085, -.025), (.085, .025), (0, .025)], 12), (.98, .76, .14)); o.location, o.rotation_euler = (0, y, z + .03 * (i == 0)), (0, math.pi / 2, .3 * i)


def play_mut_tackle():
    red = (.84, .12, .08)
    lit(ball(.34, (0, -.04, .46), (.92, 1.05, .95), n=3), red)
    lit(ring(.335, .030, (0, -.04, .46), (0, math.pi / 2, 0), 24, 6), WHITE)
    for s in (1, -1):
        lit(ball(.085, (s * .285, -.06, .40), (.45, 1, 1), n=2), WHITE)
        lit(tube([V3((s * .24, .10, .34)), V3((s * .16, .36, .28)), V3((0, .43, .27))], [.028] * 3, 7), (.78, .80, .84))
        lit(tube([V3((s * .27, .14, .48)), V3((s * .17, .39, .44)), V3((0, .46, .43))], [.028] * 3, 7), (.78, .80, .84))
    lit(tube([V3((0, .46, .44)), V3((0, .43, .25))], [.028] * 2, 7), (.78, .80, .84))


def play_mut_bubble():
    lit(chunk((.08, .86, .78), (0, 0, .46), bevel=.14, wonk=.02), (.48, .72, .90))
    for s in (1, -1):
        for i in range(3):
            for j in range(3):
                y, z = (i - 1) * .25, .46 + (j - 1) * .22
                lit(ball(.095, (s * .055, y, z), (.6, 1, 1), n=2), (.82, .93, 1.0))
                lit(ball(.024, (s * .115, y + .03, z + .035), n=1), WHITE)


def play_mut_lucky():
    yellow = (1.0, .80, .06)
    lit(ball(.27, (0, -.04, .28), (.85, 1.15, .82), n=3), yellow)
    lit(ball(.18, (0, .17, .62), n=3), yellow)
    lit(lathe([(0, 0), (.10, .02), (0, .22)], 8), yellow).location = (0, -.30, .34)
    bpy.context.scene.objects[-1].rotation_euler = (.9, 0, 0)
    lit(ball(.085, (0, .35, .59), (1.1, 1.2, .5), n=2), (.95, .40, .05))
    for s in (1, -1):
        lit(ball(.034, (s * .16, .23, .68), n=1), DARK)
        lit(ball(.13, (s * .22, -.08, .30), (.3, 1.25, .75), n=2), (.92, .66, .03))


def play_mut_fuse():
    lit(ball(.31, (0, 0, .34), n=3), (.14, .15, .20))
    lit(ball(.07, (.24, .12, .48), n=2), (.62, .66, .76))
    lit(lathe([(0, .62), (.11, .62), (.11, .74), (0, .74)], 12), STEEL2)
    lit(tube([V3((0, 0, .72)), V3((0, .08, .86)), V3((0, .21, .88))], [.028, .028, .028], 6), (.72, .56, .32))
    for k in range(8):
        a = k * math.tau / 8
        lit(chunk((.035, .16 if k % 2 == 0 else .10, .035), (0, .24 + math.cos(a) * .10, .89 + math.sin(a) * .10), (a, 0, 0), bevel=.2, wonk=0), (1.0, .72, .10))
    lit(ball(.065, (0, .24, .89), n=2), (1.0, .95, .55))


def play_sandbags():
    """A wall of sandbags, 3.8 long along Y: three courses, each bag sagging its own way."""
    tans = ((.42, .34, .20), (.37, .30, .18), (.46, .37, .23))
    for row, (z, n, depth) in enumerate(((.13, 5, .52), (.37, 4, .46), (.60, 3, .40))):
        step = .76
        for i in range(n):
            y = (i - (n - 1) / 2) * step
            k = (i * 7 + row * 3) % 5
            paint(chunk((depth, .80, .27), ((k - 2) * .012, y, z), (0, 0, (k - 2) * .035), bevel=.42, seed=row * 9 + i), "cloth", tans[(i + row) % 3])
            for side in (1, -1):                                        # the stitched mouth of each bag
                paint(chunk((depth * .70, .035, .06), (0, y + side * .365, z + .03), bevel=.2, wonk=0), "flat", (.26, .19, .11))


def play_cannon_base():
    """Three legs and a post for the ball cannon."""
    for k in range(3):
        a = k * math.tau / 3 + math.pi / 3
        paint(tube([V3((0, 0, .46)), V3((.34 * math.cos(a), .34 * math.sin(a), .07))], [.055, .045], 8), "metal", (.12, .15, .22))
        paint(ball(.075, (.35 * math.cos(a), .35 * math.sin(a), .065), (1, 1, .8), n=2), "metal", (.19, .20, .25))
    paint(lathe([(0, .40), (.11, .40), (.09, .66), (0, .66)], 12), "metal", (.19, .20, .25))


def play_cannon_head():
    """A tennis ball machine, aiming down +X: red box, black muzzle, a basket of balls on top."""
    paint(chunk((.56, .44, .34), (-.04, 0, .84), bevel=.24), "metal", (.52, .13, .10))
    paint(chunk((.58, .46, .07), (-.04, 0, .74), bevel=.2, wonk=0), "metal", (.30, .28, .23))
    o = paint(lathe([(0, 0), (.13, 0), (.13, .26), (.165, .27), (.165, .34), (.10, .34), (.09, .20), (0, .20)], 14), "metal", (.19, .20, .25))
    o.location, o.rotation_euler = (.20, 0, .86), (0, math.pi / 2, 0)
    for side in (1, -1):
        paint(ball(.050, (.245, side * .12, .97), n=2), "flat", (.62, .62, .58))     # it has a face, of sorts
        paint(ball(.026, (.288, side * .12, .97), n=1), "flat", DARK)
    paint(lathe([(.17, 1.00), (.25, 1.02), (.27, 1.20), (.245, 1.21), (.23, 1.04), (.17, 1.02)], 14), "metal", (.14, .17, .24)).location = (-.14, 0, 0)
    for i, (x, y, z) in enumerate(((-.14, 0, 1.16), (-.24, .08, 1.12), (-.05, .09, 1.13), (-.22, -.10, 1.13), (-.04, -.08, 1.12), (-.13, .02, 1.26))):
        lit(ball(.085, (x, y, z), n=2), (.72, .86, .12))


def play_ball():
    lit(ball(.13, (0, 0, 0), n=3), (.74, .88, .10))
    lit(ring(.129, .014, (0, 0, 0), (.9, 0, 0), 20, 6), WHITE)


def play_zapper():
    """A porch bug zapper the size of a mailbox, on a post."""
    paint(lathe([(0, 0), (.30, 0), (.28, .08), (.07, .12), (.055, .92), (0, .92)], 12), "metal", (.19, .20, .25))
    paint(lathe([(0, .88), (.27, .90), (.29, .98), (0, .99)], 16), "metal", (.12, .15, .22))
    paint(lathe([(0, 1.56), (.33, 1.55), (.20, 1.72), (.06, 1.80), (0, 1.81)], 16), "metal", (.12, .15, .22))
    for k in range(3):
        a = k * math.tau / 3
        lit(tube([V3((.07 * math.cos(a), .07 * math.sin(a), .99)), V3((.07 * math.cos(a), .07 * math.sin(a), 1.55))], [.048] * 2, 8), (.35, .55, 1.0))
    for k in range(10):
        a = k * math.tau / 10
        paint(tube([V3((.23 * math.cos(a), .23 * math.sin(a), .98)), V3((.23 * math.cos(a), .23 * math.sin(a), 1.56))], [.016] * 2, 6), "metal", (.19, .20, .25))
    for z in (1.16, 1.38):
        paint(ring(.23, .014, (0, 0, z), (0, 0, 0), 20, 6), "metal", (.19, .20, .25))
    lamp((0, 0, 1.3), (.35, .55, 1.0), 4.0, .7)


def trap(shut):
    paint(chunk((.96, .74, .09), (0, 0, .045), bevel=.14), "wood", PLANK)
    steel = (.15, .18, .25)
    a = 0 if shut else math.radians(152)                     # the hammer: flat over the bait end, or cocked back
    ex, ez = .38 * math.cos(a), .38 * math.sin(a) + .13
    paint(tube([V3((0, .31, .13)), V3((ex, .31, ez)), V3((ex, -.31, ez)), V3((0, -.31, .13))], [.028] * 4, 8), "metal", steel)
    for y in (.24, -.24):
        paint(lathe([(0, -.07), (.065, -.07), (.065, .07), (0, .07)], 10), "metal", (.19, .20, .25)).location = (0, y, .13)
        bpy.context.scene.collection.objects[-1].rotation_euler = (math.pi / 2, 0, 0)
    if not shut:
        o = paint(chunk((.22, .22, .15), (.30, 0, .165), bevel=.1, wonk=0), "flat", (.66, .48, .12))     # the cheese
        o.rotation_euler = (0, 0, .5)
        for x, y in ((.27, -.05), (.34, .06)):
            paint(ball(.030, (x, y, .242), n=1), "flat", (.46, .30, .06))


def play_trap():
    """A mouse trap built for something much bigger."""
    trap(False)


def play_trap_shut():
    trap(True)


def play_hardware():
    """Hank's defense stand: a workbench, a board of tools, a sign. It sells from the side that faces +X."""
    paint(chunk((.80, 1.90, .10), (0, 0, .90), bevel=.12), "wood", PLANK)
    for x in (.30, -.30):
        for y in (.84, -.84):
            paint(chunk((.11, .11, .88), (x, y, .44), bevel=.1, seed=int(y * 7)), "wood", PLANK)
    paint(chunk((.70, 1.76, .08), (0, 0, .30), bevel=.1), "wood", PLANK)
    for y in (.90, -.90):
        paint(chunk((.10, .10, 1.55), (-.36, y, 1.68), bevel=.05), "metal", (.14, .17, .24))
    paint(chunk((.08, 1.86, .74), (-.38, 0, 1.42), bevel=.06), "wood", (.36, .24, .13))
    # tools on the board
    for y, c in ((-.62, (.66, .10, .08)), (.60, (.12, .30, .62))):
        paint(tube([V3((-.31, y, 1.16)), V3((-.31, y + .10, 1.56))], [.035] * 2, 8), "cloth", c)
        paint(chunk((.07, .24, .11), (-.31, y + .11, 1.58), (-.25, 0, 0), bevel=.2), "metal", (.12, .15, .22))
    paint(ring(.20, .028, (-.31, 0, 1.42), (0, math.pi / 2, 0), 20, 8), "metal", (.12, .15, .22))
    # goods: bags, a coil, a ball hopper
    for i, (y, z) in enumerate(((-.55, 1.06), (-.20, 1.06), (-.38, 1.27))):
        paint(chunk((.42, .34, .21), (.06, y, z), (0, 0, .12 * (i - 1)), bevel=.42, seed=i), "cloth", (.42, .34, .20))
    for i in range(3):
        paint(ring(.19, .032, (.08, .22, .98 + i * .06), (0, 0, 0), 18, 8), "metal", (.12, .15, .22))
    for i, (x, y, z) in enumerate(((.10, .62, 1.04), (-.06, .70, 1.04), (.06, .76, 1.04), (.05, .66, 1.17))):
        lit(ball(.095, (x, y, z), n=2), (.72, .86, .12))
    paint(chunk((.11, 2.10, .52), (-.36, 0, 2.62), bevel=.08), "wood", (.52, .46, .33))
    paint(text("DEFENSE", .40, .05, (-.28, 0, 2.61)), "wood", (.40, .07, .05))
    for y in (-.66, 0, .66):
        lit(ball(.055, (-.24, y, 2.28), n=1), (1.0, .72, .35))
    solid((.9, 2.0, 1.1), (0, 0, .55))
    lamp((.8, 0, 2.0), (1.0, .72, .35), 4.0, .5)


# the wonder guns: held models. The barrel runs along +X, up is +Z, the grip (right hand) is at 0,0,0; 0.9 to 1.2 long.
def rod(a, b, r, n=10):
    return tube([V3(a), V3(b)], [r, r], n)


def play_raygun():
    """Grandpa's ray gun: a fat brass egg, three red rings, a green bulb, and the tape that holds it together."""
    brass, red = (.46, .30, .08), (.45, .09, .07)
    paint(tube([V3((-.20, 0, .17)), V3((-.08, 0, .17)), V3((.08, 0, .17)), V3((.24, 0, .17)), V3((.34, 0, .17))], [.05, .135, .145, .11, .07], 16), "metal", brass)
    paint(rod((.30, 0, .17), (.66, 0, .17), .048), "metal", (.15, .18, .25))
    for i, x in enumerate((.40, .49, .58)):
        paint(ring(.082 - i * .010, .020, (x, 0, .17), (0, math.pi / 2, 0), 18, 8), "metal", red)
    lit(ball(.078, (.70, 0, .17), n=3), (.30, .92, .22))
    paint(tube([V3((-.02, 0, .10)), V3((-.04, 0, -.02)), V3((-.08, 0, -.13))], [.055, .060, .052], 10), "wood", (.25, .13, .06))
    paint(ring(.060, .016, (.07, 0, .025), (math.pi / 2, 0, 0), 14, 6), "metal", brass)
    for x, z, tilt in ((-.16, .25, -.6), (-.16, .09, .6)):
        paint(chunk((.16, .035, .11), (x - .05, 0, z), (0, tilt, 0), bevel=.2), "metal", red)
    paint(lathe([(.126, -.035), (.150, -.028), (.150, .028), (.126, .035)], 16), "cloth", (.50, .48, .40)).rotation_euler = (0, math.pi / 2, 0)
    lit(ball(.030, (-.02, 0, .315), n=2), (1.0, .55, .10))


def play_bubblegun():
    """A toy bubble blaster the size of a leaf blower: a soap bottle on top, a big wand hoop in front."""
    teal, pink = (.06, .38, .42), (.52, .14, .34)
    paint(chunk((.46, .24, .24), (.05, 0, .16), bevel=.45), "metal", teal)
    paint(tube([V3((.26, 0, .16)), V3((.40, 0, .16)), V3((.50, 0, .16))], [.085, .070, .105], 14), "metal", pink)
    paint(ring(.170, .030, (.62, 0, .16), (0, math.pi / 2, 0), 24, 8), "metal", (.50, .40, .06))
    for z in (.10, -.10):
        paint(rod((.50, 0, .16), (.62, 0, .16 + z * 1.55), .016, 6), "metal", (.50, .40, .06))
    paint(lathe([(0, 0), (.085, .01), (.100, .05), (.100, .17), (.050, .22), (.040, .25), (0, .25)], 14), "metal", (.30, .46, .50)).location = (-.02, 0, .27)
    paint(lathe([(0, .25), (.050, .25), (.050, .29), (0, .29)], 10), "metal", pink).location = (-.02, 0, .27)
    for x, y, z, r in ((.62, .0, .22, .055), (.66, .05, .08, .038), (.02, .06, .40, .030), (-.05, -.05, .36, .024)):
        lit(ball(r, (x, y, z), n=2), (.55, .85, 1.0))
    paint(tube([V3((-.02, 0, .09)), V3((-.04, 0, -.02)), V3((-.08, 0, -.13))], [.055, .062, .050], 10), "metal", (.50, .26, .04))
    paint(ring(.062, .016, (.07, 0, .02), (math.pi / 2, 0, 0), 14, 6), "metal", teal)


def play_fish():
    """A whole tuna, held by the tail."""
    blue, silver, fin = (.07, .14, .34), (.34, .40, .48), (.48, .34, .04)
    xs = (-.02, .10, .24, .44, .66, .86, 1.00, 1.08)
    rs = (.040, .075, .150, .220, .225, .180, .105, .030)
    paint(tube([V3((x, 0, 0)) for x in xs], rs, 18), "metal", blue)
    paint(tube([V3((x, 0, -.070)) for x in xs[1:-1]], [r * .84 for r in rs[1:-1]], 18), "metal", silver)
    for side in (1, -1):
        paint(chunk((.26, .05, .10), (-.10, 0, side * .10), (0, -side * .75, 0), bevel=.35, wonk=0), "metal", blue)     # the forked tail
        paint(ball(.058, (.91, side * .145, .045), n=2), "flat", (.62, .62, .56))
        paint(ball(.030, (.925, side * .190, .048), n=2), "flat", (.02, .02, .03))
        paint(chunk((.22, .035, .09), (.62, side * .225, -.07), (side * .5, .35, 0), bevel=.35, wonk=0), "metal", blue)
    paint(chunk((.26, .04, .15), (.56, 0, .245), (0, -.35, 0), bevel=.3, wonk=0), "metal", blue)
    for x in (.34, .46, .58):
        paint(chunk((.05, .03, .06), (x - .18, 0, .19 - (.58 - x) * .25), bevel=.2, wonk=0), "metal", fin)
    paint(tube([V3((1.02, -.09, -.045)), V3((1.075, 0, -.055)), V3((1.02, .09, -.045))], [.014] * 3, 6), "flat", (.03, .03, .05))


def play_rayball():
    lit(ball(.16, (0, 0, 0), n=3), (.30, .95, .22))
    lit(ring(.20, .022, (0, 0, 0), (0, math.pi / 2, 0), 20, 6), (.80, 1.0, .55))


def play_goldcrate():
    """The golden crate, without its lid: gold boards, dark bands, riveted corners, straw inside."""
    gold, band, straw = (.50, .34, .05), (.30, .17, .04), (.48, .36, .12)
    for side in (1, -1):
        paint(chunk((.11, 1.10, .60), (side * .39, 0, .33), bevel=.10), "metal", gold)
        paint(chunk((.70, .11, .60), (0, side * .50, .33), bevel=.10), "metal", gold)
        for y in (-.34, .34):
            paint(chunk((.035, .12, .62), (side * .455, y, .33), bevel=.12, wonk=0), "metal", band)
    for x in (-.42, .42):
        for y in (-.52, .52):
            paint(chunk((.14, .14, .66), (x, y, .34), bevel=.22), "metal", band)
    paint(chunk((.74, 1.02, .10), (0, 0, .09), bevel=.1), "wood", (.28, .16, .07))
    for i in range(14):
        a = i * 2.4
        paint(chunk((.30, .06, .04), (.20 * math.cos(a), .34 * math.sin(a * 1.3), .46 + (i % 3) * .03), (0, (i % 5 - 2) * .2, a), bevel=.3), "cloth", straw)
    lit(ball(.075, (.475, 0, .36), (.5, 1, 1), n=2), (1.0, .82, .25))


def play_goldlid():
    """The lid of the golden crate, its own model so it can fly off."""
    gold, band = (.52, .36, .06), (.30, .17, .04)
    paint(chunk((.98, 1.20, .14), (0, 0, .07), bevel=.3), "metal", gold)
    for y in (-.34, .34):
        paint(chunk((1.00, .12, .17), (0, y, .075), bevel=.2, wonk=0), "metal", band)
    for k in range(5):                                             # a star on top
        a = k * math.tau / 5
        paint(chunk((.24, .09, .04), (.11 * math.cos(a), .11 * math.sin(a), .16), (0, 0, a), bevel=.4, wonk=0), "metal", (.62, .50, .16))


def play_bubble():
    ball(1.0, (0, 0, 0), n=3)


def play_glint():
    lit(ball(.10, (0, 0, 0), (1, 1, 1), n=2), (.85, .97, 1.0))


def play_sack():
    """What the dog digs up: a little money sack, tied at the neck."""
    cloth = (.42, .32, .16)
    paint(lathe([(0, 0), (.17, .02), (.21, .09), (.17, .20), (.075, .25), (.055, .27), (.10, .33), (.085, .34), (0, .32)], 16), "cloth", cloth)
    paint(ring(.064, .020, (0, 0, .26), (0, 0, 0), 16, 6), "leather", (.30, .08, .06))
    lit(text("$", .20, .03, (.205, 0, .12)), (.45, .90, .30))


BUILDINGS = dict(play_button=play_button, play_coffee=play_coffee, play_ammo=play_ammo, play_coupon=play_coupon, play_gulp=play_gulp, play_zoomy=play_zoomy,
                 play_fizz=play_fizz, play_wind=play_wind, play_static=play_static, play_fire=play_fire, play_ice=play_ice, play_zap=play_zap,
                 play_confetti=play_confetti, play_van=play_van, play_machine=play_machine,
                 play_mut_popcorn=play_mut_popcorn, play_mut_pinball=play_mut_pinball, play_mut_flamingo=play_mut_flamingo, play_mut_gnome=play_mut_gnome, play_mut_hotfeet=play_mut_hotfeet, play_mut_chill=play_mut_chill, play_mut_sneeze=play_mut_sneeze, play_mut_vampire=play_mut_vampire, play_mut_goblin=play_mut_goblin, play_mut_tips=play_mut_tips, play_mut_tackle=play_mut_tackle, play_mut_bubble=play_mut_bubble, play_mut_lucky=play_mut_lucky, play_mut_fuse=play_mut_fuse,
                 play_sandbags=play_sandbags, play_cannon_base=play_cannon_base, play_cannon_head=play_cannon_head, play_ball=play_ball, play_zapper=play_zapper,
                 play_trap=play_trap, play_trap_shut=play_trap_shut, play_hardware=play_hardware,
                 play_raygun=play_raygun, play_bubblegun=play_bubblegun, play_fish=play_fish, play_rayball=play_rayball,
                 play_goldcrate=play_goldcrate, play_goldlid=play_goldlid, play_bubble=play_bubble, play_glint=play_glint,
                 play_sack=play_sack)
