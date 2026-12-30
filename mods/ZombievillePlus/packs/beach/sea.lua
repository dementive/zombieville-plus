-- Dead Beach, part 2: the sea. The ground is a real sea bed (coast.lua, art/map/coast_*.lua), and the water is one flat sheet that rises and falls:
-- S.sea.level (0 = dry sand). Shore line, sandbars and tide come out by themselves.
--   S.depth(X, Y)  how deep the water is there      S.wet(p)  how deep somebody stands in it (0 on a pier, on a deck, on dry sand)
--   sea.tide       0 = low, the sandbars are dry; 1 = high.  sea.start() = the tide comes now;  sea.auto = false: it never comes by itself
local zcore, pack, S = ...
local A, B, fx, ui, D, cam, maps = zcore.assets, zcore.bus, zcore.fx, zcore.ui, zcore.danger, zcore.camera, zcore.maps
local sin, cos, min, max, abs, pi, floor, sqrt, rad, deg, atan, rnd = math.sin, math.cos, math.min, math.max, math.abs, math.pi, math.floor, math.sqrt, math.rad, math.deg, math.atan, math.random
local ease = S.ease
local P = S.plan
local LOW, HIGH = S.coast.low, S.coast.high
S.sea = {tide = 0, t = 0, level = LOW, auto = true}
local sea = S.sea
sea.EVERY = {70, 100}                  -- seconds between two tides
local FEET = 53                        -- from the middle of a body down to its feet
local function top() return maps.origin.Z + sea.level end
sea.top = top
function S.depth(X, Y) return max(0, top() - S.height(X, Y)) end
function S.wet(p) return max(0, top() - max(p.Z - FEET, S.height(p.X, p.Y))) end
function S.surface(X, Y) return max(top(), S.height(X, Y)) end
function S.dry(X, Y) return maps.origin.Z + HIGH - S.height(X, Y) < 30 end     -- still no more than ankle deep when the tide is in
zcore.danger.over = function(x, y) if S.on() then return S.surface(x, y) end end      -- red warnings must be seen at high tide too
function S.uphill(X, Y) local x, y = S.height(X + 90, Y) - S.height(X - 90, Y), S.height(X, Y + 90) - S.height(X, Y - 90) local l = sqrt(x * x + y * y) if l < 1 then return 1, 0 end return x / l, y / l end -- which way the shore is

---------------------------------------------------------------- the ground: five kinds, each with an edge of its own
local PMC, KML = StaticFindObject("/Script/ProceduralMeshComponent.ProceduralMeshComponent"), StaticFindObject("/Script/Engine.Default__KismetMaterialLibrary")
local function engine(raw)
  local m = {name = raw.name, v = {}, n = {}, uv = {}, t = raw.t}
  for i, p in ipairs(raw.v) do m.v[i] = {X = p[1], Y = p[2], Z = p[3]} end for i, p in ipairs(raw.n) do m.n[i] = {X = p[1], Y = p[2], Z = p[3]} end for i, p in ipairs(raw.uv) do m.uv[i] = {X = p[1], Y = p[2]} end
  return m
