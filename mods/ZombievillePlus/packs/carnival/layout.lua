-- The Carnevil is a wheel (docs/plans/carnevil.svg; one unit = one tile). Everything turns around a giant merry-go-round:
-- hub (r 1.75), square (3.25), five slices with five floors (to 6.05), the rails (6.62), the wall (7.05). Spokes of stalls part the slices.
-- All places are written as p(angle, radius): 0 = up, clockwise. A yaw is the direction a front looks: angle + 180 = at the hub, 180 = at the camera.
local zcore = ...
local layout = zcore.layout
local L = {center = {9, 8}, disc = 1.75, square = 3.25, slice = 6.05, rail = 6.62, wall = 7.05, spokes = {36, 108, 180, 252, 324}}
local C = L.center
local function p(a, r) local k = math.rad(a) return C[1] + math.sin(k) * r, C[2] - math.cos(k) * r end
local function at(a, r, ...) local c, w = p(a, r) return {c, w, ...} end
L.p = p
-- the drawing: open ground wherever the wheel reaches, forest around it
L.grid = {}
for r = 1, 15 do local t = {} for c = 1, 17 do
  local dx, dy = math.max(0, math.abs(c - C[1]) - .5), math.max(0, math.abs(r - C[2]) - .5)
  t[c] = math.sqrt(dx * dx + dy * dy) < 7.12 and "," or "x"
end L.grid[r] = table.concat(t) end

---------------------------------------------------------------- the grounds, top one first
-- Only the big brown ring is cut by the library; everything on it is a piece of a circle and built directly in rides.lua (ground_jobs).
L.surfaces = {{name = "boardwalk", texture = "pave_boards.jpg", areas = {{8.32, 15.3, 9.68, 19}}},      -- the way out into the forest: known to the library so that no tree stands on it
  {name = "ring", texture = "pave_trodden.jpg", areas = {{circle = C, r = 7.15}}}}
L.floors = {                                                       -- {from, to, picture}
  {-33, 33, "pave_stars.jpg"}, {39, 105, "pave_swirl.jpg"}, {111, 177, "pave_plates.jpg"}, {183, 249, "pave_gingham.jpg"}, {255, 321, "pave_mud.jpg"}}
L.gate = {from = 13.55, to = 19, width = 1.3}                      -- the boards on which the visitors cross the rails
L.barriers = {layout.arc(C, L.wall, 0, 360)}

---------------------------------------------------------------- places the rides use (rides.lua)
L.carousel = {C[1], C[2]}                                          -- the old carousel is the axle of the disc
L.switch   = at(202, 2.9, 180)
L.cannon   = at(-24, 5.05, 156)  L.cannon_pad = at(-30.5, 4.7)  L.bullseye = at(156, 2.55)      -- over the merry-go-round, to the other side of the square
L.stage    = at(27.5, 5.2, 204)  L.stage_pad = at(28, 4.4)           -- right against the stalls: a gap there would be a trap, and the lane beside the tent gets wide
L.funhouse = at(72, 4.95, 228, 1.6)                                -- the last number: how big
L.arena    = {c = 0, r = 0, yaw = 324, wide = 3, deep = 2}  L.arena.c, L.arena.r = p(144, 4.68)
L.gallery  = at(252, 5.15, 162)
L.striker  = at(36, 3.52, 216)   L.striker_pad = at(36, 2.98)
L.fireworks = {at(36, 5.98, 216), at(108, 5.98, 198), at(252, 5.98, 162), at(324, 5.98, 144)}     -- one at the outer end of every spoke
L.track    = {start = 60}                                          -- where the ghost train is when you arrive
L.cages    = {at(288, 5.4, 110, 1.4, "paw"), at(306, 5.35, 126, 1.4, "grab"), at(299, 4.15, 118, 1.4, "paw")}      -- the open side looks into the camp, and something reaches out of it
L.popper   = at(216, 4.45, 170, 1.35)  L.popper_switch = at(207.5, 3.72, 180)
L.jacks    = {at(57, 3.95, 215, 1.1), at(93, 4.05, 205, 1.1), at(52, 5.45, 200, 1.1)}

