-- Dead Beach: Spring Break Forever. The sun has been going down for three weeks. Every piece is our own (art/map_src/beach.py).
-- coast.lua + art/map/coast_*.lua = the ground (art/map_src/beach_coast.py), plan.lua = where everything is, stage.lua = helpers, sea.lua = water, tide, shark,
-- bite.lua = ship, castle, island, toys.lua = what you can use, natives.lua = who lives here.
local zcore, pack = ...
local S = {}
for _, f in ipairs({"plan", "stage", "sea", "bite", "toys", "natives"}) do assert(loadfile(pack.path .. "/" .. f .. ".lua"))(zcore, pack, S) end
S.pack = pack
zcore.beach = S -- for tests: zcore.beach.sea.start(), zcore.beach.natives.start_raid(), zcore.beach.toys, zcore.beach.bite

local P, ring, props = S.plan, S.ring, {}
-- put(name, {col, row, yaw, up}, more): stands on the ground, whatever its height is there
local function put(n, p, o) local q = {n, p[1], p[2], p[3] or 0, up = S.rise(p[1], p[2]) + (p[4] or 0)} for k, v in pairs(o or {}) do q[k] = v end props[#props+1] = q end
local DECK, TERRACE, BACK = 24, 36, P.walk[5]
-- a tag of its own for everything behind the walls: zombies only climb out of things tagged "Ground"
local BEHIND = {row = true, tag = "beach_behind"}
local function behind(why) return {row = true, tag = "beach_behind", why = why} end

-- the boardwalk bends around the bay: eight pieces of one ring, every board across it; behind it a raised terrace
for a = P.walk[1], P.walk[2] + 1, 19.5 do props[#props+1] = {#props % 2 == 0 and "b/walk_a" or "b/walk_b", P.eye[1], P.eye[2], a, up = 0, why = "the boardwalk itself"} end
for a = -48.75, 49, 19.5 do props[#props+1] = {"b/terrace", P.eye[1], P.eye[2], a, up = 0, tag = "beach_behind", why = "the terrace behind it"} end
-- the shops stand on the terrace, their fronts at the edge of the walk: nothing stands in the way, the back of the walk is one smooth curve
local taken = {{0, 5.6}}
for _, s in ipairs({{-52, "b/surf", 9.95, 3.5}, {-34, "b/cabins", 9.70, 2.9}, {-17, "b/freeze", 9.96, 2.7}, {17, "b/arcade", 9.86, 3.4}, {52, "b/tiki", 9.94, 5.6}}) do
  put(s[2], ring(s[1], s[3], TERRACE), {tag = "beach_behind", why = "faces the bay"}) taken[#taken+1] = {s[1], s[4]}
end
put("b/pierarch", {P.arch[1], P.arch[2], 180, P.arch[3]}, {scale = 1.5, tag = "beach_behind", why = "over the stage"})
-- between them: tables under straw roofs, the board rental, strings of lights from post to post
for _, a in ipairs({-25.5, -9.9, 9.9, 25.5, 43}) do put("b/table", ring(a, 10.02, TERRACE), behind("shop terrace")) end
put("b/racks", ring(-43, 9.95, TERRACE), behind("board rental")) put("b/cooler", ring(-27.6, 10.2, TERRACE), BEHIND) put("b/rum", ring(45.6, 10.05, TERRACE), BEHIND) put("b/rum", ring(46.2, 10.24, TERRACE), BEHIND) put("b/shower", ring(-58.6, 9.86, 0), BEHIND) put("b/cooler", ring(11.6, 10.2, TERRACE), BEHIND)
for _, a in ipairs({-46.0, -40.2, -28.4, -22.6, -9.9, 9.9, 22.8, 28.6, 40.3, 45.9}) do put("b/lights", ring(a, 9.60, TERRACE), BEHIND) end
for _, a in ipairs({-48.8, -43.1, -37.3, -31.2, -25.5, -19.8, -12.8, -7.0, 7.0, 12.8, 20.6, 25.7, 31.5, 37.5, 43.1}) do put("b/post", ring(a, 9.60, TERRACE), BEHIND) end
for a = -66, 76, 2.63 do                    -- a sand fence closes the gaps
  local free = true for _, t in ipairs(taken) do if math.abs(a - t[1]) < t[2] + .9 then free = false end end
  if free then put("b/fence", ring(a, BACK + .03, a < 69.5 and a > -69 and DECK or 0), {row = true, tag = "LightFence"}) end
end

-- the beach: one row of parasols that follows the curve, a place for two on every tip of sand between the teeth
for i, a in ipairs({-57, -37.6, -19.2, 18.4, 57}) do
  local r = 6.74 local umb, left, right = ({"b/umb_a", "b/umb_b", "b/umb_c"})[i % 3 + 1], i % 2 == 0 and "b/lounger" or "b/sun_a", i % 2 == 0 and "b/sun_b" or "b/lounger"
  local function side(n, along, turn, out) local p = ring(a, r + (out or 0), 0, along) p[3] = p[3] + (turn or 0) put(n, p, {row = true, why = "beach row"}) end
  side(umb, 0, 0, .10) side(left, -.27, -4) side(right, .27, 5) side("b/cooler", .50, 20, .12)
end
put("b/signs", ring(-4.6, 7.12), {why = "where to go"})

-- the landmarks. The stern of the ship moves (bite.lua)
put("b/ship_bow", P.ship[1], {why = "ran ashore, bitten in half"}) props[#props].up = 0
put("b/wreck_a", {2.98, 6.28, 160}, {why = "fell out of the ship"}) put("b/wreck_b", {1.25, 9.28, 96}, {why = "the mast, washed ashore"}) put("b/gapsign", {2.62, 6.55, 180}, {why = "warns of the ship"})
put("b/castle", P.castle, {scale = 1.2, why = "the giant sand castle"}) props[#props].up = -8
put("b/moat", {P.castle[1], P.castle[2], 48}, {why = "its moat"}) props[#props].up = 0
put("b/campfire", {16.85, 7.95, 30}, {why = "camp behind the castle"})
put("b/tikihut", {P.island[1], P.island[2], 0}, {why = "the middle of the island"}) put("b/tikiroof", {P.island[1], P.island[2], 0}, {row = true, why = "its roof"})
put("b/pier_a", P.pier[1], {why = "broken pier"}) props[#props].up = 0
put("b/pier_b", P.pier[2], {why = "broken pier"}) props[#props].up = 0
put("b/jaws", {9.44, 4.02, 180}, {why = "the gate to the middle sandbar: what took the bite"})
put("b/rowboat", {10.5, 9.72, 40}, {why = "somebody got this far"})

-- where the beach ends: a jetty of rocks on both sides, buoys in the sea (sea.lua), dunes and palms behind the boardwalk
for i, r in ipairs({8.7, 9.6, 10.5}) do put("b/rocks", {.28, r, i * 90}, BEHIND) put("b/rocks", {17.68, r, i * 90 + 90}, BEHIND) end
put("b/dune", {.1, 7.6, 20}, BEHIND) put("b/dune", {-.3, 6.2, 110}, BEHIND)
for a = -78, 90, 8.5 do put("b/palm_full", ring(a, 11.9 + .35 * (a % 17 > 8 and 1 or 0)), BEHIND) end

-- the invisible wall that goes with all this; behind the boardwalk it is double, so that nobody who climbs out close to it is pushed through
local function wall_at(r) local w = {} for a = -64, 76, 7 do local q = ring(a, r) w[#w+1] = {q[1], q[2]} end return w end
local wall = wall_at(BACK)
local last = {{17.5, 7.6}} for i = #P.sea_end, 1, -1 do last[#last+1] = P.sea_end[i] end for _, q in ipairs({{.75, 8.1}, {.92, 7.2}, {.72, 5.9}, wall[1]}) do last[#last+1] = q end
for _, q in ipairs(last) do wall[#wall+1] = q end
S.wall = wall

-- the names above are short; the files carry the pack's name
for _, p in ipairs(props) do p[1] = p[1]:gsub("^b/", "b/beach_") end
local grid = {} for r = 1, 14 do grid[r] = (" "):rep(17) end      -- no tiles at all: the ground is our own (S.terrain in sea.lua)
local function crate(p, yaw) return {p[1], p[2], yaw or p[3]} end
zcore.maps.define("beach", {
  name = "Dead Beach", blurb = "Something took a bite out of the coast. It is still hungry. Watch the tide.",
  icon = pack.art("map/icon.png"), folder = pack.art("map"), turn = 0, margin = 3, outside = " ", props = props, barriers = {wall, wall_at(BACK + .07)}, grid = grid, spot_ok = function(x, y) return not S.dry or S.dry(x, y) end,
  arrive = {{9, 2.75}, ring(-8.5, 7.12), ring(9.5, 7.12)},
  crates = {{1.15, 8.6, 0}, crate(ring(-28.4, 7.12), 90), crate(ring(47.5, 7.05), 90), crate(ring(-51, 7.08), 90), {16.75, 8.95, 180}, {10.0, 9.58, 90}, {7.62, 9.35, 0}},
  flight = {at = {9, 6.6}, tiles = 15, pitch = -70, hold = 1.6, secs = 3.2},
  look = {ground = {texture = pack.art("map/ground_beach.png"), tint = {2.95, 3.15, 3.5}}, rain = false,
          sun = {color = {1, .52, .25}, strength = 6, pitch = -25, yaw = 38}, sky = {color = {.70, .52, .84}, strength = 10}, fog = {density = .012, color = {.42, .17, .17}}},
})
