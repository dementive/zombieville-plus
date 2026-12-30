-- zcore.gear: things that live in the world next to the zombies: props that move, puppets of our own, and taking hold of zombies.
-- Made for the black market's gadgets and pets, good for anything a player builds, throws or takes along. local gear = zcore.gear
--
-- PROPS     local p = gear.prop("folder/model", {at=, yaw=, scale=1, glow={r,g,b}, power=1.6})     a model from modelkit; glow = it shines
--             every frame just write p.x p.y p.z p.yaw p.pitch p.roll and p.s (or p.sx p.sy p.sz); p.remove() when done
--             picture = "file.png": unlit and see-through, painted with that picture (bubbles, ghosts, light), tint = {r,g,b,a} colours it
--             p.look("DamageFlash", 1)   numbers of its material       p.ok()   still there?
-- PUPPETS   local h = gear.puppet("folder/creature", {at=, yaw=, scale=1})     a creature from creaturekit that is NOT a zombie
--             h.x h.y h.z h.yaw as above     h.loop = "walk" what it does all the time     h.play("attack") something once
--             h.rate = 1.2 (faster)          h.speed = units a second (its legs then match the ground)      h.remove()
-- ZOMBIES   gear.crowd()                every living zombie -> list of e. e.z = the game's zombie, e.x e.y e.h (height) = where it is now,
--                                       e.rec = its record when it is one of ours, e.boss = big and heavy. e stays the same table.
--           gear.near(at, radius)       those inside, nearest first, e.d = how far
--           gear.unit()                 the health of an ordinary zombie at this threat level: count damage in this, then it always fits
--           gear.hurt(e, damage, {style="normal", push={X=,Y=,Z=}})  -> true when that killed it. Real damage: it adds up with bullets.
--           gear.push(e, from, speed, {up=0, secs=.45, spin=0})      shoves it away from a point (or {X=,Y=} as a direction with dir=true);
--                                       up lifts it off its feet: it flies, tumbles and lands. Bosses only feel a quarter of it.
--           gear.hold(e, secs, function(e, h, dt) end)   it does what you say: set h.vx h.vy (speed), h.yaw, h.lift, h.roll, h.pitch. It cannot
--                                       bite meanwhile, and gets everything back afterwards. -> false for bosses. gear.free(e) ends it early.
--           gear.debuff(list of e, "freeze" | "shock" | "burn", secs, power)     the game's own, with its own looks
-- PLACES    gear.me() -> my position, yaw I am looking at      gear.ground(x, y, z) -> height of the floor or nil
--           gear.wall(at, yaw, distance) -> free distance, normal x, normal y (nil when nothing is in the way). Zombies are not walls.
-- SOUND     gear.sound("Money/Money_Small_Meta", at, volume, pitch)      local s = gear.loop(name, at, volume, pitch)   s.stop()
-- Only the host of a game may change zombies: gear.host() says whether that is us.
local G = {props = {}, puppets = {}, held = {}}
local A, B, C, Z = require("zcore.assets"), require("zcore.bus"), require("zcore.creatures"), require("zcore.zombies")
local UEHelpers = require("UEHelpers")
local GS = StaticFindObject("/Script/Engine.Default__GameplayStatics")
local KSL = StaticFindObject("/Script/Engine.Default__KismetSystemLibrary")
local KML = StaticFindObject("/Script/Engine.Default__KismetMaterialLibrary")
local SCENE = StaticFindObject("/Script/Engine.SceneComponent")
local IDENT = {Rotation = {X=0,Y=0,Z=0,W=1}, Translation = {X=0,Y=0,Z=0}, Scale3D = {X=1,Y=1,Z=1}}
local GLOW = "/Game/Environment/Props/StreetLightFancy/MI_StreetLightFancy.MI_StreetLightFancy"
local NONE, FLASH = FName("None"), FName("DamageFlash")
local floor, sqrt, asin, atan, sin, cos, min, max, abs = math.floor, math.sqrt, math.asin, math.atan, math.sin, math.cos, math.min, math.max, math.abs
local DEG, RAD = 180 / math.pi, math.pi / 180
local loc, rot, scl = {X=0,Y=0,Z=0}, {Pitch=0,Yaw=0,Roll=0}, {X=1,Y=1,Z=1}

