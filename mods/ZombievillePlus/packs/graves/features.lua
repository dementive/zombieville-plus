-- What happens in Rest In Pieces. Everything that moves hangs on the map's own ground actor, so it vanishes with the map.
--   graves      open ones glow green: whoever steps in falls down and flies out of another one. Zombies too; some stay down there
--   midnight    the clock on the chapel shows how long; six tolls, then everybody dances, the ghosts rise and kills pay extra
--   swamp       slows everybody. Bubbles mean: something in there wants to hold hands
--   the skull   eyes, crack, nose, jaw, old graves, hearse: skull.lua
--   pumpkins    the ones with a fuse explode
--   Old Ben     a lightning rod: charges, hums, strikes. Lure them there and stand somewhere else
--   the angel   turns her head after you
--   The Stiffs  stand on the doormat of the crypt for a moment: a fight for the crate behind the gate
local zcore, pack, G = ...
local bus, fx, zombies, creatures, maps, assets = zcore.bus, zcore.fx, zcore.zombies, zcore.creatures, zcore.maps, zcore.assets
local danger, ui, money, camera = zcore.danger, zcore.ui, zcore.money, zcore.camera
local UEHelpers = require("UEHelpers")
local PMC, BOX = StaticFindObject("/Script/ProceduralMeshComponent.ProceduralMeshComponent"), StaticFindObject("/Script/Engine.BoxComponent")
local KMath = StaticFindObject("/Script/Engine.Default__KismetMathLibrary")
local IDENT = {Rotation = {X=0,Y=0,Z=0,W=1}, Translation = {X=0,Y=0,Z=0}, Scale3D = {X=1,Y=1,Z=1}}
local rad, deg, sin, cos, atan, sqrt, max, min, abs, floor, rnd, pi = math.rad, math.deg, math.sin, math.cos, math.atan, math.sqrt, math.max, math.min, math.abs, math.floor, math.random, math.pi
local M, snd, ease = G.map, G.snd, G.ease
local GREEN, VIOLET = {.40, 1, .10}, {.62, .30, 1}
local R = {ready = false}
G.R = R
local OWN = "graves"

---------------------------------------------------------------- toys: pieces of the map that move. put() only writes numbers; everything is moved once a frame
local loc, rot, scl = {X=0,Y=0,Z=0}, {Pitch=0,Yaw=0,Roll=0}, {X=1,Y=1,Z=1}
local function put(t, x, y, z, yaw, pitch, roll)
  yaw, pitch, roll = yaw or 0, pitch or 0, roll or 0
  if t.x and abs(t.x - x) < .1 and abs(t.y - y) < .1 and abs(t.z - z) < .1 and abs(t.yaw - yaw) < .1 and abs(t.pitch - pitch) < .1 and abs(t.roll - roll) < .1 then return end
  loc.X, loc.Y, loc.Z, rot.Yaw, rot.Pitch, rot.Roll = x, y, z, yaw, pitch, roll
  t.pitch, t.roll, R.moved = pitch, roll, true
  t.x, t.y, t.z, t.yaw = x, y, z, yaw
  for _, c in ipairs(t.parts) do c.RelativeLocation = loc c.RelativeRotation = rot end
end
local function size(t, x, y, z) R.moved = true scl.X, scl.Y, scl.Z = x, y or x, z or x for _, c in ipairs(t.parts) do c.RelativeScale3D = scl end end
local function show(t, on) if t.shown ~= on then t.shown = on for _, c in ipairs(t.parts) do if c:IsValid() then c:SetVisibility(on, false) end end end end
local dark
local function tone(c)                                                          -- glowing parts keep their colour instead of turning white
  dark = dark and dark:IsValid() and dark or assets.texture(pack.art("map/graves_dark.png"))
  local m = c:GetMaterial(0)
  if m:IsValid() and dark then m:SetTextureParameterValue(FName("MainColor"), dark) end
end
local shine, BOOST = {}, nil
local function bright(c, v)                                                     -- only when somebody could see the difference
  local e = shine[c]
  if e and abs(e.v - v) < .06 then return end
  if not e then
    local m = c:IsValid() and c:GetMaterial(0)
    if not (m and m:IsValid()) then return end
    e = {m = m} shine[c] = e
  end
  BOOST = BOOST or FName("SecondaryEmissiveBoost")
  e.v = v
  if e.m:IsValid() then e.m:SetScalarParameterValue(BOOST, v) end
end
local function toy(name, at, yaw, scale)
  at = at or {X = R.o.X, Y = R.o.Y, Z = -3000}
  local parts = assets.building(R.map.ground, pack.art("map/graves_" .. name), at, yaw or 0, scale)
  for _, c in ipairs(parts) do
    if c:GetFName():ToString():find("_glow%d+_") then tone(c) end
    c:K2_AttachToComponent(R.root, FName("None"), 2, 2, 2, false)
  end
  local t = {parts = parts, shown = true}
  put(t, at.X, at.Y, at.Z, yaw)
  if scale then size(t, scale) end
  return t
end
local function at(q, up) return maps.at(q[1], q[2], up or 12) end
-- a point of a building in its own drawing (metres, front = x, as in art/map_src) -> the world
local function face(q) return (q[3] or 180) + (R.map.def.turn or 0) end           -- which way it looks, in the world
local function on(q, x, y, z) local a, p, k = rad(face(q)), at(q), 100 * (q.scale or 1) return {X = p.X + (x * cos(a) + y * sin(a)) * k, Y = p.Y + (x * sin(a) - y * cos(a)) * k, Z = p.Z + z * k} end
local function wall(where, half, yaw)
  local c = R.map.ground:AddComponentByClass(BOX, true, {Rotation = KMath:Conv_RotatorToQuaternion({Pitch = 0, Yaw = yaw or 0, Roll = 0}), Translation = where, Scale3D = {X=1,Y=1,Z=1}}, false)
  c:SetBoxExtent(half, false)
  if R.like and R.like:IsValid() then c:SetCollisionObjectType(R.like:GetCollisionObjectType()) for ch = 0, 31 do c:SetCollisionResponseToChannel(ch, R.like:GetCollisionResponseToChannel(ch)) end end
  c:SetGenerateOverlapEvents(false) c:SetCollisionEnabled(3)
  return c
end
local function pay(where, n, text, color) money.add(n) ui.pop(where, (text and text .. " " or "") .. "+" .. money.text(n), {color = color or {.45, 1, .25}}) end
local function level() local g = UEHelpers.GetGameModeBase() return g:IsValid() and g.DifficultyLevel or 1 end

G.tools = {toy = toy, put = put, size = size, show = show, bright = bright, at = at, on = on, face = face, wall = wall, pay = pay, level = level}        -- for skull.lua
G.builders, G.steps = {}, {}

