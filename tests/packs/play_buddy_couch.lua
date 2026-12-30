-- Pack play, step 6 with two players on one screen, played from town: the hired help turns up and is paid for, follows, the golden
-- crate hands a wonder gun to whoever walks in, the second player's kills level the second player's gun, and all of it is gone after.
--   python tools/ztest.py run tests/packs/play_buddy_couch.lua --mode null --start town --timeout 400
local UEHelpers = require("UEHelpers")
local K, P, a, b, B, W, R, had, z1
local function who() local _, ps, here = K.all() a, b = ps[1], ps[2] return here end
local function stand(p, at) p:K2_SetActorLocation({X = at.X, Y = at.Y, Z = (at.Z or 0) + 90}, false, {}, true) end
local function shoot(p, slot, z)
  local x, y = p:K2_GetActorLocation(), z:K2_GetActorLocation()
  local r = {Pitch = 0, Yaw = math.deg(math.atan(y.Y - x.Y, y.X - x.X)), Roll = 0}
  p.desiredFacing = r
  p.EquippedWeapons[slot + 1].CurrentAmmo = 50
  p:SR_FireWeapon(slot, r)
end

step(function()
  zc_load({"couch", "play"})
  K, P = zcore.packs.loaded.couch.api, zcore.packs.loaded.play.api
  B, W, R = P.buddy, P.wonder, P.progress
  P.powers.chance, P.powers.soda_chance, P.powers.flavor_chance = 0, 0, 0
  W.chance = 0
  local s = R.save
  s.guns, s.medals, s.pets, s.dog = {}, {}, {}, 0
  P.save.mode, P.save.way, P.save.start, P.save.buddy, P.save.wonder = "classic", "endless", "own", "cop", true
  zombies.define("k6", {base = "Basic", chance = 0, health = .1})
  zc_guns(false)
  HEAL = true
  bus.every(.1, function() if HEAL and who() then for _, p in ipairs({a, b}) do if not p.IsDead then p.CurrentHealth = math.max(p.CurrentHealth, 60) end end end end)
  K.join()
end)
wait_for(function() return K.on and who() ~= nil and town_ready() end, 60, "both in town")
wait(4)
step(function()
  who()
  zcore.money.add(5000)
  had = zcore.money.get()
  local c = FindFirstOf("BP_MissionStartCircle_C"):K2_GetActorLocation()
  stand(a, {X = c.X, Y = c.Y + 50}) stand(b, {X = c.X, Y = c.Y - 50})
end)
wait_for(function() return bus.in_mission and B.now() ~= nil end, 60, "out, with the hired help")
step(function()
  zombies.natural = false zc_quiet(true)
  who()
  equal(B.now().id, "cop", "Officer Dumpling came along")
  check(had - zcore.money.get() >= B.fee - 200, "and was paid", had - zcore.money.get())
  local at = a:K2_GetActorLocation()
  stand(b, {X = at.X, Y = at.Y - 150, Z = at.Z - 90})
end)
wait(2)
step(function()
  who()
  local at = a:K2_GetActorLocation()
  check((B.now().x - at.X) ^ 2 + (B.now().y - at.Y) ^ 2 < 500 ^ 2, "he stands by the first player")
  local at2 = b:K2_GetActorLocation()
  W.drop({X = at2.X + 500, Y = at2.Y, Z = at2.Z - 90})
  check(W.lying() ~= nil, "a golden crate")
end)
wait(.5)
step(function() who() local c = W.lying().at stand(b, c) end)
wait(2)
step(function()
  who()
  local got, other
  for slot = 0, 3 do got = got or W.holding(b, slot) other = other or W.holding(a, slot) end
  check(got ~= nil, "the second player has a wonder gun", got)
  check(other == nil, "and the first does not", other)
end)
-- the second player's kills are their own gun's
step(function()
  who()
  P.guns.set(b, 0, 1, 12, 12)
  b:SR_ReadyWeapon(0)
end)
wait(1.5)
step(function()
  who()
  local at, to = b:K2_GetActorLocation(), a:K2_GetActorLocation()
  local d = B.now()
  d.body:SetVisibility(true, true)
  d.wait = 60                                   -- the officer holds fire for this one
  z1 = zombies.spawn("k6", {X = at.X - 450, Y = at.Y, Z = at.Z - 90}, {level = 3})
end)
wait(3.5)
step(function() who() B.now().wait = 60 shoot(b, 0, z1.z) end)
wait(1)
step(function() equal(R.kills(1), 1, "one kill on the pistol") check(z1.z.ZombieState ~= 2, "it was shot") end)
step(function()
  R.night().kills = 99
  had = zcore.money.get()
  local at = a:K2_GetActorLocation()
  z1 = zombies.spawn("k6", {X = at.X - 450, Y = at.Y, Z = at.Z - 90}, {level = 3})
  B.now().wait = 0
end)
wait(8)
step(function()
  check(z1.z.ZombieState ~= 2, "the officer got this one")
  equal(R.kills(1), 1, "and it is nobody's mastery")
  check(R.medals("old")["1"], "bronze, once for the team")
  check(zcore.money.get() - had >= R.MEDALS[1].pay, "paid")
end)
step(function()
  check(#zcore.bus.errors == 0, "no errors", zcore.bus.errors[1])
  bus.emit("mission_end", false)
  check(B.now() == nil and W.lying() == nil, "nothing left over")
  P.save.buddy = "none"
  local s = R.save
  s.guns, s.medals, s.pets, s.dog = {}, {}, {}, 0
end)
