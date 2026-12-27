"""Smaller pictures for the small things of the Carnevil (every piece comes out of modelkit with 1024 pixels).
  blender -b --factory-startup -P art/map_src/carnival_textures.py        run it after copying new pieces into packs/carnival/art/map"""
import re
from pathlib import Path
import OpenImageIO as oiio
MAP = Path(__file__).resolve().parents[2] / "mods/ZombievillePlus/packs/carnival/art/map"
BIG = "big_top funhouse stage gallery loco cannon arch".split()                       # stay at 1024
TINY = "pad_glow bulb target_disc signal_l signal_r bell puck horse_pole pole pole_lit garland picket rope planks mallet fun_eyes cannon_sign arena_sign barbell rocket_a rocket_b rocket_c".split()
before = after = 0
for f in sorted(MAP.glob("*.lua")):
    n, p = f.stem, f.with_suffix(".png")
    if not p.exists() or n in BIG: continue
    size = 256 if n in TINY else 512; b = oiio.ImageBuf(str(p)); w = b.spec().width; before += p.stat().st_size
    if w > size: r = oiio.ImageBufAlgo.resize(b, filtername="lanczos3", roi=oiio.ROI(0, size, 0, size, 0, 1, 0, b.nchannels)); r.write(str(p)); print(f"{n}: {w} -> {size}")
    after += p.stat().st_size
print(f"TEXTURES {before / 1e6:.1f} MB -> {after / 1e6:.1f} MB")
