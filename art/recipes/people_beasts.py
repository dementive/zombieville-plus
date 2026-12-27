"""Every creature of ours as an individual too: other colours and patterns for the pack `people`, painted in 3D over the creature's own texture.
  sh tools/bl.sh art/recipes/people_beasts.py [freaks_gnome ...]     writes packs/people/art/b_<creature>_<n>.png (512) and pictures to art/previews/people/dye_<creature>.png
The painted light, seams, dirt and the glowing eyes stay. The kind stays what it is: a cactus is still a cactus."""
import sys, math
from pathlib import Path
import numpy as np
ROOT = Path(__file__).resolve().parents[2] if "__file__" in globals() else Path.cwd(); sys.path.insert(0, str(ROOT / "tools"))
from peoplekit import load, save
from peoplebeast import Map, Beast, look
from artkit import rgb2hsv, hsv2rgb, noise3, smooth, lerp, tones
OUT = ROOT / "mods/ZombievillePlus/packs/people/art"
C = dict(red=(.42, .09, .08), brick=(.42, .17, .10), orange=(.52, .22, .06), rust=(.38, .17, .08), sand=(.48, .41, .28), cream=(.54, .52, .46), bone=(.52, .47, .36), brown=(.30, .18, .10), choco=(.20, .12, .08), olive=(.28, .30, .14), moss=(.18, .28, .13), green=(.12, .30, .16), mint=(.32, .48, .38), teal=(.10, .30, .32), sky=(.28, .42, .54), blue=(.12, .22, .42), navy=(.11, .14, .27),
         purple=(.26, .13, .34), lilac=(.40, .34, .50), plum=(.30, .11, .20), pink=(.52, .30, .36), rose=(.46, .17, .25), black=(.10, .095, .11), grey=(.32, .32, .33), silver=(.46, .47, .49), white=(.56, .56, .55), ash=(.40, .41, .38), sick=(.36, .42, .22), lime=(.34, .46, .12))

class Dye(Map):
    def start(s): s.c = s.o.copy(); s.h, s.q, s.v = rgb2hsv(s.o); s.lum = s.o.mean(1); s.x, s.y, s.z = s.p.T; s.glow = (s.a < .5); s.eyes = s.glow | (s.h > .108) & (s.h < .17) & (s.q > .72) & (s.v > .38); s.sd = 0; return s
    def pick(s, lo, hi, q=.25, v=.0, top=1.0, qt=1.01, part=None, eyes=False):
        """Pixels of one colour family: hue lo..hi (may wrap round red), saturation and brightness from..to, only on these parts."""
        m = ((s.h >= lo) & (s.h <= hi)) if lo <= hi else ((s.h >= lo) | (s.h <= hi)); m &= (s.q >= q) & (s.q <= qt) & (s.v >= v) & (s.v <= top)
        if part: m &= np.isin(s.part, [i for i, p in enumerate(s.b.parts) if any(p["name"] == n or n.endswith("*") and p["name"].startswith(n[:-1]) for n in part)])
        return m if eyes else m & ~s.eyes
    def tone(s, m, soft=.55): L = s.lum[m]; ref = np.median(L) if len(L) else 1; s.sd += 1; return np.clip(.5 + soft * np.log2(np.maximum(L, .008) / max(ref, .01)) + .14 * (noise3(s.p[m], 5, s.sd * 7) - .5), .02, 1.05)
    def dye(s, m, rgb, soft=.55): s.c[m] = tones(np.array(C.get(rgb, rgb) if isinstance(rgb, str) else rgb), s.tone(m, soft)); return m
    def on(s, m, w, rgb, amount=1.0): w = np.clip(w[m], 0, 1) * amount; s.c[m] = lerp(s.c[m], tones(np.array(C.get(rgb, rgb) if isinstance(rgb, str) else rgb), s.tone(m)), w); return m
    def wob(s, scale=11, amp=.02, seed=3): return (noise3(s.p, scale, seed) - .5) * amp * 2
    def bands(s, u, w, duty=.5, soft=.07): d = np.abs((u / w) % 1 - .5) * 2; return smooth(duty + soft, duty - soft, d)
    def stripes(s, m, rgb, w=.12, duty=.5, ax="z"): u = dict(z=s.z, x=s.x, y=s.y, a=np.arctan2(s.y, s.x) * .3)[ax]; return s.on(m, s.bands(u + s.wob(), w, duty), rgb)
    def spots(s, m, rgb, scale=5, at=.60, seed=11, amount=1.0): return s.on(m, smooth(at, at + .05, noise3(s.p, scale, seed)), rgb, amount)
    def dots(s, m, rgb, n=60, r=.03, seed=5):
        g = np.random.default_rng(seed); P = s.p[m]; w = np.zeros(len(s.p))
        for k in range(n if len(P) else 0): d = np.linalg.norm(s.p - P[g.integers(len(P))], axis=1); w = np.maximum(w, smooth(r * 1.1, r * .85, d * g.uniform(.8, 1.3)))
        return s.on(m, w, rgb)
    def fade(s, m, rgb, z0, z1, amount=1.0): return s.on(m, smooth(z0, z1, s.z + s.wob(9, .05)), rgb, amount)
    def check(s, m, rgb, w=.12, k=.55): a, b = s.bands(s.z + s.wob(), w), s.bands(np.arctan2(s.y, s.x) * .28 + s.wob(12, .01, 8), w); return s.on(m, np.maximum(a, b) * k + a * b * (1 - k), rgb)