function G.host() return UEHelpers.GetGameModeBase():IsValid() end
function G.me()
  local p = UEHelpers.GetPlayer()
  if not p:IsValid() then return nil end
  local l = p:K2_GetActorLocation()
  local r = p:K2_GetActorRotation()
  return {X = l.X, Y = l.Y, Z = l.Z}, r.Yaw, p
end

---------------------------------------------------------------- one actor carries everything
local holder, root, spare, nudge = nil, nil, {}, 0
local function ready()
  if holder and holder:IsValid() then return end
  holder = UEHelpers.GetWorld():SpawnActor(StaticFindObject("/Script/Engine.CameraActor"), {X=0,Y=0,Z=0}, {Pitch=0,Yaw=0,Roll=0})
  root = holder:AddComponentByClass(SCENE, true, IDENT, false)
  root:K2_SetWorldLocationAndRotation({X=0,Y=0,Z=0}, {Pitch=0,Yaw=0,Roll=0}, false, {}, false)
  spare, G.props, G.puppets = {}, {}, {}
end
local function shining(c, power)
  local m = KML:CreateDynamicMaterialInstance(holder, StaticFindObject(GLOW), NONE, 0)
  m:SetTextureParameterValue(FName("MainColor"), A.texture(A.white or (require("zcore").root .. "/art/map/white.png")))
  m:SetVectorParameterValue(FName("ExtraEmissiveColor"), {R = c[1], G = c[2], B = c[3], A = 1})
  m:SetScalarParameterValue(FName("SecondaryEmissiveBoost"), power or 1.6)
  return m
end
local function glassy(path, t)                              -- soft and see-through where the picture is
  local m = A.material(holder, nil, "/Game/MasterMaterials/M_MYWIDGE.M_MYWIDGE")
  m:SetTextureParameterValue(FName("SlateUI"), A.texture(path) or error("no picture " .. path))
  m:SetScalarParameterValue(FName("OpacityFromTexture"), 1)
  m:SetVectorParameterValue(FName("TintColorAndOpacity"), {R = t and t[1] or 1, G = t and t[2] or 1, B = t and t[3] or 1, A = t and t[4] or 1})
  return m
