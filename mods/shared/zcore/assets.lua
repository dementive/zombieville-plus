-- zcore.assets: textures, models and creature geometry from files, cached. Paths use forward slashes.
local A = {}
local UEHelpers = require("UEHelpers")
local krl = StaticFindObject("/Script/Engine.Default__KismetRenderingLibrary")
local KML = StaticFindObject("/Script/Engine.Default__KismetMaterialLibrary")
local KMath = StaticFindObject("/Script/Engine.Default__KismetMathLibrary")
local PMC = StaticFindObject("/Script/ProceduralMeshComponent.ProceduralMeshComponent")
local IDENT = {Rotation = {X=0,Y=0,Z=0,W=1}, Translation = {X=0,Y=0,Z=0}, Scale3D = {X=1,Y=1,Z=1}}
A.MAIN = "/Game/MasterMaterials/M_ZombieMaterial.M_ZombieMaterial" -- texture slot: MainColor

-- texture(path): PNG or JPG file -> Texture2D (nil if it cannot be read). Loaded once per level.
local textures = {}
function A.texture(path)
  local t = textures[path]
  if t and t:IsValid() then return t end
  t = krl:ImportFileAsTexture2D(UEHelpers.GetPlayer(), path)
  if not (t and t:IsValid()) then return nil end
  textures[path] = t
  return t
end

-- material(owner, texture [, base material path]): a new material instance showing that texture.
function A.material(owner, tex, base)
  local m = KML:CreateDynamicMaterialInstance(owner, StaticFindObject(base or A.MAIN), FName("None"), 0)
  if tex then m:SetTextureParameterValue(FName("MainColor"), tex) end
  return m
end

local function component(actor)
  local c = actor:AddComponentByClass(PMC, true, IDENT, false)
  c:SetCollisionEnabled(0)
  return c
end

-- model("folder/name"): data made by tools/modelkit.py (name.lua + name.png)
local models = {}
local function fill(m, raw)
  local v, n, uv = {}, {}, {}
  local b = {1e9, 1e9, 1e9, -1e9, -1e9, -1e9}
  for i, p in ipairs(raw.v) do v[i] = {X = p[1], Y = p[2], Z = p[3]} for k = 1, 3 do local x = p[k] if x < b[k] then b[k] = x end if x > b[k+3] then b[k+3] = x end end end
  rawset(m, "box", b)                                          -- lowest x y z, highest x y z
  for i, p in ipairs(raw.n) do n[i] = {X = p[1], Y = p[2], Z = p[3]} end
  for i, p in ipairs(raw.uv) do uv[i] = {X = p[1], Y = p[2]} end
  rawset(m, "v", v) rawset(m, "n", n) rawset(m, "uv", uv) rawset(m, "t", raw.t)
  return m
