-- scan(mesh_component, tag, folder): photograph a character's depth from many sides, for tools/scankit.py.
-- Writes <tag>_NN.f32 (depth) and .rgb (colour); save the returned table as <tag>.json (camera poses and every bone's transform at that instant).
local krl = StaticFindObject("/Script/Engine.Default__KismetRenderingLibrary")
local KMath = StaticFindObject("/Script/Engine.Default__KismetMathLibrary")
local function xf(t) local q, p, s = t.Rotation, t.Translation, t.Scale3D return {q={q.X,q.Y,q.Z,q.W}, p={p.X,p.Y,p.Z}, s={s.X,s.Y,s.Z}} end
function scan(z, tag, folder)
  sharpen(skin_of(z))
  local mesh, at, W = z.Mesh, z:K2_GetActorLocation(), player():GetWorld()
  local N, FOV, D = 144, 20, 700
  local rt = krl:CreateRenderTarget2D(player(), N, N, 6, {R=0,G=0,B=0,A=1}, false, false)
  local cam = W:SpawnActor(StaticFindObject("/Script/Engine.SceneCapture2D"), at, {Pitch=0,Yaw=0,Roll=0})
  local c = cam.CaptureComponent2D
  c.TextureTarget = rt c.CaptureSource = 4 c.FOVAngle = FOV c.bCaptureEveryFrame = false c.bCaptureOnMovement = false
  c.PrimitiveRenderMode = 2
  c:ShowOnlyComponent(mesh)
  local meta = {n = N, fov = FOV, views = {}, bones = {}, actor = xf(z:GetTransform()), mesh = xf(mesh:K2_GetComponentToWorld()), rest = {}, scale = z:GetActorScale3D().X}
  local i = 0
  for _, pitch in ipairs({0, 35, 70, -30}) do
    for yaw = 0, 315, 45 do
      if pitch ~= 70 or yaw % 90 == 0 then
        i = i + 1
        local p, y = math.rad(pitch), math.rad(yaw)
        local from = {X = at.X + D*math.cos(p)*math.cos(y), Y = at.Y + D*math.cos(p)*math.sin(y), Z = at.Z + 20 + D*math.sin(p)}
        local rot = KMath:FindLookAtRotation(from, {X=at.X, Y=at.Y, Z=at.Z+20})
        cam:K2_SetActorLocationAndRotation(from, rot, false, {}, true)
        c:CaptureScene()
        local name = string.format("%s_%02d.f32", tag, i)
        local px, buf = {}, {}
        krl:ReadRenderTargetRaw(player(), rt, px, false) -- ExportRenderTarget cannot write EXR in this build
        for k = 1, #px do buf[k] = string.pack("<f", px[k]:get().R) end
        c.CaptureSource = 7 c:CaptureScene() c.CaptureSource = 4 -- the same view again, as unlit colour
        local cp, cb = {}, {}
        krl:ReadRenderTargetRaw(player(), rt, cp, false)
        local function b8(v) return math.floor(math.max(0, math.min(1, v)) ^ (1/2.2) * 255 + .5) end
        for k = 1, #cp do local v = cp[k]:get() cb[k] = string.char(b8(v.R), b8(v.G), b8(v.B)) end
        local fc = assert(io.open(folder .. "/" .. name:gsub("f32$", "rgb"), "wb")) fc:write(table.concat(cb)) fc:close()        local f = assert(io.open(folder .. "/" .. name, "wb")) f:write(table.concat(buf)) f:close()
        meta.views[i] = {file = name, p = {from.X, from.Y, from.Z}, x = {}, }
        for k, f in pairs({f="GetForwardVector", r="GetRightVector", u="GetUpVector"}) do local v = KMath[f](KMath, rot) meta.views[i][k] = {v.X, v.Y, v.Z} end
      end
    end
  end
  for b = 0, mesh:GetNumBones() - 1 do
    local n = mesh:GetBoneName(b)
    meta.bones[n:ToString()] = xf(mesh:GetSocketTransform(n, 0))
    meta.rest[n:ToString()] = xf(rest_pose(z, n))
  end
  cam:K2_DestroyActor()
  krl:ReleaseRenderTarget2D(rt)
  return meta
end
return "scan loaded"
