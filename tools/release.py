"""Put the finished mod into a copy of the game, or take it out again.

  python tools/release.py install <game's ue4ss folder>     copy ZombievillePlus + the shared library in and switch it on
  python tools/release.py remove  <game's ue4ss folder>     take it out (the progress file is kept next to the mod loader)
  python tools/release.py real                              prints the folder of the real game

Tests never need this: tools/ztest.py loads from this folder.
What the player earned (progress.lua) survives every install."""
import re, shutil, sys
from pathlib import Path

ZMOD = Path(__file__).resolve().parent.parent
REAL = ZMOD.parent / "Exodus/Binaries/Win64/ue4ss"
NAME = "ZombievillePlus"


def fit(ue):
    ue = Path(ue).resolve()
    if not (ue / "UE4SS.dll").exists():
        sys.exit(f"{ue} is not a mod loader folder (no UE4SS.dll)")
    return ue


def remove(ue, quiet=False):
    mod, lib, keep = ue / "Mods" / NAME, ue / "Mods/shared", ue / f"{NAME}_progress.lua"
    if (mod / "progress.lua").exists():
        shutil.copy2(mod / "progress.lua", keep)
    if mod.exists():
        shutil.rmtree(mod)
    if (lib / "zcore").exists():
        shutil.rmtree(lib / "zcore")
    (lib / "zcore.lua").unlink(missing_ok=True)
    if not quiet:
        print("removed", mod)


def copy_mod(ue, src=ZMOD):
    """Copy the packs named in packs.txt and the library from the folder src into <ue>/Mods. tools/nexus.py builds the download with this too."""
    mod, lib, packs = ue / "Mods" / NAME, ue / "Mods/shared", src / "mods" / NAME / "packs"
    listed = {l.split("#")[0].strip() for l in (packs / "packs.txt").read_text(encoding="utf-8").splitlines()}
    junk = shutil.ignore_patterns("progress.lua*", "*.blend*", "__pycache__")
    def skip(folder, names):             # packs that are not on the list are not finished: they stay here
        out = set(junk(folder, names))
        if Path(folder) == packs:
            out |= {n for n in names if (packs / n).is_dir() and n not in listed}
        return out
    shutil.copytree(src / "mods" / NAME, mod, ignore=skip)
    lib.mkdir(exist_ok=True)
    shutil.copytree(src / "mods/shared/zcore", lib / "zcore")
    shutil.copy2(src / "mods/shared/zcore.lua", lib / "zcore.lua")
    (mod / "enabled.txt").write_text("")  # the mod loader starts every mod that has this file
    return mod


def install(ue):
    remove(ue, True)
    mod, keep = copy_mod(ue), ue / f"{NAME}_progress.lua"
    if keep.exists():
        shutil.copy2(keep, mod / "progress.lua")
    ini = ue / "UE4SS-settings.ini"      # no developer windows while playing
    t = ini.read_text(encoding="utf-8")
    for k in ("ConsoleEnabled", "GuiConsoleEnabled", "GuiConsoleVisible"):
        t = re.sub(rf"(?m)^{k}\s*=.*$", f"{k} = 0", t)
    ini.write_text(t, encoding="utf-8")
    n = [f for f in mod.rglob("*") if f.is_file()]
    print(f"installed {len(n)} files, {sum(f.stat().st_size for f in n) / 1e6:.1f} MB -> {mod}")


if __name__ == "__main__":
    a = sys.argv[1:]
    if a[:1] == ["real"]:
        print(REAL)
    elif len(a) == 2 and a[0] in ("install", "remove"):
        (install if a[0] == "install" else remove)(fit(a[1]))
    else:
        sys.exit(__doc__)