# ================================================================ who gets which colours. Each function is one more individual of its kind.
def V(name, *fs): BOOK[name] = fs
BOOK = {}
def each(name, base):
    """Several looks from one table: base(c) gives the areas by name, each row says what happens to them."""
    def put(*rows):
        def make(row):
            def f(c):
                A = base(c)
                for k, what in row.items():
                    a = A[k.split("_")[0]]
                    if callable(what): what(c, a)
                    else: c.dye(a, what)
            return f
        BOOK[name] = tuple(make(r) for r in rows)
    return put
st = lambda rgb, w=.12, duty=.5, ax="z": lambda c, a: c.stripes(a, rgb, w, duty, ax)
sp = lambda rgb, scale=5, at=.60, seed=11, amount=1.0: lambda c, a: c.spots(a, rgb, scale, at, seed, amount)
do = lambda rgb, n=60, r=.03, seed=5: lambda c, a: c.dots(a, rgb, n, r, seed)
fa = lambda rgb, z0, z1, amount=1.0: lambda c, a: c.fade(a, rgb, z0, z1, amount)
ch = lambda rgb, w=.12, k=.55: lambda c, a: c.check(a, rgb, w, k)
skins = dict(a=(.36, .43, .33), b=(.30, .38, .42), c=(.42, .38, .24), d=(.40, .33, .44))     # other rotten skin tones

each("area52_cactus", lambda c: dict(body=c.pick(.22, .40), flower=c.pick(.90, .965), wood=c.pick(.03, .105, .4, part=["m.041", "m.047"])))(
    dict(body=(.13, .30, .26), body_2=st((.20, .38, .32), .075, .45, "a"), flower="orange"), dict(body=(.30, .33, .12), body_2=sp("rust", 6, .64), flower="cream"), dict(body=(.20, .25, .20), body_2=fa(C["plum"], .9, 1.75, .75), flower=(.44, .10, .10)), dict(body=(.24, .36, .20), body_2=do((.42, .48, .30), 90, .022), flower="lilac"))
