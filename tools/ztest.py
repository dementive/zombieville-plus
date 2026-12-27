"""Test harness for Zombieville mods. Safe for many agents at once: every test gets its own
fresh copy of the game from a shared set of slots, and waits its turn when they are all busy.

ONE-SHOT TESTS (use these for anything you want to keep)
  python tools/ztest.py run mods/Foo/tests/a.lua --mod mods/Foo --mode null --start town
  python tools/ztest.py run mods/Foo/tests/*.lua --mod mods/Foo          several at once
INTERACTIVE (exploring, looking at things)
  python tools/ztest.py open myname --mod mods/Foo --start town    get a game (closes itself 60 s after your last command)
  python tools/ztest.py do myname -e "return state()"              run Lua in it
  python tools/ztest.py do myname file.lua
  python tools/ztest.py shot myname out.png
  python tools/ztest.py clip myname out --seconds 4 [-e "lua to run as filming starts"]
                                                                   out.png = 12 frames on one sheet, out.mp4 = video
  python tools/ztest.py log myname                                 the game's Lua log
  python tools/ztest.py close myname                               give the slot back - always do this
  python tools/ztest.py slots                                      who is using what

--mode   null   no graphics: very cheap, use it for all logic tests
         hidden real graphics in an off-screen window: only for screenshots and visuals
--start  menu | town | mission
--quality low | real   (real = the player's graphics settings, for judging how things look)
Reports: zmod/reports/<run>/report.json plus screenshots. Exit code 0 = everything passed.
"""
import argparse, contextlib, ctypes, glob, json, msvcrt, os, re, shutil, sys, time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
import lab as L

LEASES = L.LABS / "leases"
REPORTS = L.ZMOD / "reports"
KIT = ["kit", "textures", "models", "studio", "harness", "pad", "zc"]
LIMITS = {k: int(v) for k, v in zip(("hidden", "null"), os.environ.get("ZMOD_LIMITS", "5,6").split(","))}  # measured on this machine
POLITE = {"hidden": 1, "null": 3}          # while the player's own game is running
IDLE_S = L.IDLE_S + 30


# ------------------------------------------------------------------ slots
class Mem(ctypes.Structure):
    _fields_ = [("size", ctypes.c_ulong), ("load", ctypes.c_ulong)] + [(x, ctypes.c_ulonglong) for x in "abcdefg"]


def room(all_):
    """Enough free memory for one more game? Games started in the last seconds have not claimed theirs yet."""
    m = Mem(); m.size = ctypes.sizeof(Mem); ctypes.windll.kernel32.GlobalMemoryStatusEx(ctypes.byref(m))
    young = sum(1 for l in all_.values() if time.time() - l["since"] < 25)
    return m.b / 2**30 - 3 * young > 4.5


