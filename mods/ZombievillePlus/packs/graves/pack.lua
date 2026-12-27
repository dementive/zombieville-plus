-- Rest In Pieces Memorial Park: the graveyard where all the zombies come from. Business is booming.
-- THE SHAPE: from above the whole park is a grinning skull (docs/plans/graves.svg, the numbers are the same). You land in its mouth, between tombstones that
-- are teeth, and fight your way past the nose (a crypt) and two swamp eyes up to the forehead, where the graves lie in the wrinkles of the brain, a crack
-- glows, and the chapel is worn as a hat.
-- Here: the shape, its light, what stands where. features.lua: what happens. natives.lua: who lives here. The bone is one painted picture: art/map_src/graves_skull.py
local zcore, pack = ...
local L = zcore.layout
local G = {id = "graves"}                                                        -- shared by the four files
local W, H = 17, 17

---------------------------------------------------------------- the lines of the skull
local SKULL = L.curve({{9,1.3},{12.4,1.9},{15,4.2},{15.6,7.2},{14.8,9.6},{14.3,11},{12.6,11.7},{12.5,13.4},{12,15.6},{9,16.3},{6,15.6},{5.5,13.4},{5.4,11.7},{3.7,11},{3.2,9.6},{2.4,7.2},{3,4.2},{5.6,1.9}}, true)
local lid = {{4.5,7.55},{5.0,6.85},{6.0,6.80},{7.05,7.25},{7.52,7.95},{7.1,8.75},{6.05,9.12},{5.0,8.85}}                    -- slanted towards the nose: it is up to something
local function mirror(p) local t = {} for i, q in ipairs(p) do t[#p + 1 - i] = {18 - q[1], q[2]} end return t end
local EYE_L, EYE_R = L.curve(lid, true), L.curve(mirror(lid), true)
local NOSE = L.curve({{9,8.45},{9.5,9.25},{10.2,10.75},{9.95,11.0},{9,10.75},{8.05,11.0},{7.8,10.75},{8.5,9.25}}, true)
local CRACK = {{9.2,1.6},{8.5,2.7},{9.6,3.6},{8.7,4.7},{9.3,5.6},{8.2,6.6}}
local function jagged(p)                                                         -- short pieces, now wide, now narrow, that end in a point
  local out, seed, n = {}, 5, (#p - 1) * 5
  local function random(a, b) seed = (seed * 16807) % 2147483647 return a + (b - a) * seed / 2147483647 end
  local last = p[1]
  for k = 1, n do
    local i, f = math.floor((k - 1) / 5) + 1, ((k - 1) % 5 + 1) / 5
    local a, b = p[i], p[i + 1]
    local q = {a[1] + (b[1] - a[1]) * f + random(-.05, .05), a[2] + (b[2] - a[2]) * f + random(-.05, .05)}
    out[k] = {width = random(.36, .60) * math.min(1, .35 + (n - k) * .16), last, q}
    last = q
  end
  return out
end
local TEETH, MOUTH = {}, {}
for k = -3, 3 do                                                                 -- seven places in each jaw. Two above got knocked out, the one in the middle below is the way to the gate
  local a = k / 3
  local gap = 1.10 - .25 * a * a                                                -- how far a pair has to go to meet
  if k ~= -1 and k ~= 2 then TEETH[#TEETH+1] = {9 + k * .93, 12.30 - a * a * .5, 180 + 8 * a, "u", gap = gap} end
  if k ~= 0 then TEETH[#TEETH+1] = {9 + k * .93, 14.42 - a * a * .75, 180 - 10 * a, "l", gap = gap} end
end
for i = -6, 6 do local a = i / 6 MOUTH[#MOUTH+1] = {9 + a * 3.12, 12.12 - a * a * .5 + math.abs(a) ^ 8 * .55} end
for i = 6, -6, -1 do local a = i / 6 MOUTH[#MOUTH+1] = {9 + a * 3.12, 14.62 - a * a * .75 - math.abs(a) ^ 8 * .45} end

---------------------------------------------------------------- where the special things stand: column, row, yaw (180 looks down)
G.map = {
  chapel = {9.1, .42, 174, scale = 1.3}, organ = {9.1, 1.75, 174}, crypt = {9, 9.85, 180}, statue = {13.8, 10.0, 188}, rod = {10.2, 6.05, 180},
  swamps = {EYE_L, EYE_R}, eyes = {{6, 7.95, 180}, {12, 7.95, 180}}, tears = {{6.0, 9.05}, {12.0, 9.05}},                         -- a tear starts there and runs straight down
  crack = {9, 4.1, 180}, crackline = {{8.88, 2.1}, {8.5, 2.7}, {9.6, 3.6}, {8.7, 4.7}, {9.3, 5.6}, {8.2, 6.6}}, nose = {9, 10.75}, nostrils = {{8.2, 10.72}, {9.8, 10.72}},
  teeth = TEETH, graves = {}, drops = {{8.2, 15.4}, {9, 15.3}, {9.8, 15.4}},          -- drops: where the hearse loses its coffins
  pits = {{4.95, 4.06, 125}, {6.77, 4.96, 131}, {11.74, 4.06, 224}, {11.84, 2.85, 215}},                                      -- plots that are still free
  bombs = {{4.35, 3.55}, {13.65, 3.55}, {4.75, 10.45}, {13.05, 10.55}, {6.6, 15.45}, {11.4, 15.45}},
  road = L.curve({{-5,16.5},{.4,16.95},{9,17.2},{17.6,16.95},{23,16.5}}),        -- outside, past the gate
}
local M = G.map
local function p(name) return "graves/graves_" .. name end
local function pave(name) return pack.art("map/graves_" .. name .. ".png") end

---------------------------------------------------------------- the ground: what lies on top comes first
local surfaces = {
  {name = "sockets", texture = pave "pave_void", kerb = {color = pave "pave_rim", width = 14, height = 7}, areas = {{poly = L.curve({{4.2,7.5},{4.75,6.5},{6.05,6.42},{7.3,6.95},{7.85,7.95},{7.35,9.1},{6.05,9.48},{4.7,9.2}}, true)},
    {poly = L.curve(mirror({{4.15,7.5},{4.8,6.45},{6.0,6.45},{7.3,6.9},{7.88,7.9},{7.4,9.05},{6.0,9.5},{4.75,9.15}}), true)}}},
  {name = "nose", texture = pave "pave_void", kerb = {color = pave "pave_rim", width = 14, height = 7}, areas = {{poly = NOSE}}},
  {name = "crack", texture = pave "pave_void", kerb = {color = pave "pave_rim", width = 10, height = 6}, lines = jagged(CRACK)},
  {name = "mouth", texture = pave "pave_gum", areas = {{poly = MOUTH}}},
  {name = "bone", texture = pave "skull", tile = W * 500, kerb = {color = pave "pave_rim", width = 46, height = 34}, areas = {{poly = SKULL}}},
  {name = "road", texture = pave "pave_tar", kerb = {color = pave "pave_kerb", width = 14, height = 6}, lines = {L.with(M.road, {width = 1.05})}},
  {name = "shade", texture = pave "pave_void", around = "bone", by = .42, areas = {{7.4, -.6, 10.9, 2}}},                        -- the dark between the bone and the trees
  {name = "yards", texture = pave "pave_earth", round = .3, areas = {{2.75, 14.75, 5.0, 17}, {13.2, 14.95, 15.0, 17}, {8.2, 16, 9.8, 17}}},
}

---------------------------------------------------------------- what stands on it
local props = {
  {p "chapel", M.chapel[1], M.chapel[2], M.chapel[3], scale = M.chapel.scale, why = "the hat"}, {p "brim", 9.1, 1.50, 174, why = "its brim"},
  {p "eyel", 6, 7.95, 180, up = 13}, {p "eyer", 12, 7.95, 180, up = 13}, {p "crypt", M.crypt[1], M.crypt[2], 180, why = "the nose"},
  {p "hut", 4.0, 9.85, 172, why = "left cheekbone"}, {p "statue", M.statue[1], M.statue[2], M.statue[3], why = "right cheekbone"}, {p "rod", M.rod[1], M.rod[2], M.rod[3], why = "between the brows"},
  {p "arch", 9, 16.28, 180, why = "gate at the chin"}, {p "parlor", 3.9, 15.5, 174, why = "outside, by the road"}, {p "showroom", 14.1, 15.65, 186, why = "outside, by the road"},
}
local up, low = {"u1", "u2", "u3", "u4", "u5"}, {"l1", "l2", "l3", "l4", "l5", "l6"}
local n = {u = 0, l = 0}
for _, t in ipairs(TEETH) do n[t[4]] = n[t[4]] + 1 t[5] = (t[4] == "u" and up or low)[n[t[4]]] end                    -- they move: skull.lua puts them up
-- the residents: they lie in the wrinkles, all of them looking at the nose
local WRINKLES = {
  {{7.35,4.45,-34},{8.04,4.11,-19}}, {{10.29,4.25,26},{10.94,4.67,41},{11.45,5.25,56}},
  {{5.45,5.17,-64},{5.76,4.63,-55},{6.16,4.16,-46},{6.62,3.75,-37},{7.15,3.41,-28},{7.71,3.17,-19}}, {{10.15,3.12,17},{10.73,3.35,26},{11.27,3.66,35},{12.15,4.52,53},{12.49,5.05,62}},
  {{4.55,4.73,-64},{5.44,3.46,-46},{6.02,2.95,-37},{6.68,2.53,-28},{7.39,2.22,-19}}, {{11.17,2.45,26},{12.44,3.34,44},{12.95,3.92,53},{13.37,4.58,62}},
}
local KINDS = {"t_brb", "t_sick", "t_404", "t_barry", "t_eyes", "t_beer", "t_star", "t_diet", "t_lag", "t_fish", "t_wifi", "t_alb", "t_gun", "t_dawn", "t_quit", "t_kite", "t_coin"}
local BARE = {t_brb = true, t_404 = true, t_eyes = true, t_wifi = true, t_alb = true, t_gun = true, t_star = true}                   -- nothing lies in front of these: room for a wreath
local function beside(q, x, y) local a = math.rad(q[3]) return q[1] + (y * math.cos(a) - x * math.sin(a)) / 5, q[2] + (x * math.cos(a) + y * math.sin(a)) / 5 end      -- metres in front of a stone and to its right
local lies = {}                                                                  -- who lies where: the same joke is told twice at the earliest far away
for _, row in ipairs(WRINKLES) do for _, q in ipairs(row) do
  local best, far
  for k, kind in ipairs(KINDS) do
    local d = 1e3 - k
    for _, o in ipairs(lies) do if o.kind == kind then d = math.min(d, math.sqrt((o[1] - q[1]) ^ 2 + (o[2] - q[2]) ^ 2)) end end
    if not far or d > far then best, far = kind, d end
  end
  lies[#lies+1] = {q[1], q[2], kind = best}
  props[#props+1] = {p(best), q[1], q[2], 180 + q[3], scale = 1.22, row = true} M.graves[#lies] = {q[1], q[2], 180 + q[3], scale = 1.22}
  if BARE[best] and #lies % 2 == 1 then local c, r = beside(q, 0, 0) props[#props+1] = {p "wreath", c, r, 180 + q[3], scale = 1.22, row = true} end
end end
-- every wrinkle ends in a piece of iron fence with a post, and begins with candles at the crack
for i, row in ipairs(WRINKLES) do
  local left = i % 2 == 1
  local outer, inner, s = left and row[1] or row[#row], left and row[#row] or row[1], left and -1 or 1
  if i ~= 1 then                                                                 -- (the first one ends at an open grave)
    local c, r = beside(outer, 0, 2.12 * s) props[#props+1] = {p "fence", c, r, 180 + outer[3], row = true}
    c, r = beside(outer, 0, 3.38 * s) props[#props+1] = {p "post", c, r, 180 + outer[3], row = true}
  end
  local c, r = beside(inner, .35, -1.65 * s) props[#props+1] = {p "candles", c, r, 180 + inner[3], scale = 1.1, row = true}
end
-- splinters show how far the crack reaches: they stand just outside of what it swallows
for i = 1, #M.crackline - 1 do
  local a, b = M.crackline[i], M.crackline[i + 1]
  local dx, dy = b[1] - a[1], b[2] - a[2]
  local l = math.sqrt(dx * dx + dy * dy)
  for k, f in ipairs({.30, .72}) do
    local s = (i + k) % 2 == 0 and 1 or -1
    local nx, ny = -dy / l * s, dx / l * s
    props[#props+1] = {p(k == 1 and "splinta" or "splintb"), a[1] + dx * f + nx * .37, a[2] + dy * f + ny * .37, 180 + math.deg(math.atan(-nx, ny)), row = true, why = "edge of the crack"}
  end
end
-- the sockets: spiders in the corners, moss where the water laps
for _, s in ipairs({1, -1}) do
  local function x(c) return s == 1 and c or 18 - c end
  for _, q in ipairs({{"web", x(7.76), 7.95, 90 * s}, {"web", x(4.30), 7.55, -90 * s}, {"moss", x(4.98), 9.13, 20 * s}, {"moss", x(7.12), 9.02, -38 * s}}) do props[#props+1] = {p(q[1]), q[2], q[3], 180 + q[4], row = true, why = "in the eye socket"} end
end
-- a lamp for every crate up on the head, so you find them in the dark; the gravedigger's things at his door; candles for the angel
for _, q in ipairs({{"lamp2", 2.86, 6.02, 90}, {"lamp2", 15.14, 6.02, -90}, {"lamp2", 5.36, 2.62, 45}, {"lamp2", 12.46, 2.42, -45}, {"patch", 4.15, 10.78, 20}}) do
  props[#props+1] = {p(q[1]), q[2], q[3], 180 + q[4], why = "marks a crate or belongs to the hut"}
end
for _, y in ipairs({-1.15, 1.15}) do local c, r = beside({M.statue[1], M.statue[2], M.statue[3] - 180}, 1.25, y) props[#props+1] = {p "candles", c, r, 180, row = true, why = "for the angel"} end
-- three days without a shave
for i = -7, 7 do if math.abs(i) > 1 then
  local c = 9 + i * .39
  props[#props+1] = {p "grass", c, 15.98 - (math.abs(i) / 7) ^ 2.4 * .52, 180 + i * 23, scale = .8, row = true, why = "stubble"}
end end
-- the forest stands close around the skull, but not where it would hide the chin, the gate or the hat
L.along(props, "Tree", SKULL, {every = .92, side = -1, off = .98, scale = .95, skip = {{9.1, .6, 2.5}, {9, 17.6, 4.1}, {3.9, 15.6, 1.75}, {14.1, 15.7, 1.6}}})

---------------------------------------------------------------- the grid: open ground where the skull is, forest where it is not
local function outside(c, r)                                                     -- distance to the skull in tiles, 0 inside
  local inside, d, j = false, 99, #SKULL
  for i = 1, #SKULL do
    local a, b = SKULL[i], SKULL[j]
    if (a[2] > r) ~= (b[2] > r) and c < (b[1] - a[1]) * (r - a[2]) / (b[2] - a[2]) + a[1] then inside = not inside end
    local dx, dy = b[1] - a[1], b[2] - a[2]
    local t = math.max(0, math.min(1, ((c - a[1]) * dx + (r - a[2]) * dy) / math.max(1e-9, dx * dx + dy * dy)))
    d = math.min(d, math.sqrt((c - a[1] - dx * t) ^ 2 + (r - a[2] - dy * t) ^ 2)) j = i
  end
  return inside and 0 or d
end
local grid = {}
for r = 1, H do local l = "" for c = 1, W do l = l .. (outside(c, r) > .72 and "x" or ",") end grid[r] = l end
G.outside = outside

G.def = zcore.maps.define(G.id, {
  name = "Rest In Pieces", blurb = "Memorial Park. Nobody rests here.",
  icon = pack.art("map/icon.png"), folder = pack.art("map"), turn = 0, margin = 4, seed = 21, grid = grid,
  surfaces = surfaces, barriers = {SKULL}, props = props,
  flight = {at = {9, 8.6}, tiles = 17.5},                                         -- the first look: the whole skull, from above
  arrive = {{9, 13.4}, {8.3, 13.3}, {9.7, 13.3}},                                -- in the middle of the grin
  -- a crate opens at yaw + 90
  crates = {{M.crypt[1], M.crypt[2] + .07, 90}, {2.95, 6.55, 0}, {15.05, 6.55, 180}, {5.0, 2.95, 45}, {12.85, 2.75, 135}, {5.85, 12.95, 0}, {12.15, 12.95, 180}, {7.5, 15.75, 270}, {10.5, 15.75, 270}},
  look = {ground = {texture = pack.art("map/ground_graves.png")}, rain = false,
          sun = {color = {.75, .78, 1}, strength = 2.6, pitch = -48, yaw = 35}, sky = {color = {.82, .76, 1}, strength = 14}, fog = {density = .03, color = {.045, .035, .10}}},
})
assert(loadfile(pack.path .. "/ground.lua"))()(zcore, G.def)                        -- the ground is worked out fast
-- STILL TO COME, after the shape is approved: what the eyes and the crack do, small things, lamps (docs/agents/graves.md)

for _, file in ipairs({"shared", "natives", "features", "skull"}) do
  local f, why = loadfile(pack.path .. "/" .. file .. ".lua")
  if not f then error("graves/" .. file .. ".lua: " .. tostring(why)) end
  f(zcore, pack, G)
end
G.def.G = G                                                                       -- for the tests
