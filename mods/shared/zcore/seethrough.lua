-- zcore.seethrough: houses, trees, tents and roofs between the camera and the player turn to glass while they are in the way.
-- Works by itself for everything the game's own town is made of, for all maps of zcore.maps and for everything built with
-- assets.building. A setting ("See-through roofs") switches it off.
--   seethrough.add(parts, {X=,Y=,Z=}, yaw, {x0,y0,z0, x1,y1,z1})     something you built in another way: its visible components, where it
--                                                                     stands, how it is turned, and its corners in its own frame. Returns a
--                                                                     thing with .off() (not needed when the parts are simply destroyed)
local M = {on = true, LOW = 215, GLASS = .17, EDGE = .5}      -- things lower than this never hide anybody; how much of them stays visible
-- EDGE: glass has one flat color, so a thicker pane looks like a grey wall. The change between glass and real happens here.
local B = require("zcore.bus")
local UEHelpers = require("UEHelpers")
local A = require("zcore.assets")
local KML = StaticFindObject("/Script/Engine.Default__KismetMaterialLibrary")
local MESH = StaticFindObject("/Script/Engine.MeshComponent")
local SOFT = "/Game/MasterMaterials/M_MYWIDGE.M_MYWIDGE"
local CELL = 800
local floor, min, max, abs, sin, cos, rad, sqrt = math.floor, math.min, math.max, math.abs, math.sin, math.cos, math.rad, math.sqrt
local grid, ghosts, tallest = {}, {}, 0

