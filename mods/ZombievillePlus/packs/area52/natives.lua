-- Who lives in Area 52. They only show up on this map (and whatever the visitors bring back).
--   area52_jockey   a little grey rides a zombie. Kill the zombie and he gets off, runs about, and looks for the next one
--   area52_cow      walks upright, butts, and squirts green milk        area52_coyote  two heads, comes in packs
--   area52_cactus   stands around like all the other cacti until you are near        area52_hazmat  full of goo: inflates, floats, leaves a puddle
--   area52_tinfoil  wears the hat. Saucers, searchlights and crop circles cannot touch him
local zcore, pack = ...
local bus, fx, zombies, maps, creatures, danger, gear = zcore.bus, zcore.fx, zcore.zombies, zcore.maps, zcore.creatures, zcore.danger, zcore.gear
local UEHelpers = require("UEHelpers")
local F = zcore.area52
local rad, sin, cos, sqrt, max, min, abs, rnd, pi = math.rad, math.sin, math.cos, math.sqrt, math.max, math.min, math.abs, math.random, math.pi
local ONLY, GREEN = {"area52"}, {.35, 1, .18}
local function away(a, b) return sqrt((a.X - b.X) ^ 2 + (a.Y - b.Y) ^ 2) end
local function later(rec, secs, fn) -- only when it is still the same living zombie
  bus.after(secs, function() if rec.z:IsValid() and rec.z.ZombieState == 2 and zombies.record(rec.z) == rec then fn() end end)
end
local function hand(rec) return {z = rec.z, a = rec.z:GetAddress(), rec = rec, boss = false, turn = rec.z.TurnSpeed} end -- what zcore.gear wants to hold

---------------------------------------------------------------- the jockey and the grey
zombies.define("area52_jockey", {base = "Basic", creature = pack.art("creatures/area52_jockey"), health = 1.5, damage = 1.1, speed = 1.2, money = 1.5, chance = .17, maps = ONLY,
  on_death = function(rec, style)
    local g = UEHelpers.GetGameModeBase()
    if style == "freeze" or not g:IsValid() then return end
    local at, level = rec.pos(), g.DifficultyLevel
    local r = rec.z:K2_GetActorRotation().Yaw
    local whole = style == "normal" or style == "axe" or style == "burn" or style == "energy"
    bus.after(whole and .36 or .05, function()
      if maps.here() ~= "area52" then return end                -- the mission may have ended meanwhile
      local k = whole and 85 or 0
      zombies.spawn("area52_grey", {X = at.X + cos(rad(r)) * k, Y = at.Y + sin(rad(r)) * k, Z = at.Z}, {level = level})
    end)
  end})
zombies.define("area52_grey", {base = "Fast", creature = pack.art("creatures/area52_grey"), health = .45, damage = .6, speed = 1.05, money = 1, chance = 0, maps = ONLY,
  on_tick = function(rec)
    local d = rec.data
    if rec.age < 3 or bus.now < (d.next or 0) then return end
    d.next = bus.now + .5
    if not UEHelpers.GetGameModeBase():IsValid() then return end
    local at = rec.pos()
    for _, e in ipairs(gear.near(at, 150)) do                                         -- a free ride!
      if not e.rec and e.z.ZombieType == 0 and not e.boss and not e.hold then
        local q = {X = e.x, Y = e.y, Z = e.h}
        fx.burst(q, {preset = "stars", color = GREEN, count = 12, clump = 3})
        e.z:ReturnToPool() rec.z:ReturnToPool()
        zombies.spawn("area52_jockey", q)
        bus.emit("area52", "remount", 1)
        return
      end
    end
  end})

