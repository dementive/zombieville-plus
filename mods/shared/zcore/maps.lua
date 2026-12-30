-- zcore.maps: new places to fight in, drawn as text and built from the game's own tiles, houses and props.
--   maps.define("my_town", {
--     name = "My Town",
--     grid = {                 one letter per 5 m tile, drawn as seen from above (top = up on the screen, before `turn`).
--                              Draw only the part people play in: forest and invisible walls are added around it.
--       "........",      # road, one tile wide; corners, T-junctions and crossings come out by themselves    = the same with a solid line
--       "........",      . grass, with a sidewalk where it touches a road        , grass that never gets a sidewalk
--       "########",      P car park (at least 2 x 2)    E its entrance from the road    _ bare asphalt
--       "........",      x forest behind an invisible wall    X lawn behind an invisible wall    (space) nothing
--       "........"},
--     turn = 45,               the whole map turned on the screen (the game's own town is turned 45)
--     props = {{"House1A", col, row, yaw, scale = 1, up = height}, ...},    col/row count tiles from the top left; 1.5 is halfway to the next
--              {"my/big_top", col, row, yaw}          a name with a slash is one of our own buildings (tools/modelkit.py, BUILDINGS);
--                                                     spin = 20 turns it like a carousel, roll = 12 like a Ferris wheel (degrees a second)
--                paint = {ShingleColor = {.8, .85, .9}}      other colours for this one (houses, cars, signs, slides ...), see M.paint
--     fences = {{from = {col, row}, to = {col, row}, part = "PrivacyFence"}},      paint = works here too; tag = see M.TAGS
--     surfaces = {{name = "street", texture = "pave_cobble.png", lines = {...}, kerb = {...}}, ...},   streets, squares, paths: zcore/layout.lua
--     margin = 4, outside = "x",                      how many tiles of scenery lie around it, and what kind (x or X)
--     arrive = {{col, row}, ...},                    where the squad can land (one is picked at random)
--     crates = {{col, row, yaw}, ...},               weapon crates, up to 73
--     flight = {at = {col, row}, tiles = 17, pitch = -84, hold = 1.4, secs = 3}     when the squad lands, the camera first shows the whole map from
--              above and then glides down (camera.fly; any key skips it, nobody can be hurt). Every map has it, by default over its middle with all
--              of it in the picture; tiles = how many tiles fit from top to bottom. flight = false: none. In tests it is off: maps.no_flight = false.
--   })
--   maps.choose("my_town" or nil)    the next mission starts there (nil = the game's own map)
--   maps.build("my_town" [, done])   lay it out far away from the town, a little per frame; done(map) when finished
--   maps.enter()                     put the player there now (for tests)
--   maps.clear()                     take the built map away
--   maps.at(col, row [, up])         world position on the current map
-- See docs/MAPS.md for every part name with its picture and size.
local M = {defs = {}, live = nil, TILE = 500, origin = {X = 60000, Y = 0, Z = 0}, budget = .006} -- seconds of building work per frame
local UEHelpers = require("UEHelpers")
local B = require("zcore.bus")
local KMath = StaticFindObject("/Script/Engine.Default__KismetMathLibrary")
local SMC = StaticFindObject("/Script/Engine.StaticMeshComponent")
local G = "/Game/Environment/GroundTiles/"
local GN, PL, RM = "/Game/Environment/GroundTiles_New/", "/Game/Environment/Props/ParkingLot/", G .. "Mat/"
local function path(p) return p .. "." .. p:match("[^/]+$") end
local function t(mesh, mat) return {mesh = path(mesh), mat = mat and path(RM .. mat)} end
local ROAD = G .. "mesh_roadtile"
local TILES = {
  grass = t(G .. "mesh_grasstile", "MI_GrassOnly"), side = t(GN .. "Sidewalk1"), convex = t(GN .. "SidewalkCorner_Convex"), concave = t(GN .. "SidewalkCorner_Concave"),
  straight = t(ROAD, "M_RoadBase"), solid = t(ROAD, "MI_RoadSolidLine"), plain = t(ROAD, "MI_RoadNOLINES"), corner = t(ROAD, "MI_RoadCorner"), tee = t(ROAD, "MI_Road_TJunction"),
  cross = t(ROAD, "MI_Road_Intersection"), lot = t(ROAD, "MI_ParkingLot"),
  lot_road = t(PL .. "ParkingLot_Side"), lot_grass = t(PL .. "ParkingLot_EdgeToGrass"), lot_road_grassL = t(PL .. "ParkingLot_CornerToGrass"), lot_road_grassR = t(PL .. "ParkingLot_CornerToGrassC"),
  lot_grass2 = t(PL .. "ParkingLot_CornerToGrassB"), lot_road2 = t(PL .. "ParkingLot_CornerA"), lot_entrance = t(PL .. "ParkingLot_Entrance"),
}
M.GRASS = 12 -- height of the lawn above the road
local ROADS, LOT = {["#"] = true, ["="] = true, r = true}, {P = true, E = true}
local GRASSY = {["."] = true, [","] = true, x = true, X = true}
local WALK = {["#"] = true, ["="] = true, P = true, E = true, ["."] = true, [","] = true, ["_"] = true}   -- where people and zombies can go

function M.define(id, def)
  assert(type(def.grid) == "table" and #def.grid > 0, id .. ": a map needs a grid")
  local w = 0 for _, l in ipairs(def.grid) do w = math.max(w, #l) end
  def.id, def.w, def.h, def.props, def.turn = id, w, #def.grid, def.props or {}, def.turn or 45
  def.margin = def.margin or 4
  M.defs[id] = def
  return def
end
-- the letter at a tile. Around the drawing lies a margin nobody can enter: forest (or def.outside), and roads run on through it.
local function cell(def, c, r)
  local c2, r2 = math.max(1, math.min(def.w, c)), math.max(1, math.min(def.h, r))
  local l = def.grid[r2] local k = l and l:sub(c2, c2) or " "
  if k == "" then k = " " end
  if c2 == c and r2 == r then return k end
  if k == " " or math.max(math.abs(c - c2), math.abs(r - r2)) > def.margin then return " " end
  return (k == "#" or k == "=" or k == "r") and (c2 == c or r2 == r) and "r" or def.outside or "x"
end
M.cell = cell

-- tile_for(def, col, row) -> tile name, yaw in the map's own frame. Text up = +X, text right = +Y. Sides count clockwise:
-- 0 up, 1 right, 2 down, 3 left; turning a tile by 90 moves every side one further.
local SIDE = {[0] = {0, -1}, {1, 0}, {0, 1}, {-1, 0}}
function M.tile_for(def, c, r)
  local k = cell(def, c, r)
  if k == " " then return nil end
  if k == "_" then return "lot", 0 end
  local function wrong(why) error(def.id .. ": " .. why .. " at column " .. c .. ", row " .. r .. " ('" .. k .. "')") end
  local road, grass, n, g = {}, {}, 0, 0
  for i = 0, 3 do
    local o = cell(def, c + SIDE[i][1], r + SIDE[i][2])
    road[i], grass[i] = ROADS[o] or false, GRASSY[o] or false
    if ROADS[k] and LOT[o] == true and o == "E" then road[i] = true end        -- a car park entrance opens the road
    if road[i] then n = n + 1 end if grass[i] then g = g + 1 end
  end
  local function first(f) for i = 0, 3 do if f(i) then return i end end end
  if ROADS[k] then
    local line = k == "=" and "solid" or "straight"
    if n == 4 then return "cross", 0 end
    if n == 3 then return "tee", 90 * (first(function(i) return not road[i] end) - 1) end
    if n == 2 then
      local i = first(function(i) return road[i] and road[(i + 1) % 4] end)           -- open to i and i+1; the tile is open down (2) and left (3)
      if i then return "corner", 90 * (i - 2) end
    end
    return line, (road[1] or road[3]) and 90 or 0
  end
  if LOT[k] then
    if k == "E" then local i = first(function(i) return road[i] end) if not i then wrong("a car park entrance must touch a road") end return "lot_entrance", 90 * (i - 2) end
    if n + g > 2 or (n + g == 2 and first(function(i) return (road[i] or grass[i]) and (road[(i + 2) % 4] or grass[(i + 2) % 4]) end)) then wrong("a car park must be at least 2 tiles wide") end
    if n == 0 and g == 0 then return "lot", 0 end
    if n == 1 and g == 0 then return "lot_road", 90 * (first(function(i) return road[i] end) - 2) end
    if n == 0 and g == 1 then return "lot_grass", 90 * (first(function(i) return grass[i] end) - 3) end
    if n == 1 then local i = first(function(i) return road[i] end) return grass[(i + 1) % 4] and "lot_road_grassL" or "lot_road_grassR", 90 * (i - 2) end
    if n == 0 then return "lot_grass2", 90 * (first(function(i) return grass[i] and grass[(i + 1) % 4] end) - 3) end
    return "lot_road2", 90 * (first(function(i) return road[i] and road[(i + 1) % 4] end) - 1)
  end
  if not GRASSY[k] then wrong("unknown letter") end
  if k ~= "." then return "grass", 0 end
  if n > 2 or (road[0] and road[2]) or (road[1] and road[3]) then wrong("a strip between two roads must be at least 2 tiles wide") end
  if n == 2 then return "convex", 90 * first(function(i) return road[i] and road[(i + 1) % 4] end) end
  if n == 1 then return "side", 90 * (first(function(i) return road[i] end) - 1) end
  for i = 0, 3 do                                                                   -- only a corner touches the road: up-left is corner 0
    local a, b = SIDE[i], SIDE[(i + 3) % 4]
    if ROADS[cell(def, c + a[1] + b[1], r + a[2] + b[2])] then return "concave", 90 * i end
  end
  return "grass", 0
end

local function world(def, c, r, up)
  local x, y = ((def.h + 1) / 2 - r) * M.TILE, (c - (def.w + 1) / 2) * M.TILE
  local a = math.rad(def.turn)
  return {X = M.origin.X + x * math.cos(a) - y * math.sin(a), Y = M.origin.Y + x * math.sin(a) + y * math.cos(a), Z = M.origin.Z + (up or 0)}
end
function M.at(c, r, up) return world(assert(M.live, "no map is built").def, c, r, up) end
-- Is this a place of the map that is meant to be walked on? (Around the walls lie lawns nobody gets back from.) True off our maps.
function M.walkable(x, y)
  local def = M.here() ~= "old" and M.live and M.live.def
  if not def then return true end
  local a, dx, dy = math.rad(def.turn), x - M.origin.X, y - M.origin.Y
  local c = math.floor((dy * math.cos(a) - dx * math.sin(a)) / M.TILE + (def.w + 1) / 2 + .5)
  local r = math.floor((def.h + 1) / 2 - (dx * math.cos(a) + dy * math.sin(a)) / M.TILE + .5)
  return WALK[cell(def, c, r)] == true
end

local parts
local function part(name)
  if not parts then parts = require("zcore.map_parts") parts.GraveyardFence.size = {202, 43, 161} end      -- the list knows only its post
  return parts[name] or error("no map part called '" .. tostring(name) .. "'; see docs/MAPS.md")
end

-- the ground must answer bullets, feet and the mouse exactly like the game's own tiles, so its settings are copied from one
local model_tile
local function like_the_town(c)
  if not (model_tile and model_tile:IsValid()) then
    for _, m in ipairs(FindAllOf("StaticMeshComponent") or {}) do
      if m.StaticMesh:IsValid() and m.StaticMesh:GetFName():ToString() == "mesh_grasstile" then model_tile = m break end
    end
  end
  c:SetCollisionObjectType(model_tile:GetCollisionObjectType())
  for ch = 0, 31 do c:SetCollisionResponseToChannel(ch, model_tile:GetCollisionResponseToChannel(ch)) end
  c:SetCollisionEnabled(3)
end

local function spawn(cls, at, yaw, scale)
  local a = UEHelpers.GetWorld():SpawnActor(cls, at, {Pitch = 0, Yaw = yaw, Roll = 0})
  if scale and a:IsValid() then a:SetActorScale3D(type(scale) == "table" and scale or {X = scale, Y = scale, Z = scale}) end
  return a
end

-- The game asks fences for a tag (read out of the program itself). A zombie within biting range looks along a straight line at you:
--   "Fence"       in between: it does not bite, and a boomer does not blow up. Grenades and other blasts of the player stop there too.
--   "LightFence"  in between: it bites through the bars, but stays on its own side.
--   no tag        it lunges at you THROUGH the fence.
-- Bullets do not care about tags: they stop at everything that carries the game's "building" mark (WALL). The game's plain models
-- have that mark set by hand in its own town, so ours need it too.
M.TAGS = {PrivacyFence = "Fence", GraveyardFence = "LightFence", GraveyardFence_Post = "LightFence", ChainlinkFence = "LightFence", ChainlinkFence_End = "LightFence"}
local WALL, BULLETPROOF = 18, {PrivacyFence = true, library = true, PoliceStation = true, StatueStand = true, StripMall_RoofTrim = true, StripMall_StuccoFill = true}

-- place(name, {X=,Y=,Z=}, yaw, scale [, {paint = {...}, tag = "Fence"}]): one of the game's own parts anywhere in the world
-- (docs/MAPS.md has them all); returns the actor
function M.place(name, at, yaw, scale, o)
  local e = part(name)
  local cls = StaticFindObject(e.path)
  if not cls:IsValid() then error(name .. " is not loaded") end
  local a
  if not e.mesh then a = spawn(cls, at, yaw or 0, scale)
  else
    a = spawn(StaticFindObject("/Script/Engine.StaticMeshActor"), at, yaw or 0, scale)
    a.StaticMeshComponent:SetMobility(2) a.StaticMeshComponent:SetStaticMesh(cls)
    if BULLETPROOF[name] then a.StaticMeshComponent:SetCollisionObjectType(WALL) end
  end
  local tag = o and o.tag or M.TAGS[name]
  if tag and a:IsValid() then a.Tags[#a.Tags + 1] = FName(tag) end
  if o and o.paint then M.paint(a, o.paint) end
  return a
end

-- paint(actor, {ShingleColor = {r, g, b}, ...}): other colours for one of the game's own parts. Colours 0..1, muted: most of the game's
-- lie between .05 and .4. Names that a part does not have are ignored.
--   houses, white fences, garden paths, police station: ShingleColor (roof) SidingColor WoodSidingColor BrickColor DoorColor TrimColor
--   cars: PaintColor, PaintGain = 0.1, PaintMult = 1.4        slide, graveyard fence, shopping cart, chainlink: Param (one colour)
--   shop signs: Color1..Color4, Emissive1..Emissive4 (the neon), Emissive1Mult = 2 (its strength)
--   everything with a picture: MainColor = "path/to/picture.png" (a hydrant, a grave, a bench ... with a new skin)
--   light = {r, g, b} colours the lamp and the lit windows of a house, light = false switches them off
function M.paint(a, paint)
  local KML = StaticFindObject("/Script/Engine.Default__KismetMaterialLibrary")
  local glow = "/Game/Environment/Props/StreetLightFancy/MI_StreetLightFancy.MI_StreetLightFancy"
  local function each(class, fn) for _, c in ipairs(a:K2_GetComponentsByClass(StaticFindObject("/Script/Engine." .. class)) or {}) do c = c.get and c:get() or c if c and c:IsValid() then fn(c) end end end
  each("StaticMeshComponent", function(c)
    for i = 0, c:GetNumMaterials() - 1 do
      local old = c:GetMaterial(i)
      if old:IsValid() then
        local base = old:GetBaseMaterial()
        local window = base:IsValid() and base:GetFName():ToString() == "M_HouseLight"
        if window and paint.light ~= nil then
          local m = KML:CreateDynamicMaterialInstance(a, StaticFindObject(glow), FName("None"), 0)
          local k = paint.light or {.02, .02, .03}
          m:SetTextureParameterValue(FName("MainColor"), require("zcore.assets").texture(require("zcore").root .. "/art/map/white.png"))
          m:SetVectorParameterValue(FName("ExtraEmissiveColor"), {R = k[1], G = k[2], B = k[3], A = 1})
          m:SetScalarParameterValue(FName("SecondaryEmissiveBoost"), paint.light and 1.6 or 0)
          c:SetMaterial(i, m)
        elseif not window then
          local m
          for k, v in pairs(paint) do if k ~= "light" then
            m = m or KML:CreateDynamicMaterialInstance(a, old, FName("None"), 0)
            if type(v) == "table" then m:SetVectorParameterValue(FName(k), {R = v[1], G = v[2], B = v[3], A = v[4] or 1})
            elseif type(v) == "number" then m:SetScalarParameterValue(FName(k), v)
            elseif type(v) == "string" then
              local t = require("zcore.assets").texture(M.file(v))
              if t then m:SetTextureParameterValue(FName(k), t) else error("cannot read the picture " .. v) end
            end
          end end
          if m then c:SetMaterial(i, m) end
        end
      end
    end
  end)
  if paint.light ~= nil then each("PointLightComponent", function(c)
    if paint.light then c:SetLightColor({R = paint.light[1], G = paint.light[2], B = paint.light[3], A = 1}, false) else c:SetVisibility(false, false) end
  end) end
end

local function floor_at(def, c, r) return GRASSY[cell(def, math.floor(c + .5), math.floor(r + .5))] and M.GRASS or 0 end

-- walls(def): the invisible walls between where you can walk and where you cannot, as {col, row, tiles long, along "c" or "r"}
function M.walls(def)
  local out = {}
  local function run(n, m, on, add) for a = 0, n do local from for b = 1, m + 1 do
    local w = b <= m and on(a, b)
    if w and not from then from = b elseif from and not w then add(a, from, b - 1) from = nil end
  end end end
  run(def.w, def.h, function(c, r) return (WALK[cell(def, c, r)] or false) ~= (WALK[cell(def, c + 1, r)] or false) end, function(c, a, b) out[#out+1] = {c + .5, (a + b) / 2, b - a + 1, "r"} end)
  run(def.h, def.w, function(r, c) return (WALK[cell(def, c, r)] or false) ~= (WALK[cell(def, c, r + 1)] or false) end, function(r, a, b) out[#out+1] = {(a + b) / 2, r + .5, b - a + 1, "c"} end)
  return out
end

-- Seconds of building work per frame: little during a fight, more in town, and all we can get while somebody stands in the READY circle (or the
-- screen is black already), because the flight goes to the old map when ours is not finished.
local pad
function M.hurry()
  if B.in_mission then return M.budget end
  if not B.in_town then return .05 end
  if not (pad and pad:IsValid()) then pad = FindFirstOf("BP_MissionStartCircle_C") end
  local p = UEHelpers.GetPlayer()
  if pad and pad:IsValid() and p:IsValid() and p:GetDistanceTo(pad) < 420 then return .05 end
  return math.max(M.budget, .012)
end
function M.build(id, done)
  local def = M.defs[id] or error("no map called '" .. tostring(id) .. "'")
  M.clear()
  local map = {def = def, actors = {}, tiles = {}, moving = {}, ready = false}
  M.live = map
  local jobs = {}
  local ground = spawn(StaticFindObject("/Script/Engine.StaticMeshActor"), M.origin, 0)
  ground.StaticMeshComponent:SetMobility(2)
  map.actors[1], map.ground = ground, ground
  ground.Tags[1] = FName("Ground") -- zombies only climb out of actors with this tag
  local look = def.look or {}
  if look.ground then
    local KML = StaticFindObject("/Script/Engine.Default__KismetMaterialLibrary")
    local function lawn(base)
      local m = KML:CreateDynamicMaterialInstance(ground, StaticFindObject(base), FName("None"), 0)
      local tex = look.ground.texture and require("zcore.assets").texture(M.file(look.ground.texture))
      if tex then m:SetTextureParameterValue(FName("Color"), tex) end
      local c = look.ground.tint or (tex and {1, 1, 1}) if c then m:SetVectorParameterValue(FName("ColorAdjust"), {R = c[1], G = c[2], B = c[3], A = 1}) end
      return m
    end
    map.lawn, map.lawn_edge = lawn("/Game/Environment/GroundTiles/Mat/MI_GrassOnly.MI_GrassOnly"), lawn("/Game/Environment/GroundTiles/Mat/M_GrassBase.M_GrassBase")
  end
  -- one component per tile, like the game's own map: its ground materials cannot be drawn as instances
  local function lay(name, c, r, yaw)
    local e = TILES[name]
    local q = ground:AddComponentByClass(SMC, true, {Rotation = KMath:Conv_RotatorToQuaternion({Pitch = 0, Yaw = yaw + def.turn, Roll = 0}), Translation = world(def, c, r), Scale3D = {X=1,Y=1,Z=1}}, false)
    q:SetMobility(2)
    q:SetStaticMesh(StaticFindObject(e.mesh))
    if e.mat then q:SetMaterial(0, StaticFindObject(e.mat)) end
    if map.lawn then for i = 0, q:GetNumMaterials() - 1 do if q:GetMaterial(i):IsValid() and q:GetMaterial(i):GetFullName():find("Grass", 1, true) then q:SetMaterial(i, i == 0 and name ~= "grass" and map.lawn_edge or map.lawn) end end end
    like_the_town(q)
    map.tiles[name] = (map.tiles[name] or 0) + 1
  end
  for r = 1 - def.margin, def.h + def.margin do for c = 1 - def.margin, def.w + def.margin do
    local t, yaw = M.tile_for(def, c, r) -- throws on a bad drawing before anything is built
    if t then jobs[#jobs+1] = function() lay(t, c, r, yaw) end end
  end end
  for _, j in ipairs(require("zcore.layout").jobs(def, map, M.origin, M.GRASS)) do jobs[#jobs+1] = j end     -- streets, squares and paths of our own
  for _, w in ipairs(M.walls(def)) do jobs[#jobs+1] = function() -- the game's own invisible wall: a 1 m box
    local a = spawn(StaticFindObject("/Game/Environment/Props/BP_Blocker.BP_Blocker_C"), world(def, w[1], w[2]), def.turn, w[4] == "r" and {X = w[3] * 5 + .4, Y = .4, Z = 3} or {X = .4, Y = w[3] * 5 + .4, Z = 3})
    map.actors[#map.actors+1] = a
  end end
  -- forest outside the walls: x = dense trees
  local rnd = def.seed or 7
  local function random() rnd = (rnd * 16807) % 2147483647 return rnd / 2147483647 end
  local all = {table.unpack(def.props)}
  for r = 1 - def.margin, def.h + def.margin do for c = 1 - def.margin, def.w + def.margin do if cell(def, c, r) == "x" then
    for _, q in ipairs({{-.25, -.25}, {.25, .22}}) do if random() < .8 and not (def.surfaces and require("zcore.layout").on(def, c + q[1], r + q[2])) then all[#all+1] = {def.tree or "Tree", c + q[1] + (random() - .5) * .3, r + q[2] + (random() - .5) * .3, random() * 360, scale = .9 + random() * .5} end end
  end end end
  -- fences: {from = {col, row}, to = {col, row}, part = "PrivacyFence"}
  for _, f in ipairs(def.fences or {}) do
    local name = f.part or "PrivacyFence"
    local own = name:find("/", 1, true)
    local len = f.len or own and 200 or math.max(part(name).size[1], part(name).size[2]) - 2
    local dc, dr = f.to[1] - f.from[1], f.to[2] - f.from[2]
    local L = math.sqrt(dc * dc + dr * dr) * M.TILE
    local n = math.max(1, math.floor(L / len + .5))
    local yaw = math.deg(math.atan(dc, -dr)) + ((own or part(name).size[2] > part(name).size[1]) and 90 or 0)
    local early = name == "GraveyardFence" and .5 or 0                                -- this one is held at its first post, not in the middle
    for k = 1, n do local u = (k - .5 - early) / n all[#all+1] = {name, f.from[1] + dc * u, f.from[2] + dr * u, yaw, paint = f.paint, tag = f.tag} end
    if early > 0 then all[#all+1] = {"GraveyardFence_Post", f.to[1], f.to[2], yaw, paint = f.paint, tag = f.tag} end
  end
  for i, p in ipairs(all) do
    local own = p[1]:find("/", 1, true)
    local e = not own and part(p[1])
    jobs[#jobs+1] = function()
      if own then                                                                    -- one of our own buildings
        local spot = world(def, p[2], p[3], p.up or floor_at(def, p[2], p[3]))
        local on = ground
        if p.tag then                                                                -- a fence of our own: the tag sits on the actor, so it gets one of its own
          on = map.tagged and map.tagged[p.tag]
          if not on then
            on = spawn(StaticFindObject("/Script/Engine.StaticMeshActor"), M.origin, 0) on.StaticMeshComponent:SetMobility(2) on.Tags[1] = FName(p.tag)
            map.tagged = map.tagged or {} map.tagged[p.tag] = on map.actors[#map.actors+1] = on
          end
        end
        local list = require("zcore.assets").building(on, M.model(p[1], def), spot, (p[4] or 0) + def.turn, p.scale)
        if p.spin or p.roll then map.moving[#map.moving+1] = {parts = list, yaw = (p[4] or 0) + def.turn, spin = p.spin or 0, roll = p.roll or 0, turn = 0, at = spot, scale = p.scale or 1} end
        return
      end
      map.actors[#map.actors+1] = M.place(p[1], world(def, p[2], p[3], p.up or floor_at(def, p[2], p[3])), (p[4] or 0) + def.turn, p.scale, p)
    end
  end
  local i, h = 1, nil
  map.frames, map.work, map.slowest = 0, 0, {0}
  local function one()
    local t, j = os.clock(), jobs[i]
    i = i + 1
    B.guard(nil, "map " .. id, j)
    t = os.clock() - t
    map.work = map.work + t
    if t > map.slowest[1] then map.slowest = {t, j} end
  end
  local function finish()
    h.off() map.ready = true
    local d = map.slowest[2] and debug.getinfo(map.slowest[2], "S")
    B.log(string.format("map %s built: %d parts, %.1f s of work in %d frames, the slowest part %.2f s (%s)", id, #jobs, map.work, map.frames, map.slowest[1], d and d.short_src:match("[^/\\]+$") .. ":" .. d.linedefined or "?"))
    B.emit("map_built", map)
    if done then done(map) end
  end
  h = B.on("frame", function()
    if M.live ~= map then h.off() return end
    if map.ready then return end
    local t0, most = os.clock(), M.hurry()
    map.frames = map.frames + 1
    while i <= #jobs and os.clock() - t0 < most do one() end
    if i > #jobs then finish() end
  end, "maps")
  -- what is left, at once (the picture stands still meanwhile, `most` seconds at most): when the helicopter leaves before we are done
  function map.finish_now(most) local t0 = os.clock() while i <= #jobs and os.clock() - t0 < most do one() end if i > #jobs and not map.ready then finish() end return map.ready end
  return map
end

function M.enter(n)
  local def = M.live.def
  local list = def.arrive or {{def.w / 2, def.h / 2}}
  local a = list[n or 1] or list[1]
  UEHelpers.GetPlayer():K2_SetActorLocation(world(def, a[1], a[2], 60), false, {}, true)
end

---------------------------------------------------------------- light, fog and weather
-- look = {ground = {texture = "ground_snow.png", tint = {1, 1, 1}},
--         sun = {color = {r, g, b}, strength = 1.1, pitch = -60, yaw = -60},   sky = {color = {r, g, b}, strength = 8},
--         fog = {density = .03, color = {r, g, b}},   rain = false}            colours 0..1; leave out what should stay as in the game
-- It is on while the player stands on the map and goes back to normal in town.
M.art = nil -- folder with ground textures; set by the mod (default: <mod>/art/map)
function M.file(f) if f:find("/") then return f end return (M.art or (require("zcore").root .. "/art/map")) .. "/" .. f end
local normal
local lit = false
local function rgb(c) return {R = c[1], G = c[2], B = c[3], A = 1} end
local function lights() return FindFirstOf("DirectionalLight").LightComponent, FindFirstOf("SkyLight").LightComponent, FindFirstOf("ExponentialHeightFog").Component end
local function of255(c) return {R = c.R / 255, G = c.G / 255, B = c.B / 255, A = 1} end
function M.light(look)
  local sun, sky, fog = lights()
  if not normal then
    local r = sun:K2_GetComponentRotation()
    normal = {sun = {i = sun.Intensity, c = of255(sun.LightColor), r = {Pitch = r.Pitch, Yaw = r.Yaw, Roll = r.Roll}}, sky = {i = sky.Intensity, c = of255(sky.LightColor)},
              fog = {d = fog.FogDensity, c = {R = fog.FogInscatteringLuminance.R, G = fog.FogInscatteringLuminance.G, B = fog.FogInscatteringLuminance.B, A = 1}}}
  end
  look = look or {}
  local a, b, f = look.sun or {}, look.sky or {}, look.fog or {}
  sun:SetIntensity(a.strength or normal.sun.i) sun:SetLightColor(a.color and rgb(a.color) or normal.sun.c, false)
  sun:K2_SetWorldRotation({Pitch = a.pitch or normal.sun.r.Pitch, Yaw = a.yaw or normal.sun.r.Yaw, Roll = 0}, false, {}, true)
  sky:SetIntensity(b.strength or normal.sky.i) sky:SetLightColor(b.color and rgb(b.color) or normal.sky.c)
  fog:SetFogDensity(f.density or normal.fog.d) fog:SetFogInscatteringColor(f.color and rgb(f.color) or normal.fog.c)
  for _, n in ipairs(FindAllOf("NiagaraComponent") or {}) do
    if n:IsValid() and n.Asset:IsValid() and n.Asset:GetFName():ToString() == "NS_Rain" then n:SetHiddenInGame(look.rain == false, false) end
  end
end
-- our own buildings can sit in the pack that made the map (pack/art/map) or in the mod's art/map
function M.model(name, def)
  if def.folder then return def.folder .. "/" .. name:match("[^/]+$") end
  return M.file(name:match("[^/]+$"))
end
---------------------------------------------------------------- playing on it
-- choose(id): the next mission starts on this map. choose(nil): on the game's own map. Works in town; it stays chosen after
-- dying. The game's own landing zones and weapon crates are moved over (and moved back), so everything else is untouched.
local moved = {}
local function move(a, to, yaw)
  if not moved[a:GetAddress()] then moved[a:GetAddress()] = {a = a, at = a:K2_GetActorLocation(), rot = a:K2_GetActorRotation()} end
  a:K2_SetActorLocation(to, false, {}, true)
  if yaw then a:K2_SetActorRotation({Pitch = 0, Yaw = yaw, Roll = 0}, true) end
end
local function shift(z, from, to)
  for i = 1, #z.StartPositions do local v = z.StartPositions[i] v.X, v.Y, v.Z = v.X - from.X + to.X, v.Y - from.Y + to.Y, v.Z - from.Z + to.Z end
end
-- A crate knows three places and hops between them each time it refills. All three become the new place.
local function place_crate(c, to, yaw)
  local key = c:GetAddress()
  move(c, to, yaw)
  if not moved[key].spots then moved[key].spots = {} for i = 1, #c.SpawnPositions do local p, r = c.SpawnPositions[i], c.SpawnRotations[i] moved[key].spots[i] = {p.X, p.Y, p.Z, r.Pitch, r.Yaw, r.Roll} end end
  for i = 1, #c.SpawnPositions do
    local p, r = c.SpawnPositions[i], c.SpawnRotations[i]
    p.X, p.Y, p.Z = to.X, to.Y, to.Z r.Pitch, r.Yaw, r.Roll = 0, yaw, 0
  end
end
local function send_back()
  for _, m in pairs(moved) do if m.a:IsValid() then
    if m.zone then shift(m.a, m.a:K2_GetActorLocation(), m.at) end
    for i, v in ipairs(m.spots or {}) do local p, r = m.a.SpawnPositions[i], m.a.SpawnRotations[i] p.X, p.Y, p.Z, r.Pitch, r.Yaw, r.Roll = table.unpack(v) end
    m.a:K2_SetActorLocation(m.at, false, {}, true) m.a:K2_SetActorRotation(m.rot, true)
  end end
  moved = {}
end
local function redirect(map)
  local def, k = map.def, 0
  local arrive = def.arrive or {{def.w / 2, def.h / 2}}
  for _, z in ipairs(FindAllOf("DeployZone") or {}) do
    local a = arrive[k % #arrive + 1] k = k + 1
    local from, to = z:K2_GetActorLocation(), world(def, a[1], a[2], floor_at(def, a[1], a[2]))
    move(z, to) moved[z:GetAddress()].zone = true shift(z, from, to)
  end
  local crates = {}                                                                 -- by name, so that host and guests agree on who goes where
  for _, c in ipairs(FindAllOf("WeaponCrate") or {}) do if c:IsValid() then crates[#crates+1] = {c = c, n = c:GetFName():ToString()} end end
  table.sort(crates, function(a, b) return a.n < b.n end)
  for i, c in ipairs(def.crates or {}) do
    if i > #crates then break end
    place_crate(crates[i].c, world(def, c[1], c[2], floor_at(def, c[1], c[2])), (c[3] or 0) + def.turn)
  end
end
local heard, left = 0, false
function M.choose(id, done, from_host)
  if id and not M.defs[id] then error("no map called '" .. tostring(id) .. "'") end
  if B.guest and not from_host then if done then done() end return end               -- in co-op the host's choice counts
  M.chosen = id
  if B.host() then require("zcore.coop").tell(id and require("zcore.coop").code(id) or 0) end
  send_back()
  if not id then M.clear() if done then done() end return end
  if M.live and M.live.def.id == id and M.live.ready then redirect(M.live) if done then done(M.live) end return end
  M.build(id, function(map) if B.guest or not left then redirect(map) end if done then done(map) end end)              -- too late for this flight: then for the next one
end

function M.clear()
  send_back()
  if lit then lit = false M.on_map = false M.light(nil) end
  if not M.live then return end
  B.emit("map_gone", M.live)                                    -- last chance: whoever holds a part of this map lets go of it now
  for _, a in ipairs(M.live.actors) do if a:IsValid() then a:K2_DestroyActor() end end
  M.live = nil
end
-- A guest in a co-op game: the host's computer tells which map is next (zcore.coop), and we build the same one and move our own copies of
-- the landing places, because every computer puts its own player down by itself.
local function guest_step()
  local coop = require("zcore.coop")
  local n = coop.heard() or 0
  if n ~= heard then
    heard = n
    local id
    for k in pairs(M.defs) do if coop.code(k) == n then id = k end end
    if n ~= 0 and not id then require("zcore.ui").toast("Uh oh", "The host picked a map you do not have", {color = {.95, .08, .05}, seconds = 8}) end
    M.choose(id, nil, true)
  end
  if M.live and M.live.ready then                                                      -- landed before the ground was there
    local l, o = UEHelpers.GetPlayer():K2_GetActorLocation(), M.origin
    if l.Z < o.Z - 250 and math.abs(l.X - o.X) < 30000 and math.abs(l.Y - o.Y) < 30000 then M.enter() end
  end
end
local landing = false                           -- the helicopter is on its way (not set when a test just puts the player there)
function M.show_from_above(arriving)
  local def, cam = M.live.def, require("zcore.camera")
  if def.flight == false or not cam.likes_flights() then return end
  local f = def.flight or {}
  local at, tiles = f.at or {(def.w + 1) / 2, (def.h + 1) / 2}, f.tiles or math.max(def.h, def.w * 9 / 16) + 1
  cam.fly{at = world(def, at[1], at[2], 0), height = tiles * M.TILE / .65, pitch = f.pitch, yaw = f.yaw, hold = f.hold, secs = f.secs, black = arriving and 1.1 or 0}
end
local function step(dt)
  if B.guest and B.frame % 15 == 0 then guest_step() end
  if M.on_map and M.live then for _, w in ipairs(M.live.moving) do                    -- rides: spin = degrees a second around the pole, roll = like a wheel
    w.turn = (w.turn + (w.spin + w.roll) * dt) % 360
    local rot = w.spin ~= 0 and {Pitch = 0, Yaw = w.yaw + w.turn, Roll = 0} or {Pitch = 0, Yaw = w.yaw, Roll = w.turn}
    for _, c in ipairs(w.parts) do if c:IsValid() then c:K2_SetWorldRotation(rot, false, {}, true) end end
  end end
  local on = false
  if M.live and M.live.ready then
    local p, o = UEHelpers.GetPlayer():K2_GetActorLocation(), M.origin
    on = math.abs(p.X - o.X) + math.abs(p.Y - o.Y) < (M.live.def.w + M.live.def.h) * M.TILE
  end
  if on ~= lit then
    lit = on M.on_map = on M.light(on and M.live.def.look or nil) B.emit(on and "map_enter" or "map_leave", M.live)
    if on and landing and not M.no_flight then M.show_from_above(true) end
    landing = false
  end
end

-- here(): the id of the map the player is on now, or "old" for the game's own (and the town)
function M.here() return M.on_map and M.live and M.live.def.id or "old" end

---------------------------------------------------------------- the map board in town
-- Every map that a pack defines shows up here by itself. blurb = one line about it, icon = a small square picture.
function M.open_board()
  local ui, save = require("zcore.ui"), require("zcore.save")
  local mine = save.get("maps", {chosen = "", played = {}})
  local function items()
    local l = {{label = "Zombieville", detail = "The old neighborhood. You know every lawn by now.", id = nil}}
    local ids = {} for id in pairs(M.defs) do ids[#ids+1] = id end table.sort(ids, function(a, b) return M.defs[a].name < M.defs[b].name end)
    for _, id in ipairs(ids) do local d = M.defs[id] if not d.hidden then l[#l+1] = {label = d.name, detail = d.blurb, icon = d.icon, id = id} end end
    for _, e in ipairs(l) do
      e.note = M.chosen == e.id and "Next stop" or nil
      e.pick = function(_, menu)
        if B.guest then menu.close() ui.toast("Nice try", "The host picks the map", {color = ui.GOLD, seconds = 4}) return end
        M.choose(e.id)
        mine.chosen = e.id or "" save.soon()
        menu.close()
        if e.id and not B.alone() then ui.toast(e.label, "Everybody needs this mod, or they fall through the floor", {color = ui.GOLD, seconds = 6})
        else ui.toast(e.label, "The helicopter is ready when you are", {color = ui.GOLD, seconds = 3}) end
      end
    end
    return l
  end
  local l = items()
  local m = ui.menu{title = "MAPS", text = "Where should the helicopter drop you?", items = l, rows = 5}
  for i, e in ipairs(l) do if e.id == M.chosen then m.at = i m.draw() end end
end
function M.install()
  B.on("tick", step, "maps")
  -- The helicopter leaves (this comes once for every player). A guest just goes along: guest_step puts it down when its ground is there.
  require("zcore.hooks").on("/Script/Exodus.PlayerCharacter:Multicast_BeginDeployment", function()
    landing = true
    if B.guest or left then return end
    left = true
    local map = M.live
    if not map or map.ready or M.chosen ~= map.def.id then return end
    left = false                                                                       -- so that finishing now still moves the landing places
    if map.finish_now(8) then B.log("the helicopter left early, so the map was finished in one go") left = true return end
    left = true
    B.log("the helicopter left before the map was done: this flight goes to the old one")
    if B.host() then require("zcore.coop").tell(0) end                                 -- the guests go where the host goes
    require("zcore.ui").toast("Bad weather over " .. map.def.name, "The pilot goes to Zombieville instead", {color = require("zcore.ui").GOLD, seconds = 6})
  end)
  B.on("town", function()                                                              -- back again: the next flight goes to the chosen map
    left, landing = false, false
    if B.guest or not (M.live and M.live.ready and M.chosen == M.live.def.id) then return end
    redirect(M.live)
    if B.host() then require("zcore.coop").tell(require("zcore.coop").code(M.chosen)) end
  end, "maps")
  B.on("level", function() left, model_tile, pad = false, nil, nil end, "maps")
  B.on("town", function() if not B.guest and M.chosen and M.defs[M.chosen] and not M.live then M.choose(M.chosen) end end, "maps")
  B.on("level", function() heard = 0 if M.live and not M.live.ground:IsValid() then M.live, moved, normal, lit = nil, {}, nil, false end end, "maps") -- the first "level" also comes when the mod starts
  local last = require("zcore.save").get("maps", {chosen = "", played = {}}).chosen
  B.on("ready", function() if last ~= "" and M.defs[last] and not M.chosen then M.chosen = last end end, "maps") -- remembered from last time
  require("zcore.stands").define("maps", {at = {6770, -7740}, yaw = 172, model = "map_board", radius = 240, prompt_up = 315, open = M.open_board})
end
return M
