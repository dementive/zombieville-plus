-- Uncle Dex, batch c: Trash Compactor, Angry Sun, UFO Key Fob, Cosmic Backhand. On a crowd, on a lone zombie, on a boss, and
-- with the mission ending halfway.
--   python tools/ztest.py run tests/packs/dex_c.lua --mode null --start mission --timeout 300
assert(loadfile(ZMOD .. "/tests/dex_kit.lua", "t", _ENV))()
dex_start()
local D, gear, kills, money0
local function p() return player() end
local function calm() p().CurrentHealth = p().MaxHealth end
local function zombies_alive() return #gear.near(p():K2_GetActorLocation(), 4000) end
local function odd_scales()                                    -- zombie bodies that are not their own size, in every pool
  local g, n = UEHelpers.GetGameModeBase(), 0
  for _, k in ipairs({"BasicZombies", "FastZombies", "SlowZombies", "SpitterZombies", "BoomerZombies"}) do
    local a = g[k].PoolArray
    for i = 1, #a do
      local z = a[i]
      if z:IsValid() and z.Mesh:IsValid() and math.abs(z.Mesh.RelativeScale3D.X - 1) > .01 then n = n + 1 end
    end
  end
  return n
end
local function clean(label)
  local c = gear.count()
  equal(c.held, 0, label .. ": nobody is still held")
  equal(c.props, 0, label .. ": no props left")
  equal(#zcore.dex.runs, 0, label .. ": the shot is over")
  equal(odd_scales(), 0, label .. ": every zombie has its own size again")
  local k, v = next(zcore.bus.errors)
  check(k == nil, label .. ": no errors", tostring(k) .. " " .. tostring(v))
end
local function crowd(n, dist, o)
  o = o or {}
  for i = 1, n do
    zombies.spawn(o.type or "dex_dummy", zc_ahead(dist + math.floor((i - 1) / 3) * (o.deep or 90), ((i % 3) - 1) * (o.wide or 110)), {level = 3, hurry = .05})
  end
end
local function fire()                                          -- along the street: straight ahead
  local r = {Pitch = 0, Yaw = 0, Roll = 0}
  p().desiredFacing = r
  p():SR_FireWeapon(0, r)
end
local function ammo() return p().EquippedWeapons[1].CurrentAmmo end
local function reset(gun)
  step(function() zc_quiet(true) calm() end)
  wait(1.5)
  step(function() dex_gun(gun) kills = 0 calm() end)
  wait(1.2)
end

step(function()
  D, gear = zcore.dex, require("zcore.gear")
  zombies.define("dex_boss", {health = 60, boss = true, aura = false})
  zcore.bus.on("dex_kill", function() kills = (kills or 0) + 1 end, "test")
  local l = p():K2_GetActorLocation()
  p():K2_SetActorLocation({X = -7756, Y = -4423, Z = l.Z}, false, {}, true)
  for _, id in ipairs({"compactor", "sun", "ufo", "hand"}) do
    local d = D.guns[id]
    check(d, id .. " is there")
    for _, f in ipairs({"art/map/dex_" .. id .. ".lua", "art/map/dex_" .. id .. ".png", "art/icons/dex_" .. id .. ".png"}) do
      local h = io.open(ZMOD .. "/mods/ZombievillePlus/packs/dex/" .. f, "rb")
      check(h, id .. ": " .. f)
      if h then h:close() end
    end
  end
  equal(D.guns.compactor.price, 45000, "compactor price") equal(D.guns.compactor.ammo, 7, "compactor ammo")
  equal(D.guns.sun.price, 40000, "sun price") equal(D.guns.sun.ammo, 8, "sun ammo")
  equal(D.guns.ufo.price, 50000, "ufo price") equal(D.guns.ufo.ammo, 3, "ufo ammo")
  equal(D.guns.hand.price, 45000, "hand price") equal(D.guns.hand.ammo, 6, "hand ammo")
end)

---------------------------------------------------------------- the compactor
reset("compactor")
step(function() crowd(5, 500) crowd(6, 900, {wide = 80}) end)
wait(2.6)
step(function() note("compactor_crowd", zombies_alive()) fire() end)
wait(6)
step(function()
  equal(ammo(), 6, "compactor: one shot used")
  check(kills >= 7, "compactor: five in the cube and the cube hit more", "kills " .. kills .. " left " .. zombies_alive())
  local low = 0
  local pool = FindFirstOf("BP_MoneyPool_C")
  pool.PoolArray:ForEach(function(_, el) local m = el:get() if m:IsValid() and m.IsLive and m:K2_GetActorLocation().Z < -5000 then low = low + 1 end end)
  equal(low, 0, "compactor: no money left under the world")
  clean("compactor crowd")
end)
reset("compactor")
step(function() crowd(1, 600) end)
wait(2.6)
step(fire)
wait(6)
step(function() equal(kills, 1, "compactor: a lone zombie goes in") equal(zombies_alive(), 0, "compactor: and stays gone") clean("compactor lone") end)
reset("compactor")
local boss, hp
step(function() crowd(1, 500, {type = "dex_boss"}) end)
wait(3)
step(function() boss = gear.near(p():K2_GetActorLocation(), 3000)[1] check(boss and boss.boss, "a boss is there") hp = gear.hp(boss) fire() end)
wait(.4)
step(function() equal(gear.count().held, 0, "compactor: a boss is not sucked in") end)
wait(5.5)
step(function()
  check(gear.alive(boss) and gear.hp(boss) < hp, "compactor: a boss is only hurt", tostring(hp) .. " -> " .. tostring(gear.hp(boss)))
  clean("compactor boss")
end)
reset("compactor")
step(function() crowd(6, 600) end)
wait(2.6)
step(fire)
wait(.5)
step(function() check(gear.count().held > 0, "compactor: halfway, somebody is in the drain") zcore.bus.emit("mission_end") end)
wait(.6)
step(function() check(zombies_alive() >= 3, "compactor: those not swallowed yet live on", zombies_alive()) clean("compactor ended halfway") end)

---------------------------------------------------------------- the sun
reset("sun")
step(function() crowd(12, 500, {deep = 110}) end)
wait(2.6)
step(fire)
wait(2)
step(function() check(kills >= 3, "sun: it cooks what it passes", kills) check(gear.count().props > 3, "sun: he is out there") end)
wait(5)
step(function() equal(ammo(), 7, "sun: one shot used") check(kills >= 9, "sun: most of the street", kills .. " left " .. zombies_alive()) clean("sun crowd") end)
reset("sun")
step(function() crowd(1, 600) end)
wait(2.6)
step(fire)
wait(7)
step(function() equal(kills, 1, "sun: a lone zombie fries") clean("sun lone") end)
reset("sun")
step(function() crowd(1, 500, {type = "dex_boss"}) end)
wait(3)
step(function() boss = gear.near(p():K2_GetActorLocation(), 3000)[1] hp = gear.hp(boss) fire() end)
wait(7)
step(function()
  check(gear.alive(boss) and gear.hp(boss) < hp - gear.unit(), "sun: a boss is cooked, not finished", tostring(hp) .. " -> " .. tostring(gear.hp(boss)))
  clean("sun boss")
end)
reset("sun")
step(function() crowd(6, 700) end)
wait(2.6)
step(fire)
wait(1)
step(function() zcore.bus.emit("mission_end") end)
wait(.6)
step(function() clean("sun ended halfway") end)

---------------------------------------------------------------- the UFO
reset("ufo")
local most, before
step(function() crowd(18, 480, {deep = 80}) end)
wait(2.8)
step(function() before = zombies_alive() fire() end)
wait(2.4)
step(function()
  equal(ammo(), 2, "ufo: one press used")
  check(gear.count().held > 0, "ufo: somebody is going up")
  zcore.dex.shoot(p(), "ufo", 0)                                 -- another press while it is here
  equal(ammo(), 3, "ufo: a second press gives the charge back")
  local n = 0
  for _, r in ipairs(zcore.dex.runs) do if not r.done then n = n + 1 end end
  equal(n, 1, "ufo: and there is still only one of them")
end)
wait(8)
step(function()
  note("ufo_taken", kills)
  check(kills >= 9 and kills <= 14, "ufo: takes a lot of them, never more than 14", kills .. " of " .. before)
  clean("ufo crowd")
end)
reset("ufo")
step(function() crowd(1, 600) end)
wait(2.6)
step(fire)
wait(10)
step(function() equal(kills, 1, "ufo: a lone zombie is taken") equal(zombies_alive(), 0, "ufo: for good") clean("ufo lone") end)
reset("ufo")
step(function() crowd(1, 500, {type = "dex_boss"}) end)
wait(3)
step(function() boss = gear.near(p():K2_GetActorLocation(), 3000)[1] hp = gear.hp(boss) fire() end)
wait(4)
step(function() equal(gear.count().held, 0, "ufo: a boss is too heavy") end)
wait(6)
step(function()
  check(gear.alive(boss) and gear.hp(boss) < hp, "ufo: a boss is only hurt", tostring(hp) .. " -> " .. tostring(gear.hp(boss)))
  clean("ufo boss")
end)
reset("ufo")
step(function() crowd(12, 500) end)
wait(2.6)
step(fire)
wait(2.7)
step(function() check(gear.count().held > 0, "ufo: halfway, somebody is in the beam") zcore.bus.emit("mission_end") end)
wait(.6)
step(function() check(zombies_alive() >= 6, "ufo: those not up yet live on", zombies_alive()) clean("ufo ended halfway") end)

---------------------------------------------------------------- the hand
reset("hand")
local far
step(function()
  crowd(9, 550, {deep = 80, wide = 90})
  far = zombies.spawn("dex_dummy", zc_ahead(600, 900), {level = 3, hurry = .05})
end)
wait(2.6)
step(fire)
wait(.7)
step(function() equal(kills, 0, "hand: a second of warning first") check(gear.count().props > 2, "hand: it is coming") end)
wait(1)
step(function() check(kills >= 8, "hand: everybody under it", kills) end)
wait(3.5)
step(function() equal(ammo(), 5, "hand: one shot used") equal(zombies_alive(), 1, "hand: whoever was far off is fine") clean("hand crowd") end)
reset("hand")
step(function() crowd(1, 700) end)
wait(2.6)
step(fire)
wait(5)
step(function() equal(kills, 1, "hand: a lone zombie gets the whole slap") clean("hand lone") end)
reset("hand")
step(function() crowd(1, 500, {type = "dex_boss"}) end)
wait(3)
step(function() boss = gear.near(p():K2_GetActorLocation(), 3000)[1] hp = gear.hp(boss) fire() end)
wait(5)
step(function()
  check(gear.alive(boss) and math.abs((hp - gear.hp(boss)) - 3 * gear.unit()) < .3 * gear.unit(), "hand: a boss takes the three units", tostring(hp) .. " -> " .. tostring(gear.hp(boss)) .. " unit " .. gear.unit())
  clean("hand boss")
end)
reset("hand")
step(function() crowd(6, 600) end)
wait(2.6)
step(fire)
wait(.6)
step(function() zcore.bus.emit("mission_end") end)
wait(1)
step(function() equal(kills, 0, "hand: called off before the slap") clean("hand ended halfway") end)
