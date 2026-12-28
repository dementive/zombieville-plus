-- zcore.armor: body armor worn on the player's own character, in five ranks. Every character has an exactly fitting version
-- (made by art/model_src/armor.py from precise scans), fixed to the real bones, so it moves with the body.
--   local armor = require("zcore.armor")
--   armor.wear(3)        put rank 3 on (1-5); armor.wear(nil) takes it off. Remembered between games.
--   armor.wear(3, true)  only for now, not remembered (fitting rooms, tests)
--   armor.rank           what is worn, nil without armor         armor.title(3)   "Riot Gear"
--   armor.try_on(4)      the player only looks like that, for a fitting room; nil = back to what is really worn
--   armor.hide(true)     worn but not shown: it protects all the same. Remembered. armor.hidden = is it?
--   armor.dress(actor, 1, {mesh = skeletal mesh component, skin = 16})      a set on somebody else, for example a shopkeeper
--   armor.dress(actor, 4, {at = {X=,Y=,Z=}, yaw = 0})                       a set on a dress form: at = the middle of its chest. Both return the list of parts
--   armor.undress(parts)  takes such a set away again
--   armor.block(3)       share of damage that rank 3 stops       armor.soften(d)  damage d after the armor
-- It follows character changes, missions and dying by itself. Bites, spit and explosions of zombies hurt less while it is worn;
-- packs that take health away directly should use armor.soften(damage). Only this player's own armor is shown.
local A = {rank = nil, hidden = false, live = {}, BLOCK = {.10, .20, .30, .40, .50}}
local B = require("zcore.bus")
local H = require("zcore.hooks")
local assets = require("zcore.assets")
local save = require("zcore.save")
local UEHelpers = require("UEHelpers")
local KMath = StaticFindObject("/Script/Engine.Default__KismetMathLibrary")
local KML = StaticFindObject("/Script/Engine.Default__KismetMaterialLibrary")
local GLOW = "/Game/Environment/Props/StreetLightFancy/MI_StreetLightFancy.MI_StreetLightFancy"
local LAST = 22                                            -- characters are numbered 1-22

local function root() return A.art or (require("zcore").root .. "/packs/armor/art/") end
local function me() local p = UEHelpers.GetPlayer() if p and p:IsValid() and p.CustomMesh and p.CustomMesh:IsValid() then return p end end

---------------------------------------------------------------- files
local ranks = {}
local function rank_data(n)
  local d = ranks[n]
  if d then return d end
  local f, e = loadfile(root() .. "rank" .. n .. ".lua")
  if not f then error("no armor of rank " .. n .. ": " .. tostring(e)) end
  d = f()
  for _, p in ipairs(d.parts) do for i, u in ipairs(p.uv) do p.uv[i] = {X = u[1], Y = u[2]} end end
  d.skins, d.path = {}, root() .. "rank" .. n
  ranks[n] = d
  return d
end
-- the parts of one rank in the size of one character, as models for zcore.assets
local function fitted(n, skin)
  local d = rank_data(n)
  if d.skins[skin] then return d.skins[skin], d end
  local f = assert(io.open(d.path .. ".fit", "rb"))
  local size = d.points * 9
  f:seek("set", (skin - 1) * size)
  local s = f:read(size)
  f:close()
  if not s or #s ~= size then error("armor file is damaged: " .. d.path .. ".fit") end
  local out, at, nat, unpack = {}, 1, d.points * 6 + 1, string.unpack
  for i, p in ipairs(d.parts) do
    local v, m = {}, {}
    for k = 1, p.count do
      local x, y, z = unpack("<hhh", s, at)
      local a, b, c = unpack("bbb", s, nat)
      v[k], m[k] = {X = x / 50, Y = y / 50, Z = z / 50}, {X = a / 127, Y = b / 127, Z = c / 127}
      at, nat = at + 6, nat + 3
    end
    out[i] = {name = "armor" .. n .. "_" .. skin .. "_" .. p.name, v = v, n = m, uv = p.uv, t = p.t, png = d.path .. ".png", bone = p.bone, glow = p.glow, pack = p.pack}
  end
  d.skins[skin] = out
  return out, d
end
function A.title(n) return rank_data(n).title end
function A.block(n) return n and A.BLOCK[n] or 0 end
function A.soften(d) return d * (1 - A.block(A.rank)) end