---------------------------------------------------------------- landmarks and stalls
L.props = {{"c/big_top", C[1], 3.2, 180, scale = 1.15}, {"c/carousel_base", C[1], C[2], 0, why = "the axle of the wheel"}}
local function put(name, a, r, yaw, o) local q = at(a, r, yaw) table.insert(q, 1, "c/" .. name) for k, v in pairs(o or {}) do q[k] = v end L.props[#L.props+1] = q end
local function group(why, list) for _, q in ipairs(list) do put(q[1], q[2], q[3], q[4], {scale = q[5], up = q.up, row = true, why = why}) end end
put("cannon", -24, 5.05, 156) put("stage", 27.5, 5.2, 204) put("funhouse", 72, 4.95, 228, {scale = 1.6}) put("gallery", 252, 5.15, 162)
L.props[#L.props+1] = {"c/arena", L.arena.c, L.arena.r, L.arena.yaw}
put("strength", 36, 3.52, 216, {row = true})
-- the spokes: stalls shoulder to shoulder, each spoke with its gap somewhere else. Fronts look down the screen, what they sell stands giant on the roof.
group("spoke", {
  {"fortune", 324, 5.2, 234}, {"masks", 324, 3.88, 234, 1.2},
  {"hoops", 36, 4.62, 126, 1.2}, {"darts", 36, 5.29, 126, 1.2},
  {"cans", 108, 3.86, 198, 1.2}, {"candy", 108, 5.3, 198, 1.2},
  {"lemonade", 252, 3.72, 162, 1.2}})
for _, a in ipairs({36, 108, 252, 324}) do -- and over every spoke hangs its chain of lights
  put("mast", a, 3.32, a, {scale = 1.25, row = true, why = "spoke"}) put("mast", a, 5.8, a, {scale = 1.25, row = true, why = "spoke"}) put("chain", a, 4.56, a + 90, {up = 130, row = true, why = "light chain, high above"}) end

-- SNACK ATTACK: two kitchens at the rim, the popcorn machine in the middle, and tables set around it for guests with a big appetite
put("popper", 216, 4.45, 170, {scale = L.popper[4]})
group("snack bar", {{"hotdogs", 204, 5.5, 60, 1.25}, {"prizes", 233, 5.55, 100, 1.2}, {"fries", 189.5, 5.45, 150, 1.15}, {"icecream", 188, 3.78, 180, 1.1},
  {"table_burger", 198, 4.5, 10}, {"table_cola", 229, 3.95, 40}, {"table_shade", 218, 5.55, 25}, {"table_shade", 239.5, 4.75, 70}})

-- FREAK WAGONS: a camp. The caravan and three cages stand in a circle around the fire, all of them looking at it
for i, w in ipairs(L.cages) do L.props[#L.props+1] = {i == 2 and "c/cage_b" or "c/cage", w[1], w[2], w[3] - 90, scale = w[4], row = true, why = "the wagons stand around the fire"} end
group("camp", {{"caravan", 267, 5.3, 5, 1.3}, {"campfire", 282, 4.3, 20}, {"washline", 264, 4.15, 165}, {"covered", 312, 4.5, 150, .95},
  {"cage_small", 277.5, 5.65, 120}, {"hay", 275, 5.9, 30}, {"hay", 321.3, 5.78, 54}})

-- FUNHOUSE: mirrors and boxes that are not what they seem, all of them turned to whoever comes from the square
for _, w in ipairs(L.jacks) do L.props[#L.props+1] = {"c/jack_box", w[1], w[2], w[3], scale = w[4], row = true, why = "surprise"} end
group("mirrors", {{"mirror", 46.5, 4.55, 205, 1.15}, {"mirror", 60, 5.72, 200, 1.15}, {"mirror", 88, 5.55, 215, 1.15}, {"mirror", 101, 4.75, 200, 1.15}, {"blocks", 44.5, 5.75, 200, .95}, {"blocks", 100, 5.72, 225, .95}})

-- BIG TOP: what the artists left lying around, left and right of the entrance, and ropes for a queue that nobody stands in any more
group("artists", {{"rope", 7.4, 3.62, 90}, {"rope", -7.4, 3.62, 90}, {"podium", 17.5, 3.72, 0}, {"trunk", -17.5, 3.72, 160}, {"shots", -29.5, 5.75, 20}})

-- BUMPER CARS: the man who runs it, and tires where the drivers miss the corner
group("bumpers", {{"cabin", 172.5, 3.95, 180, 1.15}, {"tires", 116.5, 5.72, 27}, {"tires", 162.5, 5.78, 72}})

-- the rails, the gate and its two warning lights
for i = 0, 23 do put("rail_arc", i * 15, L.rail, i * 15, {row = true, why = "rails"}) end
put("arch", 180, 6.12, 180, {scale = 1.5})
put("signal", 169, 6.22, 180, {row = true, why = "crossing"}) put("signal", 191, 6.22, 180, {row = true, why = "crossing"})
-- the forest closes the circle: trees along its edge, none on the path
layout.along(L.props, "Tree", layout.arc(C, 7.62, 8, 352), {every = .62, start = .2, scale = 1.05, skip = {{9, 15.6, 1.05}}})

---------------------------------------------------------------- light: every slice has its own colour. {column, row, height, colour, reach, strength}
local function light(a, r, up, color, reach, power) local c, w = p(a, r) L.lights[#L.lights+1] = {c, w, up, color, reach, power} end
L.lights = {}
for i = 0, 5 do light(30 + i * 60, 2.55, 300, {1, .72, .40}, 1000, 4.5) end                      -- the square: warm and bright all around
light(-15, 4.3, 330, {1, .50, .24}, 1050, 6)     light(15, 4.3, 330, {1, .50, .24}, 1050, 6)      -- big top: gold on red
light(56, 4.5, 330, {.60, .24, 1}, 1100, 8)      light(90, 4.7, 300, {1, .20, .66}, 1000, 7)      -- funhouse: violet and pink
light(130, 4.6, 380, {.40, .80, 1}, 1150, 9)     light(158, 4.6, 380, {.40, .80, 1}, 1150, 9)     -- bumper cars: cold, the brightest
light(202, 4.6, 330, {1, .60, .18}, 1050, 6)     light(230, 4.5, 330, {1, .60, .18}, 1050, 6)     -- snacks: amber
light(283, 4.7, 240, {.40, 1, .22}, 820, 3.4)                                                     -- wagons: one sick green lamp, the rest is dark
light(180, 6.2, 330, {1, .52, .26}, 850, 4)

---------------------------------------------------------------- arriving, crates
L.arrive = {at(180, 2.1), at(140, 2.5), at(222, 2.5), at(180, 3.9)}  -- everybody lands in front of the merry-go-round and looks at it
L.crates = {at(172, 5.6, 82), at(131, 5.75, 41), at(16, 5.85, 106), at(-16, 5.85, 74), at(82, 5.8, 172), at(44, 3.85, 134), at(187, 4.65, 277), at(243, 5.7, 333), at(275, 3.65, 5), at(315, 5.7, 45)}      -- none in the rink: the cars would drive through it
return L