---------------------------------------------------------------- a proper bang, pumpkin flavour
function G.boom(where, radius, damage, by)
  local a = {X = where.X, Y = where.Y, Z = where.Z + 40}
  fx.play("Explosion", a, {scale = radius / 260})
  fx.flash(a, {color = {1, .5, .1}, reach = radius * 3, power = 1.5, seconds = .3})
  fx.burst(a, {solid = pack.art("map/graves_shell"), count = 9, size = {.8, 1.5}, speed = {350, 800}, up = 1.4, gravity = 1300, life = {.8, 1.4}, floor = where.Z + 6, bounce = .35})
  fx.burst(a, {shape = {"drop", "splat"}, colors = {{.80, .32, .03}, {.95, .55, .08}, {.55, .18, .02}}, count = 14, clump = 3, size = {20, 46}, speed = {250, 650}, gravity = 1200, life = {.5, .9}})
  fx.splat(where, {shape = "scorch", size = radius * .8, secs = 9})
  snd("boom", where, .9, 1.1) camera.shake(min(1.6, radius / 180), .3)
  danger.strike({at = where, radius = radius}, {damage = damage, push = 700, from = where})
  if not G.host() then return end
  G.crowd(where, radius, function(e, d) if not (e.rec and e.rec.boss) then G.kill(e.z, "explode", {X = (e.x - where.X) * 3, Y = (e.y - where.Y) * 3, Z = 350}) end end)
  for _, b in ipairs(R.bombs or {}) do if b.live and not b.lit and G.flat(b.at, where) < radius + 40 then b.lit = .18 + rnd() * .15 end end
end

---------------------------------------------------------------- open graves
local function build_pits()
  R.pits = {}
  for i, q in ipairs(M.pits) do
    local p = {at = at(q, 13), yaw = face(q), n = i, rest = 0, wake = 0}
    p.toy, p.glow = toy("pit", p.at, p.yaw), toy("pitglow", p.at, p.yaw)
    R.pits[i] = p
  end
end
local function in_pit(p, x, y)
  local a = rad(p.yaw)
  local u, v = x - p.at.X, y - p.at.Y
  return abs(u * cos(a) + v * sin(a)) < 100 and abs(v * cos(a) - u * sin(a)) < 58
