-- Clips of the big moments of Area 52 on the finished map, normal camera. python tools/ztest.py run tests/packs/area52_show1.lua --mode hidden --start mission --timeout 420
local maps, F, S, gear
local function put(q, z) player():K2_SetActorLocation({X = q.X, Y = q.Y, Z = z or 75}, false, {}, true) end
local function some(n, at, r) for i = 1, n do local a = i / n * 2 * math.pi local z = free_zombie(UEHelpers.GetGameModeBase()[(i % 5 == 0 and "Fast" or i % 7 == 0 and "Slow" or "Basic") .. "Zombies"]) if z then z:Spawn({X = at.X + math.cos(a) * r * (.5 + .5 * (i % 3) / 2), Y = at.Y + math.sin(a) * r * (.5 + .5 * (i % 3) / 2), Z = 60}, player(), 1.0, 3, false) end end end
local function calm(v) for _, e in ipairs(gear.crowd()) do e.z.CharacterMovement.MaxWalkSpeed = v end end
local function run(x, y, s) local go = LoopInGameThreadAfterFrames(1, function() player():AddMovementInput({X = x, Y = y, Z = 0}, 1, true) end) bus.after(s, function() CancelDelayedAction(go) end) end
local function film(n, s) if T.mode == "null" then wait(s) else clip(n, s) end end
step(function() local l = zc_load({"area52"}) for k, v in pairs(l.failed) do check(false, "pack " .. k, v) end maps, F, gear = zcore.maps, zcore.area52, zcore.gear end)
wait_for(function() return bus.in_mission end, 8, "mission")
step(function() F.auto = false zc_quiet(true) zc_guns(false) god(true) maps.build("area52") end)
wait_for(function() return maps.live and maps.live.ready end, 90, "map built")
step(function() S = F.state maps.enter(1) hud(true) end) wait(2.5)
-- the visitor, in the quiet corner between hangar and diner
step(function() local a = maps.at(15.3, 7.6) put({X = a.X + 400, Y = a.Y + 130}) some(12, a, 220) end) wait(1.3)
step(function() calm(50) local a = maps.at(15.3, 7.6) F.call("visitor", {X = a.X, Y = a.Y}) end) wait(.6) film("visitor", 6.5) step(function() local t = S.ufo.to if t then put({X = t.X + 380, Y = t.Y - 200}) end end) wait(.2) film("visitor_back", 3.5)
wait_for(function() return S.ufo.mode == "gone" end, 20, "gone") step(function() zc_quiet(true) end) wait(1)
step(function() local a = maps.at(15.3, 7.6) put(a) F.call("visitor", {X = a.X, Y = a.Y}) end) wait(2.2) film("ride", 5) wait_for(function() return S.ufo.mode == "gone" end, 20, "gone") step(function() check((F.count.ridden or 0) >= 1, "you get a ride", F.count.ridden) zc_quiet(true) end)
-- the red button
step(function() local a = maps.at(6.6, 2.35) put({X = S.missile.at.X, Y = S.missile.at.Y - 170}) some(14, a, 200) end) wait(.8)
step(function() calm(25) run(0, 1, .4) end) film("missile", 8.5) step(function() check(S.missile.mode ~= "ready", "the button works", S.missile.mode) zc_quiet(true) end) wait(1)
-- the truck: off the end of the road, under the flying junk, into the crater
step(function() put(maps.at(9.75, 9.85)) some(12, maps.at(8.3, 10.9), 210) some(5, maps.at(13.6, 11.3), 160) end) wait(1.2) step(function() calm(30) F.call("truck") end) wait(1.5) film("truck", 7) step(function() zc_quiet(true) end) wait(2)
-- a searchlight finds you and follows
step(function() S.calm = 0 local s = S.lights[2] put({X = s.px, Y = s.py}) end) wait(.4) step(function() run(-.35, 1, 1.6) bus.after(2, function() run(.8, -.6, 2) end) end) film("searchlight", 5)
step(function() local n = 0 for _, s in ipairs(S.lights) do if s.mode == "lock" then n = n + 1 end end note("lights that hold you", n) S.calm = 99 end)
-- the hop over the sandbags
step(function() put(maps.at(3.7, 5.2)) some(9, maps.at(4.5, 6.0), 160) end) wait(1.4) step(function() run(.8, -.12, 5) end) film("hop", 4) step(function() check((F.count.hop or 0) > 0, "hopped", F.count.hop) zc_quiet(true) end)
step(function() local e = {} for k, v in pairs(bus.errors) do e[#e+1] = k .. " x" .. v end equal(#e, 0, "no errors: " .. table.concat(e, " | ")) end)