each("area52_cow", lambda c: dict(coat=c.pick(.05, .14, .05, .17, qt=.36, part=["Icosphere", "Icosphere.006", "thigh*", "shin*", "arm*", "forearm*", "upper*", "m.*", "Cube*"]) & (c.lum > .2), spot=(c.v < .2) & (c.q < .4) & ~c.eyes & (c.z > .16) & (c.part == c.b.index("Icosphere")), pink=c.pick(.93, .03, .33, .25), belt=c.pick(.98, .04, .6)))(
    dict(coat=(.38, .22, .12), spot="cream"), dict(coat="ash", spot="brown", pink=(.46, .28, .30)), dict(coat=(.17, .15, .16), coat_2=sp("cream", 3.2, .60, 4), spot="cream"), dict(coat=(.48, .38, .24), spot=(.34, .14, .07), pink="lilac"))
each("area52_coyote", lambda c: dict(fur=c.pick(.03, .108, .3), light=c.pick(.10, .16, .2, .4, qt=.62)))(
    dict(fur="grey", light="white"), dict(fur=(.40, .20, .09), light="cream", fur_2=sp("choco", 6, .62)), dict(fur=(.17, .15, .16), light="ash"), dict(fur=(.42, .35, .23), fur_2=st("choco", .11, .42, "x")))
each("area52_grey", lambda c: dict(skin=c.pick(.24, .38, .12), hat=c.pick(.03, .115, .4, part=["m.001"]), boot=c.pick(.03, .115, .4, part=["grey boot*"])))(
    dict(skin=(.36, .40, .44), hat="black", boot="black"), dict(skin=(.40, .33, .42), hat="cream", boot="cream"), dict(skin=(.42, .43, .26), hat="rust", hat_2=sp("cream", 4, .58), boot="red"), dict(skin=(.27, .37, .36), skin_2=do((.16, .26, .27), 40, .035), hat="grey", boot="grey"))
each("area52_hazmat", lambda c: dict(suit=c.pick(.07, .135, .6, eyes=True) & ~c.glow & (c.part != c.b.index("Cube.003"))))(
    dict(suit="orange"), dict(suit="white", suit_2=fa((.30, .28, .20), .55, .15, .6)), dict(suit=(.16, .32, .40)), dict(suit="green"))
each("area52_jockey", lambda c: dict(skin=c.pick(.20, .26, .35), shirt=c.pick(.86, .96, .25), jeans=c.pick(.57, .66, .2), hat=c.pick(.03, .105, .4, part=["Icosphere.007"]), grey=c.pick(.27, .35, .15)))(
    dict(skin=skins["a"], shirt="teal", hat="black", grey=(.36, .40, .44)), dict(skin=(.26, .33, .30), shirt="brick", shirt_2=ch("choco", .10), jeans="brown", hat="cream"), dict(skin=(.38, .38, .20), shirt="olive", jeans="black", hat="red", grey=(.40, .33, .42)), dict(shirt="cream", shirt_2=st("blue", .10), jeans="sand", hat="grey"))
each("beach_crab", lambda c: dict(shell=c.pick(.97, .04, .35), skull=c.pick(.08, .14, .15, .2, part=["Cube"]), dark=c.pick(.03, .08, .3, part=["Cube"])))(
    dict(shell=(.12, .26, .36)), dict(shell="orange", skull="ash"), dict(shell=(.32, .16, .36), skull=(.52, .49, .42), skull_2=sp("moss", 4, .60)), dict(shell=(.20, .30, .16), skull=(.44, .37, .26)))
each("beach_floatie", lambda c: dict(skin=c.pick(.17, .25, .12), ring=c.pick(.92, .07, .12, .30, part=["m.011"]) & ~c.pick(.03, .108, .5), rust=c.pick(.03, .108, .3, part=["m.011"]), mask=c.pick(.94, .02, .3, part=["Cube.003"]), fin=c.pick(.46, .56, .3), pants=c.pick(.56, .66, .3)))(
    dict(skin=skins["b"], ring="teal", rust="cream", mask="orange", fin="orange", pants="red"), dict(skin=(.42, .36, .28), ring="cream", rust="red", mask="blue", fin="green", pants="olive"), dict(ring=(.44, .40, .16), ring_2=do("brown", 50, .04), rust=(.50, .30, .10), mask="black", fin="black", pants="purple"), dict(skin=skins["d"], ring="green", ring_2=st("moss", .16, .4, "a"), rust=(.20, .34, .16), mask="rose", fin="rose", pants="cream"))
