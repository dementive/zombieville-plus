-- Area 52, step A: a minute of running about in the bare shape with zombies: does anybody get stuck on the sandbags, the scar, the tents? Then the truck.
--   python tools/ztest.py run tests/packs/area52_run.lua --mode hidden --start mission --timeout 300
local maps, F, S, gear
local function put(q, z) player():K2_SetActorLocation({X = q.X, Y = q.Y, Z = z or 75}, false, {}, true) end
local function plan_at(l) return math.floor((l[2] - S.o.Y) / 50 + .5) / 10 + 1, 1 - math.floor((l[1] - S.o.X) / 50 + .5) / 10 end
local function dist(a, b) return math.sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2) end
step(function() local l = zc_load({"area52"}) check(next(l.failed) == nil, "pack loads") maps, F, gear = zcore.maps, zcore.area52, zcore.gear end)
wait_for(function() return bus.in_mission end, 8, "mission")
step(function() zc_quiet(true) hud(false) maps.build("area52") end)
wait_for(function() return maps.live and maps.live.ready end, 60, "map")
step(function() S = F.state maps.enter(1) god(true) end) wait(2)
step(function() hud(false) end) shot("arrival")
-- the sandbags: walk straight against them from the inside
step(function() put(maps.at(5.67, 3.7)) walk = LoopInGameThreadAfterFrames(1, function() player():AddMovementInput({X = 1, Y = 0, Z = 0}, 1, true) end) end) wait(2.5)
step(function() CancelDelayedAction(walk) local l = player():K2_GetActorLocation() local _, r = plan_at({l.X, l.Y}) note("came to row", r) check(r < 2.95 and r > 1.2 and F.inside(l), "you hop over the sandbags, and the rim stops you", r) check((F.count.hop or 0) >= 1, "with a hop", F.count.hop) end)
-- first alone: 40 seconds, so that only the map itself can hold you
step(function() put(maps.at(7.2, 11.5)) alone = {} run_about(true, 11, 1) watch = bus.every(1, function() local l = player():K2_GetActorLocation() alone[#alone+1] = {l.X, l.Y} end) end) wait(40)
step(function() run_about(false) watch.off() local still, where = 0, {} for i = 3, #alone do if dist(alone[i], alone[i-2]) < 60 then still = still + 1 where[#where+1] = {plan_at(alone[i])} end end
  note("alone, stood still at", where) check(still <= 2, "alone nothing on the map holds you", still .. " of " .. #alone) local w = {} for i = 1, #alone, 2 do local c, r = plan_at(alone[i]) w[#w+1] = c .. "/" .. r end note("the way (column/row)", table.concat(w, " ")) end)
-- a minute with zombies. Every second: where is everybody?
step(function() put(maps.at(7.2, 11.5)) zc_quiet(false) trail, log, outside, over = {}, {}, {}, {} run_about(true, 9, 1)
  watch = bus.every(1, function()
    local l = player():K2_GetActorLocation() trail[#trail+1] = {l.X, l.Y, close = #gear.near({X = l.X, Y = l.Y, Z = l.Z}, 230)}
    if not F.inside(l) then outside[#outside+1] = {plan_at({l.X, l.Y})} end
    for _, e in ipairs(gear.crowd()) do if e.z.ZombieState == 2 and not (e.rec and e.rec.data and e.rec.data.asleep) then
      local o = over[e.a] if not F.inside({X = e.x, Y = e.y}) then over[e.a] = o or {n = 0} over[e.a].n = over[e.a].n + 1 over[e.a].at = {plan_at({e.x, e.y})} elseif o then o.came_in = true end
      local t = log[e.a] or {} log[e.a] = t t[#t+1] = {e.x, e.y, bus.now, math.sqrt((l.X - e.x) ^ 2 + (l.Y - e.y) ^ 2)} end end end) end)
for i = 1, 6 do wait(10) shot("run_" .. i) end
step(function() run_about(false) watch.off()
  local still, where = 0, {} for i = 4, #trail do if dist(trail[i], trail[i-3]) < 60 then still = still + 1 local c, r = plan_at(trail[i]) where[#where+1] = c .. "/" .. r .. " with " .. trail[i].close .. " zombies at arm's length" if trail[i].close < 3 then map_holds = (map_holds or 0) + 1 end end end
  check((map_holds or 0) <= 1, "never held where nobody holds you", map_holds or 0) note("player stood still at (column, row)", where) note("held by a crowd (seconds)", still) check(#outside == 0, "stays inside the rim", #outside) note("outside at", outside)
  local locked = 0 for _, o in pairs(over) do if o.n > 12 and not o.came_in then locked = locked + 1 end end check(locked == 0, "nobody is locked out behind the rim", locked)
  local n, held, spots, beyond = 0, 0, {}, 0                                         -- a zombie hangs when it stays on one spot for 4 seconds although you are far away
  for _, t in pairs(log) do n = n + 1 local h = false
    for i = 5, #t do if t[i][3] - t[i-4][3] < 4.6 and dist(t[i], t[i-4]) < 50 and t[i][4] > 320 then h = t[i] end end
    if h then held = held + 1 spots[#spots+1] = {plan_at(h)} end
    if not F.inside({X = t[#t][1], Y = t[#t][2]}) then beyond = beyond + 1 end
  end
  note("zombies seen", n) note("hung at", spots) note("zombies outside the rim at the end", beyond) check(n > 20, "zombies come", n) check(held <= n * .08, "hardly anybody hangs", held .. " of " .. n) note("counts", F.count) local l = {} for _, o in pairs(over) do l[#l+1] = o.at[1] .. "/" .. o.at[2] .. " " .. o.n .. " s" .. (o.came_in and " came in" or "") end note("climbed out beyond the rim", table.concat(l, ", ")) note("fps", fps and fps() or "?") end)
step(function() local e = {} for k, v in pairs(bus.errors) do e[#e+1] = k .. " x" .. v end equal(#e, 0, "no errors: " .. table.concat(e, " | ")) end)
