-- Precise scan of the five zombie bodies for the pack `people`: depth, colour, texture address (tools/peoplecode.py) and skin weights.
--   python tools/ztest.py run tests/packs/people_scan.lua --mode hidden --start town --timeout 1500      then: sh tools/bl.sh peoplekit pack
local OUT, CODE = ZMOD .. "/reports/people_raw/", ZMOD .. "/art/scans/people/code_"
local KINDS = {"Basic", "Fast", "Slow", "Boomer", "Spitter"}
local krl, KMath = StaticFindObject("/Script/Engine.Default__KismetRenderingLibrary"), StaticFindObject("/Script/Engine.Default__KismetMathLibrary")
local at = {X = 0, Y = 0, Z = 9000}
local N, NW, WIDE, D, DELTA = 256, 128, 230, 300, 6
local MID = {Basic = 72, Fast = 72, Slow = 90, Boomer = 90, Spitter = 80}
local doll, m, cam, c, rt, rtw, mat, codes, kind
local function xf(t) local q, p = t.Rotation, t.Translation return {q.X, q.Y, q.Z, q.W, p.X, p.Y, p.Z} end
local function js(v) local t = type(v) if t == "table" then local o = {} if #v > 0 then for i, x in ipairs(v) do o[i] = js(x) end return "[" .. table.concat(o, ",") .. "]" end for k, x in pairs(v) do o[#o+1] = string.format("%q:", k) .. js(x) end return "{" .. table.concat(o, ",") .. "}" end return t == "string" and string.format("%q", v) or string.format("%.7g", v) end
local AXES = {{0,0},{0,30},{0,60},{0,90},{0,120},{0,150},{40,15},{40,75},{40,135},{40,195},{40,255},{40,315},{88,0}}
local GROUPS = {{"Hips",{"Hips"},false},{"chest",{"chest"},false},{"UpperChest",{"UpperChest"},false},{"Clav",{"L_Clav","R_Clav"},false},{"Shoulder",{"L_Shoulder","R_Shoulder"},false},
  {"Elbow",{"L_Elbow","R_Elbow"},false},{"Wrist",{"L_Wrist","R_Wrist"},true},{"HeadAll",{"Head","Head_Base"},true},{"Head",{"Head"},false},{"Jaw",{"Jaw","JawKeyframe","Jaw_Keyframe"},true},{"Hip",{"L_Hip","R_Hip"},false},{"Knee",{"L_Knee","R_Knee"},true},
  {"Top",{"joint4","HatWiggle"},true},{"Eyes",{"L_Eye","R_Eye","L_Brow","R_Brow"},true}}
local function qmul(a, b) return {a[4]*b[1]+a[1]*b[4]+a[2]*b[3]-a[3]*b[2], a[4]*b[2]-a[1]*b[3]+a[2]*b[4]+a[3]*b[1], a[4]*b[3]+a[1]*b[2]-a[2]*b[1]+a[3]*b[4], a[4]*b[4]-a[1]*b[1]-a[2]*b[2]-a[3]*b[3]} end
local function put(n, t) m:SetBoneTransformByName(FName(n), {Rotation = {X=t[1],Y=t[2],Z=t[3],W=t[4]}, Translation = {X=t[5],Y=t[6],Z=t[7]}, Scale3D = {X=1,Y=1,Z=1}}, 1) end
local function dir(ax) local p, y = math.rad(ax[1]), math.rad(ax[2]) return math.cos(p)*math.cos(y), math.cos(p)*math.sin(y), math.sin(p) end
local function aim(x, y, z)
  local mid = {X = at.X, Y = at.Y, Z = at.Z + MID[kind]}
  local from = {X = mid.X + D*x, Y = mid.Y + D*y, Z = mid.Z + D*z}
  local rot = KMath:FindLookAtRotation(from, mid)
  cam:K2_SetActorLocationAndRotation(from, rot, false, {}, true)
  local e = {p = {from.X - at.X, from.Y - at.Y, from.Z - at.Z}}
  for k, fn in pairs({f="GetForwardVector", r="GetRightVector", u="GetUpVector"}) do local w = KMath[fn](KMath, rot) e[k] = {w.X, w.Y, w.Z} end
  return e
