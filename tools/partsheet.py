"""Picture catalogue of every map part: writes the test that photographs them and the table in docs/MAPS.md.
  python tools/partsheet.py > tests/parts_sheet.lua   then run that test in hidden mode and copy its pictures to reference/parts/"""
import re, sys
from pathlib import Path
R = Path(__file__).resolve().parent.parent
P = [(m[1], [float(x) for x in m[2].split(",")]) for m in re.finditer(r'\["([^"]+)"\] = \{path = "[^"]+", size = \{([^}]+)\}', (R / "mods/shared/zcore/map_parts.lua").read_text())]
P = [p for p in P if max(p[1]) > 0 and not p[0].startswith("Blocker")]
groups = [("large", lambda s: s > 700, 6, 4, 1500), ("medium", lambda s: 260 < s <= 700, 7, 4, 650), ("small", lambda s: s <= 260, 10, 5, 260)]
sheets, lo = [], 0
for name, ok, cols, rows, gap in groups:
    L = sorted((p for p in P if ok(max(p[1][:2]))), key=lambda p: p[0])
    for i in range(0, len(L), cols * rows): sheets.append((f"{name}{i // (cols * rows) + 1}", L[i:i + cols * rows], cols, gap))
if "--doc" in sys.argv:
    for n, L, cols, gap in sheets:
        print(f"\n**reference/parts/{n}.png** (left to right, top row first)\n")
        for r in range(0, len(L), cols): print(f"- row {r // cols + 1}: " + ", ".join(f"`{p[0]}` {p[1][0]:.0f}x{p[1][1]:.0f}x{p[1][2]:.0f}" for p in L[r:r + cols]))
else:
    print("-- made by tools/partsheet.py\nlocal parts = require('zcore.map_parts')\nlocal live = {}\nstep(function() zc_load({}) parts = require('zcore.map_parts') hud(false) zcore.maps.define('sheet', {name = 'sheet', turn = 0, margin = 0, look = {sun = {strength = 3}, sky = {strength = 14}}, grid = (function() local g = {} for i = 1, 24 do g[i] = ('_'):rep(26) end return g end)()}) zcore.maps.build('sheet') end)\nwait_for(function() return zcore.maps.live and zcore.maps.live.ready end, 60, 'floor')\nstep(function() zcore.maps.enter(1) god(true) zc_quiet(true) end) wait(1)")
    for n, L, cols, gap in sheets:
        rows = -(-len(L) // cols)
        names = ",".join(f"'{p[0]}'" for p in L)
        print(f"step(function() for _, a in ipairs(live) do if a:IsValid() then a:K2_DestroyActor() end end live = {{}} local c = zcore.maps.at(13, 12) for i, n in ipairs({{{names}}}) do local col, row = (i - 1) % {cols}, (i - 1) // {cols} local ok, a = pcall(zcore.maps.place, n, {{X = c.X + ({(rows - 1) / 2} - row) * {gap}, Y = c.Y + (col - {(cols - 1) / 2}) * {gap}, Z = 5}}, 180, 1) if ok and a then live[#live+1] = a end end look({{X = c.X, Y = c.Y, Z = 60}}, {{dist = {max(cols * 1.22, rows * 1.85) * gap:.0f}, yaw = 0, pitch = 52, fov = 50}}) end) wait(1.2) shot('{n}')")
    print("step(function() check(#live > 0, 'parts placed', #live) end)")
