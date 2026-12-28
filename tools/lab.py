"""Isolated test copies ("labs") of Zombieville USA 3D, and a way to run Lua in them.

Each lab has its own UE4SS folder, mods, logs and save folder. The game's own files are
only read, and the player's real saves are never used directly (they are copied in).

  python lab.py create lab1              make or refresh a lab
  python lab.py launch lab1              start the game in it (small window)
  python lab.py run lab1 -e "return map()"   run Lua, print the JSON result
  python lab.py run lab1 file.lua
  python lab.py install lab1 path/to/Mod     copy a mod in and enable it
  python lab.py shot lab1 out.png        screenshot its window (no focus needed)
  python lab.py status lab1 | log lab1 | stop lab1
"""
import argparse, ctypes, json, os, re, shutil, subprocess, sys, threading, time, uuid
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
import grab

HERE = Path(__file__).resolve().parent
ZMOD = HERE.parent
GAME = Path(os.environ.get("ZMOD_GAME", ZMOD.parent))          # this folder lives inside the game folder
UE4SS_SRC = GAME / "Exodus/Binaries/Win64/ue4ss"
# Labs run from a hard-linked mirror of the game: no extra disk space, but its own
# SteamData folder, so test runs can never unlock the player's achievements.
MIRROR = Path(os.environ.get("ZMOD_MIRROR", GAME.parent / "ZombievilleModLab"))
WIN64 = MIRROR / "Exodus/Binaries/Win64"
EXE = WIN64 / "Exodus-Win64-Shipping.exe"
REAL_SAVED = Path(os.environ["LOCALAPPDATA"]) / "Exodus/Saved"
LABS = Path(os.environ.get("ZMOD_LABS", ZMOD / "labs"))  # throwaway test copies; safe to delete when none are open

IDLE_S = 60  # a test game closes itself after this many seconds without a command

VK = {"Zero": 0x30, "One": 0x31, "Two": 0x32, "Three": 0x33, "Four": 0x34, "Five": 0x35, "Six": 0x36, "Seven": 0x37, "Eight": 0x38,
      "Nine": 0x39, "SpaceBar": 0x20, "Enter": 0x0D, "Escape": 0x1B, "Tab": 0x09, "BackSpace": 0x08, "Up": 0x26, "Down": 0x28,
      "Left": 0x25, "Right": 0x27, "LeftShift": 0x10, "LeftControl": 0x11, "PageUp": 0x21, "PageDown": 0x22, "Home": 0x24, "End": 0x23,
      "Comma": 0xBC, "Period": 0xBE, "Hyphen": 0xBD, "Equals": 0xBB, "LeftBracket": 0xDB, "RightBracket": 0xDD, "Insert": 0x2D, "Delete": 0x2E,
      **{f"F{i}": 0x6F + i for i in range(1, 13)}}


_captured = threading.local()


def say(*parts):
    """print(), unless this thread is collecting the text (see ztest.quiet)."""
    buf = getattr(_captured, "buf", None)
    if buf is None:
        print(*parts)
    else:
        buf.append(" ".join(map(str, parts)))


def fwd(p):
    return str(p).replace("\\", "/")


