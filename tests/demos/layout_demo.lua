-- A small town square built only with zcore.layout and the game's own parts: the worked example for docs/MAPS.md. --mode hidden --start mission
LAYOUT_DEMO = function(zcore)
  local layout, props = zcore.layout, {}
  local W, H = 14, 11
  -- 1. the plan: one main street from left to right, a ring behind the square, the square in the middle
  local surfaces = {
    {name = "street", texture = "pave_cobble.png", kerb = {width = 16, height = 8},
      lines = {{width = 1.7, {-4, 8}, {19, 8}}, {width = 1.4, {3.5, 8}, {3.5, 3.4}, {10.5, 3.4}, {10.5, 8}}}},
    {name = "walk", texture = "pave_slabs.png", around = "street", by = .42},
    {name = "square", texture = "pave_brick.png", areas = {{4.6, 4.5, 9.4, 6.9}}},
  }
  -- 2. buildings in rows along the streets, doors to the street, a path to every door
  for i, h in ipairs{"House1A", "House2A", "House3A", "House1A", "House2A"} do props[#props+1] = {h, 2.4 + i * 1.7, 1.55, 180} end
  -- 3. things in rhythm along the street
  layout.along(props, "StreetLight", {{.5, 8}, {14, 8}}, {every = 2.2, side = 1, off = 1.03, start = 1})
  layout.along(props, "Tree", {{4.4, 4.3}, {9.6, 4.3}}, {every = 1.3, start = .65, scale = .8})
  -- 4. groups: a bench always comes with its bin and its lamp
  local seat = layout.set("seat", {{"Bench", 0, 0, 90}, {"MallTrashcan", .3, 0, 180}, {"Shrub2", -.32, 0, 0}})
  layout.put(props, seat, 5.6, 4.8, 180) layout.put(props, seat, 8.4, 4.8, 180)
  props[#props+1] = {"StatueStand", 7, 5.7, 180, scale = 2, why = "centre of the square"}
  local wreck = layout.set("wreck", {{"Car_Compact", 0, 0, 75}, {"Barricade1", -.55, .1, 80}, {"TrafficCone", -.5, -.3}, {"TrafficCone", -.45, .4}, {"RoadFlare", -.75, .2}})
  layout.put(props, wreck, 12.3, 8, 180)
  zcore.maps.define("layout_demo", {name = "Demo Square", hidden = true, turn = 0, grid = (function() local g = {} for r = 1, H do g[r] = ("."):rep(W):gsub("%.", ",") end return g end)(),
    surfaces = surfaces, props = props, fences = {{from = {3, .8}, to = {12, .8}}}, arrive = {{7, 8}}})
end
if not step then return end
local bad, num
step(function() zc_load({}) LAYOUT_DEMO(zcore) bad, num = zcore.layout.check(zcore.maps.defs.layout_demo) for i, b in ipairs(bad) do note("complaint_" .. i, b) end note("numbers", num) end)
wait_for(function() return bus.in_mission end, 8, "mission")
step(function() zc_quiet(true) zc_guns(false) hud(false) zcore.maps.build("layout_demo") end)
wait_for(function() return zcore.maps.live and zcore.maps.live.ready end, 60, "map")
step(function() note("surface_strips", zcore.maps.live.surfaces) zcore.maps.enter(1) zcore.maps.light({rain = false, sun = {strength = 2.4, pitch = -55, yaw = -60}, sky = {strength = 13}, fog = {density = 0}}) end)
wait(2)
step(function() look(zcore.maps.at(7.5, 6), {dist = 11000, pitch = 89.5, yaw = 0, fov = 50}) hud(false) end) wait(1) shot("plan")
step(function() look(zcore.maps.at(7, 5.8), {dist = 2600, pitch = 45, yaw = 0, fov = 55}) hud(false) end) wait(.6) shot("square")
step(function() look(zcore.maps.at(10.5, 7.6), {dist = 900, pitch = 35, yaw = 20, fov = 55}) hud(false) end) wait(.6) shot("kerb")
step(function() look_normal() hud(true) end) wait(.6) shot("game")
step(function() local e = {} for k, v in pairs(bus.errors) do e[#e+1] = k .. " x" .. v end equal(#e, 0, "no errors: " .. table.concat(e, " | ")) end)
