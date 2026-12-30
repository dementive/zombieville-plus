-- Helpers for tests of Uncle Dex's guns. A test starts with:   assert(loadfile(ZMOD .. "/tests/dex_kit.lua", "t", _ENV))()   dex_start()
-- dex_start()                  load the pack, quiet, in a mission (two steps: the library says "level" just after loading)
-- dex_gun(id)                  in slot 1 and in the hand (inside a step)
-- dex_crowd(n, dist, level)    n zombies in a loose bunch `dist` ahead, walking at us (inside a step; give them a few seconds to climb out)
-- dex_fire()                   one pull of the trigger at the nearest zombie (inside a step)
-- dex_film(id, name, seconds)  the whole show of one gun, filmed from the game's own camera (call outside a step)
function dex_start()
  step(function() zc_load({"dex"}) end)
  wait(2)
  step(function()
    check(not zcore.dex.failed, "every gun file loads", zcore.dex.failed)
    zc_quiet(true)
    zombies.define("dex_dummy", {health = 1})
    for _, id in ipairs(zcore.dex.order) do zcore.dex.S.own[id] = true end
    zcore.dex.S.carry = {"", "", "", ""}
  end)
end
function dex_gun(id)
  zcore.dex.carry(id, 1)
  player():SR_ReadyWeapon(0)
end
function dex_crowd(n, dist, level)
  for i = 1, n do
    local side = ((i % 3) - 1) * 130 + (i % 2) * 40
    zombies.spawn("dex_dummy", zc_ahead((dist or 700) + math.floor((i - 1) / 3) * 110, side), {level = level or 3, hurry = .2})     -- walkers: sprinters are on the player before the shot
  end
end
function dex_fire()
  local p, gear = player(), require("zcore.gear")
  local here = p:K2_GetActorLocation()
  local e = gear.near(here, 2500)[1]
  local yaw = e and math.deg(math.atan(e.y - here.Y, e.x - here.X)) or p:K2_GetActorRotation().Yaw
  local r = {Pitch = 0, Yaw = yaw, Roll = 0}
  p.desiredFacing = r
  p:SR_FireWeapon(0, r)
end
function dex_film(id, name, seconds, o)
  o = o or {}
  step(function() zc_quiet(true) dex_gun(id) player().CurrentHealth = player().MaxHealth end)
  wait(1)
  step(function() dex_crowd(o.n or 9, o.dist or 800) end)
  wait(o.settle or 4)
  step(function()
    local d = zcore.dex.guns[id]
    zcore.bus.after(.3, dex_fire)
    for i = 2, o.shots or 1 do zcore.bus.after(.3 + (i - 1) * (o.gap or 1), dex_fire) end
  end)
  clip(name or id, seconds or 5)
  wait(o.after or 1)
end
