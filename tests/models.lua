-- Runtime model helpers for test labs (needs tests/textures.lua loaded first).
local PMC = StaticFindObject("/Script/ProceduralMeshComponent.ProceduralMeshComponent")
local KML = StaticFindObject("/Script/Engine.Default__KismetMaterialLibrary")
local KMath = StaticFindObject("/Script/Engine.Default__KismetMathLibrary")
local cache = {}

-- load_model(folder, name): reads <name>.lua + <name>.png made by tools/modelkit.py.
function load_model(folder, name)
  if cache[name] then return cache[name] end
  local raw = dofile(folder .. "/" .. name .. ".lua")
  local m = {name = name, v = {}, n = {}, uv = {}, t = raw.t}
  for i, p in ipairs(raw.v) do m.v[i] = {X = p[1], Y = p[2], Z = p[3]} end
  for i, p in ipairs(raw.n) do m.n[i] = {X = p[1], Y = p[2], Z = p[3]} end
  for i, p in ipairs(raw.uv) do m.uv[i] = {X = p[1], Y = p[2]} end
  m.png = folder .. "/" .. name .. ".png"
  cache[name] = m
  return m
end

-- build_model(actor, model) -> an unattached mesh component carrying the model.
function build_model(actor, model)
  local c = actor:AddComponentByClass(PMC, true, {Rotation = {X=0,Y=0,Z=0,W=1}, Translation = {X=0,Y=0,Z=0}, Scale3D = {X=1,Y=1,Z=1}}, false)
  c:CreateMeshSection_LinearColor(0, model.v, model.t, model.n, model.uv, {}, {}, {}, {}, {}, false, false)
  local base = StaticFindObject("/Game/MasterMaterials/M_ZombieMaterial.M_ZombieMaterial")
  local mat = KML:CreateDynamicMaterialInstance(actor, base, FName("None"), 0)
  mat:SetTextureParameterValue(FName("MainColor"), load_png(model.png))
  c:SetMaterial(0, mat)
  c:SetCollisionEnabled(0)
  return c
end

-- rest_pose(character, bone FName): the bone's transform in the character's own frame, in the skeleton's
-- rest pose (so results never depend on the current animation frame).
function rest_pose(z, b)
  local t0
  while b:ToString() ~= "None" do
    local i = z.Mesh:GetBoneIndex(b)
    if i < 0 then error("no bone called " .. b:ToString()) end
    local t = z.Mesh:GetRefPoseTransform(i)
    t0 = t0 and KMath:ComposeTransforms(t0, t) or t
    b = z.Mesh:GetParentBone(b)
  end
  return KMath:ComposeTransforms(t0, {Rotation = KMath:Conv_RotatorToQuaternion(z.Mesh.RelativeRotation), Translation = {X=0,Y=0,Z=0}, Scale3D = {X=1,Y=1,Z=1}})
end

-- attach_model(character, bone, model, {forward=, right=, up=, scale=, pitch=, yaw=, roll=}) -> component
-- Offsets are in the CHARACTER's frame (game units) measured from the bone, so "up=60" is up no
-- matter how the bone's own axes point. The model's +X faces the way the character faces.
function attach_model(z, bone, model, o)
  o = o or {}
  local s, c = o.scale or 1, build_model(z, model)
  local bone_in_char = rest_pose(z, FName(bone))
  local p = bone_in_char.Translation
  local want = {Rotation = KMath:Conv_RotatorToQuaternion({Pitch = o.pitch or 0, Yaw = o.yaw or 0, Roll = o.roll or 0}),
                Translation = {X = p.X + (o.forward or 0), Y = p.Y + (o.right or 0), Z = p.Z + (o.up or 0)}, Scale3D = {X=s,Y=s,Z=s}}
  local rel = KMath:MakeRelativeTransform(want, bone_in_char)
  c:K2_AttachToComponent(z.Mesh, FName(bone), 2, 2, 2, false)
  c:K2_SetRelativeTransform(rel, false, {}, false)
  return c
end

function bones(comp) local o = {} for i = 0, comp:GetNumBones() - 1 do o[#o+1] = comp:GetBoneName(i):ToString() end return o end
return "models loaded"