end
local function grab(target, file, how)                      -- how: nil = depth, "col" = colours, "bit" = three yes-or-no channels in one byte
  c.TextureTarget = target c.CaptureSource = how and 7 or 4 c:CaptureScene()
  local px, buf = {}, {}
  krl:ReadRenderTargetRaw(player(), target, px, false)
  if how == "col" then for k = 1, #px do local v = px[k]:get() buf[k] = string.pack("<fff", v.R, v.G, v.B) end
  elseif how == "bit" then for k = 1, #px do local v = px[k]:get() buf[k] = string.pack("<BBB", math.floor(math.max(0, math.min(1, v.R)) * 255), math.floor(math.max(0, math.min(1, v.G)) * 255), math.floor(math.max(0, math.min(1, v.B)) * 255)) end
  else for k = 1, #px do buf[k] = string.pack("<f", px[k]:get().R) end end
  local f = assert(io.open(OUT .. file, "wb")) f:write(table.concat(buf)) f:close()
end
step(function()
  zc_load({}) zc_quiet(true)
  local W = player():GetWorld()
  doll = W:SpawnActor(StaticFindObject("/Script/Engine.CameraActor"), at, {Pitch=0,Yaw=0,Roll=0})
  m = doll:AddComponentByClass(StaticFindObject("/Script/Engine.PoseableMeshComponent"), true, {Rotation = {X=0,Y=0,Z=0,W=1}, Translation = {X=0,Y=0,Z=0}, Scale3D = {X=1,Y=1,Z=1}}, false)
  m:K2_SetWorldLocation(at, false, {}, true)
  rt = krl:CreateRenderTarget2D(player(), N, N, 6, {R=0,G=0,B=0,A=1}, false, false)
  rtw = krl:CreateRenderTarget2D(player(), NW, NW, 6, {R=0,G=0,B=0,A=1}, false, false)
  cam = W:SpawnActor(StaticFindObject("/Script/Engine.SceneCapture2D"), at, {Pitch=0,Yaw=0,Roll=0})
  c = cam.CaptureComponent2D
  c.ProjectionType = 1 c.OrthoWidth = WIDE c.bCaptureEveryFrame = false c.bCaptureOnMovement = false c.PrimitiveRenderMode = 2
  c:ShowOnlyComponent(m)
  for _, r in ipairs({rt, rtw}) do local k = W:SpawnActor(StaticFindObject("/Script/Engine.SceneCapture2D"), at, {Pitch=0,Yaw=0,Roll=0}).CaptureComponent2D k.bCaptureEveryFrame = false k.bCaptureOnMovement = false k.TextureTarget = r end
  codes = {} for i = 0, 5 do codes[i] = zcore.assets.texture(CODE .. i .. ".png") check(codes[i] ~= nil, "code " .. i) end
  -- the engine throws away textures that nothing uses: a second, unseen body wears them all the time
  local keep = doll:AddComponentByClass(StaticFindObject("/Script/ProceduralMeshComponent.ProceduralMeshComponent"), true, {Rotation = {X=0,Y=0,Z=0,W=1}, Translation = {X=0,Y=0,Z=0}, Scale3D = {X=1,Y=1,Z=1}}, false)
  for i = 0, 5 do keep:SetMaterial(i, zcore.assets.material(doll, codes[i])) end
end)
for _, who in ipairs(KINDS) do
  local bones, parent, kids, meta, t0, own, z = {}, {}, {}, nil, nil, nil, nil
  step(function()
    t0 = os.clock() kind = who
    z = free_zombie(UEHelpers.GetGameModeBase()[who .. "Zombies"])
    m:SetSkinnedAssetAndUpdate(z.Mesh.SkeletalMesh, true)
    note(who .. "_slots", z.Mesh:GetNumMaterials())
    own = z.myDMI:K2_GetTextureParameterValue(FName("MainColor")) note(who .. "_texture", own:GetFullName())
    mat = zcore.assets.material(doll, own)
    for s = 0, m:GetNumMaterials() - 1 do m:SetMaterial(s, mat) end check(mat:IsValid(), who)
    for i = 0, m:GetNumBones() - 1 do local n = m:GetBoneName(i) bones[i+1] = n:ToString() local p = m:GetParentBone(n):ToString() parent[bones[i+1]] = p kids[p] = kids[p] or {} table.insert(kids[p], bones[i+1]) end
    meta = {n = N, nw = NW, wide = WIDE, delta = DELTA, parent = parent, poses = {}}
  end)
  for pi, pose in ipairs({"rest", "open"}) do
    local P = {bones = {}, views = {}}
    step(function()
      for _, n in ipairs(bones) do m:ResetBoneTransformByName(FName(n)) end
      if pose == "open" then
        for n, s in pairs({L_Shoulder = -1, R_Shoulder = 1}) do
          local t = xf(m:GetBoneTransformByName(FName(n), 1)) local a = s * math.rad(60) / 2
          local q = qmul({0, 0, math.sin(a), math.cos(a)}, t) t[1], t[2], t[3], t[4] = q[1], q[2], q[3], q[4] put(n, t)
        end
        local h = kids.UpperChest and parent.Head_Base == "UpperChest" and "Head_Base" or "Head"
        local t = xf(m:GetBoneTransformByName(FName(h), 1)) t[7] = t[7] + 24 t[6] = t[6] + 6 put(h, t)
      end
      for _, n in ipairs(bones) do P.bones[n] = xf(m:GetBoneTransformByName(FName(n), 1)) end
    end)
    wait(.15)
    for ai, ax in ipairs(AXES) do for s = 1, 2 do
      local e, x, y, z, id
      step(function()
        x, y, z = dir(ax) if s == 2 then x, y, z = -x, -y, -z end
        id = string.format("%s_%s_%02d%d", who, pose, ai, s)
        e = aim(x, y, z) e.id, e.w = id, 1 P.views[#P.views+1] = e
        mat:SetTextureParameterValue(FName("MainColor"), own)
      end) wait(.04)
      step(function() aim(x, y, z) grab(rt, id .. ".f32") if pose == "rest" then grab(rtw, id .. "_w0.f32") end grab(rt, id .. ".col", "col") end)
      for k = 0, 5 do step(function() mat:SetTextureParameterValue(FName("MainColor"), codes[k]) end) wait(.04) step(function() aim(x, y, z) grab(rt, id .. "_" .. k .. ".bit", "bit") end) end
    end end
    if pose == "rest" then for ai, ax in ipairs(AXES) do
      for gi, g in ipairs(GROUPS) do
        step(function()
          local x, y, z = dir(ax)
          for _, n in ipairs(bones) do put(n, P.bones[n]) end
          for _, n in ipairs(g[2]) do local t = P.bones[n] if t then put(n, {t[1], t[2], t[3], t[4], t[5] + x*DELTA, t[6] + y*DELTA, t[7] + z*DELTA}) end end
          if g[2][1] == "Head" and P.bones.Head_Base and g[3] then local t = P.bones.Head put("Head", {t[1], t[2], t[3], t[4], t[5] + x*DELTA, t[6] + y*DELTA, t[7] + z*DELTA}) end
          if not g[3] then for _, n in ipairs(g[2]) do for _, k in ipairs(kids[n] or {}) do local mine = false for _, o in ipairs(g[2]) do mine = mine or o == k end if not mine then put(k, P.bones[k]) end end end end
        end)
        wait(.035)
        step(function()
          for s = 1, 2 do
            local x, y, z = dir(ax) if s == 2 then x, y, z = -x, -y, -z end
            aim(x, y, z) grab(rtw, string.format("%s_%s_%02d%d_w%d.f32", who, pose, ai, s, gi))
          end
        end)
      end
    end end
    step(function() meta.poses[pose] = P end)
  end
  step(function()
    meta.groups = {} for i, g in ipairs(GROUPS) do meta.groups[i] = g[1] end
    local f = io.open(OUT .. who .. ".json", "w") f:write(js(meta)) f:close()
    note(who, string.format("%.1fs", os.clock() - t0))
  end)
end
step(function() check(true, "scanned") end)
