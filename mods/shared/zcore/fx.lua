-- zcore.fx: particles, marks on the ground and flashes of light.
--   fx.play(name, where, opts)    one of the game's own 119 effects (pictures: reference/fx/catalog_*.png)
--   fx.burst(where, opts)         our own particles: any shape from art/fx, any colour, solid 3D chunks, or the game's own props
--   fx.splat(where, opts)         a painted mark on the ground that stays a while: slime, soot, cracks, frost
--   fx.flash(where, opts)         a short flash of real light: shots, explosions, magic
-- `where` = {X=,Y=,Z=}, an actor, or a component.
-- WHAT IT COSTS: every flying piece is moved from Lua, 3 to 4 millionths of a second each per frame, and at most F.MAX (260) pieces fly
-- at once for the whole mod. So use `clump`: burst(p, {count = 24, clump = 6}) shows 24 pictures but moves only 4 pieces.
-- It is the way to make something look rich. `rank` = .5 says "skip me when half of the pieces are in use" (background things).
local F = {live = {}, loops = {}, presets = {}}
local A = require("zcore.assets")
local Quick = require("zcore.quick")
local UEHelpers = require("UEHelpers")
local GS = StaticFindObject("/Script/Engine.Default__GameplayStatics")
local NFL = StaticFindObject("/Script/Niagara.Default__NiagaraFunctionLibrary")
local PMC = StaticFindObject("/Script/ProceduralMeshComponent.ProceduralMeshComponent")
local SPRITE = "/Game/MasterMaterials/M_BasicParticle.M_BasicParticle" -- unlit, tinted: Shape, MainColor, MainColorMult
local GLOW = "/Game/MasterMaterials/M_AddGlow.M_AddGlow"               -- adds light: MainShape, Tint
local SOFT = "/Game/MasterMaterials/M_MYWIDGE.M_MYWIDGE"               -- soft edges, really see-through: SlateUI, TintColorAndOpacity
local MARK = "/Game/VFX/Blood/Mat/M_BloodPuddleDecal.M_BloodPuddleDecal" -- lit mark on the ground: ShapeFlipbook, BaseColor, Roughness
local IDENT = {Rotation = {X=0,Y=0,Z=0,W=1}, Translation = {X=0,Y=0,Z=0}, Scale3D = {X=1,Y=1,Z=1}}
F.art = nil       -- folder with the shape pictures; mods set it (zcore.paths does this)
F.MAX = 260       -- most of our own pieces alive at once; extra ones are skipped, never queued
F.amount = 1      -- the player's choice: 0 none, .5 fewer, 1 normal, 1.5 more particles
F.MARKS = 48      -- most marks on the ground at once; the oldest one makes room
F.LIGHTS = 4      -- most flashes at once
local abs, rnd, sin, cos, pi, min, max, sqrt, floor = math.abs, math.random, math.sin, math.cos, math.pi, math.min, math.max, math.sqrt, math.floor
local N_COLOR, N_MULT, N_SHAPE, N_MAIN, N_TINT, NONE = FName("MainColor"), FName("MainColorMult"), FName("Shape"), FName("MainShape"), FName("Tint"), FName("None")
local N_SLATE, N_SOFT, N_FROM = FName("SlateUI"), FName("TintColorAndOpacity"), FName("OpacityFromTexture")

local function place(w)
  if type(w) == "table" then return w end
  local ok, p = pcall(function() return w:K2_GetActorLocation() end)
  if not (ok and p) then p = w:K2_GetComponentLocation() end
  return {X = p.X, Y = p.Y, Z = p.Z}
end

---------------------------------------------------------------- the game's own effects
local systems
local function system(name)
  if not systems or not (systems[name] and systems[name]:IsValid()) then
    systems = {}
    for _, s in ipairs(FindAllOf("NiagaraSystem") or {}) do systems[s:GetFName():ToString()] = s end
  end
  return systems[name] or systems["NS_" .. name]