class Lab:
    def __init__(self, name):
        if not re.fullmatch(r"[A-Za-z0-9_-]{1,20}", name):
            sys.exit("bad lab name")
        self.name = name
        self.root = LABS / name
        self.ue = self.root / "ue4ss"
        self.user = self.root / "user"
        self.inbox, self.outbox = self.root / "in", self.root / "out"
        self.pidfile = self.root / "pid.json"

    # ---------------------------------------------------------------- setup
    def create(self, seed_save=True):
        if self.pid():
            sys.exit(f"{self.name} is running; stop it first")
        for d in (self.inbox, self.outbox, self.user, self.ue / "Mods"):
            d.mkdir(parents=True, exist_ok=True)
        for f in ("UE4SS.dll", "UE4SS-settings.ini"):
            shutil.copy2(UE4SS_SRC / f, self.ue / f)
        for d in ("UE4SS_Signatures", "Mods/shared", "Mods/Keybinds"):
            if (UE4SS_SRC / d).exists():
                shutil.copytree(UE4SS_SRC / d, self.ue / d, dirs_exist_ok=True)
        if (ZMOD / "mods/shared").exists():  # our own shared library, next to UE4SS's
            shutil.copytree(ZMOD / "mods/shared", self.ue / "Mods/shared", dirs_exist_ok=True)
        # No popup windows in labs: everything goes through the bridge and the log file.
        ini = self.ue / "UE4SS-settings.ini"
        text = ini.read_text(encoding="utf-8")
        for key, val in {"ConsoleEnabled": 0, "GuiConsoleEnabled": 0, "GuiConsoleVisible": 0}.items():
            text, n = re.subn(rf"(?m)^{key}\s*=.*$", f"{key} = {val}", text)
            if n != 1:
                sys.exit(f"setting {key} found {n} times, expected 1")
        ini.write_text(text, encoding="utf-8")
        self.mods = {"Keybinds": 0}
        self._write_mods()
        self.install(ZMOD / "mods/ZBridge")
        (self.ue / "Mods/ZBridge/Scripts/bridge_config.lua").write_text(
            f'return {{ inbox = "{fwd(self.inbox)}", outbox = "{fwd(self.outbox)}", poll_ms = 50, max_fps = 20, idle_s = {IDLE_S} }}\n')
        if seed_save:
            dst = self.save_dirs()[0] / "SaveGames"
            if not dst.exists() and (REAL_SAVED / "SaveGames").exists():
                shutil.copytree(REAL_SAVED / "SaveGames", dst)
        say(f"lab ready: {self.root}")

    @property
    def suffix(self):
        return f"zlab_{self.name}"  # the game joins this as Saved_<suffix>

    def save_dirs(self):
        # First is where the game really writes (confirmed live); second is only the fallback.
        return [self.user / f"Saved_{self.suffix}", REAL_SAVED.with_name(f"Saved_{self.suffix}")]

    def _read_mods(self):
        f = self.ue / "Mods/mods.txt"
        out = {}
        if f.exists():
            for line in f.read_text(encoding="utf-8").splitlines():
                m = re.match(r"\s*(\w+)\s*:\s*([01])", line)
                if m:
                    out[m[1]] = int(m[2])
        return out

    def _write_mods(self):
        (self.ue / "Mods/mods.txt").write_text(
            "".join(f"{k} : {v}\n" for k, v in self.mods.items()), encoding="utf-8")

    def install(self, mod_dir):
        mod_dir = Path(mod_dir).resolve()
        if not (mod_dir / "Scripts/main.lua").exists():
            raise RuntimeError(f"{mod_dir} has no Scripts/main.lua")
        dst = self.ue / "Mods" / mod_dir.name
        keep = dst / "Scripts/bridge_config.lua"
        saved = keep.read_text() if keep.exists() else None
        if dst.exists():
            shutil.rmtree(dst)
        shutil.copytree(mod_dir, dst)
        if saved:
            keep.write_text(saved)
        self.mods = self._read_mods()
        self.mods[mod_dir.name] = 1
        self._write_mods()
        say(f"installed {mod_dir.name} in {self.name}")

    # ---------------------------------------------------------------- process
    def pid(self):
        """Pid of the game THIS lab started, or None. Checks the start time so that a
        reused pid (or the player's own game) can never be mistaken for ours."""
        try:
            d = json.loads(self.pidfile.read_text())
        except (OSError, ValueError):
            return None
        return d["pid"] if proc_start(d["pid"]) == d["start"] else None

    def launch(self, mode="hidden", quality="low", width=960, height=540, fps=30, wait=120):
        """mode: hidden (renders, window parked outside the desktop) | window | null (no
        graphics, so no GPU use and no screenshots). Unreal's -RenderOffScreen crashes here.
        quality: low (cheap test settings) | real (the player's own settings, for beauty shots)."""
        if self.pid():
            sys.exit(f"{self.name} is already running")
        before = snapshot(REAL_SAVED / "SaveGames")
        for d in (self.inbox, self.outbox):
            for f in d.iterdir():
                f.unlink()
        make_mirror()
        ini = self.save_dirs()[0] / "Config/Windows/GameUserSettings.ini"
        ini.parent.mkdir(parents=True, exist_ok=True)
        if quality == "low":
            ini.write_text(LAB_SETTINGS.format(w=width, h=height, fps=fps))
        else:
            shutil.copy2(REAL_SAVED / "Config/Windows/GameUserSettings.ini", ini)
        # Two independent redirects: if the game ignored -UserDir, the suffix alone still
        # keeps test saves out of the player's real "Saved" folder.
        # A copy whose mod loader lies next to the game (tools/nexus.py test --odd) finds it the normal way, through dwmapi.dll.
        loader = [] if self.ue.parent == EXE.parent else ["--ue4ss-path", str(self.ue / "UE4SS.dll")]
        cmd = [str(EXE), "Exodus", *loader,
               f'-UserDir="{fwd(self.user)}/"', f"-saveddirsuffix={self.suffix}",
               "-windowed", f"-ResX={width}", f"-ResY={height}", "-nosplash", "-nosound"]
        cmd += {"hidden": ["-WinX=-32000", "-WinY=-32000"], "window": [], "null": ["-nullrhi"]}[mode]
        si = subprocess.STARTUPINFO()
        si.dwFlags |= subprocess.STARTF_USESHOWWINDOW
        si.wShowWindow = 4  # show without taking focus
        # Unreal only accepts spaces in a value when the quotes come after the "=", so write the line by hand.
        line = " ".join(a if '"' in a or " " not in a else f'"{a}"' for a in cmd)
        p = subprocess.Popen(line, cwd=WIN64, startupinfo=si,
                             creationflags=subprocess.CREATE_NEW_PROCESS_GROUP
                             | subprocess.BELOW_NORMAL_PRIORITY_CLASS)
        self.pidfile.write_text(json.dumps({"pid": p.pid, "start": proc_start(p.pid), "mode": mode}))
        t0 = time.time()
        while time.time() - t0 < wait:
            if p.poll() is not None:
                say(f"game exited early with code {p.returncode}")
                break
            if (self.outbox / "heartbeat.json").exists():
                say(f"bridge up after {time.time() - t0:.1f}s, pid {p.pid}")
                break
            if mode == "hidden":
                park_window(p.pid)
            time.sleep(0.05)
        else:
            say(f"no bridge heartbeat after {wait}s, pid {p.pid} still running")
        changed = snapshot(REAL_SAVED / "SaveGames") != before
        say("REAL SAVES CHANGED DURING LAUNCH" if changed else "real saves untouched")
        for d in self.save_dirs():
            say("save dir", d, "exists" if d.exists() else "absent")

    def stop(self):
        pid = self.pid()
        if not pid:
            say("not running")
            return
        subprocess.run(["taskkill", "/PID", str(pid), "/F"], capture_output=True)
        say(f"stopped {pid}")

    # ---------------------------------------------------------------- commands
    def run(self, code, timeout=30):
        if not self.pid():
            return {"ok": False, "error": "lab is not running"}
        cid = "c" + uuid.uuid4().hex[:12]
        cmd = self.inbox / "cmd.lua"
        tmp = self.inbox / f"{cid}.tmp"
        tmp.write_text(f"--id:{cid}\n{code}\n", encoding="utf-8")
        t0 = time.time()
        # On Windows os.rename fails if the target exists, so exactly one waiting caller
        # wins the slot. (os.replace would silently overwrite another test's command.)
        while True:
            try:
                os.rename(tmp, cmd)
                break
            except OSError:
                if time.time() - t0 > timeout:
                    tmp.unlink(missing_ok=True)
                    return {"ok": False, "error": "bridge is not picking up commands"}
                time.sleep(0.02)
        out = self.outbox / f"{cid}.json"
        t0 = time.time()
        while time.time() - t0 < timeout:
            try:
                text = out.read_text(encoding="utf-8", errors="replace")
            except OSError:
                if not self.pid():
                    return {"ok": False, "error": "GAME CRASHED OR CLOSED during this command"}
                time.sleep(0.02)
                continue
            out.unlink(missing_ok=True)
            return json.loads(text)
        # If it was never picked up, withdraw it so it cannot run later by surprise.
        try:
            if cmd.read_text(encoding="utf-8").startswith(f"--id:{cid}\n"):
                cmd.unlink()
                return {"ok": False, "error": f"never picked up in {timeout}s (withdrawn)"}
        except OSError:
            pass
        return {"ok": False, "error": f"timed out after {timeout}s (it may still be running)"}

    def shot(self, out):
        """Screenshot this lab's window without giving it focus."""
        pid = self.pid()
        if not pid:
            raise RuntimeError("lab is not running")
        Path(out).parent.mkdir(parents=True, exist_ok=True)
        grab.save_png(out, grab.grab(pid))
        say(f"saved {out}")

    def clip(self, out, seconds=4, fps=30, cols=4, video=True):
        """Film the window. Writes <out>.png (12 frames on one sheet, for reading) and <out>.mp4 (for people)."""
        pid = self.pid()
        if not pid:
            raise RuntimeError("lab is not running")
        out = Path(out).resolve().with_suffix("")
        out.parent.mkdir(parents=True, exist_ok=True)
        cap = 'StaticFindObject("/Script/Engine.Default__KismetSystemLibrary"):ExecuteConsoleCommand(pc(), "t.MaxFPS %d", nil)'
        self.run("lab_fps = 60 " + cap % 60)          # film at full speed: a capped game looks choppy
        hwnd, frames, t0 = grab.window(pid), [], time.time()
        for i in range(int(seconds * fps)):
            time.sleep(max(0, t0 + i / fps - time.time()))
            frames.append(grab.grab(pid, hwnd))
        took = time.time() - t0
        self.run("lab_fps = nil " + cap % 20)
        n = min(12, len(frames))
        pick = [frames[round(i * (len(frames) - 1) / max(1, n - 1))] for i in range(n)]
        grab.strip(f"{out}.png", [grab.half(f) for f in pick], cols)
        say(f"clip {len(frames)} frames in {took:.1f}s -> {out}.png")
        if video:
            tmp = Path(f"{out}.frames")
            tmp.mkdir(exist_ok=True)
            for i, f in enumerate(frames):
                grab.save_png(tmp / f"{i:04}.png", f, 1)
            r = subprocess.run(["blender", "-b", "--factory-startup", "--python-exit-code", "1", "-P", str(HERE / "mp4.py"), "--",
                                f"{out}.mp4", str(round(len(frames) / took)), str(tmp)], capture_output=True, text=True, shell=True)
            for f in tmp.glob("*.png"):
                f.unlink()
            tmp.rmdir()
            say(f"video -> {out}.mp4" if r.returncode == 0 else "video failed: " + (r.stdout + r.stderr)[-600:])

    def press(self, keys, hold=0.12, mouse=None):
        """Press keys in this lab's own window, e.g. ["W"] or ["LeftAlt", "Q"] together. Your own keyboard is not touched."""
        u = ctypes.windll.user32
        wins, pid = [], self.pid()
        @ctypes.WINFUNCTYPE(ctypes.c_bool, ctypes.c_void_p, ctypes.c_void_p)
        def each(h, _):
            p, c = ctypes.c_ulong(), ctypes.create_unicode_buffer(99)
            u.GetWindowThreadProcessId(ctypes.c_void_p(h), ctypes.byref(p))
            u.GetClassNameW(ctypes.c_void_p(h), c, 99)
            if p.value == pid and c.value == "UnrealWindow":
                wins.append(h)
            return True
        u.EnumWindows(each, None)
        if not wins:
            raise RuntimeError("this test game has no window (use --mode hidden)")
        h = ctypes.c_void_p(wins[0])
        where = int(mouse[1]) << 16 | int(mouse[0]) if mouse else 300 << 16 | 400  # mouse: see tests/pad.lua
        def send(k, down):
            mouse = {"LeftMouseButton": (0x201, 0x202, 1), "RightMouseButton": (0x204, 0x205, 2), "MiddleMouseButton": (0x207, 0x208, 16)}
            if k in ("MouseScrollUp", "MouseScrollDown"):
                if down:
                    u.PostMessageW(h, 0x20A, ctypes.c_size_t(((120 if k.endswith("Up") else -120) & 0xffff) << 16), ctypes.c_ssize_t(where))
            elif k in mouse:
                d, up, w = mouse[k]
                u.PostMessageW(h, d if down else up, ctypes.c_size_t(w if down else 0), ctypes.c_ssize_t(where))
            else:
                vk = VK.get(k) or (ord(k) if len(k) == 1 and k.isalnum() else None)
                if vk is None:
                    raise RuntimeError(f"unknown key {k}")
                sc = u.MapVirtualKeyW(vk, 0)
                ext = 1 << 24 if k in ("Up", "Down", "Left", "Right") else 0
                u.PostMessageW(h, 0x100 if down else 0x101, ctypes.c_size_t(vk), ctypes.c_ssize_t(1 | sc << 16 | ext | (0 if down else 0xC0000000)))
        for k in keys:
            send(k, True)
        time.sleep(hold)
        for k in reversed(keys):
            send(k, False)
        time.sleep(0.08)

    def status(self):
        hb = self.outbox / "heartbeat.json"
        try:
            beat = json.loads(hb.read_text())
            beat["age_s"] = round(time.time() - hb.stat().st_mtime, 1)
        except (OSError, ValueError):
            beat = None
        return {"lab": self.name, "pid": self.pid(), "heartbeat": beat, "mods": self._read_mods()}


