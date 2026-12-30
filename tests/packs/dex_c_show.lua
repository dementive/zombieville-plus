-- Films of Uncle Dex's guns, batch c, from the game's own camera: compactor, sun, ufo, hand. And each one in the hand.
--   python tools/ztest.py run tests/packs/dex_c_show.lua --mode hidden --start mission --timeout 600
assert(loadfile(ZMOD .. "/tests/dex_kit.lua", "t", _ENV))()
dex_start()
step(function()                                    -- a stretch of open street
  local p = player()
  local l = p:K2_GetActorLocation()
  p:K2_SetActorLocation({X = -7756, Y = -4423, Z = l.Z}, false, {}, true)
end)
wait(2)
for _, id in ipairs({"compactor", "sun", "ufo", "hand"}) do
  step(function() zc_quiet(true) dex_gun(id) player().CurrentHealth = player().MaxHealth end)
  wait(1.2)
  step(function() player().desiredFacing = {Pitch = 0, Yaw = 75, Roll = 0} end)
  wait(1)
  step(function()
    local p = player()
    look(p:K2_GetActorLocation(), {dist = 420, yaw = p:K2_GetActorRotation().Yaw + 130, pitch = 24, fov = 32})
    hud(false)
  end)
  wait(1)
  shot(id .. "_in_hand")
  step(function() look_normal() hud(true) end)
  wait(.5)
end
-- groups of zombies down the street (screen right), then one pull of the trigger
local function film(id, seconds, groups, settle)
  step(function() zc_quiet(true) dex_gun(id) player().CurrentHealth = player().MaxHealth end)
  wait(1.2)
  step(function()
    local l = player():K2_GetActorLocation()
    local dx, dy = .28, .96
    for _, g in ipairs(groups) do
      for i = 1, g.n do
        local far = g.dist + math.floor((i - 1) / 3) * g.deep
        local side = ((i % 3) - 1) * g.wide + (i % 2) * 40
        zombies.spawn("dex_dummy", {X = l.X + dx * far - dy * side, Y = l.Y + dy * far + dx * side, Z = l.Z}, {level = 3, hurry = .07})
      end
    end
  end)
  wait(settle or 2.3)
  step(function() player().CurrentHealth = player().MaxHealth zcore.bus.after(.2, dex_fire) end)
  clip(id, seconds)
  wait(3)
end
film("compactor", 4.4, {{n = 5, dist = 420, deep = 90, wide = 110}, {n = 9, dist = 780, deep = 90, wide = 100}}, 2.4)
film("sun", 6.4, {{n = 12, dist = 480, deep = 140, wide = 120}})
film("ufo", 9.6, {{n = 18, dist = 380, deep = 90, wide = 130}})
film("hand", 4, {{n = 15, dist = 430, deep = 90, wide = 130}})
step(function() local k, v = next(zcore.bus.errors) check(k == nil, "no errors", tostring(k) .. " " .. tostring(v)) end)
