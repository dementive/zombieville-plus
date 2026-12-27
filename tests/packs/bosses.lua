-- Run with --mode hidden --start mission --timeout 240
-- The bosses pack: who comes where, coming by itself, a fight that ends well, a fight that ends badly, and nothing left behind.
local bosses, D, bot, f, UI
local ev, place = {}, "old"
local MAPS = {carnevil = {"bosses_clown"}, frost = {"bosses_snowman"}, graves = {"bosses_digger"}, beach = {"bosses_crab"}, area52 = {"bosses_brain"}, old = {"bosses_mayor", "bosses_pumpkin"}}
local function clean(n)
  local g = UEHelpers.GetGameModeBase()
  check(bosses.current == nil, n .. ": no boss") equal(#D.live, 0, n .. ": no warning or missile left") equal(#zombies.live, 0, n .. ": no helper left")
  equal(g.ZombieDespawnRange, 1350, n .. ": despawn range is back")
  local wrong = 0
  for _, k in ipairs({"SlowZombies", "BasicZombies"}) do g[k].PoolArray:ForEach(function(_, e) local z = e:get() local c = z.CapsuleComponent
    if z.ZombieState == 0 and (z.Mesh.bHiddenInGame or c:GetCollisionResponseToChannel(2) ~= 2 or c:GetScaledCapsuleRadius() > 75) then wrong = wrong + 1 end end) end
  equal(wrong, 0, n .. ": every zombie is an ordinary one again")
end
local function lens_back(n) local t = player().CameraBoom.TargetOffset check(math.abs(t.Z) < 1.5, n .. ": camera is back", t.Z) end
local function bars() local c = 0 for _, w in ipairs(FindAllOf("TextBlock") or {}) do if w:IsValid() then local s = w:GetText():ToString() for _, d in pairs(bosses.defs) do if s:find(d.name, 1, true) == 1 and w:IsVisible() then c = c + 1 end end end end return c end

step(function()
  local r = zc_load({"bosses"})
  check(next(r.failed) == nil, "pack loads", next(r.failed) and select(2, next(r.failed)))
  bosses, D, UI, bot = zcore.bosses, zcore.danger, zcore.ui, assert(loadfile(ZMOD .. "/tests/packs/bosses_bot.lua", "t", _ENV))()
  for _, n in ipairs({"boss_start", "boss_dead", "boss_gone"}) do bus.on(n, function(id) ev[n] = (ev[n] or 0) + 1 ev.id = id end) end
  local n = 0
  for id, d in pairs(bosses.defs) do n = n + 1 check(#d.attacks >= 3, id .. " has three attacks or more", #d.attacks) check(id:find("^bosses_"), id .. " has our prefix") end
  equal(n, 7, "seven bosses")
end)
wait_for(function() return bus.in_mission end, 9, "mission")
step(function()
  zc_quiet(true) zc_guns(false) god(true)
  local g, maps = UEHelpers.GetGameModeBase(), zcore.maps
  local here, level = maps.here, g.DifficultyLevel
  g.DifficultyLevel = 3
  for id, list in pairs(MAPS) do
    maps.here = function() return id end
    local seen = {}
    for _ = 1, 60 do seen[bosses.choose()] = true end
    for _, b in ipairs(list) do check(seen[b], id .. ": " .. b .. " may come") seen[b] = nil end
    check(next(seen) == nil, id .. ": and nobody else", next(seen))
  end
  maps.here = here
  g.DifficultyLevel = 1 check(bosses.choose() == nil, "nobody comes at threat level 1") g.DifficultyLevel = 3
  local wait_secs = bosses.next_at - bus.now note("first_visit_in", math.floor(wait_secs)) check(wait_secs > 150 and wait_secs < 360, "the first one takes some minutes", wait_secs)
  -- a boss of the game itself is on the street: ours waits
  local z = free_zombie(g.SlowZombies)
  z:Spawn(zc_ahead(900), player(), 3, 1, true) MINI = z
end)
wait_for(function() return MINI.ZombieState == 2 end, 6, "the game's own boss is up")
step(function() check(MINI.IsMiniBoss, "it is one of the game's own") bosses.next_at = bus.now + 1 end)
wait(4)
step(function() check(bosses.current == nil, "ours waits for the game's boss") MINI:ReturnToPool() end)
wait_for(function() f = bosses.current return f end, 6, "then one comes by itself")
step(function() note("came", f.id) check(f.id == "bosses_mayor" or f.id == "bosses_pumpkin", "one of this town", f.id) check(bosses.summon("bosses_crab") == nil, "never two at once") equal(ev.boss_start, 1, "boss_start") end)
wait_for(function() return f.state == "chase" end, 12, "ready to fight")
wait(1)
step(function() check(bars() > 0, "health bar is there") check(UEHelpers.GetGameModeBase().ZombieDespawnRange > 2000, "it is not taken away when you run") f.hp = f.max * .4 cash = zcore.money.get() bot.on(f, {dodge = true}) end)
wait_for(function() return f.state == "dying" end, 90, "shot until it falls")
step(function() bot.off() check(f.phase >= 2, "it went through its phases", f.phase) end)
wait(6.5)
step(function()
  equal(ev.boss_dead, 1, "boss_dead") equal(bars(), 0, "bar is gone") clean("after the win") equal(bosses.record(f.id).kills, 1, "record: one kill") check((bosses.record(f.id).best or 0) > 5, "record: time")
  check(zcore.money.get() - cash >= 5000, "first kill bonus", zcore.money.get() - cash)
  check(bosses.next_at - bus.now > 200, "the next one takes its time", bosses.next_at - bus.now)
end)
wait(1) step(function() lens_back("after the win") end)
-- a trap or a train does not end a fight
step(function() zc_quiet(true) f = bosses.summon("bosses_crab", nil, {level = 2}) end)
wait_for(function() return f.state == "chase" end, 12, "the crab is here")
step(function() FAST = 0 f.next_at = 1e9 player():K2_SetActorLocation(f.ahead(800, 0, 60), false, {}, true) end)
wait_for(function() f.next_at = 1e9 local v = f.z:GetVelocity() FAST = math.max(FAST, math.sqrt(v.X ^ 2 + v.Y ^ 2)) return FAST > f.walk_speed * .8 end, 6, "it walks as fast as it should")
step(function() for _ = 1, 5 do zombies.kill(f.rec, "explode") zombies.kill(f.z, "explode") end check(f.hp > f.max * .8 and f.hp < f.max, "a train only bruises it", f.hp / f.max) check(f.z.ZombieState == 2, "still standing") end)
-- it is taken away by the game: it comes back with the health it had
step(function() f.hp = f.max * .5 f.z:ReturnToPool() end)
wait_for(function() return f.ok() and f.state == "chase" end, 12, "it came back") step(function() near(f.hp / f.max, .5, .1, "with the health it had") bosses.stop() end)
wait(1) step(function() equal(ev.boss_gone, 1, "boss_gone") equal(bars(), 0, "bar is gone") clean("sent away") end)
-- the player dies in the middle of everything
step(function() f = bosses.summon("bosses_mayor", nil, {level = 3}) end)
wait_for(function() return f.state == "chase" end, 12, "the mayor is here")
step(function() f.phase = 3 bosses.attack(f, "voters") end)
wait_for(function() return #f.mates > 0 end, 9, "voters are here")
step(function() local s = f.state f.state = "dying" equal(f.helpers(1), 0, "nobody joins a boss who is falling") f.state = s end)
step(function() f.next_at = 1e9 bosses.attack(f, "speech") f.warn({at = f.target_pos(), radius = 300}, 30, {damage = 1}) f.zone{at = f.target_pos(), radius = 200, secs = 60, damage = 0} god(false) player().CurrentHealth = 0 player():SR_Die() end)
wait_for(function() return player().IsDead end, 9, "the player is dead")
wait_for(function() return bosses.current == nil end, 25, "the boss leaves with the round")
wait(1)
step(function() equal(ev.boss_gone, 2, "boss_gone after death") equal(bars(), 0, "bar is gone after death") equal(#D.live, 0, "nothing left on the ground") equal(#zombies.live, 0, "no helper left") equal(UEHelpers.GetGameModeBase().ZombieDespawnRange, 1350, "range") check(bosses.next_at == nil, "nobody comes in town") end)
wait_for(function() return in_town() and not player().IsDead and UEHelpers.GetGameModeBase().CurrentGamePhase == 0 end, 60, "back in town")
wait(3)
step(function()
  lens_back("in town") equal(bars(), 0, "no bar in town") check(bosses.current == nil, "no boss in town")
  local e = {} for k, v in pairs(bus.errors) do e[#e+1] = k .. " x" .. v end equal(#e, 0, "no errors: " .. table.concat(e, " | "))
end)