def park_window(pid):
    """Move the game's window outside every monitor, without activating it."""
    u = ctypes.windll.user32
    proto = ctypes.WINFUNCTYPE(ctypes.c_bool, ctypes.c_void_p, ctypes.c_void_p)

    def each(h, _):
        owner = ctypes.c_ulong()
        u.GetWindowThreadProcessId(ctypes.c_void_p(h), ctypes.byref(owner))
        if owner.value == pid and u.IsWindowVisible(ctypes.c_void_p(h)):
            r = (ctypes.c_long * 4)()
            u.GetWindowRect(ctypes.c_void_p(h), r)
            if r[0] > -9000:  # NOSIZE | NOZORDER | NOACTIVATE
                u.SetWindowPos(ctypes.c_void_p(h), None, -10000, 0, 0, 0, 0x1 | 0x4 | 0x10)
        return True
    u.EnumWindows(proto(each), 0)


def make_mirror():
    """Hard-link every game file we need. Skips the installer, mods and SteamData."""
    n = 0
    for top in ("Engine", "Exodus"):
        for src in (GAME / top).rglob("*"):
            rel = src.relative_to(GAME)
            if "ue4ss" in rel.parts or "SteamData" in rel.parts:
                continue
            dst = MIRROR / rel
            if src.is_dir():
                dst.mkdir(parents=True, exist_ok=True)
            elif not dst.exists():
                dst.parent.mkdir(parents=True, exist_ok=True)
                os.link(src, dst)
                n += 1
    return n