end
function G.prop(path, o)
  o = o or {}
  ready()
  local own = type(path) == "table" and path                -- a model made in Lua: {name=, v=, n=, uv=, t=} like zcore.fx.quads
  local key = (own and own.name or path) .. (o.picture and "~" .. o.picture or "") .. (o.glow and "*" or "") .. (o.shadow == false and "-" or "")
  local p = spare[key] and table.remove(spare[key])
  if not (p and p.c:IsValid()) then
    local model = own or A.model(path)
    local m = o.picture and glassy(o.picture, o.tint) or o.glow and shining(o.glow, o.power) or A.material(holder, A.texture(model.png))
    p = {c = A.build(holder, model, m), m = m, key = key}
    if o.glow or o.shadow == false then p.c:SetCastShadow(false) end
    p.c:K2_AttachToComponent(root, NONE, 2, 2, 2, false)
    function p.ok() return not p.gone and p.c:IsValid() end
    function p.look(name, v) if p.c:IsValid() then p.m:SetScalarParameterValue(FName(name), v) end end
    function p.tint(c, power) if p.c:IsValid() then p.m:SetVectorParameterValue(FName("ExtraEmissiveColor"), {R = c[1], G = c[2], B = c[3], A = 1}) if power then p.m:SetScalarParameterValue(FName("SecondaryEmissiveBoost"), power) end end end
    function p.remove() p.gone = true end
  elseif o.glow then p.tint(o.glow, o.power or 1.6)
  elseif o.picture then local t = o.tint or {1, 1, 1, 1} p.m:SetVectorParameterValue(FName("TintColorAndOpacity"), {R = t[1], G = t[2], B = t[3], A = t[4] or 1}) end
  local at = o.at or {X = 0, Y = 0, Z = 0}
  p.gone, p.x, p.y, p.z, p.yaw, p.pitch, p.roll, p.s, p.sx, p.sy, p.sz = nil, at.X, at.Y, at.Z, o.yaw or 0, o.pitch or 0, o.roll or 0, o.scale or 1, nil, nil, nil
  G.props[#G.props+1] = p
  return p
end
local function step_props()
  local n = #G.props
  if n == 0 then return end
  if not (holder and holder:IsValid()) then G.props = {} return end
  for i = n, 1, -1 do
    local p = G.props[i]
    if p.gone then
      loc.X, loc.Y, loc.Z = 0, 0, -40000
      p.c.RelativeLocation = loc
      local l = spare[p.key] or {} spare[p.key] = l l[#l+1] = p
      G.props[i] = G.props[#G.props] G.props[#G.props] = nil
    else
      loc.X, loc.Y, loc.Z = p.x, p.y, p.z
      rot.Pitch, rot.Yaw, rot.Roll = p.pitch, p.yaw, p.roll
      scl.X, scl.Y, scl.Z = p.sx or p.s, p.sy or p.s, p.sz or p.s
      local c = p.c
      c.RelativeLocation = loc c.RelativeRotation = rot c.RelativeScale3D = scl
    end
  end
  nudge = 1 - nudge
  scl.X, scl.Y, scl.Z = 1 + nudge * 1e-6, 1, 1
  root:SetRelativeScale3D(scl)
end

---------------------------------------------------------------- puppets
local BLEND = .15
local function sample(d, a, phase, out)
  local x = phase * (a.loop and a.n or a.n - 1)
  local i = floor(x)
  local f, k0, k1 = x - i, i, i + 1
  if a.loop then k0, k1 = i % a.n, (i + 1) % a.n else k0, k1 = min(i, a.n - 1), min(i + 1, a.n - 1) end
  local w = #d.parts * 10
  local p, q, src = (a.first + k0) * w, (a.first + k1) * w, d.pose
  for o = 0, w - 10, 10 do
    local s = src[p+o+4]*src[q+o+4] + src[p+o+5]*src[q+o+5] + src[p+o+6]*src[q+o+6] + src[p+o+7]*src[q+o+7] < 0 and -1 or 1
    for c = 1, 10 do local u, v = src[p+o+c], src[q+o+c] if c > 3 and c < 8 then v = v * s end out[o+c] = u + (v - u) * f end
  end
end
local function mix(from, to, t)
  t = t * t * (3 - 2 * t)
  for o = 0, #to - 10, 10 do
    local s = from[o+4]*to[o+4] + from[o+5]*to[o+5] + from[o+6]*to[o+6] + from[o+7]*to[o+7] < 0 and -1 or 1
    for c = 1, 10 do local u, v = from[o+c], to[o+c] if c > 3 and c < 8 then v = v * s end to[o+c] = u + (v - u) * t end
  end
end
function G.puppet(path, o)
  o = o or {}
  ready()
  local d = A.creature(path)
  local at = o.at or {X = 0, Y = 0, Z = 0}
  local h = {d = d, parts = {}, now = {}, phase = o.phase or 0, x = at.X, y = at.Y, z = at.Z, yaw = o.yaw or 0, pitch = 0, roll = 0, s = o.scale or 1, loop = o.loop or "idle", rate = 1, nudge = 0}
  h.root = holder:AddComponentByClass(SCENE, true, IDENT, false)
  h.mat = A.material(holder, A.texture(d.png))
  for i, p in ipairs(d.parts) do
    local c = A.build(holder, p, h.mat)
    c:K2_AttachToComponent(h.root, NONE, 2, 2, 2, false)
    h.parts[i] = c
  end
  for i = 1, #d.parts * 10 do h.now[i] = d.pose[i] end
  function h.play(name) if d.anims[name] then h.once, h.again = name, true return true end return false end
  function h.busy() return h.once ~= nil end
  function h.look(name, v) if h.root:IsValid() then h.mat:SetScalarParameterValue(FName(name), v) end end
  function h.ok() return not h.gone and h.root:IsValid() end
  function h.remove()
    if h.gone then return end
    h.gone = true
    for _, c in ipairs(h.parts) do if c:IsValid() then c:K2_DestroyComponent(c) end end
    if h.root:IsValid() then h.root:K2_DestroyComponent(h.root) end
  end
  G.puppets[#G.puppets+1] = h
  return h
end
local function show(h)
  local s, last = h.now, h.last or {}
  for i, c in ipairs(h.parts) do
    local o = (i - 1) * 10
    loc.X, loc.Y, loc.Z = s[o+1], s[o+2], s[o+3]
    c.RelativeLocation = loc
    local x, y, z, w = s[o+4], s[o+5], s[o+6], s[o+7]
    local l = 1 / sqrt(x*x + y*y + z*z + w*w)
    x, y, z, w = x*l, y*l, z*l, w*l
    rot.Yaw = atan(2 * (w*z + x*y), 1 - 2 * (y*y + z*z)) * DEG
    rot.Pitch = asin(max(-1, min(1, 2 * (z*x - w*y)))) * DEG
    rot.Roll = atan(-2 * (w*x + y*z), 1 - 2 * (x*x + y*y)) * DEG
    c.RelativeRotation = rot
    if s[o+8] ~= last[o+8] or s[o+9] ~= last[o+9] or s[o+10] ~= last[o+10] then
      last[o+8], last[o+9], last[o+10] = s[o+8], s[o+9], s[o+10]
      scl.X, scl.Y, scl.Z = s[o+8], s[o+9], s[o+10]
      c.RelativeScale3D = scl
    end
  end
  h.last, h.nudge = last, 1 - h.nudge
  loc.X, loc.Y, loc.Z = h.x, h.y, h.z
  h.root.RelativeLocation = loc
  rot.Pitch, rot.Yaw, rot.Roll = h.pitch, h.yaw, h.roll
  h.root.RelativeRotation = rot
  scl.X, scl.Y, scl.Z = h.s + h.nudge * 1e-6, h.s, h.s * (h.tall or 1)
  h.root:SetRelativeScale3D(scl)
end
local function step_puppets(dt)
  for i = #G.puppets, 1, -1 do
    local h = G.puppets[i]
    if not h.ok() then table.remove(G.puppets, i)
    else
      local want = h.once or h.loop
      if want ~= h.anim or h.again then
        if h.anim then h.from = h.from or {} for k = 1, #h.now do h.from[k] = h.now[k] end h.blend = 0 end
        h.phase = h.anim and not (want == h.loop and h.d.anims[want].loop and want ~= "idle") and 0 or h.phase
        h.anim, h.again = want, nil
      end
      local a = h.d.anims[h.anim]
      local rate = h.rate / a.secs
      if h.anim == "walk" and h.speed and h.d.stride > 0 then rate = min(max(h.speed, 25) / (h.d.stride * h.s), 3.4 / a.secs) end
      h.phase = h.phase + dt * rate
      if a.loop then h.phase = h.phase % 1 elseif h.phase >= 1 then h.phase = 1 h.once = nil end
      sample(h.d, a, h.phase, h.now)
      if h.blend then h.blend = h.blend + dt / BLEND if h.blend >= 1 then h.blend = nil else mix(h.from, h.now, h.blend) end end
      show(h)
    end
  end
end

---------------------------------------------------------------- zombies: who is there
local known, list, listed, placed, curve = {}, {}, -1, -1, nil
local POOLS = {"BasicZombies", "FastZombies", "SlowZombies", "SpitterZombies", "BoomerZombies"}
function G.crowd()
  local g = UEHelpers.GetGameModeBase()
  if not g:IsValid() then return {} end
  if B.now - listed > .15 or B.now < listed then
    listed, list, placed = B.now, {}, -1
    for _, k in ipairs(POOLS) do
      local pool = g[k]
      if pool:IsValid() then
        local arr = pool.PoolArray
        for i = 1, #arr do
          local z = arr[i]
          if z:IsValid() and z.ZombieState == 2 then
            local a = z:GetAddress()
            local e = known[a]
            if not e then e = {z = z, a = a} known[a] = e end
            if not e.turn and z.TurnSpeed > 0 then e.turn = z.TurnSpeed end
            e.rec = Z.record(z)
            e.boss = z.IsMiniBoss or (e.rec and (e.rec.boss or e.rec.def.on_kill)) and true or false
            list[#list+1] = e
          end
        end
      end
    end
  end
  if placed ~= B.frame then
    placed = B.frame
    for i = #list, 1, -1 do
      local e = list[i]
      if e.z:IsValid() and e.z.ZombieState == 2 then
        local l = e.z:K2_GetActorLocation()
        e.x, e.y, e.h = l.X, l.Y, l.Z
      else list[i] = list[#list] list[#list] = nil end
    end
  end
  return list
end
function G.near(at, radius)
  local out = {}
  for _, e in ipairs(G.crowd()) do
    local d = sqrt((e.x - at.X) ^ 2 + (e.y - at.Y) ^ 2)
    if d <= radius then e.d = d out[#out+1] = e end
  end
  table.sort(out, function(a, b) return a.d < b.d end)
  return out
end
function G.alive(e) return e.z:IsValid() and e.z.ZombieState == 2 end
function G.unit()
  local g = UEHelpers.GetGameModeBase()
  if not g:IsValid() then return 250 end
  if not (curve and curve:IsValid()) then
    local arr = g.BasicZombies.PoolArray
    for i = 1, #arr do local z = arr[i] if z:IsValid() and not Z.record(z) then curve = z.MaxHealthCurve break end end
  end
  return curve and curve:IsValid() and max(50, curve:GetFloatValue(g.DifficultyLevel)) or 250
end

---------------------------------------------------------------- zombies: pain
-- zcore.zombies shows us the real health of a zombie (ZcoreHealth). If a game update hides it, we keep our own books instead.
local function health(e)
  local v = e.z.ZcoreHealth
  if type(v) == "number" and v > 0 and v < 5e6 then return v end
end
function G.hp(e) return health(e) end
function G.hurt(e, damage, o)
  o = o or {}
  if damage <= 0 or not G.alive(e) or not G.host() then return false end
  local v, dead = health(e), false
  if v then
    dead = damage >= v
    if dead and e.rec and e.rec.def.on_kill then e.z.ZcoreHealth = 1 elseif not dead then e.z.ZcoreHealth = v - damage end
  else
    if e.life ~= (e.rec or e.z.ZombieType) then e.life, e.lost = e.rec or e.z.ZombieType, 0 end
    e.lost = (e.lost or 0) + damage
    dead = e.lost >= G.unit() * (e.boss and 12 or 1)
  end
  if dead then
    G.free(e)
    e.lost = nil
    Z.kill({z = e.z}, o.style or "normal", o.push or {X = 0, Y = 0, Z = 250})
    return not G.alive(e)
  end
  if not (e.rec and e.rec.creature) then
    local big = damage > .12 * G.unit()                     -- a steady stream of little pain only blinks, it does not paint them red
    if big or not e.flash and (e.blink or -1) < B.now then
      if not e.flash then G.flashing = G.flashing or {} G.flashing[#G.flashing+1] = e end
      e.flash, e.blink = big and 1 or .55, B.now + .45
    end
    if damage > .4 * G.unit() then e.z:PlayHitReact() end
  end
  return false
end
local function step_flash(dt)
  local l = G.flashing
  if not l then return end
  for i = #l, 1, -1 do
    local e = l[i]
    e.flash = e.flash - dt * 6
    if not e.z:IsValid() then table.remove(l, i)
    else
      local m = e.z.myDMI
      if m:IsValid() then m:SetScalarParameterValue(FLASH, max(0, e.flash)) end
      if e.flash <= 0 then e.flash = nil table.remove(l, i) end
    end
  end
end
local KIND = {freeze = 0, shock = 1, burn = 2}
function G.debuff(l, kind, secs, power)
  local t = {}
  for _, e in ipairs(l) do if G.alive(e) then
    t[#t+1] = e.z
    if kind == "freeze" and e.rec and e.rec.creature then
      local c = e.rec.creature
      C.look(c, "FreezeAmount", .8)
      c.gear_ice = B.now + secs
      B.after(secs, function() if not c.dead and not c.dying and B.now >= c.gear_ice - .05 then C.look(c, "FreezeAmount", 0) end end)
    end
  end end
  local p = UEHelpers.GetPlayer()
  if #t > 0 and p:IsValid() and G.host() then p:SR_DebuffZombies(t, KIND[kind] or error("no debuff " .. tostring(kind)), secs, power or 1) end
end

---------------------------------------------------------------- zombies: taking hold
-- A held zombie has no will of its own: its acceleration, friction and reach are zero, we write its speed every frame.
local function body(e, lift, roll, pitch)                 -- moves only what you see, not what bullets hit
  local c = e.rec and e.rec.creature
  if c then
    if c.dead or not c.root:IsValid() then return end
    c.drop = lift ~= 0 and -lift or nil
    rot.Pitch, rot.Yaw, rot.Roll = pitch, 0, roll
    c.root.RelativeRotation = rot
    return
  end
  local m = e.z.Mesh
  if not m:IsValid() then return end
  if not e.mesh then local l, r = m.RelativeLocation, m.RelativeRotation e.mesh = {l.X, l.Y, l.Z, r.Yaw} end
  loc.X, loc.Y, loc.Z = e.mesh[1], e.mesh[2], e.mesh[3] + lift
  rot.Pitch, rot.Yaw, rot.Roll = roll, e.mesh[4], pitch     -- the body is turned by -90 degrees inside the zombie
  m:K2_SetRelativeLocationAndRotation(loc, rot, false, {}, true)
end
local function release(e)
  local h = e.hold
  if not h then return end
  e.hold = nil
  if not e.z:IsValid() then return end
  local m = e.z.CharacterMovement
  m.MaxAcceleration, m.GroundFriction, m.BrakingDecelerationWalking = h.acc, h.grip, h.brake
  if not (h.rec and h.rec.gone) then e.z.AttackRange = h.reach end
  e.z.TurnSpeed = h.turn
  if h.moved then body(e, 0, 0, 0) end
end
function G.free(e) release(e) end
local function list_held(e) for _, o in ipairs(G.held) do if o == e then return end end G.held[#G.held+1] = e end
-- is anybody holding this zombie? (`a` is its address)
function G.holding(a) for _, e in ipairs(G.held) do if e.hold and e.a == a then return true end end return false end
local function fall(e, h, dt)
  h.fall = (h.fall or 0) - 1500 * dt
  h.lift = h.lift + h.fall * dt
  h.vx, h.vy = h.vx * (1 - 2 * dt), h.vy * (1 - 2 * dt)
  h.roll, h.pitch = h.roll * (1 - 8 * dt), h.pitch * (1 - 8 * dt)
  if h.lift <= 0 then h.lift = 0 release(e) end
end
function G.hold(e, secs, fn)
  if e.boss or not G.alive(e) or not G.host() then return false end
  local h = e.hold
  if not h then                                           -- somebody may hold this zombie through another table: take that hold over,
    for _, o in ipairs(G.held) do                         -- or the zeros we set would be remembered as its normal legs and it would stay frozen
      if o ~= e and o.a == e.a and o.hold then h, o.hold, e.mesh = o.hold, nil, o.mesh or e.mesh e.hold = h list_held(e) break end
    end
  end
  if not h then
    local m = e.z.CharacterMovement
    local turn = e.z.TurnSpeed > 0 and e.z.TurnSpeed or (e.turn or 0) > 0 and e.turn or 60
    h = {acc = m.MaxAcceleration, grip = m.GroundFriction, brake = m.BrakingDecelerationWalking, reach = e.z.AttackRange, turn = turn, rec = e.rec, vx = 0, vy = 0, lift = 0, roll = 0, pitch = 0}
    m.MaxAcceleration, m.GroundFriction, m.BrakingDecelerationWalking = 0, 0, 0
    e.z.AttackRange, e.z.TurnSpeed = 0, 0
    e.hold = h
    list_held(e)
  end
  h.till, h.fn, h.t, h.fall = B.now + secs, fn, 0, nil
  return true
end
function G.push(e, from, speed, o)
  o = o or {}
  local x, y = from.X, from.Y
  if not o.dir then x, y = e.x - from.X, e.y - from.Y end
  local l = max(sqrt(x * x + y * y), 1)
  x, y = x / l * speed, y / l * speed
  if e.boss then                                          -- only a nudge
    if G.alive(e) and G.host() then e.z:LaunchCharacter({X = x * .25, Y = y * .25, Z = 0}, true, false) end
    return false
  end
  if e.hold and e.hold.fn and e.hold.fly and (o.up or 0) == 0 then e.hold.vx, e.hold.vy = x, y return true end
  local secs = o.secs or .45
  local ok = G.hold(e, o.up and 9 or secs, function(_, h, dt)
    if h.up then
      h.up = h.up - 1500 * dt
      h.lift = h.lift + h.up * dt
      h.roll = h.roll + (o.spin or 0) * dt
      if h.lift <= 0 then h.lift, h.roll, h.up = 0, 0, nil h.till = B.now + .12 h.fly = nil end
      h.vx, h.vy = h.vx * (1 - .8 * dt), h.vy * (1 - .8 * dt)
    else local k = max(0, 1 - 2.2 * dt / secs) h.vx, h.vy = h.vx * k, h.vy * k end
  end)
  if ok then local h = e.hold h.vx, h.vy, h.up, h.fly = x, y, o.up and o.up > 0 and o.up or nil, o.up and o.up > 0 or nil end
  return ok
end
local vel = {X = 0, Y = 0, Z = 0}
local function step_held(dt)
  for i = #G.held, 1, -1 do
    local e = G.held[i]
    local h = e.hold
    if not h then G.held[i] = G.held[#G.held] G.held[#G.held] = nil
    elseif not e.z:IsValid() then e.hold = nil
    elseif e.z.ZombieState ~= 2 then release(e)
    elseif dt > 0 then
      h.t = h.t + dt
      if B.now >= h.till then
        if h.lift > 1 then h.fn, h.till = fall, B.now + 3 else release(e) h = nil end
      end
      if h then
        if h.fn then B.guard(h, "hold", h.fn, e, h, dt) end
        if e.hold then
          vel.X, vel.Y = h.vx, h.vy
          e.z.CharacterMovement.Velocity = vel
          if h.yaw then rot.Pitch, rot.Yaw, rot.Roll = 0, h.yaw, 0 e.z:K2_SetActorRotation(rot, false) end
          if h.lift ~= 0 or h.roll ~= 0 or h.pitch ~= 0 or h.moved then h.moved = true body(e, h.lift, h.roll, h.pitch) end
        end
      end
    end
  end
end

---------------------------------------------------------------- places
local C0 = {R = 0, G = 0, B = 0, A = 0}
local function trace(a, b, skip)
  local p, out = UEHelpers.GetPlayer(), {}
  if p:IsValid() and KSL:LineTraceSingle(p, a, b, 0, false, skip or {}, 0, out, true, C0, C0, 0) and out.ImpactPoint then return out end
end
function G.ground(x, y, z)
  z = z or 60
  local h = trace({X = x, Y = y, Z = z + 140}, {X = x, Y = y, Z = z - 500})
  return h and h.ImpactPoint.Z or nil
end
function G.wall(at, yaw, dist)
  local skip = {}
  for _, e in ipairs(G.crowd()) do skip[#skip+1] = e.z end
  local h = trace(at, {X = at.X + cos(yaw * RAD) * dist, Y = at.Y + sin(yaw * RAD) * dist, Z = at.Z}, skip)
  if not h then return dist end
  local nx, ny = h.ImpactNormal.X, h.ImpactNormal.Y
  local l = sqrt(nx * nx + ny * ny)
  if l < .2 then return dist end                          -- a slope or a curb
  return h.Distance, nx / l, ny / l
end

---------------------------------------------------------------- sound
local last = {}
local function sound(name) local s = StaticFindObject((name:sub(1, 1) == "/" and name or "/Game/Sound/" .. name) .. "." .. name:match("[^/]+$")) return s and s:IsValid() and s or nil end
function G.sound(name, at, volume, pitch)
  if B.now - (last[name] or -1) < .07 and B.now >= last[name] then return end
  last[name] = B.now
  local s, p = sound(name), UEHelpers.GetPlayer()
  if not (s and p:IsValid()) then return false end
  if at then GS:PlaySoundAtLocation(p, s, at, {Pitch = 0, Yaw = 0, Roll = 0}, volume or 1, pitch or 1, 0, nil, nil, nil, nil) else GS:PlaySound2D(p, s, volume or 1, pitch or 1, 0, nil, nil, true) end
  return true
end
local loops = {}
function G.loop(name, at, volume, pitch)
  local s, p = sound(name), UEHelpers.GetPlayer()
  local h = {}
  -- not destroyed by itself when it ends (the last argument): a sound that is over and gone would leave us holding a dead object
  if s and p:IsValid() then h.c = GS:SpawnSoundAtLocation(p, s, at, {Pitch = 0, Yaw = 0, Roll = 0}, volume or 1, pitch or 1, 0, nil, nil, false) end
  function h.stop()
    local c = h.c
    h.c = nil
    if c and c:IsValid() then c:FadeOut(.25, 0, 0) B.after(.5, function() if c:IsValid() then c:K2_DestroyComponent(c) end end) end
  end
  loops[#loops+1] = h
  return h
end

---------------------------------------------------------------- the loop
function G.step(dt)
  step_held(dt) step_flash(dt)
  if #G.puppets > 0 then step_puppets(dt) end
  step_props()
end
-- count(): what is in use, for tests
function G.count() local n = 0 for _, e in ipairs(G.held) do if e.hold then n = n + 1 end end return {props = #G.props, puppets = #G.puppets, held = n} end
function G.clear()
  for _, e in ipairs(G.held) do release(e) end
  for _, h in ipairs(loops) do h.stop() end
  if holder and holder:IsValid() then holder:K2_DestroyActor() end
  holder, spare, loops, G.held, G.props, G.puppets, G.flashing = nil, {}, {}, {}, {}, {}, nil
end
B.on("tick", G.step, "gear")
B.on("level", function() holder, spare, loops, known, list, listed, curve, last = nil, {}, {}, {}, {}, -1, nil, {} G.held, G.props, G.puppets, G.flashing = {}, {}, {}, nil end, "gear")
B.on("stop", G.clear, "gear")
return G