---------------------------------------------------------------- the cow
zombies.define("area52_cow", {base = "Slow", creature = pack.art("creatures/area52_cow"), health = .85, damage = 1.1, speed = 1.1, money = 1.3, chance = .22, maps = ONLY,
  on_spawn = function(rec) rec.data.milk = 3 + rnd() * 4 end,
  on_tick = function(rec, dt)
    local d = rec.data
    d.milk = d.milk - dt
    if d.milk > 0 or rec.age < 1.5 then return end
    d.milk = .5
    local at = rec.pos()
    local p, far = danger.nearest(at)
    if not p or far < 260 or far > 850 or rec.creature.dead or not danger.turn(at, 2.2) then return end
    d.milk = 7 + rnd() * 4
    creatures.play(rec.creature, "special")
    gear.hold(hand(rec), 1.05)
    later(rec, .35, function()
      gear.sound("ZombieSpit/ZombieSpit_Launch_Meta", at, .8, 1.2)
      local me = rec.pos()
      for i = 1, 3 do
        if not p:IsValid() then return end
        local l, v = p:K2_GetActorLocation(), p:GetVelocity()
        local to = {X = l.X + v.X * .45 * (i - 1) + rnd(-70, 70) * (i - 1), Y = l.Y + v.Y * .45 * (i - 1) + rnd(-70, 70) * (i - 1), Z = l.Z}
        danger.lob{owner = "area52", from = {X = me.X, Y = me.Y, Z = me.Z - 10}, to = to, secs = .85 + i * .13, height = 230, shape = "drop", color = {.62, 1, .42}, size = 46, radius = 85, damage = 9, by = rec, trail = "bubbles",
          on_land = function(q) danger.zone{owner = "area52", at = q, radius = 85, secs = 3.5, damage = 6, slow = .75, color = GREEN, glow = 1.4} end}
      end
    end)
  end})

---------------------------------------------------------------- the cactus
local WAKE = 330
local sleepers = {}
local function wake(rec)
  local d = rec.data
  if not d.asleep then return end
  d.asleep = false
  creatures.stop(rec.creature) creatures.play(rec.creature, "special")
  gear.sound("Zombie/ZombieLungeLowPitch_meta", rec.pos(), 1, 1.2)
  fx.burst(rec.pos(), {preset = "dust", count = 12, clump = 3, ground = true})
  later(rec, .85, function() if d.hold then gear.free(d.hold) end end)
  bus.emit("area52", "cactus_awake", 1)
