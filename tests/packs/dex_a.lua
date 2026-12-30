-- Uncle Dex, batch a: Anti-Gravity, Space Catfish, Saturn Ring, Satellite Finger, Trapdoor. Logic only.
--   python tools/ztest.py run tests/packs/dex_a.lua --mode null --start mission --timeout 300
assert(loadfile(ZMOD .. "/tests/dex_kit.lua", "t", _ENV))()
local D, gear, zs, kills, walk
local function p() return player() end
-- waits in the GAME's time: with other games running beside this one, it can go slower than the clock
local function pass(s) local t wait_for(function() t = t or zcore.bus.now + s return zcore.bus.now >= t end, s * 4 + 15, "game time") end
local function alive() p().CurrentHealth = p().MaxHealth end
local function hp(e) return e.z.ZcoreHealth end
local function lost(z) return (z.hp - hp(z.e)) / gear.unit() end
-- a fresh set of zombies: list of {kind, ahead, side}; zs[i] = {e, hp} in the same order, ready after they have climbed out
local function set(list)
  step(function() alive() zc_quiet(true) end)
  pass(1)
  local made
  step(function()
    alive()
    made = {}
    for i, q in ipairs(list) do made[i] = zombies.spawn(q[1], zc_ahead(q[2], q[3]), {level = 3}) end
  end)
  pass(3.2)
  step(function()
    alive()
    zs, kills = {}, 0
    for i, r in ipairs(made) do
      for _, e in ipairs(gear.crowd()) do if e.rec == r then zs[i] = {e = e, hp = hp(e)} end end
      check(zs[i], "zombie " .. i .. " is up")
    end
  end)
end
local function face(yaw) p().desiredFacing = {Pitch = 0, Yaw = yaw, Roll = 0} p():K2_SetActorRotation({Pitch = 0, Yaw = yaw, Roll = 0}, false) end
local function shoot(id) step(function() alive() face(0) check(D.shoot(p(), id, 0), "shot " .. id) end) end
local function held(z) return z.e.hold ~= nil end
local function lift(z) return z.e.hold and z.e.hold.lift or 0 end
local function body_z(z) local m = z.e.z.Mesh return m.RelativeLocation.Z end
local home                                                   -- where a zombie's body normally sits in it
local function restored(what)
  local n = 0
  for _, z in ipairs(zs) do
    if gear.alive(z.e) then
      n = n + 1
      check(not held(z), what .. ": let go")
      near(body_z(z), home, 1, what .. ": body back in its place")
      check(z.e.z.AttackRange > 0 and z.e.z.CharacterMovement.MaxAcceleration > 0, what .. ": has its legs back")
    end
  end
  return n