end
-- play("Explosion", where, {scale=1, seconds=nil, attach=component, bone="Head", offset={X=,Y=,Z=}, delay=, height=,
--      target={X=,Y=,Z=}}) -> component. Looping effects (auras, fire) need `seconds`, or fx.stop(handle) later.
function F.play(name, where, o)
  o = o or {}
  local s = system(name)
  if not s then error("no game effect called " .. tostring(name) .. " (see reference/niagara_systems.txt)") end
  local k = o.scale or 1
  local size, c = type(k) == "table" and k or {X = k, Y = k, Z = k}, nil
  if o.attach then
    c = NFL:SpawnSystemAttached(s, o.attach, FName(o.bone or "None"), o.offset or {X=0,Y=0,Z=0}, {Pitch=0,Yaw=0,Roll=0}, 0, not o.seconds, true, 0, false)
    if c and c:IsValid() then c:SetRelativeScale3D(size) end
  else
    c = NFL:SpawnSystemAtLocation(UEHelpers.GetPlayer(), s, place(where), o.rotation or {Pitch=0,Yaw=0,Roll=0}, size, not o.seconds, true, 0, false)
  end
  if not (c and c:IsValid()) then return nil end
  if o.delay then c:SetVariableFloat(FName("User.Delay"), o.delay) end
  if o.height then c:SetVariableFloat(FName("User.HeightAdjust"), o.height) end
  if o.target then c:SetVariableVec3(FName("User.ImpactPosition"), o.target) end
  if o.seconds then F.loops[#F.loops+1] = {c = c, left = o.seconds} end
  return c
end
-- stop(handle): existing particles fade out by themselves, then it is removed.
function F.stop(c)
  if c and c:IsValid() then c:Deactivate() F.loops[#F.loops+1] = {c = c, left = 0, done = true} end
end

---------------------------------------------------------------- our own particles
-- Every kind of piece has its own pool, and every pool its own root. Positions are written straight into the pieces, then the root
-- is nudged once, which makes the engine move all of its children in one go. Resting pieces wait far below the world, never hidden:
-- hiding and showing makes the engine build them anew.
local holder, pools, nudge
local FAR, ZERO, ONE = {X = 0, Y = 0, Z = -50000}, {X = 0, Y = 0, Z = 0}, {X = 1, Y = 1, Z = 1}
local function quads(name, list)                         -- pictures standing upright in the Y-Z plane: {x, y, z, half size, turn}
  local m = {name = name, v = {}, n = {}, uv = {}, t = {}}
  for _, q in ipairs(list) do
    local b, c, s = #m.v, cos(q[5]) * q[4], sin(q[5]) * q[4]
    for k, o in ipairs({{-1, 1}, {1, 1}, {1, -1}, {-1, -1}}) do
      m.v[b+k] = {X = q[1], Y = q[2] + o[1] * c - o[2] * s, Z = q[3] + o[1] * s + o[2] * c}
      m.n[b+k] = {X = 1, Y = 0, Z = 0}
      m.uv[b+k] = {X = (o[1] + 1) / 2, Y = (1 - o[2]) / 2}
    end
    for _, i in ipairs({0,1,2, 0,2,3, 0,2,1, 0,3,2}) do m.t[#m.t+1] = b + i end
  end
  return m
end
local quad = quads("quad", {{0, 0, 0, 50, 0}})
-- clump(n, variant): n pictures spread over a disc about 1.4 pictures wide per root of n, sizes and turns mixed
local clumps, VARIANTS = {}, 3
local function clump(n, v, wide)
  local key = n .. "_" .. v .. "_" .. wide
  if clumps[key] then return clumps[key] end
  local l, a0 = {}, rnd() * 7
  for i = 1, n do
    local a, r = a0 + i * 2.39996 + rnd() * .5, sqrt((i - .4) / n) * 62 * sqrt(n) * wide
    l[i] = {(rnd() - .5) * 60, cos(a) * r, sin(a) * r, 26 + rnd() * 26, rnd() * 6.28}
  end
  clumps[key] = quads("clump" .. key, l)
  return clumps[key]
end
F.quads = quads -- for packs that need their own flat model: fx.quads(name, {{x, y, z, half, turn}, ...}) and assets.build

local function ready()
  if holder and holder:IsValid() then return end
  holder = UEHelpers.GetWorld():SpawnActor(StaticFindObject("/Script/Engine.CameraActor"), {X=0,Y=0,Z=0}, {Pitch=0,Yaw=0,Roll=0})
  pools, nudge, F.live = {}, 0, {}
end
local SCENE, SMC = StaticFindObject("/Script/Engine.SceneComponent"), StaticFindObject("/Script/Engine.StaticMeshComponent")
local function pool_for(key)
  local p = pools[key]
  if not p then
    local root = holder:AddComponentByClass(SCENE, true, IDENT, false)
    root:K2_SetWorldLocationAndRotation(ZERO, {Pitch=0,Yaw=0,Roll=0}, false, {}, false)
    p = {root = root, n = 0, made = 0}
    pools[key] = p
  end
  return p
end
local function take(key, make)
  local p = pool_for(key)
  local e = table.remove(p)
  if e and not e.c:IsValid() then e = nil end
  if not e then
    local c, m = make()
    c:K2_AttachToComponent(p.root, NONE, 2, 2, 2, false)
    p.made = p.made + 1
    e = {c = c, m = m, pool = p}
  end
  p.n = p.n + 1
  return e
end
local function give(e)
  e.c.RelativeLocation = FAR
  local p = e.pool
  p[#p+1] = e p.n = p.n - 1 p.last = true
end

-- The game's own props as flying pieces: burst(p, {mesh = "Flamingo"}). Any full path of a StaticMesh the game has loaded works too.
local PROPS, CHUNK = "/Game/Environment/Props/", "/Game/VFX/"
F.meshes = {
  Flamingo = PROPS .. "Flamingo/Flamingo", LawnGnome = PROPS .. "LawnGnome/LawnGnome", SoccerBall = PROPS .. "ParkStuff/SoccerBall", TrafficCone = PROPS .. "TrafficCone/TrafficCone",
  Barrel1 = PROPS .. "ExplosiveBarrel/BarrelFragment1", Barrel2 = PROPS .. "ExplosiveBarrel/BarrelFragment2", Barrel3 = PROPS .. "ExplosiveBarrel/BarrelFragment3",
  Dirt1 = CHUNK .. "Eruption/EruptionChunk1", Dirt2 = CHUNK .. "Eruption/EruptionChunk2", Dirt3 = CHUNK .. "Eruption/EruptionChunk3",
  Ice1 = "/Game/Characters/Zombie/Deaths/Freeze/IceChunk1", Ice2 = "/Game/Characters/Zombie/Deaths/Freeze/IceChunk2", Ice5 = "/Game/Characters/Zombie/Deaths/Freeze/IceChunk5",
}
for i = 1, 6 do F.meshes["Chunk" .. i] = CHUNK .. "Gibs/ZombieChunk" .. i end
for i = 1, 7 do F.meshes["Large" .. i] = CHUNK .. "BodyExplosion/LargeChunk" .. i end
local function mesh_of(name)
  local p = F.meshes[name] or name
  if not p:find(".", 1, true) then p = p .. "." .. p:match("[^/]+$") end
  local m = StaticFindObject(p)
  return m and m:IsValid() and m or nil
end

local function picture(shape) return shape:find("/", 1, true) and shape or F.art .. "/" .. shape .. ".png" end
local function piece(o)                                   -- one piece of the kind that o describes, from its pool
  if o.mesh then
    local name = type(o.mesh) == "table" and o.mesh[rnd(#o.mesh)] or o.mesh
    return take("mesh " .. name, function()
      local c = holder:AddComponentByClass(SMC, true, IDENT, false)
      c:SetMobility(2) c:SetCollisionEnabled(0)
      local m = mesh_of(name)
      if m then c:SetStaticMesh(m) end                    -- a prop that is not loaded stays invisible
      c:SetCastShadow(o.shadow or false)
      return c
    end)
  elseif o.solid then
    local path = type(o.solid) == "table" and o.solid[rnd(#o.solid)] or o.solid
    local m = A.model(path)
    return take(path, function() local mat = A.material(holder, A.texture(m.png)) local c = A.build(holder, m, mat) if o.shadow == false then c:SetCastShadow(false) end return c, mat end)
  end
  local shape = type(o.shape) == "table" and o.shape[rnd(#o.shape)] or o.shape or "puff"
  local n = o.clump and o.clump > 1 and floor(o.clump) or 1
  local v = n > 1 and rnd(VARIANTS) or 0
  local e = take(shape .. (o.add and "+" or o.soft and "~" or "") .. (n > 1 and n .. "/" .. v .. "/" .. (o.wide or 1) or ""), function()
    local path = picture(shape)
    local tex = A.texture(path) or error("no particle picture " .. path)
    local m = A.material(holder, nil, o.add and GLOW or o.soft and SOFT or SPRITE)
    m:SetTextureParameterValue(o.add and N_MAIN or o.soft and N_SLATE or N_SHAPE, tex)
    if o.soft and not o.add then m:SetScalarParameterValue(N_FROM, 1) end
    local c = A.build(holder, n > 1 and clump(n, v, o.wide or 1) or quad, m)
    c:SetCastShadow(false)
    return c, m
  end)
  e.flat = true
  return e
end
local tint = {R = 1, G = 1, B = 1, A = 1}
local function dye(e, r, g, b, a, glow)                   -- only when it changed: every call costs. e.add and e.soft say which material
  if e.cr ~= r or e.cg ~= g or e.cb ~= b or e.ca ~= a or ((e.add or e.soft) and e.glow ~= glow) then
    e.cr, e.cg, e.cb, e.ca = r, g, b, a
    if e.add then local k = glow * a tint.R, tint.G, tint.B, tint.A = r * k, g * k, b * k, a e.glow = glow e.m:SetVectorParameterValue(N_TINT, tint) return end
    if e.soft then tint.R, tint.G, tint.B, tint.A = r * glow, g * glow, b * glow, a e.glow = glow e.m:SetVectorParameterValue(N_SOFT, tint) return end
    tint.R, tint.G, tint.B, tint.A = r, g, b, a
    e.m:SetVectorParameterValue(N_COLOR, tint)
  end
  if not (e.add or e.soft) and e.glow ~= glow then e.glow = glow e.m:SetScalarParameterValue(N_MULT, glow) end
end

-- burst(where, options). Everything has a sensible default; numbers may be {low, high} for a random range.
--   shape="puff"      a picture in art/fx, or solid={"folder/model", ...} for 3D chunks from modelkit, or mesh="Flamingo" (F.meshes)
--   color={r,g,b}     or colors={{..},{..}} picked at random; glow=1 brightness (3-20 glows with bloom); add=true adds light instead
--   count=12  size={20,40} (units; for solid and mesh: 1 = natural size)  life={.4,.8} (seconds)
--   clump=1           so many pictures fly together as one piece and drift apart: cheap! wide=1 how far they lie apart
--   speed={150,300}  up=1 (0 = flat ring, 1 = dome, 2 = fountain)  dir={X,Y,Z} + spread=0.3 for a jet instead
--   gravity=600  drag=1.5  spin={-180,180}  grow=0 (0 = pop in then shrink; 1 = keep growing)  bounce=0..1 (needs floor)
--   fade=false        true = becomes see-through at the end instead of shrinking (smoke, rings)   alpha=1
--   soft=true         soft edges and really see-through: smoke, fog, ghosts. (Without it a picture is cut out with a hard edge.)
--   sway=0            swings from side to side by so many units a second (leaves, snow, ghosts)
--   stay=0            lies on the floor for so many seconds more (bones, coins); needs floor
--   ground=true lie flat on the floor instead of facing the camera (rings)
--   radius=0 start this far from the centre   floor=Z to land on   every=0 seconds between particles
--   rank=1            skipped when more than this share of all pieces is in use. exact=true: count is not changed by the player's setting
function F.burst(where, o)
  if o.preset then local t = {} for k, v in pairs(F.presets[o.preset] or error("no fx preset " .. o.preset)) do t[k] = v end for k, v in pairs(o) do t[k] = v end o = t end
  if F.amount <= 0 and not o.exact then return end
  ready()
  local p, live, most = place(where), F.live, F.MAX * (o.rank or 1)
  local function r(v, d) v = v or d if type(v) == "table" then return v[1] + rnd() * (v[2] - v[1]) end return v end
  local count = (o.count or 12) / (o.clump or 1)
  if not o.exact and count > 1.5 then count = count * F.amount end
  count = max(1, floor(count + .5))
  local art = not (o.solid or o.mesh)
  for i = 1, count do
    if #live >= most then return end
    local e = piece(o)
    if art then
      local c = o.colors and o.colors[rnd(#o.colors)] or o.color or ONE
      local a = o.alpha or 1
      e.add, e.soft = o.add, o.soft
      if c == ONE then dye(e, 1, 1, 1, a, o.glow or 1) else dye(e, c[1], c[2], c[3], a, o.glow or 1) end
      e.alpha = a
    end
    local a, s = rnd() * 2 * pi, r(o.speed, {150, 300})
    local vx, vy, vz
    if o.dir then
      local k = o.spread or 0.3
      vx, vy, vz = o.dir.X + (rnd() * 2 - 1) * k, o.dir.Y + (rnd() * 2 - 1) * k, o.dir.Z + (rnd() * 2 - 1) * k
    else vx, vy, vz = cos(a), sin(a), rnd() * (o.up or 1) end
    local l = s / max(sqrt(vx*vx + vy*vy + vz*vz), 1e-3)
    local rad = o.radius or 0
    e.x, e.y, e.z = p.X + cos(a) * rad, p.Y + sin(a) * rad, p.Z + (o.lift or 0) + (rnd() - .5) * rad * .5
    e.vx, e.vy, e.vz = vx * l, vy * l, vz * l
    e.t, e.life, e.size = -(i - 1) * (o.every or 0), r(o.life, {.4, .8}), r(o.size, {20, 40}) * (art and .01 or 1)
    e.g, e.drag, e.grow, e.floor, e.bounce = o.gravity or 600, o.drag or 1.5, o.grow or 0, o.floor, o.bounce or 0
    e.a, e.w, e.b = rnd() * 360, r(o.spin, {-180, 180}), rnd() * 360
    e.lie, e.fade, e.stay, e.rest, e.sway, e.phase = o.ground, o.fade and art, o.stay, nil, o.sway, rnd() * 6
    e.skip, e.leave = nil, nil
    e.open, e.fresh, e.lazy = o.clump and o.clump > 1, true, (o.clump or o.fade) and s < 90 and i % 2 or nil
    live[#live+1] = e
  end
end
-- warm(options [, n]): get n pieces of that kind ready in advance, a few per frame, so the first burst in a fight does not stutter
local waiting = {}
function F.warm(o, n) if o.preset then local t = {} for k, v in pairs(F.presets[o.preset]) do t[k] = v end for k, v in pairs(o) do t[k] = v end o = t end waiting[#waiting+1] = {o = o, n = n or 8} end

local loc, rot, scl = {X=0,Y=0,Z=0}, {Pitch=0,Yaw=0,Roll=0}, {X=1,Y=1,Z=1}
local old_yaw, old_pitch, odd = 0, 0, 0
local function step_live(dt)
  local live = F.live
  local cm = Quick.camera()
  if not cm then return end
  local cam = cm:GetCameraRotation()
  local yaw, pitch = cam.Yaw + 180, -cam.Pitch
  local turned = math.abs(yaw - old_yaw) + math.abs(pitch - old_pitch) > .02
  if turned then old_yaw, old_pitch = yaw, pitch end
  odd = 1 - odd
  for i = #live, 1, -1 do
    local e = live[i]
    local t = e.t + dt
    e.t = t
    local k = t / e.life
    if k >= 1 then
      give(e)
      live[i] = live[#live] live[#live] = nil
    elseif t < 0 or (e.rest and t < e.rest) then       -- not started yet, or lying still
    elseif e.lazy == odd and not e.fresh then e.skip = (e.skip or 0) + dt -- slow smoke moves every other frame
    else
      local d = dt
      if e.skip then d = d + e.skip e.skip = nil end
      local s = k * 7
      if s > 1 then s = 1 end
      if e.rest then e.rest = nil
      else
        local f = 1 - e.drag * d
        if f < 0 then f = 0 end
        e.vx, e.vy, e.vz = e.vx * f, e.vy * f, e.vz * f - e.g * d
        e.x, e.y, e.z = e.x + e.vx * d, e.y + e.vy * d, e.z + e.vz * d
        if e.sway then local q = sin(t * 3 + e.phase) * e.sway * d e.y = e.y + q e.x = e.x + q * .6 end
        if e.floor and e.z < e.floor then
          e.z = e.floor e.vz = -e.vz * e.bounce e.vx, e.vy, e.w = e.vx * .6, e.vy * .6, e.w * .6
          if e.stay and e.vz < 60 then                   -- comes to rest: no more work until it is time to go
            e.life = t + e.stay + .35 e.leave = true e.rest = t + e.stay e.vx, e.vy, e.vz, e.w, e.g, e.stay = 0, 0, 0, 0, 0, nil
            k = 0 s = 1
          end
        end
        loc.X, loc.Y, loc.Z = e.x, e.y, e.z
        e.c.RelativeLocation = loc
        local w = e.w
        if w ~= 0 then e.a = e.a + w * d end
        if e.lie then if w ~= 0 or e.fresh then rot.Yaw, rot.Pitch, rot.Roll = e.a, 90, 0 e.c.RelativeRotation = rot end
        elseif e.flat then if w ~= 0 or turned or e.fresh then rot.Yaw, rot.Pitch, rot.Roll = yaw, pitch, e.a e.c.RelativeRotation = rot end
        elseif w ~= 0 or e.fresh then rot.Yaw, rot.Pitch, rot.Roll = e.b, e.a, 0 e.c.RelativeRotation = rot end
      end
      s = s * (1 + e.grow * k)
      local out = e.leave and (e.life - t) / .35 or (1 - k) * 2.2
      if out < 1 then
        if e.fade then
          local a = e.alpha * out
          if abs(a - e.ca) > .02 then dye(e, e.cr, e.cg, e.cb, a, e.glow) end
        else s = s * out end
      end
      if e.open then local q = 1 - k s = s * (1 - .7 * q * q * q) end
      s = s * e.size
      if s ~= e.s or e.fresh then e.s = s scl.X, scl.Y, scl.Z = s, s, s e.c.RelativeScale3D = scl end
      e.fresh = nil
    end
  end
end

---------------------------------------------------------------- marks on the ground
-- splat(where, {shape="splat", color={r,g,b}, size=90, life=12, alpha=1, wet=.6, turn=nil}): painted onto the ground, lit like it,
-- follows curbs. where = on the ground. wet = 0 dull (soot) .. 1 shiny (slime). Shapes: any picture in art/fx.
local marks, spare = {}, {}
local DECAL = StaticFindObject("/Script/Engine.DecalComponent")
local N_FLIP, N_BASE, N_ROUGH, N_METAL, N_ALPHA = FName("ShapeFlipbook"), FName("BaseColor"), FName("Roughness"), FName("Metallic"), FName("Param")
function F.splat(where, o)
  if F.MARKS < 1 then return end
  ready()
  o = o or {}
  local p, m = place(where), table.remove(spare)
  if not m and #marks >= F.MARKS then m = table.remove(marks, 1) end
  if m and not m.c:IsValid() then m = nil end
  if not m then
    local c = holder:AddComponentByClass(DECAL, true, IDENT, false)
    if not (c and c:IsValid()) then return end
    m = {c = c, m = A.material(holder, nil, MARK)}
    c:SetDecalMaterial(m.m)
    c.FadeScreenSize = .004
  end
  local shape = type(o.shape) == "table" and o.shape[rnd(#o.shape)] or o.shape or "splat"
  if m.shape ~= shape then m.shape = shape m.m:SetTextureParameterValue(N_FLIP, A.texture(picture(shape)) or error("no particle picture " .. shape)) end
  local c, wet = o.color or {.30, .02, .02}, o.wet or .6
  m.r, m.g, m.b, m.alpha = c[1], c[2], c[3], o.alpha or 1
  m.m:SetScalarParameterValue(N_ROUGH, .95 - wet * .75) m.m:SetScalarParameterValue(N_METAL, wet * .3)
  m.size, m.t, m.life, m.shown = (o.size or 90) / 2, 0, o.life or 12, -1
  m.at, m.turn = {X = p.X, Y = p.Y, Z = p.Z}, {Pitch = -90, Yaw = o.turn or rnd() * 360, Roll = 0}
  m.c:K2_SetWorldLocationAndRotation(m.at, m.turn, false, {}, true)
  m.c:SetVisibility(true, false)
  marks[#marks+1] = m
  return m
end
local function step_marks(dt)
  for i = #marks, 1, -1 do
    local m = marks[i]
    m.t = m.t + dt
    local left = m.life - m.t
    if left <= 0 then
      if m.c:IsValid() then m.c:SetVisibility(false, false) end
      spare[#spare+1] = m table.remove(marks, i)
    else
      local a = min(1, left / 2.5)                         -- the last two and a half seconds: fades; the first tenth: spreads
      local s = min(1, .35 + m.t * 6)
      if math.abs(a - m.shown) > .04 and m.c:IsValid() then
        m.shown = a
        tint.R, tint.G, tint.B, tint.A = m.r, m.g, m.b, m.alpha * a
        m.m:SetVectorParameterValue(N_BASE, tint)
      end
      if s ~= m.s and m.c:IsValid() then m.s = s m.c:SetRelativeScale3D({X = .25, Y = m.size * s / 256 * 1, Z = m.size * s / 256}) end
    end
  end
end

---------------------------------------------------------------- flashes of light
-- flash(where, {color={r,g,b}, power=1, reach=700, seconds=.12, up=60}): lights up the surroundings and dies away.
local lamps = {}
function F.flash(where, o)
  if F.LIGHTS < 1 then return end
  ready()
  o = o or {}
  local p, l = place(where), nil
  for _, e in ipairs(lamps) do if e.left <= 0 and e.c:IsValid() then l = e break end end
  if not l then
    if #lamps >= F.LIGHTS then                             -- the weakest one makes room, if this one is stronger
      for _, e in ipairs(lamps) do if not l or e.now < l.now then l = e end end
      if l.now > (o.power or 1) then return end
    else
      local c = holder:AddComponentByClass(StaticFindObject("/Script/Engine.PointLightComponent"), true, IDENT, false)
      if not (c and c:IsValid()) then return end
      c:SetMobility(2) c:SetCastShadows(false)
      l = {c = c} lamps[#lamps+1] = l
    end
  end
  if not l.c:IsValid() then return end
  local c = o.color or {1, .7, .35}
  l.power, l.left, l.all, l.now = o.power or 1, o.seconds or .12, o.seconds or .12, o.power or 1
  l.c:SetAttenuationRadius(o.reach or 700) l.c:SetLightColor({R = c[1], G = c[2], B = c[3], A = 1}, false)
  l.c:SetIntensity(l.power * 9000)
  l.c:K2_SetWorldLocation({X = p.X, Y = p.Y, Z = p.Z + (o.up or 60)}, false, {}, true)
  l.c:SetVisibility(true, false)
  return l
end
local function step_lamps(dt)
  for _, l in ipairs(lamps) do if l.left > 0 then
    l.left = l.left - dt
    if not l.c:IsValid() then l.left = 0
    elseif l.left <= 0 then l.now = 0 l.c:SetVisibility(false, false)
    else local k = l.left / l.all l.now = l.power * k * k l.c:SetIntensity(l.now * 9000) end
  end end
end

function F.step(dt)
  for i = #F.loops, 1, -1 do
    local e = F.loops[i]
    e.left = e.left - dt
    if not e.c:IsValid() then table.remove(F.loops, i)
    elseif e.left <= 0 and not e.done then e.c:Deactivate() e.done = true
    elseif e.left < -4 then e.c:K2_DestroyComponent(e.c) table.remove(F.loops, i) end
  end
  if not (holder and holder:IsValid()) then F.live, marks, spare, lamps = {}, {}, {}, {} if #waiting == 0 then return end ready() end
  if waiting[1] then                                       -- getting pieces ready in advance: one per frame
    local w = waiting[1]
    local e = piece(w.o)
    e.c.RelativeLocation = FAR
    w.got = w.got or {} w.got[#w.got+1] = e
    if #w.got >= w.n then for _, g in ipairs(w.got) do give(g) end table.remove(waiting, 1) end
  end
  if dt <= 0 then return end                               -- paused
  if #F.live > 0 then step_live(dt) end
  if marks[1] then step_marks(dt) end
  step_lamps(dt)
  nudge = 1 - nudge
  scl.X, scl.Y, scl.Z = 1 + nudge * 1e-6, 1, 1
  for _, p in pairs(pools) do if p.n > 0 or p.last then p.last = nil p.root:SetRelativeScale3D(scl) end end
end

function F.clear()
  for _, e in ipairs(F.loops) do if e.c:IsValid() then e.c:K2_DestroyComponent(e.c) end end
  if holder and holder:IsValid() then holder:K2_DestroyActor() end
  F.live, F.loops, holder, marks, spare, lamps, waiting = {}, {}, nil, {}, {}, {}, {}
end
-- count(): what is in use now, for tests: flying pieces, pieces made so far, marks, lights
function F.count()
  local made = 0
  for _, p in pairs(pools or {}) do made = made + p.made end
  local on = 0 for _, l in ipairs(lamps) do if l.left > 0 then on = on + 1 end end
  return {live = #F.live, made = made, marks = #marks, lights = on, loops = #F.loops}
end
-- install(): run with the shared loop (zcore.start does this).
function F.install()
  if F.installed then return end
  F.installed = true
  local B = require("zcore.bus")
  B.on("tick", F.step, "fx")
  B.on("level", function()
    F.live, F.loops, holder, pools, systems, marks, spare, lamps = {}, {}, nil, nil, nil, {}, {}, {}
    for _, w in ipairs(waiting) do w.got = nil end          -- still wanted, but the pieces made so far went with the old level
  end, "fx")
end
-- Ready-made looks: fx.burst(where, {preset="slime", count=20}). Colours come from the game's own palette.
F.presets = {
  gore    = {shape = {"drop", "puff", "splat"}, colors = {{.42,.02,.03}, {.60,.05,.05}, {.26,.01,.02}}, count = 14, size = {14, 34}, speed = {180, 460}, gravity = 1200, life = {.4, .8}},
  slime   = {shape = {"drop", "puff"}, colors = {{.24,.55,.10}, {.42,.75,.16}, {.14,.36,.07}}, count = 16, size = {14, 38}, speed = {160, 420}, gravity = 1100, life = {.45, .9}},
  dust    = {shape = {"cloud", "puff2"}, soft = true, fade = true, alpha = .65, colors = {{.38,.33,.27}, {.27,.24,.21}}, count = 10, size = {40, 80}, speed = {120, 260}, up = .3, gravity = -40, drag = 4, life = {.5, .9}, grow = .6},
  stars   = {shape = "star5", colors = {{1,.80,.15}, {1,.95,.55}}, glow = 3, count = 10, size = {18, 34}, speed = {260, 460}, gravity = 700, life = {.5, .9}},
  sparks  = {shape = "spark", colors = {{1,.65,.2}, {1,.9,.5}}, glow = 12, count = 18, size = {8, 20}, speed = {300, 700}, gravity = 900, life = {.25, .6}},
  bones   = {shape = {"bone", "skull"}, color = {.80,.74,.58}, count = 8, size = {26, 42}, speed = {220, 420}, gravity = 1100, life = {.7, 1.1}, spin = {-500, 500}},
  hearts  = {shape = "heart", colors = {{.95,.12,.18}, {1,.35,.42}}, glow = 1.5, count = 7, size = {20, 36}, speed = {60, 140}, up = 2, gravity = -120, life = {.8, 1.3}, spin = {-30, 30}},
  frost   = {shape = {"flake", "spark"}, colors = {{.55,.85,1}, {.85,.97,1}}, glow = 3, count = 14, size = {14, 30}, speed = {120, 320}, gravity = 160, life = {.6, 1.1}},
  zap     = {shape = "bolt", colors = {{.35,.75,1}, {.95,1,1}}, glow = 10, count = 8, size = {26, 50}, speed = {200, 420}, gravity = 0, drag = 4, life = {.15, .35}},
  bubbles = {shape = "bubble", colors = {{.55,.90,.35}, {.75,1,.55}}, count = 9, size = {14, 40}, speed = {20, 80}, up = 2, gravity = -160, life = {.7, 1.4}, spin = {0, 0}},
  leaves  = {shape = "leaf", colors = {{.20,.42,.10}, {.55,.35,.08}, {.36,.50,.12}}, count = 12, size = {18, 32}, speed = {120, 300}, gravity = 180, drag = 2.5, life = {.9, 1.6}, spin = {-300, 300}},
  shock   = {shape = "ring", ground = true, color = {1,.85,.5}, glow = 4, count = 1, size = 60, speed = 0, gravity = 0, life = .45, grow = 7, spin = 0},
}
return F
