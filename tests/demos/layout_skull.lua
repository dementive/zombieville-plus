-- The skull from docs/plans/graves.svg laid out with zcore.layout, ground only: proof that any shape can be built. --mode hidden --start mission
step(function() zc_load({})
  local L, W, H = zcore.layout, 17, 17
  local skull = L.curve({{9,1.3},{12.4,1.9},{15,4.2},{15.6,7.2},{14.8,9.6},{14.3,11},{12.6,11.7},{12.5,13.4},{12,15.6},{9,16.3},{6,15.6},{5.5,13.4},{5.4,11.7},{3.7,11},{3.2,9.6},{2.4,7.2},{3,4.2},{5.6,1.9}}, true)
  local teeth = {}
  for i = 0, 8 do local a = (i - 4) / 4 local x = 9 + a * 2.75
    if i ~= 2 and i ~= 7 then local y = 12.35 - a * a * .5 teeth[#teeth+1] = {x - .24, y - .45, x + .24, y + .45} end
    if i ~= 4 then local y = 14.4 - a * a * .75 teeth[#teeth+1] = {x - .24, y - .45, x + .24, y + .45} end
  end
  zcore.maps.define("skull_demo", {name = "Skull", hidden = true, turn = 0, grid = (function() local g = {} for r = 1, H do g[r] = (","):rep(W) end return g end)(),
    look = {rain = false, ground = {texture = ZMOD .. "/mods/ZombievillePlus/packs/graves/art/map/ground_graves.png"}, sun = {strength = 1.6, color = {.75, .7, 1}, pitch = -55, yaw = -40}, sky = {strength = 10, color = {.7, .6, 1}}, fog = {density = .004}},
    surfaces = {
      {name = "teeth", texture = "pave_concrete.png", areas = teeth, round = .14, kerb = {width = 14, height = 26}},
      {name = "eyes", texture = "pave_packed_snow.png", areas = {{poly = L.blob({6, 7.95}, 1.45, 1.15, 5)}, {poly = L.blob({12, 7.95}, 1.45, 1.15, 9)}}},
      {name = "sockets", texture = "pave_asphalt.png", around = "eyes", by = .3, areas = {{poly = {{9,9},{9.85,10.7},{9,10.35},{8.15,10.7}}}}, lines = {{width = .5, {9.2,1.6},{8.5,2.7},{9.6,3.6},{8.7,4.7},{9.3,5.6},{8.2,6.6}}}},
      {name = "bone", texture = "pave_gravel.png", areas = {{poly = skull}}, kerb = {width = 26, height = 14}},
    }, barriers = {skull}, arrive = {{9, 13.4}}})
end)
wait_for(function() return bus.in_mission end, 8, "mission")
step(function() zc_quiet(true) zc_guns(false) hud(false) zcore.maps.build("skull_demo") end)
wait_for(function() return zcore.maps.live and zcore.maps.live.ready end, 60, "map")
step(function() zcore.maps.enter(1) end) wait(2)
step(function() look(zcore.maps.at(9, 9), {dist = 17500, pitch = 89.5, yaw = 0, fov = 50}) zcore.maps.light({rain = false, sun = {strength = 3, pitch = -60, yaw = -50, color = {1, 1, 1}}, sky = {strength = 14}, fog = {density = 0}}) hud(false) end) wait(1) shot("plan")
step(function() look(zcore.maps.at(9, 12), {dist = 2600, pitch = 42, yaw = 0, fov = 55}) zcore.maps.light(zcore.maps.live.def.look) hud(false) end) wait(.7) shot("mouth")
step(function() look(zcore.maps.at(6.6, 7.6), {dist = 2400, pitch = 42, yaw = 0, fov = 55}) hud(false) end) wait(.7) shot("eye")
-- the invisible wall holds along the curve
step(function() look_normal() local p = zcore.maps.at(13.2, 6) player():K2_SetActorLocation({X = p.X, Y = p.Y, Z = p.Z + 70}, false, {}, true) walk = LoopInGameThreadAfterFrames(1, function() player():AddMovementInput({X = 0, Y = 1, Z = 0}, 1, true) end) end)
wait(5)
step(function() CancelDelayedAction(walk) local y = (player():K2_GetActorLocation().Y - zcore.maps.at(1, 1).Y) / 500 + 1 note("stopped_at_column", y) check(y > 13.6 and y < 15.8, "the curved wall stops the player", y) end)
step(function() local e = {} for k, v in pairs(bus.errors) do e[#e+1] = k .. " x" .. v end equal(#e, 0, "no errors: " .. table.concat(e, " | ")) end)
