"""Copies the finished files of Area 52 from the shared art folders into the pack.   python art/map_src/area52_copy.py"""
import shutil
from pathlib import Path
R = Path(__file__).resolve().parents[2]; P = R / "mods/ZombievillePlus/packs/area52/art"
n = 0
for src, dst in (("art/map", "map"), ("art/creatures", "creatures"), ("art/models", "models")):
    (P / dst).mkdir(parents=True, exist_ok=True)
    for f in (R / src).glob("area52_*"):
        t = P / dst / f.name
        if f.suffix in (".lua", ".png", ".zan") and (not t.exists() or t.stat().st_mtime < f.stat().st_mtime): shutil.copy2(f, t); n += 1
print("copied", n, "files;", sum(f.stat().st_size for f in P.rglob("*") if f.is_file()) // 1000000, "MB in the pack")