each("beach_guard", lambda c: dict(skin=c.pick(.17, .26, .3), hair=c.pick(.02, .10, .4) & (c.z > .62), suit=c.pick(.97, .025, .6, part=["Cube.005", "hip.001"]), can=c.pick(.97, .025, .6, part=["Icosphere.007"])))(
    dict(skin=skins["a"], hair=(.46, .34, .16), suit="blue"), dict(skin=(.32, .28, .18), hair="black", suit="orange", can="blue"), dict(hair=(.44, .18, .07), suit="teal", suit_2=st("cream", .16, .3)), dict(skin=skins["b"], hair="silver", suit="plum"))
each("beach_surfer", lambda c: dict(skin=c.pick(.24, .32, .3), hair=c.pick(.05, .135, .45, part=["Cube.003"]), trunks=c.pick(.97, .03, .5, part=["Icosphere.013", "m.008", "m.004"]), white=c.pick(.08, .18, .1, .3, part=["board.001"]), red=c.pick(.97, .03, .5, part=["board.001"]), blue=c.pick(.45, .55, .3, part=["board.001"])))(
    dict(skin=(.34, .32, .17), hair="black", trunks="blue", trunks_2=do("cream", 40, .035), red="orange", blue="navy"), dict(skin=skins["b"], hair=(.42, .16, .06), trunks="olive", white=(.38, .46, .44), red="purple", blue="cream"), dict(hair=(.50, .48, .42), trunks="purple", white="sand", red="green", blue="rust"), dict(skin=skins["d"], hair=(.14, .28, .34), trunks="orange", white=(.50, .38, .40), red="navy", blue="rose"))
each("beach_tourist", lambda c: dict(skin=c.pick(.965, .045, .5), shirt=c.pick(.46, .55, .4), hat=c.pick(.07, .14, .3, part=["Cube.003"]) & (c.z > 1.70), pants=c.pick(.07, .14, .3, part=["hip.001"])))(
    dict(skin=(.42, .19, .22), shirt="navy", hat="cream", pants="olive"), dict(skin=(.40, .16, .09), shirt="purple", hat="white", pants="brick"), dict(skin=(.45, .23, .15), shirt="cream", shirt_2=st("teal", .13), hat="olive", pants="navy"), dict(skin=(.38, .11, .12), shirt="green", hat="brown", pants="cream"))
each("carnival_car", lambda c: dict(red=c.pick(.97, .035, .55, part=["Cube.001", "Icosphere.013"]), body=c.pick(.47, .56, .4), hat=c.pick(.70, .85, .3), jacket=c.pick(.53, .60, .3, part=["Cube.001"]), hair=c.pick(.03, .108, .5, part=["Cube.002"])))(
    dict(red="purple", body="orange", hair="green"), dict(red="blue", body="cream", body_2=do("red", 40, .05), hair="pink"), dict(red="green", body="rose", hair="blue"), dict(red=(.34, .16, .07), body="lilac", hair="red"))
each("carnival_dog", lambda c: dict(all=c.pick(.86, .97, .4)))(dict(all=(.12, .28, .44)), dict(all=(.14, .36, .18)), dict(all=(.50, .24, .07)), dict(all=(.32, .15, .42)))
each("carnival_mime", lambda c: dict(red=c.pick(.97, .035, .4), black=(c.v < .2) & (c.q < .45) & (c.part == c.b.index("m")), cream=c.pick(.09, .17, .18, .25, part=["m", "Icosphere", "Icosphere.007", "forearm*", "upper*"]), pants=(c.v < .24) & (c.q < .45) & np.isin(c.part, [i for i, p in enumerate(c.b.parts) if p["name"].startswith(("thigh", "shin"))])))(
    dict(red="navy", pants=(.22, .22, .26)), dict(red="green", black="brick"), dict(red="purple", black="navy", pants="navy"), dict(red="black", black=(.12, .26, .28), pants="choco"))
