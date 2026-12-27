"""Save a copy of everything we made (not the test copies, reports or body scans):  python tools/backup.py <label>  -> backups/<date>_<label>.zip"""
import sys, time, zipfile
from pathlib import Path
R = Path(__file__).resolve().parent.parent
out = R / "backups" / f"{time.strftime('%Y-%m-%d_%H%M')}_{sys.argv[1] if len(sys.argv) > 1 else 'backup'}.zip"; out.parent.mkdir(exist_ok=True)
n = 0
with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
    for top in ("mods", "tools", "tests", "docs", "art"):
        for f in (R / top).rglob("*"):
            if f.is_file() and "__pycache__" not in f.parts and "previews" not in f.parts and "original" not in f.parts and not (top == "art" and "scans" in f.parts and f.suffix == ".json"): z.write(f, f.relative_to(R)); n += 1
print(f"{out}: {n} files, {out.stat().st_size / 1e6:.0f} MB")
