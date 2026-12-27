-- The opening flight over a new map: a real landing by helicopter, seen from above, then down to the player; once left alone and once skipped with a key.
-- Run with --mode hidden --start town --timeout 240
local MAP, PACK = "area52", "area52"
local cam, t0, h0
step(function() local r = zc_load({PACK}) check(next(r.failed) == nil, "pack loads", next(r.failed) and select(2, next(r.failed))) cam = zcore.camera zcore.maps.no_flight = false zcore.maps.choose(MAP) end)
wait_for(function() return bus.in_town and zcore.maps.live and zcore.maps.live.ready end, 60, "the map")
wait(1) step(function() deploy() bus.on("map_enter", function() t0 = os.clock() end) end)
wait_for(function() return cam.flying() end, 60, "the flight")
step(function() h0 = player().CurrentHealth player().CurrentHealth = h0 - 20 end) local d0 step(function() d0 = bus.now end) wait_for(function() return bus.now - d0 > 1.3 end, 10, "the picture") shot("above")
step(function() check(player().CurrentHealth >= h0, "nobody can be hurt", player().CurrentHealth) check(player().CameraBoom.TargetArmLength > 8000, "high up", player().CameraBoom.TargetArmLength) god(true) end)
clip("flight", 5)
wait_for(function() return not cam.flying() end, 10, "the landing")
step(function() note("seconds", os.clock() - t0) near(player().CameraBoom.TargetArmLength, 2000 * cam.get().zoom, 30, "normal distance again") near(player().TopDownCameraComponent.FieldOfView, 35, .5, "normal lens again")
  local o = player().CameraBoom.TargetOffset near(math.abs(o.X) + math.abs(o.Y), 0, 1, "over the player again") check(not zcore.input.grabbed(), "the controls are free") end)
wait(.6) shot("landed")
local at step(function() god(true) local l = player():K2_GetActorLocation() at = {l.X, l.Y} end)
press("W", 1) step(function() local l = player():K2_GetActorLocation() check(math.abs(l.X - at[1]) + math.abs(l.Y - at[2]) > 100, "walks with W afterwards", math.abs(l.X - at[1]) + math.abs(l.Y - at[2])) end)
-- skipped with a key
step(function() check(zcore.maps.show_from_above() == nil and cam.flying(), "starts again") end) wait(1)
press("SpaceBar", .1) wait(.7)
step(function() check(not cam.flying(), "a key skips it") local e = {} for k, v in pairs(bus.errors) do e[#e+1] = k .. " x" .. v end equal(#e, 0, "no errors: " .. table.concat(e, " | ")) end)