local function put(e)                                          -- into every square of the ground plan that it touches
  local r = sqrt(max(e.x0 * e.x0, e.x1 * e.x1) + max(e.y0 * e.y0, e.y1 * e.y1))
  tallest = max(tallest, e.z1)
  for cx = floor((e.X - r) / CELL), floor((e.X + r) / CELL) do for cy = floor((e.Y - r) / CELL), floor((e.Y + r) / CELL) do
    local k = cx * 100000 + cy
    local l = grid[k] if not l then l = {} grid[k] = l end
    l[#l+1] = e
  end end
  return e
end
local function entry(X, Y, Z, yaw, b, slim)
  local a = rad(yaw)
  local mx, my, hx, hy = (b[1] + b[4]) / 2, (b[2] + b[5]) / 2, (b[4] - b[1]) / 2 * (slim or .94), (b[5] - b[2]) / 2 * (slim or .94)
  return {X = X, Y = Y, c = cos(a), s = sin(a), x0 = mx - hx, x1 = mx + hx, y0 = my - hy, y1 = my + hy, z0 = Z + b[3], z1 = Z + b[6]}
end
function M.add(parts, at, yaw, b)
  if b[6] < M.LOW or max(b[4] - b[1], b[5] - b[2]) < 110 then return {off = function() end} end
  local e = entry(at.X, at.Y, at.Z, yaw or 0, b)
  e.parts = parts
  local c = parts[1] e.owner = c and c:IsValid() and c:GetOwner():GetAddress() or nil
  e.off = function() e.dead = true end
  return put(e)
end

---------------------------------------------------------------- collecting
local meshes = {}
local function look_at(c)                                      -- one component of the game's own scenery
  if not c:IsValid() then return end
  local sm = c.StaticMesh
  if not sm:IsValid() then return end
  local k = sm:GetAddress()
  local m = meshes[k]
  if m == nil then
    local q = sm:GetBoundingBox()
    local w = max(q.Max.X - q.Min.X, q.Max.Y - q.Min.Y)
    local n = sm:GetFName():ToString()
    m = q.Max.Z >= 60 and w >= 110 and w < 4000 and {b = {q.Min.X, q.Min.Y, q.Min.Z, q.Max.X, q.Max.Y, q.Max.Z}, slim = n:find("Tree") and .62 or nil} or false
    meshes[k] = m
  end
  if not m or c:IsA(StaticFindObject("/Script/Engine.InstancedStaticMeshComponent")) then return end
  local s = c:K2_GetComponentScale()
  local b = {m.b[1] * s.X, m.b[2] * s.Y, m.b[3] * s.Z, m.b[4] * s.X, m.b[5] * s.Y, m.b[6] * s.Z}
  if b[6] < M.LOW or max(b[4] - b[1], b[5] - b[2]) < 110 then return end
  local r, l = c:K2_GetComponentRotation(), c:K2_GetComponentLocation()
  if abs(r.Pitch) > 5 or abs(r.Roll) > 5 then return end
  local e = entry(l.X, l.Y, l.Z, r.Yaw, b, m.slim)
  e.actor = c:GetOwner() e.owner = e.actor:GetAddress()
  put(e)
end
local todo, at, hurry = nil, 1, 0
local function collect(list) todo, at = list, 1 end
local function work(dt)                                          -- a little per frame
  if not todo then return end
  local t0 = os.clock()
  hurry = hurry - dt
  local budget = hurry > 0 and .009 or .003                    -- quick while the town still fades in, then unnoticed
  while at <= #todo do
    at = at + 1
    B.guard(M, "see-through", look_at, todo[at - 1])
    if at % 8 == 0 and os.clock() - t0 > budget then return end
  end
  todo = nil
  M.ready = true
end

---------------------------------------------------------------- glass
local white
local function parts_of(e)
  if e.parts then return e.parts end
  local l = {}
  if e.actor:IsValid() then for _, c in ipairs(e.actor:K2_GetComponentsByClass(MESH) or {}) do c = c.get and c:get() or c if c:IsValid() then l[#l+1] = c end end end
  return l
end
local function show(g)
  local a = g.a
  for _, k in ipairs(g.comps) do if k.c:IsValid() and k.m:IsValid() then k.m:SetVectorParameterValue(FName("TintColorAndOpacity"), {R = k.tint[1], G = k.tint[2], B = k.tint[3], A = a}) end end
end
-- The real materials are kept in spare slots of the same component, so that the engine does not throw them away meanwhile.
local function to_glass(e)
  local base = StaticFindObject(SOFT)
  if not base:IsValid() then return end
  white = require("zcore").root .. "/art/map/white.png"
  local g = {e = e, comps = {}, a = M.EDGE, want = M.GLASS}
  for _, c in ipairs(parts_of(e)) do if c:IsValid() then
    local n = c:GetNumMaterials()
    if n > 0 and c:IsVisible() then
      local first = c:GetMaterial(0)
      local tex = first:IsValid() and first:GetClass():GetFName():ToString() == "MaterialInstanceDynamic" and first:GetBaseMaterial():GetFName():ToString() == "M_ZombieMaterial" and first:K2_GetTextureParameterValue(FName("MainColor"))
      tex = tex and tex:IsValid() and tex or nil
      local m = KML:CreateDynamicMaterialInstance(c, base, FName("None"), 0)
      m:SetTextureParameterValue(FName("SlateUI"), tex or A.texture(white))
      for i = 0, n - 1 do c:SetMaterial(n + i, c:GetMaterial(i)) c:SetMaterial(i, m) end
      g.comps[#g.comps+1] = {c = c, m = m, n = n, tint = tex and {.42, .44, .50} or {.065, .078, .10}}
    end
  end end
  ghosts[e] = g
  show(g)
  return g
end
local function solid(g)
  for _, k in ipairs(g.comps) do if k.c:IsValid() then for i = 0, k.n - 1 do k.c:SetMaterial(i, k.c:GetMaterial(k.n + i)) end end end
  ghosts[g.e] = nil
end

---------------------------------------------------------------- who is in the way?
-- e hides the point p when the line from p towards the camera (dx, dy, dz) runs through its box, made bigger by `more`
local function hides(e, px, py, pz, dx, dy, dz, more)
  local rx, ry = px - e.X, py - e.Y
  local x, y, u, v = rx * e.c + ry * e.s, ry * e.c - rx * e.s, dx * e.c + dy * e.s, dy * e.c - dx * e.s
  local t0, t1 = 30, 6000
  local function slab(p, d, a, b)
    if abs(d) < 1e-6 then return p > a and p < b end
    local n, f = (a - p) / d, (b - p) / d
    if n > f then n, f = f, n end
    t0, t1 = max(t0, n), min(t1, f)
    return t0 < t1
  end
  return slab(x, u, e.x0 - more, e.x1 + more) and slab(y, v, e.y0 - more, e.y1 + more) and slab(pz, dz, e.z0 - more, e.z1 + more * .5)
end
function M.check(p, yaw, pitch)                                -- called by the camera ten times a second
  local seen = {}
  if M.on and M.ready then
    local a, b = rad(yaw), rad(-pitch)
    local dx, dy, dz = -cos(a) * cos(b), -sin(a) * cos(b), sin(b)
    local far = min(3000, (tallest - p.Z) / max(.2, math.tan(b)))
    local last
    for d = 0, far + 200, 380 do
      local k = floor((p.X - cos(a) * d) / CELL) * 100000 + floor((p.Y - sin(a) * d) / CELL)
      if k ~= last then
        last = k
        for _, e in ipairs(grid[k] or {}) do if not e.dead and not seen[e] then
          local g = ghosts[e]
          if hides(e, p.X, p.Y, p.Z + 25, dx, dy, dz, g and 70 or 0) then seen[e] = true if not g then to_glass(e) end end
        end end
      end
    end
  end
  for e, g in pairs(ghosts) do
    if seen[e] then g.want, g.free = M.GLASS, 0 else g.free = (g.free or 0) + .1 if g.free > .25 then g.want = M.EDGE end end
  end
end
function M.step(dt)
  work(dt)
  for _, g in pairs(ghosts) do
    if g.a ~= g.want then
      local s = dt * 2
      g.a = g.want < g.a and max(g.want, g.a - s) or min(g.want, g.a + s)
      show(g)
      if g.a >= M.EDGE then solid(g) end
    end
  end
end
function M.count() local n = 0 for _ in pairs(ghosts) do n = n + 1 end return n end

local boxes = {}
local old = A.building                                         -- everything built with assets.building is known from now on
function A.building(actor, path, where, yaw, s)
  local parts = old(actor, path, where, yaw, s)
  local b = boxes[path]
  if not b then
    b = {1e9, 1e9, 1e9, -1e9, -1e9, -1e9}
    local function add(o) for k = 1, 3 do b[k], b[k+3] = min(b[k], o[k]), max(b[k+3], o[k+3]) end end     -- never touch m.v here: that reads the file again
    local m = A.model(path)
    add(m.box) for _, g in ipairs(m.glow or {}) do add(g.box) end
    boxes[path] = b
  end
  s = s or 1
  M.add(parts, where, yaw, {b[1] * s, b[2] * s, b[3] * s, b[4] * s, b[5] * s, b[6] * s})
  return parts
end

B.on("ready", function() hurry = 1.5 collect(FindAllOf("StaticMeshComponent") or {}) end, "seethrough")
B.on("level", function() grid, ghosts, tallest, meshes, todo, M.ready = {}, {}, 0, {}, nil, false end, "seethrough")
B.on("map_built", function(map)                                -- a new map: its houses and trees
  local l = {}
  for _, a in ipairs(map.actors) do if a:IsValid() and a ~= map.ground then
    for _, c in ipairs(a:K2_GetComponentsByClass(StaticFindObject("/Script/Engine.StaticMeshComponent")) or {}) do l[#l+1] = c.get and c:get() or c end
  end end
  if todo then for i = at, #todo do l[#l+1] = todo[i] end end
  collect(l)
end, "seethrough")
B.on("map_gone", function(map)                                 -- a map is torn down: forget its houses while their addresses still mean them
  local mine = {}
  for _, a in ipairs(map.actors) do if a:IsValid() then mine[a:GetAddress()] = true end end
  for e in pairs(ghosts) do if mine[e.owner] then ghosts[e] = nil end end
  for _, l in pairs(grid) do for i = #l, 1, -1 do if mine[l[i].owner] then l[i].dead = true table.remove(l, i) end end end
  if todo then
    local l = {}
    for i = at, #todo do local c = todo[i] if c:IsValid() and not mine[c:GetOwner():GetAddress()] then l[#l+1] = c end end
    collect(l)
  end
end, "seethrough")
B.on("stop", function() for _, g in pairs(ghosts) do solid(g) end A.building = old end, "seethrough")
return M
