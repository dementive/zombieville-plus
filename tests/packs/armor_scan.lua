-- Precise scan of player characters: depth + colour from many sides in two poses, and for every bone group how strongly it
-- pulls each surface point (skin weights), measured by nudging the bone along the view direction.
local OUT = ZMOD .. "/reports/armor_raw/"                -- make this folder first; afterwards: sh tools/bl.sh bodykit pack <folder>, then ... fit
local FROM, TO = 1, 22                                    -- scan Granny (16) alone: right after Ninja the engine keeps Ninja's bone table
local NAMES = {"Survivor","Cop","Clown","Doctor","Foreman","Tycoon","Chef","Convict","KarateGirl","Princess","Disco","Goth","Soldier","Hazmat","Ninja","Granny","Cheerleader","Santa","Firefighter","Pirate","Cowboy","Hitman"}
local krl = StaticFindObject("/Script/Engine.Default__KismetRenderingLibrary")
local KMath = StaticFindObject("/Script/Engine.Default__KismetMathLibrary")
local at = {X = 0, Y = 0, Z = 9000}
local N, NW, FOV, D, MID, DELTA = 200, 110, 150, 85, 62, 6
local doll, m, cam, c, rt, rtw
local function xf(t) local q, p = t.Rotation, t.Translation return {q.X, q.Y, q.Z, q.W, p.X, p.Y, p.Z} end
local function js(v) local t = type(v) if t == "table" then local o = {} if #v > 0 then for i, x in ipairs(v) do o[i] = js(x) end return "[" .. table.concat(o, ",") .. "]" end for k, x in pairs(v) do o[#o+1] = string.format("%q:", k) .. js(x) end return "{" .. table.concat(o, ",") .. "}" end return t == "string" and string.format("%q", v) or string.format("%.7g", v) end
local AXES = {{0,0},{0,30},{0,60},{0,90},{0,120},{0,150},{40,15},{40,75},{40,135},{40,195},{40,255},{40,315},{78,0}}
-- group = bones moved together; false: children stay where they are, true: children come along
local GROUPS = {{"Hips",{"Hips"},false},{"chest",{"chest"},false},{"UpperChest",{"UpperChest"},false},{"Clav",{"L_Clav","R_Clav"},false},
  {"Shoulder",{"L_Shoulder","R_Shoulder"},false},{"Elbow",{"L_Elbow","R_Elbow"},false},{"Wrist",{"L_Wrist","R_Wrist"},true},{"Head",{"Head"},true},{"Hip",{"L_Hip","R_Hip"},false},{"Knee",{"L_Knee","R_Knee"},true}}
local function qmul(a, b) return {a[4]*b[1]+a[1]*b[4]+a[2]*b[3]-a[3]*b[2], a[4]*b[2]-a[1]*b[3]+a[2]*b[4]+a[3]*b[1], a[4]*b[3]+a[1]*b[2]-a[2]*b[1]+a[3]*b[4], a[4]*b[4]-a[1]*b[1]-a[2]*b[2]-a[3]*b[3]} end
local function put(n, t) m:SetBoneTransformByName(FName(n), {Rotation = {X=t[1],Y=t[2],Z=t[3],W=t[4]}, Translation = {X=t[5],Y=t[6],Z=t[7]}, Scale3D = {X=1,Y=1,Z=1}}, 1) end
local function dir(ax) local p, y = math.rad(ax[1]), math.rad(ax[2]) return math.cos(p)*math.cos(y), math.cos(p)*math.sin(y), math.sin(p) end
local function aim(x, y, z)
  local mid = {X = at.X, Y = at.Y, Z = at.Z + MID}
  local from = {X = mid.X + D*x, Y = mid.Y + D*y, Z = mid.Z + D*z}
  local rot = KMath:FindLookAtRotation(from, mid)
  cam:K2_SetActorLocationAndRotation(from, rot, false, {}, true)
  local e = {p = {from.X - at.X, from.Y - at.Y, from.Z - at.Z}}
  for k, fn in pairs({f="GetForwardVector", r="GetRightVector", u="GetUpVector"}) do local w = KMath[fn](KMath, rot) e[k] = {w.X, w.Y, w.Z} end
  return e
end
local function grab(target, file, colour)
  c.TextureTarget = target c.CaptureSource = colour and 7 or 4 c:CaptureScene()
  local px, buf = {}, {}
  krl:ReadRenderTargetRaw(player(), target, px, false)
  if colour then for k = 1, #px do local v = px[k]:get() buf[k] = string.pack("<fff", v.R, v.G, v.B) end
  else for k = 1, #px do buf[k] = string.pack("<f", px[k]:get().R) end end
  local f = assert(io.open(OUT .. file, "wb")) f:write(table.concat(buf)) f:close()
