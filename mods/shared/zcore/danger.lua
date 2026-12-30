-- zcore.danger: fair attacks. Warnings painted on the ground, things that fly and can be dodged, puddles, and one safe way to
-- hurt a player. Made for the bosses, good for every creature: local danger = zcore.danger   (starts itself when first used)
--
-- SHAPES (all in game units, `at` = {X=,Y=,Z=}, yaw in degrees like an actor's)
--   {at=, radius=}                        a circle
--   {at=, yaw=, radius=, degrees=}        a slice of cake, from `at` forward
--   {at=, yaw=, length=, width=}          a lane, from `at` forward
--   danger.warn(shape, seconds, {damage=, by=rec, push=, color=, done=function(shape, hits) end, aim=function(shape, h) end})  -> handle
--        shows the shape on the ground filling up for `seconds`, then it bursts: players inside take `damage`.
--        aim() may move or turn the shape every frame (h.t = time so far): follow the player, then stop to be fair.
--        No damage = only a warning. handle.off() takes it away. 0.8 s is fair for a circle of 200, 1.2 s for one of 350.
--   danger.strike(shape, {damage=, by=, push=})     hurt everybody inside right now -> number of players hit
-- THINGS THAT FLY
--   danger.lob{from=, to=, secs=1.1, height=350, model="folder/model" or shape="puff", size=1 (model) or 60 (picture), spin=360,
--              radius=130, damage=, by=rec, push=, on_land=function(at, hits) end}      thrown in an arc, with its own warning circle
--   danger.bolt{from=, yaw=, speed=800, range=1500, model= or shape=, size=, spin=, radius=45, damage=, by=, push=, trail="dust",
--              on_end=function(at, hit_player, hit_wall) end}                           flies or slides straight ahead, stops at walls
--              slide=30 keeps it that far above the floor, tumble / roll = true changes how it spins, face = true turns it to the camera (words)
-- ON THE GROUND
--   danger.zone{at=, radius=, secs=, damage=(a second), slow=.5, color={r,g,b}, by=}    a puddle; slow = share of speed that is left
--   danger.prop{model=, at=(on the floor), yaw=, scale=1, secs=, rise=.2 (comes out of the ground), fall=(drops from that height),
--              turn=0 (degrees a second), step=function(e, t, dt) end}    a thing that stands there for a while: gravestones, roots, pies
-- PLAYERS
--   danger.hurt(player, damage, {by=rec or zombie, push=600, from={X,Y,Z}})   goes through the game's own bite, so armor and perks count.
--        One player is never hurt twice within 1 s, and one hit never takes more than a fifth of the player's health
--        (puddles and other small repeated damage: dot=true, not counted). A normal bite is about 15, the player has 300 health.
--   danger.turn(at, seconds) -> true if a creature standing at `at` may start an attack aimed at players NOW. Ask before every
--        aimed attack: only two are on the way at once, never one the player cannot see, none right after a hit.
--   FAIR: after a warning stops following, leave 0.45 s plus the time to walk out of it (the player walks 600 a second).
--   danger.players()   everybody alive     danger.nearest(at) -> player, distance     danger.slow(player, k, dt)
--   danger.grace(seconds)   nobody can be hurt by zombies for a moment (while the camera is away)
-- PLACES
--   danger.ground(at) -> Z of the floor     danger.wall(at, yaw, distance) -> how far it is free
-- Everything takes `owner=`; danger.clear(owner) removes what belongs to it (danger.clear() = everything).
local D = {live = {}, RED = {1, .035, .012}, COOLDOWN = 1, MOST_HIT = .2, AT_ONCE = 2, BETWEEN = .9, BREATHER = 1.5}
local B, A, H = require("zcore.bus"), require("zcore.assets"), require("zcore.hooks")
local fx = require("zcore.fx")
local UEHelpers = require("UEHelpers")
local PMC = StaticFindObject("/Script/ProceduralMeshComponent.ProceduralMeshComponent")
local KSL = StaticFindObject("/Script/Engine.Default__KismetSystemLibrary")
local SPRITE = "/Game/MasterMaterials/M_BasicParticle.M_BasicParticle"
local IDENT = {Rotation = {X=0,Y=0,Z=0,W=1}, Translation = {X=0,Y=0,Z=0}, Scale3D = {X=1,Y=1,Z=1}}
local rad, deg, sin, cos, atan, sqrt, max, min, abs, floor = math.rad, math.deg, math.sin, math.cos, math.atan, math.sqrt, math.max, math.min, math.abs, math.floor

---------------------------------------------------------------- places
local NONE = {R = 0, G = 0, B = 0, A = 0}
local function trace(a, b)
  local h, p = {}, UEHelpers.GetPlayer()
  if not p:IsValid() then return nil end
  if KSL:LineTraceSingle(p, a, b, 0, false, {}, 0, h, true, NONE, NONE, 0) and h.Location then return h end
end
function D.ground(at)
  local h = trace({X = at.X, Y = at.Y, Z = at.Z + 260}, {X = at.X, Y = at.Y, Z = at.Z - 600})
  return h and h.Location.Z or nil
end
local function floor_z(at, r) -- the highest of a few points, so a warning never hides under the edge of a lawn
  local z = D.ground(at) or at.Z - 55
  local base = z
  for i = 0, 3 do
    local q = D.ground({X = at.X + cos(i * 1.571) * r * .7, Y = at.Y + sin(i * 1.571) * r * .7, Z = base + 60})
    if q and q > z and q < base + 24 then z = q end
  end
  return z
end
function D.wall(at, yaw, dist)
  local a = rad(yaw)
  local h = trace(at, {X = at.X + cos(a) * dist, Y = at.Y + sin(a) * dist, Z = at.Z})
  return h and h.Distance or dist, h ~= nil
end

---------------------------------------------------------------- players
-- The game leaves figures nobody controls in the middle of the map for the first half minute of a mission, and hurting one crashes it.
-- somebody(p): a real player, here or on another PC (whose controller only the host knows).
local list, listed = {}, -9
local function somebody(p) return p.Controller:IsValid() or p.PlayerState:IsValid() end
function D.players()
  if abs(B.now - listed) > .5 then listed, list = B.now, FindAllOf("BP_PlayerCharacter_C") or {} end
  local out = {}
  for _, p in ipairs(list) do if p:IsValid() and not p.IsDead and somebody(p) then out[#out+1] = p end end
  return out
end
function D.nearest(at)
  local best, d
  for _, p in ipairs(D.players()) do
    local l = p:K2_GetActorLocation()
    local e = sqrt((l.X - at.X) ^ 2 + (l.Y - at.Y) ^ 2)
    if not d or e < d then best, d = p, e end
  end
  return best, d
end
local last_hurt, calm = {}, -1
local turns, turned, struck = {}, -9, -9                    -- attacks on the way, when the last one began, when somebody was last hit
function D.grace(secs) calm = max(calm, B.now + secs) end
-- Would the player see it coming? Here: it is in the picture. On another PC: it is close enough to be in theirs.
function D.seen(at)
  local p, far = D.nearest(at)
  if not p then return false end
  local me = UEHelpers.GetPlayer()
  if me:IsValid() and p:GetAddress() == me:GetAddress() then
    local x, y = require("zcore.ui").screen(at)
    return x ~= nil and x > 40 and x < 1880 and y > 40 and y < 1040
  end
  return far < 750
end
function D.turn(at, secs)
  for i = #turns, 1, -1 do if turns[i] <= B.now then table.remove(turns, i) end end
  if #turns >= D.AT_ONCE or B.now - turned < D.BETWEEN or B.now - struck < D.BREATHER or B.now < calm or not D.seen(at) then return false end
  turned = B.now
  turns[#turns+1] = B.now + (secs or 2)
  return true
end
function D.hurt(p, damage, o)
  o = o or {}
  if not (p and p:IsValid()) or p.IsDead or B.now < calm or not p.Controller:IsValid() then return false end
  local key = p:GetAddress()
  if not o.dot then
    if B.now - (last_hurt[key] or -9) < D.COOLDOWN and B.now >= (last_hurt[key] or -9) then return false end
    if damage and damage > 0 then
      last_hurt[key], struck = B.now, B.now                  -- a push that does no harm does not use up the second
      damage = min(damage, p.MaxHealth * D.MOST_HIT)
    end
  end
  local z = o.by
  if type(z) == "table" then z = z.z end
  if not (z and z:IsValid()) then
    local g = UEHelpers.GetGameModeBase()
    if not g:IsValid() then return false end
    z = nil
    local spare                                             -- one that waits in the pool: a living one would count this as its own bite
    g.BasicZombies.PoolArray:ForEach(function(_, e) local q = e:get() if q:IsValid() then spare = spare or q if q.ZombieState == 0 then z = q return true end end end)
    z = z or spare
    if not z then return false end
  end
  if damage and damage > 0 then
    local before = z.CurrentTarget
    z.CurrentTarget = p
    z:Multicast_DamageMyTarget(damage)
    if before:IsValid() then z.CurrentTarget = before end
  end
  if o.push and o.from then
    local l = p:K2_GetActorLocation()
    local x, y = l.X - o.from.X, l.Y - o.from.Y
    local k = max(sqrt(x * x + y * y), 1)
    p:LaunchCharacter({X = x / k * o.push, Y = y / k * o.push, Z = o.lift or min(260, o.push * .35)}, true, true)
  end
  return true
end
-- slow: hold a player back this frame. Works on where they are, never on their speed setting, so it cannot get stuck.
function D.slow(p, k, dt)
  local v, l = p:GetVelocity(), p:K2_GetActorLocation()
  local f = (1 - k) * dt
  p:K2_SetActorLocation({X = l.X - v.X * f, Y = l.Y - v.Y * f, Z = l.Z}, false, {}, false)
end

---------------------------------------------------------------- shapes
function D.inside(s, p, extra)
  local x, y = p.X - s.at.X, p.Y - s.at.Y
  extra = extra or 12
  if s.length then
    local a = rad(s.yaw)
    local f, r = x * cos(a) + y * sin(a), y * cos(a) - x * sin(a)
    return f > -extra and f < s.length + extra and abs(r) < s.width / 2 + extra
  end
  local d = sqrt(x * x + y * y)
  if d > s.radius + extra then return false end
  if s.degrees and d > 60 then
    local a = (deg(atan(y, x)) - s.yaw + 540) % 360 - 180
    return abs(a) < s.degrees / 2 + deg(extra / d)
  end
  return true
end
function D.strike(s, o)
  local n = 0
  for _, p in ipairs(D.players()) do
    if D.inside(s, p:K2_GetActorLocation()) and D.hurt(p, o.damage or 0, {by = o.by, push = o.push, lift = o.lift, from = o.from or s.at}) then n = n + 1 end
  end
  return n
end

---------------------------------------------------------------- drawing
local holder, root, pools, nudge
local function ready()
  if holder and holder:IsValid() and root:IsValid() then return end
  holder = UEHelpers.GetWorld():SpawnActor(StaticFindObject("/Script/Engine.CameraActor"), {X=0,Y=0,Z=0}, {Pitch=0,Yaw=0,Roll=0})
  root = holder:AddComponentByClass(PMC, true, IDENT, false)
  root:K2_SetWorldLocationAndRotation({X=0,Y=0,Z=0}, {Pitch=0,Yaw=0,Roll=0}, false, {}, false)
  pools, nudge = {}, 0
end
local UP = {X = 0, Y = 0, Z = 1}
local function two_sided(t) local o = {} for i = 1, #t, 3 do o[#o+1], o[#o+2], o[#o+3] = t[i], t[i+1], t[i+2] o[#o+1], o[#o+2], o[#o+3] = t[i], t[i+2], t[i+1] end return o end
local meshes = {}
-- flat pieces on the floor, 100 units big (radius 50 for circles, length 100 and width 100 for the others, starting at x = 0)
local function flat(kind, n)
  local key = "danger_" .. kind .. n
  if meshes[key] then return meshes[key], key end
  local m = {name = key, v = {}, n = {}, uv = {}, t = {}}
  local function v(x, y, a, b) m.v[#m.v+1] = {X = x, Y = y, Z = 0} m.n[#m.n+1] = UP m.uv[#m.uv+1] = {X = a, Y = b} return #m.v - 1 end
  if kind == "disc" then
    v(-50, -50, 0, 0) v(50, -50, 1, 0) v(50, 50, 1, 1) v(-50, 50, 0, 1) m.t = {0, 1, 2, 0, 2, 3}
  elseif kind == "lane" then -- n = how often the arrows repeat
    v(0, -50, 0, 0) v(100, -50, 0, -n) v(100, 50, 1, -n) v(0, 50, 1, 0) m.t = {0, 1, 2, 0, 2, 3}
  else -- slice; n = degrees
    local k = max(4, floor(n / 6))
    for i = 0, k do local a = rad(-n / 2 + n * i / k) v(cos(a) * 100, sin(a) * 100, 1, i / k) v(0, 0, 0, i / k) end
    for i = 0, k - 1 do for _, q in ipairs({i * 2, i * 2 + 2, i * 2 + 1}) do m.t[#m.t+1] = q end end
  end
  m.t = two_sided(m.t)
  meshes[key] = m
  return m, key
end
local face = {name = "danger_face", t = {0,1,2, 0,2,3, 0,2,1, 0,3,2}, v = {{X=0,Y=-50,Z=50},{X=0,Y=50,Z=50},{X=0,Y=50,Z=-50},{X=0,Y=-50,Z=-50}},
  n = {{X=1,Y=0,Z=0},{X=1,Y=0,Z=0},{X=1,Y=0,Z=0},{X=1,Y=0,Z=0}}, uv = {{X=0,Y=0},{X=1,Y=0},{X=1,Y=1},{X=0,Y=1}}}
local function picture(name)
  if name:find("/", 1, true) then return name end
  return require("zcore").root .. "/art/danger/" .. name .. ".png"
end
local function take(key, model, pic, color, alpha, glow)
  ready()
  local pool = pools[key]
  if not pool then pool = {} pools[key] = pool end
  local e = table.remove(pool)
  if e and e.c:IsValid() then e.c:SetVisibility(true, false)
  else
    local m
    if pic then
      m = A.material(holder, nil, SPRITE)
      m:SetTextureParameterValue(FName("Shape"), A.texture(pic) or error("no picture " .. pic))
    else m = A.material(holder, A.texture(model.png)) end
    local c = A.build(holder, model, m)
    c:K2_AttachToComponent(root, FName("None"), 2, 2, 2, false)
    if pic then c:SetCastShadow(false) end
    e = {c = c, m = m, pool = pool}
  end
  if pic then
    local k = color or D.RED
    e.m:SetVectorParameterValue(FName("MainColor"), {R = k[1], G = k[2], B = k[3], A = alpha or 1})
    e.m:SetScalarParameterValue(FName("MainColorMult"), glow or 1.6)
  end
  e.x, e.y, e.z, e.yaw, e.pitch, e.roll, e.sx, e.sy, e.sz = 0, 0, -5000, 0, 0, 0, 1, 1, 1
  return e
end
local function add(h, o)
  h.t, h.owner, h.dead = 0, o.owner or D.owner, false
  h.off = function() h.dead = true end
  D.live[#D.live+1] = h
  return h
end

---------------------------------------------------------------- warnings
function D.warn(s, secs, o)
  o = o or {}
  local h, kind, n = {s = s, secs = secs, parts = {}}, "disc", 0
  if s.length then kind, n = "lane", max(1, floor(s.length / s.width + .5)) elseif s.degrees then kind, n = "wedge", floor(s.degrees + .5) end
  local mesh, key = flat(kind, n)
  local rim = take(key .. kind, mesh, picture(kind), o.color, 1, 2.2)
  local fill = take(key .. "fill", kind == "lane" and flat("lane", 0) or mesh, picture(({disc = "fill", lane = "lanefill", wedge = "wedgefill"})[kind]), o.color, .75, 1.4)
  h.parts = {rim, fill}
  s.yaw = s.yaw or 0
  local size = s.length or s.radius
  local function level()                                       -- D.over(x, y): what a map has lying on the floor there (the tide); warnings go on top
    local low, high = floor_z(s.at, min(size, 250)) + 13, D.over and D.over(s.at.X, s.at.Y)
    return high and math.max(low, high + 3) or low
  end
  local z = level()
  h.step = function(_, dt)
    if o.aim then
      local x, y = s.at.X, s.at.Y
      o.aim(s, h, dt)
      if abs(s.at.X - x) + abs(s.at.Y - y) > 1 and B.frame % 6 == 0 then z = level() end
    end
    local k = min(1, h.t / secs)
    if h.t >= secs then
      local hits = 0
      if o.damage or o.push then hits = D.strike(s, o) end
      if o.done then o.done(s, hits) end
      return false
    end
    local pop = min(1, h.t / .12)
    pop = 1 + (1 - pop) ^ 2 * .25
    for i, e in ipairs(h.parts) do
      e.x, e.y, e.z, e.yaw = s.at.X, s.at.Y, z + i * 1.5, s.yaw
      local f = i == 2 and k or pop
      if kind == "disc" then e.sx, e.sy = s.radius / 46 * f, s.radius / 46 * f
      elseif kind == "wedge" then e.sx, e.sy = s.radius / 96 * f, s.radius / 96 * f
      else e.sx, e.sy = s.length / 100 * (i == 2 and k or 1), s.width / 100 end
    end
    if k > .72 and floor(h.t * 14) ~= h.blink then -- last moment: blink
      h.blink = floor(h.t * 14)
      rim.m:SetScalarParameterValue(FName("MainColorMult"), h.blink % 2 == 0 and 5 or 2.2)
    end
  end
  return add(h, o)
end

---------------------------------------------------------------- things that fly
local function thing(o)
  if o.model then
    local m = A.model(o.model)
    local e = take(o.model, m)
    local k = o.size or 1
    e.sx, e.sy, e.sz = k, k, k
    return e
  end
  local shape = o.shape or "puff"
  local pic = shape:find("/", 1, true) and shape or fx.art .. "/" .. shape .. ".png"
  local e = take("face" .. pic, face, pic, o.color or {1, 1, 1}, 1, o.glow or 1)
  local k = (o.size or 60) / 100
  e.sx, e.sy, e.sz, e.flat = k, k, k, true
  return e
end
function D.lob(o)
  local e = thing(o)
  local h = {parts = {e}}
  local a, b, secs, high = o.from, o.to, o.secs or 1.1, o.height or 350
  local z1 = (D.ground(b) or b.Z - 55)
  local yaw, roll = deg(atan(b.Y - a.Y, b.X - a.X)), 0
  local ring
  if o.warn ~= false then ring = D.warn({at = {X = b.X, Y = b.Y, Z = b.Z}, radius = o.radius or 130}, secs, {owner = o.owner, color = o.color_warn}) end
  h.step = function(_, dt)
    local k = min(1, h.t / secs)
    e.x, e.y = a.X + (b.X - a.X) * k, a.Y + (b.Y - a.Y) * k
    e.z = a.Z + (z1 + (o.lift or 20) - a.Z) * k + high * 4 * k * (1 - k)
    roll = roll + (o.spin or 360) * dt
    e.yaw, e.pitch, e.roll = yaw, -roll, 0
    if o.trail and floor(h.t * 20) ~= h.puff then h.puff = floor(h.t * 20) fx.burst({X = e.x, Y = e.y, Z = e.z}, {preset = o.trail, count = 1, speed = 20}) end
    if k >= 1 then
      if ring then ring.off() end
      local at = {X = b.X, Y = b.Y, Z = z1 + 10}
      local hits = D.strike({at = at, radius = o.radius or 130}, o)
      if o.on_land then o.on_land(at, hits) end
      return false
    end
  end
  return add(h, o)
end
function D.bolt(o)
  local e = thing(o)
  local h = {parts = {e}}
  local a, speed, range = rad(o.yaw), o.speed or 800, o.range or 1500
  local free, wall = D.wall(o.from, o.yaw, range)
  local x, y, z, gone, spin, seen = o.from.X, o.from.Y, o.from.Z, 0, 0, 0
  h.step = function(_, dt)
    local d = speed * dt
    gone, spin = gone + d, spin + (o.spin or 0) * dt
    x, y = x + cos(a) * d, y + sin(a) * d
    if o.slide and h.t - seen > .1 then seen = h.t z = (D.ground({X = x, Y = y, Z = z}) or z - o.slide) + o.slide end
    e.x, e.y, e.z, e.yaw, e.pitch, e.roll = x, y, z, o.yaw + (o.wobble and sin(h.t * 9) * o.wobble or 0), 0, 0
    if o.face then local c = UEHelpers.GetPlayerController().PlayerCameraManager:GetCameraRotation() e.yaw, e.pitch, e.roll = c.Yaw + 180, -c.Pitch * .7, sin(h.t * 7) * 6
    elseif o.tumble then e.pitch = -spin elseif o.roll then e.roll = spin else e.yaw = e.yaw + spin end
    local s = min(1, h.t / .1) * (o.size or (o.model and 1 or 60)) / (o.model and 1 or 100)
    e.sx, e.sy, e.sz = s, s, s
    if o.trail and floor(h.t * 16) ~= h.puff then h.puff = floor(h.t * 16) fx.burst({X = x, Y = y, Z = z - 20}, {preset = o.trail, count = 1, speed = 40}) end
    for _, p in ipairs(D.players()) do
      local l = p:K2_GetActorLocation()
      if (l.X - x) ^ 2 + (l.Y - y) ^ 2 < ((o.radius or 45) + 34) ^ 2 and abs(l.Z - z) < 160 and D.hurt(p, o.damage or 0, {by = o.by, push = o.push, from = {X = x - cos(a) * 80, Y = y - sin(a) * 80}}) then
        if o.on_end then o.on_end({X = x, Y = y, Z = z}, true, false) end
        return false
      end
    end
    if gone >= free - (o.radius or 45) or gone >= range then
      if o.on_end then o.on_end({X = x, Y = y, Z = z}, false, wall and gone < range - 1) end
      return false
    end
  end
  return add(h, o)
end

function D.zone(o)
  local mesh, key = flat("disc", 0)
  local e = take(key .. "puddle", mesh, picture("puddle"), o.color or {.4, .6, .2}, o.alpha or .92, o.glow or .8)
  local h, z, turn = {parts = {e}}, floor_z(o.at, o.radius) + 3, math.random(0, 359)
  local tick = 0
  h.step = function(_, dt)
    if h.t >= o.secs then return false end
    local k = min(1, h.t / .25) * min(1, (o.secs - h.t) / .6)
    k = k * (2 - k)
    e.x, e.y, e.z, e.yaw, e.sx, e.sy = o.at.X, o.at.Y, z, turn, o.radius / 38 * k, o.radius / 38 * k
    tick = tick + dt
    for _, p in ipairs(D.players()) do
      if D.inside({at = o.at, radius = o.radius * .92 * k}, p:K2_GetActorLocation(), 0) then
        if o.slow and dt > 0 then D.slow(p, o.slow, dt) end
        if o.damage and tick >= .5 then D.hurt(p, o.damage * tick, {by = o.by, dot = true}) end
      end
    end
    if tick >= .5 then tick = 0 end
  end
  return add(h, o)
end

function D.prop(o)
  local e = thing(o)
  local z = D.ground({X = o.at.X, Y = o.at.Y, Z = o.at.Z + 20}) or o.at.Z
  local k, tall, rise, yaw, x0, y0 = o.scale or 1, o.tall or 130, o.rise or .2, o.yaw or 0, o.at.X, o.at.Y
  e.x, e.y, e.yaw = x0, y0, yaw
  local h = {parts = {e}, e = e}
  h.step = function(_, dt)
    local t = h.t
    if t >= o.secs then return false end
    local up = min(1, t / rise)
    up = up * (2 - up)
    e.sx, e.sy, e.sz = k, k, k
    if o.fall then e.z = z + (o.lift or 0) + o.fall * (1 - min(1, t / rise) ^ 2) if t >= rise and not h.landed then h.landed = true if o.on_land then o.on_land({X = x0, Y = y0, Z = z + 10}) end end
    else e.z = z + (o.lift or 0) - tall * k * (1 - up) end
    if o.secs - t < .35 then e.z = e.z - tall * k * (1 - (o.secs - t) / .35) ^ 2 end
    yaw = yaw + (o.turn or 0) * dt
    e.yaw = yaw
    if o.step then o.step(e, t, dt) end
  end
  return add(h, o)
end

---------------------------------------------------------------- the loop
local loc, rot, scl = {X=0,Y=0,Z=0}, {Pitch=0,Yaw=0,Roll=0}, {X=1,Y=1,Z=1}
local function release(h) for _, e in ipairs(h.parts) do if e.c:IsValid() then e.c:SetVisibility(false, false) e.pool[#e.pool+1] = e end end h.parts = {} end
function D.step(dt)
  local live = D.live
  if #live == 0 then return end
  if not (holder and holder:IsValid()) then D.live = {} return end
  local cam
  local n = #live
  for i = 1, n do
    local h = live[i]
    if not h.dead then
      h.t = h.t + dt
      if B.guard(h, "danger", h.step, h, dt) == false or h.bad then h.dead = true end
    end
  end
  for i = #live, 1, -1 do
    local h = live[i]
    if h.dead then release(h) table.remove(live, i)
    else
      for _, e in ipairs(h.parts) do
        loc.X, loc.Y, loc.Z = e.x, e.y, e.z
        local w = e.was                                        -- only what changed goes to the engine
        if not w then w = {} e.was = w end
        if w[1] ~= e.x or w[2] ~= e.y or w[3] ~= e.z then w[1], w[2], w[3] = e.x, e.y, e.z e.c.RelativeLocation = loc end
        if e.flat then
          if not cam then local q = UEHelpers.GetPlayerController().PlayerCameraManager:GetCameraRotation() cam = {q.Yaw + 180, -q.Pitch} end
          rot.Yaw, rot.Pitch, rot.Roll = cam[1], cam[2], e.pitch
        else rot.Yaw, rot.Pitch, rot.Roll = e.yaw, e.pitch, e.roll end
        if w[4] ~= rot.Yaw or w[5] ~= rot.Pitch or w[6] ~= rot.Roll then w[4], w[5], w[6] = rot.Yaw, rot.Pitch, rot.Roll e.c.RelativeRotation = rot end
        if w[7] ~= e.sx or w[8] ~= e.sy or w[9] ~= e.sz then
          w[7], w[8], w[9] = e.sx, e.sy, e.sz
          scl.X, scl.Y, scl.Z = max(e.sx, .001), max(e.sy, .001), max(e.sz, .001)
          e.c.RelativeScale3D = scl
        end
      end
    end
  end
  nudge = 1 - nudge
  scl.X, scl.Y, scl.Z = 1 + nudge * 1e-6, 1, 1
  root:SetRelativeScale3D(scl)
end
function D.clear(owner) for _, h in ipairs(D.live) do if owner == nil or h.owner == owner then h.dead = true end end end

B.on("tick", D.step, "danger")
B.on("level", function() D.live, holder, last_hurt, list, listed = {}, nil, {}, {}, -9 turns, turned, struck = {}, -9, -9 end, "danger")
B.on("stop", function() if holder and holder:IsValid() then holder:K2_DestroyActor() end D.live, holder = {}, nil end, "danger")
local function spare(_, damage) if B.now < calm then damage:set(0) end end
for _, f in ipairs({"DamageMyTarget", "SpitExplosion", "SelfDestructDamage"}) do H.on("/Script/Exodus.ZombieCharacter:Multicast_" .. f, spare) end
return D