# Cheap settings for test copies: low detail, capped frame rate, no vsync.
LAB_SETTINGS = """[ScalabilityGroups]
sg.ResolutionQuality=60
sg.ViewDistanceQuality=1
sg.AntiAliasingQuality=0
sg.ShadowQuality=0
sg.GlobalIlluminationQuality=0
sg.ReflectionQuality=0
sg.PostProcessQuality=0
sg.TextureQuality=1
sg.EffectsQuality=0
sg.FoliageQuality=0
sg.ShadingQuality=0

[/Script/Engine.GameUserSettings]
bUseVSync=False
bUseDynamicResolution=False
ResolutionSizeX={w}
ResolutionSizeY={h}
LastUserConfirmedResolutionSizeX={w}
LastUserConfirmedResolutionSizeY={h}
FullscreenMode=2
LastConfirmedFullscreenMode=2
PreferredFullscreenMode=2
Version=5
FrameRateLimit={fps}.000000
"""


def snapshot(d):
    return {str(p): (p.stat().st_size, p.stat().st_mtime_ns) for p in d.rglob("*") if p.is_file()} if d.exists() else {}


def proc_start(pid):
    """Creation time of a live process, or None."""
    k = ctypes.windll.kernel32
    k.OpenProcess.restype = ctypes.c_void_p
    h = k.OpenProcess(0x1000, False, int(pid))
    if not h:
        return None
    h = ctypes.c_void_p(h)
    try:
        t = [ctypes.c_ulonglong() for _ in range(4)]
        if not k.GetProcessTimes(h, *[ctypes.byref(x) for x in t]):
            return None
        code = ctypes.c_ulong()
        k.GetExitCodeProcess(h, ctypes.byref(code))
        return t[0].value if code.value == 259 else None
    finally:
        k.CloseHandle(h)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("action", choices=["create", "launch", "run", "install", "status", "log", "stop", "shot"])
    ap.add_argument("lab")
    ap.add_argument("path", nargs="?")
    ap.add_argument("-m", "--mode", default="hidden", choices=["hidden", "window", "null"])
    ap.add_argument("-q", "--quality", default="low", choices=["low", "real"])
    ap.add_argument("-e", "--code")
    ap.add_argument("-t", "--timeout", type=float, default=30)
    a = ap.parse_args()
    lab = Lab(a.lab)
    if a.action == "create":
        lab.create()
    elif a.action == "launch":
        lab.launch(a.mode, a.quality)
    elif a.action == "install":
        lab.install(a.path)
    elif a.action == "shot":
        lab.shot(a.path)
    elif a.action == "stop":
        lab.stop()
    elif a.action == "status":
        print(json.dumps(lab.status(), indent=1))
    elif a.action == "log":
        f = lab.ue / "UE4SS.log"
        print(f.read_text(encoding="utf-8", errors="replace") if f.exists() else "no log yet")
    elif a.action == "run":
        res = lab.run(a.code or Path(a.path).read_text(encoding="utf-8"), a.timeout)
        print(json.dumps(res, indent=1, ensure_ascii=False))
        sys.exit(0 if res.get("ok") else 1)


if __name__ == "__main__":
    main()