end
-- The points of a model are only needed until the engine has its own copy (see original). After that they are let go: five maps would
-- fill 600 MB otherwise. Whoever asks for m.v, m.n, m.uv or m.t later gets them read from the file again, all parts of that file at once.
local ARRAY = {v = true, n = true, uv = true, t = true}
local asleep = {__index = function(m, k)
  if not ARRAY[k] then return nil end
  local raws = m.reload()
  for q, raw in pairs(raws) do if q == m or rawget(q, "v") == nil and q.level ~= A.level then fill(q, raw) end end
  return rawget(m, k)
end}
local function engine_arrays(raw, png) return setmetatable(fill({name = raw.name, png = png, points = #raw.v}, raw), asleep) end
local function let_go(m) if m.reload then m.v, m.n, m.uv, m.t = nil, nil, nil, nil end end
local function load_data(path, what)
  local f, err = loadfile(path .. ".lua")
  if not f then error("no " .. what .. " " .. path .. ": " .. tostring(err)) end
  return f()
end
function A.model(path)
  local m = models[path]
  if not m then
    m = engine_arrays(load_data(path, "model"), path .. ".png")
    m.reload = function() return {[m] = load_data(path, "model")} end
    models[path] = m
  end
  return m
end

-- Sending a mesh from Lua to the engine is slow (about 20 ms for 5000 vertices), so it happens once per model: into a
-- hidden original. Every copy after that is made by the engine itself in well under a millisecond.
local holder, copies = nil, 0
-- Creatures appear in the middle of a fight, in every mission. Their originals (model.keep) belong to the game itself instead of a level and are
-- never thrown away, together with their picture: read once per session.
local ROOTED = 0x40000000
local function kept(model)
  if not (model.original and model.original:IsValid()) then
    local g = UEHelpers.GetWorld().OwningGameInstance
    copies = copies + 1
    local c = StaticConstructObject(PMC, g, FName("zcore_keep_" .. model.name .. "_" .. copies), 0, ROOTED, false, false, nil)
    c:SetCollisionEnabled(0)
    c:CreateMeshSection_LinearColor(0, model.v, model.t, model.n, model.uv, {}, {}, {}, {}, {}, false, false)
    if model.png then c:SetMaterial(0, A.material(g, A.texture(model.png))) end
    model.original = c
    let_go(model)
  end
  return model.original
end
local function original(model)
  if model.keep then return kept(model) end
  if not (holder and holder:IsValid()) then
    holder = UEHelpers.GetWorld():SpawnActor(StaticFindObject("/Script/Engine.CameraActor"), {X=0,Y=0,Z=-9000}, {Pitch=0,Yaw=0,Roll=0})
    holder:SetActorHiddenInGame(true)
    A.level = (A.level or 0) + 1 -- a new level: everything built before is gone
  end
  if model.level ~= A.level then
    local c = component(holder)
    c:CreateMeshSection_LinearColor(0, model.v, model.t, model.n, model.uv, {}, {}, {}, {}, {}, false, false)
    model.original, model.level = c, A.level
    let_go(model)
  end
  return model.original
end
A.prepare = original -- call while loading to avoid even the first small hitch

-- build(actor, model [, material]): a mesh component on that actor, showing the model.
function A.build(actor, model, mat)
  local o = original(model)
  copies = copies + 1
  local c = StaticConstructObject(PMC, actor, FName("zcore_" .. model.name .. "_" .. copies), 0, 0, false, false, o)
  actor:FinishAddComponent(c, true, IDENT)
  c:SetMaterial(0, mat or A.material(actor, A.texture(model.png)))
  return c
end

-- building(actor, "folder/name", {X,Y,Z}, yaw [, scale]): scenery made with modelkit's BUILDINGS: the model, its glowing parts,
-- invisible boxes that stop people and bullets, and its lamps. Returns the list of visible parts (for turning them later).
local GLOW, houses
function A.building(actor, path, at, yaw, s)
  local m, KML2 = models[path], KML
  if not m then
    local raw = load_data(path, "building")
    m = engine_arrays(raw, path .. ".png") m.glow, m.solid, m.lamp = {}, raw.solid or {}, raw.lamp or {}
    for i, g in ipairs(raw.glow or {}) do g.name = raw.name .. "_glow" .. i m.glow[i] = engine_arrays(g) m.glow[i].color = g.color end
    local function again() local d = load_data(path, "building") local l = {[m] = d} for i, g in ipairs(d.glow or {}) do l[m.glow[i]] = g end return l end
    m.reload = again for _, g in ipairs(m.glow) do g.reload = again end
    models[path] = m
  end
  s = s or 1
  local q = KMath:Conv_RotatorToQuaternion({Pitch = 0, Yaw = yaw, Roll = 0})
  local a = math.rad(yaw)
  local function where(x, y, z) return {X = at.X + (x * math.cos(a) - y * math.sin(a)) * s, Y = at.Y + (x * math.sin(a) + y * math.cos(a)) * s, Z = at.Z + z * s} end
  local parts = {}
  local function put(model, mat)
    local c = A.build(actor, model, mat)
    c:K2_SetWorldTransform({Rotation = q, Translation = at, Scale3D = {X=s,Y=s,Z=s}}, false, {}, true)
    parts[#parts+1] = c
  end
  if m.points > 0 then put(m) end
  for _, g in ipairs(m.glow) do
    if not (GLOW and GLOW:IsValid()) then GLOW = StaticFindObject("/Game/Environment/Props/StreetLightFancy/MI_StreetLightFancy.MI_StreetLightFancy") end
    local mat = KML2:CreateDynamicMaterialInstance(actor, GLOW, FName("None"), 0) -- its picture is see-through nowhere = it glows everywhere
    mat:SetTextureParameterValue(FName("MainColor"), A.texture(A.glow_base or A.white or (require("zcore").root .. "/art/map/glow.png"))) -- dark: on a white one every lamp nearby bleaches the colour
    mat:SetVectorParameterValue(FName("ExtraEmissiveColor"), {R = g.color[1], G = g.color[2], B = g.color[3], A = 1})
    mat:SetScalarParameterValue(FName("SecondaryEmissiveBoost"), A.glow_power or 1.6)
    put(g, mat)
  end
  if #m.solid > 0 and not (houses and houses:IsValid()) then
    for _, c in ipairs(FindAllOf("StaticMeshComponent") or {}) do if c.StaticMesh:IsValid() and c.StaticMesh:GetFName():ToString() == "House1" then houses = c break end end
  end
  for _, b in ipairs(m.solid) do
    local c = actor:AddComponentByClass(StaticFindObject("/Script/Engine.BoxComponent"), true, {Rotation = KMath:Conv_RotatorToQuaternion({Pitch = 0, Yaw = yaw + b[7], Roll = 0}), Translation = where(b[1], b[2], b[3]), Scale3D = {X=1,Y=1,Z=1}}, false)
    c:SetBoxExtent({X = b[4] * s, Y = b[5] * s, Z = b[6] * s}, false)
    c:SetCollisionObjectType(houses:GetCollisionObjectType())
    for ch = 0, 31 do c:SetCollisionResponseToChannel(ch, houses:GetCollisionResponseToChannel(ch)) end
    c:SetGenerateOverlapEvents(false)
    c:SetCollisionEnabled(3)
  end
  for _, l in ipairs(m.lamp) do
    local c = actor:AddComponentByClass(StaticFindObject("/Script/Engine.PointLightComponent"), true, {Rotation = {X=0,Y=0,Z=0,W=1}, Translation = where(l[1], l[2], l[3]), Scale3D = {X=1,Y=1,Z=1}}, false)
    c:SetMobility(2) c:SetCastShadows(false) c:SetAttenuationRadius(l[7] * s) c:SetLightColor({R = l[4], G = l[5], B = l[6], A = 1}, false) c:SetIntensity(l[8] * (A.lamp_power or 6000))
  end
  return parts
end

-- rest_pose(character, bone): a bone's transform in the character's own frame, in the skeleton's rest pose.
function A.rest_pose(z, bone)
  local b, t0 = type(bone) == "string" and FName(bone) or bone, nil
  while b:ToString() ~= "None" do
    local i = z.Mesh:GetBoneIndex(b)
    if i < 0 then error("no bone called " .. b:ToString()) end
    local t = z.Mesh:GetRefPoseTransform(i)
    t0 = t0 and KMath:ComposeTransforms(t0, t) or t
    b = z.Mesh:GetParentBone(b)
  end
  return KMath:ComposeTransforms(t0, {Rotation = KMath:Conv_RotatorToQuaternion(z.Mesh.RelativeRotation), Translation = {X=0,Y=0,Z=0}, Scale3D = {X=1,Y=1,Z=1}})
end

-- move(part, location, rotation): the cheap way to move a loose part (one that hangs on nothing) every frame: 7 millionths of a second instead of 20.
function A.move(c, at, turn)
  c.RelativeLocation = at
  if turn then c.RelativeRotation = turn end
  c:SetAbsolute(false, false, false)
end

-- attach(character, bone, model, {forward=, right=, up=, scale=, pitch=, yaw=, roll=}) -> component
-- Gear made with modelkit's FITTED needs no options. Offsets are game units in the CHARACTER's frame, from the bone.
function A.attach(z, bone, model, o)
  o = o or {}
  local s, c = o.scale or 1, A.build(z, model, o.material)
  local b = A.rest_pose(z, bone)
  local p = b.Translation
  local want = {Rotation = KMath:Conv_RotatorToQuaternion({Pitch = o.pitch or 0, Yaw = o.yaw or 0, Roll = o.roll or 0}),
                Translation = {X = p.X + (o.forward or 0), Y = p.Y + (o.right or 0), Z = p.Z + (o.up or 0)}, Scale3D = {X=s,Y=s,Z=s}}
  c:K2_AttachToComponent(z.Mesh, FName(bone), 2, 2, 2, false)
  c:K2_SetRelativeTransform(KMath:MakeRelativeTransform(want, b), false, {}, false)
  return c
end

-- creature("folder/name"): data made by tools/creaturekit.py. parts = models; pose = numbers, 10 per part per pose
-- (x y z, qx qy qz qw, sx sy sz).
local creatures = {}
function A.creature(path)
  if creatures[path] then return creatures[path] end
  local d = load_data(path, "creature")
  local function again() local l = {} for i, p in ipairs(load_data(path, "creature").parts) do l[d.parts[i]] = p end return l end
  for i, p in ipairs(d.parts) do d.parts[i] = engine_arrays(p, path .. ".png") d.parts[i].reload, d.parts[i].keep = again, true end
  local f = assert(io.open(path .. ".zan", "rb"))
  local data = f:read("a") f:close()
  local want = d.poses * #d.parts * 40
  assert(#data == want, "creature file is damaged: " .. path)
  local pose, n = {}, 0
  for at = 1, want, 40 do
    local a, b, c, e, g, h, i, j, k, l = string.unpack("<ffffffffff", data, at)
    pose[n+1], pose[n+2], pose[n+3], pose[n+4], pose[n+5], pose[n+6], pose[n+7], pose[n+8], pose[n+9], pose[n+10] = a, b, c, e, g, h, i, j, k, l
    n = n + 10
  end
  d.png, d.pose = path .. ".png", pose
  creatures[path] = d
  return d
end
-- A level that is loaded again takes everything in it along. Nothing from the old one may be asked again, not even whether it is still there.
require("zcore.bus").on("level", function() holder, houses, GLOW = nil, nil, nil for k in pairs(textures) do textures[k] = nil end end, "assets")
-- forget(): drop everything loaded from files, so changed art is read again (for working on art in an open lab).
function A.forget() for _, t in ipairs({textures, models, creatures}) do for k in pairs(t) do t[k] = nil end end end

return A
