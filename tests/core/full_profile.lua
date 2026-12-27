-- Where the Lua time of a fight with EVERYTHING on goes, by pack and event, and by zombie type, with 15 zombies of the map alive. --mode null --start mission --timeout 200     (compare versions with it; it is not a frame rate)
local MAP = "old"          -- "old" or the id of a map
local PACKS = {"example", "carnival", "frost", "graves", "beach", "area52", "freaks", "bosses", "juice", "market", "jobs"}
local spent, count, frames, all = {}, {}, 0, 0
local function timed(key, fn) return function(...) local t = os.clock() local a, b, c = fn(...) spent[key] = (spent[key] or 0) + os.clock() - t count[key] = (count[key] or 0) + 1 return a, b, c end end
step(function() zc_load(PACKS)
  local guard = bus.guard bus.guard = function(h, what, fn, ...) local t = os.clock() local a, b, c = guard(h, what, fn, ...) local k = (h and h.owner or "?") .. " " .. tostring(type(what) == "table" and "table" or what) spent[k] = (spent[k] or 0) + os.clock() - t count[k] = (count[k] or 0) + 1 return a, b, c end
  local real = bus.step bus.step = function(dt) local t = os.clock() real(dt) all, frames = all + os.clock() - t, frames + 1 end
  for id, d in pairs(zombies.types) do if d.on_tick then d.on_tick = timed("  type " .. id, d.on_tick) end end
end)
wait_for(function() return bus.in_mission end, 8, "mission")
local ids, n = {}, 0
if MAP ~= "old" then step(function() zcore.maps.build(MAP) end) wait_for(function() return zcore.maps.live and zcore.maps.live.ready end, 90, "map") wait(1) step(function() zcore.maps.enter(1) end) end wait(2)
step(function() zc_quiet(true) zc_guns(false) god(true) zombies.natural = false for id, d in pairs(zombies.types) do local on = d.maps == nil for _, m in ipairs(d.maps or {}) do on = on or m == MAP end if on and (d.chance or 0) > 0 then ids[#ids+1] = id end end table.sort(ids)
  bus.every(.3, function() local c = 0 for _, r in ipairs(zombies.live) do if not r.dead then c = c + 1 end end if c < 25 then n = n % #ids + 1 local a = math.random() * 6.28 zombies.spawn(ids[n], zc_ahead(math.cos(a) * 700, math.sin(a) * 700), {level = 5, alone = c > 12}) end end)
  run_about(true, 9, 1) end)
wait(8)
step(function() spent, count, frames, all = {}, {}, 0, 0 end) wait(20)
step(function() local c = 0 for _, r in ipairs(zombies.live) do if not r.dead then c = c + 1 end end
  note("0 alive, frames, ms per frame", string.format("%d, %d, %.2f", c, frames, all / frames * 1000))
  local l = {} for k, v in pairs(spent) do l[#l+1] = {k, v} end table.sort(l, function(a, b) return a[2] > b[2] end)
  for i = 1, math.min(34, #l) do note(string.format("%02d %s", i, l[i][1]), string.format("%.3f ms per frame, %d calls, %.0f us each", l[i][2] / frames * 1000, count[l[i][1]], l[i][2] / count[l[i][1]] * 1e6)) end
  check(frames > 100, "measured", frames) local e = 0 for _ in pairs(bus.errors) do e = e + 1 end equal(e, 0, "no errors") end)
