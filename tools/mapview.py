"""Pictures for judging the LAYOUT of maps: the plan from straight above and five places from the player's height, as one sheet.
  python tools/mapview.py area52 [frost ...]        id = pack name; carnevil belongs to the pack carnival      -> reports/plans/<id>.png"""
import subprocess, sys, tempfile, re
from pathlib import Path
R = Path(__file__).resolve().parent.parent; (R / "reports/plans").mkdir(parents=True, exist_ok=True)
for m in sys.argv[1:]:
    pack = {"carnevil": "carnival"}.get(m, m)
    f = Path(tempfile.mkdtemp()) / f"plan_{m}.lua"; f.write_text(f'MAP, PACKS = "{m}", {{"{pack}"}}\n' + (R / "tests/mapview.lua").read_text(encoding="utf-8"), encoding="utf-8")
    out = subprocess.run([sys.executable, str(R / "tools/ztest.py"), "run", str(f), "--mode", "hidden", "--start", "mission", "--timeout", "150"], capture_output=True, text=True, cwd=R).stdout
    shots = re.findall(r"shot (.+\.png)", out)
    if len(shots) < 6: print(out[-1500:]); continue
    subprocess.run(["sh", "tools/bl.sh", "grid", str(R / f"reports/plans/{m}.png").replace("\\", "/"), "2", *[s.strip().replace("\\", "/") for s in shots[:6]]], cwd=R, capture_output=True)
    print(R / f"reports/plans/{m}.png", "|", out.splitlines()[0]); print("\n".join("   " + l.strip()[5:900] for l in out.splitlines() if "complaint_" in l or "note numbers" in l))
