-- Films of Uncle Dex's guns 7 to 11 from the game's own camera, plus each gun in the hand.
--   python tools/ztest.py run tests/packs/dex_b_show.lua --mode hidden --start mission --timeout 600
-- ONLY = {"chicken"} before loading films just those.
assert(loadfile(ZMOD .. "/tests/dex_kit.lua", "t", _ENV))()
dex_start()
local function clean()
  step(function()
    zcore.dex.stop_all()
    local gear = require("zcore.gear")
    for _, e in ipairs(gear.crowd()) do zombies.kill({z = e.z}, "explode") end
    player().CurrentHealth = player().MaxHealth
  end)
  wait(6.5)
end
local wanted = ONLY or {"shrink", "chicken", "penguin", "pinball", "pause"}
-- walkers, as the game brings them (the kit's sprinters are on top of the player before the shot lands)
local function walkers(n, dist, hurry)
  for i = 1, n do
    local side = ((i % 3) - 1) * 140 + ((i * 7) % 5) * 18 - 36
    zombies.spawn("dex_dummy", zc_ahead(dist + math.floor((i - 1) / 3) * 130 + (i % 3) * 30, side), {level = 3, hurry = hurry or .2})
  end
end
local function film(id, seconds, o)
  step(function() zc_quiet(true) dex_gun(id) player().CurrentHealth = player().MaxHealth end)
  wait(1)
  step(function() walkers(o.n, o.dist, o.hurry) end)
  wait(o.settle or 2.6)
  step(function()
    zcore.bus.after(.4, dex_fire)
    for i = 2, o.shots or 1 do zcore.bus.after(.4 + (i - 1) * o.gap, dex_fire) end
  end)
  clip(id, seconds)
  wait(1)
end
local FILM = {
  shrink  = function() film("shrink", 7, {n = 6, dist = 480, settle = 2.2}) end,
  chicken = function() film("chicken", 6.5, {n = 9, dist = 500, settle = 2.2, hurry = .12, shots = 2, gap = .9}) end,
  penguin = function() film("penguin", 6.5, {n = 9, dist = 800, settle = 2.2, hurry = .12, shots = 4, gap = .5}) end,
  pinball = function() film("pinball", 5, {n = 9, dist = 500, settle = 2.2, hurry = .12}) end,
  pause   = function()
    step(function() zc_quiet(true) dex_gun("pause") player().CurrentHealth = player().MaxHealth end)
    wait(1)
    step(function() walkers(10, 470, .2) end)
    wait(2.2)
    step(function()
      local gear = require("zcore.gear")
      zcore.bus.after(.5, dex_fire)
      for i = 0, 29 do
        zcore.bus.after(1.6 + i * .13, function()                      -- meanwhile: hose them down
          local l = gear.near(player():K2_GetActorLocation(), 2000)
          local e = l[1 + math.floor(i / 8) % math.max(1, #l)]
          if e then gear.hurt(e, gear.unit() * .28) end
        end)
      end
    end)
    clip("pause", 7.5)
    wait(1)
  end,
}
for _, id in ipairs(wanted) do
  clean()
  FILM[id]()
end
clean()
for _, id in ipairs(wanted) do
  step(function() dex_gun(id) end)
  wait(1.5)
  step(function()
    local p = player()
    look(p:K2_GetActorLocation(), {dist = 420, yaw = p:K2_GetActorRotation().Yaw + 55, pitch = 24, fov = 32})
    hud(false)
  end)
  wait(.8)
  shot(id .. "_in_hand")
  step(function() look_normal() hud(true) end)
  wait(.3)
end
step(function() check(next(zcore.bus.errors) == nil, "no errors", next(zcore.bus.errors)) end)