end
local function pieces(n) return assert(loadfile(pack.art("map/coast_" .. n .. ".lua")))() end
local GROUNDS = {dry = {"ground_beach", {2.95, 3.15, 3.5}}, rim = {"ground_rim", {2.7, 2.9, 3.3}}, bar = {"ground_bar", {2.7, 2.9, 3.3}}, shallow = {"ground_shallow", {2.0, 2.5, 2.8}}, deep = {"sea", {1.7, 2.3, 2.8}}}
function S.terrain(map)
  local model                                       -- people, zombies and bullets treat it like the lawn of the old town
  for _, c in ipairs(FindAllOf("StaticMeshComponent") or {}) do if c:IsValid() and c.StaticMesh:IsValid() and c.StaticMesh:GetFName():ToString() == "mesh_grasstile" then model = c break end end
  local far = map.ground:GetWorld():SpawnActor(StaticFindObject("/Script/Engine.StaticMeshActor"), maps.origin, {Pitch = 0, Yaw = 0, Roll = 0}) -- behind the walls: not tagged "Ground", so nobody climbs out there
  far.StaticMeshComponent:SetMobility(2) map.actors[#map.actors+1] = far
  for kind, g in pairs(GROUNDS) do
    local m = KML:CreateDynamicMaterialInstance(map.ground, StaticFindObject("/Game/Environment/GroundTiles/Mat/MI_GrassOnly.MI_GrassOnly"), FName("None"), 0)
    m:SetTextureParameterValue(FName("Color"), A.texture(pack.art("map/" .. g[1] .. ".png"))) m:SetVectorParameterValue(FName("ColorAdjust"), {R = g[2][1], G = g[2][2], B = g[2][3], A = 1})
    for _, raw in ipairs(pieces(kind)) do
      local c = (raw.out and far or map.ground):AddComponentByClass(PMC, true, {Rotation = {X = 0, Y = 0, Z = 0, W = 1}, Translation = maps.origin, Scale3D = {X = 1, Y = 1, Z = 1}}, false)
      if model then c:SetCollisionObjectType(model:GetCollisionObjectType()) for ch = 0, 31 do c:SetCollisionResponseToChannel(ch, model:GetCollisionResponseToChannel(ch)) end end
      c:SetCollisionEnabled(3)
      local e = engine(raw) c:CreateMeshSection_LinearColor(0, e.v, e.t, e.n, e.uv, {}, {}, {}, {}, {}, true, false)
      c:SetMaterial(0, m)
    end
  end
end

---------------------------------------------------------------- how the water looks
local crests, froth, calm, HALF = {}, {}, {}, 9000
S.builders[#S.builders+1] = function(job)
  sea.tide, sea.t, sea.state, sea.left, sea.big, crests, froth = 0, 0, "calm", 55, 0, {}, {} sea.froth = nil
  calm = {}
  sea.clams, sea.shark, sea.ropes, sea.rings = {}, nil, {}, {}
  local mid = {X = maps.origin.X, Y = maps.origin.Y, Z = maps.origin.Z}
  job(function() sea.water = S.sheet(S.quad("water", 60000, 30000), S.paint("white", {.012, .140, .160, .72}, 1), mid, 0) end)
  job(function() sea.raft = S.ground:AddComponentByClass(PMC, true, {Rotation = {X = 0, Y = 0, Z = 0, W = 1}, Translation = mid, Scale3D = {X = 1, Y = 1, Z = 1}}, false) end)
  -- calm water: darker in two steps further out, and near the shore a few strokes of evening light that follow its line (all made by beach_coast.py)
  local function layer(name, file, color, rank) local mat, e = S.paint(file, color, 1), {parts = {}, color = color} e.mat = mat
    for _, raw in ipairs(pieces(name)) do local c = A.build(S.ground, engine(raw), mat) c:SetCastShadow(false) c:SetTranslucentSortPriority(rank) c:K2_AttachToComponent(sea.raft, FName("None"), 2, 2, 2, false) c:K2_SetRelativeLocation({X = 0, Y = 0, Z = .3 * (#calm + 1)}, false, {}, true) e.parts[#e.parts+1] = c end
    calm[#calm+1] = e return e end
  for i = 0, 1 do job(function() layer("dusk" .. i, "white", {.004, .050, .075, .34}, 1) end) end
  for i = 0, 2 do job(function() layer("stroke" .. i, "white", {.36, .50, .46, .30 - .06 * i}, 2).phase = i * 1.5 end) end
  for i, L in ipairs(S.coast.levels) do job(function() -- foam: a band on the sand around every water line the tide passes; the water itself covers its lower half
    local e = {level = L, parts = {}} local mat = S.paint("froth", {.98, .80, .66, .92}, 1.15)
    for _, raw in ipairs(pieces("foam" .. (i - 1))) do local c = A.build(S.ground, engine(raw), mat) c:SetCastShadow(false) c:SetTranslucentSortPriority(3) c:K2_SetWorldLocation(mid, false, {}, true) e.parts[#e.parts+1] = c end
    froth[i] = e S.show(e, false)
  end) end
  job(function() -- the evening sky, all the way round: only seen when somebody tilts the camera up
    local m, n, r = {name = "beach_sky", v = {}, n = {}, uv = {}, t = {}}, 40, 11500
    for i = 0, n do for j = 0, 3 do local a = i / n * 2 * pi m.v[#m.v+1] = {X = r * cos(a), Y = r * sin(a), Z = -150 + 1450 * j} m.n[#m.n+1] = {X = 0, Y = 0, Z = -1} m.uv[#m.uv+1] = {X = 1 - i / n, Y = .998 - .996 * j / 3} end end
    for i = 0, n - 1 do for j = 0, 2 do local a = i * 4 + j for _, k in ipairs({a, a + 1, a + 4, a + 1, a + 5, a + 4, a, a + 4, a + 1, a + 1, a + 4, a + 5}) do m.t[#m.t+1] = k end end end
    S.sheet(m, S.shine("sky", 1), mid, 0)
  end)
  local mat
  for k = 1, 3 do job(function() -- waves roll in from the open sea and run out before the island
    mat = mat or S.paint("surf", {.80, .70, .60, .50}, 1)
    local n, x, z, v = 10, {}, {}, {}
    for i = 0, n do local u = i / n x[i+1] = 95 - 250 * u ^ 1.15 z[i+1] = 27 * sin(pi * min(1, u / .5) / 2) ^ 1.6 * (u <= .5 and 1 or 1 - ease((u - .5) / .5)) - 2 v[i+1] = .02 + .96 * u end
    local a, b, c = k * 1.7, 2600 + 420 * k, 940 + 130 * k
    crests[k] = S.sheet(S.strip("crest" .. k, {x = x, z = z, v = v, y0 = -HALF, y1 = HALF, ny = 86, u = 1600, bend = function(y) local q = .5 + .5 * sin(y / c * 2 * pi + a * 2) return 60 * sin(y / b * 2 * pi + a) + 22 * sin(y / c * 2 * pi) - 420 * cos(y / 5200 * pi), 0, .72 + .42 * q end}), mat, mid, 0) crests[k].parts[1]:SetTranslucentSortPriority(2)
  end) end
  job(function()
    local n, x, z, v = 12, {}, {}, {} for i = 0, n do local u = i / n x[i+1] = 190 - 520 * u z[i+1] = 88 * sin(3.1416 * min(1, u / .42) / 2) ^ 1.5 * (u <= .42 and 1 or 1 - ease((u - .42) / .58)) - 10 v[i+1] = .02 + .96 * u end
    local bend = function(y) return 90 * sin(y / 2300 * 2 * pi) + 30 * sin(y / 900 * 2 * pi), 0, .85 + .15 * sin(y / 1500 * 2 * pi) end
    -- three parts: the middle one breaks at the island, the other two run on beside it. The ends of every part dive under the water
    local crest, foam = S.solid("crest"), S.paint("surf", {1, .88, .76, .95}, 1) sea.wave = {}
    for i, q in ipairs({{-1300, 1300, 26}, {-5200, -780, 34}, {780, 5200, 34}}) do
      local o = {x = x, z = z, v = v, y0 = q[1], y1 = q[2], ny = q[3], u = 1600, bend = function(y) local dx, dz, k = bend(y) local a, b = y - q[1], q[2] - y local e = ease(min(a / (i == 3 and 900 or 420), b / (i == 2 and 900 or 420))) return dx + 70 * (1 - e), -46 * (1 - e), k * e end}
      sea.wave[i] = {S.sheet(S.strip("wave" .. i, o), crest, {X = mid.X, Y = mid.Y, Z = -5000}, 0), S.sheet(S.strip("wavefoam" .. i, o), foam, {X = mid.X, Y = mid.Y, Z = -5000}, 0)}
    end
    -- how wide the water is at high tide, every metre further in: the wave gets narrower with the bay
    local o = maps.origin sea.span = {}
    for i = 0, 54 do local X, side = -4200 + 100 * i, {}
      for k, s in ipairs({-1, 1}) do local y = 900 while y < 5200 and S.height(o.X + X, o.Y + s * y) < o.Z + HIGH do y = y + 60 end side[k] = y end
      sea.span[i] = side
    end
  end)
  for i = 1, 2 do job(function() sea.rings[i] = S.sheet(S.quad("bitering", 100, 100), S.paint("ringfoam", {1, .10, .03, 1}, 2.4), {X = mid.X, Y = mid.Y, Z = -5000}, 0) end) end
  job(function() sea.bell = S.piece("bell", S.at(P.bell[1], P.bell[2]), 200) end)
  for i, q in ipairs(S.spread(zcore.layout.curve(P.sea_end), 1)) do job(function() local r = S.piece("buoys", S.at(q[1], q[2]), q[3] - 90) r.home = r.at sea.ropes[#sea.ropes+1] = r end) end
  job(function()
    local function round(l) local out = {} for i, q in ipairs(zcore.layout.curve(l, true)) do local a = S.at(q[1], q[2]) out[i] = {X = a.X, Y = a.Y} end return out end
    local loop = round(P.patrol) sea.rounds = {low = loop, high = round(P.patrol_high)}
    local h = S.puppet("beach_shark", S.at(P.patrol[1][1], P.patrol[1][2]), 0, 1.15) h.loop = "swim" sea.shark = {h = h, x = loop[1].X, y = loop[1].Y, yaw = 90, state = "roam", wait = 0, dive = 0, loop = loop, i = 2}
  end)
end
local V = {X = 0, Y = 0, Z = 0}
local function lay(p, x, y, z) V.X, V.Y, V.Z = x, y, z S.put(p, V) end
local TINT = {R = 0, G = 0, B = 0, A = 1}
local GAP = 3.6                         -- seconds between two waves
local function look()
  local t, o = sea.t, maps.origin
  sea.level = LOW + (HIGH - LOW) * sea.tide + 1.9 * sin(t * 1.25) + .9 * sin(t * .71 + 1)
  local z = top()
  local me, slow = not S.wide and S.me(), sea.state == "calm" or sea.state == "high"        -- then the water only breathes, 2 units a second: every other frame will do
  if not slow or B.frame % 2 == 0 then lay(sea.water, o.X - 12700, o.Y, z) V.X, V.Y, V.Z = o.X, o.Y, z S.move(sea.raft, V) end
  local e = calm[B.frame % 6 + 1] if e and e.phase then local c = e.color TINT.R, TINT.G, TINT.B, TINT.A = c[1], c[2], c[3], c[4] * (.62 + .38 * sin(t * .8 + e.phase)) sea.main = sea.main or FName("MainColor") e.mat:SetVectorParameterValue(sea.main, TINT) end
  local now = max(1, min(#froth, floor((sea.level - LOW) / 10 + 1.5))) if now ~= sea.froth then sea.froth = now for i, e in ipairs(froth) do S.show(e, i == now) end end
  -- before the tide it bubbles along the water line around you
  if sea.state == "warn" and B.frame % 2 == 0 then local p = S.me() if p then for _ = 1, 5 do local x, y = p.X + rnd(-900, 900), p.Y + rnd(-1200, 1200)
    if abs(S.height(x, y) - z) < 16 then fx.burst({X = x, Y = y, Z = max(z, S.height(x, y)) + 6}, {shape = "puff", color = {.92, .86, .78}, count = 3, clump = 2, size = {14, 38}, speed = {20, 70}, up = 2.5, gravity = 160, life = {.4, .9}}) end end end end
  for k = 1, 3 do local c = crests[k]
    local p = ((t / GAP) + k) % 3 / 3
    local h = ease(p / .40) * (1 - ease((p - .62) / .38))
    if (h > .02 or c.up) and (not me or me.X - o.X < 2600 - 4300 + 2350 * p or p < .05) then c.up = h > .02 S.put(c, {X = o.X - 4300 + 2350 * p, Y = o.Y, Z = z - 3}, 0, {X = .8 + .5 * h, Y = 1, Z = max(.02, h)}) end
  end
  if sea.wave and (sea.big > 0 or sea.rolled) then sea.rolled = sea.big > 0
    local at, h = {X = o.X - 4200 + 6600 * (sea.roll or 0), Y = o.Y, Z = sea.big > 0 and z or -5000}, {X = .8 + .4 * sea.big, Y = 1, Z = max(.03, sea.big)}
    local f = max(0, min(53.99, (at.X - o.X + 4300) / 100)) local n = floor(f) f = f - n local a, b = sea.span[n], sea.span[n + 1]
    for i = 1, 3 do local w, p, q = sea.wave[i], at, h
      if i == 1 then local k = sea.big * (1 - ease((at.X - o.X + 2000) / 480)) p, q = {X = at.X, Y = at.Y, Z = k > .02 and at.Z or -5000}, {X = h.X, Y = 1, Z = max(.03, k)}
      else q = {X = h.X, Y = (a[i - 1] + (b[i - 1] - a[i - 1]) * f + 150) / 5200, Z = h.Z} end
      S.put(w[1], p, 0, q) S.put(w[2], {X = p.X, Y = p.Y, Z = p.Z + 2.5}, 0, q)
    end end
  local wild = sea.state == "warn" and 1 or .25
  if sea.bell and (not slow or B.frame % 2 == 1) and S.near(sea.bell.at) then local p = sea.bell.at S.put(sea.bell, {X = p.X, Y = p.Y, Z = z + 5 * sin(t * 1.7)}, {Pitch = 16 * wild * sin(t * (2 + 6 * wild)) , Yaw = 200, Roll = 14 * wild * cos(t * (1.6 + 5 * wild))}) end
  local k = B.frame % 4                -- the rope bobs; a quarter of it each frame is enough
  for i, r in ipairs(sea.ropes) do if i % 4 == k and S.near(r.home, 500) then lay(r, r.home.X, r.home.Y, max(z, S.height(r.home.X, r.home.Y)) + 4 + 4 * sin(t * 1.5 + i * .9)) end end
end

---------------------------------------------------------------- the tide
-- where the sea leaves things, away from everything else
local SPOTS = P.clams
local function clam(i)
  local s = S.at(SPOTS[i][1], SPOTS[i][2])
  local yaw = rnd(0, 359)
  local c = {at = s, yaw = yaw, open = 0, t = 0, low = S.piece("clam", s, yaw), lid = S.piece("clamlid", s, yaw), pearl = S.piece("pearl", s, yaw), rich = rnd() < .22, heal = rnd() < .35}
  sea.clams[#sea.clams+1] = c
end
local function step_clams(dt)
  for i = #sea.clams, 1, -1 do local c = sea.clams[i]
    c.t = c.t + dt
    if not c.paid then for _, p in ipairs(S.people()) do if S.dist(p, c.at) < 130 then
      c.paid, c.t = true, 0
      local up = {X = c.at.X, Y = c.at.Y, Z = c.at.Z + 90}
      if S.host() then
        if c.heal and p.a.CurrentHealth < p.a.MaxHealth * .9 then S.heal(p, .25) fx.burst(up, {preset = "hearts", count = 7}) S.sound("MedKitHeal_Meta", up)
        else local n = c.rich and 500 or rnd(1, 4) * 50 zcore.money.add(n) ui.pop(up, "+" .. zcore.money.text(n), {color = c.rich and ui.GOLD or nil}) S.sound("CoinPickup_Meta", up) end
      end
      fx.burst(up, {preset = "stars", count = c.rich and 14 or 6})
      break
    end end end
    if c.paid and c.open < 1 then c.open = min(1, c.open + dt * 4) end
    local sink = max(0, c.t - (c.paid and 2.2 or 60)) * 30
    local a, k = rad(c.yaw), 1 - (1 - c.open) ^ 2
    local shake = c.paid and 0 or 3 * max(0, sin(c.t * 2.1 + i)) ^ 6 * sin(c.t * 40)
    local z = c.at.Z - 4 - sink
    if abs(shake) < .04 then shake = 0 end
    local lid, z2 = z + 200 * k + shake, z + (c.paid and c.t or 0)
    if not S.near(c.at) and sink <= 0 then goto on end
    if lid ~= c.was then c.was = lid S.put(c.lid, {X = c.at.X - cos(a) * 52, Y = c.at.Y - sin(a) * 52, Z = z + 29}, {Pitch = 74 * k + shake + 3, Yaw = c.yaw, Roll = 0}) end
    if z ~= c.z then c.z = z S.put(c.low, {X = c.at.X, Y = c.at.Y, Z = z}) end
    if z2 ~= c.z2 then c.z2 = z2 S.put(c.pearl, {X = c.at.X, Y = c.at.Y, Z = z + 24 + (c.paid and min(1, c.t * 2) * 60 or 0)}, 0, c.paid and max(.01, 1.2 - c.t * 1.2) or 1) end
    if sink > 70 then S.drop(c.lid) S.drop(c.low) S.drop(c.pearl) table.remove(sea.clams, i) end
    ::on::
  end
end
local swept = {}
local FLOATS = {beach_floatie = true, beach_surfer = true}           -- who brought something to float on
local function swims(z) local rec = zcore.zombies.record(z) return rec and (FLOATS[rec.type] or rec.boss) end
sea.swims = swims
local function go(state, secs) sea.state, sea.left, sea.long = state, secs, secs end
function sea.start() if sea.state == "calm" then
  go("warn", 8)
  local me = S.me() local wet = me and (S.on_island(me) or S.rise(S.tile(me.X, me.Y)) < -12)
  ui.toast("High tide!", wet and "Run for the beach, or hold the island" or "Stay off the sandbars", {seconds = 4})
  S.bite.horn() sea.horn = true swept = {}
end end
local function tide(dt)
  sea.left = sea.left - dt
  local k = 1 - max(0, sea.left) / (sea.long or 1)
  if sea.state == "calm" then
    if sea.left <= 0 and sea.auto then sea.start() end
  elseif sea.state == "warn" then                 -- the sea takes a deep breath ...
    sea.tide = -.16 * ease(k * 1.15)
    local n = floor(sea.left)
    if n ~= sea.beat then sea.beat = n S.sound("CountdownBeep_Meta", nil, .7, .55) cam.shake(.25, .5) end
    if sea.horn and k > .5 then sea.horn = nil S.bite.horn() end
    if sea.left <= 0 then go("rise", 5) S.sound("Thunder_Meta", nil, .8) cam.shake(.8, 3.5) end
  elseif sea.state == "rise" then                 -- ... and comes in behind one big wave
    sea.tide = -.16 + 1.16 * ease((k - .38) / .50) sea.big, sea.roll = ease(k / .12) * (1 - ease((k - .70) / .16)), k         -- the wave brings the water: the bars go under as it passes
    if rnd() < dt * 26 then local me = S.me() if me then local x, y = me.X + rnd(-900, 900), me.Y + rnd(-900, 900) local d = S.depth(x, y) if d > 1 and d < 40 then fx.burst({X = x, Y = y, Z = top() + 10}, {shape = "puff", colors = {{.95, .88, .80}, {.75, .85, .85}}, count = 6, clump = 3, size = {18, 46}, speed = {80, 260}, up = 1.4, gravity = 700, life = {.4, .8}, rank = .6}) end end end
    if sea.left <= 0 then go("high", 23) sea.big = 0 end
  elseif sea.state == "high" then sea.tide = 1 if sea.left <= 0 then go("ebb", 8) end
  elseif sea.state == "ebb" then
    sea.tide = 1 - ease(k)
    if k > .55 and not sea.gave then sea.gave = true local t = {} for i = 1, #SPOTS do t[i] = i end for _ = 1, 6 do clam(table.remove(t, rnd(#t))) end end
    if sea.left <= 0 then sea.gave = nil go("calm", rnd(sea.EVERY[1], sea.EVERY[2])) end
  end
  if sea.state == "calm" or sea.state == "warn" then return end
  if S.host() then for _, z in ipairs(S.zombies(.15)) do       -- zombies cannot swim
    if S.wet(z) > 12 and z.a:IsValid() and not swims(z.a) then
      local key = z.a:GetAddress()
      swept[key] = swept[key] or B.now + .25 + rnd() * 1.1
      if B.now > swept[key] then
        swept[key] = nil
        fx.burst({X = z.X, Y = z.Y, Z = top() + 10}, {preset = "bubbles", count = 10}) fx.burst({X = z.X, Y = z.Y, Z = top()}, {shape = "puff", color = {.85, .88, .85}, count = 8, clump = 4, size = {25, 55}, speed = {120, 300}, up = 2, gravity = 800})
        S.kill(z, "normal", {X = -620, Y = rnd(-150, 150), Z = 260})
      end
    end
  end end
end
local function wade(dt)                                     -- water holds you back
  for _, p in ipairs(S.people()) do
    local d = S.wet(p)
    if d > 6 then D.slow(p.a, 1 - .48 * min(1, d / 50), dt)
      local v = p.a:GetVelocity() if v.X * v.X + v.Y * v.Y > 10000 and rnd() < dt * 9 then fx.burst({X = p.X, Y = p.Y, Z = top() + 4}, {shape = "puff", color = {.90, .84, .76}, count = 4, clump = 2, size = {12, 30}, speed = {60, 170}, up = 1.6, gravity = 700, life = {.3, .5}, rank = .5}) end
    end
  end
end

-- the current: while the tide is in, the water drags you off the bars and out to sea. You can walk against it, slowly.
local function tow(dt)
  if sea.tide < .3 then return end
  local me = S.me() if not me or me.a.IsDead then return end
  local d = S.wet(me) if d < 8 then return end
  local x, y = S.uphill(me.X, me.Y) x, y = -x * .75 - .55, -y * .75 local l = max(.2, sqrt(x * x + y * y)) local v = (75 + 125 * min(1, d / 70)) * min(1, sea.tide * 1.5) * dt / l
  local room = S.room(me.X, me.Y)
  if room < .15 then me.a:K2_AddActorWorldOffset({X = 500 * dt, Y = 0, Z = 0}, true, {}, false) return end                   -- slipped under the rope of buoys: back in
  v = v * max(0, min(1, (room - .5) / .8)) me.a:K2_AddActorWorldOffset({X = x * v, Y = y * v, Z = 0}, true, {}, false)          -- it lets go before the rope
  if rnd() < dt * 7 then fx.burst({X = me.X + rnd(-90, 90), Y = me.Y + rnd(-90, 90), Z = top() + 3}, {shape = "puff", color = {.85, .86, .80}, count = 2, clump = 1, size = {10, 26}, speed = {90, 180}, dir = {X = x / l, Y = y / l, Z = .1}, spread = .2, life = {.5, .8}, rank = .5}) end
end

---------------------------------------------------------------- the shark
local HUNGRY = 34                       -- this deep is too deep
local function open(x0, y0, x1, y1)     -- can it swim there in a straight line?
  local n = max(1, floor(sqrt((x1 - x0) ^ 2 + (y1 - y0) ^ 2) / 90)) for i = 1, n do local k = i / n if S.depth(x0 + (x1 - x0) * k, y0 + (y1 - y0) * k) < 22 then return false end end return true
end
local function prey(s)
  local best, d
  local function look_at(l, bonus) for _, p in ipairs(l) do if S.wet(p) > HUNGRY then local e = sqrt((p.X - s.x) ^ 2 + (p.Y - s.y) ^ 2) * bonus if (not d or e < d) and e < (l == S.people() and 1250 or 1500) and open(s.x, s.y, p.X, p.Y) then best, d = p, e end end end end
  look_at(S.people(), .5) look_at(S.zombies(.25), 1)
  s.scent = false for _, p in ipairs(S.people()) do if S.wet(p) > HUNGRY then s.scent = true end end            -- somebody is in deep water, even if it cannot swim there in a straight line yet
  return best, d
end
local function turn(yaw, want, most) local e = (want - yaw + 540) % 360 - 180 return yaw + max(-most, min(most, e)), abs(e) end
local function shark(dt)
  local s = sea.shark if not s then return end
  local h = s.h
  s.wait = s.wait - dt
  local round = sea.rounds[(sea.state == "high" or sea.state == "rise" and sea.tide > .7) and "high" or "low"] if s.loop ~= round then s.loop = round if s.state == "roam" then s.tx = nil end end   -- the flood opens the bay to it
  local under = 0
  if s.state == "roam" or s.state == "hunt" then
    if B.frame % 4 == 0 or not s.looked then s.looked = true s.prey = prey(s) end
    local p = s.prey local d = p and S.dist(p, {X = s.x, Y = s.y}) if p and not p.a:IsValid() then p, d = nil, nil end
    if p and s.wait <= 0 then
      if s.state == "roam" then s.state = "hunt" end
      s.tx, s.ty = p.X, p.Y
      if d < 330 and h.shown then
        s.state, s.t, s.px, s.py, s.leapt, s.bit = "strike", 0, p.X, p.Y, nil, nil
        s.dir = deg(atan(p.Y - s.y, p.X - s.x))
      end
    else                                    -- back on its round: the next corner of it
      if s.state == "hunt" then s.state = "roam" end
      if not s.tx then local best for i, q in ipairs(s.loop) do local e = (q.X - s.x) ^ 2 + (q.Y - s.y) ^ 2 if not best or e < best then best, s.i = e, i end end end
      local q = s.loop[s.i] s.tx, s.ty = q.X, q.Y
      if (q.X - s.x) ^ 2 + (q.Y - s.y) ^ 2 < 200 * 200 then s.i = s.i % #s.loop + 1 end
    end
    local fast = s.state == "hunt" and 620 or (sea.state == "ebb" or s.scent) and 430 or 250
    local off s.yaw, off = turn(s.yaw, deg(atan(s.ty - s.y, s.tx - s.x)), (s.state == "hunt" and 260 or 95) * dt)
    fast = fast * (1 - .5 * min(1, off / 90)) s.x, s.y = s.x + cos(rad(s.yaw)) * fast * dt, s.y + sin(rad(s.yaw)) * fast * dt
    if S.depth(s.x, s.y) < 24 then under = 1 end
    h.rate = s.state == "hunt" and 2 or 1
    if s.state == "hunt" and rnd() < dt * 14 then fx.burst({X = s.x, Y = s.y, Z = top() + 6}, {shape = "puff", color = {.90, .84, .76}, count = 3, clump = 2, size = {14, 34}, speed = {50, 150}, up = 1.2, gravity = 600, life = {.3, .6}, rank = .6}) end
  elseif s.state == "strike" then           -- 1.35 seconds of red ring on the water (wading is slow), then it comes up through it
    s.t = s.t + dt
    local WARN = 1.35
    local k, r = min(1, s.t / WARN), 150
    local z = top() + 4
    if s.t < WARN then
      S.put(sea.rings[1], {X = s.px, Y = s.py, Z = z}, 40 * s.t, r / 36) S.put(sea.rings[2], {X = s.px, Y = s.py, Z = z + 1}, -60 * s.t, r / 36 * k)
      under = min(1, s.t * 3)
    end
    if s.t > WARN - .65 and not s.leapt then s.leapt = true h.play("leap") end
    if s.leapt then under = 0 local a = rad(s.dir) s.x, s.y, s.yaw = s.px - cos(a) * 118, s.py - sin(a) * 118, s.dir end
    if s.t >= WARN and not s.bit then
      s.bit = true for i = 1, 2 do lay(sea.rings[i], s.px, s.py, -5000) end
      local at = {X = s.px, Y = s.py, Z = z + 60}
      cam.shake(1.2, .4) S.sound("Bite" .. rnd(5), at, 1.2, .7)
      fx.burst(at, {shape = "puff", colors = {{.92, .88, .80}, {.65, .78, .78}}, count = 30, clump = 5, size = {30, 80}, speed = {200, 560}, up = 2, gravity = 900, life = {.5, 1}})
      if S.host() then
        D.strike({at = at, radius = r}, {damage = 58, push = 900, lift = 420, from = {X = s.px - 200, Y = s.py}})
        local n = 0
        for _, q in ipairs(S.zombies()) do if S.dist(q, at) < r + 30 then n = n + 1 S.kill(q, "explode", {X = 0, Y = 0, Z = 500}) end end
        if n > 0 then ui.pop({X = at.X, Y = at.Y, Z = at.Z + 90}, "CHOMP!", {color = {1, .35, .3}}) end
      end
    end
    if s.t > WARN + .67 then
      local a = rad(s.dir) s.x, s.y = s.x + cos(a) * 184, s.y + sin(a) * 184 -- the leap carried it on
      s.state, s.wait, s.tx, s.dive = "roam", 3.2, nil, 1
    end
  end
  if h.once then s.dive = 0 else
    s.dive = s.dive + max(-dt * 1.6, min(dt * 2.6, under - s.dive))
  end
  h.at, h.yaw = {X = s.x, Y = s.y, Z = top() - 130 * ease(s.dive) - (h.once and 0 or 6)}, s.yaw
  h.far = not h.once and s.state ~= "strike" and not S.near(h.at, 200)
end

S.step("sea", function(dt) sea.t = sea.t + dt tide(dt) look() wade(dt) tow(dt) step_clams(dt) shark(dt) end)
S.stops[#S.stops+1] = function()
  sea.state, sea.left, sea.tide, sea.big, sea.gave, swept = "calm", 60, 0, 0, nil, {}
  local s = sea.shark
  if s then for i = 1, 2 do lay(sea.rings[i], 0, 0, -5000) end s.state, s.wait, s.tx, s.dive = "roam", 3.2, nil, 1 end
end

-- The game's own storm has no business on this beach: hold its lightning back while somebody is here (it goes on as usual after that).
local sky
S.step("fair", function()
  if B.frame % 60 ~= 0 then return end
  if not (sky and sky:IsValid()) then sky = FindFirstOf("BP_Atmospherics_C") end
  if sky and sky:IsValid() and sky.TimeUntilLightning < 5 then sky.TimeUntilLightning = 30 end
end)
