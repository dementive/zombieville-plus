-- Dead Beach, the Bite (docs/plans/beach.svg): something huge took a bite out of the coast. WHERE everything is; no feature knows a place by itself.
-- {column, row} of the sketch, one unit = one tile = 5 m, the open sea is at the bottom. Yaw in degrees: 0 looks up the map, 90 right, 180 down.
-- The ground itself (coast, tooth marks, sandbars, island, sea bed) is made by art/map_src/beach_coast.py from the numbers of the same sketch.
local _, _, S = ...
local sin, cos, rad, deg = math.sin, math.cos, math.rad, math.deg
local EYE = {9, 9.4}                      -- the middle of the ring the boardwalk lies on
-- ring(angle, radius [, up, along]): a place on the ring, angle 0 = up, clockwise; it looks at the bay. along: so many tiles further to the right
local function ring(a, r, up, along) if along then a = a + deg(along / r) end return {EYE[1] + sin(rad(a)) * r, EYE[2] - cos(rad(a)) * r, 180 + a, up} end
S.ring = ring
local function spot(a, r, yaw, up) local p = ring(a, r) return {p[1], p[2], yaw or p[3], up} end
S.plan = {
  eye = EYE, walk = {-68.25, 68.25, 7.34, 9.46, 9.52}, -- the boardwalk: angle of the first and the last piece, inner and outer edge, and how far out you can go
  middle = {9, 6.5},                      -- the gulls circle around it
  field = {.9, 17.1, 1.0, 12.6},          -- first and last column, first and last row where a beach ball may roll
  island = {8.9, 8.85},                   -- the tiki hut
  ship = {{1.62, 6.98, -28}, {3.12, 8.72, 10}, {1.80, 7.29, -28}}, -- the bow; the stern, open and bitten shut
  castle = {15.25, 7.6, -78}, king = {15.95, 8.97},     -- the sand castle and the pole of its flag
  pier = {{3.6, 6.5, 136}, {6.35, 9.65, 144}},          -- what the shore still holds, and the rest further out
  -- where the map ends: along the back of the boardwalk, around the capes, and out in the sea along a line of buoys
  sea_end = {{.55, 9.4}, {.7, 10.6}, {2.4, 12.0}, {5.4, 12.9}, {9, 13.2}, {12.6, 12.9}, {15.6, 12.0}, {17.3, 10.7}, {17.45, 9.6}},
  -- the shark's round: at low tide in the deep water outside, at high tide right through the bay
  patrol = {{12.2, 9.7}, {14.4, 10.4}, {15.6, 11.2}, {12.6, 12.1}, {9.2, 12.2}, {5.6, 12.0}, {3.6, 10.9}, {5.0, 9.3}, {5.9, 10.9}, {8.8, 11.5}, {11.3, 10.9}},
  patrol_high = {{12.3, 9.6}, {12.4, 8.2}, {12.2, 6.5}, {11.0, 5.8}, {9.6, 5.9}, {7.7, 5.7}, {6.6, 6.3}, {6.2, 7.4}, {5.6, 8.9}, {5.6, 10.7}, {9.0, 11.6}, {11.6, 10.7}},
  bell = {12.4, 11.3}, floats = {{"flamingo", 7.2, 11.5, 150, .8}},
  tidesigns = {{4.05, 5.62, 180}, {8.55, 3.15, 180}, {13.85, 5.95, 180}},   -- one where each sandbar begins
  clams = {{5.6, 6.62}, {6.4, 6.93}, {7.2, 7.32}, {9.62, 4.9}, {9.72, 5.7}, {9.6, 6.6}, {13.0, 6.97}, {12.1, 7.38}, {11.2, 7.82}, {7.02, 8.7}, {10.78, 9.2}, {9.0, 10.36}},
  chest = {8.9, 9.66, 180}, treasure = 750,
  tub = spot(34, 9.06, 214, 4),           -- column, row, yaw, up: its rim lies almost level with the boards
  floor = {9, .95, 24}, box = {9, -.28, 36}, arch = {9, -.36, 36},          -- the stage in the middle of the boardwalk
  fires = {}, balls = {spot(-12.5, 6.95), spot(26, 7.05), spot(-46, 7.0)},
  guard = {12.87, 4.37, 217},             -- the lifeguard's tower stands on the sharpest tooth
  palms = {}, decals = {},
  sand = {10.15, 2.5}, bar = {9.65, 5.5}, sea = {11.6, 10.4},              -- for the tests: open sand, the middle sandbar, deep water
}
local P = S.plan
for i = 0, 5 do local a = i * 60 + 40 P.fires[i + 1] = {P.island[1] + sin(rad(a)) * 1.2, P.island[2] - cos(rad(a)) * 1.08, a + 120} end   -- a ring of torches around the hut: each falls towards the next, the ways in stay open
for i, a in ipairs({-61, -43, -25.5, -9.7, 9.7, 25.5, 43, 61, 71}) do local p = ring(a, 10.95) P.palms[i] = {p[1], p[2], a * .7} end        -- behind the terrace, between the shops
