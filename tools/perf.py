"""Frame rate with the player's own graphics settings and screen size: the old map against new maps, with a crowd of zombies.
  python tools/perf.py carnevil [more map ids]      packs are found by the map's folder: --packs carnival
Close other test games first; they share the graphics card."""
import argparse, functools, json, sys, time
sys.path.insert(0, str(__import__("pathlib").Path(__file__).resolve().parent))
import lab as L, ztest as Z
ap = argparse.ArgumentParser(); ap.add_argument("maps", nargs="+"); ap.add_argument("--packs", default="carnival"); ap.add_argument("--size", default="2560x1440"); ap.add_argument("--kinds", action="store_true"); ap.add_argument("--crowd", type=int, default=0, help="keep this many zombies alive around the player, a mix of all types that live there"); a = ap.parse_args()
w, h = map(int, a.size.split("x"))
MEASURE = '''perf = nil
local n, t0, worst, last = 0, os.clock(), 0, os.clock()
local sys = StaticFindObject("/Script/Engine.Default__KismetSystemLibrary") lab_fps = 500 sys:ExecuteConsoleCommand(pc(), "t.MaxFPS 500", nil)
local ts = {} if bus and not bus.perf_wrapped then local real = bus.step bus.perf_wrapped = true lua_ms = 0 local g = bus.guard bus.guard = function(h, what, fn, ...) local t = os.clock() local x, y, z = g(h, what, fn, ...) local k = tostring(h and h.owner or "?") .. " " .. (type(what) == "string" and what or "") lua_who[k] = (lua_who[k] or 0) + (os.clock() - t) * 1000 return x, y, z end bus.step = function(dt) local t = os.clock() real(dt) lua_ms = lua_ms + (os.clock() - t) * 1000 end end lua_ms, lua_who = 0, {}
perf_loop = LoopInGameThreadAfterFrames(1, function() local t = os.clock() n = n + 1 ts[#ts+1] = t - last last = t
  if t - t0 > 6 then CancelDelayedAction(perf_loop) table.sort(ts) local z = 0 for _, e in ipairs(FindAllOf("ZombieCharacter")) do if e.ZombieState == 2 then z = z + 1 end end
    perf = {fps = n / (t - t0), slowest_1_percent = 1 / ts[math.max(1, math.floor(#ts * .99))], zombies = z, lua = (lua_ms or 0) / n, who = (function() local l = {} for k, v in pairs(lua_who or {}) do if k ~= "? main loop" then l[#l+1] = {k, v / n} end end table.sort(l, function(a, b) return a[2] > b[2] end) local t = {} for i = 1, math.min(14, #l) do t[i] = string.format("%s %.2f", l[i][1], l[i][2]) end return table.concat(t, " | ") end)(), kinds = (function() local k, l = {}, {} for _, r in ipairs(zombies and zombies.live or {}) do if not r.dead then k[r.type or "?"] = (k[r.type or "?"] or 0) + 1 end end for a, b in pairs(k) do l[#l+1] = b .. " " .. a end return table.concat(l, ", ") end)()} lab_fps = nil sys:ExecuteConsoleCommand(pc(), "t.MaxFPS 20", nil) end end)'''
CROWD = '''god(true) if crowd_loop then crowd_loop.off() end local ids, n, here = {}, 0, zcore.maps.here()
for id, d in pairs(zombies.types) do local on = d.maps == nil for _, m in ipairs(d.maps or {}) do on = on or m == here end if on and (d.chance or 0) > 0 then ids[#ids+1] = id end end table.sort(ids)
crowd_loop = bus.every(.15, function() local c = 0 for _, z in ipairs(FindAllOf("ZombieCharacter") or {}) do if z:IsValid() and z.ZombieState == 2 then c = c + 1 end end
  if c < %d then n = n + 1 local a = math.random() * 6.28 pcall(zombies.spawn, n %% 2 == 0 and #ids > 0 and ids[math.random(#ids)] or "perf_plain", zc_ahead(math.cos(a) * 800, math.sin(a) * 800), {level = 6, alone = true}) end end)'''
slot = Z.acquire("hidden", "perf", False); launch = L.Lab.launch
L.Lab.launch = lambda self, mode, quality: launch(self, mode, "real", w, h)
lab = L.Lab(slot)
def measure(name):
    Z.must(lab, "run_about(true, 9, 1)")
    if a.crowd and "no mod" not in name: Z.must(lab, CROWD % a.crowd)
    time.sleep(12 if a.crowd else 9); Z.must(lab, MEASURE); Z.until(lab, "return perf ~= nil", 40, "measurement"); r = Z.must(lab, "return perf"); Z.must(lab, "run_about(false)")
    print(f"{name:16} {r['fps']:6.0f} fps, slowest 1%: {r['slowest_1_percent']:5.0f} fps, {r['zombies']} zombies, our scripts {r['lua']:.1f} ms a frame  " + (f"\n      {r.get('kinds', '')[:300]}\n      {r.get('who', '')}" if a.kinds else ''), flush=True)
try:
    lab = Z.bring_up(slot, [], "hidden", "real", "mission"); measure("old map, no mod")
    Z.must(lab, "zc_load({%s})" % ",".join(f'"{p}"' for p in a.packs.split(","))); Z.must(lab, 'zombies.define("perf_plain", {base = "Basic", chance = 0})'); time.sleep(1); measure("old map + mod")
    for m in a.maps:
        Z.must(lab, f'zcore.maps.build("{m}")'); Z.until(lab, "return zcore.maps.live and zcore.maps.live.ready", 60, "map"); Z.must(lab, "zcore.maps.enter(2)"); measure(m)
    lab.shot(L.ZMOD / "reports/perf.png")
finally: Z.release(slot)
