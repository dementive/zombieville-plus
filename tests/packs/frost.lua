-- Run with --mode hidden --start mission --timeout 600   (null works too, without the pictures)
-- Mount Kill-a-man-jaro: build it, stand on it, every feature, every native, run about, go home, nothing left behind.
local maps, F, Z, L                                          -- L = the layout table in pack.lua: a new plan needs no new test
local function me() return player():K2_GetActorLocation() end
local function stand(c, r) player():K2_SetActorLocation(maps.at(c, r, 62), false, {}, true) end
local function count(kind) local n = 0 for _, r in ipairs(zcore.zombies.live) do if r.type == kind and not r.dead then n = n + 1 end end return n end
local function first(kind) for _, r in ipairs(zcore.zombies.live) do if r.type == kind and not r.dead then return r end end end
local function wipe() for _, z in ipairs(FindAllOf("ZombieCharacter") or {}) do if z.ZombieState == 2 then Z.kill({z = z}) end end end      -- zombies.clear() only turns them into normal ones
local function use(label) for _, s in ipairs(F.spots) do if s.label == label then s.use(s) return true end end end
local function herd(c, r, n, spread) for i = 1, n do local a = i * 6.28 / n Z.spawn("frost_test", {X = maps.at(c, r).X + math.cos(a) * spread, Y = maps.at(c, r).Y + math.sin(a) * spread, Z = 62}) end end
step(function()
  zc_load({"frost"}) maps, Z = zcore.maps, zcore.zombies
  check(not next(zcore.packs.failed), "the pack loads", zcore.packs.failed)
  Z.define("frost_test", {base = "Basic", chance = 0})
  kills = 0 zcore.bus.on("kill", function() kills = kills + 1 end)               -- real deaths, not what the pack believes
  god(true) zc_guns(false) zc_quiet(true)
  friction = player().CharacterMovement.GroundFriction
  maps.build("frost")
end)
wait_for(function() return maps.live and maps.live.ready end, 90, "the map is built")
step(function() maps.enter(1) end) wait(2)
local OPEN = {2.95, 10.4}                                     -- free snow on the left shore: natives are tried out here
local function plan(o) local d, q = maps.live.def, o:K2_GetActorLocation() return (q.Y - maps.origin.Y) / 500 + (d.w + 1) / 2, (d.h + 1) / 2 - (q.X - maps.origin.X) / 500 end
step(function()
  check(maps.here() == "frost", "standing on it", maps.here())
  F = zcore.packs.loaded.frost.inside L = F.L
  check(F and F.R.ready, "features are ready")
end)
-- the landing, the lake
step(function() local c, r = plan(player()) check(math.abs(c - L.shape.pad[1]) < .6 and math.abs(r - L.shape.pad[2]) < .6, "you land on the pad", c) stand(8.5, 10.4) end) wait(.6)
step(function() check(player().CharacterMovement.GroundFriction < 1, "the lake is slippery", player().CharacterMovement.GroundFriction) stand(9.5, 8.7) end) wait(.6)
step(function() check(player().CharacterMovement.GroundFriction == friction, "the island is not") stand(13.75, 11.2) end) wait(.6)
step(function() check(player().CharacterMovement.GroundFriction == friction, "the shore is not") end)
step(function() F.R.avalanche.due, F.R.plow.due, F.R.blizzard.due, F.R.lift.lost, F.R.lift.next = 1e9, 1e9, 1e9, 1e9, 1e9 end)      -- one thing at a time
-- the ice breaks under one man standing, he gets a bath and climbs out
step(function() F.R.ice.reset() stand(8.6, 10.6) t0 = bus.now end) wait_for(function() return F.R.ice.broken >= 1 end, 12, "the ice breaks under one man")
step(function() note("seconds_until_it_breaks", bus.now - t0) check(bus.now - t0 > 5, "but not at once", bus.now - t0) end) wait(.35)
step(function() check(F.R.ice.bathed == 1, "he falls in", F.R.ice.bathed) check(player():K2_GetActorLocation().Z < 30, "up to the neck", player():K2_GetActorLocation().Z) end) wait(1.6)
step(function() local l = player():K2_GetActorLocation() check(player().CharacterMovement.MovementMode == 1 and l.Z > 40, "and climbs out", l.Z) stand(9.5, 9.0) end)
wait_for(function() for _, s in ipairs(F.R.ice.spots) do if s.state == "open" then return false end end return true end, 16, "the hole freezes over")
-- somebody who keeps running stays dry
step(function() F.R.ice.reset() stand(8.0, 11.2) local w, i = {{7.0, 9.8}, {8.4, 9.6}, {8.8, 10.8}, {7.6, 11.3}}, 1 t0 = bus.now
  run = bus.on("tick", function() local c, r = plan(player()) local x, y = w[i][1] - c, w[i][2] - r local d = math.sqrt(x * x + y * y) if d < .35 then i = i % #w + 1 end player():AddMovementInput({X = -y / d, Y = x / d, Z = 0}, 1, true) end) end) wait(14)
step(function() run.off() note("running_14_seconds", {broken = F.R.ice.broken, bathed = F.R.ice.bathed}) check(F.R.ice.bathed == 0, "a runner stays dry", F.R.ice.bathed) end)
-- zombies fall in, their money comes up
step(function() wipe() F.R.ice.reset() stand(9.0, 8.7) herd(8.6, 10.7, 10, 120) k0 = kills end) wait(1.7) step(function() local q = maps.at(8.6, 10.6) check(F.R.ice.smash(q.X, q.Y, 205), "a hole") end) wait(1.3)
step(function() note("fell_in", {F.R.ice.caught, kills - k0, F.R.ice.floated or 0}) check(F.R.ice.caught >= 5 and kills - k0 == F.R.ice.caught, "zombies fall in and are gone", F.R.ice.caught) end) wait(1)
step(function() local n = 0 for _, a in ipairs(FindAllOf("BP_MoneyPickup_C") or {}) do if a.IsLive and a:K2_GetActorLocation().Z < -60 then n = n + 1 end end check(n == 0, "no money at the bottom of the lake", n) end)
-- the avalanche: down the whole run, zombies on it, a hole at its end
step(function() wipe() F.R.ice.reset() stand(2.4, 7.9) k0 = kills check(F.avalanche(), "the mountain moves") end) wait(3.4) step(function() herd(4.2, 6.1, 7, 110) end)
wait_for(function() return (F.R.avalanche.done or 0) >= 1 end, 12, "down to the lake") step(function() note("avalanche", {counted = F.R.avalanche.kills, died = kills - k0, broke = F.R.avalanche.broke}) check(kills - k0 >= 4, "it takes them along", kills - k0) check(F.R.avalanche.broke, "and breaks the ice") end)
-- the lift: up at the station, over the lake, off at the other end; back, and jump
local function stop(i) local s = F.R.lift.stops[i] player():K2_SetActorLocation({X = s.X, Y = s.Y, Z = 74}, false, {}, true) end
step(function() wipe() stop(1) end) wait(.6) step(function() check(use("SKI LIFT"), "a lift stop") end) wait_for(function() return F.ride() and not F.ride().wait end, 10, "in the chair") wait(4)
step(function() check(player():K2_GetActorLocation().Z > 250, "high above the lake", player():K2_GetActorLocation().Z) end) wait_for(function() return not F.ride() end, 30, "off at the end") wait(1.2)
step(function() local c, r = plan(player()) note("lift_ends_at", {c, r}) check(F.def.exact.shore(c * 500, r * 500) < -60 and player().CharacterMovement.MovementMode == 1, "on firm ground", {c, r}) stop(2) end) wait(.6)
step(function() F.board(F.R.lift.stops[2]) end) wait_for(function() return F.ride() and not F.ride().wait end, 10, "back again") wait(5) step(function() F.jump() end) wait(1.6)
step(function() check(player().CharacterMovement.MovementMode == 1, "a jump ends on the ground", player().CharacterMovement.MovementMode) end)
-- plow
step(function() wipe() F.R.ice.reset() stand(13.4, 14.0) end) wait(.6)
step(function() check(use("SNOW PLOW"), "the plow is there") k0 = kills end) wait(.4) step(function() herd(15.0, 15.0, 6, 90) end) wait(1.5) shot("plow")
wait_for(function() return F.R.plow.state == "rest" end, 25, "the plow is back in its place")
step(function() note("plow", {counted = F.R.plow.kills, died = kills - k0}) check(kills - k0 >= 3, "it clears the road", kills - k0) check(F.R.plow.kills == kills - k0, "and counts them right", F.R.plow.kills) end)
-- snow gun
step(function() wipe() stand(L.guns[1][1] + .6, L.guns[1][2] + 1.2) end) wait(.6) step(function() k0 = kills herd(L.guns[1][1] + .5, L.guns[1][2] - 1.0, 5, 90) end) wait(.8)
step(function() check(use("SNOW GUN"), "the snow gun is there") end) wait(2.5) shot("snowgun") wait(3)
step(function() note("snowgun", {counted = F.iced, died = kills - k0}) check(kills - k0 >= 1, "it freezes zombies solid", kills - k0) check((F.iced or 0) <= 5, "each only once", F.iced) end)
-- cocoa
step(function() local g = FindFirstOf("BP_MyGameInstance_Steam_C") cash = g.Money g.Money = 5000 player().CurrentHealth = 60 use("HOT COCOA") check(g.Money == 4750, "a cup is $250", g.Money) check(player().CurrentHealth >= 170, "and heals", player().CurrentHealth) g.Money = cash end)
-- lift
step(function() F.R.lift.next = 0 local a, b = L.lift.from, L.lift.to stand(a[1] + (b[1] - a[1]) * .56 + .1, a[2] + (b[2] - a[2]) * .56 + .1) end)
wait_for(function() return F.R.lift.drops >= 1 end, 25, "a passenger drops") wait_for(function() return count("frost_boney") >= 1 end, 6, "and gets up again") wait(1) shot("lift_drop")
-- blizzard
step(function() stand(9.8, 14.2) F.cup = 0 F.blizzard() end) wait_for(function() return F.R.blizzard.state == "storm" end, 8, "a blizzard after the warning") wait(7) shot("blizzard")
step(function() cold = F.cold check(cold > .5, "you get cold", cold) stand(L.fires[2][1], L.fires[2][2] + .5) end) wait(2) step(function() check(F.cold < cold, "a fire warms you", F.cold) end)
-- bonfire burns
step(function() wipe() stand(L.fires[2][1], L.fires[2][2] + .95) end) wait(.6) step(function() k0, b0 = kills, F.burned or 0 herd(L.fires[2][1], L.fires[2][2] - .95, 4, 60) end) wait_for(function() return (F.burned or 0) > b0 end, 12, "somebody walks into the fire") wait(.3) step(function() check(kills > k0, "and dies of it", kills - k0) end)
-- natives
for _, k in ipairs({"frost_snowman", "frost_skier", "frost_penguin", "frost_ginger", "frost_boney"}) do
  step(function() wipe() stand(OPEN[1], OPEN[2]) end) wait(.6)
  step(function() local r = Z.spawn(k, maps.at(OPEN[1], OPEN[2] - 1.4, 62)) check(r and r.creature, k .. " appears") end) wait(2.6) shot(k)
  step(function() if k == "frost_penguin" then check(count(k) >= 3, "penguins come as a family", count(k)) end local r = first(k) check(r, k .. " is alive") if r then Z.kill(r) check(r.dead, k .. " dies") end end) wait(.6)
end
step(function() wipe() note("errors_mid", zcore.bus.errors) end)
-- their tricks, not only their existence (closer than about 1500 units, or the game sends them home)
local function trick(kind, act, what)
  step(function() wipe() stand(OPEN[1], OPEN[2]) end) wait(.8)
  step(function() if spy then spy.off() end seen = {} rec = Z.spawn(kind, maps.at(OPEN[1], OPEN[2] - 2, 62)) spy = zcore.bus.on("tick", function() if rec and rec.data.act then seen[rec.data.act] = true end end) end)
  wait_for(function() return seen[act] end, 9, what)
end
trick("frost_snowman", "bald", "the snowman throws his head")
step(function() for i, p in ipairs(rec.creature.d.parts) do if p.name:sub(1, 4) == "head" then check(not rec.creature.parts[i].bVisible, "and walks on without it") headless = true end end check(headless, "his head has a name") end)
wait_for(function() return seen.grow and rec.data.act == nil or not rec.z:IsValid() or rec.dead end, 12, "and grows a new one")
step(function() for i, p in ipairs(rec.creature.d.parts) do if p.name:sub(1, 4) == "head" then check(rec.creature.parts[i].bVisible, "a head again") end end end)
 trick("frost_skier", "run", "the skier shoots down his line")
step(function() wipe() stand(OPEN[1], OPEN[2]) end) wait(.8)
step(function() rec = Z.spawn("frost_ginger", maps.at(OPEN[1], OPEN[2] - 1.6, 62)) limbs, shots = 0, {} end) wait(1.4)
step(function() gun = zcore.bus.every(.3, function() if rec.z:IsValid() and not rec.dead and rec.z.ZombieState == 2 then rec.z.ZcoreHealth = rec.z.ZcoreHealth - rec.health * .13 end limbs = math.max(limbs, rec.data.lost or 0) if #shots < 14 then shots[#shots+1] = string.format("%.0f%%/%d", 100 * (rec.dead and 0 or (rec.hp() or 0) / rec.health), rec.data.lost or 0) end end) end)
wait_for(function() return limbs >= 3 or rec.dead end, 15, "hits wear the gingerbread man down") wait(1)
step(function() gun.off() note("limbs_shot_off", limbs) note("health_and_limbs_per_shot", table.concat(shots, " ")) check(limbs == 3, "he loses both arms and a leg", limbs) wipe() end) wait(.6)
-- life: normal zombies, and the player walks every way there is: round the shore, back over the ice, round the island, the road
local WAYS = {{13.9,12.0},{14.7,9.2},{14.35,6.4},{13.6,4.0},{11.6,3.0},{9.6,3.35},{7.4,3.55},{5.4,3.4},{3.4,2.6},{3.4,4.4},{3.0,6.4},{3.0,8.6},{2.9,9.8},{2.45,10.9},{2.35,12.4},{3.4,13.5},{5.4,13.85},{8.4,13.95},{11.4,13.3},
  {11.8,11.9},{12.0,9.6},{11.7,7.2},{10.6,5.6},{8.6,5.7},{6.6,6.6},{6.4,8.8},{7.4,9.6},{9.6,10.0},{11.4,9.3},{11.9,7.4},{10.4,5.6},{8.2,6.0},{6.6,7.4},{6.0,9.6},{6.4,11.2},{8.0,11.6},{8.2,13.2},{8.6,14.6},{5.0,15.1},{2.2,14.7},{5.0,15.1},{9.0,15.3},{11.2,14.6},{13.6,14.6},{15.8,14.7},{15.3,13.2},{13.4,12.7}}
step(function()
  zc_quiet(false) stand(L.shape.pad[1], L.shape.pad[2]) F.R.blizzard.due = bus.now + 60 F.R.avalanche.due, F.R.plow.due, F.R.lift.lost, F.R.lift.next = bus.now + 12, bus.now + 25, 0, 0      -- everything at once
  local i, still, last, leg = 1, 0, bus.now, 0
  held, surrounded, longest, lost, seen, outside, hung, all, passed = {}, 0, 0, false, {}, {}, {}, 0, 0
  walk = bus.on("tick", function()
    local dt = bus.now - last last = bus.now
    local c, r = plan(player()) local x, y = WAYS[i][1] - c, WAYS[i][2] - r local d = math.max(.01, math.sqrt(x * x + y * y))
    local function on() if i == #WAYS then walked = true end i, still, leg = i % #WAYS + 1, 0, 0 end
    if d < .38 then passed = passed + 1 on() end
    player():AddMovementInput({X = -y / d, Y = x / d, Z = 0}, 1, true)
    local v, q = player():GetVelocity(), me() if q.Z < -30 or q.Z > 900 then lost = true end
    leg, still = leg + dt, v.X ^ 2 + v.Y ^ 2 < 1600 and still + dt or 0
    if still > 1.2 or leg > 12 then                           -- a crowd around you is no fault of the map: shoot a way out. Alone and not moving: that is one
      local near = {} for _, z in ipairs(FindAllOf("ZombieCharacter") or {}) do if z.ZombieState == 2 then local e = z:K2_GetActorLocation() if (e.X - q.X) ^ 2 + (e.Y - q.Y) ^ 2 < 260 ^ 2 then near[#near + 1] = z end end end
      if #near >= 3 then surrounded = surrounded + 1 for _, z in ipairs(near) do Z.kill({z = z}) end still, leg = 0, 0
      elseif still > 3 or leg > 12 then held[#held + 1] = {c, r, i} longest = math.max(longest, still) on() end
    end
  end)
  watch = bus.every(.5, function()
    local pc, pr = plan(player())
    for _, z in ipairs(FindAllOf("ZombieCharacter") or {}) do if z:IsValid() and (z.ZombieState == 1 or z.ZombieState == 2) then
      local a, c, r = z:GetAddress(), plan(z) local e = seen[a]
      if not e or bus.now - e.t > 2.5 then e = {c = c, r = r, n = 0, first = bus.now} seen[a] = e all = all + 1 end
      e.t = bus.now
      if not e.told and bus.now - e.first > .5 and F.def.exact.shore(c * 500, r * 500) > 25 then e.told = true outside[#outside + 1] = {c, r, z.ZombieState} end
      if z.ZombieState == 2 and (c - pc) ^ 2 + (r - pr) ^ 2 > .8 and (c - e.c) ^ 2 + (r - e.r) ^ 2 < .0036 then e.n = e.n + 1 if e.n == 10 then hung[#hung + 1] = {c, r} end else e.n = 0 end
      e.c, e.r = c, r
    end end
  end)
end)
for _ = 1, 5 do wait(10) end shot("fight") wait_for(function() return walked end, 120, "every way walked")
-- the lowest edge: here the square tiles reach far beyond the wall. Stand there and let them come
step(function() walk.off() stand(10.4, 15.3) n0 = all end) wait(15) step(function() note("came_at_the_low_edge", all - n0) end)
step(function() walk.off() watch.off() note("points_reached", {passed, #WAYS}) note("held_up_at", held) note("times_surrounded", surrounded) note("zombies", all) note("life", {broken = F.R.ice.broken, fell_in = F.R.ice.caught, bathed = F.R.ice.bathed, avalanches = F.R.avalanche.done, plow_runs = F.R.plow.runs, lost_things = F.R.lift.fell, snowmen = F.woken}) note("brought_inside", F.fetched or 0) note("beyond_the_wall", outside) note("hanging", hung)
  watch = nil check(not lost, "nobody falls off the mountain") check(#held == 0, "the player is never stuck", #held) check(all > 10, "zombies come", all) check(#outside == 0, "nobody stays beyond the wall", #outside) check(#hung <= 2, "zombies do not hang", #hung) end)
-- home
step(function() maps.clear() player():K2_SetActorLocation({X = 7000, Y = -7900, Z = 90}, false, {}, true) end) wait(1.5)
step(function() check(maps.here() == "old", "left the mountain", maps.here()) check(not F.R.ready, "the features stopped") check(#F.spots == 0, "no E signs left", #F.spots) check(player().CharacterMovement.GroundFriction == friction, "normal feet", player().CharacterMovement.GroundFriction)
  check(not player().firingLocked, "the gun works") note("errors", zcore.bus.errors) check(not next(zcore.bus.errors), "no errors") end)