end
zombies.define("area52_cactus", {base = "Slow", creature = pack.art("creatures/area52_cactus"), health = .55, damage = 1.6, speed = 1.35, money = 1.3, chance = 0, maps = ONLY,
  on_spawn = function(rec)
    rec.data.asleep = true
    rec.data.yaw = rnd() * 360
    sleepers[#sleepers+1] = rec
  end,
  on_tick = function(rec)
    local d = rec.data
    if not d.asleep then return end
    if rec.age > .9 and not (d.hold and gear.holding(d.hold.a)) then     -- again after a push or a beam has let go of a sleeper
      if not d.hold then creatures.play(rec.creature, "asleep") d.hold = hand(rec) end
      gear.hold(d.hold, 1e6, function(_, h) h.vx, h.vy, h.yaw = 0, 0, d.yaw end)
    end
    if rec.age > 1.4 then local _, far = danger.nearest(rec.pos()) if far and far < WAKE then wake(rec) end end
  end,
  on_hit = function(rec) wake(rec) end,
  on_death = function(rec) fx.burst(rec.pos(), {preset = "leaves", color = {.25, .5, .2}, count = 14, clump = 3}) end})
local SPOTS = maps.defs.area52.plan.cacti
function F.plant(n)                                         -- puts cacti where nobody is looking right now
  if not UEHelpers.GetGameModeBase():IsValid() then return 0 end
  for i = #sleepers, 1, -1 do local r = sleepers[i] if not r.data.asleep or r.gone or not r.z:IsValid() or zombies.record(r.z) ~= r or r.z.ZombieState ~= 2 and r.age > 3 then table.remove(sleepers, i) end end
  local done, start = 0, rnd(#SPOTS)
  local range = (UEHelpers.GetGameModeBase().ZombieDespawnRange or 1800) - 120   -- the game takes away whatever is farther off than this
  for i = 1, #SPOTS do
    if #sleepers >= n then break end
    local s = SPOTS[(start + i) % #SPOTS + 1]
    local at = maps.at(s[1], s[2], 50)
    local _, far = danger.nearest(at)
    local free = far and far > min(1150, range - 350) and far < range
    for _, r in ipairs(sleepers) do if away(r.pos(), at) < 200 then free = false end end
    if free and zombies.spawn("area52_cactus", at) then done = done + 1 end
  end
  return done
end
local planted = 0
bus.on("tick", function(dt)                                 -- not bus.every: timers do not survive a change of level
  planted = planted + dt
  if planted < 6 then return end
  planted = 0
  if bus.in_mission and F.auto and maps.here() == "area52" and not (zcore.bosses and zcore.bosses.current) then F.plant(4) end
end)

---------------------------------------------------------------- the hazmat
local suits = {}
local function goo(rec)                                     -- what was in the suit is on the floor now
  if rec.data.spilled then return end
  rec.data.spilled = true
  local at = rec.pos()
  fx.burst(at, {preset = "slime", count = 20, clump = 4})
  bus.after(.8, function()
    if maps.here() ~= "area52" then return end
    danger.zone{owner = "area52", at = {X = at.X, Y = at.Y, Z = at.Z}, radius = 150, secs = 9, damage = 6, slow = .8, color = GREEN, glow = 1.5}
    F.puddle(at, 140, 9, true)
  end)
end
-- When a Boomer blows itself up the game sends no kill, so nobody tells us and the body would stand there for 5 seconds. We look ourselves.
bus.on("tick", function()
  for i = #suits, 1, -1 do
    local rec = suits[i]
    if rec.gone or rec.dead or not rec.z:IsValid() then table.remove(suits, i)
    elseif rec.z.ZombieState == 3 then
      table.remove(suits, i)
      if rec.creature and not rec.creature.dying then creatures.die(rec.creature, "explode") end
      goo(rec)
    end
  end
end)
zombies.define("area52_hazmat", {base = "Boomer", creature = pack.art("creatures/area52_hazmat"), health = 1.2, damage = 1, speed = .95, money = 1.3, chance = .5, maps = ONLY,
  on_tick = function(rec)
    local d = rec.data
    if d.up or rec.age < 2.5 or bus.now < (d.look or 0) then return end
    d.look = bus.now + .3
    local _, far = danger.nearest(rec.pos())
    if not far or far > 780 then return end
    d.up = true
    creatures.play(rec.creature, "special")
    gear.sound("ZombieSpit/ZombieGurgle_LowFrequency_Meta", rec.pos(), 1, 1.3)
    later(rec, .88, function() creatures.play(rec.creature, "float") rec.z.CharacterMovement.MaxWalkSpeed = rec.z.CharacterMovement.MaxWalkSpeed * 1.35 end)
  end,
  on_spawn = function(rec) suits[#suits+1] = rec end,
  on_death = goo})

bus.on("level", function() suits, sleepers = {}, {} end)

---------------------------------------------------------------- the coyote
zombies.define("area52_coyote", {base = "Fast", creature = pack.art("creatures/area52_coyote"), health = .7, damage = .8, speed = 1.18, money = 1.1, chance = .35, maps = ONLY,
  on_spawn = function(rec)                                  -- never alone
    if rec.data.friend or rnd() > .5 or not UEHelpers.GetGameModeBase():IsValid() then return end
    local at = rec.pos()
    bus.after(.35, function() if maps.here() == "area52" then local r = zombies.spawn("area52_coyote", {X = at.X + rnd(-130, 130), Y = at.Y + rnd(-130, 130), Z = at.Z}, {chance = 0, on_spawn = false}) if r then r.data.friend = true end end end)
  end})

---------------------------------------------------------------- the one with the hat
zombies.define("area52_tinfoil", {base = "Basic", wear = {{pack.art("models/area52_tinfoil"), "Head"}}, health = 1.3, speed = 1.05, money = 1.5, chance = .08, maps = ONLY})
