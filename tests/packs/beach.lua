-- Dead Beach, its whole life: choose it, land, zombies come, crates open, run about for a minute, every feature and every native does what it
-- should, die, come home, nothing is left behind.      Run with --mode null --start town --timeout 420
local maps, S, before
local function me() return player():K2_GetActorLocation() end
local function put(x, y, z) player():K2_SetActorLocation({X = x, Y = y, Z = z or S.height(x, y) + 80}, false, {}, true) end
local function spot(c, r, z) local p = maps.at(c, r) put(p.X, p.Y, z) end
local function pal(kind, c, r, o) return zcore.zombies.spawn(kind, S.at(c, r, 70), o or {alone = true}) end
local function alive(r) return r.z:IsValid() and r.z.ZombieState == 2 and not r.dead end
local function died(r) return r.dead == true end -- really dead, not just called back by the game
local function hold(r) r.data.next = 9999 S.hold(r.z, true, "test") end -- stand still, no tricks
local function awake(l) for _, r in ipairs(l) do if r.z.ZombieState ~= 2 then return false end end return #l > 0 end
local function errors() local e = {} for k, v in pairs(zcore.bus.errors) do e[#e+1] = k .. " x" .. v end return e end
local function clean(what) step(function() local e = errors() check(#e == 0, what .. ": no errors", table.concat(e, " | ")) end) end
local list, money, hp, from, guard
local function where() local p = me() return {X = p.X, Y = p.Y, Z = p.Z} end
local function clear_all() for _, z in ipairs(zcore.zombies.near(me(), 12000)) do z.z:ReturnToPool() end end
local function kill_all(l) for _, r in ipairs(l) do zcore.zombies.kill(r) end end
step(function() zc_load({"beach"}) maps, S = zcore.maps, zcore.beach zc_quiet(true) before = player().moveSpeedMult maps.choose("beach") end)
wait_for(function() return maps.live and maps.live.ready and S.ready end, 60, "map built")
step(deploy) wait_for(mission_ready, 60, "mission started")
step(function() check(maps.here() == "beach", "landed on the beach", tostring(maps.here())) check(maps.on_map, "the evening light is on") god(true) zc_guns(false) zc_quiet(false) end) wait(9)
step(function() local n = 0 for _, z in ipairs(FindAllOf("ZombieCharacter")) do if z.ZombieState == 1 or z.ZombieState == 2 then n = n + 1 end end check(n > 0, "zombies come", n) end)
-- every crate can be reached and opened from its front
for i = 1, 10 do
  local crate, walk
  step(function() crate = UEHelpers.GetGameModeBase().CrateArray[i]
    local s, l = crate.TriggerSphere:K2_GetComponentLocation(), crate:K2_GetActorLocation() put(l.X + (s.X - l.X) * 5, l.Y + (s.Y - l.Y) * 5, l.Z + 60)
    walk = LoopInGameThreadAfterFrames(1, function() local a = me() player():AddMovementInput({X = l.X - a.X, Y = l.Y - a.Y, Z = 0}, 1, true) end) end)
  wait_for(function() return crate.IsEmpty end, 8, "crate " .. i .. " opens") step(function() CancelDelayedAction(walk) end)
end
clean("crates")
-- a minute of running about
local seen, low, stuck, last = 0, 999, 0, nil
step(function() spot(S.plan.sand[1], S.plan.sand[2]) run_about(true, 9, 1) end)
local places = {}
for _ = 1, 20 do wait(3) step(function() local p = me() low = math.min(low, p.Z)
  if last and math.abs(p.X - last.X) + math.abs(p.Y - last.Y) < 25 then local close = zcore.zombies.near(p, 260) local c, q = S.tile(p.X, p.Y) places[#places+1] = {math.floor(c * 10) / 10, math.floor(q * 10) / 10, #close}
    if #close < 3 then stuck = stuck + 1 else for _, z in ipairs(close) do zcore.zombies.kill(z, "normal") end end end                 -- held by a crowd is not stuck: the tester has no gun, a player shoots its way out
  last = {X = p.X, Y = p.Y} seen = seen + 1 end) end
step(function() note("stood still at (column, row, zombies around)", places) end)
step(function() run_about(false) check(low > -110, "nobody falls off", low) check(stuck < 4, "nobody gets stuck", stuck) check(maps.here() == "beach", "still on the map") end)
clean("running")
-- quiet from here on: only what the test itself calls
step(function() zc_quiet(true) zc_guns(false) S.natives.raid = zcore.bus.now + 9999 for _, z in ipairs(zcore.zombies.near(me(), 9000)) do zcore.zombies.kill(z, "normal") end end) wait(6)
-- Every place below comes from plan.lua. Scenes are set close to the player: the game calls zombies back that stay far away.
local P
local function near_to(q, dc, dr) return q[1] + (dc or 0), q[2] + (dr or 0) end
local function set(r, c, row) r.z:K2_SetActorLocation(S.at(c, row, 60), false, {}, true) hold(r) end
step(function() P = S.plan S.sea.auto = false S.sea.left = 0 S.toys.dj.state, S.toys.dj.t = "tired", -999 end) wait_for(function() return S.sea.state == "calm" end, 50, "calm water")
-- tide: the bars go under, who has nothing to float on is washed away, the island and the beach stay dry
step(function() clear_all() spot(P.bar[1], P.bar[2]) S.sea.start() check(S.sea.state == "warn", "the horn", S.sea.state) end) wait(3)
step(function() check(S.wet(where()) < 4, "the bars are dry before", S.wet(where())) list = {} for i, k in ipairs({"crab", "tourist", "floatie"}) do list[i] = pal("beach_" .. k, P.bar[1] - .1 + .1 * i, P.bar[2] - .55 + .1 * i) end end)
wait_for(function() return awake(list) end, 8, "three zombies on the bar") step(function() for _, r in ipairs(list) do hold(r) end end)
wait_for(function() return S.sea.state == "high" end, 14, "the tide comes") step(function() local a, b, c = S.at(P.bar[1], P.bar[2]), S.at(P.island[1] + 1.35, P.island[2] - .3), S.at(P.sand[1], P.sand[2])
  check(S.wet(a) > 20, "the bar is under water", S.wet(a)) check(S.wet(b) < 8, "the island is not", S.wet(b)) check(S.wet(c) < 1, "the upper beach is not", S.wet(c)) end)
wait_for(function() return died(list[1]) and died(list[2]) end, 9, "zombies are washed away") step(function() check(alive(list[3]), "but not the one with the ring") kill_all(list) spot(P.bar[1], P.bar[2] + .6) from = where() end)
wait(2.5) step(function() local d = S.dist(where(), from) check(d > 120, "the current pulls at you", d) spot(P.sand[1], P.sand[2]) from = where() end) wait(1.5) step(function() check(S.dist(where(), from) < 30, "but not on the beach", S.dist(where(), from)) S.sea.left = .2 end)
wait_for(function() return S.sea.state == "calm" end, 25, "and goes") step(function() clear_all() check(#S.sea.clams >= 5, "clams are left", #S.sea.clams) money = zcore.money.get() end)
for i = 1, 3 do step(function() local c = S.sea.clams[i] if c then put(c.at.X + 40, c.at.Y) end end) wait(.6) end
step(function() local paid = 0 for _, c in ipairs(S.sea.clams) do if c.paid then paid = paid + 1 end end check(paid >= 3 and zcore.money.get() >= money, "clams pay", paid .. " open, +" .. zcore.money.get() - money) end)
clean("tide")
-- island: hold it through a high tide; they come floating; the chest opens
step(function() clear_all() S.sea.start() S.sea.left = .5 S.bite.chest.open = 0 money = zcore.money.get() guard = bus.every(.4, function() if S.sea.state ~= "calm" and not S.on_island(where()) then spot(P.island[1] + .75, P.island[2] + .85) end end) spot(P.island[1] + .75, P.island[2] + .85) end)
wait_for(function() return S.sea.state == "high" end, 12, "high tide") wait(4) step(function() local n = #S.zombies() check(n >= 2, "they come floating", n) end) wait(5) step(function() S.sea.left = .2 end)
wait_for(function() return S.bite.chest.open > .9 end, 12, "the chest opens") step(function() check(zcore.money.get() >= money + P.treasure, "and pays", zcore.money.get() - money) guard.off() clear_all() end)
wait_for(function() return S.sea.state == "calm" end, 20, "calm again") clean("island")
-- the ship bites, both ways
step(function() clear_all() S.bite.ship.state = "ready" list = {} for i = 1, 3 do list[i] = pal("beach_crab", 2.2 + .12 * i, 7.65 + .12 * i) end spot(3.3, 6.9) end) wait_for(function() return awake(list) end, 8, "three in the gap")
step(function() for i, r in ipairs(list) do set(r, 2.2 + .12 * i, 7.65 + .12 * i) end god(false) player().CurrentHealth = player().MaxHealth hp = player().CurrentHealth spot(2.42, 7.85) end)
wait_for(function() return S.bite.ship.state == "creak" end, 3, "it creaks") wait_for(function() return S.bite.ship.state == "shut" end, 5, "it bites") wait(.3)
step(function() check(S.bite.ship.n == 3, "three crushed", S.bite.ship.n) check(player().CurrentHealth < hp and player().CurrentHealth > 0, "it hurts you too", hp - player().CurrentHealth) god(true) end)
wait_for(function() return S.bite.ship.state == "rest" end, 12, "it opens again") step(function() local c, r = S.tile(where().X, where().Y) check(S.room(where().X, where().Y) > .1, "and you are still on the map", c .. "," .. r) end) clean("ship")
-- the castle
step(function() clear_all() spot(P.king[1], P.king[2] + .16) list = {} for i = 1, 5 do list[i] = pal("beach_crab", 13.1 + .22 * i, 9.02) end end) wait_for(function() return S.bite.king.state == "fire" end, 6, "the king's flag goes up")
step(function() for i, r in ipairs(list) do if alive(r) then set(r, 13.6 + .22 * i, 8.98) end end end) wait_for(function() return S.bite.king.state == "rest" end, 14, "ten seconds of sand")
step(function() local n = 0 for _, r in ipairs(list) do if died(r) then n = n + 1 end end check(n >= 4, "buries zombies", n .. ", counted " .. S.bite.king.n) end) clean("castle")
-- shark
step(function() clear_all() god(false) player().CurrentHealth = player().MaxHealth hp = player().CurrentHealth S.sea.shark.wait, S.sea.shark.bit = 0, nil end)
wait_for(function() if S.sea.shark.state ~= "strike" then local q = S.at(P.sea[1], P.sea[2]) put(q.X, q.Y, q.Z + 54) end return S.sea.shark.bit end, 60, "the shark finds who stands too deep")
wait(.3) step(function() check(player().CurrentHealth < hp, "and bites", hp - player().CurrentHealth) god(true) spot(10.4, 10.1) list = {pal("beach_floatie", P.sea[1], P.sea[2])} end)
wait_for(function() return awake(list) end, 8, "a zombie in the sea") step(function() S.sea.shark.wait = 0 hold(list[1]) end) wait_for(function() return died(list[1]) end, 40, "is eaten too")
clean("shark")
-- hot tub
step(function() god(false) player().CurrentHealth = player().MaxHealth * .4 hp = player().CurrentHealth spot(P.tub[1], P.tub[2]) end) wait(3) step(function() check(player().CurrentHealth > hp * 1.2, "the tub heals", player().CurrentHealth - hp) end)
wait_for(function() return S.toys.tub.state == "feast" end, 12, "piranhas come") step(function() hp = player().CurrentHealth end) wait(2) step(function() check(player().CurrentHealth < hp, "and bite", hp - player().CurrentHealth) check(me().Z > 60, "you stand in it", me().Z) god(true) spot(near_to(P.sand)) end)
clean("tub")
-- boom box
step(function() S.toys.dj.state, S.toys.dj.t = "ready", 0 zc_guns(false) spot(near_to(P.floor, 0, 1.2)) list = {pal("beach_crab", P.floor[1], P.floor[2] + 1.9, {alone = true}), pal("beach_tourist", P.floor[1] + 1, P.floor[2] + 1.5), pal("beach_floatie", P.floor[1] - 1, P.floor[2] + 1.5)} end) wait_for(function() return awake(list) end, 8, "guests")
step(function() for _, r in ipairs(list) do r.data.next = 9999 end spot(near_to(P.floor)) end) wait(1.5) step(function() check(S.toys.dj.state == "party", "the floor starts the music", S.toys.dj.state) local n = 0 for _ in pairs(S.toys.dj.crowd) do n = n + 1 end check(n >= 3, "everybody dances", n) end)
wait(4) step(function() local far = 0 for _, r in ipairs(list) do far = math.max(far, S.dist(r.pos(), S.toys.dj.at)) end check(far < 720, "in a ring around the floor", far) check(player().CurrentHealth == player().MaxHealth, "and nobody bites") end)
wait_for(function() return S.toys.dj.state == "tired" end, 8, "the song ends") wait(6) step(function() local ok = true for _, r in ipairs(list) do ok = ok and (not alive(r) or r.z.CustomTimeDilation == 1 and r.z.CharacterMovement.MaxWalkSpeed > 5) end check(ok, "and all are themselves again") for _, r in ipairs(list) do zcore.zombies.kill(r) end end)
clean("boom box")
-- torch: 6 m of rum burn where it falls
local function along(f, d, side) local t, a = maps.at(f[1], f[2]), math.rad(f[3]) return t.X + math.cos(a) * d - math.sin(a) * (side or 0), t.Y + math.sin(a) * d + math.cos(a) * (side or 0) end
step(function() local x, y = along(P.fires[1], -330) put(x, y) x, y = along(P.fires[1], 300) list = {zcore.zombies.spawn("beach_floatie", {X = x, Y = y, Z = 75}, {alone = true})} end) wait_for(function() return awake(list) end, 8, "a zombie in the rum")
step(function() local x, y = along(P.fires[1], 300) list[1].z:K2_SetActorLocation({X = x, Y = y, Z = 65}, false, {}, true) hold(list[1]) x, y = along(P.fires[1], -40) put(x, y) end) wait(.25) step(function() local x, y = along(P.fires[1], -330) put(x, y) end)
wait_for(function() return died(list[1]) end, 6, "the torch falls, the rum burns, so does the zombie")
-- beach ball
step(function() zc_guns(false) spot(near_to(P.sand, 0, -.9)) list = {pal("beach_floatie", near_to(P.sand, .8))} end) wait_for(function() return awake(list) end, 8, "a zombie in the goal")
step(function() set(list[1], near_to(P.sand, .8)) local b, p = S.toys.balls[1], maps.at(near_to(P.sand, -.6)) b.x, b.y, b.vx, b.vy = p.X, p.Y, 0, 1100 end)
wait_for(function() return died(list[1]) end, 4, "the beach ball flattens it")
-- harpoon
step(function() local a = P.guard spot(a[1] - .6, a[2] - 1.2) list = {} for i = 1, 3 do list[i] = pal("beach_floatie", a[1] - .3 - i * .3, a[2] - .7) end end) wait_for(function() return awake(list) end, 8, "three in a row")
step(function() for i, r in ipairs(list) do local g = S.toys.gun.mid r.z:K2_SetActorLocation({X = g.X + 110 + 110 * i, Y = g.Y - 110 - 110 * i, Z = S.height(g.X + 110 + 110 * i, g.Y - 110 - 110 * i) + 60}, false, {}, true) hold(r) end check(S.toys.shoot(-45), "the harpoon fires") end) wait(1.2)
step(function() local n = 0 for _, r in ipairs(list) do if died(r) then n = n + 1 end end check(n == 3, "and takes them all", n) end)
clean("toys")
-- natives: live among us for a while, then die
step(function() spot(near_to(P.sand)) list = {} for i, k in ipairs({"surfer", "crab", "tourist", "floatie", "guard"}) do list[#list+1] = pal("beach_" .. k, P.sand[1] - 1.5 + i * .5, P.sand[2] - 1.3, {alone = true}) or error("no " .. k) end end)
do local slowed, real = 0 step(function() real = zcore.danger.slow zcore.danger.slow = function(p, k, dt) if k == .52 then slowed = slowed + 1 end return real(p, k, dt) end end) wait(11) step(function() check(list[1].data.next > 5 or list[1].data.state ~= nil, "the surfer surfs") check((S.natives.blinded or 0) > 0 or list[3].data.next > 5, "the tourist takes a picture") end) step(function() local g = list[5].pos(true) slowed = 0 list[1].data.state, list[1].data.next = nil, 9999 put(g.X + 150, g.Y) end) wait(1.5) step(function() check(slowed > 20, "the lifeguard slows you down", slowed) zcore.danger.slow = real for i, r in ipairs(list) do zcore.zombies.kill(r, ({"normal", "burn", "freeze", "normal", "axe"})[i]) end end) end wait(1)
step(function() local n = 0 for _, r in ipairs(list) do if died(r) then n = n + 1 end end check(n == 5, "all five die", n) check(#S.natives.loose >= 1, "the ring flies off", #S.natives.loose) end) wait(5) clean("natives")
step(function() zcore.money.add(1000) money = zcore.money.get() S.natives.start_raid() end) wait(11) step(function() check(zcore.money.get() < money, "gulls steal", money - zcore.money.get()) end) clean("gulls")
-- home
step(function() check(math.abs(player().moveSpeedMult - before) < .001, "walking speed untouched") god(false) zc_quiet(false) player().CurrentHealth = 1 end) wait_for(function() return player().IsDead end, 60, "died")
wait_for(function() return zcore.bus.in_town and town_ready() end, 60, "home again") wait(1)
step(function() check(not maps.on_map, "normal light again") maps.choose(nil) check(not maps.live, "the map is gone") end) wait(1)
step(function() local n = 0 for _, a in ipairs(FindAllOf("StaticMeshActor") or {}) do if a:IsValid() and a:K2_GetActorLocation().X > 40000 then n = n + 1 end end check(n == 0, "nothing is left behind", n) end)
step(deploy) wait_for(mission_ready, 60, "the old town") step(function() check(me().X < 20000, "works as before", me().X) end) wait(4) clean("afterwards")