end
step(function()
  zc_quiet(true)
  doll = player():GetWorld():SpawnActor(StaticFindObject("/Script/Engine.CameraActor"), at, {Pitch=0,Yaw=0,Roll=0})
  m = doll:AddComponentByClass(StaticFindObject("/Script/Engine.PoseableMeshComponent"), true, {Rotation = {X=0,Y=0,Z=0,W=1}, Translation = {X=0,Y=0,Z=0}, Scale3D = {X=1,Y=1,Z=1}}, false)
  m:K2_SetWorldLocation(at, false, {}, true)
  rt = krl:CreateRenderTarget2D(player(), N, N, 6, {R=0,G=0,B=0,A=1}, false, false)
  rtw = krl:CreateRenderTarget2D(player(), NW, NW, 6, {R=0,G=0,B=0,A=1}, false, false)
  cam = player():GetWorld():SpawnActor(StaticFindObject("/Script/Engine.SceneCapture2D"), at, {Pitch=0,Yaw=0,Roll=0})
  c = cam.CaptureComponent2D
  c.ProjectionType = 1 c.OrthoWidth = FOV c.bCaptureEveryFrame = false c.bCaptureOnMovement = false c.PrimitiveRenderMode = 2
  c:ShowOnlyComponent(m)
  for _, r in ipairs({rt, rtw}) do -- keeps the pictures from being thrown away by the engine's clean-up
    local k = player():GetWorld():SpawnActor(StaticFindObject("/Script/Engine.SceneCapture2D"), at, {Pitch=0,Yaw=0,Roll=0}).CaptureComponent2D
    k.bCaptureEveryFrame = false k.bCaptureOnMovement = false k.TextureTarget = r
  end
end)
for skin = FROM, TO do
  local who, bones, parent, kids, meta, t0 = NAMES[skin], {}, {}, {}, nil, nil
  step(function()
    t0 = os.clock()
    local mesh player().GameInstance.SkinMeshes:ForEach(function(k, v) if k:get() == skin then mesh = v:get() end end)
    m:SetSkinnedAssetAndUpdate(mesh, true)
    for i = 0, m:GetNumBones() - 1 do local n = m:GetBoneName(i) bones[i+1] = n:ToString() local p = m:GetParentBone(n):ToString() parent[bones[i+1]] = p kids[p] = kids[p] or {} table.insert(kids[p], bones[i+1]) end
    meta = {n = N, nw = NW, fov = FOV, delta = DELTA, skin = skin, parent = parent, poses = {}}
  end)
  for pi, pose in ipairs({"rest", "open"}) do
    local P = {bones = {}, views = {}}
    step(function()
      for _, n in ipairs(bones) do m:ResetBoneTransformByName(FName(n)) end
      if pose == "open" then
        for n, s in pairs({L_Shoulder = -1, R_Shoulder = 1}) do
          local t = xf(m:GetBoneTransformByName(FName(n), 1)) local a = s * math.rad(72) / 2
          local q = qmul({0, math.sin(a), 0, math.cos(a)}, t) t[1], t[2], t[3], t[4] = q[1], q[2], q[3], q[4] put(n, t)
        end
        local t = xf(m:GetBoneTransformByName(FName("Head"), 1)) t[7] = t[7] + 28 t[6] = t[6] + 6 put("Head", t)
      end
      for _, n in ipairs(bones) do P.bones[n] = xf(m:GetBoneTransformByName(FName(n), 1)) end
    end)
    wait(.12)
    for ai, ax in ipairs(AXES) do for s = 1, 2 do
      if not (ai == #AXES and s == 2) then -- straight from below shows nothing useful
        step(function()
          local x, y, z = dir(ax) if s == 2 then x, y, z = -x, -y, -z end
          local id = string.format("%s_%s_%02d%d", who, pose, ai, s)
          local e = aim(x, y, z) e.id, e.w = id, (ai % 2 == 1) and 1 or 0 P.views[#P.views+1] = e
          grab(rt, id .. ".f32") grab(rtw, id .. "_w0.f32")
          if pose == "rest" then grab(rt, id .. ".col", true) end
        end)
      end
    end end
    for _, ai in ipairs({1, 3, 5, 7, 9, 11, 13}) do local ax = AXES[ai]
      for gi, g in ipairs(GROUPS) do
        step(function() -- towards the first camera of this axis
          local x, y, z = dir(ax)
          for _, n in ipairs(bones) do put(n, P.bones[n]) end -- parents come first in the list
          for _, n in ipairs(g[2]) do local t = P.bones[n] if t then put(n, {t[1], t[2], t[3], t[4], t[5] + x*DELTA, t[6] + y*DELTA, t[7] + z*DELTA}) end end
          if not g[3] then for _, n in ipairs(g[2]) do for _, k in ipairs(kids[n] or {}) do local own = false for _, o in ipairs(g[2]) do own = own or o == k end if not own then put(k, P.bones[k]) end end end end
        end)
        wait(.035)
        step(function()
          for s = 1, 2 do if not (ai == #AXES and s == 2) then
            local x, y, z = dir(ax) if s == 2 then x, y, z = -x, -y, -z end
            aim(x, y, z) grab(rtw, string.format("%s_%s_%02d%d_w%d.f32", who, pose, ai, s, gi))
          end end
        end)
      end
    end
    step(function() meta.poses[pose] = P end)
  end
  step(function()
    meta.groups = {} for i, g in ipairs(GROUPS) do meta.groups[i] = g[1] end
    local f = io.open(OUT .. who .. ".json", "w") f:write(js(meta)) f:close()
    note(who, string.format("%.1fs", os.clock() - t0))
  end)
end
step(function() check(true, "ok") end)
