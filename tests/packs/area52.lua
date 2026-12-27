-- Area 52, its whole life: chosen on the board, landed, 60 seconds of running, a crate, every feature, every native, home again, nothing left.
--   python tools/ztest.py run tests/packs/area52.lua --mode null --start town --timeout 420
local maps, F, S, walk, crate, danger, gear
local function put(q, z) player():K2_SetActorLocation({X = q.X, Y = q.Y, Z = z or 75}, false, {}, true) end
local function game() return UEHelpers.GetGameModeBase() end
local function plain(kind, at) local z = free_zombie(game()[kind .. "Zombies"]) if z then z:Spawn({X = at.X, Y = at.Y, Z = 60}, player(), 1.0, 5, false) end return z end
local function some(n, at, r) local l = {} for i = 1, n do local a = i / n * 2 * math.pi l[#l+1] = plain(i % 4 == 0 and "Fast" or "Basic", {X = at.X + math.cos(a) * r, Y = at.Y + math.sin(a) * r}) end return l end
local function alive() local n = 0 for _, z in ipairs(FindAllOf("ZombieCharacter") or {}) do if z.ZombieState == 1 or z.ZombieState == 2 then n = n + 1 end end return n end
local function near_rim(l) for _, d in ipairs{{70, 0}, {-70, 0}, {0, 70}, {0, -70}} do if F.inside({X = l.X + d[1], Y = l.Y + d[2]}) then return true end end end
local function count(what) return F.count[what] or 0 end
step(function() local l = zc_load({"area52"}) for k, v in pairs(l.failed) do check(false, "pack " .. k, v) end maps, F, danger, gear = zcore.maps, zcore.area52, zcore.danger, zcore.gear end)
wait_for(function() return zcore.bus.in_town end, 15, "in town")
step(function() maps.choose("area52") end)
wait_for(function() return maps.live and maps.live.ready end, 60, "map built")
step(deploy) wait_for(mission_ready, 60, "mission started")
step(function() S = F.state check(maps.here() == "area52", "landed in Area 52", maps.here()) god(true) zc_guns(false) check(F.inside(player():K2_GetActorLocation()), "on the playground") check(#game().CrateArray >= 10, "crates", #game().CrateArray) end)
-- 60 seconds of running about, everything switched on
step(function() trail, low, most = {}, 999, 0 run_about(true, 9, 1) t0 = bus.now watch = bus.every(1, function() local l = player():K2_GetActorLocation() trail[#trail+1] = {l.X, l.Y, #gear.near({X = l.X, Y = l.Y, Z = l.Z}, 230)} low, most = math.min(low, l.Z), math.max(most, #gear.crowd()) if (not F.inside(l) and not F.inside(l, -1) and not near_rim(l)) then out_of_map = (out_of_map or 0) + 1 end end) end)
wait(60)
step(function() run_about(false) watch.off()
  local still, crowd, where = 0, 0, {} for i = 4, #trail do local a, b = trail[i], trail[i-3] if (a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2 < 60 ^ 2 then if b[3] < 3 then still = still + 1 else crowd = crowd + 1 end where[#where+1] = {math.floor((a[2] - S.o.Y) / 50) / 10 + 1, 1 - math.floor((a[1] - S.o.X) / 50) / 10} end end
  note("stood still at (column, row)", where) note("held by a crowd (seconds; the original map does that too: 100 of 120 in one of three runs)", crowd) check(still <= 3, "never stuck where no crowd holds you", still .. " of " .. #trail) check(low > 0, "nobody falls off", low) check(not out_of_map, "nobody runs off the map", out_of_map)
  check(most > 6, "zombies come", most) note("counts after a minute", F.count) check(count("visitor") >= 1, "the visitor came by itself") check(count("crop") >= 1, "the crop circle hummed by itself")
  local still_z, seen = 0, 0 for _, e in ipairs(gear.crowd()) do seen = seen + 1 end note("zombies", seen) end)
-- do they get stuck? everybody has 6 seconds to come closer
step(function() put(maps.at(8.6, 11.3)) dist = {} for _, e in ipairs(gear.crowd()) do dist[e.a] = {e.x, e.y} end end) wait(6)
step(function() local stuck, n, where = 0, 0, {} local p = player():K2_GetActorLocation() for _, e in ipairs(gear.crowd()) do local o = dist[e.a] if o and not (e.rec and e.rec.data.asleep) then n = n + 1 if (o[1] - e.x) ^ 2 + (o[2] - e.y) ^ 2 < 80 ^ 2 and (p.X - e.x) ^ 2 + (p.Y - e.y) ^ 2 > 400 ^ 2 then stuck = stuck + 1 where[#where+1] = {math.floor(e.x - S.o.X), math.floor(e.y - S.o.Y)} end end end check(stuck <= 1, "zombies find their way", stuck .. " of " .. n) note("stuck at", where) end)
-- a crate
step(function() F.auto = false zc_quiet(true) local c = game().CrateArray[1] for i = 1, 12 do if not game().CrateArray[i].IsEmpty then c = game().CrateArray[i] break end end
  local s, l = c.TriggerSphere:K2_GetComponentLocation(), c:K2_GetActorLocation() put({X = l.X + (s.X - l.X) * 6, Y = l.Y + (s.Y - l.Y) * 6}, l.Z + 60)
  walk = LoopInGameThreadAfterFrames(1, function() local a = player():K2_GetActorLocation() player():AddMovementInput({X = l.X - a.X, Y = l.Y - a.Y, Z = 0}, 1, true) end) crate = c end)
wait_for(function() return crate.IsEmpty end, 8, "a crate opens") step(function() CancelDelayedAction(walk) end)
wait_for(function() return S.ufo.mode == "gone" and not S.truck and S.crop.mode == "rest" end, 20, "everything calmed down")
-- the searchlight
step(function() equal(#S.lights, 4, "four searchlights") light = S.lights[3] S.calm = 0 some(4, {X = light.px, Y = light.py}, 120) put({X = light.px, Y = light.py}) end)
wait_for(function() S.calm = math.min(S.calm, 0) if not S.locked then put({X = light.px, Y = light.py}) end return S.locked end, 6, "a searchlight locks on")
wait_for(function() if S.locked then S.locked.t = 0 end return next(S.fast) ~= nil end, 6, "zombies step into the light")
step(function() local n = 0 for _ in pairs(S.fast) do n = n + 1 end check(n > 0, "zombies in the light are faster", n) local cash = zcore.money.get() for _, z in pairs(S.fast) do zombies.kill({z = z}) end lit = cash end)
wait(.5) step(function() check(count("lit_kill") > 0, "a kill in the light pays", count("lit_kill")) check(zcore.money.get() > lit, "money came") zc_quiet(true) end)
-- the truck
step(function() F.count.truck_kill, F.count.truck_player = 0, 0 local a = maps.at(14, 11.32) put(maps.at(12.6, 9.4)) for i = -3, 3 do plain("Basic", {X = a.X, Y = a.Y + i * 110}) end check(F.call("truck"), "the truck starts") end) wait(1)
step(function() for _, e in ipairs(gear.crowd()) do e.z.CharacterMovement.MaxWalkSpeed = 1 end end)
wait_for(function() return not S.truck end, 14, "the truck has landed") step(function() check(count("truck_kill") >= 3, "it ran zombies over", count("truck_kill")) zc_quiet(true) end)
step(function() god(false) player().CurrentHealth = player().MaxHealth local a = maps.at(14.5, 11.32) put(a) hp = player().CurrentHealth F.count.truck_player = 0 F.call("truck") keep = bus.every(0, function() if S.truck and count("truck_player") == 0 then put(maps.at(14.5, 11.32), 62) end end) end)
wait_for(function() return count("truck_player") > 0 or not S.truck end, 14, "the truck passed the player") step(function() keep.off() check(count("truck_player") == 1, "it hits people too") end) wait(.3)
step(function() check(player().CurrentHealth < hp and not player().IsDead, "that hurt, but did not kill", hp .. " -> " .. player().CurrentHealth) god(true) end) wait(2)
-- the missile
step(function() if S.missile.mode ~= "ready" then S.missile.t = 1e3 end end) wait_for(function() if S.missile.mode == "empty" then S.missile.t = 1e3 end return S.missile.mode == "ready" end, 12, "a missile is ready (the player may have stepped on it before)")
step(function() put(maps.at(5.4, 3.6)) crowd = maps.at(5.6, 4.7) some(12, crowd, 150) end) wait(1.2)
step(function() for _, e in ipairs(gear.crowd()) do e.z.CharacterMovement.MaxWalkSpeed = 20 end put(S.missile.at, 95) end)
wait_for(function() return S.missile.mode == "up" end, 3, "the button works") step(function() put(maps.at(5.3, 2.3)) end) -- not too far away: the game takes away zombies beyond ZombieDespawnRange
wait_for(function() return S.missile.mode == "empty" end, 14, "the missile came down") step(function() check(count("missile_kill") >= 6, "on the crowd", count("missile_kill")) check(not F.call("missile"), "one missile at a time") S.missile.t = 1e3 zc_quiet(true) end)
wait_for(function() return S.missile.mode == "ready" end, 4, "a new missile is loaded")
-- the puddles
step(function() F.count.puddle_pop = 0 local p = F.puddles[1] put({X = p.x - 500, Y = p.y - 400}) big = plain("Basic", {X = p.x, Y = p.y}) size0 = big:GetActorScale3D().X end) wait_for(function() return big.ZombieState == 2 end, 6, "it climbs out") step(function() big.CharacterMovement.MaxWalkSpeed = 1 end)
-- the puddles lie under the flying junk: whoever gets knocked off is put back
wait_for(function() local p = F.puddles[1] if big.ZombieState == 2 and big:GetActorScale3D().X <= size0 * 1.02 then big:K2_SetActorLocation({X = p.x, Y = p.y, Z = 60}, false, {}, true) end return big:GetActorScale3D().X > size0 * 1.1 end, 9, "it grows") step(function() check(big:GetActorScale3D().X > size0 * 1.1, "it swells up", big:GetActorScale3D().X) end) wait_for(function() return count("puddle_pop") > 0 end, 6, "and pops") wait(.3) step(function() near(big:GetActorScale3D().X, size0, .02, "normal size for its next life") zc_quiet(true) end)
-- the crop circle
step(function() put({X = S.crop.at.X - 700, Y = S.crop.at.Y - 100}) shorts = some(6, S.crop.at, 220) end) wait(1) step(function() for _, e in ipairs(gear.crowd()) do e.z.CharacterMovement.MaxWalkSpeed = 15 end end) wait_for(function() return F.call("crop") end, 6, "the circle is free") wait_for(function() return count("shrunk") > 0 end, 6, "it shrinks them") wait(1)
step(function() check(count("shrunk") >= 4, "most of them", count("shrunk")) for _, z in ipairs(shorts) do if z.ZombieState == 2 and z:GetActorScale3D().X < .5 then local l = z:K2_GetActorLocation() put(l) break end end end) wait_for(function() return count("stomp") > 0 end, 3, "and you step on one") wait(14)
step(function() for i, z in ipairs(shorts) do near(z:GetActorScale3D().X, 1, .3, "normal size again " .. i) end zc_quiet(true) end)
-- where it drops its load: always a real place, wherever you stand (it once was a number, and that switched the whole map off)
step(function() local bad = 0 for c = 1, 17 do for r = 1, 14 do for _ = 1, 3 do local q = F.drop_place(maps.at(c, r)) if type(q) ~= "table" or not F.inside(q) then bad = bad + 1 end end end end check(bad == 0, "the visitor always finds a place", bad) end)
-- the visitor
step(function() local a = maps.at(9.9, 10.5) put({X = a.X, Y = a.Y}) some(8, a, 200) end) wait(1) step(function() for _, e in ipairs(gear.crowd()) do e.z.CharacterMovement.MaxWalkSpeed = 20 end old, rode = player():K2_GetActorLocation(), count("ridden") F.call("visitor", {X = old.X, Y = old.Y}) end)
wait_for(function() return S.ufo.mode == "carry" end, 12, "it beamed them up") step(function() check(count("abducted") >= 5, "zombies are gone", count("abducted")) check(count("ridden") == rode + 1, "the player had a ride", count("ridden")) local l = player():K2_GetActorLocation() check((l.X - old.X) ^ 2 + (l.Y - old.Y) ^ 2 > 500 ^ 2, "and is somewhere else") check(F.inside(l), "on the map") end)
wait_for(function() return S.ufo.mode == "gone" end, 14, "it leaves") step(function() check(count("changed") >= 3, "strange things came back", count("changed")) zc_quiet(true) end) wait(.5)
-- the natives
step(function() put(maps.at(6.9, 10.4)) for i, n in ipairs({"jockey", "grey", "cow", "coyote", "hazmat", "tinfoil"}) do local r = zombies.spawn("area52_" .. n, maps.at(5.5 + i * .6, 11.1 + (i % 2) * .3, 50)) check(r, n .. " is there") end end) wait(6)
step(function() local n = 0 for _, r in ipairs(zombies.live) do n = n + 1 zombies.kill(r) end check(n >= 5, "all alive after 6 seconds", n) end) wait(1.5)
step(function() local grey = false for _, r in ipairs(zombies.live) do if r.type == "area52_grey" then grey = r end end check(grey, "the grey got off his zombie") if grey then local at = grey.pos() plain("Basic", {X = at.X + 40, Y = at.Y}) grey.z.CharacterMovement.MaxWalkSpeed = 1 end end)
wait_for(function() for _, r in ipairs(zombies.live) do if r.type == "area52_jockey" then return true end end end, 8, "and found a new one") step(function() zc_quiet(true) end) wait(.3)
step(function() note("despawn range", game().ZombieDespawnRange) put(maps.at(9.9, 12.0)) local n = F.plant(4) check(n >= 2, "cacti planted out of sight", n) end) wait(2.5)
step(function() local left = 0 for _, r in ipairs(zombies.live) do if r.type == "area52_cactus" then left = left + 1 end end check(left >= 2, "and they stay", left) sleeper = nil for _, r in ipairs(zombies.live) do if r.type == "area52_cactus" then sleeper = r end end check(sleeper and sleeper.data.asleep, "one is asleep") at0 = sleeper.pos() end) wait(1.5)
step(function() local l = sleeper.pos() check(math.abs(l.X - at0.X) + math.abs(l.Y - at0.Y) < 15, "it does not move") put({X = l.X + 220, Y = l.Y + 60}) end) wait(2.6)
step(function() check(not sleeper.data.asleep, "it wakes up") local l = sleeper.pos() check(math.abs(l.X - at0.X) + math.abs(l.Y - at0.Y) > 20, "and comes", math.abs(l.X - at0.X) + math.abs(l.Y - at0.Y)) end)
-- the hazmat blows himself up: the body goes, the goo stays
step(function() zc_quiet(true) local l = player():K2_GetActorLocation() suit = zombies.spawn("area52_hazmat", {X = l.X + 420, Y = l.Y, Z = 60}) end)
wait_for(function() if suit.z.ZombieState ~= 3 then suit_at = suit.pos() end return suit.z.ZombieState == 3 end, 10, "the hazmat goes off") wait(1.2) step(function() check(suit.creature.dying and suit.creature.gone, "his body goes with him") local goo = false for _, p in ipairs(F.puddles) do if p.till and (p.x - suit_at.X) ^ 2 + (p.y - suit_at.Y) ^ 2 < 300 ^ 2 then goo = true end end check(goo, "his goo stays") end)
-- home, and nothing stays behind
step(function() zc_quiet(false) god(false) player().CurrentHealth = 1 end) wait_for(function() if not player().IsDead then player().CurrentHealth = 1 end return player().IsDead end, 60, "died")
wait_for(function() return zcore.bus.in_town and town_ready() end, 60, "home again") wait(1)
step(function() maps.choose(nil) check(not maps.live, "the map is gone") check(not maps.on_map, "normal light again") local odd = 0 for _, z in ipairs(FindAllOf("ZombieCharacter") or {}) do local s = z:GetActorScale3D().X if math.abs(z.CustomTimeDilation - 1.45) < .01 or s > 1.5 then odd = odd + 1 end end equal(odd, 0, "no zombie keeps a trick") equal(gear.count().held, 0, "nobody held") end) wait(1)
step(function() equal(#danger.live, 0, "no warnings left") local e = {} for k, v in pairs(bus.errors) do e[#e+1] = k .. " x" .. v end equal(#e, 0, "no errors: " .. table.concat(e, " | ")) end)