end
-- where does the way out lead? For players the best one is away from the crowd, for zombies any other one
local function way_out(from, who)
  local best, score
  for _, p in ipairs(R.pits) do if p ~= from and p.wake <= 0 then
    local s = rnd()
    if who == "player" then local n = G.crowd(p.at, 600) s = s * 2 - n * .5 + (G.flat(p.at, from.at) > 900 and 1.5 or 0) end
    if not score or s > score then best, score = p, s end
  end end
  return best or R.pits[from.n % #R.pits + 1]
end
local function beside(p)                                                        -- a free place next to a grave
  for k = 0, 7 do
    local a = rad(p.yaw + 90 + (k % 2) * 180 + floor(k / 2) * 40)
    local to = {X = p.at.X + cos(a) * 250, Y = p.at.Y + sin(a) * 250, Z = p.at.Z}
    if danger.wall({X = p.at.X, Y = p.at.Y, Z = p.at.Z + 60}, deg(a), 300) > 290 then return to end
  end
  return {X = p.at.X + 230, Y = p.at.Y, Z = p.at.Z}
end
local function erupt(p, big)
  local a = {X = p.at.X, Y = p.at.Y, Z = p.at.Z + 20}
  fx.burst(a, {preset = "dust", count = big and 9 or 5, colors = {{.24, .16, .13}, {.34, .25, .20}}})
  if big then fx.play("EruptionDust", a) end
  snd("splat", a, .8, .7)
end
local function swallow(p, a, who)
  local out = way_out(p, who)
  local half = a.CapsuleComponent:GetScaledCapsuleHalfHeight()
  p.rest, out.wake, out.rest = 4.5, 1.15, 5.5
  local down = {X = p.at.X, Y = p.at.Y, Z = p.at.Z - half - 40}
  snd("whoosh", p.at, .8, .6)
  fx.burst({X = p.at.X, Y = p.at.Y, Z = p.at.Z + 10}, {preset = "dust", count = 4, colors = {{.24, .16, .13}, {.34, .25, .20}}})
  if who == "player" then danger.grace(1.9) end
  local kept = who ~= "player" and rnd() < .25
  G.fly(a, down, .34, 30, function()
    if kept then
      G.fly(a, down, .05, 0, function(z) G.kill(z, "normal") end)
      fx.burst({X = p.at.X, Y = p.at.Y, Z = p.at.Z + 30}, {preset = "bones", count = 6, up = 1.6}) snd("gurgle", p.at, 1, .8)
      pay({X = p.at.X, Y = p.at.Y, Z = p.at.Z + 120}, 10 + 2 * level(), "BURIED")
      return
    end
    a:K2_SetActorLocation({X = out.at.X, Y = out.at.Y, Z = out.at.Z - half - 40}, false, {}, true)
    G.fly(a, {X = out.at.X, Y = out.at.Y, Z = out.at.Z - half - 40}, .55, 0, function()   -- a short walk down there
      local to = beside(out)
      to.Z = (danger.ground({X = to.X, Y = to.Y, Z = to.Z + 60}) or to.Z) + half + 3
      erupt(out, true) camera.shake(.4, .2)
      G.fly(a, to, .72, 210, function()
        fx.burst({X = to.X, Y = to.Y, Z = to.Z - half}, {preset = "dust", count = 4})
        if who == "player" then
          G.falls = (G.falls or 0) + 1
          if rnd() < .4 then local n = 20 + 5 * rnd(1, 4) + 5 * level() pay(to, n, ({"SOMEBODY'S WALLET", "GOLD TOOTH", "BUS FARE", "LUCKY PENNIES"})[rnd(4)]) snd("coin", nil, .8) end
        else G.speed(a, "sick", .3) bus.after(1.1, function() G.speed(a, "sick", nil) end) end
      end)
    end)
  end)
end
G.swallow = function(i, a, who) swallow(R.pits[i], a, who) end
local function pits(dt)
  for _, p in ipairs(R.pits) do
    p.rest = max(0, p.rest - dt)
    if p.wake > 0 then                                                          -- it rumbles before it spits
      p.wake = p.wake - dt
      if floor(p.wake * 12) ~= p.tick then
        p.tick = floor(p.wake * 12)
        fx.burst({X = p.at.X + rnd(-60, 60), Y = p.at.Y + rnd(-60, 60), Z = p.at.Z + 12}, {preset = "dust", count = 1, size = {24, 50}, colors = {{.30, .20, .15}}})
      end
    end
    show(p.glow, p.rest <= 0 or p.wake > 0)
    if p.glow.shown then for _, c in ipairs(p.glow.parts) do bright(c, p.wake > 0 and 3 or 1.0 + .5 * sin(bus.now * 2.4 + p.n)) end end
    if p.rest <= 0 and p.wake <= 0 then
      for _, l in ipairs(G.places()) do
        if in_pit(p, l.X, l.Y) and l.Z < p.at.Z + 110 and not G.flying(l.p) then swallow(p, l.p, "player") break end
      end
      if p.rest <= 0 and G.host() then
        for _, e in pairs(G.Z) do
          if abs(e.x - p.at.X) < 170 and abs(e.y - p.at.Y) < 170 and e.z:IsValid() and e.z.ZombieState == 2 and not (e.rec and e.rec.boss) and not G.flying(e.z) then
            local l = e.z:K2_GetActorLocation()
            if in_pit(p, l.X, l.Y) then swallow(p, e.z, "zombie") break end
          end
        end
      end
    end
  end
end

---------------------------------------------------------------- pumpkins with a fuse: a barrel of the game in disguise, so everything that hits barrels works
local BARREL = "/Game/Environment/Props/BP_ExplosiveBarrel.BP_ExplosiveBarrel_C"
local function plant(b)
  local a = UEHelpers.GetWorld():SpawnActor(StaticFindObject(BARREL), {X = b.at.X, Y = b.at.Y, Z = b.at.Z}, {Pitch = 0, Yaw = 0, Roll = 0})
  if not a:IsValid() then return end
  for _, c in ipairs(a:K2_GetComponentsByClass(StaticFindObject("/Script/Engine.StaticMeshComponent"))) do c = c.get and c:get() or c if c:IsValid() then c:SetHiddenInGame(true, false) end end
  R.map.actors[#R.map.actors+1] = a
  b.a, b.live, b.lit = a, true, nil
  show(b.toy, true)
  b.grow = 0
end
local function build_bombs()
  R.bombs = {}
  for i, q in ipairs(M.bombs) do
    local b = {at = at(q), yaw = 180 + rnd(-35, 35), n = i}
    b.toy = toy("bomb", b.at, b.yaw)
    R.bombs[i] = b
    if G.host() then plant(b) end
  end
end
local function burst_bomb(b)
  if not b.live then return end
  b.live, b.back, b.lit = false, 45 + rnd() * 20, nil
  show(b.toy, false)
  if b.a and b.a:IsValid() then b.a:SetActorEnableCollision(false) b.a:SetActorHiddenInGame(true) end
  G.boom(b.at, 260, 22)
end
local function bombs(dt)
  for _, b in ipairs(R.bombs) do
    if b.live then
      if b.grow then b.grow = b.grow + dt * 1.6 local k = min(1, b.grow) size(b.toy, .01 + 1.12 * sin(k * pi * .62)) if k >= 1 then b.grow = nil size(b.toy, 1) end end
      if b.lit then b.lit = b.lit - dt if b.lit <= 0 then burst_bomb(b) end
      elseif not b.a:IsValid() or b.a.Alive == false then burst_bomb(b) end
    elseif b.back then
      b.back = b.back - dt
      if b.back <= 0 and G.host() then
        local _, r = G.nearest(b.at)
        if not r or r > 350 then b.back = nil fx.burst(b.at, {preset = "leaves", count = 6}) plant(b) else b.back = 3 end
      end
    end
  end
end

---------------------------------------------------------------- the swamp and the arm in it
-- G.map.swamps: a list of closed lines on the plan, any shape, as many as you like. in_swamp(place) -> number of the swamp or nil
local function build_swamps()
  R.swamps = {}
  for i, line in ipairs(M.swamps) do
    local s = {x0 = 1e9, x1 = -1e9, y0 = 1e9, y1 = -1e9}
    for k, q in ipairs(line) do local p = maps.at(q[1], q[2], 0) s[k] = {p.X, p.Y} s.x0, s.x1, s.y0, s.y1 = min(s.x0, p.X), max(s.x1, p.X), min(s.y0, p.Y), max(s.y1, p.Y) end
    R.swamps[i] = s
  end
end
function G.in_swamp(q)
  if not R.ready or q.Z and q.Z > 82 then return nil end                        -- whoever stands on something high keeps dry feet
  local x, y = q.X, q.Y
  for n, s in ipairs(R.swamps) do
    if x > s.x0 and x < s.x1 and y > s.y0 and y < s.y1 then
      local inside, j = false, #s
      for i = 1, #s do
        local a, b = s[i], s[j]
        if (a[2] > y) ~= (b[2] > y) and x < (b[1] - a[1]) * (y - a[2]) / (b[2] - a[2]) + a[1] then inside = not inside end
        j = i
      end
      if inside then return n end
    end
  end
end
-- the arm: a creature without a zombie, posed here
local arm = {}
local function build_arm()
  local d = assets.creature(pack.art("graves_grabber"))
  arm = {d = d, parts = {}, state = "away", next = 9}
  arm.root = R.map.ground:AddComponentByClass(PMC, true, IDENT, false)
  local m = assets.material(R.map.ground, assets.texture(d.png))
  m:SetScalarParameterValue(FName("BaselineEmissive"), .25)
  for i, p in ipairs(d.parts) do
    local c = assets.build(R.map.ground, p, m)
    c:K2_AttachToComponent(arm.root, FName("None"), 2, 2, 2, false)
    arm.parts[i] = c
  end
  arm.shown = true
end
local function arm_show(v) if arm.shown ~= v then arm.shown = v for _, c in ipairs(arm.parts) do c:SetVisibility(v, false) end end end
local function pose(name, phase)
  local d = arm.d
  local a = d.anims[name]
  local x = phase * (a.loop and a.n or a.n - 1)
  local i = floor(x)
  local f, w, src = x - i, #d.parts * 10, d.pose
  local k0, k1 = a.loop and i % a.n or min(i, a.n - 1), a.loop and (i + 1) % a.n or min(i + 1, a.n - 1)
  local p, q = (a.first + k0) * w, (a.first + k1) * w
  for n, c in ipairs(arm.parts) do
    local o = (n - 1) * 10
    local s = src[p+o+4]*src[q+o+4] + src[p+o+5]*src[q+o+5] + src[p+o+6]*src[q+o+6] + src[p+o+7]*src[q+o+7] < 0 and -1 or 1
    local function v(e, g) local u = src[p+o+e] return u + ((g or 1) * src[q+o+e] - u) * f end
    loc.X, loc.Y, loc.Z = v(1), v(2), v(3)
    local x_, y_, z_, w_ = v(4, s), v(5, s), v(6, s), v(7, s)
    local l = 1 / sqrt(x_*x_ + y_*y_ + z_*z_ + w_*w_)
    x_, y_, z_, w_ = x_*l, y_*l, z_*l, w_*l
    rot.Yaw = deg(atan(2 * (w_*z_ + x_*y_), 1 - 2 * (y_*y_ + z_*z_)))
    rot.Pitch = deg(math.asin(max(-1, min(1, 2 * (z_*x_ - w_*y_)))))
    rot.Roll = deg(atan(-2 * (w_*x_ + y_*z_), 1 - 2 * (x_*x_ + y_*y_)))
    scl.X, scl.Y, scl.Z = v(8), v(9), v(10)
    c.RelativeLocation = loc c.RelativeRotation = rot c.RelativeScale3D = scl
  end
end
local function arm_to(state) arm.state, arm.t = state, 0 end
G.arm_now = function(where) arm.at = {X = where.X, Y = where.Y, Z = 18} arm.yaw = rnd(360) arm_to("bubble") danger.warn({at = {X = where.X, Y = where.Y, Z = 40}, radius = 135}, 1.15, {owner = OWN, color = GREEN}) snd("gurgle", where, 1, .7) end
local function swamp(dt)
  local someone, target = false, nil
  for _, p in ipairs(G.players()) do
    local l = p:K2_GetActorLocation()
    if G.in_swamp(l) and not G.flying(p) then
      danger.slow(p, .60, dt)
      someone, target = true, p
      R.wade = (R.wade or 0) - dt
      if R.wade <= 0 then R.wade = .3 fx.burst({X = l.X, Y = l.Y, Z = 22}, {shape = "ripple", ground = true, color = {.45, .75, .20}, count = 1, size = 50, speed = 0, gravity = 0, life = .7, grow = 2.5, spin = 0}) end
    end
  end
  R.wet = (R.wet or 0) - dt
  if R.wet <= 0 then
    R.wet = .3
    for _, e in pairs(G.Z) do
      local own = e.rec and (e.rec.type == "graves_bog" or e.rec.type == "graves_ghost")
      local inn = not own and G.in_swamp({X = e.x, Y = e.y})
      G.speed(e.z, "swamp", inn and .58 or nil)
      if inn and not target and rnd() < .02 then target = e.z end
    end
    if rnd() < .8 then                                                          -- it always bubbles
      local s = R.swamps[rnd(#R.swamps)]
      local q = {X = s.x0 + rnd() * (s.x1 - s.x0), Y = s.y0 + rnd() * (s.y1 - s.y0)}
      if G.in_swamp(q) then q.Z = 28 fx.burst(q, {preset = "bubbles", count = 2, rank = .5}) end
    end
  end
  arm.t = (arm.t or 0) + dt
  if arm.state == "away" then
    arm.next = arm.next - dt * (someone and 1.6 or .6)
    if arm.next <= 0 and target and target:IsValid() then
      arm.next = 8 + rnd() * 6
      local l, v = target:K2_GetActorLocation(), target:GetVelocity()
      local a = {X = l.X + v.X * .55, Y = l.Y + v.Y * .55, Z = 30}
      if G.in_swamp({X = a.X, Y = a.Y}) then G.arm_now(a) else arm.next = 1 end
    end
    return
  end
  local a = arm.at
  if arm.state == "bubble" then
    if floor(arm.t * 14) ~= arm.puff then arm.puff = floor(arm.t * 14) fx.burst({X = a.X + rnd(-90, 90), Y = a.Y + rnd(-90, 90), Z = 24}, {preset = "bubbles", count = 2}) end
    if arm.t > .80 then
      arm_to("slam") arm.root:K2_SetWorldLocationAndRotation({X = a.X, Y = a.Y, Z = a.Z}, {Pitch = 0, Yaw = arm.yaw, Roll = 0}, false, {}, true) arm_show(true) pose("slam", 0)
      fx.burst(a, {preset = "slime", count = 16, speed = {250, 560}, up = 1.6}) snd("splash", a, 1, .6)
    end
    return
  elseif arm.state == "slam" then
    pose("slam", min(1, arm.t / 1.15))
    if arm.t > .35 and not arm.took then
      arm.took = true arm.prey, arm.meal = nil, nil
      for _, p in ipairs(G.players()) do if G.flat(p:K2_GetActorLocation(), a) < 150 and danger.hurt(p, 12, {}) then arm.prey = p end end
      if G.host() and not arm.prey then
        local best
        G.crowd(a, 170, function(e, d) if not (e.rec and (e.rec.boss or e.rec.type == "graves_bog")) and (not best or d < best) then best, arm.meal = d, e.z end end)
      end
      fx.burst(a, {preset = "slime", count = 12}) camera.shake(.5, .2) snd("splat", a, 1, .7)
      if arm.meal then G.speed(arm.meal, "arm", .01) G.calm(arm.meal, true) end
    end
    if arm.t >= 1.15 then arm.took = false arm_to((arm.prey or arm.meal) and "hold" or "sink") end
  elseif arm.state == "hold" then
    pose("hold", (arm.t / .7) % 1)
    local p = arm.prey
    if p and p:IsValid() and not p.IsDead and G.flat(p:K2_GetActorLocation(), a) < 260 then
      danger.slow(p, .06, dt)
      arm.bite = (arm.bite or 0) + dt
      if arm.bite > .35 then arm.bite = 0 danger.hurt(p, 3, {dot = true}) end
    end
    if arm.t > (p and 1.1 or .7) then
      if arm.meal and arm.meal:IsValid() and arm.meal.ZombieState == 2 then
        local l = arm.meal:K2_GetActorLocation()
        G.calm(arm.meal, false) G.kill(arm.meal, "normal", {X = 0, Y = 0, Z = -100}) pay({X = l.X, Y = l.Y, Z = l.Z + 90}, 8 + 2 * level(), "GLUG")
      end
      arm_to("sink")
    end
  elseif arm.state == "sink" then
    pose("sink", min(1, arm.t / .6))
    if arm.t > .6 then arm_show(false) arm_to("away") arm.prey, arm.meal = nil, nil fx.burst(a, {preset = "bubbles", count = 6}) end
  end
  arm.flip = 1 - (arm.flip or 0)
  scl.X, scl.Y, scl.Z = 1 + arm.flip * 1e-6, 1, 1
  arm.root:SetRelativeScale3D(scl)
end

---------------------------------------------------------------- Old Ben, the lightning rod
local ROD, REACH = {}, 430
local function build_rod()
  ROD = {at = at(M.rod), next = 20, state = "wait"}
  ROD.glow, ROD.bolt = toy("rodglow", ROD.at, face(M.rod)), toy("bolt")
  show(ROD.glow, false) show(ROD.bolt, false)
end
local function zap()
  local top = {X = ROD.at.X, Y = ROD.at.Y, Z = ROD.at.Z + 440}
  put(ROD.bolt, top.X, top.Y, top.Z, rnd(360)) show(ROD.bolt, true)
  ROD.off = .22
  fx.flash({X = top.X, Y = top.Y, Z = top.Z - 150}, {color = {.55, .75, 1}, reach = 1600, power = 3, seconds = .35})
  fx.burst({X = top.X, Y = top.Y, Z = top.Z}, {preset = "zap", count = 14})
  fx.burst({X = ROD.at.X, Y = ROD.at.Y, Z = ROD.at.Z + 8}, {preset = "shock", color = {.45, .7, 1}, size = 120})
  snd("thunder", nil, 1, 1.2) camera.shake(1.6, .35)
  local n = 0
  if G.host() then
    G.crowd(ROD.at, REACH + 30, function(e)
      if n >= 14 or e.rec and e.rec.boss then return end
      n = n + 1
      local l = {X = e.x, Y = e.y, Z = e.pz + 20}
      if n <= 6 then fx.play("ChainLightningArc", top, {target = l}) end
      fx.burst(l, {preset = "zap", count = 4})
      if not G.kill(e.z, "energy") then n = n - 1 end
    end)
    if n >= 3 then pay({X = ROD.at.X, Y = ROD.at.Y, Z = ROD.at.Z + 260}, n * 5, n .. " VOLTS OF THEM", {.6, .85, 1}) end
  end
  danger.strike({at = ROD.at, radius = REACH - 10}, {damage = 34, push = 700, from = ROD.at})
  ROD.kills = n
end
local function rod(dt)
  if ROD.off then ROD.off = ROD.off - dt show(ROD.bolt, floor(ROD.off * 28) % 3 ~= 1) if ROD.off <= 0 then ROD.off = nil show(ROD.bolt, false) end end
  ROD.next = ROD.next - dt
  if ROD.state == "wait" then
    if ROD.next <= 0 then
      local _, r = G.nearest(ROD.at)
      if not r or r > 1700 or G.big then ROD.next = 2 return end
      ROD.state, ROD.t, G.big = "charge", 0, "rod"
      snd("charge", ROD.at, 1, .5)
      danger.warn({at = {X = ROD.at.X, Y = ROD.at.Y, Z = 40}, radius = REACH}, 3.6, {owner = OWN, color = {.25, .55, 1}, done = function() if ROD.state == "charge" then zap() ROD.state, ROD.next, G.big = "wait", 26 + rnd() * 10, nil show(ROD.glow, false) end end})
    end
    return
  end
  ROD.t = ROD.t + dt
  local f = floor(ROD.t * (4 + ROD.t * 5))
  if f ~= ROD.f then ROD.f = f show(ROD.glow, f % 2 == 0) fx.burst({X = ROD.at.X + rnd(-50, 50), Y = ROD.at.Y + rnd(-50, 50), Z = ROD.at.Z + 300 + rnd(140)}, {preset = "zap", count = 2, size = {18, 34}}) end
  if ROD.t > 6 then ROD.state, ROD.next, G.big = "wait", 20, nil show(ROD.glow, false) end   -- somebody took the warning away
end
G.rod_now = function() ROD.next = 0 end

---------------------------------------------------------------- the angel
local AN = {}
local function build_angel()
  AN = {at = on(M.statue, 0, 0, 2.62), yaw = face(M.statue)}
  AN.head, AN.eyes = toy("statuehead", AN.at, AN.yaw), toy("statueeyes", AN.at, AN.yaw)
  show(AN.eyes, false)
end
local function angel(dt)
  local p, r = G.nearest(AN.at)
  if not p or r > 2200 then return end
  local l = p:K2_GetActorLocation()
  local w = (deg(atan(l.Y - AN.at.Y, l.X - AN.at.X)) - AN.yaw + 540) % 360 - 180
  AN.yaw = AN.yaw + max(-170 * dt, min(170 * dt, w * min(1, dt * 5)))
  local nod = -min(16, 2600 / max(r, 80))
  put(AN.head, AN.at.X, AN.at.Y, AN.at.Z, AN.yaw, nod) put(AN.eyes, AN.at.X, AN.at.Y, AN.at.Z, AN.yaw, nod)
  show(AN.eyes, r < 420 or G.midnight ~= nil)
end

---------------------------------------------------------------- The Stiffs: a crypt with a crate in it
local CR = {}
local NEED = 12
local function crate_ball()                                                     -- the crate behind the gate must not answer to people outside
  local best, d
  for _, c in ipairs(FindAllOf("WeaponCrate_C") or FindAllOf("BP_WeaponCrate_C") or {}) do
    if c:IsValid() then local e = G.flat(c:K2_GetActorLocation(), CR.crate) if e < 120 and (not d or e < d) then best, d = c, e end end
  end
  if not best then
    local g = UEHelpers.GetGameModeBase()
    if g:IsValid() then for i = 1, #g.CrateArray do local c = g.CrateArray[i] if c:IsValid() and G.flat(c:K2_GetActorLocation(), CR.crate) < 120 then best = c break end end end
  end
  return best
end
local function lock(on_)
  CR.locked = on_
  if CR.wall and CR.wall:IsValid() then CR.wall:SetCollisionEnabled(on_ and 3 or 0) end
  if CR.box and CR.box:IsValid() and CR.box.TriggerSphere:IsValid() then CR.box.TriggerSphere:SetCollisionEnabled(on_ and 0 or 1) end
end
local function doors(k)                                                         -- 0 shut, 1 open
  CR.k = k
  local a, b = on(M.crypt, 1.70, -1.46, .22), on(M.crypt, 1.70, 1.46, .22)
  put(CR.left, a.X, a.Y, a.Z, face(M.crypt) + 100 * k) put(CR.right, b.X, b.Y, b.Z, face(M.crypt) - 180 - 100 * k)
end
local function build_crypt()
  CR = {state = "shut", stand = 0, crate = on(M.crypt, .35, 0, 0), mat = on(M.crypt, 2.85, 0, 0)}
  CR.left, CR.right = toy("gate"), toy("gate")
  local w = on(M.crypt, 1.70, 0, 1.3)
  CR.wall = wall(w, {X = 10, Y = 150, Z = 130}, face(M.crypt))
  doors(0)
end
local function crypt_reset() CR.state, CR.stand, CR.k = "shut", 0, 0 doors(0) lock(true) end
local GUESTS = {"graves_bones", "graves_bones", "graves_ghost", "graves_coffin", "graves_hand", "graves_scarecrow"}
local function guest()
  local p = G.nearest(CR.mat)
  if not p then return end
  local l, q = p:K2_GetActorLocation(), nil
  for _ = 1, 12 do                                                              -- somewhere in front of the crypt: never behind it, in the swamp, in a wall or in your face
    local a, r = rnd() * pi, 3.3 + rnd() * 2.6
    q = on(M.crypt, 4 + sin(a) * r * .8, cos(a) * r, 0) q.Z = 65
    if G.flat(q, l) > 220 and not G.in_swamp({X = q.X, Y = q.Y}) and danger.wall({X = CR.mat.X, Y = CR.mat.Y, Z = 80}, deg(atan(q.Y - CR.mat.Y, q.X - CR.mat.X)), G.flat(q, CR.mat)) > G.flat(q, CR.mat) - 5 then break end
  end
  fx.burst({X = q.X, Y = q.Y, Z = 20}, {preset = "dust", count = 5})
  zombies.spawn(GUESTS[rnd(#GUESTS)], q)
end
local function crypt_end(won)
  ui.untrack("graves_stiffs", won)
  if won then
    CR.state, CR.t, CR.fan = "open", 0, 0
    lock(false)
    ui.banner("THE STIFFS", "Dead silent again. The crate is yours", {color = GREEN, seconds = 2.6})
    pay({X = CR.mat.X, Y = CR.mat.Y, Z = 200}, 120 + 40 * level(), "INHERITANCE") snd("clap") snd("crack", CR.mat, 1, .5)
    fx.burst(on(M.crypt, 1.9, 0, 1.9), {preset = "stars", count = 14})
    G.stiffs = (G.stiffs or 0) + 1
  else crypt_reset() end
end
function G.knock()
  CR.state, CR.t, CR.kills, CR.sent, CR.wait = "fight", 0, 0, 0, 1.2
  ui.banner("THE STIFFS", "You rang the wrong doorbell", {color = VIOLET, seconds = 2.2})
  ui.track("graves_stiffs", "Put the family back to bed", 0, NEED)
  snd("bell", CR.mat, 1, .35) camera.shake(.8, .5)
end
local function crypt(dt)
  if not CR.box and G.host() then CR.look = (CR.look or 0) - dt if CR.look <= 0 then CR.look = 1 CR.box = crate_ball() lock(CR.state ~= "open") end end
  if CR.state == "shut" then
    local p, r = G.nearest(CR.mat)
    if p and r < 85 and G.host() then
      CR.stand = CR.stand + dt
      local k = floor(CR.stand / .5)
      if k ~= CR.knock then CR.knock = k if k < 3 then ui.pop(on(M.crypt, 3.4, 1.5, 1), ({[0] = "KNOCK", "KNOCK KNOCK", "WHO'S THERE?"})[k] or "", {color = {.80, .60, 1}}) snd("bell", CR.mat, .5, 1.4) end end
      put(CR.left, CR.left.x, CR.left.y, CR.left.z, face(M.crypt) + sin(CR.stand * 40) * 2)
      if CR.stand > 1.6 then CR.knock = nil doors(0) G.knock() end
    elseif CR.stand > 0 then CR.stand, CR.knock = 0, nil doors(0) end
  elseif CR.state == "fight" then
    CR.t, CR.wait = CR.t + dt, CR.wait - dt
    if CR.wait <= 0 and CR.sent - CR.kills < 6 and CR.sent < NEED + 8 then CR.wait, CR.sent = .55, CR.sent + 1 guest() end
    local _, r = G.nearest(CR.mat)
    if not r or r > 2300 or CR.t > 100 then crypt_end(false) ui.toast("THE STIFFS WENT BACK TO SLEEP", "They locked the door", {seconds = 3}) return end
    if CR.kills >= NEED then crypt_end(true) end
  elseif CR.state == "open" then
    CR.t = CR.t + dt
    if CR.fan < 1 then CR.fan = min(1, CR.fan + dt * 1.1) local k = CR.fan doors(ease(k) + sin(k * pi * 3) * .06 * (1 - k)) end
    local _, r = G.nearest(CR.mat)
    if CR.t > 75 and (not r or r > 500) then CR.state, CR.t = "rest", 0 end
  elseif CR.state == "rest" then
    CR.t = CR.t + dt
    doors(1 - ease(CR.t / 1.2))
    if CR.t > 1.2 then crypt_reset() CR.state, CR.t = "sleep", 0 snd("bell", CR.mat, .8, .4) end
  elseif CR.state == "sleep" then CR.t = CR.t + dt if CR.t > 150 then CR.state = "shut" end end
end

---------------------------------------------------------------- midnight
local TOLLS, GAP, NIGHT = 6, 1.25, 30
local BELL = {swing = 0}
local lamps                                                                     -- the sun and the sky of this level
local function mix(a, b, k) return {R = a[1] + (b[1] - a[1]) * k, G = a[2] + (b[2] - a[2]) * k, B = a[3] + (b[3] - a[3]) * k, A = 1} end
local WITCH = {sun = {{.86, .58, 1}, 4.4}, sky = {{.74, .42, 1}, 21}}
local function tint(k)                                                          -- 0 = the normal night, 1 = the witching hour
  if R.tint == k then return end
  if not lamps then
    local a, b = FindFirstOf("DirectionalLight"), FindFirstOf("SkyLight")
    if not (a and a:IsValid() and b and b:IsValid()) then return end
    lamps = {a.LightComponent, b.LightComponent}
  end
  if not (lamps[1]:IsValid() and lamps[2]:IsValid()) then lamps = nil return end
  R.tint = k
  local s, y = R.map.def.look.sun, R.map.def.look.sky
  lamps[1]:SetLightColor(mix(s.color, WITCH.sun[1], k), false) lamps[1]:SetIntensity(s.strength + (WITCH.sun[2] - s.strength) * k)
  lamps[2]:SetLightColor(mix(y.color, WITCH.sky[1], k)) lamps[2]:SetIntensity(y.strength + (WITCH.sky[2] - y.strength) * k)
end
local function build_bell()
  BELL = {swing = 0, at = on(M.chapel, 1.24, -3.53, 6.26), hand = on(M.chapel, 2.36, -3.37, 3.91), yaw = face(M.chapel) + 3, left = 95}
  BELL.toy, BELL.dial = toy("bell", BELL.at, BELL.yaw, M.chapel.scale), toy("clockhand", BELL.hand, BELL.yaw, M.chapel.scale)
end
local function toll(n)
  BELL.push = 1
  snd("bell", nil, .9, .30) snd("crack", nil, .15, .35)
  camera.shake(.25, .25)
  fx.burst({X = BELL.at.X - 60, Y = BELL.at.Y, Z = BELL.at.Z - 40}, {shape = "ring", color = VIOLET, glow = 3, count = 1, size = 90, speed = 0, gravity = 0, life = .9, grow = 5, spin = 0})
  fx.burst({X = BELL.at.X - 60, Y = BELL.at.Y, Z = BELL.at.Z}, {shape = "note", colors = {{.8, .6, 1}, {.5, .3, .9}}, glow = 1.5, count = 3, size = {30, 50}, speed = {120, 260}, gravity = -60, life = {.9, 1.4}})
end
-- the game's own zombies cannot dance, so they hop from one foot to the other and turn
local function hop(e, t)
  local m = e.z.Mesh
  if not e.mesh then local l, r = m.RelativeLocation, m.RelativeRotation e.mesh = {l.X, l.Y, l.Z, r.Pitch, r.Yaw, r.Roll} e.beat = rnd() * .2 end
  local b, w = (t + e.beat) * 7.4, e.mesh
  m:K2_SetRelativeLocationAndRotation({X = w[1], Y = w[2] + sin(b * .5) * 9, Z = w[3] + abs(sin(b * .5)) * 20}, {Pitch = w[4] + sin(b * .5) * 13, Yaw = w[5] + sin(b * .25) * 55, Roll = w[6]}, false, {}, true)
end
local function sit(e)
  if e.mesh and e.z:IsValid() then local w = e.mesh e.z.Mesh:K2_SetRelativeLocationAndRotation({X = w[1], Y = w[2], Z = w[3]}, {Pitch = w[4], Yaw = w[5], Roll = w[6]}, false, {}, true) end
  e.mesh = nil
end
local function stop_dance()
  for _, e in pairs(G.Z) do
    if e.dance then
      e.dance = nil sit(e) G.speed(e.z, "dance", nil) if not G.flying(e.z) then G.calm(e.z, false) end
      if e.rec and e.rec.creature then creatures.stop(e.rec.creature) end
    end
  end
  if G.midnight then G.midnight.dance = false end
end
G.on_forget = function(e) sit(e) end                                            -- a dancer who dies must stand straight when the game uses him again
local function midnight_over()
  stop_dance()
  for _, e in pairs(G.Z) do G.speed(e.z, "night", nil) end
  G.midnight = nil
end
G.midnight_now = function(secs) BELL.left = secs or min(BELL.left, TOLLS * GAP + .2) end
G.clocks = function() return {rod = ROD, bell = BELL, arm = arm} end                -- for the tests
local function midnight(dt)
  BELL.push = BELL.push and max(0, BELL.push - dt * .55) or 0                   -- the bell swings after every stroke
  BELL.turn = (BELL.turn or 0) + dt
  put(BELL.toy, BELL.at.X, BELL.at.Y, BELL.at.Z, BELL.yaw, 0, sin(BELL.turn * 5) * 38 * BELL.push)
  local N = G.midnight
  if not N then
    BELL.left = BELL.left - dt
    local rest = TOLLS * GAP
    if BELL.left < rest and not BELL.n then if G.big then BELL.left = rest else G.big = "bell" end end     -- one big thing at a time
    put(BELL.dial, BELL.hand.X, BELL.hand.Y, BELL.hand.Z, BELL.yaw, 0, 360 * max(0, BELL.left - rest) / 150)
    if BELL.left < rest then
      local n = TOLLS - floor(BELL.left / GAP)
      if n ~= BELL.n and n <= TOLLS then BELL.n = n toll(n) end
      tint(floor((1 - max(0, BELL.left) / rest) * 12) / 12 * .6)
    end
    if BELL.left <= 0 then
      BELL.n = nil
      G.midnight = {t = 0, dance = true, ghosts = 0}
      G.nights = (G.nights or 0) + 1
      tint(1)
      ui.banner("MIDNIGHT", "They just want to dance. Kills pay extra", {color = VIOLET, seconds = 2.6})
      snd("clap") snd("thunder", nil, .5, .6)
      for _, p in ipairs(R.pits) do p.wake = .9 end
    end
    return
  end
  N.t = N.t + dt
  if N.t > 3 and G.big == "bell" then G.big = nil end
  if N.dance then
    for _, e in pairs(G.Z) do
      if e.z:IsValid() and e.z.ZombieState == 2 then
        if not e.dance and not G.flying(e.z) and not (e.rec and e.rec.boss) then
          e.dance = true G.speed(e.z, "dance", .01) G.calm(e.z, true)
          if e.rec and e.rec.creature then creatures.play(e.rec.creature, "dance") end
        end
        if e.dance and not (e.rec and e.rec.creature) then hop(e, N.t) end
      end
    end
    if floor(N.t * 6) ~= N.beat then
      N.beat = floor(N.t * 6)
      local p = G.players()[1]
      if p then
        local l, a = p:K2_GetActorLocation(), rnd() * 6.283
        fx.burst({X = l.X + cos(a) * rnd(200, 700), Y = l.Y + sin(a) * rnd(200, 700), Z = 90 + rnd(80)}, {shape = "note", colors = {{.85, .65, 1}, {.45, 1, .35}, {1, .6, .25}}, glow = 1.6, count = 1, size = {26, 44}, speed = {40, 90}, up = 2, gravity = -80, life = {.9, 1.5}})
      end
    end
    if N.t > 7 then stop_dance() ui.pop(G.players()[1] or R.o, "SONG'S OVER", {color = {.85, .65, 1}}) end
  elseif N.t < NIGHT then
    N.next = (N.next or 0) - dt
    if N.next <= 0 then
      N.next = .5
      for _, e in pairs(G.Z) do G.speed(e.z, "night", 1.15) end
      if G.host() and N.ghosts < 7 and rnd() < .45 then
        local p = R.pits[rnd(#R.pits)]
        local _, r = G.nearest(p.at)
        if r and r < 1250 and r > 180 then
          N.ghosts = N.ghosts + 1
          fx.burst({X = p.at.X, Y = p.at.Y, Z = 40}, {shape = {"ghost", "puff"}, colors = {{.7, .6, 1}, {.5, .4, .95}}, glow = 1.4, count = 6, size = {40, 80}, speed = {80, 200}, up = 2, gravity = -120, life = {.7, 1.2}})
          local a = beside(p)
          zombies.spawn("graves_ghost", {X = a.X, Y = a.Y, Z = 65})
        end
      end
    end
  else
    midnight_over()
    BELL.left = 150
    ui.toast("BACK TO BED", "Midnight is over. For now", {seconds = 2.5})
  end
  if N.t > NIGHT - 2 then tint(floor(max(0, (NIGHT - N.t) / 2) * 12) / 12) end
end
bus.on("kill", function(rec)
  if not (R.ready and G.here()) then return end
  if CR.state == "fight" then CR.kills = CR.kills + 1 ui.track("graves_stiffs", "Put the family back to bed", min(NEED, CR.kills), NEED) end
  if G.midnight and rec.z:IsValid() then
    local l = rec.z:K2_GetActorLocation()
    pay({X = l.X, Y = l.Y, Z = l.Z + 70}, 6 + 3 * level(), nil, {.80, .55, 1})
  end
end)

---------------------------------------------------------------- small life: windows flicker, the organ plays, fog creeps
local function air(dt)
  R.flick = (R.flick or 0) - dt
  if R.flick <= 0 then
    R.flick = .09
    for _ = 1, 3 do local c = R.windows[rnd(max(1, #R.windows))] if c then bright(c, .9 + rnd() * 1.1) end end
  end
  R.note = (R.note or 0) - dt
  if R.note <= 0 then
    R.note = .7
    local _, r = G.nearest(R.organ)
    if r and r < 1400 then fx.burst(on(M.organ, .6, rnd() * 1.8 - .9, 2.2), {shape = "note", colors = {{.75, .5, 1}, {.45, .9, .4}}, glow = 1.2, count = 1, size = {24, 40}, speed = {30, 80}, up = 2, gravity = -70, life = {1, 1.6}, rank = .6}) end
  end
  R.dry = (R.dry or 0) - dt
  if R.dry <= 0 then                                                            -- the game may start its rain at any time, and here it does not rain
    R.dry = 2
    if not (R.rain and R.rain:IsValid()) then
      R.dry = 12
      for _, n in ipairs(FindAllOf("NiagaraComponent") or {}) do if n:IsValid() and n.Asset:IsValid() and n.Asset:GetFName():ToString() == "NS_Rain" then R.rain = n end end
    end
    if R.rain and R.rain:IsValid() and not R.rain.bHiddenInGame then R.rain:SetHiddenInGame(true, false) end
  end
  R.fog = (R.fog or 0) - dt
  if R.fog <= 0 then
    R.fog = .45
    local p = G.players()[1]
    if p then
      local l, a, r = p:K2_GetActorLocation(), rnd() * 6.283, 300 + rnd() * 900
      fx.burst({X = l.X + cos(a) * r, Y = l.Y + sin(a) * r, Z = 34}, {shape = {"cloud", "smoke"}, soft = true, colors = {{.20, .34, .14}, {.26, .20, .40}}, alpha = .28, count = 1, size = {260, 420}, speed = {15, 45}, up = 0, gravity = 0, life = {3, 4.5}, grow = .5, spin = {-8, 8}, rank = .45})
    end
  end
end

---------------------------------------------------------------- building, coming, going
local function build(map)
  if map.def.id ~= G.id then return end
  local t0 = os.clock()
  R.map, R.o, R.ready, R.tint = map, map.origin or maps.at(6.5, 6), false, nil
  R.root = map.ground:AddComponentByClass(PMC, true, IDENT, false)
  R.root:K2_SetWorldLocationAndRotation({X=0,Y=0,Z=0}, {Pitch=0,Yaw=0,Roll=0}, false, {}, true)
  R.organ = at(M.organ)
  build_swamps()
  R.windows = {}
  for _, c in ipairs(map.ground:K2_GetComponentsByClass(PMC)) do
    c = c.get and c:get() or c
    local n = c:IsValid() and c:GetFName():ToString() or ""
    if n:find("_glow%d+_") then tone(c) if n:find("graves_chapel") or n:find("graves_parlor") or n:find("graves_hut") or n:find("graves_showroom") then R.windows[#R.windows+1] = c end end
  end
  for _, c in ipairs(map.ground:K2_GetComponentsByClass(BOX)) do c = c.get and c:get() or c if c:IsValid() then R.like = c break end end
  -- a little per frame, so nobody notices
  local jobs = {build_pits, build_bombs, build_arm, build_rod, build_angel, build_crypt, build_bell, table.unpack(G.builders)}
  local i, h = 1, nil
  h = bus.on("frame", function()
    if maps.live ~= map then h.off() return end
    if i > #jobs then h.off() arm_show(false) R.ready = true R.arrive() return end
    i = i + 1
    jobs[i - 1]()
  end)
  bus.log("graves: glow and toys started, " .. math.floor((os.clock() - t0) * 1000) .. " ms")
end
local function arrive()
  if not G.here() or not R.ready then return end
  BELL.left, ROD.next, arm.next, ROD.state = 95, 18, 9, "wait"
  G.wake()
  R.tint = 0
  crypt_reset() CR.box = nil
  for _, p in ipairs(R.pits) do p.rest, p.wake = 0, 0 end
  for _, b in ipairs(R.bombs) do if not b.live then b.back = 0 end end
end
R.arrive = arrive
local function leave()
  if G.midnight then midnight_over() end
  lamps = nil
  ui.untrack("graves_stiffs", false)
  danger.clear(OWN)
  if R.map and R.map.ground:IsValid() and CR.left then
    lock(false) CR.box, CR.state, CR.stand = nil, "shut", 0
    if R.ready then arm_show(false) arm.state, arm.took = "away", false G.sleep() show(ROD.glow, false) show(ROD.bolt, false) ROD.state = "wait" end
  end
end
for i, f in ipairs({pits, bombs, swamp, rod, angel, crypt, midnight, air}) do table.insert(G.steps, i, f) end
local nudge = 0
bus.on("tick", function(dt)
  if not R.ready then return end
  if not (R.map.ground:IsValid() and maps.live == R.map) then R.ready = false return end
  if not G.here() or dt <= 0 then return end
  for _, f in ipairs(G.steps) do f(dt) end
  if not R.moved then return end                                                 -- the root moves a hair, and everything on it follows to its new place
  R.moved = false
  nudge = 1 - nudge
  scl.X, scl.Y, scl.Z = 1 + nudge * 1e-6, 1, 1
  R.root:SetRelativeScale3D(scl)
end)
bus.on("map_built", build) bus.on("map_enter", arrive) bus.on("map_leave", leave) bus.on("stop", leave)
do local function forget() shine, R.rain = {}, nil R.ready, R.map, G.midnight, lamps, dark = false, nil, nil, nil, nil CR, ROD, AN, arm = {}, {}, {}, {} end bus.on("level", forget) bus.on("map_gone", function(map) if map.def.id == "graves" then forget() end end) end