each("carnival_sad", lambda c: dict(left=c.pick(.60, .66, .35, part=["Icosphere", "thigh*", "shin*", "upper*", "forearm*"]), right=c.pick(.74, .86, .35, part=["Icosphere", "upper*", "forearm*", "thigh*"]), hair=c.pick(.54, .62, .35, part=["Icosphere.030"]), balloon=c.pick(.96, .03, .5, part=["Icosphere.054"])))(
    dict(left="green", right="moss", hair="orange", balloon="blue"), dict(left="brick", right="plum", hair="black", balloon="cream"), dict(left="grey", right="black", hair="red", balloon="pink"), dict(left=(.42, .34, .20), right="brown", hair="green", balloon="purple"))
each("carnival_stilts", lambda c: dict(red=c.pick(.97, .03, .5, part=["Cube", "Icosphere"]), hair=c.pick(.97, .03, .5, part=["Cube.004"]) & (np.abs(c.y) > .2), cream=c.pick(.08, .15, .2, .2, part=["Cube.002"]), vest=c.pick(.47, .56, .35), hat=(c.v < .24) & (c.q < .4) & (c.z > 2.02)))(
    dict(red="blue", hair="green", cream="blue", cream_2=st("cream", .14), red_2=st("cream", .14), vest="brick"), dict(red="purple", hair="orange", vest="green", hat="purple"), dict(red="green", hair="blue", cream="orange", vest="plum"), dict(red="black", hair="pink", vest="orange", hat="brown"))
each("carnival_strongman", lambda c: dict(skin=c.pick(.17, .27, .3), strap=c.pick(.03, .108, .4, part=["Cube"]), iron=(c.q < .3) & (c.v < .32) & (c.part == c.b.index("Icosphere.022"))))(
    dict(skin=skins["a"], strap="red", iron="brick"), dict(skin=(.30, .27, .16), strap="black", iron="blue"), dict(skin=(.28, .35, .36), strap="purple", strap_2=do("cream", 50, .03), iron=(.22, .24, .24)), dict(skin=(.33, .36, .20), skin_2=do((.17, .24, .28), 26, .05), strap="teal", iron="green"))
each("carnival_tiny", lambda c: dict(hair=c.pick(.48, .56, .4), suit=c.pick(.06, .13, .5, part=["Icosphere", "forearm*", "upper*"]), red=c.pick(.97, .03, .55, part=["Cube", "Cube.001", "Icosphere"]), hat=c.pick(.74, .84, .4) & (c.z > .68)))(
    dict(hair="red", suit="blue", red="orange"), dict(hair="green", suit="rose", red="navy", hat="green"), dict(hair="orange", suit="purple", hat="blue"), dict(hair="pink", suit="teal", red="purple", hat="red"))
each("freaks_baby", lambda c: dict(skin=c.pick(.20, .33, .3), chair=c.pick(.33, .42, .15), wood=c.pick(.07, .105, .4, part=["p_chair"])))(
    dict(skin=skins["b"], chair="pink"), dict(skin=(.42, .40, .24), chair="sky", wood="white"), dict(skin=skins["d"], chair="cream", chair_2=do("red", 60, .03), wood="choco"), dict(skin=(.36, .44, .38), chair="orange", wood="teal"))
each("freaks_couch", lambda c: dict(sofa=c.pick(.54, .63, .25, part=["p_chair", "p_back"]), can=c.pick(.97, .05, .5, part=["m"]), spud=c.pick(.05, .108, .35, part=["p_spud", "p_footrest"])))(
    dict(sofa="brick", can="blue"), dict(sofa="olive", sofa_2=ch((.36, .33, .18), .16), can="green", spud=(.42, .29, .19)), dict(sofa=(.38, .26, .15), sofa_2=do("cream", 90, .03), can="orange"), dict(sofa="plum", can="cream", spud=(.34, .20, .20)))