def player_is_playing():
    k, ps = ctypes.windll.kernel32, ctypes.windll.psapi
    ids, n = (ctypes.c_ulong * 4096)(), ctypes.c_ulong()
    ps.EnumProcesses(ids, ctypes.sizeof(ids), ctypes.byref(n))
    k.OpenProcess.restype = ctypes.c_void_p
    for pid in ids[: n.value // 4]:
        h = k.OpenProcess(0x1000, False, pid)
        if h:
            buf, size = ctypes.create_unicode_buffer(600), ctypes.c_ulong(600)
            if k.QueryFullProcessImageNameW(ctypes.c_void_p(h), 0, buf, ctypes.byref(size)) \
                    and buf.value.lower().startswith(str(L.GAME).lower() + "\\"):
                k.CloseHandle(ctypes.c_void_p(h))
                return True
            k.CloseHandle(ctypes.c_void_p(h))
    return False


@contextlib.contextmanager
def mutex():
    LEASES.mkdir(parents=True, exist_ok=True)
    with open(LEASES / ".lock", "a+") as f:
        while True:
            try:
                f.seek(0)
                msvcrt.locking(f.fileno(), msvcrt.LK_NBLCK, 1)
                break
            except OSError:
                time.sleep(0.05)
        try:
            yield
        finally:
            f.seek(0)
            msvcrt.locking(f.fileno(), msvcrt.LK_UNLCK, 1)


def leases():
    out = {}
    for f in LEASES.glob("*.json"):
        with contextlib.suppress(OSError, ValueError):
            out[f.stem] = json.loads(f.read_text())
    return out


def quiet(fn, *a, **k):
    """Run a lab function and return what it would have printed (safe with several threads)."""
    L._captured.buf = []
    try:
        fn(*a, **k)
        return "\n".join(L._captured.buf)
    finally:
        L._captured.buf = None


def reap(all_):
    """Free slots whose test process died or whose interactive user went away."""
    for slot, l in list(all_.items()):
        dead = L.proc_start(l["pid"]) != l["pid_start"] if l["pid"] else time.time() > l["expires"]
        if dead:
            quiet(L.Lab(slot).stop)
            (LEASES / f"{slot}.json").unlink(missing_ok=True)
            del all_[slot]


def acquire(mode, owner, interactive, wait=1800):
    kind = "null" if mode == "null" else "hidden"
    t0, told = time.time(), False
    while True:
        with mutex():
            all_ = leases()
            reap(all_)
            if interactive and any(l["owner"] == owner for l in all_.values()):
                sys.exit(f"'{owner}' already has a game open; use it, or close it first")
            limit = (POLITE if player_is_playing() else LIMITS)[kind]
            used = [s for s, l in all_.items() if l["kind"] == kind]
            if len(used) < limit and room(all_):
                slot = next(s for i in range(1, 99) if (s := f"{kind[0]}{i}") not in all_)
                me = os.getpid()
                (LEASES / f"{slot}.json").write_text(json.dumps({
                    "owner": owner, "kind": kind, "since": time.time(), "expires": time.time() + IDLE_S,
                    "pid": 0 if interactive else me, "pid_start": 0 if interactive else L.proc_start(me)}))
                return slot
        if time.time() - t0 > wait:
            sys.exit(f"no free {kind} slot after {wait}s")
        if not told:
            print(f"all {limit} {kind} slots busy or memory full, waiting my turn...", file=sys.stderr, flush=True)
            told = True
        time.sleep(1)


def release(slot):
    quiet(L.Lab(slot).stop)
    (LEASES / f"{slot}.json").unlink(missing_ok=True)


# ------------------------------------------------------------------ bringing a game up
def fresh(slot):
    lab = L.Lab(slot)
    for _ in range(40):  # Windows can hold files briefly after a game closes
        if not lab.root.exists():
            break
        shutil.rmtree(lab.root, ignore_errors=True)
        time.sleep(0.1)
    quiet(lab.create)
    return lab


def with_requirements(mods):
    """A mod can list other mods it needs in requires.txt, one per line."""
    out = []
    def add(m):
        m = Path(m).resolve()
        if m in out:
            return
        r = m / "requires.txt"
        if r.exists():
            for line in r.read_text().split():
                add(L.ZMOD / "mods" / line)
        out.append(m)
    for m in mods:
        add(m)
    return out


def must(lab, code, timeout=30):
    r = lab.run(code, timeout)
    if not r.get("ok"):
        raise RuntimeError(r.get("error"))
    return r.get("result")


def until(lab, code, timeout, what):
    t0 = time.time()
    while time.time() - t0 < timeout:
        if must(lab, code):
            return
        time.sleep(0.25)
    raise RuntimeError(f"never got to: {what} ({timeout}s)")


def bring_up(slot, mods, mode, quality, start):
    lab = fresh(slot)
    for m in with_requirements(mods):
        quiet(lab.install, m)
    out = quiet(lab.launch, mode, quality)
    if "bridge up" not in out:
        raise RuntimeError("game did not start: " + (out.splitlines() or ["no output"])[0])
    must(lab, f'ZMOD = "{L.fwd(L.ZMOD)}" LAB = "{L.fwd(lab.root)}"')
    for k in KIT:
        must(lab, (L.ZMOD / f"tests/{k}.lua").read_text(encoding="utf-8"))
    must(lab, f'T.mode = "{"null" if mode == "null" else "hidden"}"')
    if start != "menu":
        until(lab, 'local w = FindFirstOf("WBP_LaunchMenu_Container_C") return w and w:IsValid()', 60, "main menu")
        must(lab, "press_start()")
        until(lab, "return town_ready()", 60, "town")
    if start == "mission":
        must(lab, "god(true) deploy()")
        until(lab, "return mission_ready()", 60, "mission")
    return lab


# ------------------------------------------------------------------ results
NOISE = re.compile(r"ZBridge\] loop error")


def log_errors(lab):
    f = lab.ue / "UE4SS.log"
    if not f.exists():
        return []
    lines = f.read_text(encoding="utf-8", errors="replace").splitlines()
    out = []
    for i, line in enumerate(lines):
        if re.search(r"\bError\b|\berror:|stack traceback|\[string|attempt to", line) and not NOISE.search(line):
            out.append(re.sub(r"^\[[^\]]+\] ?", "", line)[:400])
    return list(dict.fromkeys(out))[:20]


def crash_info(lab):
    """The newest crash: its message and where in the program it happened (module + offset of the top frames)."""
    for d in sorted(lab.save_dirs()[0].glob("Crashes/*/CrashContext.runtime-xml"), key=os.path.getmtime, reverse=True):
        t = d.read_text(errors="replace")
        m = re.search(r"<ErrorMessage>([^<]*)", t)
        stack = re.search(r"<PCallStack>([^<]*)", t)
        frames = [f"{x[0]}+{x[1]}" for x in re.findall(r"(\S+)\s+0x[0-9a-f]+ \+ ([0-9a-f]+)", stack[1])][:12] if stack else []
        return (m[1] if m else "crash report without a message") + (" | at " + " < ".join(frames) if frames else "")
    return None


def run_one(test, a):
    test = Path(test)
    run_id = time.strftime("%m%d-%H%M%S-") + test.stem + "-" + os.urandom(2).hex()
    folder = REPORTS / run_id
    folder.mkdir(parents=True)
    rep = {"test": str(test), "mods": a.mod, "mode": a.mode, "start": a.start, "passed": False, "shots": []}
    slot = acquire(a.mode, a.owner or test.stem, False)
    t0, lab = time.time(), L.Lab(slot)
    try:
        # Without graphics about one start in ten dies while the town loads (never seen with graphics, and also without any mod of ours):
        # something of the engine's stand-in for a graphics card writes into memory that is not its own. No mod or test code has run by then,
        # so that is tried again, twice at most, and the report says so. A crash during the test always counts.
        for go in range(3):
            try:
                lab = bring_up(slot, a.mod, a.mode, a.quality, a.start)
                break
            except RuntimeError as e:
                time.sleep(1.5)  # a dying game needs a moment to write its report
                why = crash_info(lab)
                if go == 2 or (lab.pid() and not why):
                    raise
                rep["boot_retry"] = f"{e}: {why}"
                quiet(lab.stop)
        rep["startup_s"] = round(time.time() - t0, 1)
        body = test.read_text(encoding="utf-8")
        must(lab, f"T.start(function()\n{body}\nend)")
        end = time.time() + a.timeout
        while True:
            p = must(lab, "return T.poll()", 20)
            if p.get("want_keys"):
                lab.press(p["want_keys"], p.get("hold") or 0.12, p.get("mouse"))
                must(lab, "T.want_keys = nil")
            if p.get("want_shot"):
                out = folder / (re.sub(r"\W+", "_", p["want_shot"]) + ".png")
                if p.get("clip_s"):
                    quiet(lab.clip, out, p["clip_s"])
                else:
                    quiet(lab.shot, out)
                rep["shots"].append(str(out))
                must(lab, "T.want_shot = nil")
            if p["done"]:
                break
            if time.time() > end:
                rep["error"] = f"test still running after {a.timeout}s"
                break
            time.sleep(0.1)
        rep.update({k: v for k, v in must(lab, "return T.report()").items() if v not in (None, [], {})})
    except (RuntimeError, SystemExit, OSError) as e:
        rep["error"] = str(e)
        if lab.pid() and "timed out" in str(e):
            rep["error"] += " - the game is frozen (endless loop?)"
    finally:
        # A crashing game takes a moment to write its report and exit.
        if rep.get("error") and not lab.pid():
            time.sleep(1.5)
        rep["crash"] = crash_info(lab)
        rep["log_errors"] = log_errors(lab)
        log = lab.ue / "UE4SS.log"
        if log.exists():
            shutil.copy2(log, folder / "UE4SS.log")
        release(slot)
    checks = rep.get("checks", [])
    rep["passed"] = bool(checks) and all(c["ok"] for c in checks) and not rep.get("error") \
        and not rep["crash"] and not rep["log_errors"]
    if not checks and not rep.get("error"):
        rep["error"] = "the test made no checks"
    rep["seconds"] = round(time.time() - t0, 1)
    rep = {k: v for k, v in rep.items() if v not in (None, [], {})} | {"passed": rep["passed"]}
    (folder / "report.json").write_text(json.dumps(rep, indent=1, ensure_ascii=False), encoding="utf-8")
    return rep, folder


def show(rep, folder):
    bad = [c for c in rep.get("checks", []) if not c["ok"]]
    print(f"{'PASS' if rep['passed'] else 'FAIL'}  {rep['test']}  "
          f"{len(rep.get('checks', [])) - len(bad)}/{len(rep.get('checks', []))} checks, {rep['seconds']}s  -> {folder}")
    for c in bad:
        print("   x", c["name"], "|", c.get("detail", ""))
    for k in ("error", "crash"):
        if rep.get(k):
            print(f"   {k}:", rep[k][:1200])
    if rep.get("boot_retry"):
        print("   game crashed while booting and was started again:", rep["boot_retry"])
    for e in rep.get("log_errors", []):
        print("   log:", e)
    for k, v in rep.get("notes", {}).items():
        print("   note", k, "=", json.dumps(v)[:300])
    for s in rep["shots"] if rep.get("shots") else []:
        print("   shot", s)
    sys.stdout.flush()


# ------------------------------------------------------------------ command line
def mine(owner):
    with mutex():
        all_ = leases()
        reap(all_)
        for slot, l in all_.items():
            if l["owner"] == owner and not l["pid"]:
                l["expires"] = time.time() + IDLE_S
                (LEASES / f"{slot}.json").write_text(json.dumps(l))
                return L.Lab(slot)
    sys.exit(f"no open game called '{owner}' (it may have expired); use: ztest.py open {owner}")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("action", choices=["run", "open", "do", "shot", "clip", "log", "close", "slots"])
    ap.add_argument("args", nargs="*")
    ap.add_argument("--mod", action="append", default=[])
    ap.add_argument("--mode", default="null", choices=["null", "hidden"])
    ap.add_argument("--start", default="town", choices=["menu", "town", "mission"])
    ap.add_argument("--quality", default="low", choices=["low", "real"])
    ap.add_argument("--timeout", type=float, default=120)
    ap.add_argument("--seconds", type=float, default=4)
    ap.add_argument("--fps", type=int, default=30)
    ap.add_argument("--owner")
    ap.add_argument("-e", "--code")
    a = ap.parse_args()
    if a.action == "slots":
        with mutex():
            all_ = leases()
            reap(all_)
        lim = POLITE if player_is_playing() else LIMITS
        print(f"limits {lim}" + (" (player's game is running)" if lim is POLITE else ""))
        for s, l in sorted(all_.items()):
            print(f"{s:4} {l['owner']:24} {'test' if l['pid'] else 'open'} {time.time() - l['since']:.0f}s  game {'up' if L.Lab(s).pid() else 'down'}")
        return
    if a.action == "run":
        tests = [t for pat in a.args for t in (sorted(glob.glob(pat)) or sys.exit(f"no such test: {pat}"))]
        for m in a.mod:
            if not (Path(m) / "Scripts/main.lua").exists():
                sys.exit(f"{m} has no Scripts/main.lua")
        ok = True
        with ThreadPoolExecutor(max(1, len(tests))) as ex:
            for f in [ex.submit(run_one, t, a) for t in tests]:
                rep, folder = f.result()
                show(rep, folder)
                ok &= rep["passed"]
        sys.exit(0 if ok else 1)
    if not a.args:
        sys.exit("which one? give the name you opened it with")
    owner = a.args[0]
    if a.action == "open":
        slot = acquire(a.mode, owner, True)
        try:
            bring_up(slot, a.mod, a.mode, a.quality, a.start)
        except BaseException as e:
            errs = log_errors(L.Lab(slot))
            release(slot)
            sys.exit(f"could not open: {e}\n" + "\n".join(errs))
        print(f"'{owner}' is ready ({slot}, {a.mode}, {a.start})")
        for e in log_errors(L.Lab(slot)):
            print("log:", e)
    elif a.action == "do":
        lab = mine(owner)
        r = lab.run(a.code or Path(a.args[1]).read_text(encoding="utf-8"), min(a.timeout, 60))
        print(json.dumps({k: r[k] for k in ("result", "output", "error") if r.get(k) not in (None, "")}, indent=1, ensure_ascii=False))
        if not lab.pid():
            print("the game is gone:", crash_info(lab) or "no crash report")
        sys.exit(0 if r.get("ok") else 1)
    elif a.action == "shot":
        mine(owner).shot(a.args[1])
    elif a.action == "clip":
        lab = mine(owner)
        if a.code:
            must(lab, a.code)
        lab.clip(a.args[1], a.seconds, a.fps)
    elif a.action == "log":
        print((mine(owner).ue / "UE4SS.log").read_text(encoding="utf-8", errors="replace"))
    elif a.action == "close":
        release(mine(owner).name)
        print("closed")


if __name__ == "__main__":
    main()
