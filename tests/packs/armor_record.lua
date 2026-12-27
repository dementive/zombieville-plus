-- Record how the player moves with every weapon (each frame), and the shape of every weapon.  --mode hidden --start mission --timeout 900
-- Make the folder reports/armor_raw first. Once for a boy (1) and once for a girl (9): their skeletons differ.
-- Afterwards: sh tools/bl.sh bodykit poses <folder>. Changing weapons only works with SR_SpawnWeaponBP; SetWeaponEnum shows nothing.
local SKIN, TAG, SHAPES = 1, "boy", true
local OUT = ZMOD .. "/reports/armor_raw/"
local BONES = {"MainRoot","Root","Hips","chest","UpperChest","L_Clav","R_Clav","L_Shoulder","R_Shoulder","L_Elbow","R_Elbow","L_Wrist","R_Wrist","L_Grip","R_Grip","Head","L_Hip","R_Hip","L_Knee","R_Knee","L_Foot","R_Foot"}
local krl = StaticFindObject("/Script/Engine.Default__KismetRenderingLibrary")
local KMath = StaticFindObject("/Script/Engine.Default__KismetMathLibrary")
local m, cur, tag, cam, c, rt
local rec, out, weapons = 0, {}, {}
local N, WIDE = 150, 230
local function xf(t) local q, p, s = t.Rotation, t.Translation, t.Scale3D return {q.X, q.Y, q.Z, q.W, p.X, p.Y, p.Z, s.X} end
local function js(v) local t = type(v) if t == "table" then local o = {} if #v > 0 then for i, x in ipairs(v) do o[i] = js(x) end return "[" .. table.concat(o, ",") .. "]" end for k, x in pairs(v) do o[#o+1] = string.format("%q:", k) .. js(x) end return "{" .. table.concat(o, ",") .. "}" end if t == "boolean" then return tostring(v) end return t == "string" and string.format("%q", v) or string.format("%.7g", v) end
local PARTS = {"RHandMesh", "LHandMesh", "BackMesh"}
local function snap(what)
  local r = {what = what, w = cur and cur.i or 0, b = {}, p = {}}
  for i, n in ipairs(BONES) do local t = m:GetSocketTransform(FName(n), 2) local q, p = t.Rotation, t.Translation
    r.b[i] = {q.X, q.Y, q.Z, q.W, p.X, p.Y, p.Z} end
  if cur and cur.z:IsValid() then
    local base = m:K2_GetComponentToWorld()
    for _, k in ipairs(PARTS) do local x = cur.z[k] if x:IsValid() and cur.has[k] then r.p[k] = xf(KMath:MakeRelativeTransform(x:K2_GetComponentToWorld(), base)) end end
  end
  out[#out+1] = js(r) rec = rec + 1
end
bus = nil
step(function()
  zc_load({}) zc_quiet(true) player():SetSkinEnum(SKIN)
  rt = krl:CreateRenderTarget2D(player(), N, N, 6, {R=0,G=0,B=0,A=1}, false, false)
  cam = player():GetWorld():SpawnActor(StaticFindObject("/Script/Engine.SceneCapture2D"), {X=0,Y=0,Z=0}, {Pitch=0,Yaw=0,Roll=0})
  c = cam.CaptureComponent2D c.ProjectionType = 1 c.OrthoWidth = WIDE c.CaptureSource = 4 c.TextureTarget = rt
  c.bCaptureEveryFrame = false c.bCaptureOnMovement = false c.PrimitiveRenderMode = 2
  zcore.bus.on("tick", function() if tag and m and m:IsValid() then snap(tag) end end)
end)
wait(.6)
step(function() m = player().CustomMesh note("girl", player().UsingGirlSkeleton) end)
local function shape(k, x)
  local o = x:K2_GetComponentToWorld() local b = {} local mid = o.Translation
  local oo, ee, rr = {}, {}, {}
  StaticFindObject("/Script/Engine.Default__KismetSystemLibrary"):GetComponentBounds(x, oo, ee, rr)
  if type(oo.X) == "number" and (oo.X ~= 0 or oo.Y ~= 0) then mid = oo end
  local e = {part = k, at = xf(o), views = {}, n = N, wide = WIDE}
  c:ClearShowOnlyComponents() c:ShowOnlyComponent(x)
  for vi, v in ipairs({{0,0},{0,90},{0,180},{0,270},{88,0},{-88,0},{45,45},{45,225},{-45,135},{-45,315}}) do
    local p, y = math.rad(v[1]), math.rad(v[2])
    local from = {X = mid.X + 130*math.cos(p)*math.cos(y), Y = mid.Y + 130*math.cos(p)*math.sin(y), Z = mid.Z + 130*math.sin(p)}
    local rot = KMath:FindLookAtRotation(from, mid)
    cam:K2_SetActorLocationAndRotation(from, rot, false, {}, true)
    c:CaptureScene()
    local px, buf = {}, {} krl:ReadRenderTargetRaw(player(), rt, px, false)
    for j = 1, #px do buf[j] = string.pack("<f", px[j]:get().R) end
    local id = string.format("w%02d_%s_%d.f32", cur.i, k, vi)
    local f = io.open(OUT .. id, "wb") f:write(table.concat(buf)) f:close()
    local vv = {id = id, p = {from.X, from.Y, from.Z}}
    for kk, fn in pairs({f="GetForwardVector", r="GetRightVector", u="GetUpVector"}) do local w = KMath[fn](KMath, rot) vv[kk] = {w.X, w.Y, w.Z} end
    e.views[vi] = vv
  end
  return e
end
local function roll(what, s) step(function() tag = what end) wait(s) step(function() tag = nil end) end
for w = 1, 39 do
  local ok = false
  step(function() cur = nil player():SR_SpawnWeaponBP(w, 1, 0, 90, 90, 0) end) wait(.25)
  step(function() pcall(function() player():SR_ReadyWeapon(1) local z = player().EquippedWeapons[2] if z:IsValid() then z.CurrentAmmo = 90 cur = {i = w, z = z, has = {}} end end) end) wait(.35)
  step(function()
    ok = cur ~= nil and cur.z.MyEnum == w note("w" .. w, cur and (cur.z.DisplayName:ToString() .. " enum " .. cur.z.MyEnum .. " set " .. cur.z.AnimSet) or "none") if not ok then cur = nil return end
    local info = {i = w, name = cur.z.DisplayName:ToString(), set = cur.z.AnimSet, parts = {}}
    for _, k in ipairs(PARTS) do local x = cur.z[k] if x:IsValid() then
      local sm = x.SkeletalMesh
      local has = sm:IsValid() cur.has[k] = has
      info.parts[k] = {mesh = has and sm:GetFName():ToString() or "none", visible = x:IsVisible(), socket = x:GetAttachSocketName():ToString(), hidden = cur.z.bHidden}
    end end
    -- other slots: is anything shown on the back?
    info.others = {}
    player().EquippedWeapons:ForEach(function(i, z) z = z:get() if z:IsValid() and i ~= 2 then for _, k in ipairs(PARTS) do local x = z[k] if x:IsValid() and x.SkeletalMesh:IsValid() and x:IsVisible() and not z.bHidden then info.others[#info.others+1] = i .. k .. x.SkeletalMesh:GetFName():ToString() end end end end)
    weapons[#weapons+1] = info cur.info = info
    snap("idle")
  end)
  if SHAPES then for _, k in ipairs(PARTS) do step(function() if ok and cur.has[k] then cur.info.shape = cur.info.shape or {} table.insert(cur.info.shape, shape(k, cur.z[k])) end end) wait(.05) end end
  step(function() if ok then player():SR_FireWeapon(1, {Pitch=0,Yaw=0,Roll=0}) end end) roll("fire", .3)
  step(function() run_about(true, 1.7, 1) end) roll("run", 1.8) step(function() run_about(false) end) wait(.1)
  step(function() if ok then player():SR_BeginMelee(1) end end) roll("swing", .5)
  step(function() if ok then pcall(function() player():PlayReloadAnim() end) end end) roll("reload", .6)
end
step(function() player():PlayHitReact() end) roll("hit", .4)
step(function() zcore.bus.on("tick", function() if tag == "sprint" then player():AddMovementInput({X=1,Y=0,Z=0}, 0, false) end end) tag = "sprint" end)
press({"LeftShift","W"}, 1.0) press({"LeftShift","D"}, 1.0) press({"LeftShift","S"}, 1.0)
step(function() tag = nil god(false) player():SR_Die() end) roll("die", 2.5)
step(function()
  local f = io.open(OUT .. "poses_" .. TAG .. ".json", "w") f:write('{"bones":' .. js(BONES) .. ',"weapons":' .. js(weapons) .. ',"poses":[' .. table.concat(out, ",\n") .. "]}") f:close()
  note("poses", rec) check(rec > 500, "enough poses", rec) check(#weapons >= 35, "really different weapons", #weapons)
end)