gn = lambda c: dict(coat=c.pick(.50, .62, .25, part=["p_body", "p_arm*"]) if c.b.name.endswith("gnome") else c.pick(.17, .26, .35, part=["p_body"]), hat=c.pick(.95, .06, .4, part=["m"]) if c.b.name.endswith("gnome") else c.pick(.5, .62, .3, part=["m"]), beard=c.pick(.07, .16, .15, .2, part=["p_jaw"]))
each("freaks_gnome", gn)(dict(coat="rust", hat="green"), dict(coat="purple", hat="orange", beard="brown"), dict(coat="moss", hat="navy", hat_2=do("cream", 40, .028), beard="grey"), dict(coat="cream", hat="plum", hat_2=st("rose", .10), beard=(.40, .17, .07)))
each("freaks_gnome2", gn)(dict(coat="navy", hat="brick"), dict(coat="plum", hat="olive", beard="grey"), dict(coat="orange", hat="black", beard="brown"), dict(coat="teal", hat="cream", hat_2=st("red", .10), beard=(.40, .17, .07)))
each("freaks_grill", lambda c: dict(pot=c.pick(.44, .58, .2)))(dict(pot="red"), dict(pot="black", pot_2=st("orange", .30, .16)), dict(pot="olive"), dict(pot="purple"))
each("freaks_mailbox", lambda c: dict(box=c.pick(.50, .64, .10, .2), flag=c.pick(.97, .04, .5, part=["p_flag"]), post=c.pick(.06, .115, .3, part=["p_post"])))(
    dict(box="green", flag="orange"), dict(box="red", flag="cream", post="grey"), dict(box="cream", box_2=st("sky", .14), post="choco"), dict(box="black", flag="green"))
each("freaks_mower", lambda c: dict(paint=c.pick(.97, .035, .5, part=["p_body", "p_jaw"]), sack=c.pick(.20, .28, .35, part=["p_sack", "p_bar", "forearm*"])))(
    dict(paint="green"), dict(paint="orange", sack=(.30, .36, .34)), dict(paint="navy"), dict(paint=(.42, .42, .40), paint_2=st("red", .22, .3, "y"), sack=skins["c"]))
each("freaks_paperboy", lambda c: dict(cap=c.pick(.08, .15, .35, part=["Icosphere"]), bike=c.pick(.97, .035, .5, part=["p_frame", "p_steer", "p_back"]), vest=c.pick(.97, .035, .5, part=["p_torso"]), pants=c.pick(.54, .62, .4), skin=c.pick(.25, .5, .08, part=["p_head", "p_steer", "Icosphere.0*", "p_torso"]), hair=c.pick(.03, .09, .4, part=["p_head"])))(
    dict(cap="brick", bike="blue", vest="moss"), dict(cap="grey", cap_2=ch("black", .08), bike="green", vest="navy", pants="brown", hair=(.42, .18, .07)), dict(cap="navy", bike="purple", vest="cream", vest_2=st("red", .07), hair=(.44, .34, .18)), dict(cap="moss", bike="cream", vest="orange", pants="black", hair="black"))
each("freaks_vacuum", lambda c: dict(bag=c.pick(0, 1, .02, .28, qt=.25, part=["p_bag", "p_arm*"]), body=c.pick(.93, .04, .3, part=["p_nose"])))(
    dict(bag=(.40, .48, .42), body="teal"), dict(bag="pink", body="navy"), dict(bag="sand", bag_2=do("brick", 60, .03), body="green"), dict(bag="lilac", bag_2=st("silver", .13), body="orange"))
