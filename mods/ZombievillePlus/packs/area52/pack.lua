-- Area 52: The One They Forgot To Hide. A roadside diner, a gas station and a secret base that nobody bothered to hide.
-- Every building is our own (art/map_src/area52.py), every native too (art/creature_src/area52.py).
--   features.lua   what moves and what bites: the visitor, the truck, the searchlight, the missile, the puddles, the crop circle
--   natives.lua    who lives here
local zcore, pack = ...
-- THE CRASH (docs/plans/area52.svg; the numbers are the sketch's). The saucer did not land here. It came in from the upper right, went through the
-- hangar, tore the base open and stopped in its own crater. The army stands round it in a ring, everything faces inward. The road stops where the
-- crater begins, and the truck driver has not heard yet. The diner is still open.
--   Areas: the crater (three rings, darker towards the saucer) | the army ring | the glowing scar with its crystals | the torn hangar, one half on
--   each side of the scar | the end of the road with the diner | the missile in the upper left corner | the crop circle on the far right
--   Everything near the crater leans away from it. The army sits round it in groups: a fire, a kitchen, a plan. Nothing stands where nobody uses it.
local L = zcore.layout
local C = {6.6, 8.3}                                         -- the middle of everything
local W, H = 17, 14
local grid = {} for r = 1, H do grid[r] = (","):rep(W) end
-- a smooth line keeps only the corners you can see (3 % of a tile): the ground is measured against every one of them, and that is what takes time
local function thin(p)
  local keep = {[1] = true, [#p] = true}
  local function cut(a, b)
    local far, at = .03, nil
    local dx, dy = p[b][1] - p[a][1], p[b][2] - p[a][2] local d = dx * dx + dy * dy
    for i = a + 1, b - 1 do
      local k = d > 0 and math.max(0, math.min(1, ((p[i][1] - p[a][1]) * dx + (p[i][2] - p[a][2]) * dy) / d)) or 0
      local e = math.sqrt((p[i][1] - p[a][1] - dx * k) ^ 2 + (p[i][2] - p[a][2] - dy * k) ^ 2)
      if e > far then far, at = e, i end
    end
    if at then keep[at] = true cut(a, at) cut(at, b) end
  end
  cut(1, #p)
  local out = {} for i = 1, #p do if keep[i] then out[#out+1] = p[i] end end
  return out
end
local function round(points) return thin(L.curve(points, true)) end
-- uneven bands along a curve: half as wide as w1 at the first point and w2 at the last one, with a ragged edge
local function band(points, w1, w2, rag, seed)
  local line, left, right, q = L.curve(points), {}, {}, seed * 7919 + 13
  local function r() q = (q * 16807) % 2147483647 return q / 2147483647 - .5 end
  for i = 1, #line, 2 do
    local a, b, p = line[math.max(1, i - 1)], line[math.min(#line, i + 1)], line[i]
    local dx, dy = b[1] - a[1], b[2] - a[2] local d = math.sqrt(dx * dx + dy * dy) dx, dy = dx / d, dy / d
    local w = (w1 + (w2 - w1) * (i - 1) / (#line - 1)) / 2
    local s = (i % 4 < 2) and 1 or -1
    local l, k = w + s * rag * .5 + r() * rag, w - s * rag * .5 + r() * rag
    left[#left+1] = {p[1] - dy * l, p[2] + dx * l} table.insert(right, 1, {p[1] + dy * k, p[2] - dx * k})
  end
  for _, p in ipairs(right) do left[#left+1] = p end
  return left
end
local SCAR = {{18.2, .6}, {15, 2.6}, {12.2, 4.7}, {9.6, 6.4}, {7.2, 7.9}}       -- art/map_src/area52.py draws its glow along the same points
-- the rim: a low step of rock round the whole place. The scar and the road break through it
local rim = round({{.95, 1.9}, {2.2, .8}, {4.6, .95}, {6.4, 1.7}, {8.5, 1.85}, {10.1, 1.0}, {12.2, .9}, {13.6, 1.35}, {15.0, .9}, {16.9, 1.0}, {17.2, 2.4}, {16.9, 3.7}, {17.3, 5.3}, {16.8, 6.9}, {16.35, 8.3}, {16.7, 9.8},
  {17.2, 11.3}, {17.3, 13.0}, {16.4, 14.2}, {14.4, 13.95}, {12.2, 13.75}, {10.7, 13.4}, {9.2, 13.95}, {6.6, 14.3}, {4.2, 14.05}, {2.4, 13.1}, {1.2, 11.4}, {.7, 9.0}, {.75, 6.8}, {1.3, 5.0}, {1.3, 3.4}})
local surfaces = {                                                               -- first = on top
  {name = "scar", texture = "area52_pave_violet.png", areas = {{poly = band(SCAR, .85, 1.35, .22, 5)}}},
  {name = "burnt", texture = "area52_pave_burnt.png", areas = {{poly = band(SCAR, 1.6, 2.25, .3, 11)}}, kerb = {width = 26, height = 15, texture = "area52_pave_crumble.png"}},
  {name = "crater", texture = "area52_pave_ring_c.png", areas = {{poly = round({{6.6,5.68},{7.63,5.86},{8.47,6.29},{9.09,6.89},{9.32,7.84},{9.36,8.75},{9.26,9.61},{8.49,10.32},{7.62,10.79},{6.6,10.95},{5.62,10.9},{4.72,10.27},{4.04,9.6},{3.74,8.75},{3.77,7.82},{4.08,6.93},{4.68,6.23},{5.59,5.82}})}}, kerb = {width = 24, height = 14, texture = "area52_pave_crumble.png"}},
  {name = "scorched", texture = "area52_pave_ring_b.png", areas = {{poly = round({{6.6,4.25},{8.01,4.6},{9.42,5.16},{10.3,6.32},{10.59,7.62},{10.77,9.02},{10.34,10.34},{9.34,11.21},{8.13,12.16},{6.6,12.06},{5.13,12.02},{3.75,11.37},{2.87,10.3},{2.43,8.95},{2.59,7.58},{2.72,6.37},{3.71,5.26},{5.2,4.42}})}}, kerb = {width = 20, height = 11, texture = "area52_pave_crumble.png"}},
  {name = "road", texture = "area52_pave_road.png", areas = {{poly = {{12.25,10.42},{12.62,10.62},{13.3,10.76},{14.6,10.83},{16.3,10.74},{18,10.52},{22,10.4},{22,11.75},{18,11.87},{16.3,12.1},{14.6,12.18},{13.2,12.08},{12.42,11.98},{12.1,11.62},{12.44,11.3},{11.98,10.98}}}}, kerb = {width = 12, height = 5, texture = "area52_pave_crumble.png"}},
  {name = "ring", texture = "area52_pave_ring_a.png", areas = {{poly = round({{6.6,2.59},{8.73,3.1},{10.55,4.03},{11.82,5.75},{12.64,7.37},{12.62,9.25},{11.87,11.09},{10.32,12.54},{8.73,13.5},{6.6,13.75},{4.55,13.61},{2.9,12.5},{1.5,11.03},{1.0,9.21},{1.08,7.35},{1.4,5.54},{2.8,4.1},{4.67,3.0}})}}},
  {name = "stand", texture = "area52_pave_launch.png", areas = {{poly = thin(L.blob({3.15, 2.2}, 1.75, 1.0, 4, .16))}}},
  {name = "basin", texture = "area52_pave_basin.png", areas = {{poly = rim}}, kerb = {width = 95, height = 70, texture = "area52_pave_strata.png"}},
}
-- Where everything stands that moves, glows or bites (column, row, yaw). The features and the natives read this table and nothing else.
local plan = {
  wreck = {C[1], C[2], 238, model = "area52_saucer", scale = 1, r = 1.75}, orbit = 1090,   -- the junk circles so far from its middle (units)
  scar = {line = thin(L.curve(SCAR)), w1 = .85, w2 = 1.35},
  crystals = {{"crystal_a", 9.0, 5.35, 150}, {"crystal_b", 10.75, 7.1, 220}, {"crystal_c", 11.75, 3.75, 100}, {"crystal_b", 13.35, 4.95, 30}, {"crystal_a", 15.0, 3.75, 200, .85}, {"crystal_c", 13.55, 2.55, 0}, {"crystal_c", 9.75, 7.35, 80}},  -- they grow where it bled, bigger towards the crater
  lights = {{8.31, 3.6}, {11.3, 10.01}, {5.73, 13.22}, {1.77, 7.01}},              -- the army's searchlights; each one watches its own side of the crater
  transporter = {2.55, 1.95, 118}, button = {4.35, 2.45, 180},
  crop = {15.95, 5.3, 180},
  road = {row = 11.32, stop = 12.35, land = {8.75, 10.95}, rest = {7.95, 10.4}},     -- the truck comes from the right, flies off the end and stops here
  warn = {{12.75, 10.4}, {12.75, 12.35}, {16.6, 10.45}, {16.6, 12.3}},
  puddles = {{4.45, 9.1, .8}, {8.85, 9.0, .75}, {4.8, 10.05, .65}, {5.1, 6.6, .8}},  -- coolant, all round the hull
  weeds = {12.6, 13.9},
  cacti = {{1.7, 5.0}, {6.9, 2.2}, {8.3, 2.3}, {16.4, 6.7}, {15.9, 8.2}, {11.3, 13.3}, {3.2, 13.35}, {13.9, 2.0}, {12.5, 13.4}, {7.9, 13.0}, {4.9, 12.9}, {12.6, 7.3}, {4.8, 4.2}, {1.8, 9.8}, {8.0, 3.9}, {12.6, 9.7}, {9.9, 4.6}},   -- where a sleeping one may stand
  keep = {{11.2, 2.5, 1.5}, {13.6, 6.6, 1.5}, {14.6, 9.7, 1.4}, {16.0, 13.1, 1.1}, {2.55, 1.95, 1.1}, {8.84, 12.03, .9}, {6.9, 12.5, .8}, {4.3, 12.0, .9}, {2.83, 10.47, .9}, {2.25, 8.45, .8}, {3.0, 5.87, .9}},
}
local props = {
  -- the hangar: the saucer went right through it. Torn ends to the scar
  {"a/hangar_back", 11.05, 2.45, 116, why = "torn by the saucer"}, {"a/hangar_front", 13.75, 6.75, 130, why = "torn by the saucer"},
  {"a/scar_glow", 12.2, 4.7, 180, up = 14},
  -- the end of the road
  {"a/diner_crash", 14.7, 9.55, 184, scale = 1.38, why = "one end went down with the ground"}, {"a/road_dashes", 15, 11.4, 180, up = 15},
  {"a/road_chunk_b", 10.75, 10.9, 150}, {"a/road_chunk_a", 11.55, 11.6, 24}, {"a/road_chunk_b", 11.05, 12.45, 60}, {"a/pad", 14.85, 11.45, 0, up = 16, scale = .72},
  {"a/guts_back", 11.05, 2.45, 116, why = "inside the hangar"}, {"a/guts_front", 13.75, 6.75, 130, why = "inside the hangar"},
  {"a/terrace", 13.9, 10.36, 90, scale = 1.1, why = "the diner's terrace"}, {"a/terrace", 15.75, 10.36, 78, scale = 1.1, why = "the diner's terrace"}, {"a/menu_board", 15.1, 10.42, 176, scale = 1.15, why = "in front of the diner"},
  {"a/station", 16.0, 13.15, 172, scale = 1, why = "beside the bend"}, {"a/sign_down", 13.7, 13.05, 194, why = "fell off the diner"},
}
-- the army: tents and lights in a ring, everything looks at the saucer. At least one tile free between two tents, or a crowd shuts you in there
local function inward(c, r) return math.deg(math.atan(C[1] - c, -(C[2] - r))) end
for i, t in ipairs{{8.84, 12.03}, {6.9, 12.5, "_b"}, {4.3, 12.0}, {2.83, 10.47}, {2.25, 8.45, "_b"}, {3.0, 5.87}} do props[#props+1] = {"a/tent" .. (t[3] or ""), t[1], t[2], inward(t[1], t[2])} end
for _, l in ipairs(plan.lights) do props[#props+1] = {"a/floodlight", l[1], l[2], inward(l[1], l[2])} end
-- what the army does all day. Between tent and tent: the fire with three seats, the kitchen next to MESS, the plan next to the generals, a place to sit alone
for _, p in ipairs{{"camp_fire", 3.85, 10.95, 200}, {"camp_kitchen", 5.72, 12.2, 172}, {"camp_board", 4.0, 5.15, 166}, {"camp_loo", 2.05, 11.5, 170}} do props[#props+1] = {"a/" .. p[1], p[2], p[3], p[4], why = "camp"} end
for _, p in ipairs{{11.3, 8.2}, {6.75, 3.8}} do props[#props+1] = {"a/camp_gun", p[1], p[2], inward(p[1], p[2]), why = "aims at the saucer"} end
-- what stood too close: burnt, and bent away from the middle
for i, p in ipairs{{6.0, 5.2}, {7.75, 5.05}, {9.85, 8.75}, {3.45, 8.05}, {4.0, 6.7}} do props[#props+1] = {"a/burnt_" .. (i % 2 == 0 and "b" or "a"), p[1], p[2], inward(p[1], p[2]) + 180, why = "burnt by the crash"} end
-- eleven arcs of sandbags with wide gaps, none right behind a tent: a crowd held the player in that lane for 27 seconds. Low: you shoot over them, nobody walks over them
local fences = {}
for _, a in ipairs{{{4.86,3.24},{5.67,3.03},{6.51,2.95}}, {{7.07,2.97},{7.89,3.11},{8.69,3.38}}, {{11.81,7.1},{11.94,7.93},{11.93,8.77}}, {{11.85,9.32},{11.72,9.8},{11.55,10.2}}, {{8.75,13.2},{8.25,13.38},{7.8,13.51}},
  {{6.3,13.66},{5.94,13.62},{5.58,13.55}}, {{5.04,13.42},{4.25,13.11},{3.53,12.68}}, {{1.75,10.56},{1.46,9.77},{1.29,8.95}}, {{1.25,8.39},{1.3,7.56},{1.48,6.74}}, {{1.68,6.21},{2.06,5.46},{2.56,4.79}}, {{2.95,4.39},{3.61,3.86},{4.34,3.45}}} do
  L.wall(fences, a, {part = "area52/area52_sandbags", tag = "LightFence", len = 208})
end
-- telephone wires came from the right and end at the crater, like the road. Poles 2.5 tiles apart, or the wires do not reach
props[#props+1] = {"a/pole_lean", 13.2, 8.55, 90, why = "the crash bent it"}
for i = 1, 3 do props[#props+1] = {"a/telephone", 13.2 + 2.5 * i, 8.55, 90, scale = 1} end
for i = 1, 2 do props[#props+1] = {"a/wire", 14.45 + 2.5 * i, 8.55, 180, up = 12} end
-- hills behind everything
for _, m in ipairs{{"mesa_a", -1.6, -1.2, 20}, {"mesa_b", 3.2, -1.7, 70}, {"mesa_a", 7.6, -2.0, 95}, {"arch_rock", 12.2, -1.5, 170, 1.3}, {"mesa_b", -2.0, 4.8, 10, 1.2}, {"mesa_a", -2.4, 10.8, 80}, {"mesa_b", 20.2, 4.4, 40, 1.2}, {"mesa_a", 20.4, 14.6, 260},
  {"mesa_b", -8, 3, 60, 2.3}, {"arch_rock", -7, 12, 105, 2.2}, {"mesa_a", -11, 8, 15, 2.6}, {"mesa_a", 26, 1, 200, 2.4}, {"mesa_b", 28, 9, 120, 2.6}, {"mesa_b", 24, 17, 10, 2.0}, {"mesa_a", 1, -8, 40, 2.6}, {"mesa_b", 9.5, -9, 75, 2.8}, {"arch_rock", 18, -8, 160, 2.4}, {"mesa_a", 5, 21, 130, 2.2}, {"mesa_b", 13, 22, 220, 2.3}} do
  props[#props+1] = {"a/" .. m[1], m[2], m[3], m[4], scale = m[5]} end
-- the standing halves of the features
for name, o in pairs{transporter = {1.15}, button = {1.1, 17, "button_base"}, crop = {1.2}} do local p = plan[name] props[#props+1] = {"a/" .. (o[3] or name), p[1], p[2], p[3], scale = o[1], up = o[2], why = "special feature"} end
for _, w in ipairs(plan.warn) do props[#props+1] = {"a/warn", w[1], w[2], 180, scale = .9} end
for _, p in ipairs(props) do p[1] = p[1]:gsub("^a/", "area52/area52_") end
zcore.maps.define("area52", {
  name = "Area 52", blurb = "It did not land. It parked. Through a hangar.",
  flight = {at = {9.0, 7.0}, tiles = 14.5, pitch = -72, hold = 1.6, secs = 3.4},
  icon = pack.art("map/icon.png"), folder = pack.art("map"), turn = 0, margin = 3, outside = "X", grid = grid, surfaces = surfaces, fences = fences, barriers = {rim}, plan = plan,
  arrive = {{7.3, 11.25}, {6.1, 11.3}, {5.1, 11.0}, {8.8, 10.45}},                      -- in front of the saucer
  crates = {{9.35, 2.0, 90}, {16.75, 3.2, 180}, {16.1, 7.6, 180}, {12.5, 8.2, 270}, {16.3, 9.2, 90}, {2.7, 12.6, 270}, {1.8, 3.3, 0}, {5.6, 1.85, 0}, {10.5, 12.95, 0}, {12.35, 6.65, 90}},   -- the lid opens to: 0 right, 90 down, 180 left, 270 up
  look = {ground = {texture = pack.art("map/area52_ground_desert.png")}, rain = false,
          sun = {color = {.66, .82, 1}, strength = 1.9, pitch = -48, yaw = 38}, sky = {color = {.66, .62, 1}, strength = 12}, fog = {density = .012, color = {.02, .06, .09}}},
  props = props})
-- The ground is measured in 70,000 places against every outline. Only near an edge does the exact distance matter; elsewhere one value for a patch of
-- 2 x 2 m will do. Same picture, a tenth of the time.
for _, e in ipairs(L.solve(zcore.maps.defs.area52)) do
  local exact, patch = e.own, {}
  function e.own(x, y)
    local i, j = math.floor(x / 200), math.floor(y / 200)
    local k = i * 4096 + j
    local d = patch[k]
    if not d then d = exact(i * 200 + 100, j * 200 + 100) patch[k] = d end
    if d > 290 or d < -290 then return d end
    return exact(x, y)
  end
end
for _, f in ipairs{"features", "crash", "natives"} do
  local fn, err = loadfile(pack.path .. "/" .. f .. ".lua")
  if fn then fn(zcore, pack) else zcore.bus.log("area52: " .. f .. " cannot be read: " .. tostring(err)) end
end
