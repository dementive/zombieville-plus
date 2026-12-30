-- zcore.layout: tools for maps that look DESIGNED: paved streets, squares and paths with clean kerbs, rows in rhythm, groups that
-- belong together, and a checker that finds everything that stands around without a reason. Read docs/MAPS.md, "Level design", first.
--
-- 1. SURFACES (a field of the map, next to `grid`; draw them on "," ground). Col/row as everywhere: 1.5 = halfway to the next tile.
--   surfaces = {
--     {name = "street", texture = "pave_cobble.png", kerb = {color = "pave_kerb.png", width = 16, height = 9},
--      lines = {{width = 1.7, {0, 6}, {14, 6}}, {width = 1.3, {5, 6}, {5, 11}, {10, 11}, {10, 6}}},          streets: points joined by straight pieces
--      areas = {{3, 3, 7, 5}, {circle = {9, 9}, r = 1.4}, {poly = {{1,1},{3,1},{2,3}}}}, round = .25},          squares: left, top, right, bottom
--     {name = "walk", texture = "pave_slabs.png", around = "street", by = .45},      follows the street on both sides, corners and all
--     {name = "plaza", texture = "pave_brick.png", areas = {...}},
--   }
--   The first in the list lies on top and cuts the ones after it, so junctions and crossings come out clean by themselves.
--   texture: a file in your map folder or in art/map (tools/pavingart.py makes them); tile = 500 units for one repeat; up = extra height.
--   Points outside the drawing are allowed: a street may run on through the scenery.
--   CURVES: anything that takes a list of points takes these: layout.curve({{2,3},{5,1},{9,4}} [, closed]) = a smooth line through the points,
--   layout.arc({c, r}, radius, from, to) = part of a circle (0 = up, clockwise), layout.blob({c, r}, rx, ry, seed, wobble) = an uneven round patch.
--     lines = {layout.with(layout.curve(points), {width = 1.4})}      areas = {{poly = layout.blob({6, 8}, 1.7, 1.4, 5)}}
--   barriers = {points, ...}   invisible walls along any line (a field of the map, like surfaces); layout.wall(fences, points, {part = ...}) sets a
--   fence along any line. Sketches with coordinates: docs/plans/*.svg (one unit = one tile, the numbers can be copied).
-- 2. THINGS IN ORDER (they add to the list `props`; all pure arithmetic, usable while the pack loads)
--   layout.along(props, "StreetLight", {{2,6},{12,6}}, {every = 1.5, side = 1, off = 1.05, yaw = 0, start = .5, skip = {{5,6,1}}, scale = 1})
--        every 1.5 tiles along the line, 1.05 tiles to its right (side = -1 left, "both"), facing the line (+ yaw); skip = circles left free
--   local seat = layout.set("park_bench", {{"Bench", 0, 0, 90}, {"MallTrashcan", .28, 0, 180}, {"StreetLightFancy", -.32, -.1, 180}, {"Shrub2", .5, -.15}})
--   layout.put(props, seat, col, row, 180)     a group drawn once, facing down (180), then placed and turned as one thing, as often as you like
-- 3. layout.check(def) -> list of complaints, numbers. tools/mapview.py prints it under the pictures.
--        A thing that stands alone ON PURPOSE says so: {"my/statue", 7, 7, 180, why = "centre of the square"}
local L = {STEP = 40, sets = {}}
local T = 500
local floor, sqrt, min, max, abs, rad, cos, sin, huge = math.floor, math.sqrt, math.min, math.max, math.abs, math.rad, math.cos, math.sin, math.huge

---------------------------------------------------------------- lines that are not straight
function L.curve(p, closed)
  local out, n = {}, #p
  local function at(i) if closed then return p[(i - 1) % n + 1] end return p[max(1, min(n, i))] end
  for i = 1, closed and n or n - 1 do
    local a, b, c, d = at(i - 1), at(i), at(i + 1), at(i + 2)
    local steps = max(2, min(10, floor(sqrt((c[1] - b[1]) ^ 2 + (c[2] - b[2]) ^ 2) * 3 + .5)))
    for k = 0, steps - 1 do
      local t = k / steps local t2, t3 = t * t, t * t * t
      local function f(j) return .5 * (2 * b[j] + (c[j] - a[j]) * t + (2 * a[j] - 5 * b[j] + 4 * c[j] - d[j]) * t2 + (3 * b[j] - a[j] - 3 * c[j] + d[j]) * t3) end
      out[#out+1] = {f(1), f(2)}
    end
  end
  out[#out+1] = closed and {out[1][1], out[1][2]} or {p[n][1], p[n][2]}
  return out
end
function L.arc(c, radius, from, to)
  local out, n = {}, max(2, math.ceil(abs(to - from) * radius / 25))
  for i = 0, n do local a = rad(from + (to - from) * i / n) out[#out+1] = {c[1] + sin(a) * radius, c[2] - cos(a) * radius} end
  return out
end
function L.blob(c, rx, ry, seed, wobble)
  local p, q = {}, (seed or 1) * 7919 + 13
  for i = 0, 11 do
    q = (q * 16807) % 2147483647
    local a, k = i / 12 * 2 * math.pi, 1 + (q / 2147483647 - .5) * 2 * (wobble or .12)
    p[#p+1] = {c[1] + sin(a) * rx * k, c[2] - cos(a) * (ry or rx) * k}
  end
  return L.curve(p, true)
end
function L.with(points, o) local t = {} for i, p in ipairs(points) do t[i] = p end for k, v in pairs(o) do t[k] = v end return t end
function L.wall(fences, points, o)
  for i = 1, #points - 1 do local f = {from = points[i], to = points[i + 1]} for k, v in pairs(o or {}) do f[k] = v end fences[#fences+1] = f end
end

---------------------------------------------------------------- shapes: distance to the edge in units, negative inside
local function seg(px, py, ax, ay, bx, by)
  local dx, dy = bx - ax, by - ay
  local k = dx * dx + dy * dy
  k = k > 0 and max(0, min(1, ((px - ax) * dx + (py - ay) * dy) / k)) or 0
  local x, y = px - ax - dx * k, py - ay - dy * k
  return sqrt(x * x + y * y)
end
local function shapes(s)
  local out, round = {}, (s.round or .15) * T
  for _, l in ipairs(s.lines or {}) do
    local w, n = (l.width or 1.5) * T / 2, #l
    for i = 1, l.loop and n or n - 1 do
      local a, b = l[i], l[i % n + 1]
      local ax, ay, bx, by = a[1] * T, a[2] * T, b[1] * T, b[2] * T
      out[#out+1] = {min(ax, bx) - w, min(ay, by) - w, max(ax, bx) + w, max(ay, by) + w, function(x, y) return seg(x, y, ax, ay, bx, by) - w end}
    end
  end
  for _, a in ipairs(s.areas or {}) do
    if a.circle then
      local cx, cy, r = a.circle[1] * T, a.circle[2] * T, a.r * T
      out[#out+1] = {cx - r, cy - r, cx + r, cy + r, function(x, y) return sqrt((x - cx) ^ 2 + (y - cy) ^ 2) - r end}
    elseif a.poly then
      local p, x1, y1, x2, y2 = {}, huge, huge, -huge, -huge
      for i, q in ipairs(a.poly) do p[i] = {q[1] * T, q[2] * T} x1, y1, x2, y2 = min(x1, p[i][1]), min(y1, p[i][2]), max(x2, p[i][1]), max(y2, p[i][2]) end
      out[#out+1] = {x1, y1, x2, y2, function(x, y)
        local d, inside, j = huge, false, #p
        for i = 1, #p do
          local a1, b1 = p[i], p[j]
          d = min(d, seg(x, y, a1[1], a1[2], b1[1], b1[2]))
          if (a1[2] > y) ~= (b1[2] > y) and x < (b1[1] - a1[1]) * (y - a1[2]) / (b1[2] - a1[2]) + a1[1] then inside = not inside end
          j = i
        end
        return inside and -d or d
      end}
    else
      local x1, y1, x2, y2 = a[1] * T, a[2] * T, a[3] * T, a[4] * T
      local cx, cy, r = (x1 + x2) / 2, (y1 + y2) / 2, min(round, (x2 - x1) / 2, (y2 - y1) / 2)
      local hx, hy = (x2 - x1) / 2 - r, (y2 - y1) / 2 - r
      out[#out+1] = {x1, y1, x2, y2, function(x, y)
        local qx, qy = abs(x - cx) - hx, abs(y - cy) - hy
        return sqrt(max(qx, 0) ^ 2 + max(qy, 0) ^ 2) + min(max(qx, qy), 0) - r
      end}
    end
  end
  return out
end

-- solve(def): every surface with two functions of a place in units: own(x, y) = its own outline, cut(x, y) = with everything above it cut out
function L.solve(def)
  if def.solved then return def.solved end
  local list, by_name = {}, {}
  for i, s in ipairs(def.surfaces or {}) do
    local e = {spec = s, name = s.name or tostring(i), kerb = s.kerb and (s.kerb.width or 16) or 0}
    local own = shapes(s)
    local base = s.around and (by_name[s.around] or error(def.id .. ": surface '" .. e.name .. "' goes around '" .. s.around .. "', which must stand before it"))
    local by = (s.by or .4) * T
    if #own == 0 and not base then error(def.id .. ": surface '" .. e.name .. "' has no lines, areas or around") end
    function e.own(x, y)
      local d = base and base.own(x, y) - by or huge
      for k = 1, #own do
        local q = own[k]
        local far = max(q[1] - x, x - q[3], q[2] - y, y - q[4])
        if far < d then d = min(d, q[5](x, y)) end
      end
      return d
    end
    local above = {table.unpack(list)}
    function e.over(x, y) local d = -huge for k = 1, #above do local a = above[k] d = max(d, a.kerb - a.own(x, y)) end return d end
    function e.cut(x, y) return max(e.own(x, y), e.over(x, y)) end
    list[#list+1], by_name[e.name] = e, e
  end
  def.solved = list
  return list
end
-- on(def, col, row) -> name of the surface there, or nil;   edge(def, col, row) -> distance in tiles to the nearest edge of any surface
function L.on(def, c, r) for _, e in ipairs(L.solve(def)) do if e.own(c * T, r * T) <= 0 then return e.name end end end
function L.edge(def, c, r) local d = huge for _, e in ipairs(L.solve(def)) do d = min(d, abs(e.own(c * T, r * T))) end return d / T end

---------------------------------------------------------------- building the surfaces
local function mesh() return {v = {}, n = {}, uv = {}, t = {}} end
local UP = {X = 0, Y = 0, Z = 1}
-- jobs(def, map, origin, lift): small pieces of work for zcore.maps, one strip of ground each
function L.jobs(def, map, origin, lift)
  local out = {}
  for _, line in ipairs(def.barriers or {}) do for i = 1, #line - 1 do out[#out+1] = function()      -- the game's own invisible wall, turned along the line
    local a, b, m = line[i], line[i + 1], require("zcore.maps")
    local cls = StaticFindObject("/Game/Environment/Props/BP_Blocker.BP_Blocker_C")
    local dx, dy = -(b[2] - a[2]), b[1] - a[1] local len = sqrt(dx * dx + dy * dy)
    local w = require("UEHelpers").GetWorld():SpawnActor(cls, m.at((a[1] + b[1]) / 2, (a[2] + b[2]) / 2), {Pitch = 0, Yaw = def.turn + math.deg(math.atan(dy, dx)), Roll = 0})
    if w:IsValid() then w:SetActorScale3D({X = len * 5 + .3, Y = .4, Z = 3}) map.actors[#map.actors+1] = w end
  end end end
  if not def.surfaces then return out end
  local A, KMath = require("zcore.assets"), StaticFindObject("/Script/Engine.Default__KismetMathLibrary")
  local maps, S = require("zcore.maps"), L.STEP
  local ox, oy, m = (def.w + 1) / 2 * T, (def.h + 1) / 2 * T, def.margin or 4
  local x0, x1, y0, y1 = (.5 - m) * T, (def.w + .5 + m) * T, (.5 - m) * T, (def.h + .5 + m) * T
  local q = KMath:Conv_RotatorToQuaternion({Pitch = 0, Yaw = def.turn, Roll = 0})
  local mats = {}
  local function material(file)
    if not mats[file] then
      local f = file:find("/", 1, true) and file or (def.folder and def.folder .. "/" .. file)
      local tex = f and A.texture(f) or A.texture(maps.file(file)) or error(def.id .. ": cannot read the picture " .. file)
      mats[file] = A.material(map.ground, tex)
    end
    return mats[file]
  end
  local count = 0
  local function send(g, file)
    if #g.t == 0 then return end
    count = count + 1
    local c = map.ground:AddComponentByClass(StaticFindObject("/Script/ProceduralMeshComponent.ProceduralMeshComponent"), true, {Rotation = q, Translation = origin, Scale3D = {X=1,Y=1,Z=1}}, false)
    c:SetCollisionEnabled(0) c:SetCastShadow(false)
    c:CreateMeshSection_LinearColor(0, g.v, g.t, g.n, g.uv, {}, {}, {}, {}, {}, false, false)
    c:SetMaterial(0, material(file))
    map.surfaces = count
  end
  for _, e in ipairs(L.solve(def)) do
    local s, tile = e.spec, e.spec.tile or T
    local z, k = lift + 1.5 + (s.up or 0), s.kerb
    local kw, kh, ktex = e.kerb, k and (k.height or 9) or 0, k and (k.texture or k.color or "pave_kerb.png")
    local function vert(g, x, y, zz, n, u, v)                      -- plan (col to the right, row down) -> the map's own frame (X up, Y right)
      local i = #g.v + 1
      g.v[i], g.n[i], g.uv[i] = {X = oy - y, Y = x - ox, Z = zz}, n or UP, {X = u or x / tile, Y = v or y / tile}
      return i - 1
    end
    local function fan(g, p, zz)
      local f = vert(g, p[1][1], p[1][2], zz) local b = vert(g, p[2][1], p[2][2], zz)
      for i = 3, #p do local c = vert(g, p[i][1], p[i][2], zz) local t = g.t t[#t+1], t[#t+2], t[#t+3] = f, c, b b = c end
    end
    local function normal(x, y) local a, b = e.own(x + 4, y) - e.own(x - 4, y), e.own(x, y + 4) - e.own(x, y - 4) local d = max(1e-6, sqrt(a * a + b * b)) return a / d, b / d end
    local run_len = 0
    local function kerb(g, a, b)
      if e.over(a[1], a[2]) > kw / 2 or e.over(b[1], b[2]) > kw / 2 or abs(e.own(a[1], a[2])) > 22 or abs(e.own(b[1], b[2])) > 22 then return end
      local ax, ay = normal(a[1], a[2]) local bx, by = normal(b[1], b[2])
      local len = sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2) local u0, u1 = run_len / 100, (run_len + len) / 100 run_len = run_len + len
      local function quad(p1, p2, p3, p4, n1, n2, v0, v1)            -- p1-p2 along the edge, p4-p3 the other side
        local i = vert(g, p1[1], p1[2], p1[3], n1, u0, v0) vert(g, p2[1], p2[2], p2[3], n2, u1, v0) vert(g, p3[1], p3[2], p3[3], n2, u1, v1) vert(g, p4[1], p4[2], p4[3], n1, u0, v1)
        local t = g.t for _, o in ipairs({0, 1, 2, 0, 2, 3, 0, 2, 1, 0, 3, 2}) do t[#t+1] = i + o end
      end
      local top, w2 = z + kh, kw
      local a2, b2 = {a[1] + ax * w2, a[2] + ay * w2}, {b[1] + bx * w2, b[2] + by * w2}
      local na, nb, ia, ib = {X = -ay, Y = ax, Z = .25}, {X = -by, Y = bx, Z = .25}, {X = ay, Y = -ax, Z = .25}, {X = by, Y = -bx, Z = .25}
      quad({a[1], a[2], top}, {b[1], b[2], top}, {b2[1], b2[2], top}, {a2[1], a2[2], top}, UP, UP, .1, .6)
      quad({a[1], a[2], z - 2}, {b[1], b[2], z - 2}, {b[1], b[2], top}, {a[1], a[2], top}, ia, ib, .65, .95)
      quad({a2[1], a2[2], lift - 3}, {b2[1], b2[2], lift - 3}, {b2[1], b2[2], top}, {a2[1], a2[2], top}, na, nb, .65, .95)
    end
    local rows, per = floor((y1 - y0) / S), 25
    for first = 0, rows - 1, per do
    local nx, last, g, kg, prev = floor((x1 - x0) / S), min(rows, first + per)
    for top_row = first, last, 4 do out[#out+1] = function()     -- one mesh per 25 rows, worked out 4 rows at a time: a whole one at once froze the game for up to half a second
      if top_row == first then g, kg, prev = mesh(), mesh(), nil end
      for j = top_row, min(last, top_row + 3) do
        local line, y = {}, y0 + j * S
        for i = 0, nx do line[i] = e.cut(x0 + i * S, y) end
        if prev then
          local ya, from = y - S, nil
          local function close(i) if from then fan(g, {{x0 + from * S, ya}, {x0 + i * S, ya}, {x0 + i * S, y}, {x0 + from * S, y}}, z) from = nil end end
          for i = 0, nx - 1 do
            local a, b, c, d = prev[i], prev[i+1], line[i+1], line[i]
            if a <= 0 and b <= 0 and c <= 0 and d <= 0 then from = from or i
            else
              close(i)
              if a <= 0 or b <= 0 or c <= 0 or d <= 0 then
                local xa, xb = x0 + i * S, x0 + (i + 1) * S
                local P, V = {{xa, ya}, {xb, ya}, {xb, y}, {xa, y}}, {a, b, c, d}
                local poly, cross = {}, {}
                for u = 1, 4 do
                  local w = u % 4 + 1
                  if V[u] <= 0 then poly[#poly+1] = P[u] end
                  if (V[u] <= 0) ~= (V[w] <= 0) then
                    local f = V[u] / (V[u] - V[w])
                    local p = {P[u][1] + (P[w][1] - P[u][1]) * f, P[u][2] + (P[w][2] - P[u][2]) * f, out = V[u] <= 0}
                    poly[#poly+1] = p cross[#cross+1] = p
                  end
                end
                if #poly >= 3 then fan(g, poly, z) end
                if k then for u = 1, #cross do if cross[u].out then kerb(kg, cross[u], cross[u % #cross + 1]) end end end
              end
            end
          end
          close(nx)
        end
        prev = line
      end
      if top_row + 4 > last then send(g, s.texture) if k then send(kg, ktex) end g, kg, prev = nil, nil, nil end
    end end
    end
  end
  return out
end

---------------------------------------------------------------- things in order
function L.along(props, part, line, o)
  local every, off, pos, out = o.every or 1.5, o.off or 0, o.start or (o.every or 1.5) / 2, {}
  local sides = o.side == "both" and {1, -1} or {o.side or 1}
  local done = 0
  for i = 1, #line - 1 do
    local a, b = line[i], line[i + 1]
    local dc, dr = b[1] - a[1], b[2] - a[2]
    local len = sqrt(dc * dc + dr * dr)
    while pos <= done + len + 1e-6 do
      local k = (pos - done) / len
      for _, side in ipairs(sides) do
        local c, r = a[1] + dc * k - dr / len * off * side, a[2] + dr * k + dc / len * off * side     -- right of the direction of travel
        local free = true
        for _, s in ipairs(o.skip or {}) do if (c - s[1]) ^ 2 + (r - s[2]) ^ 2 < s[3] ^ 2 then free = false end end
        if free then                                                 -- facing the line: from the thing back towards it
          local fc, fr = dr / len * side, -dc / len * side
          if off == 0 then fc, fr = -dr / len, dc / len end
          local p = {part, c, r, math.deg(math.atan(fc, -fr)) + (o.yaw or 0), row = true}
          for key, v in pairs(o) do if not ({every = 1, off = 1, start = 1, side = 1, yaw = 1, skip = 1})[key] then p[key] = v end end
          props[#props+1] = p out[#out+1] = p
        end
      end
      pos = pos + every
    end
    done = done + len
  end
  return out
end
function L.set(name, items) local s = {name = name, items = items} L.sets[name] = s return s end
function L.put(props, set, c, r, yaw, o)
  if type(set) == "string" then set = L.sets[set] or error("no group called " .. set) end
  local a = rad((yaw or 180) - 180)
  L.n = (L.n or 0) + 1
  for _, it in ipairs(set.items) do
    local p = {} for k, v in pairs(it) do p[k] = v end
    p[2], p[3] = c + it[2] * cos(a) - it[3] * sin(a), r + it[2] * sin(a) + it[3] * cos(a)
    p[4], p.set = (it[4] or 0) + (yaw or 180) - 180, set.name .. L.n
    for k, v in pairs(o or {}) do p[k] = v end
    props[#props+1] = p
  end
end

---------------------------------------------------------------- the checker
local FLAT, BIG = 26, 300      -- lower than this = a mark on the ground; wider than this = a building or landmark
function L.check(def)
  local A, maps = require("zcore.assets"), require("zcore.maps")
  local parts, bad = require("zcore.map_parts"), {}
  local function say(...) bad[#bad+1] = string.format(...) end
  local function size(p)
    if not p[1]:find("/", 1, true) then local e = parts[p[1]] return e and e.size or {60, 60, 60} end
    p.size_ = p.size_ or (function()
      local raw = loadfile(maps.model(p[1], def) .. ".lua")() local a, b, c, d, h = huge, -huge, huge, -huge, 0
      local function scan(v) for _, q in ipairs(v) do a, b, c, d, h = min(a, q[1]), max(b, q[1]), min(c, q[2]), max(d, q[2]), max(h, q[3]) end end
      scan(raw.v) for _, g in ipairs(raw.glow or {}) do scan(g.v) end
      return {b - a, d - c, h}
    end)()
    return p.size_
  end
  local inside = function(p) return p[2] > .5 and p[2] < def.w + .5 and p[3] > .5 and p[3] < def.h + .5 end
  -- the ground: how much of it is something with a purpose?
  local n, paved = 0, 0
  for c = 1, def.w do for r = 1, def.h do
    local k = maps.cell(def, c, r)
    if ("#=PE_.,"):find(k, 1, true) then for i = -1, 1 do for j = -1, 1 do n = n + 1 if ("#=PE_"):find(k, 1, true) or L.on(def, c + i / 3, r + j / 3) then paved = paved + 1 end end end end
  end end
  local share = n > 0 and paved / n or 0
  if share < .3 then say("only %.0f%% of the ground is a shape of its own (path, square, ice, ring, slab ...); the rest is one plain texture. The ground must draw the plan.", share * 100) end
  local function road_edge(c, r)                                       -- distance in tiles to the border between a road or car park and the rest
    local d = huge
    for i = -1, 1 do for j = -1, 1 do
      local c0, r0 = floor(c + .5) + i, floor(r + .5) + j
      if ("#=PEr_"):find(maps.cell(def, c0, r0), 1, true) then
        local x, y = max(abs(c - c0) - .5, 0), max(abs(r - r0) - .5, 0) d = min(d, max(sqrt(x * x + y * y), 0))
        if x == 0 and y == 0 then d = 0 end
      end
    end end
    return d
  end
  local big, small = {}, {}
  for _, p in ipairs(def.props) do if inside(p) then
    local s, k = size(p), p.scale or 1 local w = max(s[1], s[2]) * k
    if type(k) ~= "number" then w, k = max(s[1], s[2]), 1 end
    if s[3] * k >= FLAT then if w >= BIG then big[#big+1] = {p, w / T / 2, s} else small[#small+1] = {p, w / T / 2} end end
  end end
  local groups = {} for _, q in ipairs(small) do if q[1].set then groups[q[1].set] = (groups[q[1].set] or 0) + 1 end end
  local orphans = {}
  for _, q in ipairs(small) do
    local p = q[1]
    if not (p.why or p.row or (p.set and groups[p.set] >= 3)) then
      local d = min(L.edge(def, p[2], p[3]), road_edge(p[2], p[3]))
      for _, b in ipairs(big) do d = min(d, sqrt((p[2] - b[1][2]) ^ 2 + (p[3] - b[1][3]) ^ 2) - b[2]) end
      for _, f in ipairs(def.fences or {}) do d = min(d, seg(p[2], p[3], f.from[1], f.from[2], f.to[1], f.to[2])) end
      if d - q[2] > .45 then orphans[#orphans+1] = string.format("%s (%.1f, %.1f)", p[1]:match("[^/]+$"), p[2], p[3]) end
    end
  end
  if #orphans > max(2, #small * .06) then say("%d of %d small things belong to nothing (the original: 5%%) (no edge, building, fence, row or group near): %s", #orphans, #small, table.concat(orphans, ", ", 1, min(14, #orphans))) end
  return bad, {paved = share, big = #big, small = #small, orphans = #orphans}
end
return L