bone = lambda c: c.pick(.07, .15, .15, .12, qt=.6)
each("frost_boney", lambda c: dict(bone=bone(c), hat=c.pick(.48, .58, .4, part=["Cube.001"]), scarf=c.pick(.97, .035, .5), boot=c.pick(.52, .65, .4, part=["boot*"])))(
    dict(bone="ash", hat="red", scarf="green", boot="brick"), dict(bone="sand", hat="purple", scarf="orange", boot="black"), dict(hat="navy", hat_2=do("cream", 40, .028), scarf="cream", scarf_2=st("blue", .06), boot="green"), dict(bone=(.42, .48, .52), hat="orange", scarf="plum", boot="choco"))
each("frost_ginger", lambda c: dict(dough=c.pick(.03, .10, .45), icing=(c.q < .2) & (c.v > .5) & ~c.eyes))(
    dict(dough="choco"), dict(dough=(.46, .30, .16), icing="pink"), dict(dough=(.30, .12, .07), icing="mint"), dict(dough=(.36, .20, .10), dough_2=do("cream", 70, .016), icing="sky"))
each("frost_penguin", lambda c: dict(coat=c.pick(.58, .70, .2), belly=(c.q < .2) & (c.v > .1) & (c.h > .1) & (c.h < .3) & ~c.eyes, bow=c.pick(.97, .035, .6)))(
    dict(coat=(.25, .28, .32), bow="green"), dict(coat=(.24, .15, .10), belly="sand", bow="blue"), dict(coat=(.10, .22, .27), bow="purple"), dict(coat=(.17, .11, .22), belly=(.46, .44, .38), bow="orange"))
each("frost_skier", lambda c: dict(top=c.pick(.97, .035, .5, part=["Cube", "arm*", "forearm*", "upper*"]), ski=c.pick(.97, .035, .5, part=["m.010"]) | c.pick(.46, .56, .3, part=["m.007"]), hat=c.pick(.46, .56, .3, part=["Cube.003"]), pants=c.pick(.54, .66, .3, part=["hip.001", "thigh*", "shin*"]), skin=c.pick(.20, .27, .35)))(
    dict(top="green", ski="orange", hat="red", pants="black"), dict(top="orange", ski="purple", hat="navy", pants="cream", skin=skins["b"]), dict(top="cream", top_2=st("navy", .10), ski="green", hat="brick", pants="red"), dict(top="purple", ski="cream", hat="olive", pants="teal", skin=skins["c"]))
each("frost_snowman", lambda c: dict(scarf=c.pick(.97, .05, .5, part=["scarf.001"]), hat=(c.v < .32) & (c.q < .4) & (c.z > 1.27) & (c.part == c.b.index("head.001")), snow=c.pick(.56, .64, .05, .3)))(
    dict(scarf="green", hat="brown"), dict(scarf="blue", scarf_2=st("cream", .08), hat="navy"), dict(scarf="purple", hat="moss", snow_2=sp((.36, .33, .26), 4.5, .66, 21, .55)), dict(scarf="orange", scarf_2=ch("choco", .08), hat="plum"))
each("graves_bog", lambda c: dict(skin=c.pick(.19, .31, .3), ring=c.pick(.90, .99, .3, part=["Icosphere.012"])))(
    dict(skin=(.20, .28, .26), ring="cream"), dict(skin=(.32, .27, .14), ring="teal"), dict(skin=(.22, .26, .11), skin_2=do((.36, .38, .18), 70, .045), ring=(.44, .36, .12)), dict(skin=(.28, .32, .28), ring="purple", ring_2=do("cream", 50, .04)))
each("graves_bones", lambda c: dict(bone=bone(c) & (c.part != c.b.index("Torus")), heart=c.pick(.94, .03, .4, part=["Torus"]), cloth=(c.q < .22) & (c.v > .16) & (c.part == c.b.index("Torus")) & ~c.eyes))(
    dict(bone="ash", heart="blue"), dict(bone="sand", cloth="sky", heart="navy"), dict(bone=(.46, .48, .36), cloth=(.30, .42, .30), heart="orange"), dict(cloth="black", heart="pink", bone_2=sp("moss", 4, .66)))
