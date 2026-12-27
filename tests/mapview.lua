-- Pictures for judging the LAYOUT of a map: the whole plan from straight above, then five places from the player's camera height.
-- Made for tools/mapview.py, which fills in MAP and PACKS.
MAP, PACKS = MAP or "carnevil", PACKS or {"carnival"}
step(function() local l = zc_load(PACKS) check(next(l.failed) == nil, "packs load") end)
wait_for(function() return bus.in_mission end, 8, "mission")
step(function() local bad, n = zcore.layout.check(zcore.maps.defs[MAP]) for i, b in ipairs(bad) do note("complaint_" .. i, b) end note("numbers", n) end)
step(function() zc_quiet(true) zc_guns(false) hud(false) zcore.maps.build(MAP) end)
wait_for(function() return zcore.maps.live and zcore.maps.live.ready end, 60, "map")
step(function() zcore.maps.enter(1) end)
wait(2.5)
step(function()
  local d = zcore.maps.live.def local m = zcore.maps.at((d.w + 1) / 2, (d.h + 1) / 2)
  look(m, {dist = 1.1 * 500 * math.max(d.w, d.h * 16 / 9) / (2 * math.tan(math.rad(25))), pitch = 89.5, yaw = 0, fov = 50}) hud(false)
  zcore.maps.light({rain = false, sun = {strength = 3, pitch = -62, yaw = -60, color = {1, 1, 1}}, sky = {strength = 14}, fog = {density = 0}})      -- the plan in plain light
end)
wait(1) shot("plan")
step(function() zcore.maps.light(zcore.maps.live.def.look) end)
for i, f in ipairs({{.5, .5}, {.22, .25}, {.78, .25}, {.22, .75}, {.78, .75}}) do
  step(function() local d = zcore.maps.live.def look(zcore.maps.at(.5 + d.w * f[1], .5 + d.h * f[2]), {dist = 2300, pitch = 45, yaw = 0, fov = 55}) hud(false) end)
  wait(.6) shot("spot_" .. i)
end
