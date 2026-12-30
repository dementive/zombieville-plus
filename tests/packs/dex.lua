-- Uncle Dex: the shared parts, on the Chrono Rifle.
--   python tools/ztest.py run tests/packs/dex.lua --mode null --start mission --timeout 120
local D, gear, got, zs, start, t0, z0
local function p() return player() end
step(function()
  zc_load({"dex"})
end)
wait(2)                                             -- the library says "level" and "mission" just after loading
step(function()
  D, gear = zcore.dex, require("zcore.gear")
  check(not D.failed, "every gun file loads", D.failed)
  check(D.guns.chrono, "the rifle is there")
  zc_quiet(true)
  zcore.money.add(100000)
  D.S.own, D.S.carry = {}, {"", "", "", ""}
  local before = zcore.money.get()
  for _, it in ipairs(D.items()) do if it.label == D.guns.chrono.title then check(it.price == 30000, "has its price") zcore.money.spend(it.price) it.buy() end end
  check(D.S.own.chrono, "bought") equal(zcore.money.get(), before - 30000, "money taken")
  equal(D.S.carry[2], "chrono", "goes into slot 2 by itself")
  D.carry("chrono", 1)
  p():SR_ReadyWeapon(0)
end)
wait(1)
step(function()
  local w = p().EquippedWeapons[1]
  equal(D.holding(p(), 0), "chrono", "in slot 1")
  equal(w.DisplayName:ToString(), "Chrono Rifle", "name")
  equal(w.CurrentAmmo, 12, "ammo") equal(w.Damage, 0, "the borrowed gun is harmless")
  check(w.RHandMesh.bHiddenInGame, "its model is hidden")
  local rec for _, r in pairs(D.live) do rec = r end
  check(rec and #rec.parts > 0, "ours is on the hand")
  p():SR_ReadyWeapon(1)
end)
wait(1)
step(function()
  local rec for _, r in pairs(D.live) do rec = r end
  check(rec and rec.shown == false, "put away with the other weapon out")
  p():SR_ReadyWeapon(0)
  zombies.define("dex_dummy", {health = 40})
  zs = zombies.spawn("dex_dummy", zc_ahead(1100, 0), {level = 3, hurry = 2})
end)
-- fire while it is still walking in: one that has stood at the player for four seconds has nowhere to go back to
wait_for(function()
  local e, l = gear.near(p():K2_GetActorLocation(), 2000)[1], p():K2_GetActorLocation()
  return e and (e.x - l.X) ^ 2 + (e.y - l.Y) ^ 2 < 600 ^ 2
end, 30, "it comes close")
step(function()
  local e = gear.near(p():K2_GetActorLocation(), 2000)[1]
  check(e, "a zombie walking at us")
  got = e
  start = math.sqrt((e.x - p():K2_GetActorLocation().X) ^ 2 + (e.y - p():K2_GetActorLocation().Y) ^ 2)
  local here, l = p():K2_GetActorLocation(), e.z:K2_GetActorLocation()
  local yaw = math.deg(math.atan(l.Y - here.Y, l.X - here.X))
  t0, z0 = zcore.bus.now, {e.x, e.y}
  p().desiredFacing = {Pitch = 0, Yaw = yaw, Roll = 0}
  p():SR_FireWeapon(0, {Pitch = 0, Yaw = yaw, Roll = 0})
end)
wait(1.6)
step(function()
  local l = p():K2_GetActorLocation()
  local d = math.sqrt((got.x - l.X) ^ 2 + (got.y - l.Y) ^ 2)
  note("rewind", string.format("%.0f -> %.0f in %.2f s of game time, held=%s health=%.2f", start, d, zcore.bus.now - t0, tostring(got.hold ~= nil), (gear.hp(got) or -1) / gear.unit()))
  check(d > start + 150, "it went back", string.format("%.0f -> %.0f", start, d))
  equal(p().EquippedWeapons[1].CurrentAmmo, 11, "one shot used")
end)
wait(2)
step(function()
  D.carry("chrono", 0)
  equal(D.S.carry[1], "", "left at home")
  check(next(zcore.bus.errors) == nil, "no errors", next(zcore.bus.errors))
end)