each("graves_coffin", lambda c: dict(wood=c.pick(.02, .10, .35, part=["Icosphere", "Cube"]), skin=c.pick(.20, .27, .35)))(
    dict(wood="black"), dict(wood=(.40, .38, .34), skin=skins["b"]), dict(wood=(.30, .10, .08), skin=skins["c"]), dict(wood=(.34, .25, .14), wood_2=sp("moss", 7, .66)))
each("graves_ghost", lambda c: dict(sheet=(c.q < .30) & (c.v > .13) & ~c.eyes & ~c.glow & (np.array([not p["name"].startswith(("Cube", "shin")) for p in c.b.parts])[c.part])))(
    dict(sheet=(.50, .40, .43), sheet_2=do("rose", 70, .035)), dict(sheet=(.40, .48, .44), sheet_2=st("cream", .20, .4)), dict(sheet=(.52, .47, .36), sheet_2=ch("brick", .15, .5)), dict(sheet=(.46, .48, .54), sheet_2=do("navy", 60, .04)))
each("graves_hand", lambda c: dict(skin=c.pick(.19, .27, .35), nail=c.pick(.05, .13, .2, .3)))(dict(skin=skins["b"]), dict(skin=(.40, .36, .22)), dict(skin=(.36, .29, .38)), dict(skin=(.22, .32, .27), skin_2=do((.12, .20, .22), 24, .045)))
each("graves_scarecrow", lambda c: dict(coat=c.pick(.0, .04, .4, part=["Cube.001", "sleeve*", "Icosphere.003", "Icosphere.004"]), hat=c.pick(.05, .15, .35, part=["m.049"]), pump=c.pick(.02, .085, .6, part=["fuse"])))(
    dict(coat="navy", hat="brown"), dict(coat="moss", coat_2=ch("choco", .10), hat="grey", pump=(.44, .30, .10)), dict(coat="purple", hat="moss", pump=(.36, .42, .26)), dict(coat="sand", coat_2=st("brick", .10), hat="black", pump=(.52, .48, .40)))
each("slime", lambda c: dict(jelly=c.pick(.20, .27, .4), hat=c.pick(.06, .16, .3, part=["m"])))(dict(jelly=(.13, .34, .38), hat="brick"), dict(jelly=(.38, .20, .42), hat="black"), dict(jelly=(.46, .22, .14), hat="olive"), dict(jelly=(.22, .38, .28), jelly_2=do((.40, .50, .36), 60, .045), hat="navy"))
each("spider", lambda c: dict(fur=c.pick(.02, .17, .3) & (c.part != c.b.index("m.019")), head=c.pick(.17, .21, .4), band=c.pick(.97, .042, .6, part=["Icosphere"])))(
    dict(fur=(.19, .19, .22), head="grey", band="blue"), dict(fur=(.30, .19, .10), head=(.40, .28, .14), band="cream"), dict(fur=(.17, .12, .20), head=(.30, .20, .34), band="green"), dict(fur=(.22, .25, .15), fur_2=st("choco", .10, .5, "x"), head=(.25, .33, .20), band="orange"))

if __name__ == "__main__":
    want = sys.argv[sys.argv.index("--") + 1:] or list(BOOK)
    for n in want:
        c = Dye(n); rows = [look(n, views=((20, 12), (150, 22)), size=300)[0]]
        for i, f in enumerate(BOOK[n]):
            c.start(); f(c); im = c.image(np.clip(c.c, 0, 1)); p = OUT / f"b_{n}_{i + 1}.png"; save(im[..., :3], p, im[..., 3]); changed = (np.abs(c.c - c.o).max(1) > .02).mean(); rows.append(look(n, views=((20, 12), (150, 22)), size=300, tex=p)[0]); print(f"DYE {n} {i + 1}: {changed:.0%} of it changed")
        save(np.concatenate(rows, 1) * 1.15, ROOT / f"art/previews/people/dye_{n}.png")
