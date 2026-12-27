-- Mount Kill-a-man-jaro, "Thin Ice": a frozen lake IS the map. Every piece is our own (art/map_src/frost.py), so is the ground (art/map_src/frost_paving.py).
-- features.lua = what the mountain does to you (and what you can do with it), natives.lua = who lives here (art/creature_src/frost.py).
--
-- ONE SENTENCE: a mountain lake with a Christmas tree on its island; walk round it on the shore and you are slow and cornered, cut across and the ice cracks
-- behind you. Sketch: docs/plans/frost.svg, the numbers: shape.lua (written by frost_paving.py together with the painted lake and run).
--   the lake      open, slippery, fast, dangerous. Three dark places where it is thin. The island in the middle is the only firm ground
--   the run       comes down from the gully in an S, crosses the shore and ends ON the lake: the avalanche will follow it
--   the lodges    upper and right shore: a narrow way between warm windows and the ice
--   the lift      from the station lower left straight over the lake, a pylon on the island, into the mouth of the skull
--   the road      along the bottom, the plow drives there
-- Ways round: shore path (cut by the run in the upper left) | station, road, pad | shore, ice, island, ice, shore in every direction
local zcore, pack = ...
local ID, FLOOR = "frost", 12
local layout = zcore.layout
local shape = assert(loadfile(pack.path .. "/shape.lua"))()
local sin, cos, rad = math.sin, math.cos, math.rad
-- where the special things stand: {col, row}; features.lua builds these itself because they move, blink, break or come alive
local L = {
  id = ID, floor = FLOOR, shape = shape,
  tree = {9.6, 7.8, 1.65},
  lift = {from = {3.4, 12.2}, to = {14.2, 1.18}, pylons = {{11.1, .9}, {7.4, 1}, {3.95, 1}, {2.2, .95}}},      -- pylons: {row, scale}
  plow = {12.4, 15.2}, road = layout.curve(shape.road),              -- where the plow is parked, and its way
  slide = {}, chute = {3.12, -.35},                                  -- the way of the avalanche: the run and a bit further onto the ice
  guns = {{2.2, 5.7}}, cocoa = {7.4, 13.2, 188},
  fires = {{6.1, 12.95, 0}, {13.25, 7.1, 90}, {7.25, 4.28, 0}, {11.4, 12.42, 0}},
  snowmen = {{14.95, 14.08, 188}, {14.6, 14.2, 172}, {14.24, 14.1, 183}, {13.72, 6.42, 205}},                 -- three wait for the bus, one sits at the fire (not his best idea)
  firm = {{12.35, 10.35, .5}, {12.78, 9.72, .42}, {11.35, 5.0, .5}},                      -- where somebody fishes the ice is thick: {col, row, radius}
  sirens = {{6.62, 2.72, 215}, {2.72, 7.6, 130}}, flags = {{2.42, 2.95, 165}, {6.85, 4.35, 200}, {2.5, 4.75, 150}, {3.55, 8.15, 160}},      -- on both sides of the run
  horn = {2.12, 6.72, 90},
}
for i, p in ipairs(layout.curve(shape.run)) do L.slide[i] = p end
L.gates = {}                                                         -- slalom, left and right in turn
for i = 1, 6 do
  local k = math.floor(#L.slide * (.24 + i * .095)) local a, b = L.slide[k], L.slide[k + 2] local x, y = b[1] - a[1], b[2] - a[2] local l = math.sqrt(x * x + y * y) x, y = x / l, y / l
  local s = i % 2 == 0 and .42 or -.42
  L.gates[i] = {a[1] - y * s, a[2] + x * s, math.deg(math.atan(x, -y)), i % 2 == 0 and "gate_red" or "gate_blue"}
end
do local n = #L.slide local a, b = L.slide[n - 1], L.slide[n] local x, y = b[1] - a[1], b[2] - a[2] local l = math.sqrt(x * x + y * y) L.slide[n + 1] = {b[1] + x / l * .5, b[2] + y / l * .5} end

---------------------------------------------------------------- the ground: the plan without a single prop
local BANK = {texture = "frost_pave_bank.png", width = 34, height = 17}               -- what the plow and the wind pushed aside
local shore, lake, island = layout.curve(shape.shore, true), layout.curve(shape.lake, true), layout.curve(shape.island, true)
local holes, once = {}, shape.big * 500                              -- once: the lake and the run are one picture each
for i, h in ipairs(shape.holes) do holes[i] = {poly = layout.blob({h[1], h[2]}, h[3], h[4], i + 3, .16)} end
local surfaces = {
  {name = "pad", texture = "frost_pave_pad.png", tile = 1000, areas = {{circle = shape.pad, r = .6}}},
  {name = "island", texture = "frost_pave_snow.png", kerb = {texture = "frost_pave_bank.png", width = 40, height = 14}, areas = {{poly = island}}},
  {name = "lake", texture = "frost_pave_lake.png", tile = once, kerb = {texture = "frost_pave_bank.png", width = 30, height = 12}, areas = {{poly = lake}}},
  {name = "lake edge", texture = "frost_pave_bank.png", around = "lake", by = .30},
  {name = "run", texture = "frost_pave_run.png", tile = once, lines = {layout.with(layout.curve(shape.run), {width = 2})}},
  {name = "road middle", texture = "frost_pave_bank.png", lines = {layout.with(layout.curve(shape.road), {width = .11})}},      -- what lies between the wheels
  {name = "road", texture = "frost_pave_asphalt.png", kerb = BANK, lines = {layout.with(layout.curve(shape.road), {width = 1})}},
  {name = "terrace", texture = "frost_pave_deck.png", kerb = {texture = "frost_pave_bank.png", width = 26, height = 12}, areas = {{poly = {{7.35, 2.0}, {10.75, 1.85}, {10.82, 2.78}, {9.4, 2.9}, {7.42, 3.02}}}}},
  {name = "path", texture = "frost_pave_trod.png", lines = {layout.with(layout.curve(shape.path), {width = .75})}},
  {name = "shore", texture = "frost_pave_snow.png", kerb = BANK, areas = {{poly = shore}}},
}

---------------------------------------------------------------- what stands on it
local props, smoke, warm = {}, {}, {}
local function add(...) for _, p in ipairs({...}) do p.up = p.up or FLOOR props[#props+1] = p end end
-- a building at its angle; chimney = {forward, right, height} in its own metres, warmth = {forward, radius}
local glow = {}                                                    -- warm light on the snow in front of windows and fires: {col, row, half width, half depth, yaw}
local function house(name, c, r, yaw, chimney, warmth, scale, light)
  add({"f/frost_" .. name, c, r, yaw, scale = scale, why = "on the shore, front to the lake"})
  local f, k = {sin(rad(yaw)), -cos(rad(yaw))}, .2 * (scale or 1)
  if chimney then smoke[#smoke+1] = {c + k * (f[1] * chimney[1] + f[2] * chimney[2]), r + k * (f[2] * chimney[1] - f[1] * chimney[2]), chimney[3] * (scale or 1)} end
  if light then glow[#glow+1] = {c + k * (f[1] * light[1] + f[2] * light[2]), r + k * (f[2] * light[1] - f[1] * light[2]), light[3], light[4], yaw} end
  if warmth then warm[#warm+1] = {c + k * f[1] * warmth[1], r + k * f[2] * warmth[1], warmth[2]} end
end
house("lodge", 8.95, 1.38, 176, {-1, -3, 660}, {4.4, 420}, 1.4, {4.3, 1.7, 330, 260}) house("chalet_a", 12.02, 2.05, 190, {-.7, 1.2, 580}, nil, 1, {3.4, .3, 250, 190})                                    -- upper shore: THE lodge, and a small neighbour
house("chalet_b", 15.45, 5.0, 254, {-.9, -1.9, 510}, nil, 1, {3.6, 0, 300, 190}) house("sauna", 15.75, 7.6, 264, {-.7, 0, 380}, {3, 260}, 1, {2.4, 0, 200, 170}) house("gingerhouse", 15.6, 10.4, 284, nil, nil, 1, {2.3, 0, 200, 170})      -- right shore
house("rental", 1.86, 9.5, 95, nil, nil, 1, {1.8, 0, 240, 150})                                       -- left shore, on the way to the lift
add({"f/frost_cocoa", L.cocoa[1], L.cocoa[2], L.cocoa[3], why = "between path and ice"}) smoke[#smoke+1] = {L.cocoa[1], L.cocoa[2], 420}
L.smoke, L.warm, L.glow = smoke, warm, glow

---------------------------------------------------------------- groups: every one is a place where something was going on
local function group(why, list) for _, q in ipairs(list) do add({"f/frost_" .. q[1], q[2], q[3], q[4], scale = q[5], why = why}) end end
group("lunch on the terrace of the lodge", {{"terrace_table", 7.78, 2.52, 20}, {"terrace_table", 8.5, 2.58, 70}, {"terrace_table", 10.36, 2.4, 140}, {"garland", 8.12, 2.96, 177}, {"garland", 10.32, 2.8, 172}, {"skirack", 11.1, 2.35, 184}})
group("market around the tree", {{"stall_a", 8.82, 7.12, 172}, {"stall_c", 10.12, 7.12, 190}, {"stall_b", 10.68, 7.78, 236}, {"garland", 8.76, 8.58, 219}, {"garland", 9.98, 8.88, 162}})
group("ice fishing", {{"fishing", 12.35, 10.35, 315}, {"icetent", 12.78, 9.72, 296}, {"fishing", 11.35, 5.0, 204}})
group("ski rental: what came back", {{"skirack", 1.84, 10.42, 95}, {"sled", 1.98, 8.62, 62}})
group("lift: the queue", {{"barrier", 4.35, 12.0, 50}, {"snowcar", 4.72, 12.78, 82}})
group("bus stop", {{"busstop", 15.36, 14.22, 180}, {"bench", 15.76, 14.16, 180}})
group("behind the sauna: wood", {{"woodpile", 15.92, 8.24, 264}})
group("light on the path", {{"lamppost", 14.98, 6.35, 250}, {"lamppost", 14.72, 10.7, 290}, {"lamppost", 9.9, 14.22, 180}, {"lamppost", 2.86, 11.75, 60}, {"signpost", 14.3, 13.3, 200}})

---------------------------------------------------------------- what lies around it: the mountain above, forest on the other sides, the road goes on
local road = layout.curve(shape.road)
local function away(line, c, r)                                      -- distance in tiles to a line
  local best = 99
  for i = 1, #line - 1 do
    local a, b = line[i], line[i + 1] local x, y = b[1] - a[1], b[2] - a[2]
    local k = math.max(0, math.min(1, ((c - a[1]) * x + (r - a[2]) * y) / math.max(1e-6, x * x + y * y)))
    best = math.min(best, math.sqrt((c - a[1] - x * k) ^ 2 + (r - a[2] - y * k) ^ 2))
  end
  return best
end
add({"f/frost_chute", 3.12, -.35, 180, scale = 1.35, why = "the gully"}, {"f/frost_skullcave", 14.32, 1.06, 224.4, why = "end of the lift"})
for _, q in ipairs({{"ridge_b", 3.6, -3.35, 180}, {"ridge_a", -4.3, -1.3, 162}, {"ridge_a", 11.3, -2.45, 183}, {"ridge_b", 19.4, -1.6, 204},                  -- the mountainside, the gully cuts into it
  {"crag_b", .5, .5, 160}, {"crag_a", 6.0, -.95, 180}, {"crag_b", 16.75, .35, 215}, {"crag_a", 18.6, 2.6, 245}, {"crag_a", -.7, 3.0, 110}}) do add({"f/frost_" .. q[1], q[2], q[3], q[4], why = "the mountain"}) end
-- the edge of the forest: three rows of trees that follow the shore; behind them it is dense
local free = {{3.1, .2, 1.75}, {14.4, .9, 1.7}, {8.95, 1.1, 2.7}, {12.02, 1.9, .85}, {15.45, 5, .95}, {15.8, 7.6, .75}, {15.65, 10.4, .8}, {1.75, 9.5, .6}, {.5, .5, 1.1}, {16.75, .35, 1.1}, {18.6, 2.6, 1.2}, {-.7, 3, 1.2}}
for ring, o in ipairs({{.60, .62, .9}, {1.22, .70, 1.1}, {1.88, .72, 1.25}}) do
  local from = #props
  for i, p in ipairs(layout.along(props, "f/frost_pine", shore, {every = o[2], off = o[1], start = o[2] * ring * .3, side = -1, skip = free, up = FLOOR})) do
    p.scale = o[3] * (1 + .16 * sin(i * 2.4 + ring))
    p[2], p[3] = p[2] + .15 * sin(i * 1.9 + ring * 2), p[3] + .15 * sin(i * 3.1 + ring)          -- a forest, not a fence
    if p[3] > 15.5 then p[1], p.scale = "f/frost_pine_b", p.scale * .62 elseif i % 3 == ring % 3 then p[1], p.scale = "f/frost_pine_b", p.scale * 1.15 end      -- low in front of the camera
  end
  for i = #props, from + 1, -1 do if away(road, props[i][2], props[i][3]) < .78 or props[i][3] < .2 then table.remove(props, i) end end
end
local n = 0
for r = 1, 20.5, 1.75 do for c = -6, 24.5, 1.8 do
  n = n + 1
  local x, y = c + (r / 1.75 % 2 < 1 and .45 or -.45) + .2 * sin(n * 2.3), r + .2 * sin(n * 3.7)
  if away(shore, x, y) > 2.75 and away(road, x, y) > 1.55 and (x < 1 or x > 17 or y > 16.5) and y > 1.2 + .25 * math.max(0, x - 17) and not (x > 17 and x < 20 and y < 4) and not (x < .8 and x > -2.2 and y < 4.3) then
    add({n % 2 == 0 and "f/frost_woods_a" or "f/frost_woods_b", x, y, n * 90 % 360, row = true, scale = .92 + .12 * sin(n * 1.3)})
  end
end end

---------------------------------------------------------------- tiles only where somebody can walk: zombies climb out of every tile, also beyond the wall
local function within(c, r)
  local yes, j = false, #shore
  for i = 1, #shore do local a, b = shore[i], shore[j] if (a[2] > r) ~= (b[2] > r) and c < (b[1] - a[1]) * (r - a[2]) / (b[2] - a[2]) + a[1] then yes = not yes end j = i end
  return yes
end
local grid = {}
for r = 1, 16 do
  local l = {}
  for c = 1, 17 do local n = 0 for i = -2, 2 do for j = -2, 2 do if within(c + i * .24, r + j * .24) then n = n + 1 end end end l[c] = n > 0 and "," or " " end
  grid[r] = table.concat(l)
end
local def = zcore.maps.define(ID, {
  name = "Mount Kill-a-man-jaro", blurb = "Fresh powder. Fresh corpses. No refunds.",
  icon = pack.art("map/icon.png"), folder = pack.art("map"), turn = 0, margin = 7, outside = " ",
  grid = grid, surfaces = surfaces, barriers = {shore},
  flight = {at = {9.2, 8.2}, tiles = 15.5, pitch = -80, hold = 1.7, secs = 3.2},      -- the lake with the lit tree, then down to the pad
  arrive = {shape.pad, {13.44, 12.7}},                                              -- one landing place: the lake and the tree lie in front of you
  crates = {{14.05, 2.65, 90}, {15.75, 6.4, 180}, {15.85, 9.0, 180}, {15.55, 12.2, 180}, {2.05, 7.75, 0}, {1.75, 13.95, 0}, {2.35, 4.0, 0}, {10.5, 8.42, 90}, {9.8, 12.35, 90}, {16.2, 14.2, 180}},
  look = {ground = {texture = pack.art("map/frost_pave_forest.png")}, rain = false,
          sun = {color = {.52, .64, 1}, strength = 1.5, pitch = -48, yaw = 38}, sky = {color = {.50, .62, 1}, strength = 6}, fog = {density = .03, color = {.035, .07, .14}}},
  props = props,
})
-- zcore.layout asks every surface for its distance at every grid point, several times. Here the outlines are long, so: remember the answers,
-- and far from an edge take the one of the nearest 2 m point (a distance changes by no more than the way you go). Seconds instead of a minute.
local STEP, WIDE, x0, y0 = layout.STEP, 200, (.5 - def.margin) * 500, (.5 - def.margin) * 500
for _, e in ipairs(layout.solve(def)) do
  local exact, known, near = e.own, {}, e.spec.name == "lake" and 260 or 90      -- the lake edge is measured from the lake
  local function ask(x, y) local k = x * 1048576 + y local d = known[k] if not d then d = exact(x, y) known[k] = d end return d end
  function e.own(x, y)
    if (x - x0) % STEP ~= 0 or (y - y0) % STEP ~= 0 then return exact(x, y) end
    local a, b = math.floor(x / WIDE + .5) * WIDE, math.floor(y / WIDE + .5) * WIDE
    local d, far = ask(a, b), math.sqrt((x - a) ^ 2 + (y - b) ^ 2)
    if d - far > near then return d - far elseif d + far < -near then return d + far end
    return ask(x, y)
  end
  def.exact = def.exact or {} def.exact[e.name] = exact
end

local F = {L = L, def = def, within = within}
pack.inside = F                                              -- for tests
for _, f in ipairs({"features", "natives"}) do assert(loadfile(pack.path .. "/" .. f .. ".lua"))(zcore, pack, F) end
