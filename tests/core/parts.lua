-- The game's own parts on our maps: other colours (paint), and fences that stop bullets and bites like the game's do.
-- Run with --mode hidden --start mission --timeout 200
local C, r = nil, {}
local function fence(x, y) return zcore.maps.at(x, y, 62) end
step(function() zc_load({})
  local g = {} for i = 1, 14 do g[i] = (","):rep(14) end
  zcore.maps.define("t_parts", {name = "t", grid = g, turn = 0, margin = 1, outside = "X", arrive = {{7, 8}},
    props = {{"House1A", 2, 2, 180}, {"House1A", 3.4, 2, 180, paint = {ShingleColor = {.75, .8, .88}, SidingColor = {.2, .28, .36}, WoodSidingColor = {.2, .28, .36}, TrimColor = {.6, .65, .7}, light = {1, .55, .2}}},
      {"House2B", 5, 2, 180, paint = {ShingleColor = {.12, .05, .16}, SidingColor = {.16, .2, .13}, WoodSidingColor = {.16, .2, .13}, TrimColor = {.05, .05, .05}, DoorColor = {.3, .03, .02}, light = {.25, 1, .2}}},
      {"House3C", 6.7, 2, 180, paint = {ShingleColor = {.4, .1, .06}, SidingColor = {.5, .42, .3}, light = false}},
      {"Car_Van", 8.3, 2.3, 60, paint = {PaintColor = {.2, .9, .3}}}, {"Slide", 9.3, 2.3, 150, paint = {Param = {.2, .05, .4}}}, {"Bench", 10, 2.3, 180}, {"FenceA", 10.6, 2.3, 180, paint = {TrimColor = {.4, .1, .1}}}},
    fences = {{from = {4, 5}, to = {6, 5}, part = "PrivacyFence"}, {from = {8, 5}, to = {10, 5}, part = "GraveyardFence"}, {from = {11, 5}, to = {13, 5}, part = "ChainlinkFence"}, {from = {1.2, 6}, to = {1.2, 4}, part = "GraveyardFence"}}})
  zombies.define("t_slow", {base = "Basic", speed = .01, chance = 0}) zombies.define("t_walk", {base = "Basic", health = 50, damage = 0, chance = 0}) zcore.maps.build("t_parts") end)
wait_for(function() return zcore.maps.live.ready end, 30, "map")
step(function() zc_quiet(true) zc_guns(false) zcore.maps.enter() hud(false) look(zcore.maps.at(5.5, 2.4, 60), {dist = 2600, yaw = 0, pitch = 38, fov = 50}) end) wait(1) shot("houses")
step(function() look(zcore.maps.at(3.2, 2.2, 150), {dist = 1300, yaw = 0, pitch = 25, fov = 50}) end) shot("houses_close")
step(function() look(zcore.maps.at(7, 5, 60), {dist = 3000, yaw = 0, pitch = 38, fov = 50}) end) shot("fences")
for i, f in ipairs({{"PrivacyFence", 5, bullets = false, bites = false}, {"GraveyardFence", 9, bullets = true, bites = true}, {"ChainlinkFence", 12, bullets = true, bites = true}}) do
  local rec, n, t0, bites, far = nil, 0, nil, 0, -1e9
  step(function() player():K2_SetActorLocation(fence(f[2] + .1, 5.8), false, {}, true) rec = zombies.spawn("t_slow", fence(f[2] + .1, 4.2), {level = 1}) end)
  wait_for(function() return rec.z.ZombieState == 2 end, 5, "up")
  for k = 1, 6 do step(function() if rec.z.ZombieState == 2 then n = n + 1 zc_shoot(1, rec.z) zc_guns(false) end end) wait(.25) end
  step(function() check((rec.z.ZombieState ~= 2) == f.bullets, f[1] .. ": bullets " .. (f.bullets and "go through" or "stop"), n) zc_quiet(true) end) wait(.5)
  step(function() player():K2_SetActorLocation(fence(f[2] + .1, 5.09), false, {}, true) rec = zombies.spawn("t_walk", fence(f[2] + .1, 4.5), {level = 1, on_bite = function() bites = bites + 1 end}) t0 = os.clock() end)
  wait_for(function() if rec.z.ZombieState == 2 then far = math.max(far, zcore.maps.at(1, 5).X - rec.z:K2_GetActorLocation().X) end return os.clock() - t0 > 6 end, 9, "bites")
  step(function() note(f[1], string.format("bites %d, zombie got %.0f past the fence", bites, far)) check((bites > 0) == f.bites, f[1] .. ": " .. (f.bites and "it bites through the bars" or "no bites through it"), bites)
    check(far < 0, f[1] .. ": the zombie stays on its side", far) zc_quiet(true) end) wait(.4)
end
step(function() local e = {} for k, v in pairs(bus.errors) do e[#e+1] = k .. " x" .. v end equal(#e, 0, "no errors inside the library: " .. table.concat(e, " | ")) end)