---------------------------------------------------------------- putting it on
local function rest(mesh, bone)                            -- where a bone is in the resting body, in the mesh's own space
  local b, t = FName(bone), nil
  while b:ToString() ~= "None" do
    local i = mesh:GetBoneIndex(b)
    if i < 0 then error("this character has no bone " .. bone) end
    local r = mesh:GetRefPoseTransform(i)
    t = t and KMath:ComposeTransforms(t, r) or r
    b = mesh:GetParentBone(b)
  end
  return t
end
-- takes a list of parts away. IsValid alone is not enough: the address of a dead part may belong to something else by now, but not under the same name.
function A.undress(parts) for _, e in ipairs(parts) do if e.c:IsValid() and e.c:GetFName():ToString() == e.id then e.c:K2_DestroyComponent(e.c) end end end
local function drop()
  A.undress(A.live)
  A.live, A.on = {}, nil
end
local function body_of(mesh) local b = mesh.SkinnedAsset return b and b:IsValid() and b:GetAddress() or 0 end
local ROOT = {Rotation = KMath:Conv_RotatorToQuaternion({Pitch = 0, Yaw = 90, Roll = 0}), Scale3D = {X = 1, Y = 1, Z = 1}}
local function wanted(mesh) local at = rest(mesh, "UpperChest").Translation return {Rotation = ROOT.Rotation, Translation = {X = at.X, Y = at.Y, Z = at.Z}, Scale3D = ROOT.Scale3D} end      -- the armor is modelled round this point, facing forward
-- all parts of a rank as components of an actor; place(component, part) puts them where they belong
local function parts_of(owner, n, skin, place)
  local models, d = fitted(n, skin)
  local paint, shine, out
  out = {}
  for _, m in ipairs(models) do
    local mat
    if m.glow then
      if not shine then
        shine = KML:CreateDynamicMaterialInstance(owner, StaticFindObject(GLOW), FName("None"), 0)
        shine:SetTextureParameterValue(FName("MainColor"), assets.texture(m.png))       -- glows in the color it is painted with
        shine:SetVectorParameterValue(FName("ExtraEmissiveColor"), {R = d.glow[1], G = d.glow[2], B = d.glow[3], A = 1})
        shine:SetScalarParameterValue(FName("SecondaryEmissiveBoost"), A.glow_power or .8)
      end
      mat = shine
    else
      paint = paint or assets.material(owner, assets.texture(m.png))
      mat = paint
    end
    local c = assets.build(owner, m, mat)
    place(c, m)
    out[#out+1] = {c = c, id = c:GetFName():ToString(), bone = m.bone, pack = m.pack, seen = true, model = m}
  end
  return out, paint
end
local function hang(mesh)                                  -- on the bones of a character
  local want, bones = wanted(mesh), {}
  return function(c, m)
    bones[m.bone] = bones[m.bone] or KMath:MakeRelativeTransform(want, rest(mesh, m.bone))
    c:K2_AttachToComponent(mesh, FName(m.bone), 2, 2, 2, false)
    c:K2_SetRelativeTransform(bones[m.bone], false, {}, false)
  end
end
function A.dress(owner, n, o)
  if o.mesh then return (parts_of(owner, n, o.skin, hang(o.mesh))) end
  local t = {Rotation = KMath:Conv_RotatorToQuaternion({Pitch = 0, Yaw = o.yaw or 0, Roll = 0}), Translation = {X = o.at.X, Y = o.at.Y, Z = o.at.Z}, Scale3D = {X = 1, Y = 1, Z = 1}}
  return (parts_of(owner, n, o.skin or 1, function(c) c:K2_SetWorldTransform(t, false, {}, true) end))
end
local function build(p, skin, rank)
  drop()
  A.fall = nil
  local mesh = p.CustomMesh
  A.live, A.paint = parts_of(p, rank, skin, hang(mesh))
  A.on = {player = p:GetAddress(), mesh = mesh:GetAddress(), body = body_of(mesh), skin = skin, rank = rank, want = wanted(mesh)}
end

-- some weapons put a tank on the player's back: then what sticks out of the back plate makes room for it
local function tank(p)
  local l = p.EquippedWeapons
  for i = 1, #l do
    local w = l[i]
    if w and w:IsValid() then local b = w.BackMesh if b and b:IsValid() and b:IsVisible() and not b.bHiddenInGame and not w.bHidden then return true end end
  end
  return false
end
local function show(p)
  local mesh = p.CustomMesh
  local body = mesh.bVisible and not mesh.bHiddenInGame and not p.IsAGhost       -- on a dead body it stays: that lies there in plain sight
  local back = body and tank(p)
  for _, e in ipairs(A.live) do
    local on = body and not back
    if on ~= e.seen and e.c:IsValid() then e.seen = on e.c:SetVisibility(on, false) end
  end
  A.shown, A.tank = body, back
end
function A.shown_rank() return A.fitting or not A.hidden and A.rank or nil end
function A.refresh()
  local p, rank = me(), A.shown_rank()
  if not (rank and p) then if #A.live > 0 then drop() end return false end
  local skin = p.SkinEnum
  if skin < 1 or skin > LAST then drop() return false end
  local o = A.on
  if not (o and o.player == p:GetAddress() and o.mesh == p.CustomMesh:GetAddress() and o.body == body_of(p.CustomMesh) and o.skin == skin and o.rank == rank and A.live[1].c:IsValid()) then build(p, skin, rank) end
  show(p)
  return true
end
-- Dying throws the head far back, right to where the big thing on the back is. So the whole rig comes off, turns over in the air and lands
-- behind the body with its face up. A new life starts with a complete armor again.
local function come_off(p)
  local r, back, mid, n = p:K2_GetActorRotation(), {}, {X = 0, Y = 0, Z = 0}, 0
  for _, e in ipairs(A.live) do if e.c:IsValid() then table.insert(back, e.pack and 1 or #back + 1, e) end end      -- all of it: the shoulder pieces stand on the back piece
  A.fall = {over = true}
  if #back == 0 then return end
  for _, v in ipairs(back[1].model.v) do mid.X, mid.Y, mid.Z, n = mid.X + v.X, mid.Y + v.Y, mid.Z + v.Z, n + 1 end
  local T = back[1].c:K2_GetComponentToWorld()
  local at = KMath:TransformLocation(T, {X = mid.X / n, Y = mid.Y / n, Z = mid.Z / n})
  local me_, turn = p:K2_GetActorLocation(), KMath:TransformRotation(T, {Pitch = 0, Yaw = 0, Roll = 0})
  local dx, dy = at.X - me_.X, at.Y - me_.Y              -- away from the body, whichever way it leans
  local l = math.sqrt(dx * dx + dy * dy)
  if l < 5 then local a = math.rad(r.Yaw + 180) dx, dy, l = math.cos(a), math.sin(a), 1 end
  dx, dy = dx / l, dy / l
  local floor = me_.Z - p.CapsuleComponent:GetScaledCapsuleHalfHeight()
  local ok, D = pcall(require, "zcore.danger")
  if ok then floor = D.ground({X = at.X + dx * A.THROW, Y = at.Y + dy * A.THROW, Z = me_.Z}) or floor end
  local up, rest_at = 330, floor + 9
  local time = (up + math.sqrt(up * up + 2 * 980 * math.max(at.Z - rest_at, 0))) / 980
  local base = KMath:TransformLocation(T, {X = 0, Y = 0, Z = 0})
  A.fall = {t = 0, parts = back, at = at, dx = dx, dy = dy, up = up, z = rest_at, time = time, rot = {Pitch = turn.Pitch, Yaw = turn.Yaw, Roll = turn.Roll},
    arm = {X = base.X - at.X, Y = base.Y - at.Y, Z = base.Z - at.Z}, axis = {X = dy, Y = -dx, Z = 0}}
  -- how high it lies: the shoulder pieces rest on the ground (their feet and the mount may sink in a little)
  local last, m, low = KMath:ComposeRotators(A.fall.rot, KMath:RotatorFromAxisAndAngle(A.fall.axis, A.TURN)), {X = mid.X / n, Y = mid.Y / n, Z = mid.Z / n}, {}
  local ax, ay, az = KMath:GreaterGreater_VectorRotator({X = 1, Y = 0, Z = 0}, last).Z, KMath:GreaterGreater_VectorRotator({X = 0, Y = 1, Z = 0}, last).Z, KMath:GreaterGreater_VectorRotator({X = 0, Y = 0, Z = 1}, last).Z
  for _, e in ipairs(back) do if not e.pack then for i = 1, #e.model.v, 3 do local v = e.model.v[i] low[#low + 1] = (v.X - m.X) * ax + (v.Y - m.Y) * ay + (v.Z - m.Z) * az end end end
  if #low > 0 then table.sort(low) A.fall.z = math.max(rest_at, floor - low[math.max(1, math.floor(#low * .1))]) end
  for _, e in ipairs(back) do e.c:K2_DetachFromComponent(1, 1, 1, false) end
end
local function falling(dt)
  local f = A.fall
  f.t = f.t + dt
  local s = math.min(f.t / f.time, 1)
  local z = s < 1 and f.at.Z + f.up * f.t - 490 * f.t * f.t or f.z
  local after = f.t - f.time                               -- one small hop at the end
  if after > 0 then z = f.z + math.max(0, 90 * after - 490 * after * after) end
  local turn = KMath:RotatorFromAxisAndAngle(f.axis, A.TURN * s)
  local arm = KMath:GreaterGreater_VectorRotator(f.arm, turn)
  local rot = KMath:ComposeRotators(f.rot, turn)
  local at = {X = f.at.X + f.dx * A.THROW * s + arm.X, Y = f.at.Y + f.dy * A.THROW * s + arm.Y, Z = z + arm.Z}
  for _, e in ipairs(f.parts) do if e.c:IsValid() then e.c:K2_SetWorldLocationAndRotation(at, rot, false, {}, false) end end
  if after > .25 then f.over = true end
end
A.THROW, A.TURN = 120, 430                                               -- degrees: once around, and then flat on the ground
-- for tests: how far the worst part hangs from where it belongs on the character of this moment, in game units
function A.error()
  local p, worst = me(), 0
  if not (p and A.on) then return nil end
  local want = wanted(p.CustomMesh)
  for _, e in ipairs(A.live) do
    local a, b = KMath:MakeRelativeTransform(want, rest(p.CustomMesh, e.bone)).Translation, e.c.RelativeLocation
    worst = math.max(worst, math.abs(a.X - b.X), math.abs(a.Y - b.Y), math.abs(a.Z - b.Z))
  end
  return worst
end
function A.wear(n, for_now)
  assert(n == nil or A.BLOCK[n], "armor.wear(1-5 or nil)")
  A.rank = n
  if not for_now then save.get("armor", {rank = 0}).rank = n or 0 save.soon() end
  if B.ready ~= false then A.refresh() end
end

function A.try_on(n)
  assert(n == nil or A.BLOCK[n], "armor.try_on(1-5 or nil)")
  A.fitting = n
  if B.ready ~= false then A.refresh() end
end
function A.hide(on)
  A.hidden = on and true or false
  save.get("armor", {hidden = false}).hidden = A.hidden
  save.soon()
  if B.ready ~= false then A.refresh() end
end

---------------------------------------------------------------- the loop, damage, cleaning up
local t = 0
B.on("tick", function(dt)
  if not A.rank and not A.fitting and #A.live == 0 then return end
  if A.on then
    local p = me()
    if p and p.IsDead then
      if not A.fall and A.on.player == p:GetAddress() then come_off(p) end
      if A.fall and not A.fall.over then falling(dt) end
    elseif p and A.fall then A.on = nil end                -- alive again: everything new
  end
  t = t + dt
  if t < .1 then return end
  t = 0
  A.refresh()
end, "armor")
B.on("level", function()
  local p = me()
  if p and A.on and A.on.player == p:GetAddress() then drop() end      -- the same player still: what is worn must not stay behind
  A.live, A.on, A.fall, A.fitting = {}, nil, nil, nil       -- a new player: the old level took everything with it
  if A.rank == nil then local r = save.get("armor", {rank = 0}).rank if A.BLOCK[r] then A.rank = r end end
  A.hidden = save.get("armor", {hidden = false}).hidden == true
end, "armor")
B.on("stop", function() A.fitting = nil drop() end, "armor")
local function hurt(near)
  return function(self, damage)
    if not A.rank then return end
    local p, z = me(), self:get()
    if not p or p.IsDead or not (z and z:IsValid()) then return end
    if near then if not B.alone() then return end          -- with two players nobody can say who stood in it
    else local v = z.CurrentTarget if not (v and v:IsValid() and v:GetAddress() == p:GetAddress()) then return end end
    local d = damage:get()
    if d > 0 then damage:set(A.soften(d)) end
  end
end
local Z = "/Script/Exodus.ZombieCharacter:Multicast_"
H.on(Z .. "DamageMyTarget", hurt(false))
H.on(Z .. "SpitExplosion", hurt(true))
H.on(Z .. "SelfDestructDamage", hurt(true))
return A