end
local function nothing_left(what)
  local c = gear.count()
  equal(c.props, 0, what .. ": no props left") equal(c.puppets, 0, what .. ": no puppets left") equal(c.held, 0, what .. ": nobody held")
  equal(#D.runs, 0, what .. ": no runs left")
end
local function dead() local n = 0 for _, z in ipairs(zs) do if not gear.alive(z.e) then n = n + 1 end end return n end
local function crowd(kind, n, dist)
  local l = {}
  for i = 1, n do l[i] = {kind, dist + math.floor((i - 1) / 3) * 100, ((i - 1) % 3 - 1) * 100} end
  return l
end

dex_start()
step(function()
  D, gear = zcore.dex, require("zcore.gear")
  zombies.define("dexa_tough", {health = 12})
  zombies.define("dexa_weak", {health = .5})
  zombies.define("dexa_boss", {health = 40, boss = true})
  bus.on("kill", function() kills = (kills or 0) + 1 end, "dexa")
  for _, id in ipairs({"gravity", "catfish", "saturn", "satellite", "trapdoor"}) do
    check(D.guns[id], id .. " is there", D.failed and D.failed[id])
    check(io.open(D.model(D.guns[id].model) .. ".lua", "rb"), id .. " has its model")
    check(io.open(D.icon(D.guns[id].icon), "rb"), id .. " has its icon")
  end
end)

---------------------------------------------------------------- in the hand, by the real trigger
for _, id in ipairs({"gravity", "catfish", "saturn", "satellite", "trapdoor"}) do
  step(function() alive() zc_quiet(true) D.stop_all() dex_gun(id) end)
  pass(1.2)
  step(function()
    local w = p().EquippedWeapons[1]
    equal(D.holding(p(), 0), id, id .. " in slot 1")
    equal(w.CurrentAmmo, D.guns[id].ammo, id .. " ammo")
    equal(w.Damage, 0, id .. ": the borrowed gun is harmless")
    dex_fire()
  end)
  pass(.35)
  step(function()
    alive()
    check(#D.runs >= 1 or id == "gravity" or id == "trapdoor", id .. ": the real trigger starts it", #D.runs)
    equal(p().EquippedWeapons[1].CurrentAmmo, D.guns[id].ammo - (id == "gravity" and 0 or 1), id .. " ammo after one pull at nothing")
    D.stop_all()
  end)
  pass(.3)
end
step(function() nothing_left("after the dry pulls") walk = p().CharacterMovement.MaxWalkSpeed end)

-- they walk on while a gun takes its time, so where a check needs them they are stood still
local function pin(list)
  step(function()
    face(0)
    for i, q in ipairs(list) do
      local z = zs[i].e.z
      local at, l = zc_ahead(q[2], q[3]), z:K2_GetActorLocation()
      z.CharacterMovement.MaxWalkSpeed = 0
      z:K2_SetActorLocation({X = at.X, Y = at.Y, Z = l.Z}, false, {}, true)
    end
  end)
  pass(.3)
end
---------------------------------------------------------------- anti-gravity
set(crowd("dexa_tough", 9, 650))
pin({{0, 550, -100}, {0, 550, 0}, {0, 550, 100}, {0, 650, -100}, {0, 650, 0}, {0, 650, 100}, {0, 750, -100}, {0, 750, 0}, {0, 750, 100}})
step(function() home = body_z(zs[1]) end)
local function where(tag)
  step(function()
    local t, l = {}, p():K2_GetActorLocation()
    for i, z in ipairs(zs) do t[i] = gear.alive(z.e) and string.format("%d,%d%s", math.floor(z.e.x - l.X), math.floor(z.e.y - l.Y), held(z) and ("^" .. math.floor(lift(z))) or "") or "dead" end
    note(tag, table.concat(t, " | "))
  end)
end
where("gravity before")
shoot("gravity")
pass(1.3)
where("gravity up")
step(function()
  local up, high = 0, 0
  for _, z in ipairs(zs) do if held(z) and lift(z) > 80 then up = up + 1 high = math.max(high, body_z(z) - home) end end
  equal(up, 8, "gravity: eight hang in the air, the ninth stays")
  check(high > 120, "gravity: you can see them up there", high)
  check(p().CharacterMovement.MaxWalkSpeed < walk * .8, "gravity: walking is hard while lifting")
end)
pass(2.2)
step(function()
  local hurt, total = 0, 0
  for _, z in ipairs(zs) do local l = lost(z) if l > .5 then hurt = hurt + 1 total = total + l end end
  equal(hurt, 8, "gravity: the slam hurts the eight")
  near(total / math.max(1, hurt), 1, .05, "gravity: one unit each")
  equal(p().CharacterMovement.MaxWalkSpeed, walk, "gravity: walking speed back")
end)
pass(1.5)
step(function() equal(restored("gravity"), 9, "gravity: all nine still here (they are tough)") nothing_left("gravity") end)
-- pulled twice: drops early and keeps the second charge; a boss stays on its feet and takes the hit
set({{"dexa_boss", 700, 0}, {"dexa_weak", 650, 120}, {"dexa_weak", 740, -110}})
pin({{0, 620, 0}, {0, 570, 120}, {0, 660, -110}})
step(function() local t, l = {}, p():K2_GetActorLocation() for i = 1, 3 do t[i] = string.format("%d,%d", math.floor(zs[i].e.x - l.X), math.floor(zs[i].e.y - l.Y)) end note("gravity pair positions", table.concat(t, " | ")) end)
step(function() dex_gun("gravity") end)
pass(.8)
step(function() alive() dex_fire() end)
pass(1)
step(function()
  alive()
  check(not held(zs[1]), "gravity: the boss stays down")
  check(held(zs[2]) and held(zs[3]), "gravity: the others are up")
  equal(p().EquippedWeapons[1].CurrentAmmo, 14, "gravity: one charge used")
  dex_fire()
end)
pass(.9)
step(function()
  equal(p().EquippedWeapons[1].CurrentAmmo, 14, "gravity: slamming early costs nothing")
  check(not gear.alive(zs[2].e) and not gear.alive(zs[3].e), "gravity: the slam kills ordinary ones, at once")
  near(lost(zs[1]), 1, .05, "gravity: the boss takes one unit")
end)
pass(1.5)
step(function() nothing_left("gravity twice") end)
-- a lone one, and the mission ending halfway
set({{"dexa_weak", 600, 0}})
shoot("gravity")
pass(3.6)
step(function() equal(dead(), 1, "gravity: a lone ordinary zombie dies") end)
pass(1)
set(crowd("dexa_tough", 3, 650))
shoot("gravity")
pass(1.2)
step(function() check(held(zs[1]), "gravity: up") D.stop_all() end)
pass(.3)
step(function() equal(restored("gravity cut short"), 3, "gravity cut short: alive") equal(p().CharacterMovement.MaxWalkSpeed, walk, "gravity cut short: walking") nothing_left("gravity cut short") end)

---------------------------------------------------------------- catfish
set({{"dexa_weak", 650, 0}, {"dexa_weak", 620, 90}, {"dexa_weak", 620, -90}, {"dexa_weak", 730, 60}, {"dexa_weak", 730, -60}, {"dexa_weak", 700, 150}, {"dexa_weak", 700, -150}, {"dexa_boss", 760, 0}})
shoot("catfish")
pass(1)
step(function()
  alive()
  local n = 0 for i = 1, 7 do if held(zs[i]) then n = n + 1 end end
  equal(n, 5, "catfish: the hole takes five")
  check(not held(zs[8]), "catfish: a boss is not on the menu")
  equal(gear.count().puppets, 1, "catfish: something is circling in there")
  near(lost(zs[8]), 0, .01, "catfish: nothing has happened to the boss yet")
end)
pass(.65)
step(function()
  local up = 0 for i = 1, 7 do if held(zs[i]) and lift(zs[i]) > 100 then up = up + 1 end end
  equal(up, 5, "catfish: five ride up on it")
  near(lost(zs[8]), 3, .05, "catfish: the boss is bitten for three units")
  equal(dead(), 0, "catfish: not dead yet")
end)
pass(.7)
step(function() local n = 0 for i = 1, 7 do if held(zs[i]) and lift(zs[i]) < -1000 then n = n + 1 end end equal(n, 5, "catfish: gulp, five gone") end)
pass(1.7)
step(function() equal(dead(), 5, "catfish: five were swallowed") equal(kills, 5, "catfish: they count as kills") equal(restored("catfish"), 3, "catfish: the rest are fine") end)
pass(1.5)
step(function() nothing_left("catfish") end)
set({{"dexa_weak", 600, 0}})
shoot("catfish")
pass(4.6)
step(function() equal(dead(), 1, "catfish: a lone one is swallowed too") end)
pass(.8)
set(crowd("dexa_weak", 3, 650))
shoot("catfish")
pass(1.9)
step(function() check(held(zs[1]), "catfish: in its mouth") D.stop_all() end)
pass(.3)
step(function() equal(restored("catfish cut short"), 3, "catfish cut short: alive") nothing_left("catfish cut short") end)

---------------------------------------------------------------- saturn
set({{"dexa_tough", 420, 0}, {"dexa_tough", 0, 420}, {"dexa_boss", -460, 0}})
step(function() dex_gun("saturn") end)
pass(.8)
step(function() alive() dex_fire() end)
local first, t0 = {}, nil
pass(.5)
step(function() alive() dex_fire() end)
pass(.3)
step(function() equal(p().EquippedWeapons[1].CurrentAmmo, 4, "saturn: a second pull while it is on costs nothing") equal(#D.runs, 1, "saturn: one ring") end)
step(function()                                              -- put them in the ring ourselves: two inside, one outside
  alive()
  for i, spot in ipairs({{200, 0}, {0, 200}, {-600, 0}}) do
    local l = zs[i].e.z:K2_GetActorLocation()
    local q = zc_ahead(spot[1], spot[2])
    zs[i].e.z:K2_SetActorLocation({X = q.X, Y = q.Y, Z = l.Z}, false, {}, true)
  end
end)
pass(.4)
step(function() for i = 1, 3 do zs[i].hp = hp(zs[i].e) end t0 = bus.now alive() end)
pass(2)
step(function()
  alive()
  local secs = bus.now - t0                                   -- the game's own time: a busy machine runs it slower
  near(lost(zs[1]) / secs, 1, .25, "saturn: about one unit a second")
  near(lost(zs[2]) / secs, 1, .25, "saturn: on the other side too")
  near(lost(zs[3]), 0, .01, "saturn: out of reach, out of harm")
  note("saturn units in secs", string.format("%.2f %.2f %.1f", lost(zs[1]), lost(zs[2]), secs))
end)
pass(7)
step(function() alive() nothing_left("saturn after eight seconds") restored("saturn") end)
set({{"dexa_weak", 500, 0}})
shoot("saturn")
pass(6)
step(function() alive() equal(dead(), 1, "saturn: a lone walker is sliced on arrival") D.stop_all() end)
pass(.3)
step(function() nothing_left("saturn cut short") end)

---------------------------------------------------------------- satellite
set({{"dexa_tough", 450, 0}, {"dexa_tough", 750, 40}, {"dexa_tough", 850, -40}, {"dexa_tough", 700, 420}, {"dexa_boss", 800, 60}})
pin({{0, 450, 0}, {0, 750, 40}, {0, 850, -40}, {0, 700, 420}, {0, 800, 60}})
step(function() note("satellite positions", table.concat((function() local t, l = {}, p():K2_GetActorLocation() for i = 1, 5 do t[i] = string.format("%d,%d", math.floor(zs[i].e.x - l.X), math.floor(zs[i].e.y - l.Y)) end return t end)(), " | ")) end)
shoot("satellite")
pass(1.4)
step(function() alive() near(lost(zs[1]) + lost(zs[2]), 0, .01, "satellite: nothing before the delay is over") end)
pass(2)
step(function()
  alive()
  for i = 1, 3 do near(lost(zs[i]), 2, .05, "satellite: " .. i .. " on the line takes two units") end
  near(lost(zs[5]), 2, .05, "satellite: the boss on the line too")
  near(lost(zs[4]), 0, .01, "satellite: off the line is safe")
end)
pass(1.5)
step(function() nothing_left("satellite") restored("satellite") end)
set({{"dexa_weak", 700, 0}})
shoot("satellite")
pass(3.4)
step(function() equal(dead(), 1, "satellite: a lone one dies") D.stop_all() end)
pass(1)
set({{"dexa_tough", 700, 0}})
shoot("satellite")
pass(1.9)
step(function() alive() D.stop_all() end)
pass(1.2)                                                    -- a zombie the beam threw is still in the air
step(function() restored("satellite cut short") nothing_left("satellite cut short") end)

---------------------------------------------------------------- trapdoor
local function on_the_door()
  set({{"dexa_tough", 620, 0}, {"dexa_tough", 620, 100}, {"dexa_tough", 620, -100}, {"dexa_tough", 720, 50}, {"dexa_tough", 720, -50}, {"dexa_tough", 700, 420}})
  pin({{0, 520, 0}, {0, 520, 100}, {0, 520, -100}, {0, 620, 50}, {0, 620, -50}, {0, 600, 420}})
end
on_the_door()
shoot("trapdoor")
pass(1.3)
step(function()
  alive()
  local n = 0 for i = 1, 6 do if held(zs[i]) and lift(zs[i]) < -300 then n = n + 1 end end
  check(n >= 4 and n <= 6, "trapdoor: they are gone through the floor", n)
  local where = {} for i = 1, 6 do local l = p():K2_GetActorLocation() where[i] = string.format("%d,%d", math.floor(zs[i].e.x - l.X), math.floor(zs[i].e.y - l.Y)) end
  note("trapdoor crowd", table.concat(where, " | "))
  near(lost(zs[1]), 0, .01, "trapdoor: falling does not hurt")
end)
pass(1.2)
step(function()
  alive()
  local n = 0 for i = 1, 6 do if held(zs[i]) and lift(zs[i]) > 40 then n = n + 1 end end
  check(n >= 2, "trapdoor: coming out of the sky", n)
end)
pass(1.6)
step(function()
  alive()
  local n = 0
  for i = 1, 6 do local l = lost(zs[i]) if l > .5 then n = n + 1 near(l, 1, .05, "trapdoor: one unit, once") end end
  check(n >= 5, "trapdoor: hurt on landing", n)
end)
pass(1.5)
step(function() equal(restored("trapdoor"), 6, "trapdoor: all back on their feet") nothing_left("trapdoor") end)
-- a lone one, a boss next to it, and the mission ending halfway
set({{"dexa_weak", 620, 0}, {"dexa_boss", 650, 260}})
pin({{0, 600, 0}, {0, 610, 190}})
shoot("trapdoor")
pass(1)
step(function() alive() check(held(zs[1]), "trapdoor: the lone one falls") check(not held(zs[2]), "trapdoor: the boss does not") end)
pass(3.6)
step(function()
  equal(dead(), 1, "trapdoor: a lone ordinary one dies of the landing")
  near(lost(zs[2]), 1, .05, "trapdoor: it lands on the boss")
end)
pass(1.5)
on_the_door()
shoot("trapdoor")
pass(1.5)
step(function() alive() check(held(zs[1]), "trapdoor: underground") D.stop_all() end)
pass(.3)
step(function() equal(restored("trapdoor cut short"), 6, "trapdoor cut short: alive and above ground") nothing_left("trapdoor cut short") end)
on_the_door()
shoot("trapdoor")
pass(2.55)
step(function() alive() D.stop_all() end)
pass(1.2)                                                    -- one that has just landed is still being knocked about by the hit
step(function() restored("trapdoor cut short in the air") nothing_left("trapdoor cut short in the air") end)

step(function()
  zc_quiet(true)
  check(next(zcore.bus.errors) == nil, "no errors", next(zcore.bus.errors))
end)
