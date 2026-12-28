"""Make the download and the page for Nexus Mods.

  python tools/nexus.py build            dist/<version>/ with the zip, the page text (BBCode), the changelog and the pictures
  python tools/nexus.py build --work     the same from the files as they are now; normally only what is committed goes in
  python tools/nexus.py check            only check the page text
  python tools/nexus.py test             unpack the finished zip into a test copy of the game, as a player would, and play it
  python tools/nexus.py test --odd       the same with a game folder that has brackets and special letters in its name

The sources are in nexus/: VERSION, description.bbcode, README.txt (goes into the zip), CHANGELOG.txt (newest version first).
{version} and {repo} are filled in. A new release: change VERSION, add its lines to CHANGELOG.txt, commit, build, test, upload by hand."""
import io, os, re, shutil, subprocess, sys, tarfile, tempfile, zipfile
from pathlib import Path
import release

R = Path(__file__).resolve().parent.parent
REPO = "https://github.com/dementive/zombieville-plus"
INTO = "Exodus/Binaries/Win64/ue4ss"             # the zip is unpacked into the game folder
TAGS = {"b", "i", "u", "s", "size", "color", "center", "list", "*", "url", "img", "quote", "spoiler", "line", "youtube", "code"}
PLAYER_FILES = {".lua", ".png", ".jpg", ".zan", ".fit", ".txt"}


def text(name, src=R):
    t = (src / "nexus" / name).read_text(encoding="utf-8")
    return t.replace("{version}", (src / "nexus/VERSION").read_text().strip()).replace("{repo}", REPO)


def check_page(t):
    """What the page would show wrong: tags that are unknown, never closed or closed in the wrong order, and leftovers of Markdown."""
    bad, open_ = [], []
    for m in re.finditer(r"\[(/?)([a-z*]+)(?:=[^\]]*)?\]", t, re.I):
        end, tag, line = m[1], m[2].lower(), t.count("\n", 0, m.start()) + 1
        if tag not in TAGS:
            bad.append(f"line {line}: unknown tag {m[0]}")
        elif tag in ("*", "line"):
            if tag == "*" and "list" not in open_:
                bad.append(f"line {line}: [*] outside of a list")
        elif not end:
            open_.append(tag)
        elif not open_ or open_.pop() != tag:
            bad.append(f"line {line}: {m[0]} closes something else")
    bad += [f"[{t_}] is never closed" for t_ in open_]
    for i, l in enumerate(t.split("\n"), 1):
        if re.search(r"\*\*|^#+ |\]\(http|`", l):
            bad.append(f"line {i}: looks like Markdown: {l[:60]}")
        if re.search(r"\{\w+\}", l):
            bad.append(f"line {i}: not filled in: {l[:60]}")
    return bad


def committed(folder):
    """The committed state of what goes into the download, so that half-finished work never gets out."""
    data = subprocess.run(["git", "archive", "HEAD", "mods", "nexus", "docs/pictures", "LICENSE"], cwd=R, check=True, capture_output=True).stdout
    tarfile.open(fileobj=io.BytesIO(data)).extractall(folder, filter="data")
    return Path(folder)


def build(work):
    with tempfile.TemporaryDirectory(prefix="nexus_") as tmp:
        src = R if work else committed(Path(tmp) / "src")
        ver = text("VERSION", src).strip()
        page, log = text("description.bbcode", src), text("CHANGELOG.txt", src)
        bad = check_page(page)
        if log.split("\n")[0].strip() != ver:
            bad.append(f"CHANGELOG.txt does not start with {ver}")
        stage = Path(tmp) / "stage"
        ue = stage / INTO
        (ue / "Mods").mkdir(parents=True)
        mod = release.copy_mod(ue, src)
        (mod / "README.txt").write_text(text("README.txt", src), encoding="utf-8", newline="\r\n")
        shutil.copy2(src / "LICENSE", mod / "LICENSE.txt")
        files = sorted(p for p in stage.rglob("*") if p.is_file())
        bad += [f"does not belong into the download: {p.relative_to(stage)}" for p in files if p.suffix.lower() not in PLAYER_FILES]
        if bad:
            sys.exit("NOT BUILT\n  " + "\n  ".join(bad))
        out = R / "dist" / ver
        if out.exists():
            shutil.rmtree(out)
        (out / "pictures").mkdir(parents=True)
        name = out / f"ZombievillePlus_{ver}.zip"
        with zipfile.ZipFile(name, "w") as z:
            for p in files:
                i = zipfile.ZipInfo(p.relative_to(stage).as_posix(), (2026, 1, 1, 0, 0, 0))        # same files, same zip
                z.writestr(i, p.read_bytes(), zipfile.ZIP_STORED if p.suffix in (".png", ".jpg") else zipfile.ZIP_DEFLATED, 9)
        (out / "description.txt").write_text(page, encoding="utf-8", newline="\n")
        (out / "changelog.txt").write_text(log, encoding="utf-8", newline="\n")
        for p in sorted((src / "docs/pictures").glob("*.png")):
            shutil.copy2(p, out / "pictures" / p.name)
        print(f"{name.relative_to(R)}: {len(files)} files, {name.stat().st_size / 1e6:.0f} MB" + (" (NOT only committed files)" if work else ""))
        print(f"{out.relative_to(R)}: description.txt ({len(page)} characters, paste it with the editor in BBCode mode), changelog.txt, pictures")


