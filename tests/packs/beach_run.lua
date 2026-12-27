-- Dead Beach, step A (the bare shape): does the ground carry everybody, does every way through the bay work, does anybody get stuck?
--   python tools/ztest.py run beach_run --mode hidden --start mission --timeout 420
local maps, S, P, walk, watch, trail, log, goal, mobbed
local function me() return player():K2_GetActorLocation() end
local function put(c, r) local p = S.at(c, r, 75) player():K2_SetActorLocation(p, false, {}, true) end
local function where(x, y) local c, r = S.tile(x, y) return {math.floor(c * 10 + .5) / 10, math.floor(r * 10 + .5) / 10} end
local function dist(a, b) return math.sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2) end
step(function() local l = zc_load({"beach"}) check(next(l.failed) == nil, "pack loads", next(l.failed) and select(2, next(l.failed))) maps, S = zcore.maps, zcore.beach P = S.plan end)
wait_for(function() return bus.in_mission end, 8, "mission")
step(function() zc_quiet(true) zc_guns(false) hud(false) maps.build("beach") end)
wait_for(function() return maps.live and maps.live.ready and S.ready end, 90, "map")
step(function() maps.enter(1) god(true) S.natives.raid = bus.now + 9999 S.sea.auto = false S.bite.ship.state, S.bite.ship.t = "rest", -999 end) wait(2)
step(function() hud(false) check(me().Z > 40 and me().Z < 90, "the sand carries you", me().Z) end) shot("arrival")
-- every way through the bay, on foot
local ways = {
  {"left cape to the island over the left sandbar", {4.6, 4.7}, {{5.6, 6.6}, {7.0, 7.4}, {7.7, 8.3}}},
  {"middle sandbar", {9.4, 3.2}, {{9.6, 4.7}, {9.65, 5.8}, {9.4, 7.3}}},
  {"right sandbar", {13.2, 5.8}, {{12.6, 7.1}, {11.3, 7.75}, {10.3, 8.3}}},
  {"around the island", {9.4, 7.35}, {{10.35, 8.3}, {10.3, 9.6}, {9.0, 10.35}, {7.7, 9.7}, {7.5, 8.6}, {8.3, 7.5}}},
  {"along the boardwalk", {2.25, 5.1}, {{3.0, 3.9}, {5.4, 2.0}, {9.0, 2.4}, {12.6, 2.0}, {15.2, 3.9}, {16.5, 5.8}}},
  {"between the halves of the ship", {3.4, 6.6}, {{2.5, 7.7}, {1.5, 8.7}}},
  {"out of the deep water", {6.6, 5.9}, {{6.2, 4.4}, {6.2, 3.4}}},
  {"off the end of the broken pier and back to land", {3.6, 6.5}, {{4.5, 7.4}, {5.3, 8.2}, {5.6, 7.0}}},
}
for _, w in ipairs(ways) do local i, t0
  step(function() put(w[2][1], w[2][2]) i, t0 = 1, bus.now goal = w[3][1]
    walk = LoopInGameThreadAfterFrames(1, function() if not goal then return end local a, b = me(), S.at(goal[1], goal[2]) local x, y = b.X - a.X, b.Y - a.Y
      if x * x + y * y < 90 * 90 then i = i + 1 goal = w[3][i] else player():AddMovementInput({X = x, Y = y, Z = 0}, 1, true) end end) end)
  wait_for(function() return goal == nil end, 24, w[1])
  step(function() CancelDelayedAction(walk) if goal then local l = me() note("stuck: " .. w[1], {where(l.X, l.Y), l.Z, goal}) end end)
end
-- a minute with zombies; every second: where is everybody?
step(function() S.sea.auto = true S.sea.left = 12 S.bite.ship.t = 99 S.toys.dj.state, S.toys.dj.t = "tired", -999 put(11, 2.9) zc_quiet(false) trail, log = {}, {} run_about(true, 14, 1)
  watch = bus.every(1, function()
    local l = me() trail[#trail+1] = {l.X, l.Y, l.Z}
    -- the tester has no gun and cannot die, so a crowd can hold it for ever: whoever stands still in a crowd is "mobbed", not stuck, and shoots its way out as a player would
    local close = {} for _, z in ipairs(S.zombies()) do if (z.X - l.X) ^ 2 + (z.Y - l.Y) ^ 2 < 260 * 260 then close[#close+1] = z end end
    local n = #trail if n > 3 and dist(trail[n], trail[n-3]) < 60 and #close >= 3 then trail[n].mob = true mobbed = (mobbed or 0) + 1 for _, z in ipairs(close) do S.kill(z, "normal") end end
    for _, z in ipairs(S.zombies()) do if z.a.ZombieState == 2 then local k = z.a:GetAddress() local t = log[k] or {} log[k] = t t[#t+1] = {z.X, z.Y, bus.now, math.sqrt((l.X - z.X) ^ 2 + (l.Y - z.Y) ^ 2), z.Z} end end end) end)
for i = 1, 6 do wait(10) shot("run_" .. i) end
step(function() run_about(false) watch.off()
  local still, spots, low = 0, {}, 999 for i = 1, #trail do low = math.min(low, trail[i][3]) if i > 3 and dist(trail[i], trail[i-3]) < 60 and not trail[i].mob then still = still + 1 spots[#spots+1] = where(trail[i][1], trail[i][2]) end end
  note("you stood still at", spots) check(still <= 6, "you are never stuck for long", still .. " of " .. #trail) check(low > -100, "nobody falls through the ground", low)
  note("seconds held by a crowd", mobbed or 0) local n, held, hung, out, sunk = 0, 0, {}, {}, 0
  for _, t in pairs(log) do n = n + 1 local h
    for i = 5, #t do if t[i][3] - t[i-4][3] < 4.6 and dist(t[i], t[i-4]) < 50 and t[i][4] > 320 then h = t[i] end if t[i][5] < -110 then sunk = sunk + 1 end end
    local c, q = S.tile(t[#t][1], t[#t][2]) if q < 8 and math.sqrt((c - 9) ^ 2 + (q - 9.4) ^ 2) > 9.5 or q > 13.4 then out[#out+1] = where(t[#t][1], t[#t][2]) end
    if h then held = held + 1 hung[#hung+1] = where(h[1], h[2]) end
  end
  note("zombies seen", n) note("hung at", hung) note("outside the walls", out) check(#out == 0, "nobody climbs out behind the walls", #out) check(n > 15, "zombies come", n) check(held <= n * .08, "hardly anybody hangs", held .. " of " .. n) check(sunk == 0, "no zombie falls through the ground", sunk) note("fps", fps and fps() or "?") end)
step(function() local e = {} for k, v in pairs(bus.errors) do e[#e+1] = k .. " x" .. v end check(#e == 0, "no errors", table.concat(e, " | ")) end)
