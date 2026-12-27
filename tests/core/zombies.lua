-- zcore core: events, timers, types, numbers, callbacks, deaths, cleaning up after itself.
local seen, rec, rec2, z, ticks = {}, nil, nil, nil, 0
local function s(k) return function(...) seen[k] = (seen[k] or 0) + 1 seen[k .. "_last"] = select(2, ...) end end
local before
step(function()
  local r = zc_load({"example"})
  check(next(r.failed) == nil, "example pack loads", next(r.failed) and select(2, next(r.failed)))
  check(r.loaded.example ~= nil, "example pack is listed")
  zombies.define("t_tank", {base = "Basic", health = 10, damage = 3, speed = 1.4, money = 5, scale = 1.3,
    on_spawn = s"spawn", on_attack = s"attack", on_bite = s"bite", on_hit = s"hit", on_death = s"death", on_tick = s"tick"})
  bus.on("tick", function() ticks = ticks + 1 end)
  bus.after(.5, function() seen.after = bus.now end)
  bus.every(.2, function() seen.every = (seen.every or 0) + 1 if seen.every == 3 then return false end end)
end)
wait_for(function() return bus.in_mission end, 5, "bus to notice the mission")
step(function() zc_quiet(true) zc_guns(false) end)
wait(1.5)
step(function()
  check(bus.in_mission, "bus knows a mission is running")
  check(ticks > 15, "tick runs every frame", ticks)
  check(seen.after, "after() ran") equal(seen.every, 3, "every() stops on false")
  local hub = free_zombie(UEHelpers.GetGameModeBase().BasicZombies)
  before = {curve = hub.MaxHealthCurve:GetAddress(), mx = hub.MoneyRange.X, my = hub.MoneyRange.Y}
  rec = zombies.spawn("t_tank", zc_ahead(500), {level = 1})
  check(rec, "spawn returns a record") z = rec.z
  equal(z.ZombieState, 1, "climbing out") near(z:GetActorScale3D().X, 1.3, .01, "scale")
  equal(rec.level, 1, "level")
end)
wait_for(function() return z.ZombieState == 2 end, 4, "zombie up")
local full, hits = nil, 0
step(function() full = rec.health note("health", full) end)
wait_for(function() return (seen.bite or 0) >= 2 end, 12, "bites")
step(function()
  check((seen.attack or 0) >= 1, "on_attack") note("bite_damage", seen.bite_last) check((seen.tick or 0) > 10, "on_tick", seen.tick)
  local v = z.CharacterMovement.MaxWalkSpeed note("walk_speed", v)
end)
-- Copperhead (slot 1) does about 35 x 9.7 = 340 a bullet at close range. Count the bullets until it falls.
local id
step(function() id = LoopInGameThreadWithDelay(140, function() if z.ZombieState == 2 then hits = hits + 1 zc_shoot(1, z) player().EquippedWeapons[1].CurrentAmmo = 0 end end) end)
wait_for(function() return z.ZombieState == 3 end, 12, "death by bullets")
step(function()
  CancelDelayedAction(id) zc_guns(false)
  note("bullets", hits) check(hits >= 2, "10x health takes more than one bullet", hits)
  check((seen.hit or 0) >= 1, "on_hit", seen.hit) equal(seen.death, 1, "on_death once") equal(seen.death_last, "normal", "death style")
end)
wait_for(function() return z.ZombieState == 0 end, 9, "recycled")
wait(.3)
step(function()
  equal(z.MaxHealthCurve:GetAddress(), before.curve, "health put back") near(z.MoneyRange.X, before.mx, .01, "money put back")
  near(z:GetActorScale3D().X, 1, .001, "size put back") equal(#zombies.live, 0, "nothing left alive") equal(seen.death, 1, "still one death")
end)
-- creature + corpse
local corpse
step(function()
  rec = zombies.spawn("gentleman_spider", zc_ahead(600)) z = rec.z
  check(rec.creature, "creature body attached") check(z.Mesh.bHiddenInGame, "own body hidden")
end)
wait_for(function() return z.ZombieState == 2 end, 4, "spider up")
step(function() zombies.kill(rec) end)
wait(.4)
step(function()
  equal(z.ZombieState, 3, "spider dead") check(rec.creature.dying, "creature plays its death") equal(rec.creature.anim, "death", "death animation")
  local hidden, shown = 0, 0
  for _, c in ipairs(FindAllOf("SkelMeshEffect")) do if c.bHidden then hidden = hidden + 1 end end
  equal(hidden, 1, "the game's own corpse is hidden")
end)
wait_for(function() return z.ZombieState == 0 end, 9, "spider recycled")
wait(.4)
step(function()
  check(not z.Mesh.bHiddenInGame, "own body back") equal(#zcore.creatures.live, 0, "creature gone")
  -- skin + gear + boss
  rec = zombies.spawn("lava_king", zc_ahead(700)) z = rec.z
  check(rec.skin, "skin on") equal(#rec.worn, 1, "crown on") check(rec.boss, "boss") note("boss_health", rec.health)
  rec2 = rec.old_skin:GetFullName()
end)
wait_for(function() return z.ZombieState == 2 end, 4, "king up")
step(function() zombies.kill(rec, "explode") end)
wait_for(function() return z.ZombieState == 0 end, 9, "king recycled")
wait(.3)
step(function() equal(z.myDMI:K2_GetTextureParameterValue(FName("MainColor")):GetFullName(), rec2, "skin put back") end)
-- kill() takes a record or the bare zombie, ours or one of the game's own. Count the deaths, not the calls.
local bare, dead = {}, 0
step(function()
  bus.on("kill", function() dead = dead + 1 end, "t_bare")
  bare[1] = zombies.spawn("t_tank", zc_ahead(500, -120), {level = 1}).z
  local f = free_zombie(UEHelpers.GetGameModeBase().SlowZombies)
  f:Spawn(zc_ahead(500, 120), player(), 1, 1, false) bare[2] = f
end)
wait_for(function() return bare[1].ZombieState == 2 and bare[2].ZombieState == 2 end, 5, "two bare zombies up")
step(function() zombies.kill(bare[1]) end)
wait(.5)
step(function() equal(dead, 1, "a bare zombie of ours really dies") zombies.kill(bare[2], "explode") end)
wait(.5)
step(function() equal(dead, 2, "a bare zombie of the game really dies") end)
wait_for(function() return bare[1].ZombieState == 0 and bare[2].ZombieState == 0 end, 9, "both recycled")
-- natural spawns: half of the fast zombies become ours
step(function()
  zombies.define("t_fast", {base = "Fast", chance = .5, speed = 1.1})
  local n, ours = 0, 0
  local g = UEHelpers.GetGameModeBase()
  for i = 1, 20 do local f = free_zombie(g.FastZombies) if f then n = n + 1 f:Spawn(zc_ahead(1200, -900 + i * 90), player(), 1, 1, false) if zombies.record(f) then ours = ours + 1 end end end
  note("natural", ours .. " of " .. n) check(ours >= 4 and ours <= n - 4, "about half of natural spawns are ours", ours .. "/" .. n)
  zc_quiet(true)
end)
wait(1.2)
step(function()
  equal(#zombies.live, 0, "all sent home")
  local f = free_zombie(UEHelpers.GetGameModeBase().FastZombies) equal(#zombies.near(zc_ahead(0), 5000), 0, "near() sees nothing")
  local e = {} for k, v in pairs(bus.errors) do e[#e+1] = k .. " x" .. v end
  equal(#e, 0, "no errors inside the library: " .. table.concat(e, " | "))
end)