def test(odd):
    """The way a player installs it, then town and a mission."""
    import time, ztest as Z, lab as L
    ver = text("VERSION").strip()
    name = R / "dist" / ver / f"ZombievillePlus_{ver}.zip"
    slot = Z.acquire("hidden", "nexus_test", False)
    try:
        lab = Z.fresh(slot)
        release.remove(lab.ue, True)
        with zipfile.ZipFile(name) as z:
            assert z.testzip() is None
            for i in z.infolist():
                assert i.filename.startswith(INTO + "/Mods/"), i.filename
                to = lab.ue / i.filename[len(INTO) + 1:]
                to.parent.mkdir(parents=True, exist_ok=True)
                to.write_bytes(z.read(i))
        if odd:                          # a second mirror of hard links; started from its top folder, like Steam does it
            L.MIRROR = L.LABS / "odd" / os.environ.get("ZMOD_ODD", "Prüf (x86) Acción")
            L.EXE, L.WIN64 = L.MIRROR / "Exodus/Binaries/Win64/Exodus-Win64-Shipping.exe", L.MIRROR
            L.make_mirror()
            there = L.EXE.parent / "ue4ss"
            if there.exists():
                shutil.rmtree(there)
            shutil.copytree(lab.ue, there)
            lab.ue = there
        print("unpacked into", ascii(str(lab.ue)))
        out = Z.quiet(lab.launch, "hidden", "real")
        assert "bridge up" in out, out
        Z.must(lab, f'ZMOD = "{L.fwd(L.ZMOD)}" LAB = "{L.fwd(lab.root)}"')
        Z.must(lab, (R / "tests/kit.lua").read_text(encoding="utf-8"))
        Z.until(lab, 'local w = FindFirstOf("WBP_LaunchMenu_Container_C") return w and w:IsValid()', 60, "menu")
        lab.shot(str(name.parent / "test_menu.png"))
        Z.must(lab, "press_start()")
        Z.until(lab, "return town_ready()", 60, "town")
        time.sleep(8)
        lab.shot(str(name.parent / "test_town.png"))
        Z.must(lab, "deploy()")
        Z.until(lab, 'return require("UEHelpers").GetGameModeBase().CurrentGamePhase == 1', 60, "mission")
        time.sleep(20)
        lab.shot(str(name.parent / "test_mission.png"))
        log = (lab.ue / "UE4SS.log").read_text(encoding="utf-8", errors="replace")
        packs = re.findall(r"\[zcore\] pack (\w+) loaded", log)
        errors = re.findall(r".*(?:\[zcore\] ERROR|attempt to|Unhandled).*", log)
        print(f"{len(packs)} packs loaded: {' '.join(packs)}\nerrors: {len(errors)}", *errors[:5], "still running: " + str(bool(lab.pid())), sep="\n")
        return not errors and packs and lab.pid()
    finally:
        Z.release(slot)


if __name__ == "__main__":
    what = sys.argv[1] if len(sys.argv) > 1 else ""
    if what == "build":
        build("--work" in sys.argv)
    elif what == "check":
        bad = check_page(text("description.bbcode"))
        sys.exit("\n".join(bad) if bad else print("page text is fine"))
    elif what == "test":
        sys.exit(0 if test("--odd" in sys.argv) else 1)
    else:
        sys.exit(__doc__)
