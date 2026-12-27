-- scan_player(skin number, part, tag, folder, poses, done): queues test steps (tests/harness.lua); done(meta) runs last. Depth pictures of ONE PART of a player character, in the game's
-- neutral pose or in recorded poses, for tools/bodykit.py. parts: "torso" (no head, no arms), "arms", "head" or "all".
-- The character is a copy with movable bones; parts we do not want are shrunk to nothing.
local krl = StaticFindObject("/Script/Engine.Default__KismetRenderingLibrary")
local KMath = StaticFindObject("/Script/Engine.Default__KismetMathLibrary")
local doll, rt, cam
local at = {X = 0, Y = 0, Z = 9000}
local N, FOV, D = 144, 14, 900
local function xf(t) local q, p, s = t.Rotation, t.Translation, t.Scale3D return {q = {q.X, q.Y, q.Z, q.W}, p = {p.X, p.Y, p.Z}, s = {s.X, s.Y, s.Z}} end
local TINY = {X = .001, Y = .001, Z = .001}
local HIDE = {torso = {"Head", "L_Shoulder", "R_Shoulder"}, arms = {"Head"}, head = {"L_Shoulder", "R_Shoulder"}, all = {}}
function player_mesh(skin) local m player().GameInstance.SkinMeshes:ForEach(function(k, v) if k:get() == skin then m = v:get() end end) return m end
function scan_player(skin, part, tag, folder, poses, done)
  local meta, names, m, c = nil, {}, nil, nil
  local dirs = {{0,0},{0,45},{0,90},{0,135},{0,180},{0,225},{0,270},{0,315},{30,20},{30,110},{30,200},{30,290},{-30,65},{-30,155},{-30,245},{-30,335}}
  step(function()
  if not (doll and doll:IsValid()) then
    doll = player():GetWorld():SpawnActor(StaticFindObject("/Script/Engine.CameraActor"), at, {Pitch=0,Yaw=0,Roll=0})
    zdoll = doll:AddComponentByClass(StaticFindObject("/Script/Engine.PoseableMeshComponent"), true, {Rotation = {X=0,Y=0,Z=0,W=1}, Translation = {X=0,Y=0,Z=0}, Scale3D = {X=1,Y=1,Z=1}}, false)
    zdoll:K2_SetWorldLocation(at, false, {}, true) -- a component added this way starts at the world's origin
    rt = krl:CreateRenderTarget2D(player(), N, N, 6, {R=0,G=0,B=0,A=1}, false, false)
    cam = player():GetWorld():SpawnActor(StaticFindObject("/Script/Engine.SceneCapture2D"), at, {Pitch=0,Yaw=0,Roll=0})
    local c = cam.CaptureComponent2D
    c.TextureTarget = rt c.CaptureSource = 4 c.FOVAngle = FOV c.bCaptureEveryFrame = false c.bCaptureOnMovement = false c.PrimitiveRenderMode = 2
    c:ShowOnlyComponent(zdoll)
  end
  m, c = zdoll, cam.CaptureComponent2D
  local mesh = player_mesh(skin)
  m:SetSkinnedAssetAndUpdate(mesh, true)
  for i = 0, m:GetNumBones() - 1 do names[i+1] = m:GetBoneName(i) end
  meta = {n = N, fov = FOV, skin = skin, part = part, mesh = mesh:GetFName():ToString(), frames = {}, rest = {}}
  for _, n in ipairs(names) do meta.rest[n:ToString()] = xf(m:GetBoneTransformByName(n, 1)) end -- component space
  end)
  for fi, pose in ipairs(poses) do
    local fr
    step(function()
    if pose then for _, n in ipairs(names) do local b = pose[n:ToString()] if b then
      m:SetBoneTransformByName(n, {Rotation = {X=b[1],Y=b[2],Z=b[3],W=b[4]}, Translation = {X=b[5],Y=b[6],Z=b[7]}, Scale3D = {X=1,Y=1,Z=1}}, 1) end end end
    fr = {views = {}, bones = {}}
    for _, n in ipairs(names) do fr.bones[n:ToString()] = xf(m:GetBoneTransformByName(n, 1)) end
    for _, h in ipairs(HIDE[part]) do m:SetBoneScaleByName(FName(h), TINY, 1) end
    end)
    wait(.08) -- the bones move on the next frame
    step(function()
    for vi, v in ipairs(dirs) do
      local p, y = math.rad(v[1]), math.rad(v[2])
      local mid = {X = at.X, Y = at.Y, Z = at.Z + 50}
      local from = {X = mid.X + D*math.cos(p)*math.cos(y), Y = mid.Y + D*math.cos(p)*math.sin(y), Z = mid.Z + D*math.sin(p)}
      local rot = KMath:FindLookAtRotation(from, mid)
      cam:K2_SetActorLocationAndRotation(from, rot, false, {}, true)
      c:CaptureScene()
      local px, buf = {}, {}
      krl:ReadRenderTargetRaw(player(), rt, px, false)
      for k = 1, #px do buf[k] = string.pack("<f", px[k]:get().R) end
      local name = string.format("%s_%s_%02d_%02d.f32", tag, part, fi, vi)
      local f = assert(io.open(folder .. "/" .. name, "wb")) f:write(table.concat(buf)) f:close()
      local e = {file = name, p = {from.X - at.X, from.Y - at.Y, from.Z - at.Z}}
      for k, fn in pairs({f="GetForwardVector", r="GetRightVector", u="GetUpVector"}) do local w = KMath[fn](KMath, rot) e[k] = {w.X, w.Y, w.Z} end
      fr.views[vi] = e
    end
    meta.frames[fi] = fr
    for _, n in ipairs(names) do m:ResetBoneTransformByName(n) end
    end)
  end
  step(function() done(meta) end)
end
return "scan_player loaded"
